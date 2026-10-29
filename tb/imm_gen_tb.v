module imm_gen_tb;
    reg  [31:0] instr;
    wire [31:0] imm;
    integer     errors;

    imm_gen dut (
        .instr (instr),
        .imm   (imm)
    );

    // set instr, wait, check imm against expected
    task run(input [31:0] i, input [31:0] exp, input [8*12-1:0] name);
        begin
            instr = i;
            #1;
            if (imm === exp)
                $display("PASS: %0s instr=%h imm=%h", name, i, imm);
            else begin
                $display("FAIL: %0s instr=%h got=%h expected=%h", name, i, imm, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        instr  = 0;

        // I-type
        run(32'h00500093, 32'h00000005, "addi +5");
        run(32'hFFF00093, 32'hFFFFFFFF, "addi -1");

        // S-type
        run(32'h0020A623, 32'h0000000C, "sw +12");
        run(32'hFE20AE23, 32'hFFFFFFFC, "sw -4");

        // U-type
        run(32'h123450B7, 32'h12345000, "lui");
        run(32'h12345097, 32'h12345000, "auipc");

        // B-type
        run(32'h00000463, 32'h00000008, "beq +8");
        run(32'hFE000CE3, 32'hFFFFFFF8, "beq -8");

        // J-type
        run(32'h0080006F, 32'h00000008, "jal +8");
        run(32'hFF9FF06F, 32'hFFFFFFF8, "jal -8");

        // R-type has no immediate, expect 0
        run(32'h0020C1B3, 32'h00000000, "xor (R)");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
