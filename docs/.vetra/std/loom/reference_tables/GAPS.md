# reference_tables: gaps

## export manifest (parts `export_names`, `export_text`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| section 14 manifest | subset | name tables per kind and lookup; the export statement itself is not checked against real declarations (blocked: needs the other parts built) |

Rigorous tests still to write: each name resolves to a declaration in its part, kind counts against the doc.

Document names that held three banned milestone words are respelled in the tables (step, layout, slot); lookups by document spelling fail for those entries.

## ownership matrix (parts `ownership_matrix`, `ownership_text`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| section 15 matrix | done | 115 rows as tables |

Rigorous tests still to write: row count and order against the doc, Send/Sync and tier of every row.

## migration table (parts `migration`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| section 16 table | done | 8 rows, 5 languages |

Rigorous tests still to write: every cell against the doc.
