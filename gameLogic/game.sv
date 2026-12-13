module game (
    input  logic        clk,
    input  logic        btn_left,
    input  logic        btn_up,
    input  logic        btn_down,
    input  logic        btn_right,
    input  logic        music_on,

    // menus
    output logic [3:0]  player,
    output logic [1:0]  game_state, // 0 = menu, 1 = diff, 2 = song, 3 = playing
    output logic [1:0]  difficulty, // 0 = 85 BPM, 1 = 100 BPM, 2 = 120 BPM
    output logic [1:0]  song,
    output logic        start_game,

    // gameplay
    output logic [3:0]  correct_arrow, // arrow to hit on the next beat (0000 = none)
    output logic        beat,          // 1-cycle pulse on each beat
    output logic [25:0] period,        // clock cycles per beat
    output logic [8:0]  beats_played,  // how far into the song
    output logic        full,          // 1-cycle pulses when an arrow is scored
    output logic        half,
    output logic        miss,

    // numbers to display (4 BCD digits each)
    output logic [15:0] score,
    output logic [7:0]  combo,
    output logic [15:0] hs0,           // highest score
    output logic [15:0] hs1,
    output logic [15:0] hs2
);
    // ---------------- buttons ----------------
    buttons u_buttons (
        .clk(clk),
        .btn_left(btn_left), .btn_up(btn_up), .btn_down(btn_down), .btn_right(btn_right),
        .player(player)
    );

    // ---------------- menu ----------------
    logic game_over;

    menu_logic u_menu (
        .clk(clk), .reset(1'b0), .player(player), .game_over(game_over),
        .difficulty(difficulty), .song(song), .start_game(start_game),
        .game_state(game_state)
    );

    // ----------------  music ----------------
    // menu says play -> ESP starts the song -> 5 s later music_on goes high
    logic playing, music_prev = 1'b0, music_start, music_end;
    always_ff @(posedge clk) music_prev <= music_on;

    assign playing     = start_game && music_on;
    assign music_start = start_game &&  music_on && !music_prev;   // 1-cycle pulse
    assign music_end   = start_game && !music_on &&  music_prev;   // 1-cycle pulse

    // the game ends when the song ends
    assign game_over = music_end;

    // ---------------- beats ----------------
    // restart lines the beats up with the music
    beat_counter u_beat (
        .clk(clk), .restart(music_start), .bpm(difficulty),
        .beat(beat), .period(period)
    );

    initial beats_played = 9'd0;
    always_ff @(posedge clk)
        if (!playing)  beats_played <= 9'd0;
        else if (beat) beats_played <= beats_played + 9'd1;

    // ---------------- arrows ----------------
    // fills its memory with random arrows in the menus, plays one per beat
    ramtopandrandom u_arrows (
        .clk(clk), .diff(difficulty != 2'd0), .start(playing), .beat(beat),
        .outputarrows(correct_arrow)
    );

    // ---------------- hits and score ----------------
    hit_logic u_hit (
        .clk(clk), .player(player), .correct_arrow(correct_arrow), .beat(beat),
        .period(period), .full(full), .half(half), .miss(miss)
    );

    // score resets when a new game starts, and stays on screen after it ends
    logic start_prev = 1'b0;
    always_ff @(posedge clk) start_prev <= start_game;

    score_counter u_score (
        .clk(clk), .new_game(start_game && !start_prev),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );

    // save one cycle after game_over so the last arrow's points are counted
    logic save = 1'b0;
    always_ff @(posedge clk) save <= game_over;

    highscores u_hs (
        .clk(clk), .save(save), .new_score(score), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );
endmodule