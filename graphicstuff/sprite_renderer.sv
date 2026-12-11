module sprite_renderer(
    input  wire clk,
    input  wire [9:0] x, y,
    input  wire video_active,
    input  wire [3:0] player,
    input  wire [3:0] correct_arrow,
    input  wire [1:0] bpm,
    input  wire new_game, // 1-cycle pulse when a song starts
    input  wire game_over,  // 1-cycle pulse when the song ends
    output wire [19:0] score,
    output wire [7:0]  combo,
    output wire [19:0] hs0, hs1, hs2,
    output reg  [1:0] vga_r, vga_g, vga_b
);
    localparam W = 92;
    localparam H = 92;
    localparam N = 91;

    // Top-left corner of each arrow
    localparam [9:0] X_L = 10'd50;
    localparam [9:0] X_D = 10'd150;
    localparam [9:0] X_U = 10'd250;
    localparam [9:0] X_R = 10'd350;
    localparam [9:0] Y0  = 10'd50;

    // ------------------------------------------------------------
    // SPRITE 0 LOGIC: put whatever you want sprite 0 to do here
    // (movement, button control, animation, enable/disable, etc.)
    // Update x0/y0 inside an always block, ideally once per frame.
    // ------------------------------------------------------------

    // ------------------------------------------------------------
    // SPRITE 1 LOGIC: put whatever you want sprite 1 to do here
    // ------------------------------------------------------------

    // ------------------------------------------------------------
    // SPRITE 2 LOGIC: put whatever you want sprite 2 to do here
    // ------------------------------------------------------------

    // ------------------------------------------------------------
    // SPRITE 3 LOGIC: put whatever you want sprite 3 to do here
    // ------------------------------------------------------------

    // ------------------------------------------------------------
    // INTERACTION LOGIC: collisions between sprites, score, game
    // state, etc. (e.g. check d0 && d1 for overlap)
    // ------------------------------------------------------------

    wire beat;
    wire [25:0] period;
    wire full, half, miss;

    beat_counter bc (
        .clk(clk), .bpm(bpm),
        .beat(beat), .period(period)
    );

    hit_logic hl (
        .clk(clk), .player(player), .correct_arrow(correct_arrow),
        .beat(beat), .period(period),
        .full(full), .half(half), .miss(miss)
    );

    score_counter sc (
        .clk(clk), .new_game(new_game),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );

    highscores hst (
        .clk(clk), .save(game_over), .new_score(score),
        .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );

    // ------------------------------------------------------------
    // Sprite memories (IIRRGGBB, 1024 entries each, row-major)
    // ------------------------------------------------------------
    reg [7:0] mem0 [0:W*H-1];
    reg [7:0] mem1 [0:W*H-1];
    reg [7:0] mem2 [0:W*H-1];
    reg [7:0] mem3 [0:W*H-1];

    initial begin
        $readmemh("down_arrowFinal.mem", mem0);
        $readmemh("left_arrowFinal.mem", mem1);
        $readmemh("right_arrowFinal.mem", mem2);
        $readmemh("up_arrowFinal.mem", mem3);
    end

    // ------------------------------------------------------------
    // Position of the current pixel relative to each sprite
    // ------------------------------------------------------------
    wire [4:0] rx0 = x - x0[4:0];  wire [4:0] ry0 = y - y0[4:0];
    wire [4:0] rx1 = x - x1[4:0];  wire [4:0] ry1 = y - y1[4:0];
    wire [4:0] rx2 = x - x2[4:0];  wire [4:0] ry2 = y - y2[4:0];
    wire [4:0] rx3 = x - x3[4:0];  wire [4:0] ry3 = y - y3[4:0];

    wire in0 = (x >= x0) && (x < x0 + W) && (y >= y0) && (y < y0 + H);
    wire in1 = (x >= x1) && (x < x1 + W) && (y >= y1) && (y < y1 + H);
    wire in2 = (x >= x2) && (x < x2 + W) && (y >= y2) && (y < y2 + H);
    wire in3 = (x >= x3) && (x < x3 + W) && (y >= y3) && (y < y3 + H);

    // ------------------------------------------------------------
    // Synchronous reads (infers block RAM) + matching 1-cycle delays
    // ------------------------------------------------------------
    reg [7:0] data0, data1, data2, data3;
    reg       in0_d, in1_d, in2_d, in3_d;
    reg       video_active_d;

    always @(posedge clk) begin
        data0 <= mem0[{ry0, rx0}];
        data1 <= mem1[{ry1, rx1}];
        data2 <= mem2[{ry2, rx2}];
        data3 <= mem3[{ry3, rx3}];

        in0_d <= in0;
        in1_d <= in1;
        in2_d <= in2;
        in3_d <= in3;

        video_active_d <= video_active;
    end

    // II == 00 means draw
    wire d0 = in0_d && (data0[7:6] == 2'b00);
    wire d1 = in1_d && (data1[7:6] == 2'b00);
    wire d2 = in2_d && (data2[7:6] == 2'b00);
    wire d3 = in3_d && (data3[7:6] == 2'b00);


    wire [1:0] r0 = {data0[5:4], data0[5:4]};
    wire [1:0] g0 = {data0[3:2], data0[3:2]};
    wire [1:0] b0 = {data0[1:0], data0[1:0]};

    wire [1:0] r1 = {data1[5:4], data1[5:4]};
    wire [1:0] g1 = {data1[3:2], data1[3:2]};
    wire [1:0] b1 = {data1[1:0], data1[1:0]};

    // ------------------------------------------------------------
    // Priority mux: sprite 0 is on top, sprite 3 is at the bottom
    // (reorder the branches to change which sprite draws over which)
    // ------------------------------------------------------------
    always @* begin
        if (!video_active_d) begin
            vga_r = 2'b00; vga_g = 2'b00; vga_b = 2'b00;
        // To hide a sprite conditionally, change e.g. (d0) to (d0 && sprite0_enable)
        end else if (d0) begin
            vga_r = r0; vga_g = g0; vga_b = b0;
        end else if (d1) begin
            vga_r = r1; vga_g = g1; vga_b = b1;

        end else begin
            // background: change color or add a background image here
            vga_r = 2'b00; vga_g = 2'b00; vga_b = 2'b00;
        end
    end
endmodule
