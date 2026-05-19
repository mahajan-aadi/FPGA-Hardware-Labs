`timescale 1ns / 1ps

module kalman(
    clk, rst, n, u, z, x0, P0, F, B, Q, H, R, no, xo, outen
);

    parameter len=2;
    parameter dsize=16;
    parameter decimal=10;

    input clk, rst;
    input signed [dsize-1:0] n;
    input signed [dsize-1:0] u;
    input signed [dsize*len-1:0] z;   // 2x1 vector
    input signed [dsize*len-1:0] x0;  // 2x1 vector
    input signed [dsize*len*len-1:0] P0; // 2x2 matrix
    input signed [dsize*len*len-1:0] F, H, Q, R; // 2x2 matrices
    input signed [dsize*len-1:0] B;   // 2x1 vector
    output reg signed [dsize-1:0] no;
    output reg signed [dsize*len-1:0] xo;
    output reg outen;

    // --- Internal Registers ---
    reg signed [dsize-1:0] F_00, F_01, F_10, F_11;
    reg signed [dsize-1:0] H_00, H_01, H_10, H_11;
    reg signed [dsize-1:0] Q_00, Q_01, Q_10, Q_11;
    reg signed [dsize-1:0] R_00, R_01, R_10, R_11;
    reg signed [dsize-1:0] B_0, B_1;
    reg signed [dsize-1:0] x0_0, x0_1;
    reg signed [dsize-1:0] P0_00, P0_01, P0_10, P0_11;
    reg signed [dsize-1:0] one_q;

    // FSM and state variables
    reg signed [dsize-1:0] nk;
    reg signed [dsize*len-1:0] uk, zk, xkm, xkp;  // x_prior, x_posterior
    reg signed [dsize*len-1:0] yk;               // 2x1 residual y = z - H*x_prior
    reg signed [dsize*len*len-1:0] Pkm, Pkp;     // P_prior, P_posterior
    reg signed [dsize*len*len-1:0] Kk;           // 2x2 Kalman gain
    reg signed [dsize*len*len-1:0] temp_mat;     // Temporary 2x2 matrix
    
    // Wires for module interconnections
    reg [dsize*len*len-1:0] matmul_in1, matmul_in2;
    wire [dsize*len*len-1:0]  matmul_out;
    reg [dsize*len*len-1:0] inv_in;
    wire [dsize*len*len-1:0]  inv_out;

    // State register
    reg [4:0] state;
    integer i;
    
    // Wide registers for accumulation
    reg signed [dsize*2-1:0] acc0, acc1;

    // --- Module Instantiations ---
    matmul22 #(.size(dsize), .decimal(decimal)) mm0 (matmul_in1, matmul_in2, matmul_out);
    matinv22 #(.size(dsize), .decimal(decimal)) inv0 (inv_in, inv_out);
    
    // Fixed-point functions
    function signed [dsize*2-1:0] fxmul_wide;
        input signed [dsize-1:0] a, b;
        fxmul_wide = a * b;
    endfunction

    function signed [dsize-1:0] wide_to_q;
        input signed [dsize*2-1:0] a;
        wide_to_q = a >>> decimal;
    endfunction


    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            // Reset all state registers
            nk <= 0; uk <= 0; zk <= 0; xkm <= 0; xkp <= 0; yk <= 0;
            Pkm <= 0; Kk <= 0; Pkp <= 0; temp_mat <= 0;
            no <= 0; xo <= 0; outen <= 1'b0; state <= 0;
            one_q <= (1 << decimal); // Q-format 1.0

            // Unpack all matrix/vector inputs (assuming row-major: {11, 10, 01, 00})
            {F_11, F_10, F_01, F_00} <= F;
            {H_11, H_10, H_01, H_00} <= H;
            {Q_11, Q_10, Q_01, Q_00} <= Q;
            {R_11, R_10, R_01, R_00} <= R;
            {B_1, B_0} <= B;
            {x0_1, x0_0} <= x0;
            {P0_11, P0_10, P0_01, P0_00} <= P0;
            
        end else begin
            outen <= 1'b0; // Default

            case (state)
                0: begin
                    // Capture inputs
                    nk <= n; uk <= u; zk <= z;
                    
                    // Initialize state on first run
                    if (Pkp == 0) begin
                        xkp <= x0;
                        Pkp[dsize*0 +: dsize] <= P0_00;
                        Pkp[dsize*1 +: dsize] <= P0_01;
                        Pkp[dsize*2 +: dsize] <= P0_10;
                        Pkp[dsize*3 +: dsize] <= P0_11;
                    end
                    state <= 1;
                end

                // --- PREDICT ---
                1: begin
                    // 1. x_prior = F * x_posterior_prev + B * u
                    acc0 = fxmul_wide(F_00, xkp[dsize*0 +: dsize]) + fxmul_wide(F_01, xkp[dsize*1 +: dsize]);
                    acc1 = fxmul_wide(F_10, xkp[dsize*0 +: dsize]) + fxmul_wide(F_11, xkp[dsize*1 +: dsize]);
                    
                    xkm[dsize*0 +: dsize] <= wide_to_q(acc0) + (fxmul_wide(B_0, uk) >>> decimal);
                    xkm[dsize*1 +: dsize] <= wide_to_q(acc1) + (fxmul_wide(B_1, uk) >>> decimal);

                    // 2. P_prior = F * P_posterior_prev * F' + Q
                    // First, compute temp_mat = F * Pkp
                    matmul_in1 <= {F_11, F_10, F_01, F_00};
                    matmul_in2 <= Pkp;
                    state <= 2;
                end

                2: begin
                    // Store F * Pkp in temp_mat
                    temp_mat <= matmul_out;

                    // Now, compute P_prior = temp_mat * F' + Q
                    matmul_in1 <= matmul_out; // (F * Pkp)
                    matmul_in2 <= {F_11, F_01, F_10, F_00}; // F'
                    state <= 3;
                end
                
                3: begin
                    // Result FP*F' is in matmul_out. Add Q. This is P_prior.
                    Pkm[dsize*0 +: dsize] <= matmul_out[dsize*0 +: dsize] + Q_00;
                    Pkm[dsize*1 +: dsize] <= matmul_out[dsize*1 +: dsize] + Q_01;
                    Pkm[dsize*2 +: dsize] <= matmul_out[dsize*2 +: dsize] + Q_10;
                    Pkm[dsize*3 +: dsize] <= matmul_out[dsize*3 +: dsize] + Q_11;
                    state <= 4;
                end
                
                // --- UPDATE ---
                4: begin
                    // 3. S = H * P_prior * H' + R
                    // First, compute temp_mat = H * P_prior
                    matmul_in1 <= {H_11, H_10, H_01, H_00};
                    matmul_in2 <= Pkm;
                    state <= 5;
                end

                5: begin
                    // Store H * P_prior in temp_mat
                    temp_mat <= matmul_out;

                    // Now, compute S = temp_mat * H' + R
                    matmul_in1 <= matmul_out; // (H * Pkm)
                    matmul_in2 <= {H_11, H_01, H_10, H_00}; // H'
                    state <= 6;
                end
                
                6: begin
                    // Result HPkm*H' is in matmul_out. Add R. This is S.
                    // Store S in inv_in to feed to the inverter
                    inv_in[dsize*0 +: dsize] <= matmul_out[dsize*0 +: dsize] + R_00;
                    inv_in[dsize*1 +: dsize] <= matmul_out[dsize*1 +: dsize] + R_01;
                    inv_in[dsize*2 +: dsize] <= matmul_out[dsize*2 +: dsize] + R_10;
                    inv_in[dsize*3 +: dsize] <= matmul_out[dsize*3 +: dsize] + R_11;
                    
                    // 4. K_k = P_prior * H' * S_inv
                    // Let's compute temp_mat = P_prior * H'
                    matmul_in1 <= Pkm;
                    matmul_in2 <= {H_11, H_01, H_10, H_00}; // H'
                    state <= 7;
                end
                
                7: begin
                    // S_inv is ready from inv_out.
                    // P_prior * H' is ready from matmul_out.
                    // Store P_prior * H' in temp_mat
                    temp_mat <= matmul_out; 
                    
                    // Now compute K_k = (P_prior * H') * S_inv
                    matmul_in1 <= matmul_out; // (Pkm * H')
                    matmul_in2 <= inv_out;    // S_inv
                    state <= 8;
                end
                
                8: begin
                    // K_k is now in matmul_out. Store it.
                    Kk <= matmul_out;
                    
                    // 5. x_posterior = x_prior + K_k * (z - H * x_prior)
                    // First, compute residual yk = z - H * x_prior
                    acc0 = fxmul_wide(H_00, xkm[dsize*0 +: dsize]) + fxmul_wide(H_01, xkm[dsize*1 +: dsize]);
                    acc1 = fxmul_wide(H_10, xkm[dsize*0 +: dsize]) + fxmul_wide(H_11, xkm[dsize*1 +: dsize]);
                    
                    yk[dsize*0 +: dsize] <= zk[dsize*0 +: dsize] - wide_to_q(acc0); // yk_0
                    yk[dsize*1 +: dsize] <= zk[dsize*1 +: dsize] - wide_to_q(acc1); // yk_1
                    
                    state <= 9;
                end
                
                9: begin
                    // Now compute x_posterior = x_prior + K_k * yk
                    acc0 = fxmul_wide(Kk[dsize*0 +: dsize], yk[dsize*0 +: dsize]) + fxmul_wide(Kk[dsize*1 +: dsize], yk[dsize*1 +: dsize]);
                    acc1 = fxmul_wide(Kk[dsize*2 +: dsize], yk[dsize*0 +: dsize]) + fxmul_wide(Kk[dsize*3 +: dsize], yk[dsize*1 +: dsize]);
                    
                    xkp[dsize*0 +: dsize] <= xkm[dsize*0 +: dsize] + wide_to_q(acc0); // This is x_posterior[0]
                    xkp[dsize*1 +: dsize] <= xkm[dsize*1 +: dsize] + wide_to_q(acc1); // This is x_posterior[1]
                    
                    // 6. P_posterior = (I - K_k * H) * P_prior
                    // First compute temp_mat = K_k * H
                    matmul_in1 <= Kk;
                    matmul_in2 <= {H_11, H_10, H_01, H_00}; // H
                    state <= 10;
                end
                
                10: begin
                    // Kk * H is in matmul_out. Compute (I - Kk*H) and store in temp_mat.
                    temp_mat[dsize*0 +: dsize] <= one_q - matmul_out[dsize*0 +: dsize]; // (I-KH)_00
                    temp_mat[dsize*1 +: dsize] <= 0     - matmul_out[dsize*1 +: dsize]; // (I-KH)_01
                    temp_mat[dsize*2 +: dsize] <= 0     - matmul_out[dsize*2 +: dsize]; // (I-KH)_10
                    temp_mat[dsize*3 +: dsize] <= one_q - matmul_out[dsize*3 +: dsize]; // (I-KH)_11

                    // Now, compute P_posterior = (I-KH) * P_prior
                    matmul_in1 <= temp_mat;
                    matmul_in2 <= Pkm;
                    state <= 11;
                end
                
                11: begin
                    // P_posterior is in matmul_out. Store it in Pkp for the *next* iteration.
                    Pkp <= matmul_out;
                    
                    // Output the results
                    xo <= xkp; // Output the final x_posterior
                    no <= nk;
                    outen <= 1'b1;
                    
                    state <= 0; // Ready for next input
                end

                default: begin
                    state <= 0;
                end
            endcase
        end
    end

endmodule

module matinv22(A_in, A_inv_out);

    parameter size = 16;
    parameter decimal = 10;
    localparam len = 2;

    input signed [size*len*len-1:0] A_in;
    output signed [size*len*len-1:0] A_inv_out;

    wire signed [size-1:0] a, b, c, d;
    
    // Unpack A = [a b; c d] (Row-major packing)
    assign a = A_in[size*0 +: size];
    assign b = A_in[size*1 +: size];
    assign c = A_in[size*2 +: size];
    assign d = A_in[size*3 +: size];

    // temp wires for ad and bc
    wire signed [size-1:0] ad, bc;
    multiply #(.width(size), .decimal(decimal)) m_ad(a, d, ad);
    multiply #(.width(size), .decimal(decimal)) m_bc(b, c, bc);

    // det = ad - bc (Signed subtraction)
    wire signed [size-1:0] det;
    assign det = ad - bc;

    // det_inv = 1 / det
    wire signed [size-1:0] det_inv;
    divider #(.size(size), .decimal(decimal)) d0(det, det_inv);

    // A_inv = det_inv * [d, -b; -c, a]
    // Need to negate b and c (Signed negation)
    wire signed [size-1:0] neg_b, neg_c;
    assign neg_b = -b;
    assign neg_c = -c;

    // Output wires
    wire signed [size-1:0] o00, o01, o10, o11;
    multiply #(.width(size), .decimal(decimal)) m_o00(det_inv, d, o00);
    multiply #(.width(size), .decimal(decimal)) m_o01(det_inv, neg_b, o01);
    multiply #(.width(size), .decimal(decimal)) m_o10(det_inv, neg_c, o10);
    multiply #(.width(size), .decimal(decimal)) m_o11(det_inv, a, o11);

    // Pack the output (Row-major packing: {o11, o10, o01, o00})
    assign A_inv_out = {o11, o10, o01, o00};

endmodule