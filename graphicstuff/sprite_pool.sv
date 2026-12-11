module sprite_pool #(
    parameter int N        = 16,
    parameter int SPR_W    = 16,
    parameter int SPR_H    = 16,
    parameter int SCREEN_W = 640,
    parameter int SCREEN_H = 480,
    parameter int SPEED    = 1            // pixels per frame
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        frame_tick,       // 1-cycle pulse once per frame (e.g. at start of vblank)

    // spawn interface
    input  logic        spawn_req,
    input  logic [9:0]  spawn_x,
    input  logic [3:0]  spawn_id,         // which sprite image

    // pixel interface
    input  logic [9:0]  px, py,           // current pixel being drawn
    output logic        hit,              // some sprite covers this pixel
    output logic [3:0]  hit_id,
    output logic [$clog2(SPR_W)-1:0] hit_u,
    output logic [$clog2(SPR_H)-1:0] hit_v
);

    typedef struct packed {
        logic              active;
        logic signed [11:0] y;            // signed so it can go negative (off the top)
        logic [9:0]        x;
        logic [3:0]        id;
    } sprite_t;

    sprite_t spr [N];

    // ---------- free-slot search (priority encoder) ----------
    logic [$clog2(N)-1:0] free_idx;
    logic                 have_free;

    always_comb begin
        have_free = 1'b0;
        free_idx  = '0;
        for (int i = N-1; i >= 0; i--) begin   // lowest free index wins
            if (!spr[i].active) begin
                have_free = 1'b1;
                free_idx  = i[$clog2(N)-1:0];
            end
        end
    end

    // ---------- state update ----------
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < N; i++) spr[i].active <= 1'b0;
        end else begin
            // move + retire, once per frame
            if (frame_tick) begin
                for (int i = 0; i < N; i++) begin
                    if (spr[i].active) begin
                        spr[i].y <= spr[i].y - SPEED;
                        if (spr[i].y <= -SPR_H)       // fully off the top
                            spr[i].active <= 1'b0;
                    end
                end
            end

            // spawn at the bottom (later assignment wins over the move above for that slot)
            if (spawn_req && have_free) begin
                spr[free_idx].active <= 1'b1;
                spr[free_idx].x      <= spawn_x;
                spr[free_idx].y      <= SCREEN_H;     // just below the visible area
                spr[free_idx].id     <= spawn_id;
            end
        end
    end

    // ---------- per-pixel hit test (all slots in parallel) ----------
    always_comb begin
        hit    = 1'b0;
        hit_id = '0;
        hit_u  = '0;
        hit_v  = '0;
        for (int i = 0; i < N; i++) begin           // later i = higher draw priority
            if (spr[i].active &&
                px >= spr[i].x && px < spr[i].x + SPR_W &&
                $signed({1'b0, py}) >= spr[i].y &&
                $signed({1'b0, py}) <  spr[i].y + SPR_H) begin
                hit    = 1'b1;
                hit_id = spr[i].id;
                hit_u  = px - spr[i].x;
                hit_v  = py - spr[i].y;
            end
        end
    end
endmodule