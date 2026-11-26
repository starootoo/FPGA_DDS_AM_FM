`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: tick_div
// Description: 节拍发生器
//   用 100MHz 系统时钟产生 DDS 需要的三种"节拍"：
//   1) en_dds     : 200kHz 单拍使能，相位累加器每个使能拍加一次 K
//   2) gate       : 0.5Hz 方波，高电平 1s（测频计数），低电平 1s（锁存显示）
//   3) gate_tick  : gate 由 1 变 0 时的单拍脉冲，用来"锁存计数值并清零计数器"
//
// 注意：这里输出的是"使能脉冲"，不是分频出来的时钟。
//       整个设计只有 clk 一个时钟，所有模块都跑在 100MHz 下。
//////////////////////////////////////////////////////////////////////////////////


module tick_div #(
    parameter DDS_DIV  = 9'd500,           // 200kHz = 100MHz / 500
    parameter GATE_DIV = 27'd100_000_000    // 1s = 100MHz * 1s，27 位可装下
)(
    input  clk,          // 100MHz 系统时钟
    input  rst,          // 同步复位，高有效（接"下键"复位脉冲）
    output reg en_dds,   // 200kHz 单拍使能（每 500 拍高 1 拍）
    output reg gate,     // 0.5Hz 方波：高 1s 计数、低 1s 锁存
    output reg gate_tick // gate 下降沿单拍脉冲：锁存 + 清零
);

    // ---------------------------------------------------------------
    // 200kHz 使能：每来 500 个时钟周期，产生一个宽度为 1 拍的脉冲
    // 计数器数到 499 时拉高 en_dds，同时清零，下一拍重新开始数
    // ---------------------------------------------------------------
    reg [8:0] cnt_dds = 9'd0;       // 0~499，9 位足够

    always @(posedge clk) begin
        if (rst) begin
            cnt_dds <= 9'd0;
            en_dds  <= 1'b0;
        end
        else if (cnt_dds == DDS_DIV - 1'b1) begin
            cnt_dds <= 9'd0;        // 数满一圈，重新计数
            en_dds  <= 1'b1;        // 本拍输出使能脉冲
        end
        else begin
            cnt_dds <= cnt_dds + 1'b1;
            en_dds  <= 1'b0;        // 其余拍保持低电平
        end
    end

    // ---------------------------------------------------------------
    // 0.5Hz 闸门：数满 1s（100,000,000 拍）就让 gate 翻转一次
    // 于是 gate 高 1s、低 1s，周期 2s，正好对应 0.5Hz
    // ---------------------------------------------------------------
    reg [26:0] cnt_gate = 27'd0;    // 0~99,999,999

    always @(posedge clk) begin
        if (rst) begin
            cnt_gate <= 27'd0;
            gate     <= 1'b0;       // 复位后先进入"低电平"段
        end
        else if (cnt_gate == GATE_DIV - 1'b1) begin
            cnt_gate <= 27'd0;
            gate     <= ~gate;      // 每 1s 翻转：高段计数，低段锁存
        end
        else begin
            cnt_gate <= cnt_gate + 1'b1;
        end
    end

    // ---------------------------------------------------------------
    // 闸门下降沿检测：gate 前一拍为 1、本拍为 0，说明 1s 计数刚结束
    // 打一拍 gate_d 保存上一拍的 gate，用 gate_d & ~gate 取下降沿
    // ---------------------------------------------------------------
    reg gate_d = 1'b0;

    always @(posedge clk) begin
        if (rst) begin
            gate_d    <= 1'b0;
            gate_tick <= 1'b0;
        end
        else begin
            gate_d    <= gate;              // 延迟一拍
            gate_tick <= gate_d & ~gate;    // 上一拍高、本拍低 -> 下降沿
        end
    end

endmodule
