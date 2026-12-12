module top (
    input  wire clk,
    output logic [1:0] vga_r, vga_g, vga_b,
    output logic hsync, vsync,
    output logic pll_test
);
    logic pix_clk;

    mypll pll_inst (
        .clock_in  (clk),
        .clock_out (pix_clk),
        .locked    ()
    );

    assign pll_test = pix_clk;

    logic [1:0] r, g, b;
    logic hs_raw, vs_raw;
    logic [3:0] hs_pipe, vs_pipe;

    always_ff @(posedge pix_clk) begin
        vga_r <= r;  vga_g <= g;  vga_b <= b;
        hs_pipe <= {hs_pipe[2:0], hs_raw};
        vs_pipe <= {vs_pipe[2:0], vs_raw};
    end

    assign hsync = hs_pipe[3];
    assign vsync = vs_pipe[3];

    logic [9:0] row, col;
   
    vga vga_inst(
        .clk (pix_clk),
        .col (col),
        .row (row),
        .hsync (hs_raw),
        .vsync (vs_raw)
    );

    //assign vga_r = (col < 10'd640 && row < 10'd480) ? 2'b11 : 2'b00;
    //assign vga_g = (col < 10'd640 && row < 10'd480) ? 2'b11 : 2'b00;
    //assign vga_b = (col < 10'd640 && row < 10'd480) ? 2'b11 : 2'b00;

    // Visible area of a 640x480 frame
    logic active;
    assign active = (col < 10'd640) && (row < 10'd480);

    logic [3:0] move_en;
    logic [9:0] my0, my1, my2, my3;
    assign move_en = 4'b1111;
    assign my0 = 10'd200;
    assign my1 = 10'd200;
    assign my2 = 10'd200;
    assign my3 = 10'd200;


    spriterend spriterend (
        .clk(pix_clk),
        .x(col), .y(row),
        .video_active(active),
        .move_en(move_en),
        .my0(my0), .my1(my1), .my2(my2), .my3(my3),
        .vga_r(r), .vga_g(g), .vga_b(b)
    );

endmodule