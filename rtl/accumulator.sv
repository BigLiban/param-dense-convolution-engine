module accumulator #(
    parameter int IN_W = 36, // adder tree output width
    parameter int ACC_W = IN_W + 4 // slightly wider to hold sum across channels
)(
    input logic clk,
    input logic signed [IN_W-1:0] psum,
    input logic psum_valid,
    input logic acc_clear,
    input logic ch_last,
    output logic signed [ACC_W-1:0] acc_out,
    output logic acc_valid
);
    logic signed [ACC_W-1:0] acc_reg;
    
    always_ff @(posedge clk) begin
        if (psum_valid) begin
            if (acc_clear) begin
                acc_reg <= psum;
            end else begin 
                acc_reg <= psum + acc_reg;
            end 
            
            acc_valid <= ch_last;
        end else begin
            acc_valid <= 1'b0;
        end
    end


    assign acc_out = acc_reg;

endmodule