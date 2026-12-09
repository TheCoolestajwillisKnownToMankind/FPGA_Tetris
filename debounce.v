// debounce.v  -- professor's file with two fixes (marked FIX):
//   1. MAYBE_ZERO now returns to ZERO (it went to ONE, so SW_db could never fall back to 0)
//   2. calming window widened from 100 cycles (2 us) to 500,000 cycles (10 ms at 50 MHz)
//   Also: SW_db is now cleared on reset.
// This file contains both modules, so it REPLACES the professor's original file.
// For simulation, temporarily lower CALMING_WINDOW (e.g. 20'd20) so tests run fast.

module debounce_switches(
input clk,
input rst,
input [17:0]SW, 
output [17:0]SW_db
);

debounce db0(clk, rst, SW[0], SW_db[0]);
debounce db1(clk, rst, SW[1], SW_db[1]);
debounce db2(clk, rst, SW[2], SW_db[2]);
debounce db3(clk, rst, SW[3], SW_db[3]);
debounce db4(clk, rst, SW[4], SW_db[4]);
debounce db5(clk, rst, SW[5], SW_db[5]);
debounce db6(clk, rst, SW[6], SW_db[6]);
debounce db7(clk, rst, SW[7], SW_db[7]);
debounce db10(clk, rst, SW[8], SW_db[8]);
debounce db11(clk, rst, SW[9], SW_db[9]);
debounce db12(clk, rst, SW[10], SW_db[10]);
debounce db13(clk, rst, SW[11], SW_db[11]);
debounce db14(clk, rst, SW[12], SW_db[12]);
debounce db15(clk, rst, SW[13], SW_db[13]);
debounce db16(clk, rst, SW[14], SW_db[14]);
debounce db17(clk, rst, SW[15], SW_db[15]);
debounce db18(clk, rst, SW[16], SW_db[16]);
debounce db19(clk, rst, SW[17], SW_db[17]);

endmodule

module debounce (
input clk,
input rst,
input SW, 
output reg SW_db
);

// FIX 3: the button is asynchronous to clk. Two flip flops line it up with the clock
// so the state machine never sees it change right at a clock edge.
reg sw_s1, sw_s2;
always @(posedge clk or negedge rst) begin
	if (rst == 1'b0) begin sw_s1 <= 1'b0; sw_s2 <= 1'b0; end
	else begin sw_s1 <= SW; sw_s2 <= sw_s1; end
end

reg [19:0]count;                                // FIX: was [7:0]
parameter CALMING_WINDOW = 20'd500000;          // FIX: was 8'd100 (and unused)

reg [2:0]S;
reg [2:0]NS;
parameter
	START = 3'd0,
	ONE = 3'd1,
	MAYBE_ONE = 3'd2,
	ZERO = 3'd3,
	MAYBE_ZERO = 3'd4,
	ERROR = 3'b111;

always @(posedge clk or negedge rst)
begin
	if (rst == 1'b0)
		S <= START;
	else
		S <= NS;
end

always @(*)
begin
	case (S)
		START: NS = ZERO; // typically switches are off
		ONE: 
			if (sw_s2 == 1'b0)
				NS = MAYBE_ZERO;
			else
				NS = ONE;
		MAYBE_ONE:
			if (sw_s2 == 1'b1 && count > CALMING_WINDOW)
				NS = ONE;
			else if (sw_s2 == 1'b1)
				NS = MAYBE_ONE;
			else
				NS = ZERO;
		ZERO:
			if (sw_s2 == 1'b1)
				NS = MAYBE_ONE;
			else
				NS = ZERO;
		MAYBE_ZERO:
			if (sw_s2 == 1'b0 && count > CALMING_WINDOW)
				NS = ZERO;                      // FIX: was ONE
			else if (sw_s2 == 1'b0)
				NS = MAYBE_ZERO;
			else
				NS = ONE;
		default: NS = ZERO;   // FIX 4: an illegal state recovers instead of trapping
	endcase
end

	
always @(posedge clk or negedge rst)
begin
	if (rst == 1'b0)
	begin
		count <= 20'd0;
		SW_db <= 1'b0;                          // FIX: start cleared
	end
	else
		case (S)
			START:
			begin
				count <= 20'd0;
			end
			ONE: 
			begin
				count <= 20'd0;
				SW_db <= 1'b1;
			end
			MAYBE_ONE:
			begin
				count <= count + 1'b1;
				SW_db <= 1'b0;
			end
			ZERO:
			begin
				count <= 20'd0;				
				SW_db <= 1'b0;
			end
			MAYBE_ZERO:
			begin
				count <= count + 1'b1;
				SW_db <= 1'b1;
			end
		endcase
end

endmodule
