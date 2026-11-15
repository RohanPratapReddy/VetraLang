# VETRA CODE SEALING: HARDENING, OS KEY STORES AND THE PROTECTED SEAL AGENT

- **NOTE**: This file describes where the installation key lives, the protected process that uses it, how that process is isolated, and **what "no user, owner or admin access" realistically means**. The honest summary: these measures are **access control plus non-exportable keys where the platform has them**. They stop casual and unprivileged access. They do not stop a root or administrator of the executing host.
- **NOTE (status)**: DESIGN. The OS key store API names are those of the std crypto enclave file ([`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md) Section 6): `KeyStore`, `KeyStoreKind`, `Tpm2Context`, `HsmPkcs11Session`, errors `CryptoEnclaveError` (`E7070..E7099`).

## Table of Contents

1. [Goals of the Hardening Layer](#1-goals-of-the-hardening-layer)
2. [Key Store Backends and Their Real Guarantees](#2-key-store-backends-and-their-real-guarantees)
3. [The Seal Agent: Identity and Process Model](#3-the-seal-agent-identity-and-process-model)
4. [Agent Interface and Authorization](#4-agent-interface-and-authorization)
5. [Memory, Dump and Swap Hygiene](#5-memory-dump-and-swap-hygiene)
6. [What "No User or Admin Access" Realistically Means](#6-what-no-user-or-admin-access-realistically-means)
7. [Audit Log](#7-audit-log)
8. [Per-Platform Notes](#8-per-platform-notes)
9. [Hardening Checklist](#9-hardening-checklist)
10. [Cross-Links](#10-cross-links)

---

# 1. Goals of the Hardening Layer

| Goal | Mechanism |
| :--- | :--- |
| the installation key is not readable by users or by their processes | OS key store, dedicated service identity, no export operation |
| plaintext code and keys exist only where needed | worker process, locked memory, wiped on exit |
| a debugger cannot casually attach | no `ptrace`, non-dumpable processes, protected-process features |
| nothing sensitive reaches disk | no core dumps, no swap for locked pages, tmpfs or memory-backed temporary state |
| every sensitive action is recorded | audit log without secrets |

None of these claims is absolute; Section 6 lists the exceptions.

---

# 2. Key Store Backends and Their Real Guarantees

The installer picks the first usable backend of the platform list and records the choice and its **guarantee level**; `vetra keys show` prints it. The seed of an Ed25519 key must be usable by the agent for signing and for the X25519 conversion, so it is **in the agent's memory while in use** on every backend; backends differ in how the **at-rest** copy is protected and whether the key can be used without the seed ever being in clear.

| Backend (`KeyStoreKind`) | At-rest protection | In use | Exportable by the owner of the machine | Guarantee level |
| :--- | :--- | :--- | :-: | :-: |
| `MACOS_SECURE_ENCLAVE` | the Secure Enclave generates and holds a **P-256** key; the Ed25519 seed is stored **wrapped** (ECIES) by that non-exportable P-256 key | the enclave unwraps into agent memory | the wrapper key no; the unwrapped seed in agent memory yes (root) | `hardware-wrapped` |
| TPM 2.0 (`Tpm2Context`, Windows CNG platform provider and Linux `tpm2-tss`) | the seed is **sealed** to the TPM under a storage hierarchy key with a PCR policy (boot state) and a non-resettable object | the TPM unseals into agent memory | the sealed blob is useless off the machine; root can read agent memory | `hardware-wrapped` |
| `WINDOWS_CNG_NCRYPT`, `WINDOWS_DPAPI` | DPAPI machine scope (service account) or CNG key-storage-provider wrap | agent memory | administrator or SYSTEM can unprotect | `os-wrapped` |
| `LINUX_KEYRING` (`add_key`, `keyctl`) | the seed is a `user` key in a keyring reachable only by the agent's identity (possessor permission); kernel memory, never swapped | the agent reads it with `keyctl_read` into locked memory | root can read; other users cannot | `os-protected` |
| `SECRET_SERVICE`, `MACOS_KEYCHAIN` | keychain item with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` (macOS), D-Bus Secret Service unlocked by the login | agent memory | the logged-in user may be prompted | `user-session` |
| `ENCRYPTED_FILE_VAULT`, `PKCS12_FILE` | file encrypted with a key from `Argon2::derive_key` of a passphrase held in the OS store | agent memory | anyone with the file and the passphrase | `file` (fallback, reported, refused under `--strict`) |
| HSM (`HsmPkcs11Session`) | the key never leaves the HSM; non-extractable (`CKA_EXTRACTABLE=false`) | **signing happens in the HSM**; decryption of wraps needs the X25519 form, so an HSM-held IK can sign but the **wrap-open** needs a separate software key unless the HSM supports X25519 | no | `hardware-resident` (signing only) |

Plain facts that follow: Secure Enclave and most TPMs do **not** implement Ed25519 natively (the enclave is P-256; many TPMs offer NIST curves), so the Ed25519 key is stored wrapped, not generated inside; a hardware-resident Ed25519 key exists only where an HSM supports the curve. The wrapping still prevents copying the key file to another machine. `ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE` (`E7085`) is the error for an export attempt of a non-exportable key; `ERR_CRYPTO_ENCLAVE_KEYSTORE_LOCKED` (`E7083`) for a locked store.

The key store entry holds the **64-byte secret form** under the alias `vetra-seal-ik`. The self-check of [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 2.3 runs on every load.

---

# 3. The Seal Agent: Identity and Process Model

| Aspect | Design |
| :--- | :--- |
| name | seal agent (executable name **PENDING CONVENTION, R7-SEAL-06**); one per installation scope |
| identity | a dedicated service identity that no interactive user shares: a system user and group (Linux, FreeBSD), a virtual service account (Windows), a role user (macOS); created by the installer; no login shell, no home beyond `SEALROOT` |
| privileges | none beyond access to its own directory, the key store entry and the IPC endpoint; `PR_SET_NO_NEW_PRIVS`; capabilities dropped; no network except none |
| supervision | started on demand by the supervisor (`vetra run`, the installer) or by the init system; idle exit after a timeout; the key is dropped from memory on exit |
| workers | one short-lived **worker** process per rematerialization transaction, spawned by the agent with the isolation of [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 5; the long-lived agent never sees plaintext VBF |
| key use | signing and wrap-opening run in the agent (or its worker); the content key `K` is returned to nobody |
| what is **not** in the agent | the trust store policy decisions of the callers (they verify in process); the compiler; any user code |
| user-scope installs | the agent runs as the user: protection against other users only (`isolation: user`) |

---

# 4. Agent Interface and Authorization

| Aspect | Rule |
| :--- | :--- |
| transport | a Unix domain socket in `SEALROOT` (Linux, FreeBSD, macOS), mode `0660`, group `vetra`; a named pipe with an ACL (Windows); peer credentials read from the OS (`SO_PEERCRED`, `LOCAL_PEERCRED`, `GetNamedPipeClientProcessId` and the token) |
| protocol | length-prefixed requests; versioned; **PENDING CONVENTION, R7-SEAL-06** for the wire format |
| operations | `sign(role, key_ref, manifest bytes)`, `open_and_materialize(container fd, target, options)`, `rewrap(container fd, ...)`, `trust_edit(...)`, `cache_*`, `audit_read`; **there is no operation that returns a private key, a seed, a content key or plaintext code** |
| authorization | by peer identity and group: signing requires membership of the signing group or policy `seal.sign_users`; trust edits require an administrator group; `export` needs the grant path of [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) Section 6 |
| container hand-over | the caller passes a file descriptor (or handle), never a path; the agent reads it itself ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 6) |
| rate limiting | per-peer limits on `sign` and failed `open` attempts; repeated failures are audited |
| agent compromise by a caller | the agent treats every request as hostile: all sizes bounded, no format string from the caller, no path from the caller, all checks rerun |

---

# 5. Memory, Dump and Swap Hygiene

| Item | Rule |
| :--- | :--- |
| secret containers | seeds, content keys, X25519 scalars, plaintext VBF are `Zeroizing` types allocated in `secure_mem` pages (guard pages, `mlock` or `VirtualLock`, `memfd_secret` on Linux where available; [`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md) Section 2.4); secrets are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage` (`ERR_CRYPTO_TIER_FORBIDDEN`) |
| compiler safety | wiping uses the std `secure_zero_slice` (not removable by dead-store elimination) |
| core and crash dumps | disabled for the agent and workers (`RLIMIT_CORE 0`, `MADV_DONTDUMP`); the VRE crash dump of a sealed program excludes sealed regions ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7.4) |
| swap and hibernation | locked pages are not paged; a hibernation image can still contain RAM, so hosts that hibernate should use disk encryption; documented limit |
| constant time | secret-dependent code uses the std `[$const_time]` primitives; comparisons use `ConstantTime::bytes_eq` |
| error messages | contain no key bytes, no plaintext, no segment contents |
| fork and exec | `MADV_WIPEONFORK`, close-on-exec on every descriptor, no secrets in the environment or `argv` |
| temporary artifacts | only in worker memory or the private tmpfs; the final artifact in `stage/` ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 2) |

---

# 6. What "No User or Admin Access" Realistically Means

The requirement is that rematerialization is **atomic and internal, with no user, owner or admin access**. The achievable meaning:

| Actor | Can they reach the key, plaintext VBF, intermediate objects? | Why |
| :--- | :--- | :--- |
| the program's author (a normal user) | no, unless they are a recipient with the right identity | separate identity, namespaces, no export operation |
| the machine's ordinary users | no | file permissions, `ptrace` denial, non-dumpable processes |
| the "owner" of the machine acting as an unprivileged user | no | same |
| an administrator who is **deliberately cooperating** with policy | no through supported interfaces | the agent offers no such operation; `export` is gated by grants and audited |
| **root, SYSTEM or an administrator acting against the policy** | **yes**, by reading the agent's or worker's memory (`/proc/<pid>/mem`, a kernel debugger, a crash tool, a hypervisor), by loading a kernel module, by replacing the agent binary before it starts, or by reading the unlocked key store | the OS grants the superuser these powers; no user-space design removes them |
| the hypervisor or cloud operator of a virtual machine | yes (memory snapshots) | unless confidential computing is used |
| an attacker with physical access | yes for unencrypted RAM and disks | cold boot, DMA |

So "no access" means **access control plus non-exportable keys**: the interfaces provide no way to obtain secrets, ordinary identities cannot reach them, and the key is bound to the machine. It does **not** mean impossibility.

Mitigations that raise the cost (all optional, listed for deployments that need more):

| Measure | Effect |
| :--- | :--- |
| confidential computing (Intel TDX, AMD SEV-SNP, Arm CCA; `TeeEvidence`, [`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md) Section 6.5) | memory encrypted against the host; the producer can require attestation before wrapping a key (a **PENDING** extension: wrap to a key released only to an attested agent) |
| TPM measured boot with PCR policy | the seed unseals only on an unmodified boot chain |
| Linux integrity measures (IMA, dm-verity for the agent binary, secure boot, lockdown mode) | blocks replacing the agent and loading kernel modules |
| Yama `ptrace_scope 3`, `kernel.dmesg_restrict`, no `/proc/kcore` access | removes casual root-level memory reads |
| disk encryption for `SEALROOT` | protects stage remnants at rest |
| shortening artifact lifetime | `seal.cache.max_age` small, `not_after` short |
| attestation-bound recipients | the publisher wraps only to keys that proved a measured agent (design extension, not specified here) |

No combination reaches absolute protection against an attacker who controls the executing machine ([`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) Section 6.3).

---

# 7. Audit Log

| Aspect | Rule |
| :--- | :--- |
| content | one JSON line per event: time, event kind (`verify`, `sign`, `open`, `materialize`, `commit`, `abort`, `trust_edit`, `grant_used`, `export`, `key_load`, `recovery`), outcome, `SealError` and cause codes, `container_id`, `manifest_sha256`, signer and recipient `key_id`, peer identity, transaction id |
| never contains | keys, seeds, content keys, plaintext, VBF bytes, wrapped keys, passphrases |
| integrity | each line carries a hash chain value (`SHA-256` of the previous line plus the line); the head is periodically signed with the IK (endorsement) so truncation is detectable |
| location and access | `SEALROOT/audit/seal.log`, readable through the agent (`vetra seal audit`); retention `seal.audit.retention` |
| forwarding | optional syslog or event-log forwarding of the same lines |
| privacy | file paths of the caller are recorded as given; the log may be considered personal data by policy |

---

# 8. Per-Platform Notes

| Platform | Notes |
| :--- | :--- |
| Linux | `memfd_create`, `memfd_secret` (kernel 5.14, not available everywhere), `PR_SET_DUMPABLE`, namespaces, seccomp, `keyctl`, `renameat2`; SELinux or AppArmor profiles for the agent are recommended and are packaging work (**PENDING**); no AppArmor, module or firewall changes are made by the installer on its own |
| FreeBSD | `capsicum`, jails, `shm_open(SHM_ANON)`, `mlock`; fewer isolation primitives than Linux |
| macOS | hardened runtime, `PT_DENY_ATTACH`, Secure Enclave wrapping, code signing and notarization of the agent and stub (stubs must be re-signed after a seal) |
| Windows | virtual service account, job objects, restricted tokens, protected process light for the agent where the signing level allows, DPAPI and TPM platform provider, Authenticode for the stub |
| virtual machines | no hardware key store is usually present; the installer reports `os-protected` or lower; confidential computing is the only strong option |
| containers | the agent needs its own identity and a private `SEALROOT` volume; a container that shares the host PID namespace weakens `ptrace` protection; the `container` profile of the VRE sets `isolation` accordingly |

---

# 9. Hardening Checklist

| # | Item | Setting |
| :-: | :--- | :--- |
| 1 | agent identity | dedicated service identity; no interactive login |
| 2 | key backend | hardware-wrapped if available; `--strict` refuses `file` and `user-session` |
| 3 | export | `seal.allow_key_export: false`, `seal.allow_export: false`, `seal.allow_key_backup` only with escrow |
| 4 | staging | tmpfs inside the worker namespace; `seal.degraded_staging: deny` |
| 5 | dumps | `RLIMIT_CORE 0`; `crash.include_memory: none` |
| 6 | ptrace | Yama `ptrace_scope >= 2`; worker non-dumpable |
| 7 | filesystem | `SEALROOT` on a local, encrypted filesystem that passes the commit self-test |
| 8 | revocation | `seal.revocation: strict` for servers with connectivity |
| 9 | policy floor | `floor.share: true` on production servers |
| 10 | audit | forward to a collector; alert on `ERR_SEAL_SIGNATURE_INVALID` and `ERR_SEAL_SIGNER_REVOKED` bursts |
| 11 | agent binary | read-only, signed, measured (IMA, dm-verity, secure boot) |
| 12 | updates | upgrade the VRE and the materializer together so cache keys change cleanly |

---

# 10. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) · [`../../std/crypto/std-crypto-library.md`](../../std/crypto/std-crypto-library.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md)
