--Tyla Hart
--Section 11086

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity datapath is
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
        ALUOp : in std_logic_vector(5 downto 0); -- op select
        ALUSrcA : in std_logic;
        ALUSrcB : in std_logic_vector(1 downto 0);
        RegWrite : in std_logic;
        RegDst : in std_logic; 
        inport0_en, inport1_en : in std_logic; --InPort0_en, /(InPort1_en)
        inport0_in, inport1_in : in std_logic_vector(8 downto 0);
        using_lo_hi_reg : in std_logic;
        data_outport : out std_logic_vector(31 downto 0);
        opcode : out std_logic_vector(5 downto 0);
        ir_full : out std_logic_vector(31 downto 0)
    );
end datapath;


architecture bhv of datapath is
    signal funct : std_logic_vector(5 downto 0); --IR(5:0)
    signal shift_instr : std_logic_vector(4 downto 0); --IR(10:6)   
    signal opselect : std_logic_vector(4 downto 0);     
    signal HI_en, LO_en : std_logic;
    signal Alu_LO_HI : std_logic_vector(1 downto 0); --select between ALU out, LO, or Hi as the write data
    signal branch : std_logic;

    component reg
        port (
            clk, rst, en : in  STD_LOGIC;
            d   : in  STD_LOGIC_VECTOR(31 downto 0);
            q   : out STD_LOGIC_VECTOR(31 downto 0)
        );
    end component;

    component mux_2x1 
        generic (
            WIDTH : positive := 16);
        port(
            sel : in std_logic;
            in1, in2: in std_logic_vector(WIDTH-1 downto 0);
              output : out std_logic_vector(WIDTH-1 downto 0)
        );
    end component;

    component mux_4x1 
        port (
            sel : in std_logic_vector(1 downto 0);  
            a, b, c, d : in std_logic_vector(31 downto 0);            
            y : out std_logic_vector(31 downto 0)                 
        );
    end component;

    component PC
        Port (
            clk          : in  STD_LOGIC;
            rst        : in  STD_LOGIC;
            PCWrite      : in  STD_LOGIC;
            PCWriteCond  : in  STD_LOGIC;
            Branch       : in  STD_LOGIC;
            nextAddress  : in  STD_LOGIC_VECTOR(31 downto 0);
            PCOut        : out STD_LOGIC_VECTOR(31 downto 0)
        );
    end component;

    component mem_mod 
        port (
            clk,rst         : in std_logic;
            baddr       : in std_logic_vector(31 downto 0);
            dataIn      : in std_logic_vector(31 downto 0);
            memRead     : in std_logic;
            memWrite    : in std_logic;
            inport0_in, inport1_in  : in std_logic_vector(31 downto 0); 
            inport0_en, inport1_en   : in std_logic; 
            inport_sel  : in std_logic; 
            dataOut     : out std_logic_vector(31 downto 0);
            outport     : out std_logic_vector(31 downto 0)
        );
    end component;

    component ir 
        port (
            clk, rst : in std_logic;
            full_instr : in std_logic_vector(31 downto 0); --from memory component
            ir_write  : in  std_logic;
            ir_out : out std_logic_vector(31 downto 0));
    end component;

    component registerfile
        port(
            clk : in std_logic;
            rst : in std_logic;
              
            rd_addr0 : in std_logic_vector(4 downto 0); --read reg 1
            rd_addr1 : in std_logic_vector(4 downto 0); --read reg 2
              
            wr_addr : in std_logic_vector(4 downto 0); --write register
            wr_en : in std_logic;
            wr_data : in std_logic_vector(31 downto 0); --write data
              
            rd_data0 : out std_logic_vector(31 downto 0); --read data 1
            rd_data1 : out std_logic_vector(31 downto 0); --read data 2
              --JAL
              PC_4 : in std_logic_vector(31 downto 0);
              JumpAndLink : in std_logic
            );
    end component;

    component SignExtender 
        Port (
            input16  : in  STD_LOGIC_VECTOR(15 downto 0);
            isSigned : in  STD_LOGIC;
            output32 : out STD_LOGIC_VECTOR(31 downto 0)
        );
    end component;

    component shift_left_2 
        generic (
            N : integer := 32  
        );
        port (
            data_in  : in  std_logic_vector(N-1 downto 0);
            data_out : out std_logic_vector(N-1 downto 0)
        );
    end component;

    component alu 
        port (
            a,b         : in  std_logic_vector(31 downto 0);  
            shamt     : in  std_logic_vector(4 downto 0);  --IR[10:6] (shift amount)
            op_sel   : in  std_logic_vector(4 downto 0);   -- operation selector
            result, result_hi    : out std_logic_vector(31 downto 0);  
            branch_taken : out STD_LOGIC     --bool          
        );
    end component;

    component alu_ctrl
        Port (
            alu_op     : in  STD_LOGIC_VECTOR(5 downto 0);   --opcode / ir[31-26]
            funct     : in  STD_LOGIC_VECTOR(5 downto 0);   -- function / ir[5:0] 
            alu_lo_hi : out std_logic_vector(1 downto 0) := "00";
            opselect : out std_logic_vector(4 downto 0)
        );
    end component;

    component concat
        port(
            old_pc : in std_logic_vector(3 downto 0); --PC[31-28]
            shifted_ir : in std_logic_vector(27 downto 0); -- IR[25-0] shifted
            shifted_pc : out std_logic_vector(31 downto 0)
        );
    end component;

    -- Internal signals
    signal pc_out, next_pc         : std_logic_vector(31 downto 0);
    signal instr                   : std_logic_vector(31 downto 0);
    signal read_data_mem           : std_logic_vector(31 downto 0);
    signal mem_data_in             : std_logic_vector(31 downto 0);
    signal alu_result, alu_hi      : std_logic_vector(31 downto 0);
    signal alu_out_r, lo_r, hi_r : std_logic_vector(31 downto 0);
    signal branch_taken            : std_logic;

    signal reg_data1, reg_data2    : std_logic_vector(31 downto 0);
    signal rega_out, regb_out : std_logic_vector(31 downto 0);
    signal write_data              : std_logic_vector(31 downto 0);
    signal se_output               : std_logic_vector(31 downto 0);
    signal se_shifted              : std_logic_vector(31 downto 0);
    signal jump_address            : std_logic_vector(31 downto 0);
    signal pc_upper                : std_logic_vector(3 downto 0);
    signal alu_input_a, alu_input_b: std_logic_vector(31 downto 0);
    signal ir_mux_out : std_logic_vector(4 downto 0);
    signal mem_data_mux_out : std_logic_vector(31 downto 0);
    signal mem_data_r : std_logic_vector(31 downto 0);
    signal alu_lo_hi_mux : std_logic_vector(31 downto 0);

    signal inport0_in_ext, inport1_in_ext : std_logic_vector(31 downto 0);

    signal pc_mux_out : std_logic_vector(31 downto 0);

    signal pc_plus_4 : std_logic_vector(31 downto 0);

    signal mem_mux_out : std_logic_vector(31 downto 0);

    signal shifted_ir_ext  : std_logic_vector(27 downto 0);

    signal RegWrite_plus : std_logic;
