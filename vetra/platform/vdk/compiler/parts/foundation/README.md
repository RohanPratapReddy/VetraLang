# foundation

Base library of the bootstrap compiler: the shared state, strings, system calls, hashing and regions (runtime), the message table and fatal diagnostics (reporting), and the language level switches (levels). Contract: INTERFACES.md.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `levels` | `lv_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
