// vga_driver_to_frame_buf.v -- top level for the game
// Same module name and ports as the render test, so the pin assignments still work.
//
//   KEY[0] = reset (active low)
//   KEY[1] = left   KEY[2] = right   KEY[3] = rotate
//   SW[0]  = start (flip down to go back to the title screen)
//   SW[1]  = fast fall
//   SW[2]  = rotate direction (down = clockwise, up = counter-clockwise)
//   HEX1 HEX0 = lines cleared
//   LEDR[0] = playing, LEDR[9] = game over
module vga_driver_to_frame_buf (
	input 		          		CLOCK_50,

	output		     [6:0]		HEX0,
	output		     [6:0]		HEX1,
	output		     [6:0]		HEX2,
	output		     [6:0]		HEX3,

	input 		     [3:0]		KEY,
	output		     [9:0]		LEDR,
	input 		     [9:0]		SW,

	output		          		VGA_BLANK_N,
	output		     [7:0]		VGA_B,
	output		          		VGA_CLK,
	output		     [7:0]		VGA_G,
	output		          		VGA_HS,
	output		     [7:0]		VGA_R,
	output		          		VGA_SYNC_N,
	output		          		VGA_VS
);

wire clk;
wire rst;
assign clk = CLOCK_50;
assign rst = ~SW[1];          // active low reset

// buttons to one clock pulses
// input_cond wants {rotr, rotl, right, left}. KEY[0] is the reset, so it gets
// KEY[3:1] and the 4th input is tied high (not pressed).
wire left_p, right_p, rot_p, unused_rotr;
input_cond inp(
	.clk(clk), .rst(rst),
	.KEY({1'b1, KEY[3:1]}),
	.left_p(left_p), .right_p(right_p), .rotl_p(rot_p), .rotr_p(unused_rotr)
);

// game
wire active_pixels;
wire frame_done;
wire [9:0] x;
wire [9:0] y;

wire [219:0] board;
wire check_row_full;
wire lock_en, clear_en, clear_all;
wire [3:0] lx0, lx1, lx2, lx3;
wire [4:0] ly0, ly1, ly2, ly3;
wire [4:0] clear_row, check_row;
wire signed [5:0] c_x0, c_y0, c_x1, c_y1, c_x2, c_y2, c_x3, c_y3;
wire [3:0] lines_ones, lines_tens;
wire game_over, playing;

tetris_game game(
	.clk(clk), .rst(rst), .frame_done(frame_done),
	.start(SW[0]), .fast(~KEY[0]), .rot_ccw(SW[2]),
	.left_p(left_p), .right_p(right_p), .rot_p(rot_p),
	.board(board), .check_row_full(check_row_full),
	.c_x0(c_x0), .c_y0(c_y0), .c_x1(c_x1), .c_y1(c_y1),
	.c_x2(c_x2), .c_y2(c_y2), .c_x3(c_x3), .c_y3(c_y3),
	.lock_en(lock_en),
	.lx0(lx0), .lx1(lx1), .lx2(lx2), .lx3(lx3),
	.ly0(ly0), .ly1(ly1), .ly2(ly2), .ly3(ly3),
	.clear_en(clear_en), .clear_row(clear_row), .check_row(check_row),
	.clear_all(clear_all),
	.lines_ones(lines_ones), .lines_tens(lines_tens),
	.game_over(game_over), .playing(playing)
);

board_memory mem(
	.clk(clk), .rst_n(rst),
	.clear_all(clear_all),
	.lock_en(lock_en),
	.lx0(lx0), .lx1(lx1), .lx2(lx2), .lx3(lx3),
	.ly0(ly0), .ly1(ly1), .ly2(ly2), .ly3(ly3),
	.clear_en(clear_en), .clear_row(clear_row),
	.check_row(check_row), .check_row_full(check_row_full),
	.board(board)
);

// score display and LEDs
seg7 s0(.digit(lines_ones), .seg(HEX0));
seg7 s1(.digit(lines_tens), .seg(HEX1));
assign HEX2 = 7'h7F;          // off (active low)
assign HEX3 = 7'h7F;

assign LEDR = {game_over, 8'd0, playing};

// drawing
wire [14:0] r_addr;
wire [23:0] r_data;
wire        r_pix;

board_renderer rend(
	.clk(clk), .rst(rst), .frame_done(frame_done),
	.board(board),
	.px0(c_x0), .py0(c_y0), .px1(c_x1), .py1(c_y1),
	.px2(c_x2), .py2(c_y2), .px3(c_x3), .py3(c_y3),
	.lines_tens(lines_tens), .lines_ones(lines_ones),
	.wr_addr(r_addr), .wr_data(r_data), .wr_pix(r_pix)
);

vga_frame_driver my_frame_driver(
	.clk(clk),
	.rst(rst),

	.active_pixels(active_pixels),
	.frame_done(frame_done),

	.x(x),
	.y(y),

	.VGA_BLANK_N(VGA_BLANK_N),
	.VGA_CLK(VGA_CLK),
	.VGA_HS(VGA_HS),
	.VGA_SYNC_N(VGA_SYNC_N),
	.VGA_VS(VGA_VS),
	.VGA_B(VGA_B),
	.VGA_G(VGA_G),
	.VGA_R(VGA_R),

	.the_vga_draw_frame_write_mem_address(r_addr),
	.the_vga_draw_frame_write_mem_data(r_data),
	.the_vga_draw_frame_write_a_pixel(r_pix)
);

endmodule
