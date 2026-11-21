# syntax

Syntax tree nodes, the pre-scan, method calls and match patterns; the expression, statement and declaration parsers are the sub-modules. Contract: FRONTEND_INTERFACES.md.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `match_patterns` | `mp_*` | L0 |
| `method_calls` | `mc_*` | L0 |
| `nodes` | `nd_*` | L0 |
| `prescan` | `ps_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
