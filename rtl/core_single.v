module core_single (
    input wire clk,
    input wire rst
);

    wire [31:0] pc_cur;
    wire [31:0] pc_plus4;
    wire [31:0] instr;

    wire [6:0] opcode   = instr[6:0];
    wire [4:0] rd       = instr[11:7];
    wire [2:0] funct3   = instr[14:12];
    wire [4:0] rs1      = instr[19:15];
    wire [4:0] rs2      = instr[24:20];
    wire       funct7_5 = instr[30];

    wire        reg_write;
    wire        alu_src;
    wire [3:0]  alu_op;
    wire        mem_read;
    wire        mem_write;
    wire [1:0]  mem_to_reg;
    wire        branch;
    wire        jump;

    wire [31:0] imm;
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;
    wire [31:0] alu_b;
    wire [31:0] alu_result;
    wire        zero;

    wire [31:0] mem_rdata;
    reg  [31:0] wb_data;

        wire is_jalr  = (opcode == 7'b1100111);
    wire is_auipc = (opcode == 7'b0010111);
    reg  take_branch;

    wire [31:0] alu_a         = is_auipc ? pc_cur : rs1_data;
    wire [31:0] branch_target = pc_cur + imm;
    wire [31:0] jalr_target   = (rs1_data + imm) & 32'hFFFFFFFE;
    wire [31:0] target        = is_jalr ? jalr_target : branch_target;
    wire        pc_sel        = (branch & take_branch) | jump;
    wire [31:0] next_pc       = pc_sel ? target : pc_plus4;

    always @(*) begin
        case (funct3)
            3'b000:          take_branch = zero;
            3'b001:          take_branch = ~zero;
            3'b100, 3'b110:  take_branch = alu_result[0];
            3'b101, 3'b111:  take_branch = ~alu_result[0];
            default:         take_branch = 1'b0;
        endcase
    end

    assign pc_plus4 = pc_cur + 32'd4;
    assign alu_b    = alu_src ? imm : rs2_data;

    always @(*) begin
        case (mem_to_reg)
            2'b00:   wb_data = alu_result;
            2'b01:   wb_data = mem_rdata;
            2'b10:   wb_data = pc_plus4;
            default: wb_data = imm;
        endcase
    end

    pc u_pc (
        .clk    (clk),
        .rst    (rst),
        .en     (1'b1),
        .pc_in  (next_pc),
        .pc_out (pc_cur)
    );

    imem u_imem (
        .addr  (pc_cur),
        .instr (instr)
    );

    decoder u_decoder (
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7_5   (funct7_5),
        .reg_write  (reg_write),
        .alu_src    (alu_src),
        .alu_op     (alu_op),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .mem_to_reg (mem_to_reg),
        .branch     (branch),
        .jump       (jump)
    );

    imm_gen u_imm_gen (
        .instr (instr),
        .imm   (imm)
    );

    regfile u_regfile (
        .rst      (rst),
        .clk      (clk),
        .rs1_addr (rs1),
        .rs2_addr (rs2),
        .rd_addr  (rd),
        .rd_data  (wb_data),
        .rd_en    (reg_write),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    alu u_alu (
        .a      (alu_a),
        .b      (alu_b),
        .alu_op (alu_op),
        .result (alu_result),
        .zero   (zero)
    );
    dmem u_dmem (
        .clk        (clk),
        .addr       (alu_result),
        .write_data (rs2_data),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .funct3     (funct3),
        .read_data  (mem_rdata)
    );

endmodule
