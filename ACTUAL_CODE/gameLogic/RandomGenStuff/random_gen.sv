// random_gen.sv
// ES4
// By: Ellis Verminski
// Purpose: Randomly output a 4-bit one-hot signal for arrow direction
// to be written to RAM before gameplay begins.

module random_gen (
    input  logic       clk,
    input  logic       start,
    input  logic       diff, //Enables skiping repeat chances
    output logic [3:0] arrows,
    output logic       skip = 1'b0
);
    logic [31:0] truncate;
    logic [31:0] weight;
    logic [1:0]  curr_direction = 2'b11; // 00=down, 01=right, 10=left, 11=up
    logic [1:0]  prev_direction = 2'b00;
    logic        repeat_match;
    logic        reject_repeat;

    logic [31:0] captured_truncate;
    logic [31:0] captured_weight;
    logic start_d = 1'b0;

    always_ff @(posedge clk) begin
        start_d <= start;

        if (start && !start_d) begin
            captured_truncate <= truncate;
            captured_weight   <= weight;
        end
    end

    
    always_comb begin
        repeat_match  = (truncate[1:0] == curr_direction);
        //Check if the weight will accept the repeat
        reject_repeat = diff && repeat_match && (weight <= 32'h7FFF_FFFF);

        //Convert two bit outputs to one hot 4 bit encodings.
        case (curr_direction)
            2'b00:   arrows = 4'b0010; // down
            2'b01:   arrows = 4'b0001; // right
            2'b10:   arrows = 4'b1000; // left
            2'b11:   arrows = 4'b0100; // up
            default: arrows = 4'b0100;
        endcase
    end

    //Logic for skipping repeats
    always_ff @(posedge clk) begin
        if (!start) begin
            if (reject_repeat) begin
                skip <= 1'b1; //Sets skip high which will send a signal out for disabling writing.
            end else begin
                skip           <= 1'b0; //Reset skip to false to reanable writing

                //Update direction and prev directoin.
                prev_direction <= curr_direction;
                curr_direction <= truncate[1:0];
            end
        end else begin
            skip <= 1'b1;
        end
    end


    //Instantiate LFSR modules
    lfsr32 #(
        .SEED(32'hABF2_0001)
    ) truncated_lfsr (
        .clk(clk),
        .rst_n(1'b1),
        .enable(!start),
        .q(truncate)
    );

    lfsr32 #(
        .SEED(32'hFBF2_0001)
    ) weighted_lfsr (
        .clk(clk),
        .rst_n(1'b1),
        .enable(!start),
        .q(weight)
    );
endmodule


//LFSR module
module lfsr32 #(
    parameter logic [31:0] SEED = 32'hACE1_0001 //Selects starting value of LFSR
) (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        enable,
    output logic [31:0] q
);
    logic [31:0] lfsr = (SEED != 32'd0) ? SEED : 32'h0000_0001;
    logic        feedback;

    //Taps the register chain for the XOR gate
    assign feedback = lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0];


    always_ff @(posedge clk) begin
        if (!rst_n) begin
            lfsr <= (SEED != 32'd0) ? SEED : 32'h0000_0001;
        end else if (enable) begin
            lfsr <= {lfsr[30:0], feedback}; // Shifts the values
        end
    end

    assign q = lfsr;
endmodule