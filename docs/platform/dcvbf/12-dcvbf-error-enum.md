# DCVBF: THE `DcvbfError` ENUM

- **NOTE**: One registry enum for the failures of the DCVBF layer. Band `E7680..E7699`, in the crypto libraries block (`CRYPTO_LIBS`, `E7400`-`E7799`; `E7640..E7659` is `SealError`, `E7660..E7679` is `VcError` ([`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md))). The style is that of the registry ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8): one `@error_band`, variants equal to their absolute discriminants. Registration of the slot in the registry tables is **PENDING CONVENTION (R10-DCV-12)**; the band is declared here, which is what the registry checker scans, the same way `SealError` was introduced.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [The Enum](#1-the-enum)
2. [Meaning and Typical Causes](#2-meaning-and-typical-causes)
3. [Rules](#3-rules)
4. [Mapping to Other Errors](#4-mapping-to-other-errors)
5. [Cross-Links](#5-cross-links)

---

# 1. The Enum

```vetra
@error_band("E7680..E7699")
$enum: DcvbfError : u16 {
    ERR_DCV_NOT_RECOVERABLE        = 7680,   # no DCV bit, stripped, recovery policy 0, or tier not available
    ERR_DCV_MANIFEST_INVALID       = 7681,   # DCVM, DCVW or recovery section structure fails check 18
    ERR_DCV_UNSUPPORTED_VERSION    = 7682,   # dcv_major or suite_id not supported for back-conversion
    ERR_DCV_UNSUPPORTED_FEATURE    = 7683,   # an unknown recovery_features bit or an unknown VLZ dict_id (lowering is unaffected)
    ERR_DCV_NO_WRAP                = 7684,   # no wrap record opens with a key of the requester, or none was given at emission
    ERR_DCV_KEY_COMMIT_FAILED      = 7685,   # the unwrapped key does not match the committed key
    ERR_DCV_DECRYPT_FAILED         = 7686,   # AEAD or wrap failure (uniform, no oracle)
    ERR_DCV_PLAINTEXT_MISMATCH     = 7687,   # SHA-256 of a decrypted section differs from pt_sha256
    ERR_DCV_CORE_MISMATCH          = 7688,   # recompiled source or recomputed projection differs from plain_core_hash
    ERR_DCV_BIND_MISMATCH          = 7689,   # DCVM disagrees with the seal manifest tag 0017 or the extra hash differs
    ERR_DCV_FIDELITY_UNMET         = 7690,   # a claimed round-trip level fails its hash check
    ERR_DCV_RECOVERY_DENIED        = 7691,   # authorization rules refuse (cause: a VcError, a SealError or policy)
    ERR_DCV_AUDIT_FAILED           = 7692,   # the audit entry could not be written; recovery aborted
    ERR_DCV_STRIP_REFUSED          = 7693,   # strip-recovery input inconsistent or output hash differs from plain_core_hash
    ERR_DCV_EMIT_FAILED            = 7694,   # the writer could not produce the recovery sections (cause: inner error)
    ERR_DCV_SOURCE_INVALID         = 7695,   # source tree, name or text not representable, or recovered tables or text streams malformed
    ERR_DCV_FORMATTER_MISMATCH     = 7696,   # the formatter named by fmt_ident is not available
    ERR_DCV_RESOURCE_LIMIT         = 7697,   # a limit of Section 7 of the manifest file or the ratio cap (also of a VLZ text stream) is exceeded
    ERR_DCV_SHARE_INSUFFICIENT     = 7698,   # fewer than threshold distinct approver shares
    ERR_DCV_INTERNAL               = 7699    # invariant violation inside the DCVBF layer
}
```

The enum is complete in its band (20 of 20). DCVBF 2.0 introduces **no new code**: the new failure causes of the VLZ text streams, the uid-keyed tables, UVCF `Domain 26` subtype `3` (`N=64`) bulk recovery arrays, and `adv-math-calc` `RALT(65)`/`RDER(66)`/`RLNK(64)` DAG checks map onto the entries above (Section 2). In the unified 64-bit operational word framing (`[CLS:8 | Header:24 | Payload/IDs:32]`, `operational-bytecodes-v14.xlsx`), `DcvbfError` (`E7680..E7699`) occupies the **`0x00` 56-bit Error Band** (`[0x00:8 | ns:24 | local:32]`, `err.vrg`).

# 2. Meaning and Typical Causes

| Outward error | Typical causes (reused entries) |
| :--- | :--- |
| `ERR_DCV_DECRYPT_FAILED` | `CipherError::TagMismatch` (`E7422`), `InvalidTag` (`E7002`), `DhEccError::SmallSubgroup` (`E7472`), `CryptoError::ERR_CRYPTO_VERIFICATION_FAILED` (`E7021`) |
| `ERR_DCV_EMIT_FAILED` | `CryptoError::ERR_CRYPTO_ENTROPY_FAILURE` (`E7025`), compiler errors from the front end |
| `ERR_DCV_RECOVERY_DENIED` | any `VcError` (`E7660..E7679`) or `SealError::ERR_SEAL_GRANT_REQUIRED` (`E7657`) |
| `ERR_DCV_MANIFEST_INVALID`, `ERR_DCV_CORE_MISMATCH` | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) check `recovery`, `CompileError::ERR_COMP_IR_VERIFY_FAILED` (`E9221`) |
| `ERR_DCV_KEY_COMMIT_FAILED` | none: a commitment failure has no lower-level error |
| `ERR_DCV_UNSUPPORTED_FEATURE` | an unknown `recovery_features` bit; an unknown VLZ `dict_id` in `RTX1` or `RTX2` (decoding only, lowering is unaffected); `dict_id 2` without `RTX1` |
| `ERR_DCV_RESOURCE_LIMIT` | the ratio `raw_len / enc_len` above 1024 or a size above `2^31 - 1` of a section or text stream; a count that exceeds the remaining bytes |
| `ERR_DCV_SOURCE_INVALID` (after successful decryption and plaintext hash) | malformed VLZ text (distance beyond history, match beyond `raw_len`, more than 5 virtual bytes, `raw_len` different from the manifest, with `ERR_INTERP_BYTECODE_VERIFY` (`E9467`, check `container`, rule `V1.13`) as the cause); text segments that do not consume the decompressed stream exactly; a name outside `[A-Za-z0-9_]+`, starting with a digit or longer than 255 bytes; a NUL byte inside a source text at emission; `RNAM` rows not ascending by uid, `core_uid_count` different from the decoded core, a `uid_ref` out of range; an unknown node `kind` or attribute `vtype` |

# 3. Rules

| Rule | Statement |
| :--- | :--- |
| one error per failed operation | the lower-level error is the cause in the `ErrorGroup`/cause chain of the diagnostic |
| no secrets | the audit record carries the code, the step number of [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 4, `rec_id` and `key_id`, never keys or plaintext |
| uniform decrypt failure | steps 6 to 8 of the decompiler may all report `ERR_DCV_DECRYPT_FAILED` to the requester; the audit entry records the precise step |
| bands of other enums | `SealError`, `VcError`, std enums keep their bands; none is copied or renumbered |

# 4. Mapping to Other Errors

| Situation | Outward error of the sealed path | Outward error of the standalone tool |
| :--- | :--- | :--- |
| no authorization for recovery | `ERR_SEAL_GRANT_REQUIRED` (cause `ERR_DCV_RECOVERY_DENIED`) | `ERR_DCV_RECOVERY_DENIED` |
| signature or trust failure of the container | `SealError` (V1 to V8) | not applicable |
| VBF part invalid | `ERR_INTERP_BYTECODE_VERIFY` | same |

# 5. Cross-Links

[`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) · [`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
