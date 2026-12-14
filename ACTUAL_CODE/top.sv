module top (
    input  logic       clk,          // 12 MHz board clock
    input  logic       btn_left,
    input  logic       btn_up,
    input  logic       btn_down,
    input  logic       btn_right,

    output logic [1:0] vga_r, vga_g, vga_b,
    output logic       hsync, vsync
);
    // ---------------- clock ----------------
    logic pix_clk;

    mypll u_pll (
        .clock_in  (clk),
        .clock_out (pix_clk),
        .locked    ()
    );

    // ---------------- game ----------------
    logic [3:0]  player;
    logic [1:0]  game_state, difficulty, song;
    logic        start_game;
    logic [3:0]  spawn_arrow, correct_arrow;
    logic        beat;
    logic [25:0] period;
    logic [8:0]  beats_played;
    logic        full, half, miss;
    logic [15:0] score, hs0, hs1, hs2;
    logic [7:0]  combo;

    game u_game (
        .clk(pix_clk),
        .btn_left(btn_left), .btn_up(btn_up), .btn_down(btn_down), .btn_right(btn_right),
        // .music_on(music_on),        // add back with the ESP

        .player(player), .game_state(game_state),
        .difficulty(difficulty), .song(song), .start_game(start_game),

        .spawn_arrow(spawn_arrow), .correct_arrow(correct_arrow),
        .beat(beat), .period(period), .beats_played(beats_played),
        .full(full), .half(half), .miss(miss),

        .score(score), .combo(combo), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );

    // ---------------- graphics ----------------
    graphics u_gfx (
        .clk(pix_clk),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .spawn_arrow(spawn_arrow), .beat(beat),
        .score(score), .hs0(hs0), .hs1(hs1), .hs2(hs2),
        .beats_played(beats_played), .player(player),
        .full(full), .half(half), .miss(miss), .combo(combo),
        .hsync(hsync), .vsync(vsync),
        .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b),
        .btn({btn_left, btn_up, btn_down, btn_right})
    );
endmodule