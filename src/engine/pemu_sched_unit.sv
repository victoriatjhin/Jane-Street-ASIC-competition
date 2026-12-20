// PORT CONTRACT - timing unit: anchor, two-entry scheduled-action queue and
// scheduled SAMPLE latch. Owner: functional units (Tim).
//
// Check/commit convention: sched_ready / sched_fault are combinational from
// pre-edge state for a SCHED in EXEC (sched_check high). The engine asserts
// sched_commit only on the edge the whole SCHED instruction commits.
// Admission rules (timing.md): due = anchor + offset mod 2^32; lead = due - time_lo
// (signed); full queue -> not ready (wait); lead < 4 or >= 2^31 -> ACTION_LATE;
// due not strictly after the tail -> ACTION_ORDER; DRIVE/RELEASE mask outside
// own_mask -> PIN_OWNERSHIP; SAMPLE while one pending or unread -> SAMPLE_BUSY.
// Firing: the head fires on the edge where time_lo == due. act_* is valid
// for DRIVE/RELEASE on that edge; SAMPLE fires internally into the latch.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_sched_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cancel,          // HALT/STOP/fault: empty queue, clear sample latch
    input  wire [31:0] time_lo,         // T(k)
    input  wire [7:0]  pins,            // synchronized pins, pre-edge (SAMPLE firing)
    input  wire [7:0]  own_mask,
    // anchor
    input  wire        anchor_commit,   // ANCHOR instruction commits
    input  wire [1:0]  anchor_mode,     // ANC_NOW / ANC_ADD_IMM / ANC_FROM_PAIR
    input  wire [15:0] anchor_imm,
    input  wire [31:0] anchor_pair,     // {R[rd+1], R[rd]}
    input  wire        anchor_latch,    // WAITPIN with latch commits: anchor <= time_lo
    output wire [31:0] anchor,
    // SCHED admission
    input  wire        sched_check,     // SCHED is in EXEC this edge
    input  wire        sched_commit,
    input  wire [1:0]  sched_kind,      // ACT_DRIVE / ACT_RELEASE / ACT_SAMPLE
    input  wire [15:0] sched_offset,    // imm
    input  wire [7:0]  sched_mask,      // R[rd][15:8]
    input  wire [7:0]  sched_value,     // R[rd][7:0]
    output wire        sched_ready,     // may commit this edge
    output wire        sched_fault,
    output wire [3:0]  sched_fault_code,
    // firing (DRIVE / RELEASE)
    output wire        act_valid,
    output wire [1:0]  act_kind,
    output wire [7:0]  act_mask,
    output wire [7:0]  act_value,
    output wire        late_fault,      // head already late: INTERNAL_QUEUE
    // scheduled SAMPLE latch
    output wire        sample_valid,
    output wire [7:0]  sample_value,
    output wire [31:0] sample_tick,
    input  wire        sample_take,     // SAMPLE consume commits
    // BARRIER / debug
    output wire        queue_empty,
    output wire [1:0]  queue_count
);
  assign anchor = '0;
  assign sched_ready = 1'b0;
  assign sched_fault = 1'b0;
  assign sched_fault_code = '0;
  assign act_valid = 1'b0;
  assign act_kind = '0;
  assign act_mask = '0;
  assign act_value = '0;
  assign late_fault = 1'b0;
  assign sample_valid = 1'b0;
  assign sample_value = '0;
  assign sample_tick = '0;
  assign queue_empty = 1'b1;
  assign queue_count = '0;
  wire _unused = &{clk, rst_n, cancel, time_lo, pins, own_mask, anchor_commit, anchor_mode, anchor_imm,
                   anchor_pair, anchor_latch, sched_check, sched_commit, sched_kind, sched_offset,
                   sched_mask, sched_value, sample_take, 1'b0};
endmodule
