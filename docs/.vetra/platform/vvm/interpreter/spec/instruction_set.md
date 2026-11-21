# Instruction set, revision 1

The single source is `isa.tbl` in this folder (columns documented in its header). Everything else (`isa_tables.vtra`, `dispatch_tree.vtra`, `opcodes.tbl`, the doc-drift test) is generated from or checked against it. Rows marked `D` keep the opcode byte and mnemonic assigned by `docs/engines/interpreter-engine.md` section 19.2 (87 byte/mnemonic pairs are checked mechanically by `tests/platform/vvm/interpreter/tables`); rows marked `P` fill slots the document leaves open and are pending ratification as revision 1.

## Words and formats

All words are 32-bit little endian; bits 31..24 are the opcode.

| Format | Fields | Notes |
| :-- | :-- | :-- |
| ABC | `A[23:16] B[15:8] C[7:0]` | registers or immediates |
| ABx | `A[23:16] Bx[15:0]` | `Bx` unsigned (constant index, trap reason, loop id) or signed (`LOAD_IMM`, short branches, in words) |
| Ax | `Ax[23:0]` | signed jump offset in words, or the function index of `CALL_DIRECT` |
| NONE | no operands | the low 24 bits must be zero |

Extension words follow the base word in a fixed order: `X32` (raw 32 bits: signed byte offset of `LOAD_X`/`STORE_X`, branch offset of the fused compare-and-branch opcodes, inline-cache index of `LOAD_GLOBAL`, `0xFFFFFFFF` = none), then `XCALL` (`[31:16]` call window base W, `[15:8]` nret 0..2, `[7:0]` flags, zero in this profile). Branch offsets count words from the word after the whole instruction (extension words and WIDE words included) and must land on an instruction start.

**WIDE.** The word `0xFF000000` prefixes a widenable (ABC or ABx) instruction: `[WIDE][instruction word][XHI][remaining extension words]`, with `XHI = hiA | hiB<<8 | hiC<<16` (top byte zero). Register fields become 16 bits; a high byte is allowed only for a field that is a register (for ABx only `A`). The sequence is `W + 2` words long. A function that uses WIDE must carry the `USES_WIDE` flag. In a WIDE function the last register (`nregs - 1`) is the scratch register and may not be written; without WIDE a frame has at most 255 registers (`v255` does not exist). The "no register" value of an optional operand is `0xFF`, or `0xFFFF` when widened.

## Registers, frames, stacks, calls

Registers are untagged 64-bit slots. The register stack is a contiguous region at the top of the guest arena (so the address of a register slot, `LEA_REG`, is a valid guest address); frames never move. Deviation from the design text: one segment, not a chain of 64 KiB segments, so a call never copies arguments; exhaustion is the stack trap. The control stack is an array of 64-byte `FrameRec` records outside the arena:

| Offset | Field |
| --: | :-- |
| 0 | `ret_pc` host address of the word after the call (0 = entry frame) |
| 8 | `code` address of the function's FUNCS entry |
| 16 | `caller_base` arena offset of the caller's register base |
| 24 | `defer_head` (0, unused in this profile) |
| 32 | `refmap` (0, unused) |
| 40 | `fn_id` (u32), `nregs` (u16 at 44), `argc` (u8 at 46), `nret` (u8 at 47) |
| 48 | invocation counter (u32, unused), flags (u32 at 52: bit 0 CHECKED) |
| 56 | `handler_head` (-1) |

**Call windows.** `CALL_DIRECT f` with `XCALL{W, nret}`: the callee's `v0` is the caller's register `W` (zero copy). A call clobbers every register at and above `W`: afterwards `W .. W+nret-1` hold the results and the rest are undefined (the verifier enforces this), so values that must survive a call live below `W`. `RET A, B` moves `vA` to the callee's `v0` and `vB` to `v1` (`A`/`B` = none for fewer results), pops the frame and resumes at `ret_pc`; returning from the entry frame halts with the low 8 bits of `vA` as exit status. `CALL_NATIVE` uses the same window for its arguments and result. Limits: `--max-frames` (default 1,000,000) and the register stack size (default 32 MiB inside a 128 MiB arena) end in the stack trap.

