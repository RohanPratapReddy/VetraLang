# Reference tables (pbc/shared/reference)

Conversion tables from the operations of VBF and DCVBF to the instructions of a target. They are the fallback of the lowering: when a back end has no
lowering for an operation, the row of the target is consulted; when there is no row either, the build stops with an error that names the operation and
the target (it never guesses).

## File format ("VREFTBL", major 1)
* One file per target, `<target>.vref`, mapped read-only. A 96-byte header (magic, major, chunk size, counts, offsets, a 32-byte digest slot filled by `ref_seal`).
* The file is cut in chunks (4096 bytes by default). The index is a number of pages of one chunk each; a slot is 8 bytes (a 32-bit tag and the offset of the entry).
  A page is chosen by the hash, the slot by the tag, and probing stays inside the page; a page is never more than three quarters full.
* A lookup touches one index page, one entry chunk and one value chunk, so a table is never loaded whole. Entries and values never cross a chunk boundary
  (values shorter than a chunk). Equal values are stored once.
* An alias is an entry whose value is another key (followed at most eight steps; cycles and dangling aliases are refused when the table is finished).
  Aliases are used where two operations lower to the same text (for example `op/zext/32` and `op/mov/32` on x86_64) and where one system serves another
  (Android on Linux, iOS on macOS).

## Rows
Key: `op/<name>/<bits|type>`; GPU: `op/s|v|mem|xlane|grad|mat|sync|id/...`; system: `<os>/syscall/<name>`, `<os>/function/<name>`; facts: `…@clobber`, `…@regs`, `abi/…`, `…@word`.
Value: form (asm, bytes, syscall, fact, source), operand count, flags, text. Placeholders: `{d}` destination, `{a} {b} {c}` sources, `{t} {u} {v}` scratch,
`{m}` memory, `{i}` immediate, `{l}` label, `{f}` function, `{p}` predicate, `{u} {v} {w}` more scratch, `{l2}` the second label of a branch, `{T} {B} {glsl}` type and import ids of SPIR-V. Flags (bit values: commutative 1, sets flags 2, may trap 4, memory 8, side effect 16, vector 32, scalar 64, matrix 128, float 256, warp wide 512, unverified 1024, clobbers 2048, needs scratch 4096, optional 8192, name confirmed 16384): commutative, sets flags, may trap, memory, side effect, vector, scalar, matrix, float,
warp wide, unverified, clobbers, needs scratch, optional.

## Targets and how far each is checked
| target | rows | check |
|---|---|---|
| x86_64, x86_32, arm64, arm32, riscv64, riscv32, powerpc32 | integer, float, memory, control, facts | every asm row assembled with clang for the target; x86_64 rows also run natively against the meaning of each operation |
| amdgcn (gfx90a), amdgcn_rdna (gfx1100) | scalar and vector, memory, wave, matrix, derivatives | every asm row assembled with clang |
| ptx | integer, float, memory, threads, matrix, derivatives | unverified (no assembler); 166 rows have flag 16384: every instruction name was found in the PTX of LLVM's NVPTX back end (`crosscheck_ptx.py`); operands unchecked |
| spirv | scalar, vector, matrix, derivatives, subgroup | unverified (no assembler); `@word` rows give opcode and word count; 65 rows have flag 16384: opcode and word count found in SPIR-V binaries of LLVM's back end (`crosscheck_spirv.py`) |
| sys_linux_x86_64, sys_linux_x86_32, sys_linux_generic (arm64, riscv64), sys_linux_riscv32 | system call numbers (Android as aliases) | read from the kernel headers |
| sys_linux_arm32, sys_freebsd, sys_netbsd, sys_openbsd | system call numbers | FreeBSD, NetBSD and OpenBSD from the `sys/kern/syscalls.master` of each system (checked by `crosscheck_bsd.py`; the OpenBSD numbers equal those of `compile/machine/os/openbsd.vtra`); arm32 from golang.org/x/sys (also equals the libc crate) |
| sys_apple, sys_windows | libSystem / library function names | unverified |
| hexagon (scalar, v68 and later), wasm32 (stack machine: locals are the registers) | integer, memory, float (hexagon single precision and double add/subtract; wasm32 all) | every row assembled with clang, types of the stack checked by the wasm assembler; no rows for what the chip lacks (hexagon: divide, remainder, square root, float divide, double multiply; wasm32: jumps, branches, calls) |
| thumb (Cortex-M3/M4/M7/M33), mips32, m68k, sparc, loongarch64, xtensa | integer, memory, control; float on thumb, mips32 and loongarch64 | every asm row assembled with clang (xtensa with the options mul32, div32, sext, density and exception) |
| msp430, avr | word rows, carry rows, branch rows (no variable shifts, no divide: no row, an error) | every asm row assembled with clang |
| lang_c, lang_llvm, lang_rust, lang_java | integer and float operations as source text | the integer rows (41,104 results) and float rows (624) compiled and run with clang, rustc, javac and java, compared with the documented meaning; the memory, extension and branch rows are unverified |

Facts only (no instruction rows, all flagged unverified; from the descriptors of `machine_description`): arc, c2000, maxq, mcs51, pic10, pic16, pic18, pic24, pru, rx, sh4, stm8, tricore (`data/described.vtra`; keys `abi/word_bits`, `abi/pointer_bits`, `abi/big_endian`, `abi/float_level`, `abi/comment_prefix`, `abi/data_word_directive`, `abi/register/*`, `abi/mnemonic/*`); an emulator run of the non-host rows. The fallback is wired into the riscv32 back end for floating point (`riscv32/assembly/float.vtra`); `pbc tables fallback` is the same lookup by hand.

## Caveats
* x86 shifts take the count modulo the width and PTX clamps it; VBF's definition is not the hardware's, so the lowering masks the count where they differ.
* Integer division by zero traps on x86 and does not on arm and riscv.
* Rows marked unverified must not be trusted for correctness until an assembler or emulator has run them.

## Tools
`pbc tables build <folder>`, `pbc tables dump <file>`, `pbc tables get <file> <key>`, `pbc tables fallback <folder> <target> <key>` (the last is the lookup a lowering uses when
it has no lowering of its own: it gives the row, its flags and whether it is unverified, or an error that names the operation and the target, exit 1).
Tests: `tests/vdk/tools/pbc/reference/run.sh <pbc> <scratch>` builds all tables with pbc and runs every check; `tables.vtra` tests the file format itself.
