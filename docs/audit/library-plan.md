# Library plan: one operating system layer, Vetra above it (queued by the owner, 2026-12-04)

Source of the idea: `.dmp/.exec/stdio.pdf` (a thin operating system boundary; buffering, formatting and parsing written in the language itself),
applied to all libraries and modules.

## State found (text search on 2026-12-04, approximate)

| Area | `.vtra` files | Files making direct kernel calls (call sites) |
| :--- | ---: | :--- |
| `vlib/_base` | 2068 | 95 (665) |
| `vdk/tools` | 414 | 82 (581) |
| `vre/vvm` | 38 | 16 (100) |
| `vlib/{stdlib,mvc,vndi}`, `others` | 1551 | 8 (16) |
| `vdk/engines` | 426 | 0 |
| `vdk/lookups` | 554 | essentially none |

At least 29 files under `vlib` define their own flush function, and at least 14 functions turn numbers into text.

Known fault: a program that only calls `io_println("hello")` (`_base/stdio/direct/console`), built by `compl`, writes nothing when piped or sent
to a file: buffered output is not flushed at process end. The header comment of that file also breaks off in the middle of the sentence about it.
The design page (`docs/std/core/std-io-library.md`) gives `print` and `println` with `sep`, `end`, `file` and `flush`; the module offers
`io_print(str)` and related functions.

## Rules for every library

1. One operating system layer: nothing above it calls the kernel directly.
2. One implementation of each shared job (number formatting, buffering, hashing and so on).
3. Nothing is silently lost: buffers and files are finished on exit, and errors are reported.
4. Safe by design: every buffer carries its size, no `gets` style functions, input is limited.
5. Proven by behaviour: each public function has a Vetra test. Compiling is not enough.

## Layers, fixed from the bottom up

| Layer | Modules | Main work | Pass |
| :--- | :--- | :--- | :--- |
| 0 compiler and runtime | `compl`, prelude | exit hook so libraries can flush; per operating system selection | compiler |
| 1 operating system layer | `_base/os`, `_base/sys` | one neutral interface based on the 74 jobs of [syscall-common-operations.md](syscall-common-operations.md) | system libraries |
| 2 foundations | `stdio`, `fs`, `mem`, `errors`, `time`, `encoding`, `streams` | move to layer 1; flushing, partial transfers, closing handles; one formatter | system libraries |
| 3 concurrency | `sync`, `routines`, `concurrency`, `pipe` | timeouts, cancellation, clean shutdown | system libraries |
| 4 data and security | `container`, `algorithm`, `generics`, `math`, `crypto`, `re` | bounds and borrow checks; one copy of each primitive | system libraries, vulnerability prevention |
| 5 network and naming | `vetra_net`, `vndi`, `others/net` | timeouts, size limits, no remote execution, no poisoned input | system libraries, naming |
| 6 applications | `stdlib`, `engines`, `lookups`, `uda` | remove duplicates of lower layers; engines stay minimal | service libraries, engines |
| 7 platform tools | `vetrac` tools, `vcmd`, `vvm`, `vdb` | move to layer 1 (executor and debugger stay held) | development tools, command line |
| separate | `mvc`, kernels, `others/virt`, compiler seed | freestanding code keeps its own direct access | their own passes |

## Phases

| Phase | Work | Done when | When |
| :--- | :--- | :--- | :--- |
| A | audit: one row per module (kernel calls, buffers, duplicates, tests, gaps against its design page) | every module has a row | now |
| B | flush at exit and the `print` interface | the `hello` program prints when piped | now |
| C | operating system layer, Linux first | foundations run on it with tests passing | after the compiler is complete |
| D | move modules over, one layer at a time | a check rejects new direct calls outside allowed folders | after C |
| E | merge duplicates | one implementation remains, with the same results | after D |
| F | behaviour tests across all libraries | results recorded per module | after E |
| G | macOS and Windows layers | compile only on this host; running needs those machines | after F |

## Owner decisions (accepted recommendations, 2026-12-04)

| Question | Decision |
| :--- | :--- |
| Where the operating system layer lives | `_base`, separate from the `mvc` toolkit |
| When output is flushed | on normal return and exit; after a crash only where safe |
| Which systems first | Linux only until phase F |
| Priority against the queue | A and B next; the rest after the compiler is complete |
