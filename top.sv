module top (
    // arrow buttons
    input  logic       btn_left,
    input  logic       btn_up,
    input  logic       btn_down,
    input  logic       btn_right,

    // VGA
    output logic       hsync,
    output logic       vsync,
    output logic [5:0] rgb,

    // ESP
    output logic       start_playing,
    output logic [1:0] song_sel,
    output logic [1:0] diff_out,
    input  logic       beat_started
);
    logic clk;
    clock u_clock (.clk(clk));

    // buttons
    logic [3:0] player;

    buttons u_buttons (
        .clk(clk),
        .btn_left(btn_left), .btn_up(btn_up), .btn_down(btn_down), .btn_right(btn_right),
        .player(player)
    );

    // game 
    logic [1:0]  game_state, difficulty, song;
    logic        music_on;
    logic [3:0]  correct_arrow;
    logic        beat, full, half, miss;
    logic [8:0]  beats_played;
    logic [19:0] score, hs0, hs1, hs2;
    logic [7:0]  combo;

    game u_game (
        .clk(clk), .player(player), .music_on(music_on),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .correct_arrow(correct_arrow), .beat(beat), .beats_played(beats_played),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );

    // graphics 
    graphics u_graphics (
        .clk(clk),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .correct_arrow(correct_arrow), .beat(beat), .beats_played(beats_played),
        .player(player), .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo), .hs0(hs0), .hs1(hs1), .hs2(hs2),
        .hsync(hsync), .vsync(vsync), .rgb(rgb)
    );

    // audio
    audio u_audio (
        .clk(clk),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .start_playing(start_playing), .song_sel(song_sel), .diff_out(diff_out),
        .beat_started(beat_started), .music_on(music_on)
    );
endmodule