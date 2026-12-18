# The runtime routines of the x86-64 Windows image that handle the descriptors the program creates itself (the ends of a pipe).
# Assembled by gen.py into windows_runtime.vtra; the symbols state, imp_<letter> and routine_<number> become markers that pbc resolves.
# A descriptor of this kind is 768 plus four times its place in the table of the writable state (a handle is a multiple of four, so a file number, the handle plus three, never meets one; and all of them fit a set of descriptors of 1024 bits); the descriptors of files keep the number the
# older routines give them, so any other number goes to the older routine unchanged.
# Table entry (32 bytes, from state+16): handle 8, kind 4 (0 free, 1 read end of a pipe, 2 write end), gap 4, event 8, gap 8.
.intel_syntax noprefix
.text

.macro PROLOGUE
    push rbp
    mov rbp, rsp
    push rdi
    push rsi
    push rdx
    push r8
    push r9
    push r10
    push rbx
    push r12
    push r13
    push r14
    push r15
    and rsp, -16
    sub rsp, 192
.endm
.macro EPILOGUE
    lea rsp, [rbp - 88]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop r10
    pop r9
    pop r8
    pop rdx
    pop rsi
    pop rdi
    pop rbp
    ret
.endm
# rbx = the table entry of the descriptor in rdi, or the answer -9 in rax and a jump to the label when it is not in use
.macro ENTRY_OF label
    lea rax, [rdi - 768]
    cmp rax, 256
    jae \label
    test al, 3
    jnz \label
    shl rax, 3
    lea rbx, [rip + state + 16]
    add rbx, rax
.endm

# ---- read(fd, buffer, count) ----
.globl read_pipe
read_pipe:
    lea rax, [rdi - 768]
    cmp rax, 256
    jae routine_0
    test al, 3
    jnz routine_0
    PROLOGUE
    ENTRY_OF .Lread_badf
    cmp dword ptr [rbx + 8], 1
    jne .Lread_badf
    mov r12, rsi
    mov r13, rdx
    mov eax, 0x7fffffff
    cmp r13, rax
    jbe 1f
    mov r13, rax
1:  xor eax, eax
    mov qword ptr [rsp + 64], rax
    mov qword ptr [rsp + 72], rax
    mov qword ptr [rsp + 80], rax
    mov rax, [rbx + 16]
    mov qword ptr [rsp + 88], rax
    mov dword ptr [rsp + 96], 0
    mov rcx, [rbx]
    mov rdx, r12
    mov r8d, r13d
    lea r9, [rsp + 96]
    lea rax, [rsp + 64]
    mov [rsp + 32], rax
    call qword ptr [rip + imp_c]
    test eax, eax
    jnz .Lread_done
    call qword ptr [rip + imp_m]
    cmp eax, 997
    je .Lread_wait
    cmp eax, 109
    je .Lread_eof
    mov rax, -5
    jmp .Lread_out
.Lread_wait:
    mov rcx, [rbx + 16]
    mov edx, 0xffffffff
    call qword ptr [rip + imp_J]
    mov rcx, [rbx]
    lea rdx, [rsp + 64]
    lea r8, [rsp + 96]
    xor r9d, r9d
    call qword ptr [rip + imp_O]
    test eax, eax
    jnz .Lread_done
    call qword ptr [rip + imp_m]
    cmp eax, 109
    je .Lread_eof
    mov rax, -5
    jmp .Lread_out
.Lread_done:
    mov eax, [rsp + 96]
    jmp .Lread_out
.Lread_eof:
    xor eax, eax
    jmp .Lread_out
.Lread_badf:
    mov rax, -9
.Lread_out:
    EPILOGUE

# ---- write(fd, buffer, count) ----
.globl write_pipe
write_pipe:
    lea rax, [rdi - 768]
    cmp rax, 256
    jae routine_1
    test al, 3
    jnz routine_1
    PROLOGUE
    ENTRY_OF .Lwrite_badf
    cmp dword ptr [rbx + 8], 2
    jne .Lwrite_badf
    mov r12, rsi
    mov r13, rdx
    mov eax, 0x7fffffff
    cmp r13, rax
    jbe 1f
    mov r13, rax
