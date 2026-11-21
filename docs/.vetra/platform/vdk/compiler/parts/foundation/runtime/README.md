# foundation/runtime

State block, string and byte routines, syscall wrappers, hashing and region allocation: the core library every other part uses.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `hashing` | `hs_*` | L0 |
| `regions` | `ar_*` | L0 |
| `state` | `st_*` | L0 |
| `strings` | `sr_*` | L0 |
| `syscalls` | `sy_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
