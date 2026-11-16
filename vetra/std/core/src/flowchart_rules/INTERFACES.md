# flowchart_rules: interfaces and conventions

Facade `../flowchart_rules.vtra`, part `table.vtra`. Level `$lang: 1;`. Import `$import: $sc::flowchart_rules;`. Generated from `docs/others/flowchart-rules.md` (one row per FLW rule bullet).

* `flowchart_rules_count() -> uint64`, `flowchart_rules_text(i) -> str` (row `<id> <tag> [diagnostic]`), `flowchart_rules_field(row, n) -> str`, `flowchart_rules_find(id) -> int64` (-1 when unknown).
* Tag: modal word of the rule (regex) or severity (flowchart: error, warn, info, norm) with the first registry variant named by the rule.
* Statements stay in the document; engine `docs/engines/flowchart-parser-engine.md` and the committed libraries consume ids, not text.
