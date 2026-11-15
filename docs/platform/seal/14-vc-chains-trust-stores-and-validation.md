# VC: CHAINS, ROOTS, TRUST STORES AND THE VALIDATION ALGORITHM

- **NOTE**: How a VC is trusted: the kinds of roots, how chains are built, how the trust store (`trust.yml` version 2, [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 4, [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md) Section 6.2) is used, and the **validation algorithm** step by step. The result of validation is a verified chain with **effective scopes and constraints**, or one `VcError` ([`19-vc-error-enum.md`](19-vc-error-enum.md)).
- **NOTE (honesty)**: validity checks depend on a clock the verifier trusts only as far as the host is trusted; Section 5 states the caveats. Revocation checks only reach what the verifier has learned ([`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Kinds of Certificates in a Chain](#1-kinds-of-certificates-in-a-chain)
2. [Roots and Trust Anchors](#2-roots-and-trust-anchors)
3. [Trust Stores](#3-trust-stores)
4. [Chain Building](#4-chain-building)
5. [Time and Validity](#5-time-and-validity)
6. [The Validation Algorithm](#6-the-validation-algorithm)
7. [Purpose-Specific Checks](#7-purpose-specific-checks)
8. [Output](#8-output)
9. [Caching](#9-caching)
10. [Cross-Links](#10-cross-links)

---

# 1. Kinds of Certificates in a Chain

| Position | Certificate | Typical scopes |
| :--- | :--- | :--- |
| anchor | the **Vetra release root key** or an **organization root key** | `org-ca` (+ delegable scopes) |
| intermediate | organization CA, department CA | `org-ca` (+ delegable scopes), `path_len` |
| leaf | publisher VC, installation VC, group key VC, recovery officer VC | operational scopes |

A chain is leaf first, anchor last (the anchor itself is **not** a VC from the chain but an entry of the store, Section 2).

# 2. Roots and Trust Anchors

| Anchor | Definition | Where it lives |
| :--- | :--- | :--- |
| **Vetra release root key** | the distribution release key that signs `release.sums` ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 10), listed in the default `trust.yml` shipped with the runtime | built-in defaults layer |
| **organization root key** | the Ed25519 key of an enterprise CA, listed under `organizations` | installation `trust.yml` (written by the agent or an administrator) |
| **pinned signer** | a publisher key listed directly under `signers` | `trust.yml` |

Anchors are **public keys in the store**, not certificates: a self-issued root VC may exist as a convenience carrying name and validity, but trust never derives from a presented self-signed VC ([`11-vc-overview-and-relation-to-x509.md`](11-vc-overview-and-relation-to-x509.md) Section 8). If a root VC is presented its validity interval is still checked; the store entry may add its own `not_before` and `not_after` (they apply too).

Mapping of VC concepts to the existing `trust.yml` v2 keys:

| `trust.yml` v2 key | VC meaning |
| :--- | :--- |
| `organizations[].public_key` | an anchor or trusted intermediate CA key |
| `organizations[].may_certify` | the scopes this anchor may delegate (upper bound of its subtree), using the seal scope names (`seal-sign`, `seal-recipient`, `source-recovery`, ...); the snake-case aliases are accepted |
| `signers[]` with `certified_by` | a pinned leaf key and its issuer |
| `signers[].scope` | the scopes the pinned key may use |
| `revoked[]` | revoked VC serials or keys, same semantics as a `VRL` entry |
| `anchors[]` of kind `revocation-feed` | where `VRL` lists are fetched, with `max_age` |
| `recipients[]` | wrap recipients (group, escrow) |

No new trust file is introduced. Optional extension for source recovery: `organizations[].recovery_authority: true` marks an anchor as acceptable for the **zero** `recovery_authority` case of a manifest ("any organization trusted for scope `source-recovery`", [`3-container-format.md`](3-container-format.md) Section 4.4), equivalently `may_certify` containing `source-recovery`.

# 3. Trust Stores

| Rule | Statement |
| :--- | :--- |
| keys from the store only | a verifier trusts a key only if it is an anchor, a pinned signer, or certified by a chain to one; a certificate attached to a container never self-authorizes |
| layering | built-in defaults < installation file < user file < project file, **restrict-only**: a lower layer may add distrust or narrower scopes, never add trust above the installation file unless `seal.allow_user_trust` ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 4) |
| writers | only the seal agent (`vetra keys trust`, `revoke`, `enroll`, `vetra vc import --trust`) and administrators; edits atomic and logged |
| integrity | the agent keeps a signed digest of the store; a silent edit is detected and reported as `ERR_VC_TRUST_STORE` fallout with an audit entry |
| recovery anchors | a writer validating recipient VCs at emission uses the **writer's** store; a decompiler uses the **decompiling party's** store plus the module's `recovery_authority` |

# 4. Chain Building

Input: the target VC (leaf), a bag of candidate certificates (presented chain, store entries, installed VCs), the store.

| Step | Rule |
| :-: | :--- |
| 1 | start with the leaf; let `c` be the current certificate |
| 2 | if `issuer_key(c)` equals the public key of an anchor of the store: the chain ends; the anchor supplies `may_certify` and store constraints |
| 3 | else find a candidate `d` with `subject_key(d) = issuer_key(c)` and scope `org-ca`; if several exist, try each (depth first, at most 16 attempts in total); `d` becomes `c` |
| 4 | reject a cycle (a `subject_key` seen before in the path) |
| 5 | reject a path longer than 8 certificates before the anchor |
| 6 | if no anchor is reached: `ERR_VC_ISSUER_UNKNOWN` |

Chain building uses **keys** (`issuer_key`, `subject_key`), never names, so spoofed display names cannot redirect it. The order of the presented certificates is not trusted.

# 5. Time and Validity

| Topic | Rule |
| :--- | :--- |
| validation time `t` | the verifier's local clock by default; a tool may be given an explicit `t` (`--at`) for audits and tests; for a signed object that carries a notary countersignature time ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8, R7-SEAL-16, **R10-DCV-09** for VC use) the verifier may use the notary time as the time at which the object existed |
| interval test | `not_before - skew <= t < not_after + skew`; `skew` is policy `vc.clock_skew` (default 300 seconds); failing the lower bound is `ERR_VC_NOT_YET_VALID`, the upper `ERR_VC_EXPIRED` |
| every certificate | the test applies to the leaf, every intermediate and (if presented) the root VC; the store entry's own interval also applies |
| clock caveats | a host whose clock an attacker controls can make an expired VC look valid (rolling the clock back) or a valid one expired; mitigations: monotonic high-water mark of the last accepted `t` kept by the agent (a clock that moves back more than `vc.clock_skew` is reported and, under `strict`, refused), notary countersignatures, short-lived VCs, a revocation feed with `issued_at` as a lower bound for the current time |
| retrospective validation | verifying an old signature or an old recovery wrap **as of** a past time needs a trustworthy past time (notary); otherwise the verifier validates as of now and an expired VC fails |
| expiry and old wraps | VC expiry does not affect ciphertext wrapped earlier; it affects whether compliant tools accept the VC now ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 2) |

# 6. The Validation Algorithm

Inputs: leaf VC bytes, candidates, store, policy, time `t`, **purpose** (a scope name and optional context: module facts, requester key). Output: validated chain or the first error. Steps run in this order.

| Step | Action | Error |
| :-: | :--- | :--- |
| 1 | **parse and canonical check** every certificate involved: magic, versions, tags, lengths, `body` version equals `vc_major`, `sig_alg` 1 ([`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) Section 5) | `ERR_VC_MALFORMED`, `ERR_VC_UNSUPPORTED_VERSION`, `ERR_VC_ALGORITHM_UNSUPPORTED` |
| 2 | **public key validation** of `subject_key`, `issuer_key`, `enc_key` (canonical point, on curve, not small order) | `ERR_VC_KEY_INVALID` |
| 3 | **build the chain** (Section 4) | `ERR_VC_ISSUER_UNKNOWN`, `ERR_VC_CHAIN_INVALID` (cycle, length) |
| 4 | **verify signatures**: for each certificate, Ed25519 `verify_strict` of `"vetra-seal/v1/keycert\0" || body` under the issuer public key (the next certificate's `subject_key`, or the anchor key) | `ERR_VC_SIGNATURE_INVALID` |
| 5 | **validity** of every certificate and the store entry at `t` (Section 5); each child interval inside its issuer's | `ERR_VC_NOT_YET_VALID`, `ERR_VC_EXPIRED`, `ERR_VC_CHAIN_INVALID` (interval not nested) |
| 6 | **CA properties**: every issuer in the path has scope `org-ca` and a `path_len` satisfying Section 5 of [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md); the anchor's `may_certify` covers the scopes of its direct child | `ERR_VC_CHAIN_INVALID`, `ERR_VC_ISSUANCE_DENIED` |
| 7 | **scope narrowing**: each child's scopes (minus `org-ca`) are a subset of its issuer's; compute **effective scopes** as the intersection along the chain | `ERR_VC_CHAIN_INVALID` |
| 8 | **constraint narrowing** and name constraints (Section 4 and 6 of the scopes file); compute **effective constraints** | `ERR_VC_CHAIN_INVALID` |
| 9 | **revocation**: for every certificate (not the anchor key itself unless listed in `revoked`) check serial under its issuer, the subject key, and the store `revoked` list against the cached `VRL`s; apply policy `strict` (missing or stale data fails) or `soft` (stale data warns) | `ERR_VC_REVOKED`, `ERR_VC_REVOCATION_UNAVAILABLE` |
| 10 | **purpose scope**: the requested scope bit is in the leaf's **effective scopes** | `ERR_VC_USAGE_DENIED` |
| 11 | **subject binding** (when the purpose names a requester key or an unwrapping key): the leaf `subject_key` (or its `enc_key` for wraps) equals that key | `ERR_VC_SUBJECT_MISMATCH` |
| 12 | **constraint match** against the context facts (Section 3 of the scopes file): product, module, publisher, hash, tier | `ERR_VC_SCOPE_MISMATCH` |
| 13 | **authority check** (recovery): the chain's anchor or an intermediate key equals the module's `recovery_authority`, or when it is zero the anchor lists `source-recovery` in `may_certify` | `ERR_VC_ISSUER_UNKNOWN` (cause "authority") |
| 14 | **dual control** (recovery, when the effective constraints contain `recovery_approvals`): the presented approvals satisfy `k` of `n` ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md)) | `ERR_VC_APPROVAL_REQUIRED` |
| 15 | return the validated chain, effective scopes and constraints, the revocation freshness (age of the newest `VRL` used), and any warnings | none |

