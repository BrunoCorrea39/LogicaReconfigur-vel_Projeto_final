library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controle_jogo is
    port (
        clk                 : in  std_logic;
        reset               : in  std_logic;
        -- Entradas
        btn_start           : in  std_logic; -- Botão de Início (limpo)
        btn_react           : in  std_logic; -- Botão de Reação (limpo)
        lfsr_in             : in  std_logic_vector(11 downto 0); -- Valor aleatório
        count_in            : in  std_logic_vector(11 downto 0); -- Valor do contador (binário)
        clk_1ms_tick        : in  std_logic; -- Pulso de 1ms
        -- Saídas
        led_out             : out std_logic; -- LED de sinal
        contador_run_enable : out std_logic; -- Habilita contador_ms
        contador_reset_out  : out std_logic; -- Reseta contador_ms
        lfsr_enable_out     : out std_logic; -- Habilita lfsr
        ssd_show_fail       : out std_logic; -- Mostra "FAIL"
        ssd_show_ready      : out std_logic; -- Mostra "----"
        bcd3_out            : out std_logic_vector(3 downto 0); -- Dígitos BCD
        bcd2_out            : out std_logic_vector(3 downto 0);
        bcd1_out            : out std_logic_vector(3 downto 0);
        bcd0_out            : out std_logic_vector(3 downto 0)
    );
end entity controle_jogo;

architecture rtl of controle_jogo is

    -- Definição dos estados da FSM
    type state_type is (S_INICIO, S_ESPERA_ALEATORIA, S_SINALIZA, S_MEDINDO, S_RESULTADO, S_QUEIMADA);
    signal estado : state_type := S_INICIO;

    -- Sinais internos
    signal espera_counter : natural range 0 to 4095 := 0; -- Contador para a espera aleatória
    signal bcd3_sig, bcd2_sig, bcd1_sig, bcd0_sig : std_logic_vector(3 downto 0);

    -- Sinais para detecção de borda (pressionar o botão)
    signal btn_start_rise : std_logic := '0';
    signal btn_react_rise : std_logic := '0';
    signal btn_start_prev : std_logic := '0';
    signal btn_react_prev : std_logic := '0';

