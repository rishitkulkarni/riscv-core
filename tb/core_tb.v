module core_tb;
    reg     clk;
    reg     rst;
    integer errors;

    core dut (
        .clk (clk),
        .rst (rst)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check(input [4:0] r, input [31:0] exp);
        begin
            if (dut.u_regfile.regs[r] === exp)
                $display("PASS: x%0d = %h", r, dut.u_regfile.regs[r]);
            else begin
                $display("FAIL: x%0d got=%h expected=%h", r, dut.u_regfile.regs[r], exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        rst    = 1;
        @(posedge clk);
        @(posedge clk);
        #1;
        rst = 0;

        repeat (14) @(posedge clk);
        #1;

        // check(5'd1,  32'h12345678);
        // check(5'd2,  32'd8);
        // check(5'd3,  32'hFFFFFFFF);
        // check(5'd4,  32'd1);
        // check(5'd5,  32'd0);
        // check(5'd6,  32'd7);
        // check(5'd7,  32'd3);
        // check(5'd8,  32'd3);
        // check(5'd10, 32'h44);
        // check(5'd11, 32'h40);
        // check(5'd12, 32'd0);
        // check(5'd13, 32'd5);

        check(5'd1, 32'hFFFFFFFF);
        check(5'd2, 32'h00000080);
        check(5'd3, 32'hFFFF80FF);
        check(5'd4, 32'hFFFFFF80);
        check(5'd5, 32'h00000080);
        check(5'd7, 32'hFFFF8000);
        check(5'd8, 32'h00008000);
        check(5'd9, 32'h00008000);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
