module dmem_tb;
    reg         clk;
    reg  [31:0] addr;
    reg  [31:0] write_data;
    reg         mem_read;
    reg         mem_write;
    reg  [2:0]  funct3;
    wire [31:0] read_data;
    integer     errors;

    dmem dut (
        .clk        (clk),
        .addr       (addr),
        .write_data (write_data),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .funct3     (funct3),
        .read_data  (read_data)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task store(input [31:0] a, input [31:0] d, input [2:0] f3);
        begin
            addr       = a;
            write_data = d;
            funct3     = f3;
            mem_read   = 0;
            mem_write  = 1;
            @(posedge clk);
            #1;
            mem_write  = 0;
        end
    endtask

    task load(input [31:0] a, input [2:0] f3, input [31:0] exp, input [8*12-1:0] name);
        begin
            addr      = a;
            funct3    = f3;
            mem_write = 0;
            mem_read  = 1;
            #1;
            if (read_data === exp)
                $display("PASS: %0s", name);
            else begin
                $display("FAIL: %0s got=%h expected=%h", name, read_data, exp);
                errors = errors + 1;
            end
            mem_read = 0;
        end
    endtask

    initial begin
        errors     = 0;
        addr       = 0;
        write_data = 0;
        mem_read   = 0;
        mem_write  = 0;
        funct3     = 0;

        store(32'h0, 32'hDEADBEEF, 3'b010);
        load (32'h0, 3'b010, 32'hDEADBEEF, "sw/lw");

        store(32'h1, 32'h000000AA, 3'b000);
        load (32'h0, 3'b010, 32'hDEADAAEF, "sb keeps rest");

        store(32'h4, 32'h00000080, 3'b010);
        load (32'h4, 3'b000, 32'hFFFFFF80, "lb");
        load (32'h4, 3'b100, 32'h00000080, "lbu");

        store(32'h8, 32'h00008000, 3'b010);
        load (32'h8, 3'b001, 32'hFFFF8000, "lh");
        load (32'h8, 3'b101, 32'h00008000, "lhu");

        store(32'hE, 32'h0000ABCD, 3'b001);
        load (32'hC, 3'b010, 32'hABCD0000, "sh upper");

        load (32'h40, 3'b010, 32'h00000000, "unwritten");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
