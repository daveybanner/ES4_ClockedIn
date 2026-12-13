module top (
    input  wire clk,
    input logic btn_start, //testing purposes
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
        .vga_r(r),
        .vga_g(g),
        .vga_b(b),
        .beat(beat),
        .correct_arrow(correct_arrow)
    );
    
    logic beat;
    logic [25:0] period;

    beat_counter u_beat (
        .clk(pix_clk), .restart(1'b0), .bpm(2'd2),
        .beat(beat), .period(period)
    );


    logic       start;
    logic [3:0] correct_arrow;   // 1000 left, 0100 up, 0010 down, 0001 right

    ramtopandrandom u_arrows (
        .clk(pix_clk), .diff(1'b1), .start(start), .beat(beat),
        .outputarrows(correct_arrow)
    );
    
    logic btn_s0 = 1'b0, btn_s1 = 1'b0;
    logic start  = 1'b0;

    always_ff @(posedge pix_clk) begin
        btn_s0 <= btn_start;
        btn_s1 <= btn_s0;
        if (btn_s1) start <= 1'b1;
    end




    /*
    
    
        // ---------- fixed screen for tuning ----------
    logic [1:0] screen = 2'd0;   // 0=start 1=easy 2=medium 3=hard


    screen_renderer screens (
        .clk(pix_clk),
        .x(col), .y(row),
        .video_active(active),
        .game_state(screen),
        .diff(),
        .song(),
        .vga_r(r), .vga_g(g), .vga_b(b)
    );
    */
endmodule