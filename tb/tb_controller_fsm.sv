`timescale 1ns/1ps
module tb_controller_fsm;
  localparam int CI=2, CO=2, NUM_POS=3;
  localparam int WADDR_W=(CI*CO>1)?$clog2(CI*CO):1, OC_W=(CO>1)?$clog2(CO):1;

  logic clk=0, rst, start, win_valid;
  logic [WADDR_W-1:0] weight_addr;
  logic [OC_W-1:0] oc_idx;
  logic acc_clear, ch_last, compute_valid, done;

  controller_fsm #(.CI(CI),.CO(CO),.NUM_POS(NUM_POS)) dut (
    .clk(clk),.rst(rst),.start(start),.window_valid(win_valid),
    .weight_addr(weight_addr),.oc_idx(oc_idx),.acc_clear(acc_clear),
    .ch_last(ch_last),.compute_valid(compute_valid),.done(done));

  always #5 clk=~clk;

  int errors=0, checks=0, ic_g=0, pos_g=0, oc_g=0;

  task automatic adv();
    if (ic_g==CI-1) begin ic_g=0;
      if (pos_g==NUM_POS-1) begin pos_g=0; oc_g=oc_g+1; end else pos_g=pos_g+1;
    end else ic_g=ic_g+1;
  endtask

  // Checker: fires on the same edge+condition the DUT advances on, so it stays
  // in lockstep through win_valid gaps automatically.
  always @(posedge clk) begin
    if (!rst && compute_valid) begin
      if (weight_addr !== oc_g*CI+ic_g) begin
        $display("FAIL waddr got %0d want %0d (oc%0d pos%0d ic%0d)",
                 weight_addr, oc_g*CI+ic_g, oc_g,pos_g,ic_g); errors++; end
      if (oc_idx    !== oc_g)         begin $display("FAIL oc_idx (oc%0d)",oc_g);    errors++; end
      if (acc_clear !== (ic_g==0))    begin $display("FAIL acc_clear (ic%0d)",ic_g); errors++; end
      if (ch_last   !== (ic_g==CI-1)) begin $display("FAIL ch_last (ic%0d)",ic_g);   errors++; end
      checks++; adv();
    end
  end

  // Stimulus: drive win_valid with a gap; the checker handles the rest.
  initial begin
    rst=1; start=0; win_valid=0;
    repeat(2) @(negedge clk); rst=0;
    @(negedge clk); start=1; win_valid=1;
    @(negedge clk); start=0;
    repeat(5) @(negedge clk);
    win_valid=0; repeat(2) @(negedge clk); win_valid=1;   // gap test
    wait (done);
    @(negedge clk); win_valid=0;
    repeat(2) @(negedge clk);
    if (checks != CI*CO*NUM_POS)
      $display("WARN: %0d checks, expected %0d", checks, CI*CO*NUM_POS);
    if (errors==0) $display("=== ALL PASS (%0d checks) ===", checks);
    else            $display("=== %0d FAILURES ===", errors);
    $finish;
  end
endmodule