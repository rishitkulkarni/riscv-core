module decoder (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_5,

    output reg        reg_write,
    output reg        alu_src,
    output reg [3:0]  alu_op,
    output reg        mem_read,
    output reg        mem_write,
    output reg [1:0]  mem_to_reg,
    output reg        branch,
    output reg        jump
);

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

    always @(*) begin
        // everything off by default
        reg_write  = 1'b0;
        alu_src    = 1'b0;
        alu_op     = ALU_ADD;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 2'b00;   // 00 ALU, 01 load data, 10 PC+4, 11 imm
        branch     = 1'b0;
        jump       = 1'b0;

        case (opcode)
            OPCODE_R_TYPE: begin
                reg_write = 1'b1;
                case (funct3)
                    3'b000: alu_op = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001: alu_op = ALU_SLL;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;
                    default: alu_op = ALU_ADD;
                endcase
            end

            OPCODE_I_TYPE: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                case (funct3)
                    3'b000: alu_op = ALU_ADD;   // addi: never check funct7_5
                    3'b001: alu_op = ALU_SLL;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;
                    default: alu_op = ALU_ADD;
                endcase
            end

            OPCODE_LOAD: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                mem_read   = 1'b1;
                mem_to_reg = 2'b01;
                alu_op     = ALU_ADD;
            end

            OPCODE_STORE: begin
                alu_src   = 1'b1;
                mem_write = 1'b1;
                alu_op    = ALU_ADD;
            end

            OPCODE_BRANCH: begin
                branch = 1'b1;
                case (funct3)
                    3'b000, 3'b001: alu_op = ALU_SUB;    // beq, bne
                    3'b100, 3'b101: alu_op = ALU_SLT;    // blt, bge
                    3'b110, 3'b111: alu_op = ALU_SLTU;   // bltu, bgeu
                    default:        alu_op = ALU_SUB;
                endcase
            end

            OPCODE_LUI: begin
                reg_write  = 1'b1;
                mem_to_reg = 2'b11;
            end

            OPCODE_AUIPC: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = ALU_ADD;
            end

            OPCODE_JAL: begin
                reg_write  = 1'b1;
                jump       = 1'b1;
                mem_to_reg = 2'b10;
            end

            OPCODE_JALR: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                alu_op     = ALU_ADD;
                jump       = 1'b1;
                mem_to_reg = 2'b10;
            end

            default: ;   // unknown opcode: everything stays off
        endcase
    end

endmodule
