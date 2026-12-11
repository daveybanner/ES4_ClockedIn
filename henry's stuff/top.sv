module top (
    input logic btn_left,
    input logic btn_up,
    input logic btn_down,
    input logic btn_right,
    input logic btn_reset
);
    logic clk;
    logic [3:0] player;
    logic [1:0] difficulty, song;
    logic start_game, game_over;
    logic beat;
    logic [25:0] period;
    logic [3:0] correct_arrow;
    logic full, half, miss;
    logic [19:0] score;
    logic [7:0] combo;
    logic [19:0] hs0, hs1, hs2;
 
    assign player = {btn_left, btn_up, btn_down, btn_right};
 
    clock u_clock (.clk(clk));
 
    menu_logic u_menu (
        .clk(clk), .reset(btn_reset), .player(player), .game_over(game_over),
        .difficulty(difficulty), .song(song), .start_game(start_game)
    );
 
    beat_counter u_beat (
        .clk(clk), .bpm(difficulty), .beat(beat), .period(period)
    );
 
    ramtopandrandom u_arrows (
        .clk(clk), .diff(difficulty != 2'd0), .start(start_game), .beat(beat),
        .outputarrows(correct_arrow)
    );
 
    hit_logic u_hit (
        .clk(clk), .player(player), .correct_arrow(correct_arrow), .beat(beat),
        .period(period), .full(full), .half(half), .miss(miss)
    );
 
    // score stays at 0 while in the menu
    score_counter u_score (
        .clk(clk), .new_game(!start_game), .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );
 
    // TODO: game ends after 128 beats, change it to be over once the song is over
    logic [6:0] beats_played = 7'd0;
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