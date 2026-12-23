module score_counter (
  input logic clk,
  input logic new_game, // resets score to 0
  input logic full,     // +10
  input logic half,     // +5
  input logic miss,
  output logic [15:0] score, // 4 BCD digits, 0000-9999
);
  initial score = 16'd0;

  logic [3:0] d3, d2, d1, d0;
  assign {d3, d2, d1, d0} = score;

  logic [15:0] plus10;
  // adding logic for base 10 addition
  always_comb begin
    plus10 = score;
    // if second digit isn't 9, just add one
    if (d1 != 4'd9) begin
      plus10[7:4]  = d1 + 4'd1;
    // if second digit is 9, make second digit 0 and compare third digit
    end else begin
      plus10[7:4] = 4'd0;
      // if third digit isn't 9, just add one
      if (d2 != 4'd9) begin
        plus10[11:8] = d2 + 4'd1;
      // if it is 9, add one to fourth digit (can't go higher than 4th)
      end else begin
        plus10[11:8]  = 4'd0;
        plus10[15:12] = (d3 == 4'd9) ? 4'd9 : d3 + 4'd1; 
      end
    end
  end

  logic [15:0] plus5;
  always_comb begin
    // if first digit is 0, add 5 to it
    if (d0 == 4'd0) begin 
      plus5 = {score[15:4], 4'd5};
    // else, use plus10 logic
    end else begin
      plus5 = {plus10[15:4], 4'd0};
    end
  end

  always_ff @(posedge clk)
    // new game resets score
    if (new_game) begin
      score <= 16'd0;
    // full points 
    end else if (full) begin
      score <= plus10;
    // half points
    end else if (half) begin
      score <= plus5;
    end
endmodule