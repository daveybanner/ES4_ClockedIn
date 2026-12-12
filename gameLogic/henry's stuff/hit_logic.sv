module hit_logic (
  input  logic clk,
  input  logic [3:0]  player,
  input  logic [3:0]  correct_arrow,
  input  logic beat,
  input  logic [25:0] period,
  output logic full,
  output logic half,
  output logic miss
);

  initial begin
    full = 1'b0;
    half = 1'b0;
    miss = 1'b0;
  end

  logic [25:0] count = 26'd0;
  // arrow of beat that just passed for late pressing logic
  logic [3:0] prev_arrow = 4'b0000;
  // if prev arrow has been scored (only one press counts)
  logic prev_done = 1'b1;
  // if arrow is hit before beat, goes to 1 (only one press counts)
  logic curr_done = 1'b0;
  // prev player arrow 
  logic [3:0] player_prev = 4'b0000;
  logic [3:0] pressed;
  assign pressed = player & ~player_prev;

  // timing windows (shifts instead of dividing)
  logic [25:0] full_win, half_win;
  // shifts period by 3 bits whcih divides by 8
  assign full_win = period >> 3;
  // shifts period by 2 bits to divide it by 4
  assign half_win = period >> 2;

  // late = 1 just after a beat, late = 0 before next beat
  logic late;
  logic [25:0] distance;
  assign late = (count < (period >> 1));
  assign distance = late ? count : (period - count);

  // clears outputs at the start of every cycle
  always_ff @(posedge clk) begin
    player_prev <= player;
    full <= 1'b0;
    half <= 1'b0;
    miss <= 1'b0;

    if (beat) begin
      // new beat:
      count      <= 26'd0;
      prev_arrow <= correct_arrow;
      prev_done  <= curr_done || (correct_arrow == 4'b0000);
      curr_done  <= 1'b0;
    end 
    else begin
      count <= count + 26'd1;

      // if in first half of beat, prev arrow hasn't been scored, and the 
      // button pressed is correct, then picks the score from how late it was
      if (late && !prev_done && pressed == prev_arrow) begin
        prev_done <= 1'b1;
        if (distance < full_win)      full <= 1'b1;
        else if (distance < half_win) half <= 1'b1;
        else                      miss <= 1'b1;

      // too late, gets marked as a miss
      end else if (late && !prev_done && count >= half_win) begin
        prev_done <= 1'b1;
        miss      <= 1'b1;

      // in the second half of beat, counting for the next arrow. Only works if 
      // upcoming arrow hasn't been scored, there is an arrow, correct button 
      // was pressed, and if within a half win.
      end else if (!late && !curr_done && correct_arrow != 4'b0000
                   && pressed == correct_arrow && distance < half_win) begin
        curr_done <= 1'b1;
        if (distance < full_win) full <= 1'b1;
        else                 half <= 1'b1;
      end
    end
  end
endmodule