
// Determines whether a piece is allowed to move.
// Board size: 10 columns x 20 rows.
// Index formula: (row * 10) + column.

module collision_detector(
    input [199:0] board_cells,

    // Active piece coordinates
    input [3:0] x0, x1, x2, x3,
    input [4:0] y0, y1, y2, y3,

    // Candidate coordinates for the next position
    input [3:0] sx0, sx1, sx2, sx3,
    input [4:0] sy0, sy1, sy2, sy3,

    output reg down_blocked,
    output reg spawn_blocked
);

// Combinational collision detection
always @(*) begin

    // Assume movement is allowed initially.
    //then check conditions that could change them to 1
    down_blocked = 1'b0; //is moving down blocked?
    spawn_blocked = 1'b0; //is the proposed position blocked?

    // 1. CHECK DOWNWARD COLLISION
    // Check the cell directly below each current square.
    // If a square is at row 19, it cannot move down.

    if (x0 >= 4'd10 || y0 >= 5'd19)
        down_blocked = 1'b1;
    else if (board_cells[((y0 + 1'b1) * 10) + x0] == 1'b1)
        down_blocked = 1'b1;

    if (x1 >= 4'd10 || y1 >= 5'd19)
        down_blocked = 1'b1;
    else if (board_cells[((y1 + 1'b1) * 10) + x1] == 1'b1)
        down_blocked = 1'b1;

    if (x2 >= 4'd10 || y2 >= 5'd19)
        down_blocked = 1'b1;
    else if (board_cells[((y2 + 1'b1) * 10) + x2] == 1'b1)
        down_blocked = 1'b1;

    if (x3 >= 4'd10 || y3 >= 5'd19)
        down_blocked = 1'b1;
    else if (board_cells[((y3 + 1'b1) * 10) + x3] == 1'b1)
        down_blocked = 1'b1;

    // 2. CHECK CANDIDATE MOVEMENT COLLISION
    // Check all four proposed squares.
    // Reject coordinates outside the board or
    // coordinates that overlap an occupied cell.

    if (sx0 >= 4'd10 || sy0 >= 5'd20)
        spawn_blocked = 1'b1;
    else if (board_cells[(sy0 * 10) + sx0] == 1'b1)
        spawn_blocked = 1'b1;

    if (sx1 >= 4'd10 || sy1 >= 5'd20)
        spawn_blocked = 1'b1;
    else if (board_cells[(sy1 * 10) + sx1] == 1'b1)
        spawn_blocked = 1'b1;

    if (sx2 >= 4'd10 || sy2 >= 5'd20)
        spawn_blocked = 1'b1;
    else if (board_cells[(sy2 * 10) + sx2] == 1'b1)
        spawn_blocked = 1'b1;

    if (sx3 >= 4'd10 || sy3 >= 5'd20)
        spawn_blocked = 1'b1;
    else if (board_cells[(sy3 * 10) + sx3] == 1'b1)
        spawn_blocked = 1'b1;

end

endmodule