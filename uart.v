//=====================================================================
// UART RTL - Transmitter and Receiver
// For simulation in Xilinx Vivado
// Frame format: 1 start bit (0) + 8 data bits (LSB first) + 1 stop bit (1)
//=====================================================================

//---------------------------------------------------------------------
// UART Transmitter
//---------------------------------------------------------------------
module uart_tx #(
    parameter CLK_FREQ  = 50_000_000,   // system clock frequency (Hz)
    parameter BAUD_RATE = 1_000_000     // desired baud rate
)(
    input  wire       clk,
    input  wire       rst_n,      // active-low synchronous reset
    input  wire       tx_start,   // pulse high for 1 clk to start transmission
    input  wire [7:0] tx_data,    // byte to transmit
    output reg        tx_line,    // serial output line (idles high)
    output reg        tx_busy,    // high while transmitting
    output reg        tx_done     // 1-clk pulse when transmission complete
);
    localparam integer BAUD_DIV = CLK_FREQ / BAUD_RATE;

    localparam S_IDLE  = 3'd0,
               S_START = 3'd1,
               S_DATA  = 3'd2,
               S_STOP  = 3'd3,
               S_DONE  = 3'd4;

    reg [2:0]  state;
    reg [15:0] clk_cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  data_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= S_IDLE;
            tx_line  <= 1'b1;
            tx_busy  <= 1'b0;
            tx_done  <= 1'b0;
            clk_cnt  <= 16'd0;
            bit_idx  <= 3'd0;
            data_reg <= 8'd0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    tx_line <= 1'b1;
                    tx_busy <= 1'b0;
                    clk_cnt <= 16'd0;
                    if (tx_start) begin
                        data_reg <= tx_data;
                        tx_busy  <= 1'b1;
                        state    <= S_START;
                    end
                end

                S_START: begin
                    tx_line <= 1'b0;                 // start bit
                    if (clk_cnt == BAUD_DIV-1) begin
                        clk_cnt <= 16'd0;
                        bit_idx <= 3'd0;
                        state   <= S_DATA;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                S_DATA: begin
                    tx_line <= data_reg[bit_idx];    // LSB first
                    if (clk_cnt == BAUD_DIV-1) begin
                        clk_cnt <= 16'd0;
                        if (bit_idx == 3'd7)
                            state <= S_STOP;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                S_STOP: begin
                    tx_line <= 1'b1;                 // stop bit
                    if (clk_cnt == BAUD_DIV-1) begin
                        clk_cnt <= 16'd0;
                        state   <= S_DONE;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                S_DONE: begin
                    tx_busy <= 1'b0;
                    tx_done <= 1'b1;
                    state   <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//---------------------------------------------------------------------
// UART Receiver
//---------------------------------------------------------------------
module uart_rx #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 1_000_000
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_line,    // serial input line
    output reg  [7:0] rx_data,    // received byte
    output reg        rx_done     // 1-clk pulse when a byte has been received
);
    localparam integer BAUD_DIV  = CLK_FREQ / BAUD_RATE;
    localparam integer HALF_BAUD = BAUD_DIV / 2;

    localparam S_IDLE  = 3'd0,
               S_START = 3'd1,
               S_DATA  = 3'd2,
               S_STOP  = 3'd3;

    reg [2:0]  state;
    reg [15:0] clk_cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  data_reg;

    // 2-stage synchronizer for the async serial input
    reg rx_sync0, rx_sync1;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync0 <= 1'b1;
            rx_sync1 <= 1'b1;
        end else begin
            rx_sync0 <= rx_line;
            rx_sync1 <= rx_sync0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= S_IDLE;
            clk_cnt  <= 16'd0;
            bit_idx  <= 3'd0;
            data_reg <= 8'd0;
            rx_data  <= 8'd0;
            rx_done  <= 1'b0;
        end else begin
            rx_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    clk_cnt <= 16'd0;
                    if (rx_sync1 == 1'b0)            // start bit edge detected
                        state <= S_START;
                end

                S_START: begin
                    if (clk_cnt == HALF_BAUD-1) begin
                        if (rx_sync1 == 1'b0) begin  // confirm still low at mid-bit
                            clk_cnt <= 16'd0;
                            bit_idx <= 3'd0;
                            state   <= S_DATA;
                        end else
                            state <= S_IDLE;          // glitch, abort
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                S_DATA: begin
                    if (clk_cnt == BAUD_DIV-1) begin
                        clk_cnt <= 16'd0;
                        data_reg[bit_idx] <= rx_sync1; // sample at bit center
                        if (bit_idx == 3'd7)
                            state <= S_STOP;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                S_STOP: begin
                    if (clk_cnt == BAUD_DIV-1) begin
                        clk_cnt <= 16'd0;
                        rx_data <= data_reg;
                        rx_done <= 1'b1;
                        state   <= S_IDLE;
                    end else
                        clk_cnt <= clk_cnt + 1'b1;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule