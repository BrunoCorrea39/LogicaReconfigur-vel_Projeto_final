library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity lfsr is
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        enable   : in  std_logic; -- Habilita a geração
        data_out : out std_logic_vector(11 downto 0) -- Saída "aleatória"
    );
end entity lfsr;

architecture rtl of lfsr is
    -- Registrador interno do LFSR. DEVE ser inicializado com um valor != 0
    signal lfsr_reg : std_logic_vector(11 downto 0) := "101100101001";
begin

    process(clk)
        -- **A VARIÁVEL DEVE SER DECLARADA AQUI (ANTES DO 'BEGIN')**
        variable feedback : std_logic; 
    begin
        if rising_edge(clk) then
            if reset = '1' then
                lfsr_reg <= "101100101001"; -- Valor "semente"
            elsif enable = '1' then
                -- Taps para 12-bit: [12, 6, 4, 1] (índices 11, 5, 3, 0)
                
                -- **A DECLARAÇÃO FOI REMOVIDA DAQUI**
                feedback := lfsr_reg(11) xor lfsr_reg(5) xor lfsr_reg(3) xor lfsr_reg(0);
                
                -- Desloca para a esquerda e insere o novo bit
                lfsr_reg <= lfsr_reg(10 downto 0) & feedback;
            end if;
        end if;
    end process;

    data_out <= lfsr_reg;
    
end architecture rtl;