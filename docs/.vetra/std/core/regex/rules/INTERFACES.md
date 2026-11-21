# regex_rules: interfaces and conventions

Facade `../regex/rules.vtra`, part `table.vtra`. Level `$lang: 1;`. Import `$import: $sc::regex::rules;`. Generated from `docs/others/regex-rules.md` (one row per RGX rule bullet).

* `regex_rules_count() -> uint64`, `regex_rules_text(i) -> str` (row `<id> <tag> [diagnostic]`), `regex_rules_field(row, n) -> str`, `regex_rules_find(id) -> int64` (-1 when unknown).
* Tag: modal word of the rule (regex) or severity (flowchart: error, warn, info, norm) with the first registry variant named by the rule.
* Statements stay in the document; engine `docs/engines/regex-parser-engine.md` and the committed libraries consume ids, not text.
