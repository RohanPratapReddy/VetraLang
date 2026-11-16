# vre_profiles: open points against docs/platform/vre/8

| Doc | State |
| :--- | :--- |
| 8 sections 1 to 3 (profiles, matrix) | done: counts 129, 113, 110, 38, 18 reproduced, closure rule holds, matrix equality for all five columns |
| 8 section 1.2 (add-on sets) | not built (named closures over the table could be added the same way) |
| 8 section 2 (subset mechanics, data files, aliases) | subset: member sets, manifest check, boot set; data files, alias table, directory removal are file operations (blocked) |
| 8 section 4 (custom subset, `vre-trim`) | closure and layer data done; steps 5 to 8 (natives, data files, emit, verify) blocked |
| 8 sections 5, 6 (headless, containers) | defaults per profile live in `vre_policy` (limits) and the config catalog; cgroup awareness is an input; image composition blocked |
| 8 section 7 (hosting session model) | done in `vre_hosting`; C ABI blocked |
| 8 sections 8 to 10 (embedding scenarios, threading, freestanding targets) | blocked: stubs |
| 9 (conformance, comparison) | tests under `tests/platform/vre`: small samples only |

Rigorous tests needed later: add-on sets and trimmed runtimes, custom subsets from image import tables, runtime manifest for every profile, the six unlisted modules of the table (they are in no profile).

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
