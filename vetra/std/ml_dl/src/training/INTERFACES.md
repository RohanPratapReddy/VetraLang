# training module: interfaces and conventions

Facade `vpi.vtra`, parts `core` (integer codec and checks, errors 6400..6499) and `floats` (float64). Import `$import: $sm::training;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is `int64` (0 success, else band number). Function lists are the header comments of the parts (prefix `trn_`). Float parts reuse `dl_layers_functional` (`lay_exp`, `lay_log`).
