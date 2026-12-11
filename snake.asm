default rel
extern GetStdHandle
extern WriteConsoleA

section .data
    message db "Yash has no life", 13, 10
    ; 13 bytes + saves to memory
    len equ $ - message

section .bss
    chars resd 1
    ; reserves a dword, 4 bytes

section .text
    global main

    main:
        sub rsp, 40
        ; edits call stack based on size of program in bytes
        mov ecx, -11
        call GetStdHandle
        ; remember: returns are sent to rax register

        mov rcx, rax
        ; remember: square brackets is memory, no square brackets are referring to registers
        lea rdx, [message]
        mov r8d, len
        ; use mov because you want to put that specific value into r8 register
        lea r9, [chars]
        mov qword [rsp+32], 0
        ; write 8 bytes of zeros at rsp memory address

        call WriteConsoleA

        add rsp, 40
        ret