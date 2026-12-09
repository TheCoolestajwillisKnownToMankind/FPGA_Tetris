// board_renderer.v
// Draws the board and the falling piece into the 160x120 frame buffer.
// When frame_done goes high (vertical blanking) it writes every visible cell,
// one pixel per clock: 20 rows x 10 columns x 6x6 pixels = 7200 writes.
//
// Each cell is 6x6 buffer pixels, so the board is 60x120 and starts at x = 50.
// Board rows 0 and 1 are hidden, the visible rows are 2 to 21 (row 0 = top).
// The frame buffer address is column major: address = vx*120 + vy.
module board_renderer(
    input  wire         clk,
    input  wire         rst,                 // active low
    input  wire         frame_done,

    input  wire [219:0] board,               // from board_memory
    // the 4 cells of the falling piece (board coordinates)
    input  wire signed [5:0] px0, py0, px1, py1, px2, py2, px3, py3,

    // lines cleared, one decimal digit each (from tetris_game)
    input  wire [3:0]   lines_tens,
    input  wire [3:0]   lines_ones,

    // to vga_frame_driver
    output reg  [14:0]  wr_addr,
    output reg  [23:0]  wr_data,
    output reg          wr_pix
);

    reg [1:0]  state;      // 0 = waiting for blanking, 1 = drawing board, 2 = drawing lines counter
    reg        fd_prev;    // frame_done one clock ago
    reg [3:0]  cx;         // cell column 0 to 9
    reg [2:0]  ix;         // pixel inside the cell, x: 0 to 5
    reg [4:0]  cy;         // visible cell row 0 to 19
    reg [2:0]  iy;         // pixel inside the cell, y: 0 to 5

    // which board cell this is (skip the 2 hidden rows)
    wire [5:0] bcol = {2'b00, cx};
    wire [5:0] brow = {1'b0, cy} + 6'd2;

    // frame buffer address of this pixel
    wire [7:0]  vx   = 8'd50 + cx * 6 + ix;
    wire [6:0]  vy   = cy * 6 + iy;
    wire [14:0] addr = vx * 120 + vy;

    wire filled = board[brow * 10 + bcol];

    wire is_piece = (px0 == bcol && py0 == brow) ||
                    (px1 == bcol && py1 == brow) ||
                    (px2 == bcol && py2 == brow) ||
                    (px3 == bcol && py3 == brow);

    // last pixel row/column of each cell is the grid line
    wire gap = (ix == 3'd5) || (iy == 3'd5);

    reg [23:0] color;
    always @(*) begin
        if (gap)           color = 24'h101010;   // grid line
        else if (is_piece) color = 24'hFFC800;   // falling piece (yellow)
        else if (filled)   color = 24'h00A0E0;   // locked block (blue)
        else               color = 24'h303030;   // empty cell
    end


    // ---------------------------------------------------------------
    // Lines-cleared counter, top right of the screen
    // Two digits from a 3x5 font, each font pixel drawn as a 3x3 block,
    // so each digit is 9x15 buffer pixels. Region = 21 x 15 pixels:
    //   digit 1 (tens) = columns 0-8, gap = 9-11, digit 2 (ones) = columns 12-20
    // ---------------------------------------------------------------
    localparam SC_X0 = 8'd5;     // left edge of the counter (board ends at x = 109)
    localparam SC_Y0 = 7'd6;       // top edge of the counter

    reg [4:0] sx;                  // 0 to 20
    reg [3:0] sy;                  // 0 to 14

    wire        second  = (sx >= 5'd12);                       // ones digit?
    wire [4:0]  dx      = sx - 5'd12;                          // x inside the ones digit
    wire [4:0]  lx      = second ? dx : sx;                    // x inside whichever digit
    wire        in_gap  = (sx >= 5'd9) && (sx < 5'd12);
    wire [3:0]  digit   = second ? lines_ones : lines_tens;
    wire [1:0]  fcol    = lx / 3;                              // font column 0 to 2
    wire [2:0]  frow    = sy / 3;                              // font row 0 to 4

    // 3x5 font: 3 bits for one row of the digit, left pixel is bit 2
    reg [2:0] font_bits;
    always @(*) begin
        case ({digit, frow})
            {4'd0,3'd0}: font_bits = 3'b111;  {4'd0,3'd1}: font_bits = 3'b101;
            {4'd0,3'd2}: font_bits = 3'b101;  {4'd0,3'd3}: font_bits = 3'b101;
            {4'd0,3'd4}: font_bits = 3'b111;

            {4'd1,3'd0}: font_bits = 3'b010;  {4'd1,3'd1}: font_bits = 3'b110;
            {4'd1,3'd2}: font_bits = 3'b010;  {4'd1,3'd3}: font_bits = 3'b010;
            {4'd1,3'd4}: font_bits = 3'b111;

            {4'd2,3'd0}: font_bits = 3'b111;  {4'd2,3'd1}: font_bits = 3'b001;
            {4'd2,3'd2}: font_bits = 3'b111;  {4'd2,3'd3}: font_bits = 3'b100;
            {4'd2,3'd4}: font_bits = 3'b111;

            {4'd3,3'd0}: font_bits = 3'b111;  {4'd3,3'd1}: font_bits = 3'b001;
            {4'd3,3'd2}: font_bits = 3'b111;  {4'd3,3'd3}: font_bits = 3'b001;
            {4'd3,3'd4}: font_bits = 3'b111;

            {4'd4,3'd0}: font_bits = 3'b101;  {4'd4,3'd1}: font_bits = 3'b101;
            {4'd4,3'd2}: font_bits = 3'b111;  {4'd4,3'd3}: font_bits = 3'b001;
            {4'd4,3'd4}: font_bits = 3'b001;

            {4'd5,3'd0}: font_bits = 3'b111;  {4'd5,3'd1}: font_bits = 3'b100;
            {4'd5,3'd2}: font_bits = 3'b111;  {4'd5,3'd3}: font_bits = 3'b001;
            {4'd5,3'd4}: font_bits = 3'b111;

            {4'd6,3'd0}: font_bits = 3'b111;  {4'd6,3'd1}: font_bits = 3'b100;
            {4'd6,3'd2}: font_bits = 3'b111;  {4'd6,3'd3}: font_bits = 3'b101;
            {4'd6,3'd4}: font_bits = 3'b111;

            {4'd7,3'd0}: font_bits = 3'b111;  {4'd7,3'd1}: font_bits = 3'b001;
            {4'd7,3'd2}: font_bits = 3'b001;  {4'd7,3'd3}: font_bits = 3'b001;
            {4'd7,3'd4}: font_bits = 3'b001;

            {4'd8,3'd0}: font_bits = 3'b111;  {4'd8,3'd1}: font_bits = 3'b101;
            {4'd8,3'd2}: font_bits = 3'b111;  {4'd8,3'd3}: font_bits = 3'b101;
            {4'd8,3'd4}: font_bits = 3'b111;

            {4'd9,3'd0}: font_bits = 3'b111;  {4'd9,3'd1}: font_bits = 3'b101;
            {4'd9,3'd2}: font_bits = 3'b111;  {4'd9,3'd3}: font_bits = 3'b001;
            {4'd9,3'd4}: font_bits = 3'b111;

            default:     font_bits = 3'b000;
        endcase
    end

    wire pix_on = (!in_gap) && font_bits[2 - fcol];

    wire [7:0]  svx   = SC_X0 + sx;
    wire [6:0]  svy   = SC_Y0 + sy;
    wire [14:0] saddr = svx * 120 + svy;

    reg [23:0] scolor;
    always @(*) begin
        if (pix_on) scolor = 24'hFFFFFF;   // digit (white)
        else        scolor = 24'h000000;   // background, must be drawn so old digits get erased
    end

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            state   <= 2'd0;
            fd_prev <= 1'b0;
            sx <= 5'd0;  sy <= 4'd0;
            cx <= 4'd0;  ix <= 3'd0;  cy <= 5'd0;  iy <= 3'd0;
            wr_addr <= 15'd0;
            wr_data <= 24'd0;
            wr_pix  <= 1'b0;
        end else begin
            fd_prev <= frame_done;

            case (state)
                2'd0: begin   // waiting
                    wr_pix <= 1'b0;
                    if (frame_done == 1'b1 && fd_prev == 1'b0) begin
                        // blanking just started, redraw everything
                        cx <= 4'd0;  ix <= 3'd0;  cy <= 5'd0;  iy <= 3'd0;
                        state <= 2'd1;
                    end
                end

                2'd1: begin   // drawing the board, one pixel per clock
                    wr_addr <= addr;
                    wr_data <= color;
                    wr_pix  <= 1'b1;

                    // iy counts fastest, then cy, then ix, then cx
                    if (iy == 3'd5) begin
                        iy <= 3'd0;
                        if (cy == 5'd19) begin
                            cy <= 5'd0;
                            if (ix == 3'd5) begin
                                ix <= 3'd0;
                                if (cx == 4'd9) begin
                                    cx <= 4'd0;
                                    sx <= 5'd0;  sy <= 4'd0;
                                    state <= 2'd2;     // board done, now draw the counter
                                end else
                                    cx <= cx + 1'b1;
                            end else
                                ix <= ix + 1'b1;
                        end else
                            cy <= cy + 1'b1;
                    end else
                        iy <= iy + 1'b1;
                end

                2'd2: begin   // drawing the lines counter, one pixel per clock
                    wr_addr <= saddr;
                    wr_data <= scolor;
                    wr_pix  <= 1'b1;

                    // sy counts fastest, then sx
                    if (sy == 4'd14) begin
                        sy <= 4'd0;
                        if (sx == 5'd20) begin
                            sx <= 5'd0;
                            state <= 2'd0;     // this is the last pixel
                        end else
                            sx <= sx + 1'b1;
                    end else
                        sy <= sy + 1'b1;
                end

                default: state <= 2'd0;
            endcase
        end
    end

endmodule
