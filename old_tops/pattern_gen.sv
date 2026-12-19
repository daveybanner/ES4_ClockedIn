module pattern_gen(

  input logic clk, 
  output logic [9:0] row,
  output logic [9:0] col,
  output [5:0] rgb
);

 // if (column < 320) rgb = 6'b111111; else rgb = 6'd0;

//endmodule


  logic [17:0] lfsr = 18'h1;

    // normal 512x512 starfield window
    wire in_area = !col[9] & !row[9];

    // 511 extra steps per frame, on a blanking line outside the window
    wire extra_steps = (row == 10'd512) && (col < 10'd511);

    always_ff @(posedge clk) begin
        if (in_area || extra_steps)
            lfsr <= {lfsr[16:0], lfsr[17] ^ lfsr[10]}; // x^18 + x^11 + 1
    end

    wire star_on = &lfsr[17:10];

    // only draw in the visible part of the window
    assign rgb = (in_area && star_on) ? lfsr[5:0] : 6'd0;


endmodule








/*
  wire display_on;
  wire [8:0] hpos;
  wire [8:0] vpos;
  wire [15:0] lfsr;

  hvsync_generator hvsync_gen(
    .clk(clk),
    .reset(reset),
    .hsync(hsync),
    .vsync(vsync),
    .display_on(display_on),
    .hpos(hpos),
    .vpos(vpos)
  );
  // enable LFSR only in 256x256 area
  wire in_area = !hpos[8] & !vpos[8];
  
  // 255 extra LFSR steps per frame on a line outside the window
  wire extra = (vpos == 9'd300) && (hpos < 9'd255);


  wire star_enable = in_area | extra;

  // LFSR with period = 2^16-1 = 256*256-1
  LFSR #(16'b1000000001011,0) lfsr_gen(
    .clk(clk),
    .reset(reset),
    .enable(star_enable),
    .lfsr(lfsr));

  wire star_on = &lfsr[15:9]; // all 7 bits must be set
  assign rgb = (extra && display_on && star_on) ? lfsr[2:0] : 0;

endmodule
*/