# base/context_mixing: interfaces and limits

Design and measured numbers: docs/platform/vvm/44 sections 1, 2 and 5. Functions: `cmp_cm_reset`, `cmp_cm_encode`, `cmp_cm_decode`, `cmp_cm_learn` over `CmpCm` (field of `CmpCtx`, about 62 MiB). Tests: `cmp_cm` (12 checks), `cmp_router_cm` (18 checks).

Limits: a run history of 2 MiB (at most 16 blocks of 65000 bytes plus filter growth); blocks of 1 to 65536 bytes; no model snapshot (a copy of the 62 MiB state is not offered), so random access inside a run decodes from the run start; one probability resolution of 12 bits (long constant runs cost about 0.001 bit per bit); speed about 70 KB per second per direction on this host; not tuned (single mixer layer, no second mixer set, no two pass parameter search, no sparse or column contexts, no tuned counter limits).
