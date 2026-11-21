# sync_lazy: gaps

| Item | Status |
| :--- | :--- |
| Once (`SyncOnce[T]`), Guarded (`SyncGuarded[T]`), AtomicF64 (`SyncAtomicF64`) | done, thread safe (atomic state words, futex waits, compare-exchange loops on the float bit pattern); tests `rigor_lazy` and `threads_lazy` (eight racers, exact guarded total, exact float sum, one winner per compare-exchange) |
| memory orders on the float atomics | sequentially consistent loads and stores (acquire and release forms) only |
| poisoning, Lazy with drop | blocked (`$drop`, panics) |
