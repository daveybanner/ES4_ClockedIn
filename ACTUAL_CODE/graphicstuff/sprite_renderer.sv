module sprite_renderer(
    input  wire        clk,
    input  wire [9:0]  x, y,
    input  wire        video_active,
    input wire beat,
    input wire [3:0] correct_arrow,
    input wire [15:0] score,
    input wire [1:0] bpm,
    output logic [1:0] vga_r, vga_g, vga_b
);
    localparam W = 92;
    localparam H = 92;
    localparam N = 92;                    // stored image size

    localparam [9:0] CX3 = 10'd121, CX2 = 10'd223, CX1 = 10'd325, CX0 = 10'd427;
    localparam [9:0] SY  = 10'd50;

    // 0=up 1=down 2=left 3=right
    localparam [1:0] DIR0 = 2'd2, DIR1 = 2'd1, DIR2 = 2'd0, DIR3 = 2'd3;

    localparam [5:0] BG      = 6'b101010;
    localparam [5:0] OUTLINE = 6'b000000;
    localparam [5:0] BLUE    = 6'b000011;
    localparam [5:0] RED     = 6'b110000;

    (* ram_style = "block" *) logic [1:0] memS [0:N*N-1];
    (* ram_style = "block" *) logic [1:0] memM [0:N*N-1];
    initial begin
        $readmemb("WORRA_new.mem", memS);
        $readmemb("WORRA_new.mem", memM);
    end

