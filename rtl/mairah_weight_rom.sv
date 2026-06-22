module weight_rom #(
    parameter int K      = 9,
    parameter int CO     = 1,
    parameter int DATA_W = 16
)(
    input  logic [$clog2(CO+1)-1:0]           co_sel,
    output logic signed [K-1:0][DATA_W-1:0]   weights_out
);

    //2D array storing K weights for each of the CO output channels
    logic signed [DATA_W-1:0] weight_mem [CO-1:0][K-1:0];

    initial begin
        //zero out all weights first
        for (int c = 0; c < CO; c++) begin
            for (int k = 0; k < K; k++) begin
                weight_mem[c][k] = '0;
            end
            //set centre tap to 1 for each output channel as default identity kernel
            weight_mem[c][K/2] = 16'sd1;
        end
    end

    always_comb begin
        //read out all K weights for selected output 
        for (int k = 0; k < K; k++) begin
            weights_out[k] = weight_mem[co_sel][k];
        end
    end

endmodule