Ordering rationale: structural and cryptographic checks run before policy checks; revocation runs after the chain is known to be genuinely issued (an unauthentic chain should not trigger network or cache activity); purpose checks run last so that the error tells why a **valid** VC is not enough.

Failure behaviour: the first failing step stops with one `VcError`; the audit record carries the step number, `cert_id` and the key ids, never secrets. For a seal verification the outward error is the `SealError` of the V-check with the `VcError` as cause (`ERR_SEAL_UNTRUSTED_SIGNER`, `ERR_SEAL_SIGNER_REVOKED`, `ERR_SEAL_EXPIRED`, or `ERR_SEAL_GRANT_REQUIRED` for recovery) ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md)).

# 7. Purpose-Specific Checks

| Purpose | Extra checks |
| :--- | :--- |
| container signature (`seal-sign`) | the signer key of the signature record equals the leaf `subject_key`; `product_prefixes` against `product_id`; release counter and rollback are the seal's business |
| recipient (`seal-recipient`) | at wrap creation: the VC validates; the wrap goes to `enc_key` if present, else to the birational image of `subject_key` |
| recovery at emission (writer, DCVBF) | steps 1 to 13 with the module facts being emitted; tier at most `recovery_max_tier` |
| recovery at use (decompiler, agent) | steps 1 to 14 with the module facts read from `DCVM` and the container; plus the seal rule of [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7.5 |
| issuing a VC (CA tool) | the issuer's own chain validates for `org-ca` and the requested scopes are within its scopes ([`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md)) |

# 8. Output

| Field | Meaning |
| :--- | :--- |
| `chain` | the certificates leaf to intermediate, with the anchor identity |
| `effective_scopes`, `effective_constraints` | after narrowing |
| `valid_until` | the smallest `not_after` along the chain |
| `revocation_age` | seconds since the newest `VRL` used was issued; zero if none |
| `warnings` | stale revocation data (soft), separation of duties, clock anomaly |

# 9. Caching

A verifier may cache `(cert_id of the leaf, store digest, VRL epochs used, purpose)` to a result for the shorter of `vc.cache_ttl` (default 300 seconds) and the time until the next `not_after` or `VRL` `next_update`; a cache entry is invalidated by any change of the store digest or by a new `VRL` epoch. A recovery authorization is **never** served from cache: every recovery request revalidates.

# 10. Cross-Links

[`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) · [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) · [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) · [`19-vc-error-enum.md`](19-vc-error-enum.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)
