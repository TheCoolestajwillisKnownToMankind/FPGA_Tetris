// piece_rom.v
// Gives the 4 cell offsets (dx, dy) of a piece inside its 4x4 box.
// dx = column 0..3, dy = row 0..3 (dy grows downward).
// board position of a cell = (px + dx, py + dy)
//
// ptype: 0=I 1=O 2=T 3=S 4=Z 5=J 6=L      rot: 0..3
// sel = ptype*4 + rot  (I=0-3, O=4-7, T=8-11, S=12-15, Z=16-19, J=20-23, L=24-27)
module piece_rom(
    input  wire [2:0] ptype,
    input  wire [1:0] rot,
    output wire [1:0] dx0, dx1, dx2, dx3,
    output wire [1:0] dy0, dy1, dy2, dy3
);
    wire [4:0] sel = {ptype, rot};

    // packed as {dx0,dy0, dx1,dy1, dx2,dy2, dx3,dy3}
    reg [15:0] cells;

    assign {dx0, dy0, dx1, dy1, dx2, dy2, dx3, dy3} = cells;

    always @(*) begin
        case (sel)
            // ---- I ----
            5'd0:  cells = {2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1, 2'd3,2'd1};
            5'd1:  cells = {2'd2,2'd0, 2'd2,2'd1, 2'd2,2'd2, 2'd2,2'd3};
            5'd2:  cells = {2'd0,2'd2, 2'd1,2'd2, 2'd2,2'd2, 2'd3,2'd2};
            5'd3:  cells = {2'd1,2'd0, 2'd1,2'd1, 2'd1,2'd2, 2'd1,2'd3};
            // ---- O (same in every rotation) ----
            5'd4, 5'd5, 5'd6, 5'd7:
                   cells = {2'd1,2'd1, 2'd2,2'd1, 2'd1,2'd2, 2'd2,2'd2};
            // ---- T ----
            5'd8:  cells = {2'd1,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1};
            5'd9:  cells = {2'd1,2'd0, 2'd1,2'd1, 2'd2,2'd1, 2'd1,2'd2};
            5'd10: cells = {2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1, 2'd1,2'd2};
            5'd11: cells = {2'd1,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd1,2'd2};
            // ---- S ----
            5'd12: cells = {2'd1,2'd0, 2'd2,2'd0, 2'd0,2'd1, 2'd1,2'd1};
            5'd13: cells = {2'd1,2'd0, 2'd1,2'd1, 2'd2,2'd1, 2'd2,2'd2};
            5'd14: cells = {2'd1,2'd1, 2'd2,2'd1, 2'd0,2'd2, 2'd1,2'd2};
            5'd15: cells = {2'd0,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd1,2'd2};
            // ---- Z ----
            5'd16: cells = {2'd0,2'd0, 2'd1,2'd0, 2'd1,2'd1, 2'd2,2'd1};
            5'd17: cells = {2'd2,2'd0, 2'd1,2'd1, 2'd2,2'd1, 2'd1,2'd2};
            5'd18: cells = {2'd0,2'd1, 2'd1,2'd1, 2'd1,2'd2, 2'd2,2'd2};
            5'd19: cells = {2'd1,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd0,2'd2};
            // ---- J ----
            5'd20: cells = {2'd0,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1};
            5'd21: cells = {2'd1,2'd0, 2'd2,2'd0, 2'd1,2'd1, 2'd1,2'd2};
            5'd22: cells = {2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1, 2'd2,2'd2};
            5'd23: cells = {2'd1,2'd0, 2'd1,2'd1, 2'd0,2'd2, 2'd1,2'd2};
            // ---- L ----
            5'd24: cells = {2'd2,2'd0, 2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1};
            5'd25: cells = {2'd1,2'd0, 2'd1,2'd1, 2'd1,2'd2, 2'd2,2'd2};
            5'd26: cells = {2'd0,2'd1, 2'd1,2'd1, 2'd2,2'd1, 2'd0,2'd2};
            5'd27: cells = {2'd0,2'd0, 2'd1,2'd0, 2'd1,2'd1, 2'd1,2'd2};
            default: cells = 16'd0;
        endcase
    end
endmodule
