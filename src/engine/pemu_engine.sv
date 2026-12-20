// PORT CONTRACT + STRUCTURAL SKELETON - one protocol engine.
// Owner: engine integration. Functional units are instantiated with their
// final ports; the decoder / FETCH-EXEC state machine (marked TODO) drives
// the unit control signals and the commit strobes.
//
// Timing (isa.md): START accepted on edge k -> fetch on k+1 -> first commit
// on k+2; ordinary instructions then commit every two edges. Blocking
// instructions stay in EXEC and re-evaluate every edge.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_engine (
    input  wire        clk,
    input  wire        rst_n,

    // ---- control from management (host-interface.md) ----
    input  wire        start,          // accepted only when stopped, image valid, entry < length
    input  wire        stop,           // release outputs, cancel actions
    input  wire        clear_fault,    // CLEAR_FAULT: FAULT -> STOPPED
    input  wire [7:0]  entry_pc,       // ENTRY_PC
    input  wire [8:0]  prog_len,       // 1..256 words of the validated image
    input  wire        image_valid,    // set by LOAD_END after CRC32 check
    input  wire [7:0]  own_mask,       // OWN_MASK for this engine
    input  wire [15:0] wait_limit,     // WAIT_LIMIT

    // ---- instruction memory read port (synchronous: data the edge after ren) ----
    output wire        imem_ren,
    output wire [7:0]  imem_raddr,
    input  wire [31:0] imem_rdata,

    // ---- host side of the byte queues ----
    input  wire        tx_push,        // TX_WRITE byte, legal only if pre-edge !tx_full
    input  wire [7:0]  tx_data,
    output wire [4:0]  tx_count,
    input  wire        rx_pop,         // RX_READ byte, legal only if pre-edge rx_count != 0
    output wire [7:0]  rx_head,
    output wire [4:0]  rx_count,

    // ---- device data memory host port (engine stopped) ----
    input  wire        dmem_host_we,
    input  wire [5:0]  dmem_host_addr,
    input  wire [7:0]  dmem_host_wdata,
    output wire [7:0]  dmem_host_rdata,

    // ---- shared time, pins and events ----
    input  wire [31:0] time_lo,        // T(k) from pemu_timebase
    input  wire [7:0]  pins_sync,      // from pemu_pin_ctrl
    input  wire [1:0]  evt_in,         // event flags, pre-edge
    output wire [1:0]  evt_post,       // pulses on the committing edge
    output wire [1:0]  evt_take,

    // ---- pin intent registers (to pemu_pin_ctrl) ----
    output wire [7:0]  out_val,
    output wire [7:0]  out_oe,

    // ---- capture marker ----
    output wire        mark_valid,
    output wire [7:0]  mark_tag,

    // ---- status and first fault (READ_STATUS) ----
    output wire [1:0]  state,          // pemu_pkg::ST_*
    output wire [3:0]  fault_code,
    output wire [7:0]  fault_pc,
    output wire [31:0] fault_word,
    output wire [31:0] fault_time,
    output wire [7:0]  fault_mask,
    output wire        more_errors,

    // ---- debug, for the model-vs-RTL scoreboard (unused in the top, pruned in synthesis) ----
    output wire        dbg_commit,     // an instruction committed on this edge
    output wire [7:0]  dbg_pc,
    output wire [31:0] dbg_ir,
    output wire [63:0] dbg_regs,       // {R3, R2, R1, R0}
    output wire        dbg_z,
    output wire        dbg_lt,
    output wire [15:0] dbg_isr,
    output wire [15:0] dbg_osr,
    output wire [31:0] dbg_anchor,
    output wire [1:0]  dbg_queue_count
);
  // ------------------------------------------------------------------------
  // Control signals driven by the decoder / FSM.  TODO(integration): replace
  // these tie-offs with the FETCH/EXEC state machine and decode logic.
  // ------------------------------------------------------------------------
  logic [2:0]  alu_op;
  logic [15:0] alu_a, alu_b;
  logic        shf_clear, shf_osr_load, shf_tx, shf_rx, shf_msb, shf_rx_bit;
  logic [15:0] shf_osr_load_value;
  logic        wt_active, wt_first, wt_pin_mode;
  logic [15:0] wt_cycles;
  logic [1:0]  wt_pin_cond;
  logic [2:0]  wt_pin_sel;
  logic        sch_cancel, anc_commit, anc_latch, sch_check, sch_commit, smp_take;
  logic [1:0]  anc_mode, sch_kind;
  logic [15:0] anc_imm, sch_offset;
  logic [31:0] anc_pair;
  logic [7:0]  sch_mask, sch_value;
  logic        txq_pop, rxq_push, q_clear;
  logic [7:0]  rxq_data;

  assign {alu_op, alu_a, alu_b} = '0;
  assign {shf_clear, shf_osr_load, shf_tx, shf_rx, shf_msb, shf_rx_bit, shf_osr_load_value} = '0;
  assign {wt_active, wt_first, wt_pin_mode, wt_cycles, wt_pin_cond, wt_pin_sel} = '0;
  assign {sch_cancel, anc_commit, anc_latch, sch_check, sch_commit, smp_take} = '0;
  assign {anc_mode, sch_kind, anc_imm, sch_offset, anc_pair, sch_mask, sch_value} = '0;
  assign {txq_pop, rxq_push, q_clear, rxq_data} = '0;

  // ------------------------------------------------------------------------
  // Functional units
  // ------------------------------------------------------------------------
  wire [15:0] alu_y;
  wire        alu_z, alu_lt, alu_wr;
  pemu_alu u_alu (.op(alu_op), .a(alu_a), .b(alu_b), .y(alu_y), .z(alu_z), .lt(alu_lt), .wr_rd(alu_wr));

  wire        shf_tx_bit;
  wire [15:0] isr, osr;
  pemu_io_shift u_shift (
      .clk(clk), .rst_n(rst_n), .clear(shf_clear), .osr_load(shf_osr_load),
      .osr_load_value(shf_osr_load_value), .tx_shift(shf_tx), .rx_shift(shf_rx),
      .msb_first(shf_msb), .rx_bit(shf_rx_bit), .tx_bit(shf_tx_bit), .isr(isr), .osr(osr));

  wire wt_done, wt_timeout;
  pemu_wait_unit u_wait (
      .clk(clk), .rst_n(rst_n), .active(wt_active), .first(wt_first), .pin_mode(wt_pin_mode),
      .cycles(wt_cycles), .pin_cond(wt_pin_cond), .pin_sel(wt_pin_sel), .pins(pins_sync),
      .wait_limit(wait_limit), .done(wt_done), .timeout(wt_timeout));

  wire [31:0] anchor;
  wire        sch_ready, sch_fault, act_valid, late_fault, smp_valid, q_empty;
  wire [3:0]  sch_fault_code;
  wire [1:0]  act_kind, q_count;
  wire [7:0]  act_mask, act_value, smp_value;
  wire [31:0] smp_tick;
  pemu_sched_unit u_sched (
      .clk(clk), .rst_n(rst_n), .cancel(sch_cancel), .time_lo(time_lo), .pins(pins_sync),
      .own_mask(own_mask), .anchor_commit(anc_commit), .anchor_mode(anc_mode), .anchor_imm(anc_imm),
      .anchor_pair(anc_pair), .anchor_latch(anc_latch), .anchor(anchor), .sched_check(sch_check),
      .sched_commit(sch_commit), .sched_kind(sch_kind), .sched_offset(sch_offset),
      .sched_mask(sch_mask), .sched_value(sch_value), .sched_ready(sch_ready),
      .sched_fault(sch_fault), .sched_fault_code(sch_fault_code), .act_valid(act_valid),
      .act_kind(act_kind), .act_mask(act_mask), .act_value(act_value), .late_fault(late_fault),
      .sample_valid(smp_valid), .sample_value(smp_value), .sample_tick(smp_tick),
      .sample_take(smp_take), .queue_empty(q_empty), .queue_count(q_count));

  wire [7:0] txq_head;
  wire       txq_full, txq_empty, rxq_full, rxq_empty;
  pemu_fifo #(.DEPTH(pemu_pkg::FIFO_DEPTH), .WIDTH(8)) u_txq (
      .clk(clk), .rst_n(rst_n), .clear(q_clear), .push(tx_push), .push_data(tx_data),
      .pop(txq_pop), .head(txq_head), .count(tx_count), .full(txq_full), .empty(txq_empty));
  pemu_fifo #(.DEPTH(pemu_pkg::FIFO_DEPTH), .WIDTH(8)) u_rxq (
      .clk(clk), .rst_n(rst_n), .clear(q_clear), .push(rxq_push), .push_data(rxq_data),
      .pop(rx_pop), .head(rx_head), .count(rx_count), .full(rxq_full), .empty(rxq_empty));

  // ------------------------------------------------------------------------
  // Outputs.  TODO(integration): registers R0-R3, flags, PC, data memory,
  // out_val/out_oe intent registers, collision check, fault capture.
  // ------------------------------------------------------------------------
  assign imem_ren = 1'b0;
  assign imem_raddr = '0;
  assign dmem_host_rdata = '0;
  assign evt_post = '0;
  assign evt_take = '0;
  assign out_val = '0;
  assign out_oe = '0;
  assign mark_valid = 1'b0;
  assign mark_tag = '0;
  assign state = pemu_pkg::ST_STOPPED;
  assign fault_code = pemu_pkg::FAULT_NONE;
  assign fault_pc = '0;
  assign fault_word = '0;
  assign fault_time = '0;
  assign fault_mask = '0;
  assign more_errors = 1'b0;
  assign dbg_commit = 1'b0;
  assign dbg_pc = '0;
  assign dbg_ir = '0;
  assign dbg_regs = '0;
  assign dbg_z = 1'b0;
  assign dbg_lt = 1'b0;
  assign dbg_isr = isr;
  assign dbg_osr = osr;
  assign dbg_anchor = anchor;
  assign dbg_queue_count = q_count;

  wire _unused = &{start, stop, clear_fault, entry_pc, prog_len, image_valid, imem_rdata, dmem_host_we,
                   dmem_host_addr, dmem_host_wdata, evt_in, alu_y, alu_z, alu_lt, alu_wr, shf_tx_bit,
                   wt_done, wt_timeout, sch_ready, sch_fault, sch_fault_code, act_valid, act_kind,
                   act_mask, act_value, late_fault, smp_valid, smp_value, smp_tick, q_empty, txq_head,
                   txq_full, txq_empty, rxq_full, rxq_empty, 1'b0};
endmodule
