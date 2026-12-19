module bufferedarrows (
    input  logic [3:0] inputarrows, //Take the output arrow from ramtop
    input  logic [1:0] bpm,
    input  logic       start,
    input  logic       beat,        // Registered 1-cycle pulse from beat_counter (posedge clk domain)
    input  logic       clk,
    output logic [3:0] correctarrow
);

    logic [3:0] output1 = 4'b0000;
    logic [3:0] output2 = 4'b0000;
    logic [3:0] output3 = 4'b0000;
    logic [3:0] output4 = 4'b0000;


always_ff @(posedge clk) begin
    // clear between games
    if (!start) begin
        output1 <= 4'b0000;
        output2 <= 4'b0000;
        output3 <= 4'b0000;
        output4 <= 4'b0000;
    end
    
    else if (beat) begin
        //Assign values
        output1 <= inputarrows;
        output2 <= output1;
        output3 <= output2;
        output4 <= output3;
    end
end

always_comb begin
    case(bpm)
        2'b00: correctarrow = output3; //85
        2'b01: correctarrow = output3; //100
        2'b10: correctarrow = output4; //120
    default: correctarrow = inputarrows;
    endcase
end


endmodule