module hazard_unit (
    input  wire       idex_mem_read,
    input  wire [4:0] idex_rd,
    input  wire [4:0] ifid_rs1,
    input  wire [4:0] ifid_rs2,
    input  wire       pc_sel,
    output wire       stall,
    output wire       flush
);

    assign flush = pc_sel;
    assign stall = idex_mem_read && (idex_rd != 5'd0) &&
                   (idex_rd == ifid_rs1 || idex_rd == ifid_rs2) && !pc_sel;

endmodule
