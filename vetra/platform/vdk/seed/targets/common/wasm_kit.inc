// wasm_kit.inc : the wasm32 seed kits (WASM_WASI: WASI preview1 imports; WASM_BROWSER: imports from the host module "env"). WebAssembly text assembly (llvm-mc syntax)
// assembled to relocatable wasm objects; the units are selected by UNIT_* flags exactly like the native kits. Needs the atomics and bulk-memory features.
// Conventions: pointers and sizes are i32 (wasm32 linear memory); every vt_sys_* result is >= 0 or -errno; the process state block vt_state has i32 fields
// { argc 0, argv 4, envp 8, heap 12, argbuf 16, envc 20, envbuf 24 }. The shadow stack pointer is the wasm global __stack_pointer.
.macro BYTES list:vararg
    .irp b, \list
    .int8 \b
    .endr
.endm
.macro IMPORT sym, mod, name, sig:vararg
    .functype \sym \sig
    .import_module \sym, \mod
    .import_name \sym, \name
.endm
.macro FN name, sig:vararg
    .section .text.\name, "", @
    .globl \name
\name:
    .functype \name \sig
.endm
#ifdef WASM_WASI
#define HOSTMOD wasi_snapshot_preview1
#else
#define HOSTMOD env
#endif

#ifdef UNIT_START
.globaltype __stack_pointer, i32
FN vt_mem_size () -> (i32)
    memory.size 0
    end_function
FN vt_mem_grow (i32) -> (i32)
    local.get 0
    memory.grow 0
    end_function
FN vt_mem_copy (i32, i32, i32) -> ()
    local.get 0
    local.get 1
    local.get 2
    memory.copy 0, 0
    end_function
FN vt_mem_fill (i32, i32, i32) -> ()
    local.get 0
    local.get 1
    local.get 2
    memory.fill 0
    end_function
// vt_mem_bump(n) -> 16-byte aligned block from the heap, growing the memory when needed; 0 when the memory cannot grow
FN vt_mem_bump (i32) -> (i32)
    .local i32, i32, i32
    i32.const vt_state
    i32.load 12
    local.tee 1
    local.get 0
    i32.add
    i32.const 15
    i32.add
    i32.const -16
    i32.and
    local.set 2
    memory.size 0
    i32.const 16
    i32.shl
    local.set 3
    local.get 2
    local.get 3
    i32.gt_u
    if
    local.get 2
    local.get 3
    i32.sub
    i32.const 65535
    i32.add
    i32.const 16
    i32.shr_u
    memory.grow 0
    i32.const -1
    i32.eq
    if
    i32.const 0
    return
    end_if
    end_if
    i32.const vt_state
    local.get 2
    i32.store 12
    local.get 1
    end_function
    .section .data.vt_state, "", @
    .globl vt_state
vt_state:
    .skip 64
    .size vt_state, 64
#ifdef WASM_WASI
IMPORT wasi_args_sizes_get, HOSTMOD, args_sizes_get, (i32, i32) -> (i32)
IMPORT wasi_args_get, HOSTMOD, args_get, (i32, i32) -> (i32)
IMPORT wasi_environ_sizes_get, HOSTMOD, environ_sizes_get, (i32, i32) -> (i32)
IMPORT wasi_environ_get, HOSTMOD, environ_get, (i32, i32) -> (i32)
#endif
.functype vt_main (i32, i32, i32) -> (i32)
.functype vt_sys_exit (i32) -> ()
// _start : heap from __heap_base, argv and envp from the host, vt_main, exit with its result
FN _start () -> ()
    .local i32, i32, i32
    i32.const vt_state
    i32.const __heap_base
    i32.store 12
#ifdef WASM_WASI
    i32.const vt_state
    i32.const vt_state+16
    call wasi_args_sizes_get
    drop
    i32.const vt_state
    i32.load 0
    i32.const 2
    i32.shl
    i32.const 4
    i32.add
    call vt_mem_bump
    local.tee 0
    i32.const vt_state
    i32.load 16
    call vt_mem_bump
    call wasi_args_get
    drop
    i32.const vt_state
    local.get 0
    i32.store 4
    i32.const vt_state+20
    i32.const vt_state+24
    call wasi_environ_sizes_get
    drop
    i32.const vt_state
    i32.load 20
    i32.const 2
    i32.shl
    i32.const 4
    i32.add
    call vt_mem_bump
    local.tee 1
    i32.const vt_state
    i32.load 24
    call vt_mem_bump
    call wasi_environ_get
    drop
    i32.const vt_state
    local.get 1
    i32.store 8
