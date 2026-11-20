# algorithms_topological: status (vars | functions | classes)

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| (no public variables) | vars | out-of-scope | the CPython topological sorter module has none |
| `TopologicalSorter` | class | subset | `int64` nodes, caller buffers; arbitrary hashable nodes need generics (stub: none) |
| `TopologicalSorter.__init__(graph)` | method | built | `topo_init` plus `topo_add_edge` calls |
| `.add` | method | built | `topo_add_node`, `topo_add_edge` |
| `.prepare` | method | built | `topo_prepare` |
| `.is_active`, `__bool__` | method | built | `topo_is_active` |
| `.done` | method | built | `topo_done`, one node per call |
| `.get_ready` | method | built | `topo_get_ready` |
| `.static_order` | method | subset | eager `topo_static_order` (no generator) |
| `CycleError` | class | built | status `ERR_TOPOLOGICAL_CYCLE` and `topo_cycle_at` |
| `__all__`, `GenericAlias` | vars | out-of-scope | interpreter plumbing |

Rigorous tests later: random DAGs, long chains, buffer-full paths.
