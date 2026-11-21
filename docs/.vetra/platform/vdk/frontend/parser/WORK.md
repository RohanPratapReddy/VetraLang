# parser: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Replace balanced token groups for types, patterns and headers by typed productions (reuse types/typeparse kinds); grammar.table rows with ident spellings: 218.
- Statement forms in docs blocks: `$env:`, `at` directives, `@name:` chains, `$lambda`, tuple destructuring, `if` value blocks (596 rejected doc blocks).
- Operand shapes of the 475 construct words (dollar_word row).
- Node stream growth: FP_MAX_NODE constant to arena chunks.
- Directive attributes and macro bodies.

Owner item 11 (2026-11-21, closed grammar): `true` and `false` are refused as declared names (`$var`/`$let` headers, parameters, typed declarations); postfix `++`/`--` is a statement only (prefix and value forms are errors; `+++` and `---` are the prefix scan tokens); the 20 compound assignment operators are assignment operators (`fp_isassign`); aggregate members need `;` or `,` (`fp_field_item`); the closed list form `fp_kvlist` is used by `$stmac`, `$pl`, `$ppl`, `$par_for` and `$tc` headers; `$lang_block` and `$asm` take an opaque body (`fp_foreign_body`); `a[]` and a top level plain name followed by an operator are errors; a word alias such as `buf` is not a `$` word when an operator follows. Messages: `unknown numeric suffix`, `expected ; or , between fields`, `expected ; or , or ) in the list`, `a foreign body is one opaque block`, `an index or slice group is not empty`.
