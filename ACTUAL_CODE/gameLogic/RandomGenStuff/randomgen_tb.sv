`timescale 1ns/1ps

module random_gen_tb;
    logic clk = 1'b0;
    logic start_short = 1'b0;
    logic start_long  = 1'b0;
    logic diff = 1'b1;

    wire [3:0] arrows_short;
    wire [3:0] arrows_long;
    wire skip_short;
    wire skip_long;

    logic [31:0] short_truncate;
    logic [31:0] short_weight;
    logic [31:0] long_truncate;
    logic [31:0] long_weight;

    integer i;
    logic failed = 1'b0;

    // 100 MHz test clock: 10 ns period.
    always #5 clk = ~clk;

    random_gen dut_short (
        .clk(clk), .start(start_short), .diff(diff),
        .arrows(arrows_short), .skip(skip_short)
    );

    random_gen dut_long (
        .clk(clk), .start(start_long), .diff(diff),
        .arrows(arrows_long), .skip(skip_long)
    );

    initial begin
        $display("Testing random_gen LFSR seeding / enable behavior");
        $display("Both instances begin from the same fixed seeds.");

        // Let both generators run for 1000 clocks, then freeze the first.
        repeat (1000) @(posedge clk);
        @(negedge clk);
        start_short = 1'b1;
        @(posedge clk);
        #1;
        short_truncate = dut_short.truncate;
        short_weight   = dut_short.weight;

        // Keep the second generator running for another 1500 clocks.
        repeat (1500) @(posedge clk);
        @(negedge clk);
        start_long = 1'b1;
        @(posedge clk);
        #1;
        long_truncate = dut_long.truncate;
        long_weight   = dut_long.weight;

        $display("");
        $display("After 1000 clocks before start:");
        $display("  truncate = %h", short_truncate);
        $display("  weight   = %h", short_weight);
        $display("  arrows   = %b", arrows_short);
        $display("");
        $display("After 2500 clocks before start:");
        $display("  truncate = %h", long_truncate);
        $display("  weight   = %h", long_weight);
        $display("  arrows   = %b", arrows_long);

        // Confirm both LFSRs stop changing once their start goes high.
        repeat (20) @(posedge clk);
        #1;
        if (dut_short.truncate !== short_truncate ||
            dut_short.weight   !== short_weight) begin
            $display("FAIL: short-wait LFSR changed after start.");
            failed = 1'b1;
        end
        if (dut_long.truncate !== long_truncate ||
            dut_long.weight   !== long_weight) begin
            $display("FAIL: long-wait LFSR changed after start.");
            failed = 1'b1;
        end

        // Different wait lengths should produce different captured states.
        if (short_truncate === long_truncate) begin
            $display("FAIL: truncate LFSR states are identical.");
            failed = 1'b1;
        end
        if (short_weight === long_weight) begin
            $display("FAIL: weight LFSR states are identical.");
            failed = 1'b1;
        end

        if (!failed)
            $display("PASS: both LFSRs advance, freeze on start, and have different states for different wait lengths.");

        `ifndef APIO_SIM
            if (failed) $fatal(1, "random_gen_tb FAILED");
        `endif
        $finish;
    end
endmodule
