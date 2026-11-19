# airllm module: interfaces and conventions

Facade `vpi.vtra`, part `core`. Import `$import: $sm::airllm;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is `int64` (0 success, else band number 6160..6199). Function list is the header comment of `core.vtra` (prefix `alm_`; ring slot table is two `uint64` slices: state and epoch).
