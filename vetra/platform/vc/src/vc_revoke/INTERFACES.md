# vc_revoke: interfaces and conventions

Facade `../vc_revoke.vtra`, parts in this folder. Library document set: `docs/platform/seal/11` to `22` (VRL, revocation lookups, staleness (seal 16)). Import `$import: $vc::vc_revoke;` (compile with `--root vc=<vetra>/platform/vc/src --root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); parts import alone. Parts are `$lang: 1;`; a unit that imports them needs a root unit of level 4 while `crypto_core` is level 4.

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

`vrl`: `VcVrl VC_REV_ENTRY VC_REV_SERIAL VC_REV_KEY vc_vrl_parse vc_vrl_verify vc_vrl_encode_body vc_vrl_sign vc_vrl_epoch_check vc_rev_serial vc_rev_key vc_rev_fresh`.

## Rules for consumers

* Nothing allocates and nothing calls the operating system; every buffer is the caller's or a bounded stack array.
* Parse before use: `vc_parse` (and the CSR and VRL parsers) are the only way to obtain offsets; the other calls assume a parsed record.
* Signatures are Ed25519 over the domain tag, one NUL byte and the body; the five tags live in `vc_format/signing.vtra`.
