# riscv-core

A single-cycle RV32I processor written in Verilog, with a self-checking testbench for every module. Built from scratch as a learning and design-verification project. A 5-stage pipelined version is planned next, with this core as the golden reference.

## Status

- Single-cycle RV32I core: working
- Every module has its own self-checking testbench (PASS/FAIL, with a final summary)
- Assembly test programs run on the full core and pass
- 5-stage pipeline and verification environment: planned

## Structure

```
rtl/   design files
tb/    testbenches
sw/    assembly test programs and build script
sims/  compiled simulation output (not tracked)
```

| Module | File | What it does |
|---|---|---|
| imem | `rtl/imem.v` | Instruction memory, loaded from `prog.hex` |
| regfile | `rtl/regfile.v` | 32 registers, two read ports, x0 hardwired to 0 |
| alu | `rtl/alu.v` | add, sub, and, or, xor, slt, sltu, sll, srl, sra, plus a zero flag |
| imm_gen | `rtl/imm_gen.v` | Immediate decode for I, S, B, U and J formats |
| decoder | `rtl/decoder.v` | Control signals from opcode, funct3 and funct7 |
| dmem | `rtl/dmem.v` | Data memory with byte, half and word loads and stores |
| pc | `rtl/pc.v` | Program counter with asynchronous reset |
| core | `rtl/core.v` | Top level: PC mux, branch and jump logic, writeback mux |

## Supported instructions

All of RV32I except `fence`, `ecall`, `ebreak` and CSR instructions.

Not implemented: CSRs, exceptions and traps, misaligned access handling, and the M and C extensions.

## Running it

Requires Icarus Verilog for simulation and the RISC-V GNU toolchain (`riscv64-unknown-elf-*`) for assembling.

Assemble a program into `rtl/prog.hex`:

```
cd sw
./asm.sh test3
cp test3.hex ../rtl/prog.hex
```

Compile and simulate the full core:

```
cd rtl
iverilog -o ../sims/sim pc.v imem.v decoder.v imm_gen.v regfile.v alu.v dmem.v core.v ../tb/core_tb.v
vvp ../sims/sim
```

`core_tb.v` checks final register values, so the expected values in it must match the program loaded in `prog.hex`.

Each module can also be tested alone, for example:

```
iverilog -o sims/sim rtl/alu.v tb/alu_tb.v
vvp sims/sim
```

## Test programs

| Program | Covers |
|---|---|
| `sw/test1.s` | addi, xor |
| `sw/test2.s` | lui, auipc, signed and unsigned branches, a backward loop, jalr |
| `sw/test3.s` | sb, sh, sw, lb, lbu, lh, lhu, lw, including sign and zero extension |

