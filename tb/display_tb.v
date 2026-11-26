`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: display_tb
// Description: 8 位动态扫描仿真
//   把 DIV 缩成 49（实际 49999），每 500ns 扫一位，4 步一循环。
//   显示内容：左 4 位 0255，右 4 位 97E6（E 用来验证横线），
//            point=8'b0000_1111（右 4 位小数点全亮），blank=0。
//   期望：
//     sel0: en=1000 左=0(7E) 右=9(F3，带小数点)
//     sel1: en=0100 左=2(6D) 右=7(F0)
//     sel2: en=0010 左=5(5B) 右=E(82，横线+小数点)
//     sel3: en=0001 左=5(5B) 右=6(9F)
//   再跑一轮确认循环；最后把 blank[7] 置 1，验证左组第 0 步消隐。
//////////////////////////////////////////////////////////////////////////////////

module display_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;              // 100MHz

    reg [3:0] num0 = 4'd6, num1 = 4'hE, num2 = 4'd7, num3 = 4'd9;
    reg [3:0] num4 = 4'd5, num5 = 4'd5, num6 = 4'd2, num7 = 4'd0;

    reg [7:0] point = 8'b0000_1111;
    reg [7:0] blank = 8'b0000_0000;

    wire [7:0] seg_l, seg_r;
    wire [3:0] en_l,  en_r;

    // DIV 改小：50000 -> 50 拍 = 500ns 一位
    display #(.DIV(16'd49)) dut (
        .clk(clk),
        .num0(num0), .num1(num1), .num2(num2), .num3(num3),
        .num4(num4), .num5(num5), .num6(num6), .num7(num7),
        .point(point), .blank(blank),
        .seg_l(seg_l), .en_l(en_l),
        .seg_r(seg_r), .en_r(en_r)
    );

    integer k;
    initial begin
        $display("--- display test start ---");
        $display("time(ns) en_l en_r seg_l seg_r   left right");

        // 每个 500ns 时隙在中间采样，共看 2 轮（8 步）
        for (k = 0; k < 8; k = k + 1) begin
            #250;
            $display("%7t   %b  %b   %h    %h     %0d    %0d",
                     $realtime, en_l, en_r, seg_l, seg_r,
                     (k % 4 == 0) ? num7 : (k % 4 == 1) ? num6 : (k % 4 == 2) ? num5 : num4,
                     (k % 4 == 0) ? num3 : (k % 4 == 1) ? num2 : (k % 4 == 2) ? num1 : num0);
            #250;
        end

        // 消隐测试：左组最左位（num7）消隐
        blank = 8'b1000_0000;
        #250;
        $display("%7t   %b  %b   %h    %h   (blank[7]=1, left should be off)",
                 $realtime, en_l, en_r, seg_l, seg_r);
        #250;

        $display("DISP TEST DONE");
        $finish;
    end

endmodule
