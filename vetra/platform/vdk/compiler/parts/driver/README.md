# driver

The entry function of the bootstrap compiler (driver) and the check-only front-end driver (driver_check, not in the unit).

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `driver` | `dr_*` | L0 |
| `driver_check` | `dc_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
