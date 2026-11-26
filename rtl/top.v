`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: top
// Description: DDS 顶层（基本要求 + 进阶 5/6/7/8 + 提高要求 9/12/13）
//
//   按键（5 个）：
//     中键：控制信号 ctrl 0->1->2->3->4->0
//       ctrl=0 波形：左/右键切换波形（0 正弦 1 三角 2 下阶梯 3 上阶梯）
//       ctrl=1 编辑：左/右键移光标（左=高位、右=低位）、上键选中位+1、下键确定（确定后自动回 ctrl=0）
//       ctrl=2 量程：左键 ÷10、右键 ×10（1~1000 四档）
//     上键：界面切换（ctrl=1 时是"选中位+1"）
//     下键：复位（ctrl=1 时是"确定"）
//
//   K 来源：上电/复位时跟随拨码开关；中键进入过编辑后由按键控制，复位可恢复
//
//   LED（8 颗，用左侧 D2_0~D2_7）：
//     led[2:0] = 波形号           led[4:3] = 量程档
//     led[7:5] = ctrl（0 波形 / 1 编辑 / 2 量程 / 3 AM / 4 FM，最左三颗）
//////////////////////////////////////////////////////////////////////////////////

module top #(
    parameter DDS_DIV   = 9'd500,
    parameter GATE_DIV  = 27'd100_000_000,
    parameter SCAN_DIV  = 16'd49999,
    parameter KEY_CNT   = 18'd200_000
)(
    input        clk,
    input  [7:0] sw,
    input        key_up,
    input        key_down,
    input        key_left,
    input        key_right,
    input        key_center,

    output [7:0] dac_data,
    output       dac_ile,
    output       dac_csn,
    output       dac_wr1n,
    output       dac_wr2n,
    output       dac_xfern,

    output [7:0] seg_l,
    output [3:0] en_l,
    output [7:0] seg_r,
    output [3:0] en_r,

    output [7:0] led
);

    // ---------------- 内部连线 ----------------
    wire        en_dds, gate, gate_tick;
    wire [7:0]  k_sw;          // 拨码开关同步值
    wire [10:0] k_act;         // 实际送累加器的 K
    wire [10:0] k_disp;        // 显示用 K（编辑时是 k_edit）
    wire [4:0]  press;
    wire [11:0] phase;
    wire [7:0]  sine;
    wire [1:0]  wave, scale, cursor;
    wire [2:0]  ctrl;
    wire        rst, edit_en, am_en, fm_en, sub;
    wire [3:0]  m_act, m_set;
    wire [10:0] kc_act, kc_set, k_t;
    wire [2:0]  pct_act, pct_set;
    wire [16:0] f_theo, f_meas;
    wire [3:0]  num0, num1, num2, num3, num4, num5, num6, num7;
    wire [7:0]  point, blank;
    wire [10:0] k_bb;
    wire [11:0] phase_bb;
    wire [7:0]  base_w, am_out;

    // ---------------- 按键 ----------------
    key_five #(.CNT(KEY_CNT)) u_key (
        .clk       (clk),
        .key_up    (key_up),
        .key_down  (key_down),
        .key_left  (key_left),
        .key_right (key_right),
        .key_center(key_center),
        .press     (press)
    );

    // ---------------- 拨码开关 ----------------
    key_eight u_k (
        .clk(clk),
        .sw (sw),
        .k  (k_sw)
    );

    // ---------------- 控制信号 / K 编辑 / 量程 ----------------
    k_ctrl u_ctrl (
        .clk    (clk),
        .sw     (k_sw),
        .p_mid  (press[0]),      // 中键
        .p_up   (press[4]),      // 上键
        .p_down (press[3]),      // 下键
        .p_left (press[2]),      // 左键
        .p_right(press[1]),      // 右键
        .ctrl   (ctrl),
        .wave   (wave),
        .scale  (scale),
        .k_act  (k_act),
        .k_edit (),
        .k_disp (k_disp),
        .cursor (cursor),
        .m_act  (m_act),
        .m_set  (m_set),
        .sub    (sub),
        .kc_act (kc_act),
        .kc_set (kc_set),
        .pct_act(pct_act),
        .pct_set(pct_set),
        .rst_out(rst),
        .edit_en(edit_en),
        .am_en  (am_en),
        .fm_en  (fm_en)
    );

    // ---------------- 节拍 ----------------
    tick_div #(
        .DDS_DIV (DDS_DIV),
        .GATE_DIV(GATE_DIV)
    ) u_tick (
        .clk      (clk),
        .rst      (rst),
        .en_dds   (en_dds),
        .gate     (gate),
        .gate_tick(gate_tick)
    );

    // ---------------- DDS 核心 ----------------
    wire [10:0] k_use = fm_en ? k_t : k_act;   // FM 时用瞬时 K

    accumulate u_acc (
        .clk    (clk),
        .rst    (rst),
        .en_dds (en_dds),
        .k      (k_use),
        .phase  (phase)
    );

    wave_if u_wave (
        .clk     (clk),
        .phase   (phase),
        .wave_sel(wave),
        .dout    (sine)
    );

    // ---------------- AM：基带（三角，频率 = 载波 1/16） ----------------
    assign k_bb = {4'b0000, k_act[10:4]};      // K_car >> 4（11 位，值 0~127）

    accumulate u_acc_bb (
        .clk    (clk),
        .rst    (rst),
        .en_dds (en_dds),
        .k      (k_bb),
        .phase  (phase_bb)
    );

    wave_if u_wave_bb (
        .clk     (clk),
        .phase   (phase_bb),
        .wave_sel(2'd1),          // 三角表
        .dout    (base_w)
    );

    // ROM 输出打一拍：切断 "分布式 ROM 读 → 乘法" 的长路径（时序 WNS -1.797ns 的主因）
    reg [7:0] sine_d = 8'd0, base_d = 8'd0;
    always @(posedge clk) begin
        sine_d <= sine;
        base_d <= base_w;
    end

    am_mod u_am (
        .clk    (clk),
        .rst    (rst),
        .carrier(sine_d),
        .base   (base_d),
        .m_step (m_act),
        .dac    (am_out)
    );

    // ---------------- FM：瞬时频率控制字 ----------------
    fm_dev u_fm (
        .clk (clk),
        .rst (rst),
        .k_c (kc_act),
        .pct (pct_act),
        .base(base_w),
        .k_t (k_t)
    );

    // ---------------- DAC0832（直通） ----------------
    // K=0 时相位停止累加，输出会冻结在随机相位；为保证固定为 2.5 V 中点，强制输出 128
    assign dac_data  = (k_use == 11'd0) ? 8'd128 : (am_en ? am_out : sine);
    assign dac_ile   = 1'b1;
    assign dac_csn   = 1'b0;
    assign dac_wr1n  = 1'b0;
    assign dac_wr2n  = 1'b0;
    assign dac_xfern = 1'b0;

    // ---------------- 理论计算频率（显示用 K，编辑时是预览值） ----------------
    f_calc u_calc (
        .clk(clk),
        .k  (k_disp),
        .f  (f_theo)
    );

    // ---------------- 实测频率 ----------------
    f_fact u_meter (
        .clk      (clk),
        .rst      (rst),
        .gate     (gate),
        .gate_tick(gate_tick),
        .sig      (phase[11]),
        .f_meas   (f_meas)
    );

    // ---------------- 显示 ----------------
    disp_f_control u_disp (
        .clk    (clk),
        .rst    (rst),
        .key_up (press[4]),
        .ctrl   (ctrl),
        .cursor (cursor),
        .k_disp (k_disp),
        .f_theo (f_theo),
        .f_meas (f_meas),
        .scale  (scale),
        .m_act  (m_act),
        .m_set  (m_set),
        .sub    (sub),
        .kc_act (kc_act),
        .kc_set (kc_set),
        .pct_act(pct_act),
        .pct_set(pct_set),
        .num0(num0), .num1(num1), .num2(num2), .num3(num3),
        .num4(num4), .num5(num5), .num6(num6), .num7(num7),
        .point(point),
        .blank(blank),
        .md()
    );

    display #(.DIV(SCAN_DIV)) u_seg (
        .clk(clk),
        .num0(num0), .num1(num1), .num2(num2), .num3(num3),
        .num4(num4), .num5(num5), .num6(num6), .num7(num7),
        .point(point),
        .blank(blank),
        .seg_l(seg_l), .en_l(en_l),
        .seg_r(seg_r), .en_r(en_r)
    );

    // ---------------- LED ----------------
    assign led[2:0] = {1'b0, wave};   // 波形号
    assign led[4:3] = scale;          // 量程档
    assign led[7:5] = ctrl;           // 控制信号（3 位，最左三颗最显眼）

endmodule
