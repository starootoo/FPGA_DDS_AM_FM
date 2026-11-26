`timescale 1ns / 1ps
// BCD：时钟化"加 3 移位"，BIN_W 拍后输出；检查若干边界值
module BCD_tb;
    reg clk = 0; always #5 clk = ~clk;

    reg  [16:0] bin = 0;
    wire [19:0] bcd;
    wire        ovf;

    BCD #(.BIN_W(17), .DIGITS(5)) dut(.clk(clk), .bin(bin), .bcd(bcd), .ovf(ovf));

    task chk(input [16:0] v, input [19:0] exp_b, input exp_o);
        begin
            bin = v;
            repeat (22) @(posedge clk); #3;   // 17 拍转换 + 余量
            $display("bin=%6d  bcd=%h  ovf=%b  expect %h / %b", v, bcd, ovf, exp_b, exp_o);
            if (bcd !== exp_b || ovf !== exp_o) $display("  !! MISMATCH");
        end
    endtask

    initial begin
        $display("--- BCD (clocked) test start ---");
        chk(17'd0,     20'h00000, 1'b0);
        chk(17'd9,     20'h00009, 1'b0);
        chk(17'd10,    20'h00010, 1'b0);
        chk(17'd99,    20'h00099, 1'b0);
        chk(17'd100,   20'h00100, 1'b0);
        chk(17'd255,   20'h00255, 1'b0);
        chk(17'd488,   20'h00488, 1'b0);
        chk(17'd9766,  20'h09766, 1'b0);
        chk(17'd9999,  20'h09999, 1'b0);
        chk(17'd10000, 20'h10000, 1'b0);
        chk(17'd12451, 20'h12451, 1'b0);
        chk(17'd99951, 20'h99951, 1'b0);
        chk(17'd99999, 20'h99999, 1'b0);
        $display("BCD TEST DONE");
        $finish;
    end
endmodule
