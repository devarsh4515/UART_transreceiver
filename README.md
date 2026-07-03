# UART Transceiver (Verilog)

## Overview
This project implements a UART (Universal Asynchronous Receiver Transmitter) Transmitter and Receiver in Verilog HDL. The design supports full-duplex serial communication using an 8-bit data frame and is verified through behavioral simulation in Xilinx Vivado.

## Features
- UART Transmitter
- UART Receiver
- 8-bit Data Transmission
- 1 Start Bit
- 1 Stop Bit
- Loopback Verification (TX connected to RX)
- Behavioral Simulation
- Self-checking Testbench

## Specifications
- Language: Verilog HDL
- Tool: Xilinx Vivado 2025.1
- Clock Frequency: 50 MHz
- Baud Rate: 1 Mbps
- Frame Format: 1 Start Bit + 8 Data Bits + 1 Stop Bit

## Project Structure
```
uart.v
uart_tb.v
README.md
```

## Simulation
The testbench performs loopback communication by connecting the transmitter output directly to the receiver input.

Test Data:
- 0xA5
- 0x3C
- 0x00
- 0xFF

Simulation verifies:
- Correct transmission
- Correct reception
- tx_done signal
- rx_done signal
- Zero transmission errors

## Waveform Highlights
- Clock Generation
- Reset
- UART Transmission
- UART Reception
- Busy Signal
- Done Signal
- Received Data Verification

## Result
All transmitted bytes were successfully received.

Errors = 0

## Future Improvements
- Configurable Parity
- Multiple Stop Bits
- FIFO Buffer
- Baud Rate Generator
- Interrupt Support
