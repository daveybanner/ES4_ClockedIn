module score_display #(
    parameter logic [9:0] X0 = 10'd460,   // top-left corner of the number
    parameter logic [9:0] Y0 = 10'd20
) (
    input  logic        clk,
    input  logic [9:0]  x, y,       // current pixel
    input  logic [15:0] value,      // 4 BCD digits, e.g. score
    output logic        on          // 1 = this pixel is part of a digit
);
    // bit 4 = leftmost pixel
    function automatic logic [4:0] digit_row(input logic [3:0] d, input logic [2:0] row);
        logic [34:0] g;
        case (d)
            4'd0: g = 35'b01110100011001110101110011000101110;
            4'd1: g = 35'b00100011000010000100001000010001110;
            4'd2: g = 35'b01110100010000100010001000100011111;
            4'd3: g = 35'b11110000010000101110000010000111110;
            4'd4: g = 35'b00010001100101010010111110001000010;
            4'd5: g = 35'b11111100001111000001000011000101110;
            4'd6: g = 35'b00110010001000011110100011000101110;
            4'd7: g = 35'b11111000010001000100010000100001000;
            4'd8: g = 35'b01110100011000101110100011000101110;
            4'd9: g = 35'b01110100011000101111000010001001100;
            default: g = 35'b0;
        endcase
        digit_row = (row < 3'd7) ? g[34 - row*5 -: 5] : 5'b0;
    endfunction

    logic [9:0] dx, dy;
    logic [1:0] place;
    logic [2:0] fx, fy;
    logic [3:0] digit;
    logic       in_box;
    logic [4:0] bits;

    assign dx     = x - X0;
    assign dy     = y - Y0;
    assign in_box = (x >= X0) && (x < X0 + 10'd128) && (y >= Y0) && (y < Y0 + 10'd28);
    assign place  = dx[6:5];   // dx / 32
    assign fx     = dx[4:2];   // (dx % 32) / 4
    assign fy     = dy[4:2];   // dy / 4

    // pick the digit for this place value
    always_comb
        case (place)
            2'd0:    digit = value[15:12];
            2'd1:    digit = value[11:8];
            2'd2:    digit = value[7:4];
            default: digit = value[3:0];
        endcase

    assign bits = digit_row(digit, fy);

    always_ff @(posedge clk)
        on <= in_box && (fx < 3'd5) && bits[3'd4 - fx];
endmodule