#else
    i32.const vt_state
    i32.const 4
    call vt_mem_bump
    i32.store 4
    i32.const vt_state
    i32.const 4
    call vt_mem_bump
    i32.store 8
#endif
    i32.const vt_state
    i32.load 0
    i32.const vt_state
    i32.load 4
    i32.const vt_state
    i32.load 8
    call vt_main
    call vt_sys_exit
    end_function
// vt_argv_get(i) -> argv[i] or 0
FN vt_argv_get (i32) -> (i32)
    local.get 0
    i32.const vt_state
    i32.load 0
    i32.ge_u
    if
    i32.const 0
    return
    end_if
    i32.const vt_state
    i32.load 4
    local.get 0
    i32.const 2
    i32.shl
    i32.add
    i32.load 0
    end_function
#endif

#ifdef UNIT_SYSCALLS
.globaltype __stack_pointer, i32
#ifdef WASM_WASI
IMPORT wasi_fd_write, HOSTMOD, fd_write, (i32, i32, i32, i32) -> (i32)
IMPORT wasi_fd_read, HOSTMOD, fd_read, (i32, i32, i32, i32) -> (i32)
IMPORT wasi_fd_close, HOSTMOD, fd_close, (i32) -> (i32)
IMPORT wasi_fd_seek, HOSTMOD, fd_seek, (i32, i64, i32, i32) -> (i32)
IMPORT wasi_proc_exit, HOSTMOD, proc_exit, (i32) -> ()
IMPORT wasi_clock_time_get, HOSTMOD, clock_time_get, (i32, i64, i32) -> (i32)
IMPORT wasi_random_get, HOSTMOD, random_get, (i32, i32) -> (i32)
IMPORT wasi_path_open, HOSTMOD, path_open, (i32, i32, i32, i32, i32, i64, i64, i32, i32) -> (i32)
// vt_wasi_neg(errno) -> -errno
FN vt_wasi_neg (i32) -> (i32)
    i32.const 0
    local.get 0
    i32.sub
    end_function
// vt_sys_write(fd, buf, len) / vt_sys_read(fd, buf, len) -> bytes or -errno : one iovec on the shadow stack
.macro IOFN name, host
FN vt_sys_\name (i32, i32, i32) -> (i32)
    .local i32, i32, i32
    global.get __stack_pointer
    i32.const 16
    i32.sub
    local.tee 3
    global.set __stack_pointer
    local.get 3
    local.get 1
    i32.store 0
    local.get 3
    local.get 2
    i32.store 4
    local.get 0
    local.get 3
    i32.const 1
    local.get 3
    i32.const 8
    i32.add
    call \host
    local.set 4
    local.get 4
    if i32
    local.get 4
    call vt_wasi_neg
    else
    local.get 3
    i32.load 8
    end_if
    local.set 5
    local.get 3
    i32.const 16
    i32.add
    global.set __stack_pointer
    local.get 5
    end_function
.endm
IOFN write, wasi_fd_write
IOFN read, wasi_fd_read
FN vt_sys_close (i32) -> (i32)
    local.get 0
    call wasi_fd_close
    call vt_wasi_neg
    end_function
// vt_sys_lseek(fd, offset_lo, offset_hi, whence, newoff*) -> 0 or -errno (the new offset is stored as i64 at newoff)
FN vt_sys_lseek (i32, i32, i32, i32, i32) -> (i32)
    local.get 0
    local.get 1
    i64.extend_i32_u
    local.get 2
    i64.extend_i32_u
    i64.const 32
    i64.shl
    i64.or
    local.get 3
    local.get 4
    call wasi_fd_seek
    call vt_wasi_neg
    end_function
