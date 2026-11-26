`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: wave_if_tb
// Description: 四张波形表扫描验证
//   对 wave_sel = 0/1/2/3，各自把 phase 从 0 扫到 4095，
//   统计 min / max / 取值变化次数 / 平台段数（连续 >=300 拍同值算一个平台）。
//   期望：
//     0 正弦  : min 0  max 255  变化次数很多，平台 0 段
//     1 三角  : min 0  max 255  单调升降，平台 0 段
//     2 下阶梯: 平台 6 段，电平 255,204,153,102,51,0
//     3 上阶梯: 平台 8 段，电平 32..255（每级 512 拍）
//////////////////////////////////////////////////////////////////////////////////

module wave_if_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;              // 100MHz

    reg  [11:0] phase = 12'd0;
    reg  [1:0]  wsel  = 2'd0;
    wire [7:0]  dout;

    wave_if dut (
        .clk(clk),
        .phase(phase),
        .wave_sel(wsel),
        .dout(dout)
    );

    integer sel, i, v, minv, maxv, changes, plats, run, prev;

    initial begin
        $display("--- wave_if test start ---");

        for (sel = 0; sel < 4; sel = sel + 1) begin
            wsel  = sel[1:0];
            minv  = 255;
            maxv  = 0;
            changes = 0;
            plats = 0;
            run   = 0;
            prev  = -1;

            for (i = 0; i < 4096; i = i + 1) begin
                phase = i[11:0];
                @(posedge clk); #1;
                v = dout;

                if (v < minv) minv = v;
                if (v > maxv) maxv = v;

                if (v == prev) begin
                    run = run + 1;
                end
                else begin
                    if (run >= 300) plats = plats + 1;   // 一段足够长的平台
                    run = 0;
                    if (prev != -1) changes = changes + 1;
                end
                prev = v;
            end
            if (run >= 300) plats = plats + 1;

            $display("wave_sel=%0d : min=%0d max=%0d value_changes=%0d plateaus=%0d",
                     sel, minv, maxv, changes, plats);
        end

        $display("WAVE_IF TEST DONE");
        $finish;
    end

endmodule
