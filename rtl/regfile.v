module regfile #(parameter BYPASS = 0) (
    input  wire        clk,
    input  wire        rst,
    input  wire [4:0]  rs1_addr,
    input  wire [4:0]  rs2_addr,
    input  wire [4:0]  rd_addr,
    input  wire [31:0] rd_data,
    input  wire        rd_en,
    output wire [31:0] rs1_data,
    output wire [31:0] rs2_data
);

    reg [31:0] regs [0:31];
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'h0;
    end

    wire wr = rd_en && (rd_addr != 5'd0);

    assign rs1_data = (rs1_addr == 5'd0)       ? 32'h0   :
                      (BYPASS && wr && rd_addr == rs1_addr) ? rd_data :
                                                  regs[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0)       ? 32'h0   :
                      (BYPASS && wr && rd_addr == rs2_addr) ? rd_data :
                                                  regs[rs2_addr];

    always @(posedge clk) begin
        if (wr)
            regs[rd_addr] <= rd_data;
    end

endmodule
