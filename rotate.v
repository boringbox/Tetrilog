// Given the current rotation position of a block and the block's ID, shifts block
/*

BLOCK IDS (following block cycler)
-----------
3'd1: I (cyan)
3'd2: O (yellow)
3'd3: T (purple)
3'd4: J (blue)
3'd5: L (orange)
3'd6: S (green)
3'd7: Z (red)
*/

// Rewritten to match with MoveBlock

module rotate(piece, rot, dx0, dx1, dx2, dx3, dy0, dy1, dy2, dy3);

    input [2:0] piece;
    input [1:0] rot;
    output reg [3:0] dx0, dx1, dx2, dx3;
    output reg [4:0] dy0, dy1, dy2, dy3;

    // Note: anchor logic all contained within rotate, which is a subset of MoveBlock
    parameter [2:0] PIECE_I = 3'd1;
    parameter [2:0] PIECE_O = 3'd2;
    parameter [2:0] PIECE_T = 3'd3;
    parameter [2:0] PIECE_J = 3'd4;
    parameter [2:0] PIECE_L = 3'd5;
    parameter [2:0] PIECE_S = 3'd6;
    parameter [2:0] PIECE_Z = 3'd7;

    // I repeats after two turns, so rot[0] is enough. S and Z shift inside the
    // box on rotations 2 and 3, so they need the full rot value.
    always @(*) 
    begin
        case (piece)
        PIECE_I: case (rot[0])
            1'b0: begin dx0=0; dy0=0; dx1=1; dy1=0; dx2=2; dy2=0; dx3=3; dy3=0; end
            1'b1: begin dx0=1; dy0=0; dx1=1; dy1=1; dx2=1; dy2=2; dx3=1; dy3=3; end
        endcase
        PIECE_O:
            begin dx0=0; dy0=0; dx1=1; dy1=0; dx2=0; dy2=1; dx3=1; dy3=1; end
        PIECE_T: case (rot)
            2'd0: begin dx0=1; dy0=0; dx1=0; dy1=1; dx2=1; dy2=1; dx3=2; dy3=1; end
            2'd1: begin dx0=2; dy0=1; dx1=1; dy1=0; dx2=1; dy2=1; dx3=1; dy3=2; end
            2'd2: begin dx0=1; dy0=2; dx1=2; dy1=1; dx2=1; dy2=1; dx3=0; dy3=1; end
            2'd3: begin dx0=0; dy0=1; dx1=1; dy1=2; dx2=1; dy2=1; dx3=1; dy3=0; end
        endcase
        PIECE_J: case (rot)
            2'd0: begin dx0=0; dy0=0; dx1=0; dy1=1; dx2=1; dy2=1; dx3=2; dy3=1; end
            2'd1: begin dx0=2; dy0=0; dx1=1; dy1=0; dx2=1; dy2=1; dx3=1; dy3=2; end
            2'd2: begin dx0=2; dy0=2; dx1=2; dy1=1; dx2=1; dy2=1; dx3=0; dy3=1; end
            2'd3: begin dx0=0; dy0=2; dx1=1; dy1=2; dx2=1; dy2=1; dx3=1; dy3=0; end
        endcase
        PIECE_L: case (rot)
            2'd0: begin dx0=2; dy0=0; dx1=0; dy1=1; dx2=1; dy2=1; dx3=2; dy3=1; end
            2'd1: begin dx0=2; dy0=2; dx1=1; dy1=0; dx2=1; dy2=1; dx3=1; dy3=2; end
            2'd2: begin dx0=0; dy0=2; dx1=2; dy1=1; dx2=1; dy2=1; dx3=0; dy3=1; end
            2'd3: begin dx0=0; dy0=0; dx1=1; dy1=2; dx2=1; dy2=1; dx3=1; dy3=0; end
        endcase
        PIECE_S: case (rot)
            2'd0: begin dx0=1; dy0=0; dx1=2; dy1=0; dx2=0; dy2=1; dx3=1; dy3=1; end
            2'd1: begin dx0=2; dy0=1; dx1=2; dy1=2; dx2=1; dy2=0; dx3=1; dy3=1; end
            2'd2: begin dx0=1; dy0=1; dx1=2; dy1=1; dx2=0; dy2=2; dx3=1; dy3=2; end
            2'd3: begin dx0=0; dy0=0; dx1=0; dy1=1; dx2=1; dy2=1; dx3=1; dy3=2; end
        endcase
        PIECE_Z: case (rot)
            2'd0: begin dx0=0; dy0=0; dx1=1; dy1=0; dx2=1; dy2=1; dx3=2; dy3=1; end
            2'd1: begin dx0=2; dy0=0; dx1=2; dy1=1; dx2=1; dy2=1; dx3=1; dy3=2; end
            2'd2: begin dx0=0; dy0=1; dx1=1; dy1=1; dx2=1; dy2=2; dx3=2; dy3=2; end
            2'd3: begin dx0=1; dy0=0; dx1=0; dy1=1; dx2=1; dy2=1; dx3=0; dy3=2; end
        endcase
        default: begin dx0=0; dy0=0; dx1=0; dy1=0; dx2=0; dy2=0; dx3=0; dy3=0; end
        endcase
    end
endmodule
