-- Tyla Hart
-- Section 11086

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controller is
    port(
        clk, rst : in std_logic;
        opcode : in std_logic_vector(5 downto 0);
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
end controller;

architecture bhv of controller is
    type STATE_TYPE is (
        INSTRUCTION_FETCH, LOAD_IR, INSTRUCTION_DECODE, WAIT_S, --R_TYPE_MEM_LOAD,
        R_TYPE_EXECUTION, I_TYPE_EXECUTION, I_TYPE_MEM_LOAD, LOAD_ADDY,
        R_TYPE_COMPLETION, I_TYPE_COMPLETION, MEMORY_ACCESS_WRITE_AFTER,
        MEMORY_ADDRESS_COMPUTATION,
        MEMORY_ACCESS_READ, LOAD_MEMORY_DATA_REG, MEMORY_READ_COMPLETION,
        MEMORY_ACCESS_WRITE,
        BRANCH_COMPLETION,
        WRITE_RETURN_ADDR,
        JUMP, JUMP_REGISTER, WAIT_AFTER_JUMP,
        HALT
    );
    signal state, next_state : STATE_TYPE := INSTRUCTION_FETCH;
    signal opcode_ext : std_logic_vector(7 downto 0):= x"00";
    signal bool_start_inc_pc : std_logic := '0';
begin

    process(clk, rst)
    begin
        if rst = '1' then
            state <= INSTRUCTION_FETCH;
        elsif rising_edge(clk) then
            state <= next_state;
        end if;
    end process;

    opcode_ext <= "00" & opcode;

    process(state, opcode_ext)
    begin
        -- default signal values
        pcwrite <= '0'; pcwritecond <= '0'; IorD <= '0'; 
        memread <= '0'; memwrite <= '0'; memtoreg <= '0';
        irwrite <= '0'; JumpAndLink <= '0'; isSigned <= '0';
        PCSource <= "00"; ALUSrcA <= '0'; ALUSrcB <= "00";
        RegWrite <= '0'; RegDst <= '0'; ALUOp <= opcode;
        using_lo_hi_reg <= '0';
        

        case state is
            when INSTRUCTION_FETCH =>
                if bool_start_inc_pc = '0' then
                    ALUOp <= "100000";
                else
                    ALUOp <= "001001";
                end if;
                --ALUOp <= "001001";
                memread <= '1'; 
                if bool_start_inc_pc <= '1' then
                    pcwrite <= '1';
                else
                    pcwrite <= '0';
                end if;
                
                ALUSrcB <= "01"; PCSource <= "00";
                next_state <= WAIT_S;
                ALUSrcA <= '0';
                irwrite <= '1';

            when WAIT_S =>
                -- if opcode_ext = x"03" then
                --     PCSource <= "01";
                -- end if;
                next_state <= LOAD_IR;

            when LOAD_IR =>
                next_state <= INSTRUCTION_DECODE;
                

            when INSTRUCTION_DECODE =>
                bool_start_inc_pc <= '1'; 
                ALUSrcB <= "11"; ALUSrcA <= '0';
                isSigned <= '1';
                case opcode_ext is
                    when x"23" | x"2B" => --lw/sw
                        next_state <= MEMORY_ADDRESS_COMPUTATION;
                    when x"00" => --r-type --note to self: jr instr is included
                        next_state <= R_TYPE_EXECUTION;
                    when x"09" | x"0C" | x"0D" | x"0E" | x"10" => --I-type
                        next_state <= I_TYPE_MEM_LOAD;
                    when x"04" | x"05" => -- branch-type
                        next_state <= BRANCH_COMPLETION;
                    when x"02" => -- j
                        next_state <= JUMP;
                    when x"03" => --jal
                        next_state <= WRITE_RETURN_ADDR;
                    when others => 
                        next_state <= HALT;
                end case;

            
            when R_TYPE_EXECUTION =>
                using_lo_hi_reg <= '1';
                ALUSrcA <= '1'; ALUSrcB <= "00";
                next_state <= R_TYPE_COMPLETION;

            when R_TYPE_COMPLETION =>
                RegDst <= '1'; RegWrite <= '1'; memtoreg <= '0';
                next_state <= INSTRUCTION_FETCH;

            when I_TYPE_MEM_LOAD =>
                next_state <= I_TYPE_EXECUTION;

            when I_TYPE_EXECUTION =>
                ALUSrcA <= '1'; ALUSrcB <= "10"; isSigned <= '1';
                --pcwrite <= '1';
                next_state <= I_TYPE_COMPLETION;

            when I_TYPE_COMPLETION =>
                RegDst <= '0'; RegWrite <= '1'; memtoreg <= '0';
                next_state <= INSTRUCTION_FETCH;
                --IorD <= '1';

            when MEMORY_ADDRESS_COMPUTATION =>
                ALUSrcA <= '1'; ALUSrcB <= "10";
                if opcode_ext = x"23" then  -- lw
                    next_state <= MEMORY_ACCESS_READ;
                else                       -- sw
                    next_state <= LOAD_ADDY;
                end if;

            when MEMORY_ACCESS_READ =>
                memread <= '1'; IorD <= '1';
                next_state <= LOAD_MEMORY_DATA_REG;

             when LOAD_MEMORY_DATA_REG =>
                 next_state <= MEMORY_READ_COMPLETION;

            when MEMORY_READ_COMPLETION =>
                memtoreg <= '1'; RegWrite <= '1'; RegDst <= '0';
                next_state <= INSTRUCTION_FETCH;

            when LOAD_ADDY =>
                next_state <= MEMORY_ACCESS_WRITE;
                if ir_full(15 downto 0) = x"FFFC" then
                    ALUSrcB <= "10";
                else 
                    ALUSrcB <= "11";
                end if;
                ALUSrcA <= '1';

            when MEMORY_ACCESS_WRITE =>
                memwrite <= '1'; IorD <= '1';
                next_state <= MEMORY_ACCESS_WRITE_AFTER;

            when MEMORY_ACCESS_WRITE_AFTER =>
                next_state <= INSTRUCTION_FETCH;    
                

            when BRANCH_COMPLETION =>
                ALUSrcA <= '1'; ALUSrcB <= "00";
                pcwritecond <= '1'; PCSource <= "01";
                next_state <= INSTRUCTION_FETCH;

            when WRITE_RETURN_ADDR =>
                JumpAndLink <= '1'; RegWrite <= '1';
                pcwrite <= '1'; PCSource <= "10";
                next_state <= WAIT_AFTER_JUMP;


            when JUMP =>
                pcwrite <= '1'; PCSource <= "10";
                next_state <= WAIT_AFTER_JUMP;

            when WAIT_AFTER_JUMP =>
                next_state <= INSTRUCTION_FETCH;

            when JUMP_REGISTER =>
                pcwrite <= '1'; PCSource <= "00"; 
                next_state <= INSTRUCTION_FETCH;

            when HALT =>
                pcwrite <= '0';
                next_state <= HALT;

        end case;
    end process;
end bhv;