module game (
    input  logic        clk,           // 25.125 MHz from the PLL
    input  logic        btn_left,      // raw buttons from the pins
    input  logic        btn_up,
    input  logic        btn_down,
    input  logic        btn_right,
    input  logic        music_on,      // high while the song is playing (from the ESP)

    // menus
    output logic [3:0]  player,        // cleaned-up buttons: 1000 left, 0100 up, 0010 down, 0001 right
    output logic [1:0]  game_state,    // 0 = main menu, 1 = difficulty, 2 = song, 3 = playing
    output logic [1:0]  difficulty,    // 0 = 85 BPM, 1 = 100 BPM, 2 = 120 BPM
    output logic [1:0]  song,          // 0-3
    output logic        start_game,    // high in the playing state (tell the ESP to play)

    // gameplay
    output logic [3:0]  spawn_arrow,   // arrow to spawn at the bottom of the screen now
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

    // ---------------- waiting for the music ----------------
    // music_on from the ESP: high for the whole song, low when it's done
    logic m0 = 1'b0, m1 = 1'b0, m1_prev = 1'b0;
    always_ff @(posedge clk) begin
        m0 <= music_on;
        m1 <= m0;
        m1_prev <= m1;
    end

    logic music_started = 1'b0, started_prev = 1'b0;
    always_ff @(posedge clk) begin
        if (!start_game) music_started <= 1'b0;
        else if (m1)     music_started <= 1'b1;
        started_prev <= music_started;
    end

    logic playing, music_start;
    assign playing     = start_game && music_started;
    assign music_start = music_started && !started_prev;   // music began: 1-cycle pulse
    assign game_over   = playing && m1_prev && !m1;        // music ended: 1-cycle puls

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
        .outputarrows(spawn_arrow)
    );

    // arrows take 3 / 4 / 5 beats to reach the outline, so score a delayed copy
    bufferedarrows u_buffer (
        .inputarrows(spawn_arrow), .bpm(difficulty), .start(playing), .beat(beat),
        .clk(clk), .correctarrow(correct_arrow)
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