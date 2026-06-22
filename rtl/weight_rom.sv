module weight_rom #(
    parameter int    K         = 9,
    parameter int    DATA_W    = 16,
    parameter int    DEPTH     = 16,
    parameter int    ADDR_W    = $clog2(DEPTH),
    //parameter string INIT_FILE = "weights.hex"
    parameter string INIT_FILE = "/home/mobek/Personal-Projects/dense-engine/sim/weights.hex"
)(
    input logic                             clk,
    input logic [ADDR_W-1:0]                addr,
    output logic signed [K-1:0][DATA_W-1:0] wgt
);
// A single packed K * DATA_W bit word per kernel, DEPTH kernels exist
logic signed [K-1:0][DATA_W-1:0] mem [0:DEPTH-1];

// Load all content at time 0
initial begin
    //$readmemh(INIT_FILE, mem);
    $readmemh("/home/mobek/Personal-Projects/dense-engine/sim/weights.hex", mem);
    $display("WROM loaded: mem[0] = %h", mem[0]);
end

// synchronous read
always_ff @(posedge clk) begin
    wgt <= mem[addr];
end

endmodule