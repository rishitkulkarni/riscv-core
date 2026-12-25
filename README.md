# riscv-core

An RV32I processor written in Verilog from scratch, in two implementations: a single-cycle core and a 5-stage pipelined core. The pipelined core is verified with a cocotb testbench that compares its behaviour against the single-cycle core, which serves as the golden reference model.

## Highlights

- 5-stage pipeline with data forwarding, load-use stalling and control-hazard flushing
- cocotb testbench with directed programs and constrained-random instruction streams
- All 5 tests pass, including 50 random programs covering ALU operations, loads, stores, branches and jumps
- Self-checking Verilog testbenches for the individual modules of the single-cycle core

## Architecture

The single-cycle core was built and tested first, module by module. The pipelined core was then added alongside it, so that both designs can execute the same program and be compared.

| Module | File | Function |
|---|---|---|
| Single-cycle top | `rtl/core_single.v` | Reference implementation |
| Pipelined top | `rtl/core_pipe.v` | 5-stage pipeline (IF, ID, EX, MEM, WB) |
| Forwarding unit | `rtl/forward_unit.v` | Bypasses EX/MEM and MEM/WB results to the execute stage |
| Hazard unit | `rtl/hazard_unit.v` | Handles load-use stalls and pipeline flushes |
| Instruction memory | `rtl/imem.v` | Program storage, initialised from `prog.hex` |
| Register file | `rtl/regfile.v` | 32 registers, two read ports, `x0` fixed at zero |
| ALU | `rtl/alu.v` | Arithmetic, logic, comparison and shift operations |
| Immediate generator | `rtl/imm_gen.v` | I, S, B, U and J immediate formats |
| Decoder | `rtl/decoder.v` | Control signals from `opcode`, `funct3` and `funct7` |
| Data memory | `rtl/dmem.v` | Byte, half-word and word accesses |
| Program counter | `rtl/pc.v` | Program counter with asynchronous reset |

## Verification

The testbench runs each program on the design and checks register writes and stores against the reference model.

| Test | Description |
|---|---|
| `test_directed_t3` | Short directed program |
| `test_directed_haz` | Directed program targeting pipeline hazards |
| `test_directed_all_instr` | Directed program exercising the instruction set |
| `test_random_alu` | 50 seeded random programs (ALU, memory, branch and jump instructions) |
| `test_zz_coverage` | Fails if any forwarding path, stall or flush was never exercised |

Hazard coverage from a passing run:

| Event | Count |
|---|---|
| EX/MEM forwarding (operand A / B) | 401 / 121 |
| MEM/WB forwarding (operand A / B) | 199 / 250 |
| Load-use stalls | 212 |
| Flushes | 436 |

Since the reference core was written by the same author and shares modules with the pipeline, this method is effective at finding pipeline errors but may not detect errors common to both designs.

## Repository layout

```
rtl/    design sources
tb/     cocotb testbench and Verilog unit testbenches
sw/     assembly programs, hex images and build script
sims/   simulation outputs
```

## Getting started

### Requirements

- Icarus Verilog 12
- Python 3.12
- cocotb 2.0.1 (version 2.1.0 failed to load with the Icarus build used on Windows)
- RISC-V GNU toolchain (`riscv64-unknown-elf-*`), only for assembling new programs

### Running the cocotb tests (Windows PowerShell)

From the repository root:

```powershell
py -3.12 -m venv .venv
.venv\Scripts\python -m pip install "cocotb==2.0.1"
cd tb
..\.venv\Scripts\python run.py
```

### Running a unit testbench

```
iverilog -o sims/sim rtl/alu.v tb/alu_tb.v
vvp sims/sim
```

### Assembling a program

```
cd sw
./asm.sh test3
```

## Instruction set support

RV32I, excluding `fence`, `ecall`, `ebreak` and CSR instructions.

## Limitations

- No CSRs, exceptions or traps
- No handling of misaligned accesses
- No M or C extensions
- Not yet validated against the official `riscv-tests` suite

## Roadmap

1. Validate the testbench through deliberate bug injection
2. Run the `rv32ui` tests from `riscv-tests`
