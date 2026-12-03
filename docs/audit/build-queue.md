# Build queue (started 2026-12-03)

Everything under `docs/` that describes something to build, with its owner. Rule for slots: at most four agents at once; when one finishes, the next queued item starts.
Pages under `docs/conventions`, `docs/audit` and `docs/std/ledger` are rules and records, not build items of their own.

## Running
| Id | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| compiler | compiler until complete | `docs/conventions`, `docs/platform/vdk` compiler pages, `vbf`, `dcvbf` | `vdk/tools/vetrac/compl` |
| engines | engine audit, de-duplication, expansion | `docs/engines` except translational and math | `vdk/engines` except math |
| translation | lowering of other languages | `docs/platform/vdk/translational`, `docs/engines/translational-engine.md` | `vdk/tools/vetrac/translational` |
| system | system libraries | `docs/std/core`, `docs/std/systems`, `docs/non-std/sys`, `system.vcf` | `vlib/_base` except algorithm, container, math |

## Queued, in order
| Order | Item | Design | Code | Note |
| :--- | :--- | :--- | :--- | :--- |
| 1 | service libraries | `docs/std` service families, `docs/non-std/net`, `services.vcf` | `vlib/stdlib` | started, then paused; resume list in the ledger |
| 2 | structures | `capability_ledger/structures.vcf` unreviewed rows and missing rows; `docs/std/math` outside adv-math-calc | `vlib/_base/{algorithm,container}`; math only after the math item ends | |
| 3 | naming and directory | `docs/platform/vndi` | `vlib/vndi` | partial and absent ledger rows |
| 4 | sealing and command line | `docs/platform/seal`, `docs/cli` (build, seal) | `vdk/tools/{vcmd,vetrac/encrypt,vetrac/ec}` | cryptography needs known answer tests |
| 5 | development tools | `docs/platform/vdk` tool pages (assembler, linker, build files, package manager, format, lint, test) | `vdk/tools` except compl | |
| 6 | runtime environment | `docs/platform/vre` | `vdk/vre` | |
| 7 | virtualization | `docs/non-std/virt`, `docs/non-std` remainder | to be placed | host is itself a guest: no virtualization installs |
| 8 | bootstrap | `docs/vetra` | `vdk/tools/vetrac/seed` | after the compiler |

## Held until the compiler is complete
| Order | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| A | debugger and executor | `docs/platform/vvm` pages 1 to 15 and 36 to 39, `docs/cli/vetra-debug-execute-and-checkpoint-cli.md`, `docs/engines/{debug,execution,interpreter}-engine.md` | `vdk/vre/vvm`, `vdk/tools/vdb` |
| B | rest of the virtual machine | `docs/platform/vvm` compression, compute and memory, model pages | `vdk/vre/vvm` |

Held item A overlaps the engines item on `docs/engines/{debug,execution,interpreter}-engine.md`: the engines item covers `vdk/engines` only, not the virtual machine.

## Follow ups found by finished items
- `vlib/stdlib/math/core`: `math_pow_f64` loses the sign of a negative base; `sqrt`, `ln` and `exp` answer 0, -1e30 and 1e30 out of range and those pass a finiteness test (service libraries item).
- Math: see `docs/engines/math-linking-plan/10-fix-status.md` (self test case 10 fails; roadmap algorithms not built).
