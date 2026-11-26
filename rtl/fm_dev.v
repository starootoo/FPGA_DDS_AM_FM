`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: fm_dev
// Description: FM 瞬时频率控制字（中心频率固定，频偏随基带变化）
//
//   瞬时 K：K(t) = K_c + ΔK·b(t)/128
//           ΔK = K_c × pct / 10        （pct = 0~5，即 0%~50%，10% 一档）
//           b  = base - 128（有符号三角基带）
//   四级流水：乘档位 → 除 10 → 乘基带 → 加法与钳位（1~2047）
//////////////////////////////////////////////////////////////////////////////////

module fm_dev(
    input             clk,
    input             rst,
    input      [10:0] k_c,        // 中心频率控制字
    input      [2:0]  pct,        // 频偏百分比档 0~5
    input      [7:0]  base,       // 三角基带样点（含 128 偏置）
    output reg [10:0] k_t        // 瞬时频率控制字
);

    initial k_t = 11'd200;

    wire signed [8:0] b = $signed({1'b0, base}) - 9'sd128;

    // ---------------- 第 1 级：K_c × pct ----------------
    reg [13:0]  m1  = 14'd0;
    reg [10:0]  kc1 = 11'd0;
    reg signed [8:0] b1 = 9'sd0;

    // ---------------- 第 2 级：ΔK = m1 / 10 ----------------
    reg signed [10:0] dk = 11'sd0;      // 必须是有符号，否则 ΔK×b 的负半周会变成无符号大数
    reg [10:0]  kc2 = 11'd0;
    reg signed [8:0] b2 = 9'sd0;

    // ---------------- 第 3 级：ΔK × b ----------------
    reg signed [20:0] p3 = 21'sd0;
    reg [10:0]  kc3 = 11'd0;

    // 第 4 级用到的组合和：必须显式有符号，否则 kc3（无符号）会把负的半周变成大正数
    wire signed [21:0] sum = $signed({1'b0, kc3}) + (p3 >>> 7);

    always @(posedge clk) begin
        if (rst) begin
            m1 <= 14'd0; kc1 <= 11'd0; b1 <= 9'sd0;
            dk <= 11'sd0; kc2 <= 11'd0; b2 <= 9'sd0;
            p3 <= 21'sd0; kc3 <= 11'd0;
            k_t <= 11'd200;
        end
        else begin
            // 第 1 级
            m1  <= k_c * pct;
            kc1 <= k_c;
            b1  <= b;
            // 第 2 级
            dk  <= $signed({1'b0, m1[13:0]}) / 11'sd10;
            kc2 <= kc1;
            b2  <= b1;
            // 第 3 级
            p3  <= dk * b2;
            kc3 <= kc2;
            // 第 4 级：加法与钳位
            if (sum < 22'sd1)
                k_t <= 11'd1;
            else if (sum > 22'sd2047)
                k_t <= 11'd2047;
            else
                k_t <= sum[10:0];
        end
    end

endmodule
