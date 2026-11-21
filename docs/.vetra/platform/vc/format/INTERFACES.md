# vc_format: interfaces and conventions

Facade `vpi.vtra`, parts in this folder (the byte helpers moved to `../common/bytes.vtra`). Library document set: `docs/platform/seal/11` to `22` (VC binary format, signing domains, ids, armor (seal 11, 12, 20)). Import `$import: $vc::format;` (compile with `--root vc=<vetra>/platform/vc --root cr=<vetra>/std/crypto --root sc=<vetra>/std/core`); parts import alone. Parts are `$lang: 1;`; a unit that imports them needs a root unit of level 4 while `crypto_core` is level 4.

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

`bytes`: `vc_get16/32/64 vc_put16/32/64 vc_eq vc_starts vc_utf8_ok vc_unhex vc_copy vc_to_hex`. `signing`: `VC_DOMAIN_* VC_MSG_MAX vc_domain_put vc_sign_body vc_verify_body vc_sha256 vc_key_id vc_fingerprint vc_fingerprint_hex vc_cert_id`. `envelope`: `VC_ENV_* VC_HEADER_LEN VC_TRAILER_LEN VC_FILE_MAX vc_magic_put vc_env_parse vc_env_total vc_env_build`. `cert`: `VcCert vc_parse vc_encode_body vc_cert_sign vc_cert_verify vc_pubkey_ok vc_tlv_head`. `armor`: `VC_ARMOR_* vc_armor_label vc_armor_encode vc_armor_decode`.

## Rules for consumers

* Nothing allocates and nothing calls the operating system; every buffer is the caller's or a bounded stack array.
* Parse before use: `vc_parse` (and the CSR and VRL parsers) are the only way to obtain offsets; the other calls assume a parsed record.
* Signatures are Ed25519 over the domain tag, one NUL byte and the body; the five tags live in `format/signing.vtra`.
