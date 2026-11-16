# VC: RECOVERY AUTHORIZATION WORKFLOW, DUAL CONTROL AND AUDIT LOGGING

- **NOTE**: The operational side of source recovery: who may back-convert (the author, their organization, an escrowed auditor), how a request travels from "I need the source" to "released", the dual-control options (policy approvals and cryptographic share wraps), and the **audit log** of every back-conversion with its tamper evidence. The cryptography is in [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md); the DCVBF-side rules are in [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md). The audit log is the one of the seal agent ([`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 7): this file adds the event fields for recovery and issuance.
- **NOTE (honesty)**: the workflow controls and **documents** authorized use; it cannot stop a key holder with a modified tool (direct wraps). Dual control by **share wraps** is the one control that is enforced by mathematics.
- **NOTE (status)**: DESIGN. The approval object bytes below were computed and signature-checked ([`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md)).

## Table of Contents

1. [Parties](#1-parties)
2. [The Workflow](#2-the-workflow)
3. [Dual Control](#3-dual-control)
4. [Author, Organization, Escrowed Auditor](#4-author-organization-escrowed-auditor)
5. [Approval Objects](#5-approval-objects)
6. [Audit Log](#6-audit-log)
7. [Tamper Evidence](#7-tamper-evidence)
8. [Retention, Privacy, Forwarding](#8-retention-privacy-forwarding)
9. [Cross-Links](#9-cross-links)

---

# 1. Parties

| Party | Holds | Does |
| :--- | :--- | :--- |
| requester | a `source-recovery` VC and its key | asks to back-convert a module |
| authority | the organization CA named by `recovery_authority` | issued the requester's chain; may revoke |
| approver | a VC with `source-recovery` and `recovery_approver`, or a share wrap | approves a request (dual control) |
| custodian | an escrow key | holds a recovery recipient key for the organization |
| release service (optional) | a service wrap key | decides each release online (R10-DCV-05) |
| audit sink | the seal agent's log or a local log | records events |

# 2. The Workflow

| Step | Actor | Action | Record |
| :-: | :--- | :--- | :--- |
| 1 | requester | runs `vetra dcvbf decompile` (or `vetra seal export --what=source`) with the VC and a reason text `--reason` | request created (`recovery_requested` entry is written **before** any key is used) |
| 2 | tool | validates container and DCVBF structure, then the VC chain (validation steps 1 to 13, [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md)) | `recovery_denied` with the `VcError` code on failure |
| 3 | tool | if the effective constraints require approvals: asks for approval objects or share contributions (Section 3) | `approval_requested` |
| 4 | approvers | review the request (module identity, requester, reason) and approve with `vetra dcvbf approve` | `approval_given` per approver |
| 5 | tool or service | unwrap `K` or the tier key (direct, reconstructed from shares, or released by the service) and check the key commitment | `key_load` |
| 6 | tool | decrypt, verify (decompiler steps 8 to 11) | |
| 7 | tool | release the output under the export rules | `recovery_completed` with outcome and hashes |
| 8 | requester | uses the source | outside the log |

A `recovery_requested` without a following `recovery_completed` or `recovery_denied` is an **incomplete** entry; the audit collector flags it (crash, abort, or an attempt to avoid the completion record).

# 3. Dual Control

| Option | Mechanism | Enforced by | Strength |
| :--- | :--- | :--- | :--- |
| none | one holder | - | single key |
| **policy approvals** | VC constraint `recovery_approvals` (`k` of `n` approver key ids); the decompiler requires `k` valid approval objects | compliant tool | stops honest tools; a modified tool skips it |
| **share wraps** | the recovery key tier is split with `ShamirSecretShare` (`k` of `n`); each share is wrapped to one approver ([`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md) Section 7); the requester obtains shares from the approvers (`vetra dcvbf approve`) and reconstructs | **cryptography** | fewer than `k` approvers cannot decrypt, even with a modified tool |
| **service** | wrap to a release service key; the service enforces approvals, VC validity and revocation at the time of release | the service | time-of-use control; the service is a trusted party and a single point of failure |
| combined | share wraps **and** policy approvals | both | defence in depth |

Rules:

| Rule | Statement |
| :--- | :--- |
| approver independence | the `k` approvers must be distinct keys; a requester cannot approve its own request (a requester `key_id` equal to an approver `key_id` does not count) |
| approver validity | each approver VC validates (steps 1 to 10) at the time of approval and at the time of use |
| module binding | an approval names the module (`rec_id`, `plain_core_hash`) and the requester (`key_id`); it cannot be reused for another module or requester |
| expiry | an approval has `expires_at`; defaults are minutes to hours |
| no standing approvals | an approval is single-use in the audit sense: the log records each use; replay of the same approval for the same triple within its validity is allowed only until `recovery_completed` has been written once for it (policy `vc.approval_single_use`, default `true`) |

# 4. Author, Organization, Escrowed Auditor

| Party | Wrap at emission | VC | Typical path |
| :--- | :--- | :--- | :--- |
| **author** | tier 2 direct wrap to the author's key (`--author-recipient=auto`) | `source-recovery`, constraint `recovery_publishers` = the author's signer | recovers own modules; one-person control |
| **organization** | tier 2 wraps to officers or a group key, or share wraps to several officers | `source-recovery` with `recovery_modules` of the organization's namespace | recovery after an author leaves; dual control recommended |
| **escrowed auditor** | tier 2 wrap to an escrow key held offline by a custodian; or a share among custodians | `source-recovery`, `recovery_hashes` or `recovery_publishers`, optionally `recovery_approver` | releases on contractual triggers; every use audited; dual control recommended |
| debugging service | tier 1 wrap | `source-recovery`, `recovery_max_tier` 1 | symbolization without source |

Which party can recover a given module is exactly the set of wraps in `DCVW` or the container records ([`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 4); `vetra dcvbf inspect --wraps` lists the key ids.

# 5. Approval Objects

An approval is a short signed statement by an approver; fixed layout, little-endian:

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 44 41 50 52 0D 0A 1A` (`VDAPR`, CR, LF, Ctrl-Z; `V D A P R` = 5 bytes plus three) |
| 8 | 2 | `version` | `1` |
| 10 | 16 | `rec_id` | the module's recovery set |
| 26 | 32 | `plain_core_hash` | the module's plain projection hash |
| 58 | 16 | `requester_key_id` | key id of the requester's `subject_key` |
| 74 | 32 | `approver_key` | Ed25519 public key of the approver |
| 106 | 8 | `approved_at` | Unix seconds |
| 114 | 8 | `expires_at` | Unix seconds, greater than `approved_at` |
| 122 | 64 | `signature` | Ed25519 by `approver_key` over `"vetra-dcvbf/v1/approval\0" || bytes[8..122)` |

Total 186 bytes. A verifier checks the signature, that `approver_key` is the `subject_key` of a validated approver VC (scope `source-recovery` with `recovery_approver`, listed in the requester's `recovery_approvals`), the module and requester binding, the interval, and distinctness. The format is new in this file (domain tag `vetra-dcvbf/v1/approval\0`).

# 6. Audit Log

The seal agent's log is one **JSON line per event**, readable through `vetra seal audit`, with a hash chain ([`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 7). Recovery and VC events extend the `event` kinds (the seal already lists `recovery`, `grant_used`, `export`, `key_load`):

| Event | Written when |
| :--- | :--- |
| `recovery_requested` | before any key use (decompiler step 5) |
| `recovery_denied` | authorization failed; carries the error code and the step |
| `approval_requested`, `approval_given` | dual control steps |
| `recovery_completed` | after verification and release (or failure after key use, with outcome) |
| `strip_recovery` | `vetra dcvbf strip-recovery` |
| `rewrap` | recovery recipients changed |
| `vc_issued`, `vc_refused`, `vc_revoked`, `vrl_imported` | issuer and trust-store actions |

Fields (all optional except `time`, `event`, `outcome`; **never** keys, seeds, `K`, wrapped keys, plaintext, source text, passphrases):

| Field | Content |
| :--- | :--- |
| `time` | event time (local clock) and `monotonic_epoch` of the log |
| `event`, `outcome` | kind; `ok`, `denied`, `error`, `incomplete` |
| `error` | `DcvbfError`/`VcError`/`SealError` code and cause codes |
| `step` | step number of [`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md) Section 4 |
| `rec_id`, `plain_core_hash`, `core_hash`, `dcvbf_extra_hash` | module identity (cleartext facts) |
| `container_id`, `manifest_sha256`, `signer_key_id` | when sealed |
| `requester_key_id`, `vc_cert_id`, `chain` | the presenter: leaf `cert_id` and the chain's `cert_id`s |
| `tier`, `wrap_kind`, `recipient_key_id` | which wrap |
| `approvals` | approver key ids and `approved_at` |
| `reason` | requester's free text (may be personal data) |
| `verify` | `full` or `skip`; `fidelity_reached` |
| `output_sha256` | SHA-256 per released file (not the content) |
| `peer` | peer identity from the OS (user, process) |
| `tool` | tool version |
| `prev`, `chain_hash` | hash chain (Section 7) |

Example line (illustrative values, not a test vector):

```text
{"time":"2026-09-21T10:00:00Z","event":"recovery_requested","outcome":"incomplete","step":5,"rec_id":"96fcae777dedf63e06261b690052cec7","plain_core_hash":"fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3","requester_key_id":"ab70650468b2236b6b12b35d7a4e1905","tier":2,"reason":"audit ticket 4711","peer":"uid=1001","prev":"<hex>","chain_hash":"<hex>"}
```

# 7. Tamper Evidence

| Mechanism | Rule |
| :--- | :--- |
| hash chain | `chain_hash(n) = SHA-256("vetra-dcvbf/v1/audit\0" || chain_hash(n-1) || line_n_bytes_without_chain_hash)`; each line carries `prev` and `chain_hash` (the seal states: "SHA-256 of the previous line plus the line"; the tag adds domain separation) |
| signed head | the agent periodically signs the head `(count, chain_hash)` with the installation key (a local endorsement), so truncation or replacement of the tail is detectable |
| two-phase entries | the request entry exists before key use; deleting only the completion entry leaves an incomplete request, deleting both leaves a chain break |
| separation of duties | the log location is writable only by the agent; ordinary users cannot edit it |
| forwarding | optional forwarding to syslog or a collector; the collector compares heads |
| external anchoring | periodic publication of the head to a transparency log is optional (**R10-DCV-10**) |
| standalone tools | without an agent, `dcvbf.audit_log` writes the same format with a hash chain but **no** agent-held signing key: it is evidence against accident, weak against a malicious local administrator ([`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md)) |
| audit failure | a recovery whose audit entry cannot be written is aborted (`ERR_DCV_AUDIT_FAILED`) |

# 8. Retention, Privacy, Forwarding

| Topic | Rule |
| :--- | :--- |
| retention | `seal.audit.retention` (seal policy); recovery events should be retained longer than operational events (organization policy) |
| personal data | `reason`, `peer` and key ids may be personal data; the log may be treated as such ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 4) |
| alerting | alert on `incomplete` entries older than a threshold, on `recovery_denied` bursts, on recoveries outside business hours (organization policy), on any recovery of high-value modules |
| review | a periodic review of `vc_issued` and `recovery_*` events by someone other than the requesters |

# 9. Cross-Links

[`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) · [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) · [`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md)
