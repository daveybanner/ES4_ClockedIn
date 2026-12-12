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

    // Visible area of a 640x480 frame
    logic active;
    assign active = (col < 10'd640) && (row < 10'd480);


    sprite_renderer sprites (
        .clk(pix_clk), 
        .x(col), .y(row), 
        .video_active(active),
        .vga_r(vga_r), 
        .vga_g(vga_g), 
        .vga_b(vga_b)
    );
     
    /* 
        // ---------- fixed screen for tuning ----------
    logic [1:0] screen = 2'd3;   // 0=start 1=easy 2=medium 3=hard
    logic [1:0] cursor = 2'd0;   // 0..2

    screen_renderer screens (
        .clk(pix_clk),
        .x(col), .y(row),
        .video_active(active),
        .screen(screen),
        .cursor(cursor),
        .vga_r(r), .vga_g(g), .vga_b(b)
    );
*/
endmodule