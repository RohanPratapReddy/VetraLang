# vc_chain: interfaces and conventions

Facade `../vc_chain.vtra`, parts in this folder. Library document set: `docs/platform/seal/11` to `22` (trust store records, chain building and validation (seal 14, 21)). Import `$import: $vc::vc_chain;` (compile with `--root vc=<vetra>/platform/vc/src --root cr=<vetra>/std/crypto/src --root sc=<vetra>/std/core/src`); parts import alone. Parts are `$lang: 1;`; a unit that imports them needs a root unit of level 4 while `crypto_core` is level 4.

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

`trust`: `VC_ANCHOR_* VcPolicy VcResult vc_anchor_put vc_anchor_find vc_anchor_may_certify vc_anchor_flags vc_anchor_path_len vc_anchor_not_before vc_anchor_not_after`. `validate`: `vc_chain_nth vc_chain_build vc_chain_time vc_chain_policy vc_chain_revocation vc_validate`. `facts`: `vc_check_subject vc_chain_match vc_chain_match_module vc_chain_match_product vc_chain_match_publisher vc_chain_match_hash vc_chain_match_tier vc_chain_authority`.

## Rules for consumers

* Nothing allocates and nothing calls the operating system; every buffer is the caller's or a bounded stack array.
* Parse before use: `vc_parse` (and the CSR and VRL parsers) are the only way to obtain offsets; the other calls assume a parsed record.
* Signatures are Ed25519 over the domain tag, one NUL byte and the body; the five tags live in `vc_format/signing.vtra`.
