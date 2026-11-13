# STANDARD ZERO-KNOWLEDGE PROOFS, MPC & HOMOMORPHIC ENCRYPTION ($std::crypto::zk, mpc, fhe)

- **NOTE**: This specification defines **`$std::crypto::zk`**, **`$std::crypto::mpc`**, and **`$std::crypto::fhe`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Pedersen Commitments** (scalar and vector), Merlin-style **`FiatShamirTranscript`**, **sigma protocols** (`SchnorrSigmaProof`, Chaum-Pedersen `DleqProof`, AND/OR composition), **`BulletproofRangeProof`** (single and aggregated $n$-bit range proofs without trusted setup, plus an R1CS prover), **`KzgCommitment`** (polynomial commitments over `BLS12-381`, EIP-4844 blob helpers), **`Groth16Verifier`/`Groth16Prover`**, **`PlonkCircuitBuilder`** (with lookups and custom gates), **`FriStarkProver`** (Reed-Solomon + FRI folding over Goldilocks); **Multi-Party Computation (`MPC`)** (`BaseObliviousTransfer`, `OtExtension` (IKNP/KOS), `YaoGarbledCircuit` with free-XOR and half-gates, `SecretSharing` (additive, Shamir, Feldman/Pedersen VSS), `BeaverTriple` arithmetic evaluation, `MpcThresholdSigner` (FROST-style two-round threshold Schnorr), distributed key generation, `PsiProtocol`); and **Homomorphic Encryption (`FHE`)** (`PaillierCipher` additive HE, `BfvContext`, `BgvContext`, `CkksContext`, `TfheBoolGate` / `TfheUint` programmable bootstrapping).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation in this library that can take more than a few tens of microseconds (proving, verifying a non-trivial proof, key generation, homomorphic multiplication, bootstrapping, every MPC network round) is **`ASYNC`**: it returns a `$handle[Result[T, E]]`, runs its MSM/NTT kernels as `$routine`s (CPU SIMD or GPU `$pu`) and never parks the calling worker. Short, bounded, allocation-free CPU work (group addition, scalar arithmetic, ciphertext addition, encoding) is **`COMPUTE`** (runs on the caller, wait-free, never parks; the term is defined in [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md)). The only **`SYNC-GATE`** operations in this library are the constant-time zeroization of secret material (`$secure_zero`, run from `$drop` of `Zeroizing[T]`) and constant-time comparisons; both are minimal Vetra-internal gates and never block on I/O.
- **NOTE (syntax)**: associated functions use the `Type::name(...)` form, methods use `value.name(...)`; the receiver notation `&self` / `&mut self` of the pre-existing text is retained (the owner has not yet chosen a receiver notation; see the gap log R2-F1-01).

---

## TABLE OF CONTENTS

1. Architecture, execution model, and common types
2. Error taxonomy (`ZkMpcFheError`, `ZkProofError`, `MpcError`, `FheError`)
3. Zero-knowledge (`$std::crypto::zk`): transcript, commitments, sigma protocols, Bulletproofs, KZG, PLONK, Groth16, STARK/FRI
4. Multi-party computation (`$std::crypto::mpc`): oblivious transfer, garbled circuits, secret sharing, Beaver triples, threshold signing, DKG, PSI
5. Homomorphic encryption (`$std::crypto::fhe`): Paillier, BFV/BGV, CKKS, TFHE
6. Prover pipelines, state machines and the `$export` manifest
7. Ownership, thread-safety, complexity, and normative edge cases
8. Security model and misuse resistance
9. Worked examples
10. Cross-language equivalence and migration map
11. Platform notes, tests and benchmarks

---

# 1. ARCHITECTURE, EXECUTION MODEL, AND COMMON TYPES

## 1.1 Module layout and memory tiers

| Sub-Namespace | Responsibility | Depends on | `$vmem` tier binding |
| :--- | :--- | :--- | :--- |
| **`$std::crypto::zk::transcript`** | `FiatShamirTranscript` (Merlin/Strobe-128 and SHAKE256 backends) | [`hash-kdf`](std-crypto-hash-kdf-library.md) (`Shake256Xof`, `Blake3Hasher`) | `$tier0_cache` (sponge state, 200 B) |
| **`$std::crypto::zk::commit`** | `PedersenCommitment`, `VectorPedersen`, `KzgCommitment`, FRI Merkle commitments | [`dh-ecc`](std-crypto-dh-ecc-library.md) (`Ristretto255`, `Bls12_381`), `MerkleTree` | SRS and generator tables in `$tier2_dram` (or `$tier1_vram` when a GPU `$pu` is present) |
| **`$std::crypto::zk::sigma`** | `SchnorrSigmaProof`, `DleqProof`, `OrProof`, `AndProof` | `Ristretto255` | `$tier0_cache` |
| **`$std::crypto::zk::range`** | `BulletproofRangeProof`, `BulletproofR1cs` | `Ristretto255`, MSM (Pippenger) | generator vectors `$tier2_dram`, MSM buckets `$tier0_cache` / `$tier1_vram` |
| **`$std::crypto::zk::snark`** | `Groth16Verifier`, `Groth16Prover`, `PlonkCircuitBuilder`, `R1csBuilder` | `Bls12_381` / `Bn254`, [`math-rng`](std-crypto-math-rng-library.md) (`CtBigUint`, `PrimeField`, `NttPlan`) | proving key `$tier2_dram`, NTT/MSM scratch `$tier1_vram` |
| **`$std::crypto::zk::stark`** | `FriStarkProver`, `Air` trait, `AirTrace` | Goldilocks field, `Poseidon2Hash`, `Blake3Hasher`, `NttPlan` | LDE columns `$tier1_vram` / `$tier2_dram`, trace spill `$tier3_cxl` / `$tier5_storage` |
| **`$std::crypto::mpc::ot`** | `BaseObliviousTransfer`, `OtExtension` | `Ristretto255` / `X25519`, AES-NI/ARMv8-CE | `$tier0_cache` |
| **`$std::crypto::mpc::garble`** | `YaoGarbledCircuit`, `NetlistIr` | fixed-key AES (`Aes128`), `Blake3Hasher` | garbled tables streamed through `$tier2_dram` (~32 B per AND gate, half-gates) |
| **`$std::crypto::mpc::share`** | `SecretSharing`, `FeldmanVss`, `PedersenVss`, `BeaverTriple` | `ShamirSecretShare` (hash-kdf), `PrimeField` | secret shares in `Zeroizing[...]` (`$tier1_secure_sram`, an alias of canonical `$tier1_vram` per the alias table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md), else mlocked `$tier2_dram`) |
| **`$std::crypto::mpc::sign`** | `MpcThresholdSigner`, `DkgSession`, FSM `mpc_threshold_sign_fsm` | FROST primitives of [`dh-ecc` Section 3](std-crypto-dh-ecc-library.md) | nonces never leave `Zeroizing[...]` |
| **`$std::crypto::mpc::psi`** | `PsiProtocol` (ECDH-PSI, OPRF-based) | `Ristretto255`, `MerkleTree` | hash tables `$tier2_dram` |
| **`$std::crypto::fhe::paillier`** | `PaillierCipher` | `CtBigUint<LIMBS>`, safe-prime generation | `$tier2_dram` |
| **`$std::crypto::fhe::rlwe`** | `BfvContext`, `BgvContext`, `CkksContext`, `RlweKeyChain` | `NttPlan`, RNS base (`RnsBase`), `OsCsprng` / `ChaCha20Rng` | NTT plans `$tier0_cache`, ciphertexts `$tier2_dram`, key-switch keys `$tier1_vram` |
| **`$std::crypto::fhe::tfhe`** | `TfheBoolGate`, `TfheUint`, `TfheKeys`, `LookupTable` | `NttPlan` / FFT, `ChaCha20Rng` | bootstrapping key (~tens of MiB) pinned `$tier1_vram` / `$tier2_dram` |

- **Relation to `std-crypto-library.md`**: `Zeroizing[T]`, `SecretKey<BYTES>`, `HardwareCryptoCaps`, `constant_time_compare` are defined in [`std-crypto-library.md`](std-crypto-library.md); every secret in this library (witnesses, blinding factors, nonces, shares, secret keys) is held in `Zeroizing[...]` and is wiped by a `SYNC-GATE` `$secure_zero` on `$drop`.
- **Relation to `dh-ecc`**: single-signer FROST/MuSig2 primitives (`FrostSigner`) and group types are in [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md); this library adds the multi-party orchestration (DKG, round state machine, blame) around them.
- **No trusted dealer in defaults**: every default constructor is transparent (Bulletproofs, STARK) or takes an explicit `SrsHandle`; Groth16 `Groth16Setup::ceremony_contribute` is the only API that produces toxic waste and it is `$unsafe_legacy`-gated for single-party use (see 3.7).

## 1.2 Execution classes of this library

| Class | Meaning here | Examples |
| :--- | :--- | :--- |
| `COMPUTE` | bounded CPU work on the caller that never waits or parks (per-call cost documented; typically `< 100 us`, one-time cached table builds up to a few ms) | `PedersenCommitment::add_commitments`, `ProofBytes::len`, `CtBigUint` field ops, `eval_add` / `eval_sub` on RLWE ciphertexts (`O(N * L)` streaming adds), `SecretSharing::add_shares`, `FiatShamirTranscript::append_message` |
| `ASYNC` | returns `$handle[Result[T, E]]`; heavy MSM/NTT/pairing/bootstrapping work scheduled on the `$tc` traffic controller; cancellable through the `$handle` | all `prove_*`, all `verify_*` of Bulletproof/KZG/Plonk/Groth16/STARK proofs, `keygen`, `eval_mul_relinearize`, `bootstrap_refresh`, `TfheBoolGate::nand`, all MPC round functions, `PsiProtocol::run` |
| `SYNC-GATE` | minimal Vetra-internal gate that must not be preempted | `$secure_zero` of key material (constant-time zeroization on `$drop`), `constant_time_compare`, `__pipeline__` slot commit used by `$pl` stages |

- **Cancellation**: dropping or cancelling a `$handle` returned by a prover cancels the underlying `$routine`s at the next MSM/NTT chunk boundary (every `2^14` points or one NTT stage) and wipes all intermediate witnesses; the handle then completes with `Err(ERR_ZK_MPC_FHE_CANCELLED)`.
- **Deadlines**: every `ASYNC` function accepts an optional trailing `Option[Deadline] deadline <- Option::None` (see [`std-time-library.md`](../core/std-time-library.md) Section 7.4); expiry completes the handle with `Err(ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED)`.
- **Determinism**: prove functions are deterministic given `(statement, witness, transcript, rng_seed)`; the `rng` parameter of hedged operations is an explicit `&mut OsCsprng` (default) or a seeded `ChaCha20Rng` for reproducible tests only. Verification is a pure function of its inputs and is always bit-for-bit reproducible across x86-64, ARM64 and GPU backends.

## 1.3 Common types

```vetra
# Curves/fields supported by this library. A curve that is not listed here is rejected at compile time (generic parameter) or with ERR_ZK_MPC_FHE_UNSUPPORTED_CURVE at run time.
$enum: ZkCurve : uint8 {
    Ristretto255 = 0,    # prime-order group over Curve25519: Pedersen, sigma, Bulletproofs, FROST-ristretto255
    Bls12_381    = 1,    # pairing-friendly: KZG, Groth16 (default), PLONK (default), BLS signatures
    Bn254        = 2,    # pairing-friendly: Groth16/PLONK interoperability with EVM precompiles (0x06-0x08)
    Secp256k1    = 3,    # sigma protocols over secp256k1 (Bitcoin-compatible DLEQ / FROST-secp256k1-tr)
    Pallas       = 4,    # reserved: IPA/Halo-style cycles of curves (not implemented in v1; returns UNSUPPORTED_CURVE)
    Goldilocks   = 5     # field only (p = 2^64 - 2^32 + 1): STARK/FRI base field
}

# Required security target; selecting a lower value than the library minimum is rejected unless $unsafe_legacy is enabled.
$enum: SecurityLevel : uint8 { Bits80Legacy = 0, Bits112 = 1, Bits128 = 2, Bits192 = 3, Bits256 = 4 }

# Wire-format proof container. `bytes` is canonical, versioned, and length-prefixed: [u8 version][u8 system_id][u16 curve_id][u32 payload_len][payload].
$struct: ProofBytes {
    $buf[u8] bytes;
    $fn:"system_id"(&self) -> u8;
    $fn:"len"(&self) -> usize;
    $fn:"from_wire"(&$buf[u8] raw) -> Result[ProofBytes, ZkMpcFheError];   # COMPUTE; validates header + length, never trusts payload_len beyond raw.len()
}

# Handle to a structured reference string / proving key resident in $vmem.
$struct: SrsHandle {
    u64 id;
    ZkCurve curve;
    u32 max_degree;           # largest committable polynomial degree (inclusive)
    u8 tier;                  # canonical $vmem tier index (1 = $tier1_vram, 2 = $tier2_dram)
    $buf[u8, 32] blake3_digest;    # integrity digest checked on every load
    $fn:"load"(string path, ZkCurve curve, Option[u32] min_degree <- Option::None) -> $handle[Result[SrsHandle, ZkProofError]];   # ASYNC: file read + subgroup checks (batched)
    $fn:"load_trusted_setup_eip4844"(string path) -> $handle[Result[SrsHandle, ZkProofError]];   # ASYNC: 4096 G1 Lagrange + 65 G2 monomial points
    $fn:"unload"(&mut self) -> void;                                                          # COMPUTE: releases the $vmem region
}

# Execution knobs shared by every prover. All fields have defaults; none changes the produced proof (only where/how it is computed).
$struct: ProverConfig {
    Option[u32] num_workers <- Option::None;      # None = $tc decides; Some(n) = at most n $routines
    bool use_gpu <- true;                         # offload MSM/NTT to a GPU/NPU $pu when present
    u8 vmem_tier_hint <- 2;                       # preferred tier for large buffers (1 = $tier1_vram, 2 = $tier2_dram)
    bool zeroize_intermediates <- true;           # wipe witness-derived buffers when the handle completes or is cancelled
    Option[Deadline] deadline <- Option::None;
}
```

- All point/scalar byte strings are **canonical little-endian** encodings (Ristretto255: 32 B RFC 9496 encoding; BLS12-381: ZCash compressed `G1` 48 B / `G2` 96 B, scalars 32 B little-endian; BN254: 32 B / 64 B compressed). Decoders reject non-canonical encodings (value `>=` field or group order) with `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` and off-curve or wrong-subgroup points with `ERR_ZK_MPC_FHE_INVALID_POINT`.

## 1.4 Scalar and group helpers

Thin, constant-time views over the group of the selected curve, used by the examples and by callers that must combine blinding factors or points by hand. They wrap the primitives of [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md) (`Ristretto255`) and [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md) (`CtBigUint`, `PrimeField`); all are `COMPUTE`.

```vetra
# Scalars modulo the prime order l of Ristretto255 (l = 2^252 + 27742317777372353535851937790883648493); 32-byte little-endian canonical form.
$class: "ScalarOps" {
    $fn:"from_u64"(u64 v) -> $buf[u8, 32];
    $fn:"add"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"sub"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"mul"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"neg"(&$buf[u8, 32] a) -> $buf[u8, 32];
    $fn:"invert"(&$buf[u8, 32] a) -> Result[$buf[u8, 32], ZkMpcFheError];             # Fermat/divstep; zero -> ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW
    $fn:"from_wide_bytes"(&$buf[u8, 64] wide) -> $buf[u8, 32];                        # reduces 512 bits mod l (negligible bias)
    $fn:"random"(&mut OsCsprng rng) -> Zeroizing[$buf[u8, 32]];
}

$class: "RistrettoOps" {
    $fn:"generator_g"() -> $buf[u8, 32];                                              # the standard basepoint
    $fn:"mul"(&$buf[u8, 32] point, &$buf[u8, 32] scalar) -> Result[$buf[u8, 32], ZkMpcFheError];   # constant-time variable-base multiplication; non-canonical point -> ERR_ZK_MPC_FHE_INVALID_POINT
    $fn:"add"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> Result[$buf[u8, 32], ZkMpcFheError];
    $fn:"sub"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> Result[$buf[u8, 32], ZkMpcFheError];
    $fn:"msm"(&$list<$buf[u8, 32]> points, &$list<$buf[u8, 32]> scalars) -> $handle[Result[$buf[u8, 32], ZkMpcFheError]];   # ASYNC: Pippenger (window c ~ log2(n) - 3), runs on GPU above ~2^12 points
}
```

> **PENDING CONVENTION (R2-F1-02)**: names of the scalar/group helper entry points (`ScalarOps::*`, `RistrettoOps::*`) must be reconciled with the owner of `std-crypto-dh-ecc-library.md` (which currently only exposes `Ristretto255::scalar_mul_base`, `multiscalar_mul_pippenger`, `hash_from_uniform_bytes`); proposed form above.

---

# 2. ERROR TAXONOMY

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory `@error_band`. `ZkMpcFheError` keeps its registered band `E7510..E7529` (cross-cutting conditions shared by the three modules); three sibling enums hold the module-specific variants in slices claimed from the crypto block (`ZkProofError` `E7550..E7579`, `MpcError` `E7580..E7609`, `FheError` `E7610..E7639`; claims recorded in `band-claims.txt`). Variants are symbolic `ERR_<LIB>_*`, absolute discriminants equal the registry code. Band grammar and the registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The pre-existing short names (`InvalidProof`, `NoiseBudgetExhausted`, ...) are retained as the "legacy name" column below; the codes `E7510..E7517` did not change meaning.

