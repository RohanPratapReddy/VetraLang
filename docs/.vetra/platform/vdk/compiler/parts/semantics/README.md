# semantics

Symbols, types and their sized integers, the attribution rules, constant evaluation, overload sets and the memory intrinsics.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `attribution` | `at_*` | L0 |
| `constants_evaluator` | `ce_*` | L0 |
| `intrinsics` | `in_*` | L0 |
| `overload_sets` | `ov_*` | L0 |
| `sized_integers` | `sz_*` | L0 |
| `symbols` | `sm_*` | L0 |
| `types` | `ty_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
