LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.common_pkg.ALL;

ENTITY vga_controller IS
    PORT (
        clk : IN STD_LOGIC;
        rst : IN STD_LOGIC;
        pxl_clk : IN STD_LOGIC;
        VGA_HS_O : OUT STD_LOGIC;
        VGA_VS_O : OUT STD_LOGIC;
        VGA_R : OUT STD_LOGIC_VECTOR (3 DOWNTO 0);
        VGA_B : OUT STD_LOGIC_VECTOR (3 DOWNTO 0);
        VGA_G : OUT STD_LOGIC_VECTOR (3 DOWNTO 0);
        start : IN STD_LOGIC;

        grid_states : IN t_grid_state;
        fall_alarm : IN STD_LOGIC;

        addrb : OUT STD_LOGIC_VECTOR(18 DOWNTO 0);
        doutb : IN STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
END vga_controller;

ARCHITECTURE rtl OF vga_controller IS
    SIGNAL h_cnt : NATURAL RANGE 0 TO 800 := 0;
    SIGNAL v_cnt : NATURAL RANGE 0 TO 525 := 0;
    SIGNAL in_display_area : STD_LOGIC := '0';

    SIGNAL local_x : INTEGER RANGE 0 TO 79 := 0;
    SIGNAL local_y : INTEGER RANGE 0 TO 79 := 0;
    SIGNAL blk_x   : INTEGER RANGE 0 TO 7 := 0;
    SIGNAL blk_y   : INTEGER RANGE 0 TO 5 := 0;

    -- החלפנו את הכפל במונה פשוט ומהיר
    SIGNAL addr_cnt : UNSIGNED(18 DOWNTO 0) := (OTHERS => '0');

    -- אוגרי סנכרון לפתרון תקיעת התזמונים של Vivado
    SIGNAL grid_states_sync : t_grid_state;
    SIGNAL fall_alarm_sync : STD_LOGIC := '0';
BEGIN
    addrb <= std_logic_vector(addr_cnt);

    PROCESS (pxl_clk)
        VARIABLE idx : INTEGER RANGE 0 TO 47;
    BEGIN
        IF rising_edge(pxl_clk) THEN
            -- סנכרון מידע מהמעבד הראשי (100MHz) לשעון ה-VGA (25MHz)
            -- חותך את המסלול הקומבינטורי ומונע מ-Vivado להיתקע על תזמונים!
            grid_states_sync <= grid_states;
            fall_alarm_sync <= fall_alarm;

            -- === 1. ניהול סורקי המסך וקידום המונים ===
            IF h_cnt = 799 THEN
                h_cnt <= 0;
                local_x <= 0;
                blk_x <= 0;

                IF v_cnt = 524 THEN
                    v_cnt <= 0;
                    local_y <= 0;
                    blk_y <= 0;
                    addr_cnt <= (OTHERS => '0'); -- איפוס כתובת הזיכרון בתחילת מסך
                ELSE
                    v_cnt <= v_cnt + 1;
                    IF v_cnt < 479 THEN
                        IF local_y = 79 THEN
                            local_y <= 0;
                            blk_y <= blk_y + 1;
                        ELSE
                            local_y <= local_y + 1;
                        END IF;
                    END IF;
                END IF;
            ELSE
                h_cnt <= h_cnt + 1;
                IF h_cnt < 640 AND v_cnt < 480 THEN
                    -- קידום כתובת הזיכרון בפעולת חיבור קלה (0 עומס סינתזה)
                    addr_cnt <= addr_cnt + 1;

                    IF local_x = 79 THEN
                        local_x <= 0;
                        blk_x <= blk_x + 1;
                    ELSE
                        local_x <= local_x + 1;
                    END IF;
                END IF;
            END IF;

            -- === 2. סינכרון ===
            IF h_cnt >= 656 AND h_cnt < 752 THEN VGA_HS_O <= '0'; ELSE VGA_HS_O <= '1'; END IF;
            IF v_cnt >= 490 AND v_cnt < 492 THEN VGA_VS_O <= '0'; ELSE VGA_VS_O <= '1'; END IF;

            -- === 3. אזור תצוגה ===
            IF h_cnt < 640 AND v_cnt < 480 THEN
                in_display_area <= '1';
            ELSE
                in_display_area <= '0';
            END IF;

            -- === 4. צביעת המסך ויצירת מסגרות פנימיות ===
            IF in_display_area = '1' THEN
                idx := blk_y * 8 + blk_x;

                IF (local_x < 2) OR (local_x > 77) OR (local_y < 2) OR (local_y > 77) THEN
                    IF fall_alarm_sync = '1' THEN
                        VGA_R <= "1111"; VGA_G <= "0000"; VGA_B <= "0000";
                    ELSE
                        VGA_R <= "0000"; VGA_G <= "0000"; VGA_B <= "0000";
                    END IF;

                ELSIF (local_x < 5) OR (local_x > 74) OR (local_y < 5) OR (local_y > 74) THEN
                    CASE grid_states_sync(idx) IS
                        WHEN 2 =>      VGA_R <= "1111"; VGA_G <= "0000"; VGA_B <= "0000";
                        WHEN 1 =>      VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "0000";
                        WHEN OTHERS => VGA_R <= "0000"; VGA_G <= "1111"; VGA_B <= "0000";
                    END CASE;

                ELSE
                    VGA_R <= doutb(11 DOWNTO 8);
                    VGA_G <= doutb(7 DOWNTO 4);
                    VGA_B <= doutb(3 DOWNTO 0);
                END IF;
            ELSE
                VGA_R <= "0000"; VGA_G <= "0000"; VGA_B <= "0000";
            END IF;
        END IF;
    END PROCESS;
END rtl;
