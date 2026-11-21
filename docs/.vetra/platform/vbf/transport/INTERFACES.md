# vbf_transport: interfaces and conventions

Facade `../transport/vpi.vtra` (import `$vbf::transport`), parts errors, wire, split, send, store, receive, work; design in `docs/platform/vbf/28-transport-over-the-value-container.md`. Compile with `--root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core --root cr=<vetra>/std/crypto`. Level one. Seal and encryption come from `$sc::value_container::sealed`; plain encoding from `$sc::value_container::base`.

## Conventions of the concrete subset

Status `int64` (0 success, else the registered number `E14930..E14959`, codec statuses `E14900..E14929` pass through), caller buffers and out parameters, module level scratch where noted (one transfer at a time per process).

## Exports

`errors`: `VBF_TRANSPORT_OK`, `ERR_VBF_TRANSPORT_*`, `vbf_transport_error_name`.
`wire`: `VbfTransportKeys`, `VbfTransportMsg`, `VBF_TRANSPORT_KIND_*`, `VBF_TRANSPORT_MODE_*`, `vbf_transport_profile`, `vbf_transport_pack`, `vbf_transport_unpack`.
`split`: `VbfTransportSplit`, `VBF_TRANSPORT_FORM_*`, `VBF_TRANSPORT_PART_*`, `vbf_transport_split_module/stream/blob/record/records/find`.
`send`: `VbfTransportTx`, `vbf_transport_tx_open`, `vbf_transport_send_manifest/frame/wanted`.
`store`: `VbfTransportStore`, `vbf_transport_store_open/add/find/copy`.
`receive`: `VbfTransportRx`, `VbfTransportBufs`, `vbf_transport_rx_open/expect/accept/missing/want`, `vbf_transport_replay_admit`.
`work`: `VbfTransportJob`, `vbf_transport_job/result/error/capability/ack_send/receive`, `vbf_transport_error_registered`.

## Behaviour notes

* The receiver mode is a policy; any other protection is refused before a key is used. Mode 3 clears and restores one header bit of the input buffer (the buffer is writable).
* Replay counters move only after authentication. Encrypted messages are bounded by the profile chunk limit.
* Sender and receiver must use the same `chunk_bits`.
Callable arguments (docs/platform/vvm/36): `vbf_transport_arg_put`, `vbf_transport_args_scan`, `VBF_TRANSPORT_JOB_CALLABLES`, `ERR_VBF_TRANSPORT_RAW_ADDRESS` (14951).
