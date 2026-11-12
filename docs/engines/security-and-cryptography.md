# END-TO-END SECURITY, CRYPTOGRAPHY & HARDWARE ENCLAVES SPECIFICATION

- **NOTE**: This specification defines the complete cryptographic primitives, side-channel attack mitigations, constant-time arithmetic (`$const_time`), secure memory zeroization (`$secure_zero`), and hardware security enclave integration of **Vetra**. For the full 8-file `$std::crypto` APIs (hashes/`hashlib`/XOF/KDF/`HOTP`/`TOTP`, Fernet/AEAD/Cipher/Modes/KeyWrap, Diffie–Hellman/ECC/BLS, Post-Quantum `ML-KEM`/`ML-DSA`/`FN-DSA`/RSA/DSA/Noise/TLS 1.3, X.509/PKI/OCSP/PKCS#12/Verification, and ZK/MPC/FHE) see [`$std::crypto`](../std/crypto/std-crypto-library.md), and for Python `ssl` (`SSLContext`/`SSLSocket`/`MemoryBIO`), `pyOpenSSL`, and CA trust stores see [`$std::ssl`](../std/crypto/std-ssl-tls-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. SIDE-CHANNEL RESISTANT ARITHMETIC ($const_time)

To protect cryptographic keys, MAC authenticators, and password verifiers against timing and cache side-channel attacks, Vetra introduces the `$const_time` attribute.

## 1. Constant-Time Execution Invariant
- Functions and blocks tagged with `$const_time` enforce:
  1. **Zero Secret-Dependent Branching**: The compiler emits branchless conditional select instructions (`CMOV` on x86-64, `CSEL` on ARM64).
  2. **Zero Secret-Dependent Memory Lookups**: Disallows indexing arrays with secret data, completely eliminating cache-timing attacks (Spectre / Prime+Probe).

```vetra
$fn:"constant_time_equals"[$const_time](Arr[uint8:32] a, Arr[uint8:32] b) -> bool {
    uint8 accumulator = 0;
    for (int32 i in 0..32){
        accumulator |= (a[i] ^ b[i]);
    }
    ret (accumulator == 0);          # evaluates in identical clock cycles regardless of match
}
```

---

# 2. HARDWARE CRYPTOGRAPHIC ACCELERATION (AES-NI, SHA-NI)

Vetra natively exposes hardware instruction set extensions for high-throughput symmetric ciphers and hashing engines.

## 1. Native Hardware Crypto Intrinsics
- Lowers directly to bare-metal CPU hardware instructions without library overhead:
  - **AES Encryption/Decryption**: `AESENC`, `AESENCLAST`, `AESDEC` (x86-64) / `AESE`, `AESD` (ARM64).
  - **SHA Hashing**: `SHA256RNDS2`, `SHA256MSG1` (x86-64) / `SHA256H`, `SHA256SU0` (ARM64).

```vetra
# Hardware-accelerated AES-256-GCM block encryption
$own Arr[uint8:64] ciphertext = aes256_gcm_encrypt(plaintext <- raw_data,
                                                   key <- master_key,
                                                   nonce <- iv_nonce);
```

---

# 3. SECURE MEMORY SANITIZATION ($secure_zero, mlock)

## 1. Guaranteed Memory Zeroization ($secure_zero)
- In standard compilers, clearing a buffer before it goes out of scope (`memset(&key, 0, 32)`) is frequently eliminated by Dead Code Elimination (DCE).
- Vetra provides `$secure_zero`: Emits compiler memory barriers and non-temporal volatile stores that **cannot be optimized away**, guaranteeing that cryptographic keys and secret tokens are sanitized from `$vmem`:

```vetra
$fn:"process_private_key"() {
    $own Arr[uint8:32] private_key = derive_ephemeral_key();

    sign_transaction(private_key);

    # Guaranteed sanitization from memory
    $secure_zero(&private_key);
}
```

## 2. Pinned Non-Swappable Memory Pages (mlock)
- Protects sensitive keys from being swapped out to disk or storage-converted RAM:
  - Calls OS kernel `mlock` / `VirtualLock` directly on the designated `$vmem` page.

```vetra
$vmem_page: ($name <- "enclave_key_page"; $size <- 4KB; $mlock <- true);
```

---

# 4. HARDWARE SECURITY ENCLAVES & ISOLATED SANDBOXES

Vetra natively compiles and dispatches workloads into hardware-isolated Trusted Execution Environments (TEEs).

## 1. Hardware Enclave Targets (Intel SGX, AMD SEV, ARM TrustZone)
- Secure execution blocks are protected from untrusted operating system kernels, hypervisors, and unauthorized host processes:

```vetra
$enclave: ($name <- "secure_auth_enclave"; $target <- "intel_sgx"){
    $entry: $fn:"verify_biometric_signature"(Arr[uint8:64] sig) -> bool {
        ret cryptographic_verify(sig);
    };
}
```

## 2. Capability-Based Sandboxing (WASM / eBPF)
- Code imported from untrusted third parties can be isolated inside capability-bounded sandboxes with restricted memory access and zero I/O permissions.

---

# 5. CRYPTOGRAPHIC KEY EXCHANGE STATE MACHINE ($stmac)

Cryptographic authentication sessions and TLS handshakes are orchestrated through state machines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_uninitialized {
    $id: 0;
    $name: "UNINITIALIZED";
}

$struct: $state_authenticated {
    $id: 1;
    $name: "AUTHENTICATED";
    $session_id: uint64;
}

$struct: $state_revoked {
    $id: 2;
    $name: "REVOKED";
}

$struct: $state_enclave_attested {
    $id: 3;
    $name: "ENCLAVE_ATTESTED";
    $quote_verified: bool;
}

$struct: $state_key_rotated {
    $id: 4;
    $name: "KEY_ROTATED";
    $epoch: uint64;
}

$struct: $state_zeroized_halted {
    $id: 5;
    $name: "ZEROIZED_HALTED";
    $scrub_verified: bool;
}

# Cryptographic session state machine
$stmac: ($name <- "crypto_session_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_uninitialized;

    $transition: ($from <- &$state_uninitialized, $to <- &$state_authenticated, $guard <- (handshake_valid == true)){
        $current_state <- &$state_authenticated;
    }

    $transition: ($from <- &$state_authenticated, $to <- &$state_enclave_attested, $guard <- (tee_quote_ok == true)){
        $current_state <- &$state_enclave_attested;
    }

    $transition: ($from <- &$state_enclave_attested, $to <- &$state_key_rotated, $guard <- (rekey_epoch_due == true)){
        $current_state <- &$state_key_rotated;
    }

    $transition: ($from <- &$state_authenticated, $to <- &$state_revoked, $guard <- (key_expired == true)){
        $current_state <- &$state_revoked;
        $secure_zero(&session_key_buffer); # clean sensitive memory on revocation
    }

    $transition: ($from <- &$state_revoked, $to <- &$state_zeroized_halted, $guard <- (memory_scrubbed == true)){
        $current_state <- &$state_zeroized_halted;
    }
}
```

---

# 6. PIPELINED CRYPTOGRAPHIC VERIFICATION & HARDWARE DECORATORS (`$pl` / `$@`)

```vetra
$pl: EnclaveCryptoPipeline ($mode: $serial, $topology: $SIME, $tc: "crypto_enclave_tc") {
    $stage: QuoteVerifyStage ($routine: $nano_routine) -> bool;
    $stage: ConstantTimeMacStage ($routine: $pico_routine) -> bool;
    $stage: AeadDecryptStage ($routine: $micro_routine) -> Arr[uint8:64];
}
```


---

# 7. ASYNCHRONOUS CRYPTOGRAPHIC OFFLOADING, RING-0 `__pipeline__`, PREDICTIVE KEY STAGING & TAMPER FALLBACK

The Vetra Security & Cryptography Engine executes cryptographic ciphers, hashing, and attestation across a non-blocking asynchronous hardware offloading architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)).

## 1. Zero-Wait Asynchronous Cryptographic Offloading
- **Non-Blocking Accelerator Dispatch**: Encryption, decryption, AEAD authentication, and signature verification dispatch asynchronously to hardware security modules (HSMs, AES-NI, ARM Cryptography extensions) without halting caller threads.
- **Immediate Async Crypto Handles**: Cryptographic operations return asynchronous token handles immediately, allowing parallel computational streams to proceed in lock-free concurrency.

## 2. Ring-0 `__pipeline__` Cryptographic Waitlist Coordination
- When massive encrypted stream surges occur, pending cipher blocks awaiting accelerator execution are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from silicon crypto coprocessor queues and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor cryptographic key schedules finalize.

## 3. Asynchronous Multi-Step Lookahead Key Pre-Staging (`$spec_predict`)
- Anticipates cryptographic protocol handshakes $K$ steps in advance:
  - **Key Schedule Pre-Arming**: Derives ephemeral session keys and pre-loads them into hardware key registers before packet payloads arrive.
  - **Memory Pre-Staging in Free `$vmem`**: Allocates zero-copy decrypted destination buffers exclusively in verified-free physical RAM/SRAM.
  - **Zero-Loss Near-Miss Locality Retention**: If a TLS handshake negotiates an alternate cipher suite or rekeys, the pre-allocated buffer memory and entropy blocks are immediately repurposed with zero allocation waste.

## 4. Autonomous Crypto Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter senses hardware cryptographic queue occupancies, entropy pool depletion, and thermal limits.
- Meters bulk crypto dispatch dynamically via non-blocking token buckets, preventing coprocessor thrashing.

## 5. Catastrophic Tamper Interception & Synchronous Zeroization Fallback
- If a side-channel attack, memory integrity violation, or hardware enclave tamper is detected:
  1. The Security Engine catches the intrusion trap and halts all asynchronous cryptographic pipelines immediately.
  2. Degrades to a **deterministic synchronous emergency fallback mode**: executes an immediate, synchronous constant-time memory zeroization across all key registers and cache lines.
  3. Quarantines the affected enclave, revokes active session handles in lock-step, and safely restarts the cryptographic subsystem.

## 6. Formal Asynchronous Cryptographic State Machine (`$stmac`)

```vetra
// Explicit Structs for Each Crypto State Machine Phase (E4001 compliance)
$struct: $state_acrypto_idle {
    $field: timestamp: u64
}

$struct: $state_acrypto_waitlisted {
    $field: operation_id: u64,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32
}

$struct: $state_acrypto_lookahead_prearmed {
    $field: operation_id: u64,
    $field: key_schedule_id: u32
}

$struct: $state_acrypto_rate_throttled {
    $field: coprocessor_utilization: f32,
    $field: entropy_tokens: u32
}

$struct: $state_acrypto_async_encrypting {
    $field: operation_id: u64,
    $field: stream_id: u32
}

$struct: $state_acrypto_near_miss_reused {
    $field: operation_id: u64,
    $field: reused_entropy_bytes: u32
}

$struct: $state_acrypto_catastrophic_tamper_fault {
    $field: tamper_code: u32,
    $field: enclave_id: u32
}

$struct: $state_acrypto_sync_zeroization_fallback {
    $field: zeroized_bytes: u64,
    $field: lock_step_active: bool
}

$stmac: AsyncCryptoEngineFSM {
    $states: [
        $state_acrypto_idle,
        $state_acrypto_waitlisted,
        $state_acrypto_lookahead_prearmed,
        $state_acrypto_rate_throttled,
        $state_acrypto_async_encrypting,
        $state_acrypto_near_miss_reused,
        $state_acrypto_catastrophic_tamper_fault,
        $state_acrypto_sync_zeroization_fallback
    ]

    $transition: ($state_acrypto_idle -> $state_acrypto_waitlisted) on "crypto_surge"
    $transition: ($state_acrypto_waitlisted -> $state_acrypto_lookahead_prearmed) on "lookahead_prearm"
    $transition: ($state_acrypto_lookahead_prearmed -> $state_acrypto_rate_throttled) on "coprocessor_saturated"
    $transition: ($state_acrypto_lookahead_prearmed -> $state_acrypto_async_encrypting) on "tokens_available"
    $transition: ($state_acrypto_rate_throttled -> $state_acrypto_async_encrypting) on "coprocessor_ready"
    $transition: ($state_acrypto_async_encrypting -> $state_acrypto_near_miss_reused) on "cipher_suite_negotiated_adjacent"
    $transition: ($state_acrypto_near_miss_reused -> $state_acrypto_async_encrypting) on "adjacent_key_reused"
    $transition: ($state_acrypto_async_encrypting -> $state_acrypto_catastrophic_tamper_fault) on "tamper_detected"
    $transition: ($state_acrypto_catastrophic_tamper_fault -> $state_acrypto_sync_zeroization_fallback) on "engage_sync_zeroization"
    $transition: ($state_acrypto_sync_zeroization_fallback -> $state_acrypto_idle) on "zeroization_complete_isolated"
}
```
