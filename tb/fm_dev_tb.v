`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// fm_dev_tb：中心频率固定、频偏随三角基带变化
//   基带用 0~255 三角往返（每拍 ±2），覆盖完整基带幅度
//   检查：pct=0 时 K_t 恒定；pct=50% 时 K_t 在 K_c(1±50%) 内变化；小 K_c 时下界钳位 1
//////////////////////////////////////////////////////////////////////////////////
module fm_dev_tb;

    reg clk = 0; always #5 clk = ~clk;
    reg rst = 1;

    reg  [10:0] k_c = 11'd200;
    reg  [2:0]  pct = 3'd0;
    reg  [7:0]  base = 8'd0;

    wire [10:0] k_t;

    fm_dev dut(.clk(clk), .rst(rst), .k_c(k_c), .pct(pct), .base(base), .k_t(k_t));

    // 三角基带：0 -> 255 -> 0，每拍 2
    always @(posedge clk) begin
        if (base >= 8'd254) base <= 8'd0;
        else               base <= base + 8'd2;
    end

    integer i, mn, mx;

    task measure(input [10:0] kc, input [2:0] p, input [255:0] name);
        begin
            k_c = kc;
            pct = p;
            repeat (8) @(posedge clk);        // 等流水线
            mn = 2047; mx = 0;
            for (i = 0; i < 300; i = i + 1) begin
                @(posedge clk); #3;
                if (k_t < mn) mn = k_t;
                if (k_t > mx) mx = k_t;
            end
            $display("%0s K_c=%4d pct=%0d -> K_t %4d ~ %4d", name, kc, p, mn, mx);
        end
    endtask

    initial begin
        $display("--- fm_dev test start ---");
        rst = 1; repeat (5) @(posedge clk); #3; rst = 0;

        measure(11'd200, 3'd0, "no dev  ");
        measure(11'd200, 3'd1, "10%     ");
        measure(11'd200, 3'd3, "30%     ");
        measure(11'd200, 3'd5, "50%     ");
        measure(11'd20,  3'd5, "K_c=20  ");
        measure(11'd1024,3'd5, "K_c=1024");

        $display("FM_DEV TEST DONE");
        $finish;
    end

endmodule
