`timescale 1ns/1ps

module tb_compare;
    reg clk = 0, rst = 1;
    always #5 clk = ~clk;

    core_single gold (.clk(clk), .rst(rst));
    core_pipe   dut  (.clk(clk), .rst(rst));

    integer i, errors;
    initial begin
        errors = 0;
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (300) @(posedge clk);

        for (i = 1; i < 32; i = i + 1)
            if (gold.u_regfile.regs[i] !== dut.u_regfile.regs[i]) begin
                $display("REG MISMATCH x%0d: gold=%h pipe=%h", i,
                         gold.u_regfile.regs[i], dut.u_regfile.regs[i]);
                errors = errors + 1;
            end
        for (i = 0; i < 64; i = i + 1)
            if (gold.u_dmem.memory[i] !== dut.u_dmem.memory[i]) begin
                $display("MEM MISMATCH [%0d]: gold=%h pipe=%h", i,
                         gold.u_dmem.memory[i], dut.u_dmem.memory[i]);
                errors = errors + 1;
            end

        if (errors == 0) $display("PASS: pipe matches single-cycle");
        else             $display("FAIL: %0d mismatches", errors);
        $finish;
    end
endmodule
