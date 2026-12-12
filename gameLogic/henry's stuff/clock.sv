module clock (
  output logic clk
);
  // 48 MHz internal oscillator
  logic clk_48;

  SB_HFOSC #(
      .CLKHF_DIV("0b00")
  ) osc (
      .CLKHFPU(1'b1),
      .CLKHFEN(1'b1),
      .CLKHF  (clk_48)
  );

  // PLL: 48 MHz -> 25.125 MHz (closest it can get to 25.175 MHz)
  // settings from: icepll -i 48 -o 25.175
  SB_PLL40_CORE #(
      .FEEDBACK_PATH("SIMPLE"),
      .DIVR(4'b0011),        // DIVR = 3
      .DIVF(7'b1000010),     // DIVF = 66
      .DIVQ(3'b101),         // DIVQ = 5
      .FILTER_RANGE(3'b001)  // FILTER_RANGE = 1
  ) pll (
      .REFERENCECLK(clk_48),
      .PLLOUTGLOBAL(clk),
      .RESETB(1'b1),
      .BYPASS(1'b0)
  );
endmodule