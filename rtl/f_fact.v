`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: f_fact
// Description: 实测频率（1 秒闸门测频）
//   gate=1 的 1 秒内统计 sig 上升沿个数，计数值即频率（Hz）。
//   K 扩到 2047 后最高约 99.9kHz，计数需要 17 位；显示时按量程截取 4 位。
//////////////////////////////////////////////////////////////////////////////////

module f_fact(
    input              clk,
    input              rst,
    input              gate,
    input              gate_tick,
    input              sig,
    output reg [16:0]  f_meas
);

    reg        sig_d = 1'b0;
    reg [16:0] cnt   = 17'd0;

    initial f_meas = 17'd0;

    wire sig_edge = sig & ~sig_d;

    always @(posedge clk) begin
        sig_d <= sig;

        if (rst) begin
            cnt    <= 17'd0;
            f_meas <= 17'd0;
        end
        else if (gate_tick) begin
            f_meas <= cnt;
            cnt    <= 17'd0;
        end
        else if (gate && sig_edge) begin
            cnt <= cnt + 1'b1;
        end
    end

endmodule
