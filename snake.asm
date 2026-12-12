; function parameter order = rcx, rdx, r8, r9, stack (rsp + 32, +40)

default rel
extern GetStdHandle
extern WriteConsoleA
extern ReadConsoleInputA
extern SetConsoleMode
extern GetConsoleScreenBufferInfo
extern FillConsoleOutputCharacterA
extern SetConsoleCursorPosition
extern SetConsoleCursorInfo

section .data
    title db "Snake", 0
    up db "[KEY UP]", 0
    down db "[KEY DOWN]", 0
    left db "[KEY LEFT]", 0
    right db "[KEY RIGHT]", 0
    zero db 0
    snake_block db "#", 0
    dot db ".", 0
    apple_block db "@", 0
    new_line_char db 13, 10, 0
    console_cursor_info dq 0x0000000000000064

section .bss
    charsWritten resd 1
    ; reserves 1 dword, 4 bytes
    output_handle resq 1
    input_handle resq 1
    input_buffer resb 20
    inputsRead resd 1
    direction resb 1
    canvas resb 256
    stdout_info resb 22
    x_size resq 1
    y_size resq 1
    coord resd 1
    y_mid resq 1
    x_mid resq 1
    snake_pointers resq 256
    ; this stores the relative memory locations of every node on the canvas that is a snake according to canvas
    snake_pointers_end_pointer resq 1
    ; this stores the relative memory location of the end of the snake according to snake_pointers

