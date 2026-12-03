# Runtime Environment: Resume List

Code: `vetra/vdk/vre/<folder>` with a `vpi.vtra` facade each and `vetra/vdk/vre/vpi.vtra` above them (design: `docs/platform/vre` pages one to ten). Tests: `tests/vdk/vre` (not committed; `run.sh`, `run_assign.sh`, `run_archive.sh`, `run_digest.sh`). `vlib`, `vvm` and the compiler are not edited. Every facade and both programs compile with the stable compiler and the repository prelude.

## Built

| Folder | Content |
| :--- | :--- |
| layout | release descriptor, directory table, `runtime.yml`, home discovery, status ids and exit codes |
| library | shipped module table (generated from page four), spellings, loading modes, closure, availability by host target |
| modules | resolution order, versions, packages |
| config | catalog, units, layers, validation, YAML documents, reload classes |
| policy | limits, capability classes, trust file with anchors, grant and native documents, grant evaluation, strict revocation of the seal policy (every signer refused, since no list can be read), control group values |
| diagnostics | log records with redaction, crash dump directories, read only host probes |
| files | file access confined below a directory; links refused |
| integrity | `release.sums`, build id, Ed25519 signature, tree verification |
| launcher | options, environment, launch sequence, `help version info list-modules config verify check-policy` |
| install | step lists; install, default selection, rollback, removal, removal of a scope and recovery below a scope directory |
| distribution | deterministic `.tar.zst` runtime archive, unpacking, installation from an archive |
| profiles | membership, closure, add-on sets, profile defaults, trimming |
| hosting | runtime handle, build id, info, host service table, frozen capability set, live reload |
| conformance | compatibility rules, change classification, report (never claims a level) |
| registry | complete check, lookups, writer, text view, document tables, extraction, assignment, tree check; `program.vtra` is the registry tool |

Reused: the library registry byte access and builder, SHA-256, ustar and zstandard, the `vndi` foundation (YAML, Ed25519, host calls), the tables and rules of the earlier `platform/vre` tree.

## Waiting on the virtual machine (fails closed, `VRE_E_NO_ENGINE`)

`run` and dry run; verification of images and `.vlib` files; the boot image; capability needs read from an image (`check-policy`, trim from images); instance create, load, call, pause, checkpoint, statistics; the agent interface; conformance requirements for the engine, enforcement and library behaviour; the non-Vetra hosting interface and value marshaling.

## Waiting on sealing

`rematerialize` and sealed input; native library signatures (`.vsig`); revocation lists from feed anchors (a configured feed is reported as not consulted); floor and ceiling of the seal policy.

## Not built

- package manager forms (`.deb`, `.rpm`, `.pkg`, `.msi`), the Windows `.zip`, the add-on and bundle artifacts
- a `current` link (a file is used; the host call gate offers no link creation)
- use of registry index anchors; executable memory probe
- from the earlier tests: the unit and version differentials and the hosting session machine

## Faults found elsewhere

- zstandard: computing a frame content checksum traps, when compressing and when decompressing (`compress_zstd_compress(.., true, ..)`, or any archive made by the host tool with its default). Archives are written without it and a first frame that carries one is refused; remove both once fixed
- `$std::errors` as a package does not compile (`_base/errors/runtime/core.vtra` compares a reference with zero); `registry` imports `_base/errors/errors` directly
- `vndi` providers and facade, and `ucf.vtra` (imports a missing `$stdlib::vre::registry`), did not compile when last checked
- the `vndi` Ed25519 and SHA-512 are recorded by their own audit as not independently reviewed

## Registry against the current tree

Assembly is refused: names with two numbers (`E_BUDGET_EXCEEDED`, `E_SHRINK_BLOCKED`) and three pairs of names on one code (`E_FORBIDDEN_GOT` with `ERR_FORBIDDEN_VETRAGOT_ACCESS`, `E_EPOCH_EXPIRED` with `ERR_GOT_EPOCH_EXPIRED`, `E_ECC_DUE` with `ERR_GOT_TMR_CORRUPTION`). The run needs about 3.7 GB resident. `vdk/lookups/errors.vrg` verifies and is reproduced byte for byte from its text view, but the tables of conventions section 8.16 differ from the ones generated from it; neither file was changed.

## Document faults and choices

- page four: the dependency column breaks its own section eight (eight upward layer edges; twenty modules on or behind eager cycles), so conformance requirement four fails for every tree until the table is corrected
- page four: lazy count in section 2.2 differs from the table; the table has more rows than the matrix of page eight
- page five section 13.1: the example `engine: { jit: tiered }` contradicts the boolean key
- chosen here: `BUILD_ID` hashes the release list without the `release` line; the signature file is `release.sums.sig`; `--allow-superuser` is an added flag; archives are limited to 64 MiB unpacked

## Next

lower the memory use of the tree scan; larger archives by streaming; the earlier differential tests.