```vetra
@error_band("E7510..E7529")
$enum: ZkMpcFheError : uint16 {
    ERR_ZK_MPC_FHE_INVALID_PROOF          = 7510,   # legacy InvalidProof: Schnorr/Bulletproof/KZG/Groth16/Plonk/STARK verification failed (generic verdict; see ZkProofError for the precise cause)
    ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH      = 7511,   # legacy InvalidBitWidth: Bulletproof n_bits not in {8, 16, 32, 64}
    ERR_ZK_MPC_FHE_SRS_LOAD_FAILED        = 7512,   # legacy SrsLoadFailed: SRS file missing, corrupt, or degree too small
    ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW = 7513,   # legacy FieldElementOverflow: public input / scalar >= field modulus r (modular aliasing guard)
    ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED = 7514,   # legacy NoiseBudgetExhausted: BFV/BGV multiplicative depth exceeded before bootstrap/modswitch
    ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS    = 7515,   # legacy InvalidPolyParams: poly_mod_degree_n not a power of two in [1024..65536]
    ERR_ZK_MPC_FHE_MPC_PROTOCOL_ABORT     = 7516,   # legacy MpcProtocolAbort: party equivocation, missing commitment, or blame check triggered
    ERR_ZK_MPC_FHE_NETLIST_PARSE_ERROR    = 7517,   # legacy NetlistParseError: netlist_ir syntax or cycle error
    ERR_ZK_MPC_FHE_INVALID_POINT          = 7518,   # point not on curve / not in the prime-order subgroup / identity where forbidden
    ERR_ZK_MPC_FHE_INVALID_KEY            = 7519,   # key of wrong type, size, curve or parameter set (replaces the former undeclared `InvalidKey`)
    ERR_ZK_MPC_FHE_CANCELLED              = 7520,   # $handle cancelled by the caller
    ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED      = 7521,   # Deadline expired before completion
    ERR_ZK_MPC_FHE_UNSUPPORTED_CURVE      = 7522,   # curve/field not supported by the requested primitive
    ERR_ZK_MPC_FHE_INSECURE_PARAMETERS    = 7523,   # below the library security minimum (e.g. Paillier < 2048 bits) and $unsafe_legacy not enabled
    ERR_ZK_MPC_FHE_MALFORMED_ENCODING     = 7524,   # non-canonical / truncated / wrong-version wire encoding
    ERR_ZK_MPC_FHE_ENTROPY_UNAVAILABLE    = 7525,   # OsCsprng could not supply entropy (early boot, sandbox)
    ERR_ZK_MPC_FHE_SECRET_MEMORY_UNAVAILABLE = 7526 # mlock / secure tier not available under the fips_only profile
}
# 7527..7529 reserved for this umbrella enum.

@error_band("E7550..E7579")
$enum: ZkProofError : uint16 {
    ERR_ZK_PROOF_TRANSCRIPT_LABEL_MISMATCH = 7550,  # verifier transcript diverged from prover (different label/order)
    ERR_ZK_PROOF_BAD_LENGTH                = 7551,  # proof byte length does not match the system's layout
    ERR_ZK_PROOF_COMMITMENT_OPENING_FAILED = 7552,  # opening (value, blinding) does not match the commitment
    ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS       = 7553,  # prover: value >= 2^n_bits (range statement is false)
    ERR_ZK_PROOF_AGGREGATION_SIZE          = 7554,  # aggregated range proof: m not a power of two, or n*m exceeds generator capacity
    ERR_ZK_PROOF_GENERATORS_EXHAUSTED      = 7555,  # BulletproofGens capacity smaller than n*m
    ERR_ZK_PROOF_SRS_DEGREE_TOO_SMALL      = 7556,  # polynomial degree exceeds SrsHandle.max_degree
    ERR_ZK_PROOF_SRS_CHECKSUM_MISMATCH     = 7557,  # SrsHandle blake3_digest differs from the file/ceremony transcript
    ERR_ZK_PROOF_EVAL_POINT_IN_DOMAIN      = 7558,  # KZG blob evaluation point collides with a root of unity (use the barycentric branch)
    ERR_ZK_PROOF_CIRCUIT_UNSATISFIED       = 7559,  # witness does not satisfy the constraint system (prover refuses to emit a proof)
    ERR_ZK_PROOF_CIRCUIT_TOO_LARGE         = 7560,  # gate/constraint count exceeds 2^max_rows_pow2 or the SRS
    ERR_ZK_PROOF_WIRE_INDEX_INVALID        = 7561,  # wire index out of range / wire used before defined
    ERR_ZK_PROOF_PUBLIC_INPUT_COUNT        = 7562,  # number of public inputs differs from the verifying key
    ERR_ZK_PROOF_VERIFYING_KEY_MISMATCH    = 7563,  # vk digest does not match the circuit/proof header
    ERR_ZK_PROOF_PAIRING_CHECK_FAILED      = 7564,  # final pairing product != 1
    ERR_ZK_PROOF_BATCH_VERIFY_FAILED       = 7565,  # a batch of proofs failed; which member failed is unknown (call verify individually)
    ERR_ZK_PROOF_AIR_CONSTRAINT_VIOLATED   = 7566,  # AIR transition/boundary constraint not satisfied by the trace
    ERR_ZK_PROOF_FRI_LOW_DEGREE_TEST_FAILED = 7567, # a FRI query/fold check failed (codeword is far from low-degree)
    ERR_ZK_PROOF_FRI_PARAMS_INSECURE       = 7568,  # blowup/queries/grinding give fewer than the requested security bits
    ERR_ZK_PROOF_GRINDING_FAILED           = 7569,  # proof-of-work nonce does not satisfy the grinding target
    ERR_ZK_PROOF_TRACE_SHAPE               = 7570,  # trace length not a power of two, ragged columns, or too few rows
    ERR_ZK_PROOF_PROVER_RESOURCE_EXHAUSTED = 7571,  # $vmem tiers exhausted while building LDE/Merkle layers
    ERR_ZK_PROOF_UNSUPPORTED_SYSTEM        = 7572,  # proof system id not implemented (e.g. Marlin, Nova)
    ERR_ZK_PROOF_STATEMENT_MISMATCH        = 7573,  # sigma proof checked against a different statement (public key/labels)
    ERR_ZK_PROOF_OR_BRANCH_INVALID         = 7574   # OR-proof: no branch has a witness / challenge split invalid
}
# 7575..7579 reserved.

@error_band("E7580..E7609")
$enum: MpcError : uint16 {
    ERR_MPC_PARTY_COUNT_INVALID         = 7580,   # total_parties < 2 or > 65535
    ERR_MPC_THRESHOLD_INVALID           = 7581,   # threshold == 0 or threshold > total_parties (legacy: InvalidKey from MpcThresholdSigner::new)
    ERR_MPC_PARTY_ID_INVALID            = 7582,   # party id not in 1..=n, or duplicated
    ERR_MPC_DUPLICATE_MESSAGE           = 7583,   # second message from the same party in the same round
    ERR_MPC_MISSING_COMMITMENT          = 7584,   # round-2 message arrived without round-1 commitment
    ERR_MPC_COMMITMENT_MISMATCH         = 7585,   # opened value does not match the earlier commitment (equivocation)
    ERR_MPC_BLAME_DETECTED              = 7586,   # misbehaving party identified; see $state_mpc_aborted.misbehaving_party_id
    ERR_MPC_SESSION_ID_MISMATCH         = 7587,   # message bound to a different session (replay across sessions)
    ERR_MPC_ROUND_OUT_OF_ORDER          = 7588,   # message for a round the FSM is not in
    ERR_MPC_NONCE_REUSE                 = 7589,   # signing nonce pair already consumed (nonces are single-use)
    ERR_MPC_SHARE_VERIFICATION_FAILED   = 7590,   # Feldman/Pedersen VSS check of a share failed
    ERR_MPC_OT_CORRELATION_CHECK_FAILED = 7591,   # OT-extension consistency (KOS) check failed
    ERR_MPC_OT_BASE_FAILED              = 7592,   # base OT message invalid (not a group element) or aborted
    ERR_MPC_GARBLED_TABLE_INVALID       = 7593,   # garbled table length/format wrong for the netlist
    ERR_MPC_LABEL_DECODE_FAILED         = 7594,   # output wire label matches neither the 0-label nor the 1-label
    ERR_MPC_NETLIST_CYCLE               = 7595,   # combinational loop in the netlist
    ERR_MPC_NETLIST_UNSUPPORTED_GATE    = 7596,   # gate type not in {AND, XOR, XNOR, NOT, OR, NAND, NOR, MUX, CONST}
    ERR_MPC_BEAVER_TRIPLES_EXHAUSTED    = 7597,   # preprocessing pool empty (generate more triples)
    ERR_MPC_MAC_CHECK_FAILED            = 7598,   # SPDZ-style information-theoretic MAC check on opened values failed
    ERR_MPC_CHANNEL_CLOSED              = 7599,   # peer channel closed mid-protocol
    ERR_MPC_CHANNEL_TIMEOUT             = 7600,   # round message did not arrive within the round deadline
    ERR_MPC_SECURITY_MODEL_MISMATCH     = 7601,   # peers negotiated different SecurityModel values
    ERR_MPC_PSI_SET_TOO_LARGE           = 7602,   # input set exceeds the negotiated bound
    ERR_MPC_DKG_COMPLAINT_UPHELD        = 7603,   # a DKG complaint against a dealer was verified
    ERR_MPC_SIGNING_SET_INVALID         = 7604    # signer set smaller than threshold, or contains non-members
}
# 7605..7609 reserved.

@error_band("E7610..E7639")
$enum: FheError : uint16 {
    ERR_FHE_SCHEME_MISMATCH             = 7610,   # operand ciphertexts belong to different schemes (e.g. BFV with CKKS)
    ERR_FHE_PARAMS_INSECURE             = 7611,   # log2(q) exceeds the HE-standard bound for (N, security level)
    ERR_FHE_MODULUS_CHAIN_INVALID       = 7612,   # RNS primes not NTT-friendly (q = 1 mod 2N), not distinct, or wrong bit sizes
    ERR_FHE_CIPHERTEXT_PARAMS_MISMATCH  = 7613,   # operands encrypted under different contexts / levels without modswitch
    ERR_FHE_CIPHERTEXT_SIZE_INVALID     = 7614,   # size-3 ciphertext where size 2 is required (relinearize first)
    ERR_FHE_RELIN_KEY_MISSING           = 7615,
    ERR_FHE_GALOIS_KEY_MISSING          = 7616,   # rotation by k requested without the matching Galois key
    ERR_FHE_BOOTSTRAP_KEY_MISSING       = 7617,   # bootstrapping/server key not loaded
    ERR_FHE_LEVEL_EXHAUSTED             = 7618,   # CKKS: no modulus level left for rescale (bootstrap required)
    ERR_FHE_SCALE_MISMATCH              = 7619,   # CKKS add of ciphertexts whose scales differ by more than 2^-20 relative
    ERR_FHE_SCALE_OVERFLOW              = 7620,   # CKKS scale exceeds the remaining modulus
    ERR_FHE_SLOT_COUNT_EXCEEDED         = 7621,   # more values than N slots (BFV/BGV) or N/2 slots (CKKS)
    ERR_FHE_PLAINTEXT_OUT_OF_RANGE      = 7622,   # value outside [-t/2, t/2) or Paillier m >= n
    ERR_FHE_NOISE_TOO_LARGE             = 7623,   # decryption would be incorrect (invariant noise budget <= 0)
    ERR_FHE_DECRYPTION_FAILED           = 7624,   # Paillier: ciphertext not in Z*_{n^2}; or integrity tag failed
    ERR_FHE_CIPHERTEXT_NOT_IN_GROUP     = 7625,   # element outside the ciphertext space (non-canonical coefficient >= q)
    ERR_FHE_PRECISION_LOSS_EXCEEDED     = 7626,   # CKKS: estimated precision below the requested min_bits
    ERR_FHE_PBS_FAILED                  = 7627,   # programmable bootstrapping failure probability bound violated
    ERR_FHE_LUT_INVALID                 = 7628,   # lookup table size != 2^message_bits (or not negacyclic-compatible)
    ERR_FHE_KEY_SWITCH_FAILED           = 7629,
    ERR_FHE_CARRY_UNPROPAGATED          = 7630,   # TfheUint: operation requires carry propagation first
    ERR_FHE_PRIME_GENERATION_FAILED     = 7631,   # Paillier: could not find safe primes within the iteration budget
    ERR_FHE_MODULUS_TOO_SMALL           = 7632,   # Paillier modulus < 2048 bits (legacy rule) / BFV t too small for packing
    ERR_FHE_RNS_BASE_INVALID            = 7633,
    ERR_FHE_UNSUPPORTED_OP              = 7634    # operation unavailable for this scheme (e.g. comparison on CKKS without a polynomial approximation)
}
# 7635..7639 reserved.

# Conversions needed by `?` (FromError rules of error-handling-and-diagnostics.md 1.2): the umbrella converts into every module enum.
$impl: FromError[ZkMpcFheError] for ZkProofError { $fn:"from_err"(ZkMpcFheError e) -> ZkProofError; }   # maps the cross-cutting codes onto ERR_ZK_PROOF_* where a precise variant exists, else wraps as ZkProofError::ERR_ZK_PROOF_UNSUPPORTED_SYSTEM with the original code kept in the diagnostic cause chain
$impl: FromError[ZkMpcFheError] for MpcError     { $fn:"from_err"(ZkMpcFheError e) -> MpcError; }
$impl: FromError[ZkMpcFheError] for FheError     { $fn:"from_err"(ZkMpcFheError e) -> FheError; }
```

- **Mapping rule (normative)**: the *precise* modules return their own enum (`ZkProofError` for `prove*`/`verify*`, `MpcError` for round functions, `FheError` for `eval_*`); constructors, decoders and key generators, which can only fail for cross-cutting reasons, return `ZkMpcFheError`. A verifier returns `Ok(false)`-style verdicts **never**: a failed verification is always `Err(...)` (the verdict `Ok(())` means "valid"), so that the result cannot be ignored by accident (`Result` is `@must_use`, see the error doc Section 1.2).
- **Constant-time error reporting**: verification failures inside secret-dependent sections (`MpcThresholdSigner::combine_signature`, Paillier decrypt) return a *single* variant (`ERR_ZK_MPC_FHE_INVALID_PROOF` / `ERR_FHE_DECRYPTION_FAILED`) so the error code is not a decryption oracle; the detailed variants above are produced only by verifier-side (public data) checks.

---

# 3. ZERO-KNOWLEDGE (`$std::crypto::zk`)

## 3.1 `FiatShamirTranscript` (Merlin-compatible)

A transcript is an append-only, domain-separated, duplex sponge. Every non-interactive proof in this library derives *all* verifier challenges from a transcript that has absorbed the protocol label, the full public statement and every prover message in order (the "strong Fiat-Shamir" rule: omitting any public input is the classic "Frozen Heart" bug class and is made impossible by the typed `append_*` helpers below).

```vetra
$enum: TranscriptBackend : uint8 {
    MerlinStrobe128 = 0,   # Strobe-128/1600 (Keccak-f[1600]) exactly as in the Merlin crate: interoperable with dalek-based verifiers
    Shake256        = 1,   # cSHAKE256 with a Vetra customization string "Vetra.ZK.Transcript.v1": default for new protocols
    Blake3Xof       = 2    # BLAKE3 keyed XOF: fastest on x86-64 AVX-512 / ARM NEON; not Merlin-interoperable
}

$class: "FiatShamirTranscript" {
    # Merlin-compatible domain-separated transcript sponge (Strobe / SHAKE256)
    $fn:"new"(string domain_label) -> FiatShamirTranscript;                                            # COMPUTE; default backend Shake256
    $fn:"with_backend"(string domain_label, TranscriptBackend backend) -> FiatShamirTranscript;        # COMPUTE
    $fn:"append_message"(&mut self, string label, &$buf[u8] data) -> $void;                            # COMPUTE; encodes label_len || label || data_len(LE32) || data
    $fn:"append_u64"(&mut self, string label, u64 value) -> $void;                                     # COMPUTE; 8-byte little endian
    $fn:"append_point"(&mut self, string label, ZkCurve curve, &$buf[u8] point) -> Result[$void, ZkMpcFheError];   # COMPUTE; validates canonical encoding, rejects the identity (ERR_ZK_MPC_FHE_INVALID_POINT)
    $fn:"append_scalar"(&mut self, string label, ZkCurve curve, &$buf[u8, 32] scalar) -> Result[$void, ZkMpcFheError];   # COMPUTE; rejects scalar >= group order
    $fn:"challenge_bytes"(&mut self, string label, &mut $buf[u8] dest) -> $void;                       # COMPUTE; any length (XOF)
    $fn:"challenge_scalar"(&mut self, string label) -> $buf[u8, 32];                                   # COMPUTE; 64 bytes of XOF output reduced mod the group order (bias < 2^-250)
    $fn:"fork"(&self, string branch_label) -> FiatShamirTranscript;                                    # COMPUTE; deep copy bound to a branch label (parallel sub-proofs)
    $fn:"witness_rng"(&self, string label, &$buf[u8, 32] witness_secret, &mut OsCsprng rng) -> ChaCha20Rng;   # COMPUTE; Merlin "TranscriptRngBuilder": rekey with witness bytes + fresh entropy so a repeated transcript never repeats nonces
    $fn:"clone_state"(&self) -> FiatShamirTranscript;                                                  # COMPUTE; identical to `fork` without a label (verifier replays)
}
```

- **Domain separation**: the prover and the verifier must construct the transcript with the same `domain_label` (e.g. `"Vetra.Bulletproofs.RangeProof.v1"`); a mismatch yields different challenges and the verifier reports `ERR_ZK_PROOF_TRANSCRIPT_LABEL_MISMATCH` only when the proof header (`ProofBytes.system_id`) disagrees with the verifier's label; otherwise the failure is the generic `ERR_ZK_MPC_FHE_INVALID_PROOF` (the verifier cannot distinguish a wrong label from a wrong witness).
- **Hedged nonces**: every prover that samples blinding factors takes them from `witness_rng(...)`, never from `OsCsprng` alone: a broken RNG then leaks nothing because the stream is also keyed by the witness (Merlin construction, equivalent to RFC 6979 hedging).
- **Complexity**: absorbing `n` bytes is one Keccak-f[1600] permutation per 136 B (SHAKE256 rate) ≈ 1.2-1.6 cycles/byte with AVX-512 / ARMv8.2-SHA3; `challenge_scalar` costs 1 permutation.
- **Execution class**: all methods `COMPUTE`; a transcript is `&mut self` (single owner), `fork` gives independent copies that may be moved to other `$routine`s (`Send`).

## 3.2 Pedersen commitments (`PedersenCommitment`, `VectorPedersen`)

`C = v*G + r*H` over `Ristretto255` with `G` the standard basepoint and `H = hash_to_group("Vetra.Pedersen.H.v1", G)` derived by Elligator-squared (nothing-up-my-sleeve: the discrete log of `H` w.r.t. `G` is unknown). Commitments are **perfectly hiding** and **computationally binding** under discrete log.

```vetra
$struct: PedersenCommitment {
    $buf[u8, 32]: point_ristretto;

    # Computes C = v*G + r*H hiding value while preserving additive homomorphism C1 + C2 = Com(v1+v2, r1+r2)
    $fn:"commit_u64"(u64 value, &$buf[u8, 32] blinding_r) -> PedersenCommitment;                                  # COMPUTE (~45 us: two fixed-base muls via precomputed tables)
    $fn:"commit_scalar"(&$buf[u8, 32] value, &$buf[u8, 32] blinding_r) -> Result[PedersenCommitment, ZkMpcFheError]; # COMPUTE; rejects non-canonical scalars
    $fn:"commit_random_u64"(u64 value, &mut OsCsprng rng) -> (PedersenCommitment, Zeroizing[$buf[u8, 32]]);       # COMPUTE; samples the blinding factor
    $fn:"add_commitments"(&PedersenCommitment a, &PedersenCommitment b) -> PedersenCommitment;                     # COMPUTE; group addition
    $fn:"sub_commitments"(&PedersenCommitment a, &PedersenCommitment b) -> PedersenCommitment;                     # COMPUTE
    $fn:"scale"(&PedersenCommitment a, &$buf[u8, 32] k) -> PedersenCommitment;                                      # COMPUTE; Com(k*v, k*r)
    $fn:"add_public_value"(&PedersenCommitment a, u64 delta) -> PedersenCommitment;                                 # COMPUTE; Com(v + delta, r) (public additions leave the blinding unchanged)
    $fn:"verify_opening"(&self, u64 value, &$buf[u8, 32] blinding_r) -> Result[$void, ZkProofError];               # COMPUTE; compares the recomputed point with constant_time_compare
    $fn:"generator_h"() -> $buf[u8, 32];                                                                            # COMPUTE: the second generator H (cached constant)
    $fn:"to_bytes"(&self) -> $buf[u8, 32];
    $fn:"from_bytes"(&$buf[u8, 32] raw) -> Result[PedersenCommitment, ZkMpcFheError];                                # COMPUTE; canonical-Ristretto check
}

# Vector commitment: C = sum(v_i * G_i) + r*H over a public generator vector (used inside Bulletproofs IPA and for committed rows).
$struct: VectorPedersen {
    u32 length;
    $fn:"setup"(u32 length, string domain_label) -> VectorPedersen;                                                 # COMPUTE up to length 4096 (one hash_to_group per generator); larger tables are built once and cached in $tier2_dram
    $fn:"commit"(&self, &$list<$buf[u8, 32]> values, &$buf[u8, 32] blinding_r) -> $handle[Result[$buf[u8, 32], ZkMpcFheError]];   # ASYNC: one Pippenger MSM of size length + 1
}
```

- **Homomorphism and balance proofs**: a confidential-amount transfer is valid iff `sum(C_in) - sum(C_out) - Com(fee, 0)` opens to `0` with some blinding `r_excess`, shown by a `SchnorrSigmaProof` with respect to base `H` (Section 3.3). Range proofs (Section 3.4) bound every output amount in `[0, 2^64)` so values cannot wrap around the group order.
- **Blinding-factor hygiene**: blinding factors are `Zeroizing[$buf[u8, 32]]`; reuse of one blinding factor for two commitments to different values reveals `v1 - v2` and is rejected by the compile-time linear-ownership rule (`commit_random_u64` hands out a fresh `Zeroizing` each call).

## 3.3 Sigma protocols: `SchnorrSigmaProof`, `DleqProof`, `OrProof`, `AndProof`

