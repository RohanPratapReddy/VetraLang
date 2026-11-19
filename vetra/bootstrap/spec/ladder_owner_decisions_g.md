# Language level 5: decisions for the owner

Same policy as `ladder_owner_decisions_f.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OG-01 | Which level number | 5, features `F5.01` .. `F5.02`, bits 42 and 43 (the owner order was the next free number); the placeholder row "5 and above" of `language_ladder.md` for the later compiler rungs becomes "6 and above" | keep 5 for the later rungs and take 6 | `language_ladder.md` 2 |
| OG-02 | Package semantics inside a one-unit-per-file textual model | the facade is appended before its children, the root last; no per-module scopes | a scope per unit (not possible at this rung: one global name space) | `level_five_packages.md` 2 |
| OG-03 | Visibility | only the facade rule (`pk.bypass`) and the export surface check (`pk.surface`); `$pub(pkg)`, `$pub(super)`, item visibility, `ERR_MOD_501` not built | build them with per-unit scopes at the full compiler | `level_five_packages.md` 4 |
| OG-04 | Warnings | one line on stderr, exit status 0, no table row (the message table holds only fatal rows); no `--deny warnings` | a warning facility with `--deny warnings` | `units_loader` `un_warn` |
| OG-05 | The root unit's `$module` children | they precede the root (the root is last by the unit order contract) | root first, children after (breaks the end-of-file token contract) | `units_loader` `un_visit` |
| OG-06 | Legacy facades and encapsulation | `mod.vtra`, `index.vtra` are facades for resolution only; no bypass rule, no surface check | treat them as packages | `level_five_packages.md` 1 |
| OG-07 | Brace symbol tails | allowed after a path at level 5 with `F5.01` (they were an unsupported form); names are checked against a `vpi.vtra` surface, ignored for a plain file | reject the tail for plain files | `un_tail`, `un_surface_all` |
| OG-08 | Pre-existing numeric ids | `ERR_PKG_VPI_*` and `WARN_PKG_VPI_*` have no numbers (PENDING in the conventions); tag `ERR_BOOT_001` + the symbolic name at the start of the text | wait for the registrar | `ladder_messages_g.table` |
