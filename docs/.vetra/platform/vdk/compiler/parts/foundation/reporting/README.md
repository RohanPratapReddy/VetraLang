# foundation/reporting

The generated message table (messages.vtra from tools/gen_messages.sh, with messages_extra.table) and the fatal diagnostic line.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `diagnostics` | `dg_*` | L0 |
| `messages` | `mg_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
