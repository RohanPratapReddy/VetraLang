# VC: SCOPES, CONSTRAINTS AND EXTENSIONS

- **NOTE**: What each scope permits, what each constraint restricts, how constraints are **matched**, how they narrow along a chain, and how extensions are handled. Encodings are in [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md); the validation algorithm that applies these rules is in [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md). Field and scope names are those of [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Scopes](#1-scopes)
2. [Combining Scopes](#2-combining-scopes)
3. [Constraint Matching](#3-constraint-matching)
4. [Narrowing Along a Chain](#4-narrowing-along-a-chain)
5. [Path Length](#5-path-length)
6. [Name Constraints](#6-name-constraints)
7. [The `enc_key` Constraint](#7-the-enc_key-constraint)
8. [Ignorable Extensions](#8-ignorable-extensions)
9. [Who May Hold What](#9-who-may-hold-what)
10. [Cross-Links](#10-cross-links)

---

# 1. Scopes

| Scope | Permits | Checked by | Typical holder |
| :--- | :--- | :--- | :--- |
| `seal-sign` | signing sealed containers and manifests; trust scope `seal-sign` in `trust.yml` | seal verification V-checks | publishers, CI keys |
| `seal-recipient` | being the recipient of content-key wraps (`flags.GROUP_KEY` for group keys) | `vetra seal --seal-recipient`, enrollment | installations, group keys |
| `native` | signing native libraries (`.vsig`, `natives.require_signed`) | native loader checks | library publishers |
| `image` | signing `.vmar` images (`SIGNED`) | image loader | image publishers |
| `seal-debug` | issuing or receiving debug grants | agent | debug service operators |
| `seal-export` | issuing or receiving export grants | agent | release managers |
| `source-recovery` | recovering source from DCVBF modules, **within its constraints**; being a recipient of recovery wraps | the decompiler, the agent, the DCVBF writer at emission ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md)) | authors, recovery officers, auditors |
| `org-ca` | issuing VCs for scopes it itself holds, below `path_len` | chain validation | organization CAs, the release root |

A scope present in a VC is a **permission ceiling**, not an action: tools still apply their policies (`seal.allow_source_recovery`, key store rules).

# 2. Combining Scopes

| Rule | Statement |
| :--- | :--- |
| `org-ca` with others | an organization CA may hold operational scopes too (for example `source-recovery`) only if it also needs them for itself; CAs that only issue should hold `org-ca` alone, plus the scopes they may delegate (a CA can issue only scopes it holds, Section 4); the **delegation scopes** are therefore listed in the CA's own `scopes` and do not imply the CA may use them itself without a separate end-entity VC (policy: `vc.ca_may_use_scopes`, default `false`) |
| separation | signing and recovery should be different VCs on different keys for different people (principle of key separation); a VC with both `seal-sign` and `source-recovery` is allowed and flagged by `vetra vc verify --warn-separation` |
| recipient and signer | `seal-recipient` with `seal-sign` is the normal installation identity |

# 3. Constraint Matching

Matching is performed by the verifier with **facts the module or container states in cleartext** ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 4).

| Constraint | Fact | Match rule |
| :--- | :--- | :--- |
| `product_prefixes` | seal manifest `product_id` (UTF-8) | byte prefix match against any item; no `product_id` (unsealed use) fails when the constraint is present |
| `name_permit` | `subject_name` of the VC being validated, in a chain | byte prefix match against any item of the **issuer's** `name_permit` |
| `recovery_modules` | module name path of `META` | each item is a path `a::b`; the module path matches if its segments equal the item's segments, or the item's segments are a prefix of the module's (so `acme` covers `acme::util`) |
| `recovery_publishers` | `key_id` of the container signer | equality with any item; for an unsealed module there is no publisher and the constraint fails when present |
| `recovery_hashes` | `plain_core_hash` and the DCVBF `core_hash` | equality of either with any item |
| `recovery_max_tier` | tier of the wrap being opened or created | `tier <= recovery_max_tier`; absent means tier 2 allowed |
| `recovery_approvals` | the approvals presented | at least `k` distinct approvers from the list present validated approval objects ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md)) |
| `recovery_approver` | the VC of an approver | present, and the scope `source-recovery` held |

Dimensions combine with **AND**: every present constraint must match. Within a list, **OR**. An absent constraint does not restrict. A present list with zero items matches nothing (it is the way to say "no module").

# 4. Narrowing Along a Chain

A child VC (subject certified by an issuer VC) may not widen anything its issuer states. For an issuer that is an intermediate `org-ca` VC (anchors: [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 2):

| Dimension | Rule |
| :--- | :--- |
| `scopes` | child scopes minus `org-ca` are a subset of issuer scopes; child `org-ca` requires issuer `org-ca` and `path_len` greater than 0 |
| validity | the child interval is inside the issuer's: `not_before(child) >= not_before(issuer)` and `not_after(child) <= not_after(issuer)` (a verifier may also accept an intersection; the issuing tool must not create wider children) |
| `product_prefixes` | if the issuer states them, each child prefix starts with some issuer prefix; a child that omits the constraint inherits the issuer's (the effective constraint is the issuer's) |
| `recovery_modules`, `recovery_publishers`, `recovery_hashes` | if the issuer states a list, each child item must be covered by an issuer item (module path prefix rule, equality otherwise); absent in the child means the issuer's list is the effective list |
| `recovery_max_tier` | child value at most the issuer's |
| `recovery_approvals` | a child cannot lower an issuer's `k`; absent in the child inherits |
| `name_permit` | child `subject_name` must match an issuer prefix; a child `name_permit` (for its own children) must be covered by the issuer's |

The **effective** scopes and constraints of a leaf are the result of applying these rules down the chain from the anchor (the anchor's entry in the store supplies the top: `may_certify` and its own constraints).

# 5. Path Length

`path_len` counts the CA levels that may exist **below** the VC that carries it:

| Value | Meaning |
| :-: | :--- |
| `0` | the CA may issue end-entity VCs only |
| `1` | one more CA level below may exist |
| `255` | unbounded (still limited by the chain maximum of 8) |

A chain is valid only if for every CA VC `C` in the path with `p` CA VCs between `C` and the leaf (excluding the leaf), `p <= path_len(C)`. A child CA must carry a `path_len` strictly smaller than its issuer's (or `255` only if the issuer's is `255`).

# 6. Name Constraints

`name_permit` restricts what an organization CA may name. Prefix matching is on the raw UTF-8 bytes of `subject_name`; no normalization is applied (normalization differences are a known source of spoofing, so the profile defines none). Recommended practice: structured names such as `acme/build/ci-7` with the CA permitting `acme/`. Display names are never used for trust decisions other than this constraint; keys decide identity.

# 7. The `enc_key` Constraint

| Rule | Statement |
| :--- | :--- |
| purpose | the separate-key profile (no dual use) of [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 4.4 (**R7-SEAL-11**) |
| effect | when present, wraps for this VC (content keys and recovery keys) are made to `enc_key` instead of the birational image of `subject_key`; the wrap `recipient_key_id` is `SHA-256("vetra-seal/v1/keyid\0" || enc_key)[0..16]` |
| possession | `enc_key` is bound by the issuer's signature; the holder must prove possession of the matching X25519 secret at enrollment (CSR, [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md)) |
| validation | a valid X25519 public value; all-zero and small-order values are refused (`ERR_VC_KEY_INVALID`) |
| policy | regimes that forbid dual use set `vc.require_enc_key` for `seal-recipient` and `source-recovery` VCs |

# 8. Ignorable Extensions

| Tag | Name | Use | Treatment |
| --: | :--- | :--- | :--- |
| `8001` | `crl_points` | hints where a `VRL` feed lives | never required; `trust.yml` anchors of kind `revocation-feed` are authoritative |
| `8002` | `contact` | human contact | display only |

Ignorable tags are covered by the signature but a verifier that does not know them skips them without effect. A later minor of the VC may add ignorable tags; **semantics-bearing** additions are new critical tags or constraint entries and need a new `vc_major` or a policy that refuses unknown critical content (it does by default).

# 9. Who May Hold What

| Role | Scopes (typical) | Constraints (typical) |
| :--- | :--- | :--- |
| release root | `org-ca`, all delegable scopes | `path_len` 1 |
| organization CA | `org-ca`, `seal-sign`, `seal-recipient`, `source-recovery` | `path_len` 0, `name_permit` for its tree |
| publisher | `seal-sign` | `product_prefixes` |
| installation or group key | `seal-recipient`, optionally `seal-sign` | none |
| author (own modules) | `source-recovery`, `seal-recipient` | `recovery_modules` or `recovery_publishers` |
| recovery officer | `source-recovery` | `recovery_modules`, `recovery_max_tier` 2, optional `recovery_approvals` |
| escrowed auditor | `source-recovery` | `recovery_hashes` or `recovery_publishers`, `recovery_approver` |
| debugging symbol service | `source-recovery` | `recovery_max_tier` 1 |

# 10. Cross-Links

[`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md)
