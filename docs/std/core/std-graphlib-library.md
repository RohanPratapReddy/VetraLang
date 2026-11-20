# GRAPHLIB LIBRARY ($std::graphlib)

- **NOTE**: Covers Python `graphlib` (public constants, functions, classes only): `TopologicalSorter` and `CycleError`. Pure `COMPUTE`: no blocking, no allocation beyond the caller's buffers.
- **NOTE**: Snake_case, no dunder names. The reference is CPython `Lib/graphlib.py` (Kahn's algorithm with a per-node predecessor counter, a `_ready_nodes` list in insertion order, and a depth-first `_find_cycle`).

## 1. Purpose, layering, internals

Topological ordering of a dependency graph with an incremental protocol (`prepare`, `get_ready`, `done`) so that independent nodes can be processed in parallel. Depends only on `std-collections-library.md` slices. How the reference works: `add(node, *preds)` registers `node` first and then each predecessor in order (this fixes the node order), stores `npredecessors` on the node and appends `node` to each predecessor's successor list; `prepare` runs `_find_cycle` and fills the ready list with every node whose counter is zero in node order; `get_ready` returns and clears the ready list and counts the nodes as passed out; `done` marks a passed-out node finished and decrements its successors, appending those that reach zero to the ready list in successor order. `static_order` repeats `get_ready` and `done` until inactive.

## 2. Python-to-Vetra mapping

### 2.1 Variables and constants
Python `graphlib` has no public variables. Vetra status constants: `GRAPHLIB_OK` (0), `GRAPHLIB_ERR_FULL`, `GRAPHLIB_ERR_PREPARED`, `GRAPHLIB_ERR_NOT_PREPARED`, `GRAPHLIB_ERR_CYCLE`, `GRAPHLIB_ERR_NOT_READY`, `GRAPHLIB_ERR_UNKNOWN_NODE` (section 3).

### 2.2 Class TopologicalSorter

| Python | Vetra (built, level one, `int64` node values) | Notes |
| :--- | :--- | :--- |
| `TopologicalSorter(graph=None)` | `topo_init(&TopoSorter, nodes, edge_node, edge_pred, indeg, state, ready, work, cycle) -> int64` | caller buffers replace the dicts; `graph` is loaded by `topo_add_edge` calls |
| `add(node, *predecessors)` | `topo_add_node(&s, node)` and one `topo_add_edge(&s, node, pred)` per predecessor, in order | `ERR_GRAPHLIB_PREPARED` after `prepare` (Python `ValueError`); duplicate edges count twice as in Python |
| `prepare()` | `topo_prepare(&s) -> int64` | `ERR_GRAPHLIB_CYCLE` (Python `CycleError`); `ERR_GRAPHLIB_PREPARED` on a second call |
| `is_active()`, `__bool__` | `topo_is_active(&s, &bool out) -> int64` | `ERR_GRAPHLIB_NOT_PREPARED` before `prepare` |
| `done(*nodes)` | `topo_done(&s, node) -> int64`, call per node | `ERR_GRAPHLIB_NOT_READY` (not passed out or done twice), `ERR_GRAPHLIB_UNKNOWN_NODE` |
| `get_ready()` | `topo_get_ready(&s, out, &count) -> int64` | copies and clears the ready list; `ERR_GRAPHLIB_FULL` when `out` is short |
| `static_order()` | `topo_static_order(&s, out, &count) -> int64` | eager, writes the whole order instead of a generator; same order as the reference |
| node of any hashable type | `int64` | arbitrary keys need hashing and generics: stub, see GAPS.md |
| `__class_getitem__`, `_NodeInfo`, `_ready_nodes`, `_find_cycle` and other underscore names | internal; `_find_cycle` is built as `topo_find_cycle` (not exported), the report is `topo_cycle_len(&s)`, `topo_cycle_at(&s, i)` | |
| (extra) `len(node2info)` | `topo_node_count(&s)` | |

### 2.3 Exception CycleError

`CycleError(ValueError)`: `args[1]` is the list of nodes of one cycle with the first node repeated at the end. Vetra: status `ERR_GRAPHLIB_CYCLE` and the list through `topo_cycle_len` / `topo_cycle_at` (`[1,3,2,1]` for `add(1,2) add(2,3) add(3,1)`, `[1,1]` for a self loop, both as in CPython).

## 3. Error band

Band `GraphlibError`, numbers assigned by the registry tool. `ERR_GRAPHLIB_FULL` 1 (a caller buffer is too small), `_PREPARED` 2, `_NOT_PREPARED` 3, `_CYCLE` 4, `_NOT_READY` 5, `_UNKNOWN_NODE` 6.

## 4. Reverse engineered design in Vetra code format

```vetra
$class: "TopologicalSorter"[N: Hash + Eq] {
    $fn:"new"(Option[&Map[N, $list[N]]] graph) -> TopologicalSorter[N];
    $method: "add"(N node, slice[N] predecessors) -> Result[void, GraphlibError];
    $method: "prepare"() -> Result[void, GraphlibError];          # CycleError carries $list[N]
    $method: "is_active"() -> Result[bool, GraphlibError];
    $method: "done"(slice[N] nodes) -> Result[void, GraphlibError];
    $method: "get_ready"() -> Result[$list[N], GraphlibError];
    $method: "static_order"() -> Result[$list[N], GraphlibError];
}
```
The built subset is the `int64` instance with explicit buffers (one node lookup is a linear scan: node counts are small in dependency use; a hashed variant needs the generics rung).

## 5. Edge cases, platform and security notes

- Duplicate `add` of the same edge raises the predecessor counter twice and the successor list gets two entries: the node still becomes ready once.
- A self loop is a cycle. `done` of a node twice is an error, not a no-op.
- Buffers are bounded by the caller: no unbounded allocation from untrusted graphs. Cycle search is iterative (explicit stack), so deep chains cannot overflow the call stack.
- No platform dependence.

## 6. Test plan

Known answers from CPython (`tests/stdlib/misc_modules/graphlib_basic`): static order `[1,5,2,3,4,6]`, cycle lists, self loop, not-prepared, not-ready, unknown node, add after prepare. Rigorous pass later: random DAG against a reference order, 1000 node chain, buffer-full paths, duplicate edges.
