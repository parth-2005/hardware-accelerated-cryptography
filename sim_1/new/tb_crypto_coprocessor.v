`timescale 1ns / 1ps

module tb_crypto_coprocessor();

    reg         clk;
    reg         rst_n;
    
    reg [63:0]  s_axis_tdata;
    reg [2:0]   s_axis_tdest;
    reg         s_axis_tvalid;
    wire        s_axis_tready;
    
    wire [63:0] m_axis_tdata;
    wire        m_axis_tvalid;
    reg         m_axis_tready;

    crypto_coprocessor dut (
        .clk(clk), .rst_n(rst_n),
        .s_axis_tdata(s_axis_tdata), .s_axis_tdest(s_axis_tdest),
        .s_axis_tvalid(s_axis_tvalid), .s_axis_tready(s_axis_tready),
        .m_axis_tdata(m_axis_tdata), .m_axis_tvalid(m_axis_tvalid),
        .m_axis_tready(m_axis_tready)
    );

    always #5 clk = ~clk;

    task send_axis_beat(input [63:0] data, input [2:0] opcode);
        begin
            s_axis_tdata  = data;
            s_axis_tdest  = opcode;
            s_axis_tvalid = 1'b1;
            wait(s_axis_tready == 1'b1);
            @(posedge clk); 
            #1;
        end
    endtask

    initial begin
        clk = 0; rst_n = 0;
        s_axis_tdata = 0; s_axis_tdest = 0; s_axis_tvalid = 0;
        m_axis_tready = 1'b1;

        $display("=== Starting Top-Level System Simulation ===");
        #20 rst_n = 1; #10;

        $display("Time: %0t | Transmitting AES Key (2 Beats)...", $time);
        send_axis_beat(64'hABF7158809CF4F3C, 3'b001);
        send_axis_beat(64'h2B7E151628AED2A6, 3'b001);
        s_axis_tvalid = 0; 
        #30;

        $display("Time: %0t | Transmitting AES Plaintext (2 Beats)...", $time);
        send_axis_beat(64'hE93D7E117393172A, 3'b011);
        send_axis_beat(64'h6BC1BEE22E409F96, 3'b011);
        s_axis_tvalid = 0; 
        
        $display("Time: %0t | Waiting for AES Engine...", $time);
        wait(m_axis_tvalid == 1'b1);
        #1;
        $display("AES OUT [Beat 0] : %h", m_axis_tdata);
        @(posedge clk); #1;
        $display("AES OUT [Beat 1] : %h", m_axis_tdata);
        #50;

        $display("Time: %0t | Transmitting SHA-256 Message (8 Beats)...", $time);
        send_axis_beat(64'h0000000000000018, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h0000000000000000, 3'b010);
        send_axis_beat(64'h6162638000000000, 3'b010);
        s_axis_tvalid = 0;

        $display("Time: %0t | Waiting for SHA-256 Engine (~640ns)...", $time);
        wait(m_axis_tvalid == 1'b1); 
        #1; 
        $display("SHA OUT [Beat 0] : %h", m_axis_tdata);
        @(posedge clk); #1;
        $display("SHA OUT [Beat 1] : %h", m_axis_tdata);
        @(posedge clk); #1;
        $display("SHA OUT [Beat 2] : %h", m_axis_tdata);
        @(posedge clk); #1;
        $display("SHA OUT [Beat 3] : %h", m_axis_tdata);

        $display("=== System Test Complete ===");
        #50 $finish;
    end

endmodule