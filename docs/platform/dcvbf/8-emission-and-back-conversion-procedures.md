# DCVBF: EMISSION, VERIFICATION AND BACK-CONVERSION PROCEDURES

- **NOTE**: Step-by-step procedures for the writer (source to DCVBF), for lowering (no VC), for the decompiler (DCVBF to source), and for the order of checks. Cryptographic details are in [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md); authorization rules in [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md); commands in [`13-cli-commands.md`](13-cli-commands.md).
- **NOTE (status)**: DESIGN; no implementation. The procedures are those of DCVBF 2.0: the text segments are emitted as two VLZ streams and decoded `RTX1` before `RTX2`. Error names are `DcvbfError` ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)) and `VcError` ([`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md)).

## Table of Contents

1. [Roles and Inputs](#1-roles-and-inputs)
2. [Emission (Writer)](#2-emission-writer)
3. [Lowering Without a VC](#3-lowering-without-a-vc)
4. [Back-Conversion (Decompiler)](#4-back-conversion-decompiler)
5. [Verification of Recovered Source](#5-verification-of-recovered-source)
6. [Partial Recovery (Tier 1 Only)](#6-partial-recovery-tier-1-only)
7. [Failure Semantics](#7-failure-semantics)
8. [Cross-Links](#8-cross-links)

---

# 1. Roles and Inputs

| Role | Needs |
| :--- | :--- |
| writer (`vetra dcvbf emit`) | the source files, the compiler, the recipient VC list, the writer's trust store, `OsCsprng` |
| lowering (VRE, `vetrac`) | the DCVBF module only |
| decompiler (`vetra dcvbf decompile`) | the DCVBF module, a private key that opens a wrap, the VC chain of that key, the trust store; for sealed payloads the seal agent ([`11-relation-to-sealing.md`](11-relation-to-sealing.md)) |

# 2. Emission (Writer)

| Step | Action | Failure |
| :-: | :--- | :--- |
| 1 | compile the sources as for plain VBF; keep the source tree, the names of every named thing (with the uid the writer ASSIGNED to it), the literal tokens, the trivia, the import statements, the list of items removed from the core, and the source map from the front end | compilation error as usual |
| 2 | write the core sections exactly as the plain VBF writer does (uids ASSIGNED by the canonical traversal); compute `plain_core_hash`; enumerate the DCVBF uid space from the decoded core ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 1.1) | none |
| 3 | require every source file to be UTF-8 without NUL bytes and every name to be in the validated symbol set (`[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes) | `ERR_DCV_SOURCE_INVALID` naming the file and identifier; nothing is rewritten |
| 4 | serialize the structure sections `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RAST`, `RIMP`, `RRES` (and `RLNK(64)`, `RALT(65)`, `RDER(66)` when present; omit empty ones; keys are uids, node kinds are 16-bit construct codes, framed in unified 64-bit `[CLS:8 \| Header:24 \| Payload/IDs:32]` words across `0x81`–`0x84` and UVCF `Domain 26` subtype `3`, `N=64` bulk arrays `[Count:32 \| Value:32]`) and the **canonical text layout** segments S1 to S8, split at the tier boundary into the plaintexts of `RTX1` (S1 to S3) and `RTX2` (S4 to S8); compute `canon_sha256` by printing with the canonical formatter and the layout script against the original (level per request) | `ERR_DCV_EMIT_FAILED`; `ERR_DCV_FORMATTER_MISMATCH` when level 1 or 2 is requested and no formatter exists |
| 5 | **self-check the claimed fidelity**: print the tree, compare with `canon_sha256`; apply the layout script, compare with `sha256`; recompile the tree and compare `plain_core_hash` (a writer never claims a level it has not just verified) | `ERR_DCV_FIDELITY_UNMET`, `ERR_DCV_CORE_MISMATCH` |
| 6 | draw `K`, `rec_id`, nonce prefixes from `OsCsprng`; derive `K1`, section keys, commitments | `ERR_CRYPTO_ENTROPY_FAILURE` as cause of `ERR_DCV_EMIT_FAILED` |
| 7 | inner-compress: `RTX1` with VLZ `dict_id 1`, `RTX2` with VLZ `dict_id 2` (primed with the `RTX1` plaintext), both with the reference encoder; structure sections optionally; then encrypt every section in segments with the core hash of the final DCVBF module (computed with bit 12 set) | none |
| 8 | build `DCVM` (`dcv_major 2`, `recovery_features` including bit 3 `INNER_VLZ`, entries with `inner_comp`, `enc_len`, `raw_len` and `pt_sha256` of the raw, decompressed plaintexts) and compute its SHA-256 | none |
| 9 | **validate every recipient VC** under the writer's trust store with the algorithm of [`../seal/14-vc-chains-trust-stores-and-validation.md`](../seal/14-vc-chains-trust-stores-and-validation.md): chain, validity at emission time, `source-recovery` scope, constraints match this module (name path, publisher, `plain_core_hash`), `recovery_max_tier`, revocation; a recipient that fails is **refused**, never wrapped | `VcError` as cause of `ERR_DCV_RECOVERY_DENIED` |
| 10 | create wraps (`DCVW` records, or container-level records when sealing) | none |
| 11 | assemble the module: header (96 bytes) with `required_features` bit 12, `flags` `HAS_DEBUG` set (a non-core section is present), the variable section table (kinds 48 to 59 with outer compression 0), payloads in ascending kind order; compute `core_hash` and `full_hash` with the VBF v2 formulas | none |
| 12 | zeroize `K`, `K1`, section keys, plaintext buffers | none |
| 13 | run the verifier (checks 1 to 18) on the produced bytes | any failure is an internal error `ERR_DCV_INTERNAL` |

The writer **never** stores `K` anywhere except inside wraps. If no recipient is given and `recovery_policy` is 1, the writer refuses (`ERR_DCV_NO_WRAP`), because the module would be unrecoverable by anyone; `recovery_policy` 0 is the explicit form of that intent.

# 3. Lowering Without a VC

| Step | Action |
| :-: | :--- |
| 1 | VBF reading algorithm steps 1 to 4 ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md)): 96-byte header, variable section table, leaf hashes (the recovery sections are hashed like every section), `core_hash`, `full_hash` |
| 2 | parse the core sections; run checks 2 to 16; skip 17 on request; check 18 (structure only) may run |
| 3 | lower exactly as plain VBF ([`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md)) |

No key, no VC and no seal agent is involved; the content of kinds 48 to 63 is never decrypted or interpreted beyond the structure check. A module whose `DCVM` has an unknown `recovery_features` bit or an unsupported `dcv_major` **still lowers**.

# 4. Back-Conversion (Decompiler)

The order is fixed. The first failure stops the run with one `DcvbfError` (cause: the lower-level error).

| Step | Action | Failure |
| :-: | :--- | :--- |
| 1 | read the module: container, hashes, checks 1 to 18 | `ERR_DCV_MANIFEST_INVALID` or the VBF error |
| 2 | `DCV` declared, `DCVM` present, `recovery_policy` is 1, `dcv_major` and `suite_id` supported, required features known | `ERR_DCV_NOT_RECOVERABLE`, `ERR_DCV_UNSUPPORTED_VERSION`, `ERR_DCV_UNSUPPORTED_FEATURE` |
| 3 | sealed payload: verify the container V1 to V8 and `dcvbf_extra_hash` against the signed tag `0017` | `ERR_DCV_BIND_MISMATCH` |
| 4 | **authorization**: validate the presenter's VC chain with the algorithm of the VC set and apply the rules of [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) (scope, constraints against this module, `recovery_authority`, tier, subject key, revocation, dual control) | `ERR_DCV_RECOVERY_DENIED` with a `VcError` cause |
| 5 | **write the audit entry** `recovery_requested` (before any key is used); if the audit sink fails, stop | `ERR_DCV_AUDIT_FAILED` |
| 6 | select the wrap records whose `recipient_key_id` matches a key the presenter holds; unwrap (direct), or collect `threshold` shares (share), or ask the release service (service) | `ERR_DCV_NO_WRAP`, `ERR_DCV_SHARE_INSUFFICIENT`, `ERR_DCV_DECRYPT_FAILED` |
| 7 | recompute the commitment of the unwrapped tier key and compare in constant time | `ERR_DCV_KEY_COMMIT_FAILED` |
| 8 | derive section keys; decrypt every section of the permitted tiers segment by segment, **`RTX1` first**; decompress when `inner_comp` is 1 or 2 within the ratio cap (`RTX1` with VLZ dictionary 1, then `RTX2` primed with the `RTX1` plaintext, dictionary 2) | `ERR_DCV_DECRYPT_FAILED` (uniform); `ERR_DCV_UNSUPPORTED_FEATURE` for an unknown `dict_id`; `ERR_DCV_RESOURCE_LIMIT` for the ratio cap |
| 9 | SHA-256 of each raw (decompressed) plaintext equals `pt_sha256` | `ERR_DCV_PLAINTEXT_MISMATCH` |
| 10 | split the text streams into their segments S1 to S8 by counting NUL terminators, parse the sections and apply the static checks of [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 11 (name table ascending by uid, `core_uid_count` equal to the enumeration of the decoded core, every `uid_ref` in range, segment counts consume the text exactly) | `ERR_DCV_SOURCE_INVALID` |
| 11 | verify the recovered source (Section 5) | `ERR_DCV_CORE_MISMATCH`, `ERR_DCV_FIDELITY_UNMET`, `ERR_DCV_FORMATTER_MISMATCH` |
| 12 | print the source files to the output (memory or the path the policy allows); the seal agent never writes recovered source to disk unless export rules allow ([`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5) | policy error |
| 13 | write the audit entry `recovery_completed` (outcome, level reached, section list, hashes of the outputs); zeroize keys and plaintext buffers | `ERR_DCV_AUDIT_FAILED` makes the command report failure and the output must be withdrawn when it was not yet released |

Steps 5 and 13 are the **two-phase audit**: a request is recorded before release and the result after; a crash between them leaves a visible "requested, never completed" entry ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md)).

