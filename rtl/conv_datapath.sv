module conv_datapath #(
    parameter int K      = 9,
    parameter int DATA_W = 16,
    parameter int PROD_W = 2*DATA_W,            // 32
    parameter int DOT_W  = PROD_W + $clog2(K),   // 36
    parameter int ACC_W  = DOT_W + 4            // 40
)(
    input  logic                            clk,
    input  logic signed [K-1:0][DATA_W-1:0] act_in,
    input  logic signed [K-1:0][DATA_W-1:0] wgt_in,
    input  logic                            valid_in,
    input  logic                            clear_in,  // acc_clear for this channel
    input  logic                            last_in,    // ch_last for this channel
    output logic signed [ACC_W-1:0]         pixel_out,
    output logic                            pixel_valid
);
    // register inputs
    logic signed [K-1:0][DATA_W-1:0] act_q, wgt_q;
    logic valid_q, clear_q, last_q;
    
    always_ff @(posedge clk) begin
        act_q <= act_in;
        wgt_q <= wgt_in;
        valid_q <= valid_in;
        clear_q <= clear_in;
        last_q <= last_in;
    end
    
    // MAC array
    logic signed [K-1:0][PROD_W-1:0] prod;
    dense_mac_array #(
        .K(K),
        .DATA_W(DATA_W),
        .PROD_W(PROD_W)
    ) u_mac(
        .clk(clk),
        .act(act_q),
        .wgt(wgt_q),
        .prod(prod)
    );
    
    localparam int TREE_LAT = $clog2(K); // == NLEVEL inside the tree
    localparam int CTRL_DELAY = 2 + TREE_LAT; // input reg + MAC reg + tree regs
    // Adder tree (adding all the products together)
    logic signed [DOT_W-1:0] dot;
    adder_tree #(
        .K(K),
        .IN_W(PROD_W),
        .OUT_W(DOT_W)
    ) u_adder_tree (
        .clk(clk),
        .prod(prod),
        .sum(dot)
    ); 
    
    // Delay control to match the data depth inside the adder tree and everything else (input reg + MAC reg + tree)
    logic [CTRL_DELAY-1:0] valid_sr, clear_sr, last_sr; // shift registers
    always_ff @(posedge clk) begin
        valid_sr <= {valid_sr[CTRL_DELAY-2:0], valid_in};
        clear_sr <= {clear_sr[CTRL_DELAY-2:0], clear_in};
        last_sr  <= {last_sr[CTRL_DELAY-2:0], last_in};
    end
    
    // Accumulator
    logic signed [ACC_W-1:0] acc;
    logic acc_valid;
    accumulator #(
        .IN_W(DOT_W),
        .ACC_W(ACC_W)
    ) u_accumulator(
        .clk(clk),
        .psum(dot),
        .psum_valid(valid_sr[CTRL_DELAY-1]),
        .acc_clear(clear_sr[CTRL_DELAY-1]),
        .ch_last(last_sr[CTRL_DELAY-1]),
        .acc_out(acc),
        .acc_valid(acc_valid)
    );
    
    // Register outputs
    always_ff @(posedge clk) begin
        pixel_out <= acc;
        pixel_valid <= acc_valid;
    end
    
endmodule