// ramtop.sv
// ES4
// By: Ellis Verminski
// Purpose: Generate arrows via random_gen, buffer non-skipped arrows into RAM
// before gameplay (!start), and step outputarrows on synchronous beat pulses
// during gameplay (start == 1).

module ramtopandrandom (
    input  logic       diff,        // Enables rejection of repeated answers
    input  logic       start,
    input  logic       beat,        // Registered 1-cycle pulse from beat_counter (posedge clk domain)
    input  logic       clk,
    output logic [3:0] outputarrows
);
    logic [3:0] gen_arrows;
    logic       gen_skip;
    logic [8:0] w_ptr = 9'd0;
    logic [8:0] r_ptr = 9'd0;
    logic [3:0] ram_r_data;
    logic       we;
    logic       active_play = 1'b0;

    //Random gen module feeds in arrows and skip gen_skip for writing.
    random_gen u_random_gen (
        .clk    (clk),
        .start  (start),
        .diff   (diff),
        .arrows (gen_arrows),
        .skip   (gen_skip)
    );

    // Only write while not in gameplay (!start) and random_gen does not skip (!gen_skip)
    assign we = (!start) && (!gen_skip);

    // Set outputarrows to 4'b0000 outside active gameplay
    assign outputarrows = (start && active_play) ? ram_r_data : 4'b0000;

    always_ff @(posedge clk) begin
        //Checks if start is disabled and if so resets read variables to intial values.
        if (!start) begin
            r_ptr       <= 9'd0;
            active_play <= 1'b0;
            //If writing is enabled it begins to increase address each clk edge.
            if (we) begin
                w_ptr <= w_ptr + 9'd1;
            end
        //Begining of start logic (once the game is currently being played)
        end else begin
            w_ptr <= 9'd0; //resets write address
            if (beat) begin
                //Checks for active play so that the first output lines up with a beat
                if (!active_play) begin
                    active_play <= 1'b1;
                    r_ptr       <= 9'd0;
                //Otherwise begins to update adress everysingle beat
                end else begin
                    r_ptr <= r_ptr + 9'd1;
                end
            end
        end
    end


    ramdp #(
        .WORD_SIZE(4),
        .N_WORDS(512),
        .ADDR_WIDTH(9)
    ) looper_ram (
        .clk      (clk),
        .r_addr   (r_ptr),
        .r_data   (ram_r_data),
        .w_addr   (w_ptr),
        .w_data   (gen_arrows),
        .w_enable (we)
    );
endmodule