# statements: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Statement group: 612 files: $for, $loop with $break/$continue, $switch, $match, $defer, labels, Result flow, assignment forms (48), $buf declarations.
- 'unreachable code after a return' 19, 'break or continue outside a loop' 11.
- Loop nesting limit (8 files), block limit 250 (9 files).
- Done: `$switch` over integer selectors with constant labels (`cv_switch`, equality chain, join block with assigned variables). Block symbol 9 is skipped (its listing byte is a newline). Open: `$match`, labelled break, `$defer`, `$for`.
- Done: conditions with `&&`, `||`, `!` as control flow (cv_cj_run), assignment to `$buf` globals, skipping of dead statements after a terminator, pair `$ret`. Open: labelled break, `$for`, `$defer`, struct literals.

- Done: `$for` over arrays, slices and strings (`cv_forseq`, element copy or `&x` pointer), `$match` over payload enums (`cv_pe_pat`, bindings of scalar fields, selector a name or field chain). Open: nested patterns, labelled break, `$defer`, tuples.
- Done 2026-11-21: in place buffer shift and rotate statements (statements/bufshift.vtra: cv_buf_stmt, cv_bs_run; semantics docs/conventions/constants,notations-and-operators.md 15.10.3 and 15.11.3).
