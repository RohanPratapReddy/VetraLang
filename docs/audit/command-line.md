# The `vetra` command line: state and resume list

State on 2026-12-04. Code: [`vetra/vdk/tools/vcmd`](../../vetra/vdk/tools/vcmd/). Designs: [`docs/cli`](../cli/). The seal and key words are described in [`seal-and-cli.md`](seal-and-cli.md).

## 1. Layout and build

`sh vcmd/build_front.sh <compl> <folder>/vetra <work folder>` makes an installation:

| File | Content |
| :--- | :--- |
| `vetra`, `vetrac` | the dispatcher (`vcmd/matrix`); `vetrac` accepts the compiler words only |
| `vetra_libexec/compl`, `vetra_core` | the seed unit (compiler, seal units, `vcmd/front`); as `compl` it is the compiler, otherwise the seal and key words |
| `vetra_libexec/` `var vpackage vfmt vlint vetradoc vtest vmake vdigest` | the development tools (`tool_support/build_tools.sh`) |
| `vetra_libexec/` `vtra_lower vre vetra_key mvc` | optional; a failed build is reported and the command that needs it refuses; `VETRA_FRONT_SKIP="vre mvc"` leaves them out |
| `vetra_libexec/` `build_stamp`, `explain_catalogue`, `diagnostic_bands` | commit and date; the codes `vetra explain` knows, taken from the documents and from the message table of the compiler sources; the master band table of the diagnostics convention, shown by `print diagnostic-codes` |

With a fourth argument (a unit with its own `main`) only the seed unit is built, as before. `COMPL_SOURCE=DIR` takes the compiler sources from another folder. `build_compl.sh` was not changed.

The installation is not relocatable: the compiler inside it reads `prelude.vtra` from the source folder it was built from.

## 2. Command matrix

| Words | State |
| :--- | :--- |
| selection | at a workspace root `build`, `check` and `test` take `--exclude=<member>` (repeatable, a member name), `check --all` takes every member; `-p` goes without it. For `test` it also goes without named sources |
| `compile`, `build`, `check`, `emit-vbf`, `print target-list/file-names` | run the compiler; target `x86_64-linux`; emit `bin`/`elf64`/`vbf`; `--deterministic` compiles twice and compares |
| feature switches | `compile`, `build`, `check`, `emit-vbf` and `vetrac` take `--disable=<name,...>`, `--enable=<name,...>` and `--preset=kernel` and give them to `compl`; `print feature-switches` lists the switches, defaults and kernel preset ([`../cli/vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md), Section 3.3.4a). Unknown, empty and contradicting requests are refused before anything is read or written, among them `--enable` against the kernel preset, which `compl` itself would pass over silently. `--enable=python_layout` and `--enable=dynamic_values` are refused here with the reason, since `compl` refuses both. Switches are refused with `--from-vbf`, in `VETRAC_FLAGS` and by `test`. The compiler holds the kernels of its own tree under the preset; `--enable` of what the preset takes away, for a source in a `vdk/tools/vetrac/kernels` folder, is warned of (`W_CLI_KERNEL_PRESET`) and left to the compiler, since the dispatcher does not know the compiler's tree. The table in `vcmd/matrix/switches.vtra` repeats the compiler's; the runner compares the names |
| `check --fix [--allow-dirty]` | rewrites the legacy statement spellings (`E0811`) through `vlint`, in the named files and folders or else in the sources of the package or default members, then checks; links are never written through, and a refusal of the check's own words comes before anything is written. It takes no `-p`, `--all` or `--exclude`. A finding that no rewrite settles is exit 9 when the check itself passes |
| profiles | `dev`, `release`, and profiles of the manifest's `$profiles` whose `inherits` chain ends in one of them; honoured keys: `inherits`, `opt_level` 0 to 3, `lto: "off"`, `deterministic`. Any other key refuses the build; `-O` on the command line wins. `test` takes the implied profile `test` (it inherits `dev`) or the one named, and gives its base and level to `vtest`; `deterministic` is not checked for tests (`W_CLI_PROFILE_PARTLY`). `test` cannot be built or inherited elsewhere. `run` refuses a profile that is or inherits `baremetal` (`E9264`); it starts nothing in any case |
| workspaces | `build` and `check` at a root with `$workspace` (`$members`, `$exclude`, `$default_members`; folders or a closing `/*`), `-p`/`--package <name>`, one target folder, the root's `$profiles`. One `pkg.lock` at the root serves all members: `build` brings it up to date when a member has dependencies, and `pkg sync`, `update`, `tree` and `verify` work on it there. `pkg add` and `remove` run inside a member: its manifest is edited, the lock and package cache of the root follow, and the manifest is put back when that fails (`vpackage --member ... --edit=<folder>`). `publish` runs in a member. `$workspace_dependencies`, `$workspace_package` and `$workspace_lints` are accepted and checked with the reader of `vpackage`, through which members take from them. `pkg add --workspace-dep`, at the root or in a member, adds to `$workspace_dependencies` of the root and changes no lock. Otherwise `pkg add`, `remove` and `publish` at the root (which has no dependencies of its own), the remaining `pkg` words inside a member, other `$workspace` keys and building from inside a member are refused. `test` at the root without named sources takes `src` and `tests` of the default members, of the members named with `-p`/`--package` (repeatable), or of all with `--all`; an unknown name is `ERR_CLI_WORKSPACE_MEMBER_MISSING`. `fmt`, `lint` and `doc` without named sources take, besides the folders of the root itself, those of the default members (`doc` only `src`). Imports are not resolved through the lock |
| `make` | `vmake`; `-j`/`--jobs` is forwarded (parallel rules); `--sandbox=off` (default) or `on` |
| `new`, `init` | `vpackage new`; templates `app` and `lib` |
| `pkg sync/tree/verify/publish` | `vpackage`, folder registries only; publishing needs `--dry-run` or a key and signature made elsewhere |
| `pkg add <name>[@<req>]` (or `--version=<req>`), `pkg remove <name>`, both with `--dev` | `vpackage add/remove`: one name, the manifest keeps its layout and is put back when the sync fails; `--dry-run`, `--build`, `--git`, `--path` and several names are refused; `add --workspace-dep` goes without `--dev`. The exit status is that of `vpackage` (3 or 8); `E1-923000013` is not told apart. `vpackage snapshot --until` has no word in `docs/cli` and none was added |
| `pkg update [<name>...] [--dry-run] [--aggressive\|--breaking]`, `pkg update <name> --precise=<ver>` | `vpackage update`: raises locked registry versions within the compatibility class (with `--aggressive` also what the raised packages require), pins one name to a version that its requirements admit, or with `--breaking` rewrites requirements to a later class; `--locked` and `--frozen` allow `--dry-run` only. `pkg snapshot` has no word in `docs/cli` and none was added (`vpackage snapshot` is run directly) |
| `pkg search <text>`, `pkg info <name>`, `pkg yank <name>@<version> [--undo]` | `vpackage` on a folder registry (`--registry=<folder>`), no manifest needed; `search` and `info` verify the index under `--trust=<file>` (against the `pkg.seen` of the project here) and without it list unverified and say so; `yank` takes no `--trust`; `--limit` and `info <name>@<version>` are refused |
| `clean`, `cache --list-translate/--clean-translate` | built in the dispatcher |
| `fmt`, `lint`, `doc` (`html`, the default, `md`, `json`), `test` | `vfmt`, `vlint`, `vetradoc`, `vtest`; `doc --theme=light\|dark\|auto` goes with `html`; `--open` is refused |
| manifests | the dispatcher reads `registrar.pkg.yml` in the JSON or the YAML block form, with the reader of `vpackage` |
| `lint --fix [--allow-dirty]` | `vlint`: rewrites legacy statement spellings; a named link is refused; inside a version controlled tree `--allow-dirty` is needed (`ERR_CLI_DIRTY_TREE_REFUSED`, exit 2) |
| lint levels | `lint` passes `$lints` of the manifest, inherited ones included, before `lint.level.<rule>` of the configuration and the command line, which have the last word. At a workspace root each file takes the levels of the member that holds it (a rooted root states its own with `$lints`), with one run of `vlint` for each set of levels; `--json` is refused when the sets differ. `vlint` judges the names: the lint names of the conventions; a lint it does not check may be `allow` or `warn` (noted), and `deny` or an unknown name is refused (exit 2). The legacy statement audit `E0811` cannot be written in a manifest, whose names are lower case. Levels are not passed to compiles: `docs/cli` gives them no word for it and the compiler has no lint flags |
| `test --doc`, `doc --test` | `vtest --doc` on the `vetra` fences of docstrings; a failed one is exit 4 under `test`, 11 under `doc`. Both are refused under a protection scope. `doc --test` writes no documentation and takes no `--format` or `--output` |
| test flags | forwarded to `vtest`: filter, `--exact`, `--skip`, `--list`, `--ignored`, `--include-ignored`, `--fail-fast`, `--no-fail-fast`, `--fail-if-empty`, `--nocapture`, `--timeout`, `--shuffle`, `--seed`, `--test-threads=<n\|auto>` (`vtest` runs as many tests of a file at once as there are processors, one with `--shared-folder`; without the flag a count from `-j`, `VETRA_THREADS` or `build.jobs` is passed on, except with `--shared-folder`), `--tap` (not in `docs/cli`), `--sarif`, `--sarif-out`, `--junit`, `--shared-folder` (not in `docs/cli`: each test otherwise runs in an empty folder of its own). Report files never replace sources, manifests or locks. With `--json` or `--message-format=json` the records of `vtest` are the standard output, closed by the summary record of `vetra` (`doc --test` the same; `--list` writes the summary only); `--tap` is then refused and SARIF needs `--sarif-out`. `--coverage`, `--sched-fuzz`, `--deadlock-check`, `--vmem-ecc-inject`, `--ckpt-roundtrip` are refused; `--sarif` is refused for every other command |
| `translate ... -o x.vbf` | `vtra_lower` (llvm, c, cpp, java, rust) |
| `vbf verify/lower/diff --level=bytes`, `dcvbf inspect/verify/strip-recovery` | compiler and `vdigest` |
| `seal verify/inspect`, `keys fingerprint`, `inspect` of a sealed container | `vetra_core` |
| `keys init/status/renew/strip/public/protect/unprotect/sign/verify` | the installation key tool `vetra_key` (see [`installation-key.md`](installation-key.md)). Without `--root` the root of this installation is added (Section 3); when it cannot be determined nothing is started (exit 2). `--json` and `--seal` are refused. Owner approved 2026-12-04 |
| `vre`, `runtime verify`, `mvc` | forwarded to the installed product |
| `image sha256/crc32c`, `tools`, `env`, `explain`, `completions`, `version`, help | built; `explain` knows the `CliToolError`, `ERR_MK_*`, `ERR_BOOT_*`, `SealError` and `ERR_BAND_*` members and the codes the compiler prints, not the rest of the registry |

Refused, and nothing is done:

| Words | Answer | Waits on |
| :--- | :--- | :--- |
| `run`, `exec` | `E9262`, exit 2 (document checks of engine, profile and folder come first) | virtual machine and supervisor |
| `debug`, `profile` | `E1-923000004`, `E1-923000005`, exit 1 | virtual machine |
| `checkpoint`, `load_from`, `cache --clean-ckpt-expired` | `E9252` or `E9248`, exit 6 | virtual machine |
| `vvm`, `asm`, `image verify/dis/canon/finalize/fuzz` | `E9262` or `E9231`, exit 2 | virtual machine |
| signing, decryption and key words: `seal` of a file, `keys trust`, `vc issue/csr/revoke/import/vrl`, `dcvbf emit/decompile/rewrap/approve`, `--seed`, `emit-dcvbf`, any scope on `compile/build/check/test/make/pkg publish` | `E7652`, exit 1 (`keys export-private`: 2) | password hashing in the library, a key store |
| `emit-ir`, `emit-asm`, `link`, `bench`, `fuzz`, `bootstrap`, `metadata`, `repl`, `install`, `uninstall` | `E9231` or the emit code | not built |
| `vc verify/show/export/list`, `vbf inspect/dis/asm/canon/strip/hash/link/patch/upgrade`, `pkg audit/why/outdated/vendor/fetch/owner/login/logout/cache/facades`, `runtime install/list/use/remove` | `E9231`, exit 2 | not built |

## 3. Security

| Rule | How it is met |
| :--- | :--- |
| arguments as vectors, helpers from the installation only (`VP-VDK-05`) | `execve` of `vetra_libexec/<name>` beside `/proc/self/exe`; no shell, no `PATH`, no current folder |
| a stopped `vetra` leaves no work running | each helper is told to terminate when `vetra` dies before it (parent death signal, kept across `execve`), whatever ended `vetra`; before this, `vetra make` killed alone left `vmake` running its remaining commands. `vmake` ends its commands on it, up to a few seconds later. What other helpers do with their own children is theirs: the programs of a running test are not covered |
| verifier not selectable (`VF-14`, `VP-SUP-04`) | `--verifier` is refused; `vpackage` verifies signatures itself with the standard library and runs no helper for it; `VETRA_VERIFIER` is removed from the environment of every helper |
| the environment cannot weaken a compile (`VF-21`) | `VETRAC_FLAGS` may add only `-O0` to `-O3`, `-C opt-level=N`, `-C lto=off`, `--lto=off`, `--profile=dev`, `--check`, `--deterministic`, `--poison`, `--stats`, `--ssa`, `--dump-tokens`, `--bypass=refuse`; any other word is refused (`E9230`) and has to stand on the command line. The command line page calls the variable "extra flags" without this limit |
| environment of helpers | `LD_*`, `DYLD_*`, `PYTHON*`, `VETRA_VERIFIER`, `VETRA_REGISTRY_TOKEN*` removed; `PWD` set |
| bounded, traversal safe files | argument and configuration files are size limited; outputs never replace sources, build files, manifests, locks, `pkg.seen` or links; `clean` stays below the workspace, follows no link and removes no folder that holds a package, repository or sources |
| no network publishing | registry addresses with a scheme are refused (exit 8) |
| scopes only narrow | a project file cannot turn on `share` or `cross`; an alias cannot change a scope or hide a built in word |
| installation root | in the release layout (`.github/workflows/bootstrap.yml` and `release.yml`) `vetra` lies in `<root>/bin` beside `<root>/vetra` (sources) and `<root>/docs`. The root, which is also the runtime home, is the folder above the `bin` folder that holds the running `vetra`; no flag or environment variable of `vetra` moves the policy. `keys` additionally needs `<root>/vetra/vdk/tools/vetrac/seal` |
| installation seal policy | `<runtime-home>/conf/policy/seal.yml`, the file the runtime launcher reads. A file left at the earlier place `<root>/bin/conf/policy/seal.yml` stops the command and names the new place. A `vetra` outside a `bin` folder has no runtime home and reads none. Absent: no policy. Present: it and both folders must be real, owned by root or the owner of the root and writable by the owner only, and every key must be understood, else every command that reads scopes stops (`E7651`). The floor joins the scopes of `build`, `check`, `make`, `test`, `pkg publish` and `seal verify` (every `--seal` there is rewritten); `vre` and `vvm` are refused while a floor is set; `allow_cross: false` refuses the cross scope; `allow_no_seal_flag: false` drops `--no-seal` and `--seal=off`; `revocation: strict` is passed to `seal verify`. `allow_export`, `allow_key_backup` and `recovery_recipient` are read, and the words they govern refuse regardless. `min_suite` above 1 is refused. The policy binds this installation only: a copy of the programs elsewhere has none |
| build sandbox (`make --sandbox=on`) | a system call filter on each rule and what it starts: no socket, `ptrace`, `process_vm_writev`, `io_uring` or `pidfd_getfd`; descriptors above 2 are closed; the host's `PATH` is not passed on. No privilege or host change. Files are not confined, so `strict` is refused, and it is no boundary against a hostile rule |

## 4. Differences from the documents

- External subcommands `vetra-<word>` are taken from `vetra_libexec` only, never from `PATH`.
- `doc` writes one self contained HTML page unless `--format` says otherwise; `translate` writes modules, not `.vtra` source.
- `make` refuses `--profile` and `--target` (they would not reach the build file).
- `--json`: records come from the dispatcher (and from `vlint`, `vfmt`); other tools keep their text diagnostics, moved to the standard error, followed by the summary record. `--sarif` is refused.
- `vetra mvc` is not in `docs/cli`. Its words reach `mvc` unchanged (apart from `--json`, `--config` and `-C` handling of the dispatcher), so `--float=scalar`, `--format=efi|binary` and `-g` of `mvc` need nothing here. No documented `compile` word was mapped onto them.
- `docs/cli` gives `pkg add` no member selection, so in a workspace it is run inside the member.

## 5. Verification

Checked on 2026-12-04. Compiler: a private copy of the stable compiler. Compiler sources of the installation: a snapshot of the committed tree (another change was in progress in `vetrac/compl`). The dispatcher and all helpers including `vtra_lower`, `vre`, `vetra_key` and `mvc` built.

Latest pass (helpers bound to `vetra`, `test --exclude`, compiler codes in `explain`; 2026-12-05). The committed tree `9fd2a6e13` was copied into scratch and built there, helpers by a compiler built from its sources with the stable compiler, since the compiler refuses raw memory in sources outside its own tree:

| Run | Result |
| :--- | :--- |
| the committed tree: dispatcher and all helpers built, `tests/vdk/tools/vcmd/run_matrix_tests.sh` (first run since `vmake` got its guard processes) | 584 passed, 0 failed |
| the same with the changes of this pass, with new cases for `test --exclude`, `vetra make` ended by `TERM` and by `KILL`, the codes of `explain`, `print diagnostic-codes`, translation of the C, C++, Java and Rust samples (translated, lowered and run) and the zsh and fish completion folders | 638 passed, 0 failed |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (they wait for the owner's approval) |

The pass before that (the threads of `vtest`, the kernels of the tree; compiler of 2026-12-04 23:37, compiler sources, `vfmt` and kernels of `f86724098`):

| Run | Result |
| :--- | :--- |
| the dispatcher and all helpers built | built |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, with new cases for the thread words (read from a stand-in runner) and the kernels note | 584 passed, 0 failed |
| by hand: a source with a `$list` among the kernels of the scratch compiler's tree, with and without `--enable=containers` | refused by the kernel rule both times; warned with the flag |
| what the command line tests take from the environment: `vtest` gives a test no `VETRA_ROOT`; no file under `tests/vdk/tools/vcmd/` or `tests/vulnerability/vcmd/` reads it, and the runner takes the installation as its argument | nothing to change |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (they wait for the owner's approval) |

The pass before that (feature switches; compiler of 23:37, compiler sources and `vfmt` from the committed tree):

| Run | Result |
| :--- | :--- |
| the dispatcher and all helpers built | built |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, with new cases for the feature switches, their listing against the names the compiler prints, and the refusals | 554 passed, 0 failed |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (they wait for the owner's approval); `feature_switches` is new, neither compiled nor run |

The pass before that (test records under `--json`, `--shared-folder`, `check --fix`, a rule time limit; compiler of 23:05):

| Run | Result |
| :--- | :--- |
| the dispatcher and all helpers built | built |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, first run since each test has its own folder, with new cases for the folders, the test records, `check --fix` and `$mk_timeout` | 497 passed, 0 failed |
| exits and buffered output: the units of `vcmd` import no buffered writer; they write through system calls, and the only direct process exit is that of a child whose helper could not be started | nothing to change |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (they wait for the owner's approval) |

The pass before that (`--trust` listings, the new `vtest` flags, the lint levels of the catalogue; compiler of 21:46):

| Run | Result |
| :--- | :--- |
| the dispatcher and all helpers built, after the compiler changes to casts after unary operators and to clones | built |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, with new cases for the test flags and reports, ignored tests, unreachable code, the audit that takes no level and listings under `--trust` | 467 passed, 0 failed |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (they wait for the owner's approval) |

The pass before that (block manifests, rooted `$lints`, lint names left to `vlint`, `doc` in HTML; compiler of 19:36):

| Run | Result |
| :--- | :--- |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, with new cases for the HTML page and themes, a rooted workspace, block manifests and lints that are not built | 420 passed, 0 failed |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (the owner decides) |

The pass before that (workspace tables, `pkg add --workspace-dep`, lint levels of manifests; compiler of 17:49):

| Run | Result |
| :--- | :--- |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh`, with new cases for member walking, doctests, `--exclude`, lint levels and the workspace tables | 390 passed, 0 failed |
| by hand on a scratch workspace: `pkg add --workspace-dep` with the requirement taken from a folder registry, the same under `--locked` (refused) | as described above |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (the owner decides) |

The pass before that (`lint --fix`, doctests, member walking and `--exclude`; compiler of 10:15):

| Run | Result |
| :--- | :--- |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh` (the expectation for `lint --fix` changed) | 342 passed, 0 failed |
| by hand on a scratch workspace: `lint`, `lint --fix` with and without `.git`, a named link, `doc --format=md`, `test --doc` and `doc --test` passing and failing, `check --all`, `--exclude`, unknown names | as described above |
| `compl --integer-slash --check` of the dispatcher | clean |
| `$test` files under `tests/vdk/tools/vcmd/` | not run (the owner decides); `workspace_words` edited again, not compiled |

The pass before that (after the runtime folders were regrouped and signature checks moved into `vpackage`; compiler of 08:23):

| Run | Result |
| :--- | :--- |
| `tests/vdk/tools/vcmd/run_matrix_tests.sh` | 342 passed, 0 failed |
| by hand: `pkg add` of a signed registry package and `pkg remove` inside a workspace member | the member manifest and the root lock and cache changed as described. `pkg add` there had been broken by the removal of `--verifier` (the package name was overwritten); fixed |
| `compl --integer-slash --check` of the dispatcher | no place left in `vcmd`; one remains in `tool_support/host_io.vtra` (development tools) |
| `$test` files under `tests/vdk/tools/vcmd/` | **not run in this pass**: they were part of a command that another pass was refused permission for, and the owner decides. `workspace_words` was edited to the new words of the package tool and has not been compiled |

The pass before (compiler of 02:25):

| Run | Result |
| :--- | :--- |
| `$test` files, dev and release, not committed: `tests/vdk/tools/vcmd/` `environment_flags`, `registry_words`, `seal_policy`, `manifest_features`, `key_root`, `workspace_words`; `tests/vdk/tools/vpackage/` `commands`, `snapshots`, `index_trust`, `members` | passed |
| `$test` files, dev only in this pass: `tests/vdk/tools/vmake/` `build`, `no_shell`, `sandbox`; `tests/vdk/tools/source/runner`; `tests/vulnerability/vcmd/profile_builtin` | passed |
| the earlier shell runner `tests/vdk/tools/vcmd/run_matrix_tests.sh` (not committed, not in the layout of `testing.yml`), all helpers built | 339 passed, 0 failed |
| by hand on a scratch installation: a two member workspace (`test` at the root with default members, `-p`, `--all` and an unknown name; `pkg remove` inside a member; `pkg add` at the root and `pkg sync` in a member refused) | as described above |
| the root that `keys` adds | checked on the words it builds (`key_root`); no key word was run without `--root` |
| `tests/vdk/tools/seal/run_seal_tests.sh` | not run again; the seal units and the seed unit's sources in `vcmd` did not change. Last run: library 58, trust 96, command line 79 passed |

Not covered by a test: `inspect` of a sealed container through the new dispatcher (the seal runner covers `seal inspect`).

## 6. Open, resume here

1. End to end tests of the matrix as Vetra tests: a `.vtra` test cannot yet build an installation; the shell runner has to be replaced. A replacement under `tests/vdk/tools/vcmd/` could not be run while those tests wait for the owner.
2. Workspaces: `$shared_settings` has no stated order against profiles; compiler lints named in `$lints` have no effect on a compile; `run` starts nothing in any case. Profiles: the other keys need compiler switches.
3. Registries over a network, `--sanitize`, LTO, other targets, SARIF other than that of `test`, `doc --open`, coverage: not built.
4. Sandbox: `--sandbox=strict` (confining reads), `__mk_shell_sandbox__`/`$allow_net`; what `vmake` still refuses is listed in [`development-tools.md`](development-tools.md). Without `--sandbox=on`, `make` runs rules unconfined; `test` always does.
5. Outputs are checked before the helper writes them; someone who can write in the output folder could still swap in a link between the two.
6. Installation: not relocatable. The compiler takes the trusted tree (raw memory without `$unsafe`) from the place of its prelude, so moving the prelude into the installation also needs the libraries installed there and a decision on what is trusted (owner, with the compiler and the runtime install). The build has no version number. `COMPL_SOURCE` has to hold `vfmt` beside `vetrac` (the compiler facade lists `../../vfmt/format.vtra`).
7. Feature switches, left open. Needs a decision: a manifest setting (no document defines a key; `$features` is the optional features of a package, and a profile refuses unknown keys), and whether `VETRAC_FLAGS` may add `--disable` and `--preset=kernel`, which only restrict. `test` needs `vtest` to pass compiler words (development tools). The python layout and dynamic values wait for the compiler and the interpreter; their refusals here go when `compl` accepts them.
