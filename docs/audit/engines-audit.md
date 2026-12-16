# Engines (`vetra/vdk/tools/vetrac/engines`, `vetra/vdk/tools/vetrac/lookups`)

Audit by reading of the engines added in commit f83282bf (the recovery point), compared with `vetra/vdk/vre/vlib`. Nothing
here is verified by compiling. Since the audit started the trees moved from `vdk/vre/{engines,lookups}` to
`vdk/{engines,lookups}` (commit b6bef3cf); paths and line numbers below are from after the move, before any cleanup.

Classes: real, partial, stub or imitation (returns constants, reports success without doing the work, in-memory stand-in for a
system effect, toy cryptography), duplicate (same function as another unit).

## Counts before cleanup

| Package | Files | Lines | Overall |
| :--- | ---: | ---: | :--- |
| `pipe` | 2 | 2,999 | mostly real; a few imitation entry points |
| `re` | 2 | 8,901 | mostly real; serial functions named parallel |
| `security` | 5 | 489 | duplicates, toy AEAD and CSPRNG, imitation attestation |
| `dsa` | 6 | 432 | duplicates of `_base/algorithm` and `_base/container` |
| `cache` | 5 | 307 | one unit better than vlib, rest duplicate or imitation |
| `database` | 6 | 245 | imitation tree and FSM, partial MVCC |
| `testing` | 5 | 195 | duplicates of `_base/diag` and `_base/crypto` |
| `compression` | 5 | 194 | classify and plane split real; routes to missing codecs |
| `distributed` | 3 | 140 | partial Raft; Lamport clock and PN counter real |
| `swarm_dcompute` | 3 | 131 | header codec real; lease machine partial |
| `network` | 3 | 110 | lossy timer wheel and filter |
| `compilation` | 3 | 103 | imitation register allocator |
| `agent_orch` | 3 | 101 | imitation orchestrator |
| `system_mesh` | 3 | 91 | duplicate breaker, imitation lifecycle |
| `agent_graph` | 3 | 85 | imitation superstep machine |
| `tensor` | 4 | 282 | partial duplicates without shape checks |
| `math` (with the older grad code) | 258 + 23 | 13,672 + 10,494 | handled separately, see "Math trees" |

`pipe` and `re` predate f83282bf and back `_base/pipe` and `_base/re`. The other packages came with f83282bf.

## After cleanup

Nothing here was compiled. The line numbers in "Findings" describe the code before cleanup. `math` is not part of this
cleanup (see "Math trees").

| Package | Files | Lines | What is there now | Still missing from the design documents |
| :--- | ---: | ---: | :--- | :--- |
| `pipe` | 2 | 2,972 | the parser as before, without the hook and handler imitations; `*_parallel` documented as serial | parser pass hooks, fork join handling, any parallel execution |
| `re` | 2 | 8,901 | as before; plans report a serial run, required parallelism fails | clone runtime for parallel matching |
| `security` | 5 | 421 | X25519 and HKDF key exchange with confirmation, session state machine, attestation checks | quote signature verification (refused), the rest of the security document |
| `dsa` | 5 | 242 | engine configuration, kernel dispatch into `_base/algorithm`, documented state graph | kernels beyond int64 sort, search and selection |
| `cache` | 4 | 265 | slot descriptors, paged sequences with copy on write, documented state graph; policies in `_base/encoding/cache_policies` | tier movement, persistence, distributed cache |
| `testing` | 4 | 264 | benchmark statistics and comparison, state machine coverage checks | fuzzing engine, formal verification |
| `compression` | 5 | 222 | block classes, filters, block store over LZ4 and DEFLATE with CRC32C | neural and archive codecs, seek checkpoints, tiering |
| `database` | 5 | 545 | log record format, versioned rows with commit checks and redo recovery, slotted pages | ART, LSM store, SQL and query execution, wire protocols, marker based SSI, locks, two phase commit, checkpoints, storage I/O |
| `distributed` | 4 | 339 | Raft election, replication and commit handlers; Lamport clock; PN counter | snapshots, membership changes, transport, persistence |
| `swarm_dcompute` | 3 | 255 | task lease with fencing, quorum votes, checkpoint and handoff over `stdlib/loom/sysdgn` | transport, scheduler, checkpoint data |
| `network` | 4 | 232 | idle connection pool, crawl frontier; timer wheel in `_base/time` | reactor, TLS, HTTP engines, URL canonicalization, robots rules, DOM arena, packet ring |
| `compilation` | 4 | 299 | straight line IR passes and x86-64 emission with linear scan allocation | control flow, spilling, other targets, front end, executable mapping |
| `agent_orch` | 3 | 242 | task graph waves and failure propagation, capability and step guard, orchestration state machine | model and tool calls, code confinement |
| `system_mesh` | 3 | 156 | node lifecycle with guards and timers over `stdlib/loom/sysdgn` | failure detector messaging, isolation and drain effects |
| `agent_graph` | 4 | 246 | bulk synchronous supersteps with messages, approval pauses and checkpoints; rank fusion | persistence, graph definition and routing layer |
| `tensor` | 4 | 327 | checked float64 matrix operations, einsum over two matrices, symmetric eigenvalues | other element types and ranks, vector or accelerator kernels |

