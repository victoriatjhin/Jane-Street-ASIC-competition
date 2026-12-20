// PORT CONTRACT - engine ALU. Implementation owner: functional units (Tim).
// Purely combinational. The engine writes y to R[rd] and z/lt to the flags
// only on the edge the ALU instruction commits.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module pemu_alu (
    input  wire [2:0]  op,      // pemu_pkg::ALU_ADD .. ALU_CMP
    input  wire [15:0] a,       // R[rd]
    input  wire [15:0] b,       // R[ra] or imm (decoder selects)
    output wire [15:0] y,       // result; SHL/SHR use b[3:0]; ADD/SUB wrap mod 2^16
    output wire        z,       // CMP: a == b, others: y == 0
    output wire        lt,      // CMP: a < b unsigned, others: 0
    output wire        wr_rd    // 0 for CMP (rd unchanged), 1 otherwise
);
  assign y = '0;
  assign z = 1'b0;
  assign lt = 1'b0;
  assign wr_rd = 1'b0;
  wire _unused = &{op, a, b, 1'b0};
endmodule
