# vre_layout: open points against docs/platform/vre/1, 4

| Doc | State |
| :--- | :--- |
| 1 section 3 to 4 (reference layout, directories) | subset: directory table, path classes, required files; per directory content rules (symlinks, native triples) not modelled |
| 1 section 5 (per platform layouts) | blocked: only the Unix reference layout is modelled; Windows, macOS, BSD mappings missing |
| 1 section 6 (home discovery) | done as rank logic over validity bits; reading the executable location, symlink resolution and the system paths are OS parts (blocked) |
| 1 section 7 (`release`, `runtime.yml`) | `release` done; `runtime.yml` as flat dotted keys only (no YAML reader); `BUILD_ID` hash and `release.sums` not computed here |
| 1 section 9 (integrity) | blocked: `release.sums` verification needs hashing of a tree; native signatures need keys |
| 4 (table of shipped modules) | done as generated data: 135 rows; 129 listed in the profile matrix, six not listed (`debug`, `lint-and-analysis`, `profiling-and-inspection`, `syntax-highlighting`, `testing`, `ring0-synchronizers`) |

Document inconsistencies found: the table of 4 says 135 modules and `core` 38, the layout of 1 says `core` 33 and 129, the matrix of 8 has 129 rows. Eight dependency edges of the table go from a lower layer to a higher one (`vre_mod_layer_violations`), against the layer rule of 4 section 8.1.

Rigorous tests needed later: round trip of `release` with every key malformed, a full tree listing against `vre_layout_missing`, regeneration check of `shipped` in the tools suite, per platform layout equivalence table.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