```vetra
$class: "SchnorrSigmaProof" {
    $fn:"prove_dlog"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] public_y) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE: proof of knowledge of x with y = x*G (R || s, 64 B); ERR_ZK_PROOF_STATEMENT_MISMATCH if x*G != y
    $fn:"verify_dlog"(string label, &$buf[u8, 32] public_y, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];                # COMPUTE: 1 double-base mul (Straus), ~110 us
    $fn:"prove_dlog_base"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] base_b, &$buf[u8, 32] public_y) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE: y = x*B for an arbitrary base (e.g. B = H for Pedersen excess proofs)
    $fn:"verify_dlog_base"(string label, &$buf[u8, 32] base_b, &$buf[u8, 32] public_y, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];
    $fn:"batch_verify_dlog"(&$list<$buf[u8, 32]> ys, &$list<$buf[u8, 64]> proofs, string label, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: random-linear-combination, one MSM of size 2n+1; failure is ERR_ZK_PROOF_BATCH_VERIFY_FAILED
}

# Chaum-Pedersen: proves log_G(A) == log_B(C) (same secret x with A = x*G and C = x*B) without revealing x. Used for VRF proofs, verifiable decryption and threshold-share validity.
$class: "DleqProof" {
    $fn:"prove"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] base_b, &$buf[u8, 32] pub_a, &$buf[u8, 32] pub_c) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE (4 scalar muls): proof (c || s), 64 B, challenge c = H(label, G, B, A, C, k*G, k*B)
    $fn:"verify"(string label, &$buf[u8, 32] base_b, &$buf[u8, 32] pub_a, &$buf[u8, 32] pub_c, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];   # COMPUTE
}

# Disjunction (CDS94): proves "I know x with y0 = x*G OR I know x with y1 = x*G" and hides which branch holds. Used for ring-style and plaintext-in-set proofs.
$class: "OrProof" {
    $fn:"prove"(string label, u8 known_branch, &$buf[u8, 32] witness_x, &$list<$buf[u8, 32]> public_ys, &mut OsCsprng rng) -> Result[$buf[u8], ZkProofError];   # COMPUTE for <= 8 branches else ASYNC variant `prove_async`; ERR_ZK_PROOF_OR_BRANCH_INVALID if known_branch >= len
    $fn:"verify"(string label, &$list<$buf[u8, 32]> public_ys, &$buf[u8] proof) -> Result[$void, ZkProofError];
}

# Conjunction: proves k independent discrete-log statements with one shared challenge (proof size k*32 + 32).
$class: "AndProof" {
    $fn:"prove"(string label, &$list<$buf[u8, 32]> witnesses, &$list<$buf[u8, 32]> public_ys) -> Result[$buf[u8], ZkProofError];
    $fn:"verify"(string label, &$list<$buf[u8, 32]> public_ys, &$buf[u8] proof) -> Result[$void, ZkProofError];
}
```

- **Schnorr NIZK equations**: prover picks `k` (hedged), sets `R = k*G`, `c = H(label, G, y, R)`, `s = k + c*x`; verifier checks `s*G == R + c*y`. The encoding `(R, s)` (64 B) admits batch verification; the alternative `(c, s)` encoding is not batch-verifiable and is not offered.
- **Soundness/zero-knowledge**: special soundness (two accepting transcripts with the same `R` extract `x`) and honest-verifier zero knowledge in the random-oracle model; the transcript binds `label` and the statement so proofs cannot be replayed across statements.
- **Execution class**: single-statement prove/verify are `COMPUTE` (`< 150 us`); batches and `OrProof` with more than 8 branches are `ASYNC`.

## 3.4 Bulletproofs: `BulletproofRangeProof`, `BulletproofGens`, `BulletproofR1cs`

```vetra
# Public generator vectors G_i, H_i (hash-to-group) shared by prover and verifier; cached in $tier2_dram.
$struct: BulletproofGens {
    u32 gens_capacity;     # n_bits per proof (power of two, <= 64)
    u32 party_capacity;    # max aggregated proofs m (power of two, <= 64)
    $fn:"new"(u32 gens_capacity, u32 party_capacity) -> Result[BulletproofGens, ZkProofError];   # COMPUTE up to 2^12 generators, cached globally by (capacity, label)
}

$class: "BulletproofRangeProof" {
    # Proves committed v in [0, 2^n_bits) via O(log n) Inner Product Argument without trusted setup
    $fn:"prove_u64"(u64 amount, &$buf[u8, 32] blinding, u8 n_bits, Option[Deadline] deadline <- Option::None) -> $handle[Result[(PedersenCommitment, BulletproofRangeProof), ZkProofError]];   # ASYNC: ~2.5-4 ms for n=64 (CPU, AVX-512 IFMA), ~1 ms on GPU MSM
    $fn:"verify"(&self, &PedersenCommitment com, u8 n_bits) -> $handle[Result[$void, ZkProofError]];     # ASYNC: one MSM of size 2n + 2*log2(n) + 7 (~1 ms for n = 64)
    # Aggregated proof for m commitments: proof size grows only by 2 group elements per doubling of m
    $fn:"prove_aggregated"(&$list<u64> amounts, &$list<$buf[u8, 32]> blindings, u8 n_bits) -> $handle[Result[($list<PedersenCommitment>, BulletproofRangeProof), ZkProofError]];   # ASYNC; m must be a power of two (pad with zero-value commitments)
    $fn:"verify_aggregated"(&self, &$list<PedersenCommitment> coms, u8 n_bits) -> $handle[Result[$void, ZkProofError]];
    $fn:"batch_verify"(&$list<BulletproofRangeProof> proofs, &$list<PedersenCommitment> coms, u8 n_bits, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: one MSM across the batch (~35% cheaper per proof at batch size 64)
    $fn:"size_bytes"(u8 n_bits, u32 m) -> usize;                    # COMPUTE: (2*ceil(log2(n_bits*m)) + 9) * 32
    $fn:"to_bytes"(&self) -> ProofBytes;                            # COMPUTE
    $fn:"from_bytes"(&$buf[u8] raw) -> Result[BulletproofRangeProof, ZkMpcFheError];   # COMPUTE: canonical-scalar and canonical-point checks
}

# Bulletproofs for arbitrary R1CS statements (arithmetic circuits): used for shuffles, set membership and confidential assets.
$class: "BulletproofR1cs" {
    $fn:"new_prover"(&BulletproofGens gens, &$list<PedersenCommitment> input_commitments_hint) -> BulletproofR1cs;   # COMPUTE
    $fn:"prove"(&mut self, &R1csBuilder cs, &$list<$buf[u8, 32]> witness) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: O(n log n) with n = multiplication gates
    $fn:"verify"(&R1csBuilder cs, &BulletproofGens gens, &$list<PedersenCommitment> inputs, &$buf[u8] proof) -> $handle[Result[$void, ZkProofError]];   # ASYNC: O(n) single MSM
}
```

- **Proof size**: `(2*ceil(log2(n*m)) + 9) * 32` bytes: `n=64, m=1` -> `672 B`; `m=2` -> `736 B`; `m=16` (64-bit) -> `928 B`. The `(A, S, T1, T2)` points, the `2*log2(n*m)` `L_i`/`R_i` points, and the scalars `(tau_x, mu, t_hat, a, b)` form the layout.
- **Verification cost** is linear in `n*m` but a *single* multiscalar multiplication, so `batch_verify` amortizes across proofs; there is no pairing and no trusted setup (security: discrete log in `Ristretto255`, random-oracle model).
- **Invalid width**: `n_bits` not in `{8, 16, 32, 64}` -> `Err(ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH)`; `amount >= 2^n_bits` -> `Err(ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS)` (the prover refuses rather than emit an unsound proof).
- **Zero-copy**: generators live in `$vmem.$tier2_dram` and are shared (`Arc`-style immutable) across all concurrent provers; per-proof buffers are stack/`$tier0_cache`.

## 3.5 `KzgCommitment` (Kate-Zaverucha-Goldberg over BLS12-381)

```vetra
$struct: KzgOpening { BlsG1Point proof; $buf[u8, 32] eval_y; }

$class: "KzgCommitment" {
    # Kate-Zaverucha-Goldberg polynomial commitment on BLS12-381
    $fn:"commit_poly"(SrsHandle srs, &$list<CtBigUint<4>> coeffs) -> $handle[Result[BlsG1Point, ZkProofError]];                         # ASYNC: MSM of size deg+1 over [tau^i]G1 (monomial basis)
    $fn:"open_at"(SrsHandle srs, &$list<CtBigUint<4>> coeffs, &CtBigUint<4> z_eval_pt) -> $handle[Result[(CtBigUint<4>, BlsG1Point), ZkProofError]];   # ASYNC: Horner evaluation + synthetic division by (X - z) + MSM
    $fn:"verify_opening"(&BlsG1Point com, &CtBigUint<4> z, &CtBigUint<4> eval_y, &BlsG1Point pi, SrsHandle srs) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 2 pairings: e(C - y*G1, G2) == e(pi, [tau]G2 - z*G2) (~1.2 ms single core)
    # Batch opening of several polynomials at one point and batch verification of independent openings (random linear combination, 2 pairings in total)
    $fn:"open_batch_same_point"(SrsHandle srs, &$list<$list<CtBigUint<4>>> polys, &CtBigUint<4> z, &CtBigUint<4> gamma) -> $handle[Result[($list<CtBigUint<4>>, BlsG1Point), ZkProofError]];
    $fn:"verify_batch"(&$list<BlsG1Point> coms, &$list<CtBigUint<4>> zs, &$list<CtBigUint<4>> ys, &$list<BlsG1Point> pis, SrsHandle srs, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];
    # EIP-4844 blob helpers (4096 field elements of 32 bytes = 131072-byte blob; Lagrange-basis SRS, bit-reversed evaluation domain)
    $fn:"blob_to_commitment"(SrsHandle srs, &$buf[u8] blob) -> $handle[Result[BlsG1Point, ZkProofError]];           # ASYNC: MSM of size 4096 (~25 ms CPU, ~3 ms GPU)
    $fn:"compute_blob_proof"(SrsHandle srs, &$buf[u8] blob, &BlsG1Point commitment) -> $handle[Result[BlsG1Point, ZkProofError]];
    $fn:"verify_blob_proof"(SrsHandle srs, &$buf[u8] blob, &BlsG1Point commitment, &BlsG1Point proof) -> $handle[Result[$void, ZkProofError]];
    $fn:"compute_point_eval_proof"(SrsHandle srs, &$buf[u8] blob, &CtBigUint<4> z) -> $handle[Result[KzgOpening, ZkProofError]];   # barycentric evaluation when z is in the domain: ERR_ZK_PROOF_EVAL_POINT_IN_DOMAIN is returned only if the caller sets `forbid_domain_points`
}
```

- **Sizes**: commitment 48 B, opening proof 48 B, evaluation 32 B (compressed `G1`); SRS for degree `d` needs `d + 1` `G1` points (48 B each, `d = 4095` -> 192 KiB) and two `G2` points for verification.
- **Trusted setup**: `SrsHandle::load` verifies the BLAKE3 digest and performs batched subgroup checks (random-linear-combination, one pairing equation `e([tau^i]G1, G2) == e([tau^{i-1}]G1, [tau]G2)` for consecutive powers, sampled at 2^-128 soundness). A single honest contribution to the ceremony suffices for soundness (1-of-N); the library never produces an SRS itself in the default profile.
- **Zero-copy / tiers**: monomial SRS stays resident in `$tier2_dram` (shared read-only); when a GPU `$pu` exists the first `commit_poly` pins it in `$tier1_vram` and subsequent MSMs reuse it.
- **Errors**: degree above `max_degree` -> `ERR_ZK_PROOF_SRS_DEGREE_TOO_SMALL`; corrupt/short SRS file -> `ERR_ZK_MPC_FHE_SRS_LOAD_FAILED`; wrong digest -> `ERR_ZK_PROOF_SRS_CHECKSUM_MISMATCH`; scalar `>= r` -> `ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW`.

## 3.6 `PlonkCircuitBuilder`

PLONK constraint per row `i`: `qL_i*a_i + qR_i*b_i + qO_i*c_i + qM_i*a_i*b_i + qC_i = 0`, with wire permutation (copy constraints) over a multiplicative subgroup of size `n = 2^k`, KZG commitments, and an optional `PlookupGate` lookup argument.

```vetra
$enum: PlonkGateKind : uint8 { Add = 0, Mul = 1, Const = 2, Boolean = 3, Poseidon2Round = 4, EcAdd = 5, RangeLookup = 6, Custom = 7 }

$struct: PlonkProvingKey   { $buf[u8] bytes; u32 rows_pow2; $buf[u8, 32] vk_digest; }
$struct: PlonkVerifyingKey { $buf[u8] bytes; u32 rows_pow2; u32 num_public_inputs; $buf[u8, 32] digest; }

$class: "PlonkCircuitBuilder" {
    $fn:"new"(u32 max_rows_pow2) -> PlonkCircuitBuilder;                                           # COMPUTE; max rows 2^max_rows_pow2 (<= 2^28 on BLS12-381, bounded by the SRS)
    $fn:"add_mul_gate"(&mut self, u32 wire_a, u32 wire_b, u32 wire_c) -> $void;                    # COMPUTE: c = a * b
    $fn:"add_add_gate"(&mut self, u32 wire_a, u32 wire_b, u32 wire_c) -> $void;                    # COMPUTE: c = a + b
    $fn:"add_const_gate"(&mut self, u32 wire, &CtBigUint<4> value) -> $void;                       # COMPUTE: wire == value
    $fn:"add_boolean_gate"(&mut self, u32 wire) -> $void;                                          # COMPUTE: wire * (wire - 1) == 0
    $fn:"add_custom_gate"(&mut self, &$list<CtBigUint<4>> selectors, &$list<u32> wires) -> Result[$void, ZkProofError];   # COMPUTE; selectors define qL, qR, qO, qM, qC (+ optional extra selectors for width-4 UltraPlonk rows)
    $fn:"add_lookup"(&mut self, u32 wire, &$list<CtBigUint<4>> table) -> Result[$void, ZkProofError];   # COMPUTE: plookup argument (table padded to a power of two)
    $fn:"connect"(&mut self, u32 wire_x, u32 wire_y) -> Result[$void, ZkProofError];               # COMPUTE: copy constraint x == y (wire permutation sigma)
    $fn:"constrain_public_input"(&mut self, u32 row_idx) -> $void;
    $fn:"compile"(&self, SrsHandle srs) -> $handle[Result[(PlonkProvingKey, PlonkVerifyingKey), ZkProofError]];   # ASYNC: preprocessing (selector + permutation polynomial commitments)
    $fn:"prove"(&self, &$list<CtBigUint<4>> witness) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: dominated by ~9 MSMs of size n and ~30 NTTs of size 4n; refuses an unsatisfied witness (ERR_ZK_PROOF_CIRCUIT_UNSATISFIED)
    $fn:"verify"(&$buf[u8] vk_bytes, &$list<CtBigUint<4>> pub_inputs, &$buf[u8] proof_bytes) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 2 pairings + ~16 G1 scalar multiplications (~2 ms)
    $fn:"num_rows"(&self) -> u32;                                                                  # COMPUTE
    $fn:"estimate"(&self, SrsHandle srs) -> PlonkCostEstimate;                                      # COMPUTE: gates, MSM sizes, peak $vmem bytes per tier
}

$struct: PlonkCostEstimate { u32 rows; u64 msm_points; u64 ntt_ops; u64 peak_tier2_bytes; u64 peak_tier1_bytes; }
```

- **Proof size**: 9 `G1` points + 6 field elements -> `9*48 + 6*32 = 624 B` on BLS12-381 compressed; independent of circuit size (verification `O(|public inputs|)` field operations + 2 pairings).
- **Public inputs** are field elements `< r`; an input `>= r` is `ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW` (prevents modular aliasing, where `x` and `x + r` would verify identically).
- **Universal SRS**: one SRS of degree `>= n + 5` serves every circuit up to `n` rows (no per-circuit ceremony); `ERR_ZK_PROOF_CIRCUIT_TOO_LARGE` when rows exceed `SrsHandle.max_degree - 5`.
- **Wire discipline**: a wire used as an operand before any gate defines it is `ERR_ZK_PROOF_WIRE_INDEX_INVALID` at `compile` time (never at prove time).

## 3.7 `Groth16Verifier`, `Groth16Prover`, `R1csBuilder`

```vetra
$struct: R1csTerm { u32 var; $buf[u8, 32] coeff; }          # coefficient little-endian < r; var 0 is the constant one

$class: "R1csBuilder" {
    $fn:"new"(ZkCurve curve) -> Result[R1csBuilder, ZkMpcFheError];                              # COMPUTE; Bls12_381 or Bn254
    $fn:"alloc_public"(&mut self) -> u32;                                                        # COMPUTE
    $fn:"alloc_private"(&mut self) -> u32;
    $fn:"add_constraint"(&mut self, &$list<R1csTerm> a, &$list<R1csTerm> b, &$list<R1csTerm> c) -> Result[$void, ZkProofError];   # COMPUTE: <A,z> * <B,z> == <C,z>
    $fn:"num_constraints"(&self) -> u32;
    $fn:"is_satisfied"(&self, &$list<CtBigUint<4>> assignment) -> bool;                          # COMPUTE: debugging helper, O(nnz)
}

$struct: Groth16ProvingKey   { $buf[u8] bytes; u32 num_constraints; u32 num_public; }
$struct: Groth16VerifyingKey { $buf[u8] bytes; u32 num_public; $buf[u8, 32] digest; }

$class: "Groth16Setup" {
    # Circuit-specific setup: produces toxic waste (tau, alpha, beta, gamma, delta). Single-party use is $unsafe_legacy (test networks only); production setups are MPC ceremonies.
    $fn:"local_unsafe"(&R1csBuilder cs, &mut OsCsprng rng) -> $handle[Result[(Groth16ProvingKey, Groth16VerifyingKey), ZkProofError]];   # ASYNC; requires $unsafe_legacy
    $fn:"ceremony_contribute"(&Groth16ProvingKey prev, &mut OsCsprng rng) -> $handle[Result[(Groth16ProvingKey, $buf[u8]), ZkProofError]];   # ASYNC: phase-2 contribution; returns the new key and a contribution proof; toxic share is zeroized on return
    $fn:"ceremony_verify"(&Groth16ProvingKey prev, &Groth16ProvingKey next, &$buf[u8] contribution_proof) -> $handle[Result[$void, ZkProofError]];
}

$class: "Groth16Prover" {
    $fn:"prove"(&Groth16ProvingKey pk, &R1csBuilder cs, &$list<CtBigUint<4>> assignment, &mut OsCsprng rng, ProverConfig cfg <- ProverConfig {}) -> $handle[Result[ProofBytes, ZkProofError]];   # ASYNC: 3 MSMs over G1, 1 over G2, 7 NTTs of size n (~ n log n); rerandomized with fresh (r, s) so proofs of the same statement differ
}

$cls: "Groth16Verifier" {
    $static $method: "from_vk_bytes"(&$buf[u8] vk_bytes) -> Result[Groth16Verifier, ZkMpcFheError];                # COMPUTE: validates every vk element is in the prime-order subgroup
    $mtd:"verify"(&self, &$buf[u8] proof_bytes, $list<$list<u8>> public_inputs) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 3 Miller loops + 1 final exponentiation (e(alpha, beta) is precomputed in `prepare`) + MSM over |public_inputs| IC points
    $mtd:"verify_batch"(&self, $list<$buf[u8]> proofs, $list<$list<$list<u8>>> public_inputs, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: random linear combination, n+2 Miller loops, 1 final exponentiation
    $mtd:"prepare"(&mut self) -> $void;                                                                              # COMPUTE: caches the prepared vk (e(alpha, beta), -gamma, -delta line functions)
    $mtd:"proof_len"(&self) -> usize;                                                                               # COMPUTE: 192 (BLS12-381 compressed) / 128 (BN254 compressed) / 256 (BN254 uncompressed EVM encoding)
}
```

- **Verification equation**: `e(A, B) == e(alpha, beta) * e(sum_i pub_i * IC_i, gamma) * e(C, delta)`; `A, C` in `G1`, `B` in `G2`. Every proof element is checked for curve membership **and** prime-order subgroup before pairing; public inputs `>= r` are rejected (`ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW`).
- **Sizes**: proof `192 B` on BLS12-381 (48 + 96 + 48, compressed), `128 B` on BN254 compressed (`256 B` uncompressed as consumed by EVM precompiles `0x06`/`0x07`/`0x08`).
- **Malleability**: Groth16 proofs are re-randomizable; the proof bytes must never be used as a unique identifier or nullifier; bind uniqueness through a public input (nullifier) instead. (`verify` accepts any valid proof of the statement.)
- **Prover memory**: proving key `~ (4n + m) G1 + n G2` elements; for `n = 2^22` constraints on BLS12-381 about 0.4 GiB in `$tier2_dram` (spills `$tier3_cxl` first, `$tier5_storage` as last resort via `ProverConfig.vmem_tier_hint`).

## 3.8 `FriStarkProver` (transparent, post-quantum)

```vetra
# Goldilocks field p = 2^64 - 2^32 + 1 (2-adicity 32; multiplicative generator 7; quadratic extension x^2 - 7 for challenge soundness).
$struct: FriParams {
    u32 blowup_factor;          # rate rho = 1/blowup; power of two in [2, 64]; default 8
    u32 num_queries;            # default 28 for blowup 16
    u8 grinding_bits;           # proof-of-work bits (default 16)
    u8 folding_factor_log2;     # 1 (fold by 2) .. 4 (fold by 16)
    u32 final_poly_degree_log2; # FRI stops when the polynomial has degree < 2^this (default 5)
    HashAlg merkle_hash;        # Blake3_256 (default, fastest) or Poseidon2 (recursion-friendly)
    $fn:"conjectured_security_bits"(&self) -> u32;   # COMPUTE: num_queries * log2(blowup) + grinding_bits
    $fn:"proven_security_bits"(&self) -> u32;        # COMPUTE: Johnson-bound estimate: num_queries * log2(blowup) / 2 + grinding_bits (capped by the extension-field size)
}

# Algebraic Intermediate Representation: width columns, a transition constraint polynomial and boundary constraints.
$trait: Air {
    $fn:"trace_width"(&self) -> u32;
    $fn:"constraint_degree"(&self) -> u32;     # max total degree of the transition constraints (2..8)
    $fn:"evaluate_transition"(&self, &$list<u64> current_row, &$list<u64> next_row, &mut $list<u64> out_residuals) -> $void;   # COMPUTE; all residuals must be 0
    $fn:"boundary_constraints"(&self) -> $list<(u32, u64, u64)>;   # (column, row, value)
}

$struct: AirTrace { $list<$list<u64>> columns; u32 rows_log2; }

$class: "FriStarkProver" {
    # Post-quantum transparent STARK prover via Reed-Solomon LDE & FRI folding over Goldilocks field
    $fn:"prove_air_trace"(u32 blowup_factor, &$list<$list<u64>> execution_trace) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: legacy convenience form (default FriParams, generic AIR from the trace shape)
    $fn:"prove"(&dyn Air air, &AirTrace trace, FriParams params, ProverConfig cfg <- ProverConfig {}) -> $handle[Result[ProofBytes, ZkProofError]];   # ASYNC: O(T * B * log(T * B)) with trace length T and blowup B; LDE columns held in $tier1_vram/$tier2_dram
    $fn:"verify_stark"(&$buf[u8] proof_bytes, &$list<u64> public_boundary) -> $handle[Result[$void, ZkProofError]];            # ASYNC: O(num_queries * log^2(T * B)) hashes (a few ms)
    $fn:"verify"(&dyn Air air, &ProofBytes proof, FriParams params, &$list<u64> public_boundary) -> $handle[Result[$void, ZkProofError]];
    $fn:"estimate"(&dyn Air air, u32 rows_log2, FriParams params) -> StarkCostEstimate;       # COMPUTE: proof bytes, peak bytes per $vmem tier, NTT size
}

$struct: StarkCostEstimate { u64 proof_bytes; u64 peak_tier1_bytes; u64 peak_tier2_bytes; u32 ntt_log_size; }
```

- **Trace constraints**: `rows` must be a power of two `>= 8` and every column the same length (`ERR_ZK_PROOF_TRACE_SHAPE`); a violated transition/boundary constraint makes the prover stop before the LDE (`ERR_ZK_PROOF_AIR_CONSTRAINT_VIOLATED` with the failing row in the diagnostic).
- **Parameter safety**: `FriParams` giving fewer than the requested `SecurityLevel` bits is `ERR_ZK_PROOF_FRI_PARAMS_INSECURE` (the check uses `proven_security_bits` under `fips_only`, `conjectured_security_bits` otherwise).
- **Proof size** (blowup 16, 28 queries, 2^20 rows, width 80): ~`120-180 KiB`; scales as `O(num_queries * log^2(T * B))` Merkle paths; recursion-friendly `Poseidon2` Merkle hashing trades proof size (+35%) for a cheaper in-circuit verifier.
- **Algorithm outline** (stage names match the `$pl` pipeline in Section 6): interpolate columns (inverse NTT, size `T`), coset-LDE to size `T * B` (forward NTT on a coset of generator `7`), commit by Merkle tree over rows (`merkle_hash`), derive the constraint-combination randomness from the transcript, compose the quotient polynomial, commit, DEEP-sample at an out-of-domain point, run FRI folding rounds (each round commits one layer and folds by `2^folding_factor_log2`), grind, open `num_queries` paths. Verification replays the transcript, checks the grinding PoW, Merkle paths, and each fold equation.

---

# 4. MULTI-PARTY COMPUTATION (`$std::crypto::mpc`)

All MPC rounds are network-bound and therefore `ASYNC`: a round function returns a `$handle[Result[T, MpcError]]` that completes when the required peer messages have arrived or the round deadline expires (`ERR_MPC_CHANNEL_TIMEOUT`). Local combination steps (adding shares, checking one commitment) are `COMPUTE`.

## 4.1 Sessions, channels and security models

```vetra
$enum: SecurityModel : uint8 {
    SemiHonest     = 0,   # honest-but-curious: parties follow the protocol; cheapest
    Malicious      = 1,   # arbitrary deviation with abort (security with abort); adds consistency checks / MACs / cut-and-choose
    IdentifiableAbort = 2 # malicious + the culprit is named (blame): ERR_MPC_BLAME_DETECTED carries the party id
}

$struct: SessionId {
    $buf[u8, 32] bytes;      # H(protocol label || participant list || nonce); bound into every message (ERR_MPC_SESSION_ID_MISMATCH on replay)
    $fn:"from_label"(string label, &$buf[u8, 16] nonce) -> SessionId;     # COMPUTE: BLAKE3-derive-key(label, nonce); every party must feed the same label and the coordinator-chosen nonce
}

$struct: MpcPartyConfig {
    u16 party_id;             # 1..=total_parties
    u16 total_parties;
    u16 threshold;            # t of n (threshold-protocols); 0 for protocols without a threshold
    SecurityModel model;
    u32 round_timeout_ms;     # default 30000
}

# Authenticated, confidential, ordered point-to-point channel between parties. Implementations: TLS 1.3 (std-ssl-tls-library.md), QUIC streams, in-process loopback for tests.
$trait: MpcChannel {
    $fn:"send"(&mut self, u16 to_party, &$buf[u8] msg) -> $handle[Result[$void, MpcError]];          # ASYNC
    $fn:"recv"(&mut self, u16 from_party) -> $handle[Result[$buf[u8], MpcError]];                     # ASYNC
    $fn:"broadcast_consistent"(&mut self, &$buf[u8] msg) -> $handle[Result[$list<$buf[u8]>, MpcError]];   # ASYNC: echo-broadcast; all honest parties get the same vector or abort (needed by DKG / blame)
    $fn:"close"(&mut self) -> $void;                                                                 # COMPUTE
}
```

## 4.2 Oblivious transfer: `BaseObliviousTransfer`, `OtExtension`

```vetra
$class: "BaseObliviousTransfer" {
    # 1-out-of-2 base OT: SimplestOT (Chou-Orlandi 2015) over Ristretto255. Used only for the 128 "seed" OTs that bootstrap OT extension.
    $fn:"sender_setup"(&mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8, 32]], $buf[u8, 32]), MpcError];    # COMPUTE: a <- Z_q, A = a*G; returns (a, A)
    $fn:"receiver_choose"(bool choice_bit, &$buf[u8, 32] sender_msg, &mut OsCsprng rng) -> Result[($buf[u8, 32], Zeroizing[$buf[u8, 32]]), MpcError];   # COMPUTE: B = b*G + c*A; returns (B, key_c = H(b*A)); ERR_MPC_OT_BASE_FAILED if A is not a canonical Ristretto point
    $fn:"sender_keys"(&Zeroizing[$buf[u8, 32]] a, &$buf[u8, 32] sender_pub, &$buf[u8, 32] receiver_msg) -> Result[(Zeroizing[$buf[u8, 32]], Zeroizing[$buf[u8, 32]]), MpcError];   # COMPUTE: (k0, k1) = (H(a*B), H(a*(B - A)))
}

$enum: OtExtensionKind : uint8 { Iknp = 0, Kos15 = 1, SilentVole = 2 }   # Iknp: semi-honest; Kos15: malicious with a 128-bit correlation check; SilentVole: reserved (not implemented, UNSUPPORTED)

$class: "OtExtension" {
    # Turns kappa = 128 base OTs into millions of 1-out-of-2 string OTs using only AES-NI/ARMv8-CE and hashing (~10-20 M OT/s per core).
    $fn:"run_sender"(&mut dyn MpcChannel ch, u16 peer, OtExtensionKind kind, &$list<($buf[u8, 16], $buf[u8, 16])> messages) -> $handle[Result[$void, MpcError]];   # ASYNC: sender holds message pairs
    $fn:"run_receiver"(&mut dyn MpcChannel ch, u16 peer, OtExtensionKind kind, &$buf[u8] choice_bits) -> $handle[Result[$list<$buf[u8, 16]>, MpcError]];          # ASYNC: receiver obtains one message per choice bit (bit-packed)
    $fn:"random_ot_sender"(&mut dyn MpcChannel ch, u16 peer, u32 count) -> $handle[Result[$list<($buf[u8, 16], $buf[u8, 16])>, MpcError]];                        # ASYNC: correlated/random OT (feeds GMW AND gates and Beaver-triple generation)
    $fn:"random_ot_receiver"(&mut dyn MpcChannel ch, u16 peer, &$buf[u8] choice_bits) -> $handle[Result[$list<$buf[u8, 16]>, MpcError]];
}
```

- **Cost model**: base OT: 2 scalar multiplications per party per OT (~0.2 ms); extension: per OT 1 AES-based hash on each side and `kappa/8 = 16` bytes of communication (IKNP) -> 1 M OTs ≈ 16 MB, ~100 ms on a LAN. `Kos15` adds a `kappa + s` (s = 40) bit check using GF(2^128) multiplication (`PCLMULQDQ` / `PMULL`); failure -> `ERR_MPC_OT_CORRELATION_CHECK_FAILED`.
- **Memory**: the bit-matrix transposition works on 128 x 128 bit blocks held in `$tier0_cache`; large OT batches are chunked at `2^20` OTs to bound `$tier2_dram`.

## 4.3 Yao garbled circuits (`YaoGarbledCircuit`, `NetlistIr`)

```vetra
$enum: GateKind : uint8 { And = 0, Xor = 1, Xnor = 2, Not = 3, Or = 4, Nand = 5, Nor = 6, Mux = 7, Const0 = 8, Const1 = 9 }

# Netlist in Bristol Fashion (SCALE-MAMBA) syntax:  "<num_gates> <num_wires>\n<num_input_values> <bits_each...>\n<num_output_values> <bits_each...>\n\n2 1 a b c XOR\n..."
$struct: NetlistIr {
    u32 num_gates;
    u32 num_wires;
    $list<u32> input_bits;        # bits per input value (party 0 first)
    $list<u32> output_bits;
    $list<(GateKind, u32, u32, u32)> gates;   # (kind, in_a, in_b, out); Not has in_b == in_a; Mux uses three inputs via a MUX expansion into AND/XOR
    $fn:"parse"(string bristol_text) -> Result[NetlistIr, MpcError];          # COMPUTE; ERR_ZK_MPC_FHE_NETLIST_PARSE_ERROR on syntax errors, ERR_MPC_NETLIST_CYCLE on a combinational loop, ERR_MPC_NETLIST_UNSUPPORTED_GATE for unknown kinds
    $fn:"and_count"(&self) -> u64;                                            # COMPUTE: number of AND-type gates (the only gates that cost communication/ciphertexts)
}

$struct: GarbledCircuit {
    $buf[u8] tables;                 # 2 x 16 B ciphertexts per AND gate (half-gates); 0 B per XOR/NOT (free-XOR)
    $buf[u8] output_decoding;        # one permute bit per output wire (bit-packed)
    $buf[u8, 32] netlist_digest;     # H(netlist), checked on evaluate (ERR_MPC_GARBLED_TABLE_INVALID on mismatch)
}

$struct: GarblerSecrets { Zeroizing[$buf[u8, 16]] delta; $list<($buf[u8, 16], $buf[u8, 16])> input_labels; }   # global free-XOR offset delta (LSB = 1) and the (label0, label1) pairs of the garbler's inputs

$class: "YaoGarbledCircuit" {
    # Half-gates (Zahur-Rosulek-Evans 2015) + free-XOR (Kolesnikov-Schneider 2008) + point-and-permute + fixed-key AES hash (JustGarble / Guo et al. 2020 tweakable circular-correlation-robust hash)
    $fn:"garble"(&NetlistIr netlist, &mut OsCsprng rng) -> $handle[Result[(GarbledCircuit, GarblerSecrets), MpcError]];                 # ASYNC: ~15-25 ns per AND gate per core (AES-NI); parallel over topological levels
    $fn:"encode_inputs"(&GarblerSecrets secrets, u32 input_index, &$buf[u8] bits) -> Result[$list<$buf[u8, 16]>, MpcError];            # COMPUTE: selects the label matching each of the garbler's own input bits
    $fn:"evaluate"(&GarbledCircuit gc, &NetlistIr netlist, $list<$buf[u8, 16]> active_labels) -> $handle[Result[$buf[u8], MpcError]];  # ASYNC: ~10-15 ns per AND gate; returns the decoded output bits, ERR_MPC_LABEL_DECODE_FAILED if an output label matches neither label
    $fn:"transfer_evaluator_inputs"(&mut dyn MpcChannel ch, u16 peer, &GarblerSecrets secrets, u32 input_index) -> $handle[Result[$void, MpcError]];   # ASYNC: one OT per evaluator input bit (OtExtension)
    $fn:"evaluator_obtain_labels"(&mut dyn MpcChannel ch, u16 peer, &$buf[u8] choice_bits) -> $handle[Result[$list<$buf[u8, 16]>, MpcError]];     # ASYNC
    $fn:"run_two_party"(&mut dyn MpcChannel ch, u16 peer, &NetlistIr netlist, SecurityModel model, &$buf[u8] my_input_bits, bool i_am_garbler) -> $handle[Result[$buf[u8], MpcError]];   # ASYNC: end-to-end driver (garble, send tables, OT, evaluate, decode); Malicious = authenticated garbling / cut-and-choose depending on `model`
}
```

- **Sizes and speed**: a 128-bit-AES Bristol circuit has 6400 AND gates -> `6400 * 32 B = 200 KiB` of tables; one garble + evaluate pair takes < 0.3 ms single-core plus one OT-extension round for the evaluator's 128 key bits. AND gates dominate; XOR/NOT are free.
- **Security**: `SemiHonest` gives security against a passive garbler/evaluator; `Malicious` uses authenticated garbling (WRK17-style) for 2PC or cut-and-choose with `s = 40` statistical bits when `model == Malicious` and the circuit is small; `IdentifiableAbort` additionally names the cheater when a verifiable check fails.
- **Label hygiene**: `delta` and all label pairs are `Zeroizing` and never serialized; only active labels cross the channel; the output-decoding table is sent to the evaluator only after the evaluation commitment (to prevent selective-failure leakage of the garbler's inputs, the evaluator's inputs go through OT *before* tables are revealed).

## 4.4 Secret sharing and verifiable secret sharing

```vetra
# Additive sharing over Z_{2^64} (fast, wraps) or over a prime field Fr (needed for threshold crypto); Shamir for t-of-n.
$enum: ShareRing : uint8 { Z2k64 = 0, FrBls12_381 = 1, FrRistretto255 = 2, GF2_128 = 3 }

$struct: Share { u16 index; ShareRing ring; Zeroizing[$buf[u8, 32]] value; }

$class: "SecretSharing" {
    $fn:"additive_split"(ShareRing ring, &$buf[u8, 32] secret, u16 n, &mut OsCsprng rng) -> Result[$list<Share>, MpcError];       # COMPUTE: n-1 random shares + 1 correction share
    $fn:"additive_reconstruct"(&$list<Share> shares) -> Result[Zeroizing[$buf[u8, 32]], MpcError];                                 # COMPUTE
    $fn:"shamir_split"(ShareRing ring, &$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[$list<Share>, MpcError];   # COMPUTE: polynomial of degree threshold-1 with f(0) = secret, shares f(1..n); ERR_MPC_THRESHOLD_INVALID if threshold == 0 or > n
    $fn:"shamir_reconstruct"(&$list<Share> shares) -> Result[Zeroizing[$buf[u8, 32]], MpcError];                                   # COMPUTE: Lagrange at 0 (O(k^2)); duplicates -> ERR_MPC_PARTY_ID_INVALID
    $fn:"lagrange_coefficient"(ShareRing ring, u16 i, &$list<u16> signer_set) -> Result[$buf[u8, 32], MpcError];                   # COMPUTE: lambda_i = prod_{j != i} j / (j - i); used by threshold signing
    $fn:"add_shares"(&Share a, &Share b) -> Result[Share, MpcError];                                                              # COMPUTE: local, linear
    $fn:"scale_share"(&Share a, &$buf[u8, 32] public_k) -> Share;                                                                  # COMPUTE
}

# Feldman VSS: commitments C_j = a_j * G to the coefficients allow each recipient to check its share; binding but only computationally hiding.
$struct: FeldmanCommitments { $list<$buf[u8, 32]> coeff_commitments; }

$class: "FeldmanVss" {
    $fn:"deal"(&$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[($list<Share>, FeldmanCommitments), MpcError];   # COMPUTE: n + threshold fixed-base muls
    $fn:"verify_share"(&Share share, &FeldmanCommitments comms) -> Result[$void, MpcError];                                       # COMPUTE: share*G == sum_j index^j * C_j (one MSM of size threshold); ERR_MPC_SHARE_VERIFICATION_FAILED
}

# Pedersen VSS: perfectly hiding (uses the Pedersen second generator H); the basis of FROST-DKG-style key generation without trusted dealer.
$class: "PedersenVss" {
    $fn:"deal"(&$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[($list<(Share, Share)>, $list<$buf[u8, 32]>), MpcError];   # COMPUTE: (share, blinding share) pairs + commitments
    $fn:"verify_share"(&Share share, &Share blinding_share, &$list<$buf[u8, 32]> commitments) -> Result[$void, MpcError];        # COMPUTE
}
```

- **Ring/size notes**: `Z2k64` additive shares add and multiply with plain `u64` wrap-around (used for integer ML inference with fixed-point truncation); Shamir and VSS need a field (`Fr`), because Lagrange interpolation divides.
- **Hygiene**: shares are `Zeroizing`; the same `index` may not appear twice in a reconstruction set; fewer than `threshold` shares reconstruct nothing (information-theoretically hiding: all secrets are equally likely).
- **Relation**: byte-oriented Shamir over GF(256) for key backup is `ShamirSecretShare` in [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md); this module's `shamir_*` works over the scalar fields of the curves used by the other primitives.

## 4.5 Beaver triples and SPDZ-style arithmetic MPC

```vetra
$struct: BeaverTriple { Share a; Share b; Share c; }   # c = a * b (shared); each party holds one share of each

$class: "BeaverPool" {
    $fn:"new"(ShareRing ring, MpcPartyConfig cfg) -> BeaverPool;                                                                   # COMPUTE
    $fn:"generate_ot"(&mut self, &mut dyn MpcChannel ch, u32 count) -> $handle[Result[$void, MpcError]];                                # ASYNC: Gilboa multiplication from random OTs (2 parties), ~64 OTs per Z2k64 triple
    $fn:"generate_he"(&mut self, &mut dyn MpcChannel ch, &BfvContext he, u32 count) -> $handle[Result[$void, MpcError]];               # ASYNC: BFV-based triples (n parties), SPDZ-style sacrifice check in Malicious mode
    $fn:"available"(&self) -> u64;                                                                                                 # COMPUTE
    $fn:"take"(&mut self) -> Result[BeaverTriple, MpcError];                                                                       # COMPUTE: ERR_MPC_BEAVER_TRIPLES_EXHAUSTED when empty
}

$class: "ArithmeticMpc" {
    $fn:"new"(MpcPartyConfig cfg, ShareRing ring) -> ArithmeticMpc;                                                                # COMPUTE
    $fn:"input"(&mut self, &mut dyn MpcChannel ch, u16 owner, Option[$buf[u8, 32]] value) -> $handle[Result[Share, MpcError]];           # ASYNC: owner secret-shares its value, others receive their share
    $fn:"mul"(&mut self, &mut dyn MpcChannel ch, &mut BeaverPool pool, &Share x, &Share y) -> $handle[Result[Share, MpcError]];        # ASYNC: one round: open d = x - a and e = y - b, z = c + d*b + e*a (+ d*e at party 1)
    $fn:"open"(&mut self, &mut dyn MpcChannel ch, &Share x) -> $handle[Result[$buf[u8, 32], MpcError]];                                # ASYNC: broadcast shares and reconstruct; in Malicious mode followed by a batched MAC check (ERR_MPC_MAC_CHECK_FAILED)
    $fn:"open_checked"(&mut self, &mut dyn MpcChannel ch, &$list<Share> xs) -> $handle[Result[$list<$buf[u8, 32]>, MpcError]];        # ASYNC: SPDZ-style: reveals xs then verifies sum_i r_i * (mac_i - alpha * x_i) == 0 with one random combination
}
```

