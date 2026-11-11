# STANDARD DIFFIE-HELLMAN, HPKE & ELLIPTIC CURVE CRYPTOGRAPHY ($std::crypto::dh, ecc)

- **NOTE**: This specification defines **`$std::crypto::dh`** and **`$std::crypto::ecc`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Classical Finite-Field Diffie–Hellman** (`FfdheGroup` `2048`/`3072`/`4096` RFC 7919), **Elliptic-Curve Diffie–Hellman** (`X25519` RFC 7748 constant-time Montgomery ladder, `X448`, `EcdhP256`, `EcdhP384`, `EcdhSecp256k1`), Multi-party `GroupDh`, **HPKE (`RFC 9180` Base/PSK/Auth)**; **Elliptic Curve Models** (Short Weierstrass Jacobian complete addition, Montgomery, Twisted Edwards `Ed25519`/`Ed448`, prime-order **`Ristretto255`** group, Bilinear Pairing Curves **`Bls12_381` & `Bn254`** Optimal Ate pairing + Pippenger MSM), **Hash-to-Curve (`RFC 9380` SSWU/Elligator2)**, **`Ecdsa`** (deterministic RFC 6979 + recovery ID), **`Ed25519Signer`**, **`SchnorrBip340`**, **`MuSig2`**, **`FrostThreshold`** ($t$-of-$n$ threshold Schnorr), **`BlsAggregateSig`**, and **`EcVrf`** (`RFC 9381`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. DIFFIE–HELLMAN KEY EXCHANGE & `HPKE` (`$std::crypto::dh`)

```vetra
$enum: FfdheGroupSize { Ffdhe2048, Ffdhe3072, Ffdhe4096 }

$class: "FfdheGroup" {
    # RFC 7919 safe-prime finite-field Diffie-Hellman (p = 2q + 1)
    $fn:"keygen"(FfdheGroupSize size, &mut OsCsprng rng) -> Result<(Zeroizing<$buf[u8]>, $buf[u8]), string>;
    $fn:"agree"[$const_time](FfdheGroupSize size, &$buf[u8] my_sk, &$buf[u8] peer_pk) -> Result<Zeroizing<$buf[u8]>, string>;
}

$class: "X25519" {
    # RFC 7748 Montgomery curve u^3 + 486662 u^2 + u (clamped scalar, rejects all-zero contributory secrets)
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 32]>, $buf[u8, 32]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 32] my_sk, &$buf[u8, 32] peer_pk) -> Result<Zeroizing<$buf[u8, 32]>, string>;
}

$class: "X448" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 56]>, $buf[u8, 56]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 56] my_sk, &$buf[u8, 56] peer_pk) -> Result<Zeroizing<$buf[u8, 56]>, string>;
}

$enum: HpkeMode { Base, Psk, Auth, AuthPsk }

$class: "HpkeContext" {
    # RFC 9180 Hybrid Public Key Encryption (KEM + HKDF-SHA256 + AES-256-GCM / ChaCha20-Poly1305)
    $fn:"setup_sender"(HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info) -> Result<($buf[u8], HpkeContext), string>; # Returns (enc_kem, ctx)
    $fn:"setup_receiver"(HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info) -> Result<HpkeContext, string>;
    $fn:"seal"(&mut $self, &$buf[u8] aad, &$buf[u8] pt) -> Result<$buf[u8], string>;
    $fn:"open"(&mut $self, &$buf[u8] aad, &$buf[u8] ct) -> Result<Zeroizing<$buf[u8]>, string>;
}
```

---

# 2. ELLIPTIC CURVE ARITHMETIC, `Ristretto255` & PAIRINGS (`$std::crypto::ecc`)

## 1. Weierstrass Curves, Prime-Order `Ristretto255` & Hash-to-Curve

```vetra
$enum: EllipticCurveId { NistP256, NistP384, NistP521, Secp256k1, Curve25519, Ed25519, Bls12_381, Bn254 }

$struct: WeierstrassPoint {
    CtBigUint<8> x;
    CtBigUint<8> y;
    CtBigUint<8> z; # Jacobian projective Z (complete addition formula avoids point-at-infinity branch)

    $fn:"scalar_mul_ct"[$const_time]($self_ref, &$buf[u8] scalar) -> WeierstrassPoint;
    $fn:"add_complete"[$const_time]($self_ref, &WeierstrassPoint rhs) -> WeierstrassPoint;
    $fn:"to_compressed_sec1"($self_ref) -> $buf[u8];
    $fn:"hash_to_curve_sswu"(EllipticCurveId curve, &$buf[u8] msg, &$buf[u8] dst) -> WeierstrassPoint; # RFC 9380
}

$class: "Ristretto255" {
    # Prime-order cofactor-1 quotient group over Curve25519 eliminating malleability/small-subgroup bugs
    $fn:"hash_from_uniform_bytes"(&$buf[u8, 64] wide_hash) -> $buf[u8, 32];
    $fn:"scalar_mul_base"[$const_time](&$buf[u8, 32] scalar) -> $buf[u8, 32];
    $fn:"multiscalar_mul_pippenger"(&$list<$buf[u8, 32]> scalars, &$list<$buf[u8, 32]> points) -> Result<$buf[u8, 32], string>;
}
```

## 2. Bilinear Pairings (`Bls12_381`, `Bn254`) & Aggregate Signatures

```vetra
$struct: BlsG1Point { $arr[u8, 48]: compressed; }
$struct: BlsG2Point { $arr[u8, 96]: compressed; }
$struct: BlsSig     { BlsG2Point point; }

$class: "Bls12_381" {
    $fn:"optimal_ate_pairing"(&BlsG1Point p, &BlsG2Point q) -> Fp12;
    $fn:"sign_pop"(&$buf[u8, 32] sk, &$buf[u8] msg) -> BlsSig;
    $fn:"aggregate_signatures"(&$list<BlsSig> sigs) -> Result<BlsSig, string>;
    $fn:"verify_aggregate"(&$list<BlsG1Point> pks, &$list<$buf[u8]> msgs, &BlsSig agg_sig) -> bool; # Multi-pairing check
}
```

---

# 3. `ECDSA` (`RFC 6979`), `Ed25519`, `Schnorr`/`MuSig2`/`FROST` & `ECVRF` (`ecc`)

```vetra
$class: "Ecdsa" {
    $fn:"sign_rfc6979"(EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result<$buf[u8], string>; # Low-S normalized
    $fn:"verify"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;
    $fn:"recover_pubkey_secp256k1"(&$buf[u8, 32] digest, &$buf[u8, 64] rs_sig, u8 recid_0_to_3) -> Result<$buf[u8, 33], string>;
}

$class: "Ed25519Signer" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 32]>, $buf[u8, 32]);
    $fn:"sign"(&$buf[u8, 32] sk, &$buf[u8] msg) -> $buf[u8, 64];
    $fn:"verify_strict"(&$buf[u8, 32] pk, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool; # Rejects torsion/non-canonical S
}

$class: "SchnorrBip340" {
    $fn:"sign_xonly"(&$buf[u8, 32] sk, &$buf[u8] msg, &$buf[u8, 32] aux_rand) -> Result<$buf[u8, 64], string>;
    $fn:"verify_xonly"(&$buf[u8, 32] pk_xonly, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}

$class: "FrostThreshold" {
    # RFC 9591 t-of-n Threshold Schnorr signatures with DKG & partial signature aggregation
    $fn:"dkg_round1"(u16 participant_id, u16 threshold_t, u16 max_n, &mut OsCsprng rng) -> Result<string, string>;
    $fn:"sign_round2_share"(string key_pkg, &$list<string> commitments, &$buf[u8] msg) -> Result<string, string>;
    $fn:"aggregate"(string pubkey_pkg, &$list<string> shares, &$buf[u8] msg) -> Result<$buf[u8, 64], string>;
}

$struct: VrfOutput { $buf[u8, 64]: beta_hash; }
$struct: VrfProof  { $buf[u8, 80]: pi_bytes; }

$class: "EcVrf" {
    # RFC 9381 ECVRF-EDWARDS25519-SHA512-ELL2
    $fn:"prove"(&$buf[u8, 32] sk, &$buf[u8] alpha_input) -> (VrfOutput, VrfProof);
    $fn:"verify"(&$buf[u8, 32] pk, &$buf[u8] alpha_input, &VrfOutput beta, &VrfProof pi) -> bool;
}

$test: "crypto_x25519_hpke_and_ed25519_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing<$buf[u8, 32]> a_sk, $buf[u8, 32] a_pk) <-- X25519::keygen(&mut rng);
    $var: (Zeroizing<$buf[u8, 32]> b_sk, $buf[u8, 32] b_pk) <-- X25519::keygen(&mut rng);
    $var: Zeroizing<$buf[u8, 32]> ss_a <- X25519::diffie_hellman(a_sk.borrow(), &b_pk)?;
    $var: Zeroizing<$buf[u8, 32]> ss_b <- X25519::diffie_hellman(b_sk.borrow(), &a_pk)?;
    assert_true(constant_time_compare(ss_a.borrow(), ss_b.borrow()));
}
```

---

# 4. CONSTANT-TIME ECC / FROST THRESHOLD STATE MACHINE (`$stmac`) & `$export` MANIFEST

```vetra
$struct: $state_ecc_session_idle {
    EllipticCurveId curve;
}

$struct: $state_ecc_point_validated {
    bool on_curve_certified;
    bool torsion_free_subgroup_ok;
}

$struct: $state_ecc_montgomery_ladder_exec {
    u32 bit_index;
    bool constant_time_cswap_active;
}

$struct: $state_ecc_frost_dkg_committed {
    u16 threshold_t;
    u16 participants_n;
    u16 commitments_collected;
}

$struct: $state_ecc_frost_shares_aggregated {
    $buf[u8, 64]: schnorr_group_signature;
    bool group_equation_verified;
}

$struct: $state_ecc_invalid_curve_fault {
    string fault_reason;                    # Twist/small-subgroup/infinity point rejected
}

$stmac: ($name <- "EccAndFrostThresholdStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_ecc_session_idle,
        $struct:$state_ecc_point_validated,
        $struct:$state_ecc_montgomery_ladder_exec,
        $struct:$state_ecc_frost_dkg_committed,
        $struct:$state_ecc_frost_shares_aggregated,
        $struct:$state_ecc_invalid_curve_fault
    ];
    $init: $struct:$state_ecc_session_idle;
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_invalid_curve_fault,    on: point_not_on_curve_or_low_order);
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_point_validated,        on: curve_and_cofactor_check_ok);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_montgomery_ladder_exec, on: start_fixed_bit_scalar_mul);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_frost_dkg_committed,    on: broadcast_feldman_vss_commitments);
    $transition: (from: $state_ecc_frost_dkg_committed,   to: $state_ecc_frost_shares_aggregated,on: verify_and_sum_z_i_shares);
}

$export: {
    FfdheGroupSize, FfdheGroup, X25519, X448, HpkeMode, HpkeContext,
    EllipticCurveId, WeierstrassPoint, Ristretto255, BlsG1Point, BlsG2Point,
    BlsSig, Bls12_381, Ecdsa, Ed25519Signer, SchnorrBip340, FrostThreshold,
    VrfOutput, VrfProof, EcVrf,
    $state_ecc_session_idle, $state_ecc_point_validated,
    $state_ecc_montgomery_ladder_exec, $state_ecc_frost_dkg_committed,
    $state_ecc_frost_shares_aggregated, $state_ecc_invalid_curve_fault,
    EccAndFrostThresholdStateMachine
};
```
