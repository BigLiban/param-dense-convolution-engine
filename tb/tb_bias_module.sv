`timescale 1ns/1ps
module tb_bias_module;
  localparam int ACC_W=40, DATA_W=16, SHIFT=8, DEPTH=16, ADDR_W=$clog2(DEPTH);
  localparam bit USE_RELU=1;
  localparam string INIT="bias.hex";
  localparam signed [ACC_W-1:0] ROUND=(1<<<(SHIFT-1));
  localparam signed [ACC_W-1:0] MAX_VAL=(1<<<(DATA_W-1))-1, MIN_VAL=-(1<<<(DATA_W-1));

  logic clk=0, in_valid;
  logic signed [ACC_W-1:0] acc_in;
  logic [ADDR_W-1:0] oc_addr;
  logic out_valid;
  logic signed [DATA_W-1:0] pixel_out;

  bias_module #(.ACC_W(ACC_W),.DATA_W(DATA_W),.SHIFT(SHIFT),.DEPTH(DEPTH),
                .USE_RELU(USE_RELU),.INIT_FILE(INIT)) dut (
    .clk(clk),.in_valid(in_valid),.acc_in(acc_in),.oc_addr(oc_addr),
    .out_valid(out_valid),.pixel_out(pixel_out));

  always #5 clk=~clk;
  int errors=0;
  logic signed [ACC_W-1:0] ref_bias [0:DEPTH-1];
  initial $readmemh(INIT, ref_bias);

  function automatic signed [DATA_W-1:0] golden(input signed [ACC_W-1:0] acc, input int oc);
    logic signed [ACC_W-1:0] s;
    s = (acc + ref_bias[oc] + ROUND) >>> SHIFT;
    if (USE_RELU && s < 0) s = 0;
    if (s > MAX_VAL) return MAX_VAL[DATA_W-1:0];
    else if (s < MIN_VAL) return MIN_VAL[DATA_W-1:0];
    else return s[DATA_W-1:0];
  endfunction

  task automatic check(input signed [ACC_W-1:0] acc, input int oc);
    @(negedge clk); in_valid=1; acc_in=acc; oc_addr=oc;
    @(posedge clk); #1;
    if (pixel_out !== golden(acc,oc) || !out_valid) begin
      $display("FAIL acc=%0d oc=%0d: got %0d want %0d", acc, oc, pixel_out, golden(acc,oc));
      errors++;
    end else $display("  acc=%0d oc=%0d -> %0d ok", acc, oc, pixel_out);
  endtask

  initial begin
    in_valid=0; acc_in=0; oc_addr=0; @(negedge clk);
    check(40'sd100000, 0);      // normal positive
    check(-40'sd100000, 1);     // negative -> ReLU clamps to 0
    check(40'sd10000000, 2);    // large -> saturate to MAX
    check(40'sd0, 3);           // zero + bias
    check(40'sd300, 4);         // small
    for (int oc=0; oc<DEPTH; oc++) check(40'sd200000, oc);  // channel sweep
    @(negedge clk); in_valid=0;
    if (errors==0) $display("=== ALL PASS ==="); else $display("=== %0d FAILURES ===", errors);
    $finish;
  end
endmodule