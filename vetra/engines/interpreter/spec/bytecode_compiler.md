# The Vetra-0 to bytecode compiler

`vmtool compile src.vtra -o out.vmar` and `vmtool exec src.vtra [args]` (compile, verify, run). The sources are `src/bytecode_emit.vtra` (buffers, labels, constant pool, per-function tables), `src/tree_to_bytecode.vtra` (the tree walker) and `src/bytecode_compiler.vtra` (driver and container assembly). The front end is the bootstrap compiler's, unchanged (`bootstrap/src/compiler`: lexer, pre-scan, check-while-parse parser, attribution; the roots are in `src/frontend_order.txt`, the REQUIRES headers add the rest, `src/front_stubs.vtra` answers the back end hooks): a program is accepted or rejected exactly as the primitive compiler does, with the same tag, line and message, exit status 1 and one line on standard error. The walker is another consumer of the checked function tree, next to `tree_emitter` (the x86-64 walker).

## Register layout

Slot k of the tree is register vk (parameters first, in order, then each `$var`, never reused). Expression temporaries are the registers above the slots, used as a stack. An expression is generated into a destination register; the last instruction of a binary operator, unary operator, load or intrinsic writes it after all operands were read, so `x <- x + f(x)` targets the variable directly and a pointer taken with `addr_of` sees the same values as in the native program. Calls and system calls use the temporary at the top of the stack as their window, so the result lands where it is wanted. A variable on the left of an operator is used in place only when the right operand cannot change it (no call, system call or store). Frames have at most 255 registers: an expression needing more is `[ERR_BOOT_002] expression too deep for the register file of the bytecode` (the primitive compiler has no such limit; WIDE is not used).

## Construct map

| Source | Code |
| :-- | :-- |
| literal | `LOAD_ZERO`, `LOAD_IMM` (16 bit signed), else `LOAD_CONST` (shared i64 constants) |
| string literal | `LOAD_CONST` of a string constant (DATA, NUL terminated, one entry per literal) |
| `$buf` name | `LOAD_GLOBAL g0` (one global: the whole buffer segment, offsets as the primitive compiler lays them out) plus `ADD_IMM_I64` or an add of a constant |
| `+ - * & \| ^` | `ADD_I64 SUB_I64 MUL_I64 AND_I64 OR_I64 XOR_I64`; `x + k`, `x - k` with k in the signed 8-bit range use `ADD_IMM_I64` |
| `//`, `%` | signed: `FLOORDIV_I64`, `FLOORMOD_I64`; otherwise `UDIV_I64`, `UREM_I64` (traps: zero divisor, `INT64_MIN` by -1 when signed: "arithmetic") |
| `<&s`, `>&s` | `SHL`; `SAR` when the left operand is int64 or a literal, else `SHR` |
| relations | `CMP_EQ/NE/LT/LE_I64` signed, `CMP_ULT/ULE_I64` unsigned; `>` and `>=` swap the operands |
| `- ~ !` | `NEG_I64 NOT_I64 LNOT` |
| `&&`, `\|\|` | in a condition: fused branches; as a value: branches materialising 0 or 1 |
| conditions | `CMP_LT/LE/EQ/NE/ULT_I64_JMP` fused compare and branch (swapped or inverted as needed), else compare plus `JMP_COND/JMP_NCOND` |
| `$while` | rotated: `JMP` to the test, loop head `OSR_ENTRY` (the back-edge target), body, test at the bottom branching back |
| narrowing | `uint8`: `EXT_I64 kind 3`; `bool`: two `LNOT`; at initialisers, assignments, field stores, returns and parameter prologues |
| `s.f` | `LOAD_MEM`/`STORE_MEM` with the field index (above 255: `LOAD_X`/`STORE_X` kind 6) |
| `load_u8`, `store_u8` | `LOAD_X`/`STORE_X` kind 0; `load_i64`, `store_i64`: `LOAD_MEM`/`STORE_MEM` index 0; a store's value is its pointer |
| `addr_of(x)` | `LEA_REG` (the function gets the ADDR_TAKEN_REGS flag) |
| call | arguments left to right into the window, `CALL_DIRECT f` (function index = definition order); a void callee used as a value is followed by `LOAD_ZERO` |
| `$sys_*` | `CALL_NATIVE` with the descriptor of native 0 open, 1 read, 2 write, 3 close, 4 mmap, 5 exit |
| `$ret` | `RET v`; every function starts with `SAFEPOINT`; a void function ends with `RET` |

Run-time behaviour equal to the primitive compiler's programs: exit status is the low 8 bits of `main`'s result (a void `main` exits 0), arguments arrive as `(argc, argv)` with `argv[0]` the source path (`--argv0` overrides it), division traps print `vetra: runtime trap (arithmetic)` and exit 1. Differences that cannot be avoided: addresses are guest addresses (not host addresses), a wild pointer traps (`memory` or `native`) instead of crashing, `mmap` returns page-aligned blocks of the guest arena.

## Container

CODE, CONSTS, FUNCS, REFMAP (a record at every call, native call, SAFEPOINT, OSR_ENTRY and back edge, all-zero bitmaps), OSRMAP (one record per loop: the variables in scope, kind i64; none in unreachable code), LINES (statement lines, header flag HAS_DEBUG; `--no-debug` leaves them out), STRTAB, DATA, GLOBALS, META. Conditional branches whose 16-bit offset does not reach make the function compile again in far mode. The image is deterministic: no path, time or address enters it.

## Diagnostics beyond the front end

`ERR_BOOT_002` with: expression too deep for the register file of the bytecode; function needs more than 255 registers for the bytecode; function too large for the bytecode (1,048,576 words); constant pool full (65,536 entries); and the table-full messages for labels, branches, safepoints, line rows, variables, loops of one function.
