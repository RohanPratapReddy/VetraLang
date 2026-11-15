# VETRA CODE SEALING: OVERVIEW, GOALS, MODES AND THREAT MODEL

- **NOTE**: This set specifies **code sealing**: a signature and encryption layer around Vetra build outputs (`.vmar` images, native executables and libraries, fat multi-target containers) so that code can be **shared and transferred** between installations, operating systems and CPU architectures without being tampered with, run unsigned, or read in clear by the recipient's casual tools. The set is `docs/platform/seal/`, files `1` to `10`. It is part of the platform documentation next to [`../vvm/`](../vvm/1-architecture-and-goals.md), [`../vre/`](../vre/1-runtime-contents-and-installed-layout.md) and `../vdk/`.
- **NOTE (status)**: **nothing in this set is implemented**. The implemented VVM build rejects every image with the `SIGNED` flag ("no signature verifier"; [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 8). Everything below is **DESIGN** (specified, not built). Where a number is given (microseconds, MB/s) it is a **design target**, not a measurement.
- **NOTE (rules)**: `vetra` fences are pure Vetra with `$xxx` syntax; byte layouts are `text` fences and tables; foreign-language material is prose only. Undefined conventions are marked **PENDING CONVENTION** with ids `R7-SEAL-nn`, all listed in [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md) Section 6.
- **NOTE (owner requirement, restated)**: at install time Vetra generates a per-installation Ed25519 key pair owned by and known only to Vetra. The compiler, interpreter, executor and debugger check the signature and only then compile or execute; unsigned or invalid code is rejected with an error. Code is encrypted; after compiling, the top of the output is a metadata block carrying the public key, signature, wrapped content key and manifest. The process is mostly asynchronous. It matters for sharing and transfer, it is **off by default** inside one system, and it is togglable separately for internal, sharing and cross-platform use. The VRE performs the same on a foreign binary (for example a Windows-built `.exe` on a Linux server) by decrypting, verifying, rebuilding for the local OS and CPU, and committing the result atomically and internally.

## Table of Contents

1. [Purpose and Scope](#1-purpose-and-scope)
2. [Terms and the Document Map](#2-terms-and-the-document-map)
3. [The Key Facts Stated Plainly](#3-the-key-facts-stated-plainly)
4. [Modes and Scopes](#4-modes-and-scopes)
5. [Architecture at a Glance](#5-architecture-at-a-glance)
6. [Threat Model](#6-threat-model)
7. [What Sealing Does Not Do](#7-what-sealing-does-not-do)
8. [Relation to Existing Mechanisms](#8-relation-to-existing-mechanisms)
9. [Implemented Versus Design](#9-implemented-versus-design)
10. [Cross-Links](#10-cross-links)

---

# 1. Purpose and Scope

| Goal | Statement |
| :--- | :--- |
| authenticity | the executing tool can prove which key signed the code and that no byte changed since |
| integrity | any modification of metadata, manifest, payload or key wraps is detected before use |
| confidentiality at rest and in transit | the implementation and the portable payload are encrypted for named recipients; a thief of the file learns only the cleartext manifest fields |
| portability | one sealed container can serve several operating systems and CPU architectures; the recipient's VRE rebuilds the local binary form from the encrypted portable payload |
| controlled sharing | sharing is an explicit act; nothing becomes shareable by accident |
| low cost where unneeded | inside one trusted installation the whole layer is off by default and costs nothing |

| Non-goal | Reason |
| :--- | :--- |
| absolute IP secrecy on a machine the attacker controls | impossible in general; Section 6 and Section 7 |
| digital rights management of data | the layer protects code artifacts, not documents or media |
| replacing the OS code-signing systems | Authenticode, Apple notarization and distro signatures are separate and coexist ([`3-container-format.md`](3-container-format.md) Section 7) |
| replacing the verifier | the VVM 13-check verifier still runs on every image after decryption; sealing is in addition |

---

# 2. Terms and the Document Map

| Term | Meaning |
| :--- | :--- |
| **seal** (verb) | sign and, in `sealed` mode, encrypt a build output into a container |
| **container** | the byte format of [`3-container-format.md`](3-container-format.md): metadata block at the top, then sections |
| **manifest** | the canonical signed description of the container (identity, algorithms, targets, section hashes, payload facts) |
| **installation key (IK)** | the Ed25519 key pair generated at install, held by the seal agent |
| **publisher key** | an Ed25519 key that signs containers for others; may be the IK, an organization key or an HSM key |
| **recipient** | a public key a content key is wrapped to; the holder can decrypt |
| **content key (K)** | a fresh random 256-bit key per container, never stored in clear |
| **portable payload** | an encrypted **VBF module** (Vetra Bytecode Format, the compact portable intermediate of the VBF set, see below) or, optionally, embedded source |
| **machine slice** | an encrypted native image for one target (an ELF, PE or Mach-O image, or a `.vmar`) |
| **rematerialization** | the VRE step that decrypts the portable payload and rebuilds a local binary |
| **seal agent** | the protected local service that holds the IK, unwraps keys and runs the rematerialization transaction |
| **transaction** | the atomic decrypt, verify, lower, assemble, link, check and commit sequence ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md)) |
| **VBF** | the Vetra Bytecode Format set `docs/platform/vbf/` (written by another author; entry [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)). This set only references it; it never defines the VBF byte format |

**Payload kinds**: the portable payload is plain **VBF** (no source recovery; the default), **DCVBF** (VBF plus extra sections that allow back-conversion to Vetra source, recoverable **only** with a Vetra Certificate (VC) authorized for it; the set is [`../dcvbf/`](../dcvbf/), written by another author), or embedded **source** (`--seal-payload=vbf|dcvbf|source`, default `vbf`). The VC is the certificate format of publisher and organization identities and of source-recovery authorization; its trust store, revocation and enrollment belong to the key management of this set ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1).

| File | Topic |
| :-: | :--- |
| 1 | this file: goals, modes, threat model |
| 2 | [`2-cryptographic-design.md`](2-cryptographic-design.md): algorithms, signing, encryption, key wrapping, conversion, nonces, domain separation, agility |
| 3 | [`3-container-format.md`](3-container-format.md): byte-level layout, native wrappers, `.vmar` `SIG` section |
| 4 | [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md): installation keys, trust stores, distribution, revocation, rotation, escrow |
| 5 | [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md): flags, commands, configuration, policy, environment |
| 6 | [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md): what each tool checks, async pipeline, debugger, JIT, checkpoints, `SealError` |
| 7 | [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md): the atomic transaction, journal, commit, cache |
| 8 | [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md): OS key stores, the protected process, what "no admin access" means |
| 9 | [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md): verified vectors and a worked example |
| 10 | [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md): failure modes, migration, conformance plan, pending ids, integration list |

---

# 3. The Key Facts Stated Plainly

1. **Ed25519 is a 256-bit scheme.** The public key is 32 bytes, the private seed is 32 bytes, the security level is about 128 bits. The "512-bit private key" of the requirement is the **64-byte secret-key form `seed || public`** used by NaCl and libsodium. It is 512 bits long, but it carries **no more than 128 bits of security**: the second half is the public key, stored so that it need not be recomputed. A loader that reads the 64-byte form **must check** that the second half equals the public key derived from the seed; a mismatch is `ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE`-class corruption and the key is refused, because signing with a mismatched public half is a known way to leak the seed.
2. **Ed25519 only signs.** It cannot encrypt. Confidentiality needs a symmetric content key and an AEAD. The design uses a fresh random 256-bit content key per container with XChaCha20-Poly1305, wrapped to each recipient through X25519 (derived from the recipient's Ed25519 key) and HKDF ([`2-cryptographic-design.md`](2-cryptographic-design.md)).
3. **Machine code cannot be reliably decompiled to Vetra source.** The container therefore carries an encrypted **portable payload** (a VBF module) next to each machine slice. The VRE decrypts the VBF module and recompiles it for the local OS and CPU. Decompiling a foreign binary is never attempted.
4. **A per-installation key cannot, alone, serve several machines.** A Windows build host does not know the public key of a Linux server and the server does not know the build host's. Without key distribution there is no recipient to encrypt to and no trusted signer to verify against. Distribution is a core part of the design ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md)).
5. **Atomicity gives consistency and crash safety, not secrecy.** The rematerialization transaction guarantees that either a verified local artifact is committed or nothing observable remains. It does not stop a privileged administrator of the executing host.
6. **Sealing is off by default inside one system** and must be switched on explicitly for sharing; a build never becomes a shareable sealed artifact implicitly.

---

# 4. Modes and Scopes

Sealing has two **artifact modes** (what is produced) and three **scopes** (where the protection is enforced).

## 4.1 Artifact modes

| Mode | Produces | Confidentiality | Authenticity | Typical use |
| :--- | :--- | :-: | :-: | :--- |
| `off` | the normal artifact | no | no | local development, internal runs (default) |
| `sign` | the normal artifact plus a signature (the `.vmar` `SIG` section, or a detached `.vsig`) | no | yes | native libraries that foreign loaders must read; internal release gates |
| `seal` | a sealed container: signed manifest, encrypted sections, wrapped keys | yes | yes | sharing and transfer of IP; cross-platform use |

## 4.2 Scopes

| Scope | Name | Enforces | Default |
| :--- | :--- | :--- | :-: |
| internal | `internal` | tools inside one installation verify (and, for `seal`, decrypt) artifacts they load; same-installation builds may be signed with the IK | **off** |
| sharing | `share` | the producer emits sealed containers for named recipients; the consumer refuses unsigned foreign code | **off**; turning it on is always an explicit act |
| cross-platform | `cross` | the VRE accepts containers built for another OS or CPU and rematerializes them locally | **off** |

The three switches are independent: `internal` may be on while `share` is off, and so on. Their command-line, configuration and policy forms are in [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md). No scope can be turned on by an artifact itself; an administrator-set policy floor may force a scope on but never off for users.

## 4.3 What "off" means

With every scope off, the compiler, interpreter, executor and debugger behave exactly as the existing documents describe: the VVM verifier runs, the `SIGNED` flag is rejected, and no seal code is on the hot path. A sealed container offered to a tool whose relevant scope is off is **not** silently run: it is rejected with `ERR_SEAL_SCOPE_DENIED` naming the scope to enable (or opened as a plain file by tools that only inspect it).

---

# 5. Architecture at a Glance

```mermaid
flowchart LR
    subgraph Producer
      SRC[".vtra source"] --> CMP["compiler"]
      CMP --> MC["machine slices per target"]
      CMP --> VBFM["VBF module (portable payload)"]
      MC --> SEAL["seal: encrypt + sign"]
      VBFM --> SEAL
      SEAL --> BOX["sealed container (metadata block at top)"]
    end
    BOX -->|"file, registry, network"| IN
    subgraph Consumer
      IN["VRE / interpreter / executor / debugger"] --> VER["verify signature + trust (public, in process)"]
      VER --> AG["seal agent: unwrap, decrypt, verify VBF, lower, assemble, link, check"]
      AG --> COMMIT["atomic commit of local artifact"]
      COMMIT --> RUN["run the committed artifact by file descriptor"]
    end
```

| Component | Holds secrets | Runs as | Defined in |
| :--- | :-: | :--- | :--- |
| verification library (public-key only) | no | inside each tool | [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) |
| seal agent | yes (IK, unwrapped content keys) | a dedicated protected service identity | [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) |
| rematerializer (VBF lowering, assembler, linker) | plaintext VBF and objects, in protected memory | inside the seal agent's protected worker | [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) |
| trust store | no (public keys, revocations) | read by all tools, written by the agent and the administrator | [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) |

Verification needs only public data, so every tool verifies **in process** without asking the agent. Only operations that need a secret (signing with the IK, unwrapping a content key, decrypting) go through the agent.

---

# 6. Threat Model

## 6.1 Assets

| Asset | Where it lives |
| :--- | :--- |
| the implementation (machine code, VBF module, source in `source` payload mode) | encrypted in the container; plaintext only in the protected rematerialization region and in the executing process |
| the IK and other private keys | the OS key store, loaded into the seal agent's locked memory |
| content keys | wrapped in the container; plaintext only inside the agent |
| the trust store | files; integrity matters, secrecy does not |

## 6.2 Adversaries and what is prevented

| Adversary or event | Prevented | How |
| :--- | :-: | :--- |
| casual copying of a shared artifact by a recipient without the key | yes | the payload is ciphertext |
| a third party on the network or in a registry altering a container | yes | signature over the manifest, AEAD per segment, hashes of ciphertext |
| a build artifact swapped for another signed artifact (substitution) | yes | the manifest binds product id, version, release counter and hashes |
| downgrade to an older vulnerable signed release | yes, when policy tracks counters | `release_counter` plus trust-store high-water mark ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8) |
| running unsigned or invalid code where verification is required | yes | every tool rejects before compile or execute ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md)) |
| casual disassembly of a shared artifact | yes | machine slices and the VBF module are encrypted |
| a recipient that was never enrolled | yes | no wrap record opens with its key |
| an unprivileged local user reading the rebuilt local artifact or the staging area | mostly | agent-owned private directories, non-traversable, no `ptrace` |
| a half-finished or crashed rematerialization leaving state | yes | the transaction and its journal |
| time-of-check to time-of-use swaps between verification and execution | yes | verify and run the same bytes through one file descriptor |

## 6.3 What cannot be prevented

| Adversary or event | Why |
| :--- | :--- |
| a **root or administrator** on the executing host | can read process memory, the agent's memory, the OS key store, and can attach debuggers or load kernel modules; sealing raises the cost, it does not remove the capability |
| a legitimate recipient who dumps the decrypted code from memory | the code must be plaintext to execute; no scheme protects code on a machine the attacker controls ([Section 7](#7-what-sealing-does-not-do)) |
| a recipient who runs the program and records its behavior | behavior is observable; reimplementation from observation is outside the model |
| compromise of a publisher private key | every container signed with it becomes forgeable until revoked; revocation reaches only tools that fetch it |
| loss of the only recipient key | the content is gone ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 10) |
| side channels (cache, timing, power) against the executing code | out of scope; the std crypto constant-time rules apply to the primitives only |
| hardware attacks (cold boot, DMA, bus probing) | mitigated only by platform features (memory encryption, IOMMU) the host may or may not have |
| a malicious publisher | the signature proves who signed, not that the code is benign; capabilities and the VVM sandbox still apply |

## 6.4 Hardening that raises the cost

The measures in [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) (OS key stores with TPM, Secure Enclave, DPAPI and CNG, kernel keyring; a separate protected process with no `ptrace`, locked and zeroized memory, no core dumps, a private wiped rebuild directory, tmpfs for temporary artifacts, an audit log) make **casual** extraction hard. They are **access control plus non-exportable keys**, not impossibility.

---

# 7. What Sealing Does Not Do

1. It does not make decrypted code safe from the person who owns the machine it runs on.
2. It does not prove the code is correct or harmless; it proves origin and integrity.
3. It does not replace capability checks: a validly signed program runs with the capabilities policy grants, never more ([`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 11, statement 3).
4. It does not provide an offline "kill switch": revocation reaches a host only when the host consults revocation data.
5. It does not hide the manifest: product id, version, target list, sizes and algorithm ids are cleartext (they must be, for routing and policy).
6. It does not bind a container to one machine unless the producer wraps the key to exactly one recipient; binding is by recipient choice.

---

# 8. Relation to Existing Mechanisms

| Mechanism | Relation |
| :--- | :--- |
| `.vmar` `SIGNED` flag and `SIG` section | sealing defines the `SIG` payload and resolves **R6-VVM-06**; the signature covers `content_sha256` ([`3-container-format.md`](3-container-format.md) Section 8) |
| VVM 13-check verifier | runs after signature verification and decryption; unchanged |
| `trust.yml`, `natives.yml`, `verify.require_signed` | extended to the formats here; resolves **R6-VRE-17** ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 4) |
| checkpoints (`aead_alg` 1 AES-256-GCM, 2 XChaCha20-Poly1305) | the same AEAD ids are reused; checkpoints never contain decrypted code pages ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 8) |
| package registry signatures (`ERR_CLI_REGISTRY_SIGNATURE_MISMATCH`) | separate; sealing signs build artifacts, the registry signs index and archives |
| reproducible builds | plaintext hashes are reproducible; ciphertext differs per container unless deterministic mode is requested ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 9) |
| OS code signing (Authenticode, notarization) | independent and compatible; sealing does not replace it |

---

# 9. Implemented Versus Design

| Item | Status |
| :--- | :-: |
| CRC-32C, `code_sha256`, `content_sha256` in `.vmar` | IMPLEMENTED |
| `SIGNED` flag and `SIG` section | DESIGN; the implemented build rejects `SIGNED` images |
| everything in this set: keys, container, agent, verification, transaction, CLI | DESIGN |
| std primitives used (Ed25519, X25519, HKDF-SHA256, XChaCha20-Poly1305, SHA-256) | DESIGN, specified in [`../../std/crypto/`](../../std/crypto/std-crypto-library.md) |

Until the pieces exist, `verify.require_signed: true` still rejects every image, as the VRE configuration document states.

---

# 10. Cross-Links

The Vetra Certificate (VC) specification: [`11-vc-overview-and-relation-to-x509.md`](11-vc-overview-and-relation-to-x509.md) to [`22-vc-cli-commands.md`](22-vc-cli-commands.md); source-recovery payloads: [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md).

[`2-cryptographic-design.md`](2-cryptographic-design.md) · [`3-container-format.md`](3-container-format.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md)
