`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: BCD
// Description: 二进制 → 8421BCD（"加 3 移位"），**每拍只做一级**的时钟化版本
//
//   两个参数由调用方决定，不是随便取的：
//     BIN_W  = 17 —— 输入是 f_calc 的 f_theo 和 f_fact 的 f_meas，两者都是 17 位；
//                   频率最大 2047×48.83 = 99951 Hz，2^16 = 65536 装不下，
//                   所以取 17 位（2^17 = 131072）
//     DIGITS = 5 —— 99951 是 5 位十进制（上限 99999），4 位只能到 9999；
//                   同一个模块还有 BIN_W=11、DIGITS=4 的实例，用来显示 K
//                   （K ≤ 2047，4 位十进制足够）
//
//   位分配：TOT = BIN_W + 4×DIGITS = 37 位
//           work[36:17] = 5 组 8421 BCD，每组 4 位
//           work[16:0]  = 还没移出去的二进制余量
//
//   流程：bin 变化 → 装载 work={{20{0}}, bin}，busy 置 1
//         之后每拍做一级"每组 BCD ≥5 就加 3，再整体左移 1 位"，共 17 拍
//         第 17 拍把高 20 位锁到 bcd，同时给出 ovf
//
//   为什么必须流水：组合版 17 级串行在 100 MHz 下实测 WNS -3.146 ns，时序不收敛；
//                   时钟化后每拍只过一级"比较器 + 加法器 + 移位"，
//                   代价是延迟变成 BIN_W+1 拍（17 位约 180 ns），
//                   而显示刷新只有 1 Hz 量级，这点延迟完全看不出来。
//////////////////////////////////////////////////////////////////////////////////

module BCD #(
    parameter BIN_W  = 17,
    parameter DIGITS = 5
)(
    input                     clk,
    input      [BIN_W-1:0]    bin,
    output reg [4*DIGITS-1:0] bcd,
    output reg                ovf       // 转换过程中有十进制进位越过最高位
);

    localparam TOT = BIN_W + 4*DIGITS;   // 37 位：20 位 BCD + 17 位二进制

    reg [TOT-1:0]    work    = 0;      // 移位寄存器，BCD 在左、二进制余量在右
    reg [BIN_W-1:0]  bin_s   = 0;      // 上一次的输入，用来检测 bin 变化
    reg [4:0]        cnt     = 0;      // 已完成的级数，0 ~ BIN_W-1
    reg              busy    = 0;      // 1 = 正在转换，此时不接受新输入
    reg              carry   = 0;      // 历史进位的累积，最终与最后一拍的 cout 一起给 ovf
    reg              started = 0;      // 上电后第一次必须启动（输入可能正好是 0）

    wire [4*DIGITS-1:0] digs = work[TOT-1:BIN_W];   // 当前 5 组 BCD
    wire [4*DIGITS-1:0] digs_c;                     // 加 3 修正后的 5 组 BCD

    // 每一位 ≥5 就先加 3（十进制乘 2 的修正）
    genvar gi;
    generate
        for (gi = 0; gi < DIGITS; gi = gi + 1) begin: gfix
            assign digs_c[4*gi +: 4] = (digs[4*gi +: 4] >= 4'd5)
                                      ? (digs[4*gi +: 4] + 4'd3)
                                      : digs[4*gi +: 4];
        end
    endgenerate

    wire [TOT-1:0] pre   = {digs_c, work[BIN_W-1:0]};  // 修正后拼回原位
    wire [TOT-1:0] shf   = pre << 1'b1;                // 整体左移一位，完成本级
    wire           cout  = pre[TOT-1];                 // 移出的最高位：BCD 最高位进位

    always @(posedge clk) begin
        if (!busy) begin
            // 空闲：输入一变（或上电后第一次）就装载并启动
            if (!started || bin != bin_s) begin
                work  <= {{4*DIGITS{1'b0}}, bin};
                cnt   <= 0;
                busy  <= 1'b1;
                carry <= 1'b0;
                bin_s <= bin;
                started <= 1'b1;
            end
        end
        else begin
            // 忙：每拍只推进一级，共 BIN_W 拍
            work <= shf;
            carry <= carry | cout;
            if (cnt == BIN_W - 1) begin
                bcd <= shf[TOT-1:BIN_W];     // 最后一级的高 20 位就是结果
                ovf <= carry | cout;
                busy <= 1'b0;
            end
            else begin
                cnt <= cnt + 1'b1;
            end
        end
    end

endmodule
