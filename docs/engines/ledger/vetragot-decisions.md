# __vetragot__ decisions (made without asking, recorded here)

1. The 16 byte atomic pair of the specification (epoch, active set) is one packed 64 bit word `(epoch << 1) | set`, flipped with `__atomic_cas64__`. The compiler has no 16 byte compare and swap.
2. Secrets (`F_SECRET`) are excluded from dedup, delta, mirrors and checkpoint images.
3. The Zstd and FSE stage of the checkpoint is replaced by zero-run RLE after an XOR-stride and byte-plane transform; the AEAD (ChaCha20-Poly1305) is the real one.
4. The origin mirror starts at reference count 4 (`G_MIRROR_MIN`, `got_set_replication`) so that mirrors do not eat the frames dedup frees.
5. Tenant quotas are bounded by the maximum budget, not the initial one, so a quota can be used as the budget grows.
6. The dev profile traps on overflow: all hashing and mixing use `wrapping_*`; unsigned subtraction from zero is `wrapping_sub`.
7. The physical backend of the tests is simulated (bitmaps and ECC words in `$sys_mmap` memory, not in the kernel heap). Real tiers bind through the memory unit; the kernel calls it by name through adapters.
8. A handle row that is damaged and has no sound replica becomes a quarantined shell (E8355 for its tenant), not a zero page, so no tenant ever reads invented data.
9. Replicas of handle rows (`G_REPSET`) are an optimisation of repair; under pressure they are dropped (`rep_drop`) and repair falls back to voted words and manifests.
10. An execution whose row and manifest are both damaged is marked failed (E8378); its handles stay with their tenant.
11. Error codes of the execution graph: E8369 engine busy, E8370 engine unbound, E8371 node state, E8377 dependency cycle, E8378 dependency unresolved.
12. Engine orders use operation numbers 32 and up; operations below 32 go to `got_order_accept` unchanged.
13. A restore does one rotation that jumps to the saved epoch plus one (`G_ROT_TARGET`), so old coordinates can never match.
14. The old class sketch `kernel.vtra` is replaced by a `kernel.vtra` that binds the real table (the names the fabric imports are kept).
15. The privilege lattice (E11330, E11335, E11331) is real: `$privilege: ring0;` modules (the controller, the pipeline) cannot call or be called by user layer modules, and a ring zero module may not touch raw memory or call the system. `__vetragot__` stays a user layer module (raw arena, like `__vmmu__` and `$vmem`); it never calls the controller. The controller reaches it through its bridge with a verified flat record (`got_apply_flat`), through the supervision hooks (`ports.vtra`) and through signed orders.
16. The entropy stage of the checkpoint is the one of `kernels/vmem/store.vtra` (called by name: `st_compress_auto`, `st_decode`; a static rANS coder, lz4 or runs, the smallest frame wins). A blob of version 1 (runs only) still restores.
17. The transfer semantics follow the controller: during a copy both replicas are migrating; a read only copy ends shared on both; a copy for writing ends with the destination as the single owner, every other replica absent and the version one higher; a fault puts both back.
18. A `registry.vtra` and `errors.vtra` repair: only the shift operators (`<<` `>>` became `<&s` `>&s`) and the transition actions of the registry machine (empty functions) were changed; public names are unchanged.
19. alias_get never falls back to the extent number (cross-handle confusion): no alias, an alias to a freed handle, or a removed alias all give 0 and the decision is refused with E8303 before anything runs.
