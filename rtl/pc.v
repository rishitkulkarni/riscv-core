module pc (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,
    input  wire [31:0] pc_in,
    output reg  [31:0] pc_out
);
    always @(posedge clk or posedge rst) begin
        if (rst)
            pc_out <= 32'h00000000;
        else if (en)
            pc_out <= pc_in;
    end
endmodule
