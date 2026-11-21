# lexing

Token kinds, the lexer with its level extensions, the `$import` loader, the token dump and the parser's token cursor.

| Part | Prefix | Level |
| :--- | :--- | :--- |
| `lexer` | `lx_*` | L0 |
| `lexer_extensions` | `xl_*` | L0 |
| `token_cursor` | `tc_*` | L0 |
| `token_dump` | `td_*` | L0 |
| `token_extensions` | `xk_*` | L0 |
| `suffix_families` | `xk_*` | L0 |
| `tokens` | `tk_*` | L0 |
| `units_loader` | `un_*` | L0 |

Modules and surface: `vpi.vtra` (`$module:` lists the parts and sub-modules; checked by `tools/check_parts_layout.sh`). Dependency order of the whole tree: the root `order.txt` of the part tree.
- suffix_families (generated, 2026-11-21): xk_family over the closed suffix table of the front end (platform/vdk/tools/gen_suffix_families.sh); lexer_extensions refuses a family spelling with MSG_SUFFIX_FAMILY_UNSUPPORTED.
