# syntax/statements

Statement parsing and the extension hooks of the language levels.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `statement_extensions` | `xs_*` | L0 |
| `statement_parser` | `pt_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