# 5. Verification of Recovered Source

| Check | Action | Level |
| :-: | :--- | :-: |
| a | recompile the recovered tree with the profile and optimization level recorded in `META` (`pof`) and compare `core_hash` of the plain projection with `plain_core_hash` (the toolchain id from the seal manifest, when present, decides whether a mismatch means "toolchain differs"); because uids are ASSIGNED canonically from the code and its imports, a recompile that reproduces the code reproduces every uid, so the recovered name table keyed by uid attaches to the recompiled core without a remapping; for `adv-math-calc` entities (`$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs), verify `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)`, and `0x81`–`0x84` recover source forms without losing `SEMH` `canonical_dataflow` equivalence | 0 and above |
| b | print the tree with the formatter named by `fmt_ident`; SHA-256 equals `canon_sha256` per file | 1 and above |
| c | apply the layout script of `RSRC` (inserted bytes from segment S6); length and SHA-256 equal `size` and `sha256` per file | 2 |
| d | every file name is a logical name (no `..`, no absolute path, no drive letter, no NUL) before any file is created | all |

A verification that was skipped on request (`--verify=skip`) is printed in the output header and recorded in the audit entry.

# 6. Partial Recovery (Tier 1 Only)

A holder of a tier 1 wrap (`K1`) runs steps 1 to 9 for tiers present that it can open: it obtains `RSRC`, `RMAP`, `RNAM` and `RTX1` (the names in uid order, the file names, the tool lines). It can print a **name and position map** (function names, local names, source file names, spans, keyed by the core uid) but no source text, no structure, no comments, no literal spellings and no layout bytes (those are in `RTX2`, tier 2). Steps 10 to 12 for source output fail with `ERR_DCV_NOT_RECOVERABLE` (tier 2 missing); step 11 check a cannot run. This is the "debug-level" recovery for debuggers and crash symbolization with an authorization weaker than full source recovery ([`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) Section 3).

# 7. Failure Semantics

| Rule | Statement |
| :--- | :--- |
| one error per failed operation | the outward error is a `DcvbfError`; the cause is a `VcError`, a `SealError`, a std error or a VBF error |
| no oracle | decryption failures are uniform; the message never says which of wrap, commitment or tag failed to the requester; the audit entry records the precise step number |
| no partial plaintext | a failing section aborts the run; plaintext buffers are zeroized |
| no silent downgrade | a module claiming level N that cannot reach N fails; it is never output at a lower level without the explicit flag `--accept-lower-level` and a header in the output ([`13-cli-commands.md`](13-cli-commands.md)) |
| bytecode-only scope markers | DCVBF consumes `$start` (`0xFFFFFFFE`) and `$end` (`0xFFFFFFFF`) + `VbfFastIndex` (`O(1)` container/loop/conditional fetch, `O(log N)` PC lookup) to reconstruct exact scope boundaries and assignment tuples; `$start`/`$end` are never emitted into recovered `.vtra` source |

# 8. Cross-Links

[`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) · [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) · [`../vbf/15-cross-platform-recompilation-procedure.md`](../vbf/15-cross-platform-recompilation-procedure.md)
