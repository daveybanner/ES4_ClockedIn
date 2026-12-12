module sprite_renderer(
    input  wire clk,
    input  wire [9:0] x, y,
    input  wire video_active,
    output reg  [1:0] vga_r, vga_g, vga_b
);
    localparam W = 92;
    localparam H = 92;
    localparam LEFT_X = 10'd121;
    localparam UP_X = 10'd223;
    localparam DOWN_X = 10'd325;
    localparam RIGHT_X = 10'd427;

    // Sprite positions (top-left corner)
<<<<<<< HEAD
    logic [9:0] x0 = 10'd121, y0 = 10'd50;
    logic [9:0] x1 = 10'd223, y1 = 10'd50;
    logic [9:0] x2 = 10'd325, y2 = 10'd50;
    logic [9:0] x3 = 10'd427, y3 = 10'd50;

    // SPRITE (Down Arrow) LOGIC
    // Update x0/y0 inside an always block, ideally once per frame.
    
    // SPRITE (Left Arrow) LOGIC

    // SPRITE 2 (Right Arrow): put whatever you want sprite 2 to do here

    // SPRITE 3 (Up Arrow): put whatever you want sprite 3 to do here

=======
    logic [9:0] x0 = LEFT_X,  y0 = 10'd50;
    logic [9:0] x1 = UP_X,    y1 = 10'd50;
    logic [9:0] x2 = DOWN_X,  y2 = 10'd50;
    logic [9:0] x3 = RIGHT_X, y3 = 10'd50;
    localparam N = 91;
>>>>>>> e5b542d6bd29c660f3b3c3f10aac4a845fbb14f9

    // INTERACTION LOGIC:
    wire        beat;
    wire [25:0] period;
    wire        full, half, miss;

    beat_counter bc (
        .clk(clk), .bpm(bpm),
        .beat(beat), .period(period)
    );

    hit_logic hl (
        .clk(clk), .player(player), .correct_arrow(correct_arrow),
        .beat(beat), .period(period),
        .full(full), .half(half), .miss(miss)
    );

    // adds up points and combo
    score_counter sc (
        .clk(clk), .new_game(new_game),
        .full(full), .half(half), .miss(miss),
        .score(score), .combo(combo)
    );

    highscores hst (
        .clk(clk), .save(game_over), .new_score(score),
        .hs0(hs0), .hs1(hs1), .hs2(hs2)
    );

    // Finding new attributes of the next arrow
    // TO BE CHANGED PLS LEAVE ALONE FOR NOW :)
    logic [9:0] new_arr_x; // X position of new arrow
    logic new_arrow; // Get this from arrow generation (1 = draw new arrow, 0 = no new arrow to draw)
    logic 
    always_comb begin
        case(new_arr_dir): // new_arr_dir comes from arrow generation
            4'b1000: new_arr_x = LEFT_X;
            4'b0100: new_arr_x = UP_X;
            4'b0010: new_arr_x = DOWN_X;
            4'b0001: new_arr_x = RIGHT_X;
            default: new_arr_x = LEFT_X;
        endcase
    end
    // Logic variables to define if the current pixel should be an arrow, and if so, what color to draw
    logic draw_moving_arr; // 1 if the current pixel should be a moving arrow, 0  if not
    logic [3:0] arr_id_td; // td = to draw
    logic [$clog2(W)-1:0] arr_col_td, arr_row_td; // portion of arrow image that needs to be drawn
    sprite_pool moving_arrows(
        .clk(clk), .rst(arr_rst), .frame_tick(~video_active), 
        .spawn_req(new_arrow), .spawn_x(new_arr_x), .spawn_id(new_arr_dir),
        .px(x), .py(y), .hit(draw_moving), .hit_id(arr_to_draw),
        .hit_u(arr_col), .hit_v(arr_row)
    );
    // ENDING TO BE CHANGED
    // Sprite memories (IIRRGGBB, 8464 entries each, row-major)
    logic [7:0] mem0 [0:W*H-1];
    logic [7:0] mem1 [0:W*H-1];
    logic [7:0] mem2 [0:W*H-1];
    logic [7:0] mem3 [0:W*H-1];

    initial begin
        $readmemh("left_outline.mem", mem0);
        $readmemh("down_outline.mem", mem1);
        $readmemh("up_outline.mem", mem2);
        $readmemh("right_outline.mem", mem3);
    end

    // SPRITE (Down Arrow) LOGIC
    // Update x0/y0 inside an always block, ideally once per frame.


    // SPRITE (Left Arrow) LOGIC

    // SPRITE 2 (Right Arrow): put whatever you want sprite 2 to do here

    // SPRITE 3 (Up Arrow): put whatever you want sprite 3 to do here

    // Position of the current pixel relative to each sprite
    wire [9:0] rx0 = x - x0[9:0];  wire [9:0] ry0 = y - y0[9:0];
    wire [9:0] rx1 = x - x1[9:0];  wire [9:0] ry1 = y - y1[9:0];
    wire [9:0] rx2 = x - x2[9:0];  wire [9:0] ry2 = y - y2[9:0];
    wire [9:0] rx3 = x - x3[9:0];  wire [9:0] ry3 = y - y3[9:0];

    wire in0 = (x >= x0) && (x < x0 + W) && (y >= y0) && (y < y0 + H);
    wire in1 = (x >= x1) && (x < x1 + W) && (y >= y1) && (y < y1 + H);
    wire in2 = (x >= x2) && (x < x2 + W) && (y >= y2) && (y < y2 + H);
    wire in3 = (x >= x3) && (x < x3 + W) && (y >= y3) && (y < y3 + H);

    // Memory address = row * W + column (forced to 0 outside the sprite)
    wire [13:0] addr0 = in0 ? (ry0 * W + rx0) : 14'd0;
    wire [13:0] addr1 = in1 ? (ry1 * W + rx1) : 14'd0;
    wire [13:0] addr2 = in2 ? (ry2 * W + rx2) : 14'd0;
    wire [13:0] addr3 = in3 ? (ry3 * W + rx3) : 14'd0;

    // Synchronous reads (infers block RAM) + matching 1-cycle delays
    logic [7:0] data0, data1, data2, data3;
    logic       in0_d, in1_d, in2_d, in3_d;
    logic       video_active_d;

    always @(posedge clk) begin
        data0 <= mem0[addr0];
        data1 <= mem1[addr1];
        data2 <= mem2[addr2];
        data3 <= mem3[addr3];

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



    // ------------------------------------------------------------
    // Priority mux: sprite 0 is on top, sprite 3 is at the bottom
    // (reorder the branches to change which sprite draws over which)
    // ------------------------------------------------------------
    always @* begin
        if (!video_active_d) begin
            vga_r = 2'b00; vga_g = 2'b00; vga_b = 2'b00;
        end else if (d0) begin
            vga_r = data0[5:4]; vga_g = data0[3:2]; vga_b = data0[1:0];
        end else if (d1) begin
            vga_r = data1[5:4]; vga_g = data1[3:2]; vga_b = data1[1:0];
        end else if (d2) begin
            vga_r = data2[5:4]; vga_g = data2[3:2]; vga_b = data2[1:0];
        end else if (d3) begin
            vga_r = data3[5:4]; vga_g = data3[3:2]; vga_b = data3[1:0];
        end else begin
            vga_r = 2'b00; vga_g = 2'b00; vga_b = 2'b00;
        end
    end

endmodule
