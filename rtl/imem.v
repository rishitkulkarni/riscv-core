module imem #(parameter MEM_SIZE = 1024 ,INIT_FILE = "prog.hex")
(
input wire [31:0] addr,
output [31:0] instr
);
reg [31:0] mem [0:MEM_SIZE-1];
wire [$clog2(MEM_SIZE)-1:0] index;
integer i;
initial
begin
    for (i = 0; i < MEM_SIZE; i = i + 1)
        mem[i] = 32'h00000013; //fill with NOP this is addi x0, x0, 0
    $readmemh(INIT_FILE, mem); //reads init file and copies it to mem
end
    assign index = addr[$clog2(MEM_SIZE)+1:2];
    assign instr = mem[index];
endmodule