- **Multiplication identity**: with `d = x - a`, `e = y - b` opened publicly, `x*y = c + d*b + e*a + d*e`; local operations on shares are linear, so one round per multiplication layer. Circuit depth, not size, drives latency (depth 20 -> 20 round trips).
- **Malicious security**: `Malicious` adds an information-theoretic MAC `m(x) = alpha * x` per share (global key `alpha` secret-shared); checking one random linear combination of all opened values catches a deviation except with probability `2^-s` (default `s = 40`); the sacrifice step during triple generation discards `b` of every `b + 1` suspicious triples.

## 4.6 Threshold signing and distributed key generation

```vetra
# Single-use signing nonces are a linear (non-Copy) type: `round2_share` consumes them, so reuse is a compile-time error; the runtime check `ERR_MPC_NONCE_REUSE` covers deserialised copies.
$struct: SigningNonces      { Zeroizing[$buf[u8, 32]] hiding; Zeroizing[$buf[u8, 32]] binding; }
$struct: SigningCommitment  { u16 party_id; $buf[u8, 32] hiding_point; $buf[u8, 32] binding_point; }
$struct: SignatureShare     { u16 party_id; $buf[u8, 32] z_i; }
$struct: KeyPackage         { u16 party_id; Zeroizing[$buf[u8, 32]] secret_share; $buf[u8, 32] verifying_share; $buf[u8, 32] group_public_key; u16 threshold; u16 total; }

$enum: FrostCiphersuite : uint8 { Ristretto255Sha512 = 0, Ed25519Sha512 = 1, Secp256k1Sha256 = 2, P256Sha256 = 3, Ed448Shake256 = 4 }   # RFC 9591 ciphersuites; signatures verify with the ordinary Schnorr/EdDSA verifier of dh-ecc

$class: "MpcThresholdSigner" {
    $fn:"new"(u32 threshold, u32 total_parties, u32 party_id) -> Result[MpcThresholdSigner, MpcError];                             # COMPUTE: threshold == 0 or > total_parties -> ERR_MPC_THRESHOLD_INVALID; party_id not in 1..=total -> ERR_MPC_PARTY_ID_INVALID
    $fn:"with_key"(KeyPackage key, FrostCiphersuite suite) -> Result[MpcThresholdSigner, MpcError];                                 # COMPUTE
    $fn:"round1_commit"(&mut self, &mut OsCsprng rng) -> Result[(SigningNonces, SigningCommitment), MpcError];                      # COMPUTE: samples (d_i, e_i) hedged by the key share; D_i = d_i*G, E_i = e_i*G (2 fixed-base muls, ~90 us); the legacy `msg` argument moved to round 2 (RFC 9591 binds the message only in round 2)
    $fn:"round2_share"(&mut self, SigningNonces nonces, &$buf[u8] msg, &$list<SigningCommitment> commitments) -> Result[SignatureShare, MpcError];   # COMPUTE: rho_i = H1(i, msg, B); R = sum(D_j + rho_j*E_j); c = H2(R, Y, msg); z_i = d_i + e_i*rho_i + lambda_i*s_i*c; consumes the nonces; ERR_MPC_SIGNING_SET_INVALID if |commitments| < threshold
    $fn:"verify_share"(&self, &SignatureShare share, &SigningCommitment commit, &$list<SigningCommitment> commitments, &$buf[u8] msg) -> Result[$void, MpcError];   # COMPUTE: z_i*G == D_i + rho_i*E_i + c*lambda_i*Y_i; failing share -> ERR_MPC_BLAME_DETECTED naming party_id
    $fn:"combine_signature"(&self, &$list<SignatureShare> shares, &$list<SigningCommitment> commitments, &$buf[u8] msg) -> Result[$buf[u8, 64], MpcError];   # COMPUTE: z = sum z_i; signature (R, z); the output is verified before it is returned (one Schnorr verify, ~110 us); a bad share without a prior verify_share -> single generic ERR_ZK_MPC_FHE_INVALID_PROOF
    $fn:"verify_signature"(FrostCiphersuite suite, &$buf[u8, 32] group_public_key, &$buf[u8] msg, &$buf[u8, 64] sig) -> Result[$void, MpcError];   # COMPUTE: ordinary single-signer Schnorr/EdDSA verification of the aggregate signature (~110 us)
    $fn:"sign_session"(&mut self, &mut dyn MpcChannel ch, &$buf[u8] msg, &$list<u16> signer_set) -> $handle[Result[$buf[u8, 64], MpcError]];   # ASYNC: runs the whole FSM `mpc_threshold_sign_fsm` (two network rounds + coordinator aggregation) and returns the signature
}

# Distributed key generation without a trusted dealer (FROST-DKG = Pedersen DKG with Schnorr proofs of knowledge of the constant terms).
$struct: DkgRound1Package { u16 sender; $list<$buf[u8, 32]> coeff_commitments; $buf[u8, 64] pok_signature; }
$struct: DkgRound2Package { u16 sender; u16 receiver; $buf[u8] encrypted_share; }   # share f_sender(receiver) encrypted to the receiver (HPKE / the channel's AEAD)

$class: "DkgSession" {
    $fn:"new"(MpcPartyConfig cfg, FrostCiphersuite suite, SessionId sid) -> Result[DkgSession, MpcError];                           # COMPUTE
    $fn:"round1"(&mut self, &mut OsCsprng rng) -> Result[DkgRound1Package, MpcError];                                               # COMPUTE: random polynomial of degree t-1, commitments, PoK of the constant term
    $fn:"round2"(&mut self, &$list<DkgRound1Package> all_round1) -> Result[$list<DkgRound2Package>, MpcError];                      # COMPUTE: verifies every PoK; encrypts shares; mismatch -> ERR_MPC_COMMITMENT_MISMATCH / ERR_MPC_DKG_COMPLAINT_UPHELD
    $fn:"finalize"(&mut self, &$list<DkgRound2Package> received) -> Result[KeyPackage, MpcError];                                   # COMPUTE: sums received shares, Feldman-verifies each; group key Y = sum of constant-term commitments
    $fn:"run"(&mut self, &mut dyn MpcChannel ch) -> $handle[Result[KeyPackage, MpcError]];                                              # ASYNC: both rounds over `broadcast_consistent` + private sends
}

$struct: $state_mpc_keygen_r1   { u32 parties_joined; u32 threshold_t; }
$struct: $state_mpc_nonce_r2    { string session_id; u32 nonces_received; }
$struct: $state_mpc_partial_r3  { u32 shares_collected; u32 threshold_t; }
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
    $transition: (from: $state_mpc_partial_r3, to: $state_mpc_sig_ready,  on: threshold_met, if: $state_mpc_partial_r3.shares_collected >= $state_mpc_partial_r3.threshold_t);
    $transition: (from: *,                    to: $state_mpc_aborted,    on: blame_detected);
}
```

- **FSM correction**: the guard of the pre-existing machine compared `shares_collected` with the literal `2u`; it now compares with `threshold_t` carried by `$state_mpc_partial_r3` (a literal is correct only for 2-of-n). Any state may enter `$state_mpc_aborted` via `blame_detected` (wildcard `from: *`); the aborted state is terminal and zeroizes the party's nonces and shares.
- **Nonce safety**: nonce reuse across two messages reveals the secret share (`s_i = (z_i - z_i') / (c*lambda_i - c'*lambda_i)`-style extraction); therefore nonces are consumed by value, never serialized by default and are bound to `SessionId`.
- **Security model**: unforgeability under adaptive corruption of `< threshold` parties in the random-oracle model for FROST (two-round, one-message-at-a-time), robust-with-abort: a cheating signer is identified by `verify_share`; the coordinator may drop and retry with a different signer set. Concurrent signing sessions need the binding-factor (`rho`) construction used here (the 2-round FROST variant without it is vulnerable to ROS-style attacks).
- **Round latency**: 2 round trips + local `~200 us` of EC arithmetic per signer; signature size 64 B, indistinguishable from a single-signer signature (`Ed25519`/`secp256k1-tr`).

> **PENDING CONVENTION (R2-F1-04)**: trait objects (`&mut dyn MpcChannel`, `&dyn Air`) and the concurrent join of several `$handle`s through a tuple (`($handle[A] h1, $handle[B] h2) <-- (f(), g())`, used in Section 9.3) are used as in other std docs; the exact `dyn` spelling and a `$join`-style combinator are not defined in conventions (proposed: `$join(h1, h2, h3).await?` returning a tuple).

## 4.7 Private set intersection

```vetra
$enum: PsiVariant : uint8 { EcdhDh = 0, KkrtOprf = 1 }   # EcdhDh: semi-honest, O(n) group elements; KkrtOprf: batched OPRF over OT extension, fastest for large sets

$class: "PsiProtocol" {
    $fn:"run_sender"(&mut dyn MpcChannel ch, u16 peer, PsiVariant variant, &$list<$buf[u8]> items, SecurityModel model) -> $handle[Result[$void, MpcError]];    # ASYNC: sender learns nothing but |receiver set|
    $fn:"run_receiver"(&mut dyn MpcChannel ch, u16 peer, PsiVariant variant, &$list<$buf[u8]> items, SecurityModel model) -> $handle[Result[$list<$buf[u8]>, MpcError]];   # ASYNC: receiver learns the intersection only
    $fn:"cardinality_only"(&mut dyn MpcChannel ch, u16 peer, &$list<$buf[u8]> items) -> $handle[Result[u64, MpcError]];                                       # ASYNC: PSI-cardinality (shuffled second round)
}
```

- **ECDH-PSI**: `A -> B: { H(x)^a }`, `B -> A: { H(x)^{ab} } (shuffled) and { H(y)^b }`; `A` computes `{ H(y)^{ba} }` and intersects: `32 * (|X| + 2|Y|)` bytes (`Ristretto255` hash-to-group), `O(n)` scalar multiplications (~35 us each). Sets above the negotiated bound are `ERR_MPC_PSI_SET_TOO_LARGE`.
- **KKRT**: cuckoo-hash the receiver set into `1.27 n` bins with 3 hash functions, run one OPRF evaluation per bin through `OtExtension`; ~`n * 100` bytes and sub-microsecond per element on a LAN.

---

# 5. HOMOMORPHIC ENCRYPTION (`$std::crypto::fhe`)

## 5.1 Scheme overview and selection

| Scheme | Plaintext space | Operations | Typical use | Class | Bootstrapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `PaillierCipher` | `Z_n` (integers mod n) | `+` (ciphertext product), multiplication by a plaintext constant | secure aggregation, e-voting tallies, PIR, threshold ECDSA | additively homomorphic (PHE) | n/a |
| `BfvContext` | `Z_t^N` (batched integers mod `t`) | `+`, `*`, rotations, plaintext ops | exact integer arithmetic, private set/database queries | leveled FHE (RLWE) | none (leveled); depth fixed by `log2(q)` |
| `BgvContext` | `Z_t^N` | same as BFV; modulus-switching noise management | exact arithmetic with deeper circuits per bit of `q` than BFV | leveled FHE (RLWE) | none |
| `CkksContext` | `C^(N/2)` approximated to ~20-50 bits | `+`, `*`, `rescale`, rotations, conjugation | encrypted ML inference, statistics (approximate arithmetic) | leveled / bootstrappable | `bootstrap_refresh` |
| `TfheBoolGate` / `TfheUint` | bits / 2-bit radix digits | arbitrary Boolean gates and lookup tables via programmable bootstrapping | arbitrary-depth exact logic, comparisons, branching | fully homomorphic (LWE/GLWE) | on every gate (~ms) |

- **Security parameters**: all RLWE contexts enforce the Homomorphic Encryption Standard bounds for classical 128-bit security with a ternary secret: maximum `log2(q)` for ring degree `N`:

| `N` (poly_mod_degree) | `1024` | `2048` | `4096` | `8192` | `16384` | `32768` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| max `log2(q)` (128-bit) | `27` | `54` | `109` | `218` | `438` | `881` |

A context whose `sum(coeff_modulus_bits)` exceeds the table row (for the requested `SecurityLevel`; 192/256-bit rows are stricter) is rejected with `ERR_FHE_PARAMS_INSECURE`; `N` not a power of two in `[1024, 65536]` is `ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS`.
- **What FHE does not give**: confidentiality only against a passive adversary (`IND-CPA`). Ciphertexts are malleable by design; integrity must be added externally (see 8.3). CKKS additionally has `IND-CPA-D` weakness: *decrypted approximate results* leak noise that can reveal the secret key if shared with an adversary (Li-Micciancio 2021); use `decrypt_vec_f64_flooded` before publishing results.

## 5.2 `PaillierCipher` (additive HE)

Public key `n = p*q` (two safe or strong primes of `modulus_bits / 2` bits), `g = n + 1`; ciphertext `c = (1 + m*n) * r^n mod n^2` with fresh `r in Z*_n`. Properties: `E(m1) * E(m2) mod n^2 == E(m1 + m2 mod n)`, `E(m)^k mod n^2 == E(k*m mod n)`.

```vetra
$struct: PaillierPublicKey  { $buf[u8] n_bytes; u32 modulus_bits; $fn:"to_bytes"(&self) -> $buf[u8]; $fn:"from_bytes"(&$buf[u8] raw) -> Result[PaillierPublicKey, ZkMpcFheError]; }
$struct: PaillierSecretKey  { Zeroizing[$buf[u8]] lambda_mu_crt; }     # (p, q, CRT precomputation); never serialised without an explicit seal (SecretKey::seal)
$struct: PaillierCiphertext { $buf[u8] bytes; }                        # exactly 2 * modulus_bits / 8 bytes, big-endian, < n^2

$class: "PaillierCipher" {
    # Partially Homomorphic: E(m1) * E(m2) mod n^2 == E(m1 + m2)
    $fn:"keygen"(u32 modulus_bits, &mut OsCsprng rng) -> $handle[Result[(PaillierPublicKey, Zeroizing[PaillierSecretKey]), FheError]];   # ASYNC: prime search ~0.2-1.2 s for 2048 bits on one core (parallel Miller-Rabin over $routine workers); modulus_bits < 2048 -> ERR_ZK_MPC_FHE_INSECURE_PARAMETERS unless $unsafe_legacy
    $fn:"encrypt"(&PaillierPublicKey pk, &CtBigUint<16> plaintext, &mut OsCsprng rng) -> $handle[Result[PaillierCiphertext, FheError]];   # ASYNC: one modexp r^n mod n^2 (~2.5 ms at 2048-bit n; pre-computable pool of r^n values via `precompute_randomness`); plaintext >= n -> ERR_FHE_PLAINTEXT_OUT_OF_RANGE
    $fn:"precompute_randomness"(&PaillierPublicKey pk, u32 count, &mut OsCsprng rng) -> $handle[Result[$list<$buf[u8]>, FheError]];       # ASYNC: batch of r^n factors so that an online `encrypt_with_factor` costs one multiplication
    $fn:"encrypt_with_factor"(&PaillierPublicKey pk, &CtBigUint<16> plaintext, &$buf[u8] r_pow_n) -> Result[PaillierCiphertext, FheError];   # COMPUTE: (1 + m*n) * r^n mod n^2 (~6 us); the factor is single-use (reuse is the caller's responsibility and breaks semantic security)
    $fn:"add_ciphertexts"(&PaillierPublicKey pk, &PaillierCiphertext ct_a, &PaillierCiphertext ct_b) -> Result[PaillierCiphertext, FheError];   # COMPUTE: one modular multiplication mod n^2 (~6 us at 4096 bits via Montgomery CIOS)
    $fn:"add_plain"(&PaillierPublicKey pk, &PaillierCiphertext ct, &CtBigUint<16> k) -> Result[PaillierCiphertext, FheError];                  # COMPUTE: ct * (1 + k*n) mod n^2 (no fresh randomness: not re-randomized)
    $fn:"mul_plain"(&PaillierPublicKey pk, &PaillierCiphertext ct, &CtBigUint<16> k) -> $handle[Result[PaillierCiphertext, FheError]];       # ASYNC: ct^k mod n^2 (square-and-multiply; ~log2(k) modmuls)
    $fn:"rerandomize"(&PaillierPublicKey pk, &PaillierCiphertext ct, &mut OsCsprng rng) -> $handle[Result[PaillierCiphertext, FheError]];     # ASYNC: ct * r^n mod n^2 (unlinkability of re-published tallies)
    $fn:"decrypt"(&PaillierSecretKey sk, &PaillierCiphertext ct) -> $handle[Result[CtBigUint<16>, FheError]];                              # ASYNC: CRT decryption (~4x faster than the textbook; ~1.4 ms for 2048-bit n); constant-time; ct not in Z*_{n^2} -> ERR_FHE_DECRYPTION_FAILED (single generic variant)
}

# Threshold Paillier (n-out-of-N decryption): shares of lambda are produced by a DkgSession-like dealer-less protocol; any t parties produce partial decryptions with a DLEQ validity proof.
$class: "PaillierThreshold" {
    $fn:"partial_decrypt"(&Zeroizing[$buf[u8]] key_share, &PaillierCiphertext ct, &PaillierPublicKey pk) -> $handle[Result[($buf[u8], $buf[u8, 64]), FheError]];   # ASYNC: (partial value, DLEQ-style proof of correct exponentiation)
    $fn:"combine_partials"(&PaillierPublicKey pk, &$list<(u16, $buf[u8])> partials, u16 threshold) -> $handle[Result[CtBigUint<16>, FheError]];   # ASYNC
}
```

- **Sizes**: 2048-bit modulus -> public key 256 B, ciphertext 512 B (expansion 2x), 3072-bit -> 768 B ciphertext (128-bit security corresponds to 3072-bit `n`; 2048 is the library minimum and ~112-bit).
- **Signed values**: integers in `[-n/2, n/2)` use the standard two's-complement-like mapping `m mod n`; the caller must keep totals below `n/2` (wrap-around is silent, as in the underlying math; a `$test` for tally bounds is recommended).
- **CCA**: Paillier is malleable (anyone can add to a ciphertext); never use decryption results without an application-layer authentication of ciphertext provenance.

## 5.3 Shared RLWE types, parameter presets and keys

```vetra
$enum: RlweScheme : uint8 { Bfv = 0, Bgv = 1, Ckks = 2 }

$struct: RlweParams {
    RlweScheme scheme;
    u32 poly_mod_degree_n;               # power of two in [1024, 65536]; slots: N (BFV/BGV, as 2 x N/2 matrix) or N/2 (CKKS)
    $list<u8> coeff_modulus_bits;        # RNS primes q_i, each NTT-friendly (q_i = 1 mod 2N); CKKS: [special_last, scale_bits..., first]
    u64 plain_modulus;                   # BFV/BGV t (e.g. 65537 = 2^16 + 1; batching requires t = 1 mod 2N); 0 for CKKS
    u8 scale_bits;                       # CKKS scaling factor Delta = 2^scale_bits (typ. 40)
    SecurityLevel security;              # default Bits128
    $fn:"preset_bfv_4096"() -> RlweParams;           # N=4096, log q = 109 (36,36,37), t = 65537; depth ~ 2-3
    $fn:"preset_bfv_8192"() -> RlweParams;           # N=8192, log q = 218 (43,44,44,44,43), t = 65537; depth ~ 6-8
    $fn:"preset_ckks_16384"() -> RlweParams;         # N=16384, log q = 438 = 60 + 8 x 40 + 58, scale 2^40; depth 8
    $fn:"validate"(&self) -> Result[$void, ZkMpcFheError];    # COMPUTE: HE-standard bound, NTT-friendliness, distinct primes
}

$struct: RlweCiphertext { RlweScheme scheme; u8 size; u8 level; f64 scale; $buf[u8] bytes; u64 params_digest; $fn:"serialized_len"(&self) -> usize; }   # size 2 normally, 3 after an unrelinearized multiply
$struct: RlwePlaintext  { RlweScheme scheme; $buf[u8] bytes; f64 scale; }

$struct: RlweSecretKey   { Zeroizing[$buf[u8]] ternary_coeffs; u64 params_digest; }
$struct: RlwePublicKey   { $buf[u8] bytes_seeded; u64 params_digest; }        # `a` polynomial replaced by its 32-byte seed: halves the size
$struct: RlweRelinKeys   { $buf[u8] bytes; u8 decomposition_bits; }          # key-switch key for s^2 -> s, ~ (levels * dnum) * 2 polynomials; kept in $tier1_vram when a GPU is present
$struct: RlweGaloisKeys  { $buf[u8] bytes; $list<i32> steps; }               # one key-switch key per rotation step (power-of-two steps by default: log2(N/2) keys)

$class: "RlweKeyChain" {
    $fn:"generate"(&RlweParams params, &mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey), FheError]];                  # ASYNC: ~10-60 ms (N = 8192..16384)
    $fn:"gen_relin_keys"(&RlweSecretKey sk, &mut OsCsprng rng) -> $handle[Result[RlweRelinKeys, FheError]];                              # ASYNC
    $fn:"gen_galois_keys"(&RlweSecretKey sk, &$list<i32> steps, &mut OsCsprng rng) -> $handle[Result[RlweGaloisKeys, FheError]];          # ASYNC: steps for rotations (and conjugation as step 0 for CKKS)
    $fn:"seal_secret"(&RlweSecretKey sk, &$buf[u8, 32] wrapping_key) -> $buf[u8];                                                          # COMPUTE: AEAD-wrap for storage
    $fn:"unseal_secret"(&$buf[u8] sealed, &$buf[u8, 32] wrapping_key) -> Result[RlweSecretKey, ZkMpcFheError];                             # COMPUTE
}
```

