# tree/prefix : general PrefixTrie

Code: `vetra/std/core/data_structures/tree/prefix/ptrie.vtra`. Doc section 35 (`PrefixTrie[V]`). Any byte alphabet, `int64` values, caller tables `nd` (node stride 5, children sorted by byte) and `hd`; the a .. z counting trie `tree/trie.vtra` stays the lower case fast path.
| function | meaning | doc method |
|---|---|---|
| `ptrie_init(nd, hd)` | empty trie | `new` |
| `ptrie_insert(nd, hd, key, val, old)` | 0 new, 1 replaced (old in `old[0]`), `ERR_TREE_CAPACITY_EXCEEDED` counted before any change; the empty key is allowed | `insert` |
| `ptrie_get(nd, hd, key, out)` | 0 and `out[0]`, or `ERR_TREE_KEY_NOT_FOUND` | `get` |
| `ptrie_longest_common_prefix(nd, hd, query)` | length of the longest prefix of `query` that prefixes some stored key (`query[0:n]` is the doc's str) | `longest_common_prefix` |
| `ptrie_starts_with_keys(nd, hd, prefix, it, kb, ob, oo, cnt)` | all keys with the prefix in byte order, concatenated into `ob` with offsets `oo` | `starts_with_keys` |
| `ptrie_iter_begin`, `ptrie_iter_next` | stack based iterator over the keys with a prefix (lexicographic, a key before its extensions); status 1 key, 0 done, `ERR_TREE_CAPACITY_EXCEEDED` for a short key or stack buffer | `prefix_iter` |
| `ptrie_from_str(nd, hd, text, sep)` | insert the pieces of `text` between `sep` bytes (value = piece number, empty pieces skipped); piece count or a negative error | `from_str` |
| `ptrie_len(hd)` | key count | |

Tests: `tests/stdlib/core/data_structures/tree_strings/trie_family` (model in awk: keys, sorted prefix queries, prefix lengths), `string_hostile` (capacity, iterator limits, from_str).
