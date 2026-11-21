# Build plan: memory safety and `$vmem` (docs/engines/memory-safety.md and vmem-compressed-succinct-store-note.md)

Status source: `docs/engines/ledger/` (memory_safety.tsv, vmem_store.tsv, coverage.md; tool `vetra/platform/vdk/tools/spec_ledger`). Waves are ordered by dependency; the coverage report lists the open rows per wave. Rules for every wave: snake_case, no digits or hyphens or the words phase, plan, stage in names under vetra/, errors registered in the registry, small tests first, rigorous tests in wave F, module levels respected (new parts at level one: no floats, no classes).

## Wave A: vmem core data model and API (std and runtime, pure Vetra)
- Scope: 256-bit address encoding and decoding (four 64-bit words, three modes), pointer tags and provenance (strict round trip over an arena index), tier table and characteristic numbers (1.3), permission matrix (1.3.1), fallback chains (4.4), hop rule and migration price (1.3, 4.5), error band E83xx (18.4), region and lifetime tables, translation and reference tables with epochs (8.2, 8.4), allocation, free, map, protect, migrate, pin, translate API of section 17 over a simulated multi-tier store, free-only invariant (16.1), sync-gate and async classification table (16.6).
- Home: `vetra/platform/vvm/memory` (parts errors, tiers, address, tables, store, gates). Controller keys and validation (2.2 to 2.4) already live in `vetra/engine_controls/vmem_startup.vtra`; reused, not duplicated.
- Tests: known answers from the document, hostile cases (overflow, bounds, double free, use after free, epoch mismatch, pinned relocation, W^X). Acceptance: suite `tests/platform/vvm/memory` green, ledger rows of wave A built or subset with a test name.
- Not in A: generics, `Result` types and ownership (language level, wave B), real DMA, real hardware tags (the portable software model of them is in A).
- Portable backends (section 19 of the memory safety document, added 2026-11-21): every tier has a portable software backend and hardware features are optional accelerators found by the capability probe; the probe reads the topology the host exposes and never branches on the kind of host. Parts: `host_calls` (gate that can deny any call), `capability` (record, probe, parsers), `backend_portable` (real mappings with guard pages, memfd or file backed tier five, packed tier four, arena fallback), `backend_fake` (injected capability records, latency classes, placement), `resilience` (crc32c per page, triple redundancy, bit flip injection), `checkpoint` (slot pair, restore with epoch bump), `async_ops` (alloc and fill queues). The store runs the section 17 functions over real regions when a backend is attached (`vms_use_backend`) and over the simulation otherwise. Table index with load limit and rebuild, invariants I2 and I7 modelled, `PinGuard` bus handle and counted shares.
- Tests (wave A, suite `tests/platform/vvm/memory`, 10 units): `mem_vectors`, `store_vectors`, `capability_vectors`, `backend_vectors`, `store_real_vectors`, `fake_matrix_vectors` (256 injected combinations), `resilience_vectors`, `table_index_vectors`, `async_vectors`, `checkpoint_vectors`.
- Ledger: no row is `blocked` for the kind of host. The 29 hardware mapping rows (2.5.2, 13, 13.1, 13.2) are `subset` (portable model built, hardware layer optional, fake capability test).

## Wave B: borrow checker (front end, compiler, VBF verifier)
- Order: (1) region and lifetime model on the wave A tables; (2) compiler level checker over the typed tree: `$own`, `$move`, `$ref`, `$mut_ref`, non-lexical lifetimes, two-phase and split borrows, elision, Send and Sync; (3) diagnostics catalog 3.7 (E0382, E0502, E0401, E2104, ERR_BORROW_*) with fix-its; (4) VBF verifier rules re-checking ownership facts of compiled code; (5) front end tables: change `todo` entries for `$own`, `$move`, `$ref`, `$mut_ref`, `$borrow_checker` (front end owner, later wave, lexer and parser are edited by another agent).
- Tests: one compile-fail case per catalog row (18.7), exact diagnostic id and fix-it. Acceptance: all 13 catalog rows reject; accepted programs of 3.1 to 3.5 compile.

## Wave C: GC and heap compaction (runtime and VM)
- `$gc` generational collector with barriers and safepoints, `$dfrag`, page_migrate with real data movement over simulated tiers, `__stackpointer__` relocation, compaction state machine (8.3), compiler placement hints (4.1, 4.2).
- Tests: relocation protocol with many readers and many migrations (zero stale reads, monotonic epoch), pin plus dfrag storm. Acceptance: invariants I1 to I7 hold under a model checker run.

## Wave D: protection, ECC, checkpointing, sealing, dedup
- Guard pages and canaries, protection keys, fault translation table (11.4), ECC taxonomy and retire policy, checkpoint slot layout and write protocol (10.6), sealed `__vetragot__` with CSPRNG rotation, `Origin +- Delta` dedup with copy on write, `$stmac` state struct safety (12), hardware matrix (13). Hardware paths are optional layers over the portable backends of wave A (section 19); they are implemented against the topology the host exposes and tested with injected capability records.
- Tests: power-loss simulator, tamper tag gives E8314, rotation under load gives E8308 for stale offsets.

## Wave E: hyper-async memory ops, sync gates, traffic controller, unified addressing
- Async migration pipeline with interrupt completion, minimal sync gates (16.6), free-only boundary filter on every translation, traffic controller pricing and lanes (6), SISE, SIME, MISE, MIME pointer rules (5), reuse `vvm/unified_memory` and `vvm/executor` tier pricing.
- Tests: gate classification table checked against every public operation; no async path bypasses E8316.

## Wave F: exploit-class enforcement and fuzz
- MSX-1 to MSX-22 as executable tests (hostile lengths, overflow, trailing bytes, bombs, name-driven dispatch, metadata as text, tamper, reproducible build), op-sequence fuzz with a model checker over the wave A store, benchmark envelope (17.6.3), the catalog of 18.7. Lint for rules MSX-6 to MSX-9 (OI-1), harness (OI-2).

## Wave G: compressed store (with the compression agent)
- Parts views, vmem_tiers, columnar_store, safety of `platform/vvm/compression`; compressed levels of 18.10 (cl_raw, cl_scan, cl_packed, cl_swapped), secrets never compressed or deduplicated (enforced already by the wave A permission matrix), error band E8380 to E8399 once confirmed by the owner, rules of note section 11 and its verification table.
- Coordination: the compression agent owns every file under `platform/vvm/compression`; wave A exposes `vmem_tier_info`, the permission matrix and the policy checks it consumes.

## Open items carried
OI-1 to OI-6 of 18.11.7 are tracked as open_item rows in the ledger; pending conventions R2-B1-01, R2-B1-05, R2-B1-06 need the owner.
