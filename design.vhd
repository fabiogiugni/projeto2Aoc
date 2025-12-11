-- PC.vhd (corrigido: usa um sinal interno pc_reg)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity PC is
    Port (
        clk   : in  STD_LOGIC;
        reset : in  STD_LOGIC;
        stall : in  STD_LOGIC;
        din   : in  STD_LOGIC_VECTOR (31 downto 0);
        dout  : out STD_LOGIC_VECTOR (31 downto 0)
    );
end PC;

architecture Behavioral of PC is
    signal pc_reg : STD_LOGIC_VECTOR (31 downto 0) := (others => '0');
begin
    -- drive the output from the internal register
    dout <= pc_reg;

    process(clk, reset)
    begin
        if reset = '1' then
            pc_reg <= (others => '0');
        elsif rising_edge(clk) then
            if stall = '0' then
                pc_reg <= din;
            else
                -- nada a ler/escrever em dout: mantém pc_reg
                -- pc_reg <= pc_reg;  -- opcional e redundante
            end if;
        end if;
    end process;
end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Instruction_Memory is
    Port ( dir : in  STD_LOGIC_VECTOR (31 downto 0);
           instr : out  STD_LOGIC_VECTOR (31 downto 0));
end Instruction_Memory;

architecture Behavioral of Instruction_Memory is

    type mem is array(0 to 511) of std_logic_vector(7 downto 0);
    		-- Load here your software.

--		Example code:
--		addi $s1, $0, 6
--		addi $s2, $0, 4
--
--		add $s3, $s3, $s2
--		addi $s0, $s0, 1
--		# The result is stored in $s3 memory position
--		add.s $f2, $f0, $f1
--		mul.s $f3, $f0, $f1

    constant code : mem := (
        x"20",x"11",x"00",x"06",  --addi $s1, $0, 6
        x"20",x"12",x"00",x"04",  --addi $s2, $0, 4
        x"00",x"00",x"00",x"00",
        x"00",x"00",x"00",x"00",
        x"00",x"00",x"00",x"00",
        x"00",x"00",x"00",x"00",
        x"00",x"00",x"00",x"00",
        x"02",x"32",x"98",x"20",  --add $s3, $s1, $s2
        x"46",x"01",x"00",x"80",  --add.s $f2, $f0, $f1
        x"46",x"01",x"00",x"C2",  --mul.s $f3, $f0, $f1

        others => x"00"
    );

    -- checa se vetor tem X/Z
    function has_unknown(v : std_logic_vector) return boolean is
    begin
        for i in v'range loop
            if v(i) = 'X' or v(i) = 'Z' then
                return true;
            end if;
        end loop;
        return false;
    end function;

begin

    process(dir)
        variable idx : integer;
        variable low9 : unsigned(8 downto 0);
    begin
        if has_unknown(dir) then
            -- endereço indefinido: devolve NOP (instrução 0)
            instr <= (others => '0');
            report "Instruction_Memory: dir had unknown bits, returning NOP" severity warning;
        else
            -- use só os 9 LSB do endereço (0..511) para indexar bytes
            low9 := unsigned(dir(8 downto 0));
            idx := to_integer(low9);  -- 0..511 safe

            -- lê 4 bytes de forma segura (wrap-around com mod 512)
            instr(31 downto 24) <= code((idx + 0) mod 512);
            instr(23 downto 16) <= code((idx + 1) mod 512);
            instr(15 downto 8)  <= code((idx + 2) mod 512);
            instr(7 downto 0)   <= code((idx + 3) mod 512);
        end if;
    end process;

end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity MainDecoder is
    Port ( opcode : in  STD_LOGIC_VECTOR(5 downto 0);
           RegWrite : out  STD_LOGIC;
           RegDst : out  STD_LOGIC;
           ALUSrc : out  STD_LOGIC;
           Branch : out  STD_LOGIC;
           MemWrite : out  STD_LOGIC;
           MemtoReg : out  STD_LOGIC;
           ALUOp : out  STD_LOGIC_VECTOR(1 downto 0);
             Jump : out  STD_LOGIC);
end MainDecoder;

architecture Behavioral of MainDecoder is
 signal controls: std_logic_vector(8 downto 0);
begin

process(opcode)
	begin
	case opcode is
		when "000000" => controls <= "110000010";
		when "100011" => controls <= "101001000";
		when "101011" => controls <= "001010000";
		when "000100" => controls <= "000100001";
		when "001000" => controls <= "101000000";
		when "000010" => controls <= "000000100";
        when "010001" => controls <= "000000000";
		when others   => controls <= (others => '0');
	end case;
	end process;
	
	regwrite	<=controls(8);
	regdst	<=controls(7);
	alusrc	<=controls(6);
	branch	<=controls(5);
	memwrite	<=controls(4);
	memtoreg	<=controls(3);
	jump		<=controls(2);
	aluop		<=controls(1 downto 0);
	
	
end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity ALUdecoder is
    Port ( ALUop : in  STD_LOGIC_VECTOR (1 downto 0);
           funct : in  STD_LOGIC_VECTOR (5 downto 0);
           ALUctrl : out  STD_LOGIC_VECTOR (2 downto 0));
end ALUdecoder;

architecture Behavioral of ALUdecoder is

begin

	process(aluop,funct)
	begin
		case aluop is
			when "00" => aluctrl <="010";
			when "01" => aluctrl	<="110";
			when others => case funct is 
				when "100000" => aluctrl <= "010";
				when "100010" => aluctrl <= "110";
				when "100100" => aluctrl <= "000";
				when "100101" => aluctrl <= "001";
				when "101010" => aluctrl <= "111";
				when others   => aluctrl <= (others => 'X');
			end case;
		end case;
	end process;
				
end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ControlUnit is
    Port ( OpCode : in  STD_LOGIC_VECTOR (5 downto 0);
           Funct : in  STD_LOGIC_VECTOR (5 downto 0);
           MemtoReg : out  STD_LOGIC;
           MemWrite : out  STD_LOGIC;
           Branch : out  STD_LOGIC;
           AluSrc : out  STD_LOGIC;
           RegDst : out  STD_LOGIC;
           RegWrite : out  STD_LOGIC;
			  jump : out std_logic;
           AluCtrl : out  STD_LOGIC_VECTOR (2 downto 0));
end ControlUnit;

architecture Behavioral of ControlUnit is
	COMPONENT MainDecoder
	PORT(
		opcode : IN std_logic_vector(5 downto 0);          
		RegWrite : OUT std_logic;
		RegDst : OUT std_logic;
		ALUSrc : OUT std_logic;
		Branch : OUT std_logic;
		MemWrite : OUT std_logic;
		MemtoReg : OUT std_logic;
		ALUOp : OUT std_logic_vector(1 downto 0);
		Jump : OUT std_logic
		);
	END COMPONENT;
	
	COMPONENT ALUdecoder
	PORT(
		ALUop : IN std_logic_vector(1 downto 0);
		funct : IN std_logic_vector(5 downto 0);          
		ALUctrl : OUT std_logic_vector(2 downto 0)
		);
	END COMPONENT;

	signal opalu:std_logic_vector(1 downto 0);

begin

Inst_MainDecoder: MainDecoder PORT MAP(
		opcode => opcode,
		RegWrite => regwrite,
		RegDst => regdst,
		ALUSrc => alusrc ,
		Branch => branch,
		MemWrite => memwrite,
		MemtoReg => memtoreg,
		ALUOp => opalu,
		Jump => jump
	);

Inst_ALUdecoder: ALUdecoder PORT MAP(
		ALUop => opalu,
		funct => funct,
		ALUctrl => aluctrl
	);
	
end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Register_File is
    Port (
        clk : in  STD_LOGIC;
        we3 : in  STD_LOGIC;
        A1  : in  STD_LOGIC_VECTOR (4 downto 0);
        A2  : in  STD_LOGIC_VECTOR (4 downto 0);
        A3  : in  STD_LOGIC_VECTOR (4 downto 0);
        RD1 : out STD_LOGIC_VECTOR (31 downto 0);
        RD2 : out STD_LOGIC_VECTOR (31 downto 0);
        WD3 : in  STD_LOGIC_VECTOR (31 downto 0);
        -- debug probe
        probe_index : in  STD_LOGIC_VECTOR(4 downto 0);
        probe_data  : out STD_LOGIC_VECTOR(31 downto 0)
    );
end Register_File;

architecture Behavioral of Register_File is

    type ram_type is array(0 to 31) of std_logic_vector(31 downto 0);
    -- inicializa todos os registradores com zero
    signal ram : ram_type := (others => (others => '0'));

begin

    -- escrita síncrona (mantém x0 sempre zero: não escreve no endereço 0)
    process(clk)
    begin
        if rising_edge(clk) then
            if we3 = '1' then
                if to_integer(unsigned(A3)) /= 0 then
                    ram(to_integer(unsigned(A3))) <= WD3;
                end if;
            end if;
        end if;
    end process;

    -- leitura combinacional (x0 sempre zero)
    process(A1, A2, ram)
    begin
        if to_integer(unsigned(A1)) = 0 then
            RD1 <= (others => '0');
        else
            RD1 <= ram(to_integer(unsigned(A1)));
        end if;

        if to_integer(unsigned(A2)) = 0 then
            RD2 <= (others => '0');
        else
            RD2 <= ram(to_integer(unsigned(A2)));
        end if;
    end process;

    -- probe combinacional para depuração
    process(probe_index, ram)
        variable idx : integer;
    begin
        idx := to_integer(unsigned(probe_index));
        if idx >= 0 and idx <= 31 then
            probe_data <= ram(idx);
        else
            probe_data <= (others => 'X');
        end if;
    end process;

end Behavioral;

--------------------------------------------------------------------------------
--                  RightShifterSticky26_by_max_25_comb_uid4
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca (2008-2011), Florent de Dinechin (2008-2019)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X S
-- Output signals: R Sticky
--  approx. input signal timings: X: 2.250000nsS: 4.360000ns
--  approx. output signal timings: R: 5.460000nsSticky: 7.750000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity RightShifterSticky26_by_max_25_comb_uid4 is
    port (X : in  std_logic_vector(25 downto 0);
          S : in  std_logic_vector(4 downto 0);
          R : out  std_logic_vector(25 downto 0);
          Sticky : out  std_logic   );
end entity;

architecture arch of RightShifterSticky26_by_max_25_comb_uid4 is
signal ps :  std_logic_vector(4 downto 0);
   -- timing of ps: 4.360000ns
signal Xpadded :  std_logic_vector(25 downto 0);
   -- timing of Xpadded: 2.250000ns
signal level5 :  std_logic_vector(25 downto 0);
   -- timing of level5: 2.250000ns
signal stk4 :  std_logic;
   -- timing of stk4: 4.950000ns
signal level4 :  std_logic_vector(25 downto 0);
   -- timing of level4: 4.360000ns
signal stk3 :  std_logic;
   -- timing of stk3: 5.520000ns
signal level3 :  std_logic_vector(25 downto 0);
   -- timing of level3: 4.910000ns
signal stk2 :  std_logic;
   -- timing of stk2: 6.080000ns
signal level2 :  std_logic_vector(25 downto 0);
   -- timing of level2: 4.910000ns
signal stk1 :  std_logic;
   -- timing of stk1: 6.640000ns
signal level1 :  std_logic_vector(25 downto 0);
   -- timing of level1: 5.460000ns
signal stk0 :  std_logic;
   -- timing of stk0: 7.200000ns
signal level0 :  std_logic_vector(25 downto 0);
   -- timing of level0: 5.460000ns
signal stk :  std_logic;
   -- timing of stk: 7.750000ns