section .text
    global main

    main:
        sub rsp, 40
        call initialise

        game_loop:
            call draw_board
            call input
            cmp byte [rax], 0
            jz game_loop

            jmp game_loop
        
        add rsp, 40
        ret
    
    ; procedure - fetches console handle and saves to .bss var, clears the console, sets up the board, direction, and snake position, disables showing cursor on console
    initialise:
        sub rsp, 40

        mov ecx, -10
        call GetStdHandle
        mov [input_handle], rax

        mov ecx, -11
        call GetStdHandle
        mov [output_handle], rax

        mov rcx, [input_handle]
        mov rdx, 0x0001
        ; sets this to ENABLE_PROCESSED_INPUT mode
        call SetConsoleMode
        call clear_console

        mov rcx, 16
        mov rdx, 16
        call find_console_midpoint

        mov rcx, rax
        call move_console_cursor

        mov rcx, [output_handle]
        lea rdx, [console_cursor_info]
        call SetConsoleCursorInfo

        lea rcx, [title]
        call print

        mov byte [direction], 3
        mov qword [snake_pointers_end_pointer], 8

        mov byte [canvas + 136], 1
        lea rcx, [canvas + 136]
        mov qword [snake_pointers], rcx

        add rsp, 40
        ret

    ; procedure - prints a message to console
    ; rcx = memory address of the message
    print:
        sub rsp, 40
        mov rdx, rcx
        call find_len

        mov r8d, eax
        lea r9, [charsWritten]
        mov rcx, [output_handle]
        mov qword [rsp+32], 0
        ; store a new quadword at 32 offset on call stack of 0 (null)

        call WriteConsoleA
        add rsp, 40
        ret
    
    ; function - finds length of a string
    ; rcx = memory address of the start of the string
    ; returns length value in eax
    find_len:
        mov eax, 0
        jmp check_char

        search_end:
            ret

        check_char:
            ; while loop
            cmp byte [rcx], 0
            jz search_end
            inc eax

            inc rcx
            jmp check_char
    
    ; procedure - takes keyboard input from user
    input:
        sub rsp, 40

        mov rcx, [input_handle]
        lea rdx, [input_buffer]
        mov r8, 1
        lea r9, [inputsRead]
        mov qword [rsp+32], 0

        call ReadConsoleInputA
        call convert_input

        add rsp, 40
        ret

    ; procedure - converts keyboard input into a direction value or keyboard input string
    ; left = 1, up = 2, right = 3, down = 4
    convert_input:
        mov rax, input_buffer
        ; finds the data at the memory location of the start of input_buffer, which refers to index 0 of it in this case (add to this the scaled index you need)

        cmp word [rax], 1
        jnz return_neither
        cmp dword [rax + 4], 1
        jnz return_neither
        cmp word [rax + 10], 0x25
        jz return_left
        cmp word [rax + 10], 0x26
        jz return_up
        cmp word [rax + 10], 0x27
        jz return_right
        cmp word [rax + 10], 0x28
        jz return_down
        jmp return_neither
        return_down:
            mov rax, down
            mov byte [direction], 4
            ret
        return_left:
            mov rax, left
            mov byte [direction], 1
            ret
        return_up:
            mov rax, up
            mov byte [direction], 2
            ret
        return_right:
            mov rax, right
            mov byte [direction], 3
            ret
        return_neither:
            mov rax, zero
            ret
    
    ; function - finds modulus of two numbers
    ; rcx = dividend
    ; rdx = divisor
    ; returns the remainder in rax
    mod:
        mov r11, rdx
        mov rax, rcx
        xor rdx, rdx
        div r11
        mov rax, rdx
        ret

    ; function - finds quotient of two numbers during division
    ; rcx = dividend
    ; rdx = divisor
    ; returns the quotient in rax
    divide:
        mov r11, rdx
        mov rax, rcx
        xor rdx, rdx
        div r11
        ret
    
    ; procedure - draws the board based on values placed in the canvas buffer
    draw_board:
        lea rbx, [canvas]
        mov r12, 0
        mov r13, 0
        ; r12 = the thing being incremented
        ; r9 = newline increment
        ; loop through the canvas, check if the canvas index is in the snakepointers array
        ; starting with the canvas buffer memory location in rbx, it checks the data stored at those memory locations for 0, 1 or 2
        jmp loop
        loop:
            cmp r12, 256
            jz draw_end

            mov rcx, r12
            mov rdx, 16
            call mod
            cmp rax, 0
            jz new_line
            ; adds a new line every 16 iterations

            cmp byte [rbx + r12], 0
            jz empty
            cmp byte [rbx + r12], 1
            jz snake
            cmp byte [rbx + r12], 2
            jz apple
        
        new_line:
            mov rax, [y_mid]
            add rax, 1
            add rax, r13
            shl rax, 16
            mov rcx, [x_mid]
            add rax, rcx
            mov rcx, rax
            call move_console_cursor
            inc r12
            inc r13
            jmp loop

        empty:
            lea rcx, dot
            call print
            inc r12
            jmp loop

        snake:
            lea rcx, snake_block
            call print
            inc r12
            jmp loop

        apple:
            lea rcx, apple_block
            call print
            inc r12
            jmp loop
        
        draw_end:
            ret
    
    ; procedure - clears the console and sets cursor position to the top left
    clear_console:
        sub rsp, 40
        ; find console dimensions first
        mov rcx, [output_handle]
        lea rdx, [stdout_info]
        call GetConsoleScreenBufferInfo

        ; find x_size
        mov ax, [stdout_info + 0x0E]
        sub ax, [stdout_info + 0x0A]
        inc ax
        movzx rax, ax
        mov qword [x_size], rax

        ; find y_size
        mov ax, [stdout_info + 0x10]
        sub ax, [stdout_info + 0x0C]
        inc ax
        movzx rax, ax
        mov qword [y_size], rax

        mul [x_size]

        mov rcx, [output_handle]
        mov rdx, ' '
        movzx r8, ax
        mov r9, 0
        lea rax, [charsWritten]
        mov [rsp + 32], rax

        call FillConsoleOutputCharacterA

        add rsp, 40
        ret

    ; procedure - moves the cursor to a specific place
    ; rcx = the coordinates as a COORD
    move_console_cursor:
        sub rsp, 40
        mov rdx, rcx
        mov rcx, [output_handle]
        call SetConsoleCursorPosition
        add rsp, 40
        ret

    ; function - finds where the cursor of the console should be placed so that something is printed centrally
    ; rcx = the x-length of the intended print
    ; rdx = the y-length of the intended print
    ; returns the midpoint (taking into account object dimensions) as a COORD in rax, sets x-mid and y-mid variables
    find_console_midpoint:
        sub rsp, 40
        mov r14, rcx
        mov r15, rdx

        call clear_console

        mov rcx, r15
        sub rcx, [y_size]
        neg rcx
        mov rdx, 2
        call divide
        mov [y_mid], rax
        shl rax, 16
        mov r13, rax
        ; r13 now stores the first part of the coord, with trailing zeros

        mov rcx, r14
        sub rcx, [x_size]
        neg rcx
        mov rdx, 2
        call divide

        mov [x_mid], rax
        add r13, rax

        mov rax, r13
        add rsp, 40
        ret

    add_apple:
        ; add to random place
    
    move_snake:
        ; find the value of the first element on snake_pointers
        ; then increment that on snake_pointers
        ; then update canvas so that this new address is marked as a snake
        ; change old memory address to be marked as empty space
        ; find the value of the second element on snake_pointers
        ; change that to the previous value of the first element
        ; then update canvas so this new address is marked as a snake
        ; change old memory address to be marked as empty space
        ; repeat
        ; for RIGHT movement only
        ; for LEFT we will need to decrement
        ; for UP we will need to decrease by 16
        ; for DOWN we will need to increase by 16 (or the other way round)
        
        mov r8, 0 ; memory offset of snake_pointers
        mov r9, [snake_pointers_end_pointer] ; end offset of snake_pointers
        mov rax, 0 ; previous value of the prior element on canvas
        jmp move_snake_loop
        move_snake_loop:
            lea rdx, [snake_pointers]
            ; memory address on snake pointers
            add rdx, r8
            cmp r8, r9
            jz end
            mov rcx, [rdx]
            ; value of nth element in snake_pointers is now in rcx (memory address of snake on canvas)
            ; i am going to do right direction only for now, add checks for direction in the future
            mov byte [rcx], 0
            ; changes the state of the old square to empty space
            ; we need to change this to the state of the square behind
            inc rcx
            mov byte [rcx], 1
            ; changes the state of the new square to a snake
            mov qword [rdx], rcx
            ; changes value of snake pointer element to the memory address on canvas of new square
            add r8, 8
            jmp move_snake_loop
        
        end:
            ret

    
    ; procedure - increases snake length by 1
    grow_snake:
        ; somehow i need to find the square on the canvas immediately adjacent to the tail of the snake, change that from 0 to 1 then we can update these

        mov rcx, [snake_pointers_end_pointer]
        ; loads the value of the end pointer into rcx
        lea rdx, snake_pointers
        ; loads the memory address of the start of snake_pointers
        add rcx, rdx
        ; the first empty memory address of snake_pointers is now stored in rcx
        lea rax, [canvas + 136]
        ; find the memory address of the canvas we just assigned 1 to
        mov [rcx], rax
        ; put in the canvas memory address of the snake block to that memory address
        add qword [snake_pointers_end_pointer], 8
        ; increment the end pointer