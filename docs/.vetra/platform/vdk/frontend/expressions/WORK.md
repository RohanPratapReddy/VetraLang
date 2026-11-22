# expressions: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Expression form group: 779 files (casts, member access, index, unary not, logical && and ||, float arithmetic, strings, closures, ranges, tuple, struct literal).
- Constant folding beyond immediates.
- Imported calls with non scalar signatures (after types).
- 'too many arguments': 68 files (variadic or default parameters).
- 'call of an unknown function': 2491 files; the rest after imports are calls to methods, generics, std functions with non-integer signatures: re-measure after types.
- Done: string literals and char literals (literal.vtra), `$sys_*` calls, `$sizeof` and `$alignof`, `E::Member`, pair results of calls, extern signatures with pointers, slices, str and struct pointers. Open: float lowering, struct and array literals, tuples, comparison of str values, value form of `&&` and comparisons.
- Done since: floats (float.vtra: literals, arithmetic, fcmp with brif, casts), array and struct literals as initializers (statements/memory.vtra cv_agg_init), array parameters. Open: payload enums, tuples, labelled break, `$for`, value forms of comparisons, intrinsics registry rows.

- Done: comparison, `&&`, `||`, `!` as values (`cv_apply_cmp`, `cv_sc_value`), payload enum constructors (`payload.vtra`), `sqrt` and `fabs`. Open: atomics (blocked by VBF V9.05), `num_*`, `cpu_*`, tuples.
- Done 2026-11-21: integer power with a run time exponent (math/power.vtra: cv_pow_loop, cv_pow_fold; 15.10.2 and 15.11.1); float power checked end to end (15.11.2).
