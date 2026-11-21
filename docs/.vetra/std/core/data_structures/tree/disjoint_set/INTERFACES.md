# tree/disjoint_set (doc section 39: DisjointSetForest, RollbackDisjointSet)
Out of range elements answer ERR_TREE_INDEX_OUT_OF_RANGE (the doc's DisjointSetOutOfBounds); results come back through a one entry slice.
## forest
dsf_with_size, dsf_find, dsf_union_sets (merged[0]), dsf_same_set, dsf_component_size, dsf_num_components. Union by size, full path compression.
## rollback
Extends dsu_make / dsu_root / dsu_union / dsu_rollback of tree/range: rbd_with_size, rbd_snapshot (merge count), rbd_union_sets, rbd_rollback_to (INVALID_PARAM beyond the history), rbd_same_set, rbd_component_size, rbd_num_components.
- doc -> real: with_size = dsf_with_size / rbd_with_size; find = dsf_find; union_sets = dsf_union_sets / rbd_union_sets; same_set = dsf_same_set; component_size = dsf_component_size; num_components = dsf_num_components; snapshot = rbd_snapshot; rollback_to = rbd_rollback_to.
