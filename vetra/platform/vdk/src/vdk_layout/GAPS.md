# vdk_layout: status against docs/platform/vdk/1 and 15

Status words: done, subset (works for the stated subset), open (not built), blocked (needs another product).

| Part of the documents | Status |
| :--- | :--- |
| 1 section 3 and 4 reference layout, immutability rule | done as a table (27 rows); relocatability (no absolute path inside a file) not checked |
| 1 section 9 home discovery | done for the four sources as a pure function; the executable path and environment are read by the caller |
| 1 section 8 per-host layouts | done as a table; BSD rows are PENDING as in the document |
| 1 section 10 writable state | done as a table |
| 1 section 11 release descriptor | subset: key=value parse and validation; `vdk.yml` and `release.sums` are not parsed, no SHA-256 of a tree is computed |
| 1 section 12 integrity of an installed tree | blocked: needs file system access and the digest library of the tree |
| 15 section 2 versions, bump rules | done: strict SemVer parse, precedence, bump classes |
| 15 section 3 compatibility with the runtime | subset: numeric rules only; the interface hash comparison against the runtime manifest is open |
| 15 section 4 editions and language levels | subset: edition window, level limit two; the level to edition mapping is a pending convention |
| error registry | `VDK_ERR_NOT_IMPLEMENTED` is the registry-less `ERR_CLI_NOT_IMPLEMENTED`: a number is to be allocated in the CLI band; `ERR_CLI_PACKAGE_NAME_INVALID` is in the overflow band and carries the local value 9300 here |

Rigorous tests needed later: SemVer precedence against the 2.0.0 test corpus, release descriptors with malformed lines at every position, a layout walk of a real installed tree, home discovery with symlinked executables, fuzzed descriptors.

## `vpi_errors`

| Item | State |
| :--- | :--- |
| names, severities, notes of section 10.8 | done as a table with local values |
| registry ordinals | pending (owner decision, modules document section 10.10 item 4); replace the local values and extend `vdk_error_number` then |
| message texts | notes only; full message text not built |
| `ERR_MOD_001`, `ERR_MOD_002`, `ERR_MOD_003`, `ERR_MOD_501` (module level ids that stay) | not in this table |

Typed forms (Result/Option/closures) of part of this module: `vdk_typed/GAPS.md`.