begin
   ps<= S;
   Xpadded <= X;
   level5<= Xpadded;
   stk4 <= '1' when (level5(15 downto 0)/="0000000000000000" and ps(4)='1')   else '0';
   level4 <=  level5 when  ps(4)='0'    else (15 downto 0 => '0') & level5(25 downto 16);
   stk3 <= '1' when (level4(7 downto 0)/="00000000" and ps(3)='1') or stk4 ='1'   else '0';
   level3 <=  level4 when  ps(3)='0'    else (7 downto 0 => '0') & level4(25 downto 8);
   stk2 <= '1' when (level3(3 downto 0)/="0000" and ps(2)='1') or stk3 ='1'   else '0';
   level2 <=  level3 when  ps(2)='0'    else (3 downto 0 => '0') & level3(25 downto 4);
   stk1 <= '1' when (level2(1 downto 0)/="00" and ps(1)='1') or stk2 ='1'   else '0';
   level1 <=  level2 when  ps(1)='0'    else (1 downto 0 => '0') & level2(25 downto 2);
   stk0 <= '1' when (level1(0 downto 0)/="0" and ps(0)='1') or stk1 ='1'   else '0';
   level0 <=  level1 when  ps(0)='0'    else (0 downto 0 => '0') & level1(25 downto 1);
   stk <= stk0;
   R <= level0;
   Sticky <= stk;
end architecture;

--------------------------------------------------------------------------------
--                           IntAdder_27_comb_uid6
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca, Florent de Dinechin (2008-2016)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y Cin
-- Output signals: R
--  approx. input signal timings: X: 2.250000nsY: 6.010000nsCin: 7.750000ns
--  approx. output signal timings: R: 9.010000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity IntAdder_27_comb_uid6 is
    port (X : in  std_logic_vector(26 downto 0);
          Y : in  std_logic_vector(26 downto 0);
          Cin : in  std_logic;
          R : out  std_logic_vector(26 downto 0)   );
end entity;

architecture arch of IntAdder_27_comb_uid6 is
signal Rtmp :  std_logic_vector(26 downto 0);
   -- timing of Rtmp: 9.010000ns
begin
   Rtmp <= X + Y + Cin;
   R <= Rtmp;
end architecture;

--------------------------------------------------------------------------------
--                              LZC_26_comb_uid8
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Florent de Dinechin, Bogdan Pasca (2007)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: I
-- Output signals: O
--  approx. input signal timings: I: 9.010000ns
--  approx. output signal timings: O: 12.930000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity LZC_26_comb_uid8 is
    port (I : in  std_logic_vector(25 downto 0);
          O : out  std_logic_vector(4 downto 0)   );
end entity;

architecture arch of LZC_26_comb_uid8 is
signal level5 :  std_logic_vector(30 downto 0);
   -- timing of level5: 9.010000ns
signal digit4 :  std_logic;
   -- timing of digit4: 9.600000ns
signal level4 :  std_logic_vector(14 downto 0);
   -- timing of level4: 10.150000ns
signal digit3 :  std_logic;
   -- timing of digit3: 10.720000ns
signal level3 :  std_logic_vector(6 downto 0);
   -- timing of level3: 11.270000ns
signal digit2 :  std_logic;
   -- timing of digit2: 11.830000ns
signal level2 :  std_logic_vector(2 downto 0);
   -- timing of level2: 12.380000ns
signal lowBits :  std_logic_vector(1 downto 0);
   -- timing of lowBits: 12.930000ns
signal outHighBits :  std_logic_vector(2 downto 0);
   -- timing of outHighBits: 11.830000ns
begin
   -- pad input to the next power of two minus 1
   level5 <= I & "11111";
   -- Main iteration for large inputs
   digit4<= '1' when level5(30 downto 15) = "0000000000000000" else '0';
   level4<= level5(14 downto 0) when digit4='1' else level5(30 downto 16);
   digit3<= '1' when level4(14 downto 7) = "00000000" else '0';
   level3<= level4(6 downto 0) when digit3='1' else level4(14 downto 8);
   digit2<= '1' when level3(6 downto 3) = "0000" else '0';
   level2<= level3(2 downto 0) when digit2='1' else level3(6 downto 4);
   -- Finish counting with one LUT
   with level2  select  lowBits <= 
      "11" when "000",
      "10" when "001",
      "01" when "010",
      "01" when "011",
      "00" when others;
   outHighBits <= digit4 & digit3 & digit2 & "";
   O <= outHighBits & lowBits ;
end architecture;

--------------------------------------------------------------------------------
--                     LeftShifter27_by_max_26_comb_uid10
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca (2008-2011), Florent de Dinechin (2008-2019)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X S
-- Output signals: R
--  approx. input signal timings: X: 9.010000nsS: 14.520000ns
--  approx. output signal timings: R: 16.727692ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity LeftShifter27_by_max_26_comb_uid10 is
    port (X : in  std_logic_vector(26 downto 0);
          S : in  std_logic_vector(4 downto 0);
          R : out  std_logic_vector(52 downto 0)   );
end entity;

architecture arch of LeftShifter27_by_max_26_comb_uid10 is
signal ps :  std_logic_vector(4 downto 0);
   -- timing of ps: 14.520000ns
signal level0 :  std_logic_vector(26 downto 0);
   -- timing of level0: 9.010000ns
signal level1 :  std_logic_vector(27 downto 0);
   -- timing of level1: 14.520000ns
signal level2 :  std_logic_vector(29 downto 0);
   -- timing of level2: 15.531538ns
signal level3 :  std_logic_vector(33 downto 0);
   -- timing of level3: 15.531538ns
signal level4 :  std_logic_vector(41 downto 0);
   -- timing of level4: 16.727692ns
signal level5 :  std_logic_vector(57 downto 0);
   -- timing of level5: 16.727692ns
begin
   ps<= S;
   level0<= X;
   level1<= level0 & (0 downto 0 => '0') when ps(0)= '1' else     (0 downto 0 => '0') & level0;
   level2<= level1 & (1 downto 0 => '0') when ps(1)= '1' else     (1 downto 0 => '0') & level1;
   level3<= level2 & (3 downto 0 => '0') when ps(2)= '1' else     (3 downto 0 => '0') & level2;
   level4<= level3 & (7 downto 0 => '0') when ps(3)= '1' else     (7 downto 0 => '0') & level3;
   level5<= level4 & (15 downto 0 => '0') when ps(4)= '1' else     (15 downto 0 => '0') & level4;
   R <= level5(52 downto 0);
end architecture;

--------------------------------------------------------------------------------
--                           IntAdder_31_comb_uid13
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca, Florent de Dinechin (2008-2016)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y Cin
-- Output signals: R
--  approx. input signal timings: X: 16.727692nsY: 0.000000nsCin: 18.317692ns
--  approx. output signal timings: R: 19.617692ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity IntAdder_31_comb_uid13 is
    port (X : in  std_logic_vector(30 downto 0);
          Y : in  std_logic_vector(30 downto 0);
          Cin : in  std_logic;
          R : out  std_logic_vector(30 downto 0)   );
end entity;

architecture arch of IntAdder_31_comb_uid13 is
signal Rtmp :  std_logic_vector(30 downto 0);
   -- timing of Rtmp: 19.617692ns
begin
   Rtmp <= X + Y + Cin;
   R <= Rtmp;
end architecture;

--------------------------------------------------------------------------------
--                          IEEEFPAdd_8_23_comb_uid2
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Florent de Dinechin, Valentin Huguet (2016)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y
-- Output signals: R
--  approx. input signal timings: X: 0.000000nsY: 0.000000ns
--  approx. output signal timings: R: 21.277692ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity IEEEFPAdd_8_23_comb_uid2 is
    port (X : in  std_logic_vector(31 downto 0);
          Y : in  std_logic_vector(31 downto 0);
          R : out  std_logic_vector(31 downto 0)   );
end entity;

architecture arch of IEEEFPAdd_8_23_comb_uid2 is
   component RightShifterSticky26_by_max_25_comb_uid4 is
      port ( X : in  std_logic_vector(25 downto 0);
             S : in  std_logic_vector(4 downto 0);
             R : out  std_logic_vector(25 downto 0);
             Sticky : out  std_logic   );
   end component;

   component IntAdder_27_comb_uid6 is
      port ( X : in  std_logic_vector(26 downto 0);
             Y : in  std_logic_vector(26 downto 0);
             Cin : in  std_logic;
             R : out  std_logic_vector(26 downto 0)   );
   end component;

   component LZC_26_comb_uid8 is
      port ( I : in  std_logic_vector(25 downto 0);
             O : out  std_logic_vector(4 downto 0)   );
   end component;

   component LeftShifter27_by_max_26_comb_uid10 is
      port ( X : in  std_logic_vector(26 downto 0);
             S : in  std_logic_vector(4 downto 0);
             R : out  std_logic_vector(52 downto 0)   );
   end component;

   component IntAdder_31_comb_uid13 is
      port ( X : in  std_logic_vector(30 downto 0);
             Y : in  std_logic_vector(30 downto 0);
             Cin : in  std_logic;
             R : out  std_logic_vector(30 downto 0)   );
   end component;

signal expFracX :  std_logic_vector(30 downto 0);
   -- timing of expFracX: 0.000000ns
signal expFracY :  std_logic_vector(30 downto 0);
   -- timing of expFracY: 0.000000ns
signal expXmExpY :  std_logic_vector(8 downto 0);
   -- timing of expXmExpY: 1.080000ns
signal expYmExpX :  std_logic_vector(8 downto 0);
   -- timing of expYmExpX: 1.080000ns
signal swap :  std_logic;
   -- timing of swap: 1.150000ns
signal newX :  std_logic_vector(31 downto 0);
   -- timing of newX: 1.700000ns
signal newY :  std_logic_vector(31 downto 0);
   -- timing of newY: 1.700000ns
signal expDiff :  std_logic_vector(8 downto 0);
   -- timing of expDiff: 1.700000ns
signal expNewX :  std_logic_vector(7 downto 0);
   -- timing of expNewX: 1.700000ns
signal expNewY :  std_logic_vector(7 downto 0);
   -- timing of expNewY: 1.700000ns
signal signNewX :  std_logic;
   -- timing of signNewX: 1.700000ns
signal signNewY :  std_logic;
   -- timing of signNewY: 1.700000ns
signal EffSub :  std_logic;
   -- timing of EffSub: 2.250000ns
signal xExpFieldZero :  std_logic;
   -- timing of xExpFieldZero: 2.250000ns
signal yExpFieldZero :  std_logic;
   -- timing of yExpFieldZero: 2.250000ns
signal xExpFieldAllOnes :  std_logic;
   -- timing of xExpFieldAllOnes: 2.250000ns
signal yExpFieldAllOnes :  std_logic;
   -- timing of yExpFieldAllOnes: 2.250000ns
signal xSigFieldZero :  std_logic;
   -- timing of xSigFieldZero: 2.250000ns
signal ySigFieldZero :  std_logic;
   -- timing of ySigFieldZero: 2.250000ns
signal xIsNaN :  std_logic;
   -- timing of xIsNaN: 2.800000ns
signal yIsNaN :  std_logic;
   -- timing of yIsNaN: 2.800000ns
signal xIsInfinity :  std_logic;
   -- timing of xIsInfinity: 2.800000ns
signal yIsInfinity :  std_logic;
   -- timing of yIsInfinity: 2.800000ns
signal xIsZero :  std_logic;
   -- timing of xIsZero: 2.800000ns
signal yIsZero :  std_logic;
   -- timing of yIsZero: 2.800000ns
signal bothSubNormals :  std_logic;
   -- timing of bothSubNormals: 2.800000ns
