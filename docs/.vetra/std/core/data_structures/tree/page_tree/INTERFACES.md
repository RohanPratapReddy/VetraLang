# tree/page_tree : BTree, BPlusTree, BStarTree

Code: `vetra/std/core/data_structures/tree/page_tree/` (`btree.vtra`, `paged.vtra`, `family.vtra`). Doc section 34.

## btree.vtra : BTree over the allocator tree `tree/btree_core.vtra` (uint64 keys and values)
`btree_default_degree()` (32), `btree_with_degree(&BTreeCore, &Allocator, t)` (t 2 .. 64 else `ERR_TREE_INVALID_PARAM`), `btree_insert` (`Result[Option[uint64], int64]`: `Ok(Some(old))` replaced, `Ok(None)` new, `Err(code)` allocation failure), `btree_get` (`Option[uint64]`), `btree_delete` (`Option[uint64]`), `btree_len`, `btree_check` (invariants of `bt_validate`). Doc: `with_degree`, `insert`, `get`, `delete`.

## paged.vtra : B+ tree and B* tree over one page table
Pages are rows of the caller `pg` slice (stride `2K + 7`, `K = order - 1`), data only in the leaves, leaves chained left to right; header `hd` (96 words). Policy 0 is the B+ tree (split 1 to 2), policy 1 the B* tree: an overflowing page first shifts keys into a sibling with room (2 to 2), when both siblings are full two pages are split into three (2 to 3), so non-root pages stay about two thirds full (only the root splits 1 to 2). `paged_init(pg, hd, order, policy)` (order 4 .. 255), `paged_insert` (0 new, 1 replaced with the old value in `old[0]`, `ERR_TREE_CAPACITY_EXCEEDED` after counting the pages the split chain needs), `paged_get`, `paged_range_scan(lo, hi inclusive, outk, outv, cnt)` walking the leaf chain (`ERR_TREE_BOUNDS_INVALID` for lo > hi, `ERR_TREE_CAPACITY_EXCEEDED` when the output is full), `paged_len`, `paged_height`, `paged_pages_used`, `paged_leaf_fill`, `paged_page_index`, `paged_validate`.
Deletion is not part of the doc surface for these two trees and is not built.

## family.vtra : doc names
`bplus_with_order` (default order `bplus_default_order()` = 128), `bplus_insert`, `bplus_get`, `bplus_range_scan`, `bplus_page_index`, `bplus_export_keys`, `bplus_validate`, `bstar_new` (default `bstar_default_order()` = 64), `bstar_insert`, `bstar_get`, `bstar_validate`, `bstar_fill`.

## DbEngine bridge (`bridge_db_engine_page_index`)
`bplus_page_index(pg, hd, lo, hi, cnt, ids, leaves)` exports one row per leaf in chain order (first key, last key, entry count, page id; `leaves[0]` rows) and `bplus_export_keys` the sorted entries: the real leaf ranges and sorted keys of the tree. The engine's `SimdBPlusPageIndex` type itself is not a language type (GAPS).

Tests: `tree_integer/page_trees` (sorted map model in awk over 6 tree shapes with validation after every insert, range scans, gets, page index, fill comparison, capacity and argument errors), `tree_integer/btree_options` (4 degrees against an awk map model).
