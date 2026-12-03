# 5. DEFER, PANIC, RUNTIME SUPPORT, LIBRARY AND FOREIGN CALLS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 5.1 `defer`

| Case | Lowering |
| :--- | :--- |
| `defer` statements not in a loop and at most 64 per function | open coded: the function value, receiver and arguments are evaluated at the statement and kept in cells plus a bit mask; every normal exit calls them in reverse order; one unwind pad does the same |
| `defer` in a loop or in a range-over-function body | a per-frame linked list of deferred closures (`rt:defer_push`, `rt:defer_run`) |
| named results | cells read after the deferred calls |
| panic inside a deferred call | replaces the current panic (the earlier one is kept in the chain for the report); remaining deferred calls still run |

Real: three deferred prints registered with `i` = 0, 1, 2 run as `2 1 0`.

# 5.2 `panic` and `recover`

| Topic | Rule |
| :--- | :--- |
| `panic(v)` | `rt:panic_new(v)` returns a panic record; `resume` of that pointer; calls under a handler are `invoke` |
| run-time errors | nil dereference, bounds, division by zero, bad type assertion, negative `make`, nil map write, closed channel send or close: the same path with a `runtime.Error` value. Real: recovering `1/0` yields the text `runtime error: integer divide by zero` |
| `recover()` | `rt:recover(frame)`: returns the value and marks the panic recovered only when called directly by a deferred function during that unwinding; elsewhere nil |
| after recovery | the unwind pad of the deferring frame sees the recovered mark and returns normally with the named results instead of `resume` |
| `panic(nil)` | becomes a `*runtime.PanicNilError` (1.21 rule) |
| unrecovered | prints the panic report to the error stream and ends the domain with status 2 |
| fatal errors | concurrent map write detection, deadlock, stack overflow, out of memory: not recoverable; `trap` after the report |
| Vetra boundary | an unrecovered panic of an exported call becomes `Err(ForeignError::Go{type_name, message})`; no unwinding crosses the block boundary |
| VBF | feature `EH`; no new operation |

# 5.3 Runtime support

Existing names (engine 26.6.4) take `rt_id` 1 to 10 in table order, counting `frt_go_map_get`, `set`, `delete` as three (the default numbering of the word-format file): 1 `grow`, 2 `map_get`, 3 `map_set`, 4 `map_delete`, 5 `chan_make`, 6 `select`, 7 `gc_safepoint`, 8 `panic`, 9 `waitgroup`, 10 `context_deadline`. **Proposed** (namespace `0x46525406`):

| `rt_id` | Name | Class | Purpose |
| :-: | :--- | :--- | :--- |
| `0x0100` | `frt_go_alloc` | COMPUTE | allocate by descriptor |
| `0x0101` | `frt_go_gc_frame_push` | COMPUTE | shadow frame |
| `0x0102` | `frt_go_gc_frame_pop` | COMPUTE | shadow frame |
| `0x0103` | `frt_go_go` | ASYNC | start a goroutine (until `routine.spawn` is typed) |
| `0x0104` | `frt_go_chan_send` | ASYNC | send |
| `0x0105` | `frt_go_chan_recv` | ASYNC | receive, comma-ok |
| `0x0106` | `frt_go_chan_close` | COMPUTE | close |
| `0x0107` | `frt_go_panic_runtime` | COMPUTE | run-time error record by kind |
| `0x0108` | `frt_go_recover` | COMPUTE | recover |
| `0x0109` | `frt_go_defer_push` | COMPUTE | dynamic defer |
| `0x010A` | `frt_go_defer_run` | COMPUTE | run dynamic defers |
| `0x010B` | `frt_go_map_iter` | COMPUTE | iteration |
| `0x010C` | `frt_go_string` | COMPUTE | concatenate, compare, convert |
| `0x010D` | `frt_go_itab` | COMPUTE | closed-table interface lookup |
| `0x010E` | `frt_go_sched` | ASYNC | yield, park, ready |

Interim path: the current compiler has no `FRIT`; the runtime is compiled as Vetra functions into the same module and these become local calls.

# 5.4 Standard library (GOD-03)

| Part | Provision |
| :--- | :--- |
| pure Go packages | translated from the pinned, hash-listed `GOROOT/src` like user code |
| `runtime`, `internal/*` low-level packages, `syscall`, `os` and `net` system layers, `reflect` internals, assembly-backed routines | Vetra overlays: replacement files listed in a manifest with the hash of the file each replaces; missing overlay: `ERR_GOL_OVERLAY_MISSING` |
| assembly | never translated; `purego` paths or overlays |
| compiler intrinsics (`math/bits`, `sync/atomic`) | VBF operations |
| `os/exec`, `net`, files, environment | capability gated; argument vectors only (PGX-6) |
| 1.27 additions (`encoding/json/v2`, `crypto/mldsa`, `uuid`, ...) | as their sources translate; experimental packages (`simd`) refused |

Ledger counts on 2026-12-03:

| Ledger | Rows | unmapped | out of scope | subset | built | blocked |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `go.tsv` | 16245 | 11332 | 4467 | 344 | 101 | 1 |
| `go_libraries.tsv` | 57993 | 57972 | 0 | 10 | 9 | 2 |

Translating library source reduces the need for hand mapping, but the ledger stays the record: a member is `built` only when its differential tests pass.

# 5.5 Foreign calls

| Direction | Rule |
| :--- | :--- |
| Vetra to Go | exported functions with `FTYP` signatures, marshaling classes of engine 26.6.5; `(T, error)` becomes `Result` |
| Go to Vetra | a package path under the reserved prefix `vetra/` resolves to the unit's Vetra imports; stubs check types |
| Go to C | only through a separate C unit; no cgo |
| `//export`, `//go:wasmimport` | refused |
