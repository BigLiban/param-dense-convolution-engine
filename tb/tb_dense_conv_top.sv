`timescale 1ns/1ps
module tb_dense_conv_top;
  localparam int DATA_W=16, KX=3, KY=3, K=9, IMG_W=5, IMG_H=5;
  localparam int CI=1, CO=1, ACC_W=40, SHIFT=4; localparam bit USE_RELU=1;
  localparam int OUT_W=IMG_W-KX+1, OUT_H=IMG_H-KY+1, NUM_POS=OUT_W*OUT_H;
  localparam signed [ACC_W-1:0] ROUND=(1<<<(SHIFT-1));
  localparam signed [ACC_W-1:0] MAX_VAL=(1<<<(DATA_W-1))-1, MIN_VAL=-(1<<<(DATA_W-1));

  logic clk=0, rst, start, pixel_valid, out_valid, done;
  logic signed [DATA_W-1:0] pixel_in, pixel_out;

  dense_conv_top #(.DATA_W(DATA_W),.KX(KX),.KY(KY),.K(K),.IMG_W(IMG_W),.IMG_H(IMG_H),
    .CI(CI),.CO(CO),.ACC_W(ACC_W),.SHIFT(SHIFT),.USE_RELU(USE_RELU),
    .WROM_FILE("weights.hex"),.BIAS_FILE("bias.hex")) dut (
    .clk(clk),.rst(rst),.start(start),.pixel_in(pixel_in),.pixel_valid(pixel_valid),
    .out_valid(out_valid),.pixel_out(pixel_out),.done(done));

  always #5 clk=~clk;

  logic signed [DATA_W-1:0] image [0:IMG_H-1][0:IMG_W-1];
  logic signed [DATA_W-1:0] weight_k [0:K-1];
  logic signed [ACC_W-1:0]  bias_v;

  function automatic signed [DATA_W-1:0] golden_pixel(input int orow, input int ocol);
    logic signed [ACC_W-1:0] acc, s;
    acc = bias_v;
    for (int gr=0; gr<KY; gr++)
      for (int gc=0; gc<KX; gc++)
        acc += image[orow+gr][ocol+gc] * weight_k[gr*KX+gc];   // convention here
    s = (acc + ROUND) >>> SHIFT;
    if (USE_RELU && s<0) s=0;
    if (s>MAX_VAL) return MAX_VAL[DATA_W-1:0];
    else if (s<MIN_VAL) return MIN_VAL[DATA_W-1:0];
    else return s[DATA_W-1:0];
  endfunction

  int got=0, errors=0, first_cycle=-1, cyc=0;
  logic signed [DATA_W-1:0] collected [0:NUM_POS-1];
  always @(posedge clk) cyc <= cyc+1;
  always @(posedge clk) if (out_valid) begin
    if (first_cycle<0) first_cycle=cyc;
    if (got<NUM_POS) collected[got]=pixel_out;
    got++;
  end

  initial begin
    for (int r=0;r<IMG_H;r++) for (int c=0;c<IMG_W;c++) image[r][c]=r*IMG_W+c;
    for (int i=0;i<K;i++) weight_k[i]=1;
    bias_v=0;

    rst=1; start=0; pixel_valid=0; pixel_in=0;
    repeat(3) @(negedge clk); rst=0;
    @(negedge clk); start=1;
    @(negedge clk); start=0;
    for (int r=0;r<IMG_H;r++) for (int c=0;c<IMG_W;c++) begin
      pixel_valid=1; pixel_in=r*IMG_W+c; @(negedge clk);
    end
    pixel_valid=0;
    repeat(40) @(negedge clk);                 // drain pipeline

    if (got != NUM_POS) begin
      $display("FAIL: got %0d outputs, expected %0d", got, NUM_POS); errors++; end
    for (int n=0;n<NUM_POS && n<got;n++) begin
      automatic int orow=n/OUT_W, ocol=n%OUT_W;
      automatic logic signed [DATA_W-1:0] exp=golden_pixel(orow,ocol);
      if (collected[n]!==exp) begin
        $display("FAIL out[%0d] (r%0d c%0d): got %0d want %0d",n,orow,ocol,collected[n],exp);
        errors++;
      end else $display("  out[%0d] (r%0d c%0d) = %0d ok",n,orow,ocol,collected[n]);
    end
    $display("first out_valid at cycle %0d", first_cycle);
    if (errors==0) $display("=== TOP-LEVEL PASS ==="); else $display("=== %0d FAILURES ===",errors);
    $finish;
  end
endmodule