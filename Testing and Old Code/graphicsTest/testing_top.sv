module testing_top (
    input  wire clk,
    input  logic btn_left,
    input  logic btn_up,
    input  logic btn_down,
    input  logic btn_right,
    output logic [1:0] vga_r, vga_g, vga_b,
    output logic hsync, vsync,
    output logic pll_test
);
    logic pix_clk;

    mypll pll_inst (
        .clock_in  (clk),
        .clock_out (pix_clk),
        .locked    ()
    );

    assign pll_test = pix_clk;

    logic [1:0] r, g, b;
    logic hs_raw, vs_raw;
    logic [3:0] hs_pipe, vs_pipe;

    always_ff @(posedge pix_clk) begin
        vga_r <= r;  vga_g <= g;  vga_b <= b;
        hs_pipe <= {hs_pipe[2:0], hs_raw};
        vs_pipe <= {vs_pipe[2:0], vs_raw};
    end

    assign hsync = hs_pipe[3];
    assign vsync = vs_pipe[3];

    logic [9:0] row, col;
   
    vga vga_inst(
        .clk (pix_clk),
        .col (col),
        .row (row),
        .hsync (hs_raw),
        .vsync (vs_raw)
    );

    // Visible area of a 640x480 frame
    logic active;
    assign active = (col < 10'd640) && (row < 10'd480);

    // ---------- buttons ----------
    logic [3:0] player;   // 1000 left, 0100 up, 0010 down, 0001 right

    buttons u_buttons (
        .clk(pix_clk),
        .btn_left(btn_left), .btn_up(btn_up), .btn_down(btn_down), .btn_right(btn_right),
        .player(player)
    );

    // ---------- menu ----------
    logic [1:0] game_state, difficulty, song;
    logic       start_game;

    menu_logic u_menu (
        .clk(pix_clk), .reset(1'b0), .player(player),
        .game_over(game_state == 2'd3),   // no game yet: go straight back to the menu
        .difficulty(difficulty), .song(song),
        .start_game(start_game), .game_state(game_state)
    );

    // ---------- screens ----------
    screen_renderer screens (
        .clk(pix_clk),
        .x(col), .y(row),
        .video_active(active),
        .game_state(game_state),
        .diff(difficulty),
        .song(song),
        .vga_r(r), .vga_g(g), .vga_b(b),
        .score(16'h0485), .hs0(16'h5230), .hs1(16'h1975), .hs2(16'h0485)
    );


endmodule