library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debounce is
    generic (
        CLK_FREQ     : natural := 50_000_000; -- Clock 50 MHz
        DEBOUNCE_MS  : natural := 20          -- Tempo de estabilização (20ms)
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        btn_in   : in  std_logic; -- Sinal "sujo" do botão (já 0 ou 1)
        btn_out  : out std_logic  -- Sinal "limpo"
    );
end entity debounce;

architecture rtl of debounce is
    
    constant COUNTER_MAX : natural := (CLK_FREQ / 1000) * DEBOUNCE_MS;
    
    signal counter     : natural range 0 to COUNTER_MAX := 0;
    signal btn_out_reg : std_logic := '0';
    
    -- Sincronizadores para remover meta-estabilidade
    signal btn_in_sync1 : std_logic := '0';
    signal btn_in_sync2 : std_logic := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                btn_in_sync1 <= '0';
                btn_in_sync2 <= '0';
                btn_out_reg  <= '0';
                counter      <= 0;
            else
                -- Etapa 1: Sincronizar a entrada
                btn_in_sync1 <= btn_in;
                btn_in_sync2 <= btn_in_sync1;
                
                -- Etapa 2: Lógica do Debounce
                if btn_in_sync2 /= btn_out_reg then
                    -- A entrada (sincronizada) é diferente da saída estável
                    -- Começa a contar
                    if counter < COUNTER_MAX then
                        counter <= counter + 1;
                    else
                        -- O tempo de 20ms passou e a entrada continuou
                        -- estável. Atualiza a saída.
                        btn_out_reg <= btn_in_sync2;
                        counter     <= 0; -- Reseta o contador
                    end if;
                else
                    -- A entrada é igual à saída, reseta o contador
                    counter <= 0;
                end if;
            end if;
        end if;
    end process;

    -- Saída final limpa
    btn_out <= btn_out_reg;
    
end architecture rtl;