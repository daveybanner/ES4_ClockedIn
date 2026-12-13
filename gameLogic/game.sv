module game (
    input  logic        clk,
    input  logic [3:0]  player,        // 1000 left, 0100 up, 0010 down, 0001 right
    input  logic        music_on,      // high while the song is playing (from audio)

    // which screen to draw
    output logic [1:0]  game_state,    // 0 = difficulty menu, 1 = song menu, 2 = playing
    output logic [1:0]  difficulty,    // 0 = 85 BPM, 1 = 100 BPM, 2 = 120 BPM
    output logic [1:0]  song,          // 0-3

    // gameplay
    output logic [3:0]  correct_arrow, // arrow the player should press (0000 = none)
    output logic        beat,          // 1-cycle pulse at the end of each beat
    output logic [8:0]  beats_played,  // how far into the song
    output logic        full,          // 1-cycle pulses on each beat: how the last arrow went
    output logic        half,
    output logic        miss,

    // numbers to display
    output logic [15:0] score,
    output logic [7:0]  combo,
    output logic [15:0] hs0,           // highest score
    output logic [15:0] hs1,
    output logic [15:0] hs2
);
    logic        start_game, game_over;
    logic [25:0] period;

    // the arrows only start once the music does
    // (menu says "play" -> ESP starts the song -> 5 s later music_on goes high)
    logic playing, music_prev, music_start, music_end;
    initial music_prev = 1'b0;
    always_ff @(posedge clk) music_prev <= music_on;

    assign playing     = start_game && music_on;
    assign music_start = start_game &&  music_on && !music_prev;   // 1-cycle pulse
    assign music_end   = start_game && !music_on &&  music_prev;   // 1-cycle pulse

    menu_logic u_menu (
        .clk(clk), .reset(1'b0), .player(player), .game_over(game_over),
        .difficulty(difficulty), .song(song), .start_game(start_game),
        .game_state(game_state)
    );

    beat_counter u_beat (
        .clk(clk), .restart(music_start), .bpm(difficulty), .beat(beat), .period(period)
    );

    // diff = 1 cuts down on repeated arrows (medium and hard)
    ramtopandrandom u_arrows (
        .clk(clk), .diff(difficulty != 2'd0), .start(playing), .beat(beat),
        .outputarrows(correct_arrow)
    );

    hit_logic u_hit (
        .clk(clk), .player(player), .correct_arrow(correct_arrow), .beat(beat),
        .period(period), .full(full), .half(half), .miss(miss)
    );

    // score only resets when a new game starts
    logic start_prev = 1'b0;
    always_ff @(posedge clk) start_prev <= start_game;

    // score stays at 0 while in the menu
    score_counter u_score (
        .clk(clk), .new_game(start_game && !start_prev), 
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );

    initial beats_played = 9'd0;
    always_ff @(posedge clk)
        if (!playing)  beats_played <= 9'd0;
        else if (beat) beats_played <= beats_played + 9'd1;

    // the game ends when the song ends
    assign game_over = music_end;

    // save one cycle after game_over so the last arrow's points are counted
    logic save = 1'b0;
    always_ff @(posedge clk) save <= game_over;

    highscores u_hs (
        .clk(clk), .save(save), .new_score(score), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );
endmodule