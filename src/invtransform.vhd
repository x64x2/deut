-------------------------------------------------------------------------
-- This is the inverse core transform for , without quantisation
-- this acts on a 4x4 matrix

-- This conforms to the H.264:2003 standard paragraph 8.5.8 precisely

-- the intermediate matrix D is placeholder for the input coeffs
-- row E and matrix F is the result of first pair of computations
-- row G and output is result of second pair of computations
-- F00 is x=0,y=0,  FF01 is x=1 etc

-- F and D are largely the same matrix because we can reuse the space (not done!! UNF use alias)
-- other than up to 5 coeffs on input worst case

-- Input: WIN the input matrix X at time TT..TT+15
-- 16 beats of clock output W in reverse zigzag order (than pause of 4 clk min)
-- Outputs: XOUT the output matrix  TT+2 to
-- 4 beats of clock horizontal rows; 4 x 9bit residuals each row; little endian order.

-- XST: old: 409 slices; 149 MHz; Xpower 20mW @@ 120MHz

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use ieee.numeric_std.ALL;

entity invtransform is
	port (
		CLK : in std_logic;					--fast io clock
		ENABLE : in std_logic;				--values input only when this is 1
		WIN : in std_logic_vector(15 downto 0);	--input (reverse zigzag order)
		VALID : out std_logic := '0';				--values output only when this is 1
		XOUT : out std_logic_vector(39 downto 0):= (others => '0')	--4 x 10bit, first px is lsbs
	);
end invtransform;

architecture hw of invtransform is
	--
	--index to the d and f are (y first) as per std d and f
	signal d01 : std_logic_vector(15 downto 0) := (others => '0');
	signal d02 : std_logic_vector(15 downto 0) := (others => '0');
	signal d03 : std_logic_vector(15 downto 0) := (others => '0');
	signal d11 : std_logic_vector(15 downto 0) := (others => '0');
	signal d12 : std_logic_vector(15 downto 0) := (others => '0');
	signal d13 : std_logic_vector(15 downto 0) := (others => '0');
	signal d21 : std_logic_vector(15 downto 0) := (others => '0');
	signal d22 : std_logic_vector(15 downto 0) := (others => '0');
	signal d23 : std_logic_vector(15 downto 0) := (others => '0');
	signal d31 : std_logic_vector(15 downto 0) := (others => '0');
	signal d32 : std_logic_vector(15 downto 0) := (others => '0');
	signal d33 : std_logic_vector(15 downto 0) := (others => '0');
	signal e0 : std_logic_vector(15 downto 0) := (others => '0');
	signal e1 : std_logic_vector(15 downto 0) := (others => '0');
	signal e2 : std_logic_vector(15 downto 0) := (others => '0');
	signal e3 : std_logic_vector(15 downto 0) := (others => '0');
	signal f00 : std_logic_vector(15 downto 0) := (others => '0');
	signal f01 : std_logic_vector(15 downto 0) := (others => '0');
	signal f02 : std_logic_vector(15 downto 0) := (others => '0');
	signal f03 : std_logic_vector(15 downto 0) := (others => '0');
	signal f10 : std_logic_vector(15 downto 0) := (others => '0');
	signal f11 : std_logic_vector(15 downto 0) := (others => '0');
	signal f12 : std_logic_vector(15 downto 0) := (others => '0');
	signal f13 : std_logic_vector(15 downto 0) := (others => '0');
	signal f20 : std_logic_vector(15 downto 0) := (others => '0');
	signal f21 : std_logic_vector(15 downto 0) := (others => '0');
	signal f22 : std_logic_vector(15 downto 0) := (others => '0');
	signal f23 : std_logic_vector(15 downto 0) := (others => '0');
	signal f30 : std_logic_vector(15 downto 0) := (others => '0');
	signal f31 : std_logic_vector(15 downto 0) := (others => '0');
	signal f32 : std_logic_vector(15 downto 0) := (others => '0');
	signal f33 : std_logic_vector(15 downto 0) := (others => '0');
	signal g0 : std_logic_vector(15 downto 0) := (others => '0');
	signal g1 : std_logic_vector(15 downto 0) := (others => '0');
	signal g2 : std_logic_vector(15 downto 0) := (others => '0');
	signal g3 : std_logic_vector(15 downto 0) := (others => '0');
	signal h00 : std_logic_vector(9 downto 0) := (others => '0');
	signal h01 : std_logic_vector(9 downto 0) := (others => '0');
	signal h02 : std_logic_vector(9 downto 0) := (others => '0');
	signal h10 : std_logic_vector(9 downto 0) := (others => '0');
	signal h11 : std_logic_vector(9 downto 0) := (others => '0');
	signal h12 : std_logic_vector(9 downto 0) := (others => '0');
	signal h13 : std_logic_vector(9 downto 0) := (others => '0');
	signal h20 : std_logic_vector(9 downto 0) := (others => '0');
	signal h21 : std_logic_vector(9 downto 0) := (others => '0');
	signal h22 : std_logic_vector(9 downto 0) := (others => '0');
	signal h23 : std_logic_vector(9 downto 0) := (others => '0');
	signal h30 : std_logic_vector(9 downto 0) := (others => '0');
	signal h31 : std_logic_vector(9 downto 0) := (others => '0');
	signal h32 : std_logic_vector(9 downto 0) := (others => '0');
	signal h33 : std_logic_vector(9 downto 0) := (others => '0');
	signal hx0 : std_logic_vector(15 downto 0) := (others => '0');
	signal hx1 : std_logic_vector(15 downto 0) := (others => '0');
	signal hx2 : std_logic_vector(15 downto 0) := (others => '0');
	signal hx3 : std_logic_vector(15 downto 0) := (others => '0');
	--
	signal iww : std_logic_vector(3 downto 0) := b"0000";
	signal ixx : std_logic_vector(3 downto 0) := b"0000";
	--
	alias xout0 : std_logic_vector(9 downto 0) is XOUT(9 downto 0);
	alias xout1 : std_logic_vector(9 downto 0) is XOUT(19 downto 10);
	alias xout2 : std_logic_vector(9 downto 0) is XOUT(29 downto 20);
	alias xout3 : std_logic_vector(9 downto 0) is XOUT(39 downto 30);
