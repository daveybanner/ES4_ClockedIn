module beat_counter (
  input  logic clk,
  input  logic [1:0]  bpm, // picks the beat, binary encoding shown below
  output logic beat,
  output logic [25:0] period   // clock cycles per beat
);
  logic [25:0] count;
  initial count = 26'd0;
 
  always_comb begin
    case (bpm)
      2'b01: period = 26'd28_800_000;  // 100 BPM (01)
      2'b10: period = 26'd24_000_000;  // 120 BPM (10)
      default: period = 26'd36_000_000;  // 80 BPM (00)
    endcase
  end
 
  // beat is 1 when count reaches last cycle of the beat
  assign beat = (count >= period - 26'd1);

  // if beat is high, this is last cycle of beat so count restarts for next beat
  // else, count is added 
  // so the beat is 1 for one clock cycle
  always_ff @(posedge clk)
    if (beat) count <= 26'd0;
    else      count <= count + 26'd1;
endmodule