LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.common_pkg.ALL;

ENTITY top IS
    PORT (
        clk : IN STD_LOGIC;
        reset : IN STD_LOGIC;
        scl : INOUT STD_LOGIC;
        sda : INOUT STD_LOGIC;
        ov7670_vsync : IN STD_LOGIC;
        ov7670_href : IN STD_LOGIC;
        ov7670_pclk : IN STD_LOGIC;
        ov7670_xclk : OUT STD_LOGIC;
        ov7670_data : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        btn : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        sw : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        led : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        ov7670_pwdn : OUT STD_LOGIC;
        ov7670_reset : OUT STD_LOGIC;
        VGA_HS_O : OUT STD_LOGIC;
        VGA_VS_O : OUT STD_LOGIC;
        VGA_R : OUT STD_LOGIC_VECTOR (3 DOWNTO 0);
        VGA_B : OUT STD_LOGIC_VECTOR (3 DOWNTO 0);
        VGA_G : OUT STD_LOGIC_VECTOR (3 DOWNTO 0)
    );
END top;

ARCHITECTURE rtl OF top IS
    SIGNAL current_sums : t_regions_sum;
    SIGNAL rst : STD_LOGIC := '1';
    SIGNAL edge : STD_LOGIC_VECTOR(1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL pxl_clk : STD_LOGIC := '0';
    SIGNAL config_finished : STD_LOGIC := '0';
    SIGNAL xclk_ov7670 : STD_LOGIC := '0';
    SIGNAL ena : STD_LOGIC := '1';
    SIGNAL wea : STD_LOGIC_VECTOR(0 DOWNTO 0) := (OTHERS => '0');
    SIGNAL addra : STD_LOGIC_VECTOR(18 DOWNTO 0) := (OTHERS => '0');
    SIGNAL dina : STD_LOGIC_VECTOR(11 DOWNTO 0) := (OTHERS => '0');
    SIGNAL enb : STD_LOGIC := '1';
    SIGNAL addrb : STD_LOGIC_VECTOR(18 DOWNTO 0) := (OTHERS => '0');
    SIGNAL doutb : STD_LOGIC_VECTOR(11 DOWNTO 0) := (OTHERS => '0');
    SIGNAL frame_finished : STD_LOGIC := '0';

    SIGNAL timer_cnt : INTEGER RANGE 0 TO 50000000 := 0;
    SIGNAL previous_sums : t_regions_sum := (OTHERS => (OTHERS => '0'));
    SIGNAL grid_states : t_grid_state := (OTHERS => 0);

    -- === משתנים לזיהוי הנפילה ולחישוב התנועה ===
    TYPE fall_fsm_state IS (IDLE, DETECTED_UPPER, DETECTED_LOWER, ALARM);
    SIGNAL fall_state : fall_fsm_state := IDLE;
    SIGNAL fall_timeout : INTEGER RANGE 0 TO 15 := 0;
    SIGNAL fall_alarm_sig : STD_LOGIC := '0';

    SIGNAL calc_active : STD_LOGIC := '0';
    SIGNAL calc_idx : INTEGER RANGE 0 TO 48 := 0;

    SIGNAL scan_active : STD_LOGIC := '0';
    SIGNAL scan_done   : STD_LOGIC := '0';
    SIGNAL scan_idx : INTEGER RANGE 0 TO 48 := 0;
    SIGNAL upper_count : INTEGER RANGE 0 TO 24 := 0;
    SIGNAL lower_count : INTEGER RANGE 0 TO 24 := 0;

    COMPONENT clk_wiz_0
        PORT (
          vga_pll : OUT std_logic;
          xclk_pll : OUT std_logic;
          reset : IN std_logic;
          locked : OUT std_logic;
          clk_in1 : IN std_logic
         );
    END COMPONENT;

    COMPONENT blk_mem_gen_0
      PORT (
        clka : IN STD_LOGIC;
        ena : IN STD_LOGIC;
        wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        addra : IN STD_LOGIC_VECTOR(18 DOWNTO 0);
        dina : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
        clkb : IN STD_LOGIC;
        enb : IN STD_LOGIC;
        addrb : IN STD_LOGIC_VECTOR(18 DOWNTO 0);
        doutb : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
      );
    END COMPONENT;

BEGIN
    ov7670_pwdn <= '0';
    led(0) <= fall_alarm_sig;
    led(1) <= config_finished;

    clk_generator: clk_wiz_0
           PORT MAP (
           vga_pll => pxl_clk,
           xclk_pll => xclk_ov7670,
           reset => '0',
           locked => OPEN,
           clk_in1 => clk
         );
    ov7670_xclk <= xclk_ov7670;

    ov7670_configuration : ENTITY work.ov7670_configuration(Behavioral)
        PORT MAP(
            clk => clk,
            rst => rst,
            sda => sda,
            scl => scl,
            ov7670_reset => ov7670_reset,
            start => edge(0),
            ack_err => OPEN,
            done => open,
            config_finished => config_finished,
            reg_value => open
        );

    frame_buffer: blk_mem_gen_0
      PORT MAP (
        clka => clk,
        ena => ena,
        wea => wea,
        addra => addra,
        dina => dina,
        clkb => pxl_clk,
        enb => enb,
        addrb => addrb,
        doutb => doutb
      );

    ov7670_capture : ENTITY work.ov7670_capture(rtl) PORT MAP(
        clk => clk,
        rst => rst,
        config_finished => config_finished,
        ov7670_vsync => ov7670_vsync,
        ov7670_href => ov7670_href,
        ov7670_pclk => ov7670_pclk,
        ov7670_data => ov7670_data,
        frame_finished_o => frame_finished,
        start => edge(1),
        regions_sum_o => current_sums,
        wea => wea,
        dina => dina,
        addra => addra
      );

    EDGE_DETECT : ENTITY work.debounce(Behavioral) PORT MAP(
        clk => clk,
        rest => rst,
        btn => btn,
        edge => edge
        );

    RET_DETECT : ENTITY work.debounce_rst(Behavioral) PORT MAP(
        clk => clk,
        btn => reset,
        edge => rst
        );

    vga_controller : ENTITY work.vga_controller(rtl)
        PORT MAP(
            clk => clk,
            rst => rst,
            pxl_clk => pxl_clk,
            start => sw(0),
            VGA_HS_O => VGA_HS_O,
            VGA_VS_O => VGA_VS_O,
            VGA_R => VGA_R,
            VGA_G => VGA_G,
            VGA_B => VGA_B,
            grid_states => grid_states,
            fall_alarm => fall_alarm_sig,
            addrb => addrb,
            doutb => doutb
        );

    -- === מנוע עיבוד תמונה וזיהוי נפילות מסונכרן (ללא לולאות FOR כבדות!) ===
    PROCESS (clk)
        VARIABLE diff : INTEGER;
        CONSTANT THRESH_LOW : INTEGER := 1000;
        CONSTANT THRESH_HIGH : INTEGER := 3000;
    BEGIN
        IF rising_edge(clk) THEN
            scan_done <= '0';

            -- 1. המתנה ל-30 פריימים (דגימת תנועה לאורך זמן)
            IF frame_finished = '1' THEN
                IF timer_cnt < 30 THEN
                    timer_cnt <= timer_cnt + 1;
                ELSE
                    timer_cnt <= 0;
                    calc_active <= '1';
                    calc_idx <= 0;
                END IF;
            END IF;

            -- 2. חישוב תנועה (בלוק אחד בכל מחזור שעון במקום 48 במקביל - מסנתז בשניות!)
            IF calc_active = '1' THEN
                IF calc_idx < 48 THEN
                    IF current_sums(calc_idx) > previous_sums(calc_idx) THEN
                        diff := to_integer(current_sums(calc_idx) - previous_sums(calc_idx));
                    ELSE
                        diff := to_integer(previous_sums(calc_idx) - current_sums(calc_idx));
                    END IF;

                    IF diff > THRESH_HIGH THEN
                        grid_states(calc_idx) <= 2;
                    ELSIF diff > THRESH_LOW THEN
                        grid_states(calc_idx) <= 1;
                    ELSE
                        grid_states(calc_idx) <= 0;
                    END IF;

                    previous_sums(calc_idx) <= current_sums(calc_idx);
                    calc_idx <= calc_idx + 1;
                ELSE
                    calc_active <= '0';
                    -- מיד כשמסיימים, מתחילים לסרוק את הרשת
                    scan_active <= '1';
                    scan_idx <= 0;
                    upper_count <= 0;
                    lower_count <= 0;
                END IF;
            END IF;

            -- 3. סריקת הרשת וחלוקה לחציון עליון ותחתון
            IF scan_active = '1' THEN
                IF scan_idx < 24 THEN
                    IF grid_states(scan_idx) = 2 THEN upper_count <= upper_count + 1; END IF;
                ELSIF scan_idx < 48 THEN
                    IF grid_states(scan_idx) = 2 THEN lower_count <= lower_count + 1; END IF;
                END IF;

                IF scan_idx = 47 THEN
                    scan_active <= '0';
                    scan_done <= '1'; -- הפעלת מכונת המצבים הסופית
                ELSE
                    scan_idx <= scan_idx + 1;
                END IF;
            END IF;

            -- 4. מכונת המצבים לזיהוי הנפילה היוריסטית
            IF scan_done = '1' THEN
                CASE fall_state IS
                    WHEN IDLE =>
                        fall_alarm_sig <= '0';
                        IF upper_count >= 3 THEN
                            fall_state <= DETECTED_UPPER;
                            fall_timeout <= 0;
                        END IF;

                    WHEN DETECTED_UPPER =>
                        fall_timeout <= fall_timeout + 1;
                        IF lower_count >= 3 AND upper_count < 2 THEN
                            fall_state <= DETECTED_LOWER;
                            fall_timeout <= 0;
                        ELSIF fall_timeout > 4 THEN
                            fall_state <= IDLE;
                        END IF;

                    WHEN DETECTED_LOWER =>
                        IF (upper_count + lower_count) < 2 THEN
                            fall_state <= ALARM;
                            fall_timeout <= 0;
                        ELSE
                            fall_timeout <= fall_timeout + 1;
                            IF fall_timeout > 6 THEN
                                fall_state <= IDLE;
                            END IF;
                        END IF;

                    WHEN ALARM =>
                        fall_alarm_sig <= '1';
                        fall_timeout <= fall_timeout + 1;
                        IF fall_timeout > 10 THEN
                            fall_alarm_sig <= '0';
                            fall_state <= IDLE;
                        END IF;
                END CASE;
            END IF;
        END IF;
    END PROCESS;
END ARCHITECTURE;
