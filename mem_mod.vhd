-- Tyla Hart
-- Section 11086

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mem_mod is
    port (
        clk,rst        : in std_logic;
        baddr       : in std_logic_vector(31 downto 0);
        dataIn      : in std_logic_vector(31 downto 0);
        memRead     : in std_logic;
        memWrite    : in std_logic;
        inport0_in, inport1_in  : in std_logic_vector(31 downto 0); 
        inport0_en   : in std_logic; 
        inport1_en   : in std_logic; 
        inport_sel  : in std_logic; 
        dataOut     : out std_logic_vector(31 downto 0);
        outport     : out std_logic_vector(31 downto 0)
    );
end mem_mod;

architecture bhv of mem_mod is

    constant inport0_addr : std_logic_vector(31 downto 0) := x"0000FFF8";
    constant inport1_addr : std_logic_vector(31 downto 0) := x"0000FFFC";
    constant outport_addr : std_logic_vector(31 downto 0) := x"0000FFFC";

    signal outport_en  : std_logic;
    signal ram_en      : std_logic;
    signal outmux_sel  : std_logic_vector(1 downto 0);
    signal in0_out     : std_logic_vector(31 downto 0);
    signal in1_out     : std_logic_vector(31 downto 0);
    signal ram_data_out: std_logic_vector(31 downto 0);

    component RAM
        port (
            address : in  std_logic_vector(7 downto 0);
            clock   : in  std_logic;
            data    : in  std_logic_vector(31 downto 0);
            wren    : in  std_logic;
            q       : out std_logic_vector(31 downto 0)
        );
    end component;

    component reg
        port (
            clk, rst, en : in  std_logic;
            d        : in  std_logic_vector(31 downto 0);
            q        : out std_logic_vector(31 downto 0)
        );
    end component;

    signal inport_read_pulse : std_logic := '0';

    signal real_addy : std_logic_vector(7 downto 0);


begin
---
    real_addy <= baddr(7 downto 0) when memWrite = '1' else baddr(9 downto 2);
   
    process(baddr, memWrite)
    begin
        outport_en <= '0';
        ram_en     <= '0';
        if memWrite = '1' then
            if baddr = outport_addr then
                outport_en <= '1';
            else
                ram_en <= '1';
            end if;
        end if;
    end process;

    process(clk, rst)
    begin
        if rst = '1' then
            outmux_sel <= "11";
            inport_read_pulse <= '0';
    
        elsif rising_edge(clk) then

            if inport_read_pulse = '1' then
                outmux_sel <= "10";  
                inport_read_pulse <= '0';
    
            elsif memRead = '1' then
                if baddr = inport0_addr then
                    outmux_sel <= "00"; 
                    inport_read_pulse <= '1';
                elsif baddr = inport1_addr then
                    outmux_sel <= "01"; 
                    inport_read_pulse <= '1';
                else
                    outmux_sel <= "10";
                end if;
            end if;
        end if;
    end process;
    

    -
    inport0_inst : reg
        port map (
            clk => clk,
            rst => '0',
            en => '1',
            d   => inport0_in,
            q   => in0_out
        );

    inport1_inst : reg
        port map (
            clk => clk,
            rst => '0',
            en => '1',
            d   => inport1_in,
            q   => in1_out
        );


    ram_inst : RAM
        port map (
            address => real_addy,
            clock   => clk,
            data    => dataIn,
            wren    => ram_en,
            q       => ram_data_out
        );

    outport_reg : reg
        port map (
            clk => clk,
            rst => rst,
            en => outport_en,
            d   => dataIn,
            q   => outport
        );


    with outmux_sel select
        dataOut <= in0_out      when "00",
                   in1_out      when "01",
                   ram_data_out when "10",
                   (others => '0') when others;

end bhv;
