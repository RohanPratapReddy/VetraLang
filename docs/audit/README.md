# Build audit, 2026-12-03

Honest state of the `staging` branch, written for continuing the compile and fix work on a machine with more memory. Figures come from the builder reports (some are rough
name matches) and have not been recounted. **The libraries are not complete and most new library code has never been compiled.**

| Page | Content |
| :--- | :--- |
| [libraries.md](libraries.md) | `_base`, `stdlib`, `vndi`: what exists, what is missing |
| [engines-audit.md](engines-audit.md) | `vdk/engines`: what is real, partial, imitation or duplicate; removal table |
| [compiler-and-kernels.md](compiler-and-kernels.md) | compiler, kernels, why compiling stopped |
| [translational-lowering.md](translational-lowering.md) | lowering of other languages into VBF and DCVBF: coverage and resume list |
| [docs-and-data.md](docs-and-data.md) | design documents, ledger, math workbooks, work that is not in git |
| [syscall-common-operations.md](syscall-common-operations.md) | system calls that do the same job across Linux, the BSD family, macOS and Windows NT, with kernel neutral names |
| [library-plan.md](library-plan.md) | plan for all libraries: one operating system layer with Vetra above it, flush at exit, phases and decisions |
| [library-audit.md](library-audit.md) | one row per module of all libraries: kernel calls, buffers, repeated jobs, tests, design page gaps (a scan, 2026-12-04) |
| [structs-and-functions.md](structs-and-functions.md) | struct, function and class convention against `compl`: works, not accepted, wrong behaviour |
| [next-steps.md](next-steps.md) | ordered plan and open decisions |
| [minimal-systems-compiler.md](minimal-systems-compiler.md) | `mvc`: state, limits, gaps for the engines, verification, resume list |
| [notes/](notes/) | raw progress notes and the missing-name list, as written by the builders (dated snapshots) |

Scripts for the local run are in [`tools/local_compile/`](../../tools/local_compile/README.md).
