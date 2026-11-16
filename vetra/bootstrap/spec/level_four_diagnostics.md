# Language level 4: diagnostics

The messages that exist only at language level 4 (constant time and secrets). Text, tag and key are the rows of `ladder_messages_f.table` (the machine-readable copy; the generator turns a table key `diag_x` into the constant `MSG_X`; ids 227 to 235 after the rows of level 3). All have tag `ERR_BOOT_001` and exit status 1.

## 1. Catalogue

| Key | Table key | Message | Line |
| :--- | :--- | :--- | :--- |
| `ct.branch` | `diag_ct_branch` | a branch condition depends on a secret value | the condition expression of an `$if`, `$while`, `$switch`, `$assert` or `$match`, or the left operand of `&&` and `\|\|` |
| `ct.loop_bound` | `diag_ct_loop_bound` | a loop bound depends on a secret value | the `$for` statement (start or end), the `secure_zero` call (length) |
| `ct.index` | `diag_ct_index` | an array index or slice bound depends on a secret value | the indexing or slicing expression, the `$slice(p, n)` form (count) |
| `ct.address` | `diag_ct_address` | a memory address depends on a secret value | the dereference, the memory intrinsic (`load_*`, `store_*`, `atomic_*`, `secure_zero`) or the `$slice` pointer |
| `ct.division` | `diag_ct_division` | division and remainder are variable time and cannot take a secret operand | the operator expression |
| `ct.shift` | `diag_ct_shift` | a shift by a secret amount is variable time | the operator expression |
| `ct.call` | `diag_ct_call` | a secret value cannot be passed to a function that is not const_time | the call (also an indirect call, a `$sys_*` form and `$sys_call`) |
| `ct.operand` | `diag_ct_operand` | a constant time operation takes 64 bit integer or pointer operands | the operand (`int64`, `uint64`, an integer literal or a pointer; narrower integers need `as uint64`) |
| `ct.attribute` | `diag_ct_attribute` | const_time must be followed by a function declaration | the token after `$const_time` |

The checks run after the function was parsed and before it is emitted, so a program with a syntax error reports the syntax error first; within one function the first violation in tree order is reported (the loop of the check repeats until the secret marks are stable, then reports once, so a violation that depends on a mark made later in a loop is still found). A source line of a violation is the line of the node named in the table.

## 2. Messages of earlier levels that level 4 raises

| Situation | Message |
| :--- | :--- |
| `$declassify` with a non scalar operand | `an intrinsic operand must be an integer or a pointer` |
| an intrinsic with the wrong number of operands | `wrong number of arguments for an intrinsic` |
| a function named like an intrinsic of a feature that is on | `function name is reserved for an intrinsic` |
| `$secret`, `$const_time`, `$declassify` with `secrets` off or below level 4 | `unknown $-keyword` |
| `$lang: 5;`, `--lang 5` | `language level is not available in this compiler` / the usage error |

## 3. Notes

No run time diagnostic exists at this level.
