//think of this as a big lookup table for the control signals. The inputs are the opcode and funct fields of the instruction, and the outputs are the control signals that determine how the datapath operates for that instruction.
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

endmodule

