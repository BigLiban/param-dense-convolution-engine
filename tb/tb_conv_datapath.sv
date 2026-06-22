`timescale 1ns/1ps
module tb_conv_datapath;
  localparam int K = 9, DATA_W = 16;
  localparam int PROD_W = 2*DATA_W;
  localparam int DOT_W  = PROD_W + $clog2(K);
  localparam int ACC_W  = DOT_W + 4;

  logic clk = 0;
  logic signed [K-1:0][DATA_W-1:0] act_in, wgt_in;
  logic valid_in, clear_in, last_in;
  logic signed [ACC_W-1:0] pixel_out;
  logic pixel_valid;

  conv_datapath #(.K(K), .DATA_W(DATA_W)) dut (
    .clk(clk), .act_in(act_in), .wgt_in(wgt_in),
    .valid_in(valid_in), .clear_in(clear_in), .last_in(last_in),
    .pixel_out(pixel_out), .pixel_valid(pixel_valid)
  );

  always #5 clk = ~clk;
  int errors = 0;

  // golden per-channel dot product. $signed on each element because indexing a
  // packed array gives an UNSIGNED slice -- the same trap from your MAC array.
  function automatic signed [DOT_W-1:0] dotp(
      input signed [K-1:0][DATA_W-1:0] a, input signed [K-1:0][DATA_W-1:0] w);
    logic signed [DOT_W-1:0] s = 0;
    for (int i = 0; i < K; i++) s += $signed(a[i]) * $signed(w[i]);
    return s;
  endfunction

  task automatic feed(input signed [K-1:0][DATA_W-1:0] a,
                      input signed [K-1:0][DATA_W-1:0] w,
                      input bit first, input bit last);
    @(negedge clk);
    act_in = a; wgt_in = w; valid_in = 1; clear_in = first; last_in = last;
  endtask

  task automatic idle();
    @(negedge clk);
    valid_in = 0; clear_in = 0; last_in = 0;
  endtask

  task automatic check_pixel(input string name, input signed [ACC_W-1:0] want);
    @(posedge clk);
    while (pixel_valid !== 1'b1) @(posedge clk);
    #1;
    if (pixel_out !== want) begin
      $display("FAIL [%s]: got %0d want %0d", name, pixel_out, want); errors++;
    end else
      $display("  [%s] pixel = %0d (ok)", name, pixel_out);
  endtask

  logic signed [K-1:0][DATA_W-1:0] aR, wR, aG, wG, aB, wB;
  logic signed [ACC_W-1:0] expected;

  initial begin
    valid_in = 0; clear_in = 0; last_in = 0; act_in = '0; wgt_in = '0;

    for (int i = 0; i < K; i++) begin
      aR[i] = i + 1; wR[i] = 1;        // dot = 45
      aG[i] = 2;     wG[i] = i - 4;    // dot = 0  (negative weights)
      aB[i] = -3;    wB[i] = 2;        // dot = -54 (negative acts)
    end
    expected = dotp(aR,wR) + dotp(aG,wG) + dotp(aB,wB);   // -9

    repeat (3) idle();                 // flush X from the pipeline
    feed(aR, wR, 1, 0);
    feed(aG, wG, 0, 0);
    feed(aB, wB, 0, 1);
    idle();
    check_pixel("RGB", expected);

    repeat (4) idle();
    if (errors == 0) $display("=== ALL PASS ==="); else $display("=== %0d FAILURES ===", errors);
    $finish;
  end
endmodule