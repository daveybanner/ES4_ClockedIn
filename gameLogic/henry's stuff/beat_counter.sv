module beat_counter (
  input  logic clk,
  input  logic [1:0]  bpm, // picks the beat, binary encoding shown below
  output logic beat,
  output logic [25:0] period   // clock cycles per beat
);
  logic [25:0] count;
  initial count = 26'd0;
  initial beat = 1'b0;
 
  always_comb begin
    case (bpm)
      2'b01:   period = 26'd15_105_000;  // 100 BPM
      2'b10:   period = 26'd12_587_500;  // 120 BPM
      default: period = 26'd17_770_588;  //  85 BPM
    endcase
  end

  // if beat is high, this is last cycle of beat so count restarts for next beat
  // else, count is added so the beat is 1 for one clock cycle
  always_ff @(posedge clk) begin
    if (count >= period - 26'd1) begin
      count <= 26'd0;
      beat  <= 1'b1;
    end else begin
      count <= count + 26'd1;
      beat  <= 1'b0;
    end
  end
endmodule