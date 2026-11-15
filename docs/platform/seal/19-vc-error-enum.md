# VC: THE `VcError` ENUM

- **NOTE**: One registry enum for the failures of the VC layer. Band `E7660..E7679`, in the crypto libraries block (`CRYPTO_LIBS`, `E7400`-`E7799`), directly after `SealError` (`E7640..E7659`, [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 9, which is full) and before `DcvbfError` (`E7680..E7699`, [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)). The style is that of the registry ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8): one `@error_band`, variants equal to their absolute discriminants. Registration of the slot in the registry tables is **PENDING CONVENTION (R10-DCV-12)**; the band is declared here, which is what the registry checker scans, the same way `SealError` was introduced (R7-SEAL-05).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [The Enum](#1-the-enum)
2. [Meaning, Step and Causes](#2-meaning-step-and-causes)
3. [Mapping to Seal Errors](#3-mapping-to-seal-errors)
4. [Rules](#4-rules)
5. [Cross-Links](#5-cross-links)

---

# 1. The Enum

```vetra
@error_band("E7660..E7679")
$enum: VcError : u16 {
    ERR_VC_MALFORMED               = 7660,   # magic, tags, lengths, canonical form, limits or text armor invalid
    ERR_VC_UNSUPPORTED_VERSION     = 7661,   # vc_major higher than supported
    ERR_VC_SIGNATURE_INVALID       = 7662,   # an Ed25519 signature in the chain does not verify
    ERR_VC_ISSUER_UNKNOWN          = 7663,   # no chain to an anchor, or the recovery authority is not reached
    ERR_VC_CHAIN_INVALID           = 7664,   # cycle, length, path_len, scope or constraint widening, interval not nested
    ERR_VC_NOT_YET_VALID           = 7665,   # validation time before not_before
    ERR_VC_EXPIRED                 = 7666,   # validation time at or after not_after
    ERR_VC_REVOKED                 = 7667,   # serial or key listed in a VRL or in trust.yml revoked
    ERR_VC_REVOCATION_UNAVAILABLE  = 7668,   # strict policy and revocation data missing or stale
    ERR_VC_USAGE_DENIED            = 7669,   # the requested scope is not in the effective scopes
    ERR_VC_SCOPE_MISMATCH          = 7670,   # a constraint does not match the module, product, publisher, hash or tier
    ERR_VC_SUBJECT_MISMATCH        = 7671,   # the VC subject key is not the key presented or used for the wrap
    ERR_VC_KEY_INVALID             = 7672,   # a public key fails validation (non-canonical, off curve, small order)
    ERR_VC_CSR_INVALID             = 7673,   # CSR malformed or its proof of possession fails
    ERR_VC_ISSUANCE_DENIED         = 7674,   # issuer lacks scope, path_len, validity or policy permission
    ERR_VC_ALGORITHM_UNSUPPORTED   = 7675,   # sig_alg other than Ed25519
    ERR_VC_TRUST_STORE             = 7676,   # trust store unreadable, inconsistent or tampered
    ERR_VC_APPROVAL_REQUIRED       = 7677,   # dual control or issuance approval not satisfied
    ERR_VC_KEY_UNAVAILABLE         = 7678,   # the private key cannot be loaded, used or fails its self-check
    ERR_VC_INTERNAL                = 7679    # invariant violation inside the VC layer
}
```

The enum is complete in its band (20 of 20).

# 2. Meaning, Step and Causes

| Error | Validation step ([`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 6) | Typical causes (reused registry entries) |
| :--- | :-: | :--- |
| `ERR_VC_MALFORMED` | 1 | none (a structural error) |
| `ERR_VC_UNSUPPORTED_VERSION` | 1 | none |
| `ERR_VC_SIGNATURE_INVALID` | 4 | `InvalidSignature` (`E7003`), `DhEccError::InvalidSignature` (`E7471`) |
| `ERR_VC_ISSUER_UNKNOWN` | 3, 13 | none |
| `ERR_VC_CHAIN_INVALID` | 3, 5, 6, 7, 8 | `X509PkiError::ChainNotFound` (`E7403`) is the nearest std concept; not reused as a cause |
| `ERR_VC_NOT_YET_VALID`, `ERR_VC_EXPIRED` | 5 | `X509PkiError::ExpiredOrNotYetValid` (`E7404`) as the nearest std concept |
| `ERR_VC_REVOKED`, `ERR_VC_REVOCATION_UNAVAILABLE` | 9 | none |
| `ERR_VC_USAGE_DENIED` | 10 | none |
| `ERR_VC_SCOPE_MISMATCH` | 12 | none |
| `ERR_VC_SUBJECT_MISMATCH` | 11 | none |
| `ERR_VC_KEY_INVALID` | 2 | `InvalidKey` (`E7005`), `DhEccError::SmallSubgroup` (`E7472`), `DhEccError::LowOrderPoint` |
| `ERR_VC_CSR_INVALID` | issuance step 1 | `InvalidSignature` (`E7003`) |
| `ERR_VC_ISSUANCE_DENIED` | 6 and issuance | none |
| `ERR_VC_ALGORITHM_UNSUPPORTED` | 1 | none |
| `ERR_VC_TRUST_STORE` | any (store load) | I/O errors |
| `ERR_VC_APPROVAL_REQUIRED` | 14 and issuance | none |
| `ERR_VC_KEY_UNAVAILABLE` | key use | `CryptoEnclaveError::ERR_CRYPTO_ENCLAVE_KEYSTORE_LOCKED` (`E7083`), `ERR_CRYPTO_ENCLAVE_KEYSTORE_NO_ENTRY` (`E7084`), `ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE` (`E7075`), `ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE` (`E7085`) |

# 3. Mapping to Seal Errors

When a VC is validated inside a seal operation the outward error is the `SealError` of the check, with the `VcError` as cause ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md)):

| `VcError` cause | Outward `SealError` |
| :--- | :--- |
| `ERR_VC_SIGNATURE_INVALID`, `ERR_VC_MALFORMED`, `ERR_VC_ALGORITHM_UNSUPPORTED`, `ERR_VC_UNSUPPORTED_VERSION` | `ERR_SEAL_SIGNATURE_INVALID` or `ERR_SEAL_CONTAINER_INVALID` (when found inside a container) |
| `ERR_VC_ISSUER_UNKNOWN`, `ERR_VC_CHAIN_INVALID`, `ERR_VC_TRUST_STORE`, `ERR_VC_USAGE_DENIED`, `ERR_VC_SCOPE_MISMATCH` | `ERR_SEAL_UNTRUSTED_SIGNER` (signing) or `ERR_SEAL_SCOPE_DENIED` |
| `ERR_VC_NOT_YET_VALID`, `ERR_VC_EXPIRED` | `ERR_SEAL_EXPIRED` |
| `ERR_VC_REVOKED`, `ERR_VC_REVOCATION_UNAVAILABLE` | `ERR_SEAL_SIGNER_REVOKED` |
| any `VcError` during source recovery | `ERR_SEAL_GRANT_REQUIRED` (sealed path) or `ERR_DCV_RECOVERY_DENIED` (standalone) |
| `ERR_VC_KEY_UNAVAILABLE` | `ERR_SEAL_KEYSTORE_UNAVAILABLE` |

# 4. Rules

| Rule | Statement |
| :--- | :--- |
| one error per failed operation | the std error, when any, is the cause in the diagnostic's cause chain |
| no secrets | audit records carry the code, step, `cert_id` and key ids only |
| the std enums keep their bands | none is copied or renumbered |
| `vetra explain E7660` | prints the Section 2 row for the code |

# 5. Cross-Links

[`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) · [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
