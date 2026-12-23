# Tetrilog

Tetris with basic functionality written in Verilog for the DE1-SoC board. In the interest of not committing an academic offence, the code will not be shown publicly. If you are interested, please reach out to my email:
yujie.seah@mail.utoronto.ca or yseah20@gmail.com 

Additional Link: [https://canva.link/pdoivwzaml3ugnj](https://drive.google.com/file/d/1KnSVW9ei0EGI6kqo7PW6KzCRbhRFGGEp/view?usp=sharing)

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

We are considering the following implementations:

* Ability to hold a block
* A counter that tracks how often each block is given, so no block comes up too often
* More visuals on the VGA output, such as the score, the next block and the held block
* A preview of where the block will land
* A 2-player version
