# vbf_async_pipeline: interfaces and conventions

Facade `../async_pipeline/vpi.vtra`, parts pipeline and exec; level one; poll based futures, no threads; one pipe per process.

Producer: write to a VbfStream, `vbf_pipe_publish`. Consumer: `vbf_pipe_pump` (lenient verifier feed), `vbf_pipe_poll_uid`, `vbf_pipe_poll_hash` (status VBF_AW_PENDING, READY, POISONED, CANCELLED, STREAM_ERROR, NEVER), `vbf_pipe_cancel`, `vbf_pipe_cancel_all`, `vbf_pipe_subscribe` and `vbf_pipe_next`, backpressure by `vbf_pipe_can_emit`. Executor: `vbf_exec_spawn_uid`, `vbf_exec_spawn_hash`, `vbf_exec_cancel`, `vbf_exec_run` (finish order in dlog). A cancel mark on an incomplete uid wins over a later define; a complete function is unaffected.
