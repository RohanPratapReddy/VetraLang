# vvm_sandbox: interfaces and conventions

Facade `../vvm_sandbox.vtra`, part `caps.vtra`. Library document: `docs/platform/vvm/10` section 5 (data model and checks only; no operating system sandboxing). Import `$import: $vvm::vvm_sandbox;`.

Names: `VVM_CAP_FILES VVM_CAP_MEMORY VVM_CAP_EXIT VVM_CAP_ALL`, `VVM_CK_*`, `vvm_caps_parse vvm_caps_allows vvm_caps_narrow`, `VvmCap`, `vvm_cap_parse vvm_cap_covers`, `vvm_word_is`.

Rules: a capability set is immutable for a session; a caller-fixed set is only narrowed (`vvm_caps_narrow`); scoped `fs` capabilities cover the scope path and anything below it on a `/` boundary.