signal resultIsNaN :  std_logic;
   -- timing of resultIsNaN: 3.350000ns
signal significandNewX :  std_logic_vector(23 downto 0);
   -- timing of significandNewX: 2.250000ns
signal significandNewY :  std_logic_vector(23 downto 0);
   -- timing of significandNewY: 2.250000ns
signal allShiftedOut :  std_logic;
   -- timing of allShiftedOut: 2.770000ns
signal rightShiftValue :  std_logic_vector(4 downto 0);
   -- timing of rightShiftValue: 3.320000ns
signal shiftCorrection :  std_logic;
   -- timing of shiftCorrection: 2.800000ns
signal finalRightShiftValue :  std_logic_vector(4 downto 0);
   -- timing of finalRightShiftValue: 4.360000ns
signal significandY00 :  std_logic_vector(25 downto 0);
   -- timing of significandY00: 2.250000ns
signal shiftedSignificandY :  std_logic_vector(25 downto 0);
   -- timing of shiftedSignificandY: 5.460000ns
signal stickyLow :  std_logic;
   -- timing of stickyLow: 7.750000ns
signal summandY :  std_logic_vector(26 downto 0);
   -- timing of summandY: 6.010000ns
signal summandX :  std_logic_vector(26 downto 0);
   -- timing of summandX: 2.250000ns
signal carryIn :  std_logic;
   -- timing of carryIn: 7.750000ns
signal significandZ :  std_logic_vector(26 downto 0);
   -- timing of significandZ: 9.010000ns
signal z1 :  std_logic;
   -- timing of z1: 9.010000ns
signal z0 :  std_logic;
   -- timing of z0: 9.010000ns
signal lzcZInput :  std_logic_vector(25 downto 0);
   -- timing of lzcZInput: 9.010000ns
signal lzc :  std_logic_vector(4 downto 0);
   -- timing of lzc: 12.930000ns
signal leftShiftVal :  std_logic_vector(4 downto 0);
   -- timing of leftShiftVal: 14.520000ns
signal normalizedSignificand :  std_logic_vector(52 downto 0);
   -- timing of normalizedSignificand: 16.727692ns
signal significandPreRound :  std_logic_vector(22 downto 0);
   -- timing of significandPreRound: 16.727692ns
signal lsb :  std_logic;
   -- timing of lsb: 16.727692ns
signal roundBit :  std_logic;
   -- timing of roundBit: 16.727692ns
signal stickyBit :  std_logic;
   -- timing of stickyBit: 17.767692ns
signal deltaExp :  std_logic_vector(7 downto 0);
   -- timing of deltaExp: 12.930000ns
signal fullCancellation :  std_logic;
   -- timing of fullCancellation: 13.930000ns
signal expPreRound :  std_logic_vector(7 downto 0);
   -- timing of expPreRound: 14.000000ns
signal expSigPreRound :  std_logic_vector(30 downto 0);
   -- timing of expSigPreRound: 16.727692ns
signal roundUpBit :  std_logic;
   -- timing of roundUpBit: 18.317692ns
signal expSigR :  std_logic_vector(30 downto 0);
   -- timing of expSigR: 19.617692ns
signal resultIsZero :  std_logic;
   -- timing of resultIsZero: 20.727692ns
signal resultIsInf :  std_logic;
   -- timing of resultIsInf: 20.727692ns
signal constInf :  std_logic_vector(30 downto 0);
   -- timing of constInf: 0.000000ns
signal constNaN :  std_logic_vector(30 downto 0);
   -- timing of constNaN: 0.000000ns
signal expSigR2 :  std_logic_vector(30 downto 0);
   -- timing of expSigR2: 21.277692ns
signal signR :  std_logic;
   -- timing of signR: 21.277692ns
signal computedR :  std_logic_vector(31 downto 0);
   -- timing of computedR: 21.277692ns
begin

   -- Exponent difference and swap
   expFracX <= X(30 downto 0);
   expFracY <= Y(30 downto 0);
   expXmExpY <= ('0' & X(30 downto 23)) - ('0'  & Y(30 downto 23)) ;
   expYmExpX <= ('0' & Y(30 downto 23)) - ('0'  & X(30 downto 23)) ;
   swap <= '0' when expFracX >= expFracY else '1';
   newX <= X when swap = '0' else Y;
   newY <= Y when swap = '0' else X;
   expDiff <= expXmExpY when swap = '0' else expYmExpX;
   expNewX <= newX(30 downto 23);
   expNewY <= newY(30 downto 23);
   signNewX <= newX(31);
   signNewY <= newY(31);
   EffSub <= signNewX xor signNewY;
   -- Special case dectection
   xExpFieldZero <= '1' when expNewX="00000000" else '0';
   yExpFieldZero <= '1' when expNewY="00000000" else '0';
   xExpFieldAllOnes <= '1' when expNewX="11111111" else '0';
   yExpFieldAllOnes <= '1' when expNewY="11111111" else '0';
   xSigFieldZero <= '1' when newX(22 downto 0)="00000000000000000000000" else '0';
   ySigFieldZero <= '1' when newY(22 downto 0)="00000000000000000000000" else '0';
   xIsNaN <= xExpFieldAllOnes and not xSigFieldZero;
   yIsNaN <= yExpFieldAllOnes and not ySigFieldZero;
   xIsInfinity <= xExpFieldAllOnes and xSigFieldZero;
   yIsInfinity <= yExpFieldAllOnes and ySigFieldZero;
   xIsZero <= xExpFieldZero and xSigFieldZero;
   yIsZero <= yExpFieldZero and ySigFieldZero;
   bothSubNormals <=  xExpFieldZero and yExpFieldZero;
   resultIsNaN <=  xIsNaN or yIsNaN  or  (xIsInfinity and yIsInfinity and EffSub);
   significandNewX <= not(xExpFieldZero) & newX(22 downto 0);
   significandNewY <= not(yExpFieldZero) & newY(22 downto 0);

   -- Significand alignment
   allShiftedOut <= '1' when (expDiff >= 26) else '0';
   rightShiftValue <= expDiff(4 downto 0) when allShiftedOut='0' else CONV_STD_LOGIC_VECTOR(26,5) ;
   shiftCorrection <= '1' when (yExpFieldZero='1' and xExpFieldZero='0') else '0'; -- only other cases are: both normal or both subnormal
   finalRightShiftValue <= rightShiftValue - ("0000" & shiftCorrection);
   significandY00 <= significandNewY & "00";
   RightShifterComponent: RightShifterSticky26_by_max_25_comb_uid4
      port map ( S => finalRightShiftValue,
                 X => significandY00,
                 R => shiftedSignificandY,
                 Sticky => stickyLow);
   summandY <= ('0' & shiftedSignificandY) xor (26 downto 0 => EffSub);


   -- Significand addition
   summandX <= '0' & significandNewX & '0' & '0';
   carryIn <= EffSub and not stickyLow;
   fracAdder: IntAdder_27_comb_uid6
      port map ( Cin => carryIn,
                 X => summandX,
                 Y => summandY,
                 R => significandZ);

   -- Cancellation detection, renormalization (see explanations in IEEEFPAdd.cpp) 
   z1 <=  significandZ(26); -- bit of weight 1
   z0 <=  significandZ(25); -- bit of weight 0
   lzcZInput <= significandZ(26 downto 1);
   IEEEFPAdd_8_23_comb_uid2LeadingZeroCounter: LZC_26_comb_uid8
      port map ( I => lzcZInput,
                 O => lzc);
   leftShiftVal <= 
      lzc when ((z1='1') or (z1='0' and z0='1' and xExpFieldZero='1') or (z1='0' and z0='0' and xExpFieldZero='0' and lzc<=expNewX)  or (xExpFieldZero='0' and lzc>=26) ) 
      else (expNewX(4 downto 0)) when (xExpFieldZero='0' and (lzc < 26) and (("000"&lzc)>=expNewX)) 
       else "0000"&'1';
   LeftShifterComponent: LeftShifter27_by_max_26_comb_uid10
      port map ( S => leftShiftVal,
                 X => significandZ,
                 R => normalizedSignificand);
   significandPreRound <= normalizedSignificand(25 downto 3); -- remove the implicit zero/one
   lsb <= normalizedSignificand(3);
   roundBit <= normalizedSignificand(2);
   stickyBit <= stickyLow or  normalizedSignificand(1)or  normalizedSignificand(0);
   deltaExp <=    -- value to subtract to exponent for normalization
      "00000000" when ( (z1='0' and z0='1' and xExpFieldZero='0')
          or  (z1='0' and z0='0' and xExpFieldZero='1') )
      else "11111111" when ( (z1='1')  or  (z1='0' and z0='1' and xExpFieldZero='1'))
      else ("000" & lzc)-'1' when (z1='0' and z0='0' and xExpFieldZero='0' and lzc<=expNewX and lzc<26)      else expNewX;
   fullCancellation <= '1' when (lzc>=26) else '0';
   expPreRound <= expNewX - deltaExp; -- we may have a first overflow here
   expSigPreRound <= expPreRound & significandPreRound; 
   -- Final rounding, with the mantissa overflowing in the exponent  
   roundUpBit <= '1' when roundBit='1' and (stickyBit='1' or (stickyBit='0' and lsb='1')) else '0';
   roundingAdder: IntAdder_31_comb_uid13
      port map ( Cin => roundUpBit,
                 X => expSigPreRound,
                 Y => "0000000000000000000000000000000",
                 R => expSigR);
   -- Final packing
   resultIsZero <= '1' when (fullCancellation='1' and expSigR(30 downto 23)="00000000") else '0';
   resultIsInf <= '1' when resultIsNaN='0' and (((xIsInfinity='1' and yIsInfinity='1'  and EffSub='0')  or (xIsInfinity='0' and yIsInfinity='1')  or (xIsInfinity='1' and yIsInfinity='0')  or  (expSigR(30 downto 23)="11111111"))) else '0';
   constInf <= "11111111" & "00000000000000000000000";
   constNaN <= "1111111111111111111111111111111";
   expSigR2 <= constInf when resultIsInf='1' else constNaN when resultIsNaN='1' else expSigR;
   signR <= '0' when ((resultIsNaN='1'  or (resultIsZero='1' and xIsInfinity='0' and yIsInfinity='0')) and (xIsZero='0' or yIsZero='0' or (signNewX /= signNewY)) )  else signNewX;
   computedR <= signR & expSigR2;
   R <= computedR;
end architecture;

--------------------------------------------------------------------------------
--                      IntMultiplier_24x24_48_comb_uid5
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Martin Kumm, Florent de Dinechin, Andreas Böttcher, Kinga Illyes, Bogdan Popa, Bogdan Pasca, 2012-
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y
-- Output signals: R
--  approx. input signal timings: X: 0.000000nsY: 0.000000ns
--  approx. output signal timings: R: 0.000000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library std;
use std.textio.all;
library work;

entity IntMultiplier_24x24_48_comb_uid5 is
    port (X : in  std_logic_vector(23 downto 0);
          Y : in  std_logic_vector(23 downto 0);
          R : out  std_logic_vector(47 downto 0)   );
end entity;

architecture arch of IntMultiplier_24x24_48_comb_uid5 is
signal XX_m6 :  std_logic_vector(23 downto 0);
   -- timing of XX_m6: 0.000000ns
signal YY_m6 :  std_logic_vector(23 downto 0);
   -- timing of YY_m6: 0.000000ns
signal XX :  unsigned(-1+24 downto 0);
   -- timing of XX: 0.000000ns
signal YY :  unsigned(-1+24 downto 0);
   -- timing of YY: 0.000000ns
signal RR :  unsigned(-1+48 downto 0);
   -- timing of RR: 0.000000ns
