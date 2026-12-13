module bufferedarrows (
    input  logic [3:0] inputarrows, //Take the output arrow from ramtop
    input  logic       beat,        // Registered 1-cycle pulse from beat_counter (posedge clk domain)
    input  logic       clk,
    output logic [3:0] output1,
    output logic [3:0] output2,
    output logic [3:0] output3,
    output logic [3:0] output4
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


endmodule