module sprite_renderer(
    input logic clk,
    input logic [9:0]  x, y,
    input logic video_active,
    input logic beat,
    input logic [3:0] correct_arrow,
    input logic [3:0] btn,
    input logic [15:0] score,
    input logic [1:0] bpm,
    output logic [1:0] vga_r, vga_g, vga_b
);
    // Arrow box width & height
    localparam W = 92;
    localparam H = 92;
    localparam N = 92; // stored image size

    // Stationary arrow outline positions
    localparam [9:0] CX3 = 10'd121, CX2 = 10'd223, CX1 = 10'd325, CX0 = 10'd427;
    localparam [9:0] SY  = 10'd50;

    // 0=down 1=up 2=right 3=left
    localparam [1:0] DIR0 = 2'd2, DIR1 = 2'd0, DIR2 = 2'd1, DIR3 = 2'd3;

    // Colors
    localparam [5:0] BG = 6'b101010; // grey
    localparam [5:0] OUTLINE = 6'b000000; // black
    localparam [5:0] BLUE = 6'b000011;
    localparam [5:0] RED = 6'b110000;
    localparam [5:0] YELLOW = 6'b111100;

    // Arrow image
    (* ram_style = "block" *) logic [1:0] memS [0:N*N-1];
    (* ram_style = "block" *) logic [1:0] memM [0:N*N-1];
    initial begin
        $readmemb("WORRA_new.mem", memS);
        $readmemb("WORRA_new.mem", memM);
    end

    // Arrow speed
    logic [9:0] speed_fp;     // 1/256ths of a pixel per frame
    always @*
        case (bpm)
                2'd1: speed_fp = 10'd1000;   // 100 BPM
                2'd2: speed_fp = 10'd900;   // 120 BPM
            default: speed_fp = 10'd850;   //  85 BPM
        endcase
    logic signed [19:0] speed_s = {10'd0, speed_fp};

// ----------- Arrow slots ----------
    localparam NS = 8;

    logic frame_tick = (x == 10'd0) && (y == 10'd480);   // one pulse per frame

    logic [NS-1:0] act = '0;           // is this slot's arrow alive
    logic signed [19:0] my_fp [0:NS-1];    // position × 256 (8 fraction bits)
    logic signed [11:0] my    [0:NS-1];    // whole pixels, used for drawing
    always @*
        for (int i = 0; i < NS; i++) my[i] = my_fp[i][19:8];
    logic [1:0] col [0:NS-1];            // which column each arrow is in (0 = CX0 ... 3 = CX3)

    // Spawn position
    initial
        for (int i = 0; i < NS; i++) begin
            my_fp[i] = 20'sd480 <<< 8;
            col[i] = 2'd0;
        end

    // x position and direction for each column (Left edge)
    function automatic [9:0] col_x(input [1:0] c);
        case (c)
            2'd0:    col_x = CX0;
            2'd1:    col_x = CX1;
            2'd2:    col_x = CX2;
            default: col_x = CX3;
        endcase
    endfunction

    // orientation of the arrow in that column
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
    logic have_free;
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
    logic spawn_pending = 1'b0;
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



            // spawn the next beat's arrow in a free slot
            if (spawn_pending) begin
                spawn_pending <= 1'b0;
                if (have_free) begin
                    act[free_idx]   <= 1'b1;
                    my_fp[free_idx] <= 20'sd480 <<< 8;
                    col[free_idx]   <= pending_col;
                end
            end
        end

        // grab the arrow on the beat itself, in case it changes before the
        // next frame; last, so it wins over the clear above
        if (beat && correct_arrow != 4'b0000) begin
            spawn_pending <= 1'b1;
            pending_col   <= spawn_col;
        end
    end

    // ---------------- Which scrolling arrow is under this pixel ----------------
    logic signed [11:0] ys = {2'b00, y};

    logic m_act;
    logic [1:0] m_dir; // orientation
    logic [9:0] m_rx, m_ry; // pixel position
    logic [9:0]  cx;
    logic [11:0] dy;

    // The top of the sprite is cut off instead of the arrow vanishing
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

    // ---------------- Stationary outline row ----------------
    logic sy_in = (y >= SY) && (y < SY + H);
    logic [3:0] sin;
    assign sin[0] = sy_in && (x >= CX0) && (x < CX0 + W);
    assign sin[1] = sy_in && (x >= CX1) && (x < CX1 + W);
    assign sin[2] = sy_in && (x >= CX2) && (x < CX2 + W);
    assign sin[3] = sy_in && (x >= CX3) && (x < CX3 + W);

    // synchronize the buttons, then update once per frame
    logic [3:0] btn_meta = 4'b0000, btn_sync = 4'b0000, btn_held = 4'b0000;

    // 2 flip-flops to reduce metastability of button pushing
    always @(posedge clk) begin
        btn_meta <= btn;
        btn_sync <= btn_meta;
        if (frame_tick) btn_held <= btn_sync;
    end

    logic s_lit = |(sin & btn_held);    // pixel is in a pressed column's target
    logic s_lit1, s_lit2, s_lit_d;

    // Target pixel: which column it is in and its position in the box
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
    // Turns a position (rx, ry) inside the box and an orientation code into
    // a read address in the single stored image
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
    logic s_act1, m_act1, va1;
    logic [1:0] s_dir1, m_dir1;
    logic [9:0] s_rx1, s_ry1, m_rx1, m_ry1;

    logic [13:0] addrS, addrM;
    logic s_act2, m_act2, va2;
    logic [1:0]  m_dir2;

    logic [1:0] codeS, codeM;
    logic s_act_d, m_act_d, video_active_d;
    logic [1:0] m_dir_d;

    always @(posedge clk) begin
    // Register hit test results
        s_lit1  <= s_lit;
        s_lit2  <= s_lit1;
        s_lit_d <= s_lit2;
        s_act1 <= s_act;  s_dir1 <= s_dir;  s_rx1 <= s_rx;  s_ry1 <= s_ry;
        m_act1 <= m_act;  m_dir1 <= m_dir;  m_rx1 <= m_rx;  m_ry1 <= m_ry;
        va1    <= video_active;


    // Compute memory addresses
        addrS  <= rot_addr(s_dir1, s_rx1, s_ry1);
        addrM  <= rot_addr(m_dir1, m_rx1, m_ry1);
        s_act2 <= s_act1;  m_act2 <= m_act1;  m_dir2 <= m_dir1;  va2 <= va1;
    
    // Block RAM read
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
    // UP/DOWN are blue, LEFT/RIGHT are red
    logic [5:0] fillc = (m_dir_d == 2'd0 || m_dir_d == 2'd1) ? BLUE : RED;
 
    // Priority mux, highest first: blanking, score, lit target outline,
    // moving arrow outline, moving arrow fill, idle target outline, background
    // A moving arrow covers an idle target; a pressed target stays on top
    logic [5:0] rgb;
    always @* begin
        if (!video_active_d)                     rgb = 6'b000000;
        else if (score_on_d)                     rgb = OUTLINE;
        else if (s_act_d && codeS == 2'b01 && s_lit_d)  rgb = YELLOW;
        else if (m_act_d && codeM == 2'b01)      rgb = OUTLINE;
        else if (m_act_d && codeM == 2'b10)      rgb = fillc;
        else if (s_act_d && codeS == 2'b01)      rgb = OUTLINE;
        else                                     rgb = BG;
    end
 
    assign vga_r = rgb[5:4];
    assign vga_g = rgb[3:2];
    assign vga_b = rgb[1:0];
endmodule
