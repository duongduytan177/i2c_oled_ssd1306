library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity text_term is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        rx_data  : in  std_logic_vector(7 downto 0);
        rx_valid : in  std_logic;
        rd_addr  : in  std_logic_vector(5 downto 0);   -- 0..63 = dong*16 + cot
        rd_data  : out std_logic_vector(7 downto 0)
    );
end entity text_term;

architecture rtl of text_term is

    type mem_t   is array (0 to 63) of std_logic_vector(7 downto 0);
    type state_t is (S_IDLE, S_CLR);

    signal mem      : mem_t := (others => x"20");        -- toan dau cach
    signal st       : state_t := S_IDLE;
    signal pos      : unsigned(5 downto 0) := (others => '0');
    signal clr_idx  : unsigned(5 downto 0) := (others => '0');
    signal clr_last : unsigned(5 downto 0) := (others => '0');
    signal last_cr  : std_logic := '0';

begin

    -- tai vi tri con tro hien dau '_'
    rd_data <= x"5F" when unsigned(rd_addr) = pos
               else mem(to_integer(unsigned(rd_addr)));

    process (clk)
        variable npos : unsigned(5 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pos      <= (others => '0');
                last_cr  <= '0';
                clr_idx  <= (others => '0');
                clr_last <= to_unsigned(63, 6);
                st       <= S_CLR;                       -- xoa ca man

            else
                case st is

                    when S_IDLE =>
                        if rx_valid = '1' then

                            -- Enter: CR, hoac LF (bo LF ngay sau CR de khong xuong 2 dong)
                            if rx_data = x"0D" or (rx_data = x"0A" and last_cr = '0') then
                                npos := (pos(5 downto 4) + 1) & to_unsigned(0, 4);
                                pos      <= npos;
                                clr_idx  <= npos;
                                clr_last <= npos + 15;
                                st       <= S_CLR;

                            -- Backspace
                            elsif rx_data = x"08" or rx_data = x"7F" then
                                if pos /= 0 then
                                    mem(to_integer(pos - 1)) <= x"20";
                                    pos <= pos - 1;
                                end if;

                            -- Ctrl+L: xoa ca man
                            elsif rx_data = x"0C" then
                                pos      <= (others => '0');
                                clr_idx  <= (others => '0');
                                clr_last <= to_unsigned(63, 6);
                                st       <= S_CLR;

                            -- ky tu in duoc
                            elsif unsigned(rx_data) >= 32 and unsigned(rx_data) <= 126 then
                                mem(to_integer(pos)) <= rx_data;
                                npos := pos + 1;
                                pos  <= npos;
                                if npos(3 downto 0) = "0000" then   -- vua het dong
                                    clr_idx  <= npos;
                                    clr_last <= npos + 15;
                                    st       <= S_CLR;
                                end if;
                            end if;

                            if rx_data = x"0D" then
                                last_cr <= '1';
                            else
                                last_cr <= '0';
                            end if;
                        end if;

                    when S_CLR =>                        -- xoa tung o tu clr_idx den clr_last
                        mem(to_integer(clr_idx)) <= x"20";
                        if clr_idx = clr_last then
                            st <= S_IDLE;
                        else
                            clr_idx <= clr_idx + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end architecture rtl;