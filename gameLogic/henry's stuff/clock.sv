module clock (
  output logic clk
);
  SB_HFOSC #(
      .CLKHF_DIV("0b01")
  ) osc (
      .CLKHFPU(1'b1),
      .CLKHFEN(1'b1),
      .CLKHF(clk)
  );
endmodule


// clk is now 25.175 MHz