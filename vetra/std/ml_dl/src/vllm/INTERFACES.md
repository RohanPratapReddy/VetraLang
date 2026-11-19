# vllm module: interfaces and conventions

Facade `vpi.vtra`, parts `core` (integer: block manager, scheduler, state table, errors 9660..9699) and `floats` (float64 sampling). Import `$import: $sm::vllm;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is `int64`. Function lists are the header comments of the parts (prefix `vll_`; the KV pool is a `uint64` slice of reference counts). Float parts reuse `dl_layers_functional` (`lay_exp`).
