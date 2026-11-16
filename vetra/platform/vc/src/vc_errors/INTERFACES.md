# vc_errors: interfaces and conventions

Facade `../vc_errors.vtra`, parts in this folder. Library document set: `docs/platform/seal/11` to `22` (VcError band E7660 .. E7679 (seal 19)). Import `$import: $vc::vc_errors;` (compile with `--root vc=<vetra>/platform/vc/src --root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); parts import alone. Parts are `$lang: 1;`; a unit that imports them needs a root unit of level 4 while `crypto_core` is level 4.

## Conventions of the concrete subset

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, VcError]` | `int64` status: 0 or the band number `VC_E_*` (E7660 .. E7679) | payload enums at this rung, registry enum |
| `Certificate`, `Csr`, `Vrl` classes | records of offsets into the caller's file buffer (`VcCert`, `VcCsr`, `VcVrl`); the buffer must outlive the record and must not change | classes, slices in structs |
| trust store, `trust.yml` | binary anchor records and a concatenation of 42 byte revocation entries passed as slices | file I/O and YAML |
| collections of certificates | concatenated files in one slice; chains are written into a caller buffer | allocator |
| validation time | `uint64` seconds since 1970-01-01 UTC passed by the caller | clock library |
| names with digits | file and code names carry digits as words; the Ed25519 and X25519 calls keep the std spelling | |

## Names

`codes`: `VC_OK VC_E_MALFORMED VC_E_UNSUPPORTED_VERSION VC_E_SIGNATURE_INVALID VC_E_ISSUER_UNKNOWN VC_E_CHAIN_INVALID VC_E_NOT_YET_VALID VC_E_EXPIRED VC_E_REVOKED VC_E_REVOCATION_UNAVAILABLE VC_E_USAGE_DENIED VC_E_SCOPE_MISMATCH VC_E_SUBJECT_MISMATCH VC_E_KEY_INVALID VC_E_CSR_INVALID VC_E_ISSUANCE_DENIED VC_E_ALGORITHM_UNSUPPORTED VC_E_TRUST_STORE VC_E_APPROVAL_REQUIRED VC_E_KEY_UNAVAILABLE VC_E_INTERNAL vc_error_name`.

## Rules for consumers

* Nothing allocates and nothing calls the operating system; every buffer is the caller's or a bounded stack array.
* Parse before use: `vc_parse` (and the CSR and VRL parsers) are the only way to obtain offsets; the other calls assume a parsed record.
* Signatures are Ed25519 over the domain tag, one NUL byte and the body; the five tags live in `vc_format/signing.vtra`.
