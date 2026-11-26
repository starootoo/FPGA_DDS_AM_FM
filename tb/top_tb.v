`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// top_tb：要求 9 的整机流程（控制信号三态 / K 编辑 / 量程 / 复位）
//   sw=200，KEY_CNT/DDS_DIV/GATE_DIV/SCAN_DIV 全部缩小
//////////////////////////////////////////////////////////////////////////////////
module top_tb;
    reg clk = 0; always #5 clk = ~clk;

    reg [7:0] sw = 8'd200;
    reg ku=0, kd=0, kl=0, kr=0, kc=0;

    wire [7:0] dac_data;
    wire dac_ile, dac_csn, dac_wr1n, dac_wr2n, dac_xfern;
    wire [7:0] seg_l, seg_r;
    wire [3:0] en_l, en_r;
    wire [7:0] led;

    top #(.DDS_DIV(9'd2), .GATE_DIV(27'd200), .SCAN_DIV(16'd2), .KEY_CNT(18'd2)) dut(
        .clk(clk), .sw(sw), .key_up(ku), .key_down(kd),
        .key_left(kl), .key_right(kr), .key_center(kc),
        .dac_data(dac_data), .dac_ile(dac_ile), .dac_csn(dac_csn),
        .dac_wr1n(dac_wr1n), .dac_wr2n(dac_wr2n), .dac_xfern(dac_xfern),
        .seg_l(seg_l), .en_l(en_l), .seg_r(seg_r), .en_r(en_r), .led(led));

    task pk_mid;    begin kc=1; repeat(4) @(posedge clk); kc=0; repeat(4) @(posedge clk); end endtask
    task pk_up;     begin ku=1; repeat(4) @(posedge clk); ku=0; repeat(4) @(posedge clk); end endtask
    task pk_down;   begin kd=1; repeat(4) @(posedge clk); kd=0; repeat(4) @(posedge clk); end endtask
    task pk_left;   begin kl=1; repeat(4) @(posedge clk); kl=0; repeat(4) @(posedge clk); end endtask
    task pk_right;  begin kr=1; repeat(4) @(posedge clk); kr=0; repeat(4) @(posedge clk); end endtask

    task show(input [255:0] label);
        begin
            repeat (25) @(posedge clk); #5;   // 等时钟化 BCD 转换完成
            $display("%0s: %h%h%h%h %h%h%h%h led=%b (ctrl=%b wave=%b scale=%b)",
                label, dut.num7,dut.num6,dut.num5,dut.num4,
                dut.num3,dut.num2,dut.num1,dut.num0,
                led, led[7:5], led[2:0], led[4:3]);
        end
    endtask

    initial begin
        $display("--- top test (requirement 9) ---");
        repeat (6) @(posedge clk);
        show("power  sw=200");

        pk_left;  show("left -> wave1");
        pk_mid;   show("mid  -> edit ");
        pk_up;    show("up   -> +1   ");
        pk_down;  show("down -> confirm");

        pk_mid; pk_mid; show("mid x2 -> scale");
        pk_right; pk_right; show("right x2 -> scale x100");
        pk_down;  show("down -> reset");

        // ---------------- ctrl=3：AM 调制 ----------------
        pk_mid; pk_mid; pk_mid;
        show("AM ctrl=3 (m=1.0) ");
        pk_right; pk_right;
        show("m_set -> 1.4      ");
        pk_down;
        show("confirm m=1.4     ");

        begin : dac_stats
            integer i, mn, mx, amp, envmin, envmax;
            mn = 255; mx = 0;
            for (i = 0; i < 4000; i = i + 1) begin
                @(posedge clk); #3;
                if (dac_data < mn) mn = dac_data;
                if (dac_data > mx) mx = dac_data;
            end
            $display("AM dac range = %0d .. %0d", mn, mx);
        end

        // ---------------- ctrl=4：FM ----------------
        pk_mid;                           // 3 -> 4
        show("FM ctrl=4 (sub=0) ");
        pk_right; pk_right;
        show("K_c 200 -> 220    ");
        pk_up;
        show("sub=1 (pct=20)    ");
        pk_right; pk_right;
        show("pct 20 -> 40      ");
        pk_down;
        show("confirm pct=40    ");

        begin : fm_stats
            integer i, cyc, pmin, pmax, pcur;
            reg sig_d;
            cyc = 0; pmin = 9999; pmax = 0; sig_d = 0;
            for (i = 0; i < 4000; i = i + 1) begin
                @(posedge clk); #3;
                if (dut.phase[11] && !sig_d) begin          // 上过零：一个正弦周期结束
                    if (cyc > 0) begin
                        if (cyc < pmin) pmin = cyc;
                        if (cyc > pmax) pmax = cyc;
                    end
                    cyc = 0;
                end
                else cyc = cyc + 1;
                sig_d = dut.phase[11];
            end
            $display("FM period = %0d .. %0d clocks (K=220, 40%% -> expect ~27..62)", pmin, pmax);
        end

        $display("TOP TEST DONE");
        $finish;
    end
endmodule
