`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// k_ctrl_tb：三态 ctrl / K 编辑 / 量程 / sticky 复位
//   注意：内部 BCD 已时钟化（12 拍），进入编辑后要等转换完成再按"下键"
//////////////////////////////////////////////////////////////////////////////////
module k_ctrl_tb;

    reg clk = 0; always #5 clk = ~clk;

    reg  [7:0] sw = 8'd200;
    reg  p_mid = 0, p_up = 0, p_down = 0, p_left = 0, p_right = 0;

    wire [2:0]  ctrl;
    wire [1:0]  wave, scale, cursor;
    wire [10:0] k_act, k_edit, k_disp;
    wire [3:0]  m_act, m_set;
    wire [10:0] kc_act, kc_set;
    wire [2:0]  pct_act, pct_set;
    wire        sub, rst_out, edit_en, am_en, fm_en;

    k_ctrl dut (
        .clk(clk), .sw(sw),
        .p_mid(p_mid), .p_up(p_up), .p_down(p_down),
        .p_left(p_left), .p_right(p_right),
        .ctrl(ctrl), .wave(wave), .scale(scale),
        .k_act(k_act), .k_edit(k_edit), .k_disp(k_disp),
        .cursor(cursor), .m_act(m_act), .m_set(m_set),
        .sub(sub), .kc_act(kc_act), .kc_set(kc_set),
        .pct_act(pct_act), .pct_set(pct_set),
        .rst_out(rst_out), .edit_en(edit_en), .am_en(am_en), .fm_en(fm_en)
    );

    task qm; begin @(posedge clk); #1; p_mid=1;   @(posedge clk); #1; p_mid=0;   repeat(2) @(posedge clk); #1; end endtask
    task qu; begin @(posedge clk); #1; p_up=1;    @(posedge clk); #1; p_up=0;    repeat(2) @(posedge clk); #1; end endtask
    task qd; begin @(posedge clk); #1; p_down=1;  @(posedge clk); #1; p_down=0;  repeat(2) @(posedge clk); #1; end endtask
    task ql; begin @(posedge clk); #1; p_left=1;  @(posedge clk); #1; p_left=0;  repeat(2) @(posedge clk); #1; end endtask
    task qr; begin @(posedge clk); #1; p_right=1; @(posedge clk); #1; p_right=0; repeat(2) @(posedge clk); #1; end endtask

    initial begin
        $display("--- k_ctrl test start ---");
        repeat (2) @(posedge clk); #1;
        $display("power       : ctrl=%0d k_act=%0d k_disp=%0d", ctrl, k_act, k_disp);

        qm;
        repeat (15) @(posedge clk); #1;          // 等 BCD 得到 k_edit=200
        $display("mid         : ctrl=%0d k_edit=%0d cursor=%0d", ctrl, k_edit, cursor);

        qu;
        $display("up(+1)      : k_edit=%0d (expect 201)", k_edit);

        qd;
        $display("down(confirm): ctrl=%0d k_act=%0d (expect 0/201)", ctrl, k_act);

        sw = 8'd80; repeat (3) @(posedge clk); #1;
        $display("sw=80       : k_act=%0d (expect 201, sticky)", k_act);

        qm; qm;
        $display("mid,mid     : ctrl=%0d k_act=%0d (expect 2/201)", ctrl, k_act);

        qr; qr; qr; qr;
        $display("right x4    : scale=%0d (expect 3, clamped)", scale);

        ql; ql; ql; ql;
        $display("left x4     : scale=%0d (expect 0, clamped)", scale);

        qd;
        $display("down=reset  : ctrl=%0d k_act=%0d scale=%0d wave=%0d",
                 ctrl, k_act, scale, wave);

        // 编辑到超过 2047：进编辑 -> 光标左移 3 次到千位 -> 上键两次
        repeat (15) @(posedge clk); #1;
        qm; ql; ql; ql;
        qu; qu;
        $display("edit big    : k_edit=%0d cursor=%0d (expect 2047)", k_edit, cursor);
        qd;
        $display("confirm big : k_act=%0d (expect 2047)", k_act);

        // ---------------- ctrl=3：AM 调制度 ----------------
        qm; qm; qm;                        // 0 -> 1 -> 2 -> 3
        $display("mid x3      : ctrl=%0d am=%b m_act=%0d m_set=%0d (expect 3/1/5/5)",
                 ctrl, am_en, m_act, m_set);

        qr; qr;                            // +0.2 两次 -> 7
        $display("right x2    : m_set=%0d (expect 7 = 1.4)", m_set);

        ql; ql; ql; ql; ql; ql; ql; ql; ql; ql; ql;   // 一直减到 0
        $display("left x11    : m_set=%0d (expect 0, clamped)", m_set);

        qd;                                // 确认（ctrl=3 下键=确认）
        $display("down=confirm: ctrl=%0d m_act=%0d (expect 3/0)", ctrl, m_act);

        // ---------------- ctrl=4：FM 中心频率 / 频偏 ----------------
        qm;                                // 3 -> 4
        $display("mid x1      : ctrl=%0d fm=%b sub=%0d kc=%0d pct=%0d",
                 ctrl, fm_en, sub, kc_act, pct_act);

        qr;                                // sub=0：中心频率 +10（1024 已到上限，保持）
        $display("right K     : kc_set=%0d (expect 1024)", kc_set);
        ql;
        $display("left  K     : kc_set=%0d (expect 1014)", kc_set);

        qu;                                // 切到 sub=1（频偏）
        $display("up -> sub   : sub=%0d pct_set=%0d", sub, pct_set);
        qr;
        $display("right pct   : pct_set=%0d (expect 3)", pct_set);
        qd;
        $display("down=confirm: ctrl=%0d kc_act=%0d pct_act=%0d",
                 ctrl, kc_act, pct_act);
        qm;
        $display("mid -> 0    : ctrl=%0d", ctrl);

        $display("K_CTRL TEST DONE");
        $finish;
    end

endmodule