FN vt_sys_exit (i32) -> ()
    local.get 0
    call wasi_proc_exit
    end_function
// vt_sys_clock_gettime(id, ts*) : ts = { i64 seconds, i64 nanoseconds }
FN vt_sys_clock_gettime (i32, i32) -> (i32)
    .local i32, i64
    local.get 0
    i64.const 1
    local.get 1
    call wasi_clock_time_get
    local.tee 2
    if
    local.get 2
    call vt_wasi_neg
    return
    end_if
    local.get 1
    i64.load 0
    local.set 3
    local.get 1
    local.get 3
    i64.const 1000000000
    i64.div_u
    i64.store 0
    local.get 1
    local.get 3
    i64.const 1000000000
    i64.rem_u
    i64.store 8
    i32.const 0
    end_function
FN vt_sys_getrandom (i32, i32) -> (i32)
    local.get 0
    local.get 1
    call wasi_random_get
    call vt_wasi_neg
    end_function
// vt_sys_open(dirfd, path, path_len, oflags, rights_lo) -> fd or -errno (opened fd is returned through the shadow stack)
FN vt_sys_open (i32, i32, i32, i32, i32) -> (i32)
    .local i32, i32, i32
    global.get __stack_pointer
    i32.const 16
    i32.sub
    local.tee 5
    global.set __stack_pointer
    local.get 0
    i32.const 1
    local.get 1
    local.get 2
    local.get 3
    local.get 4
    i64.extend_i32_u
    i64.const 0
    i32.const 0
    local.get 5
    call wasi_path_open
    local.set 6
    local.get 6
    if i32
    local.get 6
    call vt_wasi_neg
    else
    local.get 5
    i32.load 0
    end_if
    local.set 7
    local.get 5
    i32.const 16
    i32.add
    global.set __stack_pointer
    local.get 7
    end_function
#else
IMPORT host_write, HOSTMOD, vt_host_write, (i32, i32, i32) -> (i32)
IMPORT host_read, HOSTMOD, vt_host_read, (i32, i32, i32) -> (i32)
IMPORT host_exit, HOSTMOD, vt_host_exit, (i32) -> ()
IMPORT host_clock, HOSTMOD, vt_host_clock, (i32, i32) -> (i32)
IMPORT host_random, HOSTMOD, vt_host_random, (i32, i32) -> (i32)
FN vt_sys_write (i32, i32, i32) -> (i32)
    local.get 0
    local.get 1
    local.get 2
    call host_write
    end_function
FN vt_sys_read (i32, i32, i32) -> (i32)
    local.get 0
    local.get 1
    local.get 2
    call host_read
    end_function
FN vt_sys_exit (i32) -> ()
    local.get 0
    call host_exit
    end_function
FN vt_sys_clock_gettime (i32, i32) -> (i32)
    local.get 0
    local.get 1
    call host_clock
    end_function
FN vt_sys_getrandom (i32, i32) -> (i32)
    local.get 0
    local.get 1
    call host_random
    end_function
#endif
// futex over the atomics proposal: vt_sys_futex_wait(addr, expected, timeout_ns) -> 0 woken, 1 value differs, 2 timed out; vt_sys_futex_wake(addr, n) -> woken
FN vt_sys_futex_wait (i32, i32, i64) -> (i32)
    local.get 0
    local.get 1
    local.get 2
    memory.atomic.wait32 0
    end_function
FN vt_sys_futex_wake (i32, i32) -> (i32)
    local.get 0
    local.get 1
    memory.atomic.notify 0
    end_function
#endif

#ifdef UNIT_ABI
.tabletype __indirect_function_table, funcref
// vt_call_c(fn, a0..a3) : fn is a table index
FN vt_call_c (i32, i32, i32, i32, i32) -> (i32)
    local.get 1
    local.get 2
    local.get 3
    local.get 4
    local.get 0
    call_indirect __indirect_function_table, (i32, i32, i32, i32) -> (i32)
    end_function
// vt_call_closure(closure, a0, a1) : closure = { fn, env }; env is the first argument
FN vt_call_closure (i32, i32, i32) -> (i32)
    local.get 0
    i32.load 4
    local.get 1
    local.get 2
    local.get 0
    i32.load 0
    call_indirect __indirect_function_table, (i32, i32, i32) -> (i32)
    end_function
