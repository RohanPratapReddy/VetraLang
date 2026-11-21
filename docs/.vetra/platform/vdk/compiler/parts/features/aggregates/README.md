# features/aggregates

Aggregate types (language level 1c): types, conversions, expressions, statements, declarations, templates, code generation, walker.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `aggregate_codegen` | `xc_*` | L0 |
| `aggregate_conversions` | `ac_*` | L0 |
| `aggregate_declarations` | `ad_*` | L0 |
| `aggregate_expressions` | `ae_*` | L0 |
| `aggregate_statements` | `aq_*` | L0 |
| `aggregate_templates` | `xa_*` | L0 |
| `aggregate_types` | `ag_*` | L0 |
| `aggregate_walker` | `xz_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
