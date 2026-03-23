module tb_spi_master;

    reg clk, rst, start;
    reg [7:0] data_in, clk_div;
    reg miso;
    reg cpol, cpha;

    wire mosi, sclk, ss, done;
    wire [7:0] data_out;

    spi_master uut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .data_in(data_in),
        .clk_div(clk_div),
        .miso(miso),
        .cpol(cpol),
        .cpha(cpha),
        .mosi(mosi),
        .sclk(sclk),
        .ss(ss),
        .done(done),
        .data_out(data_out)
    );

    //----------------------------------
    // Clock
    //----------------------------------
    always #5 clk = ~clk;

    //----------------------------------
    // Stimulus
    //----------------------------------
    initial begin
        clk = 0;
        rst = 1;
        start = 0;
        data_in = 8'hA5;
        clk_div = 4;
        miso = 0;

        // Try different modes
        cpol = 0; cpha = 0;  // Mode 0

        #20 rst = 0;

        #20 start = 1;
        #10 start = 0;

        // MISO pattern (example: 11001100)
        #50 miso = 1;
        #50 miso = 1;
        #50 miso = 0;
        #50 miso = 0;
        #50 miso = 1;
        #50 miso = 1;
        #50 miso = 0;
        #50 miso = 0;

        #500 $finish;
    end

endmodule