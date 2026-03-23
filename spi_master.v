`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Create Date: 03/19/2026 11:41:50 AM
// Design Name:  SPI protocol file which is used to interpret the file
// Module Name: spi_master
// Project Name: FPGA_SPI
//////////////////////////////////////////////////////////////////////////////////

module spi_master(
    input clk, rst, start,
    input [7:0] data_in, clk_div,
    input miso,
    input cpol, cpha,   // CPOL - clock polarity , CPHA - clock phase (mode selection)
    output reg mosi, sclk, ss, done,
    output reg [7:0] data_out
    );
    
    // clk - FPGA clock 
    // rst - reset and start - trigger for SPI 
    // data_in - data to be transmitted 
    // data_out - data recd
    // sclk - SPI clock generated based on clk_div and CPOL (idle state depends on CPOL)
    // cpol - decides idle state of clock (0 -> LOW, 1 -> HIGH)
    // cpha - decides when to sample/shift data (edge selection)
    
    localparam IDLE = 0, LOAD = 1, TRANSFER = 2, DONE = 3;
    
    reg [1:0] state;
    
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg [7:0] clk_count;
    reg sclk_en; // used to enable spi clock 
    
    reg sclk_prev; // used for edge detection (previous clock value)
    
    
    //========================================================
    // behaviour style start : CLOCK GENERATION
    //========================================================
    
    always @(posedge clk or posedge rst) begin 
        if (rst) begin 
            clk_count <= 0;
            sclk <= cpol;   // idle clock depends on CPOL
        end
        else if(sclk_en) begin  // spi is enabled 
            if(clk_count == clk_div) begin
                clk_count <= 0;
                sclk <= ~sclk;  // toggling of SPI clock
            end
            else begin 
                clk_count <= clk_count + 1;       
            end
        end 
        else begin
            sclk <= cpol;   // when disabled keep clock at idle state
            clk_count <= 0;
        end
    end
    
    
    //========================================================
    // EDGE DETECTION (used to identify rising and falling edges)
    //========================================================
    
    always @(posedge clk) begin
        sclk_prev <= sclk;
    end
    
    wire rising_edge  = (sclk == 1 && sclk_prev == 0);  // LOW -> HIGH
    wire falling_edge = (sclk == 0 && sclk_prev == 1);  // HIGH -> LOW
    
    
    //========================================================
    // FSM Logic - Protocol implementation: 
    //========================================================
    
    always @(posedge clk) begin  // synchronous
        
        if (rst) begin
            state <= IDLE;
            ss <= 1;
            done <= 0;
            sclk_en <= 0;
            bit_cnt <= 0;
            shift_reg <= 0;
            data_out <= 0;
            mosi <= 0;
        end
        
        else begin
            
            case(state) 
            
            //--------------------------------------------------
            IDLE : begin 
                ss <= 1;  // slave we are deactivating (no communication)
                done <= 0;  // flag bit to indicate the completion of the protocol comm 
                sclk_en <= 0; // task is done , wait for nxt high 
                
                if (start)
                    state <= LOAD;
            end
            
            //--------------------------------------------------
            LOAD : begin 
                ss <= 0;   // selection of the slave 
                shift_reg <= data_in; // loading data into the shift register 
                bit_cnt <= 7; // we'l start loading the data from the MSB bit
                sclk_en <= 1; // this will start the clock               
                
                state <= TRANSFER;
            end 
            
            //--------------------------------------------------
            TRANSFER : begin 
                
                // CPHA = 0 -> sample first edge , shift next edge
                if (cpha == 0) begin
                    
                    // sampling from MISO
                    if ((cpol == 0 && rising_edge) || (cpol == 1 && falling_edge)) begin
                        data_out <= {data_out[6:0], miso};
                        
                        if(bit_cnt == 0)
                            state <= DONE;
                        else
                            bit_cnt <= bit_cnt - 1;
                    end
                    
                    // sending through MOSI
                    if ((cpol == 0 && falling_edge) || (cpol == 1 && rising_edge)) begin 
                        mosi <= shift_reg[7];
                        shift_reg <= {shift_reg[6:0], 1'b0};
                    end
                end
                
                // CPHA = 1 -> shift first edge , sample next edge
                else begin
                    
                    // sending through MOSI
                    if ((cpol == 0 && rising_edge) || (cpol == 1 && falling_edge)) begin 
                        mosi <= shift_reg[7];
                        shift_reg <= {shift_reg[6:0], 1'b0};
                    end
                    
                    // sampling from MISO
                    if ((cpol == 0 && falling_edge) || (cpol == 1 && rising_edge)) begin
                        data_out <= {data_out[6:0], miso};
                        
                        if(bit_cnt == 0)
                            state <= DONE;
                        else
                            bit_cnt <= bit_cnt - 1;
                    end
                end
                
            end
            
            //--------------------------------------------------
            DONE : begin 
                ss <= 1; // deselction of the slave 
                done <= 1; // transfer is done 
                sclk_en <= 0; // txn is done, it can be disabled 
                
                state <= IDLE;
            end
            
            //--------------------------------------------------
            default: state <= IDLE;
            
            endcase 
        end 
    end 
    
endmodule