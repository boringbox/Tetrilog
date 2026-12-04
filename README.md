# Tetrilog

Tetris with basic functionality written in Verilog for the DE1-SoC board

## Description

* Basic game of Tetris with move, rotate and place
* Blocks are distinct with their shapes and colours
* Player input read from a keyboard through the PS/2 Controller
* Output includes rendering through a VGA display (visuals), speaker for audio and HEX segments (score)

<img width="370" height="270" alt="Example of game running" src="https://github.com/boringbox/Tetrilog/blob/main/img/ECE241%20Final%20Project%20Tetris(1).png" />
Figure 1: Example of game running

<img width="370" height="270" alt="High Level Block Diagram" src="https://github.com/boringbox/Tetrilog/blob/main/img/ECE241%20Final%20Project%20Tetris.png" />
Figure 2: High Level of Block Diagram 

## Controls

Press KEY[0] for reset, KEY[1] to start game

| Key | Function |
| :---: | --- |
| `R` / `↑` | Rotate block |
| `A` / `←` | Move block left |
| `D` / `→` | Move block right |
| `S` / `↓` | Move block down |
| `Space` | Place block |


## What's next 

| We are considering the following implementations |
| :---: | --- |
| Ability to hold block |
| Adding a counter to track how often a block is given to prevent some blocks being given too many times |
| Adding more visuals to the VGA output such as Score, Next Block and Block being held|
| Showing where the block will be placed |
| 2 Player Version |
