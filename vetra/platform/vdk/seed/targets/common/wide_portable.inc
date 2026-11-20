// wide_portable.inc : the architecture-neutral half of the wide-family seed kits (riscv, loongarch, ppc64le, s390x, mips, sparcv9).
// Written once against the instruction layer each isa_*.inc provides (registers A0..A5 T0..T3 S0..S2 VST RA SP; macros LI LA MV ADDI ADD SUB NEG
// LDP STP LDW STW LDB STB BEQ BNE BEQZ BNEZ BLTZ J JR CALL RET ENTER LEAVE GETTP SETTP SYSNR). Every unit is selected by a UNIT_* flag set by the thin .s file.
// vtcall = the platform C ABI: args A0..A5, result A0; callee-saved S0..S2 and VST (carries vt_state into Vetra code).
.set VS_ARGC, 0
.set VS_ARGV, 1 * WORD
.set VS_ENVP, 2 * WORD
.set VS_AUX, 3 * WORD
.set VS_PAGE, 4 * WORD
.set VS_SYSINFO, 5 * WORD
.set VS_RANDOM, 6 * WORD
.set VS_IMAGE, 7 * WORD
.set VS_EXTRA, 8 * WORD
.set VS_HEAP, 9 * WORD
.set VS_TLS, 10 * WORD
.set VS_SIZE, 16 * WORD
.set PROT_RW, 3
.set PROT_RX, 5
.set PROT_RWX, 7
.set MAP_PRIVATE, 2
.set AT_FDCWD_VALUE, -100
.set ELF_BASE, 0x10000
.set ELF_HDR_SIZE, 0x1000

#ifdef UNIT_START
#ifdef OS_FREEBSD
    .section .note.tag, "a", %note
    .balign 4
    .long 8, 4, 1
    .asciz "FreeBSD"
    .balign 4
    .long 1400097
#endif
#ifdef OS_OPENBSD
    .section .note.openbsd.ident, "a", %note
    .balign 4
    .long 8, 4, 1
    .asciz "OpenBSD"
    .balign 4
    .long 0
#endif
VAR vt_state, VS_SIZE
VAR vt_environ, WORD

// vt_argv_get(i) -> argv[i] or 0
FUNC vt_argv_get
    LA T0, vt_state
    LDP T1, VS_ARGC, T0
    BEQ A0, T1, 2f
    LDP T2, VS_ARGV, T0
1:  BEQZ A0, 3f
    ADDI T2, T2, WORD
    ADDI A0, A0, -1
    J 1b
3:  LDP A0, 0, T2
    RET
2:  LI A0, 0
    RET
ENDF vt_argv_get

// vt_start_common(initial_sp) : fills vt_state from the kernel-built stack (argc, argv, 0, envp, 0, auxv), runs vt_main, exits with its result.
FUNC vt_start_common
    ENTER
    LA T0, vt_state
    LDP T1, 0, A0
    STP T1, VS_ARGC, T0
    ADDI T2, A0, WORD
    STP T2, VS_ARGV, T0
    MV T3, T2
1:  LDP A1, 0, T3
    ADDI T3, T3, WORD
    BNEZ A1, 1b
    STP T3, VS_ENVP, T0
2:  LDP A1, 0, T3
    ADDI T3, T3, WORD
    BNEZ A1, 2b
    STP T3, VS_AUX, T0
    LI A2, PAGE_DEFAULT
3:  LDP A1, 0, T3
    BEQZ A1, 4f
    LI A3, 6
    BNE A1, A3, 5f
    LDP A2, WORD, T3
    J 4f
5:  ADDI T3, T3, 2 * WORD
    J 3b
4:  STP A2, VS_PAGE, T0
    LDP A1, VS_ENVP, T0
    LA T1, vt_environ
    STP A1, 0, T1
    MV VST, T0
    LDP A0, VS_ARGC, T0
    LDP A1, VS_ARGV, T0
    LDP A2, VS_ENVP, T0
    CALL vt_main
    CALL vt_sys_exit
6:  J 6b
ENDF vt_start_common
#endif

#ifdef UNIT_SYSCALLS
#ifndef ISA_SYSNR6
.macro SYSNR6 nr
    SYSNR \nr
