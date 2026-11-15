# Utilities module: interfaces and conventions

Facade `../utilities.vtra`, parts in this folder. Import `$import: $sc::utilities;` (compile with `--root sc=<vetra>/std/core/src`).

* Generic value types (`Pair`, `Optional`, `Expected`, `Either`, `ControlFlow`, min, max, clamp, swap, exchange, replace, take) are concrete instances for `int64 int32 uint64 uint32 uint8` generated from `generic_values.stamp` with `tests/tools/stamp.awk` (list: `stamp.list`); the generated `generic_values.vtra` is committed and `tests/tools/stamp_check.sh` fails on drift. Names: `<operation>_<suffix>` with the suffixes `i64 i32 u64 u32 u8`, records `Pair_i64`, `Opt_i64`, `Exp_i64`, `Either_i64`, `Flow_i64`. Removal condition: generics (rung 3a); the instance names then stay as `$alias` lines.
* `Result`-style access returns the negated registry code: `0 - 14100` ERR_UTIL_BAD_OPTIONAL_ACCESS, `0 - 14103` ERR_UTIL_BAD_EXPECTED_ACCESS, `0 - 14104` ERR_UTIL_BAD_FUNCTION_CALL, `0 - 14107` ERR_UTIL_EITHER_SIDE, `0 - 14109` ERR_UTIL_CLAMP_BOUNDS. `Expected.error` carries a numeric code.
* `Ordering` and relatives are real enums; comparison helpers return `int64` (-1, 0, 1) or the enum.
* `Function` and `Binary` hold function pointer values for the integer signatures; the operator functors are plain functions on `int64` (bitwise ones on `uint64`).
* Time: `Duration { count, num, den }` is the span `count * num / den` seconds; native `$std::time` types are not imported (the `time` module is another owner).
Dependency: `hash/simple` (type info ids). The import root name `std` is rejected by the bootstrap compiler, the root is called `sc`.
