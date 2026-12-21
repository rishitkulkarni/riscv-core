module forward_unit (
    input  wire [4:0] idex_rs1,
    input  wire [4:0] idex_rs2,
    input  wire [4:0] exmem_rd,
    input  wire       exmem_reg_write,
    input  wire [4:0] memwb_rd,
    input  wire       memwb_reg_write,
    output reg  [1:0] fwd_a,
    output reg  [1:0] fwd_b
);

    always @(*) begin
        if (exmem_reg_write && exmem_rd != 5'd0 && exmem_rd == idex_rs1)
            fwd_a = 2'b01;
        else if (memwb_reg_write && memwb_rd != 5'd0 && memwb_rd == idex_rs1)
            fwd_a = 2'b10;
        else
            fwd_a = 2'b00;

        if (exmem_reg_write && exmem_rd != 5'd0 && exmem_rd == idex_rs2)
            fwd_b = 2'b01;
        else if (memwb_reg_write && memwb_rd != 5'd0 && memwb_rd == idex_rs2)
            fwd_b = 2'b10;
        else
            fwd_b = 2'b00;
    end

endmodule
