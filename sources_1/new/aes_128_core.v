`timescale 1ns / 1ps

module aes_128_core (
    input  wire         clk,
    input  wire         rst_n,
    
    input  wire         start,
    output reg          done,
    
    input  wire [127:0] key,
    input  wire [127:0] plaintext,
    output reg  [127:0] ciphertext
);

    localparam IDLE    = 4'd0;
    localparam ROUND_0 = 4'd1;
    localparam ROUND_FINAL = 4'd11;
    localparam FINISH  = 4'd12;

    reg [3:0] state;
    reg [3:0] round_index;

    reg [127:0] current_state_matrix;
    reg [127:0] current_round_key;

    wire [127:0] sub_bytes_out;
    wire [127:0] shift_rows_out;
    wire [127:0] mix_columns_out;
    wire [127:0] next_round_key;
    
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : sbox_gen
            aes_sbox sbox_inst (
    .data_in(current_state_matrix[i*8 +: 8]),
    .data_out(sub_bytes_out[i*8 +: 8])
);
        end
    endgenerate

    aes_shift_rows shift_inst (
        .state_in(sub_bytes_out),
        .state_out(shift_rows_out)
    );

    generate
        for (i = 0; i < 4; i = i + 1) begin : mix_col_gen
            aes_mix_columns_32bit mix_inst (
    .col_in(shift_rows_out[i*32 +: 32]),
    .col_out(mix_columns_out[i*32 +: 32])
);
        end
    endgenerate

    aes_key_expansion key_expand_inst (
        .key_in(current_round_key),
        .round_index(round_index),
        .key_out(next_round_key)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            done <= 1'b0;
            round_index <= 4'd0;
            ciphertext <= 128'd0;
            current_state_matrix <= 128'd0;
            current_round_key <= 128'd0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        current_state_matrix <= plaintext ^ key;
                        current_round_key <= key;
                        round_index <= 4'd1;
                        state <= ROUND_0;
                    end
                end
                
                ROUND_0, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8, 4'd9: begin
                    current_state_matrix <= mix_columns_out ^ next_round_key;
                    current_round_key <= next_round_key;
                    round_index <= round_index + 1;
                    
                    if (round_index == 4'd9)
                        state <= ROUND_FINAL;
                    else
                        state <= state + 1;
                end
                
                ROUND_FINAL: begin
                    current_state_matrix <= shift_rows_out ^ next_round_key;
                    state <= FINISH;
                end
                
                FINISH: begin
                    ciphertext <= current_state_matrix;
                    done <= 1'b1;
                    state <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule