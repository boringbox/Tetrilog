// Sounds from: https://sounds.spriters-resource.com/game_boy_gbc/tetris/asset/439280/

module sound_player #(
    parameter DEPTH = 2048, 
    parameter LAST = 16d'2047 
) (    
    input CLOCK_50,
    input Resetn,
    input play,
    input [15:0] start_addr,
    input [15:0] end_addr,

    input AUD_ADCDAT,
    inout  AUD_BCLK,
    inout  AUD_ADCLRCK,
    inout  AUD_DACLRCK,
    output AUD_XCK,
    output AUD_DACDAT,
    output FPGA_I2C_SCLK,
    inout  FPGA_I2C_SDAT
);

wire reset = ~Resetn;

wire audio_out_allowed;
wire [31:0] q_data;
reg [31:0] lc_audio_o, rc_audio_o, 
reg w_audio_o;

reg playback;
reg [15:0] addr_cnt;
reg [15:0] end_addr_r;
reg is_lower, delay, enable;

// Assign q_data
reg [31:0] sound_rom [0:DEPTH-1] /* synthesis ram_init_file = "sounds/effects.mif" ramstyle = "M10K"*/;
reg [31:0] q_data_r;

always @(posedge CLOCK_50)
	q_data_r <= sound_rom[addr_cnt];
assign q_data = q_data_r;

// Playback: runs on +ve clock edge
// Writes audio and turns playback on
always @(posedge CLOCK_50)
begin
    if(reset) 
    begin
        addr_cnt <= 16'b0;
        end_addr_r <= 16'b0;
        w_audio_o <= 1'b0;
        playback <= 1'b0;
    end
    else if(play)
    begin
        playback <= 1'b1;
        addr_cnt <= start_addr;
        end_addr_r <= end_addr;
        w_audio_o <= 1'b0;
    end
    else if(audio_out_allowed && playback)
    begin
        if(enable)
            addr_cnt <= addr_cnt + 16'd1;
        w_audio_o <= 1'b1;
        if(addr_cnt == end_addr_r && enable)
            playback <= 1'b0;
    end
    else if(!playback)
        w_audio_o <= 1'b0;
end

// Matches the rate
always @(posedge CLOCK_50) begin
	if (reset || play) begin
		enable   <= 1'b0;
		is_lower <= 1'b0;
		delay    <= 1'b0;
	end else if (audio_out_allowed && playback) begin
		if (delay && is_lower) begin
			enable <= 1'b1;
			delay  <= 1'b0;
		end else if (delay) begin
			enable <= 1'b0;
		end else if (is_lower) begin
			delay  <= ~delay;
			enable <= 1'b0;
		end else begin
			enable <= 1'b0;
		end
		is_lower <= ~is_lower;
	end
end

// Plays q_data
always @(*) begin
	if (playback) begin
		lc_audio_o  = is_lower ? {q_data[15:0], 16'b0} : {q_data[31:16], 16'b0};
		rc_audio_o = lc_audio_o;
	end else begin
		lc_audio_o = 32'b0;
		rc_audio_o = 32'b0;
	end
end

Audio_Controller Audio_Controller (
    .CLOCK_50                (CLOCK_50),
    .reset                   (reset),
    .clear_audio_in_memory   (),
    .read_audio_in           (1'b0),
    .clear_audio_out_memory  (),
    .left_channel_audio_out  (lc_audio_o),
    .right_channel_audio_out (rc_audio_o),
    .write_audio_out         (w_audio_o),
    .AUD_ADCDAT              (AUD_ADCDAT),
    .AUD_BCLK                (AUD_BCLK),
    .AUD_ADCLRCK             (AUD_ADCLRCK),
    .AUD_DACLRCK             (AUD_DACLRCK),
    .audio_in_available      (),
    .left_channel_audio_in   (),
    .right_channel_audio_in  (),
    .audio_out_allowed       (audio_out_allowed),
    .AUD_XCK                 (AUD_XCK),
    .AUD_DACDAT              (AUD_DACDAT)
);
avconf #(.USE_MIC_INPUT(1)) avc (
    .FPGA_I2C_SCLK (FPGA_I2C_SCLK),
    .FPGA_I2C_SDAT (FPGA_I2C_SDAT),
    .CLOCK_50      (CLOCK_50),
    .reset         (reset)
);

endmodule