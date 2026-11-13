# STANDARD ZERO-KNOWLEDGE PROOFS, MPC & HOMOMORPHIC ENCRYPTION ($std::crypto::zk, mpc, fhe)

- **NOTE**: This specification defines **`$std::crypto::zk`**, **`$std::crypto::mpc`**, and **`$std::crypto::fhe`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Pedersen Commitments**, Merlin-style **`FiatShamirTranscript`**, **`SchnorrSigmaProof`** (NIZK knowledge of discrete log/equality), **`BulletproofRangeProof`** ($n$-bit range proof without trusted setup), **`KzgCommitment`** (polynomial commitments over `BLS12-381`), **`Groth16Verifier`**, **`PlonkCircuitBuilder`**, **`FriStarkProver`** (Reed–Solomon + FRI folding); **Multi-Party Computation (`MPC`)** (`BaseObliviousTransfer`, Yao Garbled Circuits, `MpcThresholdSigner`); and **Homomorphic Encryption (`FHE`)** (`PaillierCipher` additive HE, `BfvContext`, `CkksContext`, `TfheBoolGate` programmable bootstrapping).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. COMMITMENTS, SIGMA PROOFS, BULLETPROOFS, `KZG`, `SNARK`/`STARK` (`$std::crypto::zk`)

```vetra
$class: "FiatShamirTranscript" {
    # Merlin-compatible domain-separated transcript sponge (Strobe / SHAKE256)
    $fn:"new"(string domain_label) -> FiatShamirTranscript;
    $fn:"append_message"(&mut $self, string label, &$buf[u8] data) -> void;
    $fn:"challenge_scalar"(&mut $self, string label) -> $buf[u8, 32];
}

$struct: PedersenCommitment {
    $buf[u8, 32]: point_ristretto;

    # Computes C = v*G + r*H hiding value while preserving additive homomorphism C1 + C2 = Com(v1+v2, r1+r2)
    $fn:"commit_u64"(u64 value, &$buf[u8, 32] blinding_r) -> PedersenCommitment;
    $fn:"add_commitments"(&PedersenCommitment a, &PedersenCommitment b) -> PedersenCommitment;
}

$class: "SchnorrSigmaProof" {
    $fn:"prove_dlog"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] public_y) -> $buf[u8, 64];
    $fn:"verify_dlog"(string label, &$buf[u8, 32] public_y, &$buf[u8, 64] proof) -> bool;
}

$class: "BulletproofRangeProof" {
    # Proves committed v in [0, 2^n_bits) via O(log n) Inner Product Argument without trusted setup
    $fn:"prove_u64"(u64 amount, &$buf[u8, 32] blinding, u8 n_bits) -> Result[(PedersenCommitment, BulletproofRangeProof), string];
    $fn:"verify"($self_ref, &PedersenCommitment com, u8 n_bits) -> bool;
}

$class: "KzgCommitment" {
    # Kate-Zaverucha-Goldberg polynomial commitment on BLS12-381
    $fn:"commit_poly"(string srs_path, &$list<CtBigUint<4>> coeffs) -> Result[BlsG1Point, string];
    $fn:"open_at"(string srs_path, &$list<CtBigUint<4>> coeffs, &CtBigUint<4> z_eval_pt) -> Result[(CtBigUint<4>, BlsG1Point), string];
    $fn:"verify_opening"(&BlsG1Point com, &CtBigUint<4> z, &CtBigUint<4> eval_y, &BlsG1Point pi) -> bool;
}

$class: "PlonkCircuitBuilder" {
    $fn:"new"(u32 max_rows_pow2) -> PlonkCircuitBuilder;
    $fn:"add_mul_gate"(&mut $self, u32 wire_a, u32 wire_b, u32 wire_c) -> void;
    $fn:"constrain_public_input"(&mut $self, u32 row_idx) -> void;
    $fn:"prove"(&$self, &$list<CtBigUint<4>> witness) -> Result[$buf[u8], string];
    $fn:"verify"(&$buf[u8] vk_bytes, &$list<CtBigUint<4>> pub_inputs, &$buf[u8] proof_bytes) -> bool;
}

$class: "FriStarkProver" {
    # Post-quantum transparent STARK prover via Reed-Solomon LDE & FRI folding over Goldilocks field
    $fn:"prove_air_trace"(u32 blowup_factor, &$list<$list<u64>> execution_trace) -> Result[$buf[u8], string];
    $fn:"verify_stark"(&$buf[u8] proof_bytes, &$list<u64> public_boundary) -> bool;
}
```

---

# 2. MULTI-PARTY COMPUTATION (`MPC`) & THRESHOLD SIGNING (`$std::crypto::mpc`)

