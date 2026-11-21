# features/secrets

Constant-time (secret) values: check, templates, walker.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `secret_check` | `sk_*` | L4 |
| `secret_templates` | `cn_*` | L0 |
| `secret_walker` | `cw_*` | L4 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
