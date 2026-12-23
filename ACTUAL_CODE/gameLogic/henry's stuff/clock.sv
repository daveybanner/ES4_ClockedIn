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

  // 48 MHz to 25.125 MHz for the VGA
  SB_PLL40_CORE #(
      .FEEDBACK_PATH("SIMPLE"),
      .DIVR(4'b0011),
      .DIVF(7'b1000010),
      .DIVQ(3'b101),
      .FILTER_RANGE(3'b001)
  ) pll (
      .REFERENCECLK(clk_48),
      .PLLOUTGLOBAL(clk),
      .RESETB(1'b1),
      .BYPASS(1'b0)
  );
endmodule