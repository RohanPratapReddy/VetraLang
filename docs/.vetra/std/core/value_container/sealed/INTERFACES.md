# Value container sealed module: interfaces and conventions

Facade `vpi.vtra` (directory package), specification [`docs/conventions/unified-value-container-format.md`](../../../../../docs/conventions/unified-value-container-format.md) Section 11. Import `$import: $sc::value_container::sealed;` next to `$import: $sc::value_container::base;` (compile with `--root sc=<vetra>/std/core --root cr=<vetra>/std/crypto`). The core `value_container` facade has no crypto import and needs no `cr` root.

Statuses are the `ERR_VALUE_CONTAINER_*` constants of `value_container` (band `E14900..E14929`, unchanged). Conventions are those of `value_container/INTERFACES.md` (status `int64` plus out parameters, bit offsets, caller buffers, no allocation).

## Names of the exported functions

`envelope`: `value_container_seal_value`, `value_container_seal_check`, `value_container_seal_key_reference`, `value_container_envelope_encrypt`, `value_container_envelope_decrypt` (the names and signatures did not change when the part moved here).

Keys are 32 bytes and passed in by the caller; a segment carries only the 16 byte key reference; nonces (12 bytes) are chosen by the caller. Both operations need an aligned layout (bytes or mapped).
