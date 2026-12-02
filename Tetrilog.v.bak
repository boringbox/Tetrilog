/*
States of Game FSM
INITIALISE - wait for KEY1, start the game, ask for the first piece
PARSE      - pick ONE thing to do: spawn, hard-drop step, or a key command
UPDATE     - do it: move/rotate via MoveBlock, or lock + clear full rows, or spawn
RENDER     - wait for render to finish drawing (full board redraw after a line clear)
WAIT       - wait until there is something to do (a new piece, a gravity tick, a key, a hard drop)
GAME_OVER  - check_spawn and spawn_blocked while playing; stays here until KEY0

Controls:  KEY0 = reset, KEY1 = start
           Left/Right (A/D) = move, R = rotate, Down (S) = move down (locks if it can't),
           Space = hard drop
A gravity tick moves the piece down one row, or locks it when down is blocked.
A new piece takes that tick instead. The interval shortens as lines are cleared.
*/

module Tetrilog(CLOCK_50, KEY, PS2_CLK, PS2_DAT,
                VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK, 
				AUD_ADCDAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, AUD_XCK, AUD_DACDAT,
                FPGA_I2C_SCLK, FPGA_I2C_SDAT,
                HEX0, HEX1, HEX2, HEX3, HEX4, HEX5);

/*****************************************************************************
*                             Port Declarations                             *
*****************************************************************************/
input  CLOCK_50;
input  [3:0] KEY;
inout  PS2_CLK, PS2_DAT;
output [7:0] VGA_R, VGA_G, VGA_B;
output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;

input  AUD_ADCDAT;
inout  AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK;
output AUD_XCK, AUD_DACDAT;
output FPGA_I2C_SCLK;
inout  FPGA_I2C_SDAT;
output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;

/*****************************************************************************
*                           Parameter Declarations                          *
*****************************************************************************/
// Top Level States
parameter[5:0] INITIALISE = 6'b000001;
parameter[5:0] PARSE      = 6'b000010;
parameter[5:0] UPDATE     = 6'b000100;
parameter[5:0] RENDER     = 6'b001000;
parameter[5:0] WAIT       = 6'b010000;
parameter[5:0] GAMEOVER   = 6'b100000;

// Submodule Parameters
parameter [2:0] CMD_NONE  = 3'b000;
parameter [2:0] CMD_LEFT  = 3'b001;
parameter [2:0] CMD_RIGHT = 3'b010;
parameter [2:0] CMD_DOWN  = 3'b011;
parameter [2:0] CMD_PLACE = 3'b100;
parameter [2:0] CMD_ROTATE= 3'b101;

/*****************************************************************************
*                 Internal Wires and Registers Declarations                 *
*****************************************************************************/
// For the top level module
reg[5:0] Current; // Current State of Game
reg[5:0] Next; // Next State of Game
wire Resetn = KEY[0];
reg  Game_Over, Update_Done, Render_Done, Wait_Done;

wire Start = ~KEY[1]; // When KEY1 Pressed

// For Player Decoder
wire [2:0] kb_cmd;
wire       kb_valid;

// MoveBlock
wire [3:0] cur_x0, cur_x1, cur_x2, cur_x3;
wire [4:0] cur_y0, cur_y1, cur_y2, cur_y3;
wire [3:0] old_x0, old_x1, old_x2, old_x3;
wire [4:0] old_y0, old_y1, old_y2, old_y3;
wire [3:0] new_x0, new_x1, new_x2, new_x3;
wire [4:0] new_y0, new_y1, new_y2, new_y3;
wire [2:0] mb_shape;
wire mb_block_moved, mb_busy, mb_done;
reg  [2:0] mb_cmd;
reg mb_cmd_valid, mb_spawn;

// render
wire render_idle;
reg  board_we, redraw_board;

// Collision
wire down_blocked;   // current piece cannot fall
wire move_blocked;   // MoveBlock's candidate (new_*) cells are off the board or occupied

