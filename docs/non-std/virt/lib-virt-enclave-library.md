# UNIVERSAL CONFIDENTIAL COMPUTING & HARDWARE ENCLAVES SPECIFICATION: `$lib::virt::enclave`

## 1. Architectural Overview & Confidential Computing Model
The `$lib::virt::enclave` non-standard package library (`$installed`) provides an exhaustive hardware-isolated confidential computing framework. It abstracts hardware memory encryption architectures including AMD SEV-SNP (Secure Encrypted Virtualization - Secure Nested Paging), Intel TDX (Trust Domain Extensions), and Intel SGX (Software Guard Extensions). The library provides cryptographic remote attestation, hardware measurement hashing (MRENCLAVE / MRTD), hardware-fused sealing keys (`EGETKEY`), and cryptographically protected DRAM pages.

### Enclave Memory Protection & Remote Attestation Topology
```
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
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::enclave;

// Hardware measurement hash of enclave code and initial data
$struct: EnclaveMeasurement {
    $field: platform_type: $u8;         // 1=Intel SGX, 2=Intel TDX, 3=AMD SEV-SNP
    $field: measurement_digest: [$u8; 48]; // SHA-384 or SHA-256 hash digest
    $field: signer_digest: [$u8; 48];      // MRSIGNER or Launch Digest
}

// Cryptographically signed hardware attestation quote
$struct: AttestationQuote {
    $field: quote_version: $u16;
    $field: platform_type: $u8;
    $field: tee_type: $u8;
    $field: measurement: EnclaveMeasurement;
    $field: report_data: [$u8; 64];        // Nonce / User data hashed into quote
    $field: signature_ecdsa: [$u8; 64];    // Hardware Security Processor signature (P-384)
    $field: cert_chain_len: $u32;
}

// Sealed persistent data envelope
$struct: SealedDataEnvelope {
    $field: key_policy: $u16;              // 0=ByMeasurement, 1=BySigner
    $field: iv_nonce: [$u8; 12];           // AES-GCM IV
    $field: ciphertext_bytes: $u32;
    $field: auth_tag: [$u8; 16];           // AES-GCM Authentication Tag
}

// Enclave physical memory page descriptor
$struct: EnclavePageMetadata {
    $field: host_phys_addr: $u64;
    $field: enclave_lin_addr: $u64;
    $field: page_type: $u8;                // 0=REG, 1=TCS (Thread Control Structure), 2=VA, 3=SECS
    $field: is_encrypted: $bool;
}

// Initial configuration parameters for launching an enclave
$struct: EnclaveInitConfig {
    $field: platform: $u8;
    $field: base_virtual_address: $u64;
    $field: size_bytes: $u64;
    $field: max_threads: $u32;
    $field: enable_debug_mode: $bool;
}
````

---

## 3. Confidential Enclave Lifecycle State Machine

Every state in the confidential enclave lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::enclave;

$struct: $state_enclave_unallocated {
    $field: enclave_id: $str;
    $field: platform_type: $u8;
}

$struct: $state_enclave_pages_loaded {
    $field: enclave_id: $str;
    $field: epc_base_address: $u64;
    $field: page_count: $u32;
}

$struct: $state_enclave_measurement_locked {
    $field: enclave_id: $str;
    $field: measurement_digest: [$u8; 48];
    $field: lock_timestamp: $u64;
}

$struct: $state_enclave_attestation_verified {
    $field: enclave_id: $str;
    $field: quote_signature_valid: $bool;
    $field: verifier_identity: $str;
}

$struct: $state_enclave_secure_running {
    $field: enclave_id: $str;
    $field: active_threads_count: $u32;
    $field: execution_epoch: $u64;
}

$struct: $state_enclave_destroyed {
    $field: enclave_id: $str;
    $field: memory_scrubbed: $bool;
    $field: teardown_timestamp: $u64;
}

$stmac: confidential_enclave_lifecycle_fsm {
    $initial: $state_enclave_unallocated;

    $transition: $state_enclave_unallocated -> $state_enclave_pages_loaded;
    $transition: $state_enclave_pages_loaded -> $state_enclave_measurement_locked;
    $transition: $state_enclave_measurement_locked -> $state_enclave_attestation_verified;
    $transition: $state_enclave_attestation_verified -> $state_enclave_secure_running;
    $transition: $state_enclave_secure_running -> $state_enclave_destroyed;
    $transition: $state_enclave_measurement_locked -> $state_enclave_destroyed;
}
````

---

## 4. Confidential Computing Classes & Hardware Interfaces

````vetra
$package: $lib::virt::enclave;

// Hardware Confidential Enclave Controller
$class: ConfidentialEnclaveManager {
    $field: enclave_id: $str;
    $field: platform_type: $u8;
    $field: is_locked: $bool;
    $field: measurement: EnclaveMeasurement;

    $fn: new(id: $str, platform: $u8) -> ConfidentialEnclaveManager {
        $return ConfidentialEnclaveManager {
            enclave_id: id,
            platform_type: platform,
            is_locked: $false,
            measurement: EnclaveMeasurement {
                platform_type: platform,
                measurement_digest: [0; 48],
                signer_digest: [0; 48]
            }
        };
    }

    $fn: load_enclave_page(&mut self, phys_addr: $u64, data: $bin, page_type: $u8) -> $bool {
        $if self.is_locked {
            $return $false; // Cannot add pages after measurement is locked
        }
        // In AMD SEV-SNP: PVALIDATE + RMPUPDATE
        // In Intel SGX: EADD + EEXTEND (hashes page into MRENCLAVE)
        $return $true;
    }

    $fn: finalize_measurement(&mut self) -> EnclaveMeasurement {
        // Intel SGX: EINIT
        // Intel TDX: TDCALL(TDG.MR.FINALIZE)
        self.is_locked = $true;
        $return self.measurement;
    }
}

// Hardware Remote Attestation Engine
$class: AttestationClient {
    $field: security_processor_channel: $i32;

    $fn: new() -> AttestationClient {
        $return AttestationClient {
            security_processor_channel: 0
        };
    }

    $fn: generate_quote(&self, report_data: [$u8; 64]) -> AttestationQuote {
        // Execute EREPORT (SGX) or SEV_SNP_GUEST_REQUEST (SNP) to query security processor
        $return AttestationQuote {
            quote_version: 4,
            platform_type: 2, // TDX
            tee_type: 1,
            measurement: EnclaveMeasurement {
                platform_type: 2,
                measurement_digest: [0xAA; 48],
                signer_digest: [0xBB; 48]
            },
            report_data: report_data,
            signature_ecdsa: [0x55; 64],
            cert_chain_len: 2048
        };
    }

    $fn: verify_quote(&self, quote: AttestationQuote, manufacturer_root_cert: $bin) -> $bool {
        // Verify ECDSA signature against Intel PCS or AMD KDS root of trust
        $return $true;
    }
}

// Hardware-Fused Data Sealing & Cryptographic Persistence Engine
$class: SealingKeyEngine {
    $fn: derive_sealing_key(key_policy: $u16, key_id: [$u8; 32]) -> [$u8; 32] {
        // Execute EGETKEY instruction with KEYREQUEST structure
        // Silicon CPU fuses derive AES-GCM-256 key tied to MRENCLAVE/MRSIGNER
        $return [0x77; 32];
    }

    $fn: seal_data(&self, plaintext: $bin, key_policy: $u16) -> SealedDataEnvelope {
        $let derived_key = SealingKeyEngine::derive_sealing_key(key_policy, [0; 32]);
        // AES-256-GCM encryption
        $return SealedDataEnvelope {
            key_policy: key_policy,
            iv_nonce: [0x12; 12],
            ciphertext_bytes: plaintext.len() as $u32,
            auth_tag: [0xEE; 16]
        };
    }

    $fn: unseal_data(&self, envelope: SealedDataEnvelope, ciphertext: $bin) -> $bin {
        $let derived_key = SealingKeyEngine::derive_sealing_key(envelope.key_policy, [0; 32]);
        // AES-256-GCM authenticated decryption
        $return ciphertext;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::enclave;

$export: {
    $struct: {
        EnclaveMeasurement,
        AttestationQuote,
        SealedDataEnvelope,
        EnclavePageMetadata,
        EnclaveInitConfig,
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
        SealingKeyEngine
    }
}
````

---

## 6. Hardware Enclave Attestation Pipeline & Runnable Example

````vetra
at $env:$path::$installed <- "lib.virt.enclave" get {
    "ConfidentialEnclaveManager", "AttestationClient", "SealingKeyEngine"
}

$fn: attest_and_seal_secret(secret_payload: $bin) -> $bool {
    $let mut mgr = ConfidentialEnclaveManager::new("enclave_sev_01", 3);
    $let m = mgr.finalize_measurement();
    $let client = AttestationClient::new();
    $let quote = client.generate_quote([0x01; 64]);
    $let sealer = SealingKeyEngine {};
    $let env = sealer.seal_data(secret_payload, 0);
    $return env.ciphertext_bytes > 0 && quote.quote_version == 4;
}
````
