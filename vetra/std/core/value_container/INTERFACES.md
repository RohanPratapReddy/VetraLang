# Value container module: interfaces and conventions

Facade `../value_container/vpi.vtra` (directory package, parts in this folder), specification [`docs/conventions/unified-value-container-format.md`](../../../../docs/conventions/unified-value-container-format.md). Import `$import: $sc::value_container;` (compile with `--root sc=<vetra>/std/core --root cr=<vetra>/std/crypto`; only `envelope` needs `cr`, and it is imported by the facade).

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
`envelope`: `value_container_seal_value/seal_check/seal_key_reference`, `value_container_envelope_encrypt/decrypt`.

## Behavior notes

* Decoding is strict: it accepts a byte string only if it is the canonical encoding for the profile (document Section 8). There is no lenient mode.
* Encoders verify what they wrote before returning; a non canonical input value (a NaN with payload, an unreduced fraction, an overlong string) is refused with `ERR_VALUE_CONTAINER_INVALID_VALUE`.
* `value_container_header_encode` zeroes `[start, end)` before writing the headers; write the payload after it.
* No function allocates; all buffers are the caller's.
