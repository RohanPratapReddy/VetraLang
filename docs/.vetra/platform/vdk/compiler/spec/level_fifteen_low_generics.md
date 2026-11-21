# Language level 15: generics at the lowest levels (feature `F15.01` genericlow)

Source: `docs/std/language-feature-requests.md` (step 4, generics at low levels), `level_seven_generics.md` (the implementation this level reuses: extended, not forked). This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and feature: `--lang 15` or `$lang: 15;`; `--feat F15.01` (name `genericlow`, bit 63). The feature acts through the std profile (`--profile std`, `level_thirteen_float_constants.md`).

## 1. F15.01 genericlow: the level 7 generics from level 1

| Rule | Statement |
| :--- | :--- |
| `glow.floor` | The generics pass (`gx_run`, parts `generic_table` and `generic_expander`, driver hook `lv_on_seven(FT_GENERICS)`) is a token pass that cuts templates out of the stream, names the instances and appends them as ordinary declarations; it needs nothing of levels 2 to 6 (an instance is the program a person would have written by hand). The guard `lv_on_seven(id)` therefore has its level floor lowered from 7 to 1 when the std profile and the feature `genericlow` are on. Every rule of `level_seven_generics.md` holds unchanged: `gen.template`, `gen.use`, `gen.infer`, `gen.mangle`, `gen.dedup`, `gen.order`, `gen.self`, `gen.limit`, `gen.method`, `gen.where`; the three features `generics`, `genericinfer` and `constgenerics` of level 7 are selected as before. |
| `glow.integers` | At level 1 the type arguments are the types of level 1: `int8` .. `int64`, `uint8` .. `uint64`, `usize`, `isize`, `bool`, `ptr`, `&T`, `&[T]`, `Arr[T:N]`, structs; floats with the profile (`level_thirteen_float_constants.md`). `$sizeof(T)` and `$alignof(T)` over a type parameter, narrow element types of buffers and slices, `&T` parameters, `Span[T]`-like record templates and calls of one template from another all work, because the instance is the text with `T` replaced. Narrow locals cannot be addressed at level 1 (`address.narrow`), so slot arguments (`&T`) point into buffers there. |
| `glow.names` | Deterministic instance names are those of `gen.mangle`: `isort[uint8]` is `isort__uint8`, `Span[int32]` is `Span__int32`, `c_qsort[&[uint8]]` is `c_qsort__ref_of_uint8_end`; a name over 44 bytes is cut and gets a hash suffix. The name is a plain identifier of the program, so a program may declare the same spelling itself (a duplicate is the usual diagnostic) and a hand written function with the mangled name is byte for byte the instance (the layer proves it with a twin program). |
| `glow.explicit` | Explicit instantiation at a call site is `name[args](...)` (level 7, `gen.use`); inference (`gen.infer`) stays available. Both requests of one instance give one instance (`gen.dedup`). A template that is never requested is never checked. |
| `glow.error` | An error inside an instance names the line of the template (`gen.where`). A template whose closing brace is missing swallows the declarations after it and the program then reports `function main is not defined` at the end of the file (an inherited behavior of the token pass, listed in the follow-up). |
| `glow.noop` | A program without a template is not touched, with or without the profile (`unchanged_profile.sh`). |

## 2. Demonstration (std, not changed)

`tests/platform/vdk/compiler/ladder_generics_low/cases/demonstration_sort_families_as_one_template.vtra` is the `c_qsort`, `c_bsearch` and `c_is_sorted` family of `std/core/clib/sort_typed.vtra` for `int8` written once as templates (`isort`, `sift`, `heap`, `part`, `intro`, `c_qsort`, `c_bsearch`, `c_is_sorted`, `less` over `[T]`), transformed mechanically from the generated text (`_i8` suffixes become `[T]`, `int8` becomes `T`), instantiated for all eight integer widths at level 1 and run on 64 pseudo random elements per width (sorted check and binary search of every key). `demonstration_checked_arithmetic_as_one_template.vtra` does the same for the checked add and subtract of `std/core/clib/checked.vtra` (one overflow rule that serves signed and unsigned, widths from `$sizeof(T)`). The stamped families of std stay as they are in this change.

## 3. Diagnostics

No new rows: the level 7 rows `generic.parameters`, `generic.constraint`, `generic.default`, `generic.const_off`, `generic.duplicate`, `generic.arity`, `generic.infer`, `generic.conflict`, `generic.recursion` (`ladder_messages_i.table`). A feature that is off leaves the declaration unparsed (`expected '('`, the level 0 message).

## 4. Code

No byte template (an instance is compiled like the hand written function). Byte identity of the earlier levels: a program without a template compiles to the same bytes at `--lang 15` as at its own level (`unchanged_fifteen.sh` and the fixed point of `build_chain.sh`).

## 5. Not built (follow-up)

Aliases that keep the old suffixed names (`c_qsort_u8`) next to the instances (a std migration needs either the aliases or call sites that write `c_qsort[uint8]`); a declaration that instantiates without a call (`$inst`), so that a library can export its instances by name; bounds and `$where` (level 8 traits rung); generic `$type` aliases; defaults and partial arguments; a better diagnostic for a template without its closing brace; instance limits per template; a generic `$const` of type `T`.