begin
	--
process(CLK)
	variable d00 : std_logic_vector(15 downto 0) := (others => '0');
	variable d10 : std_logic_vector(15 downto 0) := (others => '0');
	variable d20 : std_logic_vector(15 downto 0) := (others => '0');
	variable d30 : std_logic_vector(15 downto 0) := (others => '0');
	variable h0 : std_logic_vector(15 downto 0) := (others => '0');
	variable h1 : std_logic_vector(15 downto 0) := (others => '0');
	variable h2 : std_logic_vector(15 downto 0) := (others => '0');
	variable h3 : std_logic_vector(15 downto 0) := (others => '0');
	variable h03 : std_logic_vector(9 downto 0) := (others => '0');
begin
	if rising_edge(CLK) then
		if ENABLE='1' or iww /= 0 then
			iww <= iww + 1;
		end if;
		if iww=15 or ixx /= 0 then
			ixx <= ixx + 1;
		end if;
	end if;
	if rising_edge(CLK) then
		--input: in reverse zigzag order
		if iww = 0 then
			d33 <= WIN;	--ROW3&COL3;
		elsif iww = 1 then
			d32 <= WIN;	--ROW3&COL2 
		elsif iww = 2 then
			d23 <= WIN;	--ROW2&COL3 
		elsif iww = 3 then
			d13 <= WIN;	--ROW1&COL3 
		elsif iww = 4 then
			d22 <= WIN;	--ROW2&COL2 
		elsif iww = 5 then
			d31 <= WIN;	--ROW3&COL1 
		elsif iww = 6 then
			d30 := WIN;	--ROW3&COL0
			e0 <= d30 + d32;	--process ROW3
			e1 <= d30 - d32;
			e2 <= (d31(15)&d31(15 downto 1)) - d33;
			e3 <= d31 + (d33(15)&d33(15 downto 1));
		elsif iww = 7 then
			f30 <= e0 + e3;
			f31 <= e1 + e2;
			f32 <= e1 - e2;
			f33 <= e0 - e3;
			d21 <= WIN;	--ROW2&COL1 
		elsif iww = 8 then
			d12 <= WIN;	--ROW1&COL2 
		elsif iww = 9 then
			d03 <= WIN;	--ROW0&COL3
		elsif iww = 10 then
			d02 <= WIN;	--ROW0&COL2
		elsif iww = 11 then
			d11 <= WIN;	--ROW1&COL1 
		elsif iww = 12 then
			d20 := WIN;	--ROW2&COL0 
			e0 <= d20 + d22;	--process ROW2
			e1 <= d20 - d22;
			e2 <= (d21(15)&d21(15 downto 1)) - d23;
			e3 <= d21 + (d23(15)&d23(15 downto 1));
		elsif iww = 13 then
			f20 <= e0 + e3;
			f21 <= e1 + e2;
			f22 <= e1 - e2;
			f23 <= e0 - e3;
			d10 := WIN;	--ROW1&COL0
			e0 <= d10 + d12;	--process ROW1
			e1 <= d10 - d12;
			e2 <= (d11(15)&d11(15 downto 1)) - d13;
			e3 <= d11 + (d13(15)&d13(15 downto 1));
		elsif iww = 14 then
			f10 <= e0 + e3;
			f11 <= e1 + e2;
			f12 <= e1 - e2;
			f13 <= e0 - e3;
			d01 <= WIN;	--ROW0&COL1
		elsif iww = 15 then
			d00 := WIN;	--ROW0&COL0
			e0 <= d00 + d02;	--process ROW1
			e1 <= d00 - d02;
			e2 <= (d01(15)&d01(15 downto 1)) - d03;
			e3 <= d01 + (d03(15)&d03(15 downto 1));
		end if;
		--output stages (immediately after input stage 15)
		if ixx = 1 then
			f00 <= e0 + e3;	--complete input stage
			f01 <= e1 + e2;
			f02 <= e1 - e2;
			f03 <= e0 - e3;
		elsif ixx = 2 then
			g0 <= f00 + f20;		--col 0
			g1 <= f00 - f20;
			g2 <= (f10(15)&f10(15 downto 1)) - f30;
			g3 <= f10 + (f30(15)&f30(15 downto 1));
		elsif ixx = 3 then
			h0 := (g0 + g3) + 32;	--32 is rounding factor
			h1 := (g1 + g2) + 32;
			h2 := (g1 - g2) + 32;
			h3 := (g0 - g3) + 32;
			h00 <= h0(15 downto 6);
			h10 <= h1(15 downto 6);
			h20 <= h2(15 downto 6);
			h30 <= h3(15 downto 6);
			--VALID <= '1';
			g0 <= f01 + f21;		--col 1
			g1 <= f01 - f21;
			g2 <= (f11(15)&f11(15 downto 1)) - f31;
			g3 <= f11 + (f31(15)&f31(15 downto 1));
			--XOUT <= (see above)
		elsif ixx = 4 then
			h0 := (g0 + g3) + 32;	--32 is rounding factor
			h1 := (g1 + g2) + 32;
			h2 := (g1 - g2) + 32;
			h3 := (g0 - g3) + 32;
			h01 <= h0(15 downto 6);
			h11 <= h1(15 downto 6);
			h21 <= h2(15 downto 6);
			h31 <= h3(15 downto 6);
			g0 <= f02 + f22;		--col 2
			g1 <= f02 - f22;
			g2 <= (f12(15)&f12(15 downto 1)) - f32;
			g3 <= f12 + (f32(15)&f32(15 downto 1));
		elsif ixx = 5 then
			h0 := (g0 + g3) + 32;	--32 is rounding factor
			h1 := (g1 + g2) + 32;
			h2 := (g1 - g2) + 32;
			h3 := (g0 - g3) + 32;
			h02 <= h0(15 downto 6);
			h12 <= h1(15 downto 6);
			h22 <= h2(15 downto 6);
			h32 <= h3(15 downto 6);
			g0 <= f03 + f23;		--col 3
			g1 <= f03 - f23;
			g2 <= (f13(15)&f13(15 downto 1)) - f33;
			g3 <= f13 + (f33(15)&f33(15 downto 1));
		elsif ixx = 6 then
			h0 := (g0 + g3) + 32;	--32 is rounding factor
			h1 := (g1 + g2) + 32;
			h2 := (g1 - g2) + 32;
			h3 := (g0 - g3) + 32;
			h03 := h0(15 downto 6);
			h13 <= h1(15 downto 6);
			h23 <= h2(15 downto 6);
			h33 <= h3(15 downto 6);
			VALID <= '1';
			xout0 <= h00;
			xout1 <= h01;
			xout2 <= h02;
			xout3 <= h03;
		elsif ixx=7 then
			xout0 <= h10;
			xout1 <= h11;
			xout2 <= h12;
			xout3 <= h13;
		elsif ixx=8 then
			xout0 <= h20;
			xout1 <= h21;
			xout2 <= h22;
			xout3 <= h23;
		elsif ixx=9 then
			xout0 <= h30;
			xout1 <= h31;
			xout2 <= h32;
			xout3 <= h33;
		elsif ixx=10 then
			VALID <= '0';
		end if;
		hx0 <= h0;--DEBUG
		hx1 <= h1;
		hx2 <= h2;
		hx3 <= h3;
	end if;
