module ESP_interface (
    // From Menu -> ESP
    input logic [1:0] diff_in,
    output logic [1:0] diff_to_ESP,
    input logic [1:0] song_selected,
    output logic [1:0] song_to_ESP,
    input logic user_started_game,
    output logic start_playing_song,

    // From ESP -> Game Logic
    input logic ESP_beat_started,
    output logic start_arrows
);

    always_comb begin
        diff_to_ESP = diff_in;
        song_to_ESP = song_selected;
        start_playing_song = user_started_game;
        start_arrows = ESP_beat_started;
    end
endmodule

