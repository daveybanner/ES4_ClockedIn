module top(
    input logic clk,
    output logic hsync,
    output logic vsync,
    output logic [5:0] rgb,
    output logic pll_test
);
    logic pix_clk;

    mypll pll_inst(
      .clock_in (clk),
      .clock_out (pix_clk),
      .locked ()
    );

    assign pll_test = pix_clk;

    logic [9:0] row, col;
    logic valid;

    vga vga_inst(
        .clk (pix_clk),
        .col (col),
        .row (row),
        .hsync (hsync),
        .vsync (vsync)
    );

    pattern_gen pattern_gen_inst(
        .clk (pix_clk),
        .row (row),
        .col (col),
        .rgb (rgb)
    );


endmodule 