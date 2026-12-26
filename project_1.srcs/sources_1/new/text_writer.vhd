library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity text_writer is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        font_addr : out std_logic_vector(9 downto 0);
        font_data : in  std_logic_vector(7 downto 0);
        we        : out std_logic;
        waddr     : out std_logic_vector(9 downto 0);
        wdata     : out std_logic_vector(7 downto 0);
        done      : out std_logic;
        rd_addr   : out std_logic_vector(5 downto 0);
        rd_data   : in  std_logic_vector(7 downto 0)
    );
end entity text_writer;

architecture rtl of text_writer is

    type state_t is (S_ADDR, S_WAIT, S_TOP, S_BOT);

    signal s   : state_t := S_ADDR;
    signal row : unsigned(1 downto 0) := (others => '0');
    signal col : unsigned(3 downto 0) := (others => '0');
    signal c   : unsigned(2 downto 0) := (others => '0');

    -- nhan doi moi bit theo chieu doc: 4 bit vao -> 8 bit ra
    function dbl(b : std_logic_vector(3 downto 0)) return std_logic_vector is
        variable r : std_logic_vector(7 downto 0);
    begin
        for i in 0 to 3 loop
            r(2 * i)     := b(i);
            r(2 * i + 1) := b(i);
        end loop;
        return r;
    end function;

begin

    rd_addr <= std_logic_vector(row & col);       -- dong*16 + cot

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                s <= S_ADDR;
                row <= (others => '0'); col <= (others => '0'); c <= (others => '0');
                we <= '0'; done <= '0';
                font_addr <= (others => '0'); waddr <= (others => '0');
                wdata <= (others => '0');
            else
                we   <= '0';
                done <= '0';
                case s is
                    when S_ADDR =>
                        font_addr <= rd_data(6 downto 0) & std_logic_vector(c);
                        s <= S_WAIT;

                    when S_WAIT =>
                        s <= S_TOP;

                    when S_TOP =>                       -- nua tren: bit 0..3 cua font
                        waddr <= std_logic_vector(row & '0' & col & c);
                        wdata <= dbl(font_data(3 downto 0));
                        we    <= '1';
                        s     <= S_BOT;

                    when S_BOT =>                       -- nua duoi: bit 4..7 cua font
                        waddr <= std_logic_vector(row & '1' & col & c);
                        wdata <= dbl(font_data(7 downto 4));
                        we    <= '1';
                        s     <= S_ADDR;
                        c     <= c + 1;
                        if c = 7 then
                            col <= col + 1;
                            if col = 15 then
                                row <= row + 1;
                                if row = 3 then
                                    done <= '1';
                                end if;
                            end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

end architecture rtl;