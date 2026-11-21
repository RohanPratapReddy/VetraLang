# neural_blocks: gaps

* The directory is a container of its own; it is not a codec catalog id and `cmp_encode/cmp_decode` do not dispatch to it. The router of the next wave decides where it is used (a catalog id would be a registry edit outside this package).
* Modes 2 and 3 (mixing, adaptation) are not defined: the streams of `neural_mixing` and `neural_adapt` are standalone block streams; a directory entry cannot yet say that a block was coded with them (strict decode rejects mode above 1).
* `filter_id` and `filter_param` of an entry are stored and returned but not interpreted (the router applies filters before coding).
* No asynchronous pipeline: `async_io` prefetch stages and a triple stage pipeline (ledger cs:139, cs:143, cs:285) are host work; this package gives the pure per block functions they call.
* Batched lockstep matrix multiplication across lanes (cs:115, cs:138: weights read once per step) is not built: each lane runs the scalar predictor.
* Block lengths 16 to 65536 are accepted; the stock codec 56 keeps 8192 to 32768.
