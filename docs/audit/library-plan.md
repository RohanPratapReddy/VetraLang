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
| `vdk/tools/vetrac/engines` | 426 | 0 |
| `vdk/tools/vetrac/lookups` | 554 | essentially none |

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

## Thin dunder kernels and asynchronous routing (owner, 2026-12-04)

Layer 1 splits in two: thin dunder kernels under `vdk/tools/vetrac/kernels/priority` that talk to the operating system kernel, and thin shims
under `_base`. The thin kernels route to and from `__pipeline__`, `__vctrl__`, `__vmmu__` and `__vetragot__`, because the language has unified
memory and a completely asynchronous runtime. The rest of the plan is unchanged.

```text
 libraries -> _base shim (asynchronous: a request returns a pending result)
                 |
                 v
          __pipeline__  <---- __vctrl__   (supervision: budgets, quiesce, drain, signed orders; not on every request)
             |     |
             |     +--> __vetragot__ -> __vmmu__   (buffer handle and permission -> address; pin; move to host memory if needed)
             v
     thin dunder kernels (__stream__, __file__, __memory__, __process__, __thread__, __wait__, __clock__, __identity__, __machine__)
             |
             v
     operating system kernel          completions return by the same route
```

Design points to settle in phase C (proposed, not yet built or checked):

1. Buffers travel as handles, not copies. A request owns its buffer until completion; the memory stays pinned, and revoking or migrating it waits or refuses.
2. A buffer in device memory is moved or staged to host memory before an operating system call touches it.
3. Only waiting and data jobs go through the asynchronous route; queries that cannot block complete at once.
4. Linux: use the completion ring where allowed, with a fallback; calls that can only block run on worker threads.
5. Flush at exit becomes a drain of all pending requests, with a time limit. After a crash a minimal synchronous path writes the last messages, because the asynchronous route may be broken.
6. The thin kernels import nothing from the layers above. `__vmmu__` and `__vetragot__` make direct calls today (3 and 11 sites by text search); they move to the thin kernels, and the memory kernel must not depend on `__vmmu__`.
7. The four routing kernels are declared ring 0 at least in part (about 28,500 lines together). First step of phase C: one write from a user program through the whole route, measuring build time, program size, start time and cost per call.

## Queued first, before the layer is built: minimal kernels on `compl` (owner, 2026-12-04)

Replaces the same day request that `mvc` compile the kernels and `$vmem`. Owner: all kernels are compiled by `compl`, but inside kernels
exceptions, object oriented programming (classes, inheritance), other higher order containers and the like are disabled. Kept: the basic
language, basic and advanced floating point operations, SIMD instructions, vectorization, vector, matrix and tensor operations, and GPU
communication. The kernels are to be minimal. This comes before phase C. Pass: compiler.

State by text search (`vdk/tools/vetrac/kernels`, `vmem` included): 79 `.vtra` files, 50439 lines (`vmem`: 6 files, 15147 lines); 39 files
use `$stmac` or `$state`.

| Step | Work |
| :--- | :--- |
| 1 | inventory: uses of each disabled kind; which kept kinds `compl` really supports, GPU calls included |
| 2 | a kernel profile in `compl` that refuses disabled features with a clear message, applied to the kernels folder only |
| 3 | rewrite the kernels to fit, smallest first, behaviour unchanged, Vetra tests before and after |

Owner decision on the features not named at first (2026-12-04, recommendations accepted): state machines, asynchronous routines and plain
methods on structs stay allowed (no inheritance, no dynamic dispatch); generics are allowed only for fixed size vector, matrix and tensor
code. Borrow checking and memory safety stay on.

## Owner decisions (accepted recommendations, 2026-12-04)

| Question | Decision |
| :--- | :--- |
| Where the operating system layer lives | `_base`, separate from the `mvc` toolkit |
| When output is flushed | on normal return and exit; after a crash only where safe |
| Which systems first | Linux only until phase F |
| Priority against the queue | A and B next; the rest after the compiler is complete |
