# Pipelined RISC Microprocessor (FPGA, SystemVerilog)

A 3-stage pipelined microprocessor with a 16-bit instruction word, 8-bit
data path, and a 16-entry register file, written in SystemVerilog and
synthesizable on the Terasic DE10-Lite (Intel MAX 10 10M50DAF484C7G).
The pipeline implements **data forwarding** (EX&rarr;EX) and **branch flush**
to handle hazards in hardware, and a comparative testbench races the
pipelined datapath against a single-cycle FSM reference to prove
architectural equivalence on a Fibonacci-style program.

## What this project demonstrates

- **CPU microarchitecture**: 3-stage pipeline (IF / EX / WB) with packed
  `typedef struct` pipeline registers, combinational next-state computation
  and sequential commit.
- **Hazard handling in hardware**:
  - `ForwardingUnit` detects RAW hazards on `RA`/`RB` against `EX_WB.RD` and
    drives `ForwardA` / `ForwardB` mux selects to bypass the stale
    register-file read.
  - Branch / jump instructions (`JMP`, `CMPJ`) assert `branch_taken`, which
    forces the next `IF_EX` register to `NOP` &mdash; flushing the
    mis-fetched instruction without stalling the back-half of the pipe.
- **Custom ISA & ROM**: 15 opcodes covering load-immediate, arithmetic,
  bitwise, comparison/jump, and halt. The instruction ROM is purely
  combinational, addressed by an 8-bit PC.
- **Verification rigor**: a self-checking testbench
  (`Lab5_Pipelined_TB.sv`) runs the program to `HLT`, dumps the register
  file, and asserts each register against a golden value (e.g.
  `R0 = 0x37 = 55` and `R1 = 0x59 = 89` &mdash; the prev/current pair of a
  Fibonacci computation). A second testbench (`Lab5_Compare_TB`) runs a
  single-cycle FSM build of the same ISA in lockstep with the pipelined
  build and checks that the committed register state matches at every
  step.

## Instruction set (16-bit words)

```
| 15 12 | 11  8 | 7   4 | 3   0 |
|-------|-------|-------|-------|
| OPCODE| RA    | RB    | RD    |
```

| Op   | Mnemonic | Effect                              |
|------|----------|-------------------------------------|
| 0x1  | LDI      | Load 4-bit immediate into Rd        |
| 0x2  | ADD      | Rd = Ra + Rb                        |
| 0x3  | SUB      | Rd = Ra - Rb                        |
| 0x4  | ADI      | Rd = Ra + imm                       |
| 0x5  | MUL      | Rd = Ra * Rb                        |
| 0x6  | DIV      | Rd = Ra / Rb                        |
| 0x7  | DEC      | Rd = Rb - 1                         |
| 0x8  | INC      | Rd = Rb + 1                         |
| 0x9  | NOR      | Rd = ~(Ra \| Rb)                    |
| 0xA  | NAND     | Rd = ~(Ra & Rb)                     |
| 0xB  | XOR      | Rd = Ra ^ Rb                        |
| 0xC  | COMP     | Rd = ~Rb                            |
| 0xD  | CMPJ     | If Ra == Rb, PC <- Rd               |
| 0xE  | JMP      | PC <- {Ra, Rb}                      |
| 0xF  | HLT      | Halt                                |

## Pipeline diagram

```
   IF stage                  EX stage                WB stage
+-----------+    IF_EX    +-----------+   EX_WB   +-----------+
| PC + ROM  |---reg------>| ALU + fwd |---reg---->| RegFile WB|
| + RegRead |             | + branch  |           |           |
+-----------+             +-----------+           +-----------+
       ^                        |   ^
       |                        |   |
       +-- branch_taken (flush) +   +-- ForwardA/B (EX_WB.alu_out)
```

## Files

```
rtl/
  Lab5_Pipelined.sv         3-stage pipelined top module
  Lab5_pv_Pipelined.sv      DE10-Lite physical-validation wrapper
  ALU_Pipelined.sv          8-bit ALU + Cout / OF flags
  RegFile_Pipelined.sv      16x8 register file w/ write-back
  ROM_Pipelined.sv          Combinational instruction ROM (21 entries)
  Program_Counter_Pipelined.sv  PC + branch target logic
  Hazards_Pipelined.sv      Forwarding unit
  Utlity Modules.sv         MUX41, MUX16_Bit, DReg, ASCII27Seg
tb/
  Lab5_Pipelined_TB.sv      Self-checking TB + per-cycle CSV log
                            (also contains Lab5_Compare_TB: FSM vs pipeline)
quartus/
  Lab5_pv_Pipelined.qpf     Quartus project (target 10M50DAF484C7G)
  Lab5_pv_Pipelined.qsf     Pin assignments & file list
```

## Simulating

```tcl
vlog rtl/*.sv tb/Lab5_Pipelined_TB.sv
vsim -c -do "run -all; quit" work.Lab5_Pipelined_TB
```

The console prints each write-back and finishes with a table of `PASS` /
`FAIL` golden checks against the expected register contents. A per-cycle
`lab5_Pipelined_log.csv` is dropped in the simulation directory.

To run the head-to-head race against the FSM reference, simulate
`Lab5_Compare_TB` instead &mdash; both implementations halt on `HLT` and the
testbench prints a per-register match table.

## Building for DE10-Lite

Open `quartus/Lab5_pv_Pipelined.qpf` in Quartus Prime, set
`Lab5_pv_Pipelined` as the top-level entity, compile, and program the
generated `.sof` to the DE10-Lite.
