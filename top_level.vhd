library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top_level is
    port(
        clk, rst : in std_logic;
        InPort_en : in std_logic; -- button enable 
        InPortData : in std_logic_vector(8 downto 0); -- switches 8-0
        InPort0or1 : in std_logic; -- switch 9
        OutPort : out std_logic_vector(27 downto 0) --output 16 least significant bits to seven seg decoder

    );
end top_level;

architecture bhv of top_level is

    signal rst_internal      : std_logic;
    signal inport_en_not : std_logic;


    signal inport0_data, inport1_data : std_logic_vector(8 downto 0);
    

    signal selected_output : std_logic_vector(15 downto 0);

    signal opcode_r : std_logic_vector(5 downto 0);
    signal pcwrite, pcwritecond : std_logic;
    signal IorD_r : std_logic;
    signal memread, memwrite : std_logic;
    signal memtoreg : std_logic;
    signal irwrite : std_logic;
    signal JumpAndLink : std_logic;
    signal isSigned : std_logic;
    signal PCSource : std_logic_vector(1 downto 0);
    signal ALUOp : std_logic_vector(5 downto 0); -- op select
    signal ALUSrcA : std_logic;
    signal ALUSrcB : std_logic_vector(1 downto 0);
    signal RegWrite : std_logic;
    signal RegDst : std_logic;
    signal using_lo_hi_reg_r : std_logic;
    signal ir_r : std_logic_vector(31 downto 0);

    component decoder7seg
        port (
            input  : in  std_logic_vector(3 downto 0);
            output : out std_logic_vector(6 downto 0));
    end component;

    component controller
        port(
            clk, rst : in std_logic;
            opcode : in std_logic_vector(5 downto 0); -- IR[31:26]
            pcwrite, pcwritecond : out std_logic;
            IorD : out std_logic;
            memread, memwrite : out std_logic;
            memtoreg : out std_logic;
            irwrite : out std_logic;
            JumpAndLink : out std_logic;
            isSigned : out std_logic;
            PCSource : out std_logic_vector(1 downto 0);
            ALUOp : out std_logic_vector(5 downto 0); 
            ALUSrcA : out std_logic;
            ALUSrcB : out std_logic_vector(1 downto 0);
            RegWrite : out std_logic;
            RegDst : out std_logic;
            using_lo_hi_reg : out std_logic;
            ir_full : in std_logic_vector(31 downto 0)
        );
    end component;

    component datapath
        port (
            clk, rst : in std_logic;
            pcwrite, pcwritecond : in std_logic;
            IorD : in std_logic;
            memread, memwrite : in std_logic;
            memtoreg : in std_logic;
            irwrite : in std_logic;
            JumpAndLink : in std_logic;
            isSigned : in std_logic;
            PCSource : in std_logic_vector(1 downto 0);
            ALUOp : in std_logic_vector(5 downto 0); 
            ALUSrcA : in std_logic;
            ALUSrcB : in std_logic_vector(1 downto 0);
            RegWrite : in std_logic;
            RegDst : in std_logic; 
            inport0_en, inport1_en : in std_logic; 
            inport0_in, inport1_in : in std_logic_vector(8 downto 0);
            using_lo_hi_reg : in std_logic;
            data_outport : out std_logic_vector(31 downto 0);
            opcode : out std_logic_vector(5 downto 0);
            ir_full : out std_logic_vector(31 downto 0)
        );
    end component;

    signal displays_out : std_logic_vector(31 downto 0);
begin


    rst_internal      <= not rst;
    inport_en_not <= not InPort_en;

    controller_inst : controller
        port map(
            clk => clk,
            rst => rst,
            opcode => opcode_r,
            pcwrite => pcwrite,
            pcwritecond => pcwritecond,
            IorD => IorD_r,
            memread => memread,
            memwrite => memwrite,
            memtoreg => memtoreg,
            irwrite => irwrite,
            JumpAndLink => JumpAndLink,
            isSigned => isSigned,
            PCSource => PCSource,
            ALUOp => ALUOp,
            ALUSrcA => ALUSrcA,
            ALUSrcB => ALUSrcB,
            RegWrite => RegWrite,
            RegDst => RegDst,
            using_lo_hi_reg => using_lo_hi_reg_r,
            ir_full => ir_r
        );


    datapath_inst : datapath
        port map(
            clk => clk,
            rst => rst,
            pcwrite => pcwrite,
            pcwritecond => pcwritecond,
            IorD => IorD_r,
            memread => memread,
            memwrite => memwrite,
            memtoreg => memtoreg,
            irwrite => irwrite,
            JumpAndLink => JumpAndLink,
            isSigned => isSigned,
            PCSource => PCSource,
            ALUOp => ALUOp,
            ALUSrcA => ALUSrcA,
            ALUSrcB => ALUSrcB,
            RegWrite => RegWrite,
            RegDst => RegDst,
            inport0_en => InPort_en,
            inport1_en => inport_en_not,
            inport0_in => InPortData,
            inport1_in => InPortData,
            data_outport => displays_out,
            opcode => opcode_r,
            using_lo_hi_reg => using_lo_hi_reg_r,
            ir_full => ir_r
        );

    seg_decoder_0 : decoder7seg
        port map (
            input  => displays_out(3 downto 0),
            output => outport(6 downto 0)
        );

    seg_decoder_1 : decoder7seg
        port map (
            input  => displays_out(7 downto 4),
            output => outport(13 downto 7)
        );

    seg_decoder_2 : decoder7seg
        port map (
            input  => displays_out(11 downto 8),
            output => outport(20 downto 14)
        );

    seg_decoder_3 : decoder7seg
        port map (
            input  => displays_out(15 downto 12),
            output => outport(27 downto 21)
        );

    -- Input multiplexer for InPort0 and InPort1
    process(InPort0or1, InPortData)
    begin
        if InPort0or1 = '0' then
            inport0_data <= InPortData;
            inport1_data <= (others => '0');
        else
            inport1_data <= InPortData;
            inport0_data <= (others => '0');
        end if;
    end process;

end bhv;


