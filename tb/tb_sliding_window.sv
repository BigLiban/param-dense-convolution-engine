`timescale 1ns/1ps
module tb_sliding_window;
  localparam int DATA_W=16, KX=3, KY=3, K=KX*KY, IMG_W=5, IMG_H=5;
  logic clk=0, rst, valid_in;
  logic signed [DATA_W-1:0] pixel_in;
  logic signed [K-1:0][DATA_W-1:0] window;
  logic window_valid;

//  sliding_window #(.DATA_W(DATA_W),.KX(KX),.KY(KY),.K(K),.IMG_W(IMG_W)) dut (
//    .clk(clk),.rst(rst),.pixel_in(pixel_in),.valid_in(valid_in),
//    .window(window),.window_valid(window_valid));
    
  mairah_sliding_window #(.DATA_W(DATA_W),.KX(KX),.KY(KY),.K(K),.IMG_W(IMG_W), .IMG_H(IMG_W)) dut (
    .clk(clk),.rst_n(rst),.pixel_in(pixel_in),.pixel_valid(valid_in),
    .window_out(window),.window_valid(window_valid));

  always #5 clk=~clk;
  int errors=0;
  function automatic int px(input int r,input int c); return r*IMG_W+c; endfunction

  // window for bottom-right input (r,c): window[gr*KX+gc] = pixel((r-2)+gr, c-gc)
  task automatic check_window(input int r,input int c);
    for (int gr=0;gr<KY;gr++) for (int gc=0;gc<KX;gc++) begin
      int want = px((r-2)+gr, c-gc);
      if (window[gr*KX+gc] !== want) begin
        $display("FAIL @(%0d,%0d)[%0d][%0d]: got %0d want %0d",
                 r,c,gr,gc,window[gr*KX+gc],want); errors++;
      end
    end
  endtask

  initial begin
    rst=1; valid_in=0; pixel_in=0;
    @(negedge clk); rst=0;
    for (int r=0;r<IMG_H;r++) for (int c=0;c<IMG_W;c++) begin
      @(negedge clk); valid_in=1; pixel_in=px(r,c);
      @(posedge clk); #1;
      if (window_valid) check_window(r,c);
    end
    @(negedge clk); valid_in=0;
    repeat(3) @(negedge clk);
    if (errors==0) $display("=== ALL PASS ==="); else $display("=== %0d FAILURES ===",errors);
    $finish;
  end
endmodule