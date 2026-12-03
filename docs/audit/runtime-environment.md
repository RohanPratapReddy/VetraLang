# Runtime Environment: Resume List

Code: `vetra/vdk/vre/<folder>` with a `vpi.vtra` facade each and `vetra/vdk/vre/vpi.vtra` above them (design: `docs/platform/vre` pages one to ten). Tests: `tests/vdk/vre` (not committed). `vlib` and `vvm` are not edited.

## Built

| Folder | Content |
| :--- | :--- |
| layout | release descriptor, directory table, `runtime.yml`, home discovery, status ids and exit codes |
| library | shipped module table (generated from page four), spellings, loading modes, closure |
| modules | resolution order, versions, packages |
| config | catalog, units, layers, validation, YAML documents, reload classes |
| policy | limits, capability classes, trust, grant and native documents, grant evaluation, control group values |
| diagnostics | log records with redaction, crash dump directories |
| files | file access confined below a directory; links refused |
| integrity | `release.sums`, build id, Ed25519 signature, tree verification |
| launcher | options, environment, launch sequence, `help version info list-modules config verify check-policy` |
| install | step lists; install, default selection, rollback, removal and recovery below a scope directory |
| profiles | membership, closure, add-on sets, profile defaults, trimming |
| hosting | runtime handle, build id, info, host service table, frozen capability set, live reload |
| conformance | compatibility rules, change classification, report (never claims a level) |
| registry | complete check of `err.vrg`, lookup by code and by name, row fields |

Reused: `$std::errors` (registry byte access), library SHA-256, the `vndi` foundation (YAML, Ed25519, host calls), the tables and rules of the earlier `platform/vre` tree.

## Waiting on the virtual machine (fails closed, `VRE_E_NO_ENGINE`)

`run` and dry run; verification of images and `.vlib` files; the boot image; capability needs read from an image (`check-policy`, trim from images); instance create, load, call, pause, checkpoint, statistics; the agent interface; conformance requirements for the engine, enforcement and library behaviour.

## Not built

- registry writer, text dump and documentation tables, extraction and assignment tools
- `rematerialize`, sealed input, the seal policy file
- distribution archives, package manager forms, a `current` link (a file is used), uninstall of a scope
- host availability table of page four section 7.2, host facility probes of page nine section 4
- native library signatures (`.vsig`), registry anchors and revocation feeds
- the non-Vetra hosting interface and value marshaling

## Compiler and library faults

- `sha256.vtra` and `sha512.vtra` declare module level `$static` arrays, which the stable compiler rejects: everything importing `integrity` (also launcher, install, profiles, hosting, conformance, registry) was compiled only against a scratch mirror with `$static` rewritten to `$const`
- `hash_sha256_finish` traps on unsigned underflow when fifty six to sixty three bytes are buffered (worked round in `integrity/digest`)
- `vrg_fnv` traps on multiplication overflow (own wrapping copy in `registry/verifier`); `vrg_find_name` does not compare the name
- `$std::fs::native`, `vndi` providers and facade, and `ucf.vtra` (imports a missing `$stdlib::vre::registry`) do not compile
- the `vndi` Ed25519 and SHA-512 are recorded by their own audit as not independently reviewed

## Document faults and choices

- page four: the dependency column breaks its own section eight (eight upward layer edges; twenty modules on or behind eager cycles), so conformance requirement four fails for every tree until the table is corrected
- page four: lazy count in section 2.2 differs from the table; the table has more rows than the matrix of page eight
- page five section 13.1: the example `engine: { jit: tiered }` contradicts the boolean key
- chosen here: `BUILD_ID` hashes the release list without the `release` line; the signature file is `release.sums.sig`; `--allow-superuser` is an added flag

## Next

registry writer and dump; correct the page four table; remove the digest and name hash copies once the library is fixed; recheck with the stock compiler once `$static` is accepted.
