library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;

package misc is
	function conv_integer_signed(v : std_logic_vector) return integer;
	function shr(v : integer; n : integer) return integer;
end misc;

package body misc is
	--
	function conv_integer_signed(v : std_logic_vector) return integer is
		variable vs : signed(v'range);
	begin
		vs := signed(v);
		return conv_integer(vs);
	end;
	--
	function shr(v : integer; n : integer) return integer is
		variable vb : signed(31 downto 0);
	begin
		vb := conv_signed(v,32);
		for i in 1 to n loop
			vb := vb(31) & vb(31 downto 1);
		end loop;
		return conv_integer(vb);
	end;
	--
end misc;

