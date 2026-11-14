# =============================================================================
# stage0_x86_64.asm : Vetra Stage-0 host compiler (x86-64, Linux), GNU as, Intel syntax
# One translation unit made of .include parts (plan decision D-2).
#   as --64 -defsym LINUX=1 [-defsym RELEASE=1] [-defsym SELFTEST=1] -I src -o stage0.o stage0_x86_64.asm
#   ld -static -nostdlib -z noexecstack --build-id=none -e _start -o stage0_x86_64 stage0.o
# =============================================================================
.intel_syntax noprefix
.include "00_defs.inc"
.include "01_start.inc"
.include "02_sys.inc"
.include "03_errors.inc"
.include "04_arena.inc"
.include "05_strings.inc"
.include "06_hash.inc"
.include "07_lexer.inc"
.include "08_symtab.inc"
.include "09_emit.inc"
.include "10_expr.inc"
.include "11_stmt.inc"
.include "12_decl.inc"
.include "13_intrinsics.inc"
.include "14_elf.inc"
.include "15_out.inc"
.ifndef RELEASE
.include "16_dump.inc"
.endif
.ifdef SELFTEST
.include "17_selftest.inc"
.endif

.bss
.balign 4096
.globl S0
S0:  .skip S0_SIZE