1:  xor eax, eax
    mov qword ptr [rsp + 64], rax
    mov qword ptr [rsp + 72], rax
    mov qword ptr [rsp + 80], rax
    mov rax, [rbx + 16]
    mov qword ptr [rsp + 88], rax
    mov dword ptr [rsp + 96], 0
    mov rcx, [rbx]
    mov rdx, r12
    mov r8d, r13d
    lea r9, [rsp + 96]
    lea rax, [rsp + 64]
    mov [rsp + 32], rax
    call qword ptr [rip + imp_d]
    test eax, eax
    jnz .Lwrite_done
    call qword ptr [rip + imp_m]
    cmp eax, 997
    je .Lwrite_wait
    mov rax, -32
    jmp .Lwrite_out
.Lwrite_wait:
    mov rcx, [rbx + 16]
    mov edx, 0xffffffff
    call qword ptr [rip + imp_J]
    mov rcx, [rbx]
    lea rdx, [rsp + 64]
    lea r8, [rsp + 96]
    xor r9d, r9d
    call qword ptr [rip + imp_O]
    test eax, eax
    jnz .Lwrite_done
    mov rax, -32
    jmp .Lwrite_out
.Lwrite_done:
    mov eax, [rsp + 96]
    jmp .Lwrite_out
.Lwrite_badf:
    mov rax, -9
.Lwrite_out:
    EPILOGUE

# ---- close(fd) ----
.globl close_pipe
close_pipe:
    lea rax, [rdi - 768]
    cmp rax, 256
    jae routine_2
    test al, 3
    jnz routine_2
    PROLOGUE
    ENTRY_OF .Lclose_badf
    cmp dword ptr [rbx + 8], 0
    je .Lclose_badf
    mov rcx, [rbx]
    call qword ptr [rip + imp_f]
    mov rcx, [rbx + 16]
    call qword ptr [rip + imp_f]
    xor eax, eax
    mov qword ptr [rbx], rax
    mov qword ptr [rbx + 8], rax
    mov qword ptr [rbx + 16], rax
    mov qword ptr [rbx + 24], rax
    jmp .Lclose_out
.Lclose_badf:
    mov rax, -9
.Lclose_out:
    EPILOGUE

# ---- pipe(int fds[2]) ----
# two named pipe ends with overlapped I/O, named for the process and a counter; the read end is made first, the write end connects to it
.globl pipe_make
pipe_make:
    PROLOGUE
    mov r12, rdi
    # two free places in the table: r13 and r14 hold the addresses of their entries
    lea rbx, [rip + state + 16]
    xor r13d, r13d
    xor r14d, r14d
    xor ecx, ecx
.Lpipe_scan:
    cmp ecx, 64
    jae .Lpipe_scanned
    mov rax, rcx
    shl rax, 5
    cmp dword ptr [rbx + rax + 8], 0
    jne .Lpipe_next
    test r13, r13
    jnz 2f
    lea r13, [rbx + rax]
    jmp .Lpipe_next
2:  test r14, r14
    jnz .Lpipe_next
    lea r14, [rbx + rax]
.Lpipe_next:
    inc ecx
    jmp .Lpipe_scan
.Lpipe_scanned:
    test r14, r14
    jz .Lpipe_full
    # the name \\.\pipe\vetra.<process, 8 digits>.<count, 4 digits> at rsp+96
    lea rdi, [rsp + 96]
    mov dword ptr [rdi], 0x5c2e5c5c
    mov dword ptr [rdi + 4], 0x65706970
    mov dword ptr [rdi + 8], 0x7465765c
    mov word ptr [rdi + 12], 0x6172
    mov byte ptr [rdi + 14], 0x2e
    call qword ptr [rip + imp_k]
    mov r15d, eax
    lea rdi, [rsp + 96 + 15]
    mov ecx, 8
