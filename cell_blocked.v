// cell_blocked.v
// Is one board cell unavailable? (wall, floor, or already occupied)
// Instantiate 4 times (one per piece cell) and OR the results for "collide".
// Above the top of the board (y < 0) counts as free.
module cell_blocked(
    input  wire signed [5:0] x,
    input  wire signed [5:0] y,
    input  wire [219:0]      board,
    output wire              blocked
);
    wire out_of_bounds = (x < 0) || (x > 9) || (y > 21);
    assign blocked = out_of_bounds || ((y >= 0) && board[y * 10 + x]);
endmodule
