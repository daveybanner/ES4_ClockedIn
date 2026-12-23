module top (
    input logic cont_in,
    input logic rst,
    output logic latch, cont_clk, int_clk,
    output logic [3:0] directions
);
    logic clk;
    SB_HFOSC #(
        .CLKHF_DIV("0b00")
    ) osc (
        .CLKHFPU(1'b1), // Power up
        .CLKHFEN(1'b1), // Enable
        .CLKHF(clk) // Clock output
    );

    assign int_clk = clk;

    logic NESclk;
    logic [10:0] NEScount;

    controller_counter cont_counter1(.clk(clk), .rst(rst), .NESclk(NESclk), .NEScount(NEScount));

    // This generates 15 clock signals per latch, but these extra wasted signals should just give processing headroom
    always_comb begin
        if (NEScount[3:0] == 4'b0000) begin
            latch = 1'b1;
        end else begin
            latch = 1'b0;
        end
        cont_clk = latch ? 1'b0 : NESclk;
    end

    logic [7:0] buttons;
    shift_reg shift_reg1(.clk(cont_clk), .rst(latch), .inp(cont_in), .q(buttons));

    assign directions = buttons[3:0] // Only take U,D,L,R as outputs where U = dir[3], D = dir[2], L = dir[1], R = dir[0]

endmodule