// Board: one bit per cell, index = row*10 + column, row 0 = top
reg  [199:0] board;
// Piece id of each locked cell, 3 bits at index*3. 0 = empty.
// 1 I, 2 O, 3 T, 4 J, 5 L, 6 S, 7 Z. Shifted with the board on a line clear.
reg  [599:0] colours;

// Randomiser
wire [2:0] rand_piece;
reg        next_block;

reg board_lock, board_clear, consume_kb, start_hard_drop, spawned;
reg [1:0] parse_act;
reg [2:0] parse_cmd;

// Registers that carry information between states
reg [1:0] action;            // what PARSE picked
reg [2:0] act_cmd;
reg [2:0] upd_step;          // step inside UPDATE
reg       rd_step;           // step inside RENDER (0 = start redraw, 1 = wait)
reg       kb_pending;
reg [2:0] kb_pend_cmd;
reg       need_spawn, need_redraw, hard_drop;

reg  [3:0] sync_x;
reg  [4:0] sync_y;
wire sync_last = (sync_x == 4'd9) && (sync_y == 5'd19);

// MoveBlock can take a command and render is not drawing
wire ready = !mb_busy && render_idle;

// Line clear logic
wire        combo_detected;
wire [19:0] full_rows;
wire [4:0]  lines_cleared;
wire        line_clear_event;

// Score and the drop timer. level shortens the gravity interval.
wire [31:0] score;
wire [9:0]  total_lines;
wire [3:0]  level;
wire        gravity_counter;
wire        game_active = (Current != INITIALISE) && (Current != GAMEOVER);

// New piece wins over a gravity tick, same priority as falling_controller.
wire new_piece;

// Spawn check, same test as collision_detector's spawn_blocked, on the cells just spawned.
reg spawn_blocked;
always @(*)
begin
	spawn_blocked = 1'b0;
	if (cur_x0 >= 4'd10 || cur_y0 >= 5'd20)
		spawn_blocked = 1'b1;
	else if (board[cur_y0*10 + cur_x0])
		spawn_blocked = 1'b1;
	if (cur_x1 >= 4'd10 || cur_y1 >= 5'd20)
		spawn_blocked = 1'b1;
	else if (board[cur_y1*10 + cur_x1])
		spawn_blocked = 1'b1;
	if (cur_x2 >= 4'd10 || cur_y2 >= 5'd20)
		spawn_blocked = 1'b1;
	else if (board[cur_y2*10 + cur_x2])
		spawn_blocked = 1'b1;
	if (cur_x3 >= 4'd10 || cur_y3 >= 5'd20)
		spawn_blocked = 1'b1;
	else if (board[cur_y3*10 + cur_x3])
		spawn_blocked = 1'b1;
end
wire check_spawn;

/*****************************************************************************
*                            Combinational Logic                            *
*****************************************************************************/
// PARSE: choose one action (priority: spawn, hard drop, keyboard)

// Action chosen in PARSE, carried out in UPDATE
parameter [1:0] ACT_NONE  = 2'd0;
parameter [1:0] ACT_MOVE  = 2'd1;   // left / right / rotate
parameter [1:0] ACT_DROP  = 2'd2;   // move down one row, lock if it can't (down key and hard drop)
parameter [1:0] ACT_SPAWN = 2'd3;

always @(*)
begin: parse_logic
	parse_act = ACT_NONE;  parse_cmd = CMD_NONE;
	consume_kb = 1'b0;     start_hard_drop = 1'b0;
	if (Current == PARSE)
	begin
		if (need_spawn)
			parse_act = ACT_SPAWN;
		else if (hard_drop)
			parse_act = ACT_DROP;
		else if (kb_pending)
		begin
			consume_kb = 1'b1;
			case (kb_pend_cmd)
				CMD_LEFT, CMD_RIGHT, CMD_ROTATE:
				begin
					parse_act = ACT_MOVE;
					parse_cmd = kb_pend_cmd;
				end
				CMD_DOWN:
					parse_act = ACT_DROP;
				CMD_PLACE:
				begin
					parse_act = ACT_DROP;
					start_hard_drop = 1'b1;
				end
				default: ;
			endcase
		end
	end
