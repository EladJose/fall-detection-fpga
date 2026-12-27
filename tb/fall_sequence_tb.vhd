-- Feeds synthetic frames to the full design and checks the fall sequence:
-- motion in the upper half, then in the lower half, then stillness.
library ieee;
use ieee.std_logic_1164.all;
use std.env.all;

entity fall_sequence_tb is
end;

architecture sim of fall_sequence_tb is
    signal clk : std_logic := '0';
    signal vsync, href, pclk : std_logic := '0';
    signal data : std_logic_vector(7 downto 0) := x"00";
    signal scl, sda : std_logic;
    signal led : std_logic_vector(1 downto 0);
begin
    clk <= not clk after 5 ns;

    dut : entity work.top
        port map(
            clk => clk, reset => '1', scl => scl, sda => sda,
            ov7670_vsync => vsync, ov7670_href => href, ov7670_pclk => pclk,
            ov7670_xclk => open, ov7670_data => data,
            btn => "00", sw => "0", led => led,
            ov7670_pwdn => open, ov7670_reset => open,
            VGA_HS_O => open, VGA_VS_O => open,
            VGA_R => open, VGA_B => open, VGA_G => open
        );

    process
        alias rst is <<signal .fall_sequence_tb.dut.rst : std_logic>>;
        alias edge is <<signal .fall_sequence_tb.dut.edge : std_logic_vector(1 downto 0)>>;

        procedure pulse_vsync is
        begin
            vsync <= '1'; wait for 2 us;
            vsync <= '0'; wait for 1 us;
        end;

        -- 30 empty frames, then one full frame, which is the one compared
        procedure window(upper, lower : std_logic; expected_alarm : std_logic) is
        begin
            for i in 1 to 30 loop
                pulse_vsync;
            end loop;
            for y in 0 to 479 loop
                href <= '1';
                if y < 240 then data <= (others => upper); else data <= (others => lower); end if;
                wait for 20 ns;
                for x in 0 to 1279 loop
                    pclk <= '1'; wait for 20 ns;
                    pclk <= '0'; wait for 20 ns;
                end loop;
                href <= '0';
                for x in 0 to 3 loop -- pclk keeps running between lines
                    pclk <= '1'; wait for 20 ns;
                    pclk <= '0'; wait for 20 ns;
                end loop;
            end loop;
            pulse_vsync;
            assert led(0) = expected_alarm report "unexpected alarm value" severity failure;
        end;
    begin
        -- skip the button debounce time
        rst <= force '1'; edge <= force "10"; wait for 200 ns;
        rst <= force '0'; wait for 1 us;

        window('0', '0', '0'); -- quiet scene
        window('1', '0', '0'); -- motion in the upper half
        window('1', '1', '0'); -- motion in the lower half
        window('1', '1', '0'); -- stillness, FSM enters ALARM
        window('1', '1', '1'); -- alarm output is on
        report "PASS: alarm raised after the fall sequence";
        finish;
    end process;
end;
