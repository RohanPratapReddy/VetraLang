# regex_rules: gaps

| Item | State |
| :--- | :--- |
| rule id and modal index (729 rows) | done |
| coverage check of rules against `regex/` (Pike VM subset, no lazy DFA, one-pass, recurrent-memory matcher, prefilters, streams, sets) | subset: the library covers parse, Thompson NFA, Pike VM, flags, replace; the rest is engine work in `engines/regex_parser` (config, dfa, stages, stubs) |
| rule statements and per-rule test vectors | not built |

Rigorous tests still to write: one case per rule id that the library implements, id uniqueness, row count against the document.
