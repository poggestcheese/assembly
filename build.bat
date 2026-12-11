@echo off
chcp 65001 >nul

nasm -f win64 snake.asm -o snake.obj
gcc snake.obj -o snake.exe

if errorlevel 1 (
    echo it didnt work
    del snake.obj 2>nul
    pause
    exit /b 1
)

echo Compilation successful!
snake.exe
pause
del snake.obj 2>nul
del snake.exe 2>nul