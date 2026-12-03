# Development Tools: Audit and Resume List

Code: `vetra/vdk/tools/{tool_support,vfmt,var,vpackage,vlint,vetradoc,vtest,vmake,vdigest}` (design: `docs/platform/vdk` pages two, four, five, six, eight, nine and twenty one). Tests: `tests/vdk/tools` and `tests/vetrac/vfmt` (the former not committed). The debugger, profiler and checkpoint page, `vdb` and `vvm` are held until the compiler is complete.

Build all tools: `sh vetra/vdk/tools/tool_support/build_tools.sh <compiler> <output folder>`. Every tool builds in the default profile; SHA-256 and CRC-32C are the library's (compiled and compared with `sha256sum`).

## Removal table
| Removed unit | Why it was imitation | Replacement |
| :--- | :--- | :--- |
| `var/lzma2.vtra` | a private codec under the name LZMA2, compatible with nothing; did not compile | none; compressed archives are refused |
| old `var/archive.vtra` | an in memory wrapper over that codec with decorative state machines | archive tool over the library ustar reader |
| old `vpackage/vpackage.vtra` | made up word packing, no manifest, lock or registry; did not compile | package tool listed below |
| old facades of `var` and `vpackage` | exported the units above | new facades |

`vcmd/core.vtra` of the earlier commits imports names of the removed package unit; that file belongs to the command line item, which is replacing it.

## Done
| Tool | What it does | Checks run |
| :--- | :--- | :--- |
| `var` | create, list, verify, extract, digest of deterministic ustar archives; bounded; links, devices, duplicates and leaving paths refused; extraction into a new folder only | `tests/vdk/tools/var/archive_check.py`, thirty one checks |
| `vpackage` | new, init, check, sync, tree, verify, publish over folder registries; minimal version selection, lock file, checksum and Ed25519 signature before unpacking; no network; no program of a package is run | `tests/vdk/tools/vpackage/package_check.py`, forty one checks |
| `vlint` | legacy spellings, unreachable code, unused variable, naming; levels allow, warn, deny, forbid; never writes | `tests/vdk/tools/source/source_tools_check.py` |
| `vetradoc` | Markdown or JSON of declarations with their comments and doc strings | the same script |
| `vmake` | build files: Phase-0 controls (jobs, arch, prof, hash `sha256`, default target, artifact folder, strict only as false), `$mk_var`, `$mk_env`, `$mk_allow_env`, `$mk_include`, `$mk_phony`, `$mk_target`, `$mk_pattern`, `$mk_clean`; staleness by content; no shell; outputs renamed only when all exist; cycles and leaving paths refused | `tests/vdk/tools/vmake/make_check.py`, forty eight checks |
| `vdigest` | SHA-256 and CRC-32C of files, `<artifact>.sha256` record and check, byte comparison (exit seven) | `tests/vdk/tools/vdigest/digest_check.py`, thirty eight checks |
| `vtest` | runs each `$test` block in a program of its own with a time limit; filter, list, fail fast; `@ignore` (`--ignored`), `@timeout(Ns)`, `@should_panic`; other attributes are refused | the same script, thirty seven checks in all |
| `vfmt` | existing formatter; fixed: paths of `$import` and `$module` pulled apart; `===`, `<==`, wrapping operators split; `$asm` bodies reformatted; `case` and `else:` labels, `do while`, decorator hooks and `$comptime` or `$unsafe` blocks mangled; a statement that begins with `//` or `/*` is now refused | command line checks sixteen, vectors eighty seven, properties two hundred and forty seven with none failing; a formatted copy of the compiler and the earlier tools builds byte identical programs (where the specified sorting of `$import` runs reorders them, only function layout differs and the tool tests pass); a copy of `vre` formats without refusal and a second pass changes nothing |

`vlint`, `vetradoc` and `vtest` work through each source or test in a child process, because the memory of a list is not returned before a process ends.

## Choices made here that the design does not fix
- A registry record carries `key` and `sig`: Ed25519 over `vetra-vpkg-record sha256:<hex of the canonical record text>` (see `vpackage/registry.vtra`). Verification runs the compiler's `--crypto edverify`, named by `--verifier` or `VETRA_VERIFIER`; without it registry packages are refused.
- A package archive is plain ustar. The design asks for tar with zstd.
- The manifest is read in its JSON form only; block YAML is refused.
- `vfmt`: a file path in an import is kept joined as written. The specification has no rule for this form and should gain one.
- `vmake` runs rules one at a time (`-j` is checked and has no effect), with `PATH=/usr/bin:/bin` and the declared environment only. There is no sandbox: a rule can read and write whatever the user can, so a build file is trusted like a program. Rules write `{$mk_out}` to temporary names. The journal is appended text in `<artifact folder>/.vtramk/journal.vjrn`.
- A digest file is an integrity record, not a signature.

## Not built
- Page four: assembler, disassembler, linker, image canon, rehash, verify, fuzz. The `.vasm` and image tools belong to the held virtual machine set; the `.vobj` layout is pending in the design and the compiler writes no objects. Sealing and signing belong to the seal item.
- Page five: parallel rules, sandbox, `$mk_toolchain`, `$mk_pre`, `$mk_post`, `$mk_verify`, `$mk_var_lazy`, pools, depfiles, restat, remote cache, watch, touch, `compile_commands`, timings, Phase-0 controls other than those listed. All are refused.
- Page six: add, remove, update, yank, audit, search, login, network registries, features, workspaces.
- Page eight: benchmarks, fuzzing, doctests, coverage, other test attributes, fixtures, parallel runs, machine readable reports.
- Page nine: HTML documentation and doctests; lints that need types; automatic fixes.
- Page two: the single `vetra` front that dispatches to these tools (command line item).
- `vetrap`: nothing; it needs the held profiler and disassembler.

## Library units
SHA-256 and CRC-32C compile and are used. The TOML, YAML, zstd and Ed25519 units were not verified in this pass, so the manifest, archive and verifier choices above are unchanged.

## Open points in `vfmt`
The earlier eight failures are fixed. Sources that put `//` or `/*` comments where a statement begins (the seed tests, the held debugger sources, some of `vre/vlib`, `vcmd/cli/comp_lib.vtra`) are refused. `--write` over the repository has still not been run and stays the owner's decision; the corpus check covered `vdk` only.

## Resume list
1. Package commands on folder registries: add, remove, update, search, yank (needs manifest rewriting); keep network commands refused.
2. Verify the library Ed25519, zstd and YAML units; then drop the verifier subprocess, accept zstd and block YAML.
3. `vmake`: parallel rules on a worker set, `$mk_pre` and `$mk_post`, `$mk_toolchain`.
4. HTML output and doctests (`vetradoc`, `vtest`), automatic fix of legacy spellings (`vlint`), benchmarks and fuzzing.
5. Image tools, linker, `vetrap` and the debugger after the compiler is complete and the object layout is fixed.
