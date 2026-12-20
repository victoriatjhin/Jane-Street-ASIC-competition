// PORT CONTRACT - input/output shift registers (ISR/OSR). Owner: functional units (Tim).
// State changes only on edges where a strobe is high. TX and RX may both
// shift on the same edge (duplex).
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_io_shift (
    input  wire        clk,
    input  wire        rst_n,          // synchronous: isr <= 0, osr <= 0
    input  wire        clear,          // SHIFT clear mode: isr <= 0, osr <= 0
    input  wire        osr_load,       // MOV OSR,R[ra] or PULL shifter mode
    input  wire [15:0] osr_load_value,
    input  wire        tx_shift,       // SHIFT TX commit
    input  wire        rx_shift,       // SHIFT RX commit
    input  wire        msb_first,      // SHIFT opt[2]
    input  wire        rx_bit,         // synchronized RX pin, pre-edge
    output wire        tx_bit,         // bit a tx_shift on this edge emits (osr[15] or osr[0])
    output wire [15:0] isr,
    output wire [15:0] osr
);
  assign tx_bit = 1'b0;
  assign isr = '0;
  assign osr = '0;
  wire _unused = &{clk, rst_n, clear, osr_load, osr_load_value, tx_shift, rx_shift, msb_first, rx_bit, 1'b0};
endmodule