3:  rol r15d, 4
    mov eax, r15d
    and eax, 15
    add al, 'a'
    mov [rdi], al
    inc rdi
    dec ecx
    jnz 3b
    mov byte ptr [rdi], '.'
    inc rdi
    lea rcx, [rip + state]
    mov eax, 1
    lock xadd [rcx], rax
    mov r15d, eax
    shl r15d, 16
    mov ecx, 4
4:  rol r15d, 4
    mov eax, r15d
    and eax, 15
    add al, 'a'
    mov [rdi], al
    inc rdi
    dec ecx
    jnz 4b
    mov byte ptr [rdi], 0
    # the read end: inbound, overlapped, the first instance; byte mode, waiting; one instance; buffers of 64 KiB
    lea rcx, [rsp + 96]
    mov edx, 0x40080001
    xor r8d, r8d
    mov r9d, 1
    mov qword ptr [rsp + 32], 65536
    mov qword ptr [rsp + 40], 65536
    mov qword ptr [rsp + 48], 0
    mov qword ptr [rsp + 56], 0
    call qword ptr [rip + imp_M]
    cmp rax, -1
    je .Lpipe_fail
    mov [r13], rax
    # the write end: opens that name for writing, overlapped
    lea rcx, [rsp + 96]
    mov edx, 0x40000000
    xor r8d, r8d
    xor r9d, r9d
    mov qword ptr [rsp + 32], 3
    mov qword ptr [rsp + 40], 0x40000000
    mov qword ptr [rsp + 48], 0
    call qword ptr [rip + imp_e]
    cmp rax, -1
    je .Lpipe_fail_read
    mov [r14], rax
    # an event for each end, which its overlapped calls wait on
    xor ecx, ecx
    xor edx, edx
    mov edx, 1
    xor r8d, r8d
    xor r9d, r9d
    call qword ptr [rip + imp_N]
    mov [r13 + 16], rax
    xor ecx, ecx
    mov edx, 1
    xor r8d, r8d
    xor r9d, r9d
    call qword ptr [rip + imp_N]
    mov [r14 + 16], rax
    mov dword ptr [r13 + 8], 1
    mov dword ptr [r14 + 8], 2
    lea rbx, [rip + state + 16]
    mov rax, r13
    sub rax, rbx
    shr rax, 3
    add eax, 768
    mov [r12], eax
    mov rax, r14
    sub rax, rbx
    shr rax, 3
    add eax, 768
    mov [r12 + 4], eax
    xor eax, eax
    jmp .Lpipe_out
.Lpipe_fail_read:
    mov rcx, [r13]
    call qword ptr [rip + imp_f]
    mov qword ptr [r13], 0
.Lpipe_fail:
    mov rax, -24
    jmp .Lpipe_out
.Lpipe_full:
    mov rax, -24
.Lpipe_out:
    EPILOGUE

# ---- poll(struct pollfd *fds, nfds, timeout in milliseconds) ----
# a record is a descriptor (4), the events asked for (2) and the events found (2). A file or the console is always ready for reading and writing;
# the read end of a pipe is ready when bytes wait in it (a hang up when its other end is gone); the write end is ready for writing
.globl poll_all
poll_all:
    PROLOGUE
    mov r12, rdi
    mov r13, rsi
    movsxd r14, edx
    # the end, in units of 100 nanoseconds, when there is a limit
    xor r15d, r15d
    test r14, r14
    jle 5f
    lea rcx, [rsp + 64]
    call qword ptr [rip + imp_p]
    mov r15, [rsp + 64]
    imul rax, r14, 10000
    add r15, rax
5:
.Lpoll_round:
    xor ebx, ebx
    xor esi, esi
