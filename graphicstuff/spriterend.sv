module spriterend(
    input  wire        clk,
    input  wire [9:0]  x, y,            // current VGA pixel
    input  wire        video_active,
    input  wire [3:0]  move_en,         // show moving arrow in column 0..3
    input  wire [9:0]  my0, my1, my2, my3, // top y of each moving arrow
    output logic [1:0] vga_r, vga_g, vga_b
);
    localparam W = 92;
    localparam H = 92;
    localparam N = 92;

    // Column x positions (same for stationary and moving arrows)
    localparam [9:0] CX0 = 10'd121, CX1 = 10'd223, CX2 = 10'd325, CX3 = 10'd427;
    localparam [9:0] SY  = 10'd50;           // y of the stationary outline row

    // Direction per column: 0=up 1=down 2=left 3=right
    localparam [1:0] DIR0 = 2'd2;  // left
    localparam [1:0] DIR1 = 2'd1;  // down
    localparam [1:0] DIR2 = 2'd0;  // up
    localparam [1:0] DIR3 = 2'd3;  // right

    // Colors {R,G,B}, 2 bits each
    localparam [5:0] BG      = 6'b101010;    // light gray so black outlines show
    localparam [5:0] OUTLINE = 6'b000000;
    localparam [5:0] BLUE    = 6'b000011;
    localparam [5:0] RED     = 6'b110000;

    // One stored image per set (same .mem file, so each set gets its own read port)
    (* ram_style = "block" *) logic [1:0] memS [0:N*N-1];
    (* ram_style = "block" *) logic [1:0] memM [0:N*N-1];
    initial begin
        $readmemb("WORRA.mem", memS);
        $readmemb("WORRA.mem", memM);
    end

    // ---------------- Stationary set: which column is under this pixel ----------------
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

    // ---------------- Moving set ----------------
    wire [3:0] min_;
    assign min_[0] = move_en[0] && (x >= CX0) && (x < CX0 + W) && (y >= my0) && (y < my0 + H);
    assign min_[1] = move_en[1] && (x >= CX1) && (x < CX1 + W) && (y >= my1) && (y < my1 + H);
    assign min_[2] = move_en[2] && (x >= CX2) && (x < CX2 + W) && (y >= my2) && (y < my2 + H);
    assign min_[3] = move_en[3] && (x >= CX3) && (x < CX3 + W) && (y >= my3) && (y < my3 + H);

    logic       m_act;
    logic [1:0] m_dir;
    logic [9:0] m_rx, m_ry;
    always @* begin
        m_act = 1'b1; m_dir = 2'd0; m_rx = 10'd0; m_ry = 10'd0;
        if      (min_[0]) begin m_dir = DIR0; m_rx = x - CX0; m_ry = y - my0; end
        else if (min_[1]) begin m_dir = DIR1; m_rx = x - CX1; m_ry = y - my1; end
        else if (min_[2]) begin m_dir = DIR2; m_rx = x - CX2; m_ry = y - my2; end
        else if (min_[3]) begin m_dir = DIR3; m_rx = x - CX3; m_ry = y - my3; end
        else m_act = 1'b0;
    end

    // ---------------- Rotation: pick source pixel in the stored up arrow ----------------
    function automatic [13:0] rot_addr(input [1:0] dir, input [9:0] rx, input [9:0] ry);
        logic [6:0] sx, sy;
        begin
            case (dir)
                2'd0: begin sx = rx[6:0];          sy = ry[6:0];          end // up
                2'd1: begin sx = rx[6:0];          sy = 7'd91 - ry[6:0];  end // down
                2'd2: begin sx = ry[6:0];          sy = rx[6:0];          end // left
                default: begin sx = ry[6:0];       sy = 7'd91 - rx[6:0];  end // right
            endcase
            rot_addr = sy * N + sx;
        end
    endfunction

    // Step 1 registers: which arrow, and where inside it
    logic       s_act1, m_act1, va1;
    logic [1:0] s_dir1, m_dir1;
    logic [9:0] s_rx1, s_ry1, m_rx1, m_ry1;

    // Step 2 registers: memory addresses
    logic [13:0] addrS, addrM;
    logic        s_act2, m_act2, va2;
    logic [1:0]  m_dir2;

    // Step 3 registers: pixel read from memory
    logic [1:0] codeS, codeM;
    logic       s_act_d, m_act_d, video_active_d;
    logic [1:0] m_dir_d;

    always @(posedge clk) begin
        // Step 1
        s_act1 <= s_act;  s_dir1 <= s_dir;  s_rx1 <= s_rx;  s_ry1 <= s_ry;
        m_act1 <= m_act;  m_dir1 <= m_dir;  m_rx1 <= m_rx;  m_ry1 <= m_ry;
        va1    <= video_active;

        // Step 2
        addrS  <= rot_addr(s_dir1, s_rx1, s_ry1);
        addrM  <= rot_addr(m_dir1, m_rx1, m_ry1);
        s_act2 <= s_act1;  m_act2 <= m_act1;  m_dir2 <= m_dir1;  va2 <= va1;

        // Step 3
        codeS   <= memS[addrS];
        codeM   <= memM[addrM];
        s_act_d <= s_act2;  m_act_d <= m_act2;  m_dir_d <= m_dir2;
        video_active_d <= va2;
    end

    // ---------------- Output mux: moving on top, stationary below, then background ----------------
    wire [5:0] fillc = (m_dir_d == 2'd0 || m_dir_d == 2'd1) ? BLUE : RED;  // up/down blue, left/right red

    logic [5:0] rgb;
    always @* begin
        if (!video_active_d)
            rgb = 6'b000000;
        else if (m_act_d && codeM == 2'b01)
            rgb = OUTLINE;
        else if (m_act_d && codeM == 2'b10)
            rgb = fillc;
        else if (s_act_d && codeS == 2'b01)   // stationary set is outline only
            rgb = OUTLINE;
        else
            rgb = BG;
    end

    assign vga_r = rgb[5:4];
    assign vga_g = rgb[3:2];
    assign vga_b = rgb[1:0];
endmodule