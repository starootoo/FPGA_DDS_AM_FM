`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: key_five
// Description: 右侧 5 个按键（上/下/左/右/中）消抖
//   每个按键都做：两级同步 -> 判稳 CNT 拍 -> 取上升沿出单拍脉冲
//   5 个按键共用一套参数 CNT（默认 200000 = 2ms @100MHz）
//
//   输出 press 的位序：
//     press[4] = 上 key_up     （界面切换 / K 编辑时 +1 / FM 切子控制）
//     press[3] = 下 key_down   （复位 / K 编辑确定 / AM、FM 确认）
//     press[2] = 左 key_left   （波形、光标、量程、调制度、中心频率、频偏）
//     press[1] = 右 key_right  （同上，方向相反）
//     press[0] = 中 key_center （ctrl 循环 0->1->2->3->4->0）
//////////////////////////////////////////////////////////////////////////////////

module key_five #(
    parameter CNT = 18'd200_000        // 判稳时间：100MHz × 2ms
)(
    input        clk,
    input        key_up,
    input        key_down,
    input        key_left,
    input        key_right,
    input        key_center,
    output [4:0] press                 // 每个按键按下一次出一个单拍脉冲
);

    // 把 5 个按键拼成一根总线，方便 generate 里按位处理
    wire [4:0] keys = {key_up, key_down, key_left, key_right, key_center};

    reg [1:0]  sync     [0:4];   // 两级同步
    reg [17:0] cnt      [0:4];   // 判稳计数器
    reg        stable   [0:4];   // 消抖后的稳定电平
    reg        stable_d [0:4];   // 打一拍，用于找上升沿
    reg [4:0]  press_r  = 5'b0;  // 脉冲输出（对应 press 的位置）

    integer i;
    initial begin
        // 给所有状态寄存器初值，避免仿真从 x 开始（否则永远出不了脉冲）
        for (i = 0; i < 5; i = i + 1) begin
            sync[i]     = 2'b00;
            cnt[i]      = 18'd0;
            stable[i]   = 1'b0;
            stable_d[i] = 1'b0;
        end
    end

    genvar g;
    generate
        for (g = 0; g < 5; g = g + 1) begin : g_deb      // 5 份完全相同的消抖逻辑
            // 1) 两级同步
            always @(posedge clk) begin
                sync[g] <= {sync[g][0], keys[g]};
            end

            // 2) 电平连续稳定 CNT 拍才采纳
            always @(posedge clk) begin
                if (sync[g][1] == stable[g]) begin
                    cnt[g] <= 18'd0;
                end
                else if (cnt[g] == CNT) begin
                    cnt[g]    <= 18'd0;
                    stable[g] <= sync[g][1];
                end
                else begin
                    cnt[g] <= cnt[g] + 1'b1;
                end
            end

            // 3) 稳定电平的上升沿 -> 单拍脉冲
            always @(posedge clk) begin
                stable_d[g] <= stable[g];
                press_r[g]  <= stable[g] & ~stable_d[g];
            end
        end
    endgenerate

    assign press = press_r;

endmodule