**Guest memory.** A guest address is `arena offset + 0x1000`; offsets `[0, rodata)` hold the DATA image (read-only: stores trap), then the globals (16-byte aligned), then the heap (a bump allocator behind the `mmap` native), then the register stack. Every access is checked with one unsigned compare, which also rejects the null page. `LOAD_MEM`/`STORE_MEM` use `[base + C*8]`.

**Natives** (`CALL_NATIVE`, constant of kind 11): 0 `open(path, flags, mode)`, 1 `read(fd, buf, n)`, 2 `write(fd, buf, n)`, 3 `close(fd)`, 4 `mmap(len)` (guest bump allocation, -22 for `len <= 0`, -12 when exhausted), 5 `exit(code)`. Capability classes: files 1 (ids 0-3), memory 2 (id 4), exit 3 (id 5). A bad pointer or range is a native trap.

## Traps

| Code | Name | Raised by | Message `vetra: runtime trap (...)` |
| :-: | :-- | :-- | :-- |
| 1 | div0 | `FLOORDIV FLOORMOD UDIV UREM` with a zero divisor | arithmetic |
| 2 | overflow | `INT64_MIN` floor-divided or reduced by -1 | arithmetic |
| 3 | illegal | `ILLEGAL`, a reserved word reached after load | illegal |
| 4 | stack_corrupt | return with no frame | stack |
| 5 | shift_range | shifts in a CHECKED function with a count outside 0..63 | arithmetic |
| 6 | oob | guest access outside the arena, store into read-only data | memory |
| 7 | unreachable | `DEOPT` | unreachable |
| 8 | type | reserved | type |
| 9 | stack_depth | frame or register stack exhausted | stack |
| 10 | native | bad native pointer, range or capability | native |
| 11 | fuel | `--max-steps` reached (an addition; refused before the instruction runs) | fuel |

`TRAP n` raises reason `n` (1..11). The exit status after any trap is 1; `--diag` adds `  trap=<name> fn=<function> pc=<word> op=<MNEMONIC> step=<n>[ line=<n>]`.

## Opcode table (generated from isa.tbl)

`Pr`: P0 integer profile (implemented), P1 objects, P2 runtime constructs, PF floating point, INT internal only (never legal in a container). Reserved: every byte not listed. Roles are the A, B, C columns of `isa.tbl`.

