import os
import random
import sys

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, Timer

HERE = os.path.dirname(os.path.abspath(__file__))
SW_DIR = os.environ.get("HEX_DIR", os.path.join(HERE, "..", "sw"))
sys.path.insert(0, SW_DIR)
sys.path.insert(0, HERE)

import iss
import rand_gen

NOP = 0x00000013
IMEM_WORDS = 1024
DMEM_WORDS = 256
CMP_DMEM_WORDS = 64
EXTRA_CYCLES = 8
MAX_DRAIN = 60
NUM_RAND = int(os.environ.get("NUM_RAND", "50"))

COV = {
    "fwd_a_exmem": 0, "fwd_a_memwb": 0,
    "fwd_b_exmem": 0, "fwd_b_memwb": 0,
    "stall": 0, "flush": 0,
}


def val(sig):
    return int(sig.value)


def load_hex(name):
    path = os.path.join(SW_DIR, name)
    assert os.path.exists(path), f"missing {path}, set HEX_DIR or copy the hex there"
    return [int(l, 16) for l in open(path) if l.strip()]


def reset_state(dut, words):
    padded = list(words) + [NOP] * (IMEM_WORDS - len(words))
    for core in (dut.u_gold, dut.u_pipe):
        for i, w in enumerate(padded):
            core.u_imem.mem[i].value = w
        for i in range(DMEM_WORDS):
            core.u_dmem.memory[i].value = 0
        for i in range(32):
            core.u_regfile.regs[i].value = 0


def sample_coverage(pipe):
    fa, fb = val(pipe.fwd_a), val(pipe.fwd_b)
    if fa == 1: COV["fwd_a_exmem"] += 1
    if fa == 2: COV["fwd_a_memwb"] += 1
    if fb == 1: COV["fwd_b_exmem"] += 1
    if fb == 2: COV["fwd_b_memwb"] += 1
    if val(pipe.stall): COV["stall"] += 1
    if val(pipe.flush): COV["flush"] += 1


def stop_task(task):
    try:
        task.cancel()
    except AttributeError:
        task.kill()


async def run_program(dut, words, name, use_iss=True):
    gold, pipe = dut.u_gold, dut.u_pipe
    g_commits, p_commits, g_stores, p_stores = [], [], [], []

    def sample():
        if val(gold.reg_write) and val(gold.rd) != 0:
            g_commits.append((val(gold.rd), val(gold.wb_data)))
        if val(gold.mem_write):
            g_stores.append((val(gold.alu_result), val(gold.rs2_data), val(gold.funct3)))
        if val(pipe.memwb_reg_write) and val(pipe.memwb_rd) != 0:
            p_commits.append((val(pipe.memwb_rd), val(pipe.wb_data)))
        if val(pipe.exmem_mem_write):
            p_stores.append((val(pipe.exmem_result), val(pipe.exmem_store_data), val(pipe.exmem_funct3)))
        sample_coverage(pipe)

    dut.clk.value = 0
    dut.rst.value = 1
    reset_state(dut, words)
    await Timer(1, "ns")
    dut.rst.value = 0
    await Timer(1, "ns")

    sample()
    clk_task = cocotb.start_soon(Clock(dut.clk, 10, "ns").start())

    end_pc = 4 * len(words)
    max_cycles = 12 * len(words) + 200
    gold_done_at = None
    settled = 0

    for cyc in range(max_cycles):
        await FallingEdge(dut.clk)
        sample()
        if gold_done_at is None and val(gold.pc_cur) >= end_pc:
            gold_done_at = cyc
        if gold_done_at is not None:
            caught_up = len(p_commits) == len(g_commits) and len(p_stores) == len(g_stores)
            settled = settled + 1 if caught_up else 0
            if settled >= EXTRA_CYCLES or cyc - gold_done_at >= MAX_DRAIN:
                break
    else:
        stop_task(clk_task)
        assert False, f"{name}: program did not finish in {max_cycles} cycles"

    stop_task(clk_task)

    first_diff(name, "reg commit", g_commits, p_commits)
    first_diff(name, "store", g_stores, p_stores)

    for i in range(1, 32):
        g, p = val(gold.u_regfile.regs[i]), val(pipe.u_regfile.regs[i])
        assert g == p, f"{name}: x{i} gold={g:08x} pipe={p:08x}"
    for i in range(CMP_DMEM_WORDS):
        g, p = val(gold.u_dmem.memory[i]), val(pipe.u_dmem.memory[i])
        assert g == p, f"{name}: dmem[{i}] gold={g:08x} pipe={p:08x}"

    if use_iss:
        regs, mem = iss.run(words)
        for i in range(1, 32):
            g = val(gold.u_regfile.regs[i])
            assert g == regs[i], f"{name}: x{i} gold={g:08x} iss={regs[i]:08x}"
        for i in range(CMP_DMEM_WORDS):
            g = val(gold.u_dmem.memory[i])
            e = int.from_bytes(mem[4 * i:4 * i + 4], "little")
            assert g == e, f"{name}: dmem[{i}] gold={g:08x} iss={e:08x}"

    dut._log.info(f"{name}: {len(g_commits)} reg commits, {len(g_stores)} stores, {cyc} cycles OK")


def first_diff(name, what, gold_list, pipe_list):
    for i, (g, p) in enumerate(zip(gold_list, pipe_list)):
        assert g == p, f"{name}: {what} #{i} differs, gold={g} pipe={p}"
    assert len(gold_list) == len(pipe_list), \
        f"{name}: {what} count differs, gold={len(gold_list)} pipe={len(pipe_list)}"


@cocotb.test()
async def test_directed_t3(dut):
    await run_program(dut, load_hex("t3.hex"), "t3")


@cocotb.test()
async def test_directed_haz(dut):
    await run_program(dut, load_hex("haz.hex"), "haz")


@cocotb.test()
async def test_directed_all_instr(dut):
    await run_program(dut, load_hex("all_instr.hex"), "all_instr")


@cocotb.test()
async def test_random_alu(dut):
    for seed in range(NUM_RAND):
        rng = random.Random(seed)
        words = rand_gen.gen_program(rng, n=rng.randint(20, 60))
        await run_program(dut, words, f"rand_alu_seed{seed}")


@cocotb.test()
async def test_zz_coverage(dut):
    dut._log.info(f"coverage: {COV}")
    for k, v in COV.items():
        assert v > 0, f"coverage hole: {k} never hit"
