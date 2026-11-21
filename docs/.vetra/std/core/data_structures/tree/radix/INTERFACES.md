# tree/radix : CompressedRadixTree

Code: `vetra/std/core/data_structures/tree/radix/` (`patricia.vtra`, `art_export.vtra`). Doc section 35 (`CompressedRadixTree[V]`, Patricia trie with compact edge labels). Byte keys, `int64` values, tables `nd` (stride 8), label pool `lb`, header `hd` (8 words). Splitting an edge only moves offsets; children are sorted by their first label byte.
| function | meaning | doc method |
|---|---|---|
| `radix_init(nd, lb, hd)` | empty tree | `new` |
| `radix_insert(nd, lb, hd, key, val, old)` | 0 new, 1 replaced; `ERR_TREE_CAPACITY_EXCEEDED` (two nodes and the unmatched key bytes must be free) | `insert` |
| `radix_get(nd, lb, hd, key, out)` | exact lookup | |
| `radix_longest_prefix_match(nd, lb, hd, key, out)` | the longest stored key that is a prefix of `key`: `out[0]` its length, `out[1]` its value; `ERR_TREE_KEY_NOT_FOUND` when none | `longest_prefix_match` |
| `radix_len`, `radix_node_count` | counters | |
| `radix_to_art_export(nd, lb, hd, rec, cnt)` | preorder export for the DbEngine ART: 8 words per node (ART node kind 4 / 16 / 48 / 256, parent record, partial key byte, prefix offset and length, child count, has value, value), values kept as they are | `to_db_engine_art` |
| `radix_art_kind(children)` | smallest ART node type for a child count | |

The export carries everything an ART builder needs; the engine's adaptive radix tree object is not a language type (GAPS).
Tests: `tree_strings/trie_family` (awk model: key map, longest prefix match, the full ART export derived from the key set: node set = keys, pairwise common prefixes and root), `string_hostile` (the romane / rubicon worked example: 14 nodes, errors).
