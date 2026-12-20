// PORT CONTRACT - shared pin control. Owner: functional units (Tim).
// Inputs: two-flop synchronizers on uio_in. Outputs: for each pin, only the
// owning engine's intent is used; open-drain conversion is applied last
// (value 0 -> drive low, value 1 -> release); uio_out/uio_oe are registered.
// Reset, !ena and estop release every pin. Engines clear their own out_oe
// on HALT, STOP and fault.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_pin_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       ena,
    input  wire       estop,             // synchronized EMERGENCY_STOP level
    // pads
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    output wire [7:0] pins_sync,         // to engines and capture
    // configuration (OWN_MASK / OPEN_DRAIN_MASK), changed only while both stopped
    input  wire [7:0] own_a,
    input  wire [7:0] own_b,             // own_a & own_b == 0
    input  wire [7:0] open_drain_mask,
    // engine intent registers
    input  wire [7:0] a_out_val,
    input  wire [7:0] a_out_oe,
    input  wire [7:0] b_out_val,
    input  wire [7:0] b_out_oe
);
  assign uio_out = '0;
  assign uio_oe = '0;
  assign pins_sync = '0;
  wire _unused = &{clk, rst_n, ena, estop, uio_in, own_a, own_b, open_drain_mask,
                   a_out_val, a_out_oe, b_out_val, b_out_oe, 1'b0};
endmodule
