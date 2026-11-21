# storage_container: interfaces and conventions

Facade `vpi.vtra` (directory package, parts in this folder), level 8. Specification: [`docs/conventions/unified-value-container-format.md`](../../../../docs/conventions/unified-value-container-format.md) (sections 13, 15 and 18). Import `$import: $ps::storage_container;` with roots `ps=<vetra>/platform`, `sc=<vetra>/std/core`, `cr=<vetra>/std/crypto`, `sg=<vetra>/std/graphs`, `vvm=<vetra>/platform/vvm`, `vr=<vetra>/platform/vre`, `bt=<vetra>/platform/vdk/lib`.

Why a package of its own: the value container facade imports the crypto envelope, so a package that imported it would force the crypto root on every consumer. Keeping the adapters here leaves `std/graphs/vgr`, `platform/vvm/compression`, `unified_memory`, `std/core/fs` and the registry with their roots and their tests unchanged.

## Conventions

* Every adapter value is one sequential record (bytes layout): `[tag uint][version uint][fields]`. `tag = STORAGE_TAG_BASE | artifact id`, version 1. Artifact ids: vgr 1, frame 2, page 3, checkpoint 4, snapshot 5, registry 6, fs object 7, state 8.
* A format with its own sections and hashes keeps its bytes (rule D13) and is validated by its own reader when written and when read. No in memory typed value is touched.
* Strict reading: the whole buffer is checked canonical (one value, nothing after it) before any field is read; a record of another artifact or version is `ERR_VALUE_CONTAINER_BAD_STRUCT`.
* Statuses are `int64`; codec failures are `ERR_VALUE_CONTAINER_*`, wrapped formats return their own codes (`ERR_VGR_*`, `ERR_CMP_*`, `VRG_E_*`). The adapters add no error codes.
* Nothing allocates: the caller passes a scratch `body` buffer (the fields are collected there) and the destination; output lengths are returned in bytes.
* Limits: callers pick the layout and class with `value_container_limits_make`; bytes layout for wire and files, mapped layout for a stream that is read in place.

## Names

`common`: `STORAGE_TAG_BASE`, `STORAGE_VERSION`, `STORAGE_ARTIFACT_*`, `storage_wrap_begin`, `storage_wrap_finish`, `storage_unwrap_open`, `storage_unwrap_close`, `storage_column_put`, `storage_column_get`.
`vgr_profile`: `storage_vgr_wrap`, `storage_vgr_unwrap`, `storage_vgr_open_any`, `storage_vgr_column_put`, `storage_vgr_column_get`, `storage_vgr_subtype`.
`vmem_tiers`: `storage_frame_wrap`, `storage_frame_unwrap`, `storage_page_wrap`, `storage_page_unwrap` (tiers 4 and 5), `storage_stream_put`, `storage_stream_get`.
`bundle`: `StorageBundleWriter`, `StorageBundleReader`, `storage_bundle_begin`, `storage_bundle_put_uint`, `storage_bundle_put_bytes`, `storage_bundle_put_text`, `storage_bundle_put_tensor`, `storage_bundle_finish`, `storage_bundle_open`, `storage_bundle_next`, `storage_bundle_close`, `storage_bundle_seal_hot`, `storage_bundle_open_hot`.
`registry_export`: `storage_registry_wrap`, `storage_registry_unwrap` (SHA-256 content check, `vrg_verify` on both sides).
`fs_object`: `storage_fs_object_wrap`, `storage_fs_object_unwrap` (kinds object, token, value; a value payload must itself be a canonical container value).

Tests: `tests/platform/storage_container` (`run.sh`).
