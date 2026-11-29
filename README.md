# RV32I Single-Cycle Processor

A 32-bit RISC-V core in Verilog with separate instruction ROM and data RAM. The top module is [`rv32i_core`](rtl/rv32i_core.v). Instruction fetch, decode, ALU execution, memory reads and write-back selection happen in one clock cycle. On the rising edge, the PC advances and the instruction writes its destination register or RAM if enabled.

## Datapath

![Single-cycle datapath showing instruction fetch, ALU inputs, branch comparison, memory, write-back, and the next-PC path](docs/datapath.svg)

| Block | Role |
| --- | --- |
| [PC](rtl/pc.v), [instruction ROM](rtl/instruction_memory.v) | Hold the current byte address and fetch the corresponding 32-bit instruction. |
| [Instruction decoder](rtl/instruction_decoder.v), [immediate generator](rtl/immediate_generator.v) | Read register fields and assemble I-, S-, B-, U- and J-type immediates. |
| [Control unit](rtl/control_unit.v), [ALU control](rtl/alu_control.v) | Decode the instruction, select the datapath and check the encoding. |
| [Register file](rtl/register_file.v), [ALU A mux](rtl/alu_src_mux_a.v), [ALU B mux](rtl/alu_src_mux_b.v), [ALU](rtl/alu.v) | Read both operands, select the PC or register for operand A, and select a register or immediate for operand B. Reads from `x0` always return zero. |
| [Branch comparator](rtl/branch_compare.v), [next PC](rtl/next_pc.v) | Compare the source registers and choose between `PC + 4` and the ALU target. JALR clears bit 0 of its target before the alignment check. |
| [Data RAM](rtl/data_memory.v), [write-back mux](rtl/write_back_mux.v) | Store bytes in little-endian order, extend subword loads, and select the ALU result, load data, or `PC + 4` for write-back. |

For `lw x5, 8(x1)`, the ALU adds 8 to `x1`, RAM reads the word at that byte address, and the write-back mux sends it to `x5`. For a branch, the ALU adds the signed offset to the PC while the comparator checks the two source registers. The comparator decides whether the PC takes that target.

## Instruction support

| Group | Instructions |
| --- | --- |
| Register ALU | ADD, SUB, SLT, SLTU, XOR, OR, AND, SLL, SRL, SRA |
| Immediate ALU | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI |
| Upper immediate | LUI, AUIPC |
| Loads and stores | LB, LH, LW, LBU, LHU, SB, SH, SW |
| Branches and jumps | BEQ, BNE, BLT, BGE, BLTU, BGEU, JAL, JALR |
| Ordering and environment | FENCE, ECALL, EBREAK |

FENCE advances the PC because every memory operation completes in instruction order. ECALL and EBREAK stop the core and report a cause. This core has no privileged mode, CSRs, interrupts, or trap handler. Instruction encodings from extensions such as M, C, Zicsr and Zifencei are outside the design. The instruction formats follow the [RV32I specification](https://docs.riscv.org/reference/isa/unpriv/rv32.html).

## Memory and reset

- Instruction ROM is 256 words at byte addresses `0x000`–`0x3ff`. Instructions start on 4-byte boundaries. Set the `IMEM_FILE` parameter to a file with one 32-bit hex instruction per line. Empty ROM locations contain zero, which raises an illegal-instruction fault if fetched.
- Data RAM is 4 KiB at byte addresses `0x000`–`0xfff` in its own address space. Halfword and word accesses require natural alignment.
- Hold the active-high `rst` through a rising edge to set `pc` to zero and clear `halted` and `trap_cause`. Reset leaves RAM and registers `x1`–`x31` untouched, so initialize them before use.

When `halted` is high, `pc` points to the instruction that caused the stop, register and RAM writes are disabled, and `trap_cause` reports the reason.

| Cause | Reason |
| --- | --- |
| 0 | Misaligned taken branch or jump target |
| 1 | Instruction fetch outside ROM |
| 2 | Illegal instruction |
| 3 | EBREAK |
| 4 / 5 | Misaligned load / load outside RAM |
| 6 / 7 | Misaligned store / store outside RAM |
| 11 | ECALL, using the machine-environment cause value |

## Simulation

Run from the repository root with GNU Make and Icarus Verilog installed.

```sh
make test
```

The command runs the ALU, PC, and core testbenches. The [demo program](programs/demo.hex) runs through arithmetic, signed and unsigned loads, branches, and a subroutine call. It reaches EBREAK at `0xd0`; the core testbench also checks fault cases and reset. The waveform is written to `waves/rv32i_core.vcd`.
