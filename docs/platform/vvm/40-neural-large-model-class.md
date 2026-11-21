# VVM COMPRESSION ENGINE: NEURAL CODEC, LARGE MODEL CLASS (UP TO 10 BILLION PARAMETERS)

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md); extends [`19-compression-llm-weights-kv-and-neural-codec.md`](19-compression-llm-weights-kv-and-neural-codec.md) Sections 7, 8 and 10 to 14 (add-only, see its Section 17). Frames and shared codecs: [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md); determinism and error bands: [`22-compression-determinism-errors-performance-and-tests.md`](22-compression-determinism-errors-performance-and-tests.md); backend model: [`30-unified-compute-and-memory-backend-targets.md`](30-unified-compute-and-memory-backend-targets.md); tiers: [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Sections 1.3, 4.5, 15; compressed store note: [`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md); build plan row `neural_model_class`: [`../../engines/compress-sources-build-plan.md`](../../engines/compress-sources-build-plan.md).
- **NOTE (status)**: **DESIGN ONLY** (phase one, owner decision of 2026-11-21 on the ledger package `neural_model_class`). Nothing in this document is built. Every speed and ratio is an ESTIMATE unless it says COMPUTED (exact arithmetic on stated shapes); nothing was measured on a model. Numeric constants marked ORACLE were produced by a throwaway arbitrary precision script and are reproducible by the generator rule stated next to them.
- **NOTE (owner decision, authoritative)**: DCVBF is mostly text and Vetra carries much documentation; all of it must be compressed LOSSLESSLY whenever a user transfers data. The neural codec therefore accepts, besides its small integer predictor (dimension at most `32`, the default and fast class, unchanged), a **large class of up to 10 billion parameters in BF16 (about 20 GB of weights)**. The large weights are never pushed to git (they live where the owner puts them); the owner trains on a GPU machine. The Python side lives in `.dmp/.compress/.build` (Section 22) and is not referenced from `vetra/` or `docs/` beyond that contract.
- **NOTE (one idea)**: the whole design rests on one rule: **the normative numerics are integer only**. Weights are BF16 bit patterns that are decoded by integer operations into exact integers; every dot product is an exact integer sum (integer addition is associative, so no order, thread count, batch size, device or compiler can change a bit); every non-linear function is a defined integer function over a table that is data bound by the model identity. Encoder and decoder agree on every host because there is no floating point rounding anywhere on the path. Section 8 states the rules and Section 14 the proof sketch and conformance plan.

## Table of Contents

1. [Scope, Classes, Honest Numbers](#1-scope-classes-honest-numbers)
2. [Model-Class Descriptor (byte layout)](#2-model-class-descriptor-byte-layout)
3. [Layer Program and Variants (dense, GQA, window, latent KV, delta rule, MoE, tied pools)](#3-layer-program-and-variants)
4. [Weight Image Format](#4-weight-image-format)
5. [Identity: `model_id`, Chunk Hashes, Verification Modes](#5-identity-model_id-chunk-hashes-verification-modes)
6. [Mount, Zero-Copy and Streaming, Larger Than RAM](#6-mount-zero-copy-and-streaming-larger-than-ram)
7. [Tokenizer and Byte-Level Fallback](#7-tokenizer-and-byte-level-fallback)
8. [Exact Integer Numerics (normative)](#8-exact-integer-numerics-normative)
9. [Layer Kernels (normative)](#9-layer-kernels-normative)
10. [KV Cache, Recurrent State, Primers](#10-kv-cache-recurrent-state-primers)
11. [Head, Integer CDF and the Arithmetic Coder](#11-head-integer-cdf-and-the-arithmetic-coder)
12. [Frame, Blocks, Seek and Check Records](#12-frame-blocks-seek-and-check-records)
13. [Per-Transfer Modes and Throughput](#13-per-transfer-modes-and-throughput)
14. [Cross-Device Determinism: Proof Sketch and Conformance Plan](#14-cross-device-determinism-proof-sketch-and-conformance-plan)
15. [Backends: CPU, GPU, Accelerators](#15-backends-cpu-gpu-accelerators)
16. [Security](#16-security)
17. [Error Codes](#17-error-codes)
18. [API](#18-api)
19. [Test Plan](#19-test-plan)
20. [Work Packages for the Build Phase](#20-work-packages-for-the-build-phase)
21. [Python Side Contract (`.dmp/.compress/.build`)](#21-python-side-contract)
22. [Ledger Coverage of the 49 `neural_model_class` Rows](#22-ledger-coverage)
23. [Pending Items and Cross-Links](#23-pending-items-and-cross-links)

---

# 1. Scope, Classes, Honest Numbers

| Item | Statement |
| :--- | :--- |
| purpose | lossless compression of transfer payloads (text, documentation, source, DCVBF recovery text, JSON, markdown, logs) with a language model as the probability model of an arithmetic coder ([19](19-compression-llm-weights-kv-and-neural-codec.md) Sections 10, 11) |
| classes | `class_small`: the existing integer predictor (`compression/base/neural/transformer.vtra`, blob magic `0x57465456`, dimension at most `32`, codec `38`, unchanged and still the default). `class_large`: this document; **new codec id `39` hex, name `neural_ac_large`** (the id is in the reserved range `39 .. 7F` of [17](17-compression-codec-catalog-and-frame-formats.md) Section 3; the registry row is added at the hookup step; **PENDING owner confirmation of the id**) |
| size range of `class_large` | `1` million to `10,000,000,000` parameters (hard cap `nl_max_params`), image at most `2^35` bytes (`32 GiB`); the format is one format for every size (a `100` million parameter model that runs at useful speed uses the same image, mount and kernels) |
| dtypes | BF16 (default, the owner's `~20 GB`), IEEE half, single (exact window rule of Section 8.2), two 8-bit micro floats, the 4-bit micro float, and the group quantized forms `quant_eight` and `quant_four` of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 2 (weights that were **defined** to be those values; see 8.2). A quantized image is a different model with a different `model_id`, never a transformation of another image |
| lossless contract | the codec is lossless for every byte string: any byte value is representable through the byte-level fallback (Section 7); `decode(encode(x)) == x` is verified per block with a `crc32c` of the raw block; there is no lossy mode |
| determinism contract | bit-exact between any two conforming implementations on any device (Sections 8 and 14); no hardware floating point on the normative path |
| not in scope | training; sampling; speculative decoding (impossible: the decoder needs exact probabilities of the next token before it knows the token); lossy image or audio tokenizers (rule of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 14); reading the network or files from the engine (callers pass buffers or mount handles) |

**Reference shapes** (COMPUTED; used throughout as the sizing examples):

| Name | Shape | Parameters | BF16 bytes |
| :--- | :--- | --: | --: |
| `dense_reference` | `40` layers, hidden `4096`, `32` heads, `8` KV heads, head dim `128`, FFN `12288` (gated), vocabulary `151936`, tied embedding | `8,340,180,992` (embedding `622,329,856`, one layer `192,946,176`: attention `41,943,040`, FFN `150,994,944`, two norms `8192`; final norm `4096`) | `16,680,361,984` (`15.53 GiB`); one layer `385,892,352` |
| `moe_reference` | `27` layers, hidden `3072`, `24` heads, `8` KV heads, head dim `128`, `16` routed experts plus `1` shared (expert FFN `2048`, gated), top `2`, vocabulary `151936`, tied embedding | total `9,811,055,616`; **active per token** `2,676,544,512` (attention `25,165,824` plus `3 * 18,874,368` expert parameters plus router `49,152` plus norms `6,144` per layer, times `27`, plus embedding head `466,750,464`) | total `19,622,111,232` (`18.27 GiB`); active `5,353,089,024`; one expert `37,748,736` |
| `small_reference` | the existing class: dimension `32`, window `32` | `~10` thousand | `~10` KiB |

**Honest speed summary** (details and derivation in Section 13; all ESTIMATE): one forward pass costs one multiply-add per parameter that is touched. `dense_reference`: `8.34` billion per token. On a `16` core CPU the exact integer kernel is compute bound near `0.5` s per token, about `2` tokens per second, about **`8` bytes per second** of text (text averages `~4` bytes per token); the memory floor alone (`16.7 GB` per token at `~80 GB/s`) is `0.21` s. A `1` MB document therefore needs on the order of `35` hours on that CPU: **the large class is not a CPU transfer codec for 10 B models**; it is for GPU hosts, for background batch compression of documentation sets, and for models far smaller than 10 B on CPUs. A GPU with an exact 8-bit multiply path may reach tens of KB/s (ESTIMATE). Throughput comes from lockstep batching of many independent blocks, never from speculation.

# 2. Model-Class Descriptor (byte layout)

Section kind `1` of the weight image (Section 4). Fixed `512` bytes, little endian, all reserved bytes zero (a non zero reserved byte is `ERR_NL_BAD_IMAGE`). The mount validates every field (ranges below) before any size computation; every product is checked in `u64` against `2^48`.

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 4 | `desc_magic` | `0x44434D56` (bytes `56 4D 43 44`, "VMCD") |
| 4 | 2 | `desc_version` | `1` |
| 6 | 2 | `desc_len` | `512` |
| 8 | 1 | `arch_kind` | `1` dense decoder, `2` mixture of experts decoder, `3` hybrid (delta rule plus attention layers), `4` hybrid with mixture of experts; informative, the layer program (Section 3) is authoritative |
| 9 | 1 | `weight_dtype` | default dtype of the data tensors: `1` brain_float (BF16), `2` half_float (IEEE binary16), `3` single_float, `4` micro_float_a (`e4m3`), `5` micro_float_b (`e5m2`), `6` micro_float_four (`e2m1`), `7` group_q_eight, `8` group_q_four; a tensor record may override (mixed images are allowed: norms and router in BF16, experts in `group_q_four`) |
| 10 | 1 | `norm_kind` | `1` rms norm, `2` rms norm with unit offset (`gain = 1 + g`), `3` layer norm (mean subtracted, no bias unless the tensor exists) |
| 11 | 1 | `ffn_act` | `1` silu gated, `2` relu squared (not gated), `3` hardswish gated (Section 9.6) |
| 12 | 4 | `layer_count` | `1 .. 512` |
| 16 | 4 | `hidden_dim` | `16 .. 32768`, multiple of `16` |
| 20 | 4 | `vocab_size` | `257 .. 2^24` |
| 24 | 4 | `max_positions` | `64 .. 65536`; rope table length and the largest `primer + block` token count |
| 28 | 4 | `ffn_dim` | dense FFN width (`0` when every layer overrides) |
| 32 | 4 | `head_count` | `1 .. 512` |
| 36 | 4 | `kv_head_count` | divides `head_count` |
| 40 | 4 | `head_dim` | even, `8 .. 512` |
| 44 | 4 | `rope_dim` | even, at most `head_dim` (partial rotary); `0` with `rope_kind 0` |
| 48 | 4 | `attn_window` | default sliding window in tokens (`0` full attention) |
| 52 | 4 | `attn_sinks` | sink tokens kept in every window |
| 56 | 1 | `rope_kind` | `0` none (NoPE layers), `1` half split pairs (`i`, `i + rope_dim/2`), `2` interleaved pairs (`2i`, `2i + 1`) |
| 57 | 1 | `qk_norm` | `0` none, `1` per head rms norm of q and k before rope (the Qwen style `q_norm`, `k_norm`) |
| 58 | 1 | `tie_embeddings` | `1`: one tensor with roles `embed` and `head` |
| 59 | 1 | `kv_format` | `1` int16 block floating point per (token, head) (default), `2` int8 groups along the head dimension (Section 10.1) |
| 60 | 4 | `rope_theta_num` | informative (`theta = num * 10^exp`); the table is authoritative |
| 64 | 1 | `rope_theta_exp` | `i8` |
| 65 | 1 | `kv_group_log` | for `kv_format 2`: group size `1 << kv_group_log`, `3 .. 7` |
| 66 | 1 | `math_profile_id` | `1` = the standard tables of Section 8.6 |
| 67 | 1 | `total_bits` | default coder total, `24 .. 30` (default `28`) |
| 68 | 4 | `expert_count` | routed experts (`0` when none) |
| 72 | 4 | `experts_active` | top `k` of the router |
| 76 | 4 | `shared_expert_count` | always-on experts |
| 80 | 4 | `expert_ffn_dim` | width of one routed or shared expert |
| 84 | 4 | `kda_heads` | delta rule heads (`0` when none) |
| 88 | 4 | `kda_key_dim` | `dk`, at most `256` |
| 92 | 4 | `kda_value_dim` | `dv`, at most `256` |
| 96 | 1 | `kda_conv_width` | short causal convolution width `W` (`0` none, else `2 .. 8`) |
| 97 | 1 | `state_frac_bits` | fractional bits `SF` of the recurrent state, `24 .. 40` |
| 98 | 1 | `act_frac_bits` | fractional bits `FR` of the activation fixed point, `16 .. 30` (default `24`) |
| 99 | 1 | `logit_frac_bits` | `L`, `8 .. 24` (default `16`; the analogue of `snap_bits`) |
| 100 | 1 | `weight_window_lo` | `wlo`, `8 .. 48` (default `32`) |
| 101 | 1 | `weight_window_hi` | `whi`, `1 .. 16` (default `8`) |
| 102 | 2 | reserved | `0` |
| 104 | 8 | `param_count` | declared total parameters, at most `10,000,000,000`; must equal the element sum of the parameter tensors (checked) |
| 112 | 8 | `active_param_count` | parameters touched per token (informative, used by the cost estimate; equal to `param_count` for dense) |
| 120 | 4 | `norm_eps_num` | `eps = num * 10^exp` |
| 124 | 1 | `norm_eps_exp` | `i8` |
| 125 | 3 | reserved | `0` |
| 128 | 8 | `attn_scale_q` | the attention scale times `2^60`, written by the exporter (`round(2^60 / sqrt(head_dim))` for the standard scale); the engine never computes a square root of a non perfect square at run time |
| 136 | 4 | `tokenizer_id` | the frame's `tokenizer_id` |
| 140 | 4 | `tokenizer_kind` | `0` byte (vocabulary is exactly `256` byte tokens plus optional specials), `1` byte level BPE vocabulary (Section 7) |
| 144 | 32 | `tokenizer_hash` | SHA-256 of the vocabulary section bytes (Section 7.1) |
| 176 | 32 | `math_tables_digest` | SHA-256 of the math tables section (Section 8.6) |
| 208 | 4 | `bos_id` | `0xFFFFFFFF` when the model has none |
| 212 | 4 | `head_slice_count` | slices of the vocabulary (Section 11.1); `0` none |
| 216 | 4 | `primer_count` | primers in the image (Section 10.4) |
| 220 | 4 | `layer_table_len` | `32 * layer_count` |
| 224 | 64 | `model_name` | ASCII, informative, NUL padded |
| 288 | 216 | reserved | `0` |
| 504 | 4 | reserved | `0` |
| 508 | 4 | `desc_crc32c` | over bytes `0 .. 507` |

Derived constants the mount computes and checks: `q_width = head_count * head_dim`, `kv_width = kv_head_count * head_dim`, `wf = wlo + 7` (weight fraction bits, Section 8.2), `bucket_count = wlo + whi + 1`; `FR + 40 <= 63`; `head_dim * head_count` and `hidden_dim * vocab_size` below `2^40`. `tie_embeddings = 1` requires one tensor with both roles; a tied factorized embedding (cs:236) is expressed by role `embed_factor` plus `embed_project` (Section 3.4) with `tie_embeddings = 1` still meaning that the head reuses the embedding factors.

# 3. Layer Program and Variants

The descriptor holds the class shape; the **layer table** (section kind `9`, `layer_table_len` bytes, `32` bytes per layer, in layer order) holds each layer's program, so any hybrid pattern of the sources is data, never code.

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 2 | `layer_index` (must equal the position) |
| 2 | 1 | `mixer_kind` (Section 3.1) |
| 3 | 1 | `ffn_kind` (Section 3.2) |
| 4 | 4 | `window` (`0` = the descriptor default; only for window mixers) |
| 8 | 2 | `pool_group` (`0xFFFF` none): layers with the same group share the tied expert pool of Section 3.3 |
| 10 | 1 | `rope_on` (`0` or `1`; a NoPE layer in a hybrid) |
| 11 | 1 | `gate_kind` (MoE gates: `0` softmax of the selected logits, `1` sigmoid normalized with selection bias, `2` sigmoid raw; Section 9.7) |
| 12 | 4 | `expert_count_override` (`0` = descriptor) |
| 16 | 4 | `ffn_dim_override` (`0` = descriptor) |
| 20 | 4 | `kv_share_from` (layer index whose KV cache this layer reads, `0xFFFFFFFF` none; the YOCO form of cs:281) |
| 24 | 8 | reserved `0` |

## 3.1 Mixers (`mixer_kind`)

| Id | Name | Computation | Cache per layer | Tensors (roles, Section 4.3) |
| --: | :--- | :--- | :--- | :--- |
| 1 | `gqa_full` | grouped query attention over all positions | KV, grows | `wq wk wv wo` (or `fused_qkv`), optional `q_norm k_norm` |
| 2 | `gqa_window` | same, restricted to the last `window` positions plus `attn_sinks` sink positions (sliding window attention, SWA) | KV ring of `window + sinks` | same |
| 3 | `latent_kv` | sliding window multi-head latent attention (cs:283): keys and values are reconstructed from a latent vector of dimension `latent_dim` per token (the latent is the cache); decoupled rope part of dimension `rope_dim` carried separately; absorbed projections are exporter layouts (`layout_kind 4`) | latent ring (`latent_dim + rope_dim` per token) | `latent_down latent_up_k latent_up_v rope_k wq wo` |
| 4 | `delta_channel` | Kimi delta attention (KDA, cs:063 to 066, 261 to 265, 270 to 272): channel-wise forget gate | state `S[kda_heads][dk][dv]` plus conv state of `W - 1` tokens; no KV | Section 3.1.1 |
| 5 | `delta_scalar` | gated delta net: the same recurrence with a scalar (per head) forget gate | same | same with `kda_decay` of shape `[heads]` |
| 6 | `gqa_gated` | grouped query attention whose output is multiplied by a sigmoid gate computed from the input (Qwen3-Next style gated attention, cs:262) | KV | `wq wk wv wo attn_out_gate` |
| 7 | `none` | the layer has no mixer (FFN only) | none | none |

### 3.1.1 The delta rule step (cs:063 to 066, 264, 265)

Per head, per token, with `q, k` L2 normalized: `S_t = (I - beta k k^T) Diag(alpha) S_{t-1} + beta k v^T` and `o_t = S_t^T q_t`; **the query never writes the state**. The three steps of cs:065 are forget (`Diag(alpha) S`), erase (`- beta k (k^T Diag(alpha) S)`, the Householder style correction) and write (`+ beta k v^T`, rank one). Shapes (cs:066): `S[H][dk][dv]`, `q, k [H][dk]`, `v [H][dv]`, `alpha [H][dk]` (channel wise, `[H]` for `delta_scalar`), `beta [H][1]`, `o [H][dv]`. Projections `W_q, W_k, W_v, W_beta, W_alpha` (cs:064; `W_alpha` may be low rank: `kda_alpha_down`, `kda_alpha_up`), depthwise causal convolution of width `W` with silu on the q, k and v projections (cs:266, 272), per head output rms norm with output gate (`kda_o_norm`, `kda_out_gate`), output projection. The integer form is Section 9.8. Operation mapping of cs:265 (modify, delete, create, read; no append and no copy) is informative: it is why the state is bounded and a long context costs no cache growth.

## 3.2 Feed forward (`ffn_kind`)

| Id | Name | Computation | Tensors |
| --: | :--- | :--- | :--- |
| 1 | `dense_glu` | `down( act(gate x) * (up x) )` (`ffn_act` 1 or 3) | `ffn_gate ffn_up ffn_down` or `fused_gate_up`, `ffn_down` |
| 2 | `dense_plain` | `down( act(up x) )` (`ffn_act` 2 relu squared) | `ffn_up ffn_down` |
| 3 | `moe_routed` | router, top `k`, gated experts plus shared experts, Section 9.7 | `router`, per expert `expert_gate expert_up expert_down` (or fused), shared experts, optional `router_bias` |
| 4 | `moe_tied_pool` | as 3 but the expert tensors are **shared across the layers of one `pool_group`** (cross layer expert tying, group `g`, cs:228, 229): the tensor records have `layer = 0xFFFF` and `pool_group = id`; per layer only `router` and norms are private; optional low rank deltas per layer (`expert_delta_a`, `expert_delta_b`: `W_base + A_i B_i`, cs:231) | pool tensors, `router`, optional deltas |
| 5 | `virtual_expert_grid` | bipartite combinatorial sharing (cs:278, 279): `Q` up matrices and `R` down matrices give `P = Q * R` virtual experts, virtual expert `(i, j)` = `down_j( act( up_i x ) * scale_ij + shift_ij )` with the diagonal scale and shift between activation and down projection; the router selects `(i, j)` pairs | `grid_up` (`Q` matrices), `grid_down` (`R`), `grid_scale`, `grid_shift`, `router` |
| 6 | `diamond_factored` | factored expert (cs:280): stages `D -> 2D -> 4D -> 2D -> D` with transposed factor pairs, per stage rms norm and gain `gamma`, expert tuple uniqueness enforced by the exporter; all stages are plain matrix vector products plus Section 9.3 norms | `diamond_d1 .. diamond_d4`, `diamond_gamma`, `router` |
| 7 | `none` | no FFN | none |

## 3.3 Mixture of experts and tying

The router and the selection are integer and exact (Section 9.7). Expert tensors are stored **per expert as separate tensor records** (so one expert is one contiguous extent: the unit of paging, Section 6.4); a fused layout (`layout_kind 1`) is allowed only for dense layers. Expert weights tied across layers (`moe_tied_pool`) are one set of records referenced by every layer of the group: the pool is mounted once, which is what makes the `413 MB` saving of cs:229 real in the image.

## 3.4 Embedding forms (cs:235, 236, 289, 290, 302)

| Form | Tensors | Rule |
| :--- | :--- | :--- |
| plain | `embed [vocab, hidden]` (role `embed`, also `head` when tied) | logit `i` = dot product of the final normalized hidden state with row `i` |
| factorized | `embed_factor [vocab, emb_dim]`, `embed_project [emb_dim, hidden]` (cs:236: `[524288, 640]` plus `[640, 1280]`) | token embedding = `embed_project^T * row`; the head multiplies the final hidden state by `embed_project` first (a `emb_dim` vector) and then dots with the factor rows |
| grouped nonlinear head (cs:289) | `head_group_reduce` and a baked table `embed_baked` (cs:290, `o2 = hardswish(rms norm(E))` precomputed offline) | `o1 = relu_squared(rms_norm(h))`, grouped bilinear pooling with `G` groups over the `emb_dim` lanes (`G * lane = emb_dim`) of `o1 * baked[i]`, then the group reducer; integer form in Section 11.1.1; `head_kind` is carried by the role set (`head_group_reduce` present) |

Informative rows of the sources that are **not** model-class features: the multimodal vocabulary partition (cs:209, 217, 218), modality embeddings and three dimensional positions (cs:211), the audio and image tokenizers (cs:207, 210), the entropy scaled softmax with a learned `entropy_alpha` (cs:291) and the Viterbi tokenization (cs:240): they are covered in Section 22 by the rule that follows from the lossless contract (text and byte vocabulary slices; the segmentation is encoder policy, Section 7.3; a temperature `entropy_alpha` is expressible only as a fixed integer scale of the logits, `logit_scale_q` role tensor, applied in Section 11.2; the multimodal slices are `head_slice` rows, Section 11.1).

## 3.5 Worked layer programs and descriptor instances (cs:107, 174, 226, 227, 275 to 277)

| Instance | Descriptor and layer table |
| :--- | :--- |
| the Qwen3 `0.6` B example of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 7 (cs:107, 174) | `layer_count 28`, `hidden_dim 1024`, `ffn_dim 3072`, `head_count 16`, `kv_head_count 8`, `head_dim 128`, `rope_dim 128`, `rope_kind 1`, `rope_theta_num 1` `exp 6` (`1e6`), `qk_norm 1`, `norm_kind 1`, `norm_eps 1e-6` (`num 1`, `exp -6`), `ffn_act 1`, `vocab_size 151936`, `tie_embeddings 1`, `param_count 596,057,088` (COMPUTED, [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 7); every layer `(mixer 1, ffn 1)`; `q_width = 2048` differs from the hidden width (the `wq` tensor is `[2048, 1024]`, `wo` is `[1024, 2048]`) |
| macro block of four (cs:226) | layer `4 b + 0 .. 3` = (`delta_channel`, `moe_routed`), (`delta_channel`, `dense_glu`), (`delta_channel`, `moe_routed`), (`gqa_window`, `dense_glu`) |
| `24` layer blueprint (cs:227) | macro block `0` all dense (`ffn_kind 1` in its four layers), macro blocks `1 .. 4` the pattern above (`moe_routed`, with `moe_tied_pool` when cs:228 tying is used: `pool_group = b` for the layers of block `b`, group `g = 4`), macro block `5` as written by the exporter (the source calls it final calibration: a layer table is data, whatever the exporter writes is the program) |
| `28` layers, `21` delta plus `7` window (cs:275, 276) | the interleave `delta_channel` x `3`, `gqa_window` (window `512` or `1024`, `attn_sinks 0`, ring slot `pos & 511`) repeated `7` times; or the parallel branch form (a layer with both a delta and a window mixer) is **not** a layer kind: it is expressed as two consecutive layers whose FFN is `none` for the first (`ffn_kind 7`); uniform alternatives are other tables |
| `32` layers, `D = 1280` (cs:277, 230) | counts (`delta_channel`, dense) `3`, (`delta_channel`, MoE) `21`, (`gqa_window`, dense) `1`, (`gqa_window`, MoE) `7`: `24` delta plus `8` window (`3:1`), `4` dense plus `28` MoE, sum `32` (checked at mount against `layer_count`); `hidden_dim 1280`, `head_count 10`, `head_dim 128` (the source's optimum); delta state `dk = dv = 128` per head, `10` heads: `10 * 16384 * 8 = 1,310,720` bytes per layer as `i64` |

The mount validates that the layer table is consistent with the descriptor (`kda_heads > 0` iff a delta mixer appears, `expert_count > 0` iff an MoE layer appears, `window` set for window mixers); it does not interpret the pattern further.

# 4. Weight Image Format

The image is a flat binary: no parsing at start-up beyond the header, fixed offsets, every data extent aligned, one mapping. It extends the flat layout of the owner's sources (cs:120, 302) and the weight image of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 7 (`store_kind 7`). Little endian everywhere; every offset and length is validated against `total_len` and against overflow before use.

## 4.1 Logical image and shards

The **logical image** is the byte string `[0, total_len)`. It may be stored as one file or as `shard_count` raw slices (`split` style, no per shard header): shard `i` holds bytes `[i * shard_size, min(total_len, (i + 1) * shard_size))`, file names `<base>.<index>` with a decimal index of at least `4` digits (`name.0000`, `name.0001`), `shard_size` a power of two `>= 2^26` (default `2^32`, `4 GiB`, so that a shard can be a single memory mapping on every supported OS). **Rule: no data extent crosses a shard boundary**; the exporter pads to the boundary instead. A tensor larger than a shard is stored as several **part records** with the same name (rows `row_first .. row_first + rows`, parts concatenated in row order). The first shard contains the header; the other shards are found by the base name (the caller supplies a resolver; the engine opens nothing).

## 4.2 Header (`512` bytes at offset `0`)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 4 | `magic` | `0x57434D56` (bytes `56 4D 43 57`, "VMCW") |
| 4 | 2 | `version` | `1` |
| 6 | 2 | `header_len` | `512` |
| 8 | 4 | `flags` | bit0 sharded, bit1 has math tables, bit2 has vocabulary, bit3 sealed data (Section 16.4), bit4 has primers, bit5 chunk index is external (a `.index` file), bits `6 ..` zero |
| 12 | 2 | `section_count` | `1 .. 12` |
| 14 | 2 | reserved | `0` |
| 16 | 8 | `total_len` | logical length of the hashed region |
| 24 | 8 | `shard_size` | `0` when not sharded |
| 32 | 4 | `shard_count` | `1` when not sharded |
| 36 | 4 | reserved | `0` |
| 40 | 1 | `chunk_log` | chunk size `1 << chunk_log`, `16 .. 24` (default `20`, `1 MiB`) |
| 41 | 1 | `hash_alg` | `1` SHA-256 (the only value) |
| 42 | 6 | reserved | `0` |
| 48 | 32 | `model_id_claim` | the producer's `model_id` (Section 5); **not trusted**, compared with the recomputed value |
| 80 | 4 | `tensor_count` | records in the tensor table, at most `2^20` |
| 84 | 4 | `layer_count` | equals the descriptor |
| 88 | 8 | reserved | `0` |
| 96 | 384 | `sections[12]` | `32` bytes each: `kind u16`, `flags u16`, `offset u64`, `length u64`, `crc32c u32` (of the section bytes), reserved `u32` |
| 480 | 4 | `header_crc32c` | over bytes `0 .. 479` |
| 484 | 28 | reserved | `0` |

Section kinds: `1` descriptor (Section 2), `2` tensor table (4.3), `3` math tables (8.6), `4` vocabulary (7.1), `5` data (the tensors; one section may hold many extents), `6` chunk hashes (**outside** the hashed region, 5.2), `7` signature (outside, 5.5), `8` primers (10.4), `9` layer table (Section 3), `10` head slices (11.1), `11` baked tables (cs:290 and exporter extras). Each kind appears at most once except `5`. Sections inside the hashed region start at a multiple of `4096`, do not overlap, and lie inside `total_len`; `6` and `7` lie after `total_len`.

## 4.3 Tensor table (section kind `2`)

`tensor_count` records of `96` bytes, then the **name pool** (concatenated UTF-8 names, snake_case with dots, at most `96` bytes each). The records are sorted by (`layer`, `role`, `expert`, `row_first`) so that a binary search finds any tensor and **one layer is one contiguous extent group** (the unit of streaming, 6.3).

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 4 | `name_off` (into the name pool) |
| 4 | 2 | `name_len` |
| 6 | 2 | `role` (4.4) |
| 8 | 2 | `layer` (`0xFFFF` global or pooled) |
| 10 | 1 | `dtype` (as `weight_dtype`) |
| 11 | 1 | `rank` (`1 .. 4`) |
| 12 | 1 | `layout_kind`: `0` row major `[out][in]` (**the matrix vector convention: `y[o] = sum_i W[o][i] x[i]`**, rows are contiguous), `1` fused q, k, v along rows, `2` gate and up interleaved by row pairs, `3` row panels of `panel_rows` (cs:120: `8` or `16` rows interleaved by column), `4` exporter specific absorbed form (named by the role) |
| 13 | 1 | `tier_hint`: `0` stream, `1` hot (keep resident), `2` pinned (never evict), `3` cold (compressed copy allowed) |
| 14 | 2 | `pool_group` (`0xFFFF` none) |
| 16 | 16 | `dims[4]` (`u32`; unused dims `1`) |
| 32 | 4 | `row_first` |
| 36 | 4 | `rows` (rows stored in this record; the product of the other dims is the row length) |
| 40 | 8 | `data_off` (logical offset, multiple of `64`, `4096` for extents of at least `1 MiB`) |
| 48 | 8 | `data_len` (bytes; must equal the exact size of the dtype and layout) |
| 56 | 1 | `group_log` (group quantized dtypes) |
| 57 | 1 | `scale_dtype` (`1` BF16, `2` half) |
| 58 | 2 | `flags`: bit0 pinned, bit1 expert extent, bit2 stream codec present, bit3 has per tensor crc |
| 60 | 2 | `expert` (expert index inside the layer or pool, `0xFFFF` none) |
| 62 | 1 | `stream_codec` (`0` raw; `1` `chain(byte_shuffle, rans)` lossless cold copy, Section 6.5) |
| 63 | 1 | reserved |
| 64 | 8 | `scale_off` (group scales extent; `0` when none) |
| 72 | 8 | `scale_len` |
| 80 | 4 | `data_crc32c` (when bit3) |
| 84 | 12 | reserved `0` |

**Data size rule** (`data_len`): `rows * row_len * element_bytes` for `1, 2, 3` (`4` bytes single, `2` BF16 and half, `1` for the two 8-bit micro floats, packed `2` per byte for the 4-bit micro float, row padded to a whole byte); group dtypes: `rows * ceil(row_len / g) * (2 + g * bits / 8)` per the planar form of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 3 with scales in the separate `scale` extent (codes only in `data`). Any mismatch is `ERR_NL_BAD_IMAGE`. `param_count` is the sum of `rows * row_len` over the parameter roles (all except the baked tables and rope or math tables), and each parameter is counted once (pool tensors once).

## 4.4 Roles (`role`)

`1 embed`, `2 head`, `3 embed_head` (tied), `4 final_norm`, `5 attn_norm`, `6 ffn_norm`, `7 wq`, `8 wk`, `9 wv`, `10 wo`, `11 fused_qkv`, `12 q_norm`, `13 k_norm`, `14 ffn_gate`, `15 ffn_up`, `16 ffn_down`, `17 fused_gate_up`, `18 router`, `19 router_bias`, `20 expert_gate`, `21 expert_up`, `22 expert_down`, `23 expert_delta_a`, `24 expert_delta_b`, `25 shared_gate`, `26 shared_up`, `27 shared_down`, `28 kda_q`, `29 kda_k`, `30 kda_v`, `31 kda_beta`, `32 kda_alpha`, `33 kda_alpha_down`, `34 kda_alpha_up`, `35 kda_decay_rate` (the baked `exp(A_log)`, Section 9.8), `36 kda_dt_bias`, `37 kda_conv_q`, `38 kda_conv_k`, `39 kda_conv_v`, `40 kda_out_gate`, `41 kda_o_norm`, `42 kda_o_proj`, `43 latent_down`, `44 latent_up_k`, `45 latent_up_v`, `46 rope_k`, `47 attn_out_gate`, `48 embed_factor`, `49 embed_project`, `50 head_group_reduce`, `51 embed_baked`, `52 grid_up`, `53 grid_down`, `54 grid_scale`, `55 grid_shift`, `56 diamond_d1`, `57 diamond_d2`, `58 diamond_d3`, `59 diamond_d4`, `60 diamond_gamma`, `61 logit_scale_q`, `62 bias_q`, `63 bias_k`, `64 bias_v`, `65 bias_o`. Unknown roles are `ERR_NL_UNSUPPORTED_CLASS`. The descriptor, layer table and tensor table must agree: every tensor the layer program needs exists with the exact shape the descriptor implies (`ERR_NL_BAD_IMAGE` otherwise; this is checked at mount, never at first use).

## 4.5 Alignment and size accounting (COMPUTED)

BF16 tensors of the dense reference are multiples of `256` bytes, so with a `4096` aligned data section start every tensor start is `64` aligned without padding except at shard boundaries. Image size of `dense_reference`: parameters `16,680,361,984` plus header, tables (`~10` MiB: rope table `8192 * 64 * 8 = 4,194,304` bytes, exp2 table `8200` bytes, log table `32,776` bytes, vocabulary `~2.5` MiB), chunk hash index (`16,680,361,984 / 2^20 = 15,908` chunks times `32` = `509,056` bytes).

# 5. Identity: `model_id`, Chunk Hashes, Verification Modes

## 5.1 The identity

The small class uses `model_id = SHA-256(blob)` ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 16). A 20 GB image cannot be verified before the first token in seconds, and a streamed layer must not be trusted unchecked, so the large class uses a **Merkle identity**:

1. **Hashed region**: the logical image `[0, total_len)` with exactly two header fields replaced by zero bytes while hashing, `model_id_claim` (bytes `48 .. 79`) and `header_crc32c` (`480 .. 483`); every other header byte (including the per section `crc32c` values) is hashed as written, so the header, descriptor, tables, math tables, vocabulary and data are all bound. `section` records of kinds `6` and `7` are part of the header and therefore bound by their offsets and lengths; their **contents** are outside.
2. **Leaves**: chunk `c` is bytes `[c << chunk_log, min(total_len, (c + 1) << chunk_log))` of the hashed region; `leaf[c] = SHA-256(0x00 || c as u64 || chunk bytes)`.
3. **Tree**: level `0` = leaves; each upper level hashes pairs `SHA-256(0x01 || left || right)`; an odd last node is promoted unchanged. `root` = the single node (for one chunk, the leaf).
4. `model_id = SHA-256("vmc.model.v1" || root || total_len as u64 || chunk_log as u8)`.

The frame carries `model_id` (32 bytes, [12](#12-frame-blocks-seek-and-check-records)); the descriptor's `tokenizer_hash` and `math_tables_digest` are inside the hashed region, so **model identity binds weights, shapes, tokenizer and numeric tables at once**: a decoder holding a different tokenizer or table set has a different `model_id` and answers `ERR_CMP_MODEL_MISMATCH` before any decode.

## 5.2 Chunk hash index (section kind `6`)

`chunk_count` entries of `32` bytes (`leaf[c]`), stored after `total_len` or in a sidecar file `<base>.index` (flag bit5). It is **not** trusted: mount computes the tree from it (`~16` thousand hashes: milliseconds), derives `root` and `model_id`, and compares with the frame's `model_id`. From then on **every leaf is bound to the identity** and a chunk can be verified alone when it is first touched.

## 5.3 Verification modes (`verify_mode`, a mount argument; the default is `lazy_chunk`)

| Mode | Behavior | Cost | Use |
| :--- | :--- | :--- | :--- |
| `full_upfront` | hash every chunk before the mount returns | one read of the image, SHA-256 at about `1 .. 2 GB/s` per core (ESTIMATE): `10 .. 20` s per 20 GB with one core, parallel over chunks | install time, audits |
| `lazy_chunk` (default) | a chunk is verified the first time any byte of it is read in this mount (a bitmap of verified chunks in `$tier2_dram`); a failure is `ERR_NL_WEIGHT_TAMPER` raised **before** the bytes are used, the block fails, nothing is output | same total hashing spread over the first pass; later passes free | transfers, always safe |
| `trusted_marker` | skip hashing when a **verified marker** exists: a record `(model_id, total_len, mtime_ns, inode or object id, install key tag)` signed (HMAC under the per-install key of the sealed engine, [20](20-compression-text-code-vlz-and-sealed-interplay.md)) written by a previous `full_upfront` | none | fast restart on a trusted local disk; a changed `mtime`, size or object id invalidates it |

A mount in `trusted_marker` mode still verifies the header, descriptor, tables and math tables fully (they are small).

## 5.4 Digest of the numeric tables

`math_tables_digest` is the SHA-256 of the math tables section bytes. The **standard profile** (`math_profile_id 1`) fixes the first two tables by digest (Section 8.6): an image whose exp2 or ln tables differ from the standard digests is rejected under `math_profile_id 1` (`ERR_NL_BAD_TABLES`) so that independent implementations can never silently disagree about a "standard" model; rope tables depend on the model and are bound only through `model_id`.

## 5.5 Signature (section kind `7`, optional)

An Ed25519 signature by the weight producer over `model_id || tokenizer_id || model_name` (the signature scheme of the sealed engine); the mount reports the signer id; policy (trust anchors) belongs to the caller. The signature never replaces the hash check.

# 6. Mount, Zero-Copy and Streaming, Larger Than RAM

## 6.1 Mount steps (all before the first token; `nl_mount`)

1. Open shard `0` (caller resolver), read `512` bytes, check magic, version, `header_crc32c`, every section entry (bounds, alignment, no overlap, per section `crc32c` for the small sections `1, 2, 9, 10, 8, 4, 3, 11`).
2. Descriptor: field ranges, `param_count <= 10,000,000,000`, derived widths, reserved zero (Section 2).
3. Layer table and tensor table: record bounds, sorted order, every tensor required by the program present with the implied shape, `data_len` rule (4.3), extents inside `total_len` and inside one shard, pairwise non overlap (sort and sweep), `param_count` equality.
4. Math tables, vocabulary (7.1), primers, head slices: structure and digests.
5. Chunk index: compute root, `model_id`, compare with the expected id (`ERR_CMP_MODEL_MISMATCH`).
6. Apply `verify_mode`.
7. Plan memory: resident set (6.2), stream ring (6.3), KV and state budget (Section 10), and compare with the caller's budget (`ERR_NL_MEMORY_BUDGET` with the numbers; never a partial mount).

## 6.2 Zero-copy mapping

For `weight_dtype` in `1 .. 6` the kernels read the mapped bytes directly: the mapping is read only (`PROT_READ`, `MAP_PRIVATE`; on `$vmem`: `cl_scan` frames, `PKEY_FROZEN_QBASE`, a write is `E8315`, [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 1 rule 4); nothing is copied or transposed (layout transforms are done offline by the exporter, `layout_kind`). A group quantized dtype is read in place the same way (codes plus the scale extent). The mapped view object (`NlWeights`) holds, per tensor, a pointer and length valid while the mount lives; the engine never writes through it. Sealed data (flag bit3) cannot be zero copy: chunks are decrypted into resident buffers on first touch (16.4).

## 6.3 Weights larger than RAM: the tier model

Tier names are those of [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 1.3 (`$tier1_vram` GPU HBM, `$tier2_dram` host, `$tier3_cxl`, `$tier4_zram` cold compressed RAM, `$tier5_storage` NVMe).

| Class of data | Home | Resident policy | Reason |
| :--- | :--- | :--- | :--- |
| header, descriptor, tables, vocabulary, rope and math tables, norms, router tensors, primer KV | `$tier2_dram` (or `$tier1_vram` for a GPU backend) | **pinned** (`tier_hint 2`), never evicted | small (tens of MiB), touched every token |
| embedding rows | `$tier5_storage` mapped, demand paged | **hot set**: rows of the byte tokens and the `4096` most frequent tokens of the text slice are pinned at mount (`4352` rows, `~36` MiB at hidden `4096`); other rows fault on first use | decode touches one row per token; the table is large |
| head (tied embedding when used as the head) | streamed like a layer, **read in full every token** (`151936 * 4096 * 2 = 1.24 GB` for the dense reference) | slice restriction (11.1) shortens it | the largest single per token read |
| layer weights (`mixer`, `ffn`, dense) | `$tier5_storage` mapped; **stream ring** in `$tier2_dram` or `$tier1_vram` of `R` layer slots | `R >= D + 1` where `D` is the prefetch distance | single token decode needs each layer once per step |
| expert extents (MoE) | `$tier5_storage` | **expert cache** in `$tier2_dram` (LRU by bytes, pinned experts of `tier_hint 1` first) | only `k + shared` experts per layer per token are touched; which ones is known only after the router of that layer |
| KV cache and states | `$tier2_dram` / `$tier1_vram` | Section 10 | live data, never evicted below the window |

**Streaming plan.** Per decode step, layer `i` computes while layers `i + 1 .. i + D` are being recalled (`page_migrate` Recall, [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 7 and memory-safety Section 4.5; the prefetch advice is `madvise(WILLNEED)` plus `io_uring`/GDS reads into the ring slots; on a GPU backend the staging is host to device over the link). Layer `0` and the head are prefetched across the step boundary (the next step starts with layer `0` while the head of this step finishes). The schedule is a pure function of (layer table, ring size, batch size) so it is deterministic and testable without I/O (`nl_stream_plan`).

**Hiding the I/O** (COMPUTED formula, ESTIMATE inputs): a layer of `B` bytes must arrive within the compute time of one layer for the whole batch: `B / io_bw <= M * c_layer`, where `M` is the number of blocks in lockstep and `c_layer` the compute time per token per layer. Dense reference: `B = 385,892,352`, NVMe `io_bw = 7 GB/s` gives `55 ms`; CPU compute per token per layer `~16` ms (`192,946,176` multiply-adds at `~12 G/s`), so **`M >= 4` hides the I/O** on the CPU; a GPU with `M = 64` lanes at `~1 ms` per layer step is I/O bound (`55 ms` per layer from NVMe, `~14` ms from host DRAM at `~28 GB/s` link): a GPU run keeps the weights in `$tier1_vram` or `$tier2_dram`, and storage streaming is for CPU or small GPU hosts. For the MoE reference the per layer demand is `3 * 37,748,736 = 113 MB` (top `2` plus shared) instead of `692 MB`, which is why an `18 GiB` MoE image can run from `~8 GB` of DRAM with an expert cache; expert fetch latency is exposed (not predictable before the router), so the router output is used to issue the fetch of all `k` experts at once and compute starts with the first one that is resident.

**Pinning rules.** `tier_hint 2` extents are locked (`mlock` or the `$vmem` pin) and counted against the quota `nl_pin_quota` (default `1 GiB`); exceeding it is `ERR_NL_MEMORY_BUDGET`. A pinned extent is never a stream ring candidate. The ring slots are unpinned scratch.

## 6.4 Layer prefetch schedule (normative function)

Inputs: `layer_count`, per layer extent list (bytes), ring slot count `R`, distance `D = min(R - 1, d_config)`, batch `M`. Output: for each (step `s`, layer `i`) the list of extents to request, the extents to release, in this fixed order: (a) release the slot of layer `i - 1`; (b) request layer `i + D` (wrapping to layer `i + D - layer_count` of step `s + 1`); (c) for MoE, after the router of layer `i`, request the missing expert extents sorted by (`expert` index). The plan is identical for encode and decode because it depends on shapes only; it does **not** influence numerics (weights are bytes; an extent that is late only delays).

## 6.5 Cold copies and compressed storage

`$tier4_zram` is useless for BF16 weights (incompressible by LZ). A **lossless cold copy** of an extent may be stored as `chain(byte_shuffle, rans)` (`stream_codec 1`; the high byte of BF16 carries sign and the top exponent bits, entropy about `2.5 .. 3` bits per byte, the low byte is near random: ESTIMATE `10 .. 15 percent` saving), promoted to raw in the ring on recall. The hash tree covers the **raw logical image**, so the identity does not depend on the cold form; the extent's raw bytes are verified after decompression. Hot extents are never entropy coded (a tile in `cl_scan` is never entropy coded, [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 6).

# 7. Tokenizer and Byte-Level Fallback

## 7.1 Vocabulary section (kind `4`)

| Part | Layout |
| :--- | :--- |
| header | `vocab_magic u32` `0x56434F56` ("VOCV"), `version u16` (`1`), `token_count u32` (equals `vocab_size`), `bytes_total u64` (at most `2^28`), `merge_count u32` (`0` for `tokenizer_kind 0`), `byte_map_off u32` (offset of the byte map), reserved zero; padded to `64` |
| offsets | `token_count + 1` entries `u32`, strictly non decreasing, last = `bytes_total` |
| flags | `token_count` bytes: bit0 **special** (carries no bytes; never emitted by the encoder; a decoded special is `ERR_CMP_BAD_FRAME`), bit1 **byte token** (single byte, value in the byte map), bit2 forbidden in output |
| bytes | the concatenated token byte strings |
| byte map | `256` entries `u32`: the id of the single byte token for each byte value (the **fallback table**) |
| merges | `merge_count` pairs `(left u32, right u32)` in rank order (encoder only, used by the BPE segmenter; not read by the decoder) |

**Validation at mount**: offsets monotone and in range; every token flagged special has length `0`; every byte value `0 .. 255` has a byte token (`byte_map[b]` is a non special token of exactly one byte equal to `b`); token byte strings are pairwise distinct for non specials (a bijection from ids to byte strings keeps the CDF free of duplicate mass; enforced by sorting offsets and a hash set); `SHA-256(section bytes) == tokenizer_hash`. A failure is `ERR_NL_BAD_TOKENIZER`.

## 7.2 Why any byte stream is losslessly codable

The decoder never tokenizes; it maps decoded token ids to their byte strings and appends them. Therefore (a) **segmentation is a free encoder choice**: any split of the block bytes into tokens whose byte strings concatenate to the block is a valid frame; (b) the byte tokens guarantee that every block has at least the segmentation "one byte token per byte"; (c) the pre-tokenizer regex of a source model (Unicode categories, contractions) is **not part of the format** and need not be reimplemented bit exactly: it only matters for ratio. UTF-8 sequences that straddle the block end are split into byte tokens by the encoder (a block is a byte range, not a character range). Specials are never produced, so a hostile frame that names one is rejected.

## 7.3 Encoder segmentation policies (encoder local, not recorded in the frame; informative `seg_hint` byte allowed in the block directory flags)

| Policy | Rule | Quality |
| :--- | :--- | :--- |
| `segment_bytes` | one byte token per byte | worst ratio (the model sees bytes), always valid; the mandatory fallback |
| `segment_greedy` | longest match in the vocabulary trie from the current position | fast, close to BPE |
| `segment_merges` | the model's native BPE merge procedure on the block (pre-tokenizer optional) | best match with training |
| `segment_viterbi` | dynamic programming minimizing a cost (`1 + small * length penalty`; cs:240) over the lattice of vocabulary matches | slightly fewer tokens; encoder cost `O(bytes * max_token_len)` |

The encoder may try two policies on the first block and keep the cheaper (it can compare coded sizes only by coding, so the default is `segment_merges` when `merge_count > 0` else `segment_greedy`). A block whose segmentation would exceed `max_positions - primer_tokens` tokens is split earlier (Section 12.2).

## 7.4 Round-trip check

For every block the encoder verifies `concat(bytes(token_i)) == block` before coding (cheap) and the decoder checks the block `crc32c` after decoding. The existing small class verifies `decode(encode(x)) == x`; the large class replaces the bijection requirement of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 10 by this concatenation rule, which is strictly weaker on the tokenizer and equally lossless.

# 8. Exact Integer Numerics (normative)

This section is the contract that makes encoder and decoder agree. **No operation of Sections 8, 9, 10 and 11 uses floating point.** A conforming implementation may use any instruction sequence (SIMD, tensor cores, atomics, any number of threads or lanes) **provided every result equals the value defined here** (Section 14.1 proves why this is checkable and sufficient).

## 8.1 Integers and operators

Types: `i64`, `u64` and the wide `i128`/`u128` (software on devices without them: pairs of `u64` limbs). Two's complement, little endian. **All shifts have an amount in `0 .. width - 1`**; an amount outside that range is a defined case below (never an undefined behavior). `>>` is the **arithmetic** (floor) shift for signed values.

| Operator | Definition |
| :--- | :--- |
| `floor_div(a, b)`, `b > 0` | the largest integer `q` with `q * b <= a` |
| `rne_shr(x, n)`, `n >= 0` | `n = 0`: `x`. Else `q = x >> n`, `r = x - (q << n)` (`0 <= r < 2^n`), `h = 1 << (n - 1)`; `q + 1` if `r > h` or (`r == h` and `q` odd), else `q`. This is round to nearest, ties to even, of the real number `x / 2^n`, for any sign |
| `rne_div(a, b)`, `b > 0` | `q = floor_div(a, b)`, `r = a - q * b`; `q + 1` if `2r > b` or (`2r == b` and `q` odd), else `q` (round to nearest, ties to even, of `a / b`) |
| `shift_rne(x, k)` | `k >= 0`: `x << k` (callers guarantee no overflow); `k < 0`: `rne_shr(x, -k)`; if `-k >= 127` the result is `0` for `|x| < 2^126` |
| `isqrt(v)`, `v >= 0` | `floor(sqrt(v))`, exact (bit by bit or Newton with a final correction; any exact method) |
| `sat(x, B)` | `max(-B, min(B, x))` |
| `bitlen(x)` | number of bits of `|x|` (`bitlen(0) = 0`) |
| `exp2_neg`, `sigmoid`, `softplus` | Section 8.5 |

**ORACLE vectors (the first conformance vectors; every implementation must reproduce them):** `rne_shr(5,1)=2`, `rne_shr(7,1)=4`, `rne_shr(-5,1)=-2`, `rne_shr(-7,1)=-4`, `rne_shr(6,2)=2`, `rne_shr(10,2)=2`, `rne_shr(-10,2)=-2`, `rne_shr(13,3)=2`, `rne_shr(-13,3)=-2`; `rne_div(5,2)=2`, `rne_div(7,2)=4`, `rne_div(-5,2)=-2`, `rne_div(15,10)=2`, `rne_div(25,10)=2`, `rne_div(-25,10)=-2`; `isqrt` of `0, 1, 2, 3, 4, 15, 16, 10^30` is `0, 1, 1, 1, 2, 3, 4, 10^15`.

## 8.2 Weight decode: the exact weight integer `W`

Constants: `wf = wlo + 7`. Every weight element decodes to a signed integer `W` with `w = W / 2^wf` (the real weight value, exact), by these rules (all integer; the bit pattern is never interpreted as a float):

| dtype | Decode |
| :--- | :--- |
| BF16 (`1`) | bits `s` (1), `E` (8), `F` (7). `E == 0`: `W = 0` (zero and denormals flush). `e = E - 127`. `e < -wlo`: `W = 0` (below the window flushes). `e > whi` (includes `E == 255`, infinity and NaN): `e = whi`, `F = 127` (saturate to the largest magnitude of the window). `m = 128 + F`; `W = (-1)^s * m << (e + wlo)` |
| half (`2`) | `s`, `E` (5), `F` (10); `E == 0`: `0`; `e = E - 15`; `m = 1024 + F`; value `m * 2^(e - 10)`; shift `t = e - 10 + wf`; `t < 0`: `0`; `e > whi` saturate (`e = whi`, `F = 1023`, `t` recomputed); `E == 31` is `e = 16`, saturate; `W = (-1)^s * m << t` |
| single (`3`) | converted **first** to BF16 by round to nearest even of the 24 bit significand (denormals and `E == 0` to zero, `E == 255` to the saturated pattern), then decoded as BF16; a single image is a storage convenience (`4` bytes per parameter) with the same values as its BF16 conversion |
| micro `e4m3` (`4`), `e5m2` (`5`), `e2m1` (`6`) | `s`, `E`, `F` with the biases `7`, `15`, `1` and `m = 2^f_bits + F`, `E == 0`: subnormal `m = F`, `e = 1 - bias`; value `m * 2^(e - f_bits)`; shift `t = e - f_bits + wf`; `t < 0`: `0`; `e > whi`: saturate; no infinities or NaN are produced by the exporter, any such pattern saturates |
| group `q` (`7`, `8`) | `q` the signed code (offset binary of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 3, `q = u - 2^(bits-1)`), the group scale `sc` (BF16 or half) decoded as above to `(msc, t_sc)`; `W = q * msc << t_sc` with the same flush (`t_sc < 0` gives `0`) and saturation of the **resulting magnitude** at `2^(whi + 1) * 2^wf - 1` |

**Bound (the invariant everything below relies on)**: for every dtype `|W| < 2^(wlo + whi + 8)` (`2^48` for the defaults). A weight below `2^-wlo` in magnitude is zero **by definition of the model**: the exporter must already have flushed such weights, so that the reference inference used for validation sees the same values. The strict mount check (`strict`, default for installed images) rejects an image containing a flushed or saturated element (`ERR_NL_BAD_WEIGHT`); the lenient mode used by the conformance suite accepts and applies the rules, so hostile bit patterns are total and deterministic, never undefined.

## 8.3 Activations: the fixed point residual and the block floating point matrix input

* **Activation vector** (`act`): `i64` elements, value `x / 2^FR`, always inside `[-R_MAX, R_MAX]` with `R_MAX = 2^40 - 1`. Every operation that produces an `act` ends in `sat(., R_MAX)`. With `FR = 24` the range is `+-65536` and the resolution `6e-8`.
* **Block floating point input** of a matrix operation (`bfp_in`): for an `act` vector `x`: `m = max |x_i|`; `sh = max(0, bitlen(m) - 30)` (so `sh <= 10`); `a_i = rne_shr(x_i, sh)` (`|a_i| <= 2^30`, an `i32`). One `bfp_in` per norm output is shared by every matrix product that reads it (q, k, v; gate and up; every expert).
* **Matrix vector product** `matvec(W, a, sh)`: `acc_o = sum_i W[o][i] * a_i` (exact integer, `i128`) for every output row `o`; then `y_o = sat( rne_shr(acc_o, wf - sh), R_MAX )`. (`wf - sh >= 15 - 10 = 5`, always a right shift.) Optional bias `b`: `y_o = sat(y_o + shift_rne(Wb_o, FR - wf), R_MAX)` after the shift (a separate addition, saturating).
* **Exactness of the sum**: `|W| < 2^72` (worst case of the descriptor ranges), `|a| <= 2^30`, row length at most `2^18` (checked at mount): `|acc| < 2^(72 + 30 + 18) = 2^120 < 2^127`, no overflow in `i128`. For the default window `|W| < 2^48` and `|acc| < 2^96`.

Any algorithm that returns the exact `acc_o` is conforming: element-wise `i128` (the reference), per exponent buckets of `i64` partial sums (`W = m << t`: `sum (m * a)` per shift value `t`, bucket sums `< 2^41 * 2^18 < 2^63` for `m < 2^11`), group scaled sums for the group dtypes (`g * 2^8 * 2^30 < 2^45` per group, times the scale significand `< 2^11`, shifted), limb decomposition onto integer matrix units (Section 15.3), integer atomics across lanes. **Integer addition is associative and commutative, so the order of accumulation is unconstrained**: this replaces the "fixed reduction tree" of the floating point designs ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 14 rule 2), which is needed only where a sum is not exact (there is none here).

## 8.4 Elementwise rules

`add(x, y) = sat(x + y, R_MAX)`; `mul_q30(x, c) = sat(rne_shr(x * c, 30), R_MAX)` for `|c| <= 2^30`; `mul_fr(x, y) = sat(rne_shr(x * y, FR), R_MAX)`; products of two `act` values (`< 2^80`) fit `i128`.

## 8.5 Transcendental functions as integer functions over tables

Constant: `LOG2E_Q62 = 6653256548922161246` (`0x5C551D94AE0BF85E`), the nearest integer to `2^62 * log2(e)` (ORACLE).

**`exp2_neg(u)`**, `u >= 0` an integer (`Q20`: the base 2 exponent times `2^20`), result `Q62` (`1.0 = 2^62`): `k = u >> 20`, `f = u & (2^20 - 1)`. If `k >= 63`: `0`. If `f == 0`: `base = 2^62`. Else `z = 2^20 - f`, `i = z >> 10`, `r = z & 1023`, `base = (T[i] + rne_shr((T[i+1] - T[i]) * r, 10)) >> 1`. Result `base >> k` (floor). (`T` is the exp2 table of 8.6; the product is `< 2^73`, `i128`.)

ORACLE vectors: `exp2_neg(0) = 4611686018427387904`; `exp2_neg(1) = 4611682970965380990`; `exp2_neg(2^19) = 3260954456333195553`; `exp2_neg(2^20) = 2305843009213693952`; `exp2_neg(2^20 + 2^19) = 1630477228166597776`; `exp2_neg(5 * 2^20) = 144115188075855872`; `exp2_neg(70 * 2^20) = 0`.

**`nat_to_u(d, Fb)`** (a non negative difference `d` of natural log units with `Fb` fractional bits to a `Q20` base 2 exponent): `u = rne_shr(d * LOG2E_Q62, 62 + Fb - 20)` (`i128`).

**`sigmoid_q62(x)`** (`x` an `act`): `a = |x|`, `u = nat_to_u(a, FR)`, `e = exp2_neg(u)`; `x >= 0`: `S = rne_div(2^124, 2^62 + e)`; `x < 0`: `S = rne_div(e << 62, 2^62 + e)`. Result in `[0, 2^62]`.

**`silu(x)`** `= sat(rne_shr(x * sigmoid_q62(x), 62), R_MAX)`.

**`softplus_q16(g)`** (`g` an `act`; result `Q16`, natural units): `x16 = shift_rne(g, 16 - FR)`, `a = |x16|`; `j = a >> 9`, `r = a & 511`; if `a >= 2^21` the correction is `0`, else `c = G[j] + rne_shr((G[j+1] - G[j]) * r, 9)` and the correction is `rne_shr(c, 46)` (`Q16`); result `max(x16, 0) + correction`. (`G` is the log table of 8.6.)

## 8.6 Math tables (section kind `3`, bound by `math_tables_digest` and `model_id`)

The section is a sequence of named tables, each: `name_len u8`, name, `entry_bytes u8`, `count u32`, entries little endian, padded to `8`. The standard profile (`math_profile_id 1`) holds these, in this order:

| Table | Entries | Definition | SHA-256 of the entry bytes (ORACLE) |
| :--- | :--- | :--- | :--- |
| `exp2_table` `T` | `1025` `u64` | `T[i] = RNE(2^62 * 2^(i / 1024))` (`T[0] = 2^62`, `T[1024] = 2^63`; ORACLE: `T[1] = 4614808732577250068`, `T[512] = 6521908912666391106`, `T[1023] = 9217130834664616070`) | `431d399b4ab55b0ac750ca288d44522e6c28a139a5eadd2994f0170388ac0f30` |
| `ln_table` `G` | `4097` `u64` | `G[j] = RNE(2^62 * ln(1 + exp(-j / 128)))` (ORACLE: `G[0] = 3196577161300663915`, `G[1] = 3178597947073792642`, `G[128] = 1444664544436757620`, `G[4096] = 58403`) | `3a437071b706c6e7d8d4c191f49aef2cb5c6eb0b07bae9b6fe98f9aafa56aee7` |
| `rope_table` | `max_positions * rope_dim / 2` pairs of `i32` (`cos` then `sin`) | `C[p][j] = RNE(2^30 * cos(p * theta_j))`, `S[p][j] = RNE(2^30 * sin(p * theta_j))`, `theta_j = base^(-2j / rope_dim)` (or the exporter's scaled variant: linear, NTK or YaRN scaling is applied **by the exporter** when it writes the table), layout `[p][j]` | model dependent (bound by `model_id` only) |

`RNE` is round to nearest even of the exact real value, computed by the generator with at least `60` significant digits (the Python generator of Section 21 uses `decimal` with `prec = 90`; `pi` by the Machin series). **The engine never generates a table**: it mounts the bytes and checks the digest, so no run time math library exists.

# 9. Layer Kernels (normative)

Pre-norm residual form per layer `l` (all vectors are `act`, one token at position `p`; `r` is the residual stream): `n1 = norm(r)`; `r = add(r, mixer(n1))`; `n2 = norm(r)`; `r = add(r, ffn(n2))`. The model is: `r = embed(token)`; layers; `h = final_norm(r)`; logits (Section 11). A layer with `mixer_kind 7` or `ffn_kind 7` skips that half.

## 9.1 Embedding

`r_k = sat(shift_rne(W[token][k], FR - wf), R_MAX)` over the row (decode per 8.2). The factorized form multiplies by `embed_project` through `matvec` with a `bfp_in` of the row.

## 9.2 Matrix operations and prefill

Batched evaluation (prefill of a block, many lanes) is the same function per token: `bfp_in` is per token and `matvec` is per output, so **a batch of tokens gives bit-identical results to evaluating them one by one**. This property lets the encoder run a whole block as matrix-matrix products (weights read once per block) while the decoder runs token by token, with no consequence for the bits. (It does not hold for floating point; here it follows from exactness.)

## 9.3 Normalization

`n = hidden_dim` (or `head_dim` for `qk_norm`, or `dv` for the delta output norm). `E = eps_fixed`: `eps = num * 10^exp`; `E = RNE(eps * 2^(2 FR))` computed in integers (`exp < 0`: `rne_div(num << 2 FR, 10^(-exp))`; `exp >= 0`: `(num * 10^exp) << 2 FR`).

* **`norm_kind 1`** (rms): `S = sum x_i^2` (`i128`, `< 2^80 * 2^15`), `V = rne_div(S, n)`, `R = isqrt(V + E)` (an estimate of `rms * 2^FR`). `G_i` = the gain weight `W` of 8.2. `num = x_i * G_i` (`< 2^88`). `out_i = sat( rne_div(num << (FR - wf), R), R_MAX )` when `FR >= wf`, else `sat( rne_div(num, R << (wf - FR)), R_MAX )` (one rounding). `R = 0` gives `out_i = 0`.
* **`norm_kind 2`**: as 1 with `G_i + 2^wf` (gain `1 + g`).
* **`norm_kind 3`** (layer norm): `mu = rne_div(sum x_i, n)`, `c_i = x_i - mu`, then as `1` on `c_i`; a bias tensor, when present, is added as in 8.3.

## 9.4 Rotary position

Applied to q and k, `rope_dim` leading elements of each head, position `p` the absolute token index inside the block **including the primer** (Section 10.4). Pairs: kind `1`: (`x_j`, `x_{j + rope_dim/2}`); kind `2`: (`x_{2j}`, `x_{2j+1}`). With the table entries `c = C[p][j]`, `s = S[p][j]`: `x0' = sat(rne_shr(x0 * c - x1 * s, 30), R_MAX)`, `x1' = sat(rne_shr(x0 * s + x1 * c, 30), R_MAX)`. Elements beyond `rope_dim` are unchanged. A layer with `rope_on 0` skips it (NoPE, cs:262 hybrid). The position must be `< max_positions` (`ERR_NL_CONTEXT_FULL` otherwise; the encoder never lets that happen, 12.2).

## 9.5 Attention (mixers `1, 2, 6`; latent form below)

Per query head `h` of KV head `g = h / (head_count / kv_head_count)`.

1. `q, k, v` from `matvec` over one `bfp_in(n1)` (fused tensors are one `matvec` with consecutive output rows); biases; `qk_norm` (9.3 on each head vector with the `q_norm` and `k_norm` gains) **before** rope (cs:108); rope on q and k.
2. Store `k` and `v` of this token in the cache (10.1).
3. **Visible set** `J`: `mixer 1`: `{0 .. p}`; `mixer 2`: `{j < attn_sinks} U {j : p - window < j <= p}`.
4. **Score**: query `bfp`: `m`, `shq = max(0, bitlen(m) - 30)`, `qm_d = rne_shr(q_d, shq)` over the head; cached key `km_j` with shift `shk_j` (10.1): `s_j = sum_d qm_d * km_jd` (`< 2^54`); `t_j = s_j * attn_scale_q` (`i128`); `z_j = sat( shift_rne(t_j, (shq + shk_j - 2 FR - 60) + L), 2^40 )` (a score in natural log units with `L` fractional bits).
5. **Softmax** (integer): `mx = max_j z_j`; `u_j = nat_to_u(mx - z_j, L)`; `w_j = exp2_neg(u_j)` (`Q62`); `wq_j = rne_shr(w_j, 32)` (`Q30`; the maximum element gives exactly `2^30`); `Z = sum wq_j` (`>= 2^30`).
6. **Value**: `o_d = sat( rne_div( sum_j wq_j * (vm_jd << shv_j), Z ), R_MAX )` (the value `act` of token `j` is `vm_jd << shv_j`; terms `< 2^70`, the sum `< 2^86`).
7. `mixer 6` multiplies `o_d` by `sigmoid_q62(gate_d) >> 32` (`Q30`) through `mul_q30` where `gate` comes from `attn_out_gate` over the same `bfp_in(n1)`.
8. All heads concatenated, `bfp_in`, `matvec` with `wo`, bias, `add` to the residual.

**Latent form (`mixer 3`)**: the cache holds `c_j = latent_down(n1_j)` (and the rotary part `kr_j`, rope applied). The score uses the **absorbed** product, normative: per head `qa = matvec(W_qk_absorbed_h, bfp(q_nope))` (shape `[latent_dim]`), `s_j = qa . c_j + q_rope . kr_j` with the Section 9.5 step 4 scaling, the same softmax, `oc = sum_j wq_j c_j / Z` (a `latent_dim` vector), then `o = matvec(W_v_absorbed_h, bfp(oc))`. The absorbed matrices are what the exporter stores (`layout_kind 4`); the engine does not derive them. (The non absorbed order gives different roundings and is **not** conformant for this mixer.)

## 9.6 Dense feed forward and activations

`g = matvec(gate)`, `u = matvec(up)` over one `bfp_in(n2)`. `ffn_act 1` (silu gated): `a = silu(g)`, `h = mul_fr(a, u)`. `ffn_act 2` (relu squared, not gated, input `u`): `h = mul_fr(max(u, 0), max(u, 0))`. `ffn_act 3` (hardswish gated): `t = sat(g + 3 * 2^FR, [0, 6 * 2^FR])`, `hs = rne_div(g * t, 6 * 2^FR)`, `h = mul_fr(hs, u)`. Then `bfp_in(h)`, `matvec(down)`, `add`.

## 9.7 Mixture of experts (`ffn_kind 3`, `4`)

1. **Router**: `rl_e = matvec(router)` for `e < E` experts (`E = expert_count`), plus `router_bias` as an addition **used for selection only** when the layer's `gate_kind` is `1` (layer table byte `11`).
2. **Selection**: the `k = experts_active` experts with the largest `rl_e` (selection score includes the bias for `gate_kind 1`), ties broken by the **lowest expert index**; exact comparison of integers; the selected set is sorted by expert index for evaluation.
3. **Gates** (`Q30`) over the selected set: `gate_kind 0` (softmax of the selected logits): `z_e = shift_rne(rl_e, L - FR)`, `mx = max z_e`, `w_e = rne_shr(exp2_neg(nat_to_u(mx - z_e, L)), 32)`, `gate_e = rne_div(w_e << 30, sum w)`. `gate_kind 1`: `s_e = sigmoid_q62(rl_e) >> 32` (without the bias), `gate_e = rne_div(s_e << 30, sum s)`. `gate_kind 2`: `gate_e = sigmoid_q62(rl_e) >> 32`.
4. **Expert output**: each selected expert is a dense gated FFN (9.6) with its own tensors (`expert_*`, or `moe_tied_pool` pool tensors plus the optional low rank delta `+ A (B x)` added to each of the three expert matrix outputs before the activation); `out_e` is an `act` vector. Shared experts have `gate = 2^30`.
5. **Combine**: `acc = sum_e gate_e * out_e` (`i128`), `f = sat(rne_shr(acc, 30), R_MAX)`; `add` to the residual.

`virtual_expert_grid` (3.2): the router scores `Q` up indices and `R` down indices separately (two routers, `router` rows `0 .. Q-1` and `Q .. Q+R-1`), the selected pairs `(i, j)` are the top `k` of the sums `rl_i + rl_{Q + j}` (ties: lowest `(i, j)` lexicographic); the pair output `down_j( silu(g_i) * u_i * scale_ij + shift_ij )` with `scale, shift` as per element `mul_fr` and `add`. `diamond_factored`: stage `s` is `matvec(d_s)` then a norm (9.3, gain `diamond_gamma`) with silu between stages, stage dimensions `D, 2D, 4D, 2D, D` and transposed factor pairs addressed by the tuple; the output of the last stage is the expert output. **PENDING owner confirmation**: the exact activation placement inside the diamond (the source gives the shapes, norms and the initialization `sigma = (r D1 D2)^(-1/4)` only); until confirmed the mount rejects `ffn_kind 6` with `ERR_NL_UNSUPPORTED_CLASS` (the row is designed to the level the source states).

## 9.8 Delta rule layers (`mixer 4`, `5`): the integer recurrence

Constants: `SF = state_frac_bits`; state `S[h][i][j]` `i64` (value `S / 2^SF`, clamp `+-(2^62 - 1)`), `0` at the block start (or the primer snapshot). Per token and head `h` (`dk`, `dv` from the descriptor):

1. **Projections** (`matvec` over `bfp_in(n1)`): `qp, kp` (`dk`), `vp` (`dv`), `ba` (`beta` raw, one value), alpha raw (`dk` values channel wise, `1` for `mixer 5`, directly `kda_alpha` or `kda_alpha_up(kda_alpha_down(.))` through two `matvec`).
2. **Short convolution** (`kda_conv_width = W`): per channel `c` of `qp, kp, vp`: `y = sum_{t = 0}^{W-1} ker[c][t] * xs[c][t]` where `xs[.][W-1]` is the current projection and `xs[.][0 .. W-2]` the previous `W - 1` tokens of this layer (a conv state; zero at the block start); `ker` weights decode per 8.2; the sum is exact (`i128`), `y = sat(rne_shr(acc, wf), R_MAX)`; then `silu`. Conv state stores the **pre convolution** `act` values.
3. **L2 normalization** of `q` and `k` per head: `nq = isqrt(sum q_i^2)` (`i128` sum, `act` units); `q^_i = rne_div(q_i << 30, max(nq, 1))` (`Q30`, `|q^| <= 2^30`); same for `k^`.
4. **Gates**: `beta` (`Q30`) `= sigmoid_q62(ba) >> 32`. Channel decay: `sp = softplus_q16(alpha_raw_i + dt_bias_i)` (`dt_bias` as `act` per 9.1), `rate_i = rne_shr(A_i * sp, wf)` with `A_i` the baked `kda_decay_rate` weight (`W` form, the exporter stores `exp(A_log)`; Q16), `alpha_i = rne_shr(exp2_neg(rne_shr(rate_i * LOG2E_Q62, 62 + 16 - 20)), 32)` (`Q30`, in `(0, 2^30]`). For `mixer 5` one `alpha` for the head.
5. **State update** (exactly the order below; `i` over `dk`, `j` over `dv`):
   * forget: `S1[i][j] = rne_shr(alpha_i * S[i][j], 30)` (`i128` product);
   * read of the decayed state along the key: `uacc_j = sum_i k^_i * S1[i][j]` (`< 2^30 * 2^62 * 2^8 = 2^100`), `u_j = rne_shr(uacc_j, 30)`;
   * target: `vs_j = shift_rne(v_j, SF - FR)`; `d_j = sat(vs_j - u_j, 2^62 - 1)`;
   * write with the erase folded in (the algebraic identity `(I - beta k k^T) S1 + beta k v^T = S1 + beta k (v - k^T S1)`): `bk_i = rne_shr(beta * k^_i, 30)`; `S[i][j] = sat(S1[i][j] + rne_shr(bk_i * d_j, 30), 2^62 - 1)`.
6. **Read**: `oacc_j = sum_i q^_i * S[i][j]`, `o_j = sat(shift_rne(rne_shr(oacc_j, 30), FR - SF), R_MAX)`. The query never writes the state.
7. Per head output rms norm (9.3, `n = dv`, gain `kda_o_norm`) times the output gate `silu(gate)` (`kda_out_gate` over `bfp_in(n1)`, `mul_fr`), concatenate heads, `bfp_in`, `matvec(kda_o_proj)`, `add`.

Bounds (all `i128` safe): `|alpha|, |beta|, |q^|, |k^| <= 2^30`, `|S| < 2^62`, every product `< 2^92`, sums over `dk <= 256` below `2^100`. COMPUTED size: one head `dk = dv = 128` is `16384` states, `131,072` bytes as `i64` (cs:221 and 270 use `FP32` `64 KB` per head; an `i32` state with `SF <= 24` halves it: `state_bits` is fixed to `64` in this version, **PENDING owner confirmation of an `i32` option**).

# 10. KV Cache, Recurrent State, Primers

## 10.1 KV entry formats (`kv_format`)

The cache holds, per (layer, KV head, token), the **post rope** key and the value of that token. Both are stored in a **defined integer form** (this is part of the numerics, not an optional compression; the existing floating point `quant_block` encoders are not used on the live cache).

| Format | Entry | Definition |
| :--- | :--- | :--- |
| `1` int16 block floating point (default) | `head_dim` `i16` mantissas plus one `u8` shift `sh` | `mx = max |x_d|`, `sh = max(0, bitlen(mx) - 15)` (`sh <= 25`), `m_d = sat(rne_shr(x_d, sh), 32767)`; decoded value `x_d ~ m_d << sh` (exact integer); `2 * head_dim + 1` bytes per head |
| `2` int8 groups | codes `i8` per element plus one `u8` shift per group of `g = 1 << kv_group_log` | `sh = max(0, bitlen(mx_group) - 7)`, `m = sat(rne_shr(x, sh), 127)`; `head_dim + head_dim / g` bytes per head (half the memory, coarser) |

Scores use the stored mantissas of keys directly (9.5 step 4: `km_j`, `shk_j`) and values `vm_j << shv_j`; **no dequantized copy exists**.

COMPUTED: `dense_reference` per token `40 * 8 * (2 * 128 + 1) * 2 = 164,480` bytes (`kv_format 1`); `4096` tokens `673.7 MB`, `16384` tokens `2.69 GB`. Per lane. With `M` lanes in lockstep the KV memory is `M` times that: `M = 64` lanes at `4096` tokens need `43 GB`: the batch size is bounded by memory (13.2) and a window mixer (`window + sinks`) or latent KV or delta layers cut it by the ratios of the layer program (cs:067: the `75 percent` of the source is a claim of the source, not measured here).

## 10.2 Windows, sinks, ring

For a `gqa_window` layer the cache is a ring of `window + attn_sinks` slots: sink tokens occupy the first `attn_sinks` slots and are never overwritten; token `p >= attn_sinks` writes slot `attn_sinks + ((p - attn_sinks) mod window)`. Positions are never re-based: a key keeps the rotary phase of its **absolute** position, so dropping middle tokens preserves the positions of the remaining ones (the cache conventions of [`../../conventions/caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md)). The SWA ring slot rule of cs:275 (`slot = pos & 511`) is the special case `attn_sinks = 0`, `window = 512`. YOCO sharing (`kv_share_from`, cs:281): the layer reads the cache of the named layer and owns none.