begin
   XX_m6 <= X ;
   YY_m6 <= Y ;
   XX <= unsigned(X);
   YY <= unsigned(Y);
   RR <= XX*YY;
   R <= std_logic_vector(RR(47 downto 0));
end architecture;

--------------------------------------------------------------------------------
--                           IntAdder_33_comb_uid9
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca, Florent de Dinechin (2008-2016)
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y Cin
-- Output signals: R
--  approx. input signal timings: X: 2.180000nsY: 0.000000nsCin: 1.700000ns
--  approx. output signal timings: R: 3.500000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity IntAdder_33_comb_uid9 is
    port (X : in  std_logic_vector(32 downto 0);
          Y : in  std_logic_vector(32 downto 0);
          Cin : in  std_logic;
          R : out  std_logic_vector(32 downto 0)   );
end entity;

architecture arch of IntAdder_33_comb_uid9 is
signal Rtmp :  std_logic_vector(32 downto 0);
   -- timing of Rtmp: 3.500000ns
begin
   Rtmp <= X + Y + Cin;
   R <= Rtmp;
end architecture;

--------------------------------------------------------------------------------
--                         FPMult_8_23_uid2_comb_uid3
-- VHDL generated for DummyFPGA @ 0MHz
-- This operator is part of the Infinite Virtual Library FloPoCoLib
-- All rights reserved 
-- Authors: Bogdan Pasca, Florent de Dinechin 2008-2021
--------------------------------------------------------------------------------
-- combinatorial
-- Clock period (ns): inf
-- Target frequency (MHz): 0
-- Input signals: X Y
-- Output signals: R
--  approx. input signal timings: X: 0.000000nsY: 0.000000ns
--  approx. output signal timings: R: 3.500000ns

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
library std;
use std.textio.all;
library work;

entity FPMult_8_23_uid2_comb_uid3 is
    port (X : in  std_logic_vector(8+23+2 downto 0);
          Y : in  std_logic_vector(8+23+2 downto 0);
          R : out  std_logic_vector(8+23+2 downto 0)   );
end entity;

architecture arch of FPMult_8_23_uid2_comb_uid3 is
   component IntMultiplier_24x24_48_comb_uid5 is
      port ( X : in  std_logic_vector(23 downto 0);
             Y : in  std_logic_vector(23 downto 0);
             R : out  std_logic_vector(47 downto 0)   );
   end component;

   component IntAdder_33_comb_uid9 is
      port ( X : in  std_logic_vector(32 downto 0);
             Y : in  std_logic_vector(32 downto 0);
             Cin : in  std_logic;
             R : out  std_logic_vector(32 downto 0)   );
   end component;

signal sign :  std_logic;
   -- timing of sign: 0.050000ns
signal expX :  std_logic_vector(7 downto 0);
   -- timing of expX: 0.000000ns
signal expY :  std_logic_vector(7 downto 0);
   -- timing of expY: 0.000000ns
signal expSumPreSub :  std_logic_vector(9 downto 0);
   -- timing of expSumPreSub: 1.090000ns
signal bias :  std_logic_vector(9 downto 0);
   -- timing of bias: 0.000000ns
signal expSum :  std_logic_vector(9 downto 0);
   -- timing of expSum: 2.180000ns
signal sigX :  std_logic_vector(23 downto 0);
   -- timing of sigX: 0.000000ns
signal sigY :  std_logic_vector(23 downto 0);
   -- timing of sigY: 0.000000ns
signal sigProd :  std_logic_vector(47 downto 0);
   -- timing of sigProd: 0.000000ns
signal excSel :  std_logic_vector(3 downto 0);
   -- timing of excSel: 0.000000ns
signal exc :  std_logic_vector(1 downto 0);
   -- timing of exc: 0.050000ns
signal norm :  std_logic;
   -- timing of norm: 0.000000ns
signal expPostNorm :  std_logic_vector(9 downto 0);
   -- timing of expPostNorm: 2.180000ns
signal sigProdExt :  std_logic_vector(47 downto 0);
   -- timing of sigProdExt: 0.550000ns
signal expSig :  std_logic_vector(32 downto 0);
   -- timing of expSig: 2.180000ns
signal sticky :  std_logic;
   -- timing of sticky: 0.550000ns
signal guard :  std_logic;
   -- timing of guard: 1.150000ns
signal round :  std_logic;
   -- timing of round: 1.700000ns
signal expSigPostRound :  std_logic_vector(32 downto 0);
   -- timing of expSigPostRound: 3.500000ns
signal excPostNorm :  std_logic_vector(1 downto 0);
   -- timing of excPostNorm: 3.500000ns
signal finalExc :  std_logic_vector(1 downto 0);
   -- timing of finalExc: 3.500000ns
begin
   sign <= X(31) xor Y(31);
   expX <= X(30 downto 23);
   expY <= Y(30 downto 23);
   expSumPreSub <= ("00" & expX) + ("00" & expY);
   bias <= CONV_STD_LOGIC_VECTOR(127,10);
   expSum <= expSumPreSub - bias;
   sigX <= "1" & X(22 downto 0);
   sigY <= "1" & Y(22 downto 0);
   SignificandMultiplication: IntMultiplier_24x24_48_comb_uid5
      port map ( X => sigX,
                 Y => sigY,
                 R => sigProd);
   excSel <= X(33 downto 32) & Y(33 downto 32);
   with excSel  select  
   exc <= "00" when  "0000" | "0001" | "0100", 
          "01" when "0101",
          "10" when "0110" | "1001" | "1010" ,
          "11" when others;
   norm <= sigProd(47);
   -- exponent update
   expPostNorm <= expSum + ("000000000" & norm);
   -- significand normalization shift
   sigProdExt <= sigProd(46 downto 0) & "0" when norm='1' else
                         sigProd(45 downto 0) & "00";
   expSig <= expPostNorm & sigProdExt(47 downto 25);
   sticky <= sigProdExt(24);
   guard <= '0' when sigProdExt(23 downto 0)="000000000000000000000000" else '1';
   round <= sticky and ( (guard and not(sigProdExt(25))) or (sigProdExt(25) ))  ;
   RoundingAdder: IntAdder_33_comb_uid9
      port map ( Cin => round,
                 X => expSig,
                 Y => "000000000000000000000000000000000",
                 R => expSigPostRound);
   with expSigPostRound(32 downto 31)  select 
   excPostNorm <=  "01"  when  "00",
                               "10"             when "01", 
                               "00"             when "11"|"10",
                               "11"             when others;
   with exc  select  
   finalExc <= exc when  "11"|"10"|"00",
                       excPostNorm when others; 
   R <= finalExc & sign & expSigPostRound(30 downto 0);
end architecture;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ALU_FP is
    Port ( a : in  std_logic_vector (31 downto 0);
           b : in  std_logic_vector (31 downto 0);
           func : in  std_logic;-- 0 = ADD, 1 = MUL
           rslt : out  std_logic_vector (31 downto 0));
end ALU_FP;

architecture Behavioral of ALU_FP is
	-- adder: your version with 32-bit X/Y/R
    component IEEEFPAdd_8_23_comb_uid2
      port (
        X : in  std_logic_vector(31 downto 0);
        Y : in  std_logic_vector(31 downto 0);
        R : out std_logic_vector(31 downto 0)
      );
    end component;

    -- multiplier: FloPoCo 34-bit
    component FPMult_8_23_uid2_comb_uid3
      port (
        X : in  std_logic_vector(33 downto 0);
        Y : in  std_logic_vector(33 downto 0);
        R : out std_logic_vector(33 downto 0)
      );
    end component;
    
    component Mux_2to1_32b
      port (
        ctrl : in  std_logic;
        A : in  std_logic_vector (31 downto 0);
        B : in  std_logic_vector (31 downto 0);
        O : out  std_logic_vector (31 downto 0)
      );
    end component;
    
	signal add_R    : std_logic_vector(31 downto 0);
    signal mul_X	: std_logic_vector(33 downto 0);
    signal mul_Y    : std_logic_vector(33 downto 0);
    signal mul_R    : std_logic_vector(33 downto 0);
    signal mul_R_mux: std_logic_vector(31 downto 0);

	
begin

	mul_X <= "00" & a;
  	mul_Y <= "00" & b;
    
	Inst_adder: IEEEFPAdd_8_23_comb_uid2 PORT MAP(
		X => a,
		Y => b,
		R => add_R
	);
    
    Inst_mult: FPMult_8_23_uid2_comb_uid3 PORT MAP(
		X => mul_X,
		Y => mul_Y,
		R => mul_R
	);
    
    mul_R_mux <= mul_R(31 downto 0);
	
    Inst_mux: Mux_2to1_32b PORT MAP(
		ctrl => func,
		A => add_R,
		B => mul_R_mux,
		O => rslt
	);
    
end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity FP_Register_File is
    Port (
        clk : in  STD_LOGIC;
        we3 : in  STD_LOGIC;
        A1  : in  STD_LOGIC_VECTOR (4 downto 0);
        A2  : in  STD_LOGIC_VECTOR (4 downto 0);
        A3  : in  STD_LOGIC_VECTOR (4 downto 0);
        RD1 : out STD_LOGIC_VECTOR (31 downto 0);
        RD2 : out STD_LOGIC_VECTOR (31 downto 0);
        WD3 : in  STD_LOGIC_VECTOR (31 downto 0);
        -- debug probe (mesma ideia que no seu RF inteiro)
        probe_index : in  STD_LOGIC_VECTOR(4 downto 0);
        probe_data  : out STD_LOGIC_VECTOR(31 downto 0)
    );
end FP_Register_File;

architecture Behavioral of FP_Register_File is

    type ram_type is array(0 to 31) of std_logic_vector(31 downto 0);
    -- inicializa todos os registradores com zero
    signal ram : ram_type :=
    (
        0 => x"451C4000",  -- +2500.0
        1 => x"C4DAC000",  -- -1750.0
        others => (others => '0')
    );

begin

    -- escrita síncrona (FP regs podem escrever em r0 também)
    process(clk)
    begin
        if rising_edge(clk) then
            if we3 = '1' then
                ram(to_integer(unsigned(A3))) <= WD3;
            end if;
        end if;
    end process;

    -- leitura combinacional
    process(A1, A2, ram)
    begin
        RD1 <= ram(to_integer(unsigned(A1)));
        RD2 <= ram(to_integer(unsigned(A2)));
    end process;

    -- probe combinacional para depuração
    process(probe_index, ram)
        variable idx : integer;
    begin
        idx := to_integer(unsigned(probe_index));
        if idx >= 0 and idx <= 31 then
            probe_data <= ram(idx);
        else
            probe_data <= (others => 'X');
        end if;
    end process;

end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity FP_Control_Unit is
  generic (
  	FP_OPCODE	: std_logic_vector(5 downto 0) := "010001";
    FMT_SINGLE  : std_logic_vector(4 downto 0) := "10000";
    FUNCT_ADD_S : std_logic_vector(5 downto 0) := "000000";
    FUNCT_MUL_S : std_logic_vector(5 downto 0) := "000010"
  );
  port (
  	opcode   	: in  std_logic_vector(5 downto 0);
    fmt         : in  std_logic_vector(4 downto 0);
    funct 		: in  std_logic_vector(5 downto 0);
    RegWrite 	: out  std_logic; --vale 1 quando foi detectada instrução FP
    ctrl        : out  std_logic
  );
end FP_Control_Unit;

