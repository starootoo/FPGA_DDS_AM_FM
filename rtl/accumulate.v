`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: accumulate
// Description: 12 位相位累加器（DDS 的"心脏"）
//   每个 en_dds 使能拍，相位加一次频率控制字 K；
//   加到 12 位溢出就自动回 0，溢出一次 = 走完 4096 个地址 = 一个完整正弦周期。
//
//   输出 phase 直接当 ROM 地址用：
//     phase = 0      -> 正弦起始点
//     phase 递增     -> 正弦相位递增
//     phase 溢出回 0 -> 下一个周期开始
//
//   注意：这里只在 en_dds 那一拍加 K，其余拍保持不变，
//   所以 DAC 每 5us（200kHz）才换一个样点。
//////////////////////////////////////////////////////////////////////////////////

module accumulate(
    input             clk,      // 100MHz 系统时钟
    input             rst,      // 同步复位（高有效，来自下键）
    input             en_dds,   // 200kHz 单拍使能（来自 tick_div）
    input      [10:0] k,        // 频率控制字 K（0~2047，11 位）
    output reg [11:0] phase     // 相位量化序列，即 ROM 地址（0~4095）
);

    // 上电初值：仿真里若为 x，x + K 会一直是 x；加初值后上电即可工作
    initial phase = 12'd0;

    always @(posedge clk) begin
        if (rst) begin
            phase <= 12'd0;             // 复位：相位归零，正弦从起点重新开始
        end
        else if (en_dds) begin
            // 只加 12 位：和超过 4095 时高位被丢掉，即"自然回绕"
            phase <= phase + k;
        end
        // 没有 en_dds 的拍：phase 保持不变（保持 499 拍，等下一次采样）
    end

endmodule
