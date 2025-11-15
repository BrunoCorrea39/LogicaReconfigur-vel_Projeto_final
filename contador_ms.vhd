library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity contador_ms is
    port (
        clk        : in  std_logic; -- Clock 50MHz
        reset      : in  std_logic; -- Reset (da FSM)
        clk_enable : in  std_logic; -- Pulso de 1ms (do divisor_clock)
        run_enable : in  std_logic; -- '1' para contar (da FSM)
        count_out  : out std_logic_vector(11 downto 0) -- 0 a 4095
    );
end entity contador_ms;

architecture rtl of contador_ms is
    signal counter_reg : natural range 0 to 4095 := 0;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                counter_reg <= 0;
            elsif clk_enable = '1' and run_enable = '1' then
                -- Só incrementa se for habilitado E se receber o pulso de 1ms
                if counter_reg < 4095 then
                    counter_reg <= counter_reg + 1;
                end if;
                -- Se for 4095, ele "trava" no máximo
            end if;
        end if;
    end process;

    -- Converte o natural para std_logic_vector
    count_out <= std_logic_vector(to_unsigned(counter_reg, 12));
    
end architecture rtl;