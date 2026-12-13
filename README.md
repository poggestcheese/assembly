# Snake in Assembly
> A simple game of Snake built with NASM (Netwide Assembler) for x86-64 architecture on Windows.

Welcome! As it says on the title, this program is a game of Snake which has been built in Assembly, specifically NASM for x64 architecture systems on Windows, controlled by keyboard arrow key inputs. It runs wholly inside the console and relies purely on Win64 API calls, meaning there are no external C/C++ modules used.

No AI was used to directly write any code, or this README, and was purely used for the purposes of researching NASM syntax whilst I got to grips with Assembly.

## Getting Started
Please see below for steps on how to start running this program.

### Minimum Hardware Requirements
- CPU must be 3rd-gen Intel CPU/AMD Zen 1 architecture or newer
- Must be running Windows 10 or newer (it probably work on older windows too, idk havent tested before)

### Prerequisites
- If running the .exe file directly, there are no prerequisites.
- If building from source, you will need to have both `nasm` and `MinGW-w64-GCC` installed.

If you are choosing to build from source, I recommend using `msys2`, the link to install is [here](https://www.msys2.org).

Once you have installed `msys2`, open the Windows Search Bar, type in `msys2 ucrt64`, and open the program. The UCRT64 environment should launch.

![An image of the MSYS2-UCRT64 environment.](./msys2-environment.png)

Type in the following commands to install the latest versions of `nasm` and `MinGW-w64-GCC`.
```bash
pacman -Syu
pacman -S mingw-w64-ucrt-x86_64-gcc
pacman -S nasm
```

Verify that they have installed correctly using the following commands:
```console
$ nasm --version
NASM version 3.02 compiled on Sep 18 2026
$ gcc --version
gcc.exe (Rev7, Built by MSYS2 project) 16.2.0
Copyright (C) 2026 Free Software Foundation, Inc.
This is free software; see the source for copying conditions.  There is NO
warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
```

### Installation
Once you have the required packages installed, navigate to the project folder on the command line and run the following commands:
```bash
nasm -f win64 snake.asm -o snake.obj
gcc snake.obj -o snake.exe
```
A `snake.exe` file should appear in your project folder.

### Usage
Run the program normally by double clicking the `snake.exe` executable or running the following command:
```bash
./snake.exe
```

Alternatively, you may run the `build.bat` file which compiles and runs the program for you.

If you would like a different-sized board to play on, edit line 27 of `snake.asm`:
```nasm
board_size equ [ROW_SIZE]
```

Similarly for speed of snake, edit line 69 of `snake.asm` (the higher the time delay, the slower the snake):
```nasm
mov rcx, [TIME_DELAY_BETWEEN_BOARD_RENDERS_IN_MILLISECONDS]
```

Recompile as normal.

![An image of the snake gameplay in the console.](./gameplay.png)

## Features
The aim of this project was to emulate the classic Snake game inside the console, including:
- representation of the snake with `#`, apples with `@`, and empty space as `.`
- controls using the arrow keys
- parallel control inputs are ignored by the program (you cannot go left whilst the snake is moving right)
- wall collision detection
- snake collision detection
- apples make the snake grow longer
- the board being vertically and horizontally centred in the console
- display of score after death

## Shortcomings
Some parts of the program may be a little unpolished, including:
- There is a delay between the "Game Over" screen showing and when the snake dies. If you press a key during that delay, the program will immediately exit after the delay ends.
- It's really hard to do a full 180 within two rows/columns, although that might be a skill issue on my part