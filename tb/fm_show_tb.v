`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// fm_show_tb：按 PPT 附录 7（图 7.7 FM 调制仿真图）的观感做的整机展示
//
//   时间尺度压缩：DDS_DIV=2（每个样点 20ns），使 80us 窗口内能看到
//   约 5~6 个基带（三角）周期，和 PPT 里"载波密、基带慢、波形疏密交替"一致。
//
//   操作序列：复位 -> 中键 4 次进入 ctrl=4(FM) -> 上键切到 sub=1 ->
//             右键 2 次（频偏 20% -> 40%）-> 下键确认 -> 观察 ~80us
//
//   建议在波形窗口把 sine / base_w / dac_data 设为 Analog 显示：
//     sine     载波（等幅正弦）
//     base_w   基带三角
//     dac_data FM 输出（周期疏密交替）
//     k_use    瞬时频率控制字（数字量，可看其锯齿状变化）
//////////////////////////////////////////////////////////////////////////////////
module fm_show_tb;

    reg clk = 0; always #5 clk = ~clk;

    reg [7:0] sw = 8'd200;        // 中心频率 K_c = 200（≈9.77kHz）
    reg ku=0, kd=0, kl=0, kr=0, kc=0;

    wire [7:0] dac_data;
    wire dac_ile, dac_csn, dac_wr1n, dac_wr2n, dac_xfern;
    wire [7:0] seg_l, seg_r;
    wire [3:0] en_l, en_r;
    wire [7:0] led;

    top #(.DDS_DIV(9'd2), .GATE_DIV(27'd200), .SCAN_DIV(16'd2), .KEY_CNT(18'd2)) dut(
        .clk(clk), .sw(sw), .key_up(ku), .key_down(kd),
        .key_left(kl), .key_right(kr), .key_center(kc),
        .dac_data(dac_data), .dac_ile(dac_ile), .dac_csn(dac_csn),
        .dac_wr1n(dac_wr1n), .dac_wr2n(dac_wr2n), .dac_xfern(dac_xfern),
        .seg_l(seg_l), .en_l(en_l), .seg_r(seg_r), .en_r(en_r), .led(led));

    task pk_mid;   begin kc=1; repeat(4) @(posedge clk); kc=0; repeat(4) @(posedge clk); end endtask
    task pk_up;    begin ku=1; repeat(4) @(posedge clk); ku=0; repeat(4) @(posedge clk); end endtask
    task pk_down;  begin kd=1; repeat(4) @(posedge clk); kd=0; repeat(4) @(posedge clk); end endtask
    task pk_right; begin kr=1; repeat(4) @(posedge clk); kr=0; repeat(4) @(posedge clk); end endtask

    integer i, mn, mx, pmin, pmax, cyc;
    reg sig_d;

    initial begin
        $display("--- FM display test (like PPT fig 7.7) ---");

        pk_down;                       // 复位：K 跟随拨码开关 = 200
        pk_mid; pk_mid; pk_mid; pk_mid; // ctrl 0->1->2->3->4 (FM)
        pk_up;                         // sub=1：改频偏
        pk_right; pk_right;            // 频偏 20% -> 40%
        pk_down;                       // 确认

        $display("ctrl=%0d sub=%b K_c=%0d pct=%0d", dut.ctrl,
                 dut.sub, dut.kc_act, dut.pct_act);

        // 80us 观察窗（8000 拍）
        mn = 255; mx = 0; pmin = 99999; pmax = 0; cyc = 0; sig_d = 0;
        for (i = 0; i < 8000; i = i + 1) begin
            @(posedge clk); #3;
            if (dac_data < mn) mn = dac_data;
            if (dac_data > mx) mx = dac_data;

            if (dut.phase[11] && !sig_d) begin
                if (cyc > 0) begin
                    if (cyc < pmin) pmin = cyc;
                    if (cyc > pmax) pmax = cyc;
                end
                cyc = 0;
            end
            else cyc = cyc + 1;
            sig_d = dut.phase[11];
        end

        $display("dac range = %0d..%0d, FM period = %0d..%0d clocks",
                 mn, mx, pmin, pmax);
        $display("total time = %0t", $realtime);
        $display("FM SHOW TEST DONE");
        $finish;
    end

endmodule
