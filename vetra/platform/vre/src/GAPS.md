# vre: overview of the build state

Per module files: `<module>/INTERFACES.md` and `<module>/GAPS.md`. Summary against docs/platform/vre/1 to 9:

| Doc | Module | State |
| :--- | :--- | :--- |
| 1 | vre_layout | subset: release descriptor, directory table, path classes, home discovery rank, shipped table (generated) |
| 2 | vre_launcher | subset: 44 flags, environment, precedence, exit statuses; no launch sequence |
| 3 | vre_modules | done for resolution order, std never shadowed, lock hash, versions; fetching and lazy parts blocked |
| 4 | vre_layout, vre_modules | table as generated data (135 rows), lookups, loading modes, layer check |
| 5 | vre_config | subset: 76 keys, seven layers, ceiling, appends, validation; no YAML reader |
| 6 | vre_policy | subset: limits, capability evaluation, trust v2 flat; crash and diagnostics stubs |
| 7 | vre_install | subset: side by side step list, rollback, removal, config and state rules |
| 8 | vre_profiles, vre_hosting | done for membership, closure, counts and matrix equality; hosting session model done (level 8), C ABI blocked |
| 9 | tests/platform/vre | small samples: profile closure counts, config precedence, resolution order, launcher parse, rematerialization hook |
| seal 7, 8 | vre_rematerialize | state machine model over seal; OS parts blocked |

Dependencies: `vre_rematerialize` imports the seal library (level 4, so that part is level 4); everything else is level 2 and imports only the runtime library itself and the compiler root `bt`/`sc` roots in tests. Not imported (not needed by the subset): `platform/vvm` (no INTERFACES.md yet, the engine side: loader, memory limits, traps), `platform/vbf`, `platform/vc`, `engine_controls`. Stubs: hosting API C ABI, installers, crash dump formats, OS key stores, YAML reader, tool programs `vre-info`, `vre-verify`, `vre-pkg`, `vre-trim`, `cmd_vre` of the CLI.

Tests: `sh tests/platform/vre/run.sh` (five cases). The shipped table is regenerated with `tests/platform/vre/gen_shipped.sh`.

| vre_typed | typed forms of launcher, config, modules, policy, install, rematerialize, profiles, layout (level 8) |
