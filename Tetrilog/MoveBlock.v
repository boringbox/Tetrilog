
/* 
States: 
IDLE - Do nothing 
RECEIVE - Check whether move is legal, if yes update px and py 
PLOT - Send signal to render module to do the move
old x and y - to erase on render module
curr x and y - to draw on render module 
new x and y - to check whether this move is valid to check with collision module 

*/

module MoveBlock(Clock, Resetn, cmd_in, cmd_valid, piece, spawn, done,
    curr_x0, curr_x1, curr_x2, curr_x3, curr_y0, curr_y1, curr_y2, curr_y3,
    old_x0,  old_x1,  old_x2,  old_x3,  old_y0,  old_y1,  old_y2,  old_y3,
    new_x0, new_x1, new_x2, new_x3, new_y0, new_y1, new_y2, new_y3,
    curr_shape, block_moved, render_idle, blocked, busy);

    // cmd_in from PlayerDecoder, tells us whether its move down, left or right
    // cmd_valid one clock cycle of the command being passed in
    input Clock, Resetn, cmd_valid;
    input [2:0] cmd_in; 
    input [2:0] piece; 
    input spawn, render_idle, blocked;

    output done;
    output block_moved, busy;
    output [2:0] curr_shape;   // piece type of the falling block (1-7)
    output [3:0] curr_x0, curr_x1, curr_x2, curr_x3, old_x0, old_x1, old_x2, old_x3,
                 new_x0, new_x1, new_x2, new_x3;
    output [4:0] curr_y0, curr_y1, curr_y2, curr_y3, old_y0, old_y1, old_y2, old_y3,
                 new_y0, new_y1, new_y2, new_y3;

    // States
    parameter [2:0] IDLE = 3'b001;
    parameter [2:0] RECEIVE = 3'b010;
    parameter [2:0] PLOT = 3'b100;

    // Commands from decoder
    parameter [2:0] CMD_NONE  = 3'b000;
    parameter [2:0] CMD_LEFT  = 3'b001;
    parameter [2:0] CMD_RIGHT = 3'b010;
    parameter [2:0] CMD_DOWN  = 3'b011;
    parameter [2:0] CMD_ROTATE= 3'b101;

    // Pieces (Valid for both block cycler and LFSR)
    parameter [2:0] PIECE_I = 3'd1; 
    parameter [2:0] PIECE_O = 3'd2;
    parameter [2:0] PIECE_T = 3'd3;
    parameter [2:0] PIECE_J = 3'd4;
    parameter [2:0] PIECE_L = 3'd5;
    parameter [2:0] PIECE_S = 3'd6;
    parameter [2:0] PIECE_Z = 3'd7;

    // I think using a reference coordinate would make life easier, 
    // Spawn anchor: (10 - 4) / 2 = 3 centres the 4x4 box; row 0 = top
    parameter [3:0] SPAWN_X = 4'd3;
    parameter [4:0] SPAWN_Y = 5'd0;
    
    reg [2:0] y_Q; // Current State
    reg [2:0] Y_D; // Next State
    reg [2:0] cmd;              // saved command
    reg [2:0] shape;            // saved piece type
    reg [3:0] px, ox, cx;       // anchor column: current, old, candidate
    reg [4:0] py, oy, cy;       // anchor row:    current, old, candidate
    reg [1:0] rot, orot, crot;  // rotation (0-3, clockwise): current, old, candidate
    reg sent;      // render has accepted block_moved

    wire is_move;
    assign is_move = (cmd == CMD_LEFT) || (cmd == CMD_RIGHT) || (cmd == CMD_DOWN)
                  || (cmd == CMD_ROTATE); // something is moving


    // Assign cx, cy and crot (the candidate position the collision detector checks)
    always @(*)
    begin
        cx = px;
        cy = py;
        crot = rot;
        case(cmd)
        CMD_LEFT:   cx = px - 4'd1;      // at column 0 this wraps to 15, which collision sees as off the board
        CMD_RIGHT:  cx = px + 4'd1;
        CMD_DOWN:   cy = py + 5'd1;
        CMD_ROTATE: crot = rot + 2'd1;
        default:    ;
        endcase
    end

    // Set the locations of the other "squares" within the block (with distance from anchor as a reference)
    // Base (rotation 0) offsets, plus the size of the box the piece rotates in (minus 1)
    reg [3:0] bx0, bx1, bx2, bx3;
    reg [4:0] by0, by1, by2, by3;
    reg [2:0] box;

    always @(*)
    begin
        box = 3'd2;   // 3x3 box for T, J, L, S, Z
        case (shape)
            PIECE_I: begin bx0=0; by0=1; bx1=1; by1=1; bx2=2; by2=1; bx3=3; by3=1; box=3'd3; end
            PIECE_O: begin bx0=0; by0=0; bx1=1; by1=0; bx2=0; by2=1; bx3=1; by3=1; box=3'd1; end
            PIECE_T: begin bx0=1; by0=0; bx1=0; by1=1; bx2=1; by2=1; bx3=2; by3=1; end
            PIECE_J: begin bx0=0; by0=0; bx1=0; by1=1; bx2=1; by2=1; bx3=2; by3=1; end
            PIECE_L: begin bx0=2; by0=0; bx1=0; by1=1; bx2=1; by2=1; bx3=2; by3=1; end
            PIECE_S: begin bx0=1; by0=0; bx1=2; by1=0; bx2=0; by2=1; bx3=1; by3=1; end
            PIECE_Z: begin bx0=0; by0=0; bx1=1; by1=0; bx2=1; by2=1; bx3=2; by3=1; end
            default: begin bx0=0; by0=0; bx1=0; by1=0; bx2=0; by2=0; bx3=0; by3=0; end
        endcase
    end

    // Rotate one offset clockwise r times inside a (n+1)x(n+1) box: (x, y) -> (n - y, x)
    // Returns {dx[3:0], dy[4:0]}
    function [8:0] rot_cell;
        input [3:0] x;
        input [4:0] y;
        input [1:0] r;
        input [2:0] n;
        begin
            case (r)
                2'd0: rot_cell = {x,               y};
                2'd1: rot_cell = {n - y[3:0],      {1'b0, x}};
                2'd2: rot_cell = {n - x,           {2'b0, n} - y};
                2'd3: rot_cell = {y[3:0],          {2'b0, n} - {1'b0, x}};
            endcase
        end
    endfunction

    // Offsets for the current, old and candidate rotations
    wire [3:0] dx0, dx1, dx2, dx3, odx0, odx1, odx2, odx3, ndx0, ndx1, ndx2, ndx3;
    wire [4:0] dy0, dy1, dy2, dy3, ody0, ody1, ody2, ody3, ndy0, ndy1, ndy2, ndy3;
    assign {dx0, dy0} = rot_cell(bx0, by0, rot, box);
    assign {dx1, dy1} = rot_cell(bx1, by1, rot, box);
    assign {dx2, dy2} = rot_cell(bx2, by2, rot, box);
    assign {dx3, dy3} = rot_cell(bx3, by3, rot, box);
    assign {odx0, ody0} = rot_cell(bx0, by0, orot, box);
    assign {odx1, ody1} = rot_cell(bx1, by1, orot, box);
    assign {odx2, ody2} = rot_cell(bx2, by2, orot, box);
    assign {odx3, ody3} = rot_cell(bx3, by3, orot, box);
    assign {ndx0, ndy0} = rot_cell(bx0, by0, crot, box);
    assign {ndx1, ndy1} = rot_cell(bx1, by1, crot, box);
    assign {ndx2, ndy2} = rot_cell(bx2, by2, crot, box);
    assign {ndx3, ndy3} = rot_cell(bx3, by3, crot, box);

    // Update curr, old and new (candidate) cells based on the offsets
    assign curr_x0 = px + dx0; assign curr_y0 = py + dy0;
    assign curr_x1 = px + dx1; assign curr_y1 = py + dy1;
    assign curr_x2 = px + dx2; assign curr_y2 = py + dy2;
    assign curr_x3 = px + dx3; assign curr_y3 = py + dy3;
    assign old_x0 = ox + odx0; assign old_y0 = oy + ody0;
    assign old_x1 = ox + odx1; assign old_y1 = oy + ody1;
    assign old_x2 = ox + odx2; assign old_y2 = oy + ody2;
    assign old_x3 = ox + odx3; assign old_y3 = oy + ody3;
    assign new_x0 = cx + ndx0; assign new_y0 = cy + ndy0;
    assign new_x1 = cx + ndx1; assign new_y1 = cy + ndy1;
    assign new_x2 = cx + ndx2; assign new_y2 = cy + ndy2;
    assign new_x3 = cx + ndx3; assign new_y3 = cy + ndy3;

    assign curr_shape = shape;

    // FSM Combinational
    // cases: 
    always @(*)
    begin: state_table
        case(y_Q)
            IDLE: 
            begin 
                if (spawn) // If generate new block
                    Y_D = PLOT;
                else if (cmd_valid)
                    Y_D = RECEIVE;
                else 
                    Y_D = IDLE; 
            end 

            RECEIVE:
            begin 
                if (is_move && !blocked)
                Y_D = PLOT;
                else
                Y_D = IDLE;
            end

            PLOT:
            begin
            if (sent && render_idle)
                Y_D = IDLE;
            else
                Y_D = PLOT;
            end

            default: Y_D = IDLE; 
        endcase
    end

    // FSM Sequential 
    always@(posedge Clock)
    begin: state_FFs
        if(!Resetn)
            y_Q <= IDLE;
        else 
            y_Q <= Y_D;
    end

    always @(posedge Clock)
    begin
        if (!Resetn)
        begin
            cmd <= 3'd0;  shape <= 3'd0;
            px <= SPAWN_X;  py <= SPAWN_Y;
            ox <= SPAWN_X;  oy <= SPAWN_Y;
            rot <= 2'd0;    orot <= 2'd0;
        end
        else if (y_Q == IDLE && spawn)
        begin
            shape <= piece;                          // new piece at the top
            px <= SPAWN_X;  py <= SPAWN_Y;
            ox <= SPAWN_X;  oy <= SPAWN_Y;           // old = curr: nothing to erase
            rot <= 2'd0;    orot <= 2'd0;
        end
        else if (y_Q == IDLE && cmd_valid)
            cmd <= cmd_in;                           // save the command
        else if (y_Q == RECEIVE && is_move && !blocked)
        begin
            ox <= px;  oy <= py;  orot <= rot;       // remember where we were
            px <= cx;  py <= cy;  rot  <= crot;      // move
        end
    end

    always @(posedge Clock)
        if (!Resetn || y_Q != PLOT) sent <= 1'b0;
        else if (render_idle)       sent <= 1'b1;
 
        assign block_moved = (y_Q == PLOT) && !sent;
        assign busy        = (y_Q != IDLE);
        assign done        = (y_Q == PLOT) && sent && render_idle;   // 1-clock pulse when the move is drawn

endmodule