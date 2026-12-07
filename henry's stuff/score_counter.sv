module score_counter (
  input logic clk,
  input logic new_game, // pulses when a new game starts, resets score to 0
  input logic full,
  input logic half,
  input logic miss,
  output logic [19:0] score,
  output logic [7:0]  combo // how many arrows in a row have you gotten
);
  // score and combo initially start at 0
  initial score = 20'd0;
  initial combo = 8'd0;
 
  always_ff @(posedge clk)
    // if new game started, reset score
    if (new_game) begin
      score <= 20'd0;
      combo <= 8'd0;
    // if full score, add 100 points and add 1 to combo
    end else if (full) begin
      score <= score + 20'd100;
      combo <= combo + 8'd1;
    // add 50 points if half points
    end else if (half) begin
      score <= score + 20'd50;
      combo <= combo + 8'd1;
    // end combo and add no points if a miss
    end else if (miss)
      combo <= 8'd0;
endmodule