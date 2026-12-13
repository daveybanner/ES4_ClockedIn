module score_counter (
  input logic clk,
  input logic new_game, // resets score to 0
  input logic full,     // +10
  input logic half,     // +5
  input logic miss,
  output logic [15:0] score, // 4 BCD digits, 0000-9999
  output logic [7:0]  combo  // how many arrows in a row have you gotten
);
  initial score = 16'd0;
  initial combo = 8'd0;

  logic [3:0] d3, d2, d1, d0;
  assign {d3, d2, d1, d0} = score;

  logic [15:0] plus10;
  always_comb begin
    plus10 = score;
    if (d1 != 4'd9)      plus10[7:4]  = d1 + 4'd1;
    else begin
      plus10[7:4] = 4'd0;
      if (d2 != 4'd9)    plus10[11:8] = d2 + 4'd1;
      else begin
        plus10[11:8]  = 4'd0;
        plus10[15:12] = (d3 == 4'd9) ? 4'd9 : d3 + 4'd1; 
      end
    end
  end

  logic [15:0] plus5;
  always_comb begin
    if (d0 == 4'd0) plus5 = {score[15:4], 4'd5};
    else            plus5 = {plus10[15:4], 4'd0};
  end

  always_ff @(posedge clk)
    if (new_game) begin
      score <= 16'd0;
      combo <= 8'd0;
    end else if (full) begin
      score <= plus10;
      combo <= combo + 8'd1;
    end else if (half) begin
      score <= plus5;
      combo <= combo + 8'd1;
    end else if (miss)
      combo <= 8'd0;
endmodule