.endm
#endif
.macro SYSF name, logical, six=0
.ifndef NR_\logical
    .set NR_\logical, -1
.endif
    FUNC vt_sys_\name
.if NR_\logical < 0
    LI A0, -ENOSYS_VALUE
    RET
.else
.if \six
    SYSNR6 NR_\logical
.else
    SYSNR NR_\logical
.endif
    RET
.endif
    ENDF vt_sys_\name
.endm
SYSF read, read
SYSF write, write
SYSF close, close
SYSF lseek, lseek
#ifndef ISA_OWN_MMAP
SYSF mmap, mmap, 1
#endif
SYSF munmap, munmap
SYSF mprotect, mprotect
SYSF madvise, madvise
SYSF getpid, getpid
SYSF gettid, gettid
SYSF kill, kill
SYSF exit, exit
SYSF thread_exit, texit
SYSF brk, brk
SYSF clock_gettime, clock_gettime
SYSF nanosleep, nanosleep
SYSF getrandom, getrandom
SYSF futex, futex, 1
SYSF ioctl, ioctl
SYSF fcntl, fcntl
SYSF fsync, fsync
SYSF ftruncate, ftruncate
SYSF getcwd, getcwd
SYSF wait4, wait4
SYSF execve, execve
SYSF openat, openat
SYSF unlinkat, unlinkat
SYSF mkdirat, mkdirat
SYSF pipe2, pipe2
SYSF dup2, dup2
SYSF sigaction, rt_sigaction
SYSF sigprocmask, rt_sigprocmask
SYSF sigaltstack, sigaltstack
SYSF clone, clone, 1
SYSF socket, socket
SYSF connect, connect
SYSF bind, bind
SYSF listen, listen
SYSF accept4, accept4
SYSF sendto, sendto, 1
SYSF recvfrom, recvfrom, 1
SYSF shutdown, shutdown
SYSF setsockopt, setsockopt, 1
SYSF getsockopt, getsockopt, 1
// vt_sys_open(path, flags, mode) : openat(AT_FDCWD, ...)
FUNC vt_sys_open
    MV A3, A2
    MV A2, A1
    MV A1, A0
    LI A0, AT_FDCWD_VALUE
    J vt_sys_openat
ENDF vt_sys_open
#endif

#ifdef UNIT_ABI
// vt_call_c(fn, a0..a4) : call a C function pointer with up to five arguments (tail call, result in A0)
FUNC vt_call_c
    MV T0, A0
    MV A0, A1
    MV A1, A2
    MV A2, A3
    MV A3, A4
    MV A4, A5
    JR T0
ENDF vt_call_c
FUNC vt_call_c_fp
    J vt_call_c
ENDF vt_call_c_fp
// vt_call_closure(closure, a0..a3) : closure = { fn, env }; env is passed as the first argument
FUNC vt_call_closure
    MV T1, A0
    LDP T0, 0, T1
    LDP A0, WORD, T1
    JR T0
ENDF vt_call_closure
// vt_call_vtable(obj, slot, a0..a3) : obj -> vtable -> slot -> function; obj is the first argument
FUNC vt_call_vtable
    LDP T1, 0, A0
    MV T2, A1
    LI T3, 0
1:  BEQZ T2, 2f
    ADDI T1, T1, WORD
    ADDI T2, T2, -1
    J 1b
2:  LDP T0, 0, T1
    MV A1, A2
    MV A2, A3
    MV A3, A4
    JR T0
ENDF vt_call_vtable
// vt_enter_vetra(fn, arg) : run Vetra code with VST = vt_state; returns fn(arg)
FUNC vt_enter_vetra
    ENTER
    LA VST, vt_state
    MV T0, A0
    MV A0, A1
    CALLR T0
    LEAVE
    RET
ENDF vt_enter_vetra
// vt_ctx_make(ctx, stack_top, entry) : context that starts at entry on the given stack
FUNC vt_ctx_make
    CTX_MAKE
    RET
ENDF vt_ctx_make
FUNC vt_ctx_save
    CTX_SAVE A0
    LI A0, 0
    RET
