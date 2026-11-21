# translational engine: interfaces

Import `$import: $vk::translational;` with roots `en` (`platform/vdk/translational`), `bt` (`platform/vdk/lib`), `tk` (test kit) for tests. Status values are `int64`: 0 success, else an error code of the `errors` part.

| Part | Functions and records |
| :-- | :-- |
| errors | `ERR_TRN_*`, `trn_error_name` |
| descriptor | `TrnDesc`, `trn_lang_find/name`, `trn_mode_find`, `trn_desc_init/lang/set/check` |
| cache | `trn_key_start/add/desc`, `trn_cache_dir` |
| pipeline | `trn_row_count/name/async/failure`, `trn_next_row` |
| stubs | `trn_translate`, `trn_discover_toolchain`, `trn_introspect`, `trn_generate`, `trn_bind` |

Enums are `$const` values with a name function; `Result[T, E]` is an `int64` status with out parameters (no payload enums at this language level).

`typed` (level 8): `Option`, `Result`, `Toolchain`, `NoToolchain`, `trn_desc_result`, `trn_run`, `trn_key_hex_sum`, `trn_async_share`.
