# Language level 3: diagnostics

The messages that exist only at language level 3 (intrinsics). Text, tag and key are the rows of `ladder_messages_e.table` (the machine-readable copy; the generator turns a table key `diag_x` into the constant `MSG_X`; ids 225 and 226 after the rows of level 2).

Gating: a construct whose feature is off raises the message of the level below, never one below that (`level_three_semantics.md`). The level 3 constructs reuse five messages of earlier levels; only two are new.

## 1. Catalogue

| Key | Tag | Table key | Message | Line |
| :--- | :-: | :--- | :--- | :--- |
| `intrinsic.operand` | 1 | `diag_intrinsic_operand` | an intrinsic operand must be an integer or a pointer | the first token of the operand (a struct, array, slice, string, array literal, function pointer, enum or void operand) |
| `rawsys.arity` | 1 | `diag_rawsys_arity` | a raw system call takes a number and at most six arguments | the `$sys_call` token (no operand at all, or more than seven) |

## 2. Messages of earlier levels that level 3 raises

| Situation | Message | Line |
| :--- | :--- | :--- |
| an atomic, narrow memory or processor intrinsic with the wrong number of operands | `wrong number of arguments for an intrinsic` (tag 1) | the token after the closing parenthesis (as `$sys_open`) |
| a function (or buffer) named like an intrinsic of a feature that is on | `function name is reserved for an intrinsic` | the name token of the declaration |
| `&x` of a narrow struct field, or of a narrow local with `narrowaddress` off | `cannot take the address of a variable or field narrower than 64 bits` | the ampersand |
| `$import: $std::name;` without a root named `std` | `unknown import root` | the line of the import |
| `$import: $std::name;` with `stdroot` off, and every `$lib` | `unsupported import form` | the line of the import |
| `$sys_call` with `syscallform` off, or at a level below 3 | `unknown $-keyword` | the `$sys_call` token |
| an array literal for a slice parameter with `arrayarguments` off, or any other mismatch | `type.mismatch` (`E1000 type mismatch`) | the first token of the literal |
| the length or element rules of the converted literal | `literal.array.length`, `literal.repeat.element` and the element conversion messages of level 1c | as at a store site |
| `$lang: 4;`, `--lang 4` | `language level is not available in this compiler` (the pragma) / the usage error (`--lang 4`) | as before (`LV_MAX` is 3) |

## 3. Notes

No run-time diagnostic exists at this level: a system call returns a negative `errno` as a value, an atomic operation on a bad address is a signal of the process (`SIGSEGV`), and no run-time trap message is added.
