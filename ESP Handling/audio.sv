module audio (
    input  logic       clk,
    input  logic [1:0] game_state,     // 0 = difficulty menu, 1 = song menu, 2 = playing
    input  logic [1:0] difficulty,
    input  logic [1:0] song,

    // ESP pins
    output logic       start_playing,
    output logic [1:0] song_sel,
    output logic [1:0] diff_out,
    input  logic       beat_started,

    // to game
    output logic       music_on
);
    initial begin
        start_playing = 1'b0;
        song_sel      = 2'd0;
        diff_out      = 2'd0;
    end

    always_ff @(posedge clk) begin
        start_playing <= (game_state == 2'd2);
        song_sel      <= song;
        diff_out      <= difficulty;
    end

    logic sync0 = 1'b0, sync1 = 1'b0;
    always_ff @(posedge clk) begin
        sync0 <= beat_started;
        sync1 <= sync0;
    end
    assign music_on = sync1;
endmodule