module menu_logic (
input  logic clk,
    input  logic reset,
    input  logic [3:0] player, // 1000 left, 0100 up, 0010 down, 0001 right
    input  logic game_over,  // high when the song ends, go back to menu
    output logic [1:0] difficulty,  // 0 = 85 BPM, 1 = 100 BPM, 2 = 120 BPM
    output logic [1:0] song,        // 0-3
    output logic start_game,  // high while the game is running
    output logic [1:0] game_state  // 0 = main menu, 1 = diff menu, 2 = song 
                                   // menu, 3 = playing

);

    typedef enum logic [1:0] {
        MAIN_MENU,
        DIFF_SELECT,
        SONG_SELECT,
        PLAYING
    } state_t;

    state_t state = MAIN_MENU;
    initial begin
        difficulty = 2'd0;
        song       = 2'd0;
    end

    // check to make sure only one action is made on one button press
    logic [3:0] player_prev = 4'b0000;
    logic [3:0] pressed;

    assign pressed = player & ~player_prev;

    logic left_p, up_p, down_p, right_p;
    assign left_p  = pressed[3];
    assign up_p    = pressed[2];
    assign down_p  = pressed[1];
    assign right_p = pressed[0];

    // Menu state machine
    always_ff @(posedge clk) begin
        if (reset) begin
            state       <= MAIN_MENU;
            difficulty  <= 2'd0;
            song        <= 2'd0;
            player_prev <= 4'b0000;
        end else begin
            player_prev <= player;

        case (state)
            MAIN_MENU: begin
                if (right_p) state <= DIFF_SELECT;
            end
            DIFF_SELECT: begin
                if (down_p && difficulty != 2) difficulty <= difficulty + 1;
                if (up_p  && difficulty != 0) difficulty <= difficulty - 1;
                if (right_p) state <= SONG_SELECT;
                if (left_p) state <= MAIN_MENU;
            end

            SONG_SELECT: begin
                if (down_p && song != 3) song  <= song + 1;
                if (up_p && song != 0)  song  <= song - 1;
                if (right_p) state <= PLAYING;
                if (left_p) state <= DIFF_SELECT;
            end

            PLAYING: begin
                if (game_over) state <= MAIN_MENU;
            end

            default: state <= MAIN_MENU;
        endcase
        end
    end

    assign start_game = (state == PLAYING);
    assign game_state = state;

endmodule