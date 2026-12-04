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
| `var` | create, list, verify, extract, digest of deterministic ustar archives; bounded; links, devices, duplicates and leaving paths refused; extraction into a new folder only | `tests/vdk/tools/var/archive.vtra` |
| `vpackage` | new, init, check, add, remove, update (raises locked registry versions within the compatibility class, all or named, with `--dry-run`; a bound elsewhere in the graph refuses and writes nothing; `--precise=VERSION` pins one name, also downwards, to a published version that is not withdrawn and that every requirement of its class admits; `--aggressive` also raises what the raised packages require; `--breaking` rewrites direct requirements of the default registry written as one text to the newest release of a later class, and puts the manifest back when that cannot be resolved; its dry run lists the rewrites without resolving them), sync, tree, verify, publish, snapshot (with an optional end), yank, unyank, search, info over folder registries; minimal version selection, lock file, checksum and Ed25519 signature before unpacking; `add` and `remove` change one dependency in the manifest text, synchronise, and put the old manifest back when that fails; no network; no program of a package is run. A member manifest takes dependencies, `$version`, `$edition`, `$license`, `$repository`, `$authors` and `$lints` from the nearest workspace above that lists it (`{"workspace": true}`); a package that does so is not published; `add --workspace-dep` writes `$workspace_dependencies` of the root | `tests/vdk/tools/vpackage/commands.vtra`, `snapshots.vtra`, `index_trust.vtra`, `frame.vtra`, `members.vtra`, `workspace.vtra` |
| `vlint` | legacy spellings, unreachable code, unused variable, naming (a statement after a docstring is seen); levels allow, warn, deny, forbid; writes only under `--fix`, which rewrites legacy spellings where the following unit shows that a statement is meant, and asks for `--allow-dirty` inside a version controlled tree (no version control program is run, so cleanliness is not known) | `tests/vdk/tools/source/lint.vtra` |
| `vetradoc` | Markdown or JSON of declarations with their comments and doc strings | `tests/vdk/tools/source/documentation.vtra` |
| `vmake` | build files: Phase-0 controls (jobs, arch, prof, hash `sha256`, default target, artifact folder, strict only as false), `$mk_var`, `$mk_env`, `$mk_allow_env`, `$mk_include`, `$mk_phony`, `$mk_target`, `$mk_pattern`, `$mk_toolchain`, `$mk_clean`; parallel rules; `$mk_pre` and `$mk_post`; staleness by content; no shell; outputs renamed only when all exist; cycles and leaving paths refused | `tests/vdk/tools/vmake/build.vtra`, `no_shell.vtra`, `sandbox.vtra`, `workers.vtra` |
| `vdigest` | SHA-256 and CRC-32C of files, `<artifact>.sha256` record and check, byte comparison (exit seven) | `tests/vdk/tools/vdigest/commands.vtra` |
| `vtest` | runs each `$test` block in a program of its own with a time limit; filter, list, fail fast; `@ignore` (`--ignored`), `@timeout(Ns)`, `@should_panic`; other attributes are refused; `--doc` runs the `vetra` fences of docstrings as `doc::<item>`, each added to a copy of its source (a fence beginning with `$fn:`, `$struct:`, `$import:` or `$test:` at the top level, any other as the body of a test; a relative import inside a fence is not rewritten) | `tests/vdk/tools/source/runner.vtra` |
| `vfmt` | existing formatter; fixed: paths of `$import` and `$module` pulled apart; `===`, `<==`, wrapping operators split; `$asm` bodies reformatted; `case` and `else:` labels, `do while`, decorator hooks and `$comptime` or `$unsafe` blocks mangled; a statement that begins with `//` or `/*` is now refused | `tests/vetrac/vfmt`: command line, the vectors read from the specification, idempotence on the language tests and the compiler sources, identical executables for a sample of thirty two language tests, file paths of imports. An earlier pass also compared a formatted copy of the compiler and the tools (identical programs, or only function layout where `$import` runs are sorted) and formatted a copy of `vre` |

`vlint`, `vetradoc` and `vtest` work through each source or test in a child process, because the memory of a list is not returned before a process ends.

