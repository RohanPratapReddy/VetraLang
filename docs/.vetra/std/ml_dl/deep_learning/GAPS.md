# deep_learning: gaps

## tensors (parts `tensors_autograd`, `tensors_core`, `tensors_float_ops`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations | subset | shape, stride, dtype model, float ops and casts (floatops) |
| 1 package manifest | blocked | `$pkg` directive |
| 2 nine parametric containers | subset | exclusivity check only; containers blocked (directives) |
| 3 nn.Module, Variable, GradientTape, Model | blocked | classes, closures, floats; reverse mode on a scalar tape is `dlc_backward` (tensors/reverse.vtra) |
| 3 training state machine and step pipeline | blocked | state machine and pipeline directives |

Float part built (floatops.vtra, level six): float32 and float64 tensor ops, broadcast, reductions, f16 bf16 fp8 casts, series trig. Still blocked: autograd (`dlc_backward`, needs the Variable and tape classes), containers and state machines. Rigorous tests to add: casts against a reference table over all codes, special values (inf, nan, subnormals), broadcast of rank over three.

Autograd part (autograd.vtra, level six): forward mode dual number ops, central difference gradcheck, eval mode flag (doc sections 2.1, 3.2, 3.3). Still blocked: reverse mode tape, `torch.func` transforms, `$fw` `$eval` directives. Rigorous tests to add: dual ops against finite differences over a sweep.

## layers (parts `layers`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 parameter model, errors | subset | band constants; `$param` containers blocked |
| 1 linear, conv, pool, norm layers | subset | parameter counts and output sizes; forward passes blocked (tensor type, generics not wired) |
| 2 recurrent, attention, embeddings, dropout | subset | deterministic dropout keep bit; the rest blocked (float gate) |
| 3 activations, losses, init, regularizers | subset | float64 exp, log, sigmoid, tanh, relu, leaky relu, softplus, softmax, mse, mae, bce, cross entropy (scalar and slice forms); init, regularizers, float32 and tensor forms blocked |

## optimizers (parts `optimizers`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 torch.optim, lr_scheduler, swa | subset | integer schedules; float64 cosine annealing, SGD momentum with weight decay, Adam and AdamW steps over slices; ReduceLROnPlateau, Lion, swa blocked |
| 2 keras optimizers, schedules, callbacks, metrics | blocked | closures, floats |
| 3 reference | informative | |

## precision and distributions (parts `precision_core`, `precision_distributions`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 data utilities | subset | covered by dataloader_tensordata; tf.data closures blocked |
| 2 amp loss scaling and autocast | subset | integer scale logic plus float autocast round trip, inf check (dist.vtra); the checkpoint recompute needs a closure per segment and is not built |
| 2 activation checkpointing | subset | segment bounds only; recompute needs closures |
| 2 distributions | subset | normal, bernoulli, uniform, exponential, categorical: sample, log_prob, entropy, KL of normals (dist.vtra); no multivariate, beta, gamma, dirichlet |
| 3 errors and extended surface | subset | band constants only |

## distributed (parts `distributed_collectives`, `distributed_core`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 process group model, errors | subset | rank and world checks, band constants |
| 1 DDP, FSDP, TP, PP, tf.distribute | subset | chunk, ring, tensor parallel and pipeline arithmetic plus in process float64 collectives (coll.vtra); transports and overlap blocked (sockets, threads) |
| 2 graph capture, compile, XLA, deployment | blocked | tracing and codegen need closures and floats |
| 3 parity map and examples | informative | |

## domains (parts `domains_core`, `domains_floats`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 vision ops | subset | boxes, nms, output sizes, resize nearest and bilinear, roi_align, gray, hsv, normalize (floats.vtra); no models, no other interpolation modes |
| 2 text | subset | id table lookup; tokenizer training and TextVectorization blocked (strings and maps) |
| 2 audio | subset | Hann, DFT power spectrogram, mel filterbank, linear resample; no fast transform, no sinc resample, no MFCC |
| 2 DlTrainer | blocked | closures and state machine directive |