// vt_call_vtable(obj, slot, a0, a1) : obj -> vtable -> slot; obj is the first argument
FN vt_call_vtable (i32, i32, i32, i32) -> (i32)
    local.get 0
    local.get 2
    local.get 3
    local.get 0
    i32.load 0
    local.get 1
    i32.const 2
    i32.shl
    i32.add
    i32.load 0
    call_indirect __indirect_function_table, (i32, i32, i32) -> (i32)
    end_function
// vt_enter_vetra(fn, arg) -> fn(arg)
FN vt_enter_vetra (i32, i32) -> (i32)
    local.get 1
    local.get 0
    call_indirect __indirect_function_table, (i32) -> (i32)
    end_function
// Stack switching does not exist in core wasm: the context calls trap (see GAPS).
FN vt_ctx_make (i32, i32, i32) -> (i32)
    unreachable
    end_function
FN vt_ctx_save (i32) -> (i32)
    unreachable
    end_function
FN vt_ctx_restore (i32) -> (i32)
    unreachable
    end_function
FN vt_ctx_switch (i32, i32) -> (i32)
    unreachable
    end_function
#endif

#ifdef UNIT_TLS
.functype vt_mem_bump (i32) -> (i32)
// The thread block address lives in a mutable wasm global; every thread instance has its own copy. Slot 0 is the self pointer.
    .globaltype vt_tls_global, i32
    .globl vt_tls_global
    .section .globals.vt_tls_global, "", @
vt_tls_global:
FN vt_tls_base () -> (i32)
    global.get vt_tls_global
    end_function
FN vt_tls_set (i32) -> (i32)
    local.get 0
    global.set vt_tls_global
    i32.const 0
    end_function
FN vt_tls_init (i32) -> (i32)
    local.get 0
    local.get 0
    i32.store 0
    local.get 0
    global.set vt_tls_global
    i32.const 0
    end_function
FN vt_tls_addr (i32) -> (i32)
    global.get vt_tls_global
    local.get 0
    i32.const 2
    i32.shl
    i32.add
    end_function
FN vt_tls_get (i32) -> (i32)
    global.get vt_tls_global
    local.get 0
    i32.const 2
    i32.shl
    i32.add
    i32.load 0
    end_function
FN vt_tls_alloc_main () -> (i32)
    .local i32
    i32.const 4096
    call vt_mem_bump
    local.tee 0
    i32.eqz
    if
    i32.const -12
    return
    end_if
    local.get 0
    local.get 0
    i32.store 0
    local.get 0
    global.set vt_tls_global
    local.get 0
    end_function
#endif

#ifdef UNIT_ATOMICS
// wasm has native atomics on 8, 16, 32 and 64 bits (threads proposal): every primitive is one instruction plus sequential consistency.
.macro RMW name, ty, op
FN vt_atomic_\name (i32, \ty) -> (\ty)
    local.get 0
    local.get 1
    \ty\().atomic.rmw.\op 0
    end_function
.endm
.macro RMWN name, op, n
FN vt_atomic_\name (i32, i32) -> (i32)
    local.get 0
    local.get 1
    i32.atomic.rmw\n\().\op\()_u 0
    end_function
.endm
.irp w, 8, 16
RMWN fetch_add\w, add, \w
RMWN fetch_sub\w, sub, \w
RMWN fetch_and\w, and, \w
RMWN fetch_or\w, or, \w
RMWN fetch_xor\w, xor, \w
RMWN xchg\w, xchg, \w
FN vt_atomic_cas\w (i32, i32, i32) -> (i32)
    local.get 0
    local.get 1
    local.get 2
    i32.atomic.rmw\w\().cmpxchg_u 0
    end_function
FN vt_atomic_load\w (i32) -> (i32)
    local.get 0
    i32.atomic.load\w\()_u 0
    end_function
FN vt_atomic_store\w (i32, i32) -> ()
    local.get 0
    local.get 1
    i32.atomic.store\w 0
    end_function