ENDF vt_ctx_save
FUNC vt_ctx_restore
    CTX_LOAD A0
    LI A0, 1
    RET
ENDF vt_ctx_restore
// vt_ctx_switch(from, to) : save the callee-saved state into from, resume to
FUNC vt_ctx_switch
    CTX_SAVE A0
    MV A0, A1
    CTX_LOAD A0
    RET
ENDF vt_ctx_switch
#endif

#ifdef UNIT_TLS
// The thread pointer register holds the address of the thread block; slot 0 is the self pointer.
FUNC vt_tls_base
    GETTP A0
    RET
ENDF vt_tls_base
FUNC vt_tls_set
    SETTP A0
    RET
ENDF vt_tls_set
// vt_tls_init(block) : slot 0 = self, then install as the thread pointer
FUNC vt_tls_init
    STP A0, 0, A0
    SETTP A0
    LI A0, 0
    RET
ENDF vt_tls_init
// vt_tls_addr(index) -> address of slot index (slot 0 is the self pointer)
FUNC vt_tls_addr
    GETTP T0
    LI T1, WORD
    LI T2, 0
1:  BEQZ A0, 2f
    ADD T2, T2, T1
    ADDI A0, A0, -1
    J 1b
2:  ADD A0, T0, T2
    RET
ENDF vt_tls_addr
FUNC vt_tls_get
    GETTP T0
    LI T1, WORD
    LI T2, 0
1:  BEQZ A0, 2f
    ADD T2, T2, T1
    ADDI A0, A0, -1
    J 1b
2:  ADD T0, T0, T2
    LDP A0, 0, T0
    RET
ENDF vt_tls_get
// vt_tls_alloc_main() : map one page, make it the main thread block
FUNC vt_tls_alloc_main
    ENTER
    LI A0, 0
    LI A1, 4096
    LI A2, PROT_RW
    LI A3, (MAP_PRIVATE | MAP_ANON)
    LI A4, -1
    LI A5, 0
    CALL vt_sys_mmap
    BLTZ A0, 1f
    MV S0, A0
    CALL vt_tls_init
    MV A0, S0
1:  LEAVE
    RET
ENDF vt_tls_alloc_main
#endif

#ifdef UNIT_ATOMICS
// portable parts: subtraction as negated addition, pointer-width compare-exchange alias, spin locks over the exchange primitive
FUNC vt_atomic_fetch_sub32
    NEG A1, A1
    J vt_atomic_fetch_add32
ENDF vt_atomic_fetch_sub32
.if WORD == 8
FUNC vt_atomic_fetch_sub64
    NEG A1, A1
    J vt_atomic_fetch_add64
ENDF vt_atomic_fetch_sub64
.globl vt_atomic_cas_ptr
.set vt_atomic_cas_ptr, vt_atomic_cas64
.else
.globl vt_atomic_cas_ptr
.set vt_atomic_cas_ptr, vt_atomic_cas32
.endif
// vt_spin_lock(p) / vt_spin_trylock(p) -> 1 when taken / vt_spin_unlock(p)
FUNC vt_spin_lock
    ENTER
    MV S0, A0
1:  MV A0, S0
    LI A1, 1
    CALL vt_atomic_xchg32
    BNEZ A0, 1b
    LEAVE
    RET
ENDF vt_spin_lock
FUNC vt_spin_trylock
    ENTER
    LI A1, 1
    CALL vt_atomic_xchg32
    BNEZ A0, 1f
    LI A0, 1
    J 2f
1:  LI A0, 0
2:  LEAVE
    RET
ENDF vt_spin_trylock
FUNC vt_spin_unlock
    ENTER
    MV S0, A0
    CALL vt_fence_release
    STZW 0, S0
    CALL vt_fence_seq_cst
    LEAVE
    RET
ENDF vt_spin_unlock
#endif

#ifdef UNIT_JIT
// vt_jit_cache = { base, size, used, reserved }
FUNC vt_jit_alloc
    LI T0, 16383
    ADD A1, A0, T0
    LI T0, -16384
    AND A1, A1, T0
    LI A0, 0
    LI A2, PROT_RW
    LI A3, (MAP_PRIVATE | MAP_ANON)
    LI A4, -1
    LI A5, 0
    J vt_sys_mmap
