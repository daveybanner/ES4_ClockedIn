# ES4_ClockedIn

## Organizational Guide
ACTUAL_CODE houses the code we used for the implementation of the system including all SystemVerilog modules and python scripts for handling music.

Testing and Old Code houses previous development code or testing code kept for record keeping as well as referencing if needed

sprite_bitmaps keeps python code and .mem files for the arrow sprites that we used and the scripts to generate these sprites

All other folders are for apio or vscode usage, and not essential for the operation of the system, apart from the apio files which help handle flashing onto the Upduino.

## Navigating ACTUAL_CODE
Within this folder, there are two main subdirectories: gameLogic and graphicstuff. These both handle what they're named after, the game logic and the graphics handling.

### gameLogic Subdirectory
Within game logic are folders housing the .mp3 files for all of the songs, as well a folders for the SystemVerilog modules used for arrow generation (RandomGenStuff), scoring, and logic for determining when an arrow is pressed relative to when it should be pressed (both in henry's stuff).

### graphicstuff Subdirectory
Within this directory are all SystemVerilog modules handling the VGA display and the movement of selection screens as well as sprites during gameplay.

### Other Files within ACTUAL_CODE
There are also python scripts that handle the ESP, Laptop, and FPGA side of the music handling for the game, as well as a .pcf file that manages the pin mapping for all pins needed on the FPGA.
Lastly, top.sv is the top-most file that combines all other SystemVerilog modules together, and thus is a good starting place to explore how different modules interact with each other.
