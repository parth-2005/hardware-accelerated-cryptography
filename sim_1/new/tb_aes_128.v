`timescale 1ns / 1ps

module tb_aes_128();

    reg          clk;
    reg          rst_n;
    reg          start;
    wire         done;
    reg  [127:0] key;
    reg  [127:0] plaintext;
    wire [127:0] ciphertext;

    aes_128_core dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .done(done),
        .key(key),
        .plaintext(plaintext),
        .ciphertext(ciphertext)
    );

    always #5 clk = ~clk; 

    wire [127:0] expected_ciphertext = 128'h3AD77BB40D7A3660A89ECAF32466EF97;

    initial begin
        clk = 0;
        rst_n = 0;
        start = 0;
        
        key       = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
        plaintext = 128'h6BC1BEE22E409F96E93D7E117393172A;

        $display("=== Starting AES-128 Hardware Simulation ===");
        $display("Time: %0t | Applying Reset...", $time);

        #20 rst_n = 1;
        #10;

        $display("Time: %0t | Pulsing Start Signal...", $time);
        start = 1;
        #10;
        start = 0;

        $display("Time: %0t | Waiting for encryption to complete...", $time);
        wait(done == 1'b1);
        
        $display("Time: %0t | Encryption Complete!", $time);
        $display("-------------------------------------------");
        $display("Expected CT : %h", expected_ciphertext);
        $display("Hardware CT : %h", ciphertext);
        $display("-------------------------------------------");

        if (ciphertext === expected_ciphertext) begin
            $display(">>> TEST PASSED! Hardware mathematically verified. <<<");
        end else begin
            $display(">>> TEST FAILED! Output does not match golden vector. <<<");
        end
        
        #50 $finish;
    end

endmodule