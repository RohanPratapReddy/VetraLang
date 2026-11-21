#!/bin/sh
# gen_wide.sh : (re)write the thin per-target files of the wide-family seed kits (riscv, loongarch, ppc64le, s390x, mips, sparcv9).
# Every file only sets the target flags, picks the units and includes the shared implementation in seed/targets/common. Deterministic.
# Usage: sh gen_wide.sh [SEED_TARGETS_DIR [README_DIR]]   (the README.md of every kit goes to README_DIR, default docs/.vetra/platform/vdk/seed/targets)
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/../../seed/targets}
RD=${2:-$HERE/../../../../../docs/.vetra/platform/vdk/seed/targets}
adir() {  # architecture id -> folder below seed/targets (families nest by architecture family)
    case $1 in riscv64) echo riscv/sixtyfour ;; riscv32) echo riscv/thirtytwo ;; mips64) echo mips/sixtyfour ;; mips32) echo mips/thirtytwo ;; *) echo "$1" ;; esac
}
mk() {  # arch os isa_file sysmap flags...
    arch=$1; os=$2; isa=$3; map=$4; shift 4
    d=$OUT/$(adir "$arch")/$os; mkdir -p "$d"
    {
        echo "// target.inc : flags of the $arch $os kit."
        for f in "$@"; do echo "#define $f 1"; done
    } > "$d/target.inc"
    unit() {  # file flag extra-lines
        {
            printf '// %s.s : %s %s kit.\n#include "target.inc"\n#define UNIT_%s 1\n' "$1" "$arch" "$os" "$2"
            [ -z "$3" ] || printf '.include "sysall.inc"\n#include "common/%s"\n' "$map"
            printf '#include "common/%s"\n#include "common/wide_portable.inc"\nFOOTER\n' "$isa"
        } > "$d/$1.s"
    }
    unit start START ""; unit syscalls SYSCALLS 1; unit abi ABI ""; unit tls TLS 1; unit atomics ATOMICS ""
    unit jit JIT 1; unit header HEADER ""; unit selftest SELFTEST ""
}
mk riscv64 linux   isa_riscv.inc sysmap_wide_linux_generic.inc ARCH_RISCV64 OS_LINUX OS_LINUXLIKE
mk riscv64 freebsd isa_riscv.inc sysmap_wide_freebsd.inc       ARCH_RISCV64 OS_FREEBSD OS_BSDSTYLE
mk riscv64 openbsd isa_riscv.inc sysmap_wide_openbsd.inc       ARCH_RISCV64 OS_OPENBSD OS_BSDSTYLE
mk riscv32 linux   isa_riscv.inc sysmap_wide_linux_generic.inc ARCH_RISCV32 OS_LINUX OS_LINUXLIKE
mk loongarch64 linux isa_loongarch64.inc sysmap_wide_linux_generic.inc ARCH_LOONGARCH64 OS_LINUX OS_LINUXLIKE
mk ppc64le linux   isa_ppc64le.inc sysmap_wide_linux_classic.inc ARCH_PPC64LE OS_LINUX OS_LINUXLIKE
mk ppc64le freebsd isa_ppc64le.inc sysmap_wide_freebsd.inc       ARCH_PPC64LE OS_FREEBSD OS_BSDSTYLE
mk s390x linux     isa_s390x.inc sysmap_wide_linux_classic.inc ARCH_S390X OS_LINUX OS_LINUXLIKE
mk mips64 linux    isa_mips.inc sysmap_wide_linux_classic.inc ARCH_MIPS64 OS_LINUX OS_LINUXLIKE
mk mips32 linux    isa_mips.inc sysmap_wide_linux_classic.inc ARCH_MIPS32 OS_LINUX OS_LINUXLIKE
mk sparcv9 linux   isa_sparcv9.inc sysmap_wide_linux_classic.inc ARCH_SPARCV9 OS_LINUX OS_LINUXLIKE
# wasm32: the same eight units, assembled from the WebAssembly text kit
mkw() {  # os flag
    os=$1; d=$OUT/wasm32/$os; mkdir -p "$d"
    { echo "// target.inc : flags of the wasm32 $os kit."; echo "#define $2 1"; } > "$d/target.inc"
    for u in start syscalls abi tls atomics jit header selftest; do
        U=$(echo $u | tr a-z A-Z)
        printf '// %s.s : wasm32 %s kit.\n#include "target.inc"\n#define UNIT_%s 1\n#include "common/wasm_kit.inc"\n' "$u" "$os" "$U" > "$d/$u.s"
    done
}
mkw wasi WASM_WASI
mkw browser WASM_BROWSER
# READMEs
readme() {  # arch os triple title abi-line gate-line
    arch=$1; os=$2; d=$RD/$(adir "$arch")/$os; mkdir -p "$d"
    cat > "$d/README.md" <<EOT
# $4 seed kit

Static, libc-free programs. Triple \`$3\`. Assembled through the C preprocessor (\`-x assembler-with-cpp\`); the shared code is written once against the instruction layer of the architecture.

## ABI and OS notes

- $5
- Syscalls: $6
- Entry: the kernel stack holds argc, argv, 0, envp, 0, auxv; \`_start\` passes its address to \`vt_start_common\`, which fills \`vt_state\`, calls \`vt_main(argc, argv, envp)\` and exits with its result.
- Atomics are exclusive-monitor or compare-and-swap loops with barriers; the instruction cache is made coherent by \`vt_jit_icache_flush\`; the container writer emits a one-segment ELF executable (\`vt_hdr_build\`).

## Verification

Assembled for the triple, symbol closure checked, golden instruction bytes and the container template (parsed with the LLVM object tools) compared in
\`tests/platform/vdk/seed/targets/run.sh\`. Nothing of this family executes on the build host (no emulator): the self test and the syscall layer are unrun. See \`GAPS.md\` in \`../..\`.

## Files

| File | Content |
| :--- | :--- |
| \`target.inc\` | flags of this kit |
| \`start.s\` | entry point, \`vt_state\`, argv / envp capture |
| \`syscalls.s\` | the OS layer: the \`vt_sys_*\` calls |
| \`abi.s\` | calling-convention trampolines, coroutine context switch |
| \`tls.s\` | thread pointer access, thread block |
| \`atomics.s\` | atomics, fences, spin locks |
| \`jit.s\` | code cache, write-then-execute switching, instruction-cache flush |
| \`header.s\` | ELF template and the writer routines |
| \`selftest.s\` | exit-code self test (\`vt selftest ok\`, status 0) |
| \`sysall.inc\` | generated: every system-call number of the platform that the reference tables list |
EOT
}
readme riscv64 linux riscv64-unknown-linux-gnu "riscv64 Linux" "Seed convention is the RISC-V psABI: args \`a0-a5\`, result \`a0\`, callee-saved \`s1-s3\` (\`s11\` carries \`vt_state\`); thread pointer \`tp\`." "\`ecall\`, \`a7\` = number, errors are \`-errno\`; the asm-generic table has no open: \`openat\` is used. Cache: \`fence.i\` plus the \`riscv_flush_icache\` call."
readme riscv64 freebsd riscv64-unknown-freebsd "riscv64 FreeBSD" "RISC-V psABI as above; ELF OSABI FreeBSD with the \`.note.tag\` note." "\`ecall\`, \`t0\` = number, \`t0 != 0\` marks an error with a positive errno in \`a0\` (folded to \`-errno\`)."
readme riscv64 openbsd riscv64-unknown-openbsd "riscv64 OpenBSD" "RISC-V psABI as above; \`.note.openbsd.ident\`." "\`ecall\` like FreeBSD (the register convention is flagged as reference in the tables); every syscall site is recorded in \`.openbsd.syscalls\`."
readme riscv32 linux riscv32-unknown-linux-gnu "riscv32 Linux" "RISC-V ilp32d psABI: 32-bit words, no 64-bit atomics (\`vt_atomic_*64\` absent)." "\`ecall\`, \`a7\` = number; only the 64-bit time calls exist (\`clock_gettime64\`, \`futex_time64\`)."
readme loongarch64 linux loongarch64-unknown-linux-gnu "loongarch64 Linux" "LP64D psABI: args \`\$a0-\$a5\`, callee-saved \`\$s0-\$s2\` (\`\$s8\` carries \`vt_state\`); thread pointer \`\$tp\`." "\`syscall 0\`, \`\$a7\` = number, errors are \`-errno\`. Cache: \`dbar 0\`, \`ibar 0\`."
readme ppc64le linux powerpc64le-unknown-linux-gnu "ppc64le Linux" "ELFv2: args \`r3-r8\`, result \`r3\`, callee-saved \`r14-r16\` (\`r31\` carries \`vt_state\`); thread pointer \`r13\`; the kit never uses the TOC (absolute addresses, static)." "\`sc\`, \`r0\` = number, \`CR0.SO\` marks an error with a positive errno in \`r3\` (folded to \`-errno\`)."
readme ppc64le freebsd powerpc64le-unknown-freebsd "ppc64le FreeBSD" "ELFv2 as above; \`.note.tag\`." "\`sc\` with the FreeBSD machine independent numbers (rows of the amd64 table), \`CR0.SO\` error flag."
readme s390x linux s390x-unknown-linux-gnu "s390x Linux" "Big endian. Seed convention: args \`%r2-%r7\` (six), result \`%r2\`, callee-saved \`%r10-%r13\`; \`%r7-%r9\` are scratch (differs from the C ABI, see GAPS)." "\`svc 0\`, \`%r1\` = number, errors are \`-errno\`; mmap passes a pointer to an argument block."
readme mips64 linux mips64-unknown-linux-gnuabi64 "mips64 Linux (n64, big endian)" "n64: args \`\$a0-\$a5\`, result \`\$v0\` (mirrored in \`\$a0\`), callee-saved \`\$s0-\$s2\` (\`\$s7\` carries \`vt_state\`); thread pointer through \`rdhwr \$29\` / \`set_thread_area\`." "\`syscall\`, \`\$v0\` = number, \`\$a3 != 0\` marks an error with a positive errno in \`\$v0\`. Cache: \`synci\` + \`jr.hb\`."
readme mips32 linux mipsel-unknown-linux-gnu "mips32 Linux (o32, little endian)" "o32: args \`\$a0-\$a3\`, arguments five and six travel in \`\$8 \$9\` (spilled to the stack slots the kernel reads); result \`\$v0\` mirrored in \`\$a0\`; no 64-bit atomics." "\`syscall\`, \`\$v0\` = number, \`\$a3 != 0\` error flag (positive errno in \`\$v0\`)."
readme sparcv9 linux sparcv9-unknown-linux-gnu "sparcv9 Linux" "Big endian, stack bias 2047. No register window is ever opened: args \`%o0-%o5\`, result \`%o0\`, \`%l0-%l3\` are spilled by ENTER/LEAVE; \`%g7\` is the thread pointer." "\`ta %xcc, 0x6d\`, \`%g1\` = number, carry set marks an error with a positive errno in \`%o0\`."
for os in wasi browser; do
    d=$RD/wasm32/$os; mkdir -p "$d"
    cat > "$d/README.md" <<EOT
# wasm32 $os seed kit

WebAssembly text assembly (llvm-mc syntax) assembled to relocatable wasm objects, triple \`wasm32-unknown-$( [ $os = wasi ] && echo wasi || echo unknown )\`, features \`atomics\` and \`bulk-memory\`.

## Notes

- Pointers and sizes are i32. \`vt_sys_*\` results are >= 0 or \`-errno\`. $( [ $os = wasi ] && echo "The OS layer imports WASI preview1 (\`fd_write\`, \`fd_read\`, \`fd_close\`, \`fd_seek\`, \`proc_exit\`, \`clock_time_get\`, \`random_get\`, \`path_open\`, \`args_get\`, \`environ_get\`)." || echo "The OS layer imports from the host module \`env\`: \`vt_host_write\`, \`vt_host_read\`, \`vt_host_exit\`, \`vt_host_clock\`, \`vt_host_random\`, \`vt_host_jit_instantiate\`." )
- Linear memory helpers: \`vt_mem_size\`, \`vt_mem_grow\`, \`vt_mem_copy\`, \`vt_mem_fill\`, \`vt_mem_bump\` (heap from \`__heap_base\`).
- Atomics are native wasm instructions on 8, 16, 32 and 64 bits; the futex is \`memory.atomic.wait32\` / \`notify\`. The thread block address lives in a mutable global.
- No stack switching: the \`vt_ctx_*\` calls trap. JIT code is a new module instantiated by the host (\`vt_jit_instantiate\`); instruction-cache calls are no-ops.
- \`header.s\` is the module writer: \`vt_wasm_tmpl\` is a complete module (types, imports, function, memory, exports, code section header with padded 5-byte sizes) and \`vt_wasm_build(out, body, body_len)\` patches and appends a function body.

## Verification

Assembled, disassembled, template parsed with the LLVM object tools and (when Node.js is present) validated, instantiated and run: see \`tests/platform/vdk/seed/targets/run.sh\`. The objects are relocatable: linking them into a module needs a wasm linker that is not available here. See \`GAPS.md\` in \`../..\`.
EOT
done
