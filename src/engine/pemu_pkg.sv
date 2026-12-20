// Shared constants for the protocol emulator, execution contract version 0.1.
// Names follow docs/architecture/isa.md and pins-and-reset.md exactly.
// SPDX-License-Identifier: Apache-2.0

`default_nettype none

package pemu_pkg;

  // ---- widths ------------------------------------------------------------
  localparam int REG_W      = 16;   // R0..R3
  localparam int TIME_W     = 32;   // engine view of the timebase
  localparam int PC_W       = 8;    // 256-word program
  localparam int PROG_WORDS = 256;
  localparam int DMEM_BYTES = 64;
  localparam int FIFO_DEPTH = 16;
  localparam int NUM_PINS   = 8;    // uio[7:0]
  localparam int PIN_SEL_W  = 3;
  localparam int MIN_LEAD   = 4;    // scheduled-action minimum lead, cycles

  // ---- instruction fields: opcode[31:27] rd[26:25] ra[24:23] opt[22:16] imm[15:0]
  localparam int F_OP_HI  = 31, F_OP_LO  = 27;
  localparam int F_RD_HI  = 26, F_RD_LO  = 25;
  localparam int F_RA_HI  = 24, F_RA_LO  = 23;
  localparam int F_OPT_HI = 22, F_OPT_LO = 16;

  // ---- opcodes ------------------------------------------------------------
  localparam logic [4:0] OP_HALT    = 5'd0,  OP_LDI    = 5'd1,  OP_MOV     = 5'd2,
                         OP_ALU     = 5'd3,  OP_LD8    = 5'd4,  OP_ST8     = 5'd5,
                         OP_GPIO    = 5'd6,  OP_SAMPLE = 5'd7,  OP_SHIFT   = 5'd8,
                         OP_BRANCH  = 5'd9,  OP_LOOP   = 5'd10, OP_PULL    = 5'd11,
                         OP_PUSH    = 5'd12, OP_WAIT   = 5'd13, OP_WAITPIN = 5'd14,
                         OP_TIME    = 5'd15, OP_ANCHOR = 5'd16, OP_SCHED   = 5'd17,
                         OP_EVENT   = 5'd18, OP_BARRIER= 5'd19, OP_MARK    = 5'd20;
  // 21..31 reserved: ILLEGAL

  // ---- ALU operations (opt[2:0]) -----------------------------------------
  localparam logic [2:0] ALU_ADD = 3'd0, ALU_SUB = 3'd1, ALU_AND = 3'd2, ALU_OR  = 3'd3,
                         ALU_XOR = 3'd4, ALU_SHL = 3'd5, ALU_SHR = 3'd6, ALU_CMP = 3'd7;

  // ---- BRANCH conditions (opt[2:0]) ---------------------------------------
  localparam logic [2:0] BR_ALWAYS = 3'd0, BR_Z = 3'd1, BR_NZ = 3'd2, BR_LT = 3'd3,
                         BR_GE = 3'd4, BR_PIN1 = 3'd5, BR_PIN0 = 3'd6, BR_EVENT = 3'd7;

  // ---- WAITPIN conditions (opt[1:0]) --------------------------------------
  localparam logic [1:0] WP_LOW = 2'd0, WP_HIGH = 2'd1, WP_RISE = 2'd2, WP_FALL = 2'd3;

  // ---- ANCHOR modes, SCHED kinds, EVENT operations (opt[1:0]) -------------
  localparam logic [1:0] ANC_NOW = 2'd0, ANC_ADD_IMM = 2'd1, ANC_FROM_PAIR = 2'd2;
  localparam logic [1:0] ACT_DRIVE = 2'd0, ACT_RELEASE = 2'd1, ACT_SAMPLE = 2'd2;
  localparam logic [1:0] EVT_POST = 2'd0, EVT_OBSERVE = 2'd1, EVT_TAKE = 2'd2;

  // ---- engine states --------------------------------------------------------
  localparam logic [1:0] ST_STOPPED = 2'd0, ST_FETCH = 2'd1, ST_EXEC = 2'd2, ST_FAULT = 2'd3;

  // ---- fault codes (pins-and-reset.md) -------------------------------------
  localparam logic [3:0] FAULT_NONE             = 4'd0,
                         FAULT_ILLEGAL          = 4'd1,
                         FAULT_PC_RANGE         = 4'd2,
                         FAULT_DATA_RANGE       = 4'd3,
                         FAULT_PIN_OWNERSHIP    = 4'd4,
                         FAULT_ACTION_LATE      = 4'd5,
                         FAULT_ACTION_ORDER     = 4'd6,
                         FAULT_ACTION_COLLISION = 4'd7,
                         FAULT_SAMPLE_BUSY      = 4'd8,
                         FAULT_WAIT_TIMEOUT     = 4'd9,
                         FAULT_EMERGENCY_STOP   = 4'd10,
                         FAULT_EXECUTION_GUARD  = 4'd11,
                         FAULT_INTERNAL_QUEUE   = 4'd12;

endpackage
