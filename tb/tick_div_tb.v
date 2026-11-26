`timescale 1ns / 1ps
// tick_div 仿真：把分频参数缩小，才能在仿真里看到波形
module tick_div_tb;

    reg  clk = 1'b0;
    reg  rst = 1'b1;

    wire en_dds, gate, gate_tick;

    // 把 200kHz 分频改成 5 分频，把 1s 闸门改成 10 拍，仿真才跑得动
    tick_div #(
        .DDS_DIV (9'd5),
        .GATE_DIV(27'd10)
    ) dut (
        .clk      (clk),
        .rst      (rst),
        .en_dds   (en_dds),
        .gate     (gate),
        .gate_tick(gate_tick)
    );

    // 100MHz 时钟，周期 10ns
    always #5 clk = ~clk;

    integer n_en   = 0;   // en_dds 脉冲个数
    integer n_tick = 0;   // gate_tick 脉冲个数
    integer n_gate = 0;   // gate 高电平拍数

    always @(posedge clk) begin
        if (en_dds)   n_en   = n_en + 1;
        if (gate_tick) n_tick = n_tick + 1;
        if (gate)     n_gate = n_gate + 1;
    end

    initial begin
        // 复位 2 拍
        @(posedge clk); #2;
        rst = 1'b0;

        // 观察 200 拍 = 2us（相当于真实时间里的 2us，波形上很密但足够验证）
        repeat (200) @(posedge clk);
        #2;

        $display("--- tick_div check ---");
        $display("en_dds   pulses = %0d  (expect 40, 200/5)", n_en);
        $display("gate high cycles = %0d  (expect ~100, 一半时间)", n_gate);
        $display("gate_tick pulses = %0d  (expect ~9, 每 20 拍一个)", n_tick);
        $display("gate at end = %0d", gate);
        $display("TICK DIV DONE");
        $finish;
    end

endmodule
