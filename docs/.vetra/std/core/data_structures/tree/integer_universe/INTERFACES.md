# tree/integer_universe : van Emde Boas, x-fast and y-fast trees

Code: `vetra/std/core/data_structures/tree/integer_universe/` (`veb.vtra`, `xfast.vtra`, `yfast.vtra`). Doc section: std-data-structures-library 34 (`VanEmdeBoasTree`, `XFastTrie`, `YFastTrie`). Everything works over caller `int64` tables; a missing neighbour or element is `-1` (the doc's `Option[u64]`).

## veb.vtra (recursive van Emde Boas tree, universe `2^bits`, bits 1 .. 24)
Real recursion: node = min, max, summary node, first cluster node, bits, cluster stride; clusters of `2^(bits/2)` entries, lazy min (min is not stored below), O(log log U) per operation, O(U) words.
| function | meaning | doc method |
|---|---|---|
| `veb_words(bits)` | table words needed (0 outside 1 .. 24) | |
| `veb_init(tab, bits)` | build; `ERR_TREE_UNIVERSE_OVERFLOW` for bits 0 or above 24, `ERR_TREE_CAPACITY_EXCEEDED` for a short table | |
| `veb_with_universe(tab, universe)` | universe a power of two 2 .. 2^24; `ERR_TREE_INVALID_PARAM` otherwise, `ERR_TREE_UNIVERSE_OVERFLOW` above 2^24 | `with_universe` |
| `veb_insert(tab, x)` | 0 (also when present); `ERR_TREE_UNIVERSE_OVERFLOW` for x outside the universe | `insert` |
| `veb_delete(tab, x)` | 0, `ERR_TREE_KEY_NOT_FOUND`, `ERR_TREE_UNIVERSE_OVERFLOW` | `delete` |
| `veb_contains(tab, x)`, `veb_successor(tab, x)`, `veb_predecessor(tab, x)` | strict neighbours, -1 when none | `successor`, `predecessor` |
| `veb_min_elem(tab)`, `veb_max_elem(tab)` | -1 when empty | `min_elem`, `max_elem` |

## xfast.vtra (x-fast trie, keys 0 .. 2^w - 1, w 1 .. 62)
Hash chains over (level, prefix) pairs, every node keeps min and max leaf below it, leaves are a doubly linked list; the level search is a binary search over the levels (O(log w) probes). `xfast_init(hd, hh, nd, w)`, `xfast_insert` (0 new, 1 present, `ERR_TREE_UNIVERSE_OVERFLOW`, `ERR_TREE_CAPACITY_EXCEEDED` counted before any change), `xfast_delete`, `xfast_contains`, `xfast_successor`, `xfast_predecessor`, `xfast_min_elem`, `xfast_max_elem`, `xfast_len`. Doc `XFastTrie.new(word_bits)` is `xfast_init`; `insert`, `successor` as named. Keys are non negative `int64` (w up to 62, the doc's default 64 needs unsigned keys: see GAPS).

## yfast.vtra (y-fast trie)
Sorted buckets of at most 2w keys, representatives (bucket minimum) in the x-fast trie whose leaf value is the bucket id; split at 2w + 1, merge or rebalance below w / 2. `yfast_init(hd, hh, nd, bk, w)`, `yfast_insert` (0, 1 present, errors as x-fast, bucket pool counted), `yfast_delete` (bool), `yfast_contains`, `yfast_successor`, `yfast_predecessor`, `yfast_min_elem`, `yfast_max_elem`, `yfast_len`, `yfast_validate` (0 or `ERR_TREE_NOT_SORTED`). The doc's balanced tree bucket is a sorted array here (queries O(log w), updates shift at most 2w words).

Tests: `tests/stdlib/core/data_structures/tree_integer/universe_trees` (bitmap model in awk), `integer_hostile` (hand derived errors and limits).