ENDF vt_jit_alloc
FUNC vt_jit_free
    J vt_sys_munmap
ENDF vt_jit_free
FUNC vt_jit_write_begin
    LI A2, PROT_RW
    J vt_sys_mprotect
ENDF vt_jit_write_begin
// vt_jit_write_end(addr, size) : make executable, then synchronise the instruction cache
FUNC vt_jit_write_end
    ENTER
    MV S0, A0
    MV S1, A1
    LI A2, PROT_RX
    CALL vt_sys_mprotect
    BLTZ A0, 1f
    MV A0, S0
    MV A1, S1
    CALL vt_jit_icache_flush
    LI A0, 0
1:  LEAVE
    RET
ENDF vt_jit_write_end
// vt_jit_cache_init(cache, size) -> 0 / -errno
FUNC vt_jit_cache_init
    ENTER
    MV S0, A0
    MV A0, A1
    CALL vt_jit_alloc
    BLTZ A0, 1f
    STP A0, 0, S0
    STZP 2 * WORD, S0
    LI A0, 0
1:  LEAVE
    RET
ENDF vt_jit_cache_init
// vt_jit_cache_alloc(cache, n) -> pointer or 0 (16-byte aligned bump allocation)
FUNC vt_jit_cache_alloc
    LDP T0, 2 * WORD, A0
    ADDI A1, A1, 15
    LI T1, -16
    AND A1, A1, T1
    ADD T2, T0, A1
    LDP T3, 1 * WORD, A0
    BLTU T3, T2, 1f
    STP T2, 2 * WORD, A0
    LDP T1, 0, A0
    ADD A0, T1, T0
    RET
1:  LI A0, 0
    RET
ENDF vt_jit_cache_alloc
// vt_jit_patch_literal(addr, value) : store one pointer-sized literal and flush
FUNC vt_jit_patch_literal
    ENTER
    STP A1, 0, A0
    LI A1, WORD
    CALL vt_jit_icache_flush
    LEAVE
    RET
ENDF vt_jit_patch_literal
#endif

#ifdef UNIT_HEADER
// ELF template: one PT_LOAD (RWX) over the whole file, header page then code. Pure data (assembler directives follow the kit endianness).
SECT_RODATA
.balign 16
.globl vt_tmpl_elf
vt_tmpl_elf:
#ifdef ELF_IS64
    .byte 0x7f, 'E', 'L', 'F', 2, ELF_DATA, 1, ELF_OSABI, 0, 0, 0, 0, 0, 0, 0, 0
    .short 2, ELF_MACHINE
    .long 1
    .quad 0, 64, 0
    .long ELF_FLAGS
    .short 64, 56, 1, 64, 0, 0
    .long 1, 7
    .quad 0, ELF_BASE, ELF_BASE, 0, 0, ELF_HDR_SIZE
#else
    .byte 0x7f, 'E', 'L', 'F', 1, ELF_DATA, 1, ELF_OSABI, 0, 0, 0, 0, 0, 0, 0, 0
    .short 2, ELF_MACHINE
    .long 1, 0, 52, 0, ELF_FLAGS
    .short 52, 32, 1, 40, 0, 0
    .long 1, 0, ELF_BASE, ELF_BASE, 0, 0, 7, ELF_HDR_SIZE
#endif
vt_tmpl_elf_end:
.globl vt_tmpl_elf_size
.set vt_tmpl_elf_size, vt_tmpl_elf_end - vt_tmpl_elf
.set ELF_O_ENTRY, 24
#ifdef ELF_IS64
.set ELF_TMPL_SIZE, 120
.set ELF_O_FILESZ, 64 + 32
.set ELF_O_MEMSZ, 64 + 40
#else
.set ELF_TMPL_SIZE, 84
.set ELF_O_FILESZ, 52 + 16
.set ELF_O_MEMSZ, 52 + 20
#endif
.text
// vt_hdr_build(out, code, code_len, entry_off) -> total size : out must hold ELF_HDR_SIZE + code_len bytes
FUNC vt_hdr_build
    ENTER
    MV S0, A0
    MV S1, A1
    MV S2, A2
    MV VST, A3
    LI T1, ELF_HDR_SIZE
    MV T0, S0
