#!/bin/bash
riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 -o $1.o $1.s
riscv64-unknown-elf-objcopy -O binary -j .text $1.o $1.bin
od -An -v -tx4 -w4 $1.bin | tr -d ' ' > $1.hex
