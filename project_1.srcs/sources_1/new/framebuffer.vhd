library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity framebuffer is
    port (
        clk   : in  std_logic;
        we    : in  std_logic;
        waddr : in  std_logic_vector(9 downto 0);
        wdata : in  std_logic_vector(7 downto 0);
        raddr : in  std_logic_vector(9 downto 0);
        rdata : out std_logic_vector(7 downto 0)
    );
end entity framebuffer;

architecture rtl of framebuffer is
    type ram_t is array (0 to 1023) of std_logic_vector(7 downto 0);
    signal mem : ram_t := (others => x"00");
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if we = '1' then
                mem(to_integer(unsigned(waddr))) <= wdata;
            end if;
            rdata <= mem(to_integer(unsigned(raddr)));
        end if;
    end process;
end architecture rtl;