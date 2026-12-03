# Development Tools: Audit and Resume List

Code: `vetra/vdk/tools/{tool_support,vfmt,var,vpackage,vlint,vetradoc,vtest}` (design: `docs/platform/vdk` pages two, four, five, six, eight, nine and twenty one). Tests: `tests/vdk/tools` and `tests/vetrac/vfmt` (the former not committed). The debugger, profiler and checkpoint page, `vdb` and `vvm` are held until the compiler is complete.

Build all tools: `sh vetra/vdk/tools/tool_support/build_tools.sh <compiler> <output folder>`. `var` and `vpackage` need the release profile because they link the compiler's SHA-256.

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
| `vtest` | runs each `$test` block in a program of its own with a time limit; filter, list, fail fast; test attributes are refused | the same script |
| `vfmt` | existing formatter; fixed: file paths of `$import` and `$module` were pulled apart, so formatted sources no longer compiled | command line checks sixteen, vectors eighty seven; the properties script over the language tests has eight failures, the same before and after the fix |

`vlint`, `vetradoc` and `vtest` work through each source or test in a child process, because the memory of a list is not returned before a process ends.

## Choices made here that the design does not fix
- A registry record carries `key` and `sig`: Ed25519 over `vetra-vpkg-record sha256:<hex of the canonical record text>` (see `vpackage/registry.vtra`). Verification runs the compiler's `--crypto edverify`, named by `--verifier` or `VETRA_VERIFIER`; without it registry packages are refused.
- A package archive is plain ustar. The design asks for tar with zstd, and the library zstd does not compile.
- The manifest is read in its JSON form only; block YAML is refused until the library YAML reader compiles.
- `vfmt`: a file path in an import is kept joined as written. The specification has no rule for this form and should gain one.

## Not built
- Page four: assembler, disassembler, linker, image tools (the virtual machine side is held; the compiler writes no relocatable objects).
- Page five: build system and `.vtramk` files, build cache.
- Page six: add, remove, update, yank, audit, search, login, network registries, features, workspaces.
- Page eight: benchmarks, fuzzing, doctests, coverage, test attributes, fixtures, parallel runs, machine readable reports.
- Page nine: HTML documentation and doctests; lints that need types; automatic fixes.
- Page two: the single `vetra` front that dispatches to these tools (command line item).
- `vetrap`: nothing; it needs the held profiler and disassembler.

## Library faults that block tool work (system libraries item)
Top level `$static` is not supported by the compiler, which stops the library SHA-256 and SHA-512 and the checksum unit under flate, zstd, xz and the fourth LZ codec; narrowing or type errors stop the TOML reader (`strings_format/binary_float.vtra`), the YAML reader (`stdlib/file/yaml_toml_ini/tree.vtra`), `crypto_hash_mac_kdf.vtra` and `os_entropy.vtra`.

## Open faults in `vfmt`
Over the language tests of the compiler, formatting is not idempotent for `control_spec`, and changes the program or stops it compiling for `comptime_eval`, `comptime_expr`, `control_spec`, `dec_hooks`, `exact_compare`, `foreign` and `operator_assoc_comptime`. Do not run `--write` over the repository until these are fixed.

## Resume list
1. Fix the open `vfmt` faults above.
2. Replace the compiler digest and the verifier subprocess with the library hash and signature units once they compile; then accept zstd and block YAML.
3. Build system (page five) on the manifest and resolver of `vpackage`.
4. Test attributes, benchmarks and fuzzing once the compiler keeps test names and attributes.
5. Image tools, `vetrap` and the debugger after the compiler is complete.
