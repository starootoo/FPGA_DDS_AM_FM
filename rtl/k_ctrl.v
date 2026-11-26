`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: k_ctrl
// Description: 控制信号 0~4 + K 编辑 + 波形 + 量程 + AM 调制度 + FM 中心/频偏
//
//   中键：ctrl 0 -> 1 -> 2 -> 3 -> 4 -> 0
//     0 波形：左右键切波形
//     1 K 编辑：左右移光标（左=高位、右=低位）、上键选中位+1、下键确定（回 0）
//     2 量程：左 ÷10、右 ×10
//     3 AM ：左右调调制度（0~1.6，0.2 一档），下键确认（停留）
//     4 FM ：上键切子控制 sub（0 中心频率 / 1 频偏百分比）
//              sub=0 左右改中心 K（16~1024，步长 10）
//              sub=1 左右改频偏百分比（0~50%，10% 一档）
//              下键确认（停留），中键离开（未确认丢弃）
//
//   ctrl=3/4 时下键不是复位
//////////////////////////////////////////////////////////////////////////////////

module k_ctrl(
    input             clk,
    input      [7:0]  sw,
    input             p_mid,
    input             p_up,
    input             p_down,
    input             p_left,
    input             p_right,
    output reg [2:0]  ctrl,        // 0 波形 / 1 K / 2 量程 / 3 AM / 4 FM
    output reg [1:0]  wave,
    output reg [1:0]  scale,
    output reg [10:0] k_act,
    output reg [10:0] k_edit,
    output     [10:0] k_disp,
    output reg [1:0]  cursor,
    output reg [3:0]  m_act,       // AM 调制度档位 0~8
    output reg [3:0]  m_set,
    output reg        sub,         // FM 子控制：0 中心频率 / 1 频偏
    output reg [10:0] kc_act,      // FM 中心频率（K）
    output reg [10:0] kc_set,
    output reg [2:0]  pct_act,     // FM 频偏百分比档 0~5（0~50%，10% 一档）
    output reg [2:0]  pct_set,
    output            rst_out,
    output            edit_en,
    output            am_en,
    output            fm_en
);

    reg seen_edit = 1'b0;

    wire rst_in    = p_down & (ctrl != 3'd1) & (ctrl != 3'd3) & (ctrl != 3'd4);
    wire confirm_k = p_down & (ctrl == 3'd1);
    wire confirm_m = p_down & (ctrl == 3'd3);
    wire confirm_f = p_down & (ctrl == 3'd4);

    assign rst_out = rst_in;
    assign edit_en = (ctrl == 3'd1);
    assign am_en   = (ctrl == 3'd3);
    assign fm_en   = (ctrl == 3'd4);
    assign k_disp  = (ctrl == 3'd1) ? k_edit : k_act;

    initial begin
        ctrl   = 3'd0;
        wave   = 2'd0;
        scale  = 2'd0;
        cursor = 2'd0;
        k_act  = 11'd0;
        k_edit = 11'd0;
        m_act  = 4'd5;
        m_set  = 4'd5;
        sub    = 1'b0;
        kc_act = 11'd200;
        kc_set = 11'd200;
        pct_act= 3'd2;      // 默认 20%
        pct_set= 3'd2;
    end

    // ---------------- k_edit 的十进制位（时钟化 BCD） ----------------
    wire [15:0] k_bcd;
    wire        k_ovf;

    BCD #(.BIN_W(11), .DIGITS(4)) u_bcd (
        .clk(clk), .bin(k_edit), .bcd(k_bcd), .ovf(k_ovf)
    );

    wire [3:0]  cur_dig = k_bcd[4*cursor +: 4];

    wire [11:0] step = (cursor == 2'd0) ? 12'd1 :
                       (cursor == 2'd1) ? 12'd10 :
                       (cursor == 2'd2) ? 12'd100 : 12'd1000;

    wire [11:0] k_next = (cur_dig == 4'd9) ? (k_edit - (step * 12'd9))
                                           : (k_edit + step);
    // 超过 2047（理论最高频率约 99 kHz）时回绕到 0，避免编辑卡在最大值
    wire [10:0] k_clamp = (k_next > 12'd2047) ? 11'd0 : k_next[10:0];

    // FM 中心频率步进 10，范围 16~1024
    wire [11:0] kc_up = kc_set + 12'd10;
    wire [11:0] kc_dn = kc_set - 12'd10;
    wire [10:0] kc_up_c = (kc_up > 12'd1024) ? 11'd1024 : kc_up[10:0];
    wire [10:0] kc_dn_c = (kc_set < 12'd26)  ? 11'd16   : kc_dn[10:0];

    // ---------------- 主状态机 ----------------
    always @(posedge clk) begin
        if (rst_in) begin
            ctrl      <= 3'd0;
            wave      <= 2'd0;
            scale     <= 2'd0;
            cursor    <= 2'd0;
            k_act     <= {3'b000, sw};
            k_edit    <= {3'b000, sw};
            seen_edit <= 1'b0;
            m_act     <= 4'd5;
            m_set     <= 4'd5;
            sub       <= 1'b0;
            kc_act    <= 11'd200;
            kc_set    <= 11'd200;
            pct_act   <= 3'd2;
            pct_set   <= 3'd2;
        end
        else begin
            // ---- 中键 ----
            if (p_mid) begin
                ctrl   <= (ctrl == 3'd4) ? 3'd0 : (ctrl + 1'b1);
                cursor <= 2'd0;
                if (ctrl == 3'd0) begin      // 进入 ctrl=1
                    k_edit    <= k_act;
                    seen_edit <= 1'b1;
                end
                if (ctrl == 3'd2) begin      // 进入 ctrl=3
                    m_set <= m_act;
                end
                if (ctrl == 3'd3) begin      // 进入 ctrl=4：锁存中心频率（限幅 16~1024）并回到 sub=0
                    kc_act <= (k_act > 11'd1024) ? 11'd1024 :
                              (k_act < 11'd16)   ? 11'd16   : k_act;
                    kc_set <= (k_act > 11'd1024) ? 11'd1024 :
                              (k_act < 11'd16)   ? 11'd16   : k_act;
                    sub    <= 1'b0;
                    pct_set<= pct_act;
                end
            end

            // ---- ctrl=0：波形 ----
            if (ctrl == 3'd0) begin
                if (p_left)  wave <= (wave == 2'd0) ? 2'd3 : (wave - 1'b1);
                if (p_right) wave <= (wave == 2'd3) ? 2'd0 : (wave + 1'b1);
            end

            // ---- ctrl=1：K 编辑 ----
            if (ctrl == 3'd1) begin
                if (p_left  && cursor < 2'd3) cursor <= cursor + 1'b1;  // 左键 → 更高位
                if (p_right && cursor > 2'd0) cursor <= cursor - 1'b1;  // 右键 → 更低位
                if (p_up)    k_edit <= k_clamp;                        // 上键：选中位 +1
                if (confirm_k) begin
                    k_act <= k_edit;
                    ctrl  <= 3'd0;
                end
            end

            // ---- ctrl=2：量程 ----
            if (ctrl == 3'd2) begin
                if (p_left  && scale > 2'd0) scale <= scale - 1'b1;
                if (p_right && scale < 2'd3) scale <= scale + 1'b1;
            end

            // ---- ctrl=3：调制度 ----
            if (ctrl == 3'd3) begin
                if (p_left  && m_set > 4'd0) m_set <= m_set - 1'b1;
                if (p_right && m_set < 4'd8) m_set <= m_set + 1'b1;
                if (confirm_m) m_act <= m_set;
            end

            // ---- ctrl=4：FM 中心频率 / 频偏 ----
            if (ctrl == 3'd4) begin
                if (p_up) sub <= ~sub;
                if (sub == 1'b0) begin
                    if (p_left)  kc_set <= kc_dn_c;
                    if (p_right) kc_set <= kc_up_c;
                end
                else begin
                    if (p_left  && pct_set > 3'd0) pct_set <= pct_set - 1'b1;
                    if (p_right && pct_set < 3'd5) pct_set <= pct_set + 1'b1;
                end
                if (confirm_f) begin
                    kc_act  <= kc_set;
                    pct_act <= pct_set;
                end
            end

            // ---- 未进入过 K 编辑：K 跟随拨码开关 ----
            if (!seen_edit) begin
                k_act  <= {3'b000, sw};
                k_edit <= {3'b000, sw};
            end
        end
    end

endmodule
