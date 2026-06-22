module sliding_window #(
    parameter int DATA_W = 16,
    parameter int KX = 3,   // Kernel width
    parameter int KY = 3,   // Kernel height
    parameter int K = KX * KY,
    parameter int IMG_W = 28
)(
    input  logic                             clk,
    input  logic                             rst,
    input  logic signed [DATA_W-1:0]         pixel_in,
    input  logic                             valid_in,
    output logic signed [K-1:0][DATA_W-1:0]  window,
    output logic                             window_valid
);
    logic signed [DATA_W-1:0] line_buffer0 [0:IMG_W-1]; // First line buffer that holds 1 row back of data
    logic signed [DATA_W-1:0] line_buffer1 [0:IMG_W-1]; // Second line buffer that holds 2 rows back of data
    
    // holds the data of the KX * KY window
    // window_r[KY-1][KX-1] holds the latest pixel that just streamed in
    logic signed [DATA_W-1:0] window_r [0:KY-1][0:KX-1];
    
    // Track where the incoming pixel is
    logic [$clog2(IMG_W)-1:0] col;
    logic [$clog2(KY)-1:0] row;
    
    always_ff @(posedge clk) begin
        if(rst) begin
            col <= '0;
            row <= '0;
            window_valid <= 1'b0;
        end else if (valid_in) begin
            // Feed the line buffers
            line_buffer0[0] <= pixel_in;
            for(int i = 1; i < IMG_W; i++) begin
                line_buffer0[i] <= line_buffer0[i-1];
            end
            
            line_buffer1[0] <= line_buffer0[IMG_W-1]; // Fed the very last input of the first line buffer (line_buffer0)
            for(int i = 1; i < IMG_W; i++) begin
                line_buffer1[i] <= line_buffer1[i-1];
            end
            
            // Shift every entry in the 2D window over by 1 (visualize these like they're 3 conveyer belts continously being fed data, whether garbage or not)
            for(int r = 0; r < KY; r++) begin
                for(int c = KX-1; c > 0; c--) begin
                    window_r[r][c] <= window_r[r][c-1];
                end
            end
            
            // feed current data and buffered data to the left most column of the window registers 
            window_r[2][0] <= pixel_in; 
            window_r[1][0] <= line_buffer0[IMG_W-1];
            window_r[0][0] <= line_buffer1[IMG_W-1];
            
            window_valid <= (row >= KY-1) && (col >= KX-1); // window is only valid if it fits in KX * KY dimensions.
            
            if(col == IMG_W-1) begin
                col <= '0;
                if(row < KY-1) begin
                    row <= row + 1'b1;
                end
            end else begin
                col <= col + 1'b1;
            end
        end else begin
            window_valid <= 1'b0;
        end
    end
    
    genvar gROW, gCOL;
    generate
        for (gROW = 0; gROW < KY; gROW++) begin
            for (gCOL = 0; gCOL < KX; gCOL++) begin
                assign window[gROW*KX + gCOL] = window_r[gROW][gCOL]; // place packed window results into an unpacked array
            end
        end
    endgenerate
endmodule