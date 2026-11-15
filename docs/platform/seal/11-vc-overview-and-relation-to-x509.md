# VETRA CERTIFICATE (VC): OVERVIEW AND RELATION TO X.509, TLS 1.3, SSH CERTIFICATES AND BISCUIT

- **NOTE**: The **VC** (Vetra Certificate) is the certificate format of the Vetra environment: a signed binding of an Ed25519 public key to a name, a validity interval, a set of **scopes** (what the key may do) and **constraints** (to which products, modules and names the scopes apply). It is used for **publisher and organization identities** of the seal layer and as the **authorization for source recovery** of DCVBF modules ([`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)). This file and files 12 to 22 are the **normative specification** that [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1 refers to; the field names and scope names of that section are kept identical. They resolve the VC, `VRL` and CSR parts of **R7-SEAL-10**.
- **NOTE (status)**: DESIGN. Nothing is implemented. Test vectors computed with independent implementations are in [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md).
- **NOTE (honesty)**: a VC proves that an **issuer** authorized a **key** for stated purposes. It does not prove that a person is trustworthy, and with direct recovery wraps it does not by itself prevent a key holder from decrypting ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 2).

## Table of Contents

1. [Purpose and Uses](#1-purpose-and-uses)
2. [The File Set](#2-the-file-set)
3. [Relation to X.509 and ASN.1 DER](#3-relation-to-x509-and-asn1-der)
4. [Comparison Table](#4-comparison-table)
5. [Why a Vetra-Specific Profile](#5-why-a-vetra-specific-profile)
6. [Naming: Seal Scopes and the Owner's Terms](#6-naming-seal-scopes-and-the-owners-terms)
7. [What a VC Is Not](#7-what-a-vc-is-not)
8. [The `.vkey` Bundle as a Self-Issued VC](#8-the-vkey-bundle-as-a-self-issued-vc)
9. [Cross-Links](#9-cross-links)

---

# 1. Purpose and Uses

| Use | Leaf scope | Consumer |
| :--- | :--- | :--- |
| publisher identity: container signatures verify without per-key import | `seal-sign` | seal verification V-checks ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md)) |
| recipient identity: a key that may receive wraps | `seal-recipient` | `vetra seal --seal-recipient`, group keys |
| organization identity: issues VCs | `org-ca` | trust stores ([`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md)) |
| native library and image signers | `native`, `image` | `trust.yml` scopes |
| debug and export grants | `seal-debug`, `seal-export` | agent grants |
| **source recovery** of DCVBF modules | `source-recovery` | the decompiler and the agent |

# 2. The File Set

| File | Topic |
| :-: | :--- |
| 11 | this file |
| 12 | [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md): byte-level layout, canonical rules, PEM armor |
| 13 | [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md): scopes, constraints, ignorable tags |
| 14 | [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md): roots, chains, the validation algorithm |
| 15 | [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md): CSR, who may issue, enrollment |
| 16 | [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md): `VRL` bytes, short-lived VCs, rotation |
| 17 | [`17-vc-key-storage.md`](17-vc-key-storage.md): OS stores, tokens |
| 18 | [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md): who recovers, dual control, audit |
| 19 | [`19-vc-error-enum.md`](19-vc-error-enum.md): `VcError` |
| 20 | [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md): verified vectors |
| 21 | [`21-vc-conformance-and-pending.md`](21-vc-conformance-and-pending.md): tests, pending ids |
| 22 | [`22-vc-cli-commands.md`](22-vc-cli-commands.md): `vetra vc ...` for the CLI owner |

# 3. Relation to X.509 and ASN.1 DER

| Aspect | X.509 v3 (RFC 5280) | VC |
| :--- | :--- | :--- |
| encoding | ASN.1 DER: TBSCertificate, nested SEQUENCEs, OIDs, string types, time types | canonical TLV: `tag u16, len u32, value`, fixed-width integers, UTF-8 names ([`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md)) |
| names | distinguished names (RDN sequences) | a display `subject_name` and `issuer_name` (UTF-8), identity is the **key** (`issuer_key`, `subject_key`) |
| key identification | SubjectKeyIdentifier and AuthorityKeyIdentifier extensions | the issuer is named by its public key; `key_id` derivation is the seal's ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 8.2) |
| usage | keyUsage and extendedKeyUsage (OIDs) | `scopes` bit set with seal names |
| CA and path length | basicConstraints (cA, pathLenConstraint) | scope `org-ca` and `path_len` |
| name constraints | nameConstraints extension | constraint `name_permit` (prefix match) |
| extensions | critical flag per extension | tags below `0x8000` are critical, from `0x8000` ignorable |
| signature | any algorithm identified by OID | Ed25519 only (RFC 8032), message `vetra-seal/v1/keycert\0 || body` |
| validity | UTCTime/GeneralizedTime | `u64` Unix seconds |
| revocation | CRL (RFC 5280), OCSP (RFC 6960) | `VRL` ([`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)); online check optional (R10-DCV-08) |
| parser surface | large (DER, many types, historic quirks) | small, fixed tag set |
| canonical form | DER is canonical but certificates in the wild are often re-encoded (BER, string-type variance) | one byte string per meaning; non-canonical input is rejected |
| interoperability | universal | none with web PKI; a mapping to X.509 is reserved by the seal set (R7-SEAL-21); the std PKI family (`X509PkiError`, [`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md)) stays the tool for real X.509 |

**Relation to ASN.1 DER in one sentence:** the VC keeps the X.509 *structure of meaning* (issuer, subject, serial, validity, usage, constraints, signature, chains, revocation) and drops ASN.1, OIDs and algorithm agility.

# 4. Comparison Table

Statements about other formats are from their public specifications (RFC 5280, RFC 8446, RFC 8410, OpenSSH `PROTOCOL.certkeys`, the Biscuit specification) as known to the author; re-check before quoting.

| Property | X.509 v3 | TLS 1.3 | OpenSSH certificates | Biscuit | **VC** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| what it is | identity certificate | a protocol; carries X.509 chains (`Certificate`) and proves possession (`CertificateVerify`) | key certificate signed by a CA key | authorization **token** with attenuation | identity and authorization certificate for Vetra keys |
| encoding | ASN.1 DER | TLS presentation language around X.509 | SSH wire format (strings, `uint64`) | protobuf blocks | canonical TLV |
| signature algorithms | many (RSA, ECDSA, Ed25519 per RFC 8410, ...) | negotiated list | by key type (Ed25519, ECDSA, RSA) | Ed25519 (public-key blocks) | Ed25519 only |
| chains | yes, arbitrary depth, intermediates | yes, via X.509 | **no**: one CA signs the end certificate | a chain of **blocks** from the authority block, attenuating | yes, `org-ca` with `path_len` |
| attenuation | name and policy constraints in CA certs | none | none | **yes**: any holder appends a restricting block offline | scopes and constraints only narrow along a chain; no holder-side attenuation |
| constraints | nameConstraints, policyConstraints | n/a | critical options, extensions, principals | Datalog facts, rules, checks | scopes, product prefixes, name prefixes, recovery module, publisher and hash lists, tier cap, approvals |
| validity | notBefore, notAfter | per certificate | valid after, valid before | optional expiration checks | `not_before`, `not_after` |
| revocation | CRL, OCSP, stapling | OCSP stapling | KRL | revocation identifiers per block | `VRL` by serial or key; short-lived VCs; optional online check |
| key use | keyUsage, EKU | n/a | cert type user or host | n/a | scopes |
| offline verification | yes with store, revocation weak | handshake online | yes | yes | yes, revocation by cached `VRL` |
| subject | name plus key | server or client | principals plus key | not a subject, a bearer of rights | key plus display name |
| complexity of a verifier | high | high | low to moderate | moderate (Datalog engine) | low |
| designed for | web and enterprise PKI | transport security | login and host trust | distributed authorization | Vetra seal, recovery, trust stores |

Closest relatives: **OpenSSH certificates** (compact binary, one CA concept, critical options) for the encoding style and **X.509** for chains and `path_len`. Not adopted from Biscuit: holder-side attenuation, because a recovery authorization must not be narrowed or widened by a holder in a way the issuer cannot audit.

# 5. Why a Vetra-Specific Profile

| Reason | Detail |
| :--- | :--- |
| consistency | the seal manifest and the VBF container already use canonical TLV and `ULEB`/fixed-width integers; a VC in the same style needs no new parser class |
| one algorithm | Ed25519 with `verify_strict` is pinned by the seal ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 3); a certificate format with algorithm agility would reintroduce downgrade questions |
| domain scopes | `source-recovery`, `seal-recipient` have no X.509 OIDs; encoding them as private OIDs gains nothing |
| hostile input | VCs arrive inside containers from untrusted parties; a minimal grammar with bounded counts is easier to bound than DER |
| determinism | VC bytes enter hashes and audit records; canonical bytes make fingerprints stable |
| dual use | the subject key is also a wrap recipient (birational map); the VC states which key is used for wraps (`enc_key` constraint) |

The price: no tool outside Vetra reads a VC. That is accepted; interoperability certificates are the job of the reserved X.509 profile.

# 6. Naming: Seal Scopes and the Owner's Terms

The seal set names scopes in `trust.yml` style (lowercase with hyphens). The owner's requirement names key usages in snake case. They are **the same bits**:

| Seal scope (normative spelling in files and `trust.yml`) | Owner's term | Meaning |
| :--- | :--- | :--- |
| `seal-sign` | `code_signing` | the key may sign containers and code |
| `seal-recipient` | `seal_recipient` | the key may be a wrap recipient |
| `source-recovery` | `code_recovery` | the key may recover source of DCVBF modules |
| `org-ca` | `cert_sign` | the key may issue VCs |
| `native`, `image`, `seal-debug`, `seal-export` | same words | as in the seal set |

Tools accept the snake-case spellings as aliases on the command line and in YAML; the binary form is the bit set.

# 7. What a VC Is Not

| Not | Because |
| :--- | :--- |
| a licence | no legal effect ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 4) |
| an access-control list entry for stored data | with direct wraps access is a matter of key possession |
| a bearer token | possession of the certificate file confers nothing; the **private key** is the credential |
| proof of a human identity | the issuer verifies identity out of band ([`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md)) |
| secret | a VC is public data |

# 8. The `.vkey` Bundle as a Self-Issued VC

[`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5 describes a public key bundle `.vkey` with a self-signature. With the VC defined, the bundle is a **self-issued VC**: `issuer_key` equals `subject_key`, the scopes are the purposes requested, and the signature is the self-signature (proof of possession). A self-issued VC is **never trusted by itself**; trust comes from the store entry (`signers`, `organizations`) or from a chain to one. This keeps one certificate format for all public key distribution; the file extension `.vkey` may remain as the name of such a file (R10-DCV-07).

# 9. Cross-Links

[`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md)
