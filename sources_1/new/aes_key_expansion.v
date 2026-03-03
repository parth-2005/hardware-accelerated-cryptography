`timescale 1ns / 1ps

module aes_key_expansion (
    input  wire [127:0] key_in,
    input  wire [3:0]   round_index,
    output wire [127:0] key_out
);

    wire [31:0] w0, w1, w2, w3;
    assign {w0, w1, w2, w3} = key_in;

    wire [31:0] w0_next, w1_next, w2_next, w3_next;

    wire [31:0] rot_w3;
    wire [31:0] sub_w3;
    
    assign rot_w3 = {w3[23:0], w3[31:24]}; 
    
    aes_sbox sbox_0 (.data_in(rot_w3[31:24]), .data_out(sub_w3[31:24]));
    aes_sbox sbox_1 (.data_in(rot_w3[23:16]), .data_out(sub_w3[23:16]));
    aes_sbox sbox_2 (.data_in(rot_w3[15:8]),  .data_out(sub_w3[15:8]));
    aes_sbox sbox_3 (.data_in(rot_w3[7:0]),   .data_out(sub_w3[7:0]));

    reg [7:0] rcon;
    always @(*) begin
        case (round_index)
            4'd1:  rcon = 8'h01;
            4'd2:  rcon = 8'h02;
            4'd3:  rcon = 8'h04;
            4'd4:  rcon = 8'h08;
            4'd5:  rcon = 8'h10;
            4'd6:  rcon = 8'h20;
            4'd7:  rcon = 8'h40;
            4'd8:  rcon = 8'h80;
            4'd9:  rcon = 8'h1B;
            4'd10: rcon = 8'h36;
            default: rcon = 8'h00;
        endcase
    end

    assign w0_next = w0 ^ sub_w3 ^ {rcon, 24'h000000};
    
    assign w1_next = w1 ^ w0_next;
    assign w2_next = w2 ^ w1_next;
    assign w3_next = w3 ^ w2_next;

    assign key_out = {w0_next, w1_next, w2_next, w3_next};

endmodule