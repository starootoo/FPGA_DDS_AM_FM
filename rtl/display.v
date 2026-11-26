`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: display
// Description: 8 位数码管动态扫描（左右两组同时扫，沿用阶段任务并做两点改动）
//
//   ① 段码表新增：4'hE -> 只点亮 g 段（8'h02），用于频率超量程时显示 "----"
//   ② 其余逻辑与阶段任务一致：
//      - 2kHz 扫描节拍（DIV=49999），4 步一循环，等效刷新 500Hz
//      - 左组扫 num7->num4，右组扫 num3->num0（num0 最右）
//      - point[i] 对应 num_i（1=点亮小数点）
//      - blank[i] 对应 num_i（1=该位消隐，位码给 0）
//
//   段码约定：seg[7]=dp, seg[6]=a, seg[5]=b, seg[4]=c, seg[3]=d, seg[2]=e, seg[1]=f, seg[0]=g
//////////////////////////////////////////////////////////////////////////////////

module display(
    input clk,                             // 100MHz 系统时钟
    input [3:0] num0, num1, num2, num3,    // 右 4 位，num0 最右
    input [3:0] num4, num5, num6, num7,    // 左 4 位，num7 最左
    input [7:0] point,                     // 小数点掩码，1=亮
    input [7:0] blank,                     // 消隐掩码，1=灭
    output reg [7:0] seg_l,                // 左 4 片段码
    output reg [3:0] en_l,                 // 左 4 位位码，高有效
    output reg [7:0] seg_r,                // 右 4 片段码
    output reg [3:0] en_r                  // 右 4 位位码，高有效
);

    parameter DIV = 16'd49999;             // 100MHz/50000 = 2kHz 扫描节拍

    reg [15:0] cnt = 16'd0;
    reg [1:0]  sel = 2'd0;                 // 扫描位置 0~3

    always @(posedge clk) begin
        if (cnt == DIV) begin
            cnt <= 16'd0;
            sel <= sel + 1'b1;
        end
        else begin
            cnt <= cnt + 1'b1;
        end
    end

    // 当前扫描位的数字 / 小数点 / 消隐
    reg [3:0] cur_l, cur_r;
    reg       dp_l,  dp_r;
    reg       blk_l, blk_r;

    always @(*) begin
        case (sel)
            2'd0: begin
                cur_l = num7; dp_l = point[7]; blk_l = blank[7];
                cur_r = num3; dp_r = point[3]; blk_r = blank[3];
            end
            2'd1: begin
                cur_l = num6; dp_l = point[6]; blk_l = blank[6];
                cur_r = num2; dp_r = point[2]; blk_r = blank[2];
            end
            2'd2: begin
                cur_l = num5; dp_l = point[5]; blk_l = blank[5];
                cur_r = num1; dp_r = point[1]; blk_r = blank[1];
            end
            default: begin
                cur_l = num4; dp_l = point[4]; blk_l = blank[4];
                cur_r = num0; dp_r = point[0]; blk_r = blank[0];
            end
        endcase
    end

    // 段码表（共阴、高有效）；4'hE 为自定义横线，只亮 g 段
    function [7:0] seg7;
        input [3:0] d;
        input       dp;
        begin
            case (d)
                4'd0: seg7 = 8'h7E;
                4'd1: seg7 = 8'h30;
                4'd2: seg7 = 8'h6D;
                4'd3: seg7 = 8'h79;
                4'd4: seg7 = 8'h33;
                4'd5: seg7 = 8'h5B;
                4'd6: seg7 = 8'h1F;
                4'd7: seg7 = 8'h70;
                4'd8: seg7 = 8'h7F;
                4'd9: seg7 = 8'h73;
                4'hE: seg7 = 8'h01;      // 横线：g 段（bit0）
                4'hF: seg7 = 8'h00;      // 全灭
                default: seg7 = 8'h00;
            endcase
            if (dp) seg7[7] = 1'b1;      // 叠加小数点
        end
    endfunction

    // 输出装配：位码高有效；消隐位位码给 0
    always @(*) begin
        en_l  = blk_l ? 4'b0000 : (4'b1000 >> sel);
        en_r  = blk_r ? 4'b0000 : (4'b1000 >> sel);
        seg_l = blk_l ? 8'h00 : seg7(cur_l, dp_l);
        seg_r = blk_r ? 8'h00 : seg7(cur_r, dp_r);
    end

endmodule
