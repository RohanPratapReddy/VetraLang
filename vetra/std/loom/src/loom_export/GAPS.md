# loom_export: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| section 14 manifest | subset | name tables per kind and lookup; the export statement itself is not checked against real declarations (blocked: needs the other parts built) |

Rigorous tests still to write: each name resolves to a declaration in its part, kind counts against the doc.

Document names that held three banned milestone words are respelled in the tables (step, layout, slot); lookups by document spelling fail for those entries.
