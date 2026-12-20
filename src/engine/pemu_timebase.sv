// PORT CONTRACT - shared timebase. Implementation owner: host/physical.
// time_now is the registered counter value, i.e. T(k) before edge k.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_timebase #(
    parameter int TIME_W = 32               // 48 if the wider timebase is adopted
) (
    input  wire              clk,
    input  wire              rst_n,          // synchronous, active low: time_now <= 0
    input  wire              preload_en,     // test only, both engines stopped
    input  wire [TIME_W-1:0] preload_value,
    output wire [TIME_W-1:0] time_now        // increments by exactly 1 per edge
);
  assign time_now = '0;
  wire _unused = &{clk, rst_n, preload_en, preload_value, 1'b0};
endmodule