.Lpoll_each:
    cmp rsi, r13
    jae .Lpoll_counted
    lea rdi, [r12 + rsi * 8]
    mov word ptr [rdi + 6], 0
    mov eax, [rdi]
    test eax, eax
    js .Lpoll_skip
    xor r8d, r8d
    lea ecx, [rax - 768]
    cmp ecx, 256
    jae 6f
    test cl, 3
    jz .Lpoll_table
6:
    movzx r8d, word ptr [rdi + 4]
    and r8d, 5
    jmp .Lpoll_set
.Lpoll_table:
    shl ecx, 3
    mov eax, ecx
    lea rcx, [rip + state + 16]
    add rcx, rax
    mov eax, [rcx + 8]
    cmp eax, 1
    je .Lpoll_read_end
    cmp eax, 2
    jne .Lpoll_invalid
    movzx r8d, word ptr [rdi + 4]
    and r8d, 4
    jmp .Lpoll_set
.Lpoll_read_end:
    mov rcx, [rcx]
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    lea rax, [rsp + 72]
    mov dword ptr [rax], 0
    mov [rsp + 32], rax
    mov qword ptr [rsp + 40], 0
    call qword ptr [rip + imp_P]
    test eax, eax
    jz .Lpoll_hangup
    xor r8d, r8d
    cmp dword ptr [rsp + 72], 0
    je .Lpoll_set
    movzx r8d, word ptr [rdi + 4]
    and r8d, 1
    jmp .Lpoll_set
.Lpoll_hangup:
    mov r8d, 0x10
    jmp .Lpoll_set
.Lpoll_invalid:
    mov r8d, 0x20
.Lpoll_set:
    mov [rdi + 6], r8w
    test r8d, r8d
    jz .Lpoll_skip
    inc ebx
.Lpoll_skip:
    inc rsi
    jmp .Lpoll_each
.Lpoll_counted:
    test ebx, ebx
    jnz .Lpoll_done
    test r14, r14
    jz .Lpoll_done
    jl .Lpoll_sleep
    lea rcx, [rsp + 64]
    call qword ptr [rip + imp_p]
    mov rax, [rsp + 64]
    cmp rax, r15
    jae .Lpoll_done
.Lpoll_sleep:
    mov ecx, 1
    call qword ptr [rip + imp_s]
    jmp .Lpoll_round
.Lpoll_done:
    mov eax, ebx
    EPILOGUE

# ---- signals ----
# The handler words of the portable signal numbers (the numbers of Linux) are in the table at state+2112, 65 words: 0 the default action, 1 ignore, else the address of a
# function that takes the number. What the system itself sends is Ctrl-C (number 2) and Ctrl-Break (number 3) through a console handler, and faults (access violation 11,
# illegal instruction 4, arithmetic 8, breakpoint and single step 5) through the unhandled exception filter; every other number is only delivered by a program to itself.
# The words state+2640 and state+2644 remember that the console handler and the filter are installed.
.globl sig_ctrl
sig_ctrl:
    PROLOGUE
    xor eax, eax
    mov edi, 2
    test ecx, ecx
    jz 1f
    mov edi, 3
    cmp ecx, 1
    jne .Lctrl_out
1:  lea rax, [rip + state + 2112]
    mov rax, [rax + rdi * 8]
    cmp rax, 1
    je .Lctrl_true
    test rax, rax
    jz .Lctrl_false
    call rax
.Lctrl_true:
    mov eax, 1
    jmp .Lctrl_out
.Lctrl_false:
    xor eax, eax
.Lctrl_out:
    EPILOGUE

.globl sig_filter
sig_filter:
    PROLOGUE
    mov rax, [rcx]
    mov eax, [rax]
    mov edi, 11
    cmp eax, 0xc0000005
    je 1f
    mov edi, 4
    cmp eax, 0xc000001d
    je 1f
    mov edi, 8
    cmp eax, 0xc0000094
    je 1f
    cmp eax, 0xc0000090
    je 1f
    cmp eax, 0xc000008e
    je 1f
    cmp eax, 0xc0000095
    je 1f
    mov edi, 5
    cmp eax, 0x80000003
    je 1f
    cmp eax, 0x80000004
    je 1f
    jmp .Lfilter_search
