module decoder_tb;
    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg        funct7_5;

    wire       reg_write;
    wire       alu_src;
    wire [3:0] alu_op;
    wire       mem_read;
    wire       mem_write;
    wire [1:0] mem_to_reg;
    wire       branch;
    wire       jump;
    integer    errors;

    localparam OPCODE_R_TYPE = 7'b0110011;
    localparam OPCODE_I_TYPE = 7'b0010011;
    localparam OPCODE_LOAD   = 7'b0000011;
    localparam OPCODE_STORE  = 7'b0100011;
    localparam OPCODE_BRANCH = 7'b1100011;
    localparam OPCODE_LUI    = 7'b0110111;
    localparam OPCODE_AUIPC  = 7'b0010111;
    localparam OPCODE_JAL    = 7'b1101111;
    localparam OPCODE_JALR   = 7'b1100111;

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

    decoder dut (
        .opcode(opcode),
        .funct3(funct3),
        .funct7_5(funct7_5),
        .reg_write(reg_write),
        .alu_src(alu_src),
        .alu_op(alu_op),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .jump(jump)
    );

        task run(input [6:0] op, input [2:0] f3, input f7,
             input [11:0] exp, input [8*12-1:0] name);
        reg [11:0] actual;
        begin
            opcode   = op;
            funct3   = f3;
            funct7_5 = f7;
            #1;
            actual = {reg_write, alu_src, alu_op, mem_read, mem_write, mem_to_reg, branch, jump};
            if (actual === exp)
                $display("PASS: %0s", name);
            else begin
                $display("FAIL: %0s got=%b expected=%b", name, actual, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors   = 0;
        opcode   = 0;
        funct3   = 0;
        funct7_5 = 0;

        run(OPCODE_R_TYPE, 3'b000, 1'b0, 12'b1_0_0000_0_0_00_0_0, "add");
        run(OPCODE_R_TYPE, 3'b000, 1'b1, 12'b1_0_0001_0_0_00_0_0, "sub");
        run(OPCODE_I_TYPE, 3'b000, 1'b0, 12'b1_1_0000_0_0_00_0_0, "addi");
        run(OPCODE_R_TYPE, 3'b100, 1'b0, 12'b1_0_0100_0_0_00_0_0, "xor");
        run(OPCODE_R_TYPE, 3'b101, 1'b1, 12'b1_0_1001_0_0_00_0_0, "sra");
        run(OPCODE_I_TYPE, 3'b000, 1'b1, 12'b1_1_0000_0_0_00_0_0, "addi f7=1");
        run(OPCODE_LOAD,   3'b010, 1'b0, 12'b1_1_0000_1_0_01_0_0, "lw");
        run(OPCODE_STORE,  3'b010, 1'b0, 12'b0_1_0000_0_1_00_0_0, "sw");
        run(OPCODE_BRANCH, 3'b000, 1'b0, 12'b0_0_0001_0_0_00_1_0, "beq");
        run(OPCODE_BRANCH, 3'b100, 1'b0, 12'b0_0_0101_0_0_00_1_0, "blt");
        run(OPCODE_BRANCH, 3'b110, 1'b0, 12'b0_0_0110_0_0_00_1_0, "bltu");
        run(OPCODE_LUI,    3'b000, 1'b0, 12'b1_0_0000_0_0_11_0_0, "lui");
        run(OPCODE_AUIPC,  3'b000, 1'b0, 12'b1_1_0000_0_0_00_0_0, "auipc");
        run(OPCODE_JAL,    3'b000, 1'b0, 12'b1_0_0000_0_0_10_0_1, "jal");
        run(OPCODE_JALR,   3'b000, 1'b0, 12'b1_1_0000_0_0_10_0_1, "jalr");
        run(7'b1111111,    3'b000, 1'b0, 12'b0_0_0000_0_0_00_0_0, "unknown");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
