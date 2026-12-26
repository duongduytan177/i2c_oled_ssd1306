library ieee;
use ieee.std_logic_1164.all;

entity uart_rx is
    generic (
        CLK_HZ : integer := 100_000_000;
        BAUD   : integer := 115200
    );
    port (
        clk   : in  std_logic;
        rx    : in  std_logic;
        data  : out std_logic_vector(7 downto 0);
        valid : out std_logic          -- xung 1 chu ky khi nhan xong 1 byte
    );
end entity uart_rx;

architecture rtl of uart_rx is

    constant BIT_CLKS : integer := CLK_HZ / BAUD;   -- 868 clk / bit

    type state_t is (S_IDLE, S_START, S_DATA, S_STOP);

    signal st   : state_t := S_IDLE;
    signal rx_q : std_logic_vector(1 downto 0) := "11";
    signal cnt  : integer range 0 to BIT_CLKS - 1 := 0;
    signal bitn : integer range 0 to 7 := 0;
    signal sh   : std_logic_vector(7 downto 0) := (others => '0');

begin

    process (clk)
    begin
        if rising_edge(clk) then
            rx_q  <= rx_q(0) & rx;          -- dong bo chan vao
            valid <= '0';

            case st is
                when S_IDLE =>
                    if rx_q(1) = '0' then   -- thay canh xuong cua bit start
                        cnt <= 0;
                        st  <= S_START;
                    end if;

                when S_START =>             -- doi toi giua bit start
                    if cnt = BIT_CLKS / 2 - 1 then
                        if rx_q(1) = '0' then
                            cnt  <= 0;
                            bitn <= 0;
                            st   <= S_DATA;
                        else
                            st <= S_IDLE;   -- nhieu, bo qua
                        end if;
                    else
                        cnt <= cnt + 1;
                    end if;

                when S_DATA =>              -- lay mau giua moi bit, bit thap truoc
                    if cnt = BIT_CLKS - 1 then
                        cnt <= 0;
                        sh  <= rx_q(1) & sh(7 downto 1);
                        if bitn = 7 then
                            st <= S_STOP;
                        else
                            bitn <= bitn + 1;
                        end if;
                    else
                        cnt <= cnt + 1;
                    end if;

                when S_STOP =>
                    if cnt = BIT_CLKS - 1 then
                        cnt <= 0;
                        if rx_q(1) = '1' then   -- bit stop hop le
                            data  <= sh;
                            valid <= '1';
                        end if;
                        st <= S_IDLE;
                    else
                        cnt <= cnt + 1;
                    end if;
            end case;
        end if;
    end process;

end architecture rtl;