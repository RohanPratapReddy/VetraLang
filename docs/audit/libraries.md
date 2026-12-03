# Libraries (`vetra/vdk/vre/vlib`)

About 2,400 `.vtra` files. Nothing below is behaviour tested.

## stdlib
- About 18,869 of 21,174 names declared in the std documents are undefined (per name list: `notes/build-stdlib-missing.tsv`).
- A later check of each file with `--lib --check`: 898 accepted, 413 refused (list of resume points: `docs/std/capability_ledger/services.vcf`).
- 558 entries fail closed (answer "not implemented" or "unsupported"). Imitation security units were removed or made to fail closed.
- The older imitation units are dealt with: `graphs/core`, `graphs/rule_tree_containers` and `ml_dl/deep_learning_layers_autograd` are removed, `ml_dl/core`
  keeps only error bands, `math/calculus_diffeq_symbolic` is rewritten as fixed step kernels, and the domain handling of `math/core` is repaired.
- Not ported: `math/advanced_math/base`, `math/advanced_math/float`, `math/signals`.

## _base, system packages
- All 112 ledger rows that name a target are written; 22,100 rows are unmapped (largest: `re` 7,528, `time` 4,733, `concurrency` 2,036, `fs` 1,927, `stdio` 1,562, `generics` 1,094).
- Never compiled. 69 files use an old `$sys_call` form that the compiler does not have.
- `encoding/text_locale/numeric.vtra` and `encoding/config_readers` import `_base/math/decimal_float`, which does not exist.
- Imports into `stdlib/crypto` and `stdlib/net/transport` have not been checked for matching names.

## _base, algorithm and container
| Area | Ledger rows | Name present | Name absent | Other |
| :--- | ---: | ---: | ---: | :--- |
| algorithm | 4,497 | 724 | 886 | 2,520 crypto rows misfiled here, 360 testing or benchmark, 7 already marked |
| container | 4,423 | 2,032 | 2,239 | 150 already marked, 2 crypto |

- Spec documents: 39 of 532 declared algorithm names absent; about 90 of 302 data structure names absent.
- Unwritten: nearly all of the string methods library spec, graph and tree file formats, concurrent containers, `Monoid`/`LazyAction`/`SpatialIndex`,
  `UserDict`/`UserList`/`UserString`, `namedtuple`, abstract interface traits, scipy.linalg style routines, scalar integer methods.
- Compiled with trivial drivers only: `algorithm/iterator` and most new linear, adaptor, flat map and heap code.
- Never compiled: `container/ds/collections`, tree walks, `graph/{routing_graph,tree_ops,graph_ops}`, `sort/ordering_ops`, numeric helpers.
- Much older code in these two folders does not compile (for example `ds/heap/array_heaps.vtra`).

## _base, math
Paused while the math documents were being reworked. Four files (`math/kernel/{real,cplx,poly,modular}.vtra`) are not in git. No `vpi.vtra`; many empty hyphen-named folders.

## vndi (`vlib/vndi`, design in `docs/platform/vndi`)
- `foundation.vtra` (5,342 lines), `providers.vtra` (2,464), `session.vtra` (2,755), `vpi.vtra`.
- Ledger of 144 rows: 92 written but untested, 45 partial, 7 absent (R050, R077, R082, R083, R093, R097, R127). Row list: `notes/build-vndi-progress.md`.
- Compiler checked: only `foundation.vtra` up to typed records and service references. The rest was never compiled.
- Largest gaps: everything needing TLS (ldaps, StartTLS, authenticated binds, remote writes), registry transport, brokered channel, several commands, single flight, file watches.
- It contains its own SHA-512 and Ed25519 verification, **not independently reviewed**. Review before trusting it.
