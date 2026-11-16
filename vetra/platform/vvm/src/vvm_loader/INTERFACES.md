# vvm_loader: interfaces and conventions

Facade `../vvm_loader.vtra`, part `policy.vtra`. Library document: `docs/platform/vvm/4` sections 1, 2, 7, 8. Import `$import: $vvm::vvm_loader;`.

Step order (fixed): read, header, policy, verify, link, initialize. `vvm_load_prepare` runs header and policy over the image bytes the caller read; `vvm_load_finish` takes the exit status of the verify step (the engine, see `vvm_verifier`). Link and initialize are stubs.

Names: `VVM_STEP_*`, `vvm_step_name`, `VvmLoadPolicy`, `VvmLoadResult`, `vvm_load_prepare`, `vvm_load_finish`.

Rules: a failed step records its number, status, outcome and (header) reason in `VvmLoadResult`; the signed-image gate refuses an unsigned image when `require_signed` is set (the signature itself is not verified: no signature convention yet, R6-VVM-06).