The fourteen packages added by f83282bf (all rows but `pipe` and `re`) went from 57 files and 2,905 lines to 57 files and
4,055 lines. Supporting changes in `vlib`: `_base/encoding/cache_policies` (S3-FIFO, ARC, W-TinyLFU), copy on write in the
paged block table of `cache_store`, and `HierarchicalTimerWheel` rewritten as a cascading wheel.

Since 2026-12-04 `distributed`, `swarm_dcompute`, `system_mesh`, `agent_orch`, `agent_graph`, `database` and `tensor` are in
the form `mvc` builds, with fixed capacities; their line counts above are from before (`mvc.md`,
"Non-math engines in the form `mvc` builds").

A script resolved all 7,827 relative `$import` paths under `vetra` and `tests`: none is unresolved. Resolution of paths and
names is not a type check.

## Findings

### security
- `const_time.vtra`: `ct_select_u64`, `ct_eq_u8_list`, `secure_zero_u8` duplicate `ct_select_u64`, `ct_bytes_eq`,
  `zeroize_bytes` in `_base/crypto/core.vtra:156-180`.
- `primitives.vtra`: SHA-256, HMAC, HKDF and ChaCha20 duplicate `Sha256Hasher`, `HmacSha256`, `HkdfSha256`
  (`_base/crypto/crypto_hash_mac_kdf.vtra`) and `ChaCha20Cipher` (`_base/crypto/ciphers_signatures_rng.vtra`).
- `primitives.vtra:231` `aead_seal`: toy construction (ChaCha20 plus a truncated HMAC under the same key over
  nonce, aad and ciphertext with no length framing, so bytes can move between aad and ciphertext). Real replacement:
  `ChaCha20Poly1305Aead`.
- `primitives.vtra:275` `CsprngState`: SplitMix64 presented as a CSPRNG. Replacement: `ChaCha20Csprng::from_os`.
- `enclave_kex.vtra:20` `verify_attestation_quote`: accepts any signature of 32 bytes or more. Imitation.
- `enclave_kex.vtra` `KexFsm`: takes input key material from the caller; no key exchange happens. Partial.

### dsa
- `containers.vtra`: `DsaSlabPool` (`_base/container/ds/core/core.vtra:352`, which also has generations), `MinHeapI64`
  (`_base/container/ds/heap`), `FenwickTree` (`ds/tree/range_query.vtra:424`), `DisjointSet`
  (`ds/graph_sparse/dsu.vtra:15`), `BloomFilter` (`ds/hash/probabilistic.vtra:93`): duplicates.
- `sort_search.vtra`: `binary_search_i64` (`_base/algorithm/search/search.vtra:479`), `quickselect_i64`
  (`search/selection.vtra:524`, which reports an out of range k), quicksort (`_base/algorithm/sort`): duplicates.
- `graph_string.vtra`: `kruskal_mst` (`algorithm/graph/mst_flow_matching.vtra:191`), `kmp_search`
  (`algorithm/string_algo/matching.vtra:417`, returns every match), `z_algorithm` (`matching.vtra:481`): duplicates.
  `GraphEdge` duplicates `AlgoEdge`.
- `fsm.vtra:17` `step_exec`: counts an operation as done without doing one. Imitation.

### cache
- `general.vtra` `S3FifoCache`: a working S3-FIFO (small, main and ghost queues). `_base/encoding/encoding_ext.vtra:207`
  declares an `S3FifoCache` that does not implement the policy; the engine one is the better of the two and belongs in
  vlib. The neighbouring `WTinyLfuCache`, `ArcAdaptiveCache` and `ClockProCache` there are imitations too.