## 10.3 Relation to the existing `kvcache` module

`compression/base/kvcache` provides the **policy and image conventions**: `CmpKvPolicy` (`sink`, `residual`, `group`), the image header and checksum framing, the rule that a completed group is never re-encoded (`cmp_kvw_*`). The large class reuses the **policy struct and the never re-encode rule** for its resident and spill tiers: tokens older than `kv_residual` (default `128`) of a **lane parked for later** (not computing) may be spilled to `$tier2_dram` or `$tier5_storage` as the exact integer entries above (lossless: the entries are already integers, a spill is a byte copy, optionally `chain(byte_shuffle, rans)`), and recalled before the lane resumes; spilled data is verified by `crc32c`. The floating point `cmp_kv_encode` family (binary32 in, `quant_block` out) is **not** on the numeric path (it would insert a rounding that the numerics of this document do not define); a sibling integer module is built in the work package `neural_large/kv` (Section 20) with the same policy struct and image framing.

## 10.4 Primers (shared prefix, section kind `8`)

A **primer** is a fixed token sequence processed before every block of a transfer so that the model starts "inside a document of the right kind" (a markdown or documentation primer, a source code primer, a JSON primer, a DCVBF recovery text primer). Record: `primer_id u32`, `kind u8` (`1` text, `2` documentation, `3` source, `4` data), `token_count u32` (at most `min(2048, max_positions / 4)`), `bytes_len u32`, the token ids (`u32` each), the original bytes (informative). Every block starts with the primer at positions `0 .. token_count - 1`; its **KV entries and delta states are computed once per session** (`nl_primer_prepare`), stored read only, and **shared by reference** by every lane (copy on write for the ring and the delta state, which a lane mutates: the delta state of a primer is copied per lane, KV is shared) as the "prefix segments shared by clones" of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 8. Block coding starts at position `token_count`; the first coded token is predicted from the primer's last position. `primer_id 0` means none (start from `bos_id` when defined, else from the embedding of the byte token `0x0A`, fixed in the image by `bos_id`). Primers cost frame bytes only for the `primer_id` and are free to choose per block.

