# VVM INSTRUCTION SET REFERENCE (ISA REVISION 1)

- **NOTE**: This file is the platform reference of the VVM instruction set. The machine-readable single source is `vetra/platform/vvm/interpreter/spec/isa.tbl`; the opcode tables in Section 4 are **generated from it** (133 rows), not retyped, so they cannot drift from the implementation. The design text of the opcode map is [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 19.2; rows marked `D` keep the byte and mnemonic that document assigns, rows marked `P` fill slots the document leaves open and are **pending ratification as ISA revision 1** (see Section 12).
- **NOTE (alignment)**: nothing here contradicts `docs/.vetra/platform/vvm/interpreter/spec/instruction_set.md`; where this file adds semantics for opcodes that are not implemented (profiles P1, P2, PF), the semantics come from the design text and are marked DESIGN. Container layout: [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md).
- **NOTE (status marks)**: **IMPLEMENTED** = integer profile P0, built and tested; **DESIGN** = profiles P1, P2, PF; **internal** = quickened or fused forms that are never legal in a container.

## Table of Contents

1. [Overview and Counts](#1-overview-and-counts)
2. [Words, Formats and Operand Roles](#2-words-formats-and-operand-roles)
3. [Registers, Frames, Calls and Memory Access](#3-registers-frames-calls-and-memory-access)
4. [The Opcode Tables (Generated from `isa.tbl`)](#4-the-opcode-tables-generated-from-isatbl)
5. [Semantics: Integer Profile P0 (Implemented)](#5-semantics-integer-profile-p0-implemented)
6. [Semantics: Object Profile P1 (Design)](#6-semantics-object-profile-p1-design)
7. [Semantics: Runtime Profile P2 (Design)](#7-semantics-runtime-profile-p2-design)
8. [Semantics: Floating-Point Profile PF (Design)](#8-semantics-floating-point-profile-pf-design)
9. [Internal Quickened and Fused Opcodes](#9-internal-quickened-and-fused-opcodes)
10. [Traps by Opcode](#10-traps-by-opcode)
11. [Fusion, Quickening and Encoding Rules](#11-fusion-quickening-and-encoding-rules)
12. [Assignment Provenance and Ratification](#12-assignment-provenance-and-ratification)
13. [Worked Examples](#13-worked-examples)
14. [Cross-Links](#14-cross-links)

---

# 1. Overview and Counts

## 1.1 Counts

| Quantity | Value |
| :--- | :--- |
| defined rows | `133` |
| integer profile P0 | `55` rows: 54 with handlers plus the `WIDE` prefix, which fetch handles |
| object profile P1 | `27` |
| runtime profile P2 | `28` |
| floating-point profile PF | `14` |
| internal-only | `9` |
| assigned by the engine document (`D`) | `95` |
| assigned by the implementation (`P`) | `38` |
| mechanically checked byte/mnemonic pairs against the engine document | `87` (layer `tables`) |
| reserved | every byte not listed; rejected by the verifier as reserved |

## 1.2 Opcode blocks

| Block | Range | Family |
| :-: | :-: | :--- |
| 0 | `0x00`-`0x0F` | moves, constants, loads and stores |
| 1 | `0x10`-`0x1F` | integer and float arithmetic and bitwise |
| 2 | `0x20`-`0x2F` | control flow |
| 3 | `0x30`-`0x3F` | calls, returns, closures |
| 4 | `0x40`-`0x4F` | state machines (`$stmac`) |
| 5 | `0x50`-`0x5F` | concurrency, channels, `$tc` |
| 6 | `0x60`-`0x6F` | pipelines (`$pl`) |
| 7 | `0x70`-`0x7F` | `$vmem` and allocation |
| 8 | `0x80`-`0x8F` | comparison, shifts, conversion |
| 9 | `0x90`-`0x9F` | vector, tensor, polynomial |
| 10 | `0xA0`-`0xAF` | atomics and fences |
| 11 | `0xB0`-`0xBF` | safepoints, guards, deopt, OSR |
| 12 | `0xC0`-`0xCF` | objects, fields, dynamic dispatch |
| 13 | `0xD0`-`0xDF` | internal quickened and fused forms (never in a container) |
| 14 | `0xE0`-`0xEF` | extended arithmetic (implementation-assigned) |
| 15 | `0xFE`, `0xFF` | `ILLEGAL` (always traps), `WIDE` prefix |

The blocks group related operations; they are not strictly sorted by type. Opcodes not listed are reserved and fail verification at load time (`ERR_INTERP_BYTECODE_VERIFY`, check `opcode`).

---

# 2. Words, Formats and Operand Roles

## 2.1 Formats

| Format | Fields | Notes |
| :--- | :--- | :--- |
| `ABC` | `A[23:16] B[15:8] C[7:0]` | registers or immediates |
| `ABx` | `A[23:16] Bx[15:0]` | `Bx` unsigned (constant index, trap reason, loop id) or signed (`LOAD_IMM`, short branches) |
| `Ax` | `Ax[23:0]` | signed word offset (jump) or function index (`CALL_DIRECT`) |
| `NONE` | none | low 24 bits zero |
| `+X32` | one raw 32-bit extension word | offsets and indices |
| `+XCALL` | one call extension `{W, nret, flags}` | calls |
| `WIDE` | prefix `0xFF000000`, then the instruction word, then `XHI` | 16-bit register fields |

## 2.2 Operand role letters (the `A B C` column)

| Letter | Role |
| :-: | :--- |
| `-` | unused (field must be zero) |
| `D` | destination register (writes an integer) |
| `S` | source register (reads an integer) |
| `V` | optional source register (`0xFF`, or `0xFFFF` widened, means none) |
| `I` | immediate or selector, not a register |
| `K` | constant-pool index |
| `G` | global-table index |
| `R` | register number used as data (`LEA_REG`) |
| `T` | trap reason (`1..11`) |
| `L` | loop identifier (`OSR_ENTRY`) |
| `W` | call-window base (in the `XCALL` word) |
| `X` | the field is not used by this opcode and must be zero |
| `?` | profile not implemented by this slice; roles undefined |

## 2.3 Flow letters (the `Flow` column)

| Letter | Meaning |
| :-: | :--- |
| `N` | next instruction |
| `C` | conditional branch (`ABx` offset) |
| `J` | jump (`Ax` offset) |
| `F` | fused compare and branch (`X32` offset) |
| `K` | direct call |
| `V` | native call |
| `R` | return |
| `T` | terminal: never falls through |
| `S` | switch table |
| `M` | marker: no effect on state |

The `SRC` column: `D` = byte and name assigned by the engine document, `P` = assigned by the implementation inside a slot the document leaves open.

---

# 3. Registers, Frames, Calls and Memory Access

## 3.1 Registers

Registers are untagged 64-bit slots `v0..v254` (without `WIDE`) or `v0..v65534` (with `WIDE`, the last register being scratch). `v0..v(argc-1)` hold the arguments. Optional-operand "none" is `0xFF` (`0xFFFF` widened).

## 3.2 Frame record

The control stack is an array of 64-byte records outside the arena:

| Offset | Field | Note |
| --: | :--- | :--- |
| 0 | `ret_pc` | host address of the word after the call; `0` for the entry frame |
| 8 | `code` | address of the function's `FUNCS` entry |
| 16 | `caller_base` | arena offset of the caller's register base |
| 24 | `defer_head` | `0`, unused in P0 |
| 32 | `refmap` | `0`, unused in P0 |
| 40 | `fn_id` (u32); `nregs` (u16 at 44); `argc` (u8 at 46); `nret` (u8 at 47) | |
| 48 | invocation counter (u32, unused in P0); flags (u32 at 52; bit 0 `CHECKED`) | |
| 56 | `handler_head` | `-1` |

## 3.3 Call windows

`CALL_DIRECT f` with `XCALL{W, nret}`: the callee's `v0` is the caller's register `W`. A call clobbers every register at and above `W`; afterwards `W .. W+nret-1` hold the results and the rest are undefined (the verifier enforces this), so values that must survive a call live below `W`. `RET A, B` moves `vA` to the callee's `v0` and `vB` to `v1` (`A`/`B` = none for fewer results), pops the frame and resumes at `ret_pc`; returning from the entry frame halts with the low 8 bits of `vA` as exit status. `CALL_NATIVE` uses the same window.

## 3.4 Memory access

A guest address is `arena offset + 0x1000`. `LOAD_MEM`/`STORE_MEM` address `[base + C*8]` (8-byte words, `C` an immediate index). `LOAD_X`/`STORE_X` take an access kind in `C` and a signed byte offset in the extension word:

| Kind | Access |
| :-: | :--- |
| 0 | `u8` |
| 1 | `i8` |
| 2 | `u16` |
| 3 | `i16` |
| 4 | `u32` |
| 5 | `i32` |
| 6 | `i64` |
| 7 | `f32` |
| 8 | `f64` |

Kinds `0..8` are checked (`memory access kind out of range 0..8` otherwise). Every access is one unsigned compare against the arena length, which also rejects the null page; stores into the read-only data region trap.

---

# 4. The Opcode Tables (Generated from `isa.tbl`)

Columns: `Profile` is P0 integer, P1 objects, P2 runtime constructs, PF floating point, INT internal only. `A B C` are the operand roles of Section 2.2. The tables are in the order of the source file.

### Block 0: moves, constants, memory

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `00` | `NOP` | NONE | 1 | P0 | D | `---` | N | IMPLEMENTED |
| `01` | `LOAD_IMM` | ABx | 1 | P0 | D | `DI-` | N | IMPLEMENTED |
| `02` | `LOAD_MEM` | ABC | 1 | P0 | D | `DSI` | N | IMPLEMENTED |
| `03` | `STORE_MEM` | ABC | 1 | P0 | D | `SSI` | N | IMPLEMENTED |
| `04` | `LOAD_CONST` | ABx | 1 | P0 | D | `DK-` | N | IMPLEMENTED |
| `05` | `MOVE` | ABC | 1 | P0 | D | `DSI` | N | IMPLEMENTED |
| `06` | `LOAD_LOCAL_CAPTURE` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `07` | `STORE_LOCAL_CAPTURE` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `08` | `LOAD_GLOBAL` | ABx+X32 | 2 | P0 | D | `DG-` | N | IMPLEMENTED |
| `09` | `STORE_GLOBAL` | ABx | 1 | P1 | D | `???` | N | DESIGN |
| `0A` | `LOAD_ZERO` | ABC | 1 | P0 | D | `D--` | N | IMPLEMENTED |
| `0B` | `LOAD_X` | ABC+X32 | 2 | P0 | P | `DSI` | N | IMPLEMENTED |
| `0C` | `STORE_X` | ABC+X32 | 2 | P0 | P | `SSI` | N | IMPLEMENTED |
| `0D` | `LEA_REG` | ABx | 1 | P0 | P | `DR-` | N | IMPLEMENTED |

### Block 1: arithmetic and bitwise

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `10` | `ADD_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `11` | `MUL_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `12` | `SUB_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `13` | `MUL_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `14` | `DIV_I64` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `15` | `REM_I64` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `16` | `FLOORDIV_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `17` | `ADD_I64_CHK` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `18` | `SUB_I64_CHK` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `19` | `MUL_I64_CHK` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `1A` | `ADD_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `1B` | `SUB_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `1C` | `DIV_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `1D` | `AND_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `1E` | `OR_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `1F` | `XOR_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |

### Block 2: control flow

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `20` | `JMP_COND` | ABx | 1 | P0 | D | `SI-` | C | IMPLEMENTED |
| `21` | `JMP_NCOND` | ABx | 1 | P0 | D | `SI-` | C | IMPLEMENTED |
| `22` | `JMP` | Ax | 1 | P0 | D | `---` | J | IMPLEMENTED |
| `23` | `SWITCH_TABLE` | ABx | 1 | P1 | D | `???` | S | DESIGN |
| `24` | `CMP_LT_I64_JMP` | ABC+X32 | 2 | P0 | D | `SSX` | F | IMPLEMENTED |
| `25` | `CMP_LE_I64_JMP` | ABC+X32 | 2 | P0 | P | `SSX` | F | IMPLEMENTED |
| `26` | `CMP_EQ_I64_JMP` | ABC+X32 | 2 | P0 | P | `SSX` | F | IMPLEMENTED |
| `27` | `CMP_NE_I64_JMP` | ABC+X32 | 2 | P0 | P | `SSX` | F | IMPLEMENTED |
| `28` | `CMP_ULT_I64_JMP` | ABC+X32 | 2 | P0 | P | `SSX` | F | IMPLEMENTED |
| `29` | `TRAP` | ABx | 1 | P0 | P | `-T-` | T | IMPLEMENTED |

### Block 3: calls, returns, closures

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `30` | `CALL_DIRECT` | Ax+XCALL | 2 | P0 | D | `---` | K | IMPLEMENTED |
| `31` | `CALL_INDIR` | ABC+X32+XCALL | 3 | P1 | D | `???` | N | DESIGN |
| `32` | `CALL_NATIVE` | ABx+XCALL | 2 | P0 | D | `-K-` | V | IMPLEMENTED |
| `33` | `TAILCALL` | Ax+XCALL | 2 | P1 | D | `???` | N | DESIGN |
| `34` | `RET` | ABC | 1 | P0 | D | `VV-` | R | IMPLEMENTED |
| `35` | `CLOSURE_NEW` | ABx+X32 | 2 | P1 | D | `???` | N | DESIGN |
| `36` | `CALL_METHOD` | ABC+X32+XCALL | 3 | P1 | D | `???` | N | DESIGN |
| `38` | `DEFER_PUSH` | ABx | 1 | P1 | P | `???` | N | DESIGN |
| `3A` | `PANIC` | ABx | 1 | P1 | P | `???` | N | DESIGN |

### Blocks 4 to 6: runtime constructs (profile P2)

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `40` | `STMAC_SWAP` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `41` | `STMAC_TRIGGER` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `42` | `STMAC_READ` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `50` | `TC_ROUTE` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `51` | `SPAWN_RTN` | ABx+XCALL | 2 | P2 | D | `???` | N | DESIGN |
| `52` | `CHAN_SEND` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `53` | `CHAN_RECV` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `54` | `SELECT_POLL` | ABx | 1 | P2 | D | `???` | N | DESIGN |
| `55` | `YIELD` | NONE | 1 | P2 | D | `???` | N | DESIGN |
| `56` | `AWAIT` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `57` | `ACK` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `58` | `INTR_RAISE` | ABx | 1 | P2 | D | `???` | N | DESIGN |
| `59` | `CHAN_NEW` | ABC | 1 | P2 | P | `???` | N | DESIGN |
| `5A` | `CHAN_CLOSE` | ABC | 1 | P2 | P | `???` | N | DESIGN |
| `60` | `PIPE_PUSH` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `61` | `PIPE_LATCH` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `62` | `PIPE_FLUSH` | ABC | 1 | P2 | D | `???` | N | DESIGN |

### Block 7: memory management

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `70` | `VALLOC` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `71` | `VDEALLOC` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `72` | `ALLOC` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `73` | `DEALLOC` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `74` | `CALLOC` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `75` | `TIER_HINT` | ABC | 1 | P1 | D | `???` | N | DESIGN |

### Block 8: comparison, shifts, conversion

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `80` | `CMP_EQ_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `81` | `CMP_LT_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `82` | `CMP_LE_I64` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `83` | `CMP_EQ_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `84` | `CMP_LT_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `85` | `SHL` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `86` | `SHR` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `87` | `SAR` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `88` | `ROTL` | ABC | 1 | P0 | D | `DSS` | N | IMPLEMENTED |
| `89` | `CVT_I64_F64` | ABC | 1 | PF | D | `???` | N | DESIGN |
| `8A` | `CVT_F64_I64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `8B` | `CVT_F64_F32` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `8C` | `CVT_F32_F64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `8D` | `CMP_NE_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `8E` | `CMP_ULT_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `8F` | `CMP_ULE_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |

### Block 9: vector, tensor, polynomial

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `90` | `TENSOR_GEMM` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `91` | `VEC_ADD_F32X8` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `92` | `POLY_DIV` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `93` | `VEC_FMA_F32X8` | ABC | 1 | P2 | P | `???` | N | DESIGN |

### Block 10: atomics

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `A0` | `ATOMIC_LOAD` | ABC | 1 | P2 | D | `???` | N | DESIGN |
| `A1` | `ATOMIC_STORE` | ABC | 1 | P2 | P | `???` | N | DESIGN |
| `A2` | `ATOMIC_CAS` | ABC | 1 | P2 | P | `???` | N | DESIGN |
| `A3` | `ATOMIC_FETCH_ADD` | ABC | 1 | P2 | P | `???` | N | DESIGN |
| `A4` | `FENCE` | ABC | 1 | P2 | P | `???` | N | DESIGN |

### Block 11: safepoints, guards, deopt, OSR

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `B0` | `SAFEPOINT` | NONE | 1 | P0 | D | `---` | M | IMPLEMENTED |
| `B1` | `GUARD_TYPE` | ABx | 1 | P1 | D | `???` | N | DESIGN |
| `B2` | `GUARD_RANGE` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `B3` | `GUARD_SHAPE` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `B4` | `GUARD_NONNULL` | ABC | 1 | P1 | D | `???` | N | DESIGN |
| `B5` | `OSR_ENTRY` | ABx | 1 | P0 | D | `-L-` | M | IMPLEMENTED |
| `B6` | `DEOPT` | ABx | 1 | P0 | D | `-T-` | T | IMPLEMENTED |
| `B7` | `BKPT` | NONE | 1 | INT | P | `---` | N | internal |

### Block 12: objects

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `C0` | `GETFIELD` | ABC+X32 | 2 | P1 | D | `???` | N | DESIGN |
| `C1` | `SETFIELD` | ABC+X32 | 2 | P1 | D | `???` | N | DESIGN |
| `C2` | `NEW_STRUCT` | ABx | 1 | P1 | D | `???` | N | DESIGN |
| `C3` | `NEW_CLS` | ABx+XCALL | 2 | P1 | D | `???` | N | DESIGN |

### Internal quickened and fused opcodes (never legal in a container)

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `D0` | `GETFIELD_MONO_SLOT` | ABC+X32 | 2 | INT | D | `???` | N | internal |
| `D1` | `SETFIELD_MONO_SLOT` | ABC+X32 | 2 | INT | D | `???` | N | internal |
| `D2` | `LOAD_GLOBAL_CONST` | ABx+X32 | 2 | INT | D | `???` | N | internal |
| `D3` | `LOAD_MEM_ADD_I64` | ABC | 1 | INT | D | `???` | N | internal |
| `D4` | `LOAD_CONST_MUL_F64` | ABC | 1 | INT | D | `???` | N | internal |
| `D5` | `MOVE_RET` | ABC | 1 | INT | D | `???` | N | internal |
| `D6` | `GETFIELD_CALL_METHOD` | ABC+X32+XCALL | 3 | INT | D | `???` | N | internal |
| `D7` | `CALL_DIRECT_CACHED` | Ax+XCALL | 2 | INT | D | `???` | N | internal |

### Extended arithmetic block

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `E0` | `FLOORMOD_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `E1` | `UDIV_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `E2` | `UREM_I64` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `E3` | `NEG_I64` | ABC | 1 | P0 | P | `DSX` | N | IMPLEMENTED |
| `E4` | `NOT_I64` | ABC | 1 | P0 | P | `DSX` | N | IMPLEMENTED |
| `E5` | `LNOT` | ABC | 1 | P0 | P | `DSX` | N | IMPLEMENTED |
| `E6` | `NEG_F64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `E7` | `ADD_IMM_I64` | ABC | 1 | P0 | P | `DSI` | N | IMPLEMENTED |
| `E8` | `SQRT_F64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `EA` | `CMP_LE_F64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `EB` | `CMP_NE_F64` | ABC | 1 | PF | P | `???` | N | DESIGN |
| `EC` | `ROTR` | ABC | 1 | P0 | P | `DSS` | N | IMPLEMENTED |
| `ED` | `EXT_I64` | ABC | 1 | P0 | P | `DSI` | N | IMPLEMENTED |
| `EE` | `SHLI_I64` | ABC | 1 | P0 | P | `DSI` | N | IMPLEMENTED |

### Terminators

| Byte | Mnemonic | Format | Words | Profile | Src | A B C | Flow | Status |
| :-: | :-- | :-- | :-: | :-: | :-: | :-: | :-: | :-- |
| `FE` | `ILLEGAL` | NONE | 1 | P0 | D | `---` | T | IMPLEMENTED |
| `FF` | `WIDE` | NONE | 1 | P0 | D | `---` | M | IMPLEMENTED |


---

# 5. Semantics: Integer Profile P0 (Implemented)

## 5.1 Moves, constants, memory

| Mnemonic | Semantics |
| :--- | :--- |
| `NOP` | no effect; legal as code padding |
| `LOAD_IMM vA, sBx` | `vA <- sign-extended 16-bit immediate` |
| `LOAD_ZERO vA` | `vA <- 0` |
| `LOAD_CONST vA, K` | `vA <- constant K` (kinds `i64`, `u64`, string address; verifier checks kind against use) |
| `MOVE vA, vB, C` | `vA <- vB`; `C = 1` is the `$move` form: the source is dead afterwards (check `ownmove`); `C` other than `0` or `1` is rejected |
| `LOAD_GLOBAL vA, G` | `vA <-` guest address of global `G`; the extension word is an inline-cache index or `0xFFFFFFFF` |
| `LOAD_MEM vA, vB, C` | `vA <- [vB + C*8]` |
| `STORE_MEM vA, vB, C` | `[vA + C*8] <- vB` |
| `LOAD_X vA, vB, kind` + offset | typed load with signed byte offset (Section 3.4) |
| `STORE_X vA, vB, kind` + offset | typed store |
| `LEA_REG vA, R` | `vA <-` guest address of register slot `R`; requires the function flag `ADDR_TAKEN_REGS`; the register is pinned `I64` |

## 5.2 Arithmetic and bitwise

| Mnemonic | Semantics |
| :--- | :--- |
| `ADD_I64`, `SUB_I64`, `MUL_I64` | wrapping two's-complement |
| `ADD_IMM_I64 vA, vB, imm8` | `vB` plus the signed low 8 bits of `C` |
| `FLOORDIV_I64`, `FLOORMOD_I64` | floor division; the remainder has the sign of the divisor; traps `div0` and `overflow` (`INT64_MIN` by `-1`) |
| `UDIV_I64`, `UREM_I64` | unsigned; trap `div0` |
| `NEG_I64`, `NOT_I64`, `LNOT` | negate, bitwise not, logical not (`0` or `1`) |
| `AND_I64`, `OR_I64`, `XOR_I64` | bitwise |
| `SHL`, `SHR`, `SAR` | shift left, logical right, arithmetic right; count masked to 6 bits; in a `CHECKED` function a count outside `0..63` traps `shift_range` |
| `ROTL`, `ROTR` | rotate; count masked to 6 bits |
| `SHLI_I64 vA, vB, imm` | shift left by immediate |
| `EXT_I64 vA, vB, kind` | kinds `0..5`: sign-extend 8, 16, 32; zero-extend 8, 16, 32; other kinds rejected |

## 5.3 Comparison

`CMP_EQ_I64`, `CMP_NE_I64`, `CMP_LT_I64`, `CMP_LE_I64` are signed; `CMP_ULT_I64`, `CMP_ULE_I64` unsigned; each writes `0` or `1`. `>` and `>=` are produced by swapping operands.

## 5.4 Control flow

| Mnemonic | Semantics |
| :--- | :--- |
| `JMP Ax` | unconditional, offset in words from the next instruction |
| `JMP_COND vA, sBx` / `JMP_NCOND` | branch when the register is non-zero / zero |
| `CMP_LT_I64_JMP`, `CMP_LE_I64_JMP`, `CMP_EQ_I64_JMP`, `CMP_NE_I64_JMP`, `CMP_ULT_I64_JMP` | compare two registers and branch by the `X32` offset |
| `TRAP Bx` | raises trap reason `Bx` (`1..11`); terminal |
| `ILLEGAL` | always traps `illegal`; allowed only in padding |

A back-edge target (branch to an earlier or equal pc) must be an `OSR_ENTRY`.

## 5.5 Calls, safepoints, OSR

| Mnemonic | Semantics |
| :--- | :--- |
| `CALL_DIRECT Ax` + `XCALL` | call function index `Ax`; window `W`, results `nret`; flags zero |
| `CALL_NATIVE Bx` + `XCALL` | call the native named by constant `Bx`; capability class checked at load and at call; bad pointer, range or capability traps `native` |
| `RET A, B` | return values (Section 3.3) |
| `SAFEPOINT` | marker at function entry; polls the pending word and counts an invocation |
| `OSR_ENTRY Bx` | marker at a loop head with loop id `Bx`; polls and counts a back edge; the mapping point for on-stack replacement |
| `DEOPT Bx` | terminal; in Tier 1 raises trap `unreachable` |
| `WIDE` | prefix (Section 5.3 of the image format) |

---

# 6. Semantics: Object Profile P1 (Design)

Roles are `?` in the table because the slice does not implement the profile. The design semantics:

| Mnemonics | Design semantics |
| :--- | :--- |
| `LOAD_LOCAL_CAPTURE`, `STORE_LOCAL_CAPTURE`, `CLOSURE_NEW` | closure captures; `CLOSURE_NEW` length grows by its capture count |
| `STORE_GLOBAL` | store to a global slot |
| `DIV_I64`, `REM_I64` | truncating division with checks |
| `ADD_I64_CHK`, `SUB_I64_CHK`, `MUL_I64_CHK` | overflow traps (`overflow`) |
| `SWITCH_TABLE` | jump through a table of offsets |
| `CALL_INDIR`, `CALL_METHOD`, `TAILCALL` | indirect and dynamic-dispatch calls; own inline-cache slots; `TAILCALL` reuses the frame |
| `DEFER_PUSH`, `PANIC` | push a `$defer` entry; raise a `$panic` unwinding through `EXC` tables |
| `ALLOC`, `DEALLOC`, `CALLOC`, `TIER_HINT` | heap allocation, release, zeroed allocation, `$vmem` tier hint |
| `GUARD_TYPE`, `GUARD_RANGE`, `GUARD_SHAPE`, `GUARD_NONNULL` | speculation guards; failure deoptimizes (or traps `type` when no deopt target exists) |
| `GETFIELD`, `SETFIELD`, `NEW_STRUCT`, `NEW_CLS` | field access through inline caches; allocation of `$struct` and `$cls` |

## 6.1 Inline-cache states (design)

`UNINIT` to `MONO` (shape id, layout epoch) to `POLY` (up to 4 entries) to `MEGA` (global hash cache). Invalidation is epoch based: a layout change bumps the epoch and stale entries miss and refill; readers never lock.

---

# 7. Semantics: Runtime Profile P2 (Design)

| Mnemonics | Design semantics |
| :--- | :--- |
| `STMAC_SWAP`, `STMAC_TRIGGER`, `STMAC_READ` | atomic state-struct pointer swap, event trigger, state read for `$stmac` |
| `TC_ROUTE` | inject a packet into a `$tc` queue by priority lane |
| `SPAWN_RTN` | spawn a `$routine` (window and result as `XCALL`) |
| `CHAN_NEW`, `CHAN_CLOSE`, `CHAN_SEND`, `CHAN_RECV`, `SELECT_POLL` | channels and select |
| `YIELD`, `AWAIT`, `ACK` | cooperative suspend, await a handle, acknowledge |
| `INTR_RAISE` | raise an internal interrupt |
| `PIPE_PUSH`, `PIPE_LATCH`, `PIPE_FLUSH` | `$pl` stage advance, latch capture, flush |
| `VALLOC`, `VDEALLOC` | `$vmem` allocation and release (logical coordinates) |
| `TENSOR_GEMM`, `VEC_ADD_F32X8`, `VEC_FMA_F32X8`, `POLY_DIV` | vector, tensor and polynomial kernels; operands are `$vmem` handles |
| `ATOMIC_LOAD`, `ATOMIC_STORE`, `ATOMIC_CAS`, `ATOMIC_FETCH_ADD`, `FENCE` | atomics and ordering |

---

# 8. Semantics: Floating-Point Profile PF (Design)

`MUL_F64`, `ADD_F64`, `SUB_F64`, `DIV_F64`, `NEG_F64`, `SQRT_F64`, `CMP_EQ_F64`, `CMP_LT_F64`, `CMP_LE_F64`, `CMP_NE_F64`, `CVT_I64_F64`, `CVT_F64_I64`, `CVT_F64_F32`, `CVT_F32_F64`. All tiers must be bit-identical: the payload of the first NaN operand is propagated and quieted under the active `float_mode`; fused multiply-add is used in a tier only if every tier fuses identically; reductions are never reassociated by the vectorizer. PF is gated on float support in the toolchain (`profile_mask` bit 3).

---

# 9. Internal Quickened and Fused Opcodes

Rows `D0..D7` and `BKPT (B7)` are produced by quickening or by the debugger at run time and are rejected in a container (`internal-only opcode`).

| Mnemonic | Replaces | Condition |
| :--- | :--- | :--- |
| `GETFIELD_MONO_SLOT`, `SETFIELD_MONO_SLOT` | `GETFIELD`, `SETFIELD` | stable monomorphic feedback |
| `LOAD_GLOBAL_CONST` | `LOAD_GLOBAL` | constant global |
| `LOAD_MEM_ADD_I64`, `LOAD_CONST_MUL_F64`, `MOVE_RET`, `GETFIELD_CALL_METHOD` | fused pairs | peephole at compile time or quickening |
| `CALL_DIRECT_CACHED` | `CALL_DIRECT` | resolved target cached |
| `BKPT` | any opcode | debugger breakpoint patch (shadowed in memory reads) |

A guard failure de-quickens the instruction; three failures in a window of 1000 executions pin the site generic.

---

# 10. Traps by Opcode

| Code | Name | Raised by |
| :-: | :--- | :--- |
| 1 | `div0` | `FLOORDIV_I64`, `FLOORMOD_I64`, `UDIV_I64`, `UREM_I64` with zero divisor |
| 2 | `overflow` | `INT64_MIN` floor-divided or reduced by `-1` |
| 3 | `illegal` | `ILLEGAL`, a reserved word reached after load |
| 4 | `stack_corrupt` | return with no frame |
| 5 | `shift_range` | shifts in a `CHECKED` function with count outside `0..63` |
| 6 | `oob` | guest access outside the arena; store into read-only data |
| 7 | `unreachable` | `DEOPT` in Tier 1 |
| 8 | `type` | reserved |
| 9 | `stack_depth` | frame or register stack exhausted |
| 10 | `native` | bad native pointer, range or capability |
| 11 | `fuel` | `--max-steps` reached; refused before the instruction runs |

Full treatment: [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md).

---

# 11. Fusion, Quickening and Encoding Rules

| Rule | Detail |
| :--- | :--- |
| Fusions never cross a safepoint, a branch target or an `OSR_ENTRY` | so debugger breakpoints and OSR bind to unfused offsets |
| Unused operand fields are zero | otherwise `unused operand field is not zero` |
| `WIDE` before a non-widenable opcode | rejected |
| `WIDE` followed by `WIDE` | rejected |
| `XCALL` flags | zero in this profile |
| `XCALL` result count | at most 2 |
| Branch offset | words from the end of the whole instruction; lands on an instruction start |
| Short conditional range | 16-bit signed; the bytecode compiler recompiles a function in far mode when it does not reach |

---

# 12. Assignment Provenance and Ratification

38 rows (`P`) fill slots the engine document leaves open: `LOAD_X`, `STORE_X`, `LEA_REG`, `CMP_LE/EQ/NE/ULT_I64_JMP`, `TRAP`, `DEFER_PUSH`, `PANIC`, `CHAN_NEW`, `CHAN_CLOSE`, `VEC_FMA_F32X8`, the atomics other than `ATOMIC_LOAD`, `BKPT`, the extra conversions and comparisons and the extended arithmetic block `E0..EE`. They are **PENDING CONVENTION (R6-VVM-03)** for ratification into the engine document as revision 1; until then they are stable in the implementation and any change is a revision change (see [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md)).

---

# 13. Worked Examples

## 13.1 A call and a loop (described, not assembled)

| Construct | Code shape |
| :--- | :--- |
| function entry | `SAFEPOINT` |
| `$while (i < n)` | rotated: `JMP` to the test; loop head is `OSR_ENTRY`; body; test at the bottom as a fused compare-and-branch back to the head |
| `x + 3` | `ADD_IMM_I64` (constant in the signed 8-bit range), otherwise `LOAD_CONST` and `ADD_I64` |
| call `f(a, b)` | arguments to `W`, `W+1`; `CALL_DIRECT f`; result in `W` |
| `uint8` narrowing | `EXT_I64` kind 3 |
| `$sys_write` | `CALL_NATIVE` with native descriptor 2 |

## 13.2 Source level

```vetra
$fn:"collatz_len"(uint64 n) -> uint64 {
    $var: uint64 steps <- 0;
    $while (n != 1) {
        if (n % 2 == 0) { n <- n / 2; } else { n <- 3 * n + 1; }
        steps <- steps + 1;
    }
    $ret steps;
}
```

The loop head is an `OSR_ENTRY` with a loop id; `%` and `/` on `uint64` use `UREM_I64`/`UDIV_I64`; the exit status of a program returning this value is its low 8 bits.

---

# 14. Cross-Links

[`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)
