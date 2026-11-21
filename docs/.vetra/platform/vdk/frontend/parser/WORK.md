# parser: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Replace balanced token groups for types, patterns and headers by typed productions (reuse types/typeparse kinds); grammar.table rows with ident spellings: 218.
- Statement forms in docs blocks: `$env:`, `at` directives, `@name:` chains, `$lambda`, tuple destructuring, `if` value blocks (596 rejected doc blocks).
- Operand shapes of the 475 construct words (dollar_word row).
- Node stream growth: FP_MAX_NODE constant to arena chunks.
- Directive attributes and macro bodies.