end


// Steps inside UPDATE
parameter [2:0] U_START = 3'd0;
parameter [2:0] U_LOCK  = 3'd1;
parameter [2:0] U_CLEAR = 3'd2;
parameter [2:0] U_SHIFT = 3'd3;     // remove one full row per clock until none are left
parameter [2:0] U_SYNC  = 3'd4;
parameter [2:0] U_DONE  = 3'd5;

// line clear is on for the one cycle after a lock, before any row is removed
assign line_clear_event = (Current == UPDATE) && (upd_step == U_CLEAR) && combo_detected;
assign new_piece = need_spawn || ((Current == UPDATE) && (action == ACT_SPAWN));
assign check_spawn = (Current == UPDATE) && (action == ACT_SPAWN) && (upd_step == U_DONE);

// Sound selection
parameter [15:0] LOCK_BASE  = 16'd0;
parameter [15:0] LOCK_LAST  = 16'd3566;
parameter [15:0] CLEAR_BASE = 16'd3567;
parameter [15:0] CLEAR_LAST = 16'd16112;
parameter [15:0] OVER_BASE  = 16'd16113;
parameter [15:0] OVER_LAST  = 16'd22195;

reg play_sound;
reg [15:0] sound_start, sound_end;

always @(*) 
begin
	play_sound  = 1'b0;
	sound_start = 16'd0;
	sound_end   = 16'd0;
	if (line_clear_event) 
	begin
		play_sound  = 1'b1;
		sound_start = CLEAR_BASE;
		sound_end   = CLEAR_LAST;
	end else if ((Current == UPDATE) && (upd_step == U_CLEAR)) 
	begin
		play_sound  = 1'b1;
		sound_start = LOCK_BASE;
		sound_end   = LOCK_LAST;
	end else if (Game_Over) 
	begin
		play_sound  = 1'b1;
		sound_start = OVER_BASE;
		sound_end   = OVER_LAST;
	end
end

// UPDATE / RENDER / WAIT outputs and done signals

