`timescale 1ns/1ps
module tb_weight_rom;
  localparam int K=9, DATA_W=16, DEPTH=16, ADDR_W=$clog2(DEPTH);
  localparam string INIT="weights.hex";

  logic clk=0;
  logic [ADDR_W-1:0] addr;
  logic signed [K-1:0][DATA_W-1:0] wgt;

  weight_rom #(.K(K),.DATA_W(DATA_W),.DEPTH(DEPTH),.INIT_FILE(INIT)) dut (
    .clk(clk), .addr(addr), .wgt(wgt));

  always #5 clk=~clk;
  int errors=0;
  logic signed [K-1:0][DATA_W-1:0] ref_mem [0:DEPTH-1];
  initial $readmemh(INIT, ref_mem);

  task automatic check(input int a);
    @(negedge clk); addr = a;
    @(posedge clk); #1;              // 1-cycle synchronous read
    if (wgt !== ref_mem[a]) begin
      $display("FAIL addr %0d: got %h want %h", a, wgt, ref_mem[a]); errors++;
    end else $display("  addr %0d ok", a);
  endtask

  initial begin
    addr=0;
    for (int a=0;a<DEPTH;a++) check(a);
    if (errors==0) $display("=== ALL PASS ==="); else $display("=== %0d FAILURES ===", errors);
    $finish;
  end
endmodule