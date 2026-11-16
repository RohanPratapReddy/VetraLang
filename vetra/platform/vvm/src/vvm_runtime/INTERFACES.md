# vvm_runtime: interfaces

`Result[T, E]` and `Option[T]` (result); `VvmBudget` with `vvm_budget_new/reserve/release/free` (tiers); `$trait Fiber`, `vvm_fiber_run`, `vvm_fiber_round` (sched; call with explicit `[Type]`); `vvm_path_canon`, `vvm_glob_match` (path); `VvmNative`, `vvm_native_check`, `vvm_native_check_args` (args); `vvm_init_globals`, `vvm_verify_payload`, `vvm_conform_run` (hooks). Errors are int64 `VVM_E_*` statuses. Compile with `--root vvm=<vetra>/platform/vvm/src` at level six or above.
`options`: `vvm_ckpt_check`, `vvm_semver_compat`, `vvm_resolve_layers`, `vvm_env_int`, `vvm_trap_exit`.
