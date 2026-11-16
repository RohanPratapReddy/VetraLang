# vvm_launcher: interfaces and conventions

Facade `../vvm_launcher.vtra`, parts `options.vtra` and `text.vtra`. Library document: `docs/platform/vvm/12`. Import `$import: $vvm::vvm_launcher;`.

Input convention: the argument vector is passed as one line of space-separated tokens (no quoting; an empty argument cannot be represented) and the environment as lines `KEY=VALUE`; both are caller buffers and records hold offsets into them. Call `vvm_apply_env` first, then `vvm_parse_args`: explicit options beat environment variables, which beat the defaults. Statuses: `VVM_OK` or `VVM_E_BAD_FLAG` (exit 2).

Names: `VvmOpts`, `vvm_opts_init`, `vvm_parse_args`, `vvm_apply_env`, `VVM_SC_*`, `VVM_MODE_*`, `vvm_next_token vvm_parse_dec vvm_slice_is`.

Options implemented: `--mode --jit --osr --tierup --arena-mb --stack-mb --max-frames --max-steps --caps --argv0 --diag --counters --trace --strict --allow-foreign --require-signed`, both `--opt=V` and `--opt V` forms, `--` for program arguments; environment: `VVM_CAPS VVM_ARENA_MB VVM_STACK_MB VVM_MAX_FRAMES VVM_TIERUP VVM_OPTS` (trusted launchers only).