## 10.5 Memory plan (COMPUTED formula)

`mem_total = pinned + ring + expert_cache + M * (kv_entry_bytes * tokens_in_cache + state_bytes) + lane_scratch`, with `lane_scratch = vocab * 8 + 6 * hidden * 8 * ...` (freq and cdf arrays, `~1.2 MB` per lane at `vocab = 151936` with `u32` freq plus `u32` cdf and a `u64` weight scratch per active slice). `nl_plan(budget)` returns the largest `M` that fits and the ring size `R` (Section 6.3); the build reports the numbers in `ERR_NL_MEMORY_BUDGET`.

# 11. Head, Integer CDF and the Arithmetic Coder

## 11.1 Logits

After the last layer: `h = final_norm(r)` (9.3), `bfp_in(h)` (shift `sh`), for every **active** token `i`: `acc_i = sum_k W[i][k] * a_k` (exact, 8.3), `lg_i = shift_rne( sat(rne_shr(acc_i, wf - sh), R_MAX), L - FR )` (an `i64` with `L` fractional bits, natural log units). A `logit_scale_q` tensor (cs:291 as a **fixed** scale, never learned at run time), when present, multiplies: `lg_i = rne_shr(lg_i * Wsc, wf)`.

**Head slices** (section kind `10`, cs:217): a slice is a sorted list of token ids (records: `slice_id u16`, `count u32`, `ids u32[count]`; `slice_id 0` is the whole vocabulary and is implicit). Coding with slice `s` computes logits only for its ids (the slice restricted head GEMM of cs:217 reads only those rows) and the CDF is over the slice (`V = count`, ids sorted ascending define the symbol order). A slice used for coding **must contain every byte token** (validated at mount), so any byte stream stays codable; the frame names the slice (`head_slice`). Typical: `text` (ids of text tokens plus the `256` byte tokens, about `45 percent` of a `151936` vocabulary for a multilingual BPE: ESTIMATE) cuts the per token head read by the same ratio.

