LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.common_pkg.ALL;

ENTITY ov7670_capture IS
    PORT (
        clk : IN STD_LOGIC;
        rst : IN STD_LOGIC;
        config_finished : IN STD_LOGIC;

        ov7670_vsync : IN STD_LOGIC;
        ov7670_href : IN STD_LOGIC;
        ov7670_pclk : IN STD_LOGIC;
        ov7670_data : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        start : IN STD_LOGIC;
        frame_finished_o : OUT STD_LOGIC;

        regions_sum_o : OUT t_regions_sum;

        wea : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        dina : OUT STD_LOGIC_VECTOR(11 DOWNTO 0);
        addra : OUT STD_LOGIC_VECTOR(18 DOWNTO 0)
    );
END ov7670_capture;

ARCHITECTURE rtl OF ov7670_capture IS
    SIGNAL vsync_sync1, vsync_sync2, vsync_prev : STD_LOGIC := '0';
    SIGNAL href_sync1, href_sync2, href_prev : STD_LOGIC := '0';
    SIGNAL pclk_sync1, pclk_sync2, pclk_prev : STD_LOGIC := '0';
    SIGNAL data_sync1, data_sync2 : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');

    SIGNAL pclk_rising_edge : STD_LOGIC := '0';
    SIGNAL href_falling_edge : STD_LOGIC := '0';

    SIGNAL rgb_reg : STD_LOGIC_VECTOR(15 DOWNTO 8) := (OTHERS => '0');
    SIGNAL byte_flag : STD_LOGIC := '0';

    SIGNAL capture_active : STD_LOGIC := '0';

    SIGNAL pixel_x : INTEGER RANGE 0 TO 650 := 0;
    SIGNAL pixel_y : INTEGER RANGE 0 TO 500 := 0;
    SIGNAL wr_addr : UNSIGNED(18 DOWNTO 0) := (OTHERS => '0');

    SIGNAL block_sums : t_regions_sum := (OTHERS => (OTHERS => '0'));
    SIGNAL cnt_x : INTEGER RANGE 0 TO 79 := 0;
    SIGNAL cnt_y : INTEGER RANGE 0 TO 79 := 0;
    SIGNAL blk_x : INTEGER RANGE 0 TO 7 := 0;
    SIGNAL blk_y : INTEGER RANGE 0 TO 5 := 0;
BEGIN
    addra <= STD_LOGIC_VECTOR(wr_addr);

    pclk_rising_edge <= '1' WHEN pclk_prev = '0' AND pclk_sync2 = '1' ELSE '0';
    href_falling_edge <= '1' WHEN href_prev = '1' AND href_sync2 = '0' ELSE '0';

    PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF rst = '1' THEN
                vsync_sync1 <= '0'; vsync_sync2 <= '0'; vsync_prev <= '0';
                href_sync1 <= '0'; href_sync2 <= '0'; href_prev <= '0';
                pclk_sync1 <= '0'; pclk_sync2 <= '0'; pclk_prev <= '0';
                data_sync1 <= (OTHERS => '0'); data_sync2 <= (OTHERS => '0');
                byte_flag <= '0';
                capture_active <= '0';
                pixel_x <= 0;
                pixel_y <= 0;
                wr_addr <= (OTHERS => '0');
                block_sums <= (OTHERS => (OTHERS => '0'));
                cnt_x <= 0; blk_x <= 0; cnt_y <= 0; blk_y <= 0;
                wea <= "0";
                frame_finished_o <= '0';
            ELSE
                vsync_sync1 <= ov7670_vsync; vsync_sync2 <= vsync_sync1; vsync_prev <= vsync_sync2;
                href_sync1 <= ov7670_href;   href_sync2 <= href_sync1;   href_prev <= href_sync2;
                pclk_sync1 <= ov7670_pclk;   pclk_sync2 <= pclk_sync1;   pclk_prev <= pclk_sync2;
                data_sync1 <= ov7670_data;   data_sync2 <= data_sync1;

                wea <= "0";
                frame_finished_o <= '0';

                IF start = '1' THEN
                    capture_active <= '1';
                END IF;

                IF vsync_sync2 = '1' THEN
                    pixel_x <= 0;
                    pixel_y <= 0;
                    wr_addr <= (OTHERS => '0');
                    byte_flag <= '0';

                    IF vsync_prev = '0' THEN
                        frame_finished_o <= '1';
                        regions_sum_o <= block_sums; -- latch the finished frame before clearing
                        block_sums <= (OTHERS => (OTHERS => '0'));
                        cnt_x <= 0; cnt_y <= 0; blk_x <= 0; blk_y <= 0;
                    END IF;
                ELSE
                    IF pclk_rising_edge = '1' THEN
                        IF href_sync2 = '1' AND capture_active = '1' AND config_finished = '1' THEN
                            IF byte_flag = '0' THEN
                                rgb_reg(15 DOWNTO 8) <= data_sync2;
                                byte_flag <= '1';
                            ELSE
                                byte_flag <= '0';

                                IF pixel_x < 640 AND pixel_y < 480 THEN
                                    wea <= "1";
                                    dina <= rgb_reg(15 DOWNTO 12) & rgb_reg(10 DOWNTO 8) & data_sync2(7) & data_sync2(4 DOWNTO 1);
                                    wr_addr <= wr_addr + 1;

                                    block_sums(blk_y * 8 + blk_x) <= block_sums(blk_y * 8 + blk_x) + unsigned(rgb_reg(10 DOWNTO 8) & data_sync2(7));
                                    IF cnt_x = 79 THEN
                                        cnt_x <= 0;
                                        IF blk_x < 7 THEN blk_x <= blk_x + 1; ELSE blk_x <= 0; END IF;
                                    ELSE
                                        cnt_x <= cnt_x + 1;
                                    END IF;
                                END IF;

                                pixel_x <= pixel_x + 1;
                            END IF;
                        ELSE
                            byte_flag <= '0';
                            pixel_x <= 0;
                        END IF;
                    END IF;

                    IF href_falling_edge = '1' THEN
                        pixel_y <= pixel_y + 1;

                        cnt_x <= 0;
                        blk_x <= 0;
                        IF cnt_y = 79 THEN
                            cnt_y <= 0;
                            IF blk_y < 5 THEN blk_y <= blk_y + 1; ELSE blk_y <= 0; END IF;
                        ELSE
                            cnt_y <= cnt_y + 1;
                        END IF;
                    END IF;
                END IF;
            END IF;
        END IF;
    END PROCESS;
END ARCHITECTURE;
