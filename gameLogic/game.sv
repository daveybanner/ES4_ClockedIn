Game
 · SV
// game.sv
// All the game logic. Takes the clock and the 4 arrow buttons, and outputs
// everything the screen renderer needs.
 
module game (
    input  logic        clk,
    input  logic [3:0]  player, // 1000 left, 0100 up, 0010 down, 0001 right
 
    output logic [1:0]  game_state, // 0 = diff menu, 1 = song menu, 2 = playing
    output logic [1:0]  difficulty, // 0 = 85 BPM, 1 = 100 BPM, 2 = 120 BPM
    output logic [1:0]  song, // 0-3
 
    output logic [3:0]  correct_arrow,
    output logic        beat,
    output logic [6:0]  beats_played,  // how far into the song (0-127)
    output logic        full,
    output logic        half,
    output logic        miss,
 
    output logic [19:0] score,
    output logic [7:0]  combo,
    output logic [19:0] hs0,
    output logic [19:0] hs1,
    output logic [19:0] hs2
);
    logic  start_game, game_over;
    logic [25:0] period;
 
    menu_logic u_menu (
        .clk(clk), .reset(1'b0), .player(player), .game_over(game_over),
        .difficulty(difficulty), .song(song), .start_game(start_game),
        .game_state(game_state)
    );
 
    beat_counter u_beat (
        .clk(clk), .bpm(difficulty), .beat(beat), .period(period)
    );
 
    // diff = 1 cuts down on repeated arrows (medium and hard)
    ramtopandrandom u_arrows (
        .clk(clk), .diff(difficulty != 2'd0), .start(start_game), .beat(beat),
        .outputarrows(correct_arrow)
    );
 
    hit_logic u_hit (
        .clk(clk), .player(player), .correct_arrow(correct_arrow), .beat(beat),
        .period(period), .full(full), .half(half), .miss(miss)
    );
 
    score_counter u_score (
        .clk(clk), .new_game(!start_game), .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );
 
    initial beats_played = 7'd0;
    always_ff @(posedge clk)
        if (!start_game) beats_played <= 7'd0;
        else if (beat)   beats_played <= beats_played + 7'd1;
 
    assign game_over = start_game && beat && (beats_played == 7'd127);
 
    // save one cycle after game_over so the last arrow's points are counted
    logic save = 1'b0;
    always_ff @(posedge clk) save <= game_over;
 
    highscores u_hs (
        .clk(clk), .save(save), .new_score(score), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );
endmodule