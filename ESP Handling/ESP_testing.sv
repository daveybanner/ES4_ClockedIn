module ESP_test (
    input logic [1:0] diff_in,
    output logic [1:0] diff_out,
    output logic [1:0] song_sel,
    output logic start_playing,
    input logic beat_started,
    output logic start_game
);

    initial begin
        song_sel = 2'b00;
        start_playing = 1'b1;
    end

    assign diff_out = diff_in;
    assign start_game = beat_started;
endmodule

