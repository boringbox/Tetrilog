# Tetrilog

Tetris with basic functionality written in Verilog for the DE1-SoC board

## Description

* Basic game of Tetris with move, rotate and place
* Blocks are distinct with their shapes and colours
* Player input read from a keyboard through the PS/2 Controller
* Output includes rendering through a VGA display (visuals), speaker for audio and HEX segments (score)

## Controls

Press KEY[0] for reset, KEY[1] to start game

| Key | Function |
| :---: | --- |
| `R` / `↑` | Rotate block |
| `A` / `←` | Move block left |
| `D` / `→` | Move block right |
| `S` / `↓` | Move block down |
| `Space` | Place block |