.endr
RMW fetch_add32, i32, add
RMW fetch_sub32, i32, sub
RMW fetch_and32, i32, and
RMW fetch_or32, i32, or
RMW fetch_xor32, i32, xor
RMW xchg32, i32, xchg
RMW fetch_add64, i64, add
RMW fetch_sub64, i64, sub
RMW fetch_and64, i64, and
RMW fetch_or64, i64, or
RMW fetch_xor64, i64, xor
RMW xchg64, i64, xchg
FN vt_atomic_cas32 (i32, i32, i32) -> (i32)
    local.get 0
    local.get 1
    local.get 2
    i32.atomic.rmw.cmpxchg 0
    end_function
FN vt_atomic_cas64 (i32, i64, i64) -> (i64)
    local.get 0
    local.get 1
    local.get 2
    i64.atomic.rmw.cmpxchg 0
    end_function
.globl vt_atomic_cas_ptr
.set vt_atomic_cas_ptr, vt_atomic_cas32
FN vt_atomic_load32 (i32) -> (i32)
    local.get 0
    i32.atomic.load 0
    end_function
FN vt_atomic_load64 (i32) -> (i64)
    local.get 0
    i64.atomic.load 0
    end_function
FN vt_atomic_store32 (i32, i32) -> ()
    local.get 0
    local.get 1
    i32.atomic.store 0
    end_function
FN vt_atomic_store64 (i32, i64) -> ()
    local.get 0
    local.get 1
    i64.atomic.store 0
    end_function
.irp f, acquire, release, seq_cst, load, store
FN vt_fence_\f () -> ()
    atomic.fence
    end_function
.endr
FN vt_fence_relaxed () -> ()
    end_function
FN vt_cpu_pause () -> ()
    end_function
FN vt_has_cx16 () -> (i32)
    i32.const 0
    end_function
// vt_spin_lock(p) / vt_spin_trylock(p) -> 1 when taken / vt_spin_unlock(p)
FN vt_spin_lock (i32) -> ()
    loop
    local.get 0
    i32.const 0
    i32.const 1
    i32.atomic.rmw.cmpxchg 0
    br_if 0
    end_loop
    end_function
FN vt_spin_trylock (i32) -> (i32)
    local.get 0
    i32.const 0
    i32.const 1
    i32.atomic.rmw.cmpxchg 0
    i32.eqz
    end_function
FN vt_spin_unlock (i32) -> ()
    local.get 0
    i32.const 0
    i32.atomic.store 0
    end_function
#endif

#ifdef UNIT_JIT
// wasm code is never patched in place: generated code is a new module (bytes in linear memory) handed to the host for instantiation.
.functype vt_mem_bump (i32) -> (i32)
#ifdef WASM_BROWSER
IMPORT host_jit, HOSTMOD, vt_host_jit_instantiate, (i32, i32) -> (i32)
// vt_jit_instantiate(bytes, len) -> table index of the module's exported entry function, or -errno
FN vt_jit_instantiate (i32, i32) -> (i32)
    local.get 0
    local.get 1
    call host_jit
    end_function
#else
FN vt_jit_instantiate (i32, i32) -> (i32)
    i32.const -38
    end_function
#endif
FN vt_jit_alloc (i32) -> (i32)
    local.get 0
    call vt_mem_bump
    end_function
FN vt_jit_free (i32, i32) -> (i32)
    i32.const 0
    end_function
FN vt_jit_write_begin (i32, i32) -> (i32)
    i32.const 0
    end_function
FN vt_jit_write_end (i32, i32) -> (i32)
    i32.const 0
    end_function
FN vt_jit_icache_flush (i32, i32) -> (i32)
    i32.const 0
    end_function
// vt_jit_cache = { base, size, used, reserved } (four i32)
FN vt_jit_cache_init (i32, i32) -> (i32)
    local.get 0
    local.get 1
    call vt_mem_bump
    i32.store 0
    local.get 0
    local.get 1
    i32.store 4
    local.get 0
    i32.const 0
    i32.store 8
    local.get 0
    i32.load 0
    i32.eqz
    if
    i32.const -12
    return
    end_if
    i32.const 0
    end_function
