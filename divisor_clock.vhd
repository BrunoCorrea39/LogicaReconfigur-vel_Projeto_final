library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity divisor_clock is
    generic (
        DIVISOR : natural := 50000 -- 50MHz / 50000 = 1kHz (1ms)
    );
    port (
        clk_in  : in  std_logic; -- Clock de 50MHz
        reset   : in  std_logic;
        clk_out : out std_logic  -- Pulso de 1 ciclo de clock
    );
end entity divisor_clock;

architecture rtl of divisor_clock is
    signal counter : natural range 0 to DIVISOR-1 := 0;
begin
    process(clk_in)
    begin
        if rising_edge(clk_in) then
            if reset = '1' then
                counter <= 0;
                clk_out <= '0';
            else
                if counter = DIVISOR-1 then
                    counter <= 0;
                    clk_out <= '1'; -- Gera o pulso
                else
                    counter <= counter + 1;
                    clk_out <= '0';
                end if;
            end if;
        end if;
    end process;
end architecture rtl;