`timescale 1ns / 1ps

module crypto_coprocessor (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [63:0] s_axis_tdata,
    input  wire [2:0]  s_axis_tdest,
    input  wire        s_axis_tvalid,
    output reg         s_axis_tready,

    output reg  [63:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready
);

    localparam IDLE       = 3'b000;
    localparam LOAD_DATA  = 3'b001;
    localparam EXECUTE    = 3'b010;
    localparam WRITE_OUT  = 3'b011;

    localparam OP_LOAD_KEY_AES = 3'b001;
    localparam OP_EXEC_SHA256  = 3'b010;
    localparam OP_EXEC_AES     = 3'b011;

    reg [2:0] current_state, next_state;

    reg [63:0] data_buffer [0:7];
    reg [3:0]  beat_counter;
    
    reg [2:0]  opcode_reg;        
    reg [3:0]  target_beats_in;
    reg [3:0]  target_beats_out;

    reg [127:0] aes_key_reg;

    reg  aes_start;
    wire aes_done;
    wire [127:0] aes_ciphertext;
    
    reg  sha_start;
    wire sha_done;
    wire [255:0] sha_hash;

    aes_128_core aes_inst (
        .clk(clk), .rst_n(rst_n), .start(aes_start), .done(aes_done), .key(aes_key_reg),
        .plaintext({data_buffer[1], data_buffer[0]}),
        .ciphertext(aes_ciphertext)
    );

    sha256_core sha_inst (
        .clk(clk), .rst_n(rst_n), .start(sha_start), .done(sha_done),
        .message_block({data_buffer[7], data_buffer[6], data_buffer[5], data_buffer[4],
                        data_buffer[3], data_buffer[2], data_buffer[1], data_buffer[0]}),
        .hash_out(sha_hash)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= IDLE;
            beat_counter <= 4'd0;
            aes_key_reg <= 128'd0;
            opcode_reg <= 3'd0;
            target_beats_in <= 4'd0;
            target_beats_out <= 4'd0;
            
            data_buffer[0] <= 64'd0; data_buffer[1] <= 64'd0;
            data_buffer[2] <= 64'd0; data_buffer[3] <= 64'd0;
            data_buffer[4] <= 64'd0; data_buffer[5] <= 64'd0;
            data_buffer[6] <= 64'd0; data_buffer[7] <= 64'd0;
        end else begin
            current_state <= next_state;
            
            if (current_state == IDLE && s_axis_tvalid) begin
                opcode_reg <= s_axis_tdest;
                if (s_axis_tdest == OP_EXEC_SHA256) begin
                    target_beats_in  <= 4'd8;
                    target_beats_out <= 4'd4;
                end else begin
                    target_beats_in  <= 4'd2;
                    target_beats_out <= 4'd2;
                end
            end
            
            if (current_state == EXECUTE && next_state != EXECUTE) begin
                beat_counter <= 4'd0;
            end 
            else if (current_state == WRITE_OUT && next_state == IDLE) begin
                beat_counter <= 4'd0;
            end 
            else if ((current_state == IDLE || current_state == LOAD_DATA) && s_axis_tvalid && s_axis_tready) begin
                data_buffer[beat_counter] <= s_axis_tdata;
                beat_counter <= beat_counter + 1;
            end 
            else if (current_state == WRITE_OUT && m_axis_tready && m_axis_tvalid) begin
                beat_counter <= beat_counter + 1;
            end

            if (current_state == EXECUTE && opcode_reg == OP_LOAD_KEY_AES) begin
                aes_key_reg <= {data_buffer[1], data_buffer[0]};
            end
        end
    end

    always @(*) begin
        next_state = current_state; 
        s_axis_tready = 1'b0;
        m_axis_tvalid = 1'b0;
        aes_start = 1'b0;
        sha_start = 1'b0;
        m_axis_tdata = 64'd0;

        case (current_state)
            IDLE: begin
                s_axis_tready = 1'b1;
                if (s_axis_tvalid) begin
                    next_state = LOAD_DATA;
                end
            end

            LOAD_DATA: begin
                s_axis_tready = 1'b1;
                if (beat_counter == target_beats_in) begin
                    s_axis_tready = 1'b0;
                    next_state = EXECUTE;
                end
            end

            EXECUTE: begin
                if (opcode_reg == OP_LOAD_KEY_AES) begin
                    next_state = IDLE;
                end 
                else if (opcode_reg == OP_EXEC_AES) begin
                    aes_start = 1'b1;
                    if (aes_done) next_state = WRITE_OUT;
                end
                else if (opcode_reg == OP_EXEC_SHA256) begin
                    sha_start = 1'b1;
                    if (sha_done) next_state = WRITE_OUT;
                end
                else begin
                    next_state = IDLE; 
                end
            end

            WRITE_OUT: begin
                m_axis_tvalid = 1'b1;
                
                if (opcode_reg == OP_EXEC_SHA256) begin
                    case (beat_counter)
                        4'd0: m_axis_tdata = sha_hash[63:0];
                        4'd1: m_axis_tdata = sha_hash[127:64];
                        4'd2: m_axis_tdata = sha_hash[191:128];
                        4'd3: m_axis_tdata = sha_hash[255:192];
                        default: m_axis_tdata = 64'd0;
                    endcase
                end else begin
                    if (beat_counter == 4'd0) m_axis_tdata = aes_ciphertext[63:0];
                    else m_axis_tdata = aes_ciphertext[127:64];
                end

                if (m_axis_tready && (beat_counter == target_beats_out - 1)) begin
                    next_state = IDLE;
                end
            end
            
            default: next_state = IDLE;
        endcase
    end

endmodule