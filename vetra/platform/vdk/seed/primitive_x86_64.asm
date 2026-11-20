# =============================================================================
# primitive_x86_64.asm : Vetra primitive host compiler (x86-64, Linux), GNU as, Intel syntax
# One translation unit made of .include parts (design decision D-2).
#   as --64 -defsym LINUX=1 [-defsym RELEASE=1] [-defsym SELFTEST=1] -I src -o primitive.o primitive_x86_64.asm
#   ld -static -nostdlib -z noexecstack --build-id=none -e _start -o primitive_x86_64 primitive.o
# =============================================================================
.intel_syntax noprefix
.include "definitions.inc"
.include "entry.inc"
.include "syscalls.inc"
.include "diagnostics.inc"
.include "arena.inc"
.include "strings.inc"
.include "hash.inc"
.include "lexer.inc"
.include "symbols.inc"
.include "emitter.inc"
.include "encoder_tables.inc"
.include "encoder.inc"
.include "emitter_forms_data.inc"
.include "emitter_forms.inc"
.include "encoder_driver.inc"
.include "expressions.inc"
.include "statements.inc"
.include "declarations.inc"
.include "intrinsics.inc"
.include "elf_writer.inc"
.include "output.inc"
.ifndef RELEASE
.include "debug_dump.inc"
.endif
.ifdef SELFTEST
.include "selftest.inc"
.endif

.bss
.balign 4096
.globl STATE
STATE:  .skip ST_SIZE
