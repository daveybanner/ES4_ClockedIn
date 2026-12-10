module random_gen (
    input logic clk,
    input logic start,
    input logic diff,
    output logic [3:0] arrows
);
    logic [31:0] truncate; //Will truncate 32-bit output to 2 bit for arrows.
    logic [31:0] weight; //Weight LFSR output for repeated outputs
    logic [1:0] curr_direction; //00=down, 01=right, 10=left, 11=up
    logic [1:0] prev_direction;
    logic just_start, prev_start;

    assign just_start = !prev_start & start; //check for start edge

    always_ff @(posedge clk) begin
        prev_start <= start; //Assign for figuring out edge when start begins
        if (start) begin
            prev_direction <= curr_direction;

            //Find next move

            //Check if truncated lfsr equals prev_direction
            if (truncate[1:0] == prev_direction[1:0]) begin
                if (weight > 32'h7FFF_FFFF) begin //50% of outputs
                    curr_direction <= truncate[1:0];
                end
            end else curr_direction <= truncate[1:0];
        end
    end

    //Arrow Encodings
    always_comb begin
        case(curr_direction)
        2'b00: arrows = 4'b0010; // 0010 = down
        2'b01: arrows = 4'b0001; // 0001 = right
        2'b10: arrows = 4'b1000; // 1000 = left
        2'b11: arrows = 4'b0100; // 0100 = up
        endcase
    end



    

    lfsr32 #(
        .SEED(32'hABF2_0001)
    ) truncated_lfsr (
        .clk(clk),
        .rst_n(1'b1),
        .enable(start),
        .q(truncate)
    );

    //Weight repeated answers as a 50% chance of being acceppted otherwise skip.
    lfsr32 #(
        .SEED(32'hFBF2_0001)
    ) weighted_lfsr (
        .clk(clk),
        .rst_n(1'b1),
        .enable(start),
        .q(weight)
    );



endmodule



module lfsr32 (
    parameter logic [31:0] SEED = 32'hACE1_0001 //Default Seed
) (
    input logic clk,
    input logic rst_n,
    input logic enable,
    output logic [31:0] q
);
    logic [31:0] lfsr;
    logic feedback;

    assign feedback = lfsr[31] ^ lfsr[21] ^lfsr[1] ^ lfsr[0];

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            lfsr <= (SEED != 32'd0) ? SEED : 32'h0000_0001;
        end else if (enable) begin
            lfsr <= {lfsr[30:0], feedback};
        end
    
    end
assign q = lfsr;

endmodule