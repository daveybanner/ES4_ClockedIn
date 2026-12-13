// ramtop.sv
// Purpose: Buffer accepted arrows into RAM before gameplay (!start),
// and step outputarrows cleanly on synchronous beat pulses during gameplay (start == 1).

module ramtop (
    input  logic [3:0] inputarrows,
    input  logic       skip,
    input  logic       start,
    input  logic       beat,        // Registered 1-cycle pulse from beat_counter (posedge clk domain)
    input  logic       clk,
    output logic [3:0] outputarrows
);
    logic [8:0] w_ptr = 9'd0;
    logic [8:0] r_ptr = 9'd0;
    logic [3:0] ram_r_data;
    logic       we;
    logic       active_play = 1'b0;

    // Only write while not in gameplay (!start) and not skipping (!skip)
    assign we = (!start) && (!skip);

    // Mask outputarrows to 4'b0000 outside active gameplay
    assign outputarrows = (start && active_play) ? ram_r_data : 4'b0000;

    always_ff @(posedge clk) begin
        if (!start) begin
            r_ptr       <= 9'd0;
            active_play <= 1'b0;
            if (we) begin
                w_ptr <= w_ptr + 9'd1;
            end
        end else begin
            w_ptr <= 9'd0;
            if (beat) begin
                if (!active_play) begin
                    active_play <= 1'b1;
                    r_ptr       <= 9'd0;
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
        .w_data   (inputarrows),
        .w_enable (we)
    );
endmodule