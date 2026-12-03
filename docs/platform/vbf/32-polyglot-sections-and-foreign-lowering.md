# VBF: POLYGLOT SECTIONS AND FOREIGN LOWERING (PGLM, FTYP, FRIT, FPAY, EMHT)

- **NOTE**: Status **DESIGN** (add-only; nothing here is implemented). Revision **2.4** of the VBF set (additive: section kinds `17` to `20` and `45`, required feature bit `18` `POLY`, extension opcodes `1F0` to `1F4`, verifier check `19`; a module that uses none of them is unchanged and stays valid 2.0 to 2.3). Companion of [`../../engines/translational-engine.md`](../../engines/translational-engine.md) Parts 21 to 30, which specify the engine; this file specifies the **bytes**.
- **NOTE (principle)**: foreign code is converted to ordinary VBF functions, types and constants (ops of [`6-operation-set.md`](6-operation-set.md), types of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md)); **no new type tag** and almost no new operation is needed. The new sections only carry what VBF cannot say today: which language and which pinned tool produced which entities (`PGLM`), how a foreign type marshals (`FTYP`), which closed runtime-support function an import is (`FRIT`), sealed precompiled residual units (`FPAY`), and advisory emission hints (`EMHT`).
- **NOTE (conventions)**: all conventions of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) hold: fixed fields little-endian, counts and lengths canonical `ULEB`, reserved fields zero, strictly ascending keys, no names in plain VBF (block names and foreign spellings live only in DCVBF, [`../dcvbf/24-foreign-recovery-records.md`](../dcvbf/24-foreign-recovery-records.md)). Bounds follow the untrusted column of [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md) Section 9.1 (the decoder never trusts a length; counts are checked against the remaining bytes before any allocation).

## Table of Contents

