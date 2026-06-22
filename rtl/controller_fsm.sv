module controller_fsm #(
    parameter int CI      = 1,
    parameter int CO      = 16,
    parameter int NUM_POS = 676, //(IMG_H - KY+1) * (IMG_W - KX+1),
    parameter int WADDR_W = (CI*CO > 1) ? $clog2(CI*CO) : 1,
    parameter int OC_W    = (CO > 1)    ? $clog2(CO)    : 1
)(
    input logic                clk,
    input logic                rst,
    input logic                start,
    input logic                window_valid,
    output logic [WADDR_W-1:0] weight_addr, // kernel (oc, ic) = oc*CI + ic
    output logic [OC_W-1:0]    oc_idx,      // Current output channel for the bias
    output logic               acc_clear,
    output logic               ch_last,
    output logic               compute_valid,
    output logic               done
); 
    localparam int IC_W = (CI > 1) ? $clog2(CI) : 1;
    localparam int POS_W = (NUM_POS > 1) ? $clog2(NUM_POS) : 1;
    
    typedef enum logic [1:0] { IDLE, RUN, FIN } state_t;
    state_t state;;
    logic [IC_W-1:0] ic;
    logic [POS_W-1:0] pos;
    logic [OC_W-1:0] oc;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            ic <= '0;
            pos <= '0;
            oc <= '0;
        end else case (state)
            IDLE: if (start) begin
                state <= RUN;
                ic <= '0;
                pos <= '0;
                oc <= '0;
            end
            RUN: if (window_valid) begin
                if (ic == CI-1) begin
                    ic <= '0;
                    if (pos == NUM_POS-1) begin
                        pos <= '0;
                        if (oc == CO-1) begin
                            state <= FIN;
                        end else begin
                            oc <= oc + 1'b1;
                        end
                    end else begin
                        pos <= pos + 1'b1;
                    end
                end else begin
                    ic <= ic + 1'b1;
                end
            end
            FIN: state <= IDLE;
        endcase
    end
    
    always_comb begin
        weight_addr = oc*CI + ic;
        oc_idx = oc;
        acc_clear = (state==RUN) && window_valid && (ic == 0);
        ch_last = (state==RUN) && window_valid && (ic == CI-1);
        compute_valid = (state==RUN) && window_valid;
        done = (state==FIN);
    end

endmodule