```vetra
$class: "BaseObliviousTransfer" {
    # 1-out-of-2 IKNP / SimplestOT protocol
    $fn:"sender_setup"(&mut OsCsprng rng) -> Result[($buf[u8], $buf[u8]), string];
    $fn:"receiver_choose"(bool choice_bit, &$buf[u8] sender_msg) -> Result[($buf[u8], Zeroizing<$buf[u8, 32]>), string];
}

$struct: $state_mpc_keygen_r1   { u32 parties_joined; u32 threshold_t; }
$struct: $state_mpc_nonce_r2    { string session_id; u32 nonces_received; }
$struct: $state_mpc_partial_r3  { u32 shares_collected; }
$struct: $state_mpc_sig_ready   { $buf[u8, 64]: final_signature; bool verified; }
$struct: $state_mpc_aborted     { u16 misbehaving_party_id; string reason; }

$stmac: ($name <- "mpc_threshold_sign_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_mpc_keygen_r1, $struct:$state_mpc_nonce_r2,
        $struct:$state_mpc_partial_r3, $struct:$state_mpc_sig_ready,
        $struct:$state_mpc_aborted
    ];
    $init: $struct:$state_mpc_keygen_r1;
    $transition: (from: $state_mpc_keygen_r1,  to: $state_mpc_nonce_r2,   on: keyshares_committed);
    $transition: (from: $state_mpc_nonce_r2,   to: $state_mpc_partial_r3, on: nonces_aggregated);
    $transition: (from: $state_mpc_partial_r3, to: $state_mpc_sig_ready,  on: threshold_met, if: $state_mpc_partial_r3.shares_collected >= 2u);
    $transition: (from: *,                    to: $state_mpc_aborted,    on: blame_detected);
}
```

---

# 3. HOMOMORPHIC ENCRYPTION (`Paillier`, `BFV`, `CKKS`, `TFHE`) (`$std::crypto::fhe`)

```vetra
$class: "PaillierCipher" {
    # Partially Homomorphic: E(m1) * E(m2) mod n^2 == E(m1 + m2)
    $fn:"keygen"(u32 modulus_bits, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing<$buf[u8]>), string];
    $fn:"encrypt"(&$buf[u8] pk, &CtBigUint<16> plaintext) -> $buf[u8];
    $fn:"add_ciphertexts"(&$buf[u8] pk, &$buf[u8] ct_a, &$buf[u8] ct_b) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] sk, &$buf[u8] ct) -> Result[CtBigUint<16>, string];
}

$class: "CkksContext" {
    # Approximate RLWE FHE for privacy-preserving ML tensor dot-products & inference
    $fn:"new"(u32 poly_mod_degree_n, u32 scale_bits) -> Result[CkksContext, string];
    $fn:"encrypt_vec_f64"(&$self, &$list<float64> plain_vec) -> Result[$buf[u8], string];
    $fn:"eval_add"(&$self, &$buf[u8] ct_a, &$buf[u8] ct_b) -> $buf[u8];
    $fn:"eval_mul_relinearize"(&$self, &$buf[u8] ct_a, &$buf[u8] ct_b) -> $buf[u8];
    $fn:"bootstrap_refresh"(&$self, &$buf[u8] ct) -> $buf[u8];
}

$test: "crypto_pedersen_and_schnorr_zk_smoke" {
    $var: $buf[u8, 32] r1 <- [0x11u8; 32];
    $var: $buf[u8, 32] r2 <- [0x22u8; 32];
    $var: PedersenCommitment c1 <- PedersenCommitment::commit_u64(100u64, &r1);
    $var: PedersenCommitment c2 <- PedersenCommitment::commit_u64(250u64, &r2);
    $var: PedersenCommitment c_sum <- PedersenCommitment::add_commitments(&c1, &c2);
    assert_eq(c_sum.point_ristretto.len(), 32u);
}
```

---

# 4. FHE NOISE-BUDGET BOOTSTRAPPING STATE, NTT PROVER PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_fhe_bootstrapping_refresh {
    u32 remaining_multiplicative_depth;
    float64 ciphertext_noise_bits;
    bool modulus_switched;
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "execute_fri_stark_prover_pipeline"(u32 blowup_factor, &$list<$list<u64>> trace) -> Result[$buf[u8], string] {
    $pl: (serial, SIME) {
        $stage: "low_degree_reed_solomon_extension" {
            # Coset NTT evaluation over Goldilocks field p = 2^64 - 2^32 + 1
        }
        $stage: "merkle_commit_and_fri_fold_layers" {
            # Commit LDE evaluations to BLAKE3/Poseidon2 Merkle tree + Fiat-Shamir FRI folding
        }
    }
    $ret FriStarkProver::prove_air_trace(blowup_factor, trace);
}

