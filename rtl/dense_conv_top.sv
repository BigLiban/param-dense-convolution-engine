module dense_conv_top #(
    parameter int DATA_W = 16,
    parameter int KX = 3,
    parameter int KY = 3,
    parameter int K = KX * KY,
    parameter int PROD_W = 2*DATA_W,             // 32
    parameter int DOT_W  = PROD_W + $clog2(K),   // 36
    parameter int IMG_W = 5,
    parameter int IMG_H = 5,
    parameter int CI = 1,
    parameter int CO = 1,
    parameter int ACC_W = 40,
    parameter int SHIFT = 4,
    parameter int WADDR_W = (CI*CO > 1) ? $clog2(CI*CO) : 1,
    parameter int OC_W    = (CO > 1)    ? $clog2(CO)    : 1,
    parameter bit USE_RELU = 1,
    parameter int NUM_POS = (IMG_H - KY+1) * (IMG_W - KX+1),
    parameter string WROM_FILE = "weights.hex",
    parameter string BIAS_FILE = "bias.hex"
    //parameter string WROM_FILE = "/home/mobek/Personal-Projects/dense-engine/sim/weights.hex",
    //parameter string BIAS_FILE = "/home/mobek/Personal-Projects/dense-engine/sim/bias.hex"
)(
    input logic                      clk,
    input logic                      rst,
    input logic                      start,
    input logic signed [DATA_W-1:0]  pixel_in,
    input logic                      pixel_valid,
    output logic                     out_valid,
    output logic signed [DATA_W-1:0] pixel_out,
    output logic                     done
); 
    
    // Latency knobs to be tuned with the golden tests
    localparam int WROM_LAT = 1;                 // weight ROM read latency
    localparam int DP_LAT   = 3 + $clog2(K);     // conv_datapath in -> out_valid (est.)
    localparam int OC_DELAY = WROM_LAT + DP_LAT; // oc_idx -> bias alignment
    
    // ---------- SLIDING WINDOW ----------
    logic signed [K-1:0][DATA_W-1:0] sw_window;
    logic sw_valid;
    
//    sliding_window #(
//        .DATA_W(DATA_W),
//        .KX(KX),
//        .KY(KY),
//        .K(K),
//        .IMG_W(IMG_W)
//    ) u_sliding_window(
//        .clk(clk),
//        .rst(rst),
//        .pixel_in(pixel_in),
//        .valid_in(pixel_valid),
//        .window(sw_window),
//        .window_valid(sw_valid)
//    );
    
    mairah_sliding_window #(
        .DATA_W(DATA_W),
        .KX(KX),
        .KY(KY),
        .K(K),
        .IMG_W(IMG_W),
        .IMG_H(IMG_H)
    ) u_mairah_sliding_window(
        .clk(clk),
        .rst_n(~rst),
        .pixel_in(pixel_in),
        .pixel_valid(pixel_valid),
        .window_out(sw_window),
        .window_valid(sw_valid)
    );
    
    // ---------- CONTROLLER FSM ----------
    logic [WADDR_W-1:0] weight_addr;
    logic [OC_W-1:0] oc_idx;
    logic acc_clear;
    logic ch_last;
    logic compute_valid;
    controller_fsm #(
        .CI(CI),
        .CO(CO),
        .NUM_POS(NUM_POS),
        .WADDR_W(WADDR_W),
        .OC_W(OC_W)
    ) u_controller_fsm(
        .clk(clk),
        .rst(rst),
        .start(start),
        .window_valid(sw_valid),
        .weight_addr(weight_addr),
        .oc_idx(oc_idx),
        .acc_clear(acc_clear),
        .ch_last(ch_last),
        .compute_valid(compute_valid),
        .done(done)
    );
    
    // ---------- WEIGHT ROM (1 cycle read) ----------
    logic signed [K-1:0][DATA_W-1:0] rom_weight;
    weight_rom #(
        .K(K),
        .DATA_W(DATA_W),
        .DEPTH(CI*CO),
        .ADDR_W(WADDR_W),
        .INIT_FILE(WROM_FILE)
    ) u_weight_rom(
        .clk(clk),
        .addr(weight_addr),
        .wgt(rom_weight)
    );
    
    // ---------- ALIGN WINDOW AND CONTROL TO THE ROM WEIGHTS (WROM_LAT=1 => one reg) ----------
    logic signed [K-1:0][DATA_W-1:0] win_d;
    logic v_d;
    logic clr_d;
    logic lst_d;
    always_ff @(posedge clk) begin
        win_d <= sw_window;
        v_d <= compute_valid;
        clr_d <= acc_clear;
        lst_d <= ch_last;
    end
    
    // ---------- DATAPATH (MAC -> adder tree -> accumulator) ----------
    logic signed [ACC_W-1:0] acc_out;
    logic dp_valid;
    conv_datapath #(
        .K(K),
        .DATA_W(DATA_W),
        .PROD_W(PROD_W),
        .DOT_W(DOT_W),
        .ACC_W(ACC_W)
    ) u_conv_datapath(
        .clk(clk),
        .act_in(win_d),
        .wgt_in(rom_weight),
        .valid_in(v_d),
        .clear_in(clr_d),
        .last_in(lst_d),
        .pixel_out(acc_out),
        .pixel_valid(dp_valid)
    );
    
    // ---------- ALIGN oc_idx TO THE DATAPATH OUTPUT ----------
    logic [OC_W-1:0] oc_sr [0:OC_DELAY-1];
    always_ff @(posedge clk) begin
        oc_sr[0] <= oc_idx;
        for (int i = 1; i < OC_DELAY; i++) begin
            oc_sr[i] <= oc_sr[i - 1];
        end
    end
    
    logic [OC_W-1:0] oc_d;
    assign oc_d = oc_sr[OC_DELAY-1];
    
    // ---------- BIAS + REQUANTIZATION + ReLU ----------
    bias_module #(
        .ACC_W(ACC_W),
        .DATA_W(DATA_W),
        .SHIFT(SHIFT),
        .DEPTH(CO),
        .ADDR_W(WADDR_W),
        .USE_RELU(USE_RELU),
        .INIT_FILE(BIAS_FILE)
    ) u_bias_module(
        .clk(clk),
        .in_valid(dp_valid),
        .acc_in(acc_out),
        .oc_addr(oc_d),
        .out_valid(out_valid),
        .pixel_out(pixel_out)
    );
    
endmodule