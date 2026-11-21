# Value container module: interfaces and conventions

Facade `../value_container/base/vpi.vtra` (directory package, parts in this folder), specification [`docs/conventions/unified-value-container-format.md`](../../../../../docs/conventions/unified-value-container-format.md). Import `$import: $sc::value_container::base;` (compile with `--root sc=<vetra>/std/core` only; seal and encryption are in `std/core/value_container/sealed`).

## Conventions of the concrete subset (until results, generics and byte buffers of arbitrary bit length exist)

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, ValueContainerError]` | status `int64` (0 success, else the band number `E14900..E14929`) plus out parameters (`&uint64`, `&ContainerHeader`) | payload enums |
| a segment | `ContainerHeader` (decoded or logical fields, all `uint64`) over a `&[uint8]` buffer and a bit offset | none |
| profile | `ValueLimits` filled by `value_container_limits_make(layout, klass, &lim)` | none |
| elements of at most 64 bits | `&[uint64]`, each value the N bit pattern right aligned | a typed element API |
| wider elements, composite bodies | the caller supplies the payload bits already in the profile bit order (`encode_payload`) | none |

Every function that reads a buffer takes the whole buffer and checks every access against its length; positions are bit offsets from the buffer start.

## Names of the exported functions

`errors`: `VALUE_CONTAINER_OK`, `ERR_VALUE_CONTAINER_*`, `value_container_error_name`.
`bitstream`: `value_container_bits_get/put/copy/mask/inside/length/zero`, `value_container_load_be/le`, `value_container_store_be/le`.
`limits`: `ValueLimits`, `VALUE_CONTAINER_LAYOUT_*`, `VALUE_CONTAINER_CLASS_*`, `value_container_limits_make`.
`count`: `value_container_align_payload_bits/segment_bits/up`, `value_container_count_width/read/write`.
`header`: `ContainerHeader`, the `VALUE_CONTAINER_DOMAIN_*` and subtype constants, `value_container_header_decode/encode/layout`, `value_container_end_encode`, `value_container_domain_check`, `value_container_field_read/write`, `value_container_float_width_ok/exp_bits`.
`element`: `value_container_element_start/get/put`, `value_container_pattern_get`.
`scalar`, `text`: `value_container_scalar_verify`, `value_container_text_verify`.
`address`: `value_container_address_verify/resolve`. `tensor`: `value_container_tensor_verify/encode`, `value_container_dense_verify`. `struct`: `value_container_struct_encode`, `value_container_struct_indexed_body`, `value_container_verify_segment/chain/value`.
`canonical`: `value_container_encode_elements/payload/chunked/end`, `value_container_decode_value`, `value_container_canonical_check`.
`envelope` moved to module `value_container_sealed` (same names).

## Behavior notes

* Decoding is strict: it accepts a byte string only if it is the canonical encoding for the profile (document Section 8). There is no lenient mode.
* Encoders verify what they wrote before returning; a non canonical input value (a NaN with payload, an unreduced fraction, an overlong string) is refused with `ERR_VALUE_CONTAINER_INVALID_VALUE`.
* `value_container_header_encode` zeroes `[start, end)` before writing the headers; write the payload after it.
* No function allocates; all buffers are the caller's.

## Record helper (part `record`)

One message or record is one sequential struct segment (domain 5, subtype 0, K = 1) whose children are its fields; by convention the first child is the schema name (text) and the second a version (uint). Writer: `RecordWriter { pos, status }` with `value_container_record_begin`, `_put_uint`, `_put_int`, `_put_text`, `_put_bytes`, `_put_scalar`, `_put_run`, `_put_tensor`, `_put_address_hash`, `_put_address_store`, `_put_child` and `_finish` (the first failure is sticky and returned by `_finish`). Reader: `RecordReader { pos, end }` with `_open` (strict verification of the whole value before any field is read), `_peek`, `_next_uint`, `_next_int`, `_next_scalar`, `_next_text`, `_next_bytes`, `_next_run`, `_next_tensor`, `_next_address_hash`, `_next_child` and `_close` (refused while children remain). Reading past the last child is `ERR_VALUE_CONTAINER_TRUNCATED_INPUT`, a child of the wrong kind is `ERR_VALUE_CONTAINER_BAD_DOMAIN_OR_SUBTYPE`. Import the child directly (`$import: $sc::value_container::base::record;`) from a module part; tests in `tests/stdlib/value_container/record`. Seal and encryption of the written bytes: `std/core/value_container/sealed`.

## Record API (parts `record` and `record_helpers`)

A record is one sequential struct whose children are written in a mapping-table order (by convention child 0 is the schema name as text, child 1 a version as uint). The builder keeps a bit position in a caller body buffer; the first failure is sticky and returned by `finish`. Every function takes the profile `&ValueLimits` first.

Writer: `value_container_record_begin(&w)`; `put_uint`, `put_int`, `put_scalar(sub, n, v)`, `put_void`; `put_text`, `put_bytes`; `put_run(domain, sub, n, &[uint64])`, `put_int_run(n, v)`, `put_float_run(n, v)`, `put_run_flags(domain, sub, flags, n, v)`; `put_payload(domain, sub, n, count, payload)`; `put_tensor(edomain, esub, en, rank, dims, payload, ecount)`; `put_address_hash(data)` (SHA-256 and length), `put_address_store(store_id, offset, length)`; `put_child(seg, bits)` and `put_nested(&inner, inner_body, scratch)` for a nested record; `finish(body, dst, start, &end)`.
Reader: `open(buf, start, &rd, &end)` (strict decode), `peek`, `next_uint/int/scalar`, `next_text`, `next_bytes`, `next_text_limited` and `next_bytes_limited` (refuse more than `max` units with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED` before any copy), `next_run`, `next_tensor`, `next_address_hash`, `next_child`, `close` (`ERR_VALUE_CONTAINER_TRAILING_DATA` while children remain). Reading past the last child is `ERR_VALUE_CONTAINER_TRUNCATED_INPUT`; a child of the wrong kind is `ERR_VALUE_CONTAINER_BAD_DOMAIN_OR_SUBTYPE`.
Not built: a map builder that sorts keys (callers write keys in sorted order with `struct_encode` subtype 2), a strided tensor writer.
