# sync_lazy: interfaces

Level 8. `lazy`: `SyncOnce[T]` with `sync_once_new/get_or_init/is_done`, `SyncGuarded[T]` with `sync_guarded_new/with/get`, `SyncAtomicF64` with `sync_atomic_f64_new/load/store/swap/fetch_add/compare_exchange`. Plain single thread models over closures; the real primitives are in sync.
