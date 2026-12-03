# Build queue (started 2026-12-03)

Everything under `docs/` that describes something to build, with its owner. Rule for slots: at most four agents at once; when one finishes, the next queued item starts.
Pages under `docs/conventions`, `docs/audit` and `docs/std/ledger` are rules and records, not build items of their own.

## Running
| Id | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| compiler | compiler until complete | `docs/conventions`, `docs/platform/vdk` compiler pages, `vbf`, `dcvbf` | `vdk/tools/vetrac/compl` |

## Queued, in order
| Order | Item | Design | Code | Note |
| :--- | :--- | :--- | :--- | :--- |
| 1 | bootstrap | `docs/vetra` | `vdk/tools/vetrac/seed` | after the compiler |
| 2 | service libraries | `docs/std` service families, `docs/non-std/net`, `services.vcf` | `vlib/stdlib` | second pass done, far from done; waits behind items not yet started |
| 3 | system libraries | `docs/std/core`, `docs/std/systems`, `docs/non-std/sys`, `system.vcf` | `vlib/_base` | second pass done, far from done |
| 4 | naming and directory | `docs/platform/vndi` | `vlib/vndi` | second pass done: 111 written, 32 partial, 1 absent; needs compiling |
| 5 | structures | `structures.vcf`, `docs/std/math` outside adv-math-calc (11 documents largely unbuilt) | `vlib/_base/{algorithm,container,math}` | second pass done |
| 6 | translation | C beyond the subset, C++, Rust, Go, Java, JavaScript, TypeScript, Python, Ruby, `_to` | `vdk/tools/vetrac/translational` | llvm and C subset done; resume list in `docs/audit/translational-lowering.md` |
| 7 | sealing and command line | `docs/platform/seal`, `docs/cli` | `vdk/tools/{vcmd,vetrac/encrypt}` | verify and inspect done; resume list in `docs/audit/seal-and-cli.md` |
| 8 | development tools | `docs/platform/vdk` tool pages | `vdk/tools` | archive, package, lint, doc, test tools done; resume list in `docs/audit/development-tools.md` |
| 9 | runtime environment | `docs/platform/vre` | `vdk/vre` | parts without the virtual machine done; resume list in `docs/audit/runtime-environment.md` |
| 10 | virtualization | `docs/non-std/virt` | `vetra/others/virt` | pure logic subset done; resume list in `docs/audit/virtualization.md` |

## Held until the compiler is complete
| Order | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| A | debugger and executor | `docs/platform/vvm` pages 1 to 15 and 36 to 39, `docs/cli/vetra-debug-execute-and-checkpoint-cli.md`, `docs/engines/{debug,execution,interpreter}-engine.md` | `vdk/vre/vvm`, `vdk/tools/vdb` |
| B | rest of the virtual machine | `docs/platform/vvm` compression, compute and memory, model pages | `vdk/vre/vvm` |

Held item A overlaps the engines item on `docs/engines/{debug,execution,interpreter}-engine.md`: the engines item covers `vdk/engines` only, not the virtual machine.

## Follow ups found by finished items
- Fixed `vlib/stdlib/math/core` range and sign faults (4cc31d2b); reviewed: `MATH_HUGE_F64` stands for infinity in 187 `calculus/grad` and 12 catalog places, and 18 catalog sites now give not-a-number at a singular point; fix through `tools/adv_math_gen`.
- Math: see `docs/engines/math-linking-plan/10-fix-status.md` (self test case 10 fails; roadmap algorithms not built).
- Engines: package gaps are listed in `docs/audit/engines-audit.md`; the design documents are still largely unbuilt (queue again after the other items). Older `vlib` imitations in `docs/audit/libraries.md` were not worked through. The new key exchange in `engines/security` needs a security review.
- `vlib/_base/vpi.vtra` lacks `$pub $module: math;` (system libraries item).
- Do not run `vfmt --write` over the repository: 8 of 238 formatter property checks fail (listed in `docs/audit/development-tools.md`).
- Library faults blocking tools (system libraries item): top level `$static` unsupported (library SHA-256, SHA-512, checksum unit); type errors in the TOML and YAML readers, `crypto_hash_mac_kdf.vtra`, `os_entropy.vtra`.
- Second rounds are not started automatically until the owner has compiled locally or says to.
- Library faults found by the runtime item (system and service items): `hash_sha256_finish` traps when 56 to 63 bytes are buffered; `vrg_fnv` traps on multiply overflow; `vrg_find_name` returns the first hash match without comparing the name; native fs, the vndi providers and facade and `ucf.vtra` do not compile.
- Design faults for the owner: `docs/platform/vre` page 4 dependency table breaks its own layering rule; its lazy counts disagree; page 5 section 13.1 `engine: { jit: tiered }` contradicts the boolean key.
- `docs/non-std/net` edge and `docs/non-std/sys` cluster, streaming, observability and distributed storage libraries: no implementation found. `QuotaController` and `stdio/direct/raw.vtra` do not compile (system libraries item).
