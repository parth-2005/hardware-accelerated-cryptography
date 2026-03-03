`timescale 1ns / 1ps

module tb_sha256();

    reg          clk;
    reg          rst_n;
    reg          start;
    wire         done;
    reg  [511:0] message_block;
    wire [255:0] hash_out;

    sha256_core dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .done(done),
        .message_block(message_block),
        .hash_out(hash_out)
    );

    always #5 clk = ~clk; 

    wire [255:0] expected_hash = 256'hBA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD;

    initial begin
        clk = 0;
        rst_n = 0;
        start = 0;
        
        message_block = 512'h61626380000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000018;

        $display("=== Starting SHA-256 Hardware Simulation ===");
        $display("Time: %0t | Applying Reset...", $time);

        #20 rst_n = 1;
        #10;

        $display("Time: %0t | Pulsing Start Signal...", $time);
        start = 1;
        #10;
        start = 0;

        $display("Time: %0t | Waiting for hash to complete (approx 64 cycles)...", $time);
        wait(done == 1'b1);
        
        $display("Time: %0t | Hashing Complete!", $time);
        $display("-------------------------------------------");
        $display("Expected Hash : %h", expected_hash);
        $display("Hardware Hash : %h", hash_out);
        $display("-------------------------------------------");

        if (hash_out === expected_hash) begin
            $display(">>> TEST PASSED! SHA-256 core mathematically verified. <<<");
        end else begin
            $display(">>> TEST FAILED! Output does not match golden vector. <<<");
        end
        
        #50 $finish;
    end

endmodule