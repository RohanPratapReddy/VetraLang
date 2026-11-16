# vre_install: open points against docs/platform/vre/7

| Doc | State |
| :--- | :--- |
| 7 sections 2 to 4 (scopes, procedure from an archive, `.install.yml`, conflicts) | subset: version conflict only; archive reading, signatures, file placement blocked (installers are stubs) |
| 7 section 4.5 (installation key, seal agent creation) | blocked: key stores |
| 7 section 5 (side by side) | selection in `vre_select_runtime`; the front door program, symlink handling blocked |
| 7 section 6 (upgrade) | step list, config and state rules done as data |
| 7 section 7 (rollback, uninstall) | rollback precondition and removal list done; transactional file operations (7.3) blocked |
| 7 sections 8 to 11 (licensing, SBOM, packaging an application, signing, release channels) | blocked: no model; `vre-trim` is the closure in `vre_profiles` (done) without the data file rules |

Rigorous tests needed later: uninstall with operator additions, upgrade across a major, removal of the previous default, config diff with removed keys.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
