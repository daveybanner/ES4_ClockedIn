
`timescale 1ns/1ps

module random_gen_print_tb;

    logic clk = 1'b0;
    logic start = 1'b0;
    logic diff = 1'b1;
    logic beat = 1'b0;

    wire [3:0] outputarrows;

    integer write_count = 0;
    integer i;

    always #5 clk = ~clk;

    ramtopandrandom dut (
        .clk(clk),
        .start(start),
        .diff(diff),
        .beat(beat),
        .outputarrows(outputarrows)
    );

    // Count successful RAM writes.
    always @(posedge clk) begin
        if (dut.we)
            write_count = write_count + 1;
    end

    initial begin
        $dumpvars(0, random_gen_print_tb);

        $display("==================================");
        $display(" RANDOM GENERATOR RAM TEST");
        $display("==================================");

        // Allow the generator to fill all 512 RAM addresses.
        wait(write_count >= 512);

        // Simulate the human pressing start.
        @(negedge clk);
        start = 1'b1;

        // Allow the final write and start transition to settle.
        @(posedge clk);
        #1;

        $display("");
        $display("START PRESSED");
        $display("Successful RAM writes: %0d", write_count);
        $display("");
        $display("RAM CONTENTS:");
        $display("----------------------------------");

        // Read all 512 RAM entries directly.
        for (i = 0; i < 512; i = i + 1) begin
            $display("Address %03d: %b (0x%h)",
                i,
                dut.looper_ram.mem[i],
                dut.looper_ram.mem[i]
            );
        end

        $display("----------------------------------");
        $display("RAM DUMP COMPLETE");

        $finish;
    end

endmodule