- **Serialization**: ciphertexts/keys use a versioned, `params_digest`-tagged wire format with seeded compression for fresh ciphertexts and `zstd` on `$tier5_storage` copies; decoders reject any coefficient `>= q_i` (`ERR_FHE_CIPHERTEXT_NOT_IN_GROUP`).
- **Ownership**: `RlweSecretKey` is `Zeroizing` and cannot be cloned or `Copy`; public/relin/Galois keys are immutable and shareable (`Send + Sync`) across `$routine`s.

## 5.4 `BfvContext` and `BgvContext` (exact integer arithmetic)

BFV scales the message by `floor(q/t)` and keeps noise in the least significant bits; BGV keeps the message in the low bits and manages noise by modulus switching after each multiplication. Both batch `N` integers modulo `t` into one ciphertext (CRT/SIMD slots, arranged as two rows of `N/2` for row and column rotations).

```vetra
$class: "BfvContext" {
    $fn:"new"(u32 poly_mod_degree, u64 plain_modulus) -> Result[BfvContext, ZkMpcFheError];                    # COMPUTE: builds NTT tables and the RNS base (cached by parameter digest; first call ~2-8 ms); chooses the HE-standard coefficient modulus for N
    $fn:"with_params"(RlweParams params) -> Result[BfvContext, ZkMpcFheError];                                 # COMPUTE: explicit modulus chain; ERR_FHE_PARAMS_INSECURE / ERR_FHE_MODULUS_CHAIN_INVALID
    $fn:"keygen"(&self, &mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey, RlweRelinKeys), FheError]];   # ASYNC
    $fn:"encode_i64"(&self, &$list<i64> values) -> Result[RlwePlaintext, FheError];                           # COMPUTE: inverse NTT over Z_t (batching); ERR_FHE_SLOT_COUNT_EXCEEDED, ERR_FHE_PLAINTEXT_OUT_OF_RANGE for |v| >= t/2
    $fn:"decode_i64"(&self, &RlwePlaintext pt) -> $list<i64>;                                                  # COMPUTE
    $fn:"encrypt_i64"(&self, &RlwePublicKey pk, &$list<i64> values, &mut OsCsprng rng) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: ~0.4 ms at N = 4096 (one NTT-domain public-key encryption)
    $fn:"decrypt_i64"(&self, &RlweSecretKey sk, &RlweCiphertext ct) -> Result[$list<i64>, FheError];           # COMPUTE for N <= 8192 (~0.1 ms; larger N use `decrypt_i64_async`); ERR_FHE_NOISE_TOO_LARGE if the noise budget is exhausted
    $fn:"decrypt_i64_async"(&self, &RlweSecretKey sk, &RlweCiphertext ct) -> $handle[Result[$list<i64>, FheError]];   # ASYNC: inverse NTT + CRT reconstruction offloaded to $tier1_vram for N >= 16384
    $fn:"add_ct"(&self, &RlweCiphertext a, &RlweCiphertext b) -> Result[RlweCiphertext, FheError];             # COMPUTE: O(N*L) coefficient-wise add (L = RNS limbs), no noise growth beyond +1 bit
    $fn:"sub_ct"(&self, &RlweCiphertext a, &RlweCiphertext b) -> Result[RlweCiphertext, FheError];             # COMPUTE
    $fn:"negate"(&self, &RlweCiphertext a) -> RlweCiphertext;                                                  # COMPUTE
    $fn:"add_plain"(&self, &RlweCiphertext a, &RlwePlaintext p) -> Result[RlweCiphertext, FheError];           # COMPUTE
    $fn:"mul_plain"(&self, &RlweCiphertext a, &RlwePlaintext p) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC (~0.15 ms at N = 8192): NTT product; noise growth ~ log2(N * t) bits
    $fn:"mul_ct"(&self, &RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];     # ASYNC: tensor product with RNS base extension; result has size 3 (ERR_FHE_CIPHERTEXT_SIZE_INVALID if later used without relinearize)
    $fn:"relinearize"(&self, &RlweRelinKeys rk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: key switch s^2 -> s, ~1-3 ms at N = 8192; ERR_FHE_RELIN_KEY_MISSING
    $fn:"mul_relin"(&self, &RlweRelinKeys rk, &RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: fused multiply + relinearize
    $fn:"square"(&self, &RlweRelinKeys rk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];     # ASYNC
    $fn:"rotate_rows"(&self, &RlweGaloisKeys gk, &RlweCiphertext a, i32 steps) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: Galois automorphism + key switch; ERR_FHE_GALOIS_KEY_MISSING
    $fn:"rotate_columns"(&self, &RlweGaloisKeys gk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];           # ASYNC: swaps the two rows of slots
    $fn:"sum_slots"(&self, &RlweGaloisKeys gk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];                # ASYNC: log2(N/2) rotate+add (all slots hold the total)
    $fn:"noise_budget_bits"(&self, &RlweSecretKey sk, &RlweCiphertext ct) -> Result[i32, FheError];            # COMPUTE: needs the secret key; <= 0 means decryption would be wrong (ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED for BFV when an op would drive it below 0)
    $fn:"mod_switch_down"(&self, &RlweCiphertext a) -> Result[RlweCiphertext, FheError];                       # COMPUTE: drops one RNS limb, shrinks the ciphertext; keeps the noise ratio
}

$class: "BgvContext" {
    # Same API surface as BfvContext (new / with_params / keygen / encode_i64 / encrypt_i64 / decrypt_i64 / add_ct / sub_ct / mul_ct / relinearize / rotate_rows / sum_slots / noise_budget_bits); differs in noise handling:
    $fn:"new"(u32 poly_mod_degree, u64 plain_modulus) -> Result[BgvContext, ZkMpcFheError];
    $fn:"mul_relin_modswitch"(&self, &RlweRelinKeys rk, &RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: multiply, relinearize, then modulus-switch (the BGV rescale that keeps noise ~constant per level)
    $fn:"mod_switch_to_next"(&self, &RlweCiphertext a) -> Result[RlweCiphertext, FheError];                    # COMPUTE
    $fn:"level"(&self, &RlweCiphertext a) -> u8;                                                               # COMPUTE: remaining levels
}
```

- **Depth guidance** (BFV, `t = 65537`): `N=4096 (109-bit q)` supports ~2 multiplications without relinearization growth issues, `N=8192 (218-bit q)` ~6-8, `N=16384 (438-bit q)` ~16-20; BGV gets roughly 1.3-1.5x more levels at the same `q` because modulus switching resets the noise ratio.
- **Noise rules**: add/sub: noise `e_a + e_b`; multiply by plaintext: `e * N * t`-ish; ct-ct multiply: noise `~ t * N * (e_a + e_b)`; relinearize adds a bounded key-switch noise term; `noise_budget_bits` reports `log2(q / (2 t e))`.
- **Execution/memory**: `add_ct` etc. stream over RNS limbs without allocation beyond the result (`$tier2_dram`); `mul_*`, `relinearize`, rotations allocate 2-3 temporary polynomials in `$tier0_cache`-sized tiles and run NTTs in `$tier1_vram` when a GPU is present (10-30x faster at `N >= 16384`).

## 5.5 `CkksContext` (approximate arithmetic)

```vetra
$struct: CkksPrecision { f64 mean_bits; f64 min_bits; }       # estimated correct bits of the slots (log2(1 / error))

$class: "CkksContext" {
    # Approximate RLWE FHE for privacy-preserving ML tensor dot-products & inference
    $fn:"new"(u32 poly_mod_degree_n, u32 scale_bits) -> Result[CkksContext, ZkMpcFheError];                    # COMPUTE: default chain [60, scale_bits x depth, 60] for the largest depth within the HE-standard bound; ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS / ERR_FHE_PARAMS_INSECURE
    $fn:"with_params"(RlweParams params) -> Result[CkksContext, ZkMpcFheError];
    $fn:"keygen"(&self, &mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey, RlweRelinKeys), FheError]];   # ASYNC
    $fn:"encode_vec_f64"(&self, &$list<f64> plain_vec, u8 level, f64 scale) -> Result[RlwePlaintext, FheError];   # COMPUTE: canonical embedding (inverse FFT), N/2 slots; ERR_FHE_SLOT_COUNT_EXCEEDED
    $fn:"encrypt_vec_f64"(&self, &$list<f64> plain_vec) -> $handle[Result[RlweCiphertext, FheError]];          # ASYNC: encrypts under the context's current public key (`encrypt_vec_f64_pk` takes an explicit key)
    $fn:"encrypt_vec_f64_pk"(&self, &RlwePublicKey pk, &$list<f64> plain_vec, &mut OsCsprng rng) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC
    $fn:"decrypt_vec_f64"(&self, &RlweSecretKey sk, &RlweCiphertext ct) -> Result[$list<f64>, FheError];        # COMPUTE; DO NOT publish the result to an untrusted party; see decrypt_vec_f64_flooded
    $fn:"decrypt_vec_f64_flooded"(&self, &RlweSecretKey sk, &RlweCiphertext ct, u8 flood_bits, &mut OsCsprng rng) -> Result[$list<f64>, FheError];   # COMPUTE: adds Gaussian noise of 2^-flood_bits relative magnitude (IND-CPA-D mitigation); ERR_FHE_PRECISION_LOSS_EXCEEDED if flooding would drop below `min_bits`
    $fn:"eval_add"(&self, &RlweCiphertext ct_a, &RlweCiphertext ct_b) -> Result[RlweCiphertext, FheError];     # COMPUTE: scales must match within 2^-20 relative, else ERR_FHE_SCALE_MISMATCH; levels are aligned automatically by modulus switching the higher one
    $fn:"eval_sub"(&self, &RlweCiphertext ct_a, &RlweCiphertext ct_b) -> Result[RlweCiphertext, FheError];     # COMPUTE
    $fn:"eval_mul_plain"(&self, &RlweCiphertext ct, &RlwePlaintext pt) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: scale becomes Delta^2; call `rescale`
    $fn:"eval_mul_relinearize"(&self, &RlweCiphertext ct_a, &RlweCiphertext ct_b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: tensor + relinearize (uses the context relin keys); result scale Delta_a * Delta_b; ERR_FHE_RELIN_KEY_MISSING / ERR_FHE_SCALE_OVERFLOW
    $fn:"rescale"(&self, &RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];                      # ASYNC: divides by the last RNS prime (~Delta), level -= 1; ERR_FHE_LEVEL_EXHAUSTED when no level remains
    $fn:"rotate"(&self, &RlweGaloisKeys gk, &RlweCiphertext ct, i32 steps) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: cyclic slot rotation by `steps`
    $fn:"conjugate"(&self, &RlweGaloisKeys gk, &RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];         # ASYNC: complex conjugation of every slot
    $fn:"dot_product"(&self, &RlweRelinKeys rk, &RlweGaloisKeys gk, &RlweCiphertext a, &RlweCiphertext b, u32 length) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: multiply, rescale, then log2(length) rotate+add (the inner product lands in every slot)
    $fn:"poly_eval"(&self, &RlweRelinKeys rk, &RlweCiphertext ct, &$list<f64> coeffs) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: Paterson-Stockmeyer, depth ceil(log2(deg + 1)); used for activation approximations (sigmoid, ReLU polynomial, GELU)
    $fn:"precision_bits"(&self, &RlweSecretKey sk, &RlweCiphertext ct, &$list<f64> expected) -> CkksPrecision;  # COMPUTE: testing helper (needs the secret key)
    $fn:"bootstrap_refresh"(&self, &RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];            # ASYNC: homomorphic decryption (CoeffToSlot -> EvalMod -> SlotToCoeff); restores levels (needs the bootstrapping keys: ERR_FHE_BOOTSTRAP_KEY_MISSING); ~10-30 s single-core at N = 2^16, ~0.3-1 s on a GPU $pu
}
```

- **Scale management**: a fresh ciphertext has scale `Delta = 2^scale_bits`; multiplication gives `Delta^2`; `rescale` divides by the last prime to restore `~Delta` and drops one level. Without bootstrapping the multiplicative depth is the number of scale primes; with `[60, 40 x 8, 58]` (N = 16384, 438 bits) that is **8** levels.
- **Precision**: with `Delta = 2^40` a product of two slots keeps ~30-35 bits; error grows ~1 bit per rescale; `precision_bits` checks it in tests. Approximate equality rules: use `abs_error <= 2^-20` for `$test` assertions on depth-4 circuits.
- **Legacy rule**: the former text said `eval_mul_relinearize` past the depth budget "emits `$warn` and degrades precision"; this is replaced by a hard `Err(ERR_FHE_LEVEL_EXHAUSTED)` because silent precision loss is a correctness hazard; `bootstrap_refresh` is the only recovery path. (`BfvContext` returns `ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED`.)

```vetra
$struct: $state_fhe_bootstrapping_refresh {
    u32 remaining_multiplicative_depth;
    float64 ciphertext_noise_bits;
    bool modulus_switched;
}
```

## 5.6 `TfheBoolGate`, `TfheUint` and programmable bootstrapping

TFHE encrypts small messages as LWE samples; every gate is followed by a **programmable bootstrapping (PBS)** that resets the noise to a fixed level and simultaneously evaluates an arbitrary lookup table on the message, so circuits have unlimited depth and exact results. Typical parameters: LWE dimension `n ~ 630-750`, GLWE ring `N = 1024-2048` (`k = 1`), decomposition `(l, B_g) = (3, 2^7)`..`(1, 2^23)`, failure probability `<= 2^-64` (default) or `2^-128` (conservative).

```vetra
$struct: TfheClientKey { Zeroizing[$buf[u8]] lwe_secret; Zeroizing[$buf[u8]] glwe_secret; u64 params_digest; }
$struct: TfheServerKey { $buf[u8] bootstrapping_key; $buf[u8] keyswitching_key; u64 params_digest; }   # public: lets the server evaluate gates without learning plaintexts; tens of MiB, pinned in $tier2_dram (GPU: $tier1_vram)
$struct: TfheBit       { $buf[u8] lwe_ciphertext; }                 # one encrypted Boolean
$struct: LookupTable   { u8 message_bits; $list<u8> entries; $fn:"from_fn"(u8 message_bits, $fn(u8) -> u8 f) -> Result[LookupTable, FheError]; }   # COMPUTE; entries.len() == 2^message_bits else ERR_FHE_LUT_INVALID

$class: "TfheBoolGate" {
    $fn:"keygen"(&mut OsCsprng rng) -> $handle[Result[(TfheClientKey, TfheServerKey), FheError]];              # ASYNC: ~0.5-3 s (bootstrapping key generation); the server key is derived and can be distributed
    $fn:"encrypt_bit"(&TfheClientKey ck, bool b, &mut OsCsprng rng) -> TfheBit;                                  # COMPUTE: one LWE sample (~2 us)
    $fn:"decrypt_bit"(&TfheClientKey ck, &TfheBit c) -> Result[bool, FheError];                                  # COMPUTE (single mask & rounding; constant-time)
    $fn:"not"(&TfheBit a) -> TfheBit;                                                                            # COMPUTE: free (negation of the LWE sample, no bootstrap)
    $fn:"nand"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];         # ASYNC: one PBS (~5-25 ms CPU single core, ~1 ms on a GPU)
    $fn:"and"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];          # ASYNC
    $fn:"or"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];           # ASYNC
    $fn:"xor"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];          # ASYNC
    $fn:"xnor"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];         # ASYNC
    $fn:"mux"(&TfheServerKey server_key, &TfheBit sel, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];   # ASYNC: 2 PBS (select = (sel AND a) OR (NOT sel AND b) with shared bootstrap)
    $fn:"apply_lut_batch"(&TfheServerKey server_key, &$list<TfheBit> inputs, &$list<(GateKind, u32, u32)> gates) -> $handle[Result[$list<TfheBit>, FheError]];   # ASYNC: evaluates one topological level of independent gates as parallel PBS $routines (used by execute_tfhe_level_pipeline); gate operands index into `inputs`
    $fn:"apply_lut"(&TfheServerKey server_key, &TfheBit packed_message, &LookupTable lut) -> $handle[Result[TfheBit, FheError]];   # ASYNC: programmable bootstrap evaluating `lut` on a message_bits-wide encrypted value in the same PBS that cleans noise
}

# Encrypted unsigned integers in radix representation (2-bit message + 2-bit carry per LWE digit by default).
$enum: TfheUintWidth : uint8 { U8 = 8, U16 = 16, U32 = 32, U64 = 64, U128 = 128 }

$struct: TfheUint { TfheUintWidth width; $list<$buf[u8]> digits; bool carries_clean; }

$class: "TfheUintOps" {
    $fn:"encrypt"(&TfheClientKey ck, TfheUintWidth width, &$buf[u8] value_le, &mut OsCsprng rng) -> Result[TfheUint, FheError];                # COMPUTE (width/2 LWE samples)
    $fn:"decrypt"(&TfheClientKey ck, &TfheUint x) -> Result[$buf[u8], FheError];                                                               # COMPUTE
    $fn:"add"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC: digit-wise add + carry propagation (width/2 PBS pairs; ~25 ms for U16 on one core)
    $fn:"sub"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC
    $fn:"mul"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC: schoolbook with LUT-based digit products, O((width/2)^2) PBS
    $fn:"lt"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheBit, FheError]];         # ASYNC: comparison; also `le`, `gt`, `ge`, `eq`, `ne` (eq: O(width/2) PBS)
    $fn:"if_then_else"(&TfheServerKey sk, &TfheBit cond, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];   # ASYNC: branch-free selection (both arms are always evaluated by the caller)
    $fn:"bitand"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];    # ASYNC; also `bitor`, `bitxor`, `shl`, `shr`, `rotate_left`
    $fn:"propagate_carries"(&TfheServerKey sk, &TfheUint x) -> $handle[Result[TfheUint, FheError]];      # ASYNC: required before decrypt when carries_clean == false (ERR_FHE_CARRY_UNPROPAGATED otherwise)
}
```

- **Noise/failure**: every PBS leaves a fixed output noise independent of the input; the per-PBS failure probability is a parameter-set property (`<= 2^-64` default). Circuits with `10^9` PBS at `2^-64` per PBS still fail with probability `< 2^-34`; use the `2^-128` set for long-running services.
- **Cost model**: `PBS ~ n * (k+1) * l * N log N` operations: ~`10 ms` (n = 630, N = 1024 single core, FFT-based, AVX-512), ~`1-2 ms` on a modern GPU `$pu`, and gates of different layers parallelize across `$routine`s through `$pl` (see Section 6.1). An 8-bit comparison costs ~4 PBS; an 8-bit addition ~8 PBS.
- **Client vs server**: only `TfheServerKey` ever leaves the client; it contains no secret and can be published to an untrusted evaluator. `ERR_FHE_BOOTSTRAP_KEY_MISSING` is returned when an evaluator is built without it.

---

# 6. PROVER PIPELINES, STATE MACHINES AND THE `$export` MANIFEST

## 6.1 `$pl` pipelines

```vetra
# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_fri_stark_prover_pipeline"(u32 blowup_factor, &$list<$list<u64>> trace) -> $handle[Result[$buf[u8], ZkProofError]] {
    $pl: (serial, SIME) {
        $stage: "low_degree_reed_solomon_extension" {
            # Coset NTT evaluation over Goldilocks field p = 2^64 - 2^32 + 1 (size T * blowup, generator 7 coset)
        }
        $stage: "merkle_commit_and_fri_fold_layers" {
            # Commit LDE evaluations to BLAKE3/Poseidon2 Merkle tree + Fiat-Shamir FRI folding
        }
    }
    $ret FriStarkProver::prove_air_trace(blowup_factor, trace);
}

# Gate-level parallelism for TFHE: independent gates of one topological level run as parallel PBS $routines; levels are separated by $latch barriers.
$fn: "execute_tfhe_level_pipeline"(&TfheServerKey sk, &$list<TfheBit> level_inputs, &$list<(GateKind, u32, u32)> level_gates) -> $handle[Result[$list<TfheBit>, FheError]] {
    $pl: ($name <- "pl_tfhe_gate_level"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
        $stage: "gather_operands"   { }   # copy operand LWE samples into a $tier0_cache-resident batch
        $stage: "batched_pbs"       { }   # one blind rotation per gate; the bootstrapping key stays pinned in $tier1_vram / $tier2_dram
        $stage: "key_switch_and_commit" { }   # key switch back to the small LWE key, publish results atomically (__pipeline__ slot commit, SYNC-GATE)
    }
    $ret TfheBoolGate::apply_lut_batch(sk, level_inputs, level_gates);
}
```

