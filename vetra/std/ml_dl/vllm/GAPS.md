# vllm: status of the document

Rigorous tests still to write: block manager under random alloc, share, cow, free sequences; top-p and min-p against reference tables; scheduler budget edge cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 parity matrix, bootstrap | blocked | directives |
| 2 engine, SamplingParams, AsyncEngineArgs, multimodal | subset | parameter validation; engine, async, multimodal stub (`vll_engine_step`, `vll_multimodal_preprocess`) |
| 3 dispatch, batching, PagedAttention, prefix routing, multi-LoRA | subset | block manager with copy on write, scheduler budget, prefix match; load balancers, LoRA stub (`vll_lora_load`) |
| 4 decoding, logits processors, speculative | subset | temperature, top-k, top-p, min-p, repetition penalty, sample, acceptance; grammar stub (`vll_grammar_compile`); eval graph and metrics blocked |
| 5 token selection modules | subset | greedy and nucleus pieces; beam, contrastive and others blocked |
| 6 and later: disaggregated pool, mactf rollout | stub | `vll_disagg_handoff`, `vll_mactf_rollout` |
| 11 state machine, errors, exports | subset | table state machine, error band; `$export` blocked |
