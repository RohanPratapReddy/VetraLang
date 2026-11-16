# native_ffi: interface conventions

Facade `../native_ffi.vtra`, parts in this folder; level 1. Status convention: a count or 0 on success, the negated `FfiError` code on failure (`ffi_status`). `Result[T, FfiError]` becomes `int64` plus out parameter; `Option` becomes `""`/`0 - 1`. Kinds are `CKind_*` int64 codes; data model is `FFI_ABI_LP64` or `FFI_ABI_LLP64`. The layout builder is one static builder (`ffi_layout_begin` .. `ffi_layout_size`). Error codes E14700..E14717 are taken here pending registry confirmation.