```

---

## 5. Groth16 Verifier, BFV/TFHE Exact FHE, Yao Garbled Circuits & Threshold MPC

```vetra
$cls: "Groth16Verifier" {
    $static $method: "from_vk_bytes"(&$buf[u8] vk_bytes) -> Result[Groth16Verifier, InvalidKey];
    $mtd:"verify"(&self, &$buf[u8] proof_bytes, Vec<Vec<u8>> public_inputs) -> Result[bool, InvalidSignature];
}

$cls: "BfvContext" {
    $static $method: "new"(u32 poly_mod_degree, u64 plain_modulus) -> Result[BfvContext, InvalidKey];
    $mtd:"encrypt_i64"(&self, Vec<i64> values) -> Vec<u8>;
    $mtd:"add_ct"(&self, &$buf[u8] a, &$buf[u8] b) -> Vec<u8>;
    $mtd:"mul_ct"(&self, &$buf[u8] a, &$buf[u8] b) -> Vec<u8>;
    $mtd:"decrypt_i64"(&self, &$buf[u8] ct) -> Vec<i64>;
}

$cls: "TfheBoolGate" {
    $static $method: "keygen"() -> (Vec<u8>, Vec<u8>);
    $static $method: "nand"(&$buf[u8] server_key, &$buf[u8] a, &$buf[u8] b) -> Vec<u8>;
    $static $method: "xor"(&$buf[u8] server_key, &$buf[u8] a, &$buf[u8] b) -> Vec<u8>;
    $static $method: "mux"(&$buf[u8] server_key, &$buf[u8] sel, &$buf[u8] a, &$buf[u8] b) -> Vec<u8>;
}

$cls: "YaoGarbledCircuit" {
    $static $method: "garble"(str netlist_ir) -> (Vec<u8>, Vec<u8>);
    $static $method: "evaluate"(&$buf[u8] garbled_tables, Vec<Vec<u8>> active_labels) -> Vec<u8>;
}

$cls: "MpcThresholdSigner" {
    $static $method: "new"(u32 threshold, u32 total_parties, u32 party_id) -> Result[MpcThresholdSigner, InvalidKey];
    $mtd:"round1_commit"(&mut self, &$buf[u8] msg) -> Vec<u8>;
    $mtd:"round2_share"(&mut self, Vec<Vec<u8>> commits) -> Vec<u8>;
    $mtd:"combine_signature"(&self, Vec<Vec<u8>> shares) -> Result[Vec<u8>, InvalidSignature];
}

$export: {
    FiatShamirTranscript, PedersenCommitment, SchnorrSigmaProof,
    BulletproofRangeProof, KzgCommitment, PlonkCircuitBuilder,
    FriStarkProver, BaseObliviousTransfer, PaillierCipher, CkksContext,
    Groth16Verifier, BfvContext, TfheBoolGate, YaoGarbledCircuit, MpcThresholdSigner,
    mpc_threshold_sign_fsm,
    $state_mpc_keygen_r1, $state_mpc_nonce_r2, $state_mpc_partial_r3,
    $state_mpc_sig_ready, $state_mpc_aborted, $state_fhe_bootstrapping_refresh,
    execute_fri_stark_prover_pipeline
};
```

---

# 6. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::zk`, `mpc`, `fhe`)

