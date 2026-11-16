# engine_controls: interface conventions

Facade `engine_controls/src/engine_controls.vtra`; the four modules `width_validator`, `control_registry`, `vmem_startup`, `dunder_evaluator` sit next to it (the paths of Section 3.5d of the scaffolding); this folder holds the generated row data and the two documents. Compile with `--root ec=<vetra/engine_controls/src>`; import with `$import: $ec::engine_controls;`. Language level 1 (status values and offsets, no payload enums yet).

| Document spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| the registry as a static table | functions by row index (`ctl_name_at`, `ctl_code_at`, `ctl_width_at`, `ctl_kind_at`, defaults, range, required flag) in `registry_data.vtra`, generated from `tests/engine_controls/registry.table` by `gen_registry.sh` (drift checked by the gate) | constant arrays of records |
| diagnostics `E0805`, `E0806`, `E0807`, `E0804`, `E0814` | positive integers 805, 806, 807, 804, 814; a classification result carries the number negated; lexer errors are 1 | typed diagnostics of the compiler |
| schema violation of a value | status 1000 (the type system band; the dunder document allocates no dedicated code) | owner convention R2-A5-05 |
| `$vmem` errors (`ERR_VMEM_POLICY_INVALID` ...) | local status values `VMEM_E_*` 1..6 | numbers assigned by the error document |
| record and keyed values | an opaque, brace balanced text span of the source; only `__vmem_tiers__` takes keys, one assignment per canonical tier or alias | per control schemas of the engine documents |

Classification order (`ctl_classify_mode`) is that of section 9.2: three or more boundary underscores (1), shape, inner alphabet `[a-z][a-z0-9_]*` (805), legacy names (807), width law of the mode (806), registry membership (805). `ctl_classify` uses the global limit of 60; a mode of 128 or 256 applies the 12 or 28 limit.

`ctl_eval(src, require_pipeline, &es)` applies statements in textual order (section 10.2), rejects a second binding of a control or of one tier key with 804, and an unbound `__pipeline__` with 814 only when `require_pipeline` is non-zero (an engine image). The `EngineSettings` record is written only by `ctl_eval`; absent controls read as the registry default.

`vmem_startup` is a pure model of the states FRESH, TIERS, ADDR, PARTITION, POLICY, READY (and sticky FAILED); a step called out of order returns `VMEM_E_STATE` without changing the state.
