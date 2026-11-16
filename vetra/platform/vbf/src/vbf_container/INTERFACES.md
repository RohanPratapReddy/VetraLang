# vbf_container: interfaces and conventions

Facade `../vbf_container.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset (until generics, results and payload enums are used here)

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, VbfError]` | status `int64` (0 success, 1 failure) and the record `VbfDiag` (check, rule, detail, fn, bb, insn) | the registered error band (R8-VBF-06) |
| growable section list | `VbfCont` with at most 64 sections (the format limit V1.06) | none |
| `&mut Vec[u8]` output | caller slice plus a length out parameter | none |
| decompression workspace | module level buffer `vbf_cont_work` (512 KiB, raw bytes of every VLZ section) and `vbf_cont_lzma` | a caller supplied workspace |

## Exports

`leb`: `VbfDiag`, `vbf_fail`, `vbf_fail_at`, `VbfRd`, `vbf_rd_init/u8/uleb/sleb/raw/fail`, `vbf_wr_uleb/sleb`, `vbf_uleb_len`, `vbf_sleb_len`.
`header`: `VbfCont`, `vbf_cont_parse`, `vbf_cont_payload`, `vbf_cont_find`, `vbf_cont_kind_name`, `vbf_cont_kind_by_name`, `VBF_KIND_*`, `VBF_HEADER_SIZE`, `VBF_MAX_SECTIONS`, `VBF_FEATURE_VLZ`, `VBF_WORK_SIZE`.

## Behaviour contracts

LEB128 is canonical only: a non minimal encoding is V3.02, more than ten bytes or an overflowing tenth byte V3.03, a read past the end V3.01. The parser never reads outside the slice. Section payloads are the raw bytes: stored sections are slices of the file, VLZ sections are decoded into `vbf_cont_work` through `compress_vlz_decode` (dictionary identifier 0, empty dictionary), and a stream that is not smaller than the raw bytes is V2-07.
