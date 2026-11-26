`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: f_fact_tb
// Description: 1 秒闸门测频仿真（把 1s 缩短成 40 拍，便于仿真）
//   第 1 个窗口：sig 每 4 拍一个上升沿 -> 40 拍内数到 10
//   第 2 个窗口：sig 每 2 拍一个上升沿 -> 40 拍内数到 20
//   验证：窗口内计数、下降沿锁存、计数清零、频率翻倍时读数翻倍。
//   总时长约 1us。
//////////////////////////////////////////////////////////////////////////////////

module f_fact_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;               // 100MHz

    reg  rst       = 1'b1;
    reg  gate      = 1'b0;
    reg  gate_tick = 1'b0;
    reg  sel_fast  = 1'b0;              // 0=慢信号(周期4)，1=快信号(周期2)

    wire sig;
    wire [16:0] f_meas;

    // 用计数器产生两种频率的待测信号
    reg [1:0] sd = 2'd0;
    always @(posedge clk) sd <= sd + 1'b1;
    assign sig = sel_fast ? sd[0] : sd[1];

    f_fact dut (
        .clk      (clk),
        .rst      (rst),
        .gate     (gate),
        .gate_tick(gate_tick),
        .sig      (sig),
        .f_meas   (f_meas)
    );

    // 一个完整测量窗口：高 40 拍 -> 下降沿 -> 低 40 拍
    task measure(input fast);
        begin
            sel_fast = fast;
            @(posedge clk); #1;
            gate = 1'b1;                        // 窗口开始
            repeat (40) @(posedge clk);

            #1; gate = 1'b0;                    // 窗口结束
            @(posedge clk); #1;
            gate_tick = 1'b1;                   // 锁存 + 清零脉冲
            @(posedge clk); #1;
            gate_tick = 1'b0;

            $display("fast=%b  f_meas=%0d  (expect %0d)", fast, f_meas,
                     fast ? 20 : 10);

            repeat (10) @(posedge clk);          // 低电平保持期
        end
    endtask

    initial begin
        $display("--- f_fact test start ---");
        repeat (4) @(posedge clk);
        #1; rst = 1'b0;

        measure(1'b0);        // 慢信号：40 拍里 10 个周期
        measure(1'b1);        // 快信号：40 拍里 20 个周期
        measure(1'b0);        // 再测慢信号，验证能回落

        $display("F_FACT TEST DONE");
        $finish;
    end

endmodule