<<<<<<< HEAD
    logic [9:0] speed_fp;                  // 1/256ths of a pixel per frame
    always @*
        case (bpm)
                2'd1:    speed_fp = 10'd1000;   // 100 BPM: 2.989 px/frame
                2'd2:    speed_fp = 10'd900;   // 120 BPM
            default: speed_fp = 10'd850;   //  85 BPM: 3.388 px/frame
        endcase
    wire signed [19:0] speed_s = {10'd0, speed_fp};
=======
<<<<<<< HEAD:graphicstuff/sprite_renderer.sv
    // ---------------- Scrolling arrows: one slot per column ----------------
    localparam signed [11:0] SPEED = 12'sd4;      // pixels per frame
    localparam [5:0] SPAWN_FRAMES = 7'd59;        // a spawn every 60 frames

    wire frame_tick = (x == 10'd0) && (y == 10'd480);   // one pulse per frame

    logic [3:0]          act    = 4'b0000;        // is this column's arrow alive
    logic signed [11:0]  my [0:3];                // top y of each arrow (signed: can go off the top)
    logic [5:0]          frame_cnt = 7'd0;
    logic [1:0]          next_col  = 2'd0;
=======
    localparam signed [11:0] SPEED = 12'sd4;      // pixels per frame
>>>>>>> 9dd73063c7dd8f5b3867188fd91f7a4b71264501
    localparam NS = 8;

    wire frame_tick = (x == 10'd0) && (y == 10'd480);   // one pulse per frame

    logic [NS-1:0]       act = '0;                // is this slot's arrow alive
    logic signed [19:0] my_fp [0:NS-1];    // position × 256 (8 fraction bits)
    logic signed [11:0] my    [0:NS-1];    // whole pixels, used for drawing
    always @*
        for (int i = 0; i < NS; i++) my[i] = my_fp[i][19:8];
    logic [1:0]          col [0:NS-1];            // which column each arrow is in (0 = CX0 ... 3 = CX3)
>>>>>>> dfbbf46dd0499d5edf26775cde5f2d34ea483f3b:ACTUAL_CODE/graphicstuff/sprite_renderer.sv

    initial
        for (int i = 0; i < NS; i++) begin
            my_fp[i] = 20'sd480 <<< 8;
            col[i] = 2'd0;
        end

    // x position and direction for each column
    function automatic [9:0] col_x(input [1:0] c);
        case (c)
            2'd0:    col_x = CX0;
            2'd1:    col_x = CX1;
            2'd2:    col_x = CX2;
            default: col_x = CX3;
        endcase
    endfunction

    function automatic [1:0] col_dir(input [1:0] c);
        case (c)
            2'd0:    col_dir = DIR0;
            2'd1:    col_dir = DIR1;
            2'd2:    col_dir = DIR2;
            default: col_dir = DIR3;
        endcase
    endfunction

    // correct_arrow is one-hot: bit i set -> column i
    logic [1:0] spawn_col;
    always @*
        case (correct_arrow)
            4'b0001: spawn_col = 2'd0;
            4'b0010: spawn_col = 2'd1;
            4'b0100: spawn_col = 2'd2;
            default: spawn_col = 2'd3;
        endcase

    // lowest-numbered free slot
    logic [2:0] free_idx;
    logic       have_free;
    always @* begin
        have_free = 1'b0;
        free_idx = 3'd0;
        for (int i = NS - 1; i >= 0; i--)
            if (!act[i]) begin
                have_free = 1'b1;
                free_idx  = i[2:0];
            end
    end

    // beat is only 1 clock cycle long, so remember it (and which arrow it
    // was) until the next frame
    logic       spawn_pending = 1'b0;
    logic [1:0] pending_col   = 2'd0;

    always @(posedge clk) begin
        if (frame_tick) begin
            // move and retire
            for (int i = 0; i < NS; i++) begin
                if (act[i]) begin
                    my_fp[i] <= my_fp[i] - speed_s;
                    if (my_fp[i] - speed_s <= -(20'sd92 <<< 8))    // fully off the top
                        act[i] <= 1'b0;
                end
            end

<<<<<<< HEAD:graphicstuff/sprite_renderer.sv
            // spawn: starts just below the screen in the next column
            if (frame_cnt == SPAWN_FRAMES) begin
                frame_cnt <= 7'd0;
                act[next_col] <= 1'b1;
                my[next_col]  <= 12'sd480;
                next_col      <= next_col + 2'd1;
            end else
                frame_cnt <= frame_cnt + 7'd1;
=======
            // spawn the next beat's arrow in a free slot
            if (spawn_pending) begin
                spawn_pending <= 1'b0;
                if (have_free) begin
                    act[free_idx]   <= 1'b1;
                    my_fp[free_idx] <= 20'sd480 <<< 8;
                    col[free_idx]   <= pending_col;
                end
            end
>>>>>>> dfbbf46dd0499d5edf26775cde5f2d34ea483f3b:ACTUAL_CODE/graphicstuff/sprite_renderer.sv
        end

        // grab the arrow on the beat itself, in case it changes before the
        // next frame; last, so it wins over the clear above
        if (beat && correct_arrow != 4'b0000) begin
            spawn_pending <= 1'b1;
            pending_col   <= spawn_col;
        end
    end

    // ---------------- Which scrolling arrow is under this pixel ----------------
    wire signed [11:0] ys = {2'b00, y};

    logic       m_act;
    logic [1:0] m_dir;
    logic [9:0] m_rx, m_ry;
    logic [9:0]  cx;
    logic [11:0] dy;

    always @* begin
        m_act = 1'b0; m_dir = 2'd0; m_rx = 10'd0; m_ry = 10'd0;
        for (int i = NS - 1; i >= 0; i--) begin      // slot 0 drawn on top
            cx = col_x(col[i]);
            dy = ys - my[i];
            if (act[i] && (x >= cx) && (x < cx + W) && (ys >= my[i]) && (ys < my[i] + H)) begin
                m_act = 1'b1;
                m_dir = col_dir(col[i]);
                m_rx  = x - cx;
                m_ry  = dy[9:0];
            end
        end
    end

    // ---------------- Stationary outline row (unchanged) ----------------
    wire sy_in = (y >= SY) && (y < SY + H);
    wire [3:0] sin;
    assign sin[0] = sy_in && (x >= CX0) && (x < CX0 + W);
    assign sin[1] = sy_in && (x >= CX1) && (x < CX1 + W);
    assign sin[2] = sy_in && (x >= CX2) && (x < CX2 + W);
    assign sin[3] = sy_in && (x >= CX3) && (x < CX3 + W);

    logic       s_act;
    logic [1:0] s_dir;
    logic [9:0] s_rx, s_ry;
    always @* begin
        s_act = 1'b1; s_dir = 2'd0; s_rx = 10'd0; s_ry = y - SY;
        if      (sin[0]) begin s_dir = DIR0; s_rx = x - CX0; end
        else if (sin[1]) begin s_dir = DIR1; s_rx = x - CX1; end
        else if (sin[2]) begin s_dir = DIR2; s_rx = x - CX2; end
        else if (sin[3]) begin s_dir = DIR3; s_rx = x - CX3; end
        else begin s_act = 1'b0; s_ry = 10'd0; end
    end

    // ---------------- Rotation ----------------
    function automatic [13:0] rot_addr(input [1:0] dir, input [9:0] rx, input [9:0] ry);
        logic [6:0] sx, sy;
        begin
            case (dir)
                2'd0: begin sx = rx[6:0]; sy = ry[6:0];         end
                2'd1: begin sx = rx[6:0]; sy = 7'd91 - ry[6:0]; end
                2'd2: begin sx = ry[6:0]; sy = rx[6:0];         end
                default: begin sx = ry[6:0]; sy = 7'd91 - rx[6:0]; end
            endcase
            rot_addr = sy * N + sx;
        end
    endfunction

    // ---------------- Pipeline ----------------
    logic       s_act1, m_act1, va1;
    logic [1:0] s_dir1, m_dir1;
    logic [9:0] s_rx1, s_ry1, m_rx1, m_ry1;

    logic [13:0] addrS, addrM;
    logic        s_act2, m_act2, va2;
    logic [1:0]  m_dir2;

    logic [1:0] codeS, codeM;
    logic       s_act_d, m_act_d, video_active_d;
    logic [1:0] m_dir_d;

    always @(posedge clk) begin
        s_act1 <= s_act;  s_dir1 <= s_dir;  s_rx1 <= s_rx;  s_ry1 <= s_ry;
        m_act1 <= m_act;  m_dir1 <= m_dir;  m_rx1 <= m_rx;  m_ry1 <= m_ry;
        va1    <= video_active;

        addrS  <= rot_addr(s_dir1, s_rx1, s_ry1);
        addrM  <= rot_addr(m_dir1, m_rx1, m_ry1);
        s_act2 <= s_act1;  m_act2 <= m_act1;  m_dir2 <= m_dir1;  va2 <= va1;

        codeS   <= memS[addrS];
        codeM   <= memM[addrM];
        s_act_d <= s_act2;  m_act_d <= m_act2;  m_dir_d <= m_dir2;
        video_active_d <= va2;
    end


    // ---------------- Score, top right ----------------
    // score_display has 1 cycle of latency; the sprite pipeline has 3,
    // so delay its output 2 more cycles to line up with video_active_d.
    logic score_on, score_on1, score_on_d;
    score_display #(.X0(10'd480), .Y0(10'd12)) d_score (
        .clk(clk), .x(x), .y(y), .value(score), .on(score_on));

    always @(posedge clk) begin
        score_on1  <= score_on;
        score_on_d <= score_on1;
    end

    
    // ---------------- Output mux ----------------
    wire [5:0] fillc = (m_dir_d == 2'd0 || m_dir_d == 2'd1) ? BLUE : RED;
 
    logic [5:0] rgb;
    always @* begin
        if (!video_active_d)                     rgb = 6'b000000;
        else if (m_act_d && codeM == 2'b01)      rgb = OUTLINE;
        else if (m_act_d && codeM == 2'b10)      rgb = fillc;
        else if (s_act_d && codeS == 2'b01)      rgb = OUTLINE;
        else                                     rgb = BG;
    end
 
    assign vga_r = rgb[5:4];
    assign vga_g = rgb[3:2];
    assign vga_b = rgb[1:0];
endmodule