end process;
	--
end hw; --of invtransform;
@


1.1
log
@working; v0.2
@
text
@d34 9
a42 9
-- We compute a result matrix X from Cf W CfT
-- where W is the input matrix, X the result matrix
-- Cf is the inverse transform matrix, and CfT its transpose.
-- The vertical part Cf W is done first (opposite order from std, but
-- "mathematically identical" as required by the std)

-- the intermediate matrix F is initially a placeholder for the input coeffs
-- and later the result of Cf W computation
-- FF00 is x=0,y=0,  FF01 is x=1 etc
d46 1
a46 1
-- Outputs: XOUT the output matrix  TT+? to
d49 1
a49 1
-- XST: 409 slices; 149 MHz; Xpower 20mW @@ 120MHz
a57 3
	generic (
		LASTADVANCE : integer := 1
	);
a61 1
		LAST : out std_logic := '0';		--set when last coeff about to be input
d63 1
a63 1
		XOUT : out std_logic_vector(35 downto 0):= (others => '0')	--4 x 9bit, first px is lsbs
d69 33
d106 19
a124 25
	signal ff00 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff01 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff02 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff03 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff10 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff11 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff12 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff13 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff20 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff21 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff22 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff23 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff30 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff31 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff32 : std_logic_vector(15 downto 0) := (others => '0');
	signal ff33 : std_logic_vector(15 downto 0) := (others => '0');
	signal ii33 : std_logic_vector(15 downto 0) := (others => '0');
	signal e0 : std_logic_vector(15 downto 0) := (others => '0');
	signal e1 : std_logic_vector(15 downto 0) := (others => '0');
	signal e2 : std_logic_vector(15 downto 0) := (others => '0');
	signal e3 : std_logic_vector(15 downto 0) := (others => '0');
	signal x0 : std_logic_vector(15 downto 0) := (others => '0');
	signal x1 : std_logic_vector(15 downto 0) := (others => '0');
	signal x2 : std_logic_vector(15 downto 0) := (others => '0');
	signal x3 : std_logic_vector(15 downto 0) := (others => '0');
