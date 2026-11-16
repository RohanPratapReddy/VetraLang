# arg_parser: gaps against docs/cli/vetra-cli-architecture-and-commands.md

| Section | State |
| :--- | :--- |
| 1.1 global flags (grammar, typing) | done: all flags of the table parse and validate; `--mcpu`, `--vmem-tier`, `--manifest-path` are parsed and kept but have no consumer; `-C` runs `chdir` |
| 1.1 `--target` validation | subset: architecture prefixes and `vvm`, `vetra-mpu-v1`; the target registry (`compiler/driver/src/targets.vtra`) does not exist; no did-you-mean for profile and target values |
| 1.1 `--seal` list | subset: syntax checked (`off` alone, `internal,share,cross`); not mapped to scope bits through `seal_cli_scope_bit` |
| 1.1 `--error-format`, `--diag-format`, `--sarif-out` | not built (`--message-format` and `--sarif` are accepted; SARIF output itself is not written) |
| 1.2 exit statuses | done for the ids in `errors.vtra`; the full `CliToolError` table (70 ids) is not copied: only the ids this tree emits |
| 5.1 flag resolution | done for flags, `--config`, `VETRA_PROFILE TARGET THREADS OFFLINE COLOR ENGINE TARGET_DIR WORKSPACE HOME`, the two config files; not built: `$profiles` entries of `registrar.pkg.yml`, `__mk_*__` rank, `VETRAC_FLAGS`, `VETRA_LOG`, `VETRA_SEAL*` |
| 5.2 output contract | done for text and JSON lines; `--color` is a plain on/off (no `syntax_highlighting` policy); `auto` never colors (no tty probe: `ioctl` has no intrinsic) |
| 6.2 config layers | subset: flat `key=value` and `key: value` lines only (no YAML nesting, no `+key` list append, no `alias.*` expansion); a known-key list; unknown key warns `W_CLI_UNKNOWN_CONFIG` |
| 6.4 diagnostics | `ERR_CLI_NOT_IMPLEMENTED` has no registry number (request: allocate one in the CLI band); `ERR_CLI_INPUT_UNREADABLE`, `ERR_CLI_CONTAINER_UNREADABLE`, `ERR_CLI_REJECTED` are local names for situations the docs map to an exit status only |
| 4 `$CliDispatchFSM`, async dispatch | not built: dispatch is a synchronous function pointer call |
| SIGINT (130) | not built |

Rigorous tests still to write: every option kind with boundary values, bundled short flags with values, `--config` layering against files, environment precedence cases, JSON escaping of control bytes and quotes, a help snapshot per command, the 255-argument limit.

Result[T, E], generics, traits and closures are not used here: the CLI root `cli_main` stays at `$lang: 3` (outside this pass), so the whole executable compiles below level 7.
