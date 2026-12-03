# VC: CONFORMANCE TESTS, FAILURE MODES AND PENDING CONVENTIONS

- **NOTE**: The test plan for VC parsers, validators, issuers and revocation handling, with the **negative tests** the owner asks for (wrong VC, expired, revoked, scope mismatch), the failure modes of the VC layer, and the VC subset of the pending list. The master pending list (all `R10-DCV-nn`) is in [`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md); the DCVBF tests are in [`../dcvbf/15-conformance-tests.md`](../dcvbf/15-conformance-tests.md). Nothing is implemented.
- **NOTE (implementation, compl)**: `compl --vc-verify`, `--dcv-recover`, `--dcv-approve` and `--recipient-vc` fail closed. The anchor given with `--anchor` certifies only the scopes named with `--may-certify`. Revocation is `strict` by default: every certificate of the chain needs a list of its issuer (`--vrl`) that is not past `next_update`; `--revocation soft` turns missing or stale data into a warning. A revoked serial or key (list or `--revoked-key`) is always refused. There is no trust store file and no stored epoch, so rollback of lists is not detected across runs. `name_permit`, strictly smaller `path_len` and `product_prefixes` (with `--product`) are enforced.
- **NOTE (status)**: DESIGN. Rows marked **V** have a computed vector in [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md); **L** are logical tests with the result defined here.

## Table of Contents

1. [Positive Tests](#1-positive-tests)
2. [Negative Tests](#2-negative-tests)
3. [Property and Fuzz Tests](#3-property-and-fuzz-tests)
4. [Failure Modes](#4-failure-modes)
5. [Pending Conventions of the VC Files](#5-pending-conventions-of-the-vc-files)
6. [Cross-Links](#6-cross-links)

---

# 1. Positive Tests

| # | Test | Expected | Status |
| :-: | :--- | :--- | :-: |
| C1 | parse the three vector certificates | all fields as in the tables | V |
| C2 | re-encode a parsed VC | identical bytes (canonical) | L |
| C3 | verify the three signatures | valid | V |
| C4 | validate the recovery officer chain at the vector time | success, effective scopes and constraints as stated | L (walk-through in the vectors) |
| C5 | armor then dearmor | identical bytes | L |
| C6 | issue from the vector CSR | a VC with the same scopes and constraints; a fresh serial | L |
| C7 | import the vector `VRL` and re-validate | `ERR_VC_REVOKED` for the holder VC | L |
| C8 | an ignorable tag `8002` added | validates, signature covers it | L |
| C9 | separate-key profile: `enc_key` present | wrap goes to `enc_key`, key id computed over it | L |
| C10 | chain of depth 3 with `path_len` 1 and 0 | valid | L |

# 2. Negative Tests

| # | Test | Expected error | Status |
| :-: | :--- | :--- | :-: |
| D1 | **wrong VC**: signature byte flipped | `ERR_VC_SIGNATURE_INVALID` | V |
| D2 | body byte flipped, old signature | `ERR_VC_SIGNATURE_INVALID` | V |
| D3 | verified under another issuer key | `ERR_VC_SIGNATURE_INVALID` or `ERR_VC_ISSUER_UNKNOWN` | V |
| D4 | signature over the body without the domain tag | `ERR_VC_SIGNATURE_INVALID` | V |
| D5 | **expired** (`t` at or after `not_after`) | `ERR_VC_EXPIRED` | L |
| D6 | not yet valid | `ERR_VC_NOT_YET_VALID` | L |
| D7 | **revoked** serial; revoked key (kind 2) | `ERR_VC_REVOKED` | L |
| D8 | `strict` and the `VRL` is past `next_update` | `ERR_VC_REVOCATION_UNAVAILABLE` | L |
| D9 | `VRL` epoch lower than stored | refused | L |
| D10 | **scope mismatch**: purpose scope missing | `ERR_VC_USAGE_DENIED` | L |
| D11 | **constraint mismatch**: module, publisher, hash, product, tier | `ERR_VC_SCOPE_MISMATCH` | L |
| D12 | child scope not within the issuer's | `ERR_VC_CHAIN_INVALID` | L |
| D13 | child constraint wider than the issuer's | `ERR_VC_CHAIN_INVALID` | L |
| D14 | `path_len` exceeded | `ERR_VC_CHAIN_INVALID` | L |
| D15 | child interval outside the issuer's | `ERR_VC_CHAIN_INVALID` | L |
| D16 | cycle in the candidate bag | `ERR_VC_CHAIN_INVALID` | L |
| D17 | no anchor reached | `ERR_VC_ISSUER_UNKNOWN` | L |
| D18 | self-issued VC presented as trust | not an anchor: `ERR_VC_ISSUER_UNKNOWN` | L |
| D19 | `not_after` 0, unsorted tags, duplicate tag, unknown critical tag, bad length, bad UTF-8, `version` differs from `vc_major` | `ERR_VC_MALFORMED` | L |
| D20 | `vc_major` 2 | `ERR_VC_UNSUPPORTED_VERSION` | L |
| D21 | `sig_alg` other than 1 | `ERR_VC_ALGORITHM_UNSUPPORTED` | L |
| D22 | small-order or non-canonical `subject_key` | `ERR_VC_KEY_INVALID` | L |
| D23 | `subject_key` differs from the unwrapping key | `ERR_VC_SUBJECT_MISMATCH` | L |
| D24 | `recovery_approvals` with fewer than `k` valid approvals; approval signed by the requester itself; approval for another module | `ERR_VC_APPROVAL_REQUIRED` | L |
| D25 | CSR signed by another key; CSR body altered | `ERR_VC_CSR_INVALID` | L |
| D26 | issuer lacks the scope, or `path_len` 0 for an `org-ca` request | `ERR_VC_ISSUANCE_DENIED` | L |
| D27 | trust store digest mismatch | `ERR_VC_TRUST_STORE` | L |
| D28 | a text-armored VC with non-base64 characters inside the markers | `ERR_VC_MALFORMED` | L |
| D29 | file longer than 64 KiB, more than 1024 constraint items, chain of 9 | `ERR_VC_MALFORMED` or `ERR_VC_CHAIN_INVALID` | L |

# 3. Property and Fuzz Tests

| Property | Test |
| :--- | :--- |
| canonical uniqueness | any two parsers that accept a byte string agree on its meaning; any re-encoding of a valid VC equals the input |
| signature domain separation | a CSR signature never verifies as a certificate signature and the reverse; a `VRL` signature never verifies as a certificate signature |
| narrowing monotonicity | for random chains, effective scopes and constraints never widen going down |
| parser robustness | fuzz VC, CSR, `VRL`, armor and approval parsers: no allocation proportional to an unchecked length; bounded time |
| revocation monotonicity | accepted epochs never decrease; a revoked item never becomes valid by importing an older list |
| time boundaries | validity tests at `not_before - 1`, `not_before`, `not_after - 1`, `not_after` with skew 0 |

# 4. Failure Modes

| Mode | Behaviour |
| :--- | :--- |
| issuer key lost | the CA cannot issue; existing VCs stay valid until `not_after`; build a new CA and distribute it as an anchor |
| issuer key compromised | [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) Section 9 |
| clock wrong | validity and staleness errors; the monotonic high-water mark detects rollbacks; recovery refuses under `strict` |
| `VRL` feed down | `soft`: warn with age; `strict`: `ERR_VC_REVOCATION_UNAVAILABLE` |
| trust store edited by a non-agent writer | detected by the signed digest: `ERR_VC_TRUST_STORE`, audit entry |
| CSR for a key the requester does not hold | refused at the signature check |
| VC for the wrong person (identity error at the RA) | revoke; recovery already performed under it stays performed; audit shows what was recovered |
| two VCs with the same serial under one issuer | the ledger prevents it; if it happens, revocation by serial hits both; the issuer revokes by key instead |
| future minor with a critical tag | refused by an old verifier (`ERR_VC_MALFORMED`); ignorable tags pass |

# 5. Pending Conventions of the VC Files

| Id | Subject | File |
| :--- | :--- | :--- |
| R10-DCV-04 | share release format and the challenge exchange details tied to it | [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md), [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) |
| R10-DCV-05 | release service protocol | [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) |
| R10-DCV-07 | extensions, media types and armor labels (`.vc`, `.vkey`, `.vcsr`, `.vrl`) | [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) |
| R10-DCV-08 | optional online revocation query | [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) |
| R10-DCV-09 | trusted time (notary) for VC validation, extends R7-SEAL-16 | [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) |
| R10-DCV-10 | transparency log for issuance and audit heads, extends R7-SEAL-19 | [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) |
| R10-DCV-11 | hardware token profiles | [`17-vc-key-storage.md`](17-vc-key-storage.md) |
| R10-DCV-12 | registry registration of `VcError` and `DcvbfError` | [`19-vc-error-enum.md`](19-vc-error-enum.md) |
| R10-DCV-13 | CLI transcription | [`22-vc-cli-commands.md`](22-vc-cli-commands.md) |
| R10-DCV-15 | `enc_key` possession challenge byte form | [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) |
| R7-SEAL-10 | VC, `VRL` and CSR byte formats | **resolved here** (files 12 to 16); the `.vkey` bundle is a self-issued VC |
| R7-SEAL-11 | separate encryption key profile | resolved as the VC constraint `enc_key` ([`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) Section 7) |
| R7-SEAL-21 | X.509 interoperability profile | still reserved; not designed here |

# 6. Cross-Links

[`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md) · [`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) · [`../dcvbf/15-conformance-tests.md`](../dcvbf/15-conformance-tests.md)