FN vt_jit_cache_alloc (i32, i32) -> (i32)
    .local i32
    local.get 0
    i32.load 8
    local.tee 2
    local.get 1
    i32.add
    i32.const 15
    i32.add
    i32.const -16
    i32.and
    local.get 0
    i32.load 4
    i32.gt_u
    if
    i32.const 0
    return
    end_if
    local.get 0
    local.get 2
    local.get 1
    i32.add
    i32.const 15
    i32.add
    i32.const -16
    i32.and
    i32.store 8
    local.get 0
    i32.load 0
    local.get 2
    i32.add
    end_function
FN vt_jit_patch_literal (i32, i32) -> (i32)
    local.get 0
    local.get 1
    i32.store 0
    i32.const 0
    end_function
#endif

#ifdef UNIT_HEADER
// Module writer (TMPL_LEN = 8 + 2 + type + 2 + import + 4 + 5 + 21 + 13; the code size LEB sits 12 bytes and the body size LEB 6 bytes before the end). The template is a complete WebAssembly module whose code section has a zero-length body; vt_wasm_build copies it, patches the two padded
// 5-byte LEB128 sizes and appends the body. Function index 0 = host exit, 1 = host write (imports), 2 = _start; the exported memory has one page.
#ifdef WASM_WASI
#define IMPORT_MODULE "wasi_snapshot_preview1", 22
#define IMPORT_EXIT "proc_exit", 9
#define IMPORT_WRITE "fd_write", 8
#define TYPE_SECTION_SIZE 16
#define TMPL_LEN 141
#define TMPL_OFF_CODE 129
#define TMPL_OFF_BODY 135
#define IMPORT_SECTION_SIZE (1 + (1 + 22 + 1 + 9 + 2) + (1 + 22 + 1 + 8 + 2))
#else
#define IMPORT_MODULE "env", 3
#define IMPORT_EXIT "vt_host_exit", 12
#define IMPORT_WRITE "vt_host_write", 13
#define TYPE_SECTION_SIZE 15
#define TMPL_LEN 110
#define TMPL_OFF_CODE 98
#define TMPL_OFF_BODY 104
#define IMPORT_SECTION_SIZE (1 + (1 + 3 + 1 + 12 + 2) + (1 + 3 + 1 + 13 + 2))
#endif
.macro NAMEBYTES str, len
    .uleb128 \len
    .ascii "\str"
.endm
    .section .rodata.vt_wasm_tmpl, "", @
    .globl vt_wasm_tmpl
vt_wasm_tmpl:
    BYTES 0x00, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00
    // type section: (i32) -> (), (i32 i32 i32 i32) -> i32 or (i32 i32 i32) -> i32, () -> ()
    .int8 1
    .uleb128 TYPE_SECTION_SIZE
    .int8 3
    BYTES 0x60, 0x01, 0x7f, 0x00
#ifdef WASM_WASI
    BYTES 0x60, 0x04, 0x7f, 0x7f, 0x7f, 0x7f, 0x01, 0x7f
#else
    BYTES 0x60, 0x03, 0x7f, 0x7f, 0x7f, 0x01, 0x7f
#endif
    BYTES 0x60, 0x00, 0x00
    // import section
    .int8 2
    .uleb128 IMPORT_SECTION_SIZE
    .int8 2
    NAMEBYTES IMPORT_MODULE
    NAMEBYTES IMPORT_EXIT
    BYTES 0x00, 0x00
    NAMEBYTES IMPORT_MODULE
    NAMEBYTES IMPORT_WRITE
    BYTES 0x00, 0x01
    // function section (one function of type 2), memory section (1 page), export section
    BYTES 0x03, 0x02, 0x01, 0x02
    BYTES 0x05, 0x03, 0x01, 0x00, 0x01
    .int8 7
    .uleb128 19
    .int8 2
    NAMEBYTES "memory", 6
    BYTES 0x02, 0x00
    NAMEBYTES "_start", 6
    BYTES 0x00, 0x02
    // code section: id, size (5-byte LEB), count, body size (5-byte LEB), zero local declarations; the body follows
    .int8 10
    BYTES 0x80, 0x80, 0x80, 0x80, 0x00
    .int8 1
    BYTES 0x80, 0x80, 0x80, 0x80, 0x00
    .int8 0
    .size vt_wasm_tmpl, TMPL_LEN
