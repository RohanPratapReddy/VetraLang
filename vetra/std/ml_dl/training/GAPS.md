# training: status of the document

Rigorous tests still to write: scheduler tables against the reference, ISA program traces, GAE and discounted returns known answers, weight projection edge cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations and error band | done | all codes 6400..6462 |
| 1 package manifest | blocked | `$pkg` directive |
| 2.1 UniversalTrainer, callbacks | stub | `trn_universal_step`, `trn_fit` |
| 2.2 optimizers and 13 schedulers, RL helpers | subset | four mactf factors, clip, EMA, GAE, returns; optimizers live in dl_optimizers_schedules; Muon Sophia Lamb Lion blocked |
| 2.3 73 algorithms | subset | registry range check only |
| 2.4 loss pipeline, 2.5 constraint engine | stub | |
| 2.6 continual and HPO | stub | `trn_hpo_search` |
| 3.1 to 3.3 train blocks, config, pipeline | blocked | directives |
| 3.4 training ISA | subset | word codec, opcode table, subset interpreter, vbin check |
| 4 modality trainers, LoRA, kernels | stub | `trn_lora_apply`, quantization conflict checks done |
| 5 classical estimators | blocked | see ml_* modules |
| 6 mactf trainer, optimizer, watchdog | subset | guards, peer spec, signal source, weight projection |
| 7 coopetition | subset | kappa softmax, entropy, compliance floor |
| 8 distillation | stub | `trn_distill` |
| 9 RL families | subset | discounted return, GAE; rest stub `trn_rl_rollout` |