| Byte | Mnemonic | Format | Words | Pr | Src | A B C | Flow |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: |
| 00 | NOP | NONE | 1 | P0 | D | --- | N |
| 01 | LOAD_IMM | ABx | 1 | P0 | D | DI- | N |
| 02 | LOAD_MEM | ABC | 1 | P0 | D | DSI | N |
| 03 | STORE_MEM | ABC | 1 | P0 | D | SSI | N |
| 04 | LOAD_CONST | ABx | 1 | P0 | D | DK- | N |
| 05 | MOVE | ABC | 1 | P0 | D | DSI | N |
| 06 | LOAD_LOCAL_CAPTURE | ABC | 1 | P1 | D | ??? | N |
| 07 | STORE_LOCAL_CAPTURE | ABC | 1 | P1 | D | ??? | N |
| 08 | LOAD_GLOBAL | ABx+X32 | 2 | P0 | D | DG- | N |
| 09 | STORE_GLOBAL | ABx | 1 | P1 | D | ??? | N |
| 0A | LOAD_ZERO | ABC | 1 | P0 | D | D-- | N |
| 0B | LOAD_X | ABC+X32 | 2 | P0 | P | DSI | N |
| 0C | STORE_X | ABC+X32 | 2 | P0 | P | SSI | N |
| 0D | LEA_REG | ABx | 1 | P0 | P | DR- | N |
| 10 | ADD_I64 | ABC | 1 | P0 | D | DSS | N |
| 11 | MUL_F64 | ABC | 1 | PF | D | ??? | N |
| 12 | SUB_I64 | ABC | 1 | P0 | D | DSS | N |
| 13 | MUL_I64 | ABC | 1 | P0 | D | DSS | N |
| 14 | DIV_I64 | ABC | 1 | P1 | D | ??? | N |
| 15 | REM_I64 | ABC | 1 | P1 | D | ??? | N |
| 16 | FLOORDIV_I64 | ABC | 1 | P0 | D | DSS | N |
| 17 | ADD_I64_CHK | ABC | 1 | P1 | D | ??? | N |
| 18 | SUB_I64_CHK | ABC | 1 | P1 | D | ??? | N |
| 19 | MUL_I64_CHK | ABC | 1 | P1 | D | ??? | N |
| 1A | ADD_F64 | ABC | 1 | PF | D | ??? | N |
| 1B | SUB_F64 | ABC | 1 | PF | D | ??? | N |
| 1C | DIV_F64 | ABC | 1 | PF | D | ??? | N |
| 1D | AND_I64 | ABC | 1 | P0 | D | DSS | N |
| 1E | OR_I64 | ABC | 1 | P0 | D | DSS | N |
| 1F | XOR_I64 | ABC | 1 | P0 | D | DSS | N |
| 20 | JMP_COND | ABx | 1 | P0 | D | SI- | C |
| 21 | JMP_NCOND | ABx | 1 | P0 | D | SI- | C |
| 22 | JMP | Ax | 1 | P0 | D | --- | J |
| 23 | SWITCH_TABLE | ABx | 1 | P1 | D | ??? | S |
| 24 | CMP_LT_I64_JMP | ABC+X32 | 2 | P0 | D | SSX | F |
| 25 | CMP_LE_I64_JMP | ABC+X32 | 2 | P0 | P | SSX | F |
| 26 | CMP_EQ_I64_JMP | ABC+X32 | 2 | P0 | P | SSX | F |
| 27 | CMP_NE_I64_JMP | ABC+X32 | 2 | P0 | P | SSX | F |
| 28 | CMP_ULT_I64_JMP | ABC+X32 | 2 | P0 | P | SSX | F |
| 29 | TRAP | ABx | 1 | P0 | P | -T- | T |
| 30 | CALL_DIRECT | Ax+XCALL | 2 | P0 | D | --- | K |
| 31 | CALL_INDIR | ABC+X32+XCALL | 3 | P1 | D | ??? | N |
| 32 | CALL_NATIVE | ABx+XCALL | 2 | P0 | D | -K- | V |
| 33 | TAILCALL | Ax+XCALL | 2 | P1 | D | ??? | N |
| 34 | RET | ABC | 1 | P0 | D | VV- | R |
| 35 | CLOSURE_NEW | ABx+X32 | 2 | P1 | D | ??? | N |
| 36 | CALL_METHOD | ABC+X32+XCALL | 3 | P1 | D | ??? | N |
| 38 | DEFER_PUSH | ABx | 1 | P1 | P | ??? | N |
| 3A | PANIC | ABx | 1 | P1 | P | ??? | N |
| 40 | STMAC_SWAP | ABC | 1 | P2 | D | ??? | N |
| 41 | STMAC_TRIGGER | ABC | 1 | P2 | D | ??? | N |
| 42 | STMAC_READ | ABC | 1 | P2 | D | ??? | N |
| 50 | TC_ROUTE | ABC | 1 | P2 | D | ??? | N |
| 51 | SPAWN_RTN | ABx+XCALL | 2 | P2 | D | ??? | N |
| 52 | CHAN_SEND | ABC | 1 | P2 | D | ??? | N |
| 53 | CHAN_RECV | ABC | 1 | P2 | D | ??? | N |
| 54 | SELECT_POLL | ABx | 1 | P2 | D | ??? | N |
| 55 | YIELD | NONE | 1 | P2 | D | ??? | N |
| 56 | AWAIT | ABC | 1 | P2 | D | ??? | N |
| 57 | ACK | ABC | 1 | P2 | D | ??? | N |
| 58 | INTR_RAISE | ABx | 1 | P2 | D | ??? | N |
| 59 | CHAN_NEW | ABC | 1 | P2 | P | ??? | N |
| 5A | CHAN_CLOSE | ABC | 1 | P2 | P | ??? | N |
| 60 | PIPE_PUSH | ABC | 1 | P2 | D | ??? | N |
| 61 | PIPE_LATCH | ABC | 1 | P2 | D | ??? | N |
| 62 | PIPE_FLUSH | ABC | 1 | P2 | D | ??? | N |
| 70 | VALLOC | ABC | 1 | P2 | D | ??? | N |
| 71 | VDEALLOC | ABC | 1 | P2 | D | ??? | N |
| 72 | ALLOC | ABC | 1 | P1 | D | ??? | N |
| 73 | DEALLOC | ABC | 1 | P1 | D | ??? | N |
| 74 | CALLOC | ABC | 1 | P1 | D | ??? | N |
| 75 | TIER_HINT | ABC | 1 | P1 | D | ??? | N |
| 80 | CMP_EQ_I64 | ABC | 1 | P0 | D | DSS | N |
| 81 | CMP_LT_I64 | ABC | 1 | P0 | D | DSS | N |
| 82 | CMP_LE_I64 | ABC | 1 | P0 | D | DSS | N |
| 83 | CMP_EQ_F64 | ABC | 1 | PF | D | ??? | N |
| 84 | CMP_LT_F64 | ABC | 1 | PF | D | ??? | N |
| 85 | SHL | ABC | 1 | P0 | D | DSS | N |
| 86 | SHR | ABC | 1 | P0 | D | DSS | N |
| 87 | SAR | ABC | 1 | P0 | D | DSS | N |
| 88 | ROTL | ABC | 1 | P0 | D | DSS | N |
| 89 | CVT_I64_F64 | ABC | 1 | PF | D | ??? | N |
| 8A | CVT_F64_I64 | ABC | 1 | PF | P | ??? | N |
| 8B | CVT_F64_F32 | ABC | 1 | PF | P | ??? | N |
| 8C | CVT_F32_F64 | ABC | 1 | PF | P | ??? | N |
| 8D | CMP_NE_I64 | ABC | 1 | P0 | P | DSS | N |
| 8E | CMP_ULT_I64 | ABC | 1 | P0 | P | DSS | N |
| 8F | CMP_ULE_I64 | ABC | 1 | P0 | P | DSS | N |
| 90 | TENSOR_GEMM | ABC | 1 | P2 | D | ??? | N |
| 91 | VEC_ADD_F32X8 | ABC | 1 | P2 | D | ??? | N |
| 92 | POLY_DIV | ABC | 1 | P2 | D | ??? | N |
| 93 | VEC_FMA_F32X8 | ABC | 1 | P2 | P | ??? | N |
| A0 | ATOMIC_LOAD | ABC | 1 | P2 | D | ??? | N |
| A1 | ATOMIC_STORE | ABC | 1 | P2 | P | ??? | N |
| A2 | ATOMIC_CAS | ABC | 1 | P2 | P | ??? | N |
| A3 | ATOMIC_FETCH_ADD | ABC | 1 | P2 | P | ??? | N |
| A4 | FENCE | ABC | 1 | P2 | P | ??? | N |
| B0 | SAFEPOINT | NONE | 1 | P0 | D | --- | M |
| B1 | GUARD_TYPE | ABx | 1 | P1 | D | ??? | N |
| B2 | GUARD_RANGE | ABC | 1 | P1 | D | ??? | N |
| B3 | GUARD_SHAPE | ABC | 1 | P1 | D | ??? | N |
| B4 | GUARD_NONNULL | ABC | 1 | P1 | D | ??? | N |
| B5 | OSR_ENTRY | ABx | 1 | P0 | D | -L- | M |
| B6 | DEOPT | ABx | 1 | P0 | D | -T- | T |
| B7 | BKPT | NONE | 1 | INT | P | --- | N |
| C0 | GETFIELD | ABC+X32 | 2 | P1 | D | ??? | N |
| C1 | SETFIELD | ABC+X32 | 2 | P1 | D | ??? | N |
| C2 | NEW_STRUCT | ABx | 1 | P1 | D | ??? | N |
| C3 | NEW_CLS | ABx+XCALL | 2 | P1 | D | ??? | N |
| D0 | GETFIELD_MONO_SLOT | ABC+X32 | 2 | INT | D | ??? | N |
| D1 | SETFIELD_MONO_SLOT | ABC+X32 | 2 | INT | D | ??? | N |
| D2 | LOAD_GLOBAL_CONST | ABx+X32 | 2 | INT | D | ??? | N |
| D3 | LOAD_MEM_ADD_I64 | ABC | 1 | INT | D | ??? | N |
| D4 | LOAD_CONST_MUL_F64 | ABC | 1 | INT | D | ??? | N |
| D5 | MOVE_RET | ABC | 1 | INT | D | ??? | N |
| D6 | GETFIELD_CALL_METHOD | ABC+X32+XCALL | 3 | INT | D | ??? | N |
| D7 | CALL_DIRECT_CACHED | Ax+XCALL | 2 | INT | D | ??? | N |
| E0 | FLOORMOD_I64 | ABC | 1 | P0 | P | DSS | N |
| E1 | UDIV_I64 | ABC | 1 | P0 | P | DSS | N |
| E2 | UREM_I64 | ABC | 1 | P0 | P | DSS | N |
| E3 | NEG_I64 | ABC | 1 | P0 | P | DSX | N |
| E4 | NOT_I64 | ABC | 1 | P0 | P | DSX | N |
| E5 | LNOT | ABC | 1 | P0 | P | DSX | N |
| E6 | NEG_F64 | ABC | 1 | PF | P | ??? | N |
| E7 | ADD_IMM_I64 | ABC | 1 | P0 | P | DSI | N |
| E8 | SQRT_F64 | ABC | 1 | PF | P | ??? | N |
| EA | CMP_LE_F64 | ABC | 1 | PF | P | ??? | N |
| EB | CMP_NE_F64 | ABC | 1 | PF | P | ??? | N |
| EC | ROTR | ABC | 1 | P0 | P | DSS | N |
| ED | EXT_I64 | ABC | 1 | P0 | P | DSI | N |
| EE | SHLI_I64 | ABC | 1 | P0 | P | DSI | N |
| FE | ILLEGAL | NONE | 1 | P0 | D | --- | T |
| FF | WIDE | NONE | 1 | P0 | D | --- | M |

Counts: 133 defined rows; the integer profile has 55 opcodes (54 with handlers plus the WIDE prefix handled by fetch); P1 27, P2 28, PF 14, internal 9. 95 rows are assigned by the engine document and 38 here. Integer semantics: `+ - *` and shifts wrap; `FLOORDIV`/`FLOORMOD` floor (the remainder has the sign of the divisor); `UDIV`/`UREM` and `CMP_ULT`/`CMP_ULE`/`CMP_ULT_I64_JMP` are unsigned; `SHR` is logical, `SAR` arithmetic, `ROTL`/`ROTR` rotate, shift counts are masked to 6 bits (a trap in CHECKED functions); `EXT_I64` kinds 0..5 are sign-extend 8/16/32 and zero-extend 8/16/32; `MOVE` with `C = 1` is the `$move` form (the source is dead afterwards); `ADD_IMM_I64` adds the signed low 8 bits of `C`.
