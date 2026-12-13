module bufferedarrows (
    input  logic [3:0] inputarrows, //Take the output arrow from ramtop
    input  logic [1:0] bmp,
    input  logic       beat,        // Registered 1-cycle pulse from beat_counter (posedge clk domain)
    input  logic       clk,
    output logic [3:0] correctarrow
);

logic [2:0] counter = 0;

always_ff @(posedge clk) {
    if (beat) begin
        //Assign values
        output1 <= inputarrows;
        output2 <= output1;
        output3 <= output2;
        output4 <= output3;
    end
}

always_comb begin
    case(bmp)
    00: correctarrow = output2; //85
    01: correctarrow = output3; //100
    10: correctarrow = output4; //120
    defaultcase correctarrow = inputarrows;
    endcase

end


endmodule