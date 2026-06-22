module bias_module #(
    parameter int    ACC_W     = 40,
    parameter int    DATA_W    = 16,
    parameter int    SHIFT     = 8,     // requant right shift (assume >= 1)    
    parameter int    DEPTH     = 16,    // number of output channels (CO)
    parameter int    ADDR_W    = $clog2(DEPTH),   
    parameter bit    USE_RELU  = 1,
    //parameter string INIT_FILE = "bias.hex"
    parameter string INIT_FILE = "/home/mobek/Personal-Projects/dense-engine/sim/bias.hex"
)(
    input  logic                     clk,
    input  logic                     in_valid,
    input  logic signed [ACC_W-1:0]  acc_in,
    input  logic [ADDR_W-1:0]        oc_addr,
    output logic                     out_valid,
    output logic signed [DATA_W-1:0] pixel_out
);
    localparam signed [ACC_W-1:0] ROUND     = (1 <<< (SHIFT-1));
    localparam signed [ACC_W-1:0] MAX_VAL   = (1 <<< (DATA_W-1)) - 1; // Max number a DATA_W value can be
    localparam signed [ACC_W-1:0] MIN_VAL   = -(1 <<< (DATA_W-1)); // // Min number a DATA_W value can be
    
    logic signed [ACC_W-1:0] bias_mem [0:DEPTH-1];
    initial begin
        $readmemh("/home/mobek/Personal-Projects/dense-engine/sim/bias.hex", bias_mem);
        $display("BIAS loaded: bias_mem[0] = %h", bias_mem[0]);
    end
    
    function automatic signed [DATA_W-1:0] requant(input signed [ACC_W-1:0] sum);
        logic signed [ACC_W-1:0] s;
        //s = (sum + ROUND) >>> SHIFT; // Round-to-nearest whole number, then arithmetic shift
        s = sum >>> SHIFT;
        
        // Relu activation here (if negative, make 0)
        if (USE_RELU && (s < 0)) begin
            s = '0;
        end
        
        // Ensures we don't overflow or underflow
        if (s > MAX_VAL) begin
            return MAX_VAL[DATA_W-1:0];
        end else if (s < MIN_VAL) begin
            return MIN_VAL[DATA_W-1:0];
        end else begin
            return s[DATA_W-1:0];
        end
    endfunction
    
    logic signed [ACC_W-1:0] sum_q;
    logic valid_q;
    
    always_ff @(posedge clk) begin
        // stage 1: ROM read + bias add + round
        sum_q <= acc_in + bias_mem[oc_addr] + ROUND;
        valid_q <= in_valid;
        // stage 2: shift + ReLU + saturate (reads previous cycle sum_q)
        pixel_out <= requant(sum_q);
        out_valid <= valid_q;
    end

endmodule