// vt_wasm_leb5(ptr, value) : five-byte padded unsigned LEB128
FN vt_wasm_leb5 (i32, i32) -> ()
    local.get 0
    local.get 1
    i32.const 0
    i32.shr_u
    i32.const 127
    i32.and
    i32.const 128
    i32.or
    i32.store8 0
    local.get 0
    local.get 1
    i32.const 7
    i32.shr_u
    i32.const 127
    i32.and
    i32.const 128
    i32.or
    i32.store8 1
    local.get 0
    local.get 1
    i32.const 14
    i32.shr_u
    i32.const 127
    i32.and
    i32.const 128
    i32.or
    i32.store8 2
    local.get 0
    local.get 1
    i32.const 21
    i32.shr_u
    i32.const 127
    i32.and
    i32.const 128
    i32.or
    i32.store8 3
    local.get 0
    local.get 1
    i32.const 28
    i32.shr_u
    i32.store8 4
    end_function
// vt_wasm_build(out, body, body_len) -> total size : the body is the function body instructions including the final end opcode
FN vt_wasm_build (i32, i32, i32) -> (i32)
    .local i32
    i32.const TMPL_LEN
    local.set 3
    local.get 0
    i32.const vt_wasm_tmpl
    local.get 3
    memory.copy 0, 0
    local.get 0
    local.get 3
    i32.add
    local.get 1
    local.get 2
    memory.copy 0, 0
    local.get 0
    i32.const TMPL_OFF_CODE
    i32.add
    local.get 2
    i32.const 7
    i32.add
    call vt_wasm_leb5
    local.get 0
    i32.const TMPL_OFF_BODY
    i32.add
    local.get 2
    i32.const 1
    i32.add
    call vt_wasm_leb5
    local.get 3
    local.get 2
    i32.add
    end_function
#endif

#ifdef UNIT_SELFTEST
.globaltype __stack_pointer, i32
.functype vt_mem_bump (i32) -> (i32)
.functype vt_atomic_cas32 (i32, i32, i32) -> (i32)
.functype vt_atomic_fetch_add32 (i32, i32) -> (i32)
.functype vt_tls_init (i32) -> (i32)
.functype vt_tls_base () -> (i32)
.functype vt_wasm_build (i32, i32, i32) -> (i32)
.functype vt_sys_write (i32, i32, i32) -> (i32)
.functype vt_mem_fill (i32, i32, i32) -> ()
    .section .rodata.vt_banner, "", @
vt_banner:
    .ascii "vt selftest ok\n"
    .size vt_banner, 15
// vt_main(argc, argv, envp) -> 0 when every check passes, else the number of the failed check
FN vt_main (i32, i32, i32) -> (i32)
    .local i32
    i32.const 4096
    call vt_mem_bump
    local.tee 3
    i32.eqz
    if
    i32.const 1
    return
    end_if
    local.get 3
    i32.const 5
    i32.store 0
    local.get 3
    i32.const 5
    i32.const 7
    call vt_atomic_cas32
    i32.const 5
    i32.ne
    if
    i32.const 2
    return
    end_if
    local.get 3
    i32.const 2
    call vt_atomic_fetch_add32
    i32.const 7
    i32.ne
    if
    i32.const 3
    return
    end_if
    local.get 3
    i32.load 0
    i32.const 9
    i32.ne
    if
    i32.const 4
    return
    end_if
    local.get 3
    i32.const 512
    i32.add
    call vt_tls_init
    drop
    call vt_tls_base
    local.get 3
    i32.const 512
    i32.add
    i32.ne
    if
    i32.const 5
    return
    end_if
    local.get 3
    i32.const 1024
    i32.add
    i32.const 0
    i32.const 8
    call vt_mem_fill
    i32.const 1
    i32.const vt_banner
    i32.const 15
    call vt_sys_write
    drop
    i32.const 0
    end_function
#endif