### 11.1.1 Grouped nonlinear head (cs:289, 290)

With `head_group_reduce` present: `o1 = relu_squared(norm(h))` (an `emb_dim` vector after `embed_project`), the baked `embed_baked[i]` (`emb_dim` `act` values, precomputed offline as `hardswish(rms_norm(E_i))`), groups of `lane = emb_dim / G`: `p_g = sum_{k in group g} rne_shr(o1_k * baked_ik, FR)` (`i128`), logit `i` = `sum_g reduce_g * p_g` through `head_group_reduce` (`W` form, exact, then as above). Reads `emb_dim` values per token row instead of `hidden`.

## 11.2 The integer CDF

`T = 2^total_bits` (`total_bits` from the frame, `24 .. 30`; default `28` for the large class). Required: `V <= T`. For the active tokens (index `i`, ascending id order):

1. `mx = max lg_i`; `d_i = mx - lg_i >= 0`; `u_i = nat_to_u(d_i, L)`; `w_i = exp2_neg(u_i)` (`Q62`, `w_i <= 2^62`, at least one `w` equals `2^62`).
2. `W = sum w_i` (`u128`, `< 2^62 * 2^24`).
3. `freq_i = 1 + floor( w_i * (T - V) / W )` (`u128` product `< 2^92`, exact integer division).
4. `rem = T - sum freq_i`; `freq_k += rem` for `k` = the token with the largest `w` (ties: lowest id). (`rem >= 0` always because the floors sum to at most `T - V`.)
5. `cdf_0 = 0`, `cdf_{i+1} = cdf_i + freq_i`; `cdf_V = T`.

