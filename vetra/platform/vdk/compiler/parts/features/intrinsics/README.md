# features/intrinsics

Intrinsic expressions (system call forms, atomics, cpu operations): parsing, templates, code generation, walker.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `intrinsic_codegen` | `xf_*` | L3 |
| `intrinsic_expressions` | `xi_*` | L3 |
| `intrinsic_templates` | `xn_*` | L0 |
| `intrinsic_walker` | `xh_*` | L3 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
