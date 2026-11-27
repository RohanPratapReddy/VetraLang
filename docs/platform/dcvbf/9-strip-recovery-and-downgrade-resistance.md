# DCVBF: STRIP-RECOVERY AND DOWNGRADE RESISTANCE

- **NOTE**: `strip-recovery` converts a DCVBF module into its **plain VBF projection**. It is irreversible by construction: the encrypted recovery data is removed, and nothing in the remaining bytes allows it to be rebuilt. This file defines the operation, the identity relations, and why a stripped module cannot be passed off as recoverable.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [The Operation](#1-the-operation)
2. [Identity Relations](#2-identity-relations)
3. [Why It Is Irreversible](#3-why-it-is-irreversible)
4. [Downgrade Resistance](#4-downgrade-resistance)
5. [Operations That Are Not Strips](#5-operations-that-are-not-strips)
6. [Interaction With Sealing](#6-interaction-with-sealing)
7. [Cross-Links](#7-cross-links)

---

# 1. The Operation

| Step | Action |
| :-: | :--- |
| 1 | read and verify the DCVBF module (checks 1 to 18); refuse a module that fails |
| 2 | remove every section of kinds 48 to 63 (in 2.0: `DCVM`, `DCVW`, `RSRC` to `RRES` and the text streams `RTX1` and `RTX2`; and `64..71` including `RLNK(64)`, `RALT(65)`, `RDER(66)` in extended revisions) |
| 3 | clear `required_features` bit 12 `DCV` (the bits `GRAPH`, `VLZ`, `UID64` belong to the core and stay as they are) |
| 4 | clear header flag `HAS_DEBUG` if no other non-core section remains (VBF rule: it must equal "some non-core section present") |
| 5 | rewrite the variable section table (there are no offsets to patch: they are implicit); recompute `file_size`, `section_count`, `core_hash` and `full_hash` with the VBF v2 formulas |
| 6 | verify the result as plain VBF; its `core_hash` **must equal** the `plain_core_hash` stored in `DCVM` (otherwise `ERR_DCV_STRIP_REFUSED`: the module was inconsistent) |
| 7 | write the output; optionally a one-line audit entry (`strip_recovery`, input and output hashes) |

Debug sections (kinds 32 to 35, now without names) of the input, if present, are kept unless the caller also asks for `vbf strip` semantics; the two strips are independent ([`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) Section 7). The core, including the import identity table and the uid numbering, is untouched: the plain projection carries exactly the uids of the DCVBF module, but no name of any kind.

Needs no key and no VC: stripping removes information, it does not reveal any. The command is therefore available to everyone who holds the file; that is intended (an owner who wants to ship a plain module from a DCVBF build does not need the recovery key).

# 2. Identity Relations

| Quantity | DCVBF module | Plain projection |
| :--- | :--- | :--- |
| `required_features` | contains bit 12 | bit 12 clear |
| `core_hash` | `C_dcv` | `C_plain` (different: `required_features` is hashed) |
| `plain_core_hash` in `DCVM` | `C_plain` | not present |
| `full_hash` | covers recovery sections, including `RTX1` and `RTX2` | covers only what remains |
| machine code produced by lowering | `M` | `M` (identical: same core sections) |
| import closure in the identity | yes, through the `IMPI` leaf of the core | the same `IMPI` leaf, so the same closure |

`C_plain` equals the v2 `core_hash` that the plain VBF writer would have produced from the same compilation (the module has no name, so two modules with equal code and imports have equal identity); the worked example shows both values ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)).

# 3. Why It Is Irreversible

| Fact | Consequence |
| :--- | :--- |
| the recovery sections are the only carrier of the source information, **including every name** (plain VBF v2 holds none, so no name survives a strip, not even an export name) | after removal nothing remains to decrypt |
| `K` exists only inside wraps; wraps live in `DCVW` or in container records | removing `DCVW` also removes the means to open the sections, even if a copy of the sections survived elsewhere |
| ciphertext is bound to the DCVBF `core_hash` through the AAD | a copy of the encrypted sections cannot be re-attached to the plain projection: its `core_hash` differs, and a re-attachment would require `DCV` to be set again, which changes the `core_hash` back |
| re-attaching recovery sections from an earlier copy of the **same** DCVBF module | works only for the holder of that copy, yields the original DCVBF module bit for bit, and still needs a wrap holder; it is a restore, not a reconstruction |
| emitting a DCVBF module again | requires the source |

# 4. Downgrade Resistance

The attack: take a module (or a sealed container), strip the recovery data, and then present the result as "recoverable" (to satisfy a policy that demands source escrow), or take a DCVBF module and present a different recovery set.

| Attack | Defence |
| :--- | :--- |
| present a plain VBF module as DCVBF | a plain module has no bit 12 and no `DCVM`; verifier check 18 and the decompiler step 2 fail with `ERR_DCV_NOT_RECOVERABLE`; a policy requiring recoverability checks the signed manifest tag `0017` and `payload_kind` 3, not the file name |
| strip, then keep the old seal | the seal signs `vbf_core_hash` (of the DCVBF module, bit 12 included) and `dcvbf_extra_hash`; the stripped module's `core_hash` differs, so the seal verification (the three agreeing values of [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.2) fails |
| strip, then re-seal with a new tag `0017` claiming recoverability | needs the publisher key to sign; with that key the publisher can claim anything, and an honest recipient detects the claim is empty because `dcvbf_extra_hash` must match real sections that decrypt under a committed key; a claimed `dcvbf_extra_hash` of a module without recovery sections cannot be produced |
| swap the recovery set for another module's | the AAD binds `core_hash` and `rec_id`; the wraps bind the `DCVM` hash; `plain_core_hash` must match the recomputed projection |
| replace `DCVM` fields (policy, authority) | `DCVM` is in `dcvbf_extra_hash` (signed when sealed); unsealed modules have no signature at all: a policy that matters must be enforced through the seal |
| remove wraps only (`recovery_policy` 1 but no wrap opens) | `DCVW` is outside `dcvbf_extra_hash` by design; the module becomes unrecoverable (denial), never leaks; policy 1 with zero wraps is reported by the verifier as a warning `W_DCV_NO_WRAP`-class finding in `inspect` ([`13-cli-commands.md`](13-cli-commands.md)) |
| claim `fidelity` 2 with sections that only reach 1 | the claim is checked by hashes (`canon_sha256`, `sha256`) at decompile; a false claim fails `ERR_DCV_FIDELITY_UNMET`; it is the writer's step 5 to prevent it |

What cannot be defended: **an unsealed, unsigned DCVBF module can be altered by anyone** who can write the file (for example, strip it). Detecting that requires a signature, which is the seal's job; DCVBF adds no signature of its own, following VBF ([`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4).

# 5. Operations That Are Not Strips

| Operation | Effect | Allowed |
| :--- | :--- | :--- |
| `vbf strip` of debug sections on a DCVBF module | would break `DCV`/`DCVM` consistency if it dropped kinds 48 to 63 | `vbf strip` refuses a module with bit 12 set; only `vetra dcvbf strip-recovery` is defined ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 7) |
| rewrap (add or replace wraps) | changes `DCVW` or container records only | yes, by a holder of key material |
| drop tier 2 but keep tier 1 | would change `DCVM`, the extra hash and the signature | not defined; emit a new module |
| re-emit with other recipients | needs the source | yes |
| convert DCVBF to plain VBF for a registry upload | `strip-recovery` | yes |
| strip `0x81` unified 64-bit trivia/recovery words (`RTRV`/`RLIT`/`RSRC`/`RTX2`) | O(1) removal of `0x81` words in `[CLS:8 \| Header:24 \| Payload/IDs:32]` framing without altering `core_hash` | yes (preserves `core_hash`; unlike `strip-recovery`, which clears bit 12 `DCV`) |

# 6. Interaction With Sealing

A sealed DCVBF container has `payload_kind` 3. After the recipient's agent opens the payload, `strip-recovery` on the plaintext module yields a module with a new `core_hash`; sealing it again as `payload_kind` 1 is a normal seal of a plain module with its own manifest ([`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 5).

# 7. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`11-relation-to-sealing.md`](11-relation-to-sealing.md) · [`15-conformance-tests.md`](15-conformance-tests.md) · [`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md)
