// PORT CONTRACT - byte FIFO (TX and RX queues). Owner: functional units (Tim).
// Same-edge rule (memory.md): callers decide push/pop legality from the
// pre-edge count only. A pop on the same edge does not make room for a push,
// and a push on the same edge does not satisfy a pop. Both may happen on one
// edge when each is legal on its own.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_fifo #(
    parameter int DEPTH = 16,
    parameter int WIDTH = 8
) (
    input  wire                     clk,
    input  wire                     rst_n,
    input  wire                     clear,
    input  wire                     push,        // only when !full (pre-edge)
    input  wire [WIDTH-1:0]         push_data,
    input  wire                     pop,         // only when !empty (pre-edge)
    output wire [WIDTH-1:0]         head,        // oldest entry, valid when !empty
    output wire [$clog2(DEPTH):0]   count,
    output wire                     full,
    output wire                     empty
);
  assign head = '0;
  assign count = '0;
  assign full = 1'b0;
  assign empty = 1'b1;
  wire _unused = &{clk, rst_n, clear, push, push_data, pop, 1'b0};
endmodule
