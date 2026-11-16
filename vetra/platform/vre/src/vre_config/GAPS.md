# vre_config: open points against docs/platform/vre/5 and 2 section 6

| Doc | State |
| :--- | :--- |
| 5 section 3 (merge semantics) | subset: scalars replace, lists append with `+key`; map merge key-wise is implicit in the flat dotted keys; `loading.force` map not special cased |
| 5 sections 4 to 7 (key catalogs) | subset: 76 keys; not in the catalog: `modules.package_root`, `modules.lockfile`, `modules.std_dir`, `loading.*`, `registries.*`, `diag.metrics_path`, `ckpt` zone keys beyond quota, `state.*` path rules |
| 5 section 8 (inherited CLI keys) | blocked: the CLI key set is owned by the CLI documents |
| 5 section 9 (validation, unknown keys) | done for type and the listed bounds; the `W_CLI_UNKNOWN_CONFIG` text is the unknown count |
| 5 section 10 (flag, variable, key equivalence) | partial: flags and variables are in `vre_launcher`; the layer 5 and 6 text builders from parsed arguments are not written |
| 5 section 11 (reload semantics), 12 (typed access from programs) | blocked: need a running runtime |
| 2 section 6.2 (layers) | done for the seven layers over given texts; reading files from disk is the caller's part |
| YAML syntax of the files | blocked: no YAML reader in the tree for this use; the flat subset stands in |

Rigorous tests needed later: every catalog row with a valid and an invalid value, every ceiling key in both directions, enum order for `en` keys, list replace after append, size and duration edge values.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
