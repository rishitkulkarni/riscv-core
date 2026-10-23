module regfile_tb;
    reg         clk;
    reg  [4:0]  rs1_addr;
    reg  [4:0]  rs2_addr;
    reg  [4:0]  rd_addr;
    reg  [31:0] rd_data;
    reg         rd_en;
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;
    integer     errors;

    regfile dut (
        .clk      (clk),
        .rs1_addr (rs1_addr),
        .rs2_addr (rs2_addr),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data),
        .rd_en    (rd_en),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        errors = 0;
        rd_en = 0;
        rd_data = 0;
        rd_addr = 5;
        rd_data = 32'hDEADBEEF; //random value
        rd_en = 1;
        @(posedge clk);
        #1;
        rd_en = 0;
        rs1_addr = 5;
        #1;
        if (rs1_data === 32'hDEADBEEF)
            $display("PASS: x5 read back %h", rs1_data);
        else begin
            $display("FAIL: x5 got=%h expected=%h", rs1_data, 32'hDEADBEEF);
            errors = errors + 1;
        end
        if (errors == 0) $display("ALL TESTS PASSED");
        else $display("%0d TESTS FAILED", errors);
        $finish;

    end


endmodule