begin

    -- Processo para detectar a borda de subida (quando o botão é *pressionado*)
    process(clk)
    begin
        if rising_edge(clk) then
            btn_start_prev <= btn_start;
            btn_react_prev <= btn_react;
            
            if btn_start = '1' and btn_start_prev = '0' then
                btn_start_rise <= '1';
            else
                btn_start_rise <= '0';
            end if;
            
            if btn_react = '1' and btn_react_prev = '0' then
                btn_react_rise <= '1';
            else
                btn_react_rise <= '0';
            end if;
        end if;
    end process;


    -- Processo principal da FSM
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                estado <= S_INICIO;
            else
                case estado is
                
                    -- Estado 1: Pronto para Iniciar
                    when S_INICIO =>
                        led_out <= '0';
                        contador_run_enable <= '0';
                        contador_reset_out  <= '1'; -- Reseta o contador de tempo
                        lfsr_enable_out     <= '1'; -- Deixa o gerador aleatório rodando
                        ssd_show_fail       <= '0';
                        ssd_show_ready      <= '1'; -- Mostra "----"
                        
                        if btn_start_rise = '1' then
                            contador_reset_out <= '0';
                            -- Carrega o tempo de espera aleatório (em ms)
                            -- Adiciona um mínimo (ex: 500ms) para não ser instantâneo
                            espera_counter <= 500 + to_integer(unsigned(lfsr_in(10 downto 0))); -- 500 a 2547 ms
                            estado         <= S_ESPERA_ALEATORIA;
                        end if;

                    -- Estado 2: Esperando o tempo aleatório
                    when S_ESPERA_ALEATORIA =>
                        lfsr_enable_out <= '0'; -- Para o LFSR
                        ssd_show_ready  <= '0'; -- Apaga o display
                        
                        if btn_react_rise = '1' then -- "Queimada!"
                            estado <= S_QUEIMADA;
                        elsif clk_1ms_tick = '1' then -- Decrementa a cada 1ms
                            if espera_counter > 0 then
                                espera_counter <= espera_counter - 1;
                            else
                                estado <= S_SINALIZA; -- Tempo acabou!
                            end if;
                        end if;

                    -- Estado 3: Sinaliza e começa a contar
                    when S_SINALIZA =>
                        led_out <= '1';             -- Acende o LED
                        contador_run_enable <= '1'; -- Começa a contar!
                        estado <= S_MEDINDO;

                    -- Estado 4: Medindo o tempo de reação
                    when S_MEDINDO =>
                        if btn_react_rise = '1' then
                            contador_run_enable <= '0'; -- Para de contar
                            led_out <= '0';             -- Apaga o LED
                            estado  <= S_RESULTADO;
                        end if;

                    -- Estado 5: Mostra o resultado
                    when S_RESULTADO =>
                        -- Fica aqui mostrando o tempo congelado
                        if btn_start_rise = '1' then -- Se apertar START
                            estado <= S_INICIO;     -- Volta ao início
                        end if;

                    -- Estado 6: "Queimada"
                    when S_QUEIMADA =>
                        ssd_show_fail <= '1'; -- Mostra "FAIL"
                        if btn_start_rise = '1' then -- Se apertar START
                            estado <= S_INICIO;     -- Volta ao início
                        end if;
                        
                end case;
            end if;
        end if;
    end process;


    -- Processo Combinacional: Conversor Binário para BCD (Double Dabble)
    -- Converte o 'count_in' (0-4095) em 4 dígitos BCD
    process(count_in)
        variable bcd_reg : std_logic_vector(27 downto 0); -- 16 bits BCD + 12 bits Binário
    begin
        bcd_reg := (others => '0');
        bcd_reg(11 downto 0) := count_in; -- Inicializa com o valor binário

        for i in 0 to 11 loop -- Repete 12 vezes (tamanho do binário)
            -- 1. Verifica cada dígito BCD e soma 3 se for >= 5
            if bcd_reg(15 downto 12) > "0100" then
                bcd_reg(15 downto 12) := std_logic_vector(unsigned(bcd_reg(15 downto 12)) + 3);
            end if;
            if bcd_reg(19 downto 16) > "0100" then
                bcd_reg(19 downto 16) := std_logic_vector(unsigned(bcd_reg(19 downto 16)) + 3);
            end if;
            if bcd_reg(23 downto 20) > "0100" then
                bcd_reg(23 downto 20) := std_logic_vector(unsigned(bcd_reg(23 downto 20)) + 3);
            end if;
            if bcd_reg(27 downto 24) > "0100" then
                bcd_reg(27 downto 24) := std_logic_vector(unsigned(bcd_reg(27 downto 24)) + 3);
            end if;
            
            -- 2. Desloca 1 bit para a esquerda
            bcd_reg := bcd_reg(26 downto 0) & '0';
        end loop;

        -- Saída dos dígitos BCD
        bcd3_sig <= bcd_reg(27 downto 24);
        bcd2_sig <= bcd_reg(23 downto 20);
        bcd1_sig <= bcd_reg(19 downto 16);
        bcd0_sig <= bcd_reg(15 downto 12);
    end process;

    -- Processo Combinacional: Saída para os SSDs
    -- Decide quais dígitos BCD enviar para o driver
    process(estado, bcd3_sig, bcd2_sig, bcd1_sig, bcd0_sig)
    begin
        -- Por padrão, não mostra nada (ou '0000')
        bcd3_out <= (others => '0');
        bcd2_out <= (others => '0');
        bcd1_out <= (others => '0');
        bcd0_out <= (others => '0');

        if estado = S_RESULTADO or estado = S_MEDINDO then
            -- Mostra o resultado da conversão BCD
            bcd3_out <= bcd3_sig;
            bcd2_out <= bcd2_sig;
            bcd1_out <= bcd1_sig;
            bcd0_out <= bcd0_sig;
        end if;
        -- Nota: Os sinais 'ssd_show_fail' e 'ssd_show_ready'
        -- têm prioridade sobre estes no módulo driver_ssd.
    end process;

end architecture rtl;