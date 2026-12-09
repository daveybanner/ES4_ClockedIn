module controller_counter (
  input logic clk, rst,
  output logic NESclk,
  output logic [10:0] NEScount
);
  logic [19:0] count;
  
  always_ff @(posedge clk) begin
    if (!rst) begin
        count <= 20'd0;
    end else begin
        count <= count + 1'b1;
    end
  end
  
  assign NESclk = count[8];
  assign NEScount = count[19:9];
  
endmodule