## layered inference (parts `layered_inference`)

Rigorous tests still to write: ring state machine over all transitions, KV tier and size tables, crc32c against reference vectors.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 motivation, 2 bootstrap and topology directives | blocked | `$vmem`, `$pu`, `$store`, `$tc` directives |
| 3 shard manifest and succinct store | subset | layer byte sizes, budget check, crc32c; shard packing (`alm_split_checkpoint`) and verified streaming (`alm_stream_layer`) built; store IO not built; authenticated shard decryption is `alm_decrypt_shard` of the module shard_crypto (needs the crypto root) |
| 4 vmem ring arena | subset | slot table with epochs; HugePage memory blocked |
| 5 compression and fused dequant gemm | subset | sizes only; kernels blocked (GPU) |
| 6 streaming pipeline | blocked | `$pl` `$ppl` directives, DMA |
| 7 model zoo and MoE | subset | arch range check, expert check; model classes blocked |
| 8 tiered KV cache | subset | page and byte math, tier choice, tail crop rule |
| 9 layer wise training | subset | `alm_train_layerwise`: checkpointed backward schedule; the layer kernels themselves are not built |
| 10 swarm | subset | `alm_swarm_dispatch`: capacity proportional layer split; transport is not built |
| 11 state machine, errors, exports | subset | table state machine, error band; `$export` surface blocked |
| 12 examples and tests | blocked | need hardware |

## paged serving (parts `paged_serving_core`, `paged_serving_floats`)

Rigorous tests still to write: block manager under random alloc, share, cow, free sequences; top-p and min-p against reference tables; scheduler budget edge cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 parity matrix, bootstrap | blocked | directives |
| 2 engine, SamplingParams, AsyncEngineArgs, multimodal | subset | parameter validation; `vll_engine_step` (continuous batching with preemption), `vll_multimodal_preprocess` (placeholder expansion); async engine and image encoders not built |
| 3 dispatch, batching, PagedAttention, prefix routing, multi-LoRA | subset | block manager with copy on write, scheduler budget, prefix match; load balancers not built; multi-LoRA registry and delta (`vll_lora_load`, `vll_lora_delta`) built |
| 4 decoding, logits processors, speculative | subset | temperature, top-k, top-p, min-p, repetition penalty, sample, acceptance; grammar constrained masks (`vll_grammar_compile`, `vll_grammar_step`, `vll_grammar_mask`: regular patterns of atoms); eval graph and metrics blocked |
| 5 token selection modules | subset | greedy and nucleus pieces; beam, contrastive and others blocked |
| 6 and later: disaggregated pool, mactf rollout | subset | `vll_disagg_handoff` (block copy with checksum), `vll_mactf_rollout` (kappa softmax peer sampling); network transport not built |
| 11 state machine, errors, exports | subset | table state machine, error band; `$export` blocked |

## training (parts `training_core`, `training_floats`)

