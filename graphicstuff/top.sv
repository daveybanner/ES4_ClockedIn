module top (
    input  wire       clk,            // raw board clock (goes to the PLL only)
    output wire [1:0] vga_r, vga_g, vga_b,
    output reg        hsync, vsync,
    output logic pll_test,
    output logic locked,
    output logic notlocked
);
    logic pix_clk;

    mypll pll_inst (
        .clock_in  (clk),
        .clock_out (pix_clk),
        .locked    (locked)
    );

    assign pll_test = pix_clk;
    assign notlocked = ~locked; 

    // 640x480 @ 60Hz timing
    localparam H_VIS = 640, H_FP = 16, H_SYNC = 96, H_BP = 48, H_TOT = 800;
    localparam V_VIS = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33, V_TOT = 525;

    reg [9:0] hcnt = 0, vcnt = 0;

    always @(posedge pix_clk) begin
        if (!locked) begin
            hcnt <= 0;
            vcnt <= 0;
        end else if (hcnt == H_TOT - 1) begin
            hcnt <= 0;
            vcnt <= (vcnt == V_TOT - 1) ? 10'd0 : vcnt + 1'b1;
        end else begin
            hcnt <= hcnt + 1'b1;
        end
    end

    wire active = (hcnt < H_VIS) && (vcnt < V_VIS);

    // delay sync 1 cycle to match sprite_renderer's output delay
    always @(posedge pix_clk) begin
        hsync <= ~((hcnt >= H_VIS + H_FP) && (hcnt < H_VIS + H_FP + H_SYNC));
        vsync <= ~((vcnt >= V_VIS + V_FP) && (vcnt < V_VIS + V_FP + V_SYNC));
    end

    sprite_renderer sprites (
        .clk(pix_clk),                // <-- was clk
        .x(hcnt), .y(vcnt),
        .video_active(active),
        .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b)
    );
endmodule