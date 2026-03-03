`timescale 1ns / 1ps

module sha256_core (
    input  wire         clk,
    input  wire         rst_n,
    
    input  wire         start,
    output reg          done,
   
    input  wire [511:0] message_block,
    output reg  [255:0] hash_out
);

    localparam IDLE    = 2'b00;
    localparam COMP_T  = 2'b01;
    localparam COMP_UP = 2'b10;
    localparam FINISH  = 2'b11;

    reg [1:0] state;
    reg [6:0] round_counter;

    reg [31:0] a, b, c, d, e, f, g, h;

    reg [31:0] T1_reg, T2_reg;

    wire [31:0] H0 = 32'h6a09e667;
    wire [31:0] H1 = 32'hbb67ae85;
    wire [31:0] H2 = 32'h3c6ef372;
    wire [31:0] H3 = 32'ha54ff53a;
    wire [31:0] H4 = 32'h510e527f;
    wire [31:0] H5 = 32'h9b05688c;
    wire [31:0] H6 = 32'h1f83d9ab;
    wire [31:0] H7 = 32'h5be0cd19;

    wire [31:0] ch_val  = (e & f) ^ (~e & g);
    wire [31:0] maj_val = (a & b) ^ (a & c) ^ (b & c);

    wire [31:0] sum0_val = {a[1:0], a[31:2]} ^ {a[12:0], a[31:13]} ^ {a[21:0], a[31:22]};

    wire [31:0] sum1_val = {e[5:0], e[31:6]} ^ {e[10:0], e[31:11]} ^ {e[24:0], e[31:25]};

    reg [31:0] w [0:15];

    wire [31:0] w_minus_15 = w[1];
    wire [31:0] s0_w = {w_minus_15[6:0], w_minus_15[31:7]} ^ 
                       {w_minus_15[17:0], w_minus_15[31:18]} ^ 
                       (w_minus_15 >> 3);

    wire [31:0] w_minus_2 = w[14];
    wire [31:0] s1_w = {w_minus_2[16:0], w_minus_2[31:17]} ^ 
                       {w_minus_2[18:0], w_minus_2[31:19]} ^ 
                       (w_minus_2 >> 10);

    wire [31:0] next_w = s1_w + w[9] + s0_w + w[0];
    wire [31:0] current_w = (round_counter < 16) ? w[0] : next_w;

    reg [31:0] k_t;
    always @(*) begin
        case (round_counter)
            7'd0:  k_t = 32'h428a2f98; 7'd1:  k_t = 32'h71374491; 7'd2:  k_t = 32'hb5c0fbcf; 7'd3:  k_t = 32'he9b5dba5;
            7'd4:  k_t = 32'h3956c25b; 7'd5:  k_t = 32'h59f111f1; 7'd6:  k_t = 32'h923f82a4; 7'd7:  k_t = 32'hab1c5ed5;
            7'd8:  k_t = 32'hd807aa98; 7'd9:  k_t = 32'h12835b01; 7'd10: k_t = 32'h243185be; 7'd11: k_t = 32'h550c7dc3;
            7'd12: k_t = 32'h72be5d74; 7'd13: k_t = 32'h80deb1fe; 7'd14: k_t = 32'h9bdc06a7; 7'd15: k_t = 32'hc19bf174;
            7'd16: k_t = 32'he49b69c1; 7'd17: k_t = 32'hefbe4786; 7'd18: k_t = 32'h0fc19dc6; 7'd19: k_t = 32'h240ca1cc;
            7'd20: k_t = 32'h2de92c6f; 7'd21: k_t = 32'h4a7484aa; 7'd22: k_t = 32'h5cb0a9dc; 7'd23: k_t = 32'h76f988da;
            7'd24: k_t = 32'h983e5152; 7'd25: k_t = 32'ha831c66d; 7'd26: k_t = 32'hb00327c8; 7'd27: k_t = 32'hbf597fc7;
            7'd28: k_t = 32'hc6e00bf3; 7'd29: k_t = 32'hd5a79147; 7'd30: k_t = 32'h06ca6351; 7'd31: k_t = 32'h14292967;
            7'd32: k_t = 32'h27b70a85; 7'd33: k_t = 32'h2e1b2138; 7'd34: k_t = 32'h4d2c6dfc; 7'd35: k_t = 32'h53380d13;
            7'd36: k_t = 32'h650a7354; 7'd37: k_t = 32'h766a0abb; 7'd38: k_t = 32'h81c2c92e; 7'd39: k_t = 32'h92722c85;
            7'd40: k_t = 32'ha2bfe8a1; 7'd41: k_t = 32'ha81a664b; 7'd42: k_t = 32'hc24b8b70; 7'd43: k_t = 32'hc76c51a3;
            7'd44: k_t = 32'hd192e819; 7'd45: k_t = 32'hd6990624; 7'd46: k_t = 32'hf40e3585; 7'd47: k_t = 32'h106aa070;
            7'd48: k_t = 32'h19a4c116; 7'd49: k_t = 32'h1e376c08; 7'd50: k_t = 32'h2748774c; 7'd51: k_t = 32'h34b0bcb5;
            7'd52: k_t = 32'h391c0cb3; 7'd53: k_t = 32'h4ed8aa4a; 7'd54: k_t = 32'h5b9cca4f; 7'd55: k_t = 32'h682e6ff3;
            7'd56: k_t = 32'h748f82ee; 7'd57: k_t = 32'h78a5636f; 7'd58: k_t = 32'h84c87814; 7'd59: k_t = 32'h8cc70208;
            7'd60: k_t = 32'h90befffa; 7'd61: k_t = 32'ha4506ceb; 7'd62: k_t = 32'hbef9a3f7; 7'd63: k_t = 32'hc67178f2;
            default: k_t = 32'h00000000;
        endcase
    end

    wire [31:0] T1 = h + sum1_val + ch_val + k_t + current_w;
    wire [31:0] T2 = sum0_val + maj_val;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            done <= 1'b0;
            round_counter <= 7'd0;
            hash_out <= 256'd0;
            T1_reg <= 32'd0;
            T2_reg <= 32'd0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        a <= H0; b <= H1; c <= H2; d <= H3;
                        e <= H4; f <= H5; g <= H6; h <= H7;
                        
                        w[0]  <= message_block[511:480]; w[1]  <= message_block[479:448];
                        w[2]  <= message_block[447:416]; w[3]  <= message_block[415:384];
                        w[4]  <= message_block[383:352]; w[5]  <= message_block[351:320];
                        w[6]  <= message_block[319:288]; w[7]  <= message_block[287:256];
                        w[8]  <= message_block[255:224]; w[9]  <= message_block[223:192];
                        w[10] <= message_block[191:160]; w[11] <= message_block[159:128];
                        w[12] <= message_block[127:96];  w[13] <= message_block[95:64];
                        w[14] <= message_block[63:32];   w[15] <= message_block[31:0];
                        
                        round_counter <= 7'd0;
                        state <= COMP_T;
                    end
                end
                
                COMP_T: begin
                    T1_reg <= T1;
                    T2_reg <= T2;
                    state  <= COMP_UP;
                end

                COMP_UP: begin
                    h <= g;
                    g <= f;
                    f <= e;
                    e <= d + T1_reg;
                    d <= c;
                    c <= b;
                    b <= a;
                    a <= T1_reg + T2_reg;
                    
                    w[0] <= w[1];   w[1] <= w[2];   w[2] <= w[3];   w[3] <= w[4];
                    w[4] <= w[5];   w[5] <= w[6];   w[6] <= w[7];   w[7] <= w[8];
                    w[8] <= w[9];   w[9] <= w[10];  w[10] <= w[11]; w[11] <= w[12];
                    w[12] <= w[13]; w[13] <= w[14]; w[14] <= w[15];
                    
                    w[15] <= current_w;

                    if (round_counter == 7'd63) begin
                        state <= FINISH;
                    end else begin
                        round_counter <= round_counter + 1;
                        state <= COMP_T;
                    end
                end
                
                FINISH: begin
                    hash_out <= {(H0 + a), (H1 + b), (H2 + c), (H3 + d), 
                                 (H4 + e), (H5 + f), (H6 + g), (H7 + h)};
                    done <= 1'b1;
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule