// tetris_game.v
// Game state machine. Keeps track of the falling piece and tells board_memory
// when to lock a piece or clear a row.
//
// start = SW[0], fast = ~KEY[0], rot_ccw = SW[2]
//
// states: 0 idle, 1 new piece, 2 spawn check, 3 fall, 4 lock, 5 scan rows, 6 game over
module tetris_game(
    input  wire        clk,
    input  wire        rst,              // active low
    input  wire        frame_done,       // high during vertical blanking
    input  wire        start,
    input  wire        fast,
    input  wire        left_p,
    input  wire        right_p,
    input  wire        rot_p,
    input  wire        rot_ccw,          // 0 = clockwise, 1 = counter-clockwise

    input  wire [219:0] board,           // from board_memory
    input  wire         check_row_full,  // from board_memory

    // piece cells for the renderer (row 0 = top)
    output reg signed [5:0] c_x0, c_y0, c_x1, c_y1, c_x2, c_y2, c_x3, c_y3,

    // to board_memory
    output wire        lock_en,
    output wire [3:0]  lx0, lx1, lx2, lx3,
    output wire [4:0]  ly0, ly1, ly2, ly3,
    output wire        clear_en,
    output wire [4:0]  clear_row,
    output wire [4:0]  check_row,
    output wire        clear_all,

    // lines cleared, one decimal digit each
    output reg  [3:0]  lines_ones,
    output reg  [3:0]  lines_tens,

    output wire        game_over,
    output wire        playing
);

    // state numbers
    wire [2:0] S_IDLE      = 3'd0;
    wire [2:0] S_NEWPIECE  = 3'd1;
    wire [2:0] S_SPAWNCHK  = 3'd2;
    wire [2:0] S_FALL      = 3'd3;
    wire [2:0] S_LOCK      = 3'd4;
    wire [2:0] S_SCAN      = 3'd5;
    wire [2:0] S_GAMEOVER  = 3'd6;

    reg [2:0] state;
    reg [2:0] ptype;                     // 0=I 1=O 2=T 3=S 4=Z 5=J 6=L
    reg [1:0] rot;
    reg signed [5:0] px, py;             // top left corner of the 4x4 box
    reg [5:0] grav_cnt;
    reg       grav_due;
    reg [2:0] rnd;                       // counts 0 to 6 forever
    reg [6:0] used;                      // bag: bit n is 1 if piece n was already dealt
    reg [4:0] row;                       // row being checked in the scan state
    reg       fd_prev;
    reg       start_s1, start_s2;        // two flip flops for the switches
    reg       fast_s1,  fast_s2;
    reg       ccw_s1,   ccw_s2;

    // one clock pulse each time frame_done goes high
    wire tick = frame_done & ~fd_prev;

    // frames between gravity steps
    reg [5:0] period;
    always @(*) begin
        if (fast_s2) period = 6'd2;
        else         period = 6'd30;
    end

    // what is wanted this clock (only while falling)
    wire in_fall  = (state == S_FALL);
    wire do_rot   = in_fall & rot_p;
    wire do_left  = in_fall & left_p  & ~rot_p;
    wire do_right = in_fall & right_p & ~rot_p & ~left_p;
    wire do_down  = in_fall & grav_due & ~rot_p & ~left_p & ~right_p;
    wire any_action = do_rot | do_left | do_right | do_down;

    // the piece after the wanted move. If nothing is wanted it is the same piece.
    reg signed [5:0] trial_px, trial_py;
    reg [1:0] trial_rot;
    always @(*) begin
        trial_px  = px;
        trial_py  = py;
        trial_rot = rot;
        if (do_left)  trial_px = px - 6'sd1;
        if (do_right) trial_px = px + 6'sd1;
        if (do_down)  trial_py = py + 6'sd1;
        if (do_rot) begin
            if (ccw_s2) trial_rot = rot - 2'd1;    // wraps 0 to 3
            else        trial_rot = rot + 2'd1;
        end
    end

    // piece shapes: one rom for the trial piece, one for the real piece
    wire [1:0] tdx0, tdx1, tdx2, tdx3, tdy0, tdy1, tdy2, tdy3;
    wire [1:0] cdx0, cdx1, cdx2, cdx3, cdy0, cdy1, cdy2, cdy3;

    piece_rom rom_trial(.ptype(ptype), .rot(trial_rot),
                        .dx0(tdx0), .dx1(tdx1), .dx2(tdx2), .dx3(tdx3),
                        .dy0(tdy0), .dy1(tdy1), .dy2(tdy2), .dy3(tdy3));

    piece_rom rom_cur(.ptype(ptype), .rot(rot),
                      .dx0(cdx0), .dx1(cdx1), .dx2(cdx2), .dx3(cdx3),
                      .dy0(cdy0), .dy1(cdy1), .dy2(cdy2), .dy3(cdy3));

    // trial cells on the board
    wire signed [5:0] tx0 = trial_px + $signed({4'b0000, tdx0});
    wire signed [5:0] tx1 = trial_px + $signed({4'b0000, tdx1});
    wire signed [5:0] tx2 = trial_px + $signed({4'b0000, tdx2});
    wire signed [5:0] tx3 = trial_px + $signed({4'b0000, tdx3});
    wire signed [5:0] ty0 = trial_py + $signed({4'b0000, tdy0});
    wire signed [5:0] ty1 = trial_py + $signed({4'b0000, tdy1});
    wire signed [5:0] ty2 = trial_py + $signed({4'b0000, tdy2});
    wire signed [5:0] ty3 = trial_py + $signed({4'b0000, tdy3});

    // real cells on the board
    wire signed [5:0] k_x0 = px + $signed({4'b0000, cdx0});
    wire signed [5:0] k_x1 = px + $signed({4'b0000, cdx1});
    wire signed [5:0] k_x2 = px + $signed({4'b0000, cdx2});
    wire signed [5:0] k_x3 = px + $signed({4'b0000, cdx3});
    wire signed [5:0] k_y0 = py + $signed({4'b0000, cdy0});
    wire signed [5:0] k_y1 = py + $signed({4'b0000, cdy1});
    wire signed [5:0] k_y2 = py + $signed({4'b0000, cdy2});
    wire signed [5:0] k_y3 = py + $signed({4'b0000, cdy3});

    // The renderer only gets the piece while there is a live one.
    // Otherwise the cells are sent far off the board (-8) so nothing is drawn.
    wire show_piece = (state == S_FALL) || (state == S_SPAWNCHK) ||
                      (state == S_LOCK) || (state == S_GAMEOVER);
    always @(*) begin
        if (show_piece) begin
            c_x0 = k_x0;  c_y0 = k_y0;
            c_x1 = k_x1;  c_y1 = k_y1;
            c_x2 = k_x2;  c_y2 = k_y2;
            c_x3 = k_x3;  c_y3 = k_y3;
        end else begin
            c_x0 = -6'sd8;  c_y0 = -6'sd8;
            c_x1 = -6'sd8;  c_y1 = -6'sd8;
            c_x2 = -6'sd8;  c_y2 = -6'sd8;
            c_x3 = -6'sd8;  c_y3 = -6'sd8;
        end
    end

    // collision check on the trial cells
    wire b0, b1, b2, b3;
    cell_blocked cb0(.x(tx0), .y(ty0), .board(board), .blocked(b0));
    cell_blocked cb1(.x(tx1), .y(ty1), .board(board), .blocked(b1));
    cell_blocked cb2(.x(tx2), .y(ty2), .board(board), .blocked(b2));
    cell_blocked cb3(.x(tx3), .y(ty3), .board(board), .blocked(b3));
    wire collide = b0 | b1 | b2 | b3;

    // lock coordinates for board_memory
    assign lx0 = k_x0[3:0];  assign ly0 = k_y0[4:0];
    assign lx1 = k_x1[3:0];  assign ly1 = k_y1[4:0];
    assign lx2 = k_x2[3:0];  assign ly2 = k_y2[4:0];
    assign lx3 = k_x3[3:0];  assign ly3 = k_y3[4:0];

    assign lock_en   = (state == S_LOCK);
    assign clear_all = (state == S_IDLE);
    assign clear_en  = (state == S_SCAN) && check_row_full;
    assign check_row = row;
    assign clear_row = row;

    assign game_over = (state == S_GAMEOVER);
    assign playing   = (state != S_IDLE) && (state != S_GAMEOVER);

    // a piece locked in the two hidden rows ends the game
    wire hidden = (k_y0 < 6'sd2) || (k_y1 < 6'sd2) || (k_y2 < 6'sd2) || (k_y3 < 6'sd2);

    // 7 bag: every piece is dealt once before any piece repeats.
    // Start at rnd and go up (6 wraps to 0) until a piece that is not used yet is found.
    reg [2:0] a0, a1, a2, a3, a4, a5, a6;
    always @(*) begin
        a0 = rnd;
        if (a0 == 3'd6) a1 = 3'd0; else a1 = a0 + 3'd1;
        if (a1 == 3'd6) a2 = 3'd0; else a2 = a1 + 3'd1;
        if (a2 == 3'd6) a3 = 3'd0; else a3 = a2 + 3'd1;
        if (a3 == 3'd6) a4 = 3'd0; else a4 = a3 + 3'd1;
        if (a4 == 3'd6) a5 = 3'd0; else a5 = a4 + 3'd1;
        if (a5 == 3'd6) a6 = 3'd0; else a6 = a5 + 3'd1;
    end

    reg [2:0] pick;
    always @(*) begin
        if      (used[a0] == 1'b0) pick = a0;
        else if (used[a1] == 1'b0) pick = a1;
        else if (used[a2] == 1'b0) pick = a2;
        else if (used[a3] == 1'b0) pick = a3;
        else if (used[a4] == 1'b0) pick = a4;
        else if (used[a5] == 1'b0) pick = a5;
        else                       pick = a6;
    end

    wire [6:0] used_next = used | (7'd1 << pick);

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            state <= 3'd0;
            ptype <= 3'd0;
            rot   <= 2'd0;
            px    <= 6'sd0;
            py    <= 6'sd0;
            grav_cnt <= 6'd0;
            grav_due <= 1'b0;
            rnd   <= 3'd0;
            used  <= 7'd0;
            row   <= 5'd21;
            lines_ones <= 4'd0;
            lines_tens <= 4'd0;
            fd_prev  <= 1'b0;
            start_s1 <= 1'b0;  start_s2 <= 1'b0;
            fast_s1  <= 1'b0;  fast_s2  <= 1'b0;
            ccw_s1   <= 1'b0;  ccw_s2   <= 1'b0;
        end else begin
            fd_prev  <= frame_done;
            start_s1 <= start;    start_s2 <= start_s1;
            fast_s1  <= fast;     fast_s2  <= fast_s1;
            ccw_s1   <= rot_ccw;  ccw_s2   <= ccw_s1;
				rnd <= rnd << 1;

            if (rnd >= 3'd6) rnd <= 3'd0;
            else             rnd <= rnd + 3'd1;

            if (state == S_IDLE) begin
                lines_ones <= 4'd0;
                lines_tens <= 4'd0;
                used <= 7'd0;                 // new game, new bag
                if (start_s2) state <= S_NEWPIECE;
            end

            else if (state == S_NEWPIECE) begin
                ptype    <= pick;
                // bag is full now, so start a new one
                if (used_next == 7'b1111111) used <= 7'd0;
                else                         used <= used_next;
                rot      <= 2'd0;
                px       <= 6'sd3;            // box columns 3 to 6, piece starts in the middle
                py       <= 6'sd0;
                grav_cnt <= 6'd0;
                grav_due <= 1'b0;
                state    <= S_SPAWNCHK;
            end

            else if (state == S_SPAWNCHK) begin
                if (collide) state <= S_GAMEOVER;
                else         state <= S_FALL;
            end

            else if (state == S_FALL) begin
                // gravity timer
                if (tick) begin
                    if (grav_cnt + 6'd1 >= period) begin
                        grav_cnt <= 6'd0;
                        grav_due <= 1'b1;
                    end else
                        grav_cnt <= grav_cnt + 6'd1;
                end

                // try the move. Only a blocked move down locks the piece.
                if (any_action) begin
                    if (collide) begin
                        if (do_down) state <= S_LOCK;
                    end else begin
                        px  <= trial_px;
                        py  <= trial_py;
                        rot <= trial_rot;
                        if (do_down) grav_due <= 1'b0;
                    end
                end
            end

            else if (state == S_LOCK) begin
                // lock_en is high this clock so board_memory stores the piece
                if (hidden) state <= S_GAMEOVER;
                else begin
                    row   <= 5'd21;
                    state <= S_SCAN;
                end
            end

            else if (state == S_SCAN) begin
                if (check_row_full) begin
                    // clear_en is high this clock. The row goes away and the rows
                    // above drop down, so look at the same row again next clock.
                    if (lines_ones == 4'd9) begin
                        lines_ones <= 4'd0;
                        if (lines_tens == 4'd9) lines_tens <= 4'd0;
                        else                    lines_tens <= lines_tens + 4'd1;
                    end else
                        lines_ones <= lines_ones + 4'd1;
                end
                else if (row == 5'd2) state <= S_NEWPIECE;   // visible rows are 2 to 21
                else                  row   <= row - 5'd1;
            end

            // flipping start down at any time goes back to idle
            if (start_s2 == 1'b0) state <= S_IDLE;
        end
    end

endmodule
