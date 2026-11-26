`timescale 1ns / 1ps
// f_calc：K 11 位，乘法 + 输出寄存（结果延后 1 拍）
module f_calc_tb;
    reg clk = 0; always #5 clk = ~clk;

    reg  [10:0] k = 11'd0;
    wire [16:0] f;

    f_calc dut(.clk(clk), .k(k), .f(f));

    task chk(input [10:0] kk, input [16:0] exp);
        begin
            k = kk;
            repeat (2) @(posedge clk); #3;
            $display("K=%4d  f=%6d  expect %6d", kk, f, exp);
            if (f !== exp) $display("  !! MISMATCH");
        end
    endtask

    initial begin
        $display("--- f_calc test start ---");
        chk(11'd1,    17'd49);
        chk(11'd5,    17'd244);
        chk(11'd10,   17'd488);
        chk(11'd20,   17'd977);
        chk(11'd40,   17'd1953);
        chk(11'd80,   17'd3906);
        chk(11'd100,  17'd4883);
        chk(11'd200,  17'd9766);
        chk(11'd255,  17'd12451);
        chk(11'd1024, 17'd50000);
        chk(11'd2047, 17'd99951);
        $display("F_CALC TEST DONE");
        $finish;
    end
endmodule
