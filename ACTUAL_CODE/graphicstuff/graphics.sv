module graphics (
    input  logic        clk,           // 25.125 MHz pixel clock (from mypll)

    // from game
    input  logic [1:0]  game_state,    // see table above
    input  logic [1:0]  difficulty,    // 0 easy, 1 medium, 2 hard
    input  logic [1:0]  song,          // 0-3
    input  logic [3:0]  spawn_arrow,   // arrow to spawn at the bottom now
                                       // 1000 left, 0100 up, 0010 down, 0001 right
    input  logic        beat,          // 1-cycle pulse on each beat
    input  logic [15:0] score,         // 4 BCD digits
    input  logic [15:0] hs0,           // high scores 1), 2), 3)  (BCD)
    input  logic [15:0] hs1,
    input  logic [15:0] hs2,

    // not used yet - kept so this drops in where the old graphics.sv was
    input  logic [8:0]  beats_played,
    input  logic [3:0]  player,
    input  logic        full,
    input  logic        half,
    input  logic        miss,
    input  logic [7:0]  combo,
    input  logic [3:0]   btn,

    // to the VGA connector
    output logic        hsync,
    output logic        vsync,
    output logic [1:0]  vga_r,
    output logic [1:0]  vga_g,
    output logic [1:0]  vga_b
);
    localparam logic [1:0] PLAYING = 2'd3;

    // ---------------- VGA timing ----------------
    logic [9:0] col, row;
    logic       hs_raw, vs_raw, active;

    vga u_vga (.clk(clk), .col(col), .row(row), .hsync(hs_raw), .vsync(vs_raw));
    assign active = (col < 10'd640) && (row < 10'd480);

    wire playing = (game_state == PLAYING);

    // ---------------- gameplay screen (3 cycles) ----------------
    // Arrows spawn from spawn_arrow (not game's correct_arrow, which is the
    // copy delayed 3/4/5 beats for scoring).
    // Only spawn arrows while playing, so none are left over on the
    // screen when a song starts.
    logic [1:0] play_r, play_g, play_b;

    sprite_renderer u_play (
        .clk(clk), .x(col), .y(row), .video_active(active),
        .beat(beat && playing),
        .correct_arrow(spawn_arrow),     // (sprite_renderer's name for it)
<<<<<<< HEAD
        .vga_r(play_r), .vga_g(play_g), .vga_b(play_b),
        .btn(btn)
=======
        .bpm(difficulty),                // arrow speed depends on the BPM
        .vga_r(play_r), .vga_g(play_g), .vga_b(play_b)
>>>>>>> e354c8f64b5159a4311fd35a5257c606c473bbe2
    );

    // ---------------- in-game score, top right (1 cycle) ----------------
    logic score_on;
    score_display #(.X0(10'd508), .Y0(10'd12)) u_score (
        .clk(clk), .x(col), .y(row), .value(score), .on(score_on)
    );

    // ---------------- menu screens (1 cycle) ----------------
    logic [1:0] menu_r, menu_g, menu_b;

    screen_renderer u_menu (
        .clk(clk), .x(col), .y(row), .video_active(active),
        .game_state(game_state), .diff(difficulty), .song(song),
        .score(score), .hs0(hs0), .hs1(hs1), .hs2(hs2),
        .vga_r(menu_r), .vga_g(menu_g), .vga_b(menu_b)
    );

    // ---------------- line everything up at 3 cycles ----------------
    logic [5:0] menu_d2, menu_d3;
    logic       score_d2, score_d3;
    logic       play_d1, play_d2, play_d3;

    always_ff @(posedge clk) begin
        menu_d2  <= {menu_r, menu_g, menu_b};
        menu_d3  <= menu_d2;
        score_d2 <= score_on;
        score_d3 <= score_d2;
        play_d1  <= playing;
        play_d2  <= play_d1;
        play_d3  <= play_d2;
    end

    // ---------------- output (registered: 4 cycles total) ----------------
    localparam logic [5:0] SCORE_COLOR = 6'b000000;   // black

    logic [5:0] play_rgb;
    assign play_rgb = score_d3 ? SCORE_COLOR : {play_r, play_g, play_b};
    // (score_d3 is only 1 inside the visible area, so blanking stays black)

    logic [3:0] hs_pipe = 4'hF, vs_pipe = 4'hF;

    always_ff @(posedge clk) begin
        {vga_r, vga_g, vga_b} <= play_d3 ? play_rgb : menu_d3;
        hs_pipe <= {hs_pipe[2:0], hs_raw};
        vs_pipe <= {vs_pipe[2:0], vs_raw};
    end

    assign hsync = hs_pipe[3];
    assign vsync = vs_pipe[3];
endmodule