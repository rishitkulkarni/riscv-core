addi x1, x0, -1
sw   x1, 0(x0)
addi x2, x0, 0x80
sb   x2, 1(x0)
lw   x3, 0(x0)
lb   x4, 1(x0)
lbu  x5, 1(x0)
lui  x6, 0xFFFF8
sh   x6, 4(x0)
lh   x7, 4(x0)
lhu  x8, 4(x0)
lw   x9, 4(x0)
