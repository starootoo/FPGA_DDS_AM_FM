`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: wave_if
// Description: 波形 ROM 接口（把相位 + 波形号拼成 ROM 地址）
//   ROM 深度 16384 = 2^14，地址 = {wave_sel[1:0], phase[11:0]}：
//     0 号表（00）: 正弦      8192~12287: 下阶梯 6 阶（10）
//     1 号表（01）: 三角     12288~16383: 上阶梯 8 阶（11）
//   地址输入是寄存的（IP 配置 Registered），因此 dout 比 a 晚一拍，
//   对 5us 的采样周期无影响。
//////////////////////////////////////////////////////////////////////////////////

module wave_if(
    input        clk,
    input  [11:0] phase,      // 相位（来自 accumulate）
    input  [1:0]  wave_sel,   // 波形选择：0=正弦 1=三角 2=下阶梯 3=上阶梯
    output [7:0]  dout        // 波形幅值（送 DAC）
);

    wave_rom u_rom (
        .clk (clk),
        .a   ({wave_sel, phase}),
        .spo (dout)
    );

endmodule