1:  lea rax, [rip + state + 2112]
    mov rax, [rax + rdi * 8]
    cmp rax, 1
    jbe .Lfilter_search
    call rax
    mov rax, -1
    jmp .Lfilter_out
.Lfilter_search:
    xor eax, eax
.Lfilter_out:
    EPILOGUE

# ---- signal_set(number, handler) ----
.globl signal_set
signal_set:
    PROLOGUE
    mov r12, rdi
    mov r13, rsi
    test rdi, rdi
    jz .Lset_inval
    cmp rdi, 64
    ja .Lset_inval
    cmp rdi, 9
    je .Lset_inval
    cmp rdi, 19
    je .Lset_inval
    lea rax, [rip + state + 2112]
    mov [rax + rdi * 8], rsi
    cmp rsi, 1
    jbe .Lset_ok
    cmp r12, 2
    je .Lset_console
    cmp r12, 3
    je .Lset_console
    cmp r12, 4
    je .Lset_fault
    cmp r12, 5
    je .Lset_fault
    cmp r12, 8
    je .Lset_fault
    cmp r12, 11
    je .Lset_fault
    jmp .Lset_ok
.Lset_console:
    lea rbx, [rip + state + 2640]
    cmp dword ptr [rbx], 0
    jne .Lset_ok
    mov dword ptr [rbx], 1
    lea rcx, [rip + routine_45]
    mov edx, 1
    call qword ptr [rip + imp_Q]
    jmp .Lset_ok
.Lset_fault:
    lea rbx, [rip + state + 2644]
    cmp dword ptr [rbx], 0
    jne .Lset_ok
    mov dword ptr [rbx], 1
    lea rcx, [rip + routine_46]
    call qword ptr [rip + imp_R]
.Lset_ok:
    xor eax, eax
    jmp .Lset_out
.Lset_inval:
    mov rax, -22
.Lset_out:
    EPILOGUE

# ---- signal_get(number, where) ----
.globl signal_get
signal_get:
    PROLOGUE
    test rdi, rdi
    jz .Lget_inval
    cmp rdi, 64
    ja .Lget_inval
    lea rax, [rip + state + 2112]
    mov rax, [rax + rdi * 8]
    mov [rsi], rax
    xor eax, eax
    jmp .Lget_out
.Lget_inval:
    mov rax, -22
.Lget_out:
    EPILOGUE

# ---- kill(pid, number): a signal to the process itself runs its handler now ----
.globl signal_kill
signal_kill:
    PROLOGUE
    mov r12, rdi
    mov r13, rsi
    cmp rsi, 64
    ja .Lkill_inval
    test r12, r12
    jz .Lkill_self
    call qword ptr [rip + imp_k]
    cmp r12d, eax
    jne .Lkill_perm
.Lkill_self:
    test r13, r13
    jz .Lkill_ok
    lea rax, [rip + state + 2112]
    mov rax, [rax + r13 * 8]
    cmp rax, 1
    je .Lkill_ok
    test rax, rax
    jnz .Lkill_call
    # the default action: nothing for the signals that are ignored by default, else the process ends with the status 128 and the number
    cmp r13, 17
    je .Lkill_ok
    cmp r13, 18
    je .Lkill_ok
    cmp r13, 23
    je .Lkill_ok
    cmp r13, 28
    je .Lkill_ok
    lea ecx, [r13 + 128]
    call qword ptr [rip + imp_a]
    jmp .Lkill_ok
.Lkill_call:
    mov rdi, r13
    call rax
.Lkill_ok:
    xor eax, eax
    jmp .Lkill_out
.Lkill_inval:
    mov rax, -22
    jmp .Lkill_out
.Lkill_perm:
    mov rax, -1
.Lkill_out:
    EPILOGUE
