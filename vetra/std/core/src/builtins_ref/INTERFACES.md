# builtins_ref: interfaces and conventions

Facade `../builtins_ref.vtra`; import `$import: $sc::builtins_ref;` (`--root sc=<vetra>/std/core/src`). Parts: `format`, `numeric`, `hierarchy`, `status`.

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, BuiltinsRefError]` | `int64` status (0 ok) plus out parameter; `ERR_BUILTIN_*` are the positive values 1 to 7 (band numbers pending); chr returns the negated status | payload enums, generics |
| `str` results | caller `&[uint8]` buffer, result is the length or -1 when too small | owned strings |
| iterables | `&[int64]` / `&[uint8]` slices | generics, iterator traits |
| `Option[T]` | `bool` found plus out parameter | payload enums |

Functions: `builtins_bin oct hex chr ord abs divmod pow mul_ok sum min max all any sorted reversed zip_strict_check round_even exc_table exc_count exc_parent is_subclass info_text dynamic_code unsupported checklist_count debug`.
`generic` (level 8): see GAPS.md; structs `BiPair[A, B]`, `BiIndexed[T]`, `BiIter[T]`.
