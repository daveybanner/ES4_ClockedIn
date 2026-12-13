module screen_renderer(
    input  wire        clk,
    input  wire [9:0]  x, y,
    input  wire        video_active,
    input  logic [1:0] game_state,  // 0 = difficulty menu, 1 = song menu
    input  logic [1:0] diff,        // 0 easy, 1 medium, 2 hard
    input  logic [1:0] song,        // 0-3
    output logic [1:0] vga_r, vga_g, vga_b
);

    logic [1:0] screen, cursor;
    // if game_gate = 0, show diff_select screen, otherwise, show the song menu 
    // for the difficulty the player selected
    assign screen = (game_state == 2'd0) ? 2'd0 : diff + 2'd1;
    // on diff menu: cursor = diff, on song menu: cursor = song
    assign cursor = (game_state == 2'd0) ? diff : song;

    localparam [5:0] IND_COLOR = 6'b111100;   // yellow
    localparam [5:0] BG        = 6'b000011;   // dark blue
    localparam [5:0] FG        = 6'b111111;   // white

    // ---------------------------------------------------------------
    // PER-SCREEN LAYOUT TABLE  (screen pixels, 640x480; Piskel coord x 8)
    //   ix      = left edge of the arrow
    //   oy0..3  = top of the arrow for options 0..3
    //   nopt    = how many options this screen has (1..4)
    // ---------------------------------------------------------------
    logic [9:0] ix, oy0, oy1, oy2, oy3;
    logic [2:0] nopt;
    always @* begin
        case (screen)
            2'd0: begin  // start screen: Easy / Medium / Hard
                ix = 10'd48; nopt = 3'd3;
                oy0 = 10'd160; oy1 = 10'd280; oy2 = 10'd400; 
            end
            2'd1: begin  // easy songs
                ix = 10'd24;  nopt = 3'd4;
                oy0 = 10'd120; oy1 = 10'd205; oy2 = 10'd290; oy3 = 10'd375;
            end
            2'd2: begin  // medium songs
                ix = 10'd24;  nopt = 3'd4;
                oy0 = 10'd120; oy1 = 10'd205; oy2 = 10'd290; oy3 = 10'd375;
            end
            default: begin  // hard songs
                ix = 10'd24;  nopt = 3'd4;
                oy0 = 10'd120; oy1 = 10'd205; oy2 = 10'd290; oy3 = 10'd375;
            end
        endcase
    end

        // pick the arrow's y for the selected option
    logic [9:0] iy;
    always @* begin
        case (cursor)
            2'd0:    iy = oy0;
            2'd1:    iy = oy1;
            2'd2:    iy = oy2;
            default: iy = oy3;
        endcase
    end


    // ---- screen memory: 9600 words, each holds 2 pixels ----
    (* ram_style = "block" *) logic [1:0] mem [0:9599];
    initial $readmemb("screens.mem", mem);

    // ---- 8x upscale ----
    wire [6:0]  col = x[9:3];
    wire [5:0]  row = y[8:3];
    wire [14:0] base = (screen == 2'd0) ? 15'd0    :
                       (screen == 2'd1) ? 15'd4800 :
                       (screen == 2'd2) ? 15'd9600 : 15'd14400;
    wire [14:0] addr = base + ({9'd0, row} << 6) + ({9'd0, row} << 4) + {8'd0, col};

    // ---- indicator: right-pointing triangle, 24 wide x 32 tall ----
    wire [9:0] dx  = x - ix;
    wire [9:0] lim = (10'd23 - dx) << 1;

    wire [9:0] dy0 = y - oy0;
    wire [9:0] dy1 = y - oy1;
    wire [9:0] dy2 = y - oy2;
    wire [9:0] dy3 = y - oy3;

    wire [4:0] dd0 = dy0[4] ? (dy0[4:0] - 5'd16) : (5'd15 - dy0[4:0]);
    wire [4:0] dd1 = dy1[4] ? (dy1[4:0] - 5'd16) : (5'd15 - dy1[4:0]);
    wire [4:0] dd2 = dy2[4] ? (dy2[4:0] - 5'd16) : (5'd15 - dy2[4:0]);
    wire [4:0] dd3 = dy3[4] ? (dy3[4:0] - 5'd16) : (5'd15 - dy3[4:0]);

    wire [9:0] t0 = {5'd0, dd0} * 10'd3;
    wire [9:0] t1 = {5'd0, dd1} * 10'd3;
    wire [9:0] t2 = {5'd0, dd2} * 10'd3;
    wire [9:0] t3 = {5'd0, dd3} * 10'd3;

    // an option only exists if its index is below nopt
    wire in0 = (nopt > 3'd0) && (dx < 10'd24) && (dy0 < 10'd32) && (t0 <= lim);
    wire in1 = (nopt > 3'd1) && (dx < 10'd24) && (dy1 < 10'd32) && (t1 <= lim);
    wire in2 = (nopt > 3'd2) && (dx < 10'd24) && (dy2 < 10'd32) && (t2 <= lim);
    wire in3 = (nopt > 3'd3) && (dx < 10'd24) && (dy3 < 10'd32) && (t3 <= lim);

    wire ind = DEBUG_ALL ? (in0 || in1 || in2 || in3) :
               (cursor == 2'd0) ? in0 :
               (cursor == 2'd1) ? in1 :
               (cursor == 2'd2) ? in2 : in3;

    // ---- pipeline ----
    logic [1:0] word;
    logic       lsb_d, ind_d, va_d;
    always @(posedge clk) begin
        word  <= mem[addr[14:1]];
        lsb_d <= addr[0];
        ind_d <= ind;
        va_d  <= video_active;
    end

    wire px_on = lsb_d ? word[0] : word[1];

    logic [5:0] rgb;
    always @* begin
        if (!va_d)        rgb = 6'b000000;
        else if (ind_d)   rgb = IND_COLOR;
        else if (px_on)   rgb = FG;
        else              rgb = BG;
    end

    assign vga_r = rgb[5:4];
    assign vga_g = rgb[3:2];
    assign vga_b = rgb[1:0];
endmodule