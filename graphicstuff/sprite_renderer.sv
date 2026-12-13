module sprite_renderer(
    input  wire        clk,
    input  wire [9:0]  x, y,
    input  wire        video_active,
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

    // ---------------- Scrolling arrows: one slot per column ----------------
    localparam signed [11:0] SPEED = 12'sd8;      // pixels per frame
    localparam [5:0] SPAWN_FRAMES = 7'd119;        // a spawn every 60 frames

    wire frame_tick = (x == 10'd0) && (y == 10'd480);   // one pulse per frame

    logic [3:0]          act    = 4'b0000;        // is this column's arrow alive
    logic signed [11:0]  my [0:3];                // top y of each arrow (signed: can go off the top)
    logic [5:0]          frame_cnt = 6'd0;
    logic [1:0]          next_col  = 2'd0;

    initial begin
        my[0] = 12'sd480; my[1] = 12'sd480; my[2] = 12'sd480; my[3] = 12'sd480;
    end

    always @(posedge clk) begin
        if (frame_tick) begin
            // move and retire
            for (int i = 0; i < 4; i++) begin
                if (act[i]) begin
                    my[i] <= my[i] - SPEED;
                    if (my[i] - SPEED <= -12'sd92)    // fully off the top
                        act[i] <= 1'b0;
                end
            end

            // spawn: starts just below the screen in the next column
            if (frame_cnt == SPAWN_FRAMES) begin
                frame_cnt <= 6'd0;
                act[next_col] <= 1'b1;
                my[next_col]  <= 12'sd480;
                next_col      <= next_col + 2'd1;
            end else
                frame_cnt <= frame_cnt + 6'd1;
        end
    end

    // ---------------- Which scrolling arrow is under this pixel ----------------
    wire signed [11:0] ys = {2'b00, y};

    logic [3:0] min_;
    always @* begin
        min_[0] = act[0] && (x >= CX0) && (x < CX0 + W) && (ys >= my[0]) && (ys < my[0] + H);
        min_[1] = act[1] && (x >= CX1) && (x < CX1 + W) && (ys >= my[1]) && (ys < my[1] + H);
        min_[2] = act[2] && (x >= CX2) && (x < CX2 + W) && (ys >= my[2]) && (ys < my[2] + H);
        min_[3] = act[3] && (x >= CX3) && (x < CX3 + W) && (ys >= my[3]) && (ys < my[3] + H);
    end

    logic       m_act;
    logic [1:0] m_dir;
    logic [9:0] m_rx, m_ry;
    wire  [11:0] dy0 = ys - my[0];
    wire  [11:0] dy1 = ys - my[1];
    wire  [11:0] dy2 = ys - my[2];
    wire  [11:0] dy3 = ys - my[3];

    always @* begin
        m_act = 1'b1; m_dir = 2'd0; m_rx = 10'd0; m_ry = 10'd0;
        if      (min_[0]) begin m_dir = DIR0; m_rx = x - CX0; m_ry = dy0[9:0]; end
        else if (min_[1]) begin m_dir = DIR1; m_rx = x - CX1; m_ry = dy1[9:0]; end
        else if (min_[2]) begin m_dir = DIR2; m_rx = x - CX2; m_ry = dy2[9:0]; end
        else if (min_[3]) begin m_dir = DIR3; m_rx = x - CX3; m_ry = dy3[9:0]; end
        else m_act = 1'b0;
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

    // ---------------- Pipeline (unchanged) ----------------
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