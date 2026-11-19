# vdk_catalog: status against docs/platform/vdk/2 and 9

| Part of the documents | Status |
| :--- | :--- |
| 2 section 1.1 global flags | subset: all flags parse and validate (typed values, repeat rule); `--mcpu` and `--manifest-path` are kept without a consumer; `@file` expansion, abbreviations are rejected as documented |
| 2 section 1.2 resolution order | subset: rank constants only; the environment, the build control and `$profiles` layers are not applied |
| 2 section 1.3 command name resolution | subset: built-in matrix and family subcommands; external `vetra-<name>` lookup on the path and `alias.*` expansion are open |
| 2 section 2 master matrix | done: 43 documented commands plus `vvm` and `vmtool` |
| 2 section 3 to 8 command bodies | blocked: commands live in `cli/src`; most owner modules (build, package, debug, test) are not built in this tree |
| 2 section 10 implemented tools | done as a table |
| 2 section 11 exit statuses | done: table, per-group allowed statuses, combination rule; the `130` interrupt appears only in the portable group |
| 2 section 14 registry families | done: classification by number; the complete `CliToolError` table (60 conditions) is not copied |
| 9 documentation, format and lint tools | blocked: the formatter, linter, doc generator and translator are not built; only their command rows exist |
| JDK mapping (14) | subset: eight rows of the tool table |

Rigorous tests needed later: every flag with boundary values, bundled short flags, unknown and abbreviated long flags, duplicate flag matrix, a help snapshot per command, the exit combination rule over all pairs, registry band edges.

## `pkg_facades` (vpi.vtra directory packages)

| Item | State |
| :--- | :--- |
| command row and argument parsing | done as data and parser; the command body (scan, report, rewrite of `mod.vtra`, `index.vtra` and `<m>.vtra` to `<m>/vpi.vtra`) is not built: it belongs to `cli/src` and waits for the compiler to resolve `vpi.vtra` |
| `--path` default | the manifest source root is assumed, not computed |
| exit status | the documented rule (1 under `--check`) only; the registry status of a failed check is pending with the ordinals of the `ERR_PKG_VPI_*` family |
| `vetra new --template lib` scaffolding `src/vpi.vtra` | not built (pending owner confirmation) |

Typed forms (Result/Option/closures) of part of this module: `vdk_typed/GAPS.md`.
