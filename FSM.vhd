library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity FSM is
    Port (
        clock   : in  STD_LOGIC;
        rst     : in  STD_LOGIC;
        btn_0   : in  STD_LOGIC;
        btn_1   : in  STD_LOGIC;
        sw_sel  : in  STD_LOGIC;                      -- Chave seletora de Aluno (0 = RA1, 1 = RA2)
        res_out : out STD_LOGIC_VECTOR (6 downto 0);
        est_out : out STD_LOGIC_VECTOR (6 downto 0)
    );
end FSM;

architecture Behavioral of FSM is

    -- Componente Debouncer
    component Debouncer is
        Generic ( COUNT_MAX : integer := 1000000 );
        Port (
            clock      : in  STD_LOGIC;
            rst        : in  STD_LOGIC;
            button_in  : in  STD_LOGIC;
            button_out : out STD_LOGIC
        );
    end component;

    signal btn0_clean, btn1_clean : STD_LOGIC;
    signal r1_btn0, r2_btn0       : STD_LOGIC := '1';
    signal r1_btn1, r2_btn1       : STD_LOGIC := '1';
    signal pulse_0, pulse_1       : STD_LOGIC;
    
    -- Sinal para detectar mudança na chave do aluno
    signal last_sw_sel            : STD_LOGIC := '0';

    type state_type is (S0, S1, S2, S3, S4, S5, S6);
    signal estado_atual : state_type := S0;

begin

    -- =========================================================================
    -- 1. INSTANCIAÇÃO DOS DEBOUNCERS
    -- =========================================================================
    Inst_Debounce_0: Debouncer port map (clock, rst, btn_0, btn0_clean);
    Inst_Debounce_1: Debouncer port map (clock, rst, btn_1, btn1_clean);


    -- =========================================================================
    -- 2. DETECTOR DE BORDA
    -- =========================================================================
    process(clock)
    begin
        if rising_edge(clock) then
            r1_btn0 <= btn0_clean; r2_btn0 <= r1_btn0;
            r1_btn1 <= btn1_clean; r2_btn1 <= r1_btn1;
        end if;
    end process;

    pulse_0 <= '1' when (r2_btn0 = '1' and r1_btn0 = '0') else '0';
    pulse_1 <= '1' when (r2_btn1 = '1' and r1_btn1 = '0') else '0';


    -- =========================================================================
    -- 3. MÁQUINA DE ESTADOS (Múltiplas Sequências)
    -- =========================================================================
    process(clock, rst)
    begin
        if rst = '0' then
            estado_atual <= S0;
            last_sw_sel <= sw_sel; -- Atualiza o rastreador da chave
            
        elsif rising_edge(clock) then
            
            -- Se a chave de seleção de aluno for alterada, reseta a máquina
            if sw_sel /= last_sw_sel then
                estado_atual <= S0;
                last_sw_sel <= sw_sel;
            
            else
                -- ROTINA DE INSERÇÃO DE BITS
                if pulse_0 = '1' then
                    
                    if sw_sel = '0' then 
                        -- Lógica para RA 1 (Alvo: 0 1 0 0 1 0)
                        case estado_atual is
                            when S0 => estado_atual <= S1;
                            when S1 => estado_atual <= S1;
                            when S2 => estado_atual <= S3;
                            when S3 => estado_atual <= S4;
                            when S4 => estado_atual <= S1;
                            when S5 => estado_atual <= S6;
                            when S6 => estado_atual <= S6;
                        end case;
                    else
                        -- Lógica para RA 2 (Alvo: 0 1 0 0 1 0)
                        -- Nota: Devido à coincidência matemática, os estados são iguais.
                        -- Se a sequência fosse diferente, bastaria alterar o roteamento aqui.
                        case estado_atual is
                            when S0 => estado_atual <= S1;
                            when S1 => estado_atual <= S1;
                            when S2 => estado_atual <= S3;
                            when S3 => estado_atual <= S4;
                            when S4 => estado_atual <= S1;
                            when S5 => estado_atual <= S6;
                            when S6 => estado_atual <= S6;
                        end case;
                    end if;
                    
                elsif pulse_1 = '1' then
                    
                    if sw_sel = '0' then
                        -- Lógica para RA 1 (Alvo: 0 1 0 0 1 0)
                        case estado_atual is
                            when S0 => estado_atual <= S0;
                            when S1 => estado_atual <= S2;
                            when S2 => estado_atual <= S0;
                            when S3 => estado_atual <= S2;
                            when S4 => estado_atual <= S5;
                            when S5 => estado_atual <= S0;
                            when S6 => estado_atual <= S6;
                        end case;
                    else
                        -- Lógica para RA 2 (Alvo: 0 1 0 0 1 0)
                        case estado_atual is
                            when S0 => estado_atual <= S0;
                            when S1 => estado_atual <= S2;
                            when S2 => estado_atual <= S0;
                            when S3 => estado_atual <= S2;
                            when S4 => estado_atual <= S5;
                            when S5 => estado_atual <= S0;
                            when S6 => estado_atual <= S6;
                        end case;
                    end if;
                    
                end if;
            end if;
        end if;
    end process;


    -- =========================================================================
    -- 4. DECODIFICADORES DE DISPLAY (Cátodo Comum - Ativo em 1)
    -- =========================================================================
    process(estado_atual)
    begin
        case estado_atual is
            when S0 => est_out <= "0111111";
            when S1 => est_out <= "0000110";
            when S2 => est_out <= "1011011";
            when S3 => est_out <= "1001111";
            when S4 => est_out <= "1100110";
            when S5 => est_out <= "1101101";
            when S6 => est_out <= "1111101";
        end case;
    end process;

    process(estado_atual)
    begin
        if estado_atual = S6 then res_out <= "0000110"; -- '1'
        else res_out <= "0111111"; -- '0'
        end if;
    end process;

end Behavioral;