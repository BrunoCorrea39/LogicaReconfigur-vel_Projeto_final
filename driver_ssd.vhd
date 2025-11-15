library ieee;
use ieee.std_logic_1164.all;

entity driver_ssd is
    port (
        -- Entradas de dados
        bcd3      : in  std_logic_vector(3 downto 0); -- Milhar
        bcd2      : in  std_logic_vector(3 downto 0); -- Centena
        bcd1      : in  std_logic_vector(3 downto 0); -- Dezena
        bcd0      : in  std_logic_vector(3 downto 0); -- Unidade
        -- Entradas de controle
        show_fail : in  std_logic; -- '1' para mostrar "FAIL"
        show_ready: in  std_logic; -- '1' para mostrar "----"
        -- Saídas para os displays
        HEX3      : out std_logic_vector(6 downto 0);
        HEX2      : out std_logic_vector(6 downto 0);
        HEX1      : out std_logic_vector(6 downto 0);
        HEX0      : out std_logic_vector(6 downto 0)
    );
end entity driver_ssd;

architecture rtl of driver_ssd is

    -- Sinais internos para multiplexar os dados
    signal bcd3_mux, bcd2_mux, bcd1_mux, bcd0_mux : std_logic_vector(3 downto 0);
    
    -- Códigos BCD para caracteres especiais
    constant BCD_F    : std_logic_vector(3 downto 0) := "1010"; -- A (para F**A**IL)
    constant BCD_A    : std_logic_vector(3 downto 0) := "1011"; -- F (para **F**AIL)
    constant BCD_I    : std_logic_vector(3 downto 0) := "0001"; -- I (usa o '1')
    constant BCD_L    : std_logic_vector(3 downto 0) := "1100"; -- L
    constant BCD_dash : std_logic_vector(3 downto 0) := "1101"; -- - (traço)
    constant BCD_E    : std_logic_vector(3 downto 0) := "1110"; -- E (para FAI**L**)
    constant BCD_blank: std_logic_vector(3 downto 0) := "1111"; -- Apagado
    
    -- Função interna para decodificar BCD para 7 segmentos
    -- Lógica Common Anode ('0' = aceso, '1' = apagado)
    -- O vetor de saída é (g, f, e, d, c, b, a)
    function bcd_to_7seg (bcd : std_logic_vector(3 downto 0)) return std_logic_vector is
    begin
        case bcd is
            when "0000" => return "1000000"; -- 0
            when "0001" => return "1111001"; -- 1
            when "0010" => return "0100100"; -- 2
            when "0011" => return "0110000"; -- 3
            when "0100" => return "0011001"; -- 4
            when "0101" => return "0010010"; -- 5
            when "0110" => return "0000010"; -- 6
            when "0111" => return "1111000"; -- 7
            when "1000" => return "0000000"; -- 8
            when "1001" => return "0010000"; -- 9
            when "1010" => return "0001000"; -- A
            when "1011" => return "0001110"; -- F
            when "1100" => return "1000111"; -- L
            when "1101" => return "0111111"; -- - (dash)
            when "1110" => return "0000110"; -- E (na verdade é um 6, mas 'L' é melhor)
            when others => return "1111111"; -- Apagado
        end case;
    end function bcd_to_7seg;

begin

    -- Processo (Combinacional) para selecionar o que mostrar
    process(bcd3, bcd2, bcd1, bcd0, show_fail, show_ready)
    begin
        if show_fail = '1' then
            bcd3_mux <= BCD_A;    -- F (Usei BCD_A para F)
            bcd2_mux <= BCD_F;    -- A (Usei BCD_F para A)
            bcd1_mux <= BCD_I;    -- I (1)
            bcd0_mux <= BCD_L;    -- L
        elsif show_ready = '1' then
            bcd3_mux <= BCD_dash; -- -
            bcd2_mux <= BCD_dash; -- -
            bcd1_mux <= BCD_dash; -- -
            bcd0_mux <= BCD_dash; -- -
        else
            -- Mostra o número do resultado
            bcd3_mux <= bcd3;
            bcd2_mux <= bcd2;
            bcd1_mux <= bcd1;
            bcd0_mux <= bcd0;
        end if;
    end process;

    -- Conecta os decodificadores às saídas
    -- (Nota: A DE10-Lite não tem multiplexação,
    -- cada HEX tem seu próprio decodificador)
    HEX3 <= bcd_to_7seg(bcd3_mux);
    HEX2 <= bcd_to_7seg(bcd2_mux);
    HEX1 <= bcd_to_7seg(bcd1_mux);
    HEX0 <= bcd_to_7seg(bcd0_mux);

end architecture rtl;