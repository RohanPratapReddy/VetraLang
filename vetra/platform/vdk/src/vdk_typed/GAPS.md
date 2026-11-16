# vdk_typed: status

| Item | Status |
| :--- | :--- |
| catalog: `alias.*` expansion and external `vetra-<name>` lookup (vdk_catalog 2 section 1.3) | done as `vt_cmd_resolve` with closures for the three lookups; reading the config and the path is the caller's |
| layout: SemVer with Result (vdk_layout 15 section 2) | subset: major.minor.patch and a pre-release flag; identifier precedence stays in `vdk_layout` |
| status: cumulative gate sums (vdk_status 13 section 7) | done as `vt_gate_sum` over a count closure |
| workflow: color resolution with a refused flag (vdk_workflow 16) | done as `vt_color` |
| everything else of the four modules | unchanged, see their GAPS.md |
