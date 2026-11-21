# Language level 5: directory packages (features `F5.01` dirpackages and `F5.02` modulesurface)

Source: `docs/conventions/modules-and-package-manager.md` section 10 and `docs/conventions/imports-and-exports.md` (resolution text). This file states only what the bootstrap compiler implements and how the single unit import model (`level_one_a_semantics.md`: textual, once only, post-order; a global name space; `$export` without effect) carries it. Everything else is in the follow-up list at the end.

Level and features: `--lang 5` or `$lang: 5;`; `--feat F5.01,F5.02` (names `dirpackages modulesurface`, bits 42 and 43). Below level 5 and with a feature off the compiler behaves as before: a path is `<path>.vtra`, the four keywords below are unknown `$` lexemes (`lad.f.level` style).

## 1. F5.01 dirpackages: import resolution

| Rule | Statement |
| :--- | :--- |
| `pk.name` | The import name of an import path (`./a/b`, `../b`, `$root::a::b`) selects a file by the candidates `b.vtra`, `b/vpi.vtra`, `b/mod.vtra`, `b/index.vtra`. Exactly one may exist. |
| `pk.ambig` | `b.vtra` and `b/vpi.vtra`, or either beside `b/mod.vtra` or `b/index.vtra`, or `vpi.vtra` beside a legacy spelling: `ERR_PKG_VPI_FACADE_AMBIGUOUS`, at the import statement. |
| `pk.legacy` | Only `b/mod.vtra` (then `b/index.vtra`) exists: it is used and `[WARN_PKG_VPI_LEGACY_FACADE] ... (unit:line)` goes to stderr; compilation continues with exit status 0. |
| `pk.notpkg` | None of the files exists and `b` is a directory: `ERR_PKG_VPI_NOT_A_PACKAGE`; a directory that is not there keeps the host error of a missing file. |
| `pk.dot` | `$import: .;` is the facade of the directory of the importing unit, `$import: ..;` that of its parent directory (same candidates, no file form; no facade: `ERR_PKG_VPI_NOT_A_PACKAGE`). |
| `pk.reserved` | A path whose last part is `pk` is `ERR_PKG_VPI_RESERVED_NAME` (`vpi` is a facade, never a module name). |
| `pk.tail` | A path may end in a symbol tail `::Name` or `::{a, b as c}` after the path proper (also after `$root::dir`). The tail is validated (names, blanks, commas, a closing brace) and checked by `pk.surface`; otherwise it is ignored. |
| `pk.bypass` | For every directory `D` that holds `vpi.vtra` and does not contain the importing unit, the first path part below `D` of the imported file must be the `vpi.vtra` of `D` itself or a child that the facade of `D` declares `$pub $module`; else `ERR_PKG_VPI_BYPASS_FACADE`. The facade of `D` is loaded for the check (and so, through its `$module` lines, its children). Legacy facades do not encapsulate. |

## 2. F5.02 modulesurface: children and the export surface

New keywords (level 5 and the feature on): `$module`, `$pub`, `$reexport`, `$pkg`.

| Rule | Statement |
| :--- | :--- |
| `pk.module` | `$module: x;` and `$pub $module: x;` at the top of a unit declare a child: the file `x.vtra` or the directory package `x/vpi.vtra` in the directory of the unit when the unit is a facade (`vpi.vtra`, `mod.vtra`, `index.vtra`), else in the folder `<unit name>/`. The statements are removed from the token stream like `$import`. `$pub` is accepted only before `$module` (`expected '$module'`). |
| `pk.child` | The same name twice: `ERR_PKG_VPI_MODULE_DUPLICATE` at the second line. The name `pk`: `ERR_PKG_VPI_RESERVED_NAME`. No candidate: `ERR_PKG_VPI_MODULE_MISSING` at the declaration; two candidates: the ambiguity error. All children are resolved before the unit's imports are opened. |
| `pk.header` | `$pkg: name;` is accepted in a unit that is the root or is reached by an import; in a unit loaded as a `$module` child it is `ERR_PKG_VPI_HEADER_MISMATCH` (nested facade; the manifest name is not known to the compiler). |
| `pk.surface` | `$export: { a, b }`, `$reexport: { a, b }` and `$export: $all;` define the surface of a `vpi.vtra` facade (names listed, or everything). An import with a symbol tail of a `vpi.vtra` facade from outside its directory has every named symbol checked: it must be listed, or the facade exports `$all`, or it is a `$pub` child name; else `ERR_MOD_002` at the import. Inside the directory nothing is checked. Without the feature `$export` stays parsed and ignored. |
| `pk.order` | Units are appended post-order as before. A unit with `$module` children is appended after the units it imports and before its children (its declarations come first); the children follow in the order of the `$module` lines, each after the units it imports, so a sibling imported earlier moves up (topological order, line order breaks ties). An import of a child by the declaring unit is the deferred declaration, not a dependency. The root unit stays last (its children precede it). |
| `pk.dotback` | A child may import its declaring facade with `.` (or `..`, `../x`): it is not an import cycle because the facade's declarations precede the child. Two siblings importing each other, or any other loop, is the existing import cycle error. |

## 3. Diagnostics

Tag `ERR_BOOT_001`; the message text starts with the symbolic id of section 10.8 of the conventions (the numeric registry ids are PENDING there): see `ladder_messages_g.table`. Warnings are one line `[WARN_PKG_VPI_LEGACY_FACADE] text (unit:line)` on stderr and do not change the exit status or the output bytes.

## 4. Not built (follow-up)

`WARN_PKG_VPI_ORPHAN_FILE` and `WARN_PKG_VPI_OUTSIDE_SOURCE_ROOT` (need a directory listing and manifest roots), `ERR_PKG_VPI_ROOT_NESTED_MANIFEST` and the `$name` comparison of `ERR_PKG_VPI_HEADER_MISMATCH` (no manifest in the compiler), `ERR_PKG_VPI_INIT_CYCLE` and the `$pkg_init` block (PENDING keyword; needs `$static` initialisers), `$pub(pkg)` and `$pub(super)` item visibility and the `ERR_MOD_501` leak rule (the compiler has one global name space), `ERR_MOD_001` for facade declarations that need a child's items (constants are evaluated lazily, so the order is only observable through the code layout), per-symbol resolution of the `$import: pkg::dir::Item` last segment (a path is always a file or a package), `src/lib.vtra` beside `src/vpi.vtra`, `$lazy` imports, the interface hash and the Merkle tree hash of section 10.7, the VRE run time rules.
