import random

OP_R, OP_I, OP_LUI = 0x33, 0x13, 0x37


def enc_r(f7, rs2, rs1, f3, rd, op=OP_R):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_i(imm, rs1, f3, rd, op=OP_I):
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_s(imm, rs2, rs1, f3, op=0x23):
    return (((imm >> 5) & 0x7F) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | op


def enc_b(imm, rs2, rs1, f3, op=0x63):
    return (((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) \
        | (f3 << 12) | (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | op


def enc_u(imm20, rd, op=OP_LUI):
    return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | op


def enc_j(imm, rd, op=0x6F):
    return (((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) | (((imm >> 11) & 1) << 20) \
        | (((imm >> 12) & 0xFF) << 12) | (rd << 7) | op


R_OPS = [(0, 0), (0x20, 0), (0, 1), (0, 2), (0, 3), (0, 4), (0, 5), (0x20, 5), (0, 6), (0, 7)]
I_OPS = [0, 2, 3, 4, 6, 7]


BASE, JR = 5, 6


def rand_alu(rng, regs):
    rd, rs1, rs2 = (rng.choice(regs) for _ in range(3))
    kind = rng.random()
    if kind < 0.5:
        f7, f3 = rng.choice(R_OPS)
        return enc_r(f7, rs2, rs1, f3, rd)
    if kind < 0.8:
        return enc_i(rng.randint(-2048, 2047), rs1, rng.choice(I_OPS), rd)
    if kind < 0.9:
        f7, f3 = rng.choice([(0, 1), (0, 5), (0x20, 5)])
        return enc_i((f7 << 5) | rng.randint(0, 31), rs1, f3, rd)
    if kind < 0.95:
        return enc_u(rng.randint(0, 0xFFFFF), rd, op=0x17)   # auipc
    return enc_u(rng.randint(0, 0xFFFFF), rd)


def rand_store(rng, regs):
    f3, size = rng.choice([(0, 1), (1, 2), (2, 4)])
    return enc_s(rng.randrange(0, 32, size), rng.choice(regs), BASE, f3)


def gen_program(rng, n=30, pool=(1, 2, 3, 4)):
    regs = pool + (0,)
    prog = [enc_i(rng.randint(-2048, 2047), 0, 0, r) for r in pool]
    # 64 bytes initialise karo, warna load se X aayega
    prog += [enc_s(a, rng.choice(pool), 0, 2) for a in range(0, 64, 4)]
    prog.append(enc_i(0, 0, 0, BASE))

    for _ in range(n):
        kind = rng.random()
        if kind < 0.40:
            prog.append(rand_alu(rng, regs))
        elif kind < 0.70:
            if rng.random() < 0.3:   # address forwarding
                prog.append(enc_i(rng.choice([0, 16, 32]), 0, 0, BASE))
            if rng.random() < 0.4:
                prog.append(rand_store(rng, regs))
                continue
            f3, size = rng.choice([(0, 1), (1, 2), (2, 4), (4, 1), (5, 2)])
            rd = rng.choice(pool)
            prog.append(enc_i(rng.randrange(0, 32, size), BASE, f3, rd, op=0x03))
            if rng.random() < 0.6:   # load-use hazard
                if rng.random() < 0.3:
                    prog.append(rand_store(rng, (rd,)))
                else:
                    f7, f3 = rng.choice(R_OPS)
                    rs = [rd, rng.choice(regs)]
                    rng.shuffle(rs)
                    prog.append(enc_r(f7, rs[1], rs[0], f3, rng.choice(regs)))
        else:
            # sirf forward jumps, so infinite loop impossible
            body = [rand_store(rng, regs) if rng.random() < 0.3 else rand_alu(rng, regs)
                    for _ in range(rng.randint(1, 3))]
            skip = 4 * (len(body) + 1)
            j = rng.random()
            if j < 0.7:
                rs1 = rng.choice(regs)
                rs2 = rs1 if rng.random() < 0.3 else rng.choice(regs)
                prog.append(enc_b(skip, rs2, rs1, rng.choice([0, 1, 4, 5, 6, 7])))
            elif j < 0.85:
                prog.append(enc_j(skip, rng.choice(regs)))
            else:
                target = 4 * (len(prog) + 2 + len(body))
                prog.append(enc_i(target, 0, 0, JR))
                prog.append(enc_i(0, JR, 0, rng.choice(regs), op=0x67))
            prog += body
    return prog
