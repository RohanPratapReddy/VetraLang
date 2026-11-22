# features/floats

Floating-point types, templates and walker.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `float_templates` | `fe_*` | L0 |
| `float_types` | `fl_*` | L0 |
| `float_walker` | `fw_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.

Added 2026-11-21: `fl_power` (typing of a float `**`), `fw_power` and `fw_finish` (the rows `fe_power_*`; `fw_finish` is shared by the binary node and by the compound store of a float element, `xy_mem_store_op`); see `spec/level_six_floats.md` section 7.
