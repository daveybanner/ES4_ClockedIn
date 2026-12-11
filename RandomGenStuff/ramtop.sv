//ramtop
//By: Ellis Verminski
//12/10/26
//Purpose: Write in inputs into RAM to create a buffer for gameplay, Read 
//arrows out on beat to send into game logic.


module ramtop(
    input logic [3:0] inputarrows,
    input logic skip,
    input logic start,
    input logic beat,
    input logic clk,
    output logic [3:0] outputarrows

);

    //Internal Logic (both read and write)
    logic [8:0] wordline = 9'd0;
    logic [3:0] ram_r_data;

    //Writing to RAM
    always_ff @(posedge clk) begin
        if (!start) begin
            //Increment Worldline
            if (!skip) begin
                wordline <= wordline + 9'd1;
            end end
        else if (beat) begin
                wordline <= wordline + 9'd1;
            end
    end


    //Output logic
    assign outputarrows = ram_r_data;




    //Instantaniate RAM
    ramdp #(
      .WORD_SIZE(4),
      .N_WORDS(512),
      .ADDR_WIDTH(9)
    ) looper_ram (
      .clk (clk),
      .r_addr (wordline),
      .r_data (ram_r_data),
      .w_addr (wordline),
      .w_data (inputarrows),
      .w_enable(!start && !skip)
    );



endmodule