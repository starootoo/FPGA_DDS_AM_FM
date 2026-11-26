`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: accumulate_tb
// Description: 12 位相位累加器仿真
//   为了波形清楚，en_dds 每 4 拍给一次（而不是真实的每 500 拍），
//   这样每个相位台阶宽 40ns，放大看就是清晰的阶梯。
//   测试顺序：
//     1) K=1   走 12 步 -> 相位 0,1,2 ... 12
//     2) K=5   走 12 步 -> 每步 +5，相位到 72
//     3) 复位       -> 相位回 0
//     4) K=200 走到溢出 -> 观察回绕（4096 取模）
//     5) K=0   走 4 步  -> 相位保持不变
//   总时长约 2us。
//////////////////////////////////////////////////////////////////////////////////

module accumulate_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;              // 100MHz，周期 10ns

    reg         rst = 1'b1;
    reg         en  = 1'b0;
    reg  [10:0] k   = 11'd1;
    wire [11:0] phase;

    accumulate dut (
        .clk    (clk),
        .rst    (rst),
        .en_dds (en),
        .k      (k),
        .phase  (phase)
    );

    // ---------- 模拟 en_dds：每 4 拍产生一个单拍使能 ----------
    reg [1:0] div = 2'd0;
    always @(posedge clk) begin
        if (div == 2'd3) begin
            div <= 2'd0;
            en  <= 1'b1;
        end
        else begin
            div <= div + 1'b1;
            en  <= 1'b0;
        end
    end

    // ---------- 统计：使能次数、回绕次数 ----------
    integer n_en  = 0;                 // 累计使能拍数
    integer wraps = 0;                 // 相位溢出（回绕）次数
    wire [12:0] sum = {1'b0, phase} + {5'b0, k};   // 13 位和，sum[12] 就是溢出

    always @(posedge clk) begin
        if (en && !rst) begin
            n_en = n_en + 1;
            if (sum[12]) wraps = wraps + 1;        // 这一拍加完会溢出
        end
    end

    initial begin
        $display("--- accumulate test start ---");

        // 复位 2 拍后释放
        repeat (2) @(posedge clk);
        #1; rst = 1'b0;

        // 1) K=1：12 个使能拍，相位应等于 12
        wait (n_en == 12); #1;
        $display("K=1   , after 12 steps  phase = %0d (expect 12)", phase);

        // 2) K=5：再走 12 步，相位应 12 + 60 = 72
        k = 8'd5;
        wait (n_en == 24); #1;
        $display("K=5   , after 12 steps  phase = %0d (expect 72)", phase);

        // 3) 复位：相位应立刻回 0
        rst = 1'b1;
        @(posedge clk); #1;
        rst = 1'b0;
        $display("reset -> phase = %0d (expect 0)", phase);

        // 4) K=200：走 21 步 -> 21*200=4200，超过 4096 一次 -> 回绕成 104
        k = 8'd200;
        wait (wraps == 1); #1;
        $display("K=200 , one wrap at phase = %0d (expect 104)", phase);

        // 5) K=0：走 4 步，相位应保持不变
        k = 8'd0;
        wait (n_en == 49); #1;
        $display("K=0   , phase = %0d (expect unchanged)", phase);

        $display("--- accumulate check ---");
        $display("total en pulses = %0d, wraps = %0d (expect 1)", n_en, wraps);
        $display("ACCUMULATE TEST DONE");
        $finish;
    end

endmodule
