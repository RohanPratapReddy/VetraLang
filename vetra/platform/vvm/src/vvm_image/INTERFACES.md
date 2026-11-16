# vvm_image: interfaces and conventions

Facade `../vvm_image.vtra`, part `header.vtra`. Library documents: `docs/platform/vvm/2`, `3`, `14`. Import `$import: $vvm::vvm_image;` (compile with `--root vvm=<vetra>/platform/vvm/src`); parts are `$lang: 1;`.

Boundary decision: the container reader and writer, the opcode table and the dispatch tree remain in `engines/interpreter` (parts `container`, `isa_tables`, `dispatch_tree`; they are Vetra-zero parts amalgamated with the compiler front end by the engine's `build.sh`, so a platform unit cannot import them). This module reads the 128 byte header itself (a read-only view of the documented layout, no second codec for sections) and the real verifier runs through the file-format boundary (`vmtool verify`, see `vvm_verifier`).

Names: `VVM_ISA_REV VVM_PROFILES VVM_FLAGS_DEFINED VVM_FLAG_SIGNED`, `VVM_H_*` reasons, `VvmHeader`, `vvm_image_header`, `vvm_header_reason`, `vvm_profile_names`, `vvm_get16 vvm_get32 vvm_get64`.

Rules: `vvm_image_header` returns `VVM_E_BYTECODE_VERIFY` with `reason` (the isa_rev check precedes every revision dependent check); the buffer length must equal `file_size`.
