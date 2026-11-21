# VVM COMPRESSION ENGINE: PROTOTYPE MAPPING, PORT RULES AND MODULE PARTS

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). The prototype is the owner's C program `hybrid_store.c` with its test `main` (a frequency-ranked byte store with `mmap`, `memmem` search and slice decode) and the Python and prose version in the same source conversation.
- **NOTE (rule)**: **no C in the repository**; the Vetra engine is `.vtra` only. The prototype is a **behavioural reference**: its outputs are conformance vectors ([22](22-compression-determinism-errors-performance-and-tests.md) Section 6, V4), its code is never translated line by line, and its libc, `mmap` and `printf` calls become `$vmem` services and status values.

## Table of Contents

1. [Port Rules](#1-port-rules)
2. [Prototype Inventory and Mapping](#2-prototype-inventory-and-mapping)
3. [Built Code Mapping (`vmem_succinct_store`, `std/core/compress`)](#3-built-code-mapping)
4. [Parts of `platform/vvm/compression`](#4-parts-of-platformvvmcompression)
5. [Build Order and Language Constraints](#5-build-order-and-language-constraints)

---

# 1. Port Rules

| # | Rule |
| :-: | :--- |
| 1 | Only `.vtra` source in the engine tree; no `.c`, `.h`, build scripts that compile C, or binary artifacts of the prototype. |
| 2 | Behaviour is taken from the **contract** (documents 17 to 21) and checked against the **vectors**; where the prototype and the contract differ the contract wins (Section 2, column "Corrected"). |
| 3 | No libc names (`malloc`, `mmap`, `memmem`, `strlen`, `clock`, `printf`) and no operating-system calls: allocation is `$vmem`, mapping is a store mount, scanning is the engine's own scan kernels, lengths are explicit. |
| 4 | Status values and out parameters replace `NULL` and `perror`; every function returns an `int64` of the band of [22](22-compression-determinism-errors-performance-and-tests.md) Section 3. |
| 5 | Identifiers: snake_case, no digits, prefix `cmp_`; the legacy prefix `vms_` is kept only on the built functions until the move (Section 3). |
| 6 | The Python prototype of the sources (NumPy arrays, `np.save`, `mmap_mode`, a Python loop for search) is a description of the idea only; nothing of it is ported. |

# 2. Prototype Inventory and Mapping

| Prototype element | Behaviour | Vetra module and function | Corrected in the contract |
| :--- | :--- | :--- | :--- |
| `HybridStore` struct (`char_to_id[256]`, `id_to_char[256]`, `vocab_size`, `data_len`, `data`, `is_mmap`) | alphabet maps plus an id stream | `hybrid_store`: store directory plus `rank_pack` frames; alphabet inside the frame params | the alphabet is **persisted in the frame**; the prototype's mapped file is not self-describing (the maps are passed by the caller) |
| `hybrid_store_create` | count byte frequencies, bubble sort descending (stable: equal counts keep ascending byte value), assign ids, map every byte to one id byte | `cmp_hybrid_build` ([18](18-compression-stores-and-selection-policy.md) Section 2) and `codecs`: counting, stable rank order (count descending, unit ascending), `rank_pack` | counting sort, `O(n + sigma log sigma)`; ids are packed to `bits` (not always one byte); units of `1`, `2`, `4` bytes; per-segment frames and checksum; all-zero and tiny inputs take `raw` or `zero` |
| `hybrid_store_save` | `write` of the id stream, partial write ignored, no durability | `cmp_hybrid_save` / store image ([18](18-compression-stores-and-selection-policy.md) Section 1) | whole frames with checksum, directory, durability fence at tier `5`, partial write is an error |
| `hybrid_store_load_mmap` | `mmap` read-only, private; copies the caller's maps; no validation | `cmp_hybrid_mount` ([21](21-compression-vmem-integration.md) Section 8) | image validated at mount (magic, directory, offsets, checksum); ids validated against the alphabet before use; a truncated or shrinking file cannot fault the process (status, never a signal) |
| `hybrid_store_search` | map the pattern with `char_to_id`, loop `memmem`, advance one past each match, print the first five | `cmp_hybrid_translate`, `cmp_hybrid_find`, `cmp_hybrid_count` ([18](18-compression-stores-and-selection-policy.md) Section 2; [21](21-compression-vmem-integration.md) Section 6) | `char_to_id` is **uninitialised** for bytes absent from the text, so an absent pattern byte maps to an arbitrary id and can produce false matches: translation now **rejects** an absent unit (definite no match); an empty pattern is `ERR_CMP_BAD_PARAMS` (the prototype would walk the whole buffer); the pattern length is explicit (`strlen` stops at a zero byte); match count is `uint64` (an `int` overflows past `2^31`); no printing |
| `hybrid_store_decode_slice` | bounds test `start + length > data_len` (can wrap), allocate `length + 1`, decode, add a `NUL` | `cmp_hybrid_decode_slice` | `start <= n && length <= n - start`; the caller supplies the buffer; length explicit (binary safe); no `NUL` appended |
| `hybrid_store_free` | `munmap` or `free` | store drop; frames are `$vmem` allocations freed by ownership | zeroization of scratch ([21](21-compression-vmem-integration.md) Section 9) |
| `main` (in the C file and the copy in the second file) | `5000` repeats of a sentence, search `brown fox`, slice `[4, 25)`, save, remount, search `lazy dog` | test group "known answers" with vector V4 | the repeated `main` is one test, not two |
| `MAX_VOCAB 256` | ids fit one byte | `rank_pack` supports `alphabet_len` up to `65536` (aligned `16` bits) and units of `2` and `4` bytes | |
| Python layer: `uint8`/`uint16` by vocabulary size, `np.load(mmap_mode='r')`, `data[start:end]` views | typed arrays, zero-copy slices | `rank_pack` aligned `8` or `16`; mount; `CompressedView` | |
| prose: nibble packing for fewer than `16` symbols; hierarchy characters, words, phrases; wavelet tree and FM index; `memmem` SIMD; OpenMP chunked search (`hybrid_store_search_parallel`, not present in the file) | design intent | `rank_pack` aligned `4` and tight; `token_rank`, `repair_grammar`; `wavelet_matrix`, `fm_index`; scan kernels; parallel scan contract ([21](21-compression-vmem-integration.md) Section 6) | stated as normative behaviour |

Measured behaviour of the prototype (kept as expected values, V4): `225000` bytes in, `225000` bytes out (`100.0 percent`), `5000` matches for `brown fox` (first five at `10, 55, 100, 145, 190`) and for `lazy dog` (`35, 80, 125, 170, 215`), slice `quick brown fox jumps`.

# 3. Built Code Mapping

Existing code that becomes part of the module (folders as of this specification; paths are not renamed by this document):

| Built file | Becomes | Notes |
| :--- | :--- | :--- |
| `vetra/engines/vmem_succinct_store/pack.vtra` (`vms_rank_alphabet`, `vms_width_bits`, nibble set and get, popcount, rank, select, bit set, `vms_view_check`) | `codecs` (ranking, packing, bit helpers) and `views` (`view_check`) | rank and select by scan are replaced by the directory form of [17](17-compression-codec-catalog-and-frame-formats.md) Section 4.7 |
| `.../codec.vtra` (`VmsCodec`: bit packing, frame of reference, delta, codebook, bool vectors, column) | `codecs` (`for_pack`, `delta_pack`, `codebook`, `bitvector`) and `columnar_store` (column) | delta uses zigzag in the contract; the built delta may use another sign rule: check on the move |
| `.../succinct.vtra` (LOUDS by scans, CSR with delta lists, wavelet matrix access and rank, FM index count and locate over an unsampled suffix array built by insertion sort) | `succinct_store` | add the directories, `select`, the sampled suffix array and a sub-quadratic suffix array construction |
| `.../store.vtra` (`VmsStore`: build, get, decode_slice, count_eq, save, load; seven-word header) | `hybrid_store` and `succinct_store` (lane store) | the seven-word image is read by the importer only |
| `.../stubs.vtra` (`vms_wavelet_build`, `vms_fm_index_build`, `vms_simd_memmem`, `vms_gpu_scan`, `vms_mmap_mount`, `vms_grammar_compress`) | replaced by real parts | each stub has a part in Section 4 |
| `.../errors.vtra` (`14400 .. 14404`, `14499`) | `errors` with the band of [22](22-compression-determinism-errors-performance-and-tests.md) Section 3 | the local values collide with the registered `Conc/Clib` band and are replaced |
| `.../vpi.vtra`, `INTERFACES.md`, `GAPS.md` | `vpi.vtra`, `INTERFACES.md`, `GAPS.md` of the compression module | |
| `vetra/std/core/compress/` `checksum`, `bitio`, `range_coder`, `huffman`, `lz_four`, `zstd_decoder`, `zstd_encoder`, `vlz_decoder`, `vlz_reference_encoder`, `vlz_dictionary`, `errors` | `codecs` core set (rule 2 of document 16); `std/core/compress` re-exports | `rans` and the frame are new |
| `vetra/std/core/mem/tiers.vtra` (`CompressedStoreHook`, `MemCompress_check`, `MemCompress_register`) | the registration hook of the allocator side; `MemCompress_register` begins to answer success when the engine registers a backend; hook `kind` values `1 .. 9` map to codec ids by a table in `registry` | `MEM_E_POLICY_VIOLATION` (`13972`) stays an alias of `E8345` |
| `vetra/std/ml_dl/deep_learning/` (int8 and int4 codes, nibble packing, fp8, fp4, nf4 code books) | stays the user-level library; shares the formulas of [19](19-compression-llm-weights-kv-and-neural-codec.md) Sections 3 and 4 through the engine's `llm_weights` part | one implementation per formula |

# 4. Parts of `platform/vvm/compression`

Each part is one `.vtra` file in `vetra/platform/vvm/compression/`; prefix `cmp_`. Function groups, not final signatures (signatures live in `INTERFACES.md` when built).

| Part | Function groups |
| :--- | :--- |
| `errors` | status constants of the band, `cmp_error_name`, `cmp_error_to_library` |
| `codecs` | frame: `cmp_frame_read`, `cmp_frame_write`, `cmp_frame_check`; checksums: `cmp_crc_thirty_two_c`, `cmp_xxh_sixty_four`; bit io; packers: `cmp_rank_pack_encode/decode`, `cmp_for_pack_*`, `cmp_delta_pack_*`, `cmp_codebook_*`, `cmp_bitvector_*`, `cmp_sparse_mask_*`, `cmp_rle_*`, `cmp_token_rank_*`, `cmp_repair_*`; transforms: `cmp_byte_shuffle_*`, `cmp_xor_stride_*`; entropy: `cmp_rans_*`; block codecs: `cmp_lz_four_*`, `cmp_zstd_*`, `cmp_vlz_*`; chains: `cmp_chain_encode/decode` |
| `registry` | codec table (id, name, class, scan, lossy, ratio, provider), `cmp_select` (selection policy of [18](18-compression-stores-and-selection-policy.md) Section 5), dictionary registry, hook kind table, `cmp_codec_provider_register` |
| `hybrid_store` | `cmp_hybrid_build`, `translate`, `find`, `count`, `get`, `decode_slice`, `view`, `save`, `mount`, `import_legacy` |
| `succinct_store` | lane store (`cmp_lanes_*`), `cmp_succinct_rank/select`, `cmp_wavelet_*`, `cmp_fm_*`, `cmp_louds_*`, `cmp_csr_*` |
| `columnar_store` | record, tensor, map, graph stores ([18](18-compression-stores-and-selection-policy.md) Section 4): `cmp_column_*`, `cmp_record_*`, `cmp_tensor_tile_*`, `cmp_map_*` |
| `llm_weights` | `cmp_quant_block_*`, `cmp_quant_codebook_*`, `cmp_quant_outlier_*`, `cmp_micro_float_*`, weight image (`cmp_weight_image_*`), tile index, layer streaming schedule, `cmp_kv_*`, `cmp_activation_*`, error bound check |
| `neural_codec` | predictor contract (function table the model supplies), integer arithmetic coder (`cmp_ac_*`), block framing, classifier and filters, determinism self-test |
| `text_code` | VLZ hosting (dictionary registry, props selection), names column and offsets, front coding, tenant dictionary builder |
| `vmem_tiers` | segment directory, heat tracking, pressure thresholds, level transitions, scrub scheduling, controller key reading |
| `views` | `CompressedView`, `cmp_view_*`, epoch re-check, parallel scan partitioning |
| `safety` | limits table, quotas, secure zero, tamper checks, secret exclusion check, scrub |
| `async_io` | async transition, promote and swap handles, completion through `$intr`, cancellation, priority lanes, mount |

# 5. Build Order and Language Constraints

Order (each step usable and tested before the next): `errors` -> `codecs` frame, checksum, `raw`, `zero`, `rank_pack`, `for_pack`, `delta_pack`, `codebook`, `bitvector` (vectors V1 to V7) -> `registry` selection -> `hybrid_store` and lane store -> `views` -> `rans`, `lz_four`, `zstd`, chains -> move of the VLZ parts -> `vmem_tiers`, `safety` -> `async_io` -> `succinct_store` directories, `fm_index` -> `columnar_store` -> `llm_weights` -> `neural_codec`.

Constraints from the language rungs, taken from the built modules' own gap notes ([`../../../docs/.vetra/engines/vmem_succinct_store/GAPS.md`](../../../docs/.vetra/engines/vmem_succinct_store/GAPS.md), [`../../../docs/.vetra/std/core/compress/GAPS.md`](../../../docs/.vetra/std/core/compress/GAPS.md)): generics over codecs, classes, results, async handles and floats-as-objects are not all available in the bootstrap compiler; until they are, lanes are `uint64`, results are status plus out parameters, async functions are specified here in their final spelling and built as step functions over caller-owned state, and the float formulas of `llm_weights` wait for the float rung. The engine allocates nothing itself in its pure parts (callers pass slabs); allocation goes through `$vmem` in `vmem_tiers`.

---

# 6. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md) · [`24-compression-gap-list.md`](24-compression-gap-list.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md)
