`timescale 1ns / 1ps

module aes_mix_columns_32bit (
    input  wire [31:0] col_in,
    output wire [31:0] col_out
);

    wire [7:0] s0, s1, s2, s3;
    wire [7:0] s0_x2, s1_x2, s2_x2, s3_x2;

    assign s0 = col_in[31:24];
    assign s1 = col_in[23:16];
    assign s2 = col_in[15:8];
    assign s3 = col_in[7:0];

    assign s0_x2 = (s0[7]) ? ((s0 << 1) ^ 8'h1b) : (s0 << 1);
    assign s1_x2 = (s1[7]) ? ((s1 << 1) ^ 8'h1b) : (s1 << 1);
    assign s2_x2 = (s2[7]) ? ((s2 << 1) ^ 8'h1b) : (s2 << 1);
    assign s3_x2 = (s3[7]) ? ((s3 << 1) ^ 8'h1b) : (s3 << 1);

    assign col_out[31:24] = s0_x2 ^ (s1_x2 ^ s1) ^ s2 ^ s3;
    
    assign col_out[23:16] = s0 ^ s1_x2 ^ (s2_x2 ^ s2) ^ s3;
    
    assign col_out[15:8]  = s0 ^ s1 ^ s2_x2 ^ (s3_x2 ^ s3);
    
    assign col_out[7:0]   = (s0_x2 ^ s0) ^ s1 ^ s2 ^ s3_x2;

endmodule