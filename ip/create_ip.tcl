# Creates the two IP cores used by top.vhd. Run in an open Vivado project.
create_ip -name clk_wiz -vendor xilinx.com -library ip -version 6.0 -module_name clk_wiz_0
set_property -dict {
    CONFIG.PRIMITIVE PLL
    CONFIG.PRIM_SOURCE No_buffer
    CONFIG.NUM_OUT_CLKS 2
    CONFIG.CLKOUT2_USED true
    CONFIG.CLK_OUT1_PORT vga_pll
    CONFIG.CLK_OUT2_PORT xclk_pll
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 25
    CONFIG.CLKOUT2_REQUESTED_OUT_FREQ 24
} [get_ips clk_wiz_0]

create_ip -name blk_mem_gen -vendor xilinx.com -library ip -version 8.4 -module_name blk_mem_gen_0
set_property -dict {
    CONFIG.Memory_Type Simple_Dual_Port_RAM
    CONFIG.Write_Width_A 12
    CONFIG.Write_Depth_A 307200
    CONFIG.Operating_Mode_A NO_CHANGE
    CONFIG.Write_Width_B 12
    CONFIG.Read_Width_B 12
    CONFIG.Enable_B Use_ENB_Pin
    CONFIG.Register_PortB_Output_of_Memory_Primitives true
} [get_ips blk_mem_gen_0]