Every token has `freq >= 1` (any token is codable, the lossless fallback never needs an escape). The floor costs `V / T` of the mass: `151936 / 2^28 = 0.057 percent` (`0.0008` bits per token), versus `0.9 percent` at `T = 2^24`: the reason for the default `28`. The coder invariant `width > 2^30` after renormalization lets `T <= 2^30` keep every symbol interval non empty.

**ORACLE vector** (`T = 2^24`, `V = 4`, `L = 16`, logits `3, 2, 0, -5` in natural units, i.e. `lg = 196608, 131072, 0, -327680`): `w = [4611686018427387904, 1696545002995684449, 229602357327337279, 1547048563456742]`, `freq = [11831587, 4352599, 589060, 3970]`, sum `16777216`.

Fast implementations (Barrett style division by `W`, a precomputed reciprocal, tiled sums) are conforming only if bit equal to the definition (tested exhaustively on random `w` against the `u128` reference). Symbol search on decode: binary search over `cdf` (or a `256` bucket index), `O(log V)` per token.

## 11.3 The coder

The 32 bit range coder with pending bits of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 11 is normative **with `T = 2^total_bits`** in place of `2^24` (`width * cdf` stays below `2^62`): encode, flush, decode are unchanged (including the explicit `token_count`, no end-of-message token, bits packed MSB first, zeros past the end on decode). One coder instance per block; each lane has its own coder state.


# 12. Frame, Blocks, Seek and Check Records

## 12.1 Frame parameters (codec `39`, `neural_ac_large`, `64` bytes)

The frame is the standard compression frame (24 byte header, params, payload, `crc32c`) of [17](17-compression-codec-catalog-and-frame-formats.md) Section 1 with `codec = 39`; the ratio cap is `1024` as for codec `38`.

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 32 | `model_id` | Section 5; compared with the mounted image, mismatch `ERR_CMP_MODEL_MISMATCH` before any decode |
| 32 | 4 | `tokenizer_id` | equals the descriptor, else `ERR_CMP_MODEL_MISMATCH` |
| 36 | 4 | `block_len` | maximum raw bytes per block, `1024 .. 65536` (default `16384`; smaller blocks give finer seek and less memory per lane at some ratio cost) |
| 40 | 1 | `total_bits` | `24 .. 30` (default `28`); must equal the descriptor default unless the image allows override (it always does: the CDF is a pure function of it) |
| 41 | 1 | `logit_frac_bits` | `L`; must equal the descriptor value (a different `L` is a different numeric model) |
| 42 | 1 | `filter_id` | as codec `38` (Section 13 of [19](19-compression-llm-weights-kv-and-neural-codec.md)) |
| 43 | 1 | `filter_arg` | as codec `38` |
| 44 | 1 | `class_version` | `1` |
| 45 | 1 | `flags` | bit0 check records present, bit1 primer used, bit2 head slice used, bit3 per block seg hint present; bits `4 ..` zero |
| 46 | 2 | `head_slice` | slice id (`0` whole vocabulary); must exist in the image and contain all byte tokens |
| 48 | 4 | `primer_id` | `0` none; must exist; per block override in the directory flags |
| 52 | 4 | `primer_tokens` | the primer's token count (validated against the image) |
| 56 | 4 | `check_every` | tokens between check records (`0` none; default `256`; at most `65536`) |
| 60 | 4 | reserved | `0` |

Everything the decoder needs to reproduce the distributions is in the params plus the image identity: **nothing numeric is left implicit** (`L`, `total_bits`, `head_slice`, `primer_id`, filter). A frame under a different value of any of them is rejected before decoding ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 14 rule 5).

## 12.2 Blocks and the directory

Payload: `block_count u32`, then `block_count` directory records of `32` bytes, then the block bodies.

