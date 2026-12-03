# UNIVERSAL CONFIDENTIAL COMPUTING & HARDWARE ENCLAVES SPECIFICATION: `$lib::virt::enclave`

## Table of Contents

1. Architectural Overview & Confidential Computing Model
2. Core Struct Definitions
3. Confidential Enclave Lifecycle State Machine
4. Confidential Computing Classes & Hardware Interfaces
5. Formal Public Export Taxonomy
6. Hardware Enclave Attestation Pipeline & Runnable Examples
7. Typed Error Model & Edge Cases
8. Thread-Safety, Ownership, Execution Class & Complexity Summary
9. Equivalent Features in Other Languages / Systems
10. Performance & Platform Notes
11. Testing & Benchmark Guidance
12. Addendum Export Declarations

---

## 1. Architectural Overview & Confidential Computing Model
The `$lib::virt::enclave` non-standard package library (`$installed`) provides an exhaustive hardware-isolated confidential computing framework. It abstracts hardware memory encryption architectures including AMD SEV-SNP (Secure Encrypted Virtualization - Secure Nested Paging), Intel TDX (Trust Domain Extensions), Intel SGX (Software Guard Extensions) and, as a read-only attestation-verification target, Arm CCA (Realm Management Extension) and AWS Nitro Enclaves. The library provides cryptographic remote attestation (evidence generation and verification following the IETF RATS architecture, RFC 9334), hardware measurement hashing (MRENCLAVE / MRTD / SNP launch `MEASUREMENT`), hardware-fused sealing keys (`EGETKEY`, `SNP_GUEST_REQUEST MSG_KEY_REQ`), and cryptographically protected DRAM pages.

- **NOTE (scope vs `$std::crypto`)**: this library is the *platform* side (TEE detection, launch measurement, evidence, sealing-key derivation, secret release). General-purpose primitives (AES-GCM, ECDSA verification, hashing, TLS) come from [`std-crypto-library.md`](../../std/crypto/std-crypto-library.md) and [`std-crypto-secure-transport-library.md`](../../std/crypto/std-crypto-secure-transport-library.md); the in-process crypto-enclave abstraction that lives there is `CryptoEnclaveError` (band `E7070..E7099`) and is **unrelated** to this library's `EnclaveError` (band `E10880..E10899`, below).
- **NOTE (execution model)**: Vetra is Hyper-Async. Hardware/firmware round trips that can take milliseconds (quote generation through the security processor or Quoting Enclave, collateral fetch from Intel PCS / AMD KDS, `EINIT`, large `EADD`/`PVALIDATE` batches, secret release over the network) are **`ASYNC`** and return `$handle[Result[T, EnclaveError]]`. Pure operations (digest comparison, policy evaluation over already-fetched collateral, report-data construction, struct parsing) are **`COMPUTE`**. The `SYNC-GATE`s that this library depends on are engine/backend-owned: the **capability/ECC trap** (a privileged TEE instruction attempted without the `$cap_*` token or a hardware integrity error on an encrypted page), the **constant-time zeroization** (`destroy`, failed unseal, key drop), and the **TLB/page-table commit** performed by `$vmem` when enclave pages are mapped. The library defines no gate of its own.
- **NOTE**: Method signatures carry no receiver parameter; the instance is reached through `$cslf` in bodies (owner receiver decision R3-1). secret byte strings use `Zeroizing[T]` (the engine form, see follow-up B4) so they are wiped on drop.

