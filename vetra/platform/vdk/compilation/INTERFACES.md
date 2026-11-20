# compilation engine: interfaces

Import `$import: $vk::compilation;` with `--root en=<vetra>/platform/vdk/compilation --root bt=<vetra>/platform/vdk/lib`. Reused: `$bt::str` (`str_eq`, `str_starts_with`). Status values are `int64`: 0 success, else a CompileError code of `errors.vtra`.

| Part | Functions |
| :-- | :-- |
| errors | `ERR_COMP_*` constants (9220..9229), `comp_error_name`, `comp_error_known` |
| steps | `comp_step_count/name/class/gate/find`, `STEP_COMPUTE`, `STEP_ASYNC` |
| vir | `vir_group_count/name`, `vir_op_group`, `vir_file_kind` |
| driver | `CompOpts`, `comp_mode_find`, `comp_emit_name/find`, `comp_mode_runs`, `comp_opts_init`, `comp_parse_args` |
| stubs | `comp_run_step`, `comp_compile`, `comp_verify_vir`, `comp_link`, `comp_cache_write` |

| Final spelling | Spelling here | Removal condition |
| :-- | :-- | :-- |
| `$enum CompileError` | `$const` per code, name by `$switch` | enums in this level |
| `Result[T, CompileError]` | `int64` status | payload enums |

`typed` (level 8): `Option`, `Result`, `CompBackend`, `NoBackend`, `comp_parse_result`, `comp_run_pipeline`, `comp_mode_step_count`, `comp_opt_ratio`. Facade and users compile at level 8.
