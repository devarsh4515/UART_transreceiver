//=====================================================================
// UART Testbench
// Connects uart_tx serial output directly to uart_rx serial input
// (loopback wiring done in the testbench, not inside the RTL) and
// sends several bytes to demonstrate the full protocol on the waveform.
//=====================================================================
`timescale 1ns/1ps

module uart_tb;

    localparam CLK_FREQ  = 50_000_000;
    localparam BAUD_RATE = 1_000_000;   // higher baud used only to keep sim short

    reg        clk;
    reg        rst_n;
    reg        tx_start;
    reg  [7:0] tx_data;
    wire       tx_line;
    wire       tx_busy;
    wire       tx_done;

    wire [7:0] rx_data;
    wire       rx_done;

    // instantiate transmitter
    uart_tx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) DUT_TX (
        .clk     (clk),
        .rst_n   (rst_n),
        .tx_start(tx_start),
        .tx_data (tx_data),
        .tx_line (tx_line),
        .tx_busy (tx_busy),
        .tx_done (tx_done)
    );

    // instantiate receiver, wired to tx_line (loopback)
    uart_rx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) DUT_RX (
        .clk    (clk),
        .rst_n  (rst_n),
        .rx_line(tx_line),
        .rx_data(rx_data),
        .rx_done(rx_done)
    );

    // 50 MHz clock -> 20 ns period
    initial clk = 1'b0;
    always #10 clk = ~clk;

    // check every received byte against what was sent
    reg [7:0] expected_data;
    integer   errors = 0;

    task send_byte(input [7:0] data);
        begin
            expected_data = data;
            @(posedge clk);
            tx_data  = data;
            tx_start = 1'b1;
            @(posedge clk);
            tx_start = 1'b0;
            wait (tx_done == 1'b1);
            @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("uart_tb.vcd");
        $dumpvars(0, uart_tb);

        rst_n    = 1'b0;
        tx_start = 1'b0;
        tx_data  = 8'h00;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        repeat (5) @(posedge clk);

        send_byte(8'hA5);
        repeat (30) @(posedge clk);

        send_byte(8'h3C);
        repeat (30) @(posedge clk);

        send_byte(8'h00);
        repeat (30) @(posedge clk);

        send_byte(8'hFF);
        repeat (60) @(posedge clk);

        if (errors == 0)
            $display("\n*** UART TEST PASSED: all bytes received correctly ***\n");
        else
            $display("\n*** UART TEST FAILED: %0d byte mismatch(es) ***\n", errors);

        $finish;
    end

    // scoreboard: check each received byte
    always @(posedge rx_done) begin
        if (rx_data !== expected_data) begin
            errors = errors + 1;
            $display("T=%0t ERROR: expected=%h got=%h", $time, expected_data, rx_data);
        end else begin
            $display("T=%0t PASS: byte 0x%h received correctly", $time, rx_data);
        end
    end

    initial begin
        $monitor("T=%0t rst_n=%b tx_start=%b tx_data=%h tx_line=%b tx_busy=%b tx_done=%b | rx_data=%h rx_done=%b",
                   $time, rst_n, tx_start, tx_data, tx_line, tx_busy, tx_done, rx_data, rx_done);
    end

endmodule