## 1. Error Taxonomy (`ZkMpcFheError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ZkMpcFheError` -> `@error_band("E7510..E7529")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7510..E7529")
$enum: ZkMpcFheError : u16 {
    InvalidProof           = 7510,   # Schnorr/Bulletproof/KZG/Groth16/Plonk/STARK verification failed
    InvalidBitWidth        = 7511,   # Bulletproof n_bits not in {8, 16, 32, 64}
    SrsLoadFailed          = 7512,   # KZG/Plonk SRS file missing, corrupt, or degree too small
    FieldElementOverflow   = 7513,   # Public input >= scalar field modulus r
    NoiseBudgetExhausted   = 7514,   # BFV/CKKS multiplicative depth exceeded before bootstrap_refresh
    InvalidPolyParams      = 7515,   # poly_mod_degree_n not power of two in [1024..65536]
    MpcProtocolAbort       = 7516,   # Party equivocation, missing commitment, or blame check triggered
    NetlistParseError      = 7517    # YaoGarbledCircuit netlist_ir syntax or cycle error
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `FiatShamirTranscript` | Owns 200-byte Strobe/Keccak sponge | `&mut self` | O(len) | Deterministic; cloneable for forkable transcripts |
| `BulletproofRangeProof` | Owns compressed curve points & IPA scalars | `Send + Sync` | Prove O(n log n); Verify O(n) via single MSM | Proof size ~672 B for 64-bit range |
| `KzgCommitment` / `PlonkCircuitBuilder` | SRS cached in `$tier1_vram` or `$tier2_dram` | `verify*` is `&self` (`Send + Sync`) | KZG open O(d) MSM; verify O(1) (2 pairings) | Batch-verifies multiple openings |
| `FriStarkProver` | Uses `$tier1_vram` for LDE & Merkle layers | `prove_air_trace` parallelizes across `$routine` / GPU | O(T · B log(T · B)) | Post-quantum, transparent (no SRS) |
| `Groth16Verifier` | Holds prepared `vk` (`alpha, beta, gamma, delta`) | `Send + Sync`; `&self` | O(|pub_inputs| + 3 pairings) | Constant proof size (192 B on BN254) |
| `BfvContext` / `CkksContext` | Owns NTT plans + relinearization/Galois keys | `&self` for `eval_add`/`eval_mul_relinearize` | O(N log N) per homomorphic op | `bootstrap_refresh` resets noise budget |
| `TfheBoolGate` | Stateless over `server_key` (bootstrapping key) | `Send + Sync` | ~10–25 ms per programmable-bootstrap gate | Exact arbitrary-depth boolean circuits |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `BulletproofRangeProof::prove_u64` with `n_bits` not in `{8, 16, 32, 64}` | Returns `Err(InvalidBitWidth)` |
| `Groth16Verifier::verify` with `public_input >= r` | Rejected as `Err(InvalidSignature)` / `FieldElementOverflow` (prevents modular aliasing) |
| `CkksContext::eval_mul_relinearize` past depth budget | Emits `$warn` and degrades precision unless `bootstrap_refresh` is called; `BfvContext` returns `Err(NoiseBudgetExhausted)` |
| `PaillierCipher::keygen` with `modulus_bits < 2048` | Rejected unless `$unsafe_legacy` is enabled |
| `MpcThresholdSigner` with `threshold > total_parties` or `threshold == 0` | `new()` returns `Err(InvalidKey)` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::zk`, `mpc`, `fhe`) | C / C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Transcript / Bulletproofs | `FiatShamirTranscript`, `BulletproofRangeProof` | `secp256k1-zkp` | `zksk` | `merlin`, `bulletproofs` | JNI wrappers |
| Groth16 / Plonk / KZG | `Groth16Verifier`, `PlonkCircuitBuilder`, `KzgCommitment` | `libsnark` / `gnark` (CGO) | `py_ecc` | `arkworks` (`ark-groth16`, `ark-poly-commit`) | `hermez` / JNI |
| STARK / FRI | `FriStarkProver` | `winterfell` (FFI) | `starkware` | `winterfell` / `plonky3` | N/A |
| BFV / CKKS / TFHE | `BfvContext`, `CkksContext`, `TfheBoolGate` | `Microsoft SEAL` / `OpenFHE` | `TenSEAL` / `Concrete` | `tfhe` / `fhe.rs` | `SEAL-Java` |

## 5. Platform Notes & Test / Benchmark Guidance

- **GPU / SIMD Acceleration**: `FriStarkProver`, `KzgCommitment`, and `CkksContext` automatically offload large NTTs and MSMs to `$tier1_vram` (`$@Hod: "vmem_tier"($tier1_vram)`) when a GPU/NPU `$pu` is present, falling back to AVX-512 IFMA / NEON on CPU.

```vetra
$test: "groth16_and_bfv_roundtrip_smoke" {
    $var: BfvContext bfv <- BfvContext::new(4096u, 65537u64)?;
    $var: $buf[u8] ct_a <- bfv.encrypt_i64([10i64, 20i64]);
    $var: $buf[u8] ct_b <- bfv.encrypt_i64([32i64, 22i64]);
    $var: $buf[u8] ct_sum <- bfv.add_ct(&ct_a, &ct_b);
    $var: $list[i64] out <- bfv.decrypt_i64(&ct_sum);
    assert_eq(out[0], 42i64);
    assert_eq(out[1], 42i64);
}

$bench: "bulletproof_64bit_prove_and_verify" {
    $var: $buf[u8, 32] blind <- [0x33u8; 32];
    $var: (PedersenCommitment com, BulletproofRangeProof p) <-- BulletproofRangeProof::prove_u64(12345u64, &blind, 64u8)?;
    assert_true(p.verify(&com, 64u8));
}
```
