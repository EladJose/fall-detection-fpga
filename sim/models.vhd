-- Simple simulation models for the Xilinx IP cores and the camera setup block.
library ieee;
use ieee.std_logic_1164.all;
entity clk_wiz_0 is
    port (
        vga_pll, xclk_pll, locked : out std_logic;
        reset, clk_in1 : in std_logic
    );
end;
architecture sim of clk_wiz_0 is
begin
    vga_pll <= '0'; -- the display is not exercised here
    xclk_pll <= '0';
    locked <= '1';
end;

library ieee;
use ieee.std_logic_1164.all;
entity blk_mem_gen_0 is
    port (
        clka, ena, clkb, enb : in std_logic;
        wea : in std_logic_vector(0 downto 0);
        addra, addrb : in std_logic_vector(18 downto 0);
        dina : in std_logic_vector(11 downto 0);
        doutb : out std_logic_vector(11 downto 0)
    );
end;
architecture sim of blk_mem_gen_0 is
begin
    doutb <= (others => '0');
end;

library ieee;
use ieee.std_logic_1164.all;
entity ov7670_configuration is
    port (
        clk, rst, start : in std_logic;
        sda, scl : inout std_logic;
        done, ack_err, ov7670_reset, config_finished : out std_logic;
        reg_value : out std_logic_vector(7 downto 0)
    );
end;
architecture Behavioral of ov7670_configuration is
begin
    sda <= 'Z';
    scl <= 'Z';
    done <= '1';
    ack_err <= '0';
    ov7670_reset <= '1';
    config_finished <= '1';
    reg_value <= (others => '0');
end;
