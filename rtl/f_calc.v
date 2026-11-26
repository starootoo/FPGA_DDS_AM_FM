`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: f_calc
// Description: 理论计算频率（组合乘法 + 输出寄存，切断乘法路径）
//   f = K × 200000 / 4096，四舍五入；K 11 位，输出 17 位。
//   延迟 1 拍，对显示无影响。
//////////////////////////////////////////////////////////////////////////////////

module f_calc #(
    parameter FC = 200_000
)(
    input             clk,
    input      [10:0] k,
    output reg [16:0] f
);

    wire [28:0] prod   = k * FC;          // 2047×200000 = 409,400,000 < 2^29
    wire [29:0] prod_r = prod + 29'd2048; // 加半个 LSB

    // 上电初值：避免仿真时 f 为 x（x 会让下游 BCD 的首次转换也变成 x）
    initial f = 17'd0;

    always @(posedge clk) begin
        f <= prod_r[28:12];
    end

endmodule