## Choices made here that the design does not fix
- A registry record carries `key` and `sig`: Ed25519 over `vetra-vpkg-record sha256:<hex of the canonical record text>` (see `vpackage/registry.vtra`). Verification is the standard library's strict Ed25519 verifier inside `vpackage` (a key or commitment of small order is refused); no helper is run. `--verifier=`, which earlier callers passed, is accepted and has no effect.
- A package archive is one Zstandard frame (level nine, with a content checksum) around a ustar archive, made and read by the library codec (`vpackage/frame.vtra`). Checksum and signature are over the stored bytes and are checked before it is unpacked; stored and unpacked size are each bounded by 50 MiB. An archive that is plain ustar is still read, so earlier registries keep working. The `var` tool itself reads and writes plain ustar only.
- The manifest is read in its JSON form only; block YAML is refused.
- Workspace inheritance: the three tables stand under `$workspace`; the workspace of a member is looked for from its folder upwards (at most sixty four steps) only when the member takes something, and a workspace above that cannot be read refuses. A manifest inside an archive has no folder and may take nothing. Paths of `$workspace_dependencies` are relative to the root. `$lints` (own or inherited) is checked and handed to callers (`Manifest.lint_rules`, `lint_levels`); no tool applies it yet. `add --workspace-dep` resolves nothing, since no member uses the new entry.
- `vfmt`: a file path in an import is kept joined as written. The specification has no rule for this form and should gain one.
- `vmake` runs up to `-j` (else `__mk_jobs__`, else one; `auto` is the processors of the process; at most 32) worker processes. Only rules with `$mk_parallel_safe: true` share that time; any other rule runs alone, in graph order. After a failure without `-k` nothing further starts and running rules are awaited. `$mk_pre` and `$mk_post` hold `$exec` and `$std::io::println` only; `{$mk_sha256}` in a `$mk_post` literal is the hash of the first output; a rule whose `$mk_post` fails stays stale. `$mk_toolchain` holds `$compiler` (a path, or a name in `/usr/bin` or `/bin`), `$target` (`x86_64` only) and `$profile`; the bytes of the compiler, the target and the profile are part of every rule key. `$vetrac_version` is refused, because a compiler cannot be asked for its version, and so are `$linker` and `$assembler`; the rules' `PATH` is not extended.
- Rules get `PATH=/usr/bin:/bin` and the declared environment only. `--sandbox=on` refuses sockets and tracing to the rules through a system call filter (`sandbox.vtra`); it does not confine files, so a rule can read and write whatever the user can and a build file is trusted like a program. Without the flag nothing is refused. Rules write `{$mk_out}` to temporary names. The journal is appended text in `<artifact folder>/.vtramk/journal.vjrn`.
- A digest file is an integrity record, not a signature.

## Tool findings of the vulnerability list
| Finding | State | Left open |
| :--- | :--- | :--- |
| VF-14 (`VP-SUP-04`) | fixed: neither the environment nor the command line chooses a verifier; signatures are verified inside `vpackage` | none known |
| VF-13 (`VP-SUP-02`) | closed (the owner decided the default on 2026-12-04): a registry index is read only when a snapshot (`<index>.vsnap`) signs its exact bytes and a sequence under a key of an `index ed25519 KEY` trust line, so a missing or changed index is refused; `pkg.seen` beside `pkg.lock` refuses an older or a second index of a sequence; `snapshot --until=SECONDS` signs an end after which the snapshot is refused, and `index ends` refuses a snapshot without one. The opt out is the trust line `index unsigned`; `sync` then warns | the first read of a package, or a deleted `pkg.seen`, accepts any signed snapshot that has not ended; the end is judged by the host clock; `publish` and `yank` leave the snapshot stale until `snapshot` is signed; `search` and `info` list an index without verifying it, and `add` without a requirement proposes a version from such a listing before `sync` verifies it |
| VF-13 (`VP-SUP-03`) | closed for restricted keys: a trust line may list name patterns after the key, for record and index keys | a key line without patterns still signs every name |
| `VP-VDK-03` | `tests/vdk/tools/vmake/no_shell.vtra`: values never become more words; `--clean` now refuses a folder reached through a link | rules reach files without a sandbox; sockets are refused only under `--sandbox=on` |

Trust file lines: `[index] ed25519 <64 hex> [pattern ...]`, a pattern being a name or a beginning followed by `*`; `index ends`; `index unsigned` (not beside an index key). A project whose dependencies are folders only reads no index and needs none of this.

## Tests
The tests of these tools are Vetra code (`tests/vdk/tools/{support,source,var,vdigest,vmake,vpackage}` and `tests/vetrac/vfmt`, not committed); the earlier Python checks were replaced and removed. A tool is tested through its `main` in a child process (`support/command.vtra`). Some need the installed tree of the testing workflow (`VETRA_ROOT` with `bin/compl`, `docs` and `tests`) and the host programs `patch`, `sha256sum`, `sh`, `cp`, `cat`, `touch` and `false`. All pass in both profiles with a copy of the stable compiler, except that `layout_only.vtra` was run in the development profile only. The replacement compares thirty two programs where the Python check compared at least a hundred, to stay within the time limit of the workflow.

## Not built
- Page four: assembler, disassembler, linker, image canon, rehash, verify, fuzz. The `.vasm` and image tools belong to the held virtual machine set; the `.vobj` layout is pending in the design and the compiler writes no objects. Sealing and signing belong to the seal item.
- Page five: the strict sandbox, `$vetrac_version`, `$linker` and `$assembler` of a toolchain, `$mk_verify`, `$mk_var_lazy`, pools, depfiles, restat, remote cache, watch, touch, `compile_commands`, timings, Phase-0 controls other than those listed. All are refused.
- Page six: `--breaking` for record form dependencies and workspaces, audit, login, owner, network registries, features (also beside `workspace: true`), `$shared_settings`, `$min_vetra`, publishing a package that takes from its workspace (the archive manifest would have to be rewritten), `publish --workspace`; `add` takes registry dependencies only (a path dependency is written by hand).
- Page eight: benchmarks, fuzzing, coverage, other test attributes, fixtures, parallel runs, machine readable reports.
- Page nine: HTML documentation; lints that need types; fixes of other rules; `fixits` in JSON diagnostics; `vlint` does not read `$lints` of a manifest (`vetra lint` passes them as levels) and takes its own rule codes only.
- Page two: the single `vetra` front that dispatches to these tools (command line item).
- `vetrap`: nothing; it needs the held profiler and disassembler.

## Library units
SHA-256, CRC-32C and Ed25519 are used. Ed25519 was checked with `tests/vulnerability/crypto/{eddsa_openssl_vectors,ed25519_strict}.vtra` in both profiles, and signatures made by the compiler's `--crypto edsign` verify in the package tool tests. The zstd unit was compared with the host program in both directions: frames of the host program at levels 1, 3, 9 and 19, without checksum and from a stream (empty, one byte, text, a binary, random bytes and zeros up to 3 MB) were decompressed to the same bytes; altered and cut frames of a sample caused no fault; frames of the library at level three were unpacked by the host program. The package tool uses it (`tests/vdk/tools/vpackage/frame.vtra`). The TOML and YAML units are not yet used, so the manifest choice above is unchanged.

## Open points in `vfmt`
The earlier eight failures are fixed. Sources that put `//` or `/*` comments where a statement begins (the seed tests, the held debugger sources, some of `vre/vlib`) are refused. `--write` over the repository has still not been run and stays the owner's decision; the corpus check covered `vdk` only.

## Resume list
1. Package: `vetra pkg` forwards add, remove, update (with `--dry-run`, `--precise`, `--aggressive`, `--breaking`), sync, search, info, yank and unyank; `snapshot` has no word in `docs/cli` and none was added. Keep network commands refused. For the command line (`vcmd`): its workspace reader still refuses `$workspace_dependencies`, `$workspace_package` and `$workspace_lints`, `pkg add --workspace-dep` is not forwarded (at the root, as `vpackage add --workspace-dep --project=<root>`), and `lint` does not pass the manifest's levels.
2. Verify the library YAML unit; then accept block YAML manifests.
3. `vmake`: `$mk_verify`, pools, depfiles, restat; `$vetrac_version` once a compiler reports a version.
4. HTML output and `--test` (`vetradoc`), benchmarks and fuzzing.
5. Image tools, linker, `vetrap` and the debugger after the compiler is complete and the object layout is fixed.
