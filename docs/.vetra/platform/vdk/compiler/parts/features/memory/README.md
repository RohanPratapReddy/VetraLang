# features/memory

Typed memory (language level 1b): references, slices, arrays, strings, buffers.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `memory_codegen` | `xm_*` | L0 |
| `memory_conversions` | `mv_*` | L0 |
| `memory_declarations` | `xb_*` | L0 |
| `memory_expressions` | `xr_*` | L0 |
| `memory_statements` | `xq_*` | L0 |
| `memory_templates` | `xv_*` | L0 |
| `memory_types` | `mt_*` | L0 |
| `memory_walker` | `xy_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.

Added 2026-11-21: `xq_buf_receiver` and `xq_buf_move` (statements `buf OP= n;` and `buf <- buf OP n;`), `xy_buf_move` (node `ND_BUF_MOVE`, rows `xv_buffer_*`); see `spec/level_one_b_semantics.md` section 17.