Rigorous tests still to write: scheduler tables against the reference, ISA program traces, GAE and discounted returns known answers, weight projection edge cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations and error band | done | all codes 6400..6462 |
| 1 package manifest | blocked | `$pkg` directive |
| 2.1 UniversalTrainer, callbacks | subset | `trn_universal_step` (AdamW with clipping and ema), `trn_fit` (minibatch linear and logistic models); callbacks and generic models need closures |
| 2.2 optimizers and 13 schedulers, RL helpers | subset | four mactf factors, clip, EMA, GAE, returns; optimizers live in deep_learning; Muon Sophia Lamb Lion blocked |
| 2.3 73 algorithms | subset | registry range check only |
| 2.4 loss pipeline, 2.5 constraint engine | subset | `trn_loss_pipeline` (weighted loss graph), `trn_constraint_project` (box, non negative, simplex, L2 ball, sum zero); Mermaid text input and the 23 constraint kinds are not built |
| 2.6 continual and HPO | subset | `trn_hpo_search` (grid over learning rates); continual learning not built |
| 3.1 to 3.3 train blocks, config, pipeline | blocked | directives |
| 3.4 training ISA | subset | word codec, opcode table, subset interpreter, vbin check |
| 4 modality trainers, LoRA, kernels | subset | `trn_lora_apply` (merge of a low rank delta), quantization conflict checks; modality trainers not built |
| 5 classical estimators | blocked | see ml_* modules |
| 6 mactf trainer, optimizer, watchdog | subset | guards, peer spec, signal source, weight projection |
| 7 coopetition | subset | kappa softmax, entropy, compliance floor |
| 8 distillation | subset | `trn_distill` (temperature scaled KL plus cross entropy with gradient), `trn_mactf_train` (kappa softmax weights projected on the capped simplex); InfoNCE contrastive co-distillation not built |
| 9 RL families | subset | discounted return, GAE; `trn_rl_rollout` (GAE with PPO clipped loss); DPO and other families not built |

## quantization (parts `quantization_core`, `quantization_floats`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 namespaces, dtypes, bit packing | subset | int8 and int4 codes, nibble packing, fp8 e4m3 e5m2, fp4, nf4 code books (floats.vtra) |
| 2 core primitives | subset | symmetric row scale in integers; asymmetric, per channel, min max and moving average observers in floats; no histogram or entropy calibration |
| 3 torchao, PT2E | blocked | graph capture |
| 4 bnb, awq, gptq, exl2, gguf, hqq, autoround | blocked | floats, linear algebra |
| 5 peft, optimum, enterprise toolkits | blocked | external toolchains |

## model format (parts `model_format_core`, `model_format_tensor`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 64 byte header, security model | subset | header write and read with CRC32C, magic table, alignment checks; payload SHA-256 prefix and signing blocked (crypto composition not built) |
| 2 per-format storage (safetensors, GGUF, ONNX, checkpoints and the rest) | subset | float tensor payload packing and `mdl_save` and `mdl_load` with payload crc (tensor.vtra); format specific headers (JSON, protobuf) not built |
| 3 `$std::model` API, serialize state machine | blocked | async, classes, directives; `mdl_save` and `mdl_load` exist for tensor payloads |
| 4 errors | subset | five of the band 8870 .. 8889 members |

## pipeline utilities (parts `pipeline_utilities`)

Rigorous tests still to write: topological sort on random DAGs against an oracle, flag allocation overlap sweeps, mermaid forms with labels.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations and error band | done | all codes |
| 1 package manifest | blocked | `$pkg` directive |
| 2 native `$pl` `$ppl` `$sig` containers | blocked | pipeline directives; lifecycle table in `plu_lifecycle_next` |
| 3 pipeline models, bridge, mermaid parser | subset | topo sort, single letter mermaid edges, binding table check; bridge not built |
| 4 permissions and MoE | subset | access matrix, trust, router check |
| 5 planes, 6 vpu_runtime, 7 subsystems | subset | `plu_vpu_run` runs a program through `trn_run`; VPU hosts blocked |
| 8 lifecycle state machines | subset | table form |
| 9 translated utility modules (89) | blocked | classes, files, vpu hosts; `plu_save_pretrain`, `plu_load_pretrain`, `plu_migrate_pipeline`, `plu_lift_to_ppl` built over node tables |

## Value container mapping
The unified value container is the storage format (docs/conventions/unified-value-container-format.md section 15); in memory values and the existing byte formats are unchanged. Part `model_format_container`.

| Stored form | Domain and subtype | What remains |
| :--- | :--- | :--- |
| model format checkpoint image (VTRA_CKP, also any other magic) | image wrap: text schema, uint version, text kind, byte run, SHA-256 address | see note |

Not done: optimizer state and checkpoint as a map struct of tensors (tier two); the image is wrapped opaque, tensors are not split into tensor segments.
