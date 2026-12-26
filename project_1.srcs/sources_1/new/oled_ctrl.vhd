library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity oled_ctrl is
    generic (
        ADDR : std_logic_vector(6 downto 0) := "0111100"  -- 0x3C
    );
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        fb_addr    : out std_logic_vector(9 downto 0);
        fb_dout    : in  std_logic_vector(7 downto 0);
        cmd_valid  : out std_logic;
        cmd        : out std_logic_vector(1 downto 0);
        din        : out std_logic_vector(7 downto 0);
        ready      : in  std_logic;
        frame_done : out std_logic
    );
end entity oled_ctrl;

architecture rtl of oled_ctrl is

    constant C_START : std_logic_vector(1 downto 0) := "00";
    constant C_WRITE : std_logic_vector(1 downto 0) := "01";
    constant C_STOP  : std_logic_vector(1 downto 0) := "10";

    constant INIT_LEN : integer := 31;

    type rom_t is array (0 to 31) of std_logic_vector(7 downto 0);
    constant INIT_ROM : rom_t := (
        x"AE", x"D5", x"80", x"A8", x"3F", x"D3", x"00", x"40",
        x"8D", x"14", x"20", x"00", x"A1", x"C8", x"DA", x"12",
        x"81", x"CF", x"D9", x"F1", x"DB", x"40", x"A4", x"A6",
        x"21", x"00", x"7F", x"22", x"00", x"07", x"AF", x"00"
    );

    type state_t is (S_WAIT, S_START1, S_ADDR1, S_CTRL1, S_INIT, S_STOP1,
                     S_START2, S_ADDR2, S_CTRL2, S_DATA, S_STOP2);

    signal s   : state_t := S_WAIT;
    signal dly : integer range 0 to 10_000_000 := 0;
    signal ic  : integer range 0 to 31 := 0;
    signal dc  : integer range 0 to 2047 := 0;
    signal cv  : std_logic := '0';  -- b?n n?i b? c?a cmd_valid ?? ??c l?i ???c
    signal can : std_logic;

begin

    cmd_valid <= cv;
    can <= ready and not cv;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                s <= S_WAIT; dly <= 0; ic <= 0; dc <= 0;
                cv <= '0'; fb_addr <= (others => '0'); cmd <= "00";
                din <= (others => '0'); frame_done <= '0';
            else
                cv <= '0';
                frame_done <= '0';

                if s = S_WAIT then
                    if dly = 10_000_000 then
                        s <= S_START1;
                    else
                        dly <= dly + 1;
                    end if;

                elsif can = '1' then
                    case s is
                        when S_START1 =>
                            cmd <= C_START; cv <= '1'; s <= S_ADDR1;
                        when S_ADDR1 =>
                            cmd <= C_WRITE; din <= ADDR & '0'; cv <= '1'; s <= S_CTRL1;
                        when S_CTRL1 =>
                            cmd <= C_WRITE; din <= x"00"; cv <= '1'; ic <= 0; s <= S_INIT;
                        when S_INIT =>
                            cmd <= C_WRITE; din <= INIT_ROM(ic); cv <= '1'; ic <= ic + 1;
                            if ic = INIT_LEN - 1 then
                                s <= S_STOP1;
                            end if;
                        when S_STOP1 =>
                            cmd <= C_STOP; cv <= '1'; s <= S_START2;
                        when S_START2 =>
                            cmd <= C_START; cv <= '1'; s <= S_ADDR2;
                        when S_ADDR2 =>
                            cmd <= C_WRITE; din <= ADDR & '0'; cv <= '1'; s <= S_CTRL2;
                        when S_CTRL2 =>
                            cmd <= C_WRITE; din <= x"40"; cv <= '1';
                            dc <= 0; fb_addr <= (others => '0'); s <= S_DATA;
                        when S_DATA =>
                            cmd <= C_WRITE; din <= fb_dout; cv <= '1';
                            dc <= dc + 1;
                            fb_addr <= std_logic_vector(to_unsigned((dc + 1) mod 1024, 10));
                            if dc = 1023 then
                                s <= S_STOP2;
                            end if;
                        when S_STOP2 =>
                            cmd <= C_STOP; cv <= '1'; frame_done <= '1'; s <= S_START2;
                        when others =>
                            s <= S_WAIT;
                    end case;
                end if;
            end if;
        end if;
    end process;

end architecture rtl;