architecture Behavioral of FP_Control_Unit is
  
  -- helper: hex string for 32-bit vector
  function to_hex32(v : std_logic_vector(31 downto 0)) return string is
    variable res : string(1 to 8);
    variable nib : std_logic_vector(3 downto 0);
    variable val : integer;
    variable idx_bit : integer;
  begin
    for i in 0 to 7 loop
      idx_bit := 31 - i*4;
      nib(3) := v(idx_bit);
      nib(2) := v(idx_bit-1);
      nib(1) := v(idx_bit-2);
      nib(0) := v(idx_bit-3);
      val := to_integer(unsigned(nib));
      if val < 10 then
        res(i+1) := character'VAL(character'POS('0') + val);
      else
        res(i+1) := character'VAL(character'POS('A') + (val - 10));
      end if;
    end loop;
    return res;
  end function;


begin

  process(opcode,funct)
  begin
    if opcode = FP_OPCODE and fmt = FMT_SINGLE and funct = FUNCT_ADD_S then
    	RegWrite <= '1';
        ctrl <= '0';
    elsif opcode = FP_OPCODE and fmt = FMT_SINGLE and funct = FUNCT_MUL_S then
    	RegWrite <= '1';
        ctrl <= '1';
    else
    	RegWrite <= '0';
        ctrl <= '0';
        
	end if;
  end process;

end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity zero_extend is
    Port ( inic : in  STD_LOGIC;
           extend : out  STD_LOGIC_VECTOR (31 downto 0));
end zero_extend;

architecture Behavioral of zero_extend is

begin
	extend<=x"0000000"&"000"&inic;

end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Mux_2to1_32b is
    Port ( ctrl : in  STD_LOGIC;
           A : in  STD_LOGIC_VECTOR (31 downto 0);
           B : in  STD_LOGIC_VECTOR (31 downto 0);
           O : out  STD_LOGIC_VECTOR (31 downto 0));
end Mux_2to1_32b;

architecture Behavioral of Mux_2to1_32b is

begin
	o <= 	a 	when ctrl='0' else b;
			
end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity alu_sum_res is
    Port (
        ctrl : in  STD_LOGIC;
        a    : in  STD_LOGIC_VECTOR (31 downto 0);
        b    : in  STD_LOGIC_VECTOR (31 downto 0);
        sol  : out STD_LOGIC_VECTOR (31 downto 0);
        cout : out STD_LOGIC
    );
end alu_sum_res;

architecture Behavioral of alu_sum_res is
  signal result    : unsigned(32 downto 0);
  signal carry_in  : unsigned(32 downto 0);
  signal carry_slv : std_logic_vector(32 downto 0);
begin

  -- crie explicitamente um std_logic_vector de 33 bits com ctrl no LSB
  carry_slv <= (32 downto 1 => '0') & ctrl;

  -- converta para unsigned (agora é legal)
  carry_in <= unsigned(carry_slv);

  -- estenda a e b para 33 bits como std_logic_vector e converta para unsigned
  result <= unsigned("0" & a) + unsigned("0" & b) + carry_in;

  -- converta resultado para saídas
  sol  <= std_logic_vector(result(31 downto 0));
  cout <= result(32);

end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity mux_4_32b is
    Port ( ctrl : in  STD_LOGIC_VECTOR (1 downto 0);
           a : in  STD_LOGIC_VECTOR (31 downto 0);
           b : in  STD_LOGIC_VECTOR (31 downto 0);
           c : in  STD_LOGIC_VECTOR (31 downto 0);
           d : in  STD_LOGIC_VECTOR (31 downto 0);
           sal : out  STD_LOGIC_VECTOR (31 downto 0));
end mux_4_32b;

architecture Behavioral of mux_4_32b is

begin
	sal<= a when (ctrl="00") else
			b when (ctrl="01") else
			c when (ctrl="10") else
			d;

end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;



entity ALU is
    Port ( a : in  STD_LOGIC_VECTOR (31 downto 0);
           b : in  STD_LOGIC_VECTOR (31 downto 0);
           func : in  STD_LOGIC_VECTOR (2 downto 0);
		   zero: out std_logic ;
           rslt : out  STD_LOGIC_VECTOR (31 downto 0));
end ALU;

