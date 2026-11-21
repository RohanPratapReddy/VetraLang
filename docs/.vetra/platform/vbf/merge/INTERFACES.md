# vbf_merge: interfaces and conventions

Facade `../merge/vpi.vtra` (import `$vbf::merge`), parts merge and hooks; level one. Imports stream, debug_sections and inode.

`vbf_merge_append(a, a_core, b, mm, d)` appends the closed stream b to the open stream a with uid, type and inode remapping (mm.uidmap, uid_base, ty_base, ino_base) and resolves imports in both directions through the core hash (op 5). `vbf_merge_streams` is merge(A, B) into a fresh stream. `vbf_link_icf` folds identical chash. Statuses V25.20 body needs rewriting, V25.21 source not closed, V25.22 optional chunk not remappable, V25.23 order lost, V25.30 pass not implemented.