1:  BEQZ T1, 2f
    STZB 0, T0
    ADDI T0, T0, 1
    ADDI T1, T1, -1
    J 1b
2:  LA T1, vt_tmpl_elf
    MV T0, S0
    LI T2, ELF_TMPL_SIZE
3:  BEQZ T2, 4f
    LDB T3, 0, T1
    STB T3, 0, T0
    ADDI T0, T0, 1
    ADDI T1, T1, 1
    ADDI T2, T2, -1
    J 3b
4:  MV T1, S1
    LI T0, ELF_HDR_SIZE
    ADD T0, S0, T0
    MV T2, S2
5:  BEQZ T2, 6f
    LDB T3, 0, T1
    STB T3, 0, T0
    ADDI T0, T0, 1
    ADDI T1, T1, 1
    ADDI T2, T2, -1
    J 5b
6:  MV A0, S0
    ADDI A1, S2, 0
    MV A2, VST
    CALL vt_patch_elf
    LI T0, ELF_HDR_SIZE
    ADD A0, S2, T0
    LEAVE
    RET
ENDF vt_hdr_build
// vt_patch_elf(image, code_len, entry_off) : entry, p_filesz, p_memsz
FUNC vt_patch_elf
    LI T0, ELF_HDR_SIZE
    ADD T1, A1, T0
    STP T1, ELF_O_FILESZ, A0
    STP T1, ELF_O_MEMSZ, A0
    LI T2, ELF_BASE + ELF_HDR_SIZE
    ADD T2, T2, A2
    STP T2, ELF_O_ENTRY, A0
    RET
ENDF vt_patch_elf
#endif

#ifdef UNIT_SELFTEST
SECT_RODATA
    .balign 4
vt_st_banner:
    .ascii "vt selftest ok\n"
.set VT_ST_BANNER_LEN, 15
.text
// vt_main(argc, argv, envp) -> 0 when every check passes, else the number of the failed check
FUNC vt_main
    ENTER
    // 1 getpid is positive
    CALL vt_sys_getpid
    LI S0, 1
    BLEZ A0, vt_st_fail
    // 2 anonymous mapping, write, read back
    LI A0, 0
    LI A1, 4096
    LI A2, PROT_RW
    LI A3, (MAP_PRIVATE | MAP_ANON)
    LI A4, -1
    LI A5, 0
    CALL vt_sys_mmap
    LI S0, 2
    BLTZ A0, vt_st_fail
    MV S1, A0
    // 3 atomics on the page
    LI T0, 5
    STW T0, 0, S1
    MV A0, S1
    LI A1, 5
    LI A2, 7
    CALL vt_atomic_cas32
    LI S0, 3
    LI T0, 5
    BNE A0, T0, vt_st_fail
    MV A0, S1
    LI A1, 2
    CALL vt_atomic_fetch_add32
    LI S0, 4
    LI T0, 7
    BNE A0, T0, vt_st_fail
    LDW T0, 0, S1
    LI T1, 9
    BNE T0, T1, vt_st_fail
    // 5 thread block round trip (slot 0 is the self pointer)
    ADDI A0, S1, 512
    CALL vt_tls_init
    CALL vt_tls_base
    ADDI T0, S1, 512
    LI S0, 5
    BNE A0, T0, vt_st_fail
    // 6 container writer: ELF magic and entry
    ADDI A0, S1, 1024
    LA A1, vt_main
    LI A2, 16
    LI A3, 0
    CALL vt_hdr_build
    LDB T0, 1024, S1
    LI T1, 0x7f
    LI S0, 6
    BNE T0, T1, vt_st_fail
    // 7 icache flush returns
    MV A0, S1
    LI A1, 64
    CALL vt_jit_icache_flush
    // report
    LI A0, STDOUT_FD
    LA A1, vt_st_banner
    LI A2, VT_ST_BANNER_LEN
    CALL vt_sys_write
    LI A0, 0
    LEAVE
    RET
vt_st_fail:
    MV A0, S0
    LEAVE
    RET
ENDF vt_main
#endif
