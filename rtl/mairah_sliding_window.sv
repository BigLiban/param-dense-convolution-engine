module mairah_sliding_window #(
    parameter int DATA_W = 16,
    parameter int KX     = 3,
    parameter int KY     = 3,
    parameter int K      = 9,
    parameter int IMG_W  = 28,
    parameter int IMG_H  = 28
)(
    input  logic                                 clk,
    input  logic                                 rst_n,
    input  logic signed [DATA_W-1:0]             pixel_in,
    input  logic                                 pixel_valid,
    output logic signed [KY*KX-1:0][DATA_W-1:0] window_out,
    output logic                                 window_valid
);

    //total shift register depth to span KY rows plus KX columns
    localparam int CHAIN_LEN = (KY-1) * IMG_W + KX;

    //flat pixel chain acting as the line buffer, index 0 is the newest pixel
    logic signed [DATA_W-1:0] pixel_chain [0:CHAIN_LEN-1];
    //horizontal and vertical position of the pixel currently being loaded
    logic [$clog2(IMG_W)-1:0] x_pos;
    logic [$clog2(IMG_H)-1:0] y_pos;

    always_ff @(posedge clk or negedge rst_n) begin
        //on reset, clear all positions and the pixel chain to zero
        if (!rst_n) begin
            x_pos <= '0;
            y_pos <= '0;
            for (int i = 0; i < CHAIN_LEN; i++)
                pixel_chain[i] <= '0;
        end else if (pixel_valid) begin
            //shift new pixel into index 0 and slide everything else down
            pixel_chain[0] <= pixel_in;
            for (int i = 1; i < CHAIN_LEN; i++)
                pixel_chain[i] <= pixel_chain[i-1];

            //wrap x_pos at end of row and increment y_pos
            if (x_pos == IMG_W - 1) begin
                x_pos <= '0;
                y_pos <= (y_pos == IMG_H - 1) ? '0 : y_pos + 1;
            end else begin
                x_pos <= x_pos + 1;
            end
        end
    end

//    always_comb begin
//        //tap pixel_chain in row-major order, rows are spaced IMG_W apart, columns are adjacent 
//        for (int ky = 0; ky < KY; ky++) begin
//            for (int kx = 0; kx < KX; kx++) begin
//                //oldest row is deepest in the chain, newest row is closest to index 0 
//                window_out[ky*KX + kx] = pixel_chain[(KY-1-ky)*IMG_W + (KX-1-kx)];
//            end
//        end

//    end
    
    genvar gROW, gCOL;
    generate
        for (gROW = 0; gROW < KY; gROW++) begin
            for (gCOL = 0; gCOL < KX; gCOL++) begin
                assign window_out[gROW*KX + gCOL] = pixel_chain[(KY-1-gROW)*IMG_W + (KX-1-gCOL)];
                //assign window_out[gROW*KX + gCOL] = pixel_chain[(KY-1-gROW)*IMG_W + gCOL]; 
            end
        end
    endgenerate

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            window_valid <= 1'b0;
        else
            //goes high one cycle after complete window is loaded, suppressed at row borders
            window_valid <= pixel_valid && (y_pos >= KY-1) && (x_pos >= KX-1);
    end

endmodule

