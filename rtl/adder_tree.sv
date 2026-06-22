module adder_tree #(
    parameter int K = 9,
    parameter int IN_W = 32,
    parameter int OUT_W = IN_W + $clog2(K)
)(
    input clk,
    input logic signed [K-1:0][IN_W-1:0] prod,
    output logic signed [OUT_W-1:0] sum
);
    localparam int NLEVEL = $clog2(K);
    
    logic signed [OUT_W-1:0] node [0:NLEVEL][0:K-1]; // 2D array structure that will hold the intermediary values from the adder tree. node[level][lane]
    
    // Live values or registers at a given level = ceil(K / 2^level)
    function automatic int lvl_count(input int level);
        return (K + (1 << level) - 1) >> level;
    endfunction
    
    // level 0: sign-extend the inputs
    always_comb begin
        for(int i = 0; i < K; i++) begin
            node[0][i] = $signed(prod[i]);
        end
    end
    
    // One register pair per level: pair-add where there is a pair, otherwise the register passes through
    genvar L, j;
    generate
        for(L = 0; L < NLEVEL; L++) begin : level
            for(j = 0; j < lvl_count(L + 1); j++) begin : lane
                if (2*j + 1 < lvl_count(L)) begin : pair
                    always_ff @(posedge clk) begin
                        node[L+1][j] <= node[L][2*j] + node[L][2*j + 1]; // add pairs together
                    end
                end else begin : pass
                    always_ff @(posedge clk) begin
                        node[L+1][j] <= node[L][2*j]; // delay the odd leftovers
                    end
                end
            end
        end
    endgenerate
    
    assign sum = node[NLEVEL][0];  
endmodule