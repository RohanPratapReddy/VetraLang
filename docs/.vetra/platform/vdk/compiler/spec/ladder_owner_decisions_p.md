# Language level 14: decisions for the owner

Same policy as `ladder_owner_decisions_o.md`.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| `OP-01` | Owner flag in the string value | none: `str` stays the borrowed 16 byte slice; ownership is the library type `OwnedStr` | a third word (24 bytes) in every string | `level_fourteen_string_values.md` 1 |
| `OP-02` | Which operations are compiler level | literal, length, index, slice, equality (level 1b) and the ordering; everything that allocates or iterates over code points is library | `+` concatenation as an operator | same, `strv.split` |
| `OP-03` | Literal spelling | `s"..."`, a new prefix next to `b"..."` and `c"..."`; the plain literal stays `ptr` | make the plain literal a `str` at level 14 (changes the meaning of existing programs) | `lexer_extensions` `xl_prefixed` |
| `OP-04` | UTF-8 in the literal | checked at compile time; arbitrary bytes use `b"..."` | unchecked | `lexer_extensions` `xl_utf8_ok` |
| `OP-05` | Ordering | unsigned bytewise, prefix first (the code point order for UTF-8), one runtime stub | locale or collation order in the compiler (library) | `string_walker`, `ladder_templates_p.table` |
| `OP-06` | Profile | the same switch as level 13 (`--profile std`) opens strings at every level | a separate option | `levels` |
