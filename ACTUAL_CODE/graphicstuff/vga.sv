module vga(
    input logic clk,
    output logic [9:0] col,
    output logic [9:0] row,
    output logic hsync,
    output logic vsync
);

// Start top left corner
initial begin
    col=0;
    row=0;
end

// Horizontal counter runs 0-799 and wraps 
// Each wrap advances the vertical counter which runs 0-524
always_ff @(posedge clk) begin
    if (col == 10'd799) begin
        col <= 10'd0;
        if (row == 10'd524)
            row <= 10'd0;
        else
            row <= row + 10'd1;
    end else begin
        col <= col + 10'd1;
    end
end

// HSYNC & VSYNC are within bounds of monitor screen
assign hsync = ~((col >= 10'd656) && (col < 10'd752));
assign vsync = ~((row >= 10'd490) && (row < 10'd492));

endmodule