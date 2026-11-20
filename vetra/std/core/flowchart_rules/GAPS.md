# flowchart_rules: gaps

| Item | State |
| :--- | :--- |
| rule id, severity and diagnostic index (354 rows) | done |
| flowchart parser library in std/core | blocked: no flowchart library exists under std; `docs/engines/flowchart-parser-engine.md` has no built engine; this table is the only built part |
| statements, validation passes, lowering and layout rules | not built |

Rigorous tests still to write: id uniqueness, row count against the document, one case per error rule once a parser exists.