begin
    RegWrite_plus <= '1' when RegWrite = '1' and (instr(5 downto 0) /= "011000" and instr(5 downto 0) /= "011001") else '0';

    -- process(clk)
    --     variable regwrite_plus_var : std_logic;
    -- begin
    --     if rising_edge(clk) then
    --         if RegWrite = '1' and (instr(5 downto 0) /= "011000" and instr(5 downto 0) /= "011001") then
    --             RegWrite_plus <= '1';
    --         else
    --             RegWrite_plus <= '0';
    --         end if;
    --     end if;
    -- end process;

    inport0_in_ext <= (31 downto 9 => '0') & inport0_in;
    inport1_in_ext <= (31 downto 9 => '0') & inport1_in;

    pc_plus_4 <= std_logic_vector(unsigned(pc_out) + 4);

    shifted_ir_ext  <= instr(25 downto 0) & "00";

    HI_en <= '1' when (instr(5 downto 0) = "011000" or instr(5 downto 0) = "011001") and using_lo_hi_reg = '1'  else '0';
    LO_en <= '1' when (instr(5 downto 0) = "011000" or instr(5 downto 0) = "011001") and using_lo_hi_reg = '1' else '0';
        

    -- PC module
    PC_inst : PC
        port map (
            clk         => clk,
            rst       => rst,
            PCWrite     => pcwrite,
            PCWriteCond => pcwritecond,
            Branch      => branch_taken,
            nextAddress => next_pc,
            PCOut       => pc_out
        );

    -- IR module
    IR_inst : ir
        port map (
            clk => clk,
            rst => rst,
            full_instr => read_data_mem,
            ir_write   => irwrite,
            ir_out     => instr
        );

    -- Sign Extension
    SignExt : SignExtender
        port map (
            input16  => instr(15 downto 0),
            isSigned => isSigned,
            output32 => se_output
        );

    -- Shift left 2
    ShiftLeft2 : shift_left_2
        port map (
            data_in  => se_output,
            data_out => se_shifted
        );

    -- ALU Control
    ALUCtrl : alu_ctrl
        port map (
            alu_op     => ALUOp,
            funct      => instr(5 downto 0),
            alu_lo_hi  => Alu_LO_HI,
            opselect   => opselect
        );

    -- ALU
    ALU_inst : alu
        port map (
            a           => alu_input_a,
            b           => alu_input_b,
            shamt       => instr(10 downto 6),
            op_sel      => opselect,
            result      => alu_result,
            result_hi   => alu_hi,
            branch_taken=> branch_taken
        );

    -- Memory Module
    Memory : mem_mod
        port map (
            clk         => clk,
            rst         => rst,
            baddr       => pc_mux_out,  
            dataIn      => regb_out,
            memRead     => memread,
            memWrite    => memwrite,
            inport0_in  => inport0_in_ext,
            inport1_in  => inport1_in_ext,
            inport0_en   => inport0_en,
            inport1_en   => inport1_en,
            inport_sel  => '0',
            dataOut     => read_data_mem,
            outport     => data_outport
        );


    mem_data_reg: reg
    port map (
        clk => clk,
        rst => rst,
        en => '1',
        d   => read_data_mem,
        q   => mem_data_r
    );
    

    a_r: reg
    port map (
        clk => clk,
        rst => rst,
        en => '1',
        d   => reg_data1,
        q   => rega_out
    );

    b_r: reg
    port map (
        clk => clk,
        rst => rst,
        en => '1',
        d   => reg_data2,
        q   => regb_out
    );

    alu_out_reg: reg
    port map (
        clk => clk,
        rst => rst,
        en => '1',
        d   => alu_result,
        q   => alu_out_r
    );

    lo_reg: reg
    port map (
        clk => clk,
        rst => rst,
        en => LO_en,
        d   => alu_result,
        q   => lo_r
    );

    hi_reg: reg
    port map (
        clk => clk,
        rst => rst,
        en => HI_en,
        d   => alu_hi,
        q   => hi_r
    );

    reg_a_out: mux_2x1
    generic map (
        WIDTH => 32
    )
    port map (
        sel    => ALUSrcA,
        in1    => pc_out,
        in2    => rega_out,
        output => alu_input_a
    );

    pc_out_mux: mux_2x1
    generic map (
        WIDTH => 32
    )
    port map (
        sel    => IorD,
        in1    => pc_out, ----
        in2    => alu_out_r, --------
        output => pc_mux_out -----
    );

    reg_b_out_mux: mux_4x1
    port map (
        sel => ALUSrcB,
        a   => regb_out,
        b   => x"00000004",
        c   => se_output,
        d   => se_shifted,
        y   => alu_input_b
    );


    ir_out: mux_2x1
    generic map (
        WIDTH => 5
    )
    port map (
        sel    => RegDst,
        in1    => instr(20 downto 16),
        in2    => instr(15 downto 11),
        output => ir_mux_out
    );

    mem_data_r_mux: mux_2x1
    generic map (
        WIDTH => 32
    )
    port map (
        sel    => memtoreg,
        in1    => alu_lo_hi_mux,
        in2    => mem_data_r,
        output => mem_mux_out
    );

   pc_source_mux: mux_4x1
    port map (
        sel => PCSource,
        a   => alu_result,
        b   => alu_out_r,
        c   => jump_address,
        d   => x"00000000",
        y   => next_pc
    );

    alu_lo_hi_m: mux_4x1
    port map (
        sel => alu_lo_hi,
        a   => alu_out_r,
        b   => lo_r,
        c   => hi_r,
        d   => x"00000000",
        y   => alu_lo_hi_mux
    );

    RegFile: registerfile
    port map (
        clk          => clk,
        rst          => rst,
        rd_addr0     => instr(25 downto 21),
        rd_addr1     => instr(20 downto 16),
        wr_addr      => ir_mux_out, 
        wr_en        => RegWrite_plus,
        wr_data      => mem_mux_out,
        rd_data0     => reg_data1,
        rd_data1     => reg_data2,
        PC_4         => pc_out, ----
        JumpAndLink  => JumpAndLink
    );


    ConcatJump : concat
        port map (
            old_pc      => pc_out(31 downto 28),
            shifted_ir  => shifted_ir_ext,
            shifted_pc  => jump_address
        );

    opcode <= instr(31 downto 26);
    ir_full <= instr(31 downto 0);

end bhv;

