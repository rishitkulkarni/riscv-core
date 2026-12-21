module core_pipe (
    input wire clk,
    input wire rst
);

    localparam NOP = 32'h00000013;

    reg [31:0] ifid_pc, ifid_instr;

    reg [31:0] idex_pc, idex_rs1_data, idex_rs2_data, idex_imm;
    reg [4:0]  idex_rs1, idex_rs2, idex_rd;
    reg [2:0]  idex_funct3;
    reg [6:0]  idex_opcode;
    reg        idex_reg_write, idex_alu_src, idex_mem_read, idex_mem_write;
    reg        idex_branch, idex_jump;
    reg [3:0]  idex_alu_op;
    reg [1:0]  idex_mem_to_reg;

    reg [31:0] exmem_result, exmem_store_data;
    reg [4:0]  exmem_rd;
    reg [2:0]  exmem_funct3;
    reg        exmem_reg_write, exmem_mem_read, exmem_mem_write, exmem_is_load;

    reg [31:0] memwb_result, memwb_rdata;
    reg [4:0]  memwb_rd;
    reg        memwb_reg_write, memwb_is_load;

    wire [31:0] pc_if, instr_if;
    wire        stall, flush;
    wire [31:0] target_ex;
    wire [31:0] next_pc = flush ? target_ex : (pc_if + 32'd4);

    pc u_pc (
        .clk    (clk),
        .rst    (rst),
        .en     (~stall | flush),
        .pc_in  (next_pc),
        .pc_out (pc_if)
    );

    imem u_imem (
        .addr  (pc_if),
        .instr (instr_if)
    );

    wire [6:0] id_opcode   = ifid_instr[6:0];
    wire [4:0] id_rd       = ifid_instr[11:7];
    wire [2:0] id_funct3   = ifid_instr[14:12];
    wire [4:0] id_rs1      = ifid_instr[19:15];
    wire [4:0] id_rs2      = ifid_instr[24:20];
    wire       id_funct7_5 = ifid_instr[30];

    wire        id_reg_write, id_alu_src, id_mem_read, id_mem_write;
    wire        id_branch, id_jump;
    wire [3:0]  id_alu_op;
    wire [1:0]  id_mem_to_reg;
    wire [31:0] id_imm, id_rs1_data, id_rs2_data;

    wire [31:0] wb_data = memwb_is_load ? memwb_rdata : memwb_result;

    decoder u_decoder (
        .opcode     (id_opcode),
        .funct3     (id_funct3),
        .funct7_5   (id_funct7_5),
        .reg_write  (id_reg_write),
        .alu_src    (id_alu_src),
        .alu_op     (id_alu_op),
        .mem_read   (id_mem_read),
        .mem_write  (id_mem_write),
        .mem_to_reg (id_mem_to_reg),
        .branch     (id_branch),
        .jump       (id_jump)
    );

    imm_gen u_imm_gen (
        .instr (ifid_instr),
        .imm   (id_imm)
    );

    regfile #(.BYPASS(1)) u_regfile (
        .clk      (clk),
        .rst      (rst),
        .rs1_addr (id_rs1),
        .rs2_addr (id_rs2),
        .rd_addr  (memwb_rd),
        .rd_data  (wb_data),
        .rd_en    (memwb_reg_write),
        .rs1_data (id_rs1_data),
        .rs2_data (id_rs2_data)
    );

    wire [1:0] fwd_a, fwd_b;

    forward_unit u_fwd (
        .idex_rs1        (idex_rs1),
        .idex_rs2        (idex_rs2),
        .exmem_rd        (exmem_rd),
        .exmem_reg_write (exmem_reg_write),
        .memwb_rd        (memwb_rd),
        .memwb_reg_write (memwb_reg_write),
        .fwd_a           (fwd_a),
        .fwd_b           (fwd_b)
    );

    reg [31:0] ex_rs1_fwd, ex_rs2_fwd;
    always @(*) begin
        case (fwd_a)
            2'b01:   ex_rs1_fwd = exmem_result;
            2'b10:   ex_rs1_fwd = wb_data;
            default: ex_rs1_fwd = idex_rs1_data;
        endcase
        case (fwd_b)
            2'b01:   ex_rs2_fwd = exmem_result;
            2'b10:   ex_rs2_fwd = wb_data;
            default: ex_rs2_fwd = idex_rs2_data;
        endcase
    end

    wire is_jalr  = (idex_opcode == 7'b1100111);
    wire is_auipc = (idex_opcode == 7'b0010111);

    wire [31:0] ex_alu_a = is_auipc ? idex_pc : ex_rs1_fwd;
    wire [31:0] ex_alu_b = idex_alu_src ? idex_imm : ex_rs2_fwd;
    wire [31:0] alu_result;
    wire        zero;

    alu u_alu (
        .a      (ex_alu_a),
        .b      (ex_alu_b),
        .alu_op (idex_alu_op),
        .result (alu_result),
        .zero   (zero)
    );

    reg take_branch;
    always @(*) begin
        case (idex_funct3)
            3'b000:          take_branch = zero;
            3'b001:          take_branch = ~zero;
            3'b100, 3'b110:  take_branch = alu_result[0];
            3'b101, 3'b111:  take_branch = ~alu_result[0];
            default:         take_branch = 1'b0;
        endcase
    end

    wire        pc_sel      = (idex_branch & take_branch) | idex_jump;
    wire [31:0] branch_tgt  = idex_pc + idex_imm;
    wire [31:0] jalr_tgt    = (ex_rs1_fwd + idex_imm) & 32'hFFFFFFFE;
    assign      target_ex   = is_jalr ? jalr_tgt : branch_tgt;

    wire [31:0] ex_result = (idex_mem_to_reg == 2'b10) ? (idex_pc + 32'd4) :
                            (idex_mem_to_reg == 2'b11) ? idex_imm :
                                                         alu_result;

    hazard_unit u_hazard (
        .idex_mem_read (idex_mem_read),
        .idex_rd       (idex_rd),
        .ifid_rs1      (id_rs1),
        .ifid_rs2      (id_rs2),
        .pc_sel        (pc_sel),
        .stall         (stall),
        .flush         (flush)
    );

    wire [31:0] mem_rdata;

    dmem u_dmem (
        .clk        (clk),
        .addr       (exmem_result),
        .write_data (exmem_store_data),
        .mem_read   (exmem_mem_read),
        .mem_write  (exmem_mem_write),
        .funct3     (exmem_funct3),
        .read_data  (mem_rdata)
    );

    always @(posedge clk or posedge rst) begin
        if (rst || flush) begin
            ifid_pc    <= 32'd0;
            ifid_instr <= NOP;
        end else if (!stall) begin
            ifid_pc    <= pc_if;
            ifid_instr <= instr_if;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || flush || stall) begin
            idex_pc         <= 32'd0;
            idex_rs1_data   <= 32'd0;
            idex_rs2_data   <= 32'd0;
            idex_imm        <= 32'd0;
            idex_rs1        <= 5'd0;
            idex_rs2        <= 5'd0;
            idex_rd         <= 5'd0;
            idex_funct3     <= 3'd0;
            idex_opcode     <= 7'd0;
            idex_reg_write  <= 1'b0;
            idex_alu_src    <= 1'b0;
            idex_alu_op     <= 4'd0;
            idex_mem_read   <= 1'b0;
            idex_mem_write  <= 1'b0;
            idex_mem_to_reg <= 2'd0;
            idex_branch     <= 1'b0;
            idex_jump       <= 1'b0;
        end else begin
            idex_pc         <= ifid_pc;
            idex_rs1_data   <= id_rs1_data;
            idex_rs2_data   <= id_rs2_data;
            idex_imm        <= id_imm;
            idex_rs1        <= id_rs1;
            idex_rs2        <= id_rs2;
            idex_rd         <= id_rd;
            idex_funct3     <= id_funct3;
            idex_opcode     <= id_opcode;
            idex_reg_write  <= id_reg_write;
            idex_alu_src    <= id_alu_src;
            idex_alu_op     <= id_alu_op;
            idex_mem_read   <= id_mem_read;
            idex_mem_write  <= id_mem_write;
            idex_mem_to_reg <= id_mem_to_reg;
            idex_branch     <= id_branch;
            idex_jump       <= id_jump;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            exmem_result     <= 32'd0;
            exmem_store_data <= 32'd0;
            exmem_rd         <= 5'd0;
            exmem_funct3     <= 3'd0;
            exmem_reg_write  <= 1'b0;
            exmem_mem_read   <= 1'b0;
            exmem_mem_write  <= 1'b0;
            exmem_is_load    <= 1'b0;
        end else begin
            exmem_result     <= ex_result;
            exmem_store_data <= ex_rs2_fwd;
            exmem_rd         <= idex_rd;
            exmem_funct3     <= idex_funct3;
            exmem_reg_write  <= idex_reg_write;
            exmem_mem_read   <= idex_mem_read;
            exmem_mem_write  <= idex_mem_write;
            exmem_is_load    <= (idex_mem_to_reg == 2'b01);
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memwb_result    <= 32'd0;
            memwb_rdata     <= 32'd0;
            memwb_rd        <= 5'd0;
            memwb_reg_write <= 1'b0;
            memwb_is_load   <= 1'b0;
        end else begin
            memwb_result    <= exmem_result;
            memwb_rdata     <= mem_rdata;
            memwb_rd        <= exmem_rd;
            memwb_reg_write <= exmem_reg_write;
            memwb_is_load   <= exmem_is_load;
        end
    end

endmodule