- `general.vtra` `CountMinSketch`: duplicate of `ds/hash/probabilistic.vtra:457`. The header also claims a
  `ConsistentHashRing` that is not there (`_base/crypto/non_crypto_hash.vtra:581` has one).
- `ai_state.vtra` `KvBlockTable`: duplicate of `PagedKvBlockTable` (`_base/encoding/cache_store.vtra:271`); neither
  copies a shared block on write (`ai_state.vtra:43` only raises the count).
- `fsm.vtra:17` `transition`: allows any transition. Imitation.

### database
- `btree_art.vtra:7` `BPlusTree`: a sorted array, no tree. Imitation; real tree: `_base/container/ds/tree/btree.vtra:506`.
- `buffer_lsm.vtra` `LsmMemTable`: unsorted linear list, no flush or merge. Partial.
- `query_mvcc.vtra:21` `MvccManager.write`: versions are visible at once, no transaction, no conflict detection. Partial.
  `vec_sum_gt_f64` is real. `types.vtra` declares `WalRecord` but there is no log.
- `fsm.vtra:15` `commit`: commits from any state, counts it. Imitation.

### testing
- `harness.vtra` `TestRunner`: duplicate of `_base/diag/testing_lint.vtra:36` and `_base/diag/testing/runner.vtra:51`.
- `bench_fuzz.vtra`: `snapshot_fnv64` (`Fnv1a64Hasher`), `fuzz_mutate_bytes` (`_base/diag/diag_ext.vtra:115`),
  `SplitMix64`, `compute_bench_stats`: duplicates or small helpers.
- `verify.vtra`: only a coverage bit list; `types.vtra` declares `VerifyVerdict` but nothing verifies.

### compression
- Real: `classify_block`, `plane_split_4` and `plane_unsplit_4`, delta codecs.
- `crc32c_bytes` duplicates `Crc32Castagnoli` (`_base/crypto/non_crypto_hash.vtra:490`). Zigzag helpers are copies of
  several private ones in vlib.
- `codecs_archive.vtra:9` `route_block`: selects `Neural` and `Zstd`, which this engine does not implement. The choice is
  harmless data, but nothing can act on it. `BlockDirectory` is an append list.

### compilation
- `ir_codegen.vtra:25` `linear_scan_alloc`: assigns `i % num_regs` without reading the live ranges, so overlapping values
  share a register. Imitation.
- `opt_const_fold`: folds only an add of the two constants just before it. Partial. `emit_target_ret_opcode`: real.

### network
- `core_net.vtra:23` `TimingWheel.schedule`: one id per slot (a second timer overwrites the first) and long delays wrap.
  Duplicate in purpose of `HierarchicalTimerWheel` (`_base/time/timers_stopwatch.vtra:109`).
- `core_net.vtra:51` `CuckooFrontier`: when both slots are taken it silently drops an earlier entry.
  `CuckooFilter` exists in `ds/hash/probabilistic.vtra:320`.
- The header claims `ReactorRing`, `SwissConnPool` and `DomArena`; they are absent.

### distributed
- `RaftNode`: term and vote rules only; the vote check ignores the candidate log, `consensus_crdt.vtra:50`
  `become_leader` needs no votes, no log replication or commit. Partial.
- `LamportClock`, `PNCounter`: real, no vlib equivalent (`PNCounter.value` has no merge). The claimed token bucket is absent.

### swarm_dcompute
- L3 10 byte header codec: real.
- `fabric_dcompute.vtra:51` `grant`: grants from any state; `accept_commit` accepts a completed lease again. Partial.
  Compare `sd_fence_check` and `sd_lease_next` in `stdlib/loom/sysdgn/dcompute.vtra`.

### system_mesh
- `CircuitBreaker`: duplicate of `_base/errors/runtime/resilience.vtra:205` (which has a half open state).
- `mesh_fleet.vtra:47` `SwarmNodeLifecycleFSM`: unconditional transitions. Imitation. The claimed load balancer is absent.

### agent_graph, agent_orch
- `rrf_score`: real. `lcel_pregel.vtra:31` `step_bsp`: adds a number and calls it a superstep. Imitation.
- `orchestrators.vtra:9` `rewoo_assign_waves`: reads past the list when a task depends on a later one. Partial.
- `CodeActSandbox`: a capability mask test only.
- `orchestrators.vtra:52` `run_rewoo_cycle`: counts two model calls and reaches Done without calling anything. Imitation.

