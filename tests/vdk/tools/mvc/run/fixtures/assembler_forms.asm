; every instruction form of the 8051 assembler once, with references backwards, forwards and into another object
        .globl start
start:
        nop
        ajmp near
        ljmp far
        rr a
        inc a
        inc 0x30
        inc @r1
        inc r7
        jbc 0x20, start
        acall near
        lcall outside
        rrc a
        dec a
        dec 0x30
        dec @r0
        dec r2
        jb 0x21, near
        ret
        rl a
        add a, #1
        add a, 0x30
        add a, @r0
        add a, r3
        jnb 0x22, start
        reti
        rlc a
        addc a, #lo8(table)
        addc a, 0x31
        addc a, @r1
        addc a, r4
        jc near
        orl 0x30, a
        orl 0x30, #0x0f
        orl a, #2
        orl a, 0x30
        orl a, @r0
        orl a, r0
near:
        jnc near
        anl 0x30, a
        anl 0x30, #3
        anl a, #4
        anl a, 0x30
        anl a, @r0
        anl a, r1
        jz near
        xrl 0x30, a
        xrl 0x30, #5
        xrl a, #6
        xrl a, 0x30
        xrl a, @r1
        xrl a, r5
        jnz near
        orl c, 0x10
        jmp @a+dptr
        mov a, #7
        mov 0x30, #8
        mov @r0, #9
        mov r6, #-1
        sjmp .
        anl c, 0x11
        movc a, @a+pc
        div ab
        mov 0x30, @r1
        mov 0x31, r2
        mov dptr, #table
        mov 0x12, c
        movc a, @a+dptr
        subb a, #1
        subb a, 0x30
        subb a, @r0
        subb a, r7
        orl c, /0x13
        mov c, 0x14
        inc dptr
        mul ab
        mov @r1, 0x30
        mov r3, 0x31
        anl c, /0x15
        cpl 0x16
        cpl c
        cjne a, #1, near
        cjne a, 0x30, near
        cjne @r0, #2, near
        cjne r5, #3, near
        push 0xe0
        clr 0x17
        clr c
        swap a
        xch a, 0x30
        xch a, @r1
        xch a, r6
        pop 0xe0
        setb 0x18
        setb c
        da a
        djnz 0x30, near
        xchd a, @r0
        djnz r1, near
        movx a, @dptr
        movx a, @r1
        clr a
        mov a, 0x30
        mov a, @r0
        mov a, r4
        movx @dptr, a
        movx @r0, a
        cpl a
        mov 0x30, a
        mov @r1, a
        mov r2, a
        sjmp outside_short
outside_end:
        .type start, @function
        .size start, . - start
        .section .code.table,"a"
table:  .byte 1, 2, 3, lo8(start), hi8(table)
        .2byte table, 0x1234
        .4byte 0x01020304
        .ascii "a;b\n"
        .p2align 2
        .section .bss.x,"aw",nobits
buffer: .zero 5
