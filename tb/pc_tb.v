module pc_tb;
    reg         clk;
    reg         rst;
    reg  [31:0] pc_in;
    wire [31:0] pc_out;
    integer     errors;

    pc dut (
        .clk    (clk),
        .rst    (rst),
        .pc_in  (pc_in),
        .pc_out (pc_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check(input [31:0] exp, input [8*12-1:0] name);
        begin
            if (pc_out === exp)
                $display("PASS: %0s pc=%h", name, pc_out);
            else begin
                $display("FAIL: %0s got=%h expected=%h", name, pc_out, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        rst    = 1;
        pc_in  = 32'h0;

        @(posedge clk);
        @(posedge clk);
        #1;
        check(32'h0, "reset");

        rst   = 0;
        pc_in = 32'h4;
        @(posedge clk);
        #1;
        check(32'h4, "load 4");

        pc_in = 32'h8;
        @(posedge clk);
        #1;
        check(32'h8, "load 8");

        pc_in = 32'hC;
        @(posedge clk);
        #1;
        check(32'hC, "load 12");

        rst = 1;
        #1;
        check(32'h0, "async reset");

        rst   = 0;
        pc_in = 32'h10;
        @(posedge clk);
        #1;
        check(32'h10, "after reset");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
