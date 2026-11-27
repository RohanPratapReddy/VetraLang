# VBF: STREAMING LAYOUT, INCREMENTAL MERGE AND THE ASYNC PIPELINE

- **NOTE**: Status **DESIGN**, revision 2.1. Defines the **stream form** of a VBF module (flag `STREAM`, feature `STRM`), the canonical finish step, incremental module merge and the async protocol between the producer and the consumers (verify, compile, JIT, load, execute). The library parts are `stream`, `merge`, `async_pipeline` of `platform/vbf/src`.

## Table of Contents

1. [Stream Form](#1-stream-form)
2. [Declaration Index Records](#2-declaration-index-records)
3. [Hashes](#3-hashes)
4. [Incremental Module Merge](#4-incremental-module-merge)
5. [Async Protocol](#5-async-protocol)
6. [Canonical Form and Seal](#6-canonical-form-and-seal)
7. [Cross-Links](#7-cross-links)

---

# 1. Stream Form

| Part | Rule |
| :--- | :--- |
| header | the 96-byte header with `flags` bit 2 `STREAM` and required feature `STRM` (bit 16); `file_size`, `section_count` and hashes are zero until the trailer; no section table follows |
| body | a sequence of **chunks**: `kind` ULEB, `flags` u8, `len` ULEB, payload, `check` (first 4 bytes of SHA-256 of the payload); every chunk is independently decodable given the earlier chunks |
| pool chunks | `TYPS`, `CNST`, `DATA` chunks are **append segments**: indexes continue from the previous segment, so a function record may use only entries already present (the producer emits a pool segment before the first record that needs it); bulk `CNST`, `DATA`, tensor, `INOD`/`ELNK`, and 64-bit `FREC` (`Domain 26` subtype `3`, `N=64`) chunks use **UVCF** 8-byte header factoring (`[Count:32 | Value:32]` + `K*N`) |
| record chunks | `DIDX` log chunks and `FREC` chunks (Section 2); `FREC` instructions may use Unified 64-Bit Word Framing (`[Classifier:8 | Header:24 | Payload:32]`) |
| optional chunks | non-core sections (`DIAG`, `DBGL`, `DBGS`, `DBGI`, `MACX`, `PERR`) are chunks keyed by function uid, emitted right after their `FREC` |
| trailer | `TRLR` (kind 31): chunk count, record counts, `core_hash`, `full_hash`, a flag `complete`; absence of the trailer means the stream is open or was cut |
| compression | per chunk (`comp` in `flags`, VLZ or none, or UVCF `compressed=1` `[codec:16][raw_length:64][frame]` with `1024×` cap); a chunk under 64 bytes is never compressed |

A reader never needs to see the end of the stream to use a completed function.

# 2. Declaration Index Records

`DIDX` payload = records, each `op` u8 then fields (ULEB):

| op | Name | Fields | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | declare | kind (4-bit entity kind), signature type index, flags | assigns the next provisional uid |
| 1 | define | uid, chunk sequence number, `lhash` (16 B) | the body of uid is in that `FREC` |
| 2 | poison | uid, error code (`0x00` 56-bit `err.vrg`: `[0x00:8 \| ns:24 \| local:32]`), anchor | the definition failed; see `PERR` |
| 3 | instance | uid, generic uid, `INST` row index | monomorphized instance declared |
| 4 | supersede | uid, chunk sequence number, `lhash` | a redefinition (JIT re-emit, hot patch); the old record stays in the stream, consumers use the newest |

The log is append-only; the canonical form keeps only the final state.

# 3. Hashes

| Hash | Over | Use |
| :--- | :--- | :--- |
| `lhash` (16 B) | the `FREC` payload with uids in **stream-provisional** form, domain prefix `vbf/lhash` | cache key during one build, await handle (Section 5) |
| `chash` (32 B) | the function's canonical record after the canonical renumber, in the order of the module canonical traversal | persistent cache key across builds and merges; equals the leaf hash of the function's slice of `FLOW` |
| `core_hash` | unchanged rule ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) | computed only on the canonical form |

Backend caches key compiled machine code by (`chash`, target, optimization level, back-end version); a stream consumer without canonical numbering keys by (`lhash`, same).

# 4. Incremental Module Merge

| Rule | Statement |
| :--- | :--- |
| operation | `merge(A, B)` appends the entity, type and constant segments of `B` into `A` with a remap table, resolves `IMPI` rows of either side that name the other's `core_hash`, appends `B` records with remapped uids; no record of `A` is rewritten (only the log gains `supersede` or resolved-import records) |
| incremental | merging module after module costs the sum of their sizes; the merged result is valid after every step; `merge(merge(A, B), C)` equals `merge(A, B, C)` after canonical finish (associativity of [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 6) |
| link-time whole-program passes | run over merged records only, function by function in a bottom-up call order: **inliner** (callee record spliced into caller block structure, anchors and `DBGI` frames kept), **dce** (functions and globals unreachable from roots dropped; roots = exports and entry), **icf** (identical `chash`), **devirtualize** (variant sets and closed-world calls) |
| memory | the passes hold the call graph (from `DIDX` and call operations) plus one caller and one callee record at a time |
| output | a new module with a new `core_hash` after canonical finish |

# 5. Async Protocol

| Topic | Rule |
| :--- | :--- |
| roles | **producer** (front end or merge) appends chunks; **consumers** (verifier, compiler, JIT, loader, executor) read them; consumers may run concurrently and in different threads or processes |
| completion | a function is **complete** when its `FREC` chunk check passes and its `define` record is appended; a chunk is visible to consumers only after both are durable (single release store of the stream length) |
| await | `await(handle)` where handle is a uid (stream-local) or an `lhash`; returns `ready(record)`, `poisoned(error)`, `cancelled` or `open` (not yet declared); `poll(handle)` is the non-blocking form; consumers learn new work from `subscribe(from_sequence)`, an ordered feed of chunk sequence numbers |
| ordering | chunks have a total order (sequence number); a record never references a later pool entry or a later uid it has not been declared (declare precedes any use); `define` order is the producer's emission order and carries **no** dependency meaning beyond declare-before-use; consumers must not assume callees are defined before callers |
| verify | verification is per chunk: container check, then the function checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) with callee signatures only; the module-level checks (exports, cycles, closed world) run at the trailer |
| compile and JIT | the scheduler keys jobs by `lhash`; a caller is compiled with call stubs for callees not yet compiled (stub resolves through the callee's await); hot functions are re-emitted with `supersede` and the old code is replaced at a safepoint |
| load and execute | a function may run as soon as its record is compiled; a stub of an undefined callee blocks the calling thread on `await`, a stub of a poisoned callee raises `E_decl_poisoned` (registry reuse, no new code) |
| cancellation | `cancel(handle)` marks queued jobs cancelled; running jobs finish or check a cooperative flag between blocks; a cancelled `define` is not a failure of the module; `cancel_all` closes the stream with `complete = 0` |
| error propagation | an error in function `f` poisons only `f` (and any instance of `f`); a consumer waiting on `f` receives `poisoned`; callers compiled with a stub for `f` still run until the stub is reached; a stream error (bad check, truncated chunk) fails the whole stream: all pending awaits return the stream error, completed functions already run remain valid |
| backpressure | the producer may emit at most `window` uncollected chunks (default 64) before it awaits a consumer slot |
| fast-ctrl & IRQs | async dispatch (`await`, `poll`, `subscribe`, `cancel`) for `n >> 10,000` serial/parallel tasks is backed by classifier `0x01` (3-byte ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` + 4-byte bands/wave descriptors) and `0x80` User Custom IRQs (`R3<->R3`, with capability-gated `0x80->0x01` chaining) |
| determinism | the canonical result does not depend on consumer timing; only the stream order of `define` records does, and the canonical finish sorts it away |

# 6. Canonical Form and Seal

`finish` (linear, streaming over the chunks) performs: collapse `DIDX` log to `ENTY`; renumber by the canonical traversal ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3); fold `FREC` into `FLOW`; compute `chash` per function, section leaf hashes, `core_hash`, `full_hash`; write the section table and clear `STREAM` and `STRM`. A sealed module and any module that is stored or shipped is canonical; a stream form is a working form only and **is never sealed**. A module that still has `STREAM` set is refused by `vbf strip`, `seal` and the VRE rematerialization (`container` check).

Inode records (`INOD`, kind 16) are emitted as chunks right after their `FREC`; `subtree_end` and edge fix-ups are append-only trailer patches, see [`26-inode-linked-structure.md`](26-inode-linked-structure.md) Section 4; merge renumbering of inode ids is in its Section 6.

# 7. Cross-Links

[`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)
