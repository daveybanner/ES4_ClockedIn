module clock (
  output logic clk
);
/* verilator lint_off PINMISSING */
  SB_HFOSC #(
      .CLKHF_DIV("0b00")
  ) osc (
      .CLKHFPU(1'b1),
      .CLKHFEN(1'b1),
      .CLKHF  (clk)
  );
/* verilator lint_on PINMISSING */
endmodule


// clk is now 25.175 MHz