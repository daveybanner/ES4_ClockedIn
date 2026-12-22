module shift_reg(
    input logic clk, rst, inp,
    output logic [7:0] q
);

logic [15:0] count;
logic [7:0] shifting_reg;
always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        shifting_reg <= 8'd0;
        count <= 16'd0;
    end else if (count[3] == 1'b1) begin
        q <= ~shifting_reg;
    end else begin
        shifting_reg = {shifting_reg[6:0], inp};
        count <= count + 1;
    end

end

endmodule