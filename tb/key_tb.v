`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: key_tb
// Description: key_eight（8 拨码开关）与 key_five（5 按键消抖）仿真
//   1) key_eight：开关变化后，k 应在 2 拍之后跟上（验证"两级同步"）
//   2) key_five ：CNT 改小为 20（0.2us），每个键先抖 4 次再稳定 400ns
//                 -> 抖动被滤掉，稳定后各出 1 个单拍脉冲
//   总时长约 3.5us，5 个按键脉冲在波形上依次错开。
//////////////////////////////////////////////////////////////////////////////////

module key_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;              // 100MHz，周期 10ns

    // ---------------- key_eight 部分 ----------------
    reg  [7:0] sw   = 8'h00;
    wire [7:0] k;

    key_eight u_eight (
        .clk(clk),
        .sw (sw),
        .k  (k)
    );

    // ---------------- key_five 部分 ----------------
    reg  key_up     = 1'b0;
    reg  key_down   = 1'b0;
    reg  key_left   = 1'b0;
    reg  key_right  = 1'b0;
    reg  key_center = 1'b0;
    wire [4:0] press;

    key_five #(.CNT(18'd20)) u_five (
        .clk       (clk),
        .key_up    (key_up),
        .key_down  (key_down),
        .key_left  (key_left),
        .key_right (key_right),
        .key_center(key_center),
        .press     (press)
    );

    // 统计每个键的脉冲数
    integer n_press [0:4];

    integer b;
    initial begin
        for (b = 0; b < 5; b = b + 1) n_press[b] = 0;
    end

    always @(posedge clk) begin
        for (b = 0; b < 5; b = b + 1) begin
            if (press[b]) begin
                n_press[b] = n_press[b] + 1;
                $display("t=%0.0f ns  press[%0d] pulse", $realtime, b);
            end
        end
    end

    // 一个按键：抖 4 次（每次 10ns，短于判稳 200ns -> 应被滤掉），再保持高
    task press_up;
        begin
            key_up = 1'b1; #10; key_up = 1'b0; #10;
            key_up = 1'b1; #10; key_up = 1'b0; #10;
            key_up = 1'b1;
        end
    endtask

    task release_up;
        begin
            key_up = 1'b0; #10; key_up = 1'b1; #10;
            key_up = 1'b0; #10; key_up = 1'b1; #10;
            key_up = 1'b0;
        end
    endtask

    task press_down;
        begin
            key_down = 1'b1; #10; key_down = 1'b0; #10;
            key_down = 1'b1; #10; key_down = 1'b0; #10;
            key_down = 1'b1;
        end
    endtask

    task release_down;
        begin
            key_down = 1'b0; #10; key_down = 1'b1; #10;
            key_down = 1'b0; #10; key_down = 1'b1; #10;
            key_down = 1'b0;
        end
    endtask

    task press_left;
        begin
            key_left = 1'b1; #10; key_left = 1'b0; #10;
            key_left = 1'b1; #10; key_left = 1'b0; #10;
            key_left = 1'b1;
        end
    endtask

    task release_left;
        begin
            key_left = 1'b0; #10; key_left = 1'b1; #10;
            key_left = 1'b0; #10; key_left = 1'b1; #10;
            key_left = 1'b0;
        end
    endtask

    task press_right;
        begin
            key_right = 1'b1; #10; key_right = 1'b0; #10;
            key_right = 1'b1; #10; key_right = 1'b0; #10;
            key_right = 1'b1;
        end
    endtask

    task release_right;
        begin
            key_right = 1'b0; #10; key_right = 1'b1; #10;
            key_right = 1'b0; #10; key_right = 1'b1; #10;
            key_right = 1'b0;
        end
    endtask

    task press_center;
        begin
            key_center = 1'b1; #10; key_center = 1'b0; #10;
            key_center = 1'b1; #10; key_center = 1'b0; #10;
            key_center = 1'b1;
        end
    endtask

    task release_center;
        begin
            key_center = 1'b0; #10; key_center = 1'b1; #10;
            key_center = 1'b0; #10; key_center = 1'b1; #10;
            key_center = 1'b0;
        end
    endtask

    initial begin
        $display("--- key test start ---");

        // ========== 1) 8 个拨码开关：只同步，不消抖 ==========
        #100;
        sw = 8'hA5;                 // 1010_0101
        repeat (3) @(posedge clk);  // 等 2 拍同步完成
        #2;
        $display("sw=10100101 -> k=%b (expect 10100101)", k);

        #200;
        sw = 8'h3C;                 // 0011_1100
        repeat (3) @(posedge clk);
        #2;
        $display("sw=00111100 -> k=%b (expect 00111100)", k);

        // ========== 2) 5 个按键：依次按下、保持、松开 ==========
        #300;
        press_up;     #400;  release_up;     #200;
        press_down;   #400;  release_down;   #200;
        press_left;   #400;  release_left;   #200;
        press_right;  #400;  release_right;  #200;
        press_center; #400;  release_center; #200;

        $display("--- key check ---");
        $display("press[4] up     = %0d (expect 1)", n_press[4]);
        $display("press[3] down   = %0d (expect 1)", n_press[3]);
        $display("press[2] left   = %0d (expect 1)", n_press[2]);
        $display("press[1] right  = %0d (expect 1)", n_press[1]);
        $display("press[0] center = %0d (expect 1)", n_press[0]);
        $display("KEY TEST DONE");
        $finish;
    end

endmodule
