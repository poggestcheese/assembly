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
extern Sleep
extern GetNumberOfConsoleInputEvents
extern ExitProcess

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
    board_size equ 20
    game_over db "Game Over: Press a key to exit.", 0
    unsupported_message db "Your CPU is unsupported. Press a key to exit", 0
    score_title db " Score: ", 0
    space db " ", 0

section .bss
    charsWritten resd 1
    ; reserves 1 dword, 4 bytes
    output_handle resq 1
    input_handle resq 1
    input_buffer resb 20
    inputsNum resd 1
    inputsRead resd 1
    direction resb 1
    canvas resb board_size * board_size
    stdout_info resb 22
    x_size resq 1
    y_size resq 1
    coord resd 1
    y_mid resq 1
    x_mid resq 1
    score resd 1
    snake_pointers resq board_size * board_size
    ; this stores the relative memory locations of every node on the canvas that is a snake according to canvas
    snake_pointers_end_pointer resq 1
    ; this stores the relative memory location of the end of the snake according to snake_pointers
    game_ended resb 1
    ascii_list resb 5
    ascii_list_end_pointer resb 1

section .text
    global main

    main:
        push rbx
        sub rsp, 32
        call initialise

        game_loop:
            call draw_board
            mov rcx, 64
            call Sleep
            cmp [game_ended], 1
            jz end_game
            mov rcx, 0
            call input
            call move_snake
            jmp game_loop
        
        unsupported:
            add rsp, 40
            lea rcx, [unsupported_message]
            call print
            mov rcx, 1
            call input
            mov ecx, 0
            call ExitProcess
        
        end_game:
            mov rcx, 1500
            call Sleep
            mov rcx, 30
            mov rdx, 2
            call find_console_midpoint
            mov rcx, rax
            call move_console_cursor
            lea rcx, [game_over]
            call print
            ; increment x of coord and move cursor
            mov ecx, [score]
            call convert_number_to_ascii
            lea rcx, [score_title]
            call print
            lea rcx, [ascii_list]
            call print
            lea rcx, [space]
            call print
            mov rcx, 1
            call input
            mov ecx, 0
            call ExitProcess
    
    ; procedure - fetches console handle and saves to .bss var, clears the console, sets up the board, direction, and snake position, disables showing cursor on console
    initialise:
        ; add score printing
        sub rsp, 40

        mov ecx, -10
        call GetStdHandle
        mov [input_handle], rax

        mov ecx, -11
        call GetStdHandle
        mov [output_handle], rax

        mov eax, 1
        cpuid
        bt ecx, 30
        jnc unsupported

        mov rcx, [input_handle]
        mov rdx, 0x0001
        ; sets this to ENABLE_PROCESSED_INPUT mode
        call SetConsoleMode
        call clear_console

        mov rcx, board_size
        mov rdx, board_size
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

        call find_canvas_centre
        lea rcx, [canvas]
        add rcx, rax
        mov byte [rcx], 1
        mov qword [snake_pointers], rcx
        mov dword [score], 0
        mov byte [game_ended], 0

        call add_apple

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
    ; rcx = whether to wait for input or not
    input:
        push rbx
        sub rsp, 48

        mov rbx, rcx
        mov rcx, [input_handle]
        lea rdx, inputsNum
        call GetNumberOfConsoleInputEvents

        cmp dword [inputsNum], 0
        jnz input_continue
        jz input_end

        input_continue:
            mov rcx, [input_handle]
            lea rdx, [input_buffer]
            mov r8, 1
            lea r9, [inputsRead]
            mov qword [rsp+32], 0

            call ReadConsoleInputA
            call convert_input
            mov rbx, 0
            jmp input_end

        input_end:
            cmp rbx, 1
            jz input_continue
            add rsp, 48
            pop rbx
            ret

    ; procedure - converts keyboard input into a direction value or keyboard input string (do nothing if the snake is moving in opp direction, only allow perp. movement)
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
            cmp byte [direction], 4
            jz return_neither
            cmp byte [direction], 2
            jz return_neither
            mov rax, down
            mov byte [direction], 4
            ret
        return_left:
            cmp byte [direction], 1
            jz return_neither
            cmp byte [direction], 3
            jz return_neither
            mov rax, left
            mov byte [direction], 1
            ret
        return_up:
            cmp byte [direction], 4
            jz return_neither
            cmp byte [direction], 2
            jz return_neither
            mov rax, up
            mov byte [direction], 2
            ret
        return_right:
            cmp byte [direction], 1
            jz return_neither
            cmp byte [direction], 3
            jz return_neither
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
    
    ; function - reverses a buffer
    ; rcx = memory address of buffer
    ; rdx = length of buffer
    reverse:
        ; rcx = start pointer
        ; rdx = end pointer
        add rdx, rcx
        dec rdx
        reverse_loop:
            cmp rcx, rdx
            jae end_reverse
            mov r8b, [rcx]
            mov r9b, [rdx]
            mov byte [rcx], r9b
            mov byte [rdx], r8b
            inc rcx
            dec rdx
        
        end_reverse:
            ret   

    ; function - converts a number to ascii and saves it to memory (var ascii_number)
    ; rcx = number
    convert_number_to_ascii:
        ; move rcx to rax
        ; divide rax by 10
        ; store its quotient in rax
        ; store its remainder in rdx
        ; add 48 to rdx to find the ascii for that digit
        ; storing the memory location of the start of the buffer to rbx
        ; find the value of a variable storing the nextFree pointer on the list (this the memory address offset), store to rcx
        ; add to rbx rcx (memory address of next free memory location on the buffer)
        ; store at the memory location stored in rbx the contents of rdx
        ; check if rax is 0
        ; if not, repeat for rax
        ; then reverse the list
        push rbx
        sub rsp, 32
        mov r8, 10
        mov rax, rcx
        mov byte [ascii_list], 0
        mov byte [ascii_list + 1], 0
        mov byte [ascii_list + 2], 0
        mov byte [ascii_list + 3], 0
        mov byte [ascii_list_end_pointer], 0
        conversion_loop:
            lea rbx, [ascii_list]
            xor edx, edx
            div r8
            add dl, 48
            movzx rcx, byte [ascii_list_end_pointer]
            add rbx, rcx
            mov [rbx], dl
            inc byte [ascii_list_end_pointer]
            cmp rax, 0
            jnz conversion_loop
        
        ; reverse the buffer
        lea rcx, [ascii_list]
        movzx rdx, byte [ascii_list_end_pointer]
        call reverse
        movzx rcx, byte [ascii_list_end_pointer]
        lea rbx, [ascii_list]
        mov byte [rbx + rcx], 0
        add rsp, 32
        pop rbx
        ret

    ; procedure - draws the board based on values placed in the canvas buffer
    draw_board:
        push rbx
        push r12
        push r13
        push r14
        sub rsp, 40
        lea rbx, [canvas]
        mov r12, 0
        mov r13, 0
        mov r14, 0
        ; r12 = the thing being incremented
        ; r13 = newline increment
        ; r14 = did we just add a new line?
        ; loop through the canvas, check if the canvas index is in the snakepointers array
        ; starting with the canvas buffer memory location in rbx, it checks the data stored at those memory locations for 0, 1 or 2
        jmp loop
        loop:
            mov rax, board_size
            mul rax, board_size
            cmp r12, rax
            jz draw_end

            mov rcx, r12
            mov rdx, board_size
            call mod
            or rax, r14
            jz new_line
            ; adds a new line every 16 iterations

            mov r14, 0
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
            inc r13
            mov r14, 1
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
            add rsp, 40
            pop rbx
            pop r12
            pop r13
            pop r14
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
        push r13
        push r14
        push r15
        sub rsp, 32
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
        add rsp, 32
        pop r13
        pop r14
        pop r15
        ret
    
    ; procedure - moves the snake
    move_snake:
        push rbx
        push r12
        push r13
        push r14
        push r15
        sub rsp, 48
        ; find the position of the first element on snake_pointers
        ; then save its old position to a register (probably rcx)
        ; then update that position in a way suitable to the direction (increment for right, decrement for left, increase by 16 for down, decrease by 16 for up) on snake_pointers
        ; then update canvas so that this new position is marked as a snake
        ; then update canvas so that the old position is marked as empty space
        ; save new position to the same offset on snake_pointers (find the offset first)
        ; find the position of the second element on snake_pointers
        ; save its old position to another register (probably rdx)
        ; then update its position to the position saved in rcx
        ; then update canvas so that this position in rcx is marked as a snake
        ; then update canvas so the old position is marked by empty space
        ; then save the rdx position to rcx
        ; etc..

        ; need to add collision detection
        ; if the head hits an apple?
        ; check the value on canvas of the proposed new snake pointer position
        ; if its an apple continue the overwrite
        ; but call add_apple procedure and increment score
        ; if the head hits its own tail?
        ; check value on canvas of the proposed new snake pointer poisition
        ; if its a snake call end_game procedure
        ; if the head hits a wall?
        ; do some maths uhh
        ; call end_game procedure

        mov rbx, 0

        ; process head first
        mov r9, 0
        ; current index of snake_pointers (offset)
        mov r10, [snake_pointers_end_pointer]
        ; make sure it never exceeds length of snake_pointers
        lea r11, [snake_pointers]
        ; memory location storing the position of head of snake
        lea r8, [r11]
        mov rax, [r11]
        ; position of head of snake
        mov rcx, rax
        ; moves position of head of snake to rcx
        cmp [direction], 3
        jz move_head_right
        cmp [direction], 1
        jz move_head_left
        cmp [direction], 2
        jz move_head_up
        cmp [direction], 4
        jz move_head_down

        mov rbx, 0

        move_snake_loop:
            cmp r9, r10
            ; check if the offset is equal to the length of snake_pointers
            jz end_move_snake

            lea r11, [snake_pointers]
            ; memory location storing the position of head of snake
            mov rax, [r11 + r9]
            ; position of current snake block
            lea r8, [r11 + r9]
            ; memory location storing position of current snake block
            mov rdx, rax
            ; rdx now has position of current snake block
            mov qword [r8], rcx
            ; the memory location storing position of current snake block is changed to the position of the snake block before
            mov byte [rdx], 0
            ; change the position of the current snake block to empty space
            mov byte [rcx], 1
            ; change the position of the snake block before to a snake block
            mov rcx, rdx
            ; update rcx to have position of current snake block (the previous when the loop begins again)

            add r9, 8
            jmp move_snake_loop
        
        end_move_snake:
            cmp rbx, 1
            jz call_apple_stuff

            cmp rbx, 2
            jne move_snake_return
            mov rax, [rsp+40]
            mov byte [rax], 1
        
        move_snake_return:
            add rsp, 48
            pop r15
            pop r14
            pop r13
            pop r12
            pop rbx
            ret
        
        move_head_right:
            inc rax
            jmp wall_collision_check
        
        move_head_left:
            dec rax
            jmp wall_collision_check
        
        move_head_up:
            sub rax, board_size
            jmp wall_collision_check
        
        move_head_down:
            add rax, board_size
            jmp wall_collision_check
        
        wall_collision_check:
            ; add hit wall logic
            ; check if the proposed new coordinate is out of bounds
            ; calculate bounds
            ; top wall = memory location below [canvas]
            ; bottom wall = memory location above [canvas + board_size * board_size - 1]
            ; left wall = the original position (rcx) is originally the first element of a row and moves to the last element of a row
            ; right wall = the original position is originally the last element of a row and moves to the first element of a row
            ; for 5x5 grid, the offsets are 0, 1, 2, 3, 4
            ; first element of a row means index mod 5 == 0, last means index mod 5 == 4
            ; rcx = og position, rax = proposed new position

            lea r12, [canvas]
            mov r13, board_size * board_size
            dec r13
            add r13, r12
            
            cmp rax, r12
            jb hit_wall

            cmp rax, r13
            ja hit_wall

            ; check that rcx mod 5 == 0 and rax mod 5 == 4 for left
            ; check that rax mod 5 == 0 and rcx mod 5 == 4 for right

            mov r14, rax
            mov r15, rcx

            mov rcx, r15
            sub rcx, r12
            mov rdx, board_size
            call mod

            cmp rax, 0
            jz check_left_wall_collision

            mov rcx, r14
            sub rcx, r12
            mov rdx, board_size
            call mod
            cmp rax, 0
            jz check_right_wall_collision

            mov rax, r14
            mov rcx, r15
            jmp check_other_variables

            check_left_wall_collision:
                mov rcx, r14
                sub rcx, r12
                mov rdx, board_size
                call mod
                cmp rax, board_size - 1
                jz hit_wall
                mov rax, r14
                mov rcx, r15
                jmp check_other_variables
            
            check_right_wall_collision:
                mov rcx, r15
                sub rcx, r12
                mov rdx, board_size
                call mod
                cmp rax, board_size - 1
                jz hit_wall
                mov rax, r14
                mov rcx, r15
                jmp check_other_variables
        
        hit_apple:
            inc dword [score]
            mov rbx, 1
            jmp update_positions
        
        hit_snake:
            cmp rbx, 1
            ; check if the head of the snake hit apple
            je hit_snake_end

            mov rdx, r10
            sub rdx, 8
            lea r11, [snake_pointers]
            cmp rax, [r11+rdx]
            jne hit_snake_end

            mov [rsp+40], rax
            mov rbx, 2
            jmp update_positions
        
        hit_snake_end:
            mov byte [game_ended], 1
            jmp end_move_snake
        
        hit_wall:
            mov byte [game_ended], 1
            mov rax, r14
            mov rcx, r15
            jmp end_move_snake
        
        call_apple_stuff:
            mov [rsp+32], rcx
            call add_apple
            mov rcx, [rsp+32]
            call grow_snake
            mov rbx, 0
            jmp end_move_snake
        
        update_positions:
            mov byte [rax], 1
            mov byte [rcx], 0
            mov qword [r8], rax
            add r9, 8
            jmp move_snake_loop
        
        check_other_variables:
            cmp byte [rax], 0
            jz update_positions
            cmp byte [rax], 1
            jz hit_snake
            cmp byte [rax], 2
            jz hit_apple
    
    ; function - returns the centre of the canvas as an index of the canvas buffer
    find_canvas_centre:
        sub rsp, 40
        mov rcx, board_size
        mov rdx, 2
        call divide
        mov rcx, rax
        mul rax, board_size
        add rax, rcx
        add rsp, 40
        ret

    ; function - returns a random integer between certain bounds (inclusive)
    ; rcx = lower bound
    ; rdx = upper bound
    ; returns the random integer in rax
    randint:
        sub rsp, 40
        mov r8, rcx
        mov r9, rdx
        random_loop:
            rdrand rax
            jnc random_loop
        
        mov rdx, r9
        sub rdx, r8
        inc rdx
        mov rcx, rax
        call mod
        add rax, r8
        add rsp, 40
        ret

    ; procedure - adds an apple to a random place not occupied by a snake
    add_apple:
        ; generate a random integer between 0 to length - 1
        ; if that position in canvas currently has a . then change that to @
        ; else generate it again
        sub rsp, 40

        do_add_apple:
            mov rcx, 0
            mov edx, board_size * board_size
            mov eax, [score]
            inc eax
            cmp eax, edx
            jz end_game
            dec edx
            call randint
            lea rcx, [canvas]
            add rax, rcx
            cmp byte [rax], 0
            jnz do_add_apple
            mov byte [rax], 2
            add rsp, 40
            ret

    ; procedure - increases snake length by 1
    ; rcx = old position of tail of snake
    grow_snake:
        mov byte [rcx], 1
        mov rdx, [snake_pointers_end_pointer]
        lea r8, [snake_pointers]
        add rdx, r8
        mov qword [rdx], rcx
        add [snake_pointers_end_pointer], 8
        ; add to the snake pointers array a new snake position
        ret