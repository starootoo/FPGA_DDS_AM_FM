`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: wave_show_tb
// Description: 四种波形同屏显示（对照 PPT 附录 7 图 7.1）
//   同时例化 4 个 wave_if，wave_sel 分别固定为 00/01/10/11，共用同一个相位，
//   于是波形窗口里会同时出现 4 条模拟曲线：正弦、三角、下阶梯、上阶梯。
//
//   参数选择（周期短一点、周期数多一点）：
//     K = 64          -> 每周期 64 个点
//     EN_DIV = 3      -> 每 3 拍采样一次（每个点 30ns）
//     PERIODS = 6     -> 周期 = 64*3*10ns = 1.92us，6 个周期约 11.5us
//     下阶梯每级 = 1.92us/6 ≈ 0.32us，用 Hold 显示时台阶依然清楚。
//
//   如果想让台阶更宽，把 EN_DIV 改大；想更多周期，改 PERIODS。
//////////////////////////////////////////////////////////////////////////////////

module wave_show_tb;

    localparam EN_DIV  = 3;            // 每 EN_DIV 拍采样一次
    localparam PERIODS = 6;            // 观察多少个完整周期
    localparam POINTS  = 64;           // 每周期点数（K=64 时 4096/64=64）

    reg clk = 1'b0;
    always #5 clk = ~clk;              // 100MHz

    reg         rst = 1'b1;
    reg         en  = 1'b0;
    reg  [10:0] k   = 11'd64;          // 每周期 64 个点（K 端口为 11 位）
    wire [11:0] phase;

    wire [7:0] d_sin, d_tri, d_down, d_up;

    // ---------------- 相位累加器 ----------------
    accumulate u_acc (
        .clk(clk), .rst(rst), .en_dds(en), .k(k), .phase(phase)
    );

    // ---------------- 4 个波形同时输出 ----------------
    wave_if u_sin  (.clk(clk), .phase(phase), .wave_sel(2'b00), .dout(d_sin));
    wave_if u_tri  (.clk(clk), .phase(phase), .wave_sel(2'd1),  .dout(d_tri));
    wave_if u_down (.clk(clk), .phase(phase), .wave_sel(2'd2),  .dout(d_down));
    wave_if u_up   (.clk(clk), .phase(phase), .wave_sel(2'd3),  .dout(d_up));

    // ---------------- 每 EN_DIV 拍产生一个 en_dds ----------------
    integer div = 0;
    always @(posedge clk) begin
        if (div == EN_DIV - 1) begin
            div <= 0;
            en  <= 1'b1;
        end
        else begin
            div <= div + 1;
            en  <= 1'b0;
        end
    end

    // ---------------- 统计（每个波形的最小/最大值、阶梯跳变次数） ----------------
    integer min_s = 255, max_s = 0;
    integer min_t = 255, max_t = 0;
    integer min_d = 255, max_d = 0;
    integer min_u = 255, max_u = 0;
    integer chg_d = 0, chg_u = 0;
    reg [7:0] pd = 8'd0, pu = 8'd0;

    always @(posedge clk) begin
        if (d_sin  < min_s) min_s = d_sin;
        if (d_sin  > max_s) max_s = d_sin;
        if (d_tri  < min_t) min_t = d_tri;
        if (d_tri  > max_t) max_t = d_tri;
        if (d_down < min_d) min_d = d_down;
        if (d_down > max_d) max_d = d_down;
        if (d_up   < min_u) min_u = d_up;
        if (d_up   > max_u) max_u = d_up;

        if (d_down != pd) chg_d = chg_d + 1;
        if (d_up   != pu) chg_u = chg_u + 1;
        pd <= d_down;
        pu <= d_up;
    end

    initial begin
        $display("--- wave_show test start (4 waves on one screen) ---");

        repeat (4) @(posedge clk); #1; rst = 1'b0;

        // 观察 PERIODS 个完整周期
        repeat (PERIODS * POINTS * EN_DIV) @(posedge clk);
        #1;

        $display("sin  : min=%0d max=%0d", min_s, max_s);
        $display("tri  : min=%0d max=%0d", min_t, max_t);
        $display("down : min=%0d max=%0d jumps=%0d (expect %0d)",
                 min_d, max_d, chg_d, PERIODS * 6);
        $display("up   : min=%0d max=%0d jumps=%0d (expect %0d)",
                 min_u, max_u, chg_u, PERIODS * 8);
        $display("period = %0d ns, total about %0d ns",
                 POINTS * EN_DIV * 10, PERIODS * POINTS * EN_DIV * 10);
        $display("WAVE_SHOW TEST DONE");
        $finish;
    end

endmodule