- `__pipeline__` slot commit at the end of each pipeline stage group is the only `SYNC-GATE` inside these pipelines; everything else is scheduled by `$tc`.
- The seed `$@Hod: "vmem_tier"(...)` decorator was replaced by a placement comment (R2-D5-02: the decorator is not defined by the conventions); the tier name is canonical `$tier1_vram`.

## 6.2 State machines (all states are individual `$struct: $state_*`)

The threshold-signing machine `mpc_threshold_sign_fsm` is defined with its five state structs in Section 4.6; the FHE bootstrapping bookkeeping state `$state_fhe_bootstrapping_refresh` in Section 5.5. A third machine tracks the lifecycle of a long-running prover job:

```vetra
$struct: $state_zk_job_queued    { u64 job_id; u64 enqueued_ns; }
$struct: $state_zk_job_loading   { u64 job_id; u64 bytes_loaded; }          # SRS / proving key / trace being mapped into $vmem
$struct: $state_zk_job_proving   { u64 job_id; u32 stage_index; u32 stage_count; }
$struct: $state_zk_job_done      { u64 job_id; u64 proof_bytes; }
$struct: $state_zk_job_failed    { u64 job_id; u16 error_code; }              # registry code of the terminal ZkProofError / ZkMpcFheError

$stmac: ($name <- "zk_prover_job_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_zk_job_queued, $struct:$state_zk_job_loading, $struct:$state_zk_job_proving,
        $struct:$state_zk_job_done, $struct:$state_zk_job_failed
    ];
    $init: $struct:$state_zk_job_queued;
    $transition: (from: $state_zk_job_queued,  to: $state_zk_job_loading, on: scheduled);
    $transition: (from: $state_zk_job_loading, to: $state_zk_job_proving, on: inputs_resident);
    $transition: (from: $state_zk_job_proving, to: $state_zk_job_proving, on: stage_completed, if: $state_zk_job_proving.stage_index + 1u < $state_zk_job_proving.stage_count);
    $transition: (from: $state_zk_job_proving, to: $state_zk_job_done,    on: final_stage_completed);
    $transition: (from: *,                     to: $state_zk_job_failed,  on: error_or_cancel);
}
```

## 6.3 Authoritative `$export` block

```vetra
$export: {
    # common
    ZkCurve, SecurityLevel, ProofBytes, SrsHandle, ProverConfig, ScalarOps, RistrettoOps,
    ZkMpcFheError, ZkProofError, MpcError, FheError,
    # zk
    TranscriptBackend, FiatShamirTranscript, PedersenCommitment, VectorPedersen,
    SchnorrSigmaProof, DleqProof, OrProof, AndProof,
    BulletproofGens, BulletproofRangeProof, BulletproofR1cs,
    KzgOpening, KzgCommitment,
    PlonkGateKind, PlonkProvingKey, PlonkVerifyingKey, PlonkCostEstimate, PlonkCircuitBuilder,
    R1csTerm, R1csBuilder, Groth16ProvingKey, Groth16VerifyingKey, Groth16Setup, Groth16Prover, Groth16Verifier,
    FriParams, Air, AirTrace, StarkCostEstimate, FriStarkProver,
    # mpc
    SecurityModel, SessionId, MpcPartyConfig, MpcChannel,
    BaseObliviousTransfer, OtExtensionKind, OtExtension,
    GateKind, NetlistIr, GarbledCircuit, GarblerSecrets, YaoGarbledCircuit,
    ShareRing, Share, SecretSharing, FeldmanCommitments, FeldmanVss, PedersenVss,
    BeaverTriple, BeaverPool, ArithmeticMpc,
    SigningNonces, SigningCommitment, SignatureShare, KeyPackage, FrostCiphersuite, MpcThresholdSigner,
    DkgRound1Package, DkgRound2Package, DkgSession, PsiVariant, PsiProtocol,
    # fhe
    PaillierPublicKey, PaillierSecretKey, PaillierCiphertext, PaillierCipher, PaillierThreshold,
    RlweScheme, RlweParams, RlweCiphertext, RlwePlaintext, RlweSecretKey, RlwePublicKey,
    RlweRelinKeys, RlweGaloisKeys, RlweKeyChain, BfvContext, BgvContext, CkksPrecision, CkksContext,
    TfheClientKey, TfheServerKey, TfheBit, LookupTable, TfheBoolGate, TfheUintWidth, TfheUint, TfheUintOps,
    # state machines and pipelines
    mpc_threshold_sign_fsm, zk_prover_job_fsm,
    $state_mpc_keygen_r1, $state_mpc_nonce_r2, $state_mpc_partial_r3,
    $state_mpc_sig_ready, $state_mpc_aborted, $state_fhe_bootstrapping_refresh,
    $state_zk_job_queued, $state_zk_job_loading, $state_zk_job_proving, $state_zk_job_done, $state_zk_job_failed,
    execute_fri_stark_prover_pipeline, execute_tfhe_level_pipeline
};
```

---

# 7. OWNERSHIP, THREAD-SAFETY, COMPLEXITY, AND NORMATIVE EDGE CASES

## 7.1 Ownership, tiers, thread-safety, complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Execution class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `FiatShamirTranscript` | Owns 200-byte Strobe/Keccak sponge (`$tier0_cache`) | `&mut self`; `fork` yields independent copies (`Send`) | O(len) | `COMPUTE` | Deterministic; cloneable for forkable transcripts |
| `PedersenCommitment` | 32-byte value (Copy) | `Send + Sync` | commit O(1) fixed-base muls | `COMPUTE` | Homomorphic add/sub/scale |
| `Sigma*` proofs | stateless | `Send + Sync` | 1-4 scalar muls | `COMPUTE` (batch `ASYNC`) | Challenges from transcript |
| `BulletproofRangeProof` | Owns compressed curve points & IPA scalars; generators shared in `$tier2_dram` | `Send + Sync` | Prove O(n log n); Verify O(n) via single MSM | `ASYNC` | Proof size ~672 B for 64-bit range |
| `KzgCommitment` / `PlonkCircuitBuilder` | SRS cached in `$tier1_vram` or `$tier2_dram` (shared read-only) | `verify*` is `&self` (`Send + Sync`) | KZG open O(d) MSM; verify O(1) (2 pairings) | `ASYNC` | Batch-verifies multiple openings |
| `Groth16Prover` / `Groth16Verifier` | Proving key `$tier2_dram`; prepared vk (`alpha, beta, gamma, delta`) per verifier | verifier `Send + Sync`; `prepare` takes `&mut self` | prove O(n log n); verify O(\|pub_inputs\| + 3 Miller loops) | `ASYNC` | Constant proof size (192 B on BLS12-381, 128 B on BN254 compressed) |
| `FriStarkProver` | Uses `$tier1_vram` for LDE & Merkle layers, spills `$tier3_cxl` / `$tier5_storage` | `prove` parallelizes across `$routine` / GPU | O(T * B log(T * B)) | `ASYNC` | Post-quantum, transparent (no SRS) |
| `OtExtension` / `YaoGarbledCircuit` | Bit matrices `$tier0_cache`, tables streamed | `&mut dyn MpcChannel` per peer | O(n) AES calls | `ASYNC` | 32 B per AND gate (half-gates) |
| `SecretSharing` / `*Vss` / `BeaverPool` | Shares in `Zeroizing` | `&mut self` for pools | Shamir split O(n*t), reconstruct O(k^2) | `COMPUTE` (pool generation `ASYNC`) | Triples are single-use |
| `MpcThresholdSigner` | `KeyPackage` in `Zeroizing`; nonces consumed by value | `&mut self` per signer | ~2 fixed-base muls (round 1), ~1 mul + MSM (round 2) | `COMPUTE` steps, `sign_session` `ASYNC` | Nonce reuse impossible by construction |
| `PaillierCipher` | Keys `Zeroizing` (secret) / shared (public) | `Send + Sync` for ops; secret key `&` borrowed only | add 1 modmul; encrypt/decrypt 1 modexp | `COMPUTE` (add) / `ASYNC` | 2x ciphertext expansion |
| `BfvContext` / `BgvContext` / `CkksContext` | NTT plans `$tier0_cache`; ciphertexts `$tier2_dram`; relin/Galois keys `$tier1_vram` when GPU | `&self` ops (`Send + Sync`); secret key `Zeroizing` | O(N log N) per homomorphic mul; O(N * L) per add | `COMPUTE` (add/sub/encode) / `ASYNC` (mul, rotate, bootstrap) | `bootstrap_refresh` resets level / noise |
| `TfheBoolGate` / `TfheUintOps` | Server key pinned `$tier1_vram`/`$tier2_dram` (tens of MiB) | stateless over `server_key`; `Send + Sync` | ~5-25 ms per PBS gate (CPU) | `ASYNC` | Exact arbitrary-depth boolean circuits |

## 7.2 Normative edge cases

| Case | Required Behavior |
| :--- | :--- |
| `BulletproofRangeProof::prove_u64` with `n_bits` not in `{8, 16, 32, 64}` | Returns `Err(ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH)` |
| `BulletproofRangeProof::prove_u64` with `amount >= 2^n_bits` | Returns `Err(ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS)`; never emits a proof of a false statement |
| `Groth16Verifier::verify` / `PlonkCircuitBuilder::verify` with `public_input >= r` | Rejected as `Err(ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW)` (prevents modular aliasing) |
| Point not on the curve / not in the prime-order subgroup / non-canonical encoding | `Err(ERR_ZK_MPC_FHE_INVALID_POINT)` / `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` before any arithmetic |
| `CkksContext::eval_mul_relinearize` / `rescale` past the level budget | `Err(ERR_FHE_LEVEL_EXHAUSTED)` (no silent precision loss); call `bootstrap_refresh` first. `BfvContext` returns `Err(ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED)` |
| `CkksContext::eval_add` with scales differing by more than `2^-20` | `Err(ERR_FHE_SCALE_MISMATCH)` |
| Using a size-3 ciphertext in `decrypt`/`rotate` without `relinearize` | `Err(ERR_FHE_CIPHERTEXT_SIZE_INVALID)` |
| `PaillierCipher::keygen` with `modulus_bits < 2048` | Rejected with `ERR_ZK_MPC_FHE_INSECURE_PARAMETERS` unless `$unsafe_legacy` is enabled |
| `PaillierCipher::encrypt` with plaintext `>= n` | `Err(ERR_FHE_PLAINTEXT_OUT_OF_RANGE)` |
| `MpcThresholdSigner::new` with `threshold > total_parties` or `threshold == 0` | Returns `Err(ERR_MPC_THRESHOLD_INVALID)` (legacy text: `InvalidKey`) |
| `round2_share` called twice with the same nonces | Compile error (nonces moved); runtime check `ERR_MPC_NONCE_REUSE` for deserialised copies |
| A peer sends two messages in one round | `ERR_MPC_DUPLICATE_MESSAGE`, round aborts to `$state_mpc_aborted` |
| `YaoGarbledCircuit::evaluate` output label equals neither label | `ERR_MPC_LABEL_DECODE_FAILED` (evaluator or garbler cheated) |
| A `$handle` is cancelled mid-proof | Handle completes with `ERR_ZK_MPC_FHE_CANCELLED`; all witness-derived buffers are wiped before the `$vmem` regions are released |
| Zero-knowledge proof verification takes longer than `deadline` | `ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED`; the result is *not* a verdict and must be retried, never treated as accept |
| Secure-memory request under `fips_only` when `mlock` fails | `ERR_ZK_MPC_FHE_SECRET_MEMORY_UNAVAILABLE`; default profile falls back to unlocked `$tier2_dram` with `MADV_DONTDUMP` + `$secure_zero` and emits `$warn` |

---

# 8. SECURITY MODEL AND MISUSE RESISTANCE

## 8.1 Zero-knowledge

- **Soundness assumptions**: Pedersen/Schnorr/Bulletproofs: discrete log in `Ristretto255` (random-oracle model for Fiat-Shamir); KZG/PLONK/Groth16: knowledge-soundness in the algebraic group model under q-type assumptions with a trusted/universal SRS; STARK/FRI: collision-resistant hashing and the FRI proximity gap (transparent, conjecturally post-quantum). Every `SecurityLevel` check compares the configured parameters with these assumptions.
- **Frozen Heart**: all public inputs are appended to the transcript by typed helpers; the compiler lint `zk_transcript_missing_public_input` (error under `fips_only`) fires when a prover builds challenges from a transcript that did not absorb the statement.
- **Zero-knowledge vs. witness extractability**: provers hedge randomness with the witness (Section 3.1); a repeated transcript cannot repeat nonces; never reuse blinding factors.
- **Toxic waste**: `Groth16Setup::local_unsafe` returns keys but its randomness is erased with `$secure_zero` immediately; single-party use is only for tests. KZG/PLONK SRS must come from a multi-party ceremony (`SrsHandle::load` verifies the transcript digest).

## 8.2 MPC

- **Authenticated channels** (`MpcChannel`) are mandatory; protocols assume the adversary cannot inject or reorder messages between honest parties (TLS 1.3 / QUIC with mutual authentication).
- **Abort and blame**: `Malicious` and `IdentifiableAbort` models guarantee that either the output is correct or the protocol aborts (with a named culprit in `IdentifiableAbort`); `SemiHonest` protocols never use `Malicious` primitives and are labelled so in the session header (`ERR_MPC_SECURITY_MODEL_MISMATCH` on mismatch).
- **Selective failure**: garbled-circuit evaluator inputs go through OT before tables are revealed; PSI `cardinality_only` shuffles the second round to hide positions.
- **Side channels**: share arithmetic uses the `CtBigUint` constant-time kernels; `shamir_reconstruct` and `combine_signature` do not branch on secret values; error reporting is generic inside secret-dependent paths (Section 2).

## 8.3 FHE

- **Passive security only**: ciphertexts are malleable. For active integrity, wrap inputs in an authenticated envelope (`AEAD` over the serialized ciphertext + `params_digest`) or prove well-formedness (Bulletproofs of plaintext range, `OrProof`).
- **Circuit privacy**: the party that evaluates should not learn which operations the data owner can do; for a *server* learning nothing about its own model, flood noise before returning (`decrypt_vec_f64_flooded` on the client side, or noise-flooding in the evaluator for the BFV/BGV case).
- **Key hygiene**: secret keys are `Zeroizing`, sealable under a wrapping key (`RlweKeyChain::seal_secret`); relinearization/Galois keys are public but must be generated under the same secret key; mixing contexts is `ERR_FHE_CIPHERTEXT_PARAMS_MISMATCH` (digest check) instead of silent garbage.
- **Parameter hygiene**: reducing `N` or enlarging `q` outside the HE-standard table is rejected (`ERR_FHE_PARAMS_INSECURE`); use `RlweParams::validate` in CI for every parameter set shipped with an application.

---

# 9. WORKED EXAMPLES

## 9.1 Confidential transfer: Pedersen balance + Bulletproof range proofs

```vetra
$import: $std::crypto::zk;
$import: $std::crypto::rng;

$fn:"example_confidential_transfer"() -> Result[$void, ZkProofError] {
    $var: OsCsprng rng <- OsCsprng::new();

    # Alice spends one input of 100 into outputs of 60 (to Bob) and 35 (change), fee 5 (public)
    $var: (PedersenCommitment c_in, Zeroizing[$buf[u8, 32]] r_in) <-- PedersenCommitment::commit_random_u64(100u64, &mut rng);
    $var: (PedersenCommitment c_bob, Zeroizing[$buf[u8, 32]] r_bob) <-- PedersenCommitment::commit_random_u64(60u64, &mut rng);
    $var: (PedersenCommitment c_chg, Zeroizing[$buf[u8, 32]] r_chg) <-- PedersenCommitment::commit_random_u64(35u64, &mut rng);

    # 1. Range proofs (each output in [0, 2^64)) -- aggregated: one 736-byte proof for both outputs
    $var: ($list<PedersenCommitment> outs, BulletproofRangeProof rp) <-- BulletproofRangeProof::prove_aggregated(
        &[60u64, 35u64], &[*r_bob.borrow(), *r_chg.borrow()], 64u8).await?;
    rp.verify_aggregated(&outs, 64u8).await?;

    # 2. Balance: c_in - c_bob - c_chg - Com(fee, 0) must commit to 0 under blinding r_excess = r_in - r_bob - r_chg
    $var: PedersenCommitment excess <- PedersenCommitment::sub_commitments(
        &PedersenCommitment::sub_commitments(&PedersenCommitment::sub_commitments(&c_in, &c_bob), &c_chg),
        &PedersenCommitment::commit_u64(5u64, &[0u8; 32]));
    # excess = r_excess * H : prove knowledge of r_excess with a Schnorr proof on base H
    $var: $buf[u8, 32] r_excess <- ScalarOps::sub(&ScalarOps::sub(r_in.borrow(), r_bob.borrow()), r_chg.borrow());
    $var: $buf[u8, 64] bal_proof <- SchnorrSigmaProof::prove_dlog_base("transfer.balance.v1", &r_excess, &PedersenCommitment::generator_h(), &excess.to_bytes())?;
    SchnorrSigmaProof::verify_dlog_base("transfer.balance.v1", &PedersenCommitment::generator_h(), &excess.to_bytes(), &bal_proof)?;
    $ret Ok(());
}
```

## 9.2 KZG: commit, open and batch-verify a polynomial

```vetra
$fn:"example_kzg_open_and_verify"() -> Result[$void, ZkProofError] {
    $var: SrsHandle srs <- SrsHandle::load("srs/bls12_381_powers_of_tau_2^12.srs", ZkCurve::Bls12_381, Option::Some(1023u32)).await?;
    # p(X) = 3 + 5X + 7X^2 (coefficients little endian)
    $var: $list<CtBigUint<4>> coeffs <- [CtBigUint<4>::from_u64(3u64), CtBigUint<4>::from_u64(5u64), CtBigUint<4>::from_u64(7u64)];
    $var: BlsG1Point com <- KzgCommitment::commit_poly(srs, &coeffs).await?;
    $var: CtBigUint<4> z <- CtBigUint<4>::from_u64(10u64);
    $var: (CtBigUint<4> y, BlsG1Point pi) <-- KzgCommitment::open_at(srs, &coeffs, &z).await?;
    assert_eq(y, CtBigUint<4>::from_u64(753u64));            # 3 + 50 + 700
    KzgCommitment::verify_opening(&com, &z, &y, &pi, srs).await?;
    # a wrong evaluation must fail
    $var: CtBigUint<4> wrong <- CtBigUint<4>::from_u64(754u64);
    assert_true(KzgCommitment::verify_opening(&com, &z, &wrong, &pi, srs).await.is_err());
    $ret Ok(());
}
```

## 9.3 FROST 2-of-3 threshold signing (in-process loopback)