| Record offset | Size | Field |
| --: | --: | :--- |
| 0 | 8 | `raw_off` (offset of the block in the **filtered** stream) |
| 8 | 4 | `raw_len` |
| 12 | 4 | `token_count` |
| 16 | 8 | `body_off` (from the start of the first body) |
| 24 | 4 | `body_len` |
| 28 | 4 | `block_crc32c` (of the block's raw bytes after decoding, before the inverse filter) |

Rules: `raw_off` of block `0` is `0` and each next `raw_off` equals the previous `raw_off + raw_len` (no gaps, no overlap, checked); `sum raw_len == raw_len` of the frame; `raw_len <= block_len`; `token_count <= max_positions - primer_tokens`; bodies are consecutive and exactly cover the payload tail (`body_off` of block `i + 1` equals `body_off + body_len` of block `i`); `block_count <= 2^24`. **A block is a byte range chosen by the encoder**: it ends when `block_len` bytes are reached **or** when the next token would exceed `max_positions - primer_tokens` positions (so binary data that segments into single byte tokens simply gets shorter blocks). The block directory (versus the fixed stride of codec `38`) is what makes decode of any one block possible by offset: `raw_off` gives the byte range, `body_off` the stream.

**Block body**: `check_count u32` (equals `floor(token_count / check_every)` when flag bit0, else `0`), `check_count` values `u32` (12.3), then the arithmetic coded bytes (one coder instance, `token_count` symbols). `body_len = 4 + 4 * check_count + coded_len`.

**Block start state (normative)**: caches empty, delta and conv states zero, coder state initial; the primer (if any) is loaded as shared prefix (10.4); the first prediction is made from the last primer position, or from `bos_id` (its embedding at position `0`) when no primer exists and `bos_id` is defined, or, with neither, from the embedding of the byte token `0x0A` at position `0` (the descriptor field `bos_id` is `0xFFFFFFFF` then and the rule is part of this specification). All blocks are independent of each other: parallel decode, bounded memory, no cross block state.

## 12.3 Check records

Every `check_every` tokens (after coding token index `n * check_every - 1`, `n >= 1`) the encoder stores `chk = crc32c( token_index u32 || cdf_low u32 || cdf_high u32 || total u32 )` over the coding interval **actually used for that token** (low and high cumulative counts and the total). The decoder computes the same value from its own CDF at that index **before** continuing; a mismatch is `ERR_NL_PREDICTOR_DESYNC` naming the block and token index (the first differing distribution is detected within `check_every` tokens instead of producing garbage up to the end of the block). Overhead (COMPUTED from an ESTIMATED `~6` bits per token, i.e. `~1.4` bits per byte at `4.2` bytes per token): a block of `4000` tokens codes to about `3` kB; with `check_every = 256` there are `15` checks, `60` bytes (`2 percent`); with `1024` there are `3`, `12` bytes (`0.4 percent`). **Default `check_every = 1024` for production, `256` for the conformance suite and debugging**; `0` disables.

## 12.4 Seek and random access

| Mechanism | What it gives | Cost |
| :--- | :--- | :--- |
| **restart blocks** (always) | decode of block `i` needs only the directory record, the block body and the primer; no earlier block | context resets at each block: ratio loss, largest for small blocks (ESTIMATE: `block_len 16384` loses a few percent against an unbounded context; `4096` more) |
| **primer** | restores a document kind prior at every restart for the price of the shared primer KV, computed once per session | primer memory (10.4) |
| **KV snapshot checkpoints inside a block** (**rejected for the frame**) | would let a block resume mid way | a KV snapshot at `4000` tokens of the `dense_reference` is `~660 MB`; unacceptable in a transfer frame |
| **session sidecar** (local, optional, not part of the frame) | repeated random access to one frame on one host: the lane state (KV entries, delta states) at chosen token indexes may be cached in `$tier2_dram` or `$tier5_storage` (as exact integer entries, `crc32c` checked, keyed by `(model_id, frame crc, block, token index)`); decode resumes from the nearest cached index | local disk only; never transferred; a stale or missing sidecar only costs time |
| **coder state alone** | useless without the predictor state | not provided |

Recommendation: seek granularity is the block; choose `block_len` per transfer (`4096` for objects fetched randomly such as individual documentation pages, `16384 .. 32768` for bulk archives).

## 12.5 Frame validation order (decoder, before any model work)

1. Frame header and `crc32c` (shared, [17](17-compression-codec-catalog-and-frame-formats.md)); codec id `39`; ratio cap; `raw_len` against the caller's output limit (`ERR_CMP_OUTPUT_LIMIT`).
2. Params: lengths, reserved zero, ranges, `class_version`, `flags`, `check_every`.
3. Identity: `model_id`, `tokenizer_id`, `logit_frac_bits`, `total_bits` against the mounted image; slice and primer exist and are consistent.
4. Directory: the rules of 12.2 (all arithmetic in `u64` with overflow checks); body bounds inside the payload.
5. Per block: check count formula, then decode; any token id outside the active slice or flagged special is `ERR_CMP_BAD_FRAME`; `sum` of decoded token bytes equals `raw_len`; `crc32c` equals `block_crc32c` (`ERR_CMP_CHECKSUM_MISMATCH`); check records as 12.3.
6. After all blocks: inverse filter, total length.

# 13. Per-Transfer Modes and Throughput

## 13.1 The setting

A transfer carries a **neural policy** (a caller argument, never global state):

```text
$struct: NlTransferPolicy {
    mode: u8;            # 0 off (use the entropy and structural codecs only), 1 small (codec 38 with the small predictor),
                         # 2 large (codec 39, fails if the model is not mounted), 3 large_auto (decide per transfer, below)
    time_budget_ms: u64; # wall clock the sender may spend on this payload (0 = unlimited)
    min_gain_ppm: u32;   # smallest relative size gain over mode 1 (in parts per million) that justifies mode 2
    block_len: u32;      # 0 = default
    lanes: u16;          # 0 = planner decides
    primer_id: u32;      # 0 none, 0xFFFFFFFF = classifier decides
    verify_mode: u8;     # Section 5.3
}
```

`large_auto`: (1) classify the payload (text, documentation, source, data: Section 13 of [19](19-compression-llm-weights-kv-and-neural-codec.md)); non text or high entropy bypasses the model entirely; (2) estimate the large model time `t_large = bytes / throughput_bytes_per_s` from a **calibration measured on the first block** (the probe codes one block and reports bytes per second and the achieved ratio; the probe block is kept, it is a real block); (3) code with the large model if `t_large <= time_budget_ms` and the probe ratio beats the small predictor's by `min_gain_ppm`, else continue with `small` for the rest. **The decision is the encoder's; the receiver follows the codec id of each frame**, so a transfer may mix frames of codec `38` and `39` (per object or per frame group). A receiver advertises `nl_caps` in the transfer handshake (`model_id` list, throughput class `cpu_slow`, `cpu_fast`, `gpu`, memory budget); the sender never sends a codec `39` frame to a receiver that cannot decode it within its own time budget, falling back to codec `38` or entropy codecs. Decode speed equals encode speed (the model runs once per token on both sides, 13.3): the budget must be checked on **both** ends.

## 13.2 Where the time goes

One forward pass touches `A` parameters (`A = active_param_count`): `A` multiply-adds, `A * bytes_per_param` bytes of weights read. The encoder runs a whole block as matrix-matrix products (9.2): weights read once per block, compute bound. The decoder is sequential inside a block (the next token depends on the previous one) and gets its parallelism **only across independent blocks** (lockstep lanes): per step each layer's weights are read once and applied to `M` lane vectors, so weight traffic is amortized by `M` while compute scales with `M`. Speculative decoding does not apply (the probability of the next symbol must be exact before the symbol is known; there is no draft model whose rejections could be reconciled with an arithmetic decoder).

## 13.3 Honest numbers (ESTIMATE; assumptions listed; nothing measured)

Assumptions: text averages `4.2` bytes per token for a byte level BPE vocabulary of `150` thousand (`~1.0` for byte tokens); CPU exact kernel `~1.0 G` multiply-adds per second per core (an `i32` by `i32` to `i64` multiply plus an exponent bucket accumulate; AVX2 four lanes), `16` cores, `80 GB/s` memory; GPU `80 GB` class with `~3 TB/s` HBM.

| Case | Compute per token | Time per token (one lane) | Bytes per second |
| :--- | :--- | :--- | :--- |
| `dense_reference` (`8.34 G`), CPU `16` cores | `8.34 G` multiply-adds | `~0.52 s` (memory floor `0.21 s`) | `~8` |
| `moe_reference` (`2.68 G` active), CPU `16` cores | `2.68 G` | `~0.17 s` (experts from DRAM) | `~25` |
| mid model `500 M`, CPU `16` cores | `0.5 G` | `~31 ms` | `~135` |
| `dense_reference`, GPU, `weight_dtype 1`, exact `i64` multiply path, `M = 64` lanes | `64 * 8.34 G` per step | `~10` multiply-add instruction slots each at `~30 T` integer ops per second: `~0.18 s` per step for `64` tokens | `~1.5 K` |
| `dense_reference` stored as `group_q_eight`, GPU with an exact 8 bit matrix path (limb decomposition, 15.3), `M = 64` | memory `8.3 GB` per step at `3 TB/s` = `~3 ms`; compute `~4` limb passes at `~250 T` effective: `~2 ms` | `~3 ms` per step for `64` tokens | `~90 K` |
| small class (codec `38`) | `~10 K` operations | microseconds | `~MB/s` class (not measured) |

Meaning for a `1 MB` documentation page set: CPU `10 B` class `~35` hours; CPU `moe_reference` `~11` hours; mid model on CPU `~2` hours; GPU `group_q_eight` `~11` seconds (ESTIMATE). **The 10 B class is therefore a GPU class codec**; on CPUs it is for models of at most `~1 B` parameters or for overnight batch compression of documentation sets where the ratio matters more than latency. The ratio side (ESTIMATE, unverified): a strong 8 B model on English documentation can reach `~1.2 .. 1.6` bits per byte against `~2.2 .. 2.6` for `zstd -19` on such text, `1.5x .. 2x` smaller (the owner's source claims `2 .. 4x` for code and text, unverified).

## 13.4 Batch planner (`nl_plan`)

Inputs: image sizes, tier budgets, number of pending blocks `B`, `block_len`. Output: lanes `M` (largest value `<= B` that fits the memory plan 10.5), ring `R`, expert cache bytes, prefetch distance `D`, whether the encoder uses prefill (always, when the block fits the activation scratch `tokens * hidden * 8 * 6`), and an estimated time. Lockstep: lane `m` holds one block; each step advances all active lanes by one token; a lane that finishes is replaced by the next pending block (continuous batching) so the weight stream is never idle. Because lanes are independent and exact, the order in which blocks complete cannot change any byte of the output (the assembler places blocks by directory index).
# 14. Cross-Device Determinism: Proof Sketch and Conformance Plan


## 14.1 The claim and the proof sketch

**Claim.** For a given image (`model_id`), frame parameters and input block, every conforming implementation computes the same sequence of `(cdf_low, cdf_high)` coding intervals, hence the same coded bytes (encoder) and the same decoded bytes (decoder), independent of CPU, GPU, vendor, instruction set, number of threads, lanes, batch size, kernel choice, memory tier, caching or streaming schedule.

**Sketch.**

1. *No floating point.* Every value on the path is an integer: weights (decoded from bit patterns by integer rules, 8.2), activations (`i64` fixed point), cache entries (`i16` mantissas and `u8` shifts), states (`i64`), tables (integer data bound by `model_id`), logits, CDF. Rounding is only the explicitly defined `rne_shr`, `rne_div`, `isqrt`, floor. Therefore hardware rounding modes, denormal flush flags, fused multiply-add, `fast-math`, transcendental libraries and tensor core accumulation orders cannot enter.
2. *Exact reductions.* Every reduction is a sum of integers that fits the accumulator for **all** inputs allowed by the validated image (bounds 8.2, 8.3, 9.5, 9.8, 11.2; row length `<= 2^18`, window `<= 2^16`, `dk <= 256`). Exact integer addition is associative and commutative, so every grouping and order, every split across threads, lanes, devices (partial sums combined in any order) or integer atomic adds yields the same value. (The only non associative operations, the rounding shifts, divisions, `isqrt`, table interpolation, clamps, `max`, top `k` selection, are applied to completed reductions or elementwise, each a pure function of its integer inputs.)
3. *Batch independence.* Each token's computation reads only its own lane's cache and the weights; `bfp_in` is per token; hence prefill of `n` tokens as one matrix product equals `n` single token steps (8.3, 9.2).
4. *Total functions.* Every operator is defined for every input (saturation, clamps, flush rules; no division by zero: `R = 0`, `W = 0` and `Z = 0` are excluded or defined), so hostile weights change the **model**, never the determinism, and cannot cause undefined behavior.
5. *Table identity.* Tables are bytes bound by `model_id`; two hosts that agree on `model_id` hold the same tables.
6. *Coder.* The arithmetic coder is integer by construction ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 11).

What remains is **implementation correctness of integer kernels** (overflow, shift semantics, 128 bit emulation, limb decomposition, endianness, atomics). Those are what the conformance plan tests.

## 14.2 Hazard list and mitigations

| Hazard | Rule |
| :--- | :--- |
| signed overflow | all bounds are proven above; debug builds of every backend run the **wrap check** (each product and sum asserted inside its bound); a violation is `ERR_NL_NUMERIC_BOUND` in a debug or conformance run |
| shift amount `>= width` or negative | forbidden; use `shift_rne` (8.1); lowering never emits a hardware shift whose amount is data dependent without clamping |
| arithmetic versus logical shift | floor shift is arithmetic on signed types; unsigned types only for non negative values |
| `i128` on devices without it | emulate with `u64` pairs or `u32` limbs; conformance includes a limb width `32` fake backend |
| limb decomposition on integer matrix units | allowed iff the combined result equals the exact sum (tested bit for bit against the element wise reference) |
| integer atomics | allowed (associative); float atomics do not exist on the path |
| byte order | little endian loads by explicit byte assembly in portable code; GPU and big endian hosts convert |
| compiler auto vectorization or reassociation of integer code | harmless (exact), but overflow checks must not be optimized away: the wrap check is compiled as an explicit assertion build, not undefined behavior reliance |
| uninitialized or stale cache after seek | lane state is fully reset at block start (12.2) and `crc32c` of the block output detects any leftover |
| desynchronization from a bug | the per block **check records** (12.3) detect the first differing coding interval within `check_every` tokens |

## 14.3 Conformance plan (tests the build phase must implement; small versions first, rigorous in the final pass)

| Level | Test | Pass criterion |
| :--- | :--- | :--- |
| primitive vectors | the ORACLE vectors of 8.1, 8.5, 8.6, 11.2 plus generated cases: `rne_shr`, `rne_div`, `isqrt` (all values `0 .. 2^20`, powers of two, `2^k +- 1` up to `2^126`), `exp2_neg` for `u` in `0 .. 70 * 2^20` step `4099`, `sigmoid_q62`, `softplus_q16`, `silu` | equals the Python big integer oracle (Section 21) |
| table checks | generate `T` and `G` in Python at `prec = 90`, compare SHA-256 with 8.6 | digests equal |
| kernel vectors | `bfp_in`, `matvec` (all dtypes, random shapes `1 .. 300`, extreme values: all `+-2^48`, all `+-255 << t` for each `t`), `norm` (all kinds), `rope`, attention (window, sinks, gated), delta step (`dk, dv in {4, 16, 128}`), MoE route (ties, `E = 1`, `k = E`), CDF (random logits, `V in {257, 1000, 151936}`) | equals the oracle byte for byte |
| tiny model | a **synthetic model** `nl_tiny` (`2` layers hidden `64`, `4` heads `2` KV, FFN `128`, vocabulary `300`, plus a delta layer and a MoE layer variant) with weights from a stated PRNG (SplitMix64 with seed `0x56434D56`, BF16 bit patterns drawn uniformly over the window) and the standard tables; a trace of per token logits and CDF digests over `2000` tokens | digests equal between Python oracle, Vetra reference, each optimized backend |
| thread and order independence | the same run with `1 .. 64` workers, random row partitions and random reduction orders (fake order backend) and random lane counts | identical digests |
| device differential | `compress` on device A, `decompress` on device B for every pair in the test matrix: Vetra reference CPU, optimized CPU (AVX2, AVX-512, NEON, SVE as available), GPU backends (each vendor present), fake limb backend, Python oracle | decoded bytes equal the input; coded bytes equal across encoders |
| long soak | `10^6` tokens of a `nl_tiny` (or a mid size model when available): SHA-256 over all CDF tables compared across devices; random hostile restarts | equal |
| streaming independence | run with ring size `R = 2`, tiny expert cache, forced eviction and re-fetch, `lazy_chunk` verification, injected delayed I/O | identical digests |
| negative | flip one bit of the weights (caught by `lazy_chunk`), swap two tensors, wrong `model_id`, wrong table | rejected with the specified error, never a wrong decode |
| real model gate | on the owner's trained model: compress a corpus on the GPU machine, decompress on a CPU host; compare against the Python reference trace; report bits per byte | bit equal; ratio reported (not a pass threshold) |

The cross-host determinism run script of the HARNESS package (`cross_host_determinism.sh`) drives the device differential rows.

# 15. Backends: CPU, GPU, Accelerators

The kernels of Section 9 are written once in `.vtra` (the **reference backend**, exact, slow, the oracle of the build) and lowered per target through the portable backend model of [30](30-unified-compute-and-memory-backend-targets.md) (VBF lowering tables, `BackendCaps`, `__pipeline__` discovery, fallback order of Section 8 of that document: preferred accelerator, secondary accelerator, CPU SIMD native, CPU baseline JIT, interpreter; the fallback taken is reported as `E9926`, never silent). The numerics do not depend on the backend, so **any backend that passes the differential test (14.3) may carry any frame**.

## 15.1 Capability probe

The probe runs **at discovery and at mount** and produces, per device, the standard 128-byte `BackendCaps` plus the large class extension bits (**PENDING registration of the bits in [30](30-unified-compute-and-memory-backend-targets.md) Section 5, `flags` bits `13 .. 15` are free**): bit13 `int64_mad` (a 64 bit integer multiply-add or an emulation proven fast enough), bit14 `int_matrix_exact` (an integer matrix unit with `i32` accumulation: `int8` or `int4` inputs), bit15 `atomic_i64_add`. The probe then **runs the self test**: a fixed built-in vector set (`~64` KiB: a mini `matvec`, a `rne_div` table, an `isqrt` table, a CDF) executed on the device and compared with the embedded expected bytes. A device that fails is excluded with `ERR_NL_BACKEND_MISMATCH` (a driver bug or a bad emulation is caught before it can produce a frame that other hosts cannot read). The self test result is cached per (device, driver version).

## 15.2 Backend table

| Target id (doc 30) | Exact kernel strategy | Expected class (ESTIMATE) |
| :--- | :--- | :--- |
| reference (VVM interpreter / baseline JIT, any host) | element wise `i128` over `u64` limbs, the oracle | very slow; tiny models and conformance only |
| `x86_64_linux`, `x86_64_windows`, `x86_64_macos`, BSD rows (`x86_64_v3`: AVX2) | exponent bucketed `i64` accumulation, `vpmuldq` (`32 x 32 -> 64`) four lanes; `i128` only at the end of a row; AVX-512 (`vpmullq`, IFMA when present) doubles lanes; one row per thread, rows split across threads | `~1 .. 2 G` multiply-add per second per core |
| `aarch64_linux`, `aarch64_macos`, `aarch64_android`, ... (NEON; SVE2 optional) | `smull`/`smlal` `32 -> 64` widening multiply-accumulate, buckets in registers | `~1 G` per core |
| `riscv_vector` | `vwmul`, `vwadd` widening integer ops | not estimated |
| `nvidia_ptx`, `nvidia_sass` | `mul.wide.s32` / `mad.wide`, `i64` buckets in registers, `i128` combine with `add.cc`/`addc`; **integer atomics allowed**; **tensor cores (`IMMA` int8) only through the exact limb path 15.3**; never `HMMA`/`FP` paths | BF16 `i64` path `~1.5 K` bytes/s per `64` lanes of the dense reference; `group_q_eight` limb path `~90 K` |
| `amd_gcn`, `amd_rdna`, `amd_cdna` | `v_mad_u64_u32` / `v_mad_i64_i32`; CDNA `MFMA` int8 only through 15.3 | like NVIDIA, lower |
| `apple_agx_metal`, `apple_amx` | `mulhi` plus `mul` for `64` bit products; no float matrix unit on the path | not estimated |
| `intel_gpu_spirv` | `OpIMul`/`OpSMulExtended` | not estimated |
| `google_tpu_xla` | int8 matrix unit through 15.3 with `i32` accumulate (the host does the combine) | for `group_q_eight` and `group_q_four` images only |
| `aws_neuron` | integer matrix path through 15.3 if the compiler accepts it, else excluded by the probe | not estimated |
| **fake backends** (test only) | `fake_limb_narrow` (`i128` over `u32` limbs), `fake_order_random` (random reduction order, random partition, random worker count per call), `fake_wrap_check` (asserts every product and sum inside its bound), `fake_float_poison` (a build whose float units trap: proves no float is used), `fake_slow_stream` (random I/O delays and evictions) | prove the claims of Section 14 without hardware |

## 15.3 Integer matrix units: exact limb decomposition

A device with an `int8` multiply and `i32` accumulate (`IMMA`, `MFMA`, TPU) computes the exact `acc` of 8.3 by splitting. Activations `a` (`|a| <= 2^30`, a sign and `30` bits) into four unsigned limbs of `8` bits (`a = sum 2^(8 l) a_l`, `a_l in [0, 255]`) with the sign applied to the weight side, **groups of weights** of a `group_q_*` image (`q` is an `int8` already, the scale is applied per group after the integer sum, shifts exact) so `sum_i q_i a_{l,i}` per group is an exact `i32` (`g * 127 * 255 < 2^22`); the four limb results are combined `sum_l 2^(8 l) * part_l` in `i64`, multiplied by the group scale significand, shifted and added into the `i128` row total. Every step is an exact integer identity, so the result **equals** the reference `acc` (tested bit for bit). BF16 weights (`W = m << t`, `m < 256`) cannot use the matrix unit directly because the exponents differ inside a row: such an image runs the `i64` path, or is exported as `group_q_eight`/`group_q_four` **as a different model** (Section 1).

## 15.4 Placement of work

`$tier1_vram` holds the resident set and the ring for a GPU run; the router and sampling of CDFs may run on the device (all integer) or on the host; **the coder always runs on the host** (it is sequential and tiny) after the CDF (or after a device side symbol search for the decoder: the device returns the symbol index and the decoder updates its coder state). The device side symbol search and the host side coder use the same `cdf` definition (11.2), so splitting them cannot change a bit.

# 16. Security

| Threat | Rule |
| :--- | :--- |
| hostile image (headers, tables, offsets) | every field validated before use (Sections 4, 6.1): section bounds, overlap, alignment, `u64` overflow checks on every product and sum, derived sizes recomputed and compared, reserved bytes zero, record counts bounded (`tensor_count <= 2^20`, `layer_count <= 512`, name length `<= 96`), `param_count <= 10^10`, image `<= 2^35` bytes; no allocation sized by an unvalidated field; a failed mount leaves nothing mounted |
| hostile weights (values) | cannot break memory safety or determinism: decode is total (8.2), arithmetic is bounded (8.3); strict mode rejects flushed or saturated elements at install time; worst case the model is useless (poor ratio) |
| model substitution | `model_id` binds weights, shapes, tokenizer, tables; a frame under another id fails before decode; the Merkle leaf check refuses any chunk that does not hash to its leaf (swap, truncation, bit flip) before use; an attacker who controls the image **and** the frame can only produce a different valid pair, which a trust policy (signature, 5.5; a pinned allowed `model_id` list in the caller's policy) handles |
| hostile frame | validation order 12.5; every length checked in `u64` with overflow detection; a ratio cap `1024`; output cap from the caller; token ids outside the slice or special tokens rejected; `token_count` bounded by `max_positions`; block bodies bounded by the payload; no loops sized by a hostile field beyond the caps; time bomb: a frame that makes the decoder run `10^9` tokens is bounded by `raw_len` (output cap) and `token_count <= max_positions` per block, `block_count <= 2^24`, and the caller's `time_budget_ms` which aborts a decode with `ERR_NL_TIME_BUDGET` (a cooperative check each token; **PENDING**: the exact cancellation point semantics with `async_io`) |
| memory exhaustion | `nl_plan` computes the full requirement at mount and at lane admission; a lane is admitted only if its KV and state budget fit; no growth beyond the plan |
| side channels | the large class is **not** used on secrets: secret allocations are never compressed ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 1 rule 3); compression of attacker influenced data next to secret data in one block is the caller's classification duty (the engine compresses only the buffers it is given, one trust domain per frame); decode timing depends on the data (token count), not on weight values secret to the producer, since weights are not secret unless sealed |
| sealed weights | see 16.4 |
| frozen weights | mounted read only; a write through a view is `E8315` ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 1 rule 4) |

