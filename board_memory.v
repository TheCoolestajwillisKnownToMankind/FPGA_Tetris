// board_memory.v
// Stores the locked blocks: 10 columns x 22 rows = 220 cells, one bit each.
// Row 0 is the top row and is in the lowest bits, so cell (x, y) is bit y*10 + x.
// Rows 0 and 1 are hidden, rows 2 to 21 are visible.
//
// clear_all is new: it wipes the whole board (used on the title screen).
module board_memory(
    input  wire         clk,
    input  wire         rst_n,

    input  wire         clear_all,               // wipe every cell, highest priority

    input  wire         lock_en,                 // store the 4 cells of the piece
    input  wire [3:0]   lx0, lx1, lx2, lx3,      // x of each cell (0 to 9)
    input  wire [4:0]   ly0, ly1, ly2, ly3,      // y of each cell (0 to 21)

    input  wire         clear_en,                // remove row clear_row, rows above drop down
    input  wire [4:0]   clear_row,

    input  wire [4:0]   check_row,               // the game checks one row at a time
    output wire         check_row_full,

    output reg  [219:0] board
);

    // shift the wanted row down to bits [9:0] and see if all 10 are 1
    assign check_row_full = (((board >> (check_row * 10)) & 220'h3FF) == 220'h3FF);

    // masks for the line clear: rows above the cleared row and rows below it
    wire [219:0] above_mask = (220'd1 << (clear_row * 10)) - 1;
    wire [219:0] below_mask = ~((220'd1 << ((clear_row + 1) * 10)) - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            board <= 220'b0;
        else if (clear_all)
            board <= 220'b0;
        else if (clear_en)
            // rows below stay, rows above move down one row (shift by 10 bits),
            // the cleared row gets overwritten and the top row ends up empty
            board <= (board & below_mask) | ((board & above_mask) << 10);
        else if (lock_en) begin
            board[ly0 * 10 + lx0] <= 1'b1;
            board[ly1 * 10 + lx1] <= 1'b1;
            board[ly2 * 10 + lx2] <= 1'b1;
            board[ly3 * 10 + lx3] <= 1'b1;
        end
    end

endmodule
