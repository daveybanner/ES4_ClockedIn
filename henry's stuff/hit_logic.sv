module hit_logic (
  input  logic clk,
  input  logic [3:0]  player, // player buttons in one-hot
  input  logic [3:0]  correct_arrow, // arrow generation in one-hot
  input  logic beat,
  input  logic [25:0] period,
  output logic full, // if held for the full beat (full points)
  output logic half, // if held at least half the beat (half points)
  output logic miss // if missed the beat completley (no points)
);

  logic [25:0] held; // how many clock cycles the play has been holding arrow
  logic note;
  initial held = 26'd0;
 
  // if there is an arrow for the player to press, note = 1
  assign note = (correct_arrow != 4'b0000);
 
  // if beat is high, the beat is over so held restarts for next beat
  // if player is holding the right arrow, held increases by 1
  always_ff @(posedge clk)
    if (beat) held <= 26'd0;
    else if (note && player == correct_arrow) held <= held + 26'd1;
 
  // if player holds correct arrow more than half the beat, full points, less 
  // than half, half points, not at all, no points
  assign full = beat && note && (held > (period / 2));
  assign half = beat && note && !full && (held != 26'd0);
  assign miss = beat && note && (held == 26'd0);
endmodule