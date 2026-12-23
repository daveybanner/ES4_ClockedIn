module buttons (
    input  logic       clk,
    input  logic       btn_left,
    input  logic       btn_up,
    input  logic       btn_down,
    input  logic       btn_right,
    output logic [3:0] player // 1000 left, 0100 up, 0010 down, 0001 right
);
    // 2^18 cycles at 25.125 MHz = 10.4 ms
    logic [17:0] tick = 18'd0;
    initial player = 4'b0000;
 
    // on every clock edge of the vga, make player's arrow the button press
    always_ff @(posedge clk) begin
        tick <= tick + 18'd1;
        if (tick == 18'd0)
            player <= {btn_left, btn_up, btn_down, btn_right};
    end
endmodule
 