## 16.4 Sealed weights (flag bit3)

A model that must not be copied is sealed with the machinery of [20](20-compression-text-code-vlz-and-sealed-interplay.md) (per-install Ed25519 identity, signed and encrypted sealed binaries): the **data section chunks are AEAD encrypted** chunk by chunk (nonce = chunk index, key from the seal manifest, algorithm named by the seal, **PENDING owner confirmation of the AEAD**); the hashed region and the Merkle tree cover the **ciphertext**, so `model_id` identifies the sealed artifact; the header, descriptor, tables and tokenizer stay clear. A mount decrypts a chunk into a resident buffer on first touch after its leaf hash passes (verify then decrypt; a tag failure is `ERR_NL_SEALED_KEY` or `ERR_CMP_TAMPER`). Consequences: no zero copy, the resident set is decrypted memory (pinned, excluded from swap and from `$tier4_zram`, wiped at unmount), streaming still works (ring slots hold plaintext). A sealed image does not change the numerics: the plaintext chunks are the same bytes an unsealed image would have, so two hosts decoding the same frame need the same `model_id` of the **same** artifact (a sealed and an unsealed copy of one model have different identities by design).

# 17. Error Codes

Existing codes keep their meaning ([22](22-compression-determinism-errors-performance-and-tests.md) Section 3): `ERR_CMP_BAD_FRAME`, `ERR_CMP_CHECKSUM_MISMATCH`, `ERR_CMP_OUTPUT_LIMIT`, `ERR_CMP_DST_TOO_SMALL`, `ERR_CMP_BAD_PARAMS`, `ERR_CMP_MODEL_MISMATCH`, `ERR_CMP_TAMPER`, `ERR_CMP_NONDETERMINISTIC`, `ERR_CMP_QUOTA_EXCEEDED`, `ERR_CMP_OUT_OF_RANGE`. The band `E8380 .. E8399` is fully used, so the large class proposes a new band **`E8450 .. E8479`** (`NeuralLargeError`; the DATA block `E8400 .. E8499` lists `E8450` as the first free run, [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12; **PENDING owner confirmation and the registry row at the hookup step**), cross-mapped to `ERR_CMP_*` where an equivalent exists.

| Code | Name | Meaning | Maps to |
| --: | :--- | :--- | :--- |
| 8450 | `ERR_NL_BAD_IMAGE` | header, section, descriptor, layer table, tensor table or size rule invalid | `ERR_CMP_BAD_FRAME` |
| 8451 | `ERR_NL_UNSUPPORTED_CLASS` | unknown role, mixer, ffn kind, dtype, or a feature not in this version (diamond, attention experts) | `ERR_CMP_NOT_IMPLEMENTED` |
| 8452 | `ERR_NL_BAD_TOKENIZER` | vocabulary section invalid, byte map incomplete, digest mismatch, slice without byte tokens | `ERR_CMP_BAD_FRAME` |
| 8453 | `ERR_NL_BAD_TABLES` | math tables malformed or standard profile digest differs | `ERR_CMP_BAD_FRAME` |
| 8454 | `ERR_NL_BAD_WEIGHT` | strict mode: a weight element outside the window or a non finite pattern | `ERR_CMP_BAD_PARAMS` |
| 8455 | `ERR_NL_WEIGHT_TAMPER` | a chunk does not hash to its leaf, or the tree root differs | `ERR_CMP_TAMPER` |
| 8456 | `ERR_NL_MEMORY_BUDGET` | pinned set, ring, KV or state plan exceeds the budget (the message carries the numbers) | `ERR_CMP_QUOTA_EXCEEDED` |
| 8457 | `ERR_NL_CONTEXT_FULL` | position or token count above `max_positions` | `ERR_CMP_OUT_OF_RANGE` |
| 8458 | `ERR_NL_PREDICTOR_DESYNC` | a check record differs: encoder and decoder predictors disagree | `ERR_CMP_NONDETERMINISTIC` |
| 8459 | `ERR_NL_NUMERIC_BOUND` | a wrap check assertion (debug and conformance builds) | `ERR_CMP_NONDETERMINISTIC` |
| 8460 | `ERR_NL_SHARD_MISSING` | the resolver cannot provide a shard | `ERR_CMP_NOT_FOUND` |
| 8461 | `ERR_NL_STREAM_IO` | a read of a weight extent failed or came back short | `ERR_CMP_NOT_FOUND` |
| 8462 | `ERR_NL_BACKEND_UNAVAILABLE` | requested backend absent or its capability bits insufficient | none |
| 8463 | `ERR_NL_BACKEND_MISMATCH` | the self test or a differential check of a backend failed | `ERR_CMP_NONDETERMINISTIC` |
| 8464 | `ERR_NL_PRIMER_INVALID` | primer record invalid or token count above the cap | `ERR_CMP_BAD_PARAMS` |
| 8465 | `ERR_NL_SLICE_INVALID` | head slice id unknown or malformed | `ERR_CMP_BAD_PARAMS` |
| 8466 | `ERR_NL_SIGNATURE` | signature present but invalid | `ERR_CMP_TAMPER` |
| 8467 | `ERR_NL_SEALED_KEY` | sealed image and no key, or AEAD failure | `ERR_CMP_TAMPER` |
| 8468 | `ERR_NL_POLICY` | mode `large` requested but no model mounted or receiver cannot decode | `ERR_CMP_MODEL_MISMATCH` |
| 8469 | `ERR_NL_TIME_BUDGET` | the caller's time budget expired (cooperative abort; no partial frame is returned) | `ERR_CMP_ASYNC_CANCELLED` |
| 8470 | `ERR_NL_LANE_STATE` | lane used out of order (step after finish, wrong block) | `ERR_CMP_BAD_PARAMS` |
| 8471 .. 8479 | reserved | | |

# 18. API

Names are function based and carry no digits; every status is a numeric code (zero is success), callers pass buffers or handles and the engine opens no file or socket (the shard resolver and the I/O submit function are caller supplied callbacks). Package `compression/neural_large` (Section 20).

```text
# image and identity
nl_image_inspect(&[uint8] header_bytes, &NlImageInfo info) -> int64                 # header + descriptor only (first 4 KiB), no I/O
nl_mount(&NlMount m, &NlResolver res, &[uint8] model_id, &NlMountOptions opt) -> int64   # Section 6.1; opt: verify_mode, strict, budgets, pin_quota
nl_unmount(&NlMount m)
nl_image_verify(&NlResolver res, &NlVerifyReport rep) -> int64                      # full_upfront; returns model_id, counts of flushed/saturated weights
nl_model_id(&NlMount m, &[uint8] out32)
# planning
nl_plan(&NlMount m, &NlBudget b, uint64 pending_blocks, uint64 block_len, &NlPlan p) -> int64     # lanes, ring, expert cache, estimated time
nl_stream_plan(&NlMount m, &NlPlan p, uint64 step, uint64 layer, &NlExtentList want, &NlExtentList drop) -> int64   # pure function (6.4)
# session and lanes
nl_session_open(&NlSession s, &NlMount m, &NlPlan p, &NlTransferPolicy pol) -> int64
nl_primer_prepare(&NlSession s, uint64 primer_id) -> int64                          # computes the shared primer KV once
nl_lane_begin(&NlSession s, &NlLane l, uint64 block_index) -> int64
nl_lane_step(&NlSession s, &NlLane l, &CdfView out) -> int64                        # advances the model one token, fills the integer CDF
nl_lane_feed(&NlSession s, &NlLane l, uint64 token) -> int64                        # feeds the coded token (encode) or decoded token (decode)
nl_lane_prefill(&NlSession s, &NlLane l, &[uint32] tokens, &NlCdfSink sink) -> int64   # encoder: whole block as matrix products, yields every CDF
# codec
nl_encode(&NlSession s, &[uint8] src, &[uint8] dst, &CmpRes r) -> int64             # frame (codec 39) from raw bytes: filter, segment, blocks, directory, checks
nl_decode(&NlSession s, &[uint8] frame, &[uint8] out, &CmpRes r) -> int64
nl_decode_block(&NlSession s, &[uint8] frame, uint64 block_index, &[uint8] out, &CmpRes r) -> int64   # seek: one block by directory
nl_frame_inspect(&[uint8] frame, &NlFrameInfo info) -> int64                        # params + directory validation without a model
# components usable alone (and by the conformance suite)
nl_cdf_build(&[int64] logits, uint64 n, uint64 total_bits, uint64 frac_bits, &[uint32] freq, &[uint32] cdf) -> int64
nl_int_*  nl_table_*  nl_kernel_*                                                   # primitives of Sections 8 and 9
# backends
nl_backend_probe(&NlBackendList out) -> int64 ; nl_backend_selftest(uint64 device) -> int64
# policy
nl_policy_decide(&NlTransferPolicy pol, &NlPayloadClass cls, &NlCalibration cal) -> uint64   # codec id to use (38 or 39) for the next frame group
```

Engine registration: codec `39` is registered with the same predictor hook table as codec `38` (`reset`, `predict`, `update`) in the sense of [19](19-compression-llm-weights-kv-and-neural-codec.md) Section 16, but the large class owns its session and lanes (`nl_session_*`) because its state is far larger than `CmpTf`; `cmp_decode_ctx` dispatches codec `39` frames to `nl_decode` when a session is registered in the context (`cmp_ctx_register_large`) and answers `ERR_CMP_UNKNOWN_CODEC` otherwise.

# 19. Test Plan

Fast build first (small real tests with independent oracles), rigorous tests in the final pass. Test case names carry no digits or phase words. Known answers come from the Python oracle of Section 21 (stdlib `int` arithmetic, independent of the Vetra code).

| Case (file in `vetra/tests/platform/vvm/compression/`) | Content |
| :--- | :--- |
| `cmp_large_int_ops` | 8.1 operators: ORACLE vectors, exhaustive small ranges, boundary cases, `isqrt` near `2^126`, `shift_rne` extremes |
| `cmp_large_tables` | `T` and `G` regenerated by the oracle and digests of 8.6; `exp2_neg`, `sigmoid`, `softplus`, `silu` vectors |
| `cmp_large_weight_decode` | every dtype: all `65536` BF16 patterns against the oracle (flush, saturate, NaN, infinity), half, micro floats, group dtypes |
| `cmp_large_matvec` | random and extreme matrices, all dtypes, exponent bucket path versus element wise reference versus limb path |
| `cmp_large_kernels_norm_rope` | norm kinds, `qk_norm`, rope tables and rotation |
| `cmp_large_attention` | window, sinks, ring, gated, latent absorbed form, GQA mapping, softmax weights |
| `cmp_large_delta_step` | the recurrence of 9.8 against the oracle (state after `64` tokens), conv state, decay bounds |
| `cmp_large_moe_route` | tie breaking, `k = E`, `E = 1`, all `gate_kind`, tied pools, deltas, grid |
| `cmp_large_cdf_coder` | 11.2 vectors, `V` in `257, 4096, 151936`, `total_bits` `24 .. 30`, coder round trip, flush and padding rules |
| `cmp_large_tiny_model_trace` | the synthetic `nl_tiny` model: per token CDF digests equal the oracle trace; encode, decode round trip of text and random bytes |
| `cmp_large_image_mount_hostile` | header and table mutations (every field), truncations, overlaps, shard boundary crossing, size lies, reserved bytes, huge counts |
| `cmp_large_identity` | Merkle root and `model_id` vectors, odd chunk counts, one chunk, `lazy_chunk` detects a flipped bit before use, tampered index |
| `cmp_large_frame_hostile` | params and directory mutations, token id out of slice, special token, crc and check record flips, ratio and output cap |
| `cmp_large_block_seek` | decode of every single block by directory equals the slice of the full decode; primer on and off |
| `cmp_large_lane_independence` | lanes `1, 2, 7, 64`, completion order shuffled, identical bytes; prefill versus token by token equal |
| `cmp_large_stream_plan` | the prefetch schedule as a pure function (ring wrap, MoE expert order, distance `D`), forced eviction run gives identical digests |
| `cmp_large_kv_ring` | ring slot rule, sinks never overwritten, position rebasing absent, spill and recall byte exact |
| `cmp_large_backend_differential` | reference versus optimized CPU versus fake backends (`fake_limb_narrow`, `fake_order_random`, `fake_wrap_check`, `fake_float_poison`, `fake_slow_stream`); real GPU rows run only when the device exists (otherwise SKIP, never fail) |
| `cmp_large_policy` | `large_auto` decisions on synthetic calibrations, mixed codec `38` and `39` frames in one transfer, receiver capability fallback |
| `cmp_large_desync_detect` | a deliberately perturbed table in the decoder is detected at the first check record |

Final pass (rigorous): `10^6` token soak digests, the device matrix of 14.3, fuzzing of image and frame parsers, real model ratio report. Cross-host determinism script `cross_host_determinism.sh` (HARNESS package) runs encode on one host and decode on another.

# 20. Work Packages for the Build Phase

All code is `.vtra`; each package is a folder directly under `vetra/platform/vvm/compression/neural_large/` (the large class is one package family with nested sub-modules, each with its own `vpi.vtra`, `$export` and dot paths; no `src` folders, no flat piles of files). The existing small class stays in `compression/base/neural` (read only for the build). Documentation of each module lives under `docs/.vetra/platform/vvm/compression/neural_large/<path>/` (INTERFACES, FORMAT, GAPS), never inside `vetra/`. Shared files (`compression/vpi.vtra` export list, `registry.vtra` codec id `39`, `errors.vtra` band, test lists) are edited only at the hookup step by one agent.

| Package (folder under `neural_large/`) | Content | Depends on | Ledger rows | Tests |
| :--- | :--- | :--- | :--- | :--- |
| `intmath` | wide integer (`u64` limb pairs and `u32` fallback), `rne_shr`, `rne_div`, `shift_rne`, `isqrt`, `sat`, bound asserts (wrap check build) | none | 132, 271 | `cmp_large_int_ops` |
| `tables` (sub: `exp`, `log`, `rope`, `profile`) | table readers, digest check, `exp2_neg`, `nat_to_u`, `sigmoid`, `softplus`, `silu`, rope lookup | `intmath` | 132, 108 | `cmp_large_tables` |
| `weights` (sub: `decode`, `group`) | exact weight decode for every dtype, `bfp_in` | `intmath` | 120, 272 | `cmp_large_weight_decode` |
| `image` (sub: `header`, `descriptor`, `layers`, `tensors`, `vocab`, `sections`, `primers`, `slices`) | all formats of Sections 2 to 4, 7.1, 10.4, 11.1 with strict validation | `intmath` | 063 to 066 (roles), 107, 120, 174, 230, 235, 272, 302 | `cmp_large_image_mount_hostile` |
| `identity` (sub: `merkle`, `verify`, `marker`, `sign`) | chunk tree, `model_id`, verify modes, markers, signature check | `image`, SHA-256 and Ed25519 from `$sc` | 302 | `cmp_large_identity` |
| `mount` (sub: `views`, `tiers`, `stream`, `pin`, `cold`, `seal`) | zero copy views, shard resolver interface, tier plan, `nl_stream_plan`, pinning, cold copies, sealed chunks | `image`, `identity`, `vmem_tiers`, `async_io`, sealed engine | 229, 235 | `cmp_large_stream_plan`, `cmp_large_identity` |
| `kernels` (sub: `matvec`, `norm`, `rope`, `attention`, `latent`, `delta`, `ffn`, `moe`, `grid`, `head`) | Section 9 and 11.1 kernels over the reference backend | `intmath`, `tables`, `weights`, `kv` | 063 to 066, 108, 211, 220 to 231, 261 to 265, 270 to 272, 275 to 281, 283, 284, 289 to 291 | the kernel cases |
| `kv` (sub: `entries`, `ring`, `spill`, `state`) | int cache formats, ring, sinks, spill and recall, delta and conv state | `intmath`, `kvcache` policy | 067, 220, 221, 263, 275, 281 | `cmp_large_kv_ring` |
| `cdf` | `nl_cdf_build`, symbol search, the coder with `total_bits`, slices | `intmath`, `tables`, `image.slices` | 132, 217, 291 | `cmp_large_cdf_coder` |
| `vocab` (sub: `segment`, `trie`, `merges`) | segmentation policies, byte fallback, round trip checks | `image.vocab` | 207, 209, 218, 219, 240 | `cmp_large_frame_hostile` (token cases) |
| `lane` | lane state, token step, prefill, primer sharing | `kernels`, `kv`, `cdf` | 211, 226, 227 | `cmp_large_tiny_model_trace`, `cmp_large_lane_independence` |
| `frame` (sub: `params`, `directory`, `check`) | codec `39` frame encode and decode, validation order, check records | `lane`, `cdf`, shared frame code | 302 (identity), 107 | `cmp_large_frame_hostile`, `cmp_large_block_seek`, `cmp_large_desync_detect` |
| `planner` (sub: `memory`, `batch`) | `nl_plan`, lockstep lane driver (reuses the `neural_blocks` driver when that package has landed) | `frame`, `mount` | 229 | `cmp_large_lane_independence` |
| `policy` | `NlTransferPolicy`, calibration, decision, capability handshake record | `frame`, `planner` | none (owner decision) | `cmp_large_policy` |
| `backend` (sub: `probe`, `selftest`, `fake`, `differential`) | capability probe, embedded self test, fake backends, differential harness; real device lowering belongs to `platform/vdk/backends/*` (separate owner) | `kernels`, doc 30 | 132 | `cmp_large_backend_differential` |

Order of waves: (1) `intmath`, `tables`, `weights`, `image`, `vocab`, `cdf` in parallel; (2) `identity`, `kv`, `kernels`; (3) `mount`, `lane`; (4) `frame`, `planner`, `policy`, `backend`; (5) hookup (registry id `39`, error band, export lists, `run.sh`). Gate: nothing beyond wave one starts before the Python oracle and the `nl_tiny` vectors exist (Section 21), because every kernel test compares against them.

# 21. Python Side Contract

Location: `.dmp/.compress/.build/` next to the existing `vetra_nc` package (stdlib only for the oracle; `torch` and `numpy` optional for training and fast reference). The owner trains on a GPU machine; **large weights are never committed**: only the generator code, the tiny synthetic image `nl_tiny` (`< 2 MB`) and JSON vectors are small enough to travel. Nothing under `vetra/` or `docs/` references this directory beyond this contract.

| New module (package `vmc` inside `.build`) | Role |
| :--- | :--- |
| `ints.py` | the operators of 8.1 over Python `int` (the oracle; slow, exact) |
| `tables.py` | generator of `T`, `G`, rope tables with `decimal` (`prec 90`, Machin `pi`); prints the digests of 8.6 |
| `weights.py` | decode of every dtype per 8.2, flush and saturation audit counters |
| `safetensors_in.py` | reader of the safetensors layout without the `safetensors` library: `8` byte little endian header length `N`, `N` bytes of JSON (tensor name to `{dtype, shape, data_offsets}` and `__metadata__`), then the raw data; dtype strings `BF16`, `F16`, `F32`, `F8_E4M3`, `F8_E5M2`, `I8`; offsets validated; mmap based so a `20 GB` file is read without loading |
| `image_writer.py` | writes the VMCW image (Sections 2 to 4): descriptor from a model config, layer table, tensor records (sorted, aligned, shard splitting), name pool, math tables, vocabulary from `tokenizer.json` (vocabulary strings to bytes via the byte level BPE alphabet inverse map, merges list, byte map, specials flagged), primers, head slices, chunk index, Merkle `model_id`; optional sealing and signing hooks |
| `export.py` | the exporter CLI: `export.py --model-dir <dir with config.json, model.safetensors shards, tokenizer.json> --out <base> --class dense|moe|hybrid --wlo 32 --whi 8 --fr 24 --logit-bits 16 --shard-size 4G` and conversions: Qwen style `q_norm`/`k_norm`, fused qkv and gate-up (`layout_kind`), KDA `A_log -> exp(A_log)` baked (`kda_decay_rate`), `dt_bias`, conv kernels, o_norm, absorbed latent matrices, `embed_baked` (cs:290), scale constants `attn_scale_q`, `norm_eps` rational, `rope` table with the model's scaling |
| `reference.py` | the **reference inference**: the exact algorithms of Sections 8, 9, 10, 11 in Python `int` (slow; for `nl_tiny` and mid models), producing logits, CDF, and the per token digest trace; a `fast` mode with numpy `int64` limb splitting (and, on a GPU box, `float64` matmuls over limbs, exact while every partial sum stays below `2^53`: limbs of `15` bits and rows of at most `2^20` give `2^50`) used only to validate large models faster; it must agree with the pure Python mode on `nl_tiny` before use |
| `codec.py` | encode and decode of codec `39` frames (12) with the reference model, byte identical to the Vetra engine on the shared vectors |
| `validate.py` | validation gates: (a) ORACLE vectors; (b) table digests; (c) image self check (mount, tree, tensor shapes against the descriptor); (d) **numerics-faithful evaluation**: bits per byte of the integer reference on held out text versus the floating point model (`torch`, BF16) on the same text, reported with the saturation counters (`act` clamps at `R_MAX`, flushed weights, saturated weights); acceptance is a **report** with the owner's threshold **PENDING** (suggested gate: integer bits per byte within `0.5 percent` of the float model; if worse, raise `act_frac_bits` or lower `wlo`, re-export); (e) round trip of a corpus through `codec.py`; (f) hostile image and frame sweeps |
| `make_tiny.py` | builds `nl_tiny` deterministically (SplitMix64 seed `0x56434D56`; variants dense, delta, MoE) and the JSON vectors `vectors/nl_*.json` that the Vetra test fixtures copy |
| `train_large.py` (optional) | trainer notes for the owner's GPU machine: the model is trained in BF16 with `torch` as usual; **training does not need the integer numerics**; optional quantization aware fine tuning with straight through rounding of activations to the `FR` grid and the `bfp_in` rule, and weight flush at `2^-wlo`, narrows the gap measured in (d) |

Exporter rules that make the Vetra mount accept the image: weights flushed to zero below `2^-wlo` and clipped above `2^(whi+1)` **by the exporter** (so the float model evaluated in (d) is the flushed one); `param_count` equals the element sum; every tensor `64` aligned; layer extents contiguous; no data extent across a shard boundary; the descriptor `attn_scale_q`, eps and rope constants written as integers computed by the oracle; `tokenizer_hash` and `math_tables_digest` computed over the written sections; `model_id_claim` equals the Merkle `model_id`.

# 22. Ledger Coverage of the 49 `neural_model_class` Rows

Ledger rows [`../../engines/ledger/compress_sources.tsv`](../../engines/ledger/compress_sources.tsv), package `neural_model_class` (work package `MODEL`; the three rows `cs:210`, `cs:266`, `cs:288` stay `out_of_scope_python`: the training recipe of another class and two Python reference classes; the Python side of this document replaces what they would have been used for). Status becomes `design_done` (the design is written; code is the later build phase). **Rows marked `(limit)` are designed as an explicit scope decision, not as a built feature.**

| Rows | Requirement | Where designed |
| :--- | :--- | :--- |
| cs:063, 064, 065, 066 | KDA diagram, projections, three steps, tensor shapes | 3.1.1, 9.8, roles `28 .. 42` (4.4) |
| cs:067 | hybrid `3:1`, `75 percent` KV claim, `6.3x` decode claim | 3.1, 3.5, 10.1 (claims stay the source's, not measured) |
| cs:107, 174 | exact Qwen3 shapes | 2, 3.5 (descriptor instance) |
| cs:108 | per head q and k norm before rope | 2 (`qk_norm`), 9.3, 9.5 |
| cs:120 | fused q, k, v and gate, up layouts, row panels | 4.3 (`layout_kind 1, 2, 3`) |
| cs:132 | math kernels (GEMV, norm, rope, softmax, `logits_to_cdf24`) | 8, 9, 11.2 (integer forms; the assembly is waived, no float) |
| cs:207, 209, 211, 217, 218 | modality predictors, unified vocabulary, modality embedding, 3D rope, vocabulary partition, slice restricted head, token allocation | 3.4, 11.1 (head slices); `(limit)`: image and audio modalities and 3D positions are not features of a lossless text codec (rule of 19 Section 14); a modality is a separate `model_id` and a slice |
| cs:219 | all languages: byte level BPE, UTF-8 fallback | 7 (byte tokens guarantee any stream), 21 (trainer side: temperature balanced sampling is a data recipe) |
| cs:220, 226, 227, 275, 276, 277 | sequence model choice, macro block pattern, `24` layer blueprint, KDA plus SWA interleave, layer counts | 3.1, 3.5 (layer program), 10.2 |
| cs:221, 270, 271 | KDA state size, state in registers, KDA determinism lock | 9.8, 10.5, 8, 14 (integer state replaces `FP32` plus `expf`); `i32` state option PENDING |
| cs:225 | FFN-MoE versus attention-MoE, modality pinned attention experts | 9.7 (FFN MoE designed); `(limit)`: attention experts are not in version 1 (`ERR_NL_UNSUPPORTED_CLASS`), the deterministic pinned selection is a block level choice recorded in the frame if the owner wants it (PENDING) |
| cs:228, 229, 231 | cross layer expert tying, size tables, tied base plus low rank deltas | 3.2 kind `4`, 3.3, 4.5, 9.7 |
| cs:230, 235 | dimension choice, exact parameter and file size breakdown | 2 (descriptor), 3.5, 4.3 (`param_count` rule, size accounting 4.5) |
| cs:236, 289, 290, 291 | factorized embedding and head, grouped nonlinear head, baked `o2`, entropy scaled softmax | 3.4, 11.1, 11.1.1 (`logit_scale_q` fixed; a learned `entropy_alpha` is baked into the weights by the exporter) |
| cs:240 | Viterbi optimal tokenization | 7.3 (`segment_viterbi`, encoder only) |
| cs:261, 262, 263, 264, 265 | DeltaNet family, hybrid stacks, inference cache, update, operation mapping | 3.1, 3.1.1, 9.8, 10; `(limit)`: Gated DeltaNet-2 and the cross layer CLER and CLVR variants are not in version 1 (`mixer` kinds are data: a new kind is a new id plus an exporter and kernel, PENDING owner choice) |
| cs:272 | fused KDA tensor layout in the bin | 4.3, 4.4, 21 (exporter) |
| cs:278, 279 | bipartite combinatorial FFN, per virtual expert scale and shift, pool tying | 3.2 kind `5`, 9.7 |
| cs:280 | diamond factored experts | 3.2 kind `6`; `(limit)`: activation placement PENDING, mount rejects until confirmed (9.7) |
| cs:281 | cache footprint cuts: YOCO, rectangular state, token shift, INT8 SWA KV, shared cuckoo Markov table | 3.2 (`kv_share_from`), 2 (`kda_key_dim` != `kda_value_dim`), 9.8 (`kda_conv_width 2` with a fixed kernel is a token shift), 10.1 (`kv_format 2`); `(limit)`: the shared cuckoo Markov table is the `neural_mixing` package, not a model class feature |
| cs:283, 284 | SW-MLA latent KV, window pyramid, low rank up projections, nonlinear decoupled K and V | 3.1 kind `3`, 9.5 (absorbed latent form), 3.1 (`window` per layer is the pyramid; low rank up projections are two ordinary products); `(limit)`: nonlinear decoupled K and V (ReLU squared, HardSwish) are expressed only as ordinary layers of `ffn_act 2` and `3`, not as an attention internal |
| cs:302 | the `VTR1` bin layout | 4 (the VMCW image replaces the `VTR1` and Qwen flat layouts; every field of `VTR1` has a descriptor or tensor record counterpart: `hidden`, `layers`, `vocab`, `emb_dim`, `lm_head_groups` in 2 and roles `48 .. 51`) |

# 23. Pending Items and Cross-Links

**PENDING owner confirmation (none of these block the design; each has a stated default):** (1) codec id `39` and the error band `E8450 .. E8479`; (2) the backend capability bits `13 .. 15` of `BackendCaps.flags`; (3) the AEAD of sealed weights; (4) an `i32` recurrent state option; (5) the diamond expert activation placement (`ffn_kind 6` rejected until then); (6) attention experts and the CLER/CLVR delta variants; (7) the numerics-faithful acceptance threshold (suggested `0.5 percent`); (8) the cooperative cancellation point of `ERR_NL_TIME_BUDGET`; (9) whether the weight window defaults (`wlo 32`, `whi 8`) and `FR 24` fit the owner's model (the exporter audit of Section 21 reports flush and saturation counts; the fields are per image, so a model that needs `whi 12` simply says so).

**Not designed here (stated):** training; attention internal nonlinear experiments; floating point fast paths (any such path would be a different codec with a different determinism argument); multimodal lossless coding.

Cross-links: [`16`](16-compression-engine-scope-and-layering.md) · [`17`](17-compression-codec-catalog-and-frame-formats.md) · [`18`](18-compression-stores-and-selection-policy.md) · [`19`](19-compression-llm-weights-kv-and-neural-codec.md) · [`20`](20-compression-text-code-vlz-and-sealed-interplay.md) · [`21`](21-compression-vmem-integration.md) · [`22`](22-compression-determinism-errors-performance-and-tests.md) · [`24`](24-compression-gap-list.md) · [`30`](30-unified-compute-and-memory-backend-targets.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../../engines/compress-sources-build-plan.md`](../../engines/compress-sources-build-plan.md) · [`../../conventions/caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md)