### tensor
- `tensor_matmul`, `tensor_elemul`, `tensor_dot`, `tensor_outer`, `tensor_softmax`: no shape checks (`tensor_dot`
  truncates).
- `diag_einsum.vtra:38` Jacobi eigensolver: third copy (also `jacobi_eigen_symmetric`,
  `_base/algorithm/math_nt/linalg_numerical.vtra:632`, and the math engine core).
- `diag_einsum.vtra:117` `einsum_eval_2d`: returns a 1x1 zero for any equation it does not know. Fake result.
- `ops.vtra` and `diag_einsum.vtra` use `stdlib/math/core`, listed as imitation in `libraries.md`.

### pipe, re
- Parsing, layout, the regex engine and the rule tables are real code or data.
- `re/parser.vtra:2769-2810` `regex_*_parallel` and `pipe/parser.vtra:1906-1930` `fpe_*_parallel`: serial wrappers; the
  policy argument has no effect.
- `pipe/parser.vtra:1933` `register_flowchart_parser_pass_hook` returns a handle and registers nothing; `:1942`
  `on_fork_branch_done` returns an xor of its arguments; `:1946` `flow_fork_rate_tick` returns its input. Imitations.

## Engine packages under `compl` (2026-12-03, `--check` of all 88 `vpi.vtra` files under `vdk/tools/vetrac/engines`)

- Every math package compiles. `calculus/grad/cn.vtra`, the autograd package and the shadow tree package were corrected for it.
  A method is only found when its structure is declared in the module of its `$impl`, so `AutogradContext` and
  `GradAccumulator` moved to `grad/ag/cx.vtra`.
- `pipe` and the old `re` surface do not compile. Both import standard library modules that do not exist
  (`encoding::unicode`, `hash::digest::sha256` under that name, `core::regex`) and use `$pl`, `$cls` and `$stmac` blocks;
  `pipe/parser.vtra` also has 141 `$if:` lines. Repairing them is a rewrite.
- Stopped by errors in `vlib`: `dsa` and `testing` (`_base/algorithm/sort/efficient.vtra`, the error list is cut at 100, so
  later faults in the engines would not show), `network` (`_base/container/ds/hash/probabilistic.vtra`, and the one error in
  `network/crawl_frontier.vtra` is the same function type mismatch), `swarm_dcompute` (`stdlib/loom/sysdgn/dcompute.vtra`).
- The other packages report only the missing `main` of a check without a program.
- `mvc`: every math engine file of that day used `str`, lists, `Result`, `Option` or `$impl`. The owner decided on
  2026-12-04 that engines are rewritten without them; the first kernels and one engine's catalog searches are in
  `math/plain` and `math/discrete/math/number-theory/plain.vtra`, measured in `mvc.md`. Later the same day all
  60 generated engines got such a shell (`plain.vtra`) over list free row kernels.

## Key exchange (`engines/security`, VF-07)

- Keys are copied on entry, never shared; the exchange gives its key to one session and wipes itself; the session performs
  seal, open and tag operations and releases no key; a revoked or halted session refuses everything; zero keys are refused.
- Open: structure fields stay visible (the language has no privacy); temporaries inside `vlib` primitives are not wiped
  (VF-17); the bound report data is an HMAC over the transcript, where the design page names a hash of nonce and channel key;
  attestation still always refuses (no signature verification); the primitives are not independently reviewed.

## Math trees

`vdk/tools/vetrac/engines/math`, `vdk/tools/vetrac/lookups`, `vlib/_base/math` and `tools/adv_math_gen` are being fixed by another agent after the move;
this cleanup does not edit them. Faults in the engines are described in `docs/engines/math-linking-plan/`. Catalog measurements
taken before the move:

- 2,048 extern declarations (988 distinct link names without an implementation) across `_base/math` `bd.vtra` files; most in
  functional-approx (89), integral (85), factor-expand (76), series (75).
- 223,046 text carrier rows (`Text { kind: 7`), 88,252 numeric row functions, 2 NaN wrappers, 550 bare `fs[0](x)` bodies.
- Out of range dispatch in `t.vtra` (`<slug>_nf`) returns 0.0, a fake value.
- Per package copies of the same helpers in `ex.vtra`. Sizes: `engines/math` 1.6 MB, `lookups` 59 MB, `_base/math` 62 MB.
- The generated grad engine stamps `DerivativeVerified` with no check, and its `GradShadowTree` is a second type of that
  name beside `grad/gst/tr.vtra`.

