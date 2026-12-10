# FPGA_Tetris

A playable Tetris written in Verilog for the Terasic DE1-SoC board, shown on a VGA monitor. There is no processor and no software: the game rules, the board memory, the button handling and the video drawing are all hardware.
 
**Team:** A.J. Willis and Gavin Jelen-Kelly (ECE 287, Miami University)

## What it does
 
- 10 x 20 visible board (22 rows, the top two are hidden spawn rows)
- All seven pieces, dealt with a 7-bag so every piece appears once before any repeats
- Move left and right, rotate clockwise or counter-clockwise, hold a button to fall fast
- Pieces stop at the walls, the floor and other blocks, then lock in place
- Full rows clear (one to four at a time) and the rows above drop down
- Lines cleared are shown on the two seven-segment displays
- Game over when the stack reaches the top. Flip the start switch down and up to play again
- 640 x 480 VGA picture at about 60 frames per second, with a background picture on the sides
 
Not included: hold piece, T-spin detection, wall kicks, levels that speed up, point scoring (the score counts lines).
 
## Controls
 
| Input | Action |
|---|---|
| SW[0] | Start (up = play, down = back to the title screen) |
| SW[1] | Reset (flip up, then back down) |
| SW[2] | Rotate direction (down = clockwise, up = counter-clockwise) |
| KEY[1] | Move right |
| KEY[2] | Move left |
| KEY[3] | Rotate |
| KEY[0] | Fast fall (hold) |
| HEX1, HEX0 | Lines cleared |
| LEDR[0] | On while playing |
| LEDR[9] | On when the game is over |

## How to run it
 
You need a DE1-SoC board, a VGA monitor and cable, and Quartus Prime Lite.
 
1. Create a Quartus project for the device **5CSEMA5F31C6**. 
2. Add all of the `.v` files in this folder, `vga_frame.qip` and `image.mif`.
3. Set **`vga_driver_to_frame_buf`** as the top level entity.
4. Import the DE1-SoC pin assignments.
5. Compile, then use Tools, Programmer to load the program onto the board.
6. Flip SW[0] up to start.
