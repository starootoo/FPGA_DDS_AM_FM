`timescale 1ns / 1ps
// disp_f_control：BCD 已时钟化（17 拍），检查前需等转换完成
module disp_f_control_tb;
    reg clk = 0; always #5 clk = ~clk;

    reg        rst = 0, key_up = 0, sub = 0;
    reg  [2:0] ctrl = 0;
    reg  [1:0] scale = 0, cursor = 0;
    reg  [10:0] k_disp = 11'd200;
    reg  [16:0] f_theo = 17'd9766, f_meas = 17'd9700;
    reg  [3:0]  m_act = 4'd5, m_set = 4'd5;
    reg  [10:0] kc_act = 11'd200, kc_set = 11'd210;
    reg  [2:0]  pct_act = 3'd2, pct_set = 3'd3;

    wire [3:0] n0,n1,n2,n3,n4,n5,n6,n7;
    wire [7:0] pt, bl;
    wire md;

    disp_f_control dut(
        .clk(clk), .rst(rst), .key_up(key_up), .ctrl(ctrl), .cursor(cursor),
        .k_disp(k_disp), .f_theo(f_theo), .f_meas(f_meas), .scale(scale),
        .m_act(m_act), .m_set(m_set),
        .sub(sub), .kc_act(kc_act), .kc_set(kc_set),
        .pct_act(pct_act), .pct_set(pct_set),
        .num0(n0),.num1(n1),.num2(n2),.num3(n3),
        .num4(n4),.num5(n5),.num6(n6),.num7(n7),
        .point(pt), .blank(bl), .md(md));

    task show(input [255:0] label);
        begin
            repeat (25) @(posedge clk); #3;   // 等 BCD 转换 + 输出寄存完成
            $display("%0s: %h%h%h%h %h%h%h%h point=%h blank=%h", label,
                n7,n6,n5,n4,n3,n2,n1,n0, pt, bl);
        end
    endtask

    task pulse_up; begin @(posedge clk); #1; key_up=1; @(posedge clk); #1; key_up=0; end endtask

    initial begin
        $display("--- disp_f_control test start ---");
        show("screen1 K=200 theo");

        pulse_up;
        show("screen2 meas       ");

        ctrl = 1; cursor = 0;
        show("ctrl=1 preview     ");

        scale = 1; show("scale 10Hz         ");
        scale = 2; show("scale 100Hz        ");
        scale = 3; show("scale 1kHz         ");
        scale = 0;

        f_theo = 17'd99951;
        show("99951 @Hz (ovf)    ");
        scale = 1; show("99951 @x10         ");
        scale = 0; show("99951 @Hz (ovf)    ");

        // AM：ctrl=3，实际 1.0、待改 1.4，中间 4 位消隐
        ctrl = 3; m_act = 4'd5; m_set = 4'd7;
        show("AM 1.4 / act 1.0   ");
        m_set = 4'd8;
        show("AM 1.6 / act 1.0   ");

        // FM：sub=0 中心频率（左待改 0210、右实际 0200）
        ctrl = 4; sub = 0;
        show("FM sub0 K 210/200  ");
        // FM：sub=1 频偏百分比（左 30、右 20）
        sub = 1;
        show("FM sub1 pct 30/20  ");

        $display("DISP TEST DONE");
        $finish;
    end
endmodule
