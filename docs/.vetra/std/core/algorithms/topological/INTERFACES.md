# algorithms_topological: interfaces

Facade `vpi.vtra`; import `$import: $sc::algorithms::topological;`. Level 1, no allocation. Subset: `int64` nodes, caller buffers (nodes, indeg, state, ready, cycle: cap entries, cycle cap + 1, work 4 * cap, edge arrays one entry per edge).

* Statuses: 0 ok, 1 `ERR_TOPOLOGICAL_FULL`, 2 `_PREPARED`, 3 `_NOT_PREPARED`, 4 `_CYCLE`, 5 `_NOT_READY`, 6 `_UNKNOWN_NODE`.
* `sorter`: `topo_init`, `topo_add_node`, `topo_add_edge` (one per predecessor), `topo_prepare`, `topo_get_ready`, `topo_done`, `topo_is_active`, `topo_static_order`, `topo_cycle_len`, `topo_cycle_at`, `topo_node_count`.