1. [Assignments](#1-assignments)
2. [Registries Used by the Sections](#2-registries-used-by-the-sections)
3. [PGLM (kind 17): Polyglot Manifest](#3-pglm-kind-17-polyglot-manifest)
4. [FTYP (kind 18): Foreign Type Descriptors](#4-ftyp-kind-18-foreign-type-descriptors)
5. [FRIT (kind 19): Foreign Runtime Import Table](#5-frit-kind-19-foreign-runtime-import-table)
6. [FPAY (kind 20): Sealed Foreign Payloads](#6-fpay-kind-20-sealed-foreign-payloads)
7. [EMHT (kind 45): Emission Hints](#7-emht-kind-45-emission-hints)
8. [Operations](#8-operations)
9. [Calling Conventions, Exceptions, Async, Generics, Dispatch](#9-calling-conventions-exceptions-async-generics-dispatch)
10. [Canonical Form and Hashing](#10-canonical-form-and-hashing)
11. [Verifier Check 19 `polyglot` (V19.nn)](#11-verifier-check-19-polyglot-v19nn)
12. [Limits](#12-limits)
13. [Errors](#13-errors)
14. [Cross-Links](#14-cross-links)
15. [GPU Device Addenda (add-only)](#15-gpu-device-addenda-add-only-pending-convention-r15-poly-09-r15-poly-10)
16. [Unified 64-Bit Framing, `0x04` Translational Engine, and `0x82`–`0x84` Polyglot Containers (Additive)](#16-unified-64-bit-framing-0x04-translational-engine-and-0x82-0x84-polyglot-containers-additive)

---

# 1. Assignments

| Item | Value | Core | Defined here |
| :--- | :--- | :-: | :--- |
| section kind `17` `PGLM` | polyglot manifest: languages, tool pins, blocks | yes | Section 3 |
| section kind `18` `FTYP` | foreign type descriptors keyed by `TYPS` id | yes | Section 4 |
| section kind `19` `FRIT` | foreign runtime import table keyed by import entity uid | yes | Section 5 |
| section kind `20` `FPAY` | sealed foreign payloads (precompiled residual units) | yes | Section 6 |
| section kind `45` `EMHT` | emission hints keyed by function uid | no (`OPTIONAL`) | Section 7 |
| required feature bit `18` `POLY` | the module has any of kinds 17 to 20 or uses an operation of Section 8 | - | Section 8 |
| extension opcodes `1F0` to `1F4` | `frt.enter`, `frt.leave`, `pay.run`, `exc.class`, `frt.poll` | - | Section 8 |
| verifier check `19` `polyglot` | rules `V19.01` to `V19.36`; runs after check 15 `native` and before check 16 `limits` | - | Section 11 |
| native namespace ids `0x46525401` to `0x4652543F` | one `NATIVE` import namespace per `lang_id` (`0x46525400 + lang_id`) for the runtime-support functions of that language | - | Section 5 |

Add-only rows for the section kind table of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5 and its feature table Section 7.2 are recorded there (kinds 17 to 20 leave kinds 21 to 30 reserved; kind 45 leaves 44 (`XMOD`, [`../vvm/37-vbf-executor-execution-modes-and-tiering.md`](../vvm/37-vbf-executor-execution-modes-and-tiering.md)), 46 and 47 reserved). **PENDING CONVENTION (R15-POLY-02)**: the owner confirms the kind numbers.

# 2. Registries Used by the Sections

## 2.1 `lang_id` (u8)

| `lang_id` | `$lang` | | `lang_id` | `$lang` | | `lang_id` | `$lang` |
| --: | :--- | :-: | --: | :--- | :-: | --: | :--- |
| 1 | `c` | | 7 | `js` | | 13 | `r` |
| 2 | `cpp` | | 8 | `ts` | | 14 | `ruby` |
| 3 | `csharp` | | 9 | `html` | | 15 | `perl` |
| 4 | `java` | | 10 | `css` | | 16 | `zig` |
| 5 | `rust` | | 11 | `wasm` | | 17 | `julia` |
| 6 | `go` | | 12 | `python` | | 18 | `fortran` |

`0` is invalid; `19` to `63` are reserved for extended languages (translational engine Part 27, claimed through the extension procedure); `64` to `255` are refused (version 2.4).

**Added row (PENDING):** `33` `llvm_ir`, claimed for the LLVM IR lowering ([`../vdk/translational/shared-lowering-scheme.md`](../vdk/translational/shared-lowering-scheme.md)). The compiler writes it into the `META` language byte with `--source-language=33`.

## 2.2 `tool_id` (u8): the closed provider table

`1 clang`, `2 gcc`, `3 gxx`, `4 rustc`, `5 go_tool`, `6 javac`, `7 java_vm`, `8 node`, `9 python3`, `10 perl`, `11 ruby`, `12 rscript`, `13 julia_vm`, `14 zig`, `15 gfortran`, `16 flang`, `17 dotnet_sdk`, `18 tsc`, `19 wasm_ld`, `20 wasmtime`, `21 wasm_opt`, `22 builtin_markup`; `23` to `127` reserved (extended providers), `128` to `255` refused. The table is **closed**: a `tool_id` outside it is `V19.05`; selection by a runtime string is not expressible (translational engine Part 24).

**Added rows (PENDING):** provider tool ids of the lowering unit word: `1` is `clang` (above); `52` `llvm-dis`, claimed from the extended range.

## 2.3 Other small registries

| Registry | Values |
| :--- | :--- |
| `role` (u8, tool pin) | `0` front end, `1` compiler, `2` runtime, `3` linker, `4` assembler, `5` standard library, `6` header set |
| `hash_policy` (u8) | `0` exact tool hash required (`sha256` field is the hash of the executable image), `1` version range only (`sha256` is zero), `2` exact version and exact hash |
| `block_kind` (u8) | `0` decl, `1` body, `2` expr, `3` host |
| `mode` (u8) | `0` `native_transpile`, `1` `jit_compile`, `2` `ffi_direct`, `3` `vm_bridge` |
| `level` (u8, lowering level) | `0` `abi_stub` (L0), `1` `typed_core` (L1), `2` `runtime_assisted` (L2), `3` `sealed_payload` (L3); the value in a block row is the **maximum** level used by any entity of the block |
| `isolation` (u8) | `0` `in_domain`, `1` `shared_process`, `2` `vm_runtime`, `3` `process`, `4` `wasm` |
| `exec_class` (u8, import) | `0` COMPUTE, `1` ASYNC, `2` SYNC-GATE |
| `marshal` (u8, `FTYP`) | `0` Z zero-copy, `1` V borrowed view, `2` C copy, `3` H opaque handle, `4` X rejected |
| `dialect` (u16) | language standard code: per language table in the engine's per-language section (for example C: `1` c11, `2` c17, `3` c23; Python: `312`, `313`, `314` as minor versions); `0` the base default |

# 3. PGLM (kind 17): Polyglot Manifest

Core, required when feature `POLY` is set; exactly one per module. Payload (all `ULEB` unless a width is given):

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `version` | `u8` | `1`; a reader refuses another value |
| `flags` | `u8` | bit 0 `HAS_PAYLOAD` (kind 20 present), bit 1 `HAS_RUNTIME` (kind 19 present), bit 2 `PIVOT_DIRECT_FORBIDDEN` (the unit may not be built through the direct path), bits 3 to 7 zero |
| `nlangs` | `ULEB` | 1 to 32 |
| language rows | `nlangs` rows, strictly ascending `lang_id` | below |
| `nblocks` | `ULEB` | 1 to 4096 |
| block rows | `nblocks` rows, block index `0 .. nblocks-1` in source order | below |

Language row: `lang_id` `u8`; `dialect` `u16`; `npins` `ULEB` (0 to 8); `npins` pins strictly ascending `(role, tool_id)`: `role` `u8`, `tool_id` `u8`, `hash_policy` `u8`, `ver_major` `ULEB`, `ver_minor` `ULEB`, `ver_patch` `ULEB`, `sha256` 32 bytes (zero iff `hash_policy` is 1).

Block row: `lang_id` `u8` (must appear in the language rows); `kind` `u8`; `mode` `u8`; `level` `u8`; `isolation` `u8`; `flags` `u16` (bit 0 `HAS_EXPORT`, bit 1 `HAS_IMPORT`, bit 2 `INIT_PHASE`, bit 3 `ASYNC`, bit 4 `DIRECT_PATH` (built through the direct path, no VBF functions: the block row then has `nent` 0), bits 5 to 15 zero); `first_uid` `ULEB` (uid of the first entity of the block); `nent` `ULEB` (number of consecutive local entities of the block, the block owns exactly the uid range `[first_uid, first_uid + nent)`); `text_sha256` 32 bytes (SHA-256 of the block text after LF normalisation and removal of one trailing LF); `payload_first` `ULEB` and `payload_count` `ULEB` (a range of `FPAY` rows, both 0 when the block has none).

Rules: block ranges are pairwise disjoint and ascending by `first_uid` (a block with `nent` 0 repeats the next range start); every uid range lies within the local entities of `ENTY`; the `level` of a block is at least the level implied by its payload and runtime rows (`FPAY` use implies 3, `FRIT` use implies at least 2). Limits: Section 12.

# 4. FTYP (kind 18): Foreign Type Descriptors

Core. Payload: `count` (1 to `2^20`), then `count` rows strictly ascending by `type_id` (a `TYPS` id, delta coded: first absolute, then the difference minus 1). Row: `fkind` `u8`; `lang_id` `u8`; `marshal` `u8`; `flags` `u16`; then fields by `fkind`.

| `fkind` | Name | Fields after the common part | Lowers to (`TYPS`) |
| :-: | :--- | :--- | :--- |
| 1 | `fscalar` | `repr` `u8` (`0` plain, `1` signed char, `2` unsigned char, `3` wide char, `4` decimal, `5` fixed point, `6` big integer handle) | the `int`, `float` or `ptr` entry |
| 2 | `fstruct` | `layout_src` `u8` (`0` foreign compiler layout, `1` Vetra `@repr(C)`, `2` packed), `nfield` `ULEB`, per field `bit_width` `ULEB` (0 = not a bit-field) | a `struct` entry (`NOMINAL` set) |
| 3 | `fclass` | `base` `ULEB` (type id + 1, 0 none), `nslots` `ULEB` (vtable slots), `dtor` `ULEB` (entity uid + 1, 0 none), `gc` `u8` (`0` none, `1` runtime-managed handle) | a `struct` entry plus a vtable `array` of function pointers |
| 4 | `fenum` | `under` `ULEB` (type id), `closed` `u8` (1 = values outside the set are an error on entry) | the underlying `int` |
| 5 | `funion` | `tagged` `u8` (0 raw, 1 tagged with a leading tag field) | a `union` entry |
| 6 | `fslice` | `elem` `ULEB` (type id), `stride` `u8` (`0` contiguous, `1` strided with a stride field) | `struct { ptr, intptr }` |
| 7 | `fstr` | `enc` `u8` (`0` utf8, `1` utf16 little endian, `2` utf16 big endian, `3` latin1, `4` ucs4, `5` bytes, `6` utf8 nul terminated, `7` ascii) | `struct { ptr, intptr }` or `ptr` |
| 8 | `foption` | `niche` `u8` (`0` explicit tag, `1` null pointer niche, `2` reserved bit pattern), `payload` `ULEB` (type id) | `struct { i8, payload }` or `ptr` |
| 9 | `fresult` | `ok` `ULEB`, `err` `ULEB` (type ids) | tagged `union` struct |
| 10 | `fclosure` | `fn` `ULEB` (function type id), `env` `u8` (`0` none, `1` owned box, `2` borrowed, `3` runtime handle) | `struct { ptr fn, ptr env }` |
| 11 | `fdyn` | `nslots` `ULEB`, `nslots` slot function type ids | `struct { ptr data, ptr vtable }` |
| 12 | `fhandle` | `rt` `ULEB` (FRIT retain/release pair index + 1) | `ptr` (tier 2) |
| 13 | `farray_f` | `rank` `u8` (1 to 15), `order` `u8` (`0` row major, `1` column major), `lbound` `u8` (`0` all ones, `1` stored per dimension), `elem` `ULEB` (type id) | `struct { ptr data, intptr rank-extents... }` |
| 14 | `fcomplex` | `part` `ULEB` (type id of one part) | `vec(part, 2)` |
| 15 | `fcollection` | `kind` `u8` (`0` list, `1` map, `2` set, `3` tuple, `4` deque), `k` `ULEB` (key type id + 1, 0 none), `v` `ULEB` (value type id + 1) | `ptr` handle (collections are runtime handles) or a flat `array` when `marshal` is Z |

Rules: `fkind` 3 and 11 require feature bits already defined (none new); `marshal` X rows are legal (they document a refusal and make `V19.12` fire on any use in a boundary signature); a `type_id` field must be below the type count and, for referenced element types, **earlier** than the row (post-order of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 4.2); no row may exist for a type no entity uses (canonical).

# 5. FRIT (kind 19): Foreign Runtime Import Table

Core. The runtime-support functions are ordinary `NATIVE` imports ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 4.2; the loader checks capability classes, check 15) whose namespace id is `0x46525400 + lang_id`; their **ordinals are the closed `rt_id` of the engine's per-language tables** (translational engine Section 26.k.4: `frt_<lang>_<name>`). `FRIT` states the extra facts a loader and a verifier need. Payload: `count` (1 to `2^16`), rows strictly ascending by import entity uid (delta coded). Row:

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `uid` | `ULEB` delta | an import entity of kind `IMP_NATIVE` whose namespace is `0x46525400 + lang_id` |
| `rt_id` | `u16` | the ordinal in the language table; must be defined for the engine release that wrote the module (`V19.17`) |
| `lang_id` | `u8` | equals the namespace |
| `domain` | `u8` | index of a foreign domain (`frt.enter` operand); `0` none; at most 63 domains per module |
| `exec_class` | `u8` | `0` COMPUTE, `1` ASYNC, `2` SYNC-GATE |
| `cap` | `u8` | capability class required (the `cap` byte of the entity row must equal it) |
| `abi` | `u8` | `0` Vetra, `1` C |
| `payload` | `ULEB` | `FPAY` row index + 1 or 0; non-zero only for a runtime function that executes a payload (`rt_id` of a `run` entry of the language) |
| `sig` | `ULEB` | function type id (equals the entity's type) |

Unknown `rt_id` is a refusal, never a lookup by name: the table is part of the engine build and is compiled in (memory-safety 18.11 rule MSX-7).

# 6. FPAY (kind 20): Sealed Foreign Payloads

Core. A payload is a **precompiled artifact produced at build time by a pinned tool** (an object file, a wasm module, a CPython code object, a Ruby instruction-sequence binary, a Julia package image, or vetted sealed source text for runtimes that have no compiled form). Payload: `count` (1 to 1024), rows ascending by index, then the bytes. Row: `kind` `u8` (`0` object code, `1` wasm module, `2` python code object, `3` ruby iseq, `4` julia image, `5` sealed source text (js, r, perl), `6` java class bytes, `7` csharp assembly image); `lang_id` `u8`; `target_id` `ULEB` (platform id of [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md); `0` target independent); `tool_pin` `u8` (index into the language row pins); `len` `ULEB` (1 to `2^26`); `sha256` 32 bytes of the bytes. The concatenated bytes follow the rows in row order (no padding).

Rules: the sum of `len` is at most `2^28`; a payload is **run only by `pay.run` with its index** (no function takes a payload by string or by name); the loader verifies `sha256` and the pin of the producing tool before the first run (`ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH`, `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH`); a payload of `kind` 5 is text that was vetted by the front end (no eval of dynamic strings, no import by runtime name: the language section lists the vetting rules) and is still executed only by the pinned runtime inside its sandbox.

# 7. EMHT (kind 45): Emission Hints

Non-core, `OPTIONAL`, in `full_hash`. Advisory only: a reader may ignore the section and a missing section only lowers the readability of emitted source ([`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md)). Payload: `count` (1 to `2^22`), rows strictly ascending by function uid (delta): `nhint` `ULEB` (1 to 64), then `nhint` hints strictly ascending by `tag`: `tag` `u8`, `value` `ULEB`.

| `tag` | Name | Value |
| :-: | :--- | :--- |
| 1 | `loop_shape` | `0` counted for, `1` while, `2` do-while, `3` infinite, `4` iterator loop |
| 2 | `branch_shape` | `0` if/else, `1` else-if chain, `2` switch, `3` conditional expression, `4` guard clause |
| 3 | `error_shape` | `0` result value, `1` try/catch, `2` defer/cleanup, `3` panic/recover |
| 4 | `name_class` | `0` unknown, `1` snake, `2` camel, `3` pascal, `4` screaming |
| 5 | `idiom` | closed idiom code of the target language table (for example `1` list comprehension) |
| 6 | `origin_lang` | `lang_id` of the source language of the function |
| 7 | `inline_hint` | `0` none, `1` emit inline expression, `2` emit helper function |
| 8 | `unroll_hint` | iteration count that was unrolled by an optimiser (so the emitter can re-roll) |

# 8. Operations

All are extension opcodes (byte `FE`, then the `ULEB`), need feature `POLY`, and are inside the `100` to `1FF` range of `V9.02`.

| Opcode | Mnemonic | Template | Result | `dest_class` | Class | Semantics |
| :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| `1F0` | `frt.enter` | `u` | `void` | effect | SYNC-GATE | enter foreign domain `u` (a `FRIT.domain` value): acquire the runtime attachment (thread attach, GIL state transition, handle scope open); the call-site pointer publication and the GIL transition are the only SYNC-GATEs of a foreign call |
| `1F1` | `frt.leave` | `u` | `void` | effect | SYNC-GATE | leave domain `u`; releases what `frt.enter` took; must be paired on every path (`V19.20`) |
| `1F2` | `pay.run` | `u L` | the payload entry result type | value or effect | ASYNC | run sealed payload `u` (an `FPAY` index, immediate) with the argument list; the callee type is the `sig` of the `FRIT` row of the run entry that the payload belongs to |
| `1F3` | `exc.class` | `v` | `i32` | value | COMPUTE | the closed class id (`FTYP` `fclass` index + 1, 0 unknown) of a foreign exception object pointer produced by a landing pad; used to dispatch catch clauses |
| `1F4` | `frt.poll` | none | `void` | effect | ASYNC | cooperative safepoint at a foreign boundary: cancellation, interrupt and GC safepoint check; lowers to a branch on a runtime flag |

`dyn.vcall` and generic instantiation need **no** operation: a virtual call is `gep.field.p`, `load.n` and `call.ind` through the vtable slot of the `fdyn` or `fclass` row, and an instantiation is an ordinary function entity listed in `INST` ([`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) Section 4).

# 9. Calling Conventions, Exceptions, Async, Generics, Dispatch

| Topic | Encoding in VBF |
| :--- | :--- |
| calling convention | a lowered function uses the Vetra convention; an entity that is called by foreign object code or calls it carries `ABI_C` (entity flag `c`); the C ABI classification of aggregates is the engine's table (translational engine Section 4.6) applied by the back end ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 3) |
| exceptions inside a block | `invoke`/`invoke.ind`, pads and `resume` (`EH`); the exception object is an opaque `ptr`, its class is read by `exc.class`; **no unwind crosses a block boundary**: the boundary stub converts a foreign exception to an `fresult` value (`Err`) and a Vetra trap to the foreign error convention |
| panics and aborts | Rust panic and Go panic at a boundary lower to a `trap` reason `8` ... `11` class of the VVM table or an `fresult` error per block property; never an unwind into another language |
| GC and ownership | a runtime-managed object is an opaque `ptr` of tier 2 typed by an `fhandle` row; retain and release are `FRIT` runtime calls (`frt_<lang>_retain`, `frt_<lang>_release`); a handle never lives in `$vmem` tiers 1 to 5; pinned borrows use `vmem.pin`/`vmem.unpin` |
| async and await | `async.spawn`/`async.await` and `handle` types; a coroutine, generator or async function of the source language lowers to a state struct plus a resume function (ordinary VBF) with the `GRPH` rows of a state machine when the source form is an enum-driven loop; goroutines lower to `routine.spawn` and channels to `chan.send`/`chan.recv` (both still **PENDING CONVENTION R8-VBF-13**) |
| generics and templates | each requested instantiation is a separate function entity; `INST` records the instantiation (feature `GENI`); the generic text stays in DCVBF (`RINS`, [`../dcvbf/23-instantiation-provenance-and-class-descriptors.md`](../dcvbf/23-instantiation-provenance-and-class-descriptors.md)); no template body is stored in core |
| dynamic dispatch | vtable = constant `array` of function pointers in `DATA`/`CNST` and an `fclass`/`fdyn` row; the call is `call.ind` (type operand from the slot type); a closed-world devirtualisation pass may rewrite it to `call` when the class hierarchy is closed ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 4.3) |
| reflection | **refused**: no operation, section or runtime-support function reads a type, member or function by a runtime-supplied name (rule PGX-2); static type information needed by a language feature is compiled into constants |
| string and text | representation by `fstr` rows; operations are runtime-support calls or plain loads over `DATA` |
| numerics | the semantics of the source language are made explicit: wrap, overflow-checked or saturating forms of [`6-operation-set.md`](6-operation-set.md) Section 4, floor division `sdiv.fl`/`srem.fl` for Python/Ruby/Julia `//` and `%`, `fcmp` predicates for NaN rules |

# 10. Canonical Form and Hashing

| Item | Rule |
| :--- | :--- |
| order | sections ascending by kind; rows ascending by key; empty sections omitted; `PGLM` present iff `POLY` is declared |
| core hash | `PGLM`, `FTYP`, `FRIT`, `FPAY` are core: they enter `core_hash` (the tool pins and payload hashes are part of module identity, so a different compiler version gives a different identity); `EMHT` enters `full_hash` only |
| renumbering | `first_uid`, `FRIT.uid`, `FTYP.type_id` follow the canonical renumbering of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md); `vbf link` remaps them and merges `PGLM` (language rows unified by `(lang_id, dialect)` with identical pins, otherwise `ERR_TRANSLATE_LINK_ABI_MISMATCH`; block rows concatenated in the input order recorded in the link report) |
| determinism | no timestamp, path, host name or random value in any of the sections; payload bytes must be reproducible (`ERR_TRANSLATE_NONDETERMINISTIC` when two builds of one block differ) |
| strip | `vbf strip` keeps `PGLM`, `FTYP`, `FRIT`, `FPAY` (they are core) and removes `EMHT` |

# 11. Verifier Check 19 `polyglot` (V19.nn)

Rule ids follow the policy of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) (`V<check>.<nn>`, never renumbered, new rules append). All failures map to `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with the payload of Section 6 of that file; the finer cause is the `PolyglotError` member named in the last column.

| Rule | Statement | Cause |
| :--- | :--- | :--- |
| V19.01 | `POLY` declared iff kind 17 present; any of kinds 18, 19, 20 or an operation of Section 8 without `POLY` | - |
| V19.02 | `PGLM.version` is not 1; reserved flag bits set | - |
| V19.03 | language rows not strictly ascending, `lang_id` 0 or above 63, or a block row naming a `lang_id` that has no language row | `ERR_TRANSLATE_PIN_FILE_INVALID` |
| V19.04 | pins not strictly ascending by `(role, tool_id)`, more than 8 pins, `hash_policy` above 2, `sha256` non-zero with policy 1 or zero with policy 0 or 2 | `ERR_TRANSLATE_PIN_FILE_INVALID` |
| V19.05 | `tool_id` outside the closed provider table, or not a provider of that language (Section 2.2 and the per-language provider list) | `ERR_TRANSLATE_PROVIDER_NOT_IN_TABLE` |
| V19.06 | block index sequence broken, ranges overlapping, descending or outside the local entities | `ERR_TRANSLATE_BLOCK_SCOPE_VIOLATION` |
| V19.07 | `kind`, `mode`, `level` or `isolation` outside its registry, or a mode that the language does not support (translational engine Section 3.5 matrix) | `ERR_TRANSLATE_PIPELINE_MODE_CONFLICT` |
| V19.08 | block flag `DIRECT_PATH` with `nent` not 0, or with `PIVOT_DIRECT_FORBIDDEN` set in `PGLM.flags` | `ERR_TRANSLATE_PIPELINE_MODE_CONFLICT` |
| V19.09 | `text_sha256` not 32 bytes of the block, or two blocks of one language and equal hash with different entity counts | - |
| V19.10 | `payload_first`/`payload_count` outside `FPAY`, or overlapping ranges of two blocks | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` |
| V19.11 | block `level` lower than implied by its `FPAY` or `FRIT` use | - |
| V19.12 | an `FTYP` row with `marshal` X that appears in the signature of an entity with a block (`ENTY` row in a block range) exported or imported across a block boundary | `ERR_TRANSLATE_MARSHAL_UNSUPPORTED` |
| V19.13 | `FTYP` rows not ascending by `type_id`, an id beyond the type table, a referenced type not earlier, a row for an unused type | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` |
| V19.14 | `fkind` not in 1 to 15, a field value outside its table (`enc`, `niche`, `layout_src`, `rank` 1 to 15, `order`, `lbound`, `repr`), `flags` reserved bits set | - |
| V19.15 | an `FTYP` row whose lowered `TYPS` entry has the wrong shape (for example `fslice` not `struct { ptr, intptr }`, `fdyn` not `struct { ptr, ptr }`, `fcomplex` not `vec(f32|f64, 2)`) | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` |
| V19.16 | `fclass` `dtor` not naming a local function, `nslots` above 4096, `base` forming a cycle | `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH` |
| V19.17 | `FRIT` row for an entity that is not `IMP_NATIVE` of namespace `0x46525400 + lang_id`, `rt_id` undefined in the engine tables, or rows not ascending | `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` |
| V19.18 | `FRIT.cap` differs from the entity `cap`, `exec_class` not 0 to 2, `abi` not 0 or 1, `sig` differs from the entity type | `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN` |
| V19.19 | `FRIT.domain` above 63 or a domain entered but never declared by any `FRIT` row | - |
| V19.20 | `frt.enter` and `frt.leave` not paired on every path of a function (balanced per domain, checked on the block graph; an `invoke` unwind path leaves too) | `ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED` |
| V19.21 | `pay.run` immediate outside `FPAY`, or its callee type differs from the `sig` of the run entry row of the payload | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` |
| V19.22 | `exc.class` operand not a pointer, or used outside a pad-reachable block | `ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED` |
| V19.23 | `frt.poll` in a function marked `PURE` | - |
| V19.24 | `FPAY` rows not ascending, `kind` above 7, `len` 0 or above `2^26`, `tool_pin` outside the language pins, sum above `2^28`, bytes beyond the section | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` |
| V19.25 | `FPAY.sha256` differs from the SHA-256 of the bytes (checked at the safe level) | `ERR_TRANSLATE_PAYLOAD_HASH_MISMATCH` |
| V19.26 | a payload of `kind` 5 whose language section vetting rules fail (the vetting is run by the loader's closed vetting table, translational engine Part 24; it is a pure syntactic check) | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| V19.27 | `EMHT` rows not ascending, a uid that is not a local function, `nhint` 0 or above 64, tags not ascending or unknown with a non-zero reserved value | - |
| V19.28 | `EMHT` present without `OPTIONAL` set in the table entry, or in a module whose core has no function | - |
| V19.29 | an entity of a block with `isolation` 3 or 4 whose signature contains a pointer-class type that is not a descriptor of marshal class V or H (pointers cannot cross a process or wasm boundary) | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` |
| V19.30 | a call edge from a block of isolation 0 to a block of isolation 3 or 4 that does not go through an ASYNC `FRIT` entry | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` |
| V19.31 | boundary call depth: the static call graph across block boundaries contains a cycle of blocks through `native_transpile` bodies deeper than the limit (Section 12) | `ERR_TRANSLATE_BLOCK_CYCLE` |
| V19.32 | a lowered body with an operation that reads or calls a function through a value that traces to a string constant (a constant `DATA` text used as a callee or type selector): the reflection rule PGX-2, checked on the use-def chain of `faddr`, `gaddr` and `call.ind` operands | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| V19.33 | the language rows of a linked module disagree on pin or dialect for one `(lang_id, dialect)` | `ERR_TRANSLATE_LINK_ABI_MISMATCH` |
| V19.34 | canonical level: a block with `nent` 0 and no payload and no `DIRECT_PATH`, a language row that no block uses, a pin no section refers to | - |
| V19.35 | canonical level: `FRIT` rows for imports no function references | - |
| V19.36 | decoding bounds: any count above the limits of Section 12, any count that exceeds the remaining bytes of the section | `ERR_TRANSLATE_BLOCK_LIMIT_EXCEEDED` |

Checks 1 to 3 (`container`, `features`, `encoding`) apply to the new sections like to any other; check 2 requires `POLY` for kinds 17 to 20 and for the operations; check 9 (`opcode`) accepts `FE 1F0` to `FE 1F4` only with `POLY`.

# 12. Limits

| Quantity | Limit |
| :--- | :--- |
| languages per module | 32 |
| pins per language | 8 |
| blocks per module | 4096 |
| entities per block | `2^22` (the `ENTY` limit) |
| `FTYP` rows | `2^20` |
| `fclass` vtable slots | 4096 |
| `FRIT` rows | `2^16`; foreign domains 63 |
| `FPAY` rows | 1024; one payload `2^26` bytes; all payloads `2^28` bytes |
| `EMHT` rows | `2^22`; hints per row 64 |
| block text (compile time, per block) | 4 MiB (the front end limit of [`../vdk/19-frontend-conformance-classification.md`](../vdk/19-frontend-conformance-classification.md) Section 19.4 applies to the unit) |
| boundary call depth (static and dynamic) | 8 |
| decompression ratio | the global VBF cap of 1024 applies to every section |

# 13. Errors

No new numeric code is introduced by this file: structural failures are `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), with the `PolyglotError` member of Section 11 (band `E1-1000..E1-1079`, [`../../engines/translational-engine.md`](../../engines/translational-engine.md) Part 28) as the cause; DCVBF-side failures use the `DcvbfError` entries listed in [`../dcvbf/24-foreign-recovery-records.md`](../dcvbf/24-foreign-recovery-records.md) Section 7.

# 14. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`6-operation-set.md`](6-operation-set.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`33-polyglot-worked-example.md`](33-polyglot-worked-example.md) · [`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md) · [`../dcvbf/24-foreign-recovery-records.md`](../dcvbf/24-foreign-recovery-records.md) · [`../../engines/translational-engine.md`](../../engines/translational-engine.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 18.11

---

# 15. GPU Device Addenda (add-only; PENDING CONVENTION R15-POLY-09, R15-POLY-10)

- **NOTE**: added for the GPU base languages of the translational engine (Parts 31 to 39 of [`../../engines/translational-engine.md`](../../engines/translational-engine.md), owner decision 2026-11-21). Nothing above changes for a module without a device payload. Byte-level definitions of `GPUM`, `fdevptr`, `fdevview` and the rules `V19.37` to `V19.44` are in Part 38.2 of that document and are summarised here so that this file lists every number it owns. Status **DESIGN**; the owner confirms the numbers (checked free on 2026-11-21: nothing else in `docs/` claims them).

| Item | Value | Core | Notes |
| :--- | :--- | :-: | :--- |
| `lang_id` | `19` `cuda`, `20` `ptx`, `21` `sass`, `22` `hip`, `23` `amdgcn`, `24` `opencl_c`, `25` `sycl`, `26` `spirv`, `27` `glsl_compute`, `28` `wgsl`, `29` `msl`, `30` `hlsl`, `31` `triton`, `32` `rust_gpu` | - | from the range `19..63` of Section 2.1; `33..63` stay reserved |
| `tool_id` | `23` `nvcc`, `24` `nvrtc`, `25` `ptxas`, `26` `cuobjdump`, `27` `nvdisasm`, `28` `cuda_driver`, `29` `hipcc`, `30` `hip_runtime`, `31` `icpx`, `32` `level_zero_loader`, `33` `opencl_icd`, `34` `glslang`, `35` `spirv_as`, `36` `spirv_val`, `37` `spirv_dis`, `38` `spirv_opt`, `39` `naga`, `40` `tint`, `41` `dxc`, `42` `metal_tool`, `43` `metallib_tool`, `44` `metal_framework`, `45` `vulkan_loader`, `46` `webgpu_impl`, `47` `llvm_spirv`, `48` `ocloc`, `49` `triton_compiler`, `50` `rust_gpu_backend`, `51` `cuda_oxide` | - | from `23..127`; `52..127` stay reserved; library providers are probed by the toolchain (engine Part 32.1) |
| `role` (Section 2.3) | add `7` validator, `8` inspector | - | `spirv_val` is a validator; `cuobjdump`, `nvdisasm`, `spirv_dis` are inspectors |
| section kind `21` `GPUM` | GPU kernel table (signature, launch bounds, numerics mode, payload rows per target and architecture) | yes | from the reserved core range `21..30` of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5; `22..30` stay reserved |
| required feature bit `19` `GPUX` | device payloads or `GPUM` or `fdevptr`/`fdevview` present; **implies `POLY`** (bit 18) | - | bits `20..31` stay reserved |
| `FPAY` `kind` (Section 6) | `8` ptx text, `9` cubin, `10` spirv words, `11` hsaco, `12` msl source, `13` metallib, `14` dxil container, `15` wgsl text | yes | `V19.24` reads "kind above 7" for modules without `GPUX`, "above 15" with `GPUX`; kinds `8..15` require `GPUX` |
| `FTYP` `fkind` (Section 4) | `16` `fdevptr` (space, elem, align, access), `17` `fdevview` (elem, rank, layout) | yes | `V19.14` reads "not in 1 to 15" without `GPUX`, "not in 1 to 17" with it |
| `PGLM` `flags` (Section 3) | bit `3` `HAS_GPU` | yes | bits `4..7` stay zero |
| native namespace ids | `0x46525400 + lang_id` for `lang_id` 19 to 32 (`0x46525413..0x46525420`), and `0x47505501` for the common device intrinsics `dev_*` (`rt_id` 1 to 16) | - | inside the reserved `0x46525401..0x4652543F` for the first; `0x4750....` is unused elsewhere |
| extension opcodes | **none claimed**: `1F0..1F4` are taken by Section 8, and `1E9..1FF` is reserved for the math family in [`29-float-math-number-theory-and-complex-operations.md`](29-float-math-number-theory-and-complex-operations.md); device work is expressed by `NATIVE` imports and existing operations | - | avoids a third claimant of that range |
| verifier rules | `V19.37` to `V19.44` (feature coherence, `GPUM` structure, payload/target consistency, parameter/type match, kernel-body restrictions, `dev_*` placement, numerics consistency, pointer spaces) | - | causes are `GpuTranslateError` members (`E1-1100..E1-1139`) under `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) |
| limits | kernels per module `2^16`; parameters per kernel 255; payloads per kernel 16; `GPUM` size `2^26`; `FPAY` limits of Section 12 apply unchanged to device payloads | - | |

Canonical form and hashing (Section 10) extend as follows: `GPUM` rows are in `uid` order, payload rows ascending by `(target_id, isa_level)`, a module with device payloads hashes them like any `FPAY` row; the **seal** (vvm 33 Section 8) binds payload bytes and the pins of the producing providers.

---

# 16. Unified 64-Bit Framing, `0x04` Translational Engine, and `0x82`–`0x84` Polyglot Containers (Additive)

The polyglot sections above integrate with the **Unified 64-Bit (8-Byte) Word Framing** (`[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]`, UVCF `Domain 26` subtype `3`, `N=64`):

| Aspect | Specification |
| :--- | :--- |
| **`0x04` Translational Engine Modes** | Governs **Pure Vetra**, **Mixed (Vetra + Foreign)**, and **Pure Foreign** units across two symmetric pipelines: **Forward** (`Foreign -> VBF/DCVBF -> Machine Code`, lowering `PGLM`/`FTYP`/`FRIT`/`FPAY`/`GPUM` into native/device code) and **Reverse** (`Vetra/VBF/DCVBF -> Target Source -> Compile & Exec`, emitting target-language source via `EMHT` and `.vemt` tables). |
| **`0x82`–`0x84` & `0x85`–`0xFF` Mapping** | `0x82` Dynamic Packages; `0x83` Dynamic Imports (`IMPI`/`FRIT`/`RIMP`); `0x84` Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl` and Foreign `PGLM`/`GPUM`); `0x85–0xFF` Dynamic Workspace/3rd-Party/FFI/JIT; `0x81` DCVBF Comments/Docstrings/Trivia. |
| **UVCF Bulk Storage & `FPAY`/`FTYP`** | Large `FPAY` payloads, `FTYP` tables, and `INOD`/`ELNK` DAG arrays use UVCF ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) with `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap), `encrypted=1`, and `sealed=1`. |
| **`0x00` 56-Bit Error Band & `adv-math-calc`** | `PolyglotError` (`E1-1000..E1-1079`) and `GpuTranslateError` (`E1-1100..E1-1139`) encode in the `0x00` 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`, `ns` `0..16777215`). Foreign math/tensor blocks linked to `0x84` containers carry `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` (`0x21`) domain/codomain, differentiability, piecewise breakpoints) and `GRAD(42)`/`GRPH(8)`/`INOD(16)`/`ELNK(41)` DAGs. |
