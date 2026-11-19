# loom_architecture: interfaces
Parts `manifest` (package constants), `primitives` (LoomDeadline, LoomCancelToken, LoomSpanId as structs, deadline and cancel logic), `tiers` (execution classes, vmem tier ids). Level 1; u128 ids are split into hi/lo uint64. Error codes: `../loom_errors/codes`.
