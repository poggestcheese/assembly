; function parameter order = rcx, rdx, r8, r9, stack (rsp + 32, +40)

default rel
extern GetStdHandle
extern WriteConsoleA
extern ReadConsoleInputA
extern SetConsoleMode

section .data
    title db "Welcome to Snake", 13, 10
    up db "[UP ARROW]"
    down db "[DOWN ARROW]"
    left db "[LEFT ARROW]"
    right db "[RIGHT ARROW]"

section .bss
    charsWritten resd 1
    ; reserves 1 dword, 4 bytes
    output_handle resq 1
    input_handle resq 1
    input_buffer resb 4
    inputsRead resd 1

section .text
    global main

    main:
        sub rsp, 40
        call initialise

        lea rcx, [title]
        call print

        game_loop:
            call input
            
            jmp game_loop
        
        add rsp, 40
        ret
    
    ; procedure - fetches console handle and saves to .bss var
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

        end:
            ret

        check_char:
            ; while loop
            cmp byte [rcx], 0
            jz end
            inc eax

            inc rcx
            jmp check_char
    
    ; procedure - takes keyboard input from user
    input:
        sub rsp, 40

        mov rcx, [input_handle]
        lea rdx, [input_buffer]
        mov r8, 1
        lea r9, [charsWritten]
        mov qword [rsp+32], 0

        call ReadConsoleInputA
        mov byte [input_buffer+1], 0

        add rsp, 40
        ret

    convert_input:
        