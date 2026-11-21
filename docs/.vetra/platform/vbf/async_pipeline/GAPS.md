# vbf_async_pipeline: status against docs/platform/vbf/25 section 5

| Item | Status |
| :--- | :--- |
| await by uid and lhash, cancellation, cancel_all, error propagation, stream error, backpressure window, subscribe | done |
| compile and JIT scheduling by lhash, stubs patched at safepoints, supersede replacement | blocked: needs the back ends; the pipe only reports supersede through the newest record |
| threads and processes | open: the protocol is single threaded here; the release store of the stream length is the publish call |
| level nine async state machines | open: futures are plain polled structs |
| tests | check_stream.vtra (ordering, hash await, cancellation, errors, backpressure, subscribe)
