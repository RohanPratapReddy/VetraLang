# Lint and analysis module: interfaces and conventions

Facade `../lint_analysis.vtra`, parts in this folder. Import `$import: $sc::lint_analysis;` (compile with `--root sc=<vetra>/std/core/src`). Caller storage only; the lexer is written here from the lexical rules of the language and does not call the bootstrap compiler.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Token`, `TokenKind`, `LexResult` | `LintToken { kind flags start len line aux err }`, constants `LTK_*`, `LTF_*`, `LTE_*`; trivia in the same stream when `trivia` is true | payload enums and lists |
| `RuleMeta`, `Level` | rule index constants `LINT_RULE_*`, functions `lint_rule_id/name/group`, levels `LINT_ALLOW..LINT_FORBID`, `LintConfig { levels }` | traits, registry |
| `Diagnostic` | `LintDiag { rule level start len line col }` | diagnostic model |
| `Result` | status `int64` plus out parameters | generics |

Parts: `lexer` (`lint_lex`, `lint_kw_id`, `lint_line_col`), `names` (`lint_is_snake`, `lint_is_screaming`, `lint_has_acronym_run`, `lint_reserved_form`, `lint_trailing_misuse`), `rules` (`lint_run_naming`, config, levels), `report` (`lint_format_short`, `lint_format_json`, `lint_message`, `lint_count_at_least`). Token numbers in `aux` are the compiler's `TK_*` numbering.
