LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

ENTITY debounce_rst IS
    PORT (
        clk : IN STD_LOGIC;
        btn : IN STD_LOGIC;
        edge : OUT STD_LOGIC
        );

END debounce_rst;

ARCHITECTURE Behavioral OF debounce_rst IS
    SIGNAL c0, c1, c2 : STD_LOGIC := '0';
    CONSTANT DEBOUNCE_TIME : INTEGER := 500000; -- 5ms at 100MHz clock
    SIGNAL counter : INTEGER RANGE 0 TO DEBOUNCE_TIME := 0;
    SIGNAL btn_stable : STD_LOGIC;
BEGIN
    PROCESS (clk)
    BEGIN
       IF rising_edge(clk) THEN
            c0 <= btn;
            c1 <= c0;
            c2 <= c1;
            -- Check if button state changed
            IF c0 /= c1 THEN
                counter <= 0;
            ELSIF counter < DEBOUNCE_TIME THEN
                counter <= counter + 1;
            ELSE
                btn_stable <= c2;
            END IF;
        END IF;
    END PROCESS;

    -- Edge detection
    edge <= btn_stable AND NOT c1;
END Behavioral;
