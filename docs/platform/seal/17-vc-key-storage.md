# VC: KEY STORAGE FOR CERTIFICATE KEYS

- **NOTE**: Where the private keys behind VCs live and what that really guarantees. The backends, the guarantee levels and the 64-byte secret form are those of [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 2 and [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 2; this file adds the **per-role recommendations** for VC keys (root, CA, publisher, installation, recovery) and the special case of keys that must also **open wraps** (recovery recipients).
- **NOTE (honesty)**: a key that must open wraps needs the X25519 form of the secret in the memory of the process that unwraps (as the seal states for the installation key). Hardware that only signs does **not** protect the recovery capability. Hardware token profiles are **PENDING CONVENTION (R10-DCV-11)**.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [What a VC Key Does](#1-what-a-vc-key-does)
2. [Backends](#2-backends)
3. [Recommendations by Role](#3-recommendations-by-role)
4. [Recovery Keys Specifically](#4-recovery-keys-specifically)
5. [Offline Roots and Ceremonies](#5-offline-roots-and-ceremonies)
6. [Backup, Escrow and Loss](#6-backup-escrow-and-loss)
7. [Load-Time Checks](#7-load-time-checks)
8. [Cross-Links](#8-cross-links)

---

# 1. What a VC Key Does

| Operation | Keys | Needs the secret |
| :--- | :--- | :--- |
| sign a VC, a `VRL`, a CSR, a container | Ed25519 seed | signing only (HSM-capable) |
| open recovery wraps and content-key wraps | the X25519 scalar derived from the seed (`clamp(SHA-512(seed)[0..32])`) or the separate `enc_key` secret | the scalar in memory of the unwrapping process |
| approve (dual control) | Ed25519 for the approval signature, X25519 for the share | both |

# 2. Backends

The backends are the seal's (`KeyStoreKind`): macOS Secure Enclave wrapping, TPM 2.0 (`Tpm2Context`), Windows CNG and DPAPI, Linux keyring, Secret Service and macOS Keychain, encrypted file vault and PKCS#12 file, and PKCS#11 HSMs (`HsmPkcs11Session`). Their guarantee levels (`hardware-wrapped`, `hardware-resident`, `os-wrapped`, `os-protected`, `user-session`, `file`) and the statement that the seed is in agent memory while in use apply unchanged ([`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 2). Std names: `Pkcs11Mechanism`, `Tpm2Context`, `Argon2::derive_key`, `ShamirSecretShare` ([`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md)).

# 3. Recommendations by Role

| Role | Recommended storage | Why |
| :--- | :--- | :--- |
| Vetra release root | offline HSM or air-gapped machine, **hardware-resident** where the HSM supports Ed25519 (signing only), threshold split of any backup with `ShamirSecretShare` | used rarely; compromise ends the trust domain |
| organization root and CA | HSM (signing in the HSM), online CA behind the HSM with an issuance policy, root offline | CAs only sign |
| publisher / CI signing key | HSM or TPM-wrapped; CI secrets store with short-lived VCs | signing only |
| installation key (IK) | the seal agent's backend (platform default) | already the seal's design |
| group recipient key | member installations' backends; the group secret travels only as wraps | [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 6.4 |
| **recovery officer / auditor** | a **separate** key from any signing key, hardware-wrapped (TPM or Secure Enclave wrapping) or an offline vault, usable only through the agent | unwrapping needs the scalar in memory; limit who can reach that memory |
| approver in dual control | a personal hardware-wrapped key, approval requires user presence (platform prompt) | the second factor of dual control |

# 4. Recovery Keys Specifically

| Topic | Rule |
| :--- | :--- |
| separation | do not use a recovery key for signing, and do not use the installation key as a recovery key when the separate-key profile (`enc_key`) can be afforded; with `enc_key` the X25519 secret is a distinct key held in the same store entry family under alias `vetra-recovery-enc` |
| signing-only HSMs | an HSM that signs but cannot do X25519 cannot unwrap; the unwrapping X25519 secret must then live in software or in a wrapper (TPM, Secure Enclave): the recovery capability is only as protected as that wrapper |
| use through the agent | `vetra dcvbf decompile` calls the seal agent; the agent never returns the scalar; it returns the unwrapped tier key only inside the process that decrypts, or performs the decryption in its worker |
| user presence | policy `vc.recovery_user_presence: true` requires an interactive confirmation (and a hardware touch where the backend supports it) for each unwrap |
| audit | key load events (`key_load`) and unwrap events are audited ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md)) |
| export | `seal.allow_key_export` stays `false`; recovery keys are never exported in clear |

# 5. Offline Roots and Ceremonies

| Step | Practice |
| :-: | :--- |
| 1 | generate the root on an air-gapped machine with `OsCsprng` entropy health check |
| 2 | record the fingerprint; verify the self-issued root VC; store the secret in the HSM or split with `ShamirSecretShare` among custodians (k of n) |
| 3 | sign CA VCs and the first `VRL`; export only public data |
| 4 | log the ceremony (who, what, hashes) with two witnesses; a transparency log entry is optional (R10-DCV-10) |
| 5 | store backups in separate physical locations; test restoration with a dummy key |

The ceremony procedure is organizational guidance, not a protocol of the format.

# 6. Backup, Escrow and Loss

| Topic | Rule |
| :--- | :--- |
| backup of a CA key | encrypted backup with `Argon2::derive_key` and `XChaCha20Poly1305` or Shamir shares, only when `seal.allow_key_backup` ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 10) |
| backup of a recovery key | prefer **additional wraps** (a second recovery recipient, an escrow key) over backing up the private key: a wrap is revocable at emission time and auditable; a key backup is a second copy of the secret |
| loss of a signing key | publish a new VC; old signatures remain valid; no data is lost |
| loss of a recovery key | modules wrapped only to it are unrecoverable; nothing can restore them |
| compromise | [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) Section 9 |

# 7. Load-Time Checks

| Check | Rule |
| :--- | :--- |
| 64-byte secret form | derive `A'` from the first 32 bytes and compare with the last 32 in constant time; mismatch refuses the key (`ERR_VC_KEY_UNAVAILABLE`, cause `ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE`), as in [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 2.3 |
| VC to key match | the VC `subject_key` (or `enc_key` for wraps) equals the loaded public value; mismatch is `ERR_VC_SUBJECT_MISMATCH` |
| store integrity | the agent verifies its store digest before using a key for a recovery |
| entropy | key generation fails with `ERR_CRYPTO_ENTROPY_FAILURE` (`E7025`) rather than falling back |

# 8. Cross-Links

[`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) · [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md)
