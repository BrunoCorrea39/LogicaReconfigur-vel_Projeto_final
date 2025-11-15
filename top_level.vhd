library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Esta é a entidade principal do projeto
entity top_level is
    port (
        -- Clock e Botões
        CLOCK_50 : in  std_logic;
        KEY      : in  std_logic_vector(1 downto 0); -- KEY0 (React), KEY1 (Start/Reset)
        
        -- LEDs e SSDs
        LEDR     : out std_logic_vector(9 downto 0);
        HEX0     : out std_logic_vector(6 downto 0);
        HEX1     : out std_logic_vector(6 downto 0);
        HEX2     : out std_logic_vector(6 downto 0);
        HEX3     : out std_logic_vector(6 downto 0)
        -- HEX4 e HEX5 não são usados
    );
end entity top_level;

architecture rtl of top_level is

    -- Declaração dos componentes (os outros arquivos VHD)
    component debounce is
        port (
            clk      : in  std_logic;
            reset    : in  std_logic;
            btn_in   : in  std_logic;
            btn_out  : out std_logic
        );
    end component;
    
    component divisor_clock is
        generic ( DIVISOR : natural := 50000 ); -- 50MHz / 50000 = 1kHz (1ms)
        port (
            clk_in  : in  std_logic;
            reset   : in  std_logic;
            clk_out : out std_logic -- Pulso de 1 ciclo
        );
    end component;

    component lfsr is
        port (
            clk      : in  std_logic;
            reset    : in  std_logic;
            enable   : in  std_logic;
            data_out : out std_logic_vector(11 downto 0)
        );
    end component;

    component contador_ms is
        port (
            clk        : in  std_logic;
            reset      : in  std_logic;
            clk_enable : in  std_logic; -- Pulso de 1ms
            run_enable : in  std_logic; -- '1' para contar
            count_out  : out std_logic_vector(11 downto 0)
        );
    end component;

    component driver_ssd is
        port (
            bcd3      : in  std_logic_vector(3 downto 0);
            bcd2      : in  std_logic_vector(3 downto 0);
            bcd1      : in  std_logic_vector(3 downto 0);
            bcd0      : in  std_logic_vector(3 downto 0);
            show_fail : in  std_logic;
            show_ready: in  std_logic;
            HEX3      : out std_logic_vector(6 downto 0);
            HEX2      : out std_logic_vector(6 downto 0);
            HEX1      : out std_logic_vector(6 downto 0);
            HEX0      : out std_logic_vector(6 downto 0)
        );
    end component;

    component controle_jogo is
        port (
            clk                 : in  std_logic;
            reset               : in  std_logic;
            btn_start           : in  std_logic;
            btn_react           : in  std_logic;
            lfsr_in             : in  std_logic_vector(11 downto 0);
            count_in            : in  std_logic_vector(11 downto 0);
            clk_1ms_tick        : in  std_logic;
            led_out             : out std_logic;
            contador_run_enable : out std_logic;
            contador_reset_out  : out std_logic;
            lfsr_enable_out     : out std_logic;
            ssd_show_fail       : out std_logic;
            ssd_show_ready      : out std_logic;
            bcd3_out            : out std_logic_vector(3 downto 0);
            bcd2_out            : out std_logic_vector(3 downto 0);
            bcd1_out            : out std_logic_vector(3 downto 0);
            bcd0_out            : out std_logic_vector(3 downto 0)
        );
    end component;

    -- Sinais internos para conectar os módulos
    signal global_reset    : std_logic := '0'; -- Reset síncrono (não usado, FSM controla)
    signal btn_start_raw   : std_logic;
    signal btn_react_raw   : std_logic;
    signal btn_start_clean : std_logic;
    signal btn_react_clean : std_logic;
    
    signal clk_1ms_pulse   : std_logic;
    signal lfsr_output     : std_logic_vector(11 downto 0);
    signal count_output    : std_logic_vector(11 downto 0);
    
    signal s_led_out         : std_logic;
    signal s_contador_run    : std_logic;
    signal s_contador_reset  : std_logic;
    signal s_lfsr_enable     : std_logic;
    signal s_ssd_fail        : std_logic;
    signal s_ssd_ready       : std_logic;
    signal s_bcd3, s_bcd2, s_bcd1, s_bcd0 : std_logic_vector(3 downto 0);

begin

    -- Os botões KEY da DE10-Lite são ATIVO-BAIXO.
    -- Invertemos para que '1' signifique "pressionado".
    btn_react_raw <= not KEY(0); -- KEY0 = React
    btn_start_raw <= not KEY(1); -- KEY1 = Start/Reset
    
    -- 1. Debouncers para limpar o sinal dos botões
    debounce_start : component debounce
        port map (
            clk     => CLOCK_50,
            reset   => global_reset,
            btn_in  => btn_start_raw,
            btn_out => btn_start_clean
        );
        
    debounce_react : component debounce
        port map (
            clk     => CLOCK_50,
            reset   => global_reset,
            btn_in  => btn_react_raw,
            btn_out => btn_react_clean
        );

    -- 2. Divisor de Clock (gera pulso de 1ms)
    divisor_1ms : component divisor_clock
        generic map ( DIVISOR => 50000 ) -- 50MHz / 50000 = 1kHz (1ms)
        port map (
            clk_in  => CLOCK_50,
            reset   => global_reset,
            clk_out => clk_1ms_pulse
        );

    -- 3. Gerador Aleatório (LFSR)
    random_gen : component lfsr
        port map (
            clk      => CLOCK_50, -- Roda rápido para ser "aleatório"
            reset    => global_reset,
            enable   => s_lfsr_enable,
            data_out => lfsr_output
        );

    -- 4. Contador de Milissegundos
    timer_ms : component contador_ms
        port map (
            clk        => CLOCK_50,
            reset      => s_contador_reset,
            clk_enable => clk_1ms_pulse,  -- Habilitado pelo pulso de 1ms
            run_enable => s_contador_run,  -- Controlado pela FSM
            count_out  => count_output
        );

    -- 5. Cérebro do Jogo (FSM)
    game_fsm : component controle_jogo
        port map (
            clk                 => CLOCK_50,
            reset               => global_reset,
            btn_start           => btn_start_clean,
            btn_react           => btn_react_clean,
            lfsr_in             => lfsr_output,
            count_in            => count_output,
            clk_1ms_tick        => clk_1ms_pulse,
            led_out             => s_led_out,
            contador_run_enable => s_contador_run,
            contador_reset_out  => s_contador_reset,
            lfsr_enable_out     => s_lfsr_enable,
            ssd_show_fail       => s_ssd_fail,
            ssd_show_ready      => s_ssd_ready,
            bcd3_out            => s_bcd3,
            bcd2_out            => s_bcd2,
            bcd1_out            => s_bcd1,
            bcd0_out            => s_bcd0
        );

    -- 6. Driver dos Displays 7-Segmentos
    display_driver : component driver_ssd
        port map (
            bcd3       => s_bcd3,
            bcd2       => s_bcd2,
            bcd1       => s_bcd1,
            bcd0       => s_bcd0,
            show_fail  => s_ssd_fail,
            show_ready => s_ssd_ready,
            HEX3       => HEX3,
            HEX2       => HEX2,
            HEX1       => HEX1,
            HEX0       => HEX0
        );
        
    -- 7. Saídas Finais
    LEDR(9 downto 0) <= (others => s_led_out); -- Desliga os outros LEDs

end architecture rtl;