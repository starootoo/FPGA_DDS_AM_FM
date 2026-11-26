`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: am_mod
// Description: AM 调制（标准调幅，带峰值余量归一化）
//
//   输入：carrier = 正弦样点（0~255，中点 128）
//         base    = 三角样点（0~255，中点 128）
//         m_step  = 调制度档位 0~8（0.2 一档，5 表示 m=1.0）
//   输出：dac     = 调制后 8 位样点
//
//   公式：c = carrier-128, b = base-128，均为有符号
//         g   = G0 + (DM·b)>>7        （G0 = 127/(1+m)，DM = G0·m）
//         out = 128 + (g·c)>>7，再饱和到 0~255
//   G0/DM 按档位查表，保证 m≤1.6 时峰值不削顶：
//     m=0.0 → g=127 恒幅；m=1.0 → g 0~128（100%）；m=1.6 → g -29~127（反相，过调制）
//
//   三级流水（每级一拍），延迟 3 拍；对 200kHz 采样无影响，且把两个乘法分到不同拍。
//////////////////////////////////////////////////////////////////////////////////

module am_mod(
    input             clk,
    input             rst,
    input      [7:0]  carrier,
    input      [7:0]  base,
    input      [3:0]  m_step,      // 0~8
    output reg [7:0]  dac
);

    // ---------------- 档位常数 ----------------
    reg [7:0] g0, dm;
    always @(*) begin
        case (m_step)
            4'd0: begin g0 = 8'd127; dm = 8'd0;  end   // 0.0
            4'd1: begin g0 = 8'd106; dm = 8'd21; end   // 0.2
            4'd2: begin g0 = 8'd91;  dm = 8'd36; end   // 0.4
            4'd3: begin g0 = 8'd79;  dm = 8'd48; end   // 0.6
            4'd4: begin g0 = 8'd71;  dm = 8'd56; end   // 0.8
            4'd5: begin g0 = 8'd64;  dm = 8'd64; end   // 1.0
            4'd6: begin g0 = 8'd58;  dm = 8'd69; end   // 1.2
            4'd7: begin g0 = 8'd53;  dm = 8'd74; end   // 1.4
            default: begin g0 = 8'd49; dm = 8'd78; end // 1.6
        endcase
    end

    // 把无符号样点转成有符号（中点 128）
    wire signed [8:0] c = $signed({1'b0, carrier}) - 9'sd128;
    wire signed [8:0] b = $signed({1'b0, base})    - 9'sd128;

    // ---------------- 第 1 级：增益（同时把载波寄存一拍，保证与 g 对齐） ----------------
    wire signed [15:0] mb = $signed({1'b0, dm}) * b;   // DM·b
    wire signed [8:0]  g_c = $signed({1'b0, g0}) + (mb >>> 7);

    reg signed [8:0] g_r;
    reg signed [8:0] c_r;
    always @(posedge clk) begin
        if (rst) begin g_r <= 9'sd0; c_r <= 9'sd0; end
        else begin g_r <= g_c;       c_r <= c;       end
    end

    // ---------------- 第 2 级：载波 × 增益 ----------------
    wire signed [17:0] prod = g_r * c_r;

    reg signed [17:0] prod_r;
    always @(posedge clk) begin
        if (rst) prod_r <= 18'sd0;
        else     prod_r <= prod;
    end

    // ---------------- 第 3 级：搬回单极性 + 饱和限幅 ----------------
    wire signed [17:0] shr = prod_r >>> 7;
    wire signed [18:0] sum = 19'sd128 + shr;

    always @(posedge clk) begin
        if (rst) dac <= 8'd128;
        else if (sum < 19'sd0)   dac <= 8'd0;
        else if (sum > 19'sd255) dac <= 8'd255;
        else                     dac <= sum[7:0];
    end

endmodule
