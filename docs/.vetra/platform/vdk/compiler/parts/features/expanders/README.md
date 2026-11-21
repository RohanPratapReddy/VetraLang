# features/expanders

Lowering expanders: async, callable, closure, machine and pack.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `async_expander` | `ay_*` | L0 |
| `callable_expander` | `cb_*` | L0 |
| `closure_expander` | `cx_*` | L0 |
| `machine_expander` | `qm_*` | L0 |
| `pack_expander` | `pk_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
