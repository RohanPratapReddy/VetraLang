# tree/cell_access

Signed index helpers shared by the node-table containers of the heap and range trees.

| Function | Meaning |
| :--- | :--- |
| `cell_get(a, i)` | `a[i]` for an int64 slice and a signed index |
| `cell_set(a, i, v)` | `a[i] <- v` |
| `cell_add(a, i, v)` | `a[i] += v` |
