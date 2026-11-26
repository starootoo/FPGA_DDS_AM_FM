`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: disp_f_control
// Description: 显示数据装配（决定"显示什么"）
//   左 4 位 = K，右 4 位 = 频率（1/10/100/1000 四档量程）
//     ctrl=1（编辑）: 强制显示理论频率（k_disp 的预览值）
//     ctrl!=1       : 界面一显示理论频率，界面二显示实测频率
//   小数点：ctrl=1 左 4 位光标处亮；界面一全灭；界面二右 4 位全亮
//
//   BCD 为时钟化流水版本（见 BCD.v），本模块只做"选窗口"，组合很浅。
//////////////////////////////////////////////////////////////////////////////////

module disp_f_control(
    input             clk,
    input             rst,
    input             key_up,
    input      [2:0]  ctrl,
    input      [1:0]  cursor,
    input      [10:0] k_disp,
    input      [16:0] f_theo,
    input      [16:0] f_meas,
    input      [1:0]  scale,
    input      [3:0]  m_act,
    input      [3:0]  m_set,
    input             sub,          // FM 子控制：0 中心频率 / 1 频偏
    input      [10:0] kc_act, kc_set,
    input      [2:0]  pct_act, pct_set,
    output reg [3:0]  num0, num1, num2, num3,
    output reg [3:0]  num4, num5, num6, num7,
    output reg [7:0]  point,
    output reg [7:0]  blank,
    output            md
);

    // ---------------- 三路 BCD（时钟化，17/11 拍后出结果） ----------------
    wire [15:0] k_bcd;
    wire [19:0] theo_bcd, meas_bcd;
    wire        k_ovf, theo_ovf, meas_ovf;

    BCD #(.BIN_W(11), .DIGITS(4)) u_k (
        .clk(clk), .bin(k_disp), .bcd(k_bcd), .ovf(k_ovf)
    );

    BCD #(.BIN_W(17), .DIGITS(5)) u_theo (
        .clk(clk), .bin(f_theo), .bcd(theo_bcd), .ovf(theo_ovf)
    );

    BCD #(.BIN_W(17), .DIGITS(5)) u_meas (
        .clk(clk), .bin(f_meas), .bcd(meas_bcd), .ovf(meas_ovf)
    );

    // FM 中心频率的两路 BCD（待改/实际）
    wire [15:0] kc_set_bcd, kc_act_bcd;
    wire        kcs_ovf, kca_ovf;

    BCD #(.BIN_W(11), .DIGITS(4)) u_kcs (
        .clk(clk), .bin(kc_set), .bcd(kc_set_bcd), .ovf(kcs_ovf)
    );
    BCD #(.BIN_W(11), .DIGITS(4)) u_kca (
        .clk(clk), .bin(kc_act), .bcd(kc_act_bcd), .ovf(kca_ovf)
    );

    // 5 位 BCD 按量程窗口取 4 位
    function [15:0] win4;
        input [19:0] b;
        input [1:0]  s;
        begin
            case (s)
                2'd0:    win4 = {b[15:12], b[11:8], b[7:4], b[3:0]};
                2'd1:    win4 = {b[19:16], b[15:12], b[11:8], b[7:4]};
                2'd2:    win4 = {4'h0, b[19:16], b[15:12], b[11:8]};
                default: win4 = {4'h0, 4'h0, b[19:16], b[15:12]};
            endcase
        end
    endfunction

    // 量程 0 时若万位非 0，说明超过 4 位可显示范围 → 显示横线
    wire theo_big = (scale == 2'd0) && (theo_bcd[19:16] != 4'h0);
    wire meas_big = (scale == 2'd0) && (meas_bcd[19:16] != 4'h0);

    wire [15:0] theo_w = theo_big ? 16'heeee : win4(theo_bcd, scale);
    wire [15:0] meas_w = meas_big ? 16'heeee : win4(meas_bcd, scale);

    // ---------------- 界面状态 ----------------
    reg mode = 1'b0;

    always @(posedge clk) begin
        if (rst)                          mode <= 1'b0;
        else if (key_up && ctrl != 3'd1 && ctrl != 3'd3 && ctrl != 3'd4)
                                          mode <= ~mode;
    end

    assign md = mode;

    // ---------------- 装配 ----------------
    wire edit  = (ctrl == 3'd1);
    wire use_th = edit || (mode == 1'b0);

    wire [15:0] right_w = use_th ? theo_w : meas_w;

    wire [7:0] pt = edit        ? (8'h10 << cursor) :
                    (mode == 1'b0) ? 8'h00 : 8'b0000_1111;

    // 调制度档位 → 两位十进制（整数 = 档位/5，小数 = (档位%5)*2）
    function [3:0] m_int;  input [3:0] s; begin m_int  = s / 4'd5; end endfunction
    function [3:0] m_frac; input [3:0] s; begin m_frac = (s % 4'd5) * 4'd2; end endfunction

    always @(posedge clk) begin
        if (ctrl == 3'd3) begin
            // AM 模式：左 2 位待改、右 2 位实际、中间 4 位消隐
            num7 <= m_int(m_set);
            num6 <= m_frac(m_set);
            num5 <= 4'h0;
            num4 <= 4'h0;
            num3 <= 4'h0;
            num2 <= 4'h0;
            num1 <= m_int(m_act);
            num0 <= m_frac(m_act);

            point <= 8'b1000_0010;          // point[7] 与 point[1]
            blank <= 8'b0011_1100;          // 中间 4 位消隐
        end
        else if (ctrl == 3'd4) begin
            if (sub == 1'b0) begin
                // FM 中心频率：左 4 位待改 K、右 4 位实际 K
                num7 <= kc_set_bcd[15:12];
                num6 <= kc_set_bcd[11:8];
                num5 <= kc_set_bcd[7:4];
                num4 <= kc_set_bcd[3:0];
                num3 <= kc_act_bcd[15:12];
                num2 <= kc_act_bcd[11:8];
                num1 <= kc_act_bcd[7:4];
                num0 <= kc_act_bcd[3:0];
                point <= 8'h00;
                blank <= 8'h00;
            end
            else begin
                // FM 频偏百分比：左 2 位待改、右 2 位实际（10% 一档）
                num7 <= {1'b0, pct_set};
                num6 <= 4'h0;
                num5 <= 4'h0;
                num4 <= 4'h0;
                num3 <= 4'h0;
                num2 <= 4'h0;
                num1 <= {1'b0, pct_act};
                num0 <= 4'h0;
                point <= 8'b1000_0010;
                blank <= 8'b0011_1100;
            end
        end
        else begin
            num7 <= k_bcd[15:12];
            num6 <= k_bcd[11:8];
            num5 <= k_bcd[7:4];
            num4 <= k_bcd[3:0];

            num3 <= right_w[15:12];
            num2 <= right_w[11:8];
            num1 <= right_w[7:4];
            num0 <= right_w[3:0];

            point <= pt;
            blank <= 8'b0000_0000;
        end
    end

endmodule
