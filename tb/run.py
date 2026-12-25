import sys
from pathlib import Path

import cocotb

try:
    from cocotb_tools.runner import get_runner
except ImportError:
    from cocotb.runner import get_runner

RTL_FILES = [
    "alu", "decoder", "dmem", "imem", "imm_gen", "pc", "regfile",
    "forward_unit", "hazard_unit", "core_single", "core_pipe",
]


def main():
    here = Path(__file__).resolve().parent
    rtl = here.parent / "rtl"
    srcs = [here / "tb_top.v"] + [rtl / f"{f}.v" for f in RTL_FILES]

    runner = get_runner("icarus")
    key = "sources" if int(cocotb.__version__.split(".")[0]) >= 2 else "verilog_sources"
    runner.build(
        **{key: srcs},
        hdl_toplevel="tb_top",
        build_dir=here / "sim_build",
        always=True,
    )
    runner.test(
        hdl_toplevel="tb_top",
        test_module="test_core",
        test_dir=here,
        build_dir=here / "sim_build",
    )


if __name__ == "__main__":
    sys.exit(main())
