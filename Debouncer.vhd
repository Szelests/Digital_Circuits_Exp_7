library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Debouncer is
    Generic (
        -- Para 50 MHz, 1.000.000 ciclos = 20 ms de tempo de debounce
        COUNT_MAX : integer := 1000000 
    );
    Port (
        clock      : in  STD_LOGIC;
        rst        : in  STD_LOGIC;     -- Reset (Ativo em 0)
        button_in  : in  STD_LOGIC;     -- Sinal cru do pino físico
        button_out : out STD_LOGIC      -- Sinal limpo para a FSM
    );
end Debouncer;

architecture Behavioral of Debouncer is
    signal count : integer range 0 to COUNT_MAX := 0;
    -- Inicia em '1' porque os botões da placa são pull-up (ativos em '0')
    signal state : STD_LOGIC := '1'; 
begin
    process(clock, rst)
    begin
        if rst = '0' then
            count <= 0;
            state <= '1';
        elsif rising_edge(clock) then
            -- Se a entrada for diferente do estado atual validado
            if button_in /= state then
                -- Incrementa até atingir o limite de tempo (20ms)
                if count = COUNT_MAX then
                    state <= button_in; -- Valida o novo estado
                    count <= 0;         -- Zera o contador
                else
                    count <= count + 1;
                end if;
            else
                count <= 0; -- Se o sinal oscilar no meio do caminho, zera a contagem
            end if;
        end if;
    end process;
    
    button_out <= state;
end Behavioral;