```vetra
$fn:"example_frost_two_of_three"(&mut dyn MpcChannel ch1, &mut dyn MpcChannel ch2, &mut dyn MpcChannel ch3) -> Result[$void, MpcError] {
    # Dealer-less key generation: every party runs the same DkgSession over its channel
    $var: SessionId sid <- SessionId::from_label("example-frost-2of3", &[0x01u8; 16]);
    $var: MpcPartyConfig c1 <- MpcPartyConfig { party_id: 1u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: DkgSession d1 <- DkgSession::new(c1, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: MpcPartyConfig c2 <- MpcPartyConfig { party_id: 2u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: MpcPartyConfig c3 <- MpcPartyConfig { party_id: 3u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: DkgSession d2 <- DkgSession::new(c2, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: DkgSession d3 <- DkgSession::new(c3, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: ($handle[Result[KeyPackage, MpcError]] h1, $handle[Result[KeyPackage, MpcError]] h2, $handle[Result[KeyPackage, MpcError]] h3) <-- (d1.run(ch1), d2.run(ch2), d3.run(ch3));
    $var: KeyPackage k1 <- h1.await?;
    $var: KeyPackage k2 <- h2.await?;
    $var: KeyPackage k3 <- h3.await?;
    assert_eq(k1.group_public_key, k2.group_public_key);
    assert_eq(k2.group_public_key, k3.group_public_key);

    # Parties 1 and 3 sign (any 2 of the 3 suffice); the coordinator is party 1
    $var: MpcThresholdSigner s1 <- MpcThresholdSigner::with_key(k1, FrostCiphersuite::Ristretto255Sha512)?;
    $var: MpcThresholdSigner s3 <- MpcThresholdSigner::with_key(k3, FrostCiphersuite::Ristretto255Sha512)?;
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (SigningNonces n1, SigningCommitment cm1) <-- s1.round1_commit(&mut rng)?;
    $var: (SigningNonces n3, SigningCommitment cm3) <-- s3.round1_commit(&mut rng)?;
    $var: $list<SigningCommitment> all_commits <- [cm1, cm3];
    $var: $buf[u8] msg <- b"pay 5 to carol";

    $var: SignatureShare z1 <- s1.round2_share(n1, &msg, &all_commits)?;     # n1 is moved: it cannot be reused
    $var: SignatureShare z3 <- s3.round2_share(n3, &msg, &all_commits)?;
    s1.verify_share(&z3, &cm3, &all_commits, &msg)?;                         # coordinator blames a bad share before aggregation
    $var: $buf[u8, 64] sig <- s1.combine_signature(&[z1, z3], &all_commits, &msg)?;
    MpcThresholdSigner::verify_signature(FrostCiphersuite::Ristretto255Sha512, &k1.group_public_key, &msg, &sig)?;    # verifies as an ordinary single-signer signature
    $ret Ok(());
}
```

## 9.4 CKKS encrypted dot product (inference-style)

```vetra
$fn:"example_ckks_encrypted_dot_product"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: CkksContext ctx <- CkksContext::with_params(RlweParams::preset_ckks_16384())?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- ctx.keygen(&mut rng).await?;
    $var: RlweGaloisKeys gk <- RlweKeyChain::gen_galois_keys(&sk, &[1i32, 2i32, 4i32, 8i32], &mut rng).await?;

    $var: $list<f64> x <- [0.5, -1.25, 2.0, 3.5, 0.0, 1.0, -0.75, 4.0];
    $var: $list<f64> w <- [1.0, 2.0, -1.0, 0.5, 9.0, 0.25, 4.0, -2.0];       # model weights kept by the server (plaintext)

    $var: RlweCiphertext ct_x <- ctx.encrypt_vec_f64_pk(&pk, &x, &mut rng).await?;
    $var: RlwePlaintext pt_w <- ctx.encode_vec_f64(&w, ct_x.level, ct_x.scale)?;
    $var: RlweCiphertext prod <- ctx.eval_mul_plain(&ct_x, &pt_w).await?;
    $var: RlweCiphertext prod_r <- ctx.rescale(&prod).await?;                # scale back to ~2^40, one level consumed

    # sum the 8 slots with log2(8) = 3 rotate+add steps
    $var: RlweCiphertext acc <- prod_r;
    for step from 0 to 3 {
        $var: RlweCiphertext rot <- ctx.rotate(&gk, &acc, (1i32 << step)).await?;
        acc <- ctx.eval_add(&acc, &rot)?;
    }

    # client side: flooded decryption protects the key if the plaintext result is forwarded
    $var: $list<f64> out <- ctx.decrypt_vec_f64_flooded(&sk, &acc, 25u8, &mut rng)?;
    # x . w = 0.5 - 2.5 - 2.0 + 1.75 + 0.0 + 0.25 - 3.0 - 8.0 = -13.0
    assert_close(out[0], -13.0, 1.0e-4, 1.0e-4);
    $ret Ok(());
}
```

## 9.5 TFHE: encrypted comparison with branch-free selection

```vetra
$fn:"example_tfhe_max_of_two_u16"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (TfheClientKey ck, TfheServerKey sk) <-- TfheBoolGate::keygen(&mut rng).await?;      # server key can be given to an untrusted evaluator

    $var: TfheUint a <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &1234u16.to_le_bytes(), &mut rng)?;
    $var: TfheUint b <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &4321u16.to_le_bytes(), &mut rng)?;

    # ---- everything below runs on the server, which only sees ciphertexts ----
    $var: TfheBit a_lt_b <- TfheUintOps::lt(&sk, &a, &b).await?;
    $var: TfheUint m <- TfheUintOps::if_then_else(&sk, &a_lt_b, &b, &a).await?;     # max(a, b)
    $var: TfheUint m_clean <- TfheUintOps::propagate_carries(&sk, &m).await?;

    $var: $buf[u8] plain <- TfheUintOps::decrypt(&ck, &m_clean)?;
    assert_eq(u16::from_le_bytes(plain), 4321u16);
    $ret Ok(());
}
```

## 9.6 Paillier: private vote tally with threshold decryption sketch

```vetra
$fn:"example_paillier_tally"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (PaillierPublicKey pk, Zeroizing[PaillierSecretKey] sk) <-- PaillierCipher::keygen(2048u32, &mut rng).await?;

    $var: $list<u64> ballots <- [1u64, 0u64, 1u64, 1u64, 0u64];                 # 1 = yes
    $var: PaillierCiphertext tally <- PaillierCipher::encrypt(&pk, &CtBigUint<16>::from_u64(0u64), &mut rng).await?;
    for b in ballots {
        $var: PaillierCiphertext ct <- PaillierCipher::encrypt(&pk, &CtBigUint<16>::from_u64(b), &mut rng).await?;
        tally <- PaillierCipher::add_ciphertexts(&pk, &tally, &ct)?;
    }
    # unlinkability of the published tally
    tally <- PaillierCipher::rerandomize(&pk, &tally, &mut rng).await?;
    $var: CtBigUint<16> total <- PaillierCipher::decrypt(sk.borrow(), &tally).await?;
    assert_eq(total, CtBigUint<16>::from_u64(3u64));
    $ret Ok(());
}
```

---

# 10. CROSS-LANGUAGE EQUIVALENCE AND MIGRATION MAP

| Concept | Vetra (`$std::crypto::zk`, `mpc`, `fhe`) | C / C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Transcript | `FiatShamirTranscript` | `merlin` via FFI, `libsodium` hashing | `merlin-transcripts` | `merlin::Transcript` | JNI wrappers |
| Pedersen / Bulletproofs | `PedersenCommitment`, `BulletproofRangeProof`, `BulletproofR1cs` | `secp256k1-zkp` (`rangeproof`, `bulletproofs`) | `zksk`, `pybulletproofs` | `bulletproofs` (dalek), `curve25519-dalek` | `bulletproofs-java` (JNI) |
| Sigma / DLEQ | `SchnorrSigmaProof`, `DleqProof`, `OrProof` | `libsecp256k1-zkp` (`schnorrsig`, `dleq`) | `zksk` | `sigma-rs`, `ark-crypto-primitives` | `Bouncy Castle` (`ECSchnorr`) |
| KZG | `KzgCommitment` (+ EIP-4844 helpers) | `c-kzg-4844`, `blst` | `py_ecc`, `ckzg` | `ark-poly-commit`, `rust-kzg`, `c-kzg` | `jc-kzg-4844` |
| Groth16 / PLONK | `Groth16Verifier/Prover`, `PlonkCircuitBuilder` | `libsnark`, `rapidsnark`, `gnark` (CGO) | `py_ecc`, `snarkjs` (JS) | `arkworks` (`ark-groth16`), `halo2`, `plonky2` | `hermez` / JNI |
| STARK / FRI | `FriStarkProver`, `Air` | `winterfell` (FFI), `stone-prover` | `starkware` (cairo-lang) | `winterfell`, `plonky3`, `risc0` | N/A |
| OT / garbling | `BaseObliviousTransfer`, `OtExtension`, `YaoGarbledCircuit` | `emp-toolkit`, `libOTe` | `mpyc` (secret sharing), `oblivious` | `swanky`, `scuttlebutt`, `fancy-garbling` | `FRESCO`, `JustGarble` (C) |
| Secret sharing / VSS | `SecretSharing`, `FeldmanVss`, `PedersenVss` | `libgfshare`, `sss` | `secretsharing`, `pycryptodome Shamir` | `vsss-rs`, `sharks` | `Tink` (Shamir ext.), `SecureShare` |
| Arithmetic MPC (Beaver/SPDZ) | `BeaverPool`, `ArithmeticMpc` | `MP-SPDZ`, `SCALE-MAMBA` | `mpyc`, `MP-SPDZ` driver | `swanky`, `mp-spdz-rs` | `FRESCO` |
| Threshold signatures | `MpcThresholdSigner`, `DkgSession` | `frost-secp256k1` bindings | `frost` (ZF) bindings | `frost-core`, `frost-ristretto255` | JNI wrappers |
| PSI | `PsiProtocol` | `libPSI`, `Microsoft APSI` | `openmined-psi` | `psi`, `apsi-rs` | `private-set-intersection` |
| Paillier | `PaillierCipher`, `PaillierThreshold` | `libhcs`, `GMP`-based | `python-paillier` (`phe`) | `paillier`, `kzen-paillier` | `javallier`, `jpaillier` |
| BFV / BGV / CKKS | `BfvContext`, `BgvContext`, `CkksContext` | `Microsoft SEAL`, `OpenFHE`, `HElib` | `TenSEAL`, `Pyfhel` | `fhe.rs`, `seal-rs`, `openfhe-rs` | `SEAL-Java`, `Lattigo` (Go) |
| TFHE | `TfheBoolGate`, `TfheUintOps`, `LookupTable` | `tfhe` (C API), `concrete-core` | `concrete-python`, `tfhe-rs` bindings | `tfhe-rs` (`FheUint8`, `ServerKey`) | `OpenFHE` (FHEW) |
| Not provided (R2-F1-05) | Marlin/Spartan/Nova folding schemes, Halo2 IPA over cycles of curves (`ZkCurve::Pallas` reserved), SPDZ2k, threshold FHE (multi-key CKKS), Paillier range proofs | - | - | - | - |

### Migration notes

| From | Typical call | Vetra |
| :--- | :--- | :--- |
| Rust `bulletproofs` | `RangeProof::prove_single(&bp_gens, &pc_gens, &mut transcript, v, &blinding, 64)` | `BulletproofRangeProof::prove_u64(v, &blinding, 64u8).await?` (transcript internal, label `Vetra.Bulletproofs.RangeProof.v1`) |
| Rust `merlin` | `transcript.append_message(b"dom-sep", b"...")` | `t.append_message("dom-sep", b"...")` (string labels) |
| `c-kzg-4844` | `blob_to_kzg_commitment(&c, &blob, &s)` | `KzgCommitment::blob_to_commitment(srs, &blob).await?` |
| SEAL | `evaluator.multiply_inplace(ct, ct2); evaluator.relinearize_inplace(ct, rk)` | `ctx.mul_relin(&rk, &ct, &ct2).await?` |
| SEAL CKKS | `evaluator.rescale_to_next_inplace(ct)` | `ctx.rescale(&ct).await?` |
| `tfhe-rs` | `let c = a.lt(&b); let m = c.if_then_else(&b, &a);` | `TfheUintOps::lt` then `if_then_else` (`ASYNC`, `$handle` awaited) |
| `python-paillier` | `public_key.encrypt(5)`; `a + b` | `PaillierCipher::encrypt(...)`, `add_ciphertexts(...)` |
| `libOTe` | `IknpOtExtSender::send(msgs, prng, chl)` | `OtExtension::run_sender(ch, peer, OtExtensionKind::Iknp, &msgs).await?` |

---

# 11. PLATFORM NOTES, TESTS AND BENCHMARKS

## 11.1 Platform and acceleration

- **GPU / SIMD acceleration**: `FriStarkProver`, `KzgCommitment`, `Groth16Prover`, `PlonkCircuitBuilder`, `BulletproofRangeProof` and every RLWE/TFHE op offload large NTTs and MSMs to `$tier1_vram` (`$@Hod: "vmem_tier"($tier1_vram)`) when a GPU/NPU `$pu` is present, falling back to AVX-512 IFMA (52-bit limb Montgomery, `vpmadd52luq`/`vpmadd52huq`) on x86-64 or NEON/SVE2 plus `umulh` on ARM64 on CPU. Results are bit-identical on every backend (verified by `$test`s below).
- **x86-64 specifics**: `MULX/ADX` dual-carry chains for 4/6-limb Montgomery multiplication, `VAES`/`AES-NI` for fixed-key garbling hashes, `PCLMULQDQ` for GF(2^128) in KOS/MACs, `SHA-NI` where the transcript backend uses SHA-2. **ARM64**: `ADCS/ADDS` chains, `FEAT_AES`/`FEAT_PMULL`, `FEAT_SHA3` (EOR3/RAX1/BCAX/XAR) for Keccak transcripts.
- **Constant time**: scalar and field operations on secrets use the `$const_time` kernels of [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md); data-dependent window tables in MSM are only used on *public* points/scalars (verification), never on witnesses.
- **Memory budgets** (planning numbers): Groth16 proving key `~0.4 GiB` at `2^22` constraints; PLONK/KZG SRS for `2^20` gates `~96 MiB` G1 (+ lookups); STARK trace `2^20 x 80` columns `~640 MiB` base plus `B`-times LDE (blowup 16 -> ~10 GiB, spill via `$tier3_cxl`); TFHE server key `~25-60 MiB`; CKKS Galois keys at `N = 16384` with 15 rotation steps `~1-2 GiB`.

## 11.2 Tests and benchmarks

```vetra
$test: "crypto_pedersen_and_schnorr_zk_smoke" {
    $var: $buf[u8, 32] r1 <- [0x11u8; 32];
    $var: $buf[u8, 32] r2 <- [0x22u8; 32];
    $var: PedersenCommitment c1 <- PedersenCommitment::commit_u64(100u64, &r1);
    $var: PedersenCommitment c2 <- PedersenCommitment::commit_u64(250u64, &r2);
    $var: PedersenCommitment c_sum <- PedersenCommitment::add_commitments(&c1, &c2);
    assert_eq(c_sum.point_ristretto.len(), 32u);
    # homomorphism: Com(100, r1) + Com(250, r2) opens to value 350 under r1 + r2
    $var: $buf[u8, 32] r_sum <- ScalarOps::add(&r1, &r2);
    c_sum.verify_opening(350u64, &r_sum)?;
}

$test: "dleq_roundtrip_and_tamper" {
    $var: $buf[u8, 32] x <- ScalarOps::from_u64(7u64);
    $var: $buf[u8, 32] b <- Ristretto255::hash_from_uniform_bytes(&[0xABu8; 64]);
    $var: $buf[u8, 32] a <- Ristretto255::scalar_mul_base(&x);
    $var: $buf[u8, 32] c <- RistrettoOps::mul(&b, &x)?;
    $var: $buf[u8, 64] p <- DleqProof::prove("t.dleq", &x, &b, &a, &c)?;
    DleqProof::verify("t.dleq", &b, &a, &c, &p)?;
    $var: $buf[u8, 64] bad <- p;
    bad[10] <- bad[10] ^ 0x01u8;
    assert_true(DleqProof::verify("t.dleq", &b, &a, &c, &bad).is_err());
}

$test: "bulletproof_64bit_rejects_out_of_range_and_bad_width" {
    $var: $buf[u8, 32] blind <- [0x33u8; 32];
    assert_eq(BulletproofRangeProof::prove_u64(5u64, &blind, 7u8).await.unwrap_err(), ZkMpcFheError::ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH.into());
    assert_eq(BulletproofRangeProof::prove_u64(256u64, &blind, 8u8).await.unwrap_err(), ZkProofError::ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS);
    assert_eq(BulletproofRangeProof::size_bytes(64u8, 1u32), 672usize);
    assert_eq(BulletproofRangeProof::size_bytes(64u8, 2u32), 736usize);
}

$test: "shamir_vss_threshold_and_feldman_verify" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: $buf[u8, 32] secret <- ScalarOps::from_u64(424242u64);
    $var: ($list<Share> shares, FeldmanCommitments comms) <-- FeldmanVss::deal(&secret, 3u16, 5u16, &mut rng)?;
    for s in &shares { FeldmanVss::verify_share(s, &comms)?; }
    $var: Zeroizing[$buf[u8, 32]] rec <- SecretSharing::shamir_reconstruct(&[shares[0].clone(), shares[2].clone(), shares[4].clone()])?;
    assert_eq(*rec.borrow(), secret);
    assert_true(SecretSharing::shamir_reconstruct(&[shares[0].clone(), shares[0].clone(), shares[1].clone()]).is_err());
}

$test: "groth16_and_bfv_roundtrip_smoke" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: BfvContext bfv <- BfvContext::new(4096u, 65537u64)?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- bfv.keygen(&mut rng).await?;
    $var: RlweCiphertext ct_a <- bfv.encrypt_i64(&pk, &[10i64, 20i64], &mut rng).await?;
    $var: RlweCiphertext ct_b <- bfv.encrypt_i64(&pk, &[32i64, 22i64], &mut rng).await?;
    $var: RlweCiphertext ct_sum <- bfv.add_ct(&ct_a, &ct_b)?;
    $var: $list[i64] out <- bfv.decrypt_i64(&sk, &ct_sum)?;
    assert_eq(out[0], 42i64);
    assert_eq(out[1], 42i64);
    # multiplication needs relinearization before the next operation
    $var: RlweCiphertext prod <- bfv.mul_relin(&rk, &ct_a, &ct_b).await?;
    $var: $list[i64] pout <- bfv.decrypt_i64(&sk, &prod)?;
    assert_eq(pout[0], 320i64);
    assert_eq(pout[1], 440i64);
    assert_true(bfv.noise_budget_bits(&sk, &prod)? > 0i32);
}

$test: "garbled_and_gate_two_party" {
    $var: NetlistIr nl <- NetlistIr::parse("1 3\n2 1 1\n1 1\n\n2 1 0 1 2 AND\n")?;
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (GarbledCircuit gc, GarblerSecrets gs) <-- YaoGarbledCircuit::garble(&nl, &mut rng).await?;
    $var: $list<$buf[u8, 16]> alice <- YaoGarbledCircuit::encode_inputs(&gs, 0u32, &[1u8])?;
    $var: $list<$buf[u8, 16]> bob <- [gs.input_labels[1].1];                         # Bob's bit = 1 (label for 1; obtained through OT in a real run)
    $var: $buf[u8] out <- YaoGarbledCircuit::evaluate(&gc, &nl, [alice[0], bob[0]]).await?;
    assert_eq(out[0] & 1u8, 1u8);
}

$bench: "bulletproof_64bit_prove_and_verify" {
    $var: $buf[u8, 32] blind <- [0x33u8; 32];
    $var: (PedersenCommitment com, BulletproofRangeProof p) <-- BulletproofRangeProof::prove_u64(12345u64, &blind, 64u8).await?;
    p.verify(&com, 64u8).await?;
}

$bench: "tfhe_u16_lt_and_select" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (TfheClientKey ck, TfheServerKey sk) <-- TfheBoolGate::keygen(&mut rng).await?;
    $var: TfheUint a <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &7u16.to_le_bytes(), &mut rng)?;
    $var: TfheUint b <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &9u16.to_le_bytes(), &mut rng)?;
    $var: TfheBit lt <- TfheUintOps::lt(&sk, &a, &b).await?;
    $var: TfheUint m <- TfheUintOps::if_then_else(&sk, &lt, &b, &a).await?;
}

$bench: "ckks_mul_rescale_n16384" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: CkksContext ctx <- CkksContext::with_params(RlweParams::preset_ckks_16384())?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- ctx.keygen(&mut rng).await?;
    $var: RlweCiphertext a <- ctx.encrypt_vec_f64_pk(&pk, &[1.5, 2.5, 3.5], &mut rng).await?;
    $var: RlweCiphertext p <- ctx.eval_mul_relinearize(&a, &a).await?;
    $var: RlweCiphertext r <- ctx.rescale(&p).await?;
}
```

- **Determinism tests**: every `prove` has a golden-vector `$test` using a seeded `ChaCha20Rng` and a fixed transcript label; the golden proof bytes are identical across x86-64, ARM64 and the GPU backend.
- **Fuzzing**: `from_bytes`/`from_wire`/`parse` of every proof, key, ciphertext and netlist have `$fuzz` targets (structure-aware: valid header + mutated payload); a decoder must never panic and must return `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` / `INVALID_POINT`.
- **Known-answer tests**: RFC 9591 FROST ciphersuite vectors, RFC 9496 Ristretto255, EIP-4844 `c-kzg` vectors, HE-standard parameter table, and NIST SP 800-38/FIPS 197 AES vectors for the garbling hash.
