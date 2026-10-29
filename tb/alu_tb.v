module alu_tb;
    reg [31:0] a;
    reg [31:0] b;
    reg [3:0]  alu_op;
    wire  [31:0] result;
    wire        zero;
    integer     errors;

    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b0001;
    localparam ALU_AND  = 4'b0010;
    localparam ALU_OR   = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SLT  = 4'b0101;
    localparam ALU_SLTU = 4'b0110;
    localparam ALU_SLL  = 4'b0111;
    localparam ALU_SRL  = 4'b1000;
    localparam ALU_SRA  = 4'b1001;
alu dut(
    .a(a),
    .b(b),
    .alu_op(alu_op),
    .result(result),
    .zero(zero)
);

initial begin
    a = 5;
    b = 3;
    alu_op = ALU_ADD;
    errors = 0;
    #1;

    if(result === 32'd8)
        $display("PASS: ADD 5 + 3 = %d", result);
    else begin
        $display("FAIL: ADD 5 + 3 = %d, expected 8", result);
        errors = errors + 1;
    end

    a = 10;
    b = 6;
    alu_op = ALU_SUB;
    #1;
    if(result === 32'd4)
        $display("PASS: SUB 10 - 6 = %d", result);
    else begin
        $display("FAIL: SUB 10 - 6 = %d, expected 4", result);
        errors = errors + 1;
    end

    if (errors == 0) $display("ALL TESTS PASSED");
    else $display("%0d TESTS FAILED", errors);
    $finish;




 end

endmodule   
