lui   x1, 0x12345
addi  x1, x1, 0x678
auipc x2, 0
addi  x3, x0, -1
addi  x4, x0, 1
blt   x3, x4, L1
addi  x5, x0, 99
L1:
bltu  x3, x4, L2
addi  x6, x0, 7
L2:
addi  x7, x0, 0
addi  x8, x0, 3
loop:
addi  x7, x7, 1
bne   x7, x8, loop
auipc x10, 0
addi  x10, x10, 16
jalr  x11, 0(x10)
addi  x12, x0, 99
addi  x13, x0, 5