always @(*)
begin: update_logic
	mb_cmd_valid = 1'b0;  mb_cmd = CMD_NONE;
	mb_spawn = 1'b0;      spawned = 1'b0;     next_block = 1'b0;
	board_lock = 1'b0;    board_clear = 1'b0;
	board_we = 1'b0;      redraw_board = 1'b0;
	Update_Done = 1'b0;   Game_Over = 1'b0;   
	Render_Done = 1'b0;   Wait_Done = 1'b0;

	case (Current)
	INITIALISE:
		if (Start)
			next_block = 1'b1;     // Call next block from randomiser

	UPDATE:
		case (upd_step)
		U_START:
			case (action)
			ACT_MOVE:
			begin
				mb_cmd_valid = 1'b1;          // MoveBlock checks move_blocked itself
				mb_cmd = act_cmd;
			end
			ACT_DROP:
				if (!down_blocked)
				begin
					mb_cmd_valid = 1'b1;
					mb_cmd = CMD_DOWN;
				end
			ACT_SPAWN:
				if (ready)                    // render may still be clearing the screen
				begin
					mb_spawn = 1'b1;
					spawned = 1'b1;
					next_block = 1'b1;        // MoveBlock takes rand_piece now; advance it
				end
			default:
				Update_Done = 1'b1;           // nothing to do
			endcase
		U_LOCK:
			board_lock = 1'b1;
		U_CLEAR:
			;                                    // only records need_redraw (see Flags)
		U_SHIFT:
			board_clear = combo_detected;        // remove the lowest full row
		U_SYNC:
		begin
			board_we = 1'b1;
			if (sync_last)
				Update_Done = 1'b1;
		end
		U_DONE:
		begin
			Update_Done = 1'b1;
			if (check_spawn && spawn_blocked)
				Game_Over = 1'b1;
		end
		default:
			Update_Done = 1'b1;
		endcase

	RENDER:
		if (need_redraw)
		begin
			if (rd_step == 1'b0)
				redraw_board = render_idle;   // render starts S_CLEAR on this edge
			else
				Render_Done = render_idle;
		end
		else
			Render_Done = ready;

	WAIT:
		Wait_Done = need_spawn || hard_drop || kb_pending;

	default: ;
	endcase
end

always@(*)
begin: state_table
	Next = Current;
	case(Current)
	INITIALISE: if(Start)
		begin
		Next = PARSE;
		end
	PARSE:
		begin
		Next = UPDATE;
		end
	UPDATE:
		begin
			if(Game_Over)
				Next = GAMEOVER;
			else if(Update_Done)
				Next = RENDER;
		end
	RENDER:
		begin
			if(Render_Done)
				Next = WAIT;
		end
	WAIT:
		begin
			// A gravity tick falls now. A new piece skips it. Otherwise a key or a hard drop.
			if (game_active && gravity_counter && !new_piece)
				Next = UPDATE;
			else if (Wait_Done)
				Next = PARSE;
		end
	GAMEOVER:
		Next = GAMEOVER;
	default: Next = INITIALISE;
	endcase
end

// Board-sized bit pattern with only the falling piece's 4 squares set (OR'd into the board when it locks)
reg [199:0] piece_mask;
reg [599:0] colour_locked;
always @(*)
begin
	piece_mask = 200'd0;
	piece_mask[cur_y0*10 + cur_x0] = 1'b1;
	piece_mask[cur_y1*10 + cur_x1] = 1'b1;
	piece_mask[cur_y2*10 + cur_x2] = 1'b1;
	piece_mask[cur_y3*10 + cur_x3] = 1'b1;

	colour_locked = colours;
	colour_locked[(cur_y0*10 + cur_x0)*3 +: 3] = mb_shape;
	colour_locked[(cur_y1*10 + cur_x1)*3 +: 3] = mb_shape;
	colour_locked[(cur_y2*10 + cur_x2)*3 +: 3] = mb_shape;
	colour_locked[(cur_y3*10 + cur_x3)*3 +: 3] = mb_shape;
end

/*****************************************************************************
*                         Finite State Machine(s)                           *
*****************************************************************************/
 // state register
  always @(posedge CLOCK_50)
  begin: state_FFs
    if (!Resetn)
		Current <= INITIALISE;
    else
		Current <= Next;
  end

always @(posedge CLOCK_50)
begin
	if (!Resetn)
	begin
		action  <= ACT_NONE;
		act_cmd <= CMD_NONE;
	end
	else if (Current == WAIT && game_active && gravity_counter && !new_piece)
	begin
		action  <= ACT_DROP;
		act_cmd <= CMD_DOWN;
	end
	else if (Current == PARSE)
	begin
		action  <= parse_act;
		act_cmd <= parse_cmd;
	end
end

always @(posedge CLOCK_50)
begin
	if (!Resetn || Current != UPDATE)
		upd_step <= U_START;
	else
		case (upd_step)
		U_START:
			case (action)
			ACT_MOVE:  upd_step <= U_DONE;
			ACT_DROP:  upd_step <= down_blocked ? U_LOCK : U_DONE;
			ACT_SPAWN: if (ready) upd_step <= U_DONE;
			default:   ;
			endcase
		U_LOCK:      upd_step <= U_CLEAR;
		U_CLEAR:     upd_step <= U_SHIFT;
		U_SHIFT:     if (!combo_detected) upd_step <= U_SYNC;
		default:     ;
		endcase
end

always @(posedge CLOCK_50)
begin
	if (!Resetn || upd_step != U_SYNC)
	begin
		sync_x <= 4'd0;
		sync_y <= 5'd0;
	end
	else if (sync_x == 4'd9)
	begin
		sync_x <= 4'd0;
		sync_y <= sync_y + 5'd1;
	end
	else
		sync_x <= sync_x + 4'd1;
end

// Board with the lowest full row removed. Row 0 is the top, so rows above it move down.
// colour_compacted shifts the same rows so a locked piece keeps its tile.
reg [199:0] compacted;
reg [599:0] colour_compacted;
integer clr_row;
reg clr_found;
reg [4:0] clr_low;

always @(*)
begin
	compacted = board;
	colour_compacted = colours;
	clr_found = 1'b0;
	clr_low = 5'd0;
	for (clr_row = 0; clr_row < 20; clr_row = clr_row + 1)
		if (!clr_found && full_rows[clr_row])
		begin
			clr_found = 1'b1;
			clr_low = clr_row[4:0];
		end
	if (clr_found)
		for (clr_row = 0; clr_row < 20; clr_row = clr_row + 1)
		begin
			if (clr_row > clr_low)
			begin
				compacted[clr_row*10 +: 10] = board[clr_row*10 +: 10];
				colour_compacted[clr_row*30 +: 30] = colours[clr_row*30 +: 30];
			end
			else if (clr_row == 0)
			begin
				compacted[9:0] = 10'b0;
				colour_compacted[29:0] = 30'b0;
			end
			else
			begin
				compacted[clr_row*10 +: 10] = board[(clr_row-1)*10 +: 10];
				colour_compacted[clr_row*30 +: 30] = colours[(clr_row-1)*30 +: 30];
			end
		end
end

always @(posedge CLOCK_50)
begin
	if (!Resetn || Current != RENDER)
		rd_step <= 1'b0;
	else if (redraw_board)
		rd_step <= 1'b1;
end

// Board register
always @(posedge CLOCK_50)
begin
	if (!Resetn)
	begin
		board <= 200'd0;
		colours <= 600'd0;
	end
	else if (board_lock)
	begin
		board <= board | piece_mask;
		colours <= colour_locked;
	end
	else if (board_clear)
	begin
		board <= compacted;
		colours <= colour_compacted;
	end
end

// Flags
always @(posedge CLOCK_50)
begin
	if (!Resetn)
	begin
		need_spawn  <= 1'b0;
		need_redraw <= 1'b0;
		hard_drop   <= 1'b0;
	end
	else
	begin
		if (Current == INITIALISE && Start)          need_spawn <= 1'b1;
		else if (upd_step == U_SYNC && sync_last)    need_spawn <= 1'b1;   // locked: next piece
		else if (spawned)                            need_spawn <= 1'b0;

		if (upd_step == U_CLEAR)                     need_redraw <= combo_detected;
		else if (Current == RENDER && Render_Done)   need_redraw <= 1'b0;

		if (start_hard_drop)                         hard_drop <= 1'b1;
		else if (board_lock)                         hard_drop <= 1'b0;
	end
end

// Latch the latest key press until PARSE takes it
always @(posedge CLOCK_50)
begin
	if (!Resetn)
	begin
		kb_pending  <= 1'b0;
		kb_pend_cmd <= CMD_NONE;
	end
	else if (kb_valid)
	begin
		kb_pending  <= 1'b1;
		kb_pend_cmd <= kb_cmd;
	end
	else if (consume_kb || board_lock)   // drop keys queued for a piece that just locked
		kb_pending <= 1'b0;
end

/*****************************************************************************
*                              Internal Modules                             *
*****************************************************************************/
LogicPlayerDecode KB (
	.CLOCK_50(CLOCK_50), .KEY(KEY),
	.PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT),
	.cmd_out(kb_cmd), .cmd_valid(kb_valid));

MoveBlock MB (
	.Clock(CLOCK_50), .Resetn(Resetn),
	.cmd_in(mb_cmd), .cmd_valid(mb_cmd_valid),
	.piece(rand_piece), .spawn(mb_spawn), .done(mb_done),
	.curr_x0(cur_x0), .curr_x1(cur_x1), .curr_x2(cur_x2), .curr_x3(cur_x3),
	.curr_y0(cur_y0), .curr_y1(cur_y1), .curr_y2(cur_y2), .curr_y3(cur_y3),
	.old_x0(old_x0), .old_x1(old_x1), .old_x2(old_x2), .old_x3(old_x3),
	.old_y0(old_y0), .old_y1(old_y1), .old_y2(old_y2), .old_y3(old_y3),
	.new_x0(new_x0), .new_x1(new_x1), .new_x2(new_x2), .new_x3(new_x3),
	.new_y0(new_y0), .new_y1(new_y1), .new_y2(new_y2), .new_y3(new_y3),
	.curr_shape(mb_shape), .block_moved(mb_block_moved),
	.render_idle(render_idle), .blocked(move_blocked), .busy(mb_busy));

// x/y = current piece -> down_blocked
// sx/sy = MoveBlock's candidate cells -> spawn_blocked output means "these cells are off the board or taken"
collision_detector COL_MOVE (
	.board_cells(board),
	.x0(cur_x0), .x1(cur_x1), .x2(cur_x2), .x3(cur_x3),
	.y0(cur_y0), .y1(cur_y1), .y2(cur_y2), .y3(cur_y3),
	.sx0(new_x0), .sx1(new_x1), .sx2(new_x2), .sx3(new_x3),
	.sy0(new_y0), .sy1(new_y1), .sy2(new_y2), .sy3(new_y3),
	.down_blocked(down_blocked), .spawn_blocked(move_blocked));

Randomiser RNG (
	.Clock(CLOCK_50), .Resetn(Resetn),
	.NextBlock(next_block), .Piece(rand_piece));

combo_detector COMBO (
	.check_enable(1'b1),
	.board_cells(board),
	.full_rows(full_rows),
	.lines_cleared(lines_cleared),
	.combo_detected(combo_detected));

scoring_controller SCORE (
	.Clock(CLOCK_50), .Resetn(Resetn),
	.line_clear_event(line_clear_event),
	.lines_cleared(lines_cleared),
	.score(score), .total_lines(total_lines), .level(level));

gravity_controller GRAV (
	.CLOCK_50(CLOCK_50), .Resetn(Resetn),
	.game_active(game_active), .level(level),
	.gravity_counter(gravity_counter));

render RENDER_1 (
	.CLOCK_50(CLOCK_50), .resetn(Resetn),
	.block_moved(mb_block_moved), .block_locked(1'b0), .redraw_board(redraw_board),
	.old_x0(old_x0), .old_x1(old_x1), .old_x2(old_x2), .old_x3(old_x3),
	.old_y0(old_y0), .old_y1(old_y1), .old_y2(old_y2), .old_y3(old_y3),
	.curr_x0(cur_x0), .curr_x1(cur_x1), .curr_x2(cur_x2), .curr_x3(cur_x3),
	.curr_y0(cur_y0), .curr_y1(cur_y1), .curr_y2(cur_y2), .curr_y3(cur_y3),
	.curr_shape(mb_shape),
	.board_we(board_we), .board_wdata(colours[(sync_y*10 + sync_x)*3 +: 3]),
	.board_wx(sync_x), .board_wy(sync_y),
	.render_idle(render_idle),
	.VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
	.VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
	.VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK));

sound_player #(.DEPTH(22196)) SOUND (
	.CLOCK_50(CLOCK_50), .Resetn(Resetn),
	.play(play_sound), .start_addr(sound_start), .end_addr(sound_end),
	.AUD_ADCDAT(AUD_ADCDAT),
	.AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK),
	.AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT),
	.FPGA_I2C_SCLK(FPGA_I2C_SCLK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT));

score_display SD (score, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5);

endmodule