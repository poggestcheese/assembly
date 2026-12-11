; function parameter order = rcx, rdx, r8, r9, stack (rsp + 32, +40)

default rel
extern GetStdHandle
extern WriteConsoleA

section .data
    title db "Welcome to Snake", 13, 10
    ; 13 bytes + saves to memory
    title_len equ $ - title

section .bss
    len resd 1
    charsWritten resd 1
    ; reserves 1 dword, 4 bytes
    console resq 1

section .text
    global main

    main:
        sub rsp, 40

        call initialise

        lea rcx, [title]
        call print

        add rsp, 40
        ret
    
    initialise:
        sub rsp, 40
        mov ecx, -11
        call GetStdHandle
        mov [console], rax
        add rsp, 40
        ret

    print:
        ; rcx = memory address of the message
        sub rsp, 40

        ;insert function later to find len and chars of rcx
        
        mov rdx, rcx
        mov rcx, [console]
        lea r8d, len
        lea r9, [charsWritten]
        mov qword [rsp+32], 0
        ; store a new quadword at 32 offset on call stack of 0 (null)

        call WriteConsoleA
        add rsp, 40
        ret
    
    find_len:
        ; rcx = memory address of the start of the string
        sub rsp, 40

        

        add rsp, 40
        ret