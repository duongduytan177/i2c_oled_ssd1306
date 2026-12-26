library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity oled_top is
    port (
        clk      : in    std_logic;
        btn_rst  : in    std_logic;
        uart_rxd : in    std_logic;
        scl      : inout std_logic;
        sda      : inout std_logic;
        led      : out   std_logic_vector(1 downto 0)
    );
end entity oled_top;

architecture rtl of oled_top is

    component i2c_master is
        generic (
            CLK_HZ : integer := 100_000_000;
            I2C_HZ : integer := 400_000
        );
        port (
            clk       : in  std_logic;
            rst       : in  std_logic;
            cmd_valid : in  std_logic;
            cmd       : in  std_logic_vector(1 downto 0);
            din       : in  std_logic_vector(7 downto 0);
            rd_nack   : in  std_logic;
            ready     : out std_logic;
            dout      : out std_logic_vector(7 downto 0);
            ack_err   : out std_logic;
            scl_i     : in  std_logic;
            sda_i     : in  std_logic;
            scl_oe    : out std_logic;
            sda_oe    : out std_logic
        );
    end component;

    component oled_ctrl is
        generic (
            ADDR : std_logic_vector(6 downto 0) := "0111100"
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
    end component;

    component framebuffer is
        port (
            clk   : in  std_logic;
            we    : in  std_logic;
            waddr : in  std_logic_vector(9 downto 0);
            wdata : in  std_logic_vector(7 downto 0);
            raddr : in  std_logic_vector(9 downto 0);
            rdata : out std_logic_vector(7 downto 0)
        );
    end component;

    component font_rom is
        port (
            clk  : in  std_logic;
            addr : in  std_logic_vector(9 downto 0);
            data : out std_logic_vector(7 downto 0)
        );
    end component;

    component text_writer is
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
    end component;

    component uart_rx is
        generic (
            CLK_HZ : integer := 100_000_000;
            BAUD   : integer := 115200
        );
        port (
            clk   : in  std_logic;
            rx    : in  std_logic;
            data  : out std_logic_vector(7 downto 0);
            valid : out std_logic
        );
    end component;

    component text_term is
        port (
            clk      : in  std_logic;
            rst      : in  std_logic;
            rx_data  : in  std_logic_vector(7 downto 0);
            rx_valid : in  std_logic;
            rd_addr  : in  std_logic_vector(5 downto 0);
            rd_data  : out std_logic_vector(7 downto 0)
        );
    end component;

    signal scl_oe, sda_oe : std_logic;

    signal ready, ack_err, cmd_valid, frame_done : std_logic;
    signal cmd          : std_logic_vector(1 downto 0);
    signal din, fb_dout : std_logic_vector(7 downto 0);
    signal fb_addr      : std_logic_vector(9 downto 0);

    signal font_addr, t_waddr : std_logic_vector(9 downto 0);
    signal font_data, t_wdata : std_logic_vector(7 downto 0);
    signal t_we, t_done       : std_logic;

    signal rx_data  : std_logic_vector(7 downto 0);
    signal rx_valid : std_logic;
    signal tx_addr  : std_logic_vector(5 downto 0);
    signal tx_data  : std_logic_vector(7 downto 0);

    signal fcnt : unsigned(5 downto 0) := (others => '0');

begin

    scl <= '0' when scl_oe = '1' else 'Z';
    sda <= '0' when sda_oe = '1' else 'Z';

    u_i2c : i2c_master
        generic map (CLK_HZ => 100_000_000, I2C_HZ => 400_000)
        port map (
            clk       => clk,
            rst       => btn_rst,
            cmd_valid => cmd_valid,
            cmd       => cmd,
            din       => din,
            rd_nack   => '0',
            ready     => ready,
            dout      => open,
            ack_err   => ack_err,
            scl_i     => scl,
            sda_i     => sda,
            scl_oe    => scl_oe,
            sda_oe    => sda_oe);

    u_ctrl : oled_ctrl
        generic map (ADDR => "0111100")
        port map (
            clk        => clk,
            rst        => btn_rst,
            fb_addr    => fb_addr,
            fb_dout    => fb_dout,
            cmd_valid  => cmd_valid,
            cmd        => cmd,
            din        => din,
            ready      => ready,
            frame_done => frame_done);

    u_fb : framebuffer
        port map (
            clk   => clk,
            we    => t_we,
            waddr => t_waddr,
            wdata => t_wdata,
            raddr => fb_addr,
            rdata => fb_dout);

    u_font : font_rom
        port map (
            clk  => clk,
            addr => font_addr,
            data => font_data);

    u_uart : uart_rx
        generic map (CLK_HZ => 100_000_000, BAUD => 115200)
        port map (
            clk   => clk,
            rx    => uart_rxd,
            data  => rx_data,
            valid => rx_valid);

    u_term : text_term
        port map (
            clk      => clk,
            rst      => btn_rst,
            rx_data  => rx_data,
            rx_valid => rx_valid,
            rd_addr  => tx_addr,
            rd_data  => tx_data);

    u_text : text_writer
        port map (
            clk       => clk,
            rst       => btn_rst,
            font_addr => font_addr,
            font_data => font_data,
            we        => t_we,
            waddr     => t_waddr,
            wdata     => t_wdata,
            done      => t_done,
            rd_addr   => tx_addr,
            rd_data   => tx_data);

    process (clk)
    begin
        if rising_edge(clk) then
            if frame_done = '1' then
                fcnt <= fcnt + 1;
            end if;
        end if;
    end process;

    led <= ack_err & fcnt(5);

end architecture rtl;