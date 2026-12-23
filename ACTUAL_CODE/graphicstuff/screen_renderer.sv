module screen_renderer(
    input logic clk,
    input logic [9:0] x, y,
    input logic video_active,
    input logic [1:0] game_state,  // 0 = difficulty menu, 1 = song menu
    input logic [1:0] diff,        // 0 easy, 1 medium, 2 hard
    input logic [1:0] song,        // 0-3
    input logic [15:0] score,      // last game's score
    input logic [15:0] hs0, hs1, hs2,  // high scores 1), 2), 3)
    output logic [1:0] vga_r, vga_g, vga_b
);

    localparam DEBUG_ALL = 1'b0; // 1 = draw curcors at every option possible


    // Choose the background screen and which option the cursor is on:
         // screen 0 = title, 1 = difficulty, 2-4 = song list for 85/100/120 BPM
    // Any game_state other than 0 or 1 shows the song list for the chosen
    // difficulty (diff + 2)
    logic [2:0] screen;
    logic [1:0] cursor;
    always @* begin
        case (game_state)
            2'd0: begin 
                screen = 3'd0;
                cursor = 2'd0; 
            end
            2'd1: begin
                screen = 3'd1;
                cursor = diff; // cursor follows difficulty choice
            end
            default: begin 
                screen = {1'b0, diff} + 3'd2;
                cursor = song; 
            end
        endcase
    end

    // Colors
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
            3'd0: begin  // title / main menu: no arrow
                ix = 10'd0;   nopt = 3'd0;
                oy0 = 10'd0; oy1 = 10'd0; oy2 = 10'd0; oy3 = 10'd0;
            end
            3'd1: begin  // select difficulty
                ix = 10'd48; nopt = 3'd3;
                oy0 = 10'd160; oy1 = 10'd280; oy2 = 10'd400; oy3 = 10'd0;
            end
            default: begin  // 85 / 100 / 120 BPM song lists (screens 2, 3, 4)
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
    (* ram_style = "block" *) logic [1:0] mem [0:11999];
    initial $readmemb("screens.mem", mem);

    // ---- 8x upscale ----
    logic [6:0]  col = x[9:3];
    logic [5:0]  row = y[8:3];
    logic [14:0] base = (screen == 3'd0) ? 15'd0     :
                       (screen == 3'd1) ? 15'd4800  :
                       (screen == 3'd2) ? 15'd9600  :
                       (screen == 3'd3) ? 15'd14400 : 15'd19200;
    logic [14:0] addr = base + ({9'd0, row} << 6) + ({9'd0, row} << 4) + {8'd0, col};

    // ---- indicator: right-pointing triangle, 24 wide x 32 tall ----
    logic [9:0] dx  = x - ix;
    logic [9:0] lim = (10'd23 - dx) << 1;

    // Row of each option's cursor box
    logic [9:0] dy0 = y - oy0;
    logic [9:0] dy1 = y - oy1;
    logic [9:0] dy2 = y - oy2;
    logic [9:0] dy3 = y - oy3;

    // distance from the vertical center of the cursor
    logic [4:0] dd0 = dy0[4] ? (dy0[4:0] - 5'd16) : (5'd15 - dy0[4:0]);
    logic [4:0] dd1 = dy1[4] ? (dy1[4:0] - 5'd16) : (5'd15 - dy1[4:0]);
    logic [4:0] dd2 = dy2[4] ? (dy2[4:0] - 5'd16) : (5'd15 - dy2[4:0]);
    logic [4:0] dd3 = dy3[4] ? (dy3[4:0] - 5'd16) : (5'd15 - dy3[4:0]);

    // Edge slops
    logic [9:0] t0 = {5'd0, dd0} * 10'd3;
    logic [9:0] t1 = {5'd0, dd1} * 10'd3;
    logic [9:0] t2 = {5'd0, dd2} * 10'd3;
    logic [9:0] t3 = {5'd0, dd3} * 10'd3;

    // an option only exists if its index is below nopt
    logic in0 = (nopt > 3'd0) && (dx < 10'd24) && (dy0 < 10'd32) && (t0 <= lim);
    logic in1 = (nopt > 3'd1) && (dx < 10'd24) && (dy1 < 10'd32) && (t1 <= lim);
    logic in2 = (nopt > 3'd2) && (dx < 10'd24) && (dy2 < 10'd32) && (t2 <= lim);
    logic in3 = (nopt > 3'd3) && (dx < 10'd24) && (dy3 < 10'd32) && (t3 <= lim);

    // Draw only the selected option's cursor (or all if debugging)
    logic ind = DEBUG_ALL ? (in0 || in1 || in2 || in3) :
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

    // Even pixels are the left bit of the word, odd pixels the right bit
    logic px_on = lsb_d ? word[0] : word[1];

    // ---- scores on the title screen (score_display also takes 1 cycle) ----
    logic score_on, hs0_on, hs1_on, hs2_on;
    score_display #(.X0(10'd102), .Y0(10'd376)) d_score (.clk(clk), .x(x), .y(y), .value(score), .on(score_on));
    score_display #(.X0(10'd432), .Y0(10'd326)) d_hs0   (.clk(clk), .x(x), .y(y), .value(hs0),   .on(hs0_on));
    score_display #(.X0(10'd432), .Y0(10'd382)) d_hs1   (.clk(clk), .x(x), .y(y), .value(hs1),   .on(hs1_on));
    score_display #(.X0(10'd432), .Y0(10'd438)) d_hs2   (.clk(clk), .x(x), .y(y), .value(hs2),   .on(hs2_on));

    // Digits appear only on the title screen
    logic title_d;
    always @(posedge clk) title_d <= (screen == 3'd0);
    logic digit_on = title_d && (score_on || hs0_on || hs1_on || hs2_on);

    // Priority mux, highest first: blanking, cursor, white text or digits,
    // dark blue background
    logic [5:0] rgb;
    always @* begin
        if (!va_d)        rgb = 6'b000000;
        else if (ind_d)   rgb = IND_COLOR;
        else if (px_on || digit_on) rgb = FG;
        else              rgb = BG;
    end

    assign vga_r = rgb[5:4];
    assign vga_g = rgb[3:2];
    assign vga_b = rgb[1:0];
endmodule