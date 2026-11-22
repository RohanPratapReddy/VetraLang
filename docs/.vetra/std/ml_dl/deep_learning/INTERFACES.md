# deep_learning: interfaces

## tensors (parts `tensors_autograd`, `tensors_core`, `tensors_float_ops`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6001..6099). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

dlc_numel, dlc_strides, dlc_ravel, dlc_broadcast, dlc_dtype_size, dlc_dtype_is_float, dlc_grad_exclusive, dlc_tape_node, dlc_backward (scalar tape reverse mode, tensors/reverse.vtra).

Float part `floatops` (language level 6): bit casts, small float codes (f16 bf16 fp8), elementwise and broadcast ops, matmul, reductions, series sin and cos (see the header of floatops.vtra). Reverse mode: dlc_tape_node and dlc_backward (reverse.vtra, scalar tape). Training pipelines: trn_loss_pipeline, trn_constraint_project, trn_distill, trn_lora_apply, trn_rl_rollout, trn_universal_step, trn_fit, trn_hpo_search, trn_mactf_train (pipelines.vtra). Serving: vll_engine_step, vll_grammar_*, vll_lora_load, vll_lora_delta, vll_disagg_handoff, vll_multimodal_preprocess, vll_mactf_rollout (engine.vtra). Layer streaming: alm_split_checkpoint, alm_stream_layer, alm_train_layerwise, alm_swarm_dispatch. Pipeline utilities: plu_lift_to_ppl, plu_migrate_pipeline, plu_save_pretrain, plu_load_pretrain, plu_vpu_run.

## layers (parts `layers`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6270..6329). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are float64 (level six, `$lang: 6`).

lay_linear_params, lay_conv_params, lay_conv_out, lay_same_pad, lay_relu_q16, lay_relu6_q16, lay_hard_sigmoid_q16, lay_dropout_keep, lay_exp, lay_log, lay_sigmoid, lay_tanh, lay_relu, lay_leaky_relu, lay_softplus, lay_softmax, lay_mse, lay_mae, lay_bce, lay_cross_entropy (float64).

## optimizers (parts `optimizers`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6330..6369). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are float64 (level six, `$lang: 6`).

opt_pow_q16, opt_step_lr, opt_multistep_lr, opt_linear_warmup, opt_poly_lr, opt_one_cycle, opt_bias_correction_q16, opt_cos, opt_cosine_lr, opt_sgd_step, opt_adam_step (float64).

## precision and distributions (parts `precision_core`, `precision_distributions`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6370..6399). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

amp_scaler_init, amp_scale_update, amp_unscale_q16, amp_ckpt_segments, amp_dist_valid_probs, amp_autocast_f16 replaced by real functions (level six, float64).

Float part `dist` (language level 6): autocast round trips, inf checks, splitmix64 sampling, log_prob and entropy of normal, bernoulli, uniform, exponential, categorical (imports deep_learning and deep_learning, so importers compile at level six).

## distributed (parts `distributed_collectives`, `distributed_core`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6200..6239). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

dist_group_check, dist_chunk_bounds, dist_ring_send_peer/recv_peer/chunk, dist_tp_shard, dist_pp_stage, dist_all_reduce replaced by real functions (level six, float64).

Float part `coll` (language level 6): in process ring all_reduce, broadcast, reduce, all_gather, ddp average over float64 rank buffers.

## domains (parts `domains_core`, `domains_floats`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 6240..6269). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

vis_box_area, vis_iou_q16, vis_out_size, vis_nms_keep, vis_vocab_lookup, vis_resize replaced by real functions (level six, float64).

Float part `floats` (language level 6): resize nearest and bilinear, roi_align, color (gray, hsv, normalize, adjust), Hann window, DFT power spectrogram, mel filterbank, linear resample (imports deep_learning and deep_learning).

## layered inference (parts `layered_inference`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is `int64` (0 success, else band number 6160..6199). Function list is the header comment of `core.vtra` (prefix `alm_`; ring slot table is two `uint64` slices: state and epoch).

## paged serving (parts `paged_serving_core`, `paged_serving_floats`)

Facade `vpi.vtra`, parts `core` (integer: block manager, scheduler, state table, errors 9660..9699) and `floats` (float64 sampling). Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is `int64`. Function lists are the header comments of the parts (prefix `vll_`; the KV pool is a `uint64` slice of reference counts). Float parts reuse `deep_learning` (`lay_exp`).

## training (parts `training_core`, `training_floats`)

Facade `vpi.vtra`, parts `core` (integer codec and checks, errors 6400..6499) and `floats` (float64). Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is `int64` (0 success, else band number). Function lists are the header comments of the parts (prefix `trn_`). Float parts reuse `deep_learning` (`lay_exp`, `lay_log`).

## quantization (parts `quantization_core`, `quantization_floats`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 9640..9659). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

qnt_abs, qnt_max_abs, qnt_scale_q16, qnt_quantize, qnt_dequantize, qnt_quantize_row, qnt_pack_int4, qnt_unpack_int4, qnt_nf4_quantize replaced by real functions (level six, float64).

Float part `floats` (language level 6): asymmetric and per channel affine codes, observers, fp8 fp4 nf4 code books (imports deep_learning).

## model format (parts `model_format_core`, `model_format_tensor`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is an `int64` (0 success, else the band number 8870..8889). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are in the float parts (level six).

mdl_crc32c, mdl_magic_id, mdl_header_write, mdl_header_read, mdl_compress_of, mdl_aead_of, mdl_ecc_of, mdl_sharded_of, mdl_save replaced by real functions (level six, float64).

Float part `tensor` (language level 6): float tensor payloads (f32 f16 bf16 f64 fp8), mdl_save and mdl_load with payload crc (imports deep_learning).

## pipeline utilities (parts `pipeline_utilities`)

Import `$import: $sm::deep_learning::base;` (compile with `--root sm=<vetra>/std/ml_dl`). Status is `int64` (0 success, else band number 6130..6199). Function list is the header comment of `core.vtra` (prefix `plu_`; graphs are edge arrays of node indices).

Value container mapping (part `model_format_container`; status `int64`, 0 or an ERR_VALUE_CONTAINER_* code; import `$sc::value_container::base` needs `--root cr=<std/crypto>` at build):
* `mdl_to_container`, `mdl_from_container`: model format checkpoint image (VTRA_CKP, also any other magic) (image wrap: text schema, uint version, text kind, byte run, SHA-256 address)
