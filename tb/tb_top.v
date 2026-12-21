`timescale 1ns/1ps
module tb_top (
    input wire clk,
    input wire rst
);

    core_single u_gold (.clk(clk), .rst(rst));
    core_pipe   u_pipe (.clk(clk), .rst(rst));

    initial begin
        $dumpfile("tb_top.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
