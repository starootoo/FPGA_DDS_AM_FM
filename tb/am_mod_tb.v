`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// am_mod_tb：用 wave_rom 模型产生载波（正弦）与基带（三角），检查调制结果
//   载波相位步进 200（周期约 20 拍），基带步进 12（周期约 341 拍 ≈ 17 个载波周期）
//   对 m_step = 0 / 5 / 6 / 8 各统计：
//     - 输出最小/最大值（是否越界）
//     - 载波过零（carrier=128）时输出是否恒为 128
//     - 反相次数（carrier>128 时输出 <128 的采样个数）→ m>1 应出现
//////////////////////////////////////////////////////////////////////////////////
module am_mod_tb;

    reg clk = 0; always #5 clk = ~clk;
    reg rst = 1;

    reg  [11:0] cph = 0;
    reg  [11:0] bph = 0;
    wire [7:0]  car, bas, dac;

    reg  [3:0]  m_step = 4'd0;

    wave_rom u_car (.clk(clk), .a({2'd0, cph}), .spo(car));
    wave_rom u_bas (.clk(clk), .a({2'd1, bph}), .spo(bas));

    am_mod dut(.clk(clk), .rst(rst), .carrier(car), .base(bas),
               .m_step(m_step), .dac(dac));

    integer i, mn, mx, inv, mid_bad;
    integer wmax, wcnt, env_min, env_max, amp;

    reg  [1:0]  car_d = 0;
    reg  [7:0]  car_p1 = 0, car_p2 = 0, car_p3 = 0;   // 与 am_mod 的 3 拍延迟对齐

    always @(posedge clk) begin
        cph <= cph + 12'd200;
        bph <= bph + 12'd12;
        car_p1 <= car; car_p2 <= car_p1; car_p3 <= car_p2;
    end

    task measure(input [3:0] ms, input [255:0] name);
        begin
            m_step = ms;
            repeat (10) @(posedge clk);      // 等流水线稳定
            mn = 255; mx = 0; inv = 0; mid_bad = 0;
            wmax = 0; wcnt = 0; env_min = 255; env_max = 0;
            for (i = 0; i < 400; i = i + 1) begin
                @(posedge clk); #3;
                if (dac < mn) mn = dac;
                if (dac > mx) mx = dac;

                // 每 20 拍（约一个载波周期）取一次"包络幅度" = 窗口内 |dac-128| 最大值
                amp = (dac > 8'd128) ? (dac - 8'd128) : (8'd128 - dac);
                if (amp > wmax) wmax = amp;
                wcnt = wcnt + 1;
                if (wcnt == 20) begin
                    if (wmax < env_min) env_min = wmax;
                    if (wmax > env_max) env_max = wmax;
                    wmax = 0; wcnt = 0;
                end

                if ((car_p3 == 8'd128) && (dac != 8'd128)) mid_bad = mid_bad + 1;
                if ((car_p3 > 8'd128) && (dac < 8'd128)) inv = inv + 1;
            end
            $display("%0s m_step=%0d min=%3d max=%3d env_amp=%0d~%0d inv=%0d zero_bad=%0d",
                     name, ms, mn, mx, env_min, env_max, inv, mid_bad);
        end
    endtask

    initial begin
        $display("--- am_mod test start ---");
        rst = 1; repeat (5) @(posedge clk); #3; rst = 0;

        measure(4'd0, "m=0.0");
        measure(4'd2, "m=0.4");
        measure(4'd5, "m=1.0");
        measure(4'd8, "m=1.6");

        $display("AM_MOD TEST DONE");
        $finish;
    end

endmodule
