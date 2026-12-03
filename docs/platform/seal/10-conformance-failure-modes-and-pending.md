# VETRA CODE SEALING: FAILURE MODES, MIGRATION, CONFORMANCE PLAN, INTEGRATION AND PENDING LIST

- **NOTE**: This is the closing file of the seal set. It collects the failure modes, the migration and upgrade rules, the conformance test plan (including negative, fault-injection and concurrency tests), the integration points with the other platform documents, what the VDK documents must cover about sealing tools, notes for the build plan, and the list of every `PENDING CONVENTION` id `R7-SEAL-nn`.
- **NOTE (status)**: nothing is implemented. The implemented VVM rejects `SIGNED` images; every test below is a **plan** for tests to be written, not a result.

## Table of Contents

1. [Failure Modes](#1-failure-modes)
2. [Upgrade and Migration](#2-upgrade-and-migration)
3. [Design Versus Implemented, in One Table](#3-design-versus-implemented-in-one-table)
4. [Conformance Test Plan](#4-conformance-test-plan)
5. [Integration With Other Documents and Recorded Conflicts](#5-integration-with-other-documents-and-recorded-conflicts)
6. [Pending Conventions](#6-pending-conventions)
7. [What the VDK Documents Need to Cover](#7-what-the-vdk-documents-need-to-cover)
8. [Notes for the Build Plan](#8-notes-for-the-build-plan)
9. [Cross-Links](#9-cross-links)

---

# 1. Failure Modes

| # | Situation | Detected at | Outcome | Error |
| :-: | :--- | :--- | :--- | :--- |
| 1 | unsigned code where a scope requires signing | V4 or earlier | rejected, never run | `ERR_SEAL_NOT_SEALED` |
| 2 | sealed container, scope off | V4 | rejected with the scope named | `ERR_SEAL_SCOPE_DENIED` |
| 3 | truncated file | V1 | rejected | `ERR_SEAL_CONTAINER_INVALID` |
| 4 | tampered header, manifest or table | V1, V3, V5 | rejected | `ERR_SEAL_CONTAINER_INVALID`, `ERR_SEAL_SIGNATURE_INVALID` |
| 5 | tampered ciphertext | V10, V13 | rejected, no plaintext released | `ERR_SEAL_MANIFEST_MISMATCH`, `ERR_SEAL_DECRYPT_FAILED` |
| 6 | wrong or missing recipient key | V11, V12 | rejected before decryption | `ERR_SEAL_NO_RECIPIENT`, `ERR_SEAL_DECRYPT_FAILED` |
| 7 | signer unknown | V6 | rejected | `ERR_SEAL_UNTRUSTED_SIGNER` |
| 8 | signer revoked, or revocation data required but stale | V7 | rejected, cache entries invalidated | `ERR_SEAL_SIGNER_REVOKED` |
| 9 | expired key or container | V6, V8 | rejected | `ERR_SEAL_EXPIRED` |
| 10 | replay or downgrade to an older release | V8 | rejected | `ERR_SEAL_ROLLBACK` |
| 11 | unknown suite or a suite below the floor | V2 | rejected, no fallback | `ERR_SEAL_UNSUPPORTED_SUITE` |
| 12 | key store locked, missing or fails the 64-byte self-check | key load | operation refused | `ERR_SEAL_KEYSTORE_UNAVAILABLE` |
| 13 | protected staging cannot be created | T1 | transaction not started | `ERR_SEAL_STAGING_UNPROTECTED` |
| 14 | VBF module invalid, feature unsupported, lowering or link failure | T4 to T7 | transaction aborted | `ERR_SEAL_REBUILD_FAILED` |
| 15 | rebuilt artifact differs from the manifest semantics | T8 | transaction aborted | `ERR_SEAL_MANIFEST_MISMATCH` |
| 16 | disk full, I/O error during stage write or flush | T9, T10 | aborted, nothing visible | `ERR_SEAL_COMMIT_FAILED` |
| 17 | crash at any point | restart | recovery rolls back or forward ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 6) | none to the caller of the dead process |
| 18 | damaged journal | recovery | quarantine; cache revalidated by hash | `ERR_SEAL_JOURNAL_CORRUPT` |
| 19 | concurrent identical rematerialization | T0 | waits, then uses the winner's entry | `ERR_SEAL_LOCK_TIMEOUT` only on timeout |
| 20 | debugger without a grant | debug start or attach | refused | `ERR_SEAL_GRANT_REQUIRED` |
| 21 | tampered cache entry (media failure or an administrator) | execution gate | entry dropped, rebuilt on next run | `ERR_SEAL_MANIFEST_MISMATCH` |
| 22 | agent unreachable | caller | the caller reports one error; verification of public data still works in process | `ERR_SEAL_KEYSTORE_UNAVAILABLE` |
| 23 | lost installation key with no other recipient | decryption | permanent loss of that content | `ERR_SEAL_NO_RECIPIENT` |
| 24 | clock wrong by a large amount | V6, V8 | expiry decisions wrong; notary time and monotonic counters limit the damage | `ERR_SEAL_EXPIRED` or acceptance of an expired item (documented limit) |
| 25 | internal invariant violated | any | abort | `ERR_SEAL_INTERNAL` |

---

# 2. Upgrade and Migration

| Topic | Rule |
| :--- | :--- |
| container format | `format_major` bumps break parsing; readers refuse a higher major; a higher minor is read (only ignorable additions) |
| suite change | a new `suite_id`; containers may carry two signature records (old and new suite) during migration; policy `seal.min_suite` is raised when the old suite is retired ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 10) |
| VBF version | the manifest records `vbf_major.minor` and `vbf_required_features`; a VRE that cannot lower a version refuses cleanly (`ERR_SEAL_REBUILD_FAILED`); upgrading the VRE (and the materializer) makes older and newer VBF containers runnable; **cache keys change with the materializer build id**, so upgrades invalidate caches naturally |
| installation key | survives VRE upgrades; replaced only by rotation or a fresh install ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Sections 3 and 9) |
| `trust.yml` | version 1 files stay readable (`image,native` scope); the agent writes version 2 on first change; downgrade of the file format is not supported |
| `.vmar` | `SIGNED` images become valid once the verifier exists; no `isa_rev` change; older loaders that reject `SIGNED` keep rejecting it (safe) |
| rollback of the VRE | the cache and journal are versioned by materializer build id; a rolled-back VRE ignores entries it did not create and recovery treats unknown journals as quarantined |
| existing unsigned artifacts | keep running while all scopes are off; `vetra seal <artifact>` signs or seals them after the fact |
| mixed fleets | a fleet with some hosts below the new suite is handled by dual signatures; hosts without the seal layer reject sealed containers by magic (they are not valid `.vmar`, ELF or PE as far as those loaders can tell, or the stub reports the missing agent) |
| deprecation | per the VVM deprecation rule: announced one minor version before removal |

---

# 3. Design Versus Implemented, in One Table

| Item | Status |
| :--- | :-: |
| per-section CRC-32C, `code_sha256`, `content_sha256` of `.vmar` | IMPLEMENTED |
| `SIGNED` flag and `SIG` section | DESIGN (resolution of R6-VVM-06 in [`3-container-format.md`](3-container-format.md) Section 8.1); the implemented build rejects `SIGNED` |
| container, manifest, signature and wrap records | DESIGN |
| installation key generation at install | DESIGN |
| seal agent, key store backends, trust store version 2 | DESIGN |
| `vetra seal`, `vetra keys`, `--seal*` | DESIGN (not in the CLI documents yet) |
| rematerialization transaction, journal, cache | DESIGN |
| VBF format and lowering | DESIGN, owned by the VBF set |
| std primitives (Ed25519, X25519, HKDF, XChaCha20-Poly1305, SHA-256, key stores) | DESIGN, specified in the std crypto documents |
| `SealError` enum | declared in [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 9; registry table registration pending (R7-SEAL-05) |

---

# 4. Conformance Test Plan

Tests use a **throwaway test key store** (a file-backed store in a temporary directory with `isolation: test`, never the installation key) and the keys and vectors of [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md). Names are suggestions for the suite (**R6-VVM-05** owns the platform conformance suite name).

## 4.1 Known-answer tests

| Group | Tests |
| :--- | :--- |
| primitives | RFC 8032 TEST 1 and TEST 2 sign and verify; X25519 conversion rows of Section 3 of the vectors file; `HChaCha20` and XChaCha20-Poly1305 draft vectors; HKDF-SHA256 RFC 5869 vectors; CRC-32C check value |
| construction | section key, nonce, AAD, ciphertext, commitment, wrap, signature of the worked example equal the published bytes |
| container | build the worked example container from the inputs and compare **byte for byte** with the file of Section 8 (SHA-256 `c720e7fe...31dc`); parse it back; round trip |
| determinism | with `--seal-deterministic`, two seals of the same inputs are byte identical |

## 4.2 Positive tests

| Test | Expectation |
| :--- | :--- |
| sign-only `.vmar`, verify, run | accepted; the VVM verifier still runs |
| sealed native wrapper on the same target | slice selected, executed by descriptor |
| fat container on a foreign target | rematerialization, commit, execution; second run hits the cache |
| rewrap to a new recipient | the new recipient decrypts; signature unchanged |
| group key delivery and use | member decrypts, non-member gets `ERR_SEAL_NO_RECIPIENT` |
| rotation with overlap (two signature records) | old and new trust both accept |
| `--seal-payload=source` | source bundle rebuilt; same manifest checks |
| all scopes off | no seal code on the path; behavior equals the baseline (a benchmark guards zero overhead) |

## 4.3 Negative tests

| Test | Expected first failing check and error |
| :--- | :--- |
| tampered **header** (each field, flipping every bit position one at a time) | V1 `ERR_SEAL_CONTAINER_INVALID` |
| tampered **manifest** (every byte position, one bit at a time) | V3 or V5, never acceptance |
| tampered **signature record** and **public key** field | V5 `ERR_SEAL_SIGNATURE_INVALID` |
| tampered **ciphertext** (every segment, tag bytes, lengths) | V10 or V13, no plaintext released, output buffers zero |
| tampered **wrap record** | V12 `ERR_SEAL_DECRYPT_FAILED` |
| **wrong key** (another installation) | `ERR_SEAL_NO_RECIPIENT` or `ERR_SEAL_DECRYPT_FAILED`, indistinguishable timing class for the two AEAD failures |
| **truncated** at every offset | V1 or V10 |
| **replay / downgrade**: old release with a lower counter; old suite below the floor | `ERR_SEAL_ROLLBACK`, `ERR_SEAL_UNSUPPORTED_SUITE` |
| **expired** container and key | `ERR_SEAL_EXPIRED` |
| **revoked** signer, with cache entries present | `ERR_SEAL_SIGNER_REVOKED`; entries invalidated |
| **time-of-check to time-of-use**: swap the file after V5 (rename, overwrite, truncate, symlink swap, replace the directory) | the executed bytes are the verified bytes (or the run fails), never the swapped bytes |
| **malicious manifest**: huge counts, overlapping sections, offsets past the file, integer overflow in lengths, duplicate section ids, nonzero reserved bytes, unknown critical tag, deeply repeated tags, pathological strings, a billion-segment section | rejected without allocating more than `meta_len` plus constants; no crash; fuzzed (`vetra fuzz`) |
| **key-commitment attack**: a ciphertext crafted to open under two keys | rejected by `key_commit` |
| **small-order points**: low-order `E`, low-order public keys in signature and wrap records | rejected (`SmallSubgroup`, `InvalidKey`) |
| **Ed25519 malleability**: signature with `S >= l`, non-canonical `R` | rejected by strict verification |
| **cross-container splice**: segments of container A in container B | rejected (AAD and keys differ) |
| **scope bypass**: a container requesting a scope that is off; an environment variable trying to turn a scope off below the floor | `ERR_SEAL_SCOPE_DENIED`; floor holds |
| **debug without grant**; expired grant; grant for another container | `ERR_SEAL_GRANT_REQUIRED` |

## 4.4 Transaction and crash tests (fault injection)

| Test | Method | Expectation |
| :--- | :--- | :--- |
| **kill at every step** | deterministic fault points before and after each T-step and each journal record and each file operation (T0 to T12, 40 or more points); `kill -9` of the worker, of the agent, and of the whole process group | after restart and recovery: either exactly one committed entry with a valid record, or no `stage/`, no `objects/` entry, no plaintext on disk; recovery twice gives the same result |
| **power loss** | storage fault emulation (a device that drops unflushed writes: `dm-flakey` or equivalent; a filesystem image rolled back to a cut point) at each persisted step | every observable state is consistent ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 8); the caller was told "committed" only after durability |
| **disk full** | small quota at the journal, at the stage write, at the file flush, at the parent flush | abort with `ERR_SEAL_COMMIT_FAILED`; nothing visible; space reclaimed |
| **concurrent runs** | 64 processes rematerialize the same container; and 64 different containers | exactly one entry per key; the others use it; no duplicate commit; no deadlock; `seal.wait` honored |
| **tampered staging** | modify `stage/<txid>/` content between `PREPARE` and `COMMIT` (as a stand-in for a partial compromise of the agent's area) | the next hash check (`artifact_sha256` on resume, the execution gate) fails; the entry is rejected |
| **tampered cache entry** | alter `artifact` or `record` in `objects/` | the execution gate rejects, moves to `.dead/`, rebuilds |
| **journal damage** | truncate, corrupt in the middle, reorder | tail truncation recovers; middle damage gives `ERR_SEAL_JOURNAL_CORRUPT` and quarantine |
| **cancellation** | cancel the caller at each step | all handles cancelled, worker killed after the grace period, staging wiped, one error |
| **protections missing** | run with `mlock` denied, ptrace allowed, no tmpfs | `ERR_SEAL_STAGING_UNPROTECTED` unless degraded staging is explicitly allowed (then audited) |
| **no leftovers** | after every test, scan `SEALROOT`, the temporary directories and the process tree | no stage directories, no worker processes, no plaintext of the VBF payload anywhere on disk or in core files |
| **revocation during a run** | revoke the signer while the entry exists | the next launch fails the gate; policy decides about the running process |

## 4.5 Interoperability and platform tests

| Test | Expectation |
| :--- | :--- |
| Windows-built wrapper executed on Linux and macOS agents | rematerialized for each |
| PE, ELF, Mach-O hosts: trailer discovery with and without a trailer, with Authenticode present, with code signing re-applied | container found and verified |
| each key store backend (software file, kernel keyring, DPAPI or CNG, TPM, Secure Enclave wrap) | key survives restart; export attempts fail with `ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE` |
| two implementations of the container reader | accept and reject the same corpus |
| network and removable filesystems as `SEALROOT` | refused by the startup self-test |

## 4.6 Performance and cost tests (against the design targets of the verification file Section 5.4)

Microbenchmarks per step; end-to-end `vetra run` with scopes off (must equal baseline), `internal` on (verify cost only), warm cache and cold rematerialization. Results replace the design targets in the documents; until then the numbers are targets.

---

# 5. Integration With Other Documents and Recorded Conflicts

## 5.1 Documents that point at this set (cross-references only)

| Document | Section | What was added |
| :--- | :--- | :--- |
| compilation engine, interpreter engine, execution engine, debug engine | before the cross-links section | a short "sealed code" note naming the checks of [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) |
| `docs/platform/0-index.md`, `1-platform-overview-and-layering.md` | file list, security posture | the seal set and its relation to the three products |
| VVM 2, 4, 10, 12, 14 | image integrity, trust boundaries, security section 9, signature options, pending list | `R6-VVM-06` points to the seal set as the design |
| VRE 1, 2, 6, 7 | native signing, launcher options, trust levels, installation and signing | `R6-VRE-17` and rematerialization pointers, the atomic transaction cross-references |
| std crypto library files | see-also lines | the seal set as a user of the primitives |
| `docs/cli/*` | transcribed by the platform reconciliation (not by this set) | the surface of [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md), [`22-vc-cli-commands.md`](22-vc-cli-commands.md) and [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) is in [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) |
| `docs/platform/vdk/*` | edited by the platform reconciliation (not by this set) | Section 7 below lists what the VDK documents need; the tools, artifact kinds, install layout, fuzz targets, build-plan modules and analogues table are in [`../vdk/2-tool-catalog-and-command-line-reference.md`](../vdk/2-tool-catalog-and-command-line-reference.md) and its sibling files |

## 5.2 Conflicts and tensions recorded

| # | Conflict | Resolution used |
| :-: | :--- | :--- |
| 1 (resolved) | VRE launcher document: `vre` "runs images and libraries, never compiles". Rematerialization compiles. | an internal **materializer component** without a user-facing compiler, running only inside the seal agent worker (R7-SEAL-08); the VRE documents carry a note |
| 2 | `vmtool rehash` (VVM) means "recompute checksums"; `vetra seal` means code sealing | different tools, noted; the VVM subcommand is renamed `rehash` (resolved; R7-SEAL-02 keeps the CLI side) |
| 3 | VVM policy statement 2: no verification-skipping option; and the VVM statement 5: signature verification mandatory for `SIGNED` images | consistent: sealing adds no skip option; `SIGNED` images are verified when a scope is on and **rejected** when no verifier exists (current state) |
| 4 | the "no intermediate files" requirement versus platforms with no anonymous executable objects (Windows, macOS) | plaintext VBF and objects never touch disk; the committed artifact itself exists as an agent-private file ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 11) |
| 5 | per-install key owned only by Vetra versus key backup | backup only through recovery recipients, shares, or an explicit policy-gated encrypted backup; no plain export |
| 6 | Secure Enclave and TPMs lack native Ed25519 | seed stored wrapped by the hardware key; stated in [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 2 |
| 7 | VVM verified-module cache is keyed by content hash | for sealed code the key is the plaintext hash and the entry is never persisted in clear |
| 8 | the CLI reserves exit statuses `64` to `78`; the launcher already uses `65` for image rejection | the same overlap that `R6-VRE-02` records; seal rejections use `65` at launchers |
| 9 | `registrar.pkg.yml` could request seal scopes | forbidden for `share` and `cross`; the manifest may only state `seal.require` ([`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) Section 1) |
| 10 (resolved) | the registry band table in the conventions document had no row for `E7640..E7659` | the band is declared by the enum and now registered in the conventions CRYPTO_LIBS table together with `VcError` (`E7660..E7679`) and `DcvbfError` (`E7680..E7699`) (R7-SEAL-05, R10-DCV-12) |

---

# 6. Pending Conventions

All ids of this set. Each is a convention that does not exist elsewhere in the documentation and that this set uses or proposes.

| Id | Subject | Raised in | Proposal summary |
| :--- | :--- | :--- | :--- |
| R7-SEAL-01 | magic `VSEAL`, trailer magic `VSEALTRL`, file extensions (`.vseal`, `.vsig`, `.vkey`), media types | container | as in [`3-container-format.md`](3-container-format.md) |
| R7-SEAL-02 | CLI: `vetra seal`, `vetra keys`, `--seal*` options, `W_CLI_SEAL_*` warnings, `vmtool rehash` rename, `vetra seal rewrap --recovery`, checkpoint header fields `container_id` and `manifest_sha256` | CLI file | [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) |
| R7-SEAL-03 | environment variables `VETRA_SEAL*` | CLI file | Section 7 of the CLI file |
| R7-SEAL-04 | configuration keys `seal.*`; policy file `conf/policy/seal.yml`; `trust.yml` version 2 | CLI file, keys | Sections 5 and 6 of the CLI file; Section 4 of the keys file |
| R7-SEAL-05 | registry slot `E7640..E7659` for `SealError` in the conventions tables | verification file | band declared and registered in the CRYPTO_LIBS table of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md), with `VcError` and `DcvbfError` (R10-DCV-12) |
| R7-SEAL-06 | seal agent name, IPC wire protocol, service identities per OS | hardening, keys | Sections 3 and 4 of the hardening file |
| R7-SEAL-07 | **RESOLVED by the VBF set**: VBF integration contract (sections and hashes: [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md); verify entry point and rule ids: [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md); lower entry point: [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md); feature flags: [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 7; version rules: [`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)) | container, transaction | closed; the seal tables follow the final VBF encodings (`vbf_endian` 0 little, 1 big, 2 not specialized) |
| R7-SEAL-08 | materializer component packaging inside the VRE (the "never compiles" exception) | transaction | internal library set from the VDK back end |
| R7-SEAL-09 | HPKE wrap algorithm id, hybrid post-quantum wrap (`MlKem`). Hybrid signatures are defined as suite 2 ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 3.1) | crypto | wrap ids reserved |
| R7-SEAL-10 | **RESOLVED for the VC parts**: Vetra Certificate (VC, the certificate format for identities and source-recovery authorization; formerly `VKC`), the `.vkey` public bundle (now a self-issued VC), the revocation list (`VRL`) and the certificate request (CSR) byte formats | keys, container | normative in [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md), [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) and [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md); the remaining open items are the `R10-DCV-nn` ids below |
| R7-SEAL-11 | **RESOLVED for the VC parts**: separate encryption key pair profile (no dual use) | crypto | the VC constraint `enc_key` carries the X25519 key ([`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) Section 7); the profile in the plain `.vkey` form without a VC is the same self-issued VC with `enc_key` |
| R7-SEAL-12 | native wrapper stubs per OS; Authenticode and notarization coexistence; PE security directory handling | container | Section 8.2 of the container file |
| R7-SEAL-13 | std module `$std::crypto::seal` (container build and parse, wrap, section AEAD, verification) | crypto | proposal in Section 11 of the crypto file |
| R7-SEAL-14 | debug grant format and `seal-debug` scope | verification | Section 7 of the verification file |
| R7-SEAL-15 | filesystem-level measurement (fs-verity, IMA) and Windows equivalents for artifact hashing at launch | verification | cost removal for cache hits |
| R7-SEAL-16 | trusted time and notary countersignature semantics | keys | role 2 records |
| R7-SEAL-17 | ratification of the `.vmar` `SIG` payload meaning (no `isa_rev` change) | container | Section 8.1 of the container file |
| R7-SEAL-18 | deterministic sealing details | crypto | Section 9 of the crypto file |
| R7-SEAL-19 | transparency log for publisher keys | keys | optional in v1 |
| R7-SEAL-20 | profile data persistence for sealed images (with R6-VVM-11) | verification | local endorsement sidecar |
| R7-SEAL-21 | DCVBF payload binding (`payload_kind` 3, tag `0017`, section kind 9, container-level recovery-wrap records, header bit 6 and `rwrap_count`: **resolved** with [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md)), VC scope `source-recovery`, optional X.509 interoperability profile for the VC (still reserved) | container, keys, verification | [`3-container-format.md`](3-container-format.md) Section 4.4; [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1; [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7.5 |

R7-SEAL-07 is closed by the VBF set (compression order, build id placement and the cache-key input `core_hash` were aligned with it). Inherited and resolved by this set (design level): **R6-VVM-06** (signature chain format), **R6-VRE-17** (native library signature format).

**Ids of the two sets that continue this numbering.** The Vetra Certificate files (`seal/11` to `seal/22`) and the recoverable bytecode set (`dcvbf/`) share one series, **`R10-DCV-01` to `R10-DCV-15`**, listed in full with proposals in [`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 2; the subset that concerns the VC files (R10-DCV-04, -05, -07 to -13, -15, plus the resolved R7-SEAL-10, R7-SEAL-11 and the still reserved R7-SEAL-21 X.509 profile) is in [`21-vc-conformance-and-pending.md`](21-vc-conformance-and-pending.md) Section 5. Registration of the three error bands (`SealError`, `VcError`, `DcvbfError`) in the conventions tables is R7-SEAL-05 and R10-DCV-12; the CLI transcription of `vetra vc`, `vetra dcvbf` and `vetra seal rewrap --recovery` is R10-DCV-13 (R9-CLI side in [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) Section 10).

---

# 7. What the VDK Documents Need to Cover

The VDK documents (`docs/platform/vdk/`) are written by another author and are not edited by this set. They need to describe, at the same level as their other tools:

| VDK topic | Content needed |
| :--- | :--- |
| tool catalog | `vetra seal`, `vetra keys` and the sealing options of `vetra build`, `vetrac compile`, `vetrac link`, with exit statuses (the surface in [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md)); `vetra vc` ([`22-vc-cli-commands.md`](22-vc-cli-commands.md)) and `vetra dcvbf` ([`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md)) |
| compiler pipeline | the point after linking where sealing happens; emission of the **VBF module** as a build output next to machine slices (`--emit` kind for VBF is owned by the VBF set); the toolchain id and build flag digest recorded in the manifest; the `abi_sha256` and `caps_sha256` computation; the cleartext `INTERFACE` section |
| assembler, linker, image tools | the `.vmar` `SIG` section writer and verifier (resolves their statement that "a signing tool for the VDK is therefore not specified"); the `SIGNED` flag; `vmtool rehash` naming; host wrapper (PE, ELF, Mach-O) writers for the stub and the `.vseal` section; `--emit=pe32+|elf64|macho|so|dll|dylib` interaction |
| build system | sealed outputs as `.vtramk` rule outputs; `--deterministic` and `--seal-deterministic`; sealing inside `__mk_shell_sandbox__`; cache signing with the build key |
| package manager | `vetra pkg publish` of sealed artifacts; trust of publisher keys versus registry keys |
| debugger and profiler tools | the debug grant, attach policy, redaction of sealed regions, TTD limits |
| test, benchmark, fuzz tools | the conformance tests of Section 4; fuzz targets for the container parser; fault-injection hooks |
| cross compilation | which targets can be lowered at the VRE (the materializer's target matrix) versus produced at build time; the `--seal-targets` fat container |
| bootstrap | sealing excluded from the bootstrap fixed point |
| installation and release | generation of the installation key and the agent identity at install; `release.sums` and release key in the default `trust.yml` |
| the VRE materializer | which VDK back-end libraries go into the VRE materializer component |

---

# 8. Notes for the Build Plan

This section records, for the owner of the build plan (the plan files under `.dmp/plans/` are **not edited** by this set), where the seal design needs new module families. Names are proposals.

| Area | New modules or commands needed |
| :--- | :--- |
| std crypto | `$std::crypto::seal`: container builder and parser, manifest TLV codec, section AEAD, key wrap, signature records, trust store reader, revocation list reader (all over existing primitives); known-answer tests with the vectors file |
| std crypto additions | none of the primitives are new; if the std library lacks `Eddsa::verify_strict` batch or `XChaCha20Poly1305` stream helpers they are already specified |
| seal agent | a service executable, IPC library, key store adapters over `KeyStore`, transaction engine, journal, cache, audit log; per-OS isolation code |
| materializer | internal library set: VBF verifier and lowerer (VBF set), back ends and object writers (VDK), linker; packaging into the VRE |
| VRE | launcher integration (`vre run` of sealed containers), `conf/policy/seal.yml` and `trust.yml` version 2 handling, installer step for key and identity creation, `vre-verify` extension |
| CLI | `vetra seal`, `vetra keys`, option parsing, completions, `vetra explain` entries, `vetra env` additions |
| interpreter, compiler, execution and debug engines | the verification library hook points (V1 to V9 in process), debug grant handling |
| tests | the conformance suite of Section 4, fault-injection harness, throwaway key store |
| docs registry | regenerate the registry tables for `E7640..E7659` |

The seal layer is a new **module family** (`seal` in std crypto, `seal-agent`, `materializer`) rather than a change to existing families; it should be sequenced after the std crypto primitives and the VVM verifier exist, and after the VBF format is fixed.

---

# 9. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`3-container-format.md`](3-container-format.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) · [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) · [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) · [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) · [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md) · [`../0-index.md`](../0-index.md)