### Enclave Memory Protection & Remote Attestation Topology
```text
           +------------------------------------------------------+
           |             Untrusted Host / Hypervisor              |
           |      (Zero Access to Enclave Physical DRAM)          |
           +------------------------------------------------------+
                                     |
               +---------------------v----------------------+
               |    Hardware Memory Encryption Engine (MEE) |
               |    - AES-XTS-128 / AES-XTS-256             |
               |    - AMD Reverse Map Table (RMP)           |
               |    - Intel Enclave Page Cache (EPC)        |
               +---------------------+----------------------+
                                     |
           +-------------------------v----------------------------+
           |               Hardware Enclave Domain                |
           |  - Encrypted Registers & Code Pages                  |
           |  - Architectural Measurement: MRENCLAVE / MRTD       |
           |  - Hardware Signed Quote: AMD PSP / Intel QE         |
           |  - Hardware Fused Key Sealing (Rooted in CPU Silicon)|
           +------------------------------------------------------+
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::enclave`, package `"lib.virt.enclave"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.enclave" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Enclave AEX & `#VC` / `#VE` Trap Bridge**: SGX Asynchronous Enclave Exit (`AEX`) interrupts, SEV-SNP `#VC`, and TDX `#VE` (`X86Vector::VirtualizationExc`) sanitization coordinate with `PrivilegeViolationError` (`E8203`), `InterruptFrame`, and `IsrErrorBridge` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).
- **Cross-links**: guest VMs the TEE sits under: [`lib-virt-hypervisor-library.md`](lib-virt-hypervisor-library.md), [`lib-virt-virtio-library.md`](lib-virt-virtio-library.md) (bounce buffers / swiotlb for shared pages); memory encryption tiers: [`lib-virt-memory-library.md`](lib-virt-memory-library.md); sandbox composition: [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md); sealed storage destinations: [`lib-sys-storage-distrib-library.md`](../sys/lib-sys-storage-distrib-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8; engine security model: [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

### 1.1 Platform comparison (normative reference for field sizes)

| Property | Intel SGX (DCAP) | Intel TDX | AMD SEV-SNP | Arm CCA (Realm) | AWS Nitro Enclaves |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Isolation unit | process enclave (EPC pages) | VM (Trust Domain) | VM (confidential guest) | VM (Realm) | VM (carved from parent) |
| `platform_type` (this library) | `1` | `2` | `3` | `4` | `5` |
| Launch measurement | `MRENCLAVE` 32 B (SHA-256) | `MRTD` 48 B (SHA-384) + runtime `RTMR[0..3]` 48 B each | `MEASUREMENT` 48 B (SHA-384) | `RIM` + `REM[0..3]` (CCA token) | `PCR0..PCR15` 48 B (SHA-384) |
| Signer identity | `MRSIGNER` 32 B | n/a (`MRCONFIGID`/`MROWNER` 48 B) | `ID_KEY_DIGEST`/`AUTHOR_KEY_DIGEST` 48 B | platform token signer | certificate chain to Nitro root |
| User data in evidence | `REPORT_DATA` 64 B | `REPORTDATA` 64 B | `REPORT_DATA` 64 B | challenge 8..64 B | `user_data`, `nonce`, `public_key` fields |
| Evidence format | DCAP Quote v3 (ECDSA-P256) | DCAP Quote v4 (ECDSA-P256) | attestation report 1184 B (0x4A0), ECDSA-P384 | CBOR/COSE CCA token | COSE_Sign1 CBOR doc (ECDSA-P384) |
| Signature size | 64 B (`r||s`, P-256) | 64 B (P-256) | 96 B (`r||s`, P-384) | per COSE alg | 96 B |
| Root of trust | Intel SGX Root CA -> PCK cert (via PCS/PCCS) | Intel SGX Root CA -> PCK cert | AMD ARK -> ASK -> VCEK/VLEK (via KDS) | Arm CCA platform token verification service | AWS Nitro Attestation PKI root |
| Evidence source | `EREPORT` -> Quoting Enclave (QE3) | `TDG.MR.REPORT` -> Quote Generation Service (`/dev/tdx_guest`) | `SNP_GUEST_REQUEST` (`/dev/sev-guest`) | RSI call to the RMM | `/dev/nsm` |
| Sealing key | `EGETKEY(SEAL_KEY)` | derived from attested secret (no hardware seal key; use a KBS) | `MSG_KEY_REQ` (VCEK/VMRK/TCB-bound) | derived via KBS | KMS-bound (attestation-gated policy) |

---

## 2. Core Struct Definitions

```vetra
$package: $lib::virt::enclave;

# Hardware measurement hash of enclave code and initial data
$struct: EnclaveMeasurement {
    u8 platform_type;                   # 1=Intel SGX, 2=Intel TDX, 3=AMD SEV-SNP, 4=Arm CCA, 5=AWS Nitro
    $buf[u8, 48] measurement_digest;    # MRENCLAVE (first 32 bytes, rest zero), MRTD, SNP MEASUREMENT or PCR0 (48 bytes)
    $buf[u8, 48] signer_digest;         # MRSIGNER (32 B, zero padded) or SNP author/ID key digest
    u8 digest_len;                      # 32 (SGX) or 48
    $list[$buf[u8, 48]] runtime_registers;   # TDX RTMR[0..3], Nitro PCR extensions, CCA REM[0..3]; empty on SGX/SNP
}

# Cryptographically signed hardware attestation quote
$struct: AttestationQuote {
    u16 quote_version;                  # 3 (SGX DCAP), 4 (TDX DCAP), SNP report version 2..5
    u8 platform_type;
    u8 tee_type;                        # 0 = SGX, 0x81 = TDX (as in the DCAP header), 0 for SNP (report has no TEE type)
    EnclaveMeasurement measurement;
    $buf[u8, 64] report_data;           # Nonce / User data hashed into quote
    $list[u8] signature;                # ECDSA signature r||s: 64 B (P-256, SGX/TDX) or 96 B (P-384, SNP/Nitro); length is authoritative
    u8 signature_alg;                   # 1 = ECDSA-P256-SHA256, 2 = ECDSA-P384-SHA384
    u32 cert_chain_len;                 # bytes of the PCK / VCEK certificate chain embedded or referenced
    $list[u8] raw;                      # canonical serialized evidence exactly as signed (for forwarding to a remote verifier)
    u64 tcb_svn;                        # SNP: TCB version; SGX/TDX: composite CPUSVN hash id (0 if not reported)
    bool debug;                         # SGX attributes.DEBUG / TDX TD attributes.DEBUG / SNP policy.DEBUG
}

# Sealed persistent data envelope
$struct: SealedDataEnvelope {
    u16 key_policy;                     # 0=ByMeasurement (SGX KEYPOLICY.MRENCLAVE), 1=BySigner (SGX KEYPOLICY.MRSIGNER)
    $buf[u8, 12] iv_nonce;              # AES-GCM IV
    u32 ciphertext_bytes;
    $buf[u8, 16] auth_tag;              # AES-GCM Authentication Tag
    $buf[u8, 32] key_id;                # random per-blob KEYREQUEST.KEYID: a fresh key per blob
    u16 isv_svn;                        # minimum SVN required to unseal (rollback guard)
    u8 format_version;                  # 1
}

# Enclave physical memory page descriptor
$struct: EnclavePageMetadata {
    u64 host_phys_addr;
    u64 enclave_lin_addr;
    u8 page_type;                       # 0=REG, 1=TCS (Thread Control Structure), 2=VA, 3=SECS
    bool is_encrypted;
    u8 perms;                           # bit0 R, bit1 W, bit2 X (SGX EPCM / SNP VMPL perms)
    bool measured;                      # EEXTEND-ed (SGX) / included in launch digest (SNP page type NORMAL vs UNMEASURED)
}

# Initial configuration parameters for launching an enclave
$struct: EnclaveInitConfig {
    u8 platform;
    u64 base_virtual_address;
    u64 size_bytes;
    u32 max_threads;
    bool enable_debug_mode;
    u16 isv_prod_id;                    # SGX ISVPRODID
    u16 isv_svn;                        # SGX ISVSVN / SNP guest SVN
    u64 snp_policy;                     # SNP guest policy bits (SMT allowed, migrate-MA, DEBUG, single-socket, minimum ABI)
    u64 tdx_attributes;                 # TD attributes (DEBUG, SEPT_VE_DISABLE, PKS, KL, PERFMON)
}

# What this host can do
$struct: TeeCapabilities {
    $list[u8] platforms;                # detected platform_type values
    bool sgx2_edmm;                     # dynamic memory (EAUG/EMODPR/EMODT) supported
    bool snp_vlek;                      # VLEK (cloud-signed) endorsement available
    bool tdx_quote_service;             # quote generation service reachable (vsock/TDVMCALL)
    u32 max_epc_mb;                     # SGX EPC size, 0 if none
    u64 min_tcb;                        # platform TCB version as reported
}

# Verifier policy (what evidence must satisfy)
$struct: AttestationPolicy {
    $list[$buf[u8, 48]] allowed_measurements;    # empty = any (only for tests; production policies must be non-empty)
    $list[$buf[u8, 48]] allowed_signers;
    u64 min_tcb;
    u16 min_isv_svn;
    bool allow_debug;                   # false = ERR_ENCLAVE_DEBUG_ENCLAVE_REJECTED
    bool require_fresh_nonce;           # compare report_data against the verifier's challenge
    u64 max_collateral_age_s;           # reject cached TCB info / CRLs older than this (default 86_400)
    bool accept_out_of_date_tcb;        # SWHardeningNeeded / OutOfDate status tolerated
}

$struct: VerificationResult {
    bool valid;
    u8 tcb_status;                      # 0 UpToDate, 1 SWHardeningNeeded, 2 ConfigurationNeeded, 3 OutOfDate, 4 Revoked
    EnclaveMeasurement measurement;
    $buf[u8, 64] report_data;
    $list[string] advisory_ids;         # Intel-SA-xxxxx / AMD-SB-xxxx advisories that apply
}
```

---

## 3. Confidential Enclave Lifecycle State Machine

Every state in the confidential enclave lifecycle is modeled strictly as an individual `$struct` (`E4001`).

```vetra
$package: $lib::virt::enclave;

$struct: $state_enclave_unallocated {
    $id: 0;
    $name: "UNALLOCATED";
    $desc: "No hardware context yet (ECREATE / SNP_LAUNCH_START / TDH.MNG.CREATE not issued)";
    string enclave_id;
    u8 platform_type;
}

$struct: $state_enclave_pages_loaded {
    $id: 1;
    $name: "PAGES_LOADED";
    $desc: "Initial code/data pages added and (when requested) measured; measurement still open";
    string enclave_id;
    u64 epc_base_address;
    u32 page_count;
}

$struct: $state_enclave_measurement_locked {
    $id: 2;
    $name: "MEASUREMENT_LOCKED";
    $desc: "EINIT / SNP_LAUNCH_FINISH / TDH.MR.FINALIZE done; digest immutable";
    string enclave_id;
    $buf[u8, 48] measurement_digest;
    u64 lock_timestamp;
}

$struct: $state_enclave_attestation_verified {
    $id: 3;
    $name: "ATTESTATION_VERIFIED";
    $desc: "A verifier accepted this enclave's evidence against policy";
    string enclave_id;
    bool quote_signature_valid;
    string verifier_identity;
}

$struct: $state_enclave_secure_running {
    $id: 4;
    $name: "SECURE_RUNNING";
    $desc: "Enclave executing; secrets released to it";
    string enclave_id;
    u32 active_threads_count;
    u64 execution_epoch;
}

$struct: $state_enclave_destroyed {
    $id: 5;
    $name: "DESTROYED";
    $desc: "EREMOVE / RMP reclaim done; pages scrubbed";
    string enclave_id;
    bool memory_scrubbed;
    u64 teardown_timestamp;
}

$stmac: ($name <- "confidential_enclave_lifecycle_fsm"; $model <- "confidential-computing") {
    $current_state: &$state_enclave_unallocated;

    $transition: ($from <- &$state_enclave_unallocated, $to <- &$state_enclave_pages_loaded, $guard <- (pages_added == true)) {
        $current_state <- &$state_enclave_pages_loaded;
    }
    $transition: ($from <- &$state_enclave_pages_loaded, $to <- &$state_enclave_measurement_locked, $guard <- (finalize_ok == true)) {
        $current_state <- &$state_enclave_measurement_locked;
    }
    $transition: ($from <- &$state_enclave_measurement_locked, $to <- &$state_enclave_attestation_verified, $guard <- (evidence_accepted == true)) {
        $current_state <- &$state_enclave_attestation_verified;
    }
    $transition: ($from <- &$state_enclave_attestation_verified, $to <- &$state_enclave_secure_running, $guard <- (secrets_released == true)) {
        $current_state <- &$state_enclave_secure_running;
    }
    $transition: ($from <- &$state_enclave_secure_running, $to <- &$state_enclave_destroyed, $guard <- (destroy_requested == true)) {
        $current_state <- &$state_enclave_destroyed;
    }
    $transition: ($from <- &$state_enclave_measurement_locked, $to <- &$state_enclave_destroyed, $guard <- (destroy_requested == true || attestation_rejected == true)) {
        $current_state <- &$state_enclave_destroyed;
    }
    $transition: ($from <- &$state_enclave_attestation_verified, $to <- &$state_enclave_destroyed, $guard <- (destroy_requested == true)) {
        $current_state <- &$state_enclave_destroyed;
    }
    $transition: ($from <- &$state_enclave_pages_loaded, $to <- &$state_enclave_destroyed, $guard <- (destroy_requested == true || load_failed == true)) {
        $current_state <- &$state_enclave_destroyed;
    }
}
```

Hardware correspondence of the transitions:

| Transition | SGX | TDX | SEV-SNP |
| :--- | :--- | :--- | :--- |
| `unallocated` -> `pages_loaded` | `ECREATE`, `EADD`, `EEXTEND` (per 256-byte chunk) | `TDH.MNG.CREATE`, `TDH.MEM.PAGE.ADD`, `TDH.MR.EXTEND` | `SNP_LAUNCH_START`, `SNP_LAUNCH_UPDATE` (+ `PVALIDATE` from the guest) |
| `pages_loaded` -> `measurement_locked` | `EINIT` (verifies SIGSTRUCT, fixes `MRENCLAVE`) | `TDH.MR.FINALIZE` (fixes `MRTD`) | `SNP_LAUNCH_FINISH` (fixes `MEASUREMENT`) |
| `measurement_locked` -> `attestation_verified` | `EREPORT` -> QE quote -> verifier | `TDG.MR.REPORT` -> quote -> verifier | `SNP_GUEST_REQUEST` report -> verifier |
| `secure_running` -> `destroyed` | `EREMOVE` of every EPC page (`SECS` last) | `TDH.MNG.VPFLUSHDONE` + `TDH.PHYMEM.PAGE.RECLAIM` | `SNP_DECOMMISSION`, `RMPUPDATE` back to hypervisor-owned |

---

## 4. Confidential Computing Classes & Hardware Interfaces

```vetra
$package: $lib::virt::enclave;

# Hardware Confidential Enclave Controller
$class: "ConfidentialEnclaveManager" {
    $field: string enclave_id;
    $field: u8 platform_type;
    $field: bool is_locked;
    $field: EnclaveMeasurement measurement;

    $static $fn:"new"(string id, u8 platform) -> ConfidentialEnclaveManager {
        $ret ConfidentialEnclaveManager {
            enclave_id: id,
            platform_type: platform,
            is_locked: false,
            measurement: EnclaveMeasurement {
                platform_type: platform,
                measurement_digest: $buf[u8, 48].zeroed(),
                signer_digest: $buf[u8, 48].zeroed(),
                digest_len: 48u8,
                runtime_registers: []
            }
        };
    }

    $static $fn:"detect"() -> TeeCapabilities;                                                                            # COMPUTE: CPUID leaf 0x12 (SGX) / 0x21 "IntelTDX    " (TDX) / 0x8000001F bits 1,4 (SEV, SNP) plus device-node probes; no privilege needed
    $static $fn:"create"(string id, EnclaveInitConfig cfg) -> $handle[Result[ConfidentialEnclaveManager, EnclaveError]];  # ASYNC; ECREATE / SNP_LAUNCH_START; ERR_ENCLAVE_TEE_NOT_SUPPORTED, ERR_ENCLAVE_CAPABILITY_DENIED
    $fn:"load_enclave_page"(u64 phys_addr, &$buf[u8] data, u8 page_type) -> bool;                              # original: false once locked; see load_page
    $fn:"load_page"(u64 lin_addr, &$buf[u8, 4096] data, EnclavePageMetadata meta) -> Result[void, EnclaveError];   # COMPUTE: one EADD/EEXTEND(x16)/launch-update ioctl per page; ERR_ENCLAVE_MEASUREMENT_ALREADY_LOCKED, ERR_ENCLAVE_PAGE_ERROR
    $fn:"load_pages_async"(&$list[(u64, $buf[u8, 4096], EnclavePageMetadata)] pages) -> $handle[Result[u32, EnclaveError]];   # ASYNC; batched (SNP_LAUNCH_UPDATE takes ranges); returns pages added
    $fn:"finalize_measurement"() -> EnclaveMeasurement;                                                          # original; see finalize_async
    $fn:"finalize_async"() -> $handle[Result[EnclaveMeasurement, EnclaveError]];                                 # ASYNC; EINIT (needs a valid SIGSTRUCT + launch token on FLC-less systems) / TDH.MR.FINALIZE / SNP_LAUNCH_FINISH
    $fn:"extend_runtime_register"(u8 index, &$buf[u8, 48] data) -> Result[void, EnclaveError];                 # COMPUTE; TDX RTMR[index] extend (TDG.MR.RTMR.EXTEND), Nitro PCR extend; ERR_ENCLAVE_UNSUPPORTED via INVALID_STATE on SGX/SNP
    $fn:"measurement"() -> EnclaveMeasurement;                                                                       # COMPUTE
    $fn:"enter"(u32 tcs_index, u64 ecall_id, &$buf[u8] arg) -> $handle[Result[$buf[u8], EnclaveError]];        # ASYNC; EENTER/ERESUME loop: AEX is handled transparently (re-entered via ERESUME) and counted; ERR_ENCLAVE_ENTRY_FAILED on a storm (> 1_000_000 AEX/s)
    $fn:"augment_pages"(u64 lin_addr, u32 count) -> $handle[Result[void, EnclaveError]];                       # ASYNC; SGX2 EDMM: EAUG + EACCEPT; ERR_ENCLAVE_EPC_OUT_OF_MEMORY
    $fn:"destroy"() -> $handle[Result[void, EnclaveError]];                                                      # ASYNC; reclaim all pages; scrubbing is a constant-time zeroization (SYNC-GATE, engine-owned)
}

# Hardware Remote Attestation Engine
$class: "AttestationClient" {
    $field: i32 security_processor_channel;

    $static $fn:"new"() -> AttestationClient {
        $ret AttestationClient { security_processor_channel: -1 };
    }

    $static $fn:"open"(u8 platform_type) -> Result[AttestationClient, EnclaveError];                                      # COMPUTE: opens /dev/sev-guest, /dev/tdx_guest (or /dev/tdx-guest), /dev/nsm, or the AESM/QGS socket; ERR_ENCLAVE_DEVICE_UNAVAILABLE
    $fn:"generate_quote"(&$buf[u8, 64] report_data) -> AttestationQuote;                                           # original; see generate_quote_async
    $fn:"generate_quote_async"($buf[u8, 64] report_data) -> $handle[Result[AttestationQuote, EnclaveError]];       # ASYNC (1-10 ms: EREPORT + QE3 / TDG.MR.REPORT + QGS / SNP_GUEST_REQUEST); ERR_ENCLAVE_QUOTE_GENERATION_FAILED
    $fn:"verify_quote"(AttestationQuote quote, &$buf[u8] manufacturer_root_cert) -> bool;                          # original; see verify_evidence
    $fn:"verify_evidence"(&AttestationQuote quote, &AttestationPolicy policy, Option[$buf[u8, 64]] expected_report_data) -> $handle[Result[VerificationResult, EnclaveError]];   # ASYNC; fetches/validates collateral (PCS/PCCS, AMD KDS), then runs the verification steps below
    $fn:"fetch_collateral"(&AttestationQuote quote) -> $handle[Result[$list[u8], EnclaveError]];                   # ASYNC; PCK CRL, TCB Info, QE Identity (Intel) / VCEK + cert chain (AMD); cacheable for max_collateral_age_s
    $static $fn:"report_data_for_key"(&$buf[u8] public_key, &$buf[u8] nonce) -> $buf[u8, 64];                            # COMPUTE: SHA-512(len(pk) || pk || nonce), len(pk) as 8 bytes little endian, nonce at least 16 bytes; binds a TLS/KEM public key to the evidence (RA-TLS pattern)
}

# Hardware-Fused Data Sealing & Cryptographic Persistence Engine
$class: "SealingKeyEngine" {
    $static $fn:"derive_sealing_key"(u16 key_policy, &$buf[u8, 32] key_id) -> Result[Zeroizing[$buf[u8, 32]], EnclaveError];   # COMPUTE: EGETKEY(SEAL_KEY) or SNP MSG_KEY_REQ; the key never leaves the enclave/guest and is wiped on drop
    $fn:"seal_data"(&$buf[u8] plaintext, u16 key_policy) -> SealedDataEnvelope;                                    # original: returns the envelope; the ciphertext is written to the output buffer of seal_checked
    $fn:"seal_checked"(&$buf[u8] plaintext, &$buf[u8] aad, u16 key_policy, u16 isv_svn) -> Result[(SealedDataEnvelope, $buf[u8]), EnclaveError];   # COMPUTE: fresh random key_id per blob, AES-256-GCM, 12-byte random IV, aad authenticated
    $fn:"unseal_data"(SealedDataEnvelope envelope, &$buf[u8] ciphertext) -> $buf[u8];                              # original; see unseal_checked
    $fn:"unseal_checked"(&SealedDataEnvelope envelope, &$buf[u8] ciphertext, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], EnclaveError];   # COMPUTE: constant-time tag check; ERR_ENCLAVE_SEAL_AUTH_TAG_INVALID, ERR_ENCLAVE_ROLLBACK_DETECTED when envelope.isv_svn > current ISVSVN
}

# Secret release after successful attestation (key-broker client)
$class: "SecretReleaseClient" {
    $static $fn:"new"(string broker_url) -> SecretReleaseClient;                                                          # COMPUTE
    $fn:"request_secret"(string secret_id, &AttestationQuote evidence, &$buf[u8] ephemeral_public_key) -> $handle[Result[Zeroizing[$buf[u8]], EnclaveError]];   # ASYNC; broker verifies evidence against policy and returns the secret HPKE-encrypted to ephemeral_public_key; ERR_ENCLAVE_POLICY_VIOLATION
}
```

### 4.1 Verification algorithm (`verify_evidence`, normative)

1. **Parse** the evidence: DCAP quote header (`version`, `att_key_type`, `tee_type`), body (`REPORT` 384 B for SGX / `TD_REPORT` 584 B for TDX), signature data; or the SNP report (`version`, `guest_svn`, `policy`, `measurement`, `report_data`, `tcb`, `signature`). Malformed -> `ERR_ENCLAVE_QUOTE_SIGNATURE_INVALID`.
2. **Certificate chain**: PCK leaf -> Intel SGX PCK Platform/Processor CA -> Intel SGX Root CA (SGX/TDX); VCEK (or VLEK) -> ASK -> ARK (SNP). Check validity periods, key usage, and the CRL/revocation list from collateral (`ERR_ENCLAVE_COLLATERAL_REVOKED`). Roots are pinned in the library (updatable only by package upgrade).
3. **Signature chain** (SGX/TDX): verify the QE report signature with the PCK public key; check that `QE REPORT_DATA = SHA-256(attestation_pub_key || auth_data) || 0^32`; verify the quote signature over `header || body` with the attestation key. SNP: verify the report ECDSA-P384 signature with the VCEK public key.
4. **TCB level**: map `CPUSVN`/`PCESVN` (Intel) or `reported_tcb` (AMD) against TCB Info; compute `tcb_status`; apply `policy.accept_out_of_date_tcb` / `min_tcb` (`ERR_ENCLAVE_TCB_OUT_OF_DATE`). QE identity (MRSIGNER, ISVPRODID, ISVSVN) must match the QE Identity collateral.
5. **Freshness**: collateral must be `<= max_collateral_age_s` old (`ERR_ENCLAVE_COLLATERAL_UNAVAILABLE` when stale and unrefreshable).
6. **Policy**: measurement in `allowed_measurements` (constant-time compare), signer in `allowed_signers`, `isv_svn >= min_isv_svn`, `debug == false` unless `allow_debug` (`ERR_ENCLAVE_DEBUG_ENCLAVE_REJECTED`), SNP policy bits as required.
7. **Binding**: `report_data == expected_report_data` in constant time (`ERR_ENCLAVE_REPORT_DATA_MISMATCH`), preventing replay and relay.

---

## 5. Formal Public Export Taxonomy

```vetra
$package: $lib::virt::enclave;

$export: {
    $struct: {
        EnclaveMeasurement,
        AttestationQuote,
        SealedDataEnvelope,
        EnclavePageMetadata,
        EnclaveInitConfig,
        TeeCapabilities,
        AttestationPolicy,
        VerificationResult,
        $state_enclave_unallocated,
        $state_enclave_pages_loaded,
        $state_enclave_measurement_locked,
        $state_enclave_attestation_verified,
        $state_enclave_secure_running,
        $state_enclave_destroyed
    },
    $stmac: {
        confidential_enclave_lifecycle_fsm
    },
    $class: {
        ConfidentialEnclaveManager,
        AttestationClient,
        SealingKeyEngine,
        SecretReleaseClient
    }
}
```

---

## 6. Hardware Enclave Attestation Pipeline & Runnable Examples

### 6.1 Original minimal example
```vetra
at $env:$path::$installed <- "lib.virt.enclave" get {
    "ConfidentialEnclaveManager", "AttestationClient", "SealingKeyEngine"
}

$fn:"attest_and_seal_secret"(&$buf[u8] secret_payload) -> bool {
    $var: ConfidentialEnclaveManager mgr <- ConfidentialEnclaveManager.new("enclave_sev_01", 3u8);
    $var: EnclaveMeasurement m <- mgr.finalize_measurement();
    $var: AttestationClient client <- AttestationClient.new();
    $var: $buf[u8, 64] nonce <- $buf[u8, 64].filled(0x01u8);
    $var: AttestationQuote quote <- client.generate_quote(&nonce);
    $var: SealingKeyEngine sealer <- SealingKeyEngine {};
    $var: SealedDataEnvelope env <- sealer.seal_data(secret_payload, 0u16);
    $ret env.ciphertext_bytes > 0u32 && quote.quote_version == 4u16;
}
```

### 6.2 Attested secret provisioning to a TDX guest, then sealing (ASYNC, checked)
```vetra
at $env:$path::$installed <- "lib.virt.enclave" get {
    "AttestationClient", "AttestationPolicy", "SecretReleaseClient", "SealingKeyEngine", "AttestationQuote"
}

$async $fn:"provision_and_seal"(string broker_url, &$buf[u8] ephemeral_pub, &$buf[u8] server_nonce)
        -> Result[SealedDataEnvelope, EnclaveError] {
    $var: AttestationClient ac <- AttestationClient.open(2u8)?;                        # /dev/tdx_guest
    $var: $buf[u8, 64] rd <- AttestationClient.report_data_for_key(ephemeral_pub, server_nonce);
    $var: AttestationQuote q <- $await ac.generate_quote_async(rd)?;

    # Local self-check against the expected measurement before sending evidence anywhere.
    $var: AttestationPolicy pol <- AttestationPolicy(
        allowed_measurements: [expected_mrtd()], allowed_signers: [], min_tcb: 0u64, min_isv_svn: 0u16,
        allow_debug: false, require_fresh_nonce: true, max_collateral_age_s: 86400u64, accept_out_of_date_tcb: false);
    $var: VerificationResult vr <- $await ac.verify_evidence(&q, &pol, Some(rd))?;
    if (!vr.valid) { $ret Err(EnclaveError::ERR_ENCLAVE_POLICY_VIOLATION); }

    $var: SecretReleaseClient kbs <- SecretReleaseClient.new(broker_url);
    $var: Zeroizing[$buf[u8]] secret <- $await kbs.request_secret("db-master-key", &q, ephemeral_pub)?;

    $var: SealingKeyEngine sealer <- SealingKeyEngine {};
    $var: (SealedDataEnvelope env, $buf[u8] ct) <- sealer.seal_checked(&secret, &$buf[u8].from("db-master-key v1"), 0u16, 3u16)?;
    persist_sealed(&env, &ct);                                                           # secret is zeroized when it goes out of scope
    $ret Ok(env);
}
```

> **PENDING CONVENTION (R2-H1-01)**: `Zeroizing[T]` is used in the engine spelling (the `std-crypto-library.md` file may still show the older angle spelling, follow-ups B4/F2); `$buf[u8, N].zeroed()/.filled()/.from(...)` follow `R2-H1-02`; `persist_sealed` and `expected_mrtd()` are application code.

---

## 7. Typed Error Model & Edge Cases (`$lib::virt::enclave`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `EnclaveError` -> `@error_band("E10880..E10899")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. (This enum is distinct from `CryptoEnclaveError`, `E7070..E7099`, in `$std::crypto`.)

```vetra
@error_band("E10880..E10899")
$enum: EnclaveError : u16 {
    ERR_ENCLAVE_TEE_NOT_SUPPORTED          = 10880,   # CPU lacks SGX/TDX/SEV-SNP hardware support (was ErrTeeNotSupported)
    ERR_ENCLAVE_MEASUREMENT_ALREADY_LOCKED = 10881,   # load_enclave_page called after finalize_measurement (was ErrMeasurementAlreadyLocked)
    ERR_ENCLAVE_QUOTE_GENERATION_FAILED    = 10882,   # (was ErrQuoteGenerationFailed)
    ERR_ENCLAVE_QUOTE_SIGNATURE_INVALID    = 10883,   # ECDSA (P-256/P-384) or PCS/KDS root chain verification failed, malformed evidence (was ErrQuoteSignatureInvalid)
    ERR_ENCLAVE_MEASUREMENT_MISMATCH       = 10884,   # Remote MRENCLAVE/MRTD/MEASUREMENT != expected digest (was ErrMeasurementMismatch)
    ERR_ENCLAVE_SEAL_AUTH_TAG_INVALID      = 10885,   # AES-256-GCM tag verification failed (tampered or wrong signer) (was ErrSealAuthTagInvalid)
    ERR_ENCLAVE_EPC_OUT_OF_MEMORY          = 10886,   # (was ErrEpcOutOfMemory)
    ERR_ENCLAVE_CAPABILITY_DENIED          = 10887,   # missing $cap_* token / device permission for a privileged TEE operation
    ERR_ENCLAVE_INVALID_STATE              = 10888,   # operation illegal in the current confidential_enclave_lifecycle_fsm state
    ERR_ENCLAVE_COLLATERAL_UNAVAILABLE     = 10889,   # PCS/PCCS/KDS unreachable or stale beyond max_collateral_age_s
    ERR_ENCLAVE_COLLATERAL_REVOKED         = 10890,   # certificate on CRL or TCB level revoked
    ERR_ENCLAVE_TCB_OUT_OF_DATE            = 10891,   # TCB below policy.min_tcb or status not accepted
    ERR_ENCLAVE_REPORT_DATA_MISMATCH       = 10892,   # evidence not bound to the verifier's challenge
    ERR_ENCLAVE_DEBUG_ENCLAVE_REJECTED     = 10893,   # debug-mode enclave/TD/guest under a production policy
    ERR_ENCLAVE_PAGE_ERROR                 = 10894,   # EADD/EEXTEND/PVALIDATE/RMPUPDATE rejected the page
    ERR_ENCLAVE_ENTRY_FAILED               = 10895,   # EENTER/ERESUME failed or AEX storm
    ERR_ENCLAVE_POLICY_VIOLATION           = 10896,   # evidence/launch policy not satisfied (SNP policy bits, key broker refusal)
    ERR_ENCLAVE_ROLLBACK_DETECTED          = 10897,   # sealed blob from a newer SVN / monotonic counter mismatch
    ERR_ENCLAVE_DEVICE_UNAVAILABLE         = 10898,   # /dev/sev-guest, /dev/tdx_guest, /dev/nsm or AESM/QGS absent
    ERR_ENCLAVE_INTERNAL                   = 10899
}

$fn:"enclave_error_message"(EnclaveError err) -> string;
$fn:"enclave_error_is_retryable"(EnclaveError err) -> bool;     # COLLATERAL_UNAVAILABLE, DEVICE_UNAVAILABLE (after backoff), QUOTE_GENERATION_FAILED (QE busy)
```

All 20 codes of the band are used.

**Edge cases**:
- `load_enclave_page` strictly rejects any call once `is_locked == true` (`$state_enclave_measurement_locked`), guaranteeing the measured `MRENCLAVE`/`MRTD` digest cannot be mutated post-initialization.
- `generate_quote` binds `report_data` (64 bytes, typically a TLS ephemeral public key hash + verifier nonce) directly into the hardware-signed quote to prevent replay and relay attacks. `report_data` must be unpredictable to the prover or bound to a verifier challenge; a quote with constant `report_data` is replayable.
- `SealingKeyEngine.unseal_data` checks the 16-byte AES-256-GCM `auth_tag` in constant time and zeroes plaintext buffers on failure; `key_policy = 0` (`ByMeasurement`) invalidates sealed blobs across enclave upgrades, whereas `key_policy = 1` (`BySigner`) preserves them across versions signed by the same `MRSIGNER`.
- **Nonce discipline**: AES-GCM with random 96-bit IVs is safe for `<= 2^32` messages per key; because every blob gets a fresh random `key_id` (hence a fresh key), the collision bound is per blob, not global. Reusing `(key, iv)` would be catastrophic (it leaks the auth key `H`), so `seal_checked` never accepts a caller-supplied IV.
- **Rollback**: sealing keys are tied to `ISVSVN`; a blob sealed at SVN 5 cannot be opened by SVN 4 (the hardware refuses to derive the key) but a blob sealed at SVN 3 opens at SVN 5 (allowed). Freshness against replay of an *older valid blob* requires a monotonic counter service outside the TEE (documented as an application obligation; `ERR_ENCLAVE_ROLLBACK_DETECTED` is raised when a supplied counter disagrees).
- **Debug enclaves**: SGX debug enclaves (`ATTRIBUTES.DEBUG`) have readable memory; their `EGETKEY` output differs from production keys and `verify_evidence` rejects them unless `allow_debug`.
- **Side channels** (SGX/TDX/SNP): the library does not remove controlled-channel, cache, or speculative leaks; `enable_debug_mode: false` and constant-time primitives from `$std::crypto` are necessary, not sufficient. Hosts must apply the vendor microcode (TCB recovery) -- `tcb_status` surfaces this.
- **TDX `#VE` / SNP `#VC`** handlers must treat all host-provided data as hostile (I/O, MMIO, `CPUID` responses); `$lib::virt::virtio` uses explicitly shared bounce buffers (`swiotlb`) for DMA, never private pages.
- **Quote size**: SGX quote v3 `~4.6 KiB`, TDX quote v4 `~5 KiB` with the embedded certification data; SNP report `1184 B` + cert chain `~3 KiB`.

---

## 8. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Type | Send | Sync | Ownership | Time Complexity | Exec |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `ConfidentialEnclaveManager` | yes | no | Owns EPC/SEV-SNP enclave handle (`$drop` destroys, best effort) | `O(1)` page load; `O(P)` batch; `EINIT` ~ms | COMPUTE `load_page`; ASYNC others |
| `AttestationClient` | yes | yes (stateless PSP/QE channel; requests serialized by the device) | Owns `/dev/sev-guest` or `/dev/tdx_guest` fd | Hardware PSP/QE latency (~1–10 ms); verify `~1 ms` + collateral RTT | ASYNC |
| `SealingKeyEngine` | yes | yes | Stateless `EGETKEY` + AES-GCM | `O(N)` (`N` payload bytes) | COMPUTE |
| `SecretReleaseClient` | yes | yes | Owns broker HTTP client | 1 RTT + verification | ASYNC |

---

## 9. Equivalent Features in Other Languages / Systems

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| SGX / TDX / SEV-SNP | Intel SGX SDK / `libtdx-attest` / `sev-guest` ioctl | `snpguest` (CLI), `pytdxquote` | `sev` / `tdx-guest` / `fortanix-sgx` / `sgx_isa` | none | `ConfidentialEnclaveManager`, `AttestationClient` |
| DCAP quote verification | Intel `libsgx-dcap-quoteverify` (QVL) | `dcap-qvl` bindings | `dcap-qvl`, `intel-tee-quote-verification-rs` | none | `AttestationClient.verify_evidence` |
| AMD report verification | `sev-snp-measure`, `virtee` | `snpguest verify` | `sev` crate `Verifiable` | none | `AttestationClient.verify_evidence` |
| Hardware Key Sealing | `sgx_seal_data` (`EGETKEY`) | none | `sgx_isa::Keyrequest` | none | `SealingKeyEngine` |
| RA-TLS | Gramine RA-TLS, `ra-tls` (Intel) | none | `ra-tls` crates | none | `AttestationClient.report_data_for_key` + `$std::tls` |
| Key broker / secret release | Confidential Containers KBS (Rust), Azure MAA | `azure-security-attestation` | `kbs` / `attestation-service` | Azure SDK | `SecretReleaseClient` |
| Arm CCA token | `veraison` | `veraison` bindings | `rust-cca` | none | verification only (token parse + COSE verify via `$std::crypto`) |
| Nitro attestation | `aws-nitro-enclaves-nsm-api` | `aws-nsm-interface` | `aws-nitro-enclaves-nsm-api` | none | `AttestationClient.open(5)` |

Not provided: enclave SDK/runtime (`libOS` such as Gramine/Occlum; Vetra programs run as a TD/SNP guest rather than being partitioned into trusted/untrusted halves), SGX launch-control policy administration, Arm TrustZone/OP-TEE trusted applications (different model: secure world TA, not a confidential VM; see the TrustZone note in [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md)), IBM Secure Execution / RISC-V CoVE (no stable upstream attestation format yet), homomorphic/MPC alternatives (see [`std-crypto-advanced-schemes-library.md`](../../std/crypto/std-crypto-advanced-schemes-library.md)).

---

## 10. Performance & Platform Notes

- **EPC / RMP Paging**: Keep hot enclave working sets inside hardware EPC (Intel SGX2) or pre-validated SEV-SNP private memory to avoid costly `#PF` / RMP page-validation VM-exits. EPC paging (`EWB`/`ELDU`) costs `~10-40 us` per 4 KiB page; SGX2 EDMM (`EAUG`+`EACCEPT`) is `~2-5 us` per page but each enclave `mmap` crosses the host.
- **Memory encryption overhead**: AES-XTS in the memory controller costs `~2-8%` on bandwidth-bound workloads for SEV-SNP/TDX; SNP adds RMP lookups on TLB fill (page-walk cost `+5-10%` with 4 KiB pages, mitigated by 2 MiB pages and the SNP RMP cache).
- **Simulation Mode**: When running on non-TEE CI runners (`enable_debug_mode: true`), `AttestationClient` uses a software-emulated test root key clearly marked non-production (`quote_version` debug flag and `AttestationQuote.debug = true`); `verify_evidence` accepts it only with `allow_debug`. A production build compiled with `$release` has the simulation provider removed (not merely disabled).
- **Quote throughput**: `generate_quote_async` is serialized per device: `~100-500` quotes/s on SGX QE3, `~1000/s` on SNP (`SNP_GUEST_REQUEST` is rate-limited by firmware, `~1 request/s` per VMPCK sequence number when the guest hammers it: the library batches and caches a report for `<= 1 s` only when the caller opts in, because freshness is the point of a nonce).
- **Verification caching**: collateral (TCB info, CRLs, QE identity) is cached per `fmspc`/chip-id for `max_collateral_age_s`; chain validation results are cached by leaf-cert hash, so steady-state `verify_evidence` is dominated by two ECDSA verifications (`~0.15 ms` P-256, `~0.6 ms` P-384 on a modern core).
- **Sealing throughput**: AES-256-GCM with AES-NI/PCLMULQDQ (x86-64) or ARMv8 crypto extensions (ARM64) runs at `5-12 GiB/s` per core; `derive_sealing_key` costs one `EGETKEY` (`~2 us`) or one SNP guest request (`~1 ms`), which is why `seal_checked` derives a key *per blob* but callers sealing many small items should seal a data-encryption key once and use it for the items.
- **Platforms**: SGX: Linux (`/dev/sgx_enclave`, `/dev/sgx_provision`, in-kernel driver >= 5.11) and Windows; TDX: Linux guest `>= 6.2` with `/dev/tdx_guest`; SEV-SNP: Linux guest `>= 5.19` with `/dev/sev-guest`; Nitro: Linux with `/dev/nsm`. On every other target the library returns `ERR_ENCLAVE_TEE_NOT_SUPPORTED` from `detect`/`create`.

---

## 11. Testing & Benchmark Guidance

- Mandatory test matrix: (1) `load_enclave_page` rejected after `finalize_measurement`, (2) `verify_quote` tampered `report_data` rejection, (3) `unseal_data` tampered `auth_tag` rejection, (4) `ByMeasurement` vs. `BySigner` key derivation isolation, (5) recorded real-hardware quotes (SGX v3, TDX v4, SNP report) verified offline with pinned collateral snapshots (known-answer tests), (6) flipped bit in each section of the quote (header, body, signature, cert chain) is rejected, (7) debug-mode evidence rejected under production policy, (8) nonce replay rejected.

```vetra
$test: "tampered_report_data_is_rejected" {
    $var: AttestationQuote q <- recorded_tdx_quote_v4();                    # captured from real hardware with report_data = nonce_A
    $var: AttestationPolicy pol <- test_policy_allowing(recorded_mrtd());
    $var: AttestationClient ac <- AttestationClient.new();
    $var: Result[VerificationResult, EnclaveError] r <- ac.verify_evidence(&q, &pol, Some(nonce_B())).await_blocking_in_test();
    assert(r.unwrap_err() == EnclaveError::ERR_ENCLAVE_REPORT_DATA_MISMATCH);
}

$test: "seal_unseal_roundtrip_and_tag_tamper" {
    $var: SealingKeyEngine s <- SealingKeyEngine {};
    $var: $buf[u8] msg <- $buf[u8].from("hello enclave");
    $var: (SealedDataEnvelope env, $buf[u8] ct) <- s.seal_checked(&msg, &$buf[u8].from("aad"), 0u16, 1u16).unwrap();
    assert(s.unseal_checked(&env, &ct, &$buf[u8].from("aad")).unwrap() == msg);
    $var: SealedDataEnvelope bad <- env.with_flipped_tag_bit(3);
    assert(s.unseal_checked(&bad, &ct, &$buf[u8].from("aad")).unwrap_err() == EnclaveError::ERR_ENCLAVE_SEAL_AUTH_TAG_INVALID);
}

$bench: "snp_quote_generation_latency"(iterations: 200, warmup: 5) {
    black_box(ac_snp.generate_quote_async(rd).await_blocking_in_test());
}
$bench: "seal_data_64k"(iterations: 20000, warmup: 200) {
    black_box(sealer.seal_checked(&buf64k, &aad, 0u16, 1u16));
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` (test/bench bodies only) is the shared test-only blocking wait on a `$handle[T]`; `with_flipped_tag_bit` and the `recorded_*` fixtures are test-support helpers, not library API.

- Benchmark `generate_quote` latency (ms), `verify_evidence` throughput with warm collateral cache (verifications/s), and `SealingKeyEngine.seal_checked` throughput (GiB/s) for 4 KiB, 64 KiB and 1 MiB payloads.

---

## 12. Addendum Export Declarations (`$export`)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { EnclaveError };
    $fn: { enclave_error_message, enclave_error_is_retryable }
}
```
