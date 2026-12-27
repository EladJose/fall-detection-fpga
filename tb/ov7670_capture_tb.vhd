LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY tb_capture IS
END tb_capture;

ARCHITECTURE sim OF tb_capture IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst : STD_LOGIC := '1';
    SIGNAL href, vsync, pclk : STD_LOGIC := '0';
    SIGNAL frame_finished : STD_LOGIC;
BEGIN
    -- יצירת שעון מערכת
    clk <= NOT clk AFTER 5 ns;

    -- מודול ה-Capture שלכם לבדיקה
    UUT: ENTITY work.ov7670_capture
    PORT MAP(
        clk => clk, rst => rst, config_finished => '1', start => '1',
        ov7670_vsync => vsync, ov7670_href => href, ov7670_pclk => pclk,
        ov7670_data => x"AA", frame_finished_o => frame_finished
    );

    PROCESS BEGIN
        rst <= '1';
        WAIT FOR 100 ns;
        rst <= '0';
        WAIT FOR 100 ns;

        -- תחילת פריים (VSYNC)
        vsync <= '1'; WAIT FOR 200 ns; vsync <= '0'; WAIT FOR 200 ns;

        -- הדמיה של 480 שורות (HREF) כדי לוודא שמוני ה-Y מגיעים לסוף
        FOR line_idx IN 0 TO 479 LOOP
            href <= '1';
            FOR pixel_idx IN 0 TO 639 LOOP
                pclk <= '1'; WAIT FOR 10 ns; pclk <= '0'; WAIT FOR 10 ns;
            END LOOP;
            href <= '0';
            WAIT FOR 100 ns; -- זמן חלון סנכרון אופקי
        END LOOP;

        WAIT FOR 1000 ns;
        ASSERT FALSE REPORT "Simulation Finished" SEVERITY FAILURE;
    END PROCESS;
END sim;
