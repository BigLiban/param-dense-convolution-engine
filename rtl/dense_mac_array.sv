module dense_mac_array #(
    parameter int K = 9,
    parameter int DATA_W = 16,
    parameter int PROD_W = 2*DATA_W
)(
    input logic clk,
    input logic signed [K-1:0][DATA_W-1:0] act,
    input logic signed [K-1:0][DATA_W-1:0] wgt,
    output logic signed [K-1:0][PROD_W-1:0] prod
);
    genvar i;
    
    generate
        for(i = 0; i < K; i++) begin : g_mac
            always_ff @(posedge clk) begin
                prod[i] <= $signed(act[i]) * $signed(wgt[i]);
            end
        end
    endgenerate    

endmodule