## Removal table

Everything removed is recoverable from f83282bf (paths there start with `vetra/vdk/vre/`).

| Path (under `vetra/vdk`) | Name | Reason | Replacement |
| :--- | :--- | :--- | :--- |
| `engines/math/calculus/grad/vpi.vtra` | `GRAD_ENGINE_NAME` (older value) | name clash when the two facades merged, never read | `GRAD_ENGINE_NAME` in `grad/config.vtra` |
| `engines/security/const_time.vtra` | `ct_select_u64`, `ct_eq_u8_list`, `secure_zero_u8`, `secure_zero_key` | duplicates, selects branched on a bool | `ct_select_u64`, `ct_bytes_eq`, `zeroize_bytes` in `_base/crypto/core` |
| `engines/security/const_time.vtra` | `ct_select_u8`, `ct_swap_u64` | no caller | `ct_select_u64` (a swap is two selects) |
| `engines/security/primitives.vtra` | `sha256_bytes`, `hmac_sha256`, `hkdf_extract`, `hkdf_expand`, `chacha20_block`, `chacha20_xor` and helpers | duplicates | `Sha256Hasher`, `HmacSha256`, `HkdfSha256`, `ChaCha20Cipher` in `_base/crypto` |
| `engines/security/primitives.vtra` | `aead_seal`, `aead_open` | toy construction | `ChaCha20Poly1305Aead` in `_base/crypto` |
| `engines/security/primitives.vtra` | `CsprngState` | SplitMix64 presented as a CSPRNG | `ChaCha20Csprng` in `_base/crypto` |
| `engines/security/enclave_kex.vtra` | `KexFsm`, `KeyMaterial` | no key exchange | `KexSession` (`security/key_exchange.vtra`) |
| `engines/security/enclave_kex.vtra` | `verify_attestation_quote` (old) | accepted any 32 byte signature | `security/attestation.vtra`, refuses with `ERR_SECENG_UNSUPPORTED` |
| `engines/security/types.vtra` | `SecError`, `CipherSuite` | codes clashed with the document's band | `SecurityEngineError` |
| `engines/dsa/containers.vtra` | `DsaSlabPool`, `MinHeapI64`, `FenwickTree`, `DisjointSet`, `BloomFilter` | duplicates | `_base/container/ds/{core,heap,tree/range_query,graph_sparse/dsu,hash/probabilistic}` |
| `engines/dsa/sort_search.vtra` | `binary_search_i64`, `quicksort_i64`, `quickselect_i64` | duplicates | `_base/algorithm/{search,sort}`; `engines/dsa/dispatch.vtra` picks the kernel |
| `engines/dsa/graph_string.vtra` | `kruskal_mst`, `kmp_search`, `z_algorithm` | duplicates | `_base/algorithm/graph/mst_flow_matching`, `_base/algorithm/string_algo/matching` |
| `engines/dsa/types.vtra` | `GraphEdge`, `SortPolicy` | only used by removed code; `AlgoEdge` is the same record | `AlgoEdge` in `_base/algorithm/core` |
| `engines/dsa/fsm.vtra` | `step_exec` | counted work that was never done | `fire` with the transition graph of the design document |
| `engines/cache/general.vtra` | `S3FifoCache`, `S3FifoEntry` | moved: better than the vlib one | `S3FifoCache` in `_base/encoding/cache_policies.vtra` |
| `engines/cache/general.vtra` | `CountMinSketch` | duplicate | `CountMinSketch[T]` in `_base/container/ds/hash/probabilistic.vtra` |
| `engines/cache/ai_state.vtra` | `KvBlockTable` | duplicate, no copy on write | `PagedKvBlockTable` (`_base/encoding/cache_store.vtra`, now with a free stack and `writable_block`); `PagedSequence` |
| `engines/cache/fsm.vtra` | `transition` | allowed any transition | `fire` with the graph of the design document |
| `engines/cache/types.vtra` | `CacheError`, `EvictionPolicy`, `CacheStats` | name clash with `_base/encoding/core` `CacheError`; unused | `CacheEngineError`, `CachePolicyStats` |
| `vre/vlib/_base/encoding/encoding_ext.vtra` | `S3FifoCache` (old) | not the policy: no frequency, no ghost queue | `cache_policies.vtra` |
| `vre/vlib/_base/encoding/encoding_ext.vtra` | `WTinyLfuCache`, `ArcAdaptiveCache` (old) | imitations (eight counters without admission; lists that only grow) | real versions in `cache_policies.vtra` |
| `vre/vlib/_base/encoding/encoding_ext.vtra` | `ClockProCache` | imitation (never removes, not CLOCK-Pro), no caller | none |
| `engines/testing/harness.vtra` | `TestRunner` | duplicate | `_base/diag/testing/runner.vtra` |
| `engines/testing/bench_fuzz.vtra` | `SplitMix64`, `snapshot_fnv64`, `fuzz_mutate_bytes` | duplicates | `SplitMix64Hasher`, `Fnv1a64Hasher`, `FuzzCorpusMutator`, `mutate_input` |
| `engines/testing/bench_fuzz.vtra` | `compute_bench_stats` | replaced | `bench_summarize` (`testing/bench_stats.vtra`) |
| `engines/testing/verify.vtra` | `FsmCoverageTracker` | replaced | `StmacModel` (`testing/stmac_check.vtra`) |
| `engines/testing/types.vtra` | `TestStatus`, `TestCaseResult`, `BenchStats`, `VerifyVerdict` | only used by removed code; nothing verifies | none |
| `engines/swarm_dcompute/fabric_dcompute.vtra` | `l3_encode_header`, `l3_decode_header`, `L3FrameHeader`, flag constants | duplicate with wrong field names (`msg_type` where the frame has `hdr_len`), no magic or version check | `sd_frame_write`, `sd_frame_read`, `FLAG_*` in `stdlib/loom/sysdgn/dcompute.vtra` |
| `engines/swarm_dcompute/fabric_dcompute.vtra` | `DComputeTaskLeaseLifecycleFSM` | granted from any state | `DComputeTaskLease` (`lease.vtra`) over `sd_lease_next` |
| `engines/swarm_dcompute/types.vtra` | `DComputeMsgType` (old values) | codes did not match the document | same name with the 14 documented codes |
| `engines/system_mesh/mesh_fleet.vtra` | `CircuitBreaker`, `CircuitState` | duplicate without half open state | `CircuitBreaker` in `_base/errors/runtime/resilience.vtra` |
| `engines/system_mesh/mesh_fleet.vtra` | `SwarmNodeLifecycleFSM` (old), `NodeFsmState` | unconditional transitions | `node_lifecycle.vtra` over `sd_node_next` with the documented guards |
| `engines/network/core_net.vtra` | `TimingWheel` | lost timers (one id per slot) and wrapped long delays | `HierarchicalTimerWheel` in `_base/time/timers_stopwatch.vtra`, rewritten as a cascading wheel (it was a linear list) |
| `engines/network/core_net.vtra` | `CuckooFrontier` | silently overwrote earlier entries | `CrawlFrontier` over `CuckooFilter` (`_base/container/ds/hash/probabilistic.vtra`) |
| `engines/network/types.vtra` | `EventKind`, `ReactorEvent`, `DomNode24` | declared for a reactor and DOM arena that do not exist | none (reactor and DOM arena are missing) |
| `engines/database/btree_art.vtra` | `BPlusTree` | sorted array named a B+ tree; duplicate name | `BPlusTree` in `_base/container/ds/tree/btree.vtra` |
| `engines/database/buffer_lsm.vtra` | `LsmMemTable` | linear list with no tables, flush or compaction | versioned rows in `mvcc.vtra` (the LSM store is missing) |
| `engines/database/fsm.vtra` | `DbEngineFSM` | commit set a flag and counted without any transaction | `MvccStore.commit` (`mvcc.vtra`) |
| `engines/database/query_mvcc.vtra` | `MvccManager` | no transactions, conflicts or visibility of uncommitted writes | `MvccStore`, `Txn` (`mvcc.vtra`) |
| `engines/database/query_mvcc.vtra` | `vec_sum_gt_f64` | plain loop unrelated to the engine, no caller | none |
| `engines/database/types.vtra` | `WalOp`, old `WalRecord`, `MvccVersion` | record with a checksum field nothing computed | `WalRecord` in the documented layout, `RowVersion` |
| `engines/compression/neural_blocks.vtra` | `crc32c_bytes` | duplicate | `compress_crc32c` (`_base/encoding/compression/support/checksum.vtra`) |
| `engines/compression/neural_blocks.vtra` | `BlockDirectory` | append list with no reader; nothing neural in the file | `BlockDirEntry` filled by `block_pack` |
| `engines/compression/codecs_archive.vtra` | `route_block`, `CodecId::Neural`, `CodecId::Zstd` | selected codecs that did not exist in the engine | `block_pack` (tries LZ4 and DEFLATE) |
| `engines/compression/codecs_archive.vtra` | `delta_encode_u8`, `delta_decode_u8`, `plane_split_4`, `plane_unsplit_4` | moved | `block_filter_apply`, `block_filter_undo` (`filters.vtra`) |
| `engines/compression/codecs_archive.vtra` | `zigzag_encode_i32`, `zigzag_decode_u32` | copy, no caller | `ProtobufWireCodec::zigzag_encode` and the vlib varint helpers |
| `engines/compression/types.vtra` | `SeekCheckpoint` | for a token coder that does not exist | none |
| `engines/compilation/ir_codegen.vtra` | `linear_scan_alloc` | assigned `i % num_regs` without reading live ranges | `llvm_linear_scan_regalloc` (`_base/algorithm/ecosystem/cpp_systems_algo.vtra`) over `ir_live_intervals` |
| `engines/compilation/ir_codegen.vtra` | `opt_const_fold` | folded only an add of the two preceding constants | `ir_const_fold` (`ir_passes.vtra`) |
| `engines/compilation/ir_codegen.vtra` | `emit_target_ret_opcode` | one opcode per target, no code generation | `compile_block` (`x86_emit.vtra`); other targets refused |
| `engines/compilation/types.vtra` | `TokKind`, engine `LiveInterval`, `IrInstr.alive` | no lexer; duplicate of `LlvmLiveInterval` | `LlvmLiveInterval` |
| `engines/distributed/consensus_crdt.vtra` | `RaftNode` (old) | elections without a tally or log check, leader by call, no replication | `RaftNode` (`raft.vtra`) |
| `engines/distributed/types.vtra` | `TransportProto`, `DistError::RateLimited` | unused; the claimed token bucket did not exist | `sd_bucket_take` (`stdlib/loom/sysdgn/components.vtra`) |
| `engines/tensor/diag_einsum.vtra` | `tensor_eig_jacobi_sym` | third copy of a Jacobi eigensolver, no convergence report | `tensor_eig_sym` over `jacobi_eigen_symmetric` (`_base/algorithm/math_nt/linalg_numerical.vtra`) |
| `engines/tensor/diag_einsum.vtra` | `einsum_eval_2d` (old) | five fixed equations; any other returned a zero matrix | general parser and evaluator, unknown equations fail |
| `engines/tensor/types.vtra` | `DType` | only float64 exists | none |
| `engines/agent_graph/lcel_pregel.vtra` | `AgentGraphPregelFSM` | added a number and called it a superstep; no vertices or messages | `PregelRun` (`pregel.vtra`) |
| `engines/agent_graph/lcel_pregel.vtra` | `rrf_score` | moved | `rank_fusion.vtra`, with `rrf_fuse` |
| `engines/agent_orch/orchestrators.vtra` | `rewoo_assign_waves` | one dependency per task, read past the list on forward dependencies, no cycle check | `RewooPlan.assign_waves` |
| `engines/agent_orch/orchestrators.vtra` | `run_rewoo_cycle`, `OrchMode` | counted two model calls and reached Done without calling anything | `HybridSkeletonBrainOrchestratorFSM.fire`, `note_model_call` |
| `engines/agent_orch/orchestrators.vtra` | `CodeActSandbox` | named a sandbox; only a mask test | `CodeActGuard`, with a step budget |
| `engines/pipe/parser.vtra` | `register_flowchart_parser_pass_hook`, `ParserPassHookHandle`, `FlowchartParserPassHookPoint` | returned an active handle without registering anything; no caller | none (parser pass hooks are missing) |
| `engines/pipe/parser.vtra` | `on_fork_branch_done`, `flow_fork_rate_tick` | returned an xor and its argument; no caller | none (fork join and rate limiting are missing) |
| `engines/re/parser.vtra` | clone counts in `rgx_plan_parallel` | reported clones that were never created | serial counts, `DegradeReason::SpawnDenied`; `ParallelMode::Require` fails with `ERR_RGX_CLONE_SPAWN_FAILED` |
