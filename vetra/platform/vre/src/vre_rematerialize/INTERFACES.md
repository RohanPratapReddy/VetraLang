# vre_rematerialize: interfaces and conventions

Facade `../vre_rematerialize.vtra`, parts in this folder. Import `$import: $vr::vre_rematerialize;`. Level `$lang: 4;` only because the seal library it imports (`seal_design`, `seal_rematerialize`, `seal_verify`) is level 4; every other part of the runtime library is level 2.

## Names

`hooks`: `VreRemat` (the `SealTx` of seal_rematerialize plus counters), `VreRematResult`, `vre_remat_init`, `vre_remat_policy` (fills `SealPolicy` from the release descriptor), `vre_pack_runtime` (major in bits 16 and up, minor 8 to 15, patch 0 to 7: an assumption, the manifest says "packed"), `vre_remat_admit(agent_enabled, granted)`, `vre_remat_stage(result)`, `vre_remat_verify(staging_result, c, &pol, &trust, scratch, &h, &m)` (calls `seal_verify_public`), `vre_remat_result`, `vre_remat_isolation`, `vre_crash_region_dumpable`, `vre_staging_allowed`.

## Rules

* A model: staging, locks, journal files, the worker process and the rename do not exist; each stage result is an input (0 or a seal error number). Success advances the state machine of seal_rematerialize, failure aborts it, a failure after COMMITTED is refused with `ERR_SEAL_INTERNAL` (a commit is never undone).
* Admission needs the agent enabled by policy (profiles server and container ship it off) and granted for the program, else `ERR_SEAL_GRANT_REQUIRED`.
