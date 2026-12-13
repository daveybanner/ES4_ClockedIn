module graphics (
    input  logic        clk,           // 25.125 MHz pixel clock

    // from game
    input  logic [1:0]  game_state,    // 0 = difficulty menu, 1 = song menu, 2 = playing
    input  logic [1:0]  difficulty,    // 0 easy, 1 medium, 2 hard
    input  logic [1:0]  song,          // 0-3
    input  logic [3:0]  correct_arrow, // arrow to hit on the next beat
    input  logic        beat,          // 1-cycle pulse on each beat
    input  logic [8:0]  beats_played,  // progress through the song
    input  logic [3:0]  player,        // buttons being pressed
    input  logic        full,          // 1-cycle pulses when an arrow is scored
    input  logic        half,
    input  logic        miss,
    input  logic [15:0] score,
    input  logic [7:0]  combo,
    input  logic [15:0] hs0,
    input  logic [15:0] hs1,
    input  logic [15:0] hs2,

    // to the VGA connector
    output logic        hsync,
    output logic        vsync,
    output logic [1:0]  vga_r,
    output logic [1:0]  vga_g,
    output logic [1:0]  vga_b
);
    // ---------------- VGA timing ----------------
    logic [9:0] col, row;
    logic       hs_raw, vs_raw, active;

    vga u_vga (.clk(clk), .col(col), .row(row), .hsync(hs_raw), .vsync(vs_raw));
    assign active = (col < 10'd640) && (row < 10'd480);

    // ---------------- moving arrow ----------------
    // The arrow for the next beat starts below the screen on each beat and
    // moves up one pixel at a time, reaching the target row (y = 50) right
    // on the next beat. 430 pixels per beat, so one pixel every (period / 430)
    // clock cycles.
    localparam logic [9:0] Y_TARGET = 10'd50;
    localparam logic [9:0] Y_START  = 10'd480;

    logic [15:0] step;
    always_comb
        case (difficulty)
            2'd1:    step = 16'd35128;   // 100 BPM: 15,105,000 / 430
            2'd2:    step = 16'd29273;   // 120 BPM: 12,587,500 / 430
            default: step = 16'd41327;   //  85 BPM: 17,770,588 / 430
        endcase

    logic [9:0]  arrow_y  = Y_START;
    logic [15:0] step_cnt = 16'd0;

    always_ff @(posedge clk) begin
        if (beat) begin
            arrow_y  <= Y_START;
            step_cnt <= 16'd0;
        end else if (arrow_y > Y_TARGET) begin
            if (step_cnt >= step - 16'd1) begin
                step_cnt <= 16'd0;
                arrow_y  <= arrow_y - 10'd1;
            end else
                step_cnt <= step_cnt + 16'd1;
        end
    end

    // spriterend columns are left, down, up, right
    // correct_arrow is 1000 left, 0100 up, 0010 down, 0001 right
    logic [3:0] move_en;
    assign move_en = (game_state == 2'd2)
                   ? {correct_arrow[0], correct_arrow[2], correct_arrow[1], correct_arrow[3]}
                   : 4'b0000;

    // ---------------- gameplay screen ----------------
    logic [1:0] play_r, play_g, play_b;

    spriterend u_play (
        .clk(clk), .x(col), .y(row), .video_active(active),
        .move_en(move_en),
        .my0(arrow_y), .my1(arrow_y), .my2(arrow_y), .my3(arrow_y),
        .vga_r(play_r), .vga_g(play_g), .vga_b(play_b)
    );

    // ---------------- menu screens ----------------
    logic [1:0] menu_r, menu_g, menu_b;

    screen_renderer u_menu (
        .clk(clk), .x(col), .y(row), .video_active(active),
        .game_state(game_state), .diff(difficulty), .song(song),
        .vga_r(menu_r), .vga_g(menu_g), .vga_b(menu_b)
    );

    // screen_renderer takes 1 cycle; delay it 2 more to line up with
    // spriterend's 3
    logic [5:0] menu_d2, menu_d3;
    logic [1:0] state_d1, state_d2, state_d3;

    always_ff @(posedge clk) begin
        menu_d2  <= {menu_r, menu_g, menu_b};
        menu_d3  <= menu_d2;
        state_d1 <= game_state; state_d2 <= state_d1;  state_d3 <= state_d2;
    end

    // ---------------- output ----------------
    // registered once more, so the sync signals are delayed 4 cycles total
    logic [3:0] hs_pipe = 4'hF, vs_pipe = 4'hF;

    always_ff @(posedge clk) begin
        if (state_d3 == 2'd2) begin
            vga_r <= play_r;  vga_g <= play_g;  vga_b <= play_b;
        end else begin
            {vga_r, vga_g, vga_b} <= menu_d3;   // already black outside the screen
        end
        hs_pipe <= {hs_pipe[2:0], hs_raw};
        vs_pipe <= {vs_pipe[2:0], vs_raw};
    end

    assign hsync = hs_pipe[3];
    assign vsync = vs_pipe[3];
endmodule