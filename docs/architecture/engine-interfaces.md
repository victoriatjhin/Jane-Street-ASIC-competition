# Engine and unit interfaces

**Status: proposal for sign-off by the integration and functional-unit owners.** This document fixes the module boundaries inside one engine so the decoder/state machine, the functional units and the reference-model scoreboard can be built in parallel. The port lists themselves live in `src/engine/*.sv`, where every module currently contains only its ports, a description of when each signal is valid, and safe tie-offs. Behaviour still comes from [isa](isa.md), [timing](timing.md), [pins and reset](pins-and-reset.md) and [memory](memory.md).

## Design principles

Each boundary below follows from what the competition judges, in their order: flexibility first, then demonstrated protocols, unique capabilities, and how the design is built and verified.

1. **Protocols are programs; units are generic.** No unit knows about UART, SPI or I2C. The ALU, shifters, wait unit and timing unit are the same building blocks for every protocol, so a protocol nobody planned for needs only a new program.
2. **Exact-cycle timing is a hardware guarantee.** The shared timebase and the scheduled-action queue let a program say "change these pins at tick T" and know it happens on that edge or the engine faults. This is our answer to "what would you do differently from PIO/PRU".
3. **Nothing changes until an instruction fully commits.** Units report ready/fault first and update state only on the commit strobe, so a fault never leaves half an instruction behind. That keeps the RTL, the reference model and the formal properties simple to compare.
4. **Small units with one job each.** Every unit can be unit-tested and formally checked on its own before the engine exists.
5. **Add hardware only for a measured gap.** For example, the [requirements sheet](../protocols/requirements-sheet.md) shows I2C START/STOP detection meets 400 kHz with a three-instruction poll loop, so no multi-pin wait unit is added.

## Modules and owners

| Module | File | Owner | Kind |
|---|---|---|---|
| `pemu_pkg` | `pemu_pkg.sv` | Integration | Shared constants named exactly as in the ISA and fault tables |
| `pemu_engine` | `pemu_engine.sv` | Integration | Decoder, FETCH/EXEC state machine, R0–R3, flags, PC, data memory, pin intent registers, collision check, fault capture |
| `pemu_alu` | `pemu_alu.sv` | Functional units | Combinational |
| `pemu_io_shift` | `pemu_io_shift.sv` | Functional units | ISR/OSR registers |
| `pemu_wait_unit` | `pemu_wait_unit.sv` | Functional units | WAIT counter, WAITPIN edge/level detect, WAIT_LIMIT timeout |
| `pemu_sched_unit` | `pemu_sched_unit.sv` | Functional units | Anchor, two-entry action queue, admission and firing comparators, scheduled-sample latch |
| `pemu_fifo` | `pemu_fifo.sv` | Functional units | TX and RX byte queues (two instances per engine) |
| `pemu_pin_ctrl` | `pemu_pin_ctrl.sv` | Functional units | Synchronizers, ownership, open-drain conversion, registered pads (shared by both engines) |
| `pemu_timebase` | `pemu_timebase.sv` | Host/physical | Shared free-running counter |

Still to define: the two-engine core (timebase, pin control, event flags, both engines), the management block (`host_spi`, command handling, program-memory wrapper) and capture.

## Conventions

1. **One clock.** Every register uses `clk` in the main domain. Host SPI is oversampled, not a second domain.
2. **Reset.** `rst_n` is active low and synchronous (`if (!rst_n)` inside `always_ff @(posedge clk)`). Every register has a defined reset value. Reset state follows pins-and-reset.md: engines stopped, pins released.
3. **Pre-edge view.** "Pre-edge" means register outputs before edge k, i.e. the values at T(k). Units decide using only pre-edge state and the current control inputs.
4. **Check, then commit.** A unit that can block or fault reports `*_ready` / `*_fault` combinationally. The engine asserts the unit's `*_commit` strobe only on the edge the whole instruction commits, so a fault anywhere in the instruction leaves every unit unchanged ("fault before side effects").
5. **Strobes are single-edge.** Commit, load, push, pop and shift inputs are high for exactly the edges on which the state must change.
6. **Naming.** Modules `pemu_<unit>`, instances `u_<unit>`, signals lower snake case. Constants keep the spec's names (`OP_WAITPIN`, `FAULT_ACTION_LATE`, `ACT_DRIVE`). Port widths are literal for version 0.1.
7. **Tool subset.** Code must pass Icarus Verilog (`-g2012`, used in CI), Verilator lint and Yosys. Yosys's native reader rejects `import` inside a module, so refer to constants as `pemu_pkg::NAME`.

## Timing between the engine and its units

| Path | Contract |
|---|---|
| Instruction memory | Synchronous read: address on the FETCH edge, `imem_rdata` valid for the EXEC edge |
| ALU | Combinational; result and flags written on the commit edge |
| Shifters | `tx_bit` is the bit a `tx_shift` emits on this edge; the engine writes it into its value intent register on the same edge |
| Wait unit | `done` / `timeout` are combinational for the current EXEC edge. WAIT n is done on the (n+1)th EXEC edge |
| Timing unit | Admission checked combinationally while SCHED is in EXEC; the queue updates on `sched_commit`. The head fires on the edge where `time_lo == due` |
| Pins | Engine intent registers update on edge k; `pemu_pin_ctrl` registers the pads on edge k+1. The output latency is therefore one cycle after the commit tick, a constant the model-RTL harness and timing contract record |
| Inputs | Two synchronizer flops in `pemu_pin_ctrl`; `pins_sync` is the pre-edge value every unit sees |

## Debug outputs for the scoreboard

`pemu_engine` exposes `dbg_commit`, `dbg_pc`, `dbg_ir`, `dbg_regs`, `dbg_z`, `dbg_lt`, `dbg_isr`, `dbg_osr`, `dbg_anchor` and `dbg_queue_count`. The cocotb scoreboard compares them against the [reference model](../verification/reference-model.md) every edge. The top level leaves them unconnected, so synthesis removes them.

## Decisions needed before RTL

| # | Question | Proposal |
|---|---|---|
| I1 | Synchronous or asynchronous reset? | Synchronous active-low, as above |
| I2 | Where do the pin intent registers live? | In each engine (`out_val`, `out_oe`), because immediate writes, scheduled actions and the collision check all meet there |
| I3 | Is the extra pad register in `pemu_pin_ctrl` accepted (one cycle output latency)? | Yes: registered pads, constant latency |
| I4 | `prog_len` width | 9 bits so a full 256-word image is representable |
| I5 | Reference-model questions Q1–Q12 | Answer them first; Q3 (DRIVE sets enable), Q4 (full-queue admission) and Q5–Q6 (fault codes) change `pemu_sched_unit` |
| I6 | Proposed ISA additions | Keep v0.1 unless a measurement shows a gap. Measured so far: WAITMASK is not needed for I2C at 400 kHz. If the fractional anchor is adopted it adds one increment input to `pemu_sched_unit`; a 48-bit timebase only changes `pemu_timebase`'s `TIME_W` |
