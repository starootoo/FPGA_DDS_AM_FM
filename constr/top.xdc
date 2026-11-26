# ==============================================================================
# DDS 顶层引脚约束（EGO1 / XC7A35T-1CSG324C）
# 引脚依据：任务要求 PDF 的管脚分配表 + 阶段任务已验证的约束
# 端口与 top.v 一一对应，大小写敏感
# ==============================================================================

# ---------------- 系统时钟 ----------------
set_property PACKAGE_PIN P17 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

# ---------------- 8 个拨码开关（频率控制字 K） ----------------
# sw[0] = SW0（最右，K 的最低有效位）；sw[7] = SW7（最左）
# 拨在上方 = 高电平 = 1
set_property PACKAGE_PIN R1 [get_ports {sw[0]}]
set_property PACKAGE_PIN N4 [get_ports {sw[1]}]
set_property PACKAGE_PIN M4 [get_ports {sw[2]}]
set_property PACKAGE_PIN R2 [get_ports {sw[3]}]
set_property PACKAGE_PIN P2 [get_ports {sw[4]}]
set_property PACKAGE_PIN P3 [get_ports {sw[5]}]
set_property PACKAGE_PIN P4 [get_ports {sw[6]}]
set_property PACKAGE_PIN P5 [get_ports {sw[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[*]}]

# ---------------- 5 个按键（按下为高电平） ----------------
# 中键=控制信号切换，上=界面/确定，下=复位/加一，左/右=波形·光标·量程
set_property PACKAGE_PIN U4  [get_ports key_up]
set_property PACKAGE_PIN R17 [get_ports key_down]
set_property PACKAGE_PIN V1  [get_ports key_left]
set_property PACKAGE_PIN R11 [get_ports key_right]
set_property PACKAGE_PIN R15 [get_ports key_center]
set_property IOSTANDARD LVCMOS33 [get_ports {key_up key_down key_left key_right key_center}]

# ---------------- 8 个 LED（左侧 D2_0~D2_7，高电平亮） ----------------
# led[2:0] = 波形号    led[4:3] = 量程档
# led[7:5] = ctrl（0 波形 / 1 编辑 / 2 量程 / 3 AM / 4 FM，最左三颗）
set_property PACKAGE_PIN K2 [get_ports {led[0]}]
set_property PACKAGE_PIN J2 [get_ports {led[1]}]
set_property PACKAGE_PIN J3 [get_ports {led[2]}]
set_property PACKAGE_PIN H4 [get_ports {led[3]}]
set_property PACKAGE_PIN J4 [get_ports {led[4]}]
set_property PACKAGE_PIN G3 [get_ports {led[5]}]
set_property PACKAGE_PIN G4 [get_ports {led[6]}]
set_property PACKAGE_PIN F6 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]

# ---------------- DAC0832（8 位数据 + 4 个控制脚） ----------------
# 直通模式：BYTE2(ILE)=1，CS#/WR1#/WR2#/XFER#=0（由 top.v 的 assign 给常量）
set_property PACKAGE_PIN T8 [get_ports {dac_data[0]}]
set_property PACKAGE_PIN R8 [get_ports {dac_data[1]}]
set_property PACKAGE_PIN T6 [get_ports {dac_data[2]}]
set_property PACKAGE_PIN R7 [get_ports {dac_data[3]}]
set_property PACKAGE_PIN U6 [get_ports {dac_data[4]}]
set_property PACKAGE_PIN U7 [get_ports {dac_data[5]}]
set_property PACKAGE_PIN V9 [get_ports {dac_data[6]}]
set_property PACKAGE_PIN U9 [get_ports {dac_data[7]}]
set_property PACKAGE_PIN R5 [get_ports dac_ile]
set_property PACKAGE_PIN N6 [get_ports dac_csn]
set_property PACKAGE_PIN V6 [get_ports dac_wr1n]
set_property PACKAGE_PIN R6 [get_ports dac_wr2n]
set_property PACKAGE_PIN V7 [get_ports dac_xfern]
set_property IOSTANDARD LVCMOS33 [get_ports {dac_data[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {dac_ile dac_csn dac_wr1n dac_wr2n dac_xfern}]

# ---------------- 8 位数码管（左右两组各 4 片） ----------------
# 段码：seg[7]=dp, seg[6]=a … seg[0]=g；位码高有效
set_property PACKAGE_PIN D5 [get_ports {seg_l[7]}]
set_property PACKAGE_PIN B4 [get_ports {seg_l[6]}]
set_property PACKAGE_PIN A4 [get_ports {seg_l[5]}]
set_property PACKAGE_PIN A3 [get_ports {seg_l[4]}]
set_property PACKAGE_PIN B1 [get_ports {seg_l[3]}]
set_property PACKAGE_PIN A1 [get_ports {seg_l[2]}]
set_property PACKAGE_PIN B3 [get_ports {seg_l[1]}]
set_property PACKAGE_PIN B2 [get_ports {seg_l[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_l[*]}]

set_property PACKAGE_PIN G2 [get_ports {en_l[3]}]
set_property PACKAGE_PIN C2 [get_ports {en_l[2]}]
set_property PACKAGE_PIN C1 [get_ports {en_l[1]}]
set_property PACKAGE_PIN H1 [get_ports {en_l[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {en_l[*]}]

set_property PACKAGE_PIN H2 [get_ports {seg_r[7]}]
set_property PACKAGE_PIN D4 [get_ports {seg_r[6]}]
set_property PACKAGE_PIN E3 [get_ports {seg_r[5]}]
set_property PACKAGE_PIN D3 [get_ports {seg_r[4]}]
set_property PACKAGE_PIN F4 [get_ports {seg_r[3]}]
set_property PACKAGE_PIN F3 [get_ports {seg_r[2]}]
set_property PACKAGE_PIN E2 [get_ports {seg_r[1]}]
set_property PACKAGE_PIN D2 [get_ports {seg_r[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_r[*]}]

set_property PACKAGE_PIN G1 [get_ports {en_r[3]}]
set_property PACKAGE_PIN F1 [get_ports {en_r[2]}]
set_property PACKAGE_PIN E1 [get_ports {en_r[1]}]
set_property PACKAGE_PIN G6 [get_ports {en_r[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {en_r[*]}]

# ---------------- 时钟与配置电压 ----------------
create_clock -period 10.000 -name sys_clk [get_ports clk]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
