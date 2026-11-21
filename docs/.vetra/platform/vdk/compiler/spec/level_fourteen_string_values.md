# Language level 14: string values (feature `F14.01` strvalues)

Source: `docs/std/language-feature-requests.md` (step 3, strings as values), the compiler agent request "strings as values", `level_one_b_semantics.md` section 9 (`str`). This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and feature: `--lang 14` or `$lang: 14;`; `--feat F14.01` (name `strvalues`, bit 62). With the std profile (`--profile std`, `level_thirteen_float_constants.md`) the feature acts at every level from 1: string values at the lowest levels, like floats.

## 1. Layout and ownership (the decision)

| Rule | Statement |
| :--- | :--- |
| `strv.layout` | A string value is the `str` of level 1b, which is the slice `&[uint8]` (the same type word): two slots, pointer at offset 0 and byte count at offset 8 (16 bytes in memory), in `rax:rdx` in an expression and as two argument slots (pointer first) in a call. There is no terminator and the bytes may include NUL. No third word is added: an owner flag in the value would change the size and the calling convention of every slice, `$slice` and `.ptr` and `.len` use. |
| `strv.owner` | A `str` never owns its bytes: it is a borrow, valid while its storage is. Storage is one of: the data pool of the program (the literals below; static, never freed), a `$buf` or `Arr[uint8:N]` of the caller, or a region or arena the caller manages (`$bt::mem`). Ownership is a library type, `OwnedStr { ptr, len, cap, region }`, with an explicit `own`, `borrow` and `release` of the std text module; the compiler knows nothing of it. |
| `strv.utf8` | A `str` is text by convention, bytes by type: the type does not guarantee valid UTF-8 (slicing at a byte offset can cut a code point). The only compiler guarantee is for the literal form `s"..."`, whose bytes are checked at compile time. Validation of a runtime `str` is library level. |
| `strv.split` | Compiler level (this level and level 1b): the literal `s"..."`, `.len`, `.ptr`, indexing (checked), slicing (checked), `$slice(p, n)`, equality `==` and `!=`, the ordering `<` `<=` `>` `>=`, a `str` as a parameter, result, local, field and array element. Library level (std text module, no compiler support needed): concatenation into a caller buffer or a region (`str_concat_into(dst, a, b) -> str`, trap or error on a short buffer), copy, find, split, prefix and suffix tests, conversion from and to numbers, formatting, the UTF-8 helpers (`utf8_valid`, `utf8_len`, `utf8_next`, `utf8_encode`), owned strings. |
| `strv.concat` | There is no `+` on strings. Concatenation always has a destination chosen by the caller (a buffer or a region), so that allocation is visible in the source; the library function copies with the checked slice operations of level 1b and returns the `str` over the destination. |

## 2. F14.01 strvalues

| Rule | Statement |
| :--- | :--- |
| `strv.literal` | `s"..."` (the prefix `s` touching the quote) is a literal of type `str`: pointer to the decoded bytes in the data pool, length known. Escapes are those of a plain string (`\n \t \r \\ \" \0 \xHH` and `\u{...}` at level 1a and above); the bytes must be well formed UTF-8 (shortest forms, no surrogates, at most U+10FFFF): `diag_string_utf8` otherwise (so `s"\xff"` is rejected; a byte string `b"..."` is the form for arbitrary bytes). Unlike the plain literal (type `ptr` until a store site converts it), `s"..."` is a `str` everywhere: `s"abc".len` is 3, `s"abc"[1]` is `'b'`, `s"abc"[0:2]` is a `str`, and it is passed to a `str` parameter with no conversion. |
| `strv.order` | `a < b`, `a <= b`, `a > b`, `a >= b` over two `str` values (or a `str` and a plain literal, which is retyped like in `==`): the lexicographic order of the unsigned bytes; a proper prefix is smaller, the empty string is the smallest. For UTF-8 this is the order of the code points. The result is `bool`. The operands are evaluated left to right, once each. NUL is an ordinary byte (the comparison uses the lengths, not terminators). |
| `strv.order.other` | Ordering of slices with another element type, of a `str` against an integer, and of arrays stays `operand.notscalar` or `compare.slice` as at level 1b; below level 14 without the profile the ordering of two `str` is `operand.notscalar` as before. |
| `strv.code` | The ordering is a call of one runtime stub (`rt_str_cmp`, 64 bytes, placed after the other stubs only when a program uses an ordering, so a program without one has the same bytes as before): the arguments are prepared exactly like the equality stub (`string_compare_args`), the stub returns -1, 0 or 1 in `eax`, and one row per operator (`shr eax, 31`; `cmp eax, 1 ; sete al ; movzx eax, al`; `cmp eax, 1 ; setne al ; movzx eax, al`; `shr eax, 31 ; xor eax, 1`) makes the bool. The rows are in `ladder_templates_p.table` (part `string_templates`, functions `ss_<id>`) and verified against GNU as. |

## 3. Diagnostics

Tag `ERR_BOOT_001`; one new row in `ladder_messages_p.table`: `diag_string_utf8` ("invalid UTF-8 in string value literal"). A feature that is off gives the diagnostic of the level below (`unknown name` for `s"abc"`, the operand message for the ordering).

## 4. Code

See `strv.code`. Byte identity of the earlier levels: a program that uses neither `s"..."` nor an ordering of strings is compiled to the same bytes at `--lang 14` as at its own level (`unchanged_fourteen.sh` and the fixed point of `build_chain.sh`).

## 5. Not built (follow-up)

`+` and `+=` on strings; interpolation and formatting tokens; raw string literals; a string `$switch`; `str` as a `$const` or `$static` initializer beyond the literal; a hash of a string as a language operation; case-insensitive and locale ordering (library); `OwnedStr` and the region-backed concatenation (std text module, see "Needs from std" in `docs/std/language-feature-requests.md`); an owner flag in the value; `char` as a type (a code point is `uint32`); a `$for` over the code points of a `str` (iteration is over bytes at level 1b).
