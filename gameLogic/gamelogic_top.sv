module gamelogic_top (
    input  logic       btn_left,
    input  logic       btn_up,
    input  logic       btn_down,
    input  logic       btn_right,

    output logic [1:0] led_state,
    output logic [1:0] led_difficulty,
    output logic [1:0] led_song,
    output logic [3:0] led_arrow,
    output logic [2:0] led_result,

);
    logic clk;
    clock u_clock (.clk(clk));

    // ---------------- buttons ----------------
    logic [3:0] player;

    buttons u_buttons (
        .clk(clk),
        .btn_left(btn_left), .btn_up(btn_up), .btn_down(btn_down), .btn_right(btn_right),
        .player(player)
    );

    // ---------------- game ----------------
    logic [1:0]  game_state, difficulty, song;
    logic [3:0]  correct_arrow;
    logic        beat, full, half, miss;
    logic [8:0]  beats_played;
    logic        music_on;
    logic [19:0] score, hs0, hs1, hs2;
    logic [7:0]  combo;

    game u_game (
        .clk(clk), .player(player), .music_on(music_on),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .correct_arrow(correct_arrow), .beat(beat), .beats_played(beats_played),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );

    // ---------------- fake music ----------------
    // no ESP in this test, so pretend each song starts right away and
    // lasts 128 beats
    logic       was_playing = 1'b0;
    logic [6:0] fake_beats  = 7'd0;
    logic       fake_music  = 1'b0;

    always_ff @(posedge clk) begin
        was_playing <= (game_state == 2'd3);
        if (game_state == 2'd3 && !was_playing) begin
            fake_music <= 1'b1;
            fake_beats <= 7'd0;
        end else if (fake_music && beat) begin
            fake_beats <= fake_beats + 7'd1;
            if (fake_beats == 7'd127) fake_music <= 1'b0;
        end
    end
    assign music_on = fake_music;

    // ---------------- LEDs ----------------
    // beat, full, half and miss are only high for 1 clock cycle, too fast
    // to see, so hold them on the LEDs until the next one
    initial led_beat   = 1'b0;
    initial led_result = 3'b000;
    always_ff @(posedge clk) begin
        if (beat)
            led_beat <= ~led_beat;
        if (full || half || miss)
            led_result <= {full, half, miss};
    end

    assign led_state      = game_state;
    assign led_difficulty = difficulty;
    assign led_song       = song;
    assign led_arrow      = correct_arrow;
    assign led_combo      = combo[3:0];
endmodule