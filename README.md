# FPGA_Tetris

TETRIS -- QUARTUS PROJECT FILES (GAME VERSION)

Top level entity: vga_driver_to_frame_buf   (device: DE1-SoC, Cyclone V 5CSEMA5F31C6)

Files to ADD to the Quartus project (replace/remove the old copies of board_memory.v
and vga_driver_to_frame_buf.v first)
  vga_driver_to_frame_buf.v   top level (game version, same name and ports as before)
  tetris_game.v               NEW  game state machine
  seg7.v                      NEW  7-segment digit decoder
  board_memory.v              UPDATED  (one new input: clear_all)
  piece_rom.v  cell_blocked.v  input_cond.v  debounce.v     (your earlier files, now used)
  board_renderer.v  vga_frame_driver.v  vga_driver.v        (unchanged)
  vga_frame.qip + vga_frame.v  image.mif                    (professor's RAM, unchanged)

old/ holds the previous render-test top level and the original board_memory.v. Do not add old/ or sim/.

NOTES: the falling piece is hidden while rows are being cleared; rotate direction is chosen by SW[2].
       No ? : operators are used in the game files, only if/else.
PIECES: 7-bag randomizer (every type is dealt once before any type repeats; fresh bag each new game)

CONTROLS
  KEY[0] reset    KEY[1] left    KEY[2] right    KEY[3] rotate
  SW[0] start (flip up to play, flip down for the title screen / new game)
  SW[1] fast fall (every 2 frames instead of every 30)
  SW[2] rotate direction (down = clockwise, up = counter-clockwise)
  HEX1 HEX0 = lines cleared    LEDR[0] = playing    LEDR[9] = game over

TESTS WITHOUT THE BOARD (run from this folder in a Command Prompt, Icarus Verilog)
 1) Game logic only, prints the board as text, about 1 second:
    iverilog -g2005 -o game.vvp sim/tb_game.v tetris_game.v board_memory.v piece_rom.v cell_blocked.v
    vvp game.vvp
 2) Whole game on a fake monitor, saves a screenshot, a few minutes:
    iverilog -g2005 -o full.vvp sim/tb_vga_game.v sim/vga_frame_sim.v vga_driver_to_frame_buf.v tetris_game.v board_memory.v piece_rom.v cell_blocked.v input_cond.v debounce.v seg7.v board_renderer.v vga_frame_driver.v vga_driver.v
    vvp full.vvp
    python sim/ppm2png.py        (then open vga_frame.png)
 Older tests still work: sim/tb_board_renderer.v (renderer alone), sim/tb_vga_full.v (needs the
 OLD test top from old/, so skip it now).
