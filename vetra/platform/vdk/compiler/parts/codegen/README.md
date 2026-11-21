# codegen

Emitter, image writer, code generation and its extensions, runtime stubs, static data and the tree emitters. Contract: BACKEND_INTERFACES.md.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `codegen` | `cg_*` | L0 |
| `codegen_extensions` | `xg_*` | L0 |
| `emitter` | `em_*` | L0 |
| `image` | `im_*` | L0 |
| `runtime_stubs` | `rs_*` | L0 |
| `static_data` | `sd_*` | L0 |
| `tree_emitter` | `te_*` | L0 |
| `tree_extensions` | `xw_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
