module top (
    input  logic       btn_left,
    input  logic       btn_up,
    input  logic       btn_down,
    input  logic       btn_right,
 
    output logic [1:0] led_state,      // 00 difficulty menu, 01 song menu, 10 playing
    output logic [1:0] led_difficulty, // 00 easy, 01 medium, 10 hard
    output logic [1:0] led_song,       // 00-11
    output logic [3:0] led_arrow,      // arrow to press: left, up, down, right
    output logic [2:0] led_result,     // last arrow: 100 full, 010 half, 001 miss
);
    logic clk;
    clock u_clock (.clk(clk));

    // reads button presses every 10 ms to prevent bouncing
    logic [17:0] tick = 18'd0;
    logic [3:0]  buttons = 4'b0000;

    always_ff @(posedge clk) begin
        tick <= tick + 18'd1;
        if (tick == 18'd0)
            buttons <= {btn_left, btn_up, btn_down, btn_right};
    end

    logic [1:0]  game_state, difficulty, song;
    logic [3:0]  correct_arrow;
    logic        beat, full, half, miss;
    logic [6:0]  beats_played;
    logic [19:0] score, hs0, hs1, hs2;
    logic [7:0]  combo;
 
    game u_game (
        .clk(clk), .player(buttons),
        .game_state(game_state), .difficulty(difficulty), .song(song),
        .correct_arrow(correct_arrow), .beat(beat), .beats_played(beats_played),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo), .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );
 
    // beat, full, half and miss are only high for 1 clock cycle, too fast to
    // see on an LED, so hold them until the next beat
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