architecture Behavioral of ALU is
	COMPONENT zero_extend
	PORT(
		inic : IN std_logic;          
		extend : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT Mux_2to1_32b
	PORT(
		ctrl : IN std_logic;
		A : IN std_logic_vector(31 downto 0);
		B : IN std_logic_vector(31 downto 0);          
		O : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT alu_sum_res
	PORT(
		ctrl : IN std_logic;
		a : IN std_logic_vector(31 downto 0);
		b : IN std_logic_vector(31 downto 0);          
		sol : OUT std_logic_vector(31 downto 0);
		cout : OUT std_logic
		);
	END COMPONENT;
	
	COMPONENT mux_4_32b
	PORT(
		ctrl : IN std_logic_vector(1 downto 0);
		a : IN std_logic_vector(31 downto 0);
		b : IN std_logic_vector(31 downto 0);
		c : IN std_logic_vector(31 downto 0);
		d : IN std_logic_vector(31 downto 0);          
		sal : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	
	signal	rslt_and,rslt_or,rslt_and_compl,rslt_mux_alu,
					rslt_or_compl,rslt_slt,bb,b_compl,rslt_sum_res : std_logic_vector (31 downto 0):=x"00000000";
	
begin
	
	b_compl<=not(b);
	
	mux_b_b_compl: Mux_2to1_32b PORT MAP(
		ctrl => func(2),
		A => b,
		B => b_compl,
		O => bb
	);
	
	Inst_alu_sum_res: alu_sum_res PORT MAP(
		ctrl => func(2),
		a => a,
		b => bb,
		sol => rslt_sum_res
	);
	
	rslt_and<=a and bb;
	rslt_or<=a or bb;
	
	Inst_zero_extend: zero_extend PORT MAP(
		inic => rslt_sum_res(31),
		extend => rslt_slt
	);
	
	mux_rslt_alu: mux_4_32b PORT MAP(
		ctrl => func(1 downto 0),
		a => rslt_and,
		b => rslt_or,
		c => rslt_sum_res,
		d => rslt_slt,
		sal => rslt_mux_alu
	);
	
	
	zero<=	'1' when (rslt_mux_alu=x"00000000") else 
				'0';
	rslt<=rslt_mux_alu;
				
end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity SignExtend is
    Port ( din : in  STD_LOGIC_VECTOR (15 downto 0);
           dout : out  STD_LOGIC_VECTOR (31 downto 0));
end SignExtend;

architecture Behavioral of SignExtend is
	--signal a : std_logic;
begin
	dout<= x"0000"&din when (din(15)='0') else  x"ffff"&din;
		
end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)


entity corrimiento is
    Port ( din : in  STD_LOGIC_VECTOR (31 downto 0);
           dout : out  STD_LOGIC_VECTOR (31 downto 0));
end corrimiento;

architecture Behavioral of corrimiento is

begin
	dout<=din(29 downto 0)&"00"; --es una multiplicacion por 4
end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


entity ALU_suma is
    Port ( 
				a : in  STD_LOGIC_VECTOR (31 downto 0);
				b : in  STD_LOGIC_VECTOR (31 downto 0);
				sal : out  STD_LOGIC_VECTOR (31 downto 0));
end ALU_suma;

architecture Behavioral of ALU_suma is

begin
	
	sal <= std_logic_vector(unsigned(a) + unsigned(b));
	
end Behavioral;

-- Bottazzi, Cristian - 2017 (https://github.com/cristian1604/)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity Mux_2to1_5bits is
    Port ( ctrl : in  STD_LOGIC;
           a : in  STD_LOGIC_VECTOR (4 downto 0);
           b : in  STD_LOGIC_VECTOR (4 downto 0);
           sal : out  STD_LOGIC_VECTOR (4 downto 0));
end Mux_2to1_5bits;

architecture Behavioral of Mux_2to1_5bits is

begin
	sal <= 	a 	when ctrl='0' else b;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity REGISTER_F is
    Port (
        clk  : in  std_logic;                          
        rst  : in  std_logic;                          
        load : in  std_logic; 
        din1  : in  std_logic_vector(31 downto 0); --instrF
        dout1 : out std_logic_vector(31 downto 0); --instrD
        din2  : in  std_logic_vector(31 downto 0); --pc_out_nextF
        dout2 : out std_logic_vector(31 downto 0)  --pc_out_nextD
    );
end REGISTER_F;


architecture Behavioral of REGISTER_F is
    signal reg1 : std_logic_vector(31 downto 0);
    signal reg2 : std_logic_vector(31 downto 0);
begin

    process(clk, rst)
    begin
        
        if rst = '1' then
            reg1 <= (others => '0');
            reg2 <= (others => '0');
        
        elsif rising_edge(clk) then
            if load = '1' then
                reg1 <= din1;
                reg2 <= din2;
            end if;
        end if;
    end process;
    
    dout1 <= reg1;
    dout2 <= reg2;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;


entity REGISTER_D is
    Port (
        clk  : in  std_logic;                          
        rst  : in  std_logic;                          
        load : in  std_logic; 
        din1  : in  std_logic; --fp_aluctrlD
        dout1 : out std_logic; --fp_aluctrlE
        din2  : in  std_logic; --regwrite_fpD
        dout2 : out std_logic; --regwrite_fpE
        din3  : in  std_logic_vector(31 downto 0); --ula_fp1D
        dout3 : out std_logic_vector(31 downto 0); --ula_fp1E
        din4  : in  std_logic_vector(31 downto 0); --ula_fp2D
        dout4 : out std_logic_vector(31 downto 0); --ula_fp2E
        din5  : in std_logic;  --jumpD
        dout5 : out std_logic; --jumpE
        din6  : in std_logic;  --memtoregD
        dout6 : out std_logic; --memtoregE
        din7  : in std_logic;  --memwriteD
        dout7 : out std_logic; --memwriteE
        din8  : in std_logic;  --branchD
        dout8 : out std_logic; --branchE
        din9  : in std_logic_vector(2 downto 0);  --aluctrlD
        dout9 : out std_logic_vector(2 downto 0); --aluctrlE
        din10 : in std_logic;  --alusrcD
        dout10: out std_logic; --alusrcE
        din11 : in std_logic;  --regdstD
        dout11: out std_logic; --regdstE
        din12 : in std_logic;  --regwriteD
        dout12: out std_logic; --regwriteE
        din13 : in std_logic_vector(31 downto 0);  --srcaD
        dout13: out std_logic_vector(31 downto 0); --srcaE
        din14 : in std_logic_vector(31 downto 0);  --rd2D
        dout14: out std_logic_vector(31 downto 0); --rd2E
        din15 : in std_logic_vector(4 downto 0);  --rt
        dout15: out std_logic_vector(4 downto 0); --rtE
        din16 : in std_logic_vector(4 downto 0);  --rd
        dout16: out std_logic_vector(4 downto 0); --rdE
        din17 : in std_logic_vector(31 downto 0);  --extsig_outD
        dout17: out std_logic_vector(31 downto 0); --extsig_outE
        din18 : in std_logic_vector(27 downto 0);  --addrD
        dout18: out std_logic_vector(27 downto 0); --addrE
        din19 : in std_logic_vector(31 downto 0);  --pc_out_nextD
        dout19: out std_logic_vector(31 downto 0); --pc_out_nextE
        din20 : in std_logic_vector(4 downto 0);  --fd_sig
        dout20: out std_logic_vector(4 downto 0)  --fd_sigE
    );
end REGISTER_D;


architecture Behavioral of REGISTER_D is
    signal reg1 : std_logic;
    signal reg2 : std_logic;
    signal reg3 : std_logic_vector(31 downto 0);
    signal reg4 : std_logic_vector(31 downto 0);
    signal reg5 : std_logic;
    signal reg6 : std_logic;
    signal reg7 : std_logic;
    signal reg8 : std_logic;
    signal reg9 : std_logic_vector(2 downto 0);
    signal reg10: std_logic;
    signal reg11: std_logic;
    signal reg12: std_logic;
    signal reg13: std_logic_vector(31 downto 0);
    signal reg14: std_logic_vector(31 downto 0);
    signal reg15: std_logic_vector(4 downto 0);
    signal reg16: std_logic_vector(4 downto 0);
    signal reg17: std_logic_vector(31 downto 0);
    signal reg18: std_logic_vector(27 downto 0);
    signal reg19: std_logic_vector(31 downto 0);
    signal reg20: std_logic_vector(4 downto 0);
begin

    process(clk, rst)
    begin
        
        if rst = '1' then
            reg1 <= '0';
            reg2 <= '0';
            reg3 <= (others => '0');
            reg4 <= (others => '0');
            reg5 <= '0';
            reg6 <= '0';
            reg7 <= '0';
            reg8 <= '0';
            reg9 <= (others => '0');
            reg10 <= '0';
            reg11 <= '0';
            reg12 <= '0';
            reg13 <= (others => '0');
            reg14 <= (others => '0');
            reg15 <= (others => '0');
            reg16 <= (others => '0');
            reg17 <= (others => '0');
            reg18 <= (others => '0');
            reg19 <= (others => '0');
            reg20 <= (others => '0');
        
        elsif rising_edge(clk) then
            if load = '1' then
                reg1 <= din1;
                reg2 <= din2;
                reg3 <= din3;
                reg4 <= din4;
                reg5 <= din5;
                reg6 <= din6;
                reg7 <= din7;
                reg8 <= din8;
                reg9 <= din9;
                reg10 <= din10;
                reg11 <= din11;
                reg12 <= din12;
                reg13 <= din13;
                reg14 <= din14;
                reg15 <= din15;
                reg16 <= din16;
                reg17 <= din17;
                reg18 <= din18;
                reg19 <= din19;
                reg20 <= din20;
            end if;
        end if;
    end process;
    
    dout1 <= reg1;
    dout2 <= reg2;
    dout3 <= reg3;
    dout4 <= reg4;
    dout5 <= reg5;
    dout6 <= reg6;
    dout7 <= reg7;
    dout8 <= reg8;
    dout9 <= reg9;
    dout10 <= reg10;
    dout11 <= reg11;
    dout12 <= reg12;
    dout13 <= reg13;
    dout14 <= reg14;
    dout15 <= reg15;
    dout16 <= reg16;
    dout17 <= reg17;
    dout18 <= reg18;
    dout19 <= reg19;
    dout20 <= reg20;

end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity REGISTER_E is
    Port (
        clk  : in  std_logic;                          
        rst  : in  std_logic;                          
        load : in  std_logic; 
        din1  : in  std_logic;                         -- regwrite_fpE
        dout1 : out std_logic;                         -- regwrite_fpM
        din2  : in  std_logic_vector(31 downto 0);     -- result_mem_fpE
        dout2 : out std_logic_vector(31 downto 0);     -- result_mem_fpM
        din3  : in  std_logic;                         -- memtoregE
        dout3 : out std_logic;                         -- memtoregM
        din4  : in  std_logic;                         -- memwriteE
        dout4 : out std_logic;                         -- memwriteM
        din5  : in  std_logic;                         -- branchE
        dout5 : out std_logic;                         -- branchM
        din6  : in  std_logic;                         -- regwriteE
        dout6 : out std_logic;                         -- regwriteM
        din7  : in  std_logic;                         -- zeroE
        dout7 : out std_logic;                         -- zeroM
        din8  : in  std_logic_vector(31 downto 0);     -- alu_resultE
        dout8 : out std_logic_vector(31 downto 0);     -- alu_resultM
        din9  : in  std_logic_vector(31 downto 0);     -- rd2E
        dout9 : out std_logic_vector(31 downto 0);     -- writedataM
        din10 : in  std_logic_vector(4 downto 0);      -- writeregE
        dout10: out std_logic_vector(4 downto 0);      -- writeregM
        din11 : in  std_logic_vector(31 downto 0);     -- pc_branchE
        dout11: out std_logic_vector(31 downto 0);      -- pc_branchM
        din12 : in  std_logic_vector(4 downto 0);      -- fd_sigE
        dout12: out std_logic_vector(4 downto 0)       -- fd_sigM
    );
end REGISTER_E;

architecture Behavioral of REGISTER_E is
    signal reg1  : std_logic;
    signal reg2  : std_logic_vector(31 downto 0);
    signal reg3  : std_logic;
    signal reg4  : std_logic;
    signal reg5  : std_logic;
    signal reg6  : std_logic;
    signal reg7  : std_logic;
    signal reg8  : std_logic_vector(31 downto 0);
    signal reg9  : std_logic_vector(31 downto 0);
    signal reg10 : std_logic_vector(4 downto 0);
    signal reg11 : std_logic_vector(31 downto 0);
    signal reg12 : std_logic_vector(4 downto 0);
begin

    process(clk, rst)
    begin
        if rst = '1' then
            reg1  <= '0';
            reg2  <= (others => '0');
            reg3  <= '0';
            reg4  <= '0';
            reg5  <= '0';
            reg6  <= '0';
            reg7  <= '0';
            reg8  <= (others => '0');
            reg9  <= (others => '0');
            reg10 <= (others => '0');
            reg11 <= (others => '0');
            reg12 <= (others => '0');

        elsif rising_edge(clk) then
            if load = '1' then
                reg1  <= din1;
                reg2  <= din2;
                reg3  <= din3;
                reg4  <= din4;
                reg5  <= din5;
                reg6  <= din6;
                reg7  <= din7;
                reg8  <= din8;
                reg9  <= din9;
                reg10 <= din10;
                reg11 <= din11;
                reg12 <= din12;
            end if;
        end if;
    end process;

    dout1  <= reg1;
    dout2  <= reg2;
    dout3  <= reg3;
    dout4  <= reg4;
    dout5  <= reg5;
    dout6  <= reg6;
    dout7  <= reg7;
    dout8  <= reg8;
    dout9  <= reg9;
    dout10 <= reg10;
    dout11 <= reg11;
    dout12 <= reg12;

end Behavioral;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity REGISTER_M is
    Port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        load  : in  std_logic;
        din1  : in  std_logic;                         -- memtoregM
        dout1 : out std_logic;                         -- memtoregW
        din2  : in  std_logic;                         -- regwriteM
        dout2 : out std_logic;                         -- regwriteW
        din3  : in  std_logic_vector(31 downto 0);     -- alu_resultM
        dout3 : out std_logic_vector(31 downto 0);     -- alu_outW
        din4  : in  std_logic_vector(31 downto 0);     -- readdataM
        dout4 : out std_logic_vector(31 downto 0);     -- readdataW
        din5  : in  std_logic_vector(4 downto 0);      -- writeregM
        dout5 : out std_logic_vector(4 downto 0)       -- writeregW
    );
end REGISTER_M;

architecture Behavioral of REGISTER_M is
    signal reg1 : std_logic;
    signal reg2 : std_logic;
    signal reg3 : std_logic_vector(31 downto 0);
    signal reg4 : std_logic_vector(31 downto 0);
    signal reg5 : std_logic_vector(4 downto 0);
begin

    process(clk, rst)
    begin
        if rst = '1' then
            reg1 <= '0';
            reg2 <= '0';
            reg3 <= (others => '0');
            reg4 <= (others => '0');
            reg5 <= (others => '0');

        elsif rising_edge(clk) then
            if load = '1' then
                reg1 <= din1;
                reg2 <= din2;
                reg3 <= din3;
                reg4 <= din4;
                reg5 <= din5;
            end if;
        end if;
    end process;

    dout1 <= reg1;
    dout2 <= reg2;
    dout3 <= reg3;
    dout4 <= reg4;
    dout5 <= reg5;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity InstrCache is
    generic(
        NUM_LINES   : integer := 16;  -- must be power of two
        INDEX_BITS  : integer := 4;
        OFFSET_BITS : integer := 2;
        TAG_BITS : integer := 32 - 4 - 2
    );
    Port(
        clk          : in  std_logic;
        reset        : in  std_logic;
        pc_in        : in  std_logic_vector(31 downto 0);
        instr_out    : out std_logic_vector(31 downto 0);
        hit_out      : out std_logic;
        -- interface para a Instruction_Memory (backing store)
        mem_dir      : out std_logic_vector(31 downto 0);
        mem_instr_in : in std_logic_vector(31 downto 0)
        -- se sua mem for síncrona, adaptar handshake (mem_ready, req, etc).
    );
end InstrCache;

architecture Behavioral of InstrCache is

    -- types
    type tag_t is array(0 to NUM_LINES-1) of std_logic_vector(TAG_BITS-1 downto 0);
    type valid_t is array(0 to NUM_LINES-1) of std_logic;
    type data_t is array(0 to NUM_LINES-1) of std_logic_vector(31 downto 0);

    -- storage
    signal tags : tag_t;
    signal valids : valid_t;
    signal data_mem : data_t;

    -- wires
    signal index : integer range 0 to NUM_LINES-1;
    signal tag_field : std_logic_vector(TAG_BITS-1 downto 0);
    signal cached_instr : std_logic_vector(31 downto 0);
    signal hit : std_logic;
    -- miss handling
    signal miss_pending : std_logic := '0';
    signal pending_pc   : std_logic_vector(31 downto 0) := (others => '0');
    
    
begin

    -- index = PC(OFFSET_BITS+INDEX_BITS-1 downto OFFSET_BITS)
    index <= to_integer(unsigned( pc_in(OFFSET_BITS + INDEX_BITS - 1 downto OFFSET_BITS) ));
    -- tag = PC(31 downto OFFSET_BITS + INDEX_BITS)
    tag_field <= pc_in(31 downto OFFSET_BITS + INDEX_BITS);
    
    hit_out <= hit;

    -- combinational hit check and output (read-through behavior)
    process(index, tag_field, valids, tags, data_mem)
        begin
            if valids(index) = '1' and tags(index) = tag_field then
                hit <= '1';
                cached_instr <= data_mem(index);
            else
                hit <= '0';
                cached_instr <= (others => '0');
            end if;
    end process;

    process(clk)
        variable p_index : integer;
        variable p_tag   : std_logic_vector(TAG_BITS-1 downto 0);
    begin
        if rising_edge(clk) then
            if reset = '1' then
                for i in 0 to NUM_LINES-1 loop
                    valids(i) <= '0';
                    tags(i)   <= (others => '0');
                    data_mem(i) <= (others => '0');
                end loop;
                instr_out <= (others => '0');
                mem_dir <= (others => '0');
                miss_pending <= '0';
                pending_pc <= (others => '0');
            else
                if miss_pending = '1' then
                    p_index := to_integer(unsigned(pending_pc(OFFSET_BITS + INDEX_BITS - 1 downto OFFSET_BITS)));
                    p_tag   := pending_pc(31 downto OFFSET_BITS + INDEX_BITS);

                    data_mem(p_index) <= mem_instr_in;
                    tags(p_index) <= p_tag;
                    valids(p_index) <= '1';

                    instr_out <= mem_instr_in;
                    mem_dir <= (others => '0');
                    miss_pending <= '0';
                else
                    if hit = '1' then
                        instr_out <= cached_instr;
                        mem_dir <= (others => '0');
                    else
                        mem_dir <= pc_in;
                        pending_pc <= pc_in;
                        miss_pending <= '1';
                        instr_out <= (others => '0');
                    end if;
                end if;
            end if;
        end if;
    end process;
end Behavioral;

----------------------------------------------------------------------------------
-- MIPS_FP
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity MIPS_PIPELINE is
    Port ( clk : in  STD_LOGIC;
           reset : in std_logic;
           memwrite : out std_logic;
           readdata : in  STD_LOGIC_VECTOR (31 downto 0);
           address : out  STD_LOGIC_VECTOR (31 downto 0);
           writedata : out  STD_LOGIC_VECTOR (31 downto 0);
           -- porta de debug: expõe probe do Register_File
           rf_probe_index : in  std_logic_vector(4 downto 0);
           rf_probe_data  : out std_logic_vector(31 downto 0);
           -- portas de debug: expõe probe do Register_File de PONTO FLUTUANTE (FP)
           fp_probe_index : in  std_logic_vector(4 downto 0);
           fp_probe_data  : out std_logic_vector(31 downto 0)
         );
end MIPS_PIPELINE;

architecture Behavioral of MIPS_PIPELINE is

	COMPONENT PC
	PORT(
		clk : IN std_logic;
		reset : IN std_logic;
        stall : IN std_logic;
		din : IN std_logic_vector(31 downto 0);          
		dout : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT Instruction_Memory
	PORT(
		dir : IN std_logic_vector(31 downto 0);          
		instr : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT ControlUnit
	PORT(
		OpCode : IN std_logic_vector(5 downto 0);
		Funct : IN std_logic_vector(5 downto 0);          
		MemtoReg : OUT std_logic;
		MemWrite : OUT std_logic;
		Branch : OUT std_logic;
		AluSrc : OUT std_logic;
		RegDst : OUT std_logic;
		RegWrite : OUT std_logic;
		jump : OUT std_logic;
		AluCtrl : OUT std_logic_vector(2 downto 0)
		);
	END COMPONENT;
	
	COMPONENT Register_File
	PORT(
		clk : IN std_logic;
		we3 : IN std_logic;
		A1 : IN std_logic_vector(4 downto 0);
		A2 : IN std_logic_vector(4 downto 0);
		A3 : IN std_logic_vector(4 downto 0);
		WD3 : IN std_logic_vector(31 downto 0);          
		RD1 : OUT std_logic_vector(31 downto 0);
		RD2 : OUT std_logic_vector(31 downto 0);
        -- portas de probe adicionadas (devem corresponder à entity real)
        probe_index : IN std_logic_vector(4 downto 0);
        probe_data  : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
    
    COMPONENT FP_Control_Unit
    PORT(
    	opcode   	: in  std_logic_vector(5 downto 0);
        fmt         : in  std_logic_vector(4 downto 0);
        funct 		: in  std_logic_vector(5 downto 0);
        RegWrite 	: out  std_logic;
        ctrl        : out  std_logic
    );
    END COMPONENT;
	
	COMPONENT ALU
	PORT(
		a : IN std_logic_vector(31 downto 0);
		b : IN std_logic_vector(31 downto 0);
		func : IN std_logic_vector(2 downto 0);          
		zero : OUT std_logic;
		rslt : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT SignExtend
	PORT(
		din : IN std_logic_vector(15 downto 0);          
		dout : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT Mux_2to1_32b
	PORT(
		ctrl : IN std_logic;
		A : IN std_logic_vector(31 downto 0);
		B : IN std_logic_vector(31 downto 0);          
		O : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT corrimiento
	PORT(
		din : IN std_logic_vector(31 downto 0);          
		dout : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT ALU_suma
	PORT(
		a : IN std_logic_vector(31 downto 0);
		b : IN std_logic_vector(31 downto 0);          
		sal : OUT std_logic_vector(31 downto 0)
		);
	END COMPONENT;
	
	COMPONENT Mux_2to1_5bits
	PORT(
		ctrl : IN std_logic;
		a : IN std_logic_vector(4 downto 0);
		b : IN std_logic_vector(4 downto 0);          
		sal : OUT std_logic_vector(4 downto 0)
		);
	END COMPONENT;
    
    COMPONENT FP_Register_File
    PORT (
      clk : in  STD_LOGIC;
      we3 : in  STD_LOGIC;
      A1  : in  STD_LOGIC_VECTOR (4 downto 0);
      A2  : in  STD_LOGIC_VECTOR (4 downto 0);
      A3  : in  STD_LOGIC_VECTOR (4 downto 0);
      RD1 : out STD_LOGIC_VECTOR (31 downto 0);
      RD2 : out STD_LOGIC_VECTOR (31 downto 0);
      WD3 : in  STD_LOGIC_VECTOR (31 downto 0);
      probe_index : in  STD_LOGIC_VECTOR(4 downto 0);
      probe_data  : out STD_LOGIC_VECTOR(31 downto 0)
    );
  	END COMPONENT;
    
    COMPONENT ALU_FP
    PORT ( 
          a : in  std_logic_vector (31 downto 0);
          b : in  std_logic_vector (31 downto 0);
          func : in  std_logic;-- 0 = ADD, 1 = MUL
          rslt : out  std_logic_vector (31 downto 0)
    );
    END COMPONENT;
    
    COMPONENT REGISTER_F
    PORT ( 
          clk  : in  std_logic;                          
          rst  : in  std_logic;                          
          load : in  std_logic; 
          din1  : in  std_logic_vector(31 downto 0); --instrF
          dout1 : out std_logic_vector(31 downto 0); --instrD
          din2  : in  std_logic_vector(31 downto 0); --pc_out_nextF
          dout2 : out std_logic_vector(31 downto 0)  --pc_out_nextD
    );
    END COMPONENT;
    
    COMPONENT REGISTER_D
    PORT ( 
          clk  : in  std_logic;                          
          rst  : in  std_logic;                          
          load : in  std_logic; 
          din1  : in  std_logic; --fp_aluctrlD
          dout1 : out std_logic; --fp_aluctrlE
          din2  : in  std_logic; --regwrite_fpD
          dout2 : out std_logic; --regwrite_fpE
          din3  : in  std_logic_vector(31 downto 0); --ula_fp1D
          dout3 : out std_logic_vector(31 downto 0); --ula_fp1E
          din4  : in  std_logic_vector(31 downto 0); --ula_fp2D
          dout4 : out std_logic_vector(31 downto 0); --ula_fp2E
          din5  : in std_logic;  --jumpD
          dout5 : out std_logic; --jumpE
          din6  : in std_logic;  --memtoregD
          dout6 : out std_logic; --memtoregE
          din7  : in std_logic;  --memwriteD
          dout7 : out std_logic; --memwriteE
          din8  : in std_logic;  --branchD
          dout8 : out std_logic; --branchE
          din9  : in std_logic_vector(2 downto 0);  --aluctrlD
          dout9 : out std_logic_vector(2 downto 0); --aluctrlE
          din10 : in std_logic;  --alusrcD
          dout10: out std_logic; --alusrcE
          din11 : in std_logic;  --regdstD
          dout11: out std_logic; --regdstE
          din12 : in std_logic;  --regwriteD
          dout12: out std_logic; --regwriteE
          din13 : in std_logic_vector(31 downto 0);  --srcaD
          dout13: out std_logic_vector(31 downto 0); --srcaE
          din14 : in std_logic_vector(31 downto 0);  --rd2D
          dout14: out std_logic_vector(31 downto 0); --rd2E
          din15 : in std_logic_vector(4 downto 0);  --rt
          dout15: out std_logic_vector(4 downto 0); --rtE
          din16 : in std_logic_vector(4 downto 0);  --rd
          dout16: out std_logic_vector(4 downto 0); --rdE
          din17 : in std_logic_vector(31 downto 0);  --extsig_outD
          dout17: out std_logic_vector(31 downto 0); --extsig_outE
          din18 : in std_logic_vector(27 downto 0);  --addrD
          dout18: out std_logic_vector(27 downto 0); --addrE
          din19 : in std_logic_vector(31 downto 0);  --pc_out_nextD
          dout19: out std_logic_vector(31 downto 0); --pc_out_nextE
          din20 : in std_logic_vector(4 downto 0);  --fd_sig
          dout20: out std_logic_vector(4 downto 0)  --fd_sigE
    );
    END COMPONENT;
    
    COMPONENT REGISTER_E
    PORT ( 
          clk  : in  std_logic;                          
          rst  : in  std_logic;                          
          load : in  std_logic; 
          din1  : in  std_logic;                         -- regwrite_fpE
          dout1 : out std_logic;                         -- regwrite_fpM
          din2  : in  std_logic_vector(31 downto 0);     -- result_mem_fpE
          dout2 : out std_logic_vector(31 downto 0);     -- result_mem_fpM
          din3  : in  std_logic;                         -- memtoregE
          dout3 : out std_logic;                         -- memtoregM
          din4  : in  std_logic;                         -- memwriteE
          dout4 : out std_logic;                         -- memwriteM
          din5  : in  std_logic;                         -- branchE
          dout5 : out std_logic;                         -- branchM
          din6  : in  std_logic;                         -- regwriteE
          dout6 : out std_logic;                         -- regwriteM
          din7  : in  std_logic;                         -- zeroE
          dout7 : out std_logic;                         -- zeroM
          din8  : in  std_logic_vector(31 downto 0);     -- alu_resultE
          dout8 : out std_logic_vector(31 downto 0);     -- alu_resultM
          din9  : in  std_logic_vector(31 downto 0);     -- rd2E
          dout9 : out std_logic_vector(31 downto 0);     -- writedataM
          din10 : in  std_logic_vector(4 downto 0);      -- writeregE
          dout10: out std_logic_vector(4 downto 0);      -- writeregM
          din11 : in  std_logic_vector(31 downto 0);     -- pc_branchE
          dout11: out std_logic_vector(31 downto 0);     -- pc_branchM
          din12 : in  std_logic_vector(4 downto 0);      -- fd_sigE
          dout12: out std_logic_vector(4 downto 0)       -- fd_sigM
    );
    END COMPONENT;
    
    COMPONENT REGISTER_M
    PORT ( 
          clk   : in  std_logic;
          rst   : in  std_logic;
          load  : in  std_logic;
          din1  : in  std_logic;                         -- memtoregM
          dout1 : out std_logic;                         -- memtoregW
          din2  : in  std_logic;                         -- regwriteM
          dout2 : out std_logic;                         -- regwriteW
          din3  : in  std_logic_vector(31 downto 0);     -- alu_resultM
          dout3 : out std_logic_vector(31 downto 0);     -- alu_outW
          din4  : in  std_logic_vector(31 downto 0);     -- readdataM
          dout4 : out std_logic_vector(31 downto 0);     -- readdataW
          din5  : in  std_logic_vector(4 downto 0);      -- writeregM
          dout5 : out std_logic_vector(4 downto 0)       -- writeregW
    );
    END COMPONENT;
    
    COMPONENT InstrCache 
    PORT(
        clk          : in  std_logic;
        reset        : in  std_logic;
        pc_in        : in  std_logic_vector(31 downto 0);
        instr_out    : out std_logic_vector(31 downto 0);
        hit_out      : out std_logic;
        mem_dir      : out std_logic_vector(31 downto 0);
        mem_instr_in : in std_logic_vector(31 downto 0)
    );
	END COMPONENT;
	
	signal memtoregD,memtoregE,memtoregM,memtoregW,branchD,branchE,branchM,alusrcD,alusrcE,regdstD,regdstE,regwriteD,regwriteE,regwriteM,regwriteW, regwrite_fpD, regwrite_fpE, regwrite_fpM,jumpD,jumpE,zeroE,zeroM, fp_aluctrlD, fp_aluctrlE, rst_pc, memwriteD, memwriteE, memwriteM,hit, not_hit : std_logic;
	signal aluctrlD, aluctrlE : std_logic_vector(2 downto 0);
	signal pc_in,pc_out,instrF, instrF_prob,instrD: std_logic_vector(31 downto 0);
	
	alias code_op : std_logic_vector(5 downto 0) is instrD(31 downto 26);
	alias funct : std_logic_vector(5 downto 0) is instrD(5 downto 0);
	alias rs : std_logic_vector(4 downto 0) is instrD(25 downto 21);
	alias rt : std_logic_vector(4 downto 0) is instrD(20 downto 16);
	alias rd : std_logic_vector(4 downto 0) is instrD(15 downto 11);
	alias shamt : std_logic_vector(4 downto 0) is instrD(10 downto 6);
	alias inmd : std_logic_vector(15 downto 0) is instrD(15 downto 0);
	alias addr : std_logic_vector(25 downto 0) is instrD(25 downto 0);
    alias fmt_sig : std_logic_vector(4 downto 0) is instrD(25 downto 21);
    alias ft_sig : std_logic_vector(4 downto 0) is instrD(20 downto 16);
    alias fs_sig : std_logic_vector(4 downto 0) is instrD(15 downto 11);
    alias fd_sig : std_logic_vector(4 downto 0) is instrD(10 downto 6);
    
	signal addrD,addrE : std_logic_vector(27 downto 0);
	signal pc_out_nextF,pc_out_nextD,pc_out_nextE, readdataW, mem_dir_sig, cache_out: std_logic_vector(31 downto 0);
	signal writeregE, writeregM, writeregW, rtE, rdE, fd_sigE, fd_sigM : std_logic_vector(4 downto 0);
	
	signal srcaD,srcaE, srcb, rd2D,rd2E, writedataM, alu_resultE, alu_resultM, alu_outW, extsig_outD, extsig_outE, ula_fp1D, ula_fp1E, ula_fp2D, ula_fp2E : std_logic_vector(31 downto 0);
	signal despl_out,pc_branchE,pc_branchM,result_mem,result_mem_fpE,result_mem_fpM : std_logic_vector(31 downto 0);
	
	--señales para j
	signal addr32,addr32_corri,addr32_pc_next,pc_next_j : std_logic_vector(31 downto 0);
	
	signal pcsrc : std_logic := '0';
    
    -- função simples para converter vector para hex string (versão local)
    function to_hstring_local(v : std_logic_vector) return string is
        constant hexchars : string := "0123456789ABCDEF";
        constant N : integer := v'length / 4;
        variable s : string(1 to N);
        variable nib : std_logic_vector(3 downto 0);
    begin
        for i in 0 to N-1 loop
            nib := v(v'high - i*4 downto v'high - i*4 - 3);
            s(i+1) := hexchars(to_integer(unsigned(nib)) + 1);
        end loop;
        return s;
    end function;


begin
	not_hit <= not hit;

	Inst_REGF: REGISTER_F PORT MAP(
		clk => clk,
		rst => '0',  --a ver
        load => hit, --a ver
        din1 => instrF,
        dout1 => instrD,
        din2 => pc_out_nextF,
        dout2 => pc_out_nextD
	);
    
    Inst_REGD: REGISTER_D PORT MAP(
		clk => clk,
		rst => '0', --a ver
        load => hit,--a ver
        din1 => fp_aluctrlD,
        dout1 => fp_aluctrlE,
        din2 => regwrite_fpD,
        dout2 => regwrite_fpE,
        din3 => ula_fp1D,
        dout3 => ula_fp1E,
        din4 => ula_fp2D,
        dout4 => ula_fp2E,
        din5 => jumpD,
        dout5 => jumpE,
        din6 => memtoregD,
        dout6 => memtoregE,
        din7 => memwriteD,
        dout7 => memwriteE,
        din8 => branchD,
        dout8 => branchE,
        din9 => aluctrlD,
        dout9 => aluctrlE,
        din10 => alusrcD,
        dout10 => alusrcE,
        din11 => regdstD,
        dout11 => regdstE,
        din12 => regwriteD,
        dout12 => regwriteE,
        din13 => srcaD,
        dout13 => srcaE,
        din14 => rd2D,
        dout14 => rd2E,
        din15 => rt,
        dout15 => rtE,
        din16 => rd,
        dout16 => rdE,
        din17 => extsig_outD,
        dout17 => extsig_outE,
        din18 => addrD,
        dout18 => addrE,
        din19 => pc_out_nextD,
        dout19 => pc_out_nextE,
        din20 => fd_sig,
        dout20 => fd_sigE
	);
    
    Inst_REGE: REGISTER_E PORT MAP(
		clk => clk,
		rst => '0', --a ver
        load => '1',--a ver
        din1 => regwrite_fpE,
        dout1 => regwrite_fpM,
        din2 => result_mem_fpE,
        dout2 => result_mem_fpM,
        din3 => memtoregE,
        dout3 => memtoregM,
        din4 => memwriteE,
        dout4 => memwriteM,
        din5 => branchE,
        dout5 => branchM,
        din6 => regwriteE,
        dout6 => regwriteM,
        din7 => zeroE,
        dout7 => zeroM,
        din8 => alu_resultE,
        dout8 => alu_resultM,
        din9 => rd2E,
        dout9 => writedataM,
        din10 => writeregE,
        dout10 => writeregM,
        din11 => pc_branchE,
        dout11 => pc_branchM,
        din12 => fd_sigE,
        dout12 => fd_sigM
	);
    
    memwrite <= memwriteM; --conecta memwriteM à saída do MIPS
    
    Inst_REGM: REGISTER_M PORT MAP(
		clk => clk,
		rst => '0', --a ver
        load => hit,--a ver
        din1 => memtoregM,
        dout1 => memtoregW,
        din2 => regwriteM,
        dout2 => regwriteW,
        din3 => alu_resultM,
        dout3 => alu_outW,
        din4 => readdata,
        dout4 => readdataW,
        din5 => writeregM,
        dout5 => writeregW
	);
    
	Inst_ControlUnit: ControlUnit PORT MAP(
		OpCode => code_op,
		Funct => funct,
		MemtoReg => memtoregD,
		MemWrite => memwriteD,
		Branch => branchD,
		AluSrc => alusrcD,
		RegDst => regdstD,
		RegWrite => regwriteD,
		jump => jumpD,
		AluCtrl => aluctrlD
	);

	Inst_PC: PC PORT MAP(
		clk => clk,
		reset => reset,
        stall => not_hit,
		din => pc_next_j,
		dout => pc_out
	);
	
	Inst_Instruction_Memory: Instruction_Memory PORT MAP(
		dir => mem_dir_sig,
		instr =>instrF_prob
	);
    
    Inst_InstrCache: InstrCache PORT MAP(
		clk => clk,
		reset => '0',
        pc_in => pc_out,
        instr_out => cache_out,
		hit_out => hit,
        mem_dir => mem_dir_sig,
		mem_instr_in => instrF_prob
	);
    
    Mux_ICache: Mux_2to1_32b PORT MAP(
		ctrl => hit,
		A => instrF_prob,
		B => cache_out,
		O => instrF
	);
	
    ALU_suma_4: ALU_suma PORT MAP(
		a => pc_out,
		b => x"00000004",
		sal => pc_out_nextF
	);
	
	
	Inst_Mux_rt_o_rd: Mux_2to1_5bits PORT MAP(
		ctrl => regdstE,
		a => rtE,
		b => rdE,
		sal => writeregE
	);
    
    U_FP_CTRL: FP_Control_Unit PORT MAP (
        opcode      => code_op,
        fmt         => fmt_sig,
        funct       => funct,
        RegWrite    => regwrite_fpD,
        ctrl        => fp_aluctrlD
    );
	
    Inst_FP_Register_File: FP_Register_File PORT MAP(
		clk => clk,
		we3 => regwrite_fpM, --o reg write de um tem que ser diferente do outro
		A1 => fs_sig, -- fs
		A2 => ft_sig, -- ft
		A3 => fd_sigM, --fd
		RD1 => ula_fp1D, --entra na ALU
		RD2 => ula_fp2D, --entra na ALU
		WD3 => result_mem_fpM, --saída da ula
        probe_index => fp_probe_index, -- conecta o probe_index externo ao RF
        probe_data  => fp_probe_data -- expõe o probe_data para fora
	);
	
	Inst_Register_File: Register_File PORT MAP(
		clk => clk,
		we3 => regwriteW,
		A1 => rs,
		A2 => rt,
		A3 => writeregW,
		RD1 => srcaD,
		RD2 => rd2D,
		WD3 => result_mem,
        probe_index => rf_probe_index, -- conecta o probe_index externo ao RF
        probe_data  => rf_probe_data   -- expõe o probe_data para fora
	);
	
	writedata <= writedataM;
	
	Inst_ALU: ALU PORT MAP(
		a => srcaE,
		b => srcb,
		func => aluctrlE,
		zero=> zeroE,
		rslt => alu_resultE
	);
    
    
    Inst_ALU_FP: ALU_FP PORT MAP(
		a => ula_fp1E, -- Ainda não preenchido, vem com o valor no reg0
		b => ula_fp2E, -- Ainda não preenchido, vem com o valor no reg1
		func => fp_aluctrlE, -- Ainda não preenchido, vem com o valor 0 para add e 1 para mult
		rslt => result_mem_fpE-- Ainda não preenchido, vai para wd (FP_Register_File)
	);
	
	
	Inst_SignExtend: SignExtend PORT MAP(
		din => inmd,
		dout => extsig_outD
	);
	
	Inst_Mux_extSign_or_reg2: Mux_2to1_32b PORT MAP(
		ctrl => alusrcE,
		A => rd2E,
		B => extsig_outE,
		O => srcb
	);
	
	Inst_corrimiento: corrimiento PORT MAP(
		din => extsig_outE,
		dout => despl_out
	);
	
	
	ALU_suma_desplaz: ALU_suma PORT MAP(
		a => despl_out,
		b => pc_out_nextE,
		sal => pc_branchE
	);
	
	pcsrc<=branchM and zeroM;
	
	Inst2_Mux_2to1_32b: Mux_2to1_32b PORT MAP(
		ctrl => pcsrc,
		A => pc_out_nextF,
		B => pc_branchM,
		O => pc_in
	);
	

	Inst_Mux_ALURes_or_ReadData: Mux_2to1_32b PORT MAP(
		ctrl => memtoregW,
		A => alu_outW,
		B => readdataW,
		O => result_mem
	);

	address<=alu_resultM;
	
	addr32_pc_next<= pc_out_nextE (31 downto 28) & addrE;
    
    addrD <= addr & "00";
	
	Mux_instru_j: Mux_2to1_32b PORT MAP(
		ctrl => jumpE,
		A => pc_in,
		B => addr32_pc_next,
		O => pc_next_j
	);
    
    process(instrD)
      variable op_i  : integer;
      variable fmt_i : integer;
      variable ft_i  : integer;
      variable fs_i  : integer;
      variable fd_i  : integer;
    begin
      op_i  := to_integer(unsigned(code_op));
      fmt_i := to_integer(unsigned(fmt_sig));
      ft_i  := to_integer(unsigned(ft_sig));
      fs_i  := to_integer(unsigned(fs_sig));
      fd_i  := to_integer(unsigned(fd_sig));

      report "FETCH: instr = 0x" & to_hstring_local(instrD)
             & " op=" & integer'image(op_i)
             & " fmt=" & integer'image(fmt_i)
             & " ft=" & integer'image(ft_i)
             & " fs=" & integer'image(fs_i)
             & " fd=" & integer'image(fd_i)
             & " hit=" & std_logic'image(hit)
             severity note;
    end process;
	
end Behavioral;