d127 1
a127 2
	signal ixx : std_logic_vector(2 downto 0) := b"000";
	signal valid1 : std_logic := '0';
d129 4
a132 4
	alias xout0 : std_logic_vector(8 downto 0) is XOUT(8 downto 0);
	alias xout1 : std_logic_vector(8 downto 0) is XOUT(17 downto 9);
	alias xout2 : std_logic_vector(8 downto 0) is XOUT(26 downto 18);
	alias xout3 : std_logic_vector(8 downto 0) is XOUT(35 downto 27);
d136 9
d155 49
a203 12
		--input: the order shown here is reverse
		--(it starts at the end and works backwards for reverse zigzag)
		if iww = 15 then
			--ROW0&COL0 ; process col 0
			g0 <= WIN + ff20;
			g1 <= WIN - ff20;
			g2 <= (ff10(15)&ff10(15 downto 1)) - ff30;
			g3 <= ff10 + (ff30(15)&ff30(15 downto 1));
			ff01 <= g0 + g3;
			ff11 <= g1 + g2;
			ff21 <= g1 - g2;
			ff31 <= g0 - g3;
d205 11
a215 54
			--ROW0&COL1 ; process col 1
			g0 <= WIN + ff21;
			g1 <= WIN - ff21;
			g2 <= (ff11(15)&ff11(15 downto 1)) - ff31;
			g3 <= ff11 + (ff31(15)&ff31(15 downto 1));
		elsif iww = 13 then
			ff10 <= WIN;	--ROW1&COL0 
		elsif iww = 12 then
			ff20 <= WIN;	--ROW2&COL0 
		elsif iww = 11 then
			ff11 <= WIN;	--ROW1&COL1 
			ff02 <= g0 + g3;
			ff12 <= g1 + g2;
			ff22 <= g1 - g2;
			ff32 <= g0 - g3;
		elsif iww = 10 then
			--ROW0&COL2 ; process col 2
			g0 <= WIN + ff22;
			g1 <= WIN - ff22;
			g2 <= (ff12(15)&ff12(15 downto 1)) - ff32;
			g3 <= ff12 + (ff32(15)&ff32(15 downto 1));
			ff03 <= g0 + g3;
			ff13 <= g1 + g2;
			ff23 <= g1 - g2;
			ff33 <= g0 - g3;
		elsif iww = 9 then
			--ROW0&COL3 ; process col 3 
			g0 <= WIN + ff23;
			g1 <= WIN - ff23;
			g2 <= (ff13(15)&ff13(15 downto 1)) - ii33;
			g3 <= ff13 + (ii33(15)&ii33(15 downto 1));
		elsif iww = 8 then
			ff12 <= WIN;	--ROW1&COL2 
		elsif iww = 7 then
			ff21 <= WIN;	--ROW2&COL1 
		elsif iww = 6 then
			ff30 <= WIN;	--ROW3&COL0
		elsif iww = 5 then
			ff31 <= WIN;	--ROW3&COL1 
		elsif iww = 4 then
			ff22 <= WIN;	--ROW2&COL2 
		elsif iww = 3 then
			ff13 <= WIN;	--ROW1&COL3 
		elsif iww = 2 then
			ff23 <= WIN;	--ROW2&COL3 
		elsif iww = 1 then
			ff32 <= WIN;	--ROW3&COL2 
		elsif iww = 0 then
			ii33 <= WIN;	--ROW3&COL3;
		end if;
		if iww=15-LASTADVANCE-1 then
			LAST <= '1';
		else
			LAST <= '0';
d217 1
a217 2
		--
		--output stages (start immediately after input)...
d219 4
a222 4
			ff00 <= g0 + g3;	--complete the input stage
			ff10 <= g1 + g2;
			ff20 <= g1 - g2;
			ff30 <= g0 - g3;
d224 4
a227 4
			e0 <= ff00 + ff02;		--row 0
			e1 <= ff00 - ff02;
			e2 <= (ff01(15)&ff01(15 downto 1)) - ff03;
			e3 <= ff01 + (ff03(15)&ff03(15 downto 1));
d229 14
a242 6
			valid1 <= '1';
			e0 <= ff10 + ff12;		--row 1
			e1 <= ff10 - ff12;
			e2 <= (ff11(15)&ff11(15 downto 1)) - ff13;
			e3 <= ff11 + (ff13(15)&ff13(15 downto 1));
			--XOUT <= (see below)
d244 12
a255 5
			e0 <= ff20 + ff22;		--row 2
			e1 <= ff20 - ff22;
			e2 <= (ff21(15)&ff21(15 downto 1)) - ff23;
			e3 <= ff21 + (ff23(15)&ff23(15 downto 1));
			--XOUT <= (see below)
d257 26
a282 7
			e0 <= ff30 + ff32;		--row 3
			e1 <= ff30 - ff32;
			e2 <= (ff31(15)&ff31(15 downto 1)) - ff33;
			e3 <= ff31 + (ff33(15)&ff33(15 downto 1));
			--XOUT <= (see below)
		--elsif ixx = 6 then
			--XOUT <= (see below)
d284 16
a299 39
			valid1 <= '0';
		end if;
		if ixx /= 0 then
			x0 <= (e0 + e3) + 32;	--32 is rounding factor
			x1 <= (e1 + e2) + 32;
			x2 <= (e1 - e2) + 32;
			x3 <= (e0 - e3) + 32;
		end if;
		if ixx /= 0 then
			--clip to XOUT 4 segments
			--NOTE: this is optional, not in standard (clipping after reconstruct)
			if x0(15)=x0(14)  then 
				xout0 <= x0(14 downto 6);
			elsif x0(15)='0' then
				xout0 <= b"011111111";	--clip max
			else
				xout0 <= b"100000000";	--clip min
			end if;
			if x1(15)=x1(14) then 
				xout1 <= x1(14 downto 6);
			elsif x1(15)='0' then
				xout1 <= b"011111111";	--clip max
			else
				xout1 <= b"100000000";	--clip min
			end if;
			if x2(15)=x2(14) then 
				xout2 <= x2(14 downto 6);
			elsif x2(15)='0' then
				xout2 <= b"011111111";	--clip max
			else
				xout2 <= b"100000000";	--clip min
			end if;
			if x3(15)=x3(14) then 
				xout3 <= x3(14 downto 6);
			elsif x3(15)='0' then
				xout3 <= b"011111111";	--clip max
			else
				xout3 <= b"100000000";	--clip min
			end if;
d301 4
a304 1
		VALID <= valid1;


