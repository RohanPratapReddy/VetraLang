# vre_policy: open points against docs/platform/vre/6

| Doc | State |
| :--- | :--- |
| 6 section 3 (limits and enforcement) | records, defaults, loading, clipping and exit mapping done; enforcement points belong to `platform/vvm` (blocked); cgroup and job object probing (section 4) blocked |
| 6 section 5 (threat model, trust levels, privileges) | trust level order and the superuser rule done; the local endorsement ledger and signature chain format blocked (R6-VVM-06) |
| 6 section 6 (policy files) | `trust.yml` v2 subset done in flat form; `capabilities.yml`, `sandbox-profiles.yml`, `natives.yml` reduced to bit sets (no file parse); DCVBF recovery policy (6.6) not built; signer public keys and signature checks use `platform/vc` and `platform/seal` (blocked: not imported here) |
| 6 section 7 (sandbox profiles) | blocked: profile contents not modelled |
| 6 sections 8, 10 (crash dumps, diagnostics) | blocked: crash dump formats and counters are stubs |
| 6 section 9 (logging) | keys only (catalog in `vre_config`); no sinks |
| 6 sections 12, 13 (supply chain, hardening checklist) | blocked: need installers and key stores |
| 6 section 14 (error and exit mapping) | done through `vre_exit_of` and `vre_limit_exit` |

Rigorous tests needed later: every limit default per profile, evaluation order permutations, trust windows at the boundaries, rollback marks, revoked after valid.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
