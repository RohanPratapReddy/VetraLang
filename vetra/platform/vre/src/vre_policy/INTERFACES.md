# vre_policy: interfaces and conventions

Facade `../vre_policy.vtra`, parts in this folder. Import `$import: $vr::vre_policy;`. Level `$lang: 2;`.

## Names

`limits`: `VreLimits`, `vre_limits_defaults(profile, cgroup, &l)` (the table of 6 section 3.2; container arena is three quarters of the cgroup limit, a proposal), `vre_limits_load(&cfg, profile, cgroup, &l)`, `vre_limits_clip(&base, &ask)` (restrict only, zero is unlimited), `vre_limit_exit(id)` with `VRE_LIMIT_*`.
`caps`: `vre_cap_bit`, `vre_caps_parse`, `vre_policy_eval(entry, ceiling, global_deny, natives_allow, run_grant, run_deny)` (evaluation order of 6 section 6.5), `vre_trust_level`, `vre_trust_profile`, `vre_superuser_check`.
`trust`: `vre_trust_check(trust, id, scope, now, counter, &why)` over `trust.yml` version 2 in flat form (`signer.<id>.scope|from|until|rollback_mark`, `revoked.<id>`), `vre_kv_cat`.

## Rules

* A grant set is a bit set (fs net proc thr clock rng dev gpu tty ffi). Run time grants cannot exceed the profile ceiling, the global deny or the native allow-list.
* Unknown images run under `$strict` only; the superuser needs a flag or policy grant except in the container profile.
