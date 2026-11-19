# std-mem-library: coverage of the document by `std/core/src/mem` (language level 1c)

Status values: `done` (the section is implemented and tested), `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung named; nothing invented), `informative` (no code). Section ids as produced by `tests/tools/doc_sections.awk`. Names that the contract check (`tests/stdlib/support_runtime/contract.sh`) must find are listed per row so every symbol of the `$export` block is accounted for.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-mem-library#1 | informative | architecture overview |
| std-mem-library#1.1 | done | execution classes are documentation; the COMPUTE paths are all implemented; ASYNC parts (`on_storage`, hyper-async refill) are blocked-by-rung G8 |
| std-mem-library#2 | subset | `AllocStats` (permille instead of f64, floats G2f), `TierPolicy` (tier number; only the dram tier exists, others answer ERR_MEM_TIER_UNAVAILABLE), `Allocator` as a function table (traits G5a); `Layout` lives in memory_ops_casting; `deallocate_checked` is `deallocate` (the status is always returned); `grow`/`shrink` are `Allocator_grow` |
| std-mem-library#3 | informative | section header |
| std-mem-library#3.1 | subset | ArenaAllocator: new, over, with_policy, alloc, alloc_zeroed, alloc_array, alloc_str, place (with drop list), marker, rewind, reset, bytes_allocated, bytes_remaining, GrowingArena new/alloc/reset/chunk_count. Not provided: `on_storage` (G8 and file mapping), `scope` as RAII (use the marker), the `new_shared` family (atomics) |
| std-mem-library#3.1.1 | subset | rules 1, 2, 3, 6, 7 of the single-writer design implemented and tested (hostile sizes, pad overflow, failed request changes nothing); shared and fixed-alignment designs blocked-by-rung G8 (atomic RMW, threads); `release_top`, `new_shared_fixed` are PENDING CONVENTION in the doc itself |
| std-mem-library#3.2 | subset | SlabAllocator: new, with_policy, allocate, deallocate, shrink, slab_count, live_objects, colouring, exact double-free detection. `shrink` moves empty slabs to a reserve instead of unmapping (no unmap call: compiler request); per-core magazines blocked-by-rung G8; `allocate_init`/`deallocate_drop` need generics and `$drop` (G3a, G5b) |
| std-mem-library#3.3 | done | BuddyAllocator: new, over, allocate, deallocate, block_size_of, largest_free_block, free_bytes, fragmentation_index (permille), free_list_lengths, BuddyNode via node_at |
| std-mem-library#3.4 | subset | PoolAllocator (new, over, alloc_chunk, free_chunk, free_chunks, index_of, check) and StackAllocator (new, over, push_alloc, marker, pop_to_marker, pop_to, scope + StackScope_end); `new_shared` (CAS free list) and `on_storage` blocked-by-rung G8 |
| std-mem-library#3.5 | subset | TlsfAllocator: new, over, add_pool, allocate (any power of two alignment up to 65536), deallocate, reallocate, check_integrity; combinators FallbackAllocator, StatsAllocator (plain counters instead of relaxed atomics), GuardedAllocator (canaries and 0xDD poison; guard pages need memory protection calls: compiler request) |
| std-mem-library#4 | informative | section header |
| std-mem-library#4.1 | subset | Unique: new, get, get_mut, into_inner, leak, into_raw, from_raw, drop, drop_secret; untyped (size, align, drop function) until generics |
| std-mem-library#4.2 | subset | Shared and Weak: new, new_cyclic, clone, strong_count, weak_count, downgrade, ptr_eq, get_mut, make_mut, try_unwrap, upgrade, drop; plain counters (one thread), exact semantics including the implicit weak and the overflow code |
| std-mem-library#4.3 | subset | Pinned: pin, as_ref, as_mut, into_unpinned, drop; the `$vmem` non-relocatable mark is engine side (G9) |
| std-mem-library#5 | subset | descriptors and enums done; PageLockedBuffer_alloc reports ERR_MEM_DMA_PAGE_LOCK_FAILED (no locking call), get_bus_address reports ERR_MEM_DMA_BUS_ADDR_UNAVAILABLE, sync calls are no-ops (coherent x86-64), HugePagePool reserves 0 pages; `memlock_limit` blocked (needs a getrlimit call: compiler request); `$handle` results blocked-by-rung G8 |
| std-mem-library#6 | subset | compiler_fence and spin_loop_hint (and the MemoryOrder enum) are defined once in sync/orders and imported by the barrier part; the fences, cache line calls and prefetch exist as hint-only functions (no instruction can be emitted at this rung: compiler request for fence and cache intrinsics); `cache_line_size`, `cache_line_flush_range` (line count), `store_non_temporal` (plain store) exact |
| std-mem-library#7 | subset | LeakTracker (attach, set_site, live_count, live_blocks, assert_no_leaks), registry functions `alloc_registry_add`, `alloc_stats_all` (indexed form), `fragmentation_index`; `report` needs the format library; `age_ms` is 0 (no clock) |
| std-mem-library#8 | blocked-by-rung | `$stmac` buddy_allocator_fsm and the `$state_buddy_*` structs (rung G7); the allocator itself implements the split and coalesce transitions |
| std-mem-library#9 | blocked-by-rung | `$export` lists (rung G4a); the facade uses `$export: $all;`. Symbols without a concrete counterpart: Allocator (struct), HugePagePool (struct), memlock_limit, buddy_allocator_fsm, $state_buddy_ready $state_buddy_splitting $state_buddy_allocated $state_buddy_coalescing $state_buddy_oom_fault $state_buddy_hugepage_pinned |
| std-mem-library#10 | informative | usage examples |
| std-mem-library#10.1 | blocked-by-rung | example uses classes and generics (G3a, G5b); the same flow is `arena_basic` and `arena_markers` in the suite |
| std-mem-library#10.2 | blocked-by-rung | DMA example (G8, hardware) |
| std-mem-library#10.3 | blocked-by-rung | slab with `$test` items (G6); the flow is `slab` and the leak tracker cases |
| std-mem-library#10.4 | blocked-by-rung | buddy example (generics); the flow is `buddy` |
| std-mem-library#11 | informative | section header |
| std-mem-library#11.1 | done | complexity matrix: arena O(1) bump, slab freelist, buddy log, pool O(1), stack O(1), TLSF bounded loops; thread-safety column blocked-by-rung G8 |
| std-mem-library#11.2 | done | edge cases: zero-sized, alignment, power-of-two bounds, double free, use after reset (generation), out-of-memory policy (never traps); `E8210` ISR rules are interrupts library territory |
| std-mem-library#11.3 | informative | platform notes |
| std-mem-library#11.4 | done | MemError enum, all 12 codes, legacy ordinals, names; generated test from the doc text |
| std-mem-library#11.5 | informative | parity table |
| std-mem-library#11.6 | subset | model based fuzz of TLSF, buddy, pool, slab, arena, guarded+TLSF with fixed seeds; benchmark items need `$bench` (G6); the leak and cycle tests need threads (G8) |
| std-mem-library#11.7 | informative | glibc heap facts; the clib bridge is another module |
| tiers.vtra: non dram tiers, compressed store hook, C heap reference | subset | declarations and pure rules; tiers other than dram answer MEM_E_TIER_UNAVAILABLE; MEM_E_POLICY_VIOLATION 13972 is local until registered; the hook registers nothing |
