module highscores (
  input logic clk,
  input logic save, // pulse at game over
  input logic [15:0] new_score,
  output logic [15:0] hs0, // highest score
  output logic [15:0] hs1,
  output logic [15:0] hs2
);
  // high scores are initially 0
  initial begin
    hs0 = 16'd0;
    hs1 = 16'd0;
    hs2 = 16'd0;
  end
 
  always_ff @(posedge clk)
    // if game over, look at score and compare to high scores
    if (save) begin
      // if the highest score, move 1st to 2nd, 2nd to 3rd
      if (new_score > hs0) begin
        hs2 <= hs1;
        hs1 <= hs0;
        hs0 <= new_score;
      // if second highest score, move 2nd to 3rd
      end else if (new_score > hs1) begin
        hs2 <= hs1;
        hs1 <= new_score;
      // if third highest score, add to bottom 
      end else if (new_score > hs2)
        hs2 <= new_score;
    end
endmodule