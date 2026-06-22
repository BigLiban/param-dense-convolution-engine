`timescale 1ns/1ps
module tb_adder_tree;
  localparam int K = 9, IN_W = 32;
  localparam int OUT_W  = IN_W + $clog2(K);
  localparam int NLEVEL = $clog2(K);

  logic clk = 0;
  logic signed [K-1:0][IN_W-1:0] prod;
  logic signed [OUT_W-1:0] sum;

  adder_tree #(.K(K), .IN_W(IN_W), .OUT_W(OUT_W)) dut (
    .clk(clk), .prod(prod), .sum(sum)
  );

  always #5 clk = ~clk;
  int errors = 0;

  function automatic signed [OUT_W-1:0] golden(input signed [K-1:0][IN_W-1:0] p);
    logic signed [OUT_W-1:0] s = 0;
    for (int i = 0; i < K; i++) s += $signed(p[i]);   // $signed: p is packed
    return s;
  endfunction

  // apply a vector, let it traverse the pipeline, then check
  task automatic run(input string name, input signed [K-1:0][IN_W-1:0] p);
    logic signed [OUT_W-1:0] want;
    want = golden(p);
    @(negedge clk);
    prod = p;
    repeat (NLEVEL) @(posedge clk);   // wait for the answer to come out
    #1;
    if (sum !== want) begin
      $display("FAIL [%s]: got %0d want %0d", name, sum, want); errors++;
    end else
      $display("  [%s] sum = %0d (ok)", name, sum);
  endtask

  logic signed [K-1:0][IN_W-1:0] v;
  initial begin
    prod = '0;
    repeat (NLEVEL+1) @(posedge clk);   // flush X out

    for (int i=0;i<K;i++) v[i] = i+1;                 run("1..K", v);
    for (int i=0;i<K;i++) v[i] = (i%2) ? -1000 : 2000; run("mixed", v);
    v = '0;                                            run("zeros", v);
    for (int i=0;i<K;i++) v[i] =  1073741823;          run("wide", v);
    for (int i=0;i<K;i++) v[i] = -1073741823;          run("wide neg", v);

    if (errors==0) $display("=== ALL PASS (K=%0d) ===", K);
    else           $display("=== %0d FAILURES ===", errors);
    $finish;
  end
endmodule