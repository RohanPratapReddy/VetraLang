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
| `vetra_libexec/` `build_stamp`, `explain_catalogue` | commit and date; the codes `vetra explain` knows, taken from the documents |

With a fourth argument (a unit with its own `main`) only the seed unit is built, as before. `COMPL_SOURCE=DIR` takes the compiler sources from another folder. `build_compl.sh` was not changed.

The installation is not relocatable: the compiler inside it reads `prelude.vtra` from the source folder it was built from.

## 2. Command matrix

| Words | State |
| :--- | :--- |
| `compile`, `build`, `check`, `emit-vbf`, `print target-list/file-names` | run the compiler; target `x86_64-linux`; emit `bin`/`elf64`/`vbf`; `--deterministic` compiles twice and compares |
| profiles | `dev`, `release`, and profiles of the manifest's `$profiles` whose `inherits` chain ends in one of them; honoured keys: `inherits`, `opt_level` 0 to 3, `lto: "off"`, `deterministic`. Any other key refuses the build; `-O` on the command line wins. `run` and `test` do not read `$profiles` |
| workspaces | `build` and `check` at a root with `$workspace` (`$members`, `$exclude`, `$default_members`; folders or a closing `/*`), `-p`/`--package <name>`, one target folder, the root's `$profiles`. Members with dependencies are refused (no shared lock), as are other `$workspace` keys and building from inside a member |
| `make` | `vmake`; `--sandbox=off` (default) or `on` |
| `new`, `init` | `vpackage new`; templates `app` and `lib` |
| `pkg sync/tree/verify/publish` | `vpackage`, folder registries only; publishing needs `--dry-run` or a key and signature made elsewhere |
| `pkg add <name>[@<req>]` (or `--version=<req>`), `pkg remove <name>`, both with `--dev` | `vpackage add/remove`: one name, the manifest keeps its layout and is put back when the sync fails; `--dry-run`, `--build`, `--git`, `--path` and several names are refused. The exit status is that of `vpackage` (3 or 8); `E1-923000013` is not told apart. `vpackage snapshot --until` has no word in `docs/cli` and none was added |
| `pkg search <text>`, `pkg info <name>`, `pkg yank <name>@<version> [--undo]` | `vpackage` on a folder registry (`--registry=<folder>`), no manifest needed; listings verify nothing; `--limit` and `info <name>@<version>` are refused |
| `clean`, `cache --list-translate/--clean-translate` | built in the dispatcher |
| `fmt`, `lint`, `doc` (`md`, `json`), `test` | `vfmt`, `vlint`, `vetradoc`, `vtest` |
| `translate ... -o x.vbf` | `vtra_lower` (llvm, c, cpp, java, rust) |
| `vbf verify/lower/diff --level=bytes`, `dcvbf inspect/verify/strip-recovery` | compiler and `vdigest` |
| `seal verify/inspect`, `keys fingerprint`, `inspect` of a sealed container | `vetra_core` |
| `keys init/status/renew/strip/public/protect/unprotect/sign/verify` | the installation key tool `vetra_key`, words unchanged (see [`installation-key.md`](installation-key.md); its `--root` defaults to `/opt/vetra`); `--json` and `--seal` are refused. Owner approved 2026-12-04 |
| `vre`, `runtime verify`, `mvc` | forwarded to the installed product |
| `image sha256/crc32c`, `tools`, `env`, `explain`, `completions`, `version`, help | built |

Refused, and nothing is done:

| Words | Answer | Waits on |
| :--- | :--- | :--- |
| `run`, `exec` | `E9262`, exit 2 (document checks of engine, profile and folder come first) | virtual machine and supervisor |
| `debug`, `profile` | `E1-923000004`, `E1-923000005`, exit 1 | virtual machine |
| `checkpoint`, `load_from`, `cache --clean-ckpt-expired` | `E9252` or `E9248`, exit 6 | virtual machine |
| `vvm`, `asm`, `image verify/dis/canon/finalize/fuzz` | `E9262` or `E9231`, exit 2 | virtual machine |
| signing, decryption and key words: `seal` of a file, `keys trust`, `vc issue/csr/revoke/import/vrl`, `dcvbf emit/decompile/rewrap/approve`, `--seed`, `emit-dcvbf`, any scope on `compile/build/check/test/make/pkg publish` | `E7652`, exit 1 (`keys export-private`: 2) | password hashing in the library, a key store |
| `emit-ir`, `emit-asm`, `link`, `bench`, `fuzz`, `bootstrap`, `metadata`, `repl`, `install`, `uninstall` | `E9231` or the emit code | not built |
| `vc verify/show/export/list`, `vbf inspect/dis/asm/canon/strip/hash/link/patch/upgrade`, `pkg update/audit/why/outdated/vendor/fetch/owner/login/logout/cache/facades`, `runtime install/list/use/remove` | `E9231`, exit 2 | not built |

## 3. Security

| Rule | How it is met |
| :--- | :--- |
| arguments as vectors, helpers from the installation only (`VP-VDK-05`) | `execve` of `vetra_libexec/<name>` beside `/proc/self/exe`; no shell, no `PATH`, no current folder |
| verifier not selectable (`VF-14`, `VP-SUP-04`) | `--verifier` is refused, the installed compiler is always passed, `VETRA_VERIFIER` is removed from the environment of every helper |
| the environment cannot weaken a compile (`VF-21`) | `VETRAC_FLAGS` may add only `-O0` to `-O3`, `-C opt-level=N`, `-C lto=off`, `--lto=off`, `--profile=dev`, `--check`, `--deterministic`, `--poison`, `--stats`, `--ssa`, `--dump-tokens`, `--bypass=refuse`; any other word is refused (`E9230`) and has to stand on the command line. The command line page calls the variable "extra flags" without this limit |
| environment of helpers | `LD_*`, `DYLD_*`, `PYTHON*`, `VETRA_VERIFIER`, `VETRA_REGISTRY_TOKEN*` removed; `PWD` set |
| bounded, traversal safe files | argument and configuration files are size limited; outputs never replace sources, build files, manifests, locks, `pkg.seen` or links; `clean` stays below the workspace, follows no link and removes no folder that holds a package, repository or sources |
| no network publishing | registry addresses with a scheme are refused (exit 8) |
| scopes only narrow | a project file cannot turn on `share` or `cross`; an alias cannot change a scope or hide a built in word |
| installation seal policy | `<installation>/conf/policy/seal.yml`. Absent: no policy. Present: it and both folders must be real, owned by root or the installation's owner and writable by the owner only, and every key must be understood, else every command that reads scopes stops (`E7651`). The floor joins the scopes of `build`, `check`, `make`, `test`, `pkg publish` and `seal verify` (every `--seal` there is rewritten); `vre` and `vvm` are refused while a floor is set; `allow_cross: false` refuses the cross scope; `allow_no_seal_flag: false` drops `--no-seal` and `--seal=off`; `revocation: strict` is passed to `seal verify`. `allow_export`, `allow_key_backup` and `recovery_recipient` are read, and the words they govern refuse regardless. `min_suite` above 1 is refused. The policy binds this installation only: a copy of the programs elsewhere has none |
| build sandbox (`make --sandbox=on`) | a system call filter on each rule and what it starts: no socket, `ptrace`, `process_vm_writev`, `io_uring` or `pidfd_getfd`; descriptors above 2 are closed; the host's `PATH` is not passed on. No privilege or host change. Files are not confined, so `strict` is refused, and it is no boundary against a hostile rule |

## 4. Differences from the documents

- External subcommands `vetra-<word>` are taken from `vetra_libexec` only, never from `PATH`.
- `doc` has no HTML form, so `--format=md` or `json` is required; `translate` writes modules, not `.vtra` source.
- `make` refuses `--profile` and `--target` (they would not reach the build file).
- `--json`: records come from the dispatcher (and from `vlint`, `vfmt`); other tools keep their text diagnostics, moved to the standard error, followed by the summary record. `--sarif` is refused.
- `vetra mvc` is not in `docs/cli`.

## 5. Verification

Checked on 2026-12-04. Compiler: a private copy of the stable compiler (Dec 3 23:19). Compiler sources of the installation: a snapshot of the committed tree (another change was in progress in `vetrac/compl`). The dispatcher and all helpers including `vtra_lower`, `vre` and `mvc` built.

| Run | Result |
| :--- | :--- |
| `$test` files, dev and release, not committed: `tests/vdk/tools/vcmd/` `environment_flags`, `registry_words`, `seal_policy`, `manifest_features`; `tests/vdk/tools/vmake/` `build`, `sandbox`; `tests/vdk/tools/vpackage/` `commands`, `index_trust` | passed |
| the earlier shell runner `tests/vdk/tools/vcmd/run_matrix_tests.sh` (not committed, not in the layout of `testing.yml`) | 329 passed, 0 failed |
| by hand on the installation: `pkg add` and `remove` on a folder registry; a two member workspace with a custom profile; a seal policy with a floor and a ceiling, then a malformed one; `make --sandbox=on` | as described above |
| `tests/vdk/tools/seal/run_seal_tests.sh` | not run again; the seal units and the seed unit's sources in `vcmd` did not change. Last run: library 58, trust 96, command line 79 passed |

Not covered by a test: `translate` of C, C++, Java and Rust; `completions --install` for zsh and fish; `inspect` of a sealed container through the new dispatcher (the seal runner covers `seal inspect`).

## 6. Open, resume here

1. End to end tests of the matrix as Vetra tests: a `.vtra` test cannot yet build an installation; the shell runner has to be replaced.
2. Workspaces: one shared `pkg.lock` and resolution over all members (needs `vpackage`), so members with dependencies and `pkg` words at the root are refused; `$shared_settings`, `$workspace_dependencies`, `$workspace_package`, `$workspace_lints`, `--exclude`, `test`/`run` over members. Profiles: the other keys need compiler switches.
3. Registries over a network, `--sanitize`, LTO, other targets, SARIF, HTML documentation, doctests, coverage: not built.
4. Sandbox: `--sandbox=strict` (confining reads), `__mk_shell_sandbox__`/`$allow_net`, `$mk_toolchain`. Without `--sandbox=on`, `make` runs rules unconfined; `test` always does.
5. Outputs are checked before the helper writes them; someone who can write in the output folder could still swap in a link between the two.
6. Installation: not relocatable. The compiler takes the trusted tree (raw memory without `$unsafe`) from the place of its prelude, so moving the prelude into the installation also needs the libraries installed there and a decision on what is trusted (owner, with the compiler and the runtime install). The build has no version number.
7. `docs/audit/vulnerability-fixes.md` still lists `VF-21` as open; the vulnerability item records it.
