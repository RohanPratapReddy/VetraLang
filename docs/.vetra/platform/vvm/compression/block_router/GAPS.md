# block_router: gaps

* BPE tokens (cs:184, cs:188): the mode constants and the per block flag exist, the encoder refuses BPE and a BPE neural block refuses to decode (`ERR_CMP_NOT_IMPLEMENTED`); no BPE tokenizer is built (the neural tokenizer is bytes). Rows stay `partial`.
* The neural route uses `neural_blocks` blocks (mode coded only); mixing, adaptation and seek streams are not routes of this container.
* Candidates: at most two filters per block beyond none; delta is tried only for unknown class blocks and only with the caller's stride; no search over strides. The gate decides raw before any coder (a delta friendly block of uniform byte values is raw by the gate: documented behaviour).
* The zstd route stores a 29 byte frame overhead, so blocks below roughly 60 bytes are raw; the stock zstd codec limits the frame ratio to 1024 to 1 (a block of identical bytes longer than that falls back to another candidate or raw).
* The container is not a catalog codec id (`cmp_encode/cmp_decode` do not dispatch to it); ZIP and PDF content is offered through `container_unpack` by the caller (the class table sets `unpack` for ZIP).
* Single threaded: lanes are the host's job through the per block functions.
