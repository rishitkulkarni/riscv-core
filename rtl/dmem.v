module dmem #(parameter MEM_SIZE = 256) (
    input  wire        clk,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,
    output reg  [31:0] read_data
);

    reg [31:0] memory [0:MEM_SIZE-1];
    integer i;

    wire [$clog2(MEM_SIZE)-1:0] index    = addr[$clog2(MEM_SIZE)+1:2];
    wire [1:0]                  byte_off = addr[1:0];
    wire [31:0]                 word     = memory[index];

    wire [7:0]  rd_byte = (byte_off == 2'd0) ? word[7:0]   :
                          (byte_off == 2'd1) ? word[15:8]  :
                          (byte_off == 2'd2) ? word[23:16] : word[31:24];
    wire [15:0] rd_half = addr[1] ? word[31:16] : word[15:0];

    reg [31:0] wr_word;

    initial begin
        for (i = 0; i < MEM_SIZE; i = i + 1)
            memory[i] = 32'h0;
    end

    always @(posedge clk) begin
        if (mem_write) begin
            wr_word = memory[index];
            case (funct3[1:0])
                2'b00: begin
                    case (byte_off)
                        2'd0: wr_word[7:0]   = write_data[7:0];
                        2'd1: wr_word[15:8]  = write_data[7:0];
                        2'd2: wr_word[23:16] = write_data[7:0];
                        2'd3: wr_word[31:24] = write_data[7:0];
                    endcase
                end
                2'b01: begin
                    if (addr[1]) wr_word[31:16] = write_data[15:0];
                    else         wr_word[15:0]  = write_data[15:0];
                end
                default: wr_word = write_data;
            endcase
            memory[index] <= wr_word;
        end
    end

    always @(*) begin
        read_data = 32'h0;
        if (mem_read) begin
            case (funct3)
                3'b000:  read_data = {{24{rd_byte[7]}}, rd_byte};
                3'b001:  read_data = {{16{rd_half[15]}}, rd_half};
                3'b010:  read_data = word;
                3'b100:  read_data = {24'b0, rd_byte};
                3'b101:  read_data = {16'b0, rd_half};
                default: read_data = word;
            endcase
        end
    end

endmodule
