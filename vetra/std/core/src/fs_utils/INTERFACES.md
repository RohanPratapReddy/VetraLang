# fs_utils: interfaces

Facade `../fs_utils.vtra`; import `$import: $sc::fs_utils;` (`--root sc=<vetra>/std/core/src`). Modes are `uint64`; statuses are `int64` (0 success, negative = minus an `ERR_FSU_*` value).

| Part | Exports |
| :--- | :--- |
| `stat` | all `ST_*`, `S_*`, `UF_*`, `SF_*`, `FILE_ATTRIBUTE_*`, `IO_REPARSE_TAG_*` constants; `s_imode`, `s_ifmt`, `s_is*`, `filemode(mode, out)` |
| `cmp` | `cmp_names_*` (newline separated name lists), `cmp_default_ignored`, `cmp_membership`, `cmp_bytes`, `cmp_signature_equal`, `cmp_shallow_decision`, `cmp_memo_get/put`, `cmp_clear_cache`; stubs `cmp_files`, `cmp_cmpfiles`, `cmp_dircmp_report` |
| `input` | fileinput state machine `inp_input/close/nextfile/line_read/get_lineno/get_filelineno/fileno/isfirstline/isstdin`; stub hooks |
| `lines` | linecache over in-memory text: `lines_span/count/getline`, cache bookkeeping `lines_cache_*`, `lines_clearcache`; stubs `lines_updatecache`, `lines_lazycache` |
| `errors` | `ERR_FSU_*` local values (band pending) |

Octal literals are not accepted by the bootstrap compiler, so mode constants are written in hex.
