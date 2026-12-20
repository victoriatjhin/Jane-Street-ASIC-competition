// PORT CONTRACT - WAIT / WAITPIN unit. Owner: functional units (Tim).
// The engine holds `active` high on every EXEC edge of a WAIT or WAITPIN and
// `first` high only on the first one. done/timeout are combinational for the
// current edge; the engine commits on done and faults WAIT_TIMEOUT on timeout.
// WAIT n: done on the (n+1)th EXEC edge.  WAITPIN: LOW/HIGH may match on the
// first edge; RISE/FALL arm on the first edge and match a later transition.
// timeout: WAIT_LIMIT unmatched observations (0 = no limit); a match on the
// last allowed observation wins.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_wait_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        active,
    input  wire        first,
    input  wire        pin_mode,     // 0 = WAIT cycles, 1 = WAITPIN
    input  wire [15:0] cycles,       // WAIT imm
    input  wire [1:0]  pin_cond,     // pemu_pkg::WP_LOW .. WP_FALL
    input  wire [2:0]  pin_sel,      // WAITPIN imm[2:0]
    input  wire [7:0]  pins,         // synchronized pins, pre-edge
    input  wire [15:0] wait_limit,   // WAIT_LIMIT config, applies to WAITPIN only
    output wire        done,
    output wire        timeout
);
  assign done = 1'b0;
  assign timeout = 1'b0;
  wire _unused = &{clk, rst_n, active, first, pin_mode, cycles, pin_cond, pin_sel, pins, wait_limit, 1'b0};
endmodule
