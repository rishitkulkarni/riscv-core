module imem_tb;
    reg  [31:0] addr;
    wire [31:0] instr;
    reg [31:0] expected [0:3];
    integer i;
    integer errors;
    imem #(.MEM_SIZE(1024), .INIT_FILE("prog.hex"))
dut (
    .addr(addr),
    .instr(instr)
);

initial
begin
    expected[0] = 32'h00500093;
    expected[1] = 32'h00300114;
    expected[2] = 32'h0020C1B3;
    expected[3] = 32'h00000013;
    errors = 0;

    for (i =0;i<4;i=i+1)
    begin
        addr = i*4;
        #10;
        if (instr === expected[i])
            $display("PASS: addr=%h, instr=%h", addr, instr);
        else begin
            $display("FAIL: addr=%h, instr=%h, expected=%h", addr, instr, expected[i]);
            errors = errors + 1;
        end
    end
    if (errors == 0) $display("ALL TESTS PASSED");
    else  $display("%0d TESTS FAILED", errors);
    $finish;
end

endmodule
