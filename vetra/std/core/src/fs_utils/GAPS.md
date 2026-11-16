# fs_utils: gaps

| Item | Status |
| :--- | :--- |
| stat constants, predicates, filemode | done |
| filecmp pure logic (ignores, membership, shallow decision, memo) | done |
| filecmp cmp/cmpfiles/dircmp over real files, report text | blocked: file access and `$list`/`$map` |
| fileinput state and counters | subset: no file reads, caller feeds lines; open hooks and inplace need closures and fs |
| linecache splitter and bookkeeping | subset: file loading, lazy loaders stubbed |

Rigorous tests needed later: every constant value, filemode matrix, dircmp report text, fileinput over real files, linecache invalidation.
