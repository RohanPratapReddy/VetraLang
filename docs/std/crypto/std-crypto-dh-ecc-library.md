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
    $fn:"keygen"(FfdheGroupSize size, &mut OsCsprng rng) -> Result[(Zeroizing<$buf[u8]>, $buf[u8]), string];
    $fn:"agree"[$const_time](FfdheGroupSize size, &$buf[u8] my_sk, &$buf[u8] peer_pk) -> Result[Zeroizing<$buf[u8]>, string];
}

$class: "X25519" {
    # RFC 7748 Montgomery curve u^3 + 486662 u^2 + u (clamped scalar, rejects all-zero contributory secrets)
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 32]>, $buf[u8, 32]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 32] my_sk, &$buf[u8, 32] peer_pk) -> Result[Zeroizing<$buf[u8, 32]>, string];
}

$class: "X448" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 56]>, $buf[u8, 56]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 56] my_sk, &$buf[u8, 56] peer_pk) -> Result[Zeroizing<$buf[u8, 56]>, string];
}

$enum: HpkeMode { Base, Psk, Auth, AuthPsk }

$class: "HpkeContext" {
    # RFC 9180 Hybrid Public Key Encryption (KEM + HKDF-SHA256 + AES-256-GCM / ChaCha20-Poly1305)
    $fn:"setup_sender"(HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info) -> Result[($buf[u8], HpkeContext), string]; # Returns (enc_kem, ctx)
    $fn:"setup_receiver"(HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info) -> Result[HpkeContext, string];
    $fn:"seal"(&mut $self, &$buf[u8] aad, &$buf[u8] pt) -> Result[$buf[u8], string];
    $fn:"open"(&mut $self, &$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing<$buf[u8]>, string];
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
    $fn:"multiscalar_mul_pippenger"(&$list<$buf[u8, 32]> scalars, &$list<$buf[u8, 32]> points) -> Result[$buf[u8, 32], string];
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
    $fn:"aggregate_signatures"(&$list<BlsSig> sigs) -> Result[BlsSig, string];
    $fn:"verify_aggregate"(&$list<BlsG1Point> pks, &$list<$buf[u8]> msgs, &BlsSig agg_sig) -> bool; # Multi-pairing check
}
```

---

# 3. `ECDSA` (`RFC 6979`), `Ed25519`, `Schnorr`/`MuSig2`/`FROST` & `ECVRF` (`ecc`)

```vetra
$class: "Ecdsa" {
    $fn:"sign_rfc6979"(EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result[$buf[u8], string]; # Low-S normalized
    $fn:"verify"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;
    $fn:"recover_pubkey_secp256k1"(&$buf[u8, 32] digest, &$buf[u8, 64] rs_sig, u8 recid_0_to_3) -> Result[$buf[u8, 33], string];
}

$class: "Ed25519Signer" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing<$buf[u8, 32]>, $buf[u8, 32]);
    $fn:"sign"(&$buf[u8, 32] sk, &$buf[u8] msg) -> $buf[u8, 64];
    $fn:"verify_strict"(&$buf[u8, 32] pk, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool; # Rejects torsion/non-canonical S
}

$class: "SchnorrBip340" {
    $fn:"sign_xonly"(&$buf[u8, 32] sk, &$buf[u8] msg, &$buf[u8, 32] aux_rand) -> Result[$buf[u8, 64], string];
    $fn:"verify_xonly"(&$buf[u8, 32] pk_xonly, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}

$class: "FrostThreshold" {
    # RFC 9591 t-of-n Threshold Schnorr signatures with DKG & partial signature aggregation
    $fn:"dkg_round1"(u16 participant_id, u16 threshold_t, u16 max_n, &mut OsCsprng rng) -> Result[string, string];
    $fn:"sign_round2_share"(string key_pkg, &$list<string> commitments, &$buf[u8] msg) -> Result[string, string];
    $fn:"aggregate"(string pubkey_pkg, &$list<string> shares, &$buf[u8] msg) -> Result[$buf[u8, 64], string];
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

```

---

## 5. PyCA Diffie–Hellman (`dh`), Elliptic Curves (`ec`), `ed25519`/`ed448`/`x25519`/`x448`, `utils` & `Bn254`/`MuSig2`

> Complete PyCA `cryptography.hazmat.primitives.asymmetric.{dh, ec, ed25519, ed448, x25519, x448, utils}` surface in `$std::crypto::dh` and `$std::crypto::ecc`, plus BN254 pairing and BIP-327 MuSig2 threshold Schnorr.

```vetra
# ==========================================
# A. PyCA Diffie-Hellman (asymmetric.dh)
# ==========================================
$cls: "DHParameterNumbers" {
    $static $method: "new"(Vec<u8> p, Vec<u8> g, Option<Vec<u8>> q <- None) -> DHParameterNumbers;
    $mtd:"parameters"(&self) -> DHParameters;
}

$cls: "DHPublicNumbers" {
    $static $method: "new"(Vec<u8> y, &DHParameterNumbers parameter_numbers) -> DHPublicNumbers;
    $mtd:"public_key"(&self) -> DHPublicKey;
}

$cls: "DHPrivateNumbers" {
    $static $method: "new"(Vec<u8> x, &DHPublicNumbers public_numbers) -> DHPrivateNumbers;
    $mtd:"private_key"(&self) -> DHPrivateKey;
}

$cls: "DHParameters" {
    $mtd:"generate_private_key"(&self) -> DHPrivateKey;
    $mtd:"parameter_bytes"(&self, Encoding encoding, ParameterFormat format) -> Vec<u8>;
    $mtd:"parameter_numbers"(&self) -> DHParameterNumbers;
}

$cls: "DHPublicKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"parameters"(&self) -> DHParameters;
    $mtd:"public_numbers"(&self) -> DHPublicNumbers;
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"eq"(&self, &DHPublicKey other) -> bool;
}

$cls: "DHPrivateKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> DHPublicKey;
    $mtd:"parameters"(&self) -> DHParameters;
    $mtd:"exchange"[$const_time](&self, &DHPublicKey peer_public_key) -> Result[Vec<u8>, InvalidKey];
    $mtd:"private_numbers"(&self) -> DHPrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
}

$fn:"dh_generate_parameters"(u32 generator, u32 key_size) -> Result[DHParameters, InvalidKey];

$cls: "GroupDh" {
    $static $method: "rfc7919"(FfdheGroupSize size) -> DHParameters;
}

# ==========================================
# B. PyCA Elliptic Curves, Named Curves, ECDH & ECDSA (asymmetric.ec)
# ==========================================
$trait: EllipticCurve {
    $fn:"name"(&self) -> str;
    $fn:"key_size"(&self) -> usize;
}

$cls: "SECP192R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp192r1"; }       $mtd:"key_size"() -> usize { $ret 192usize; } }
$cls: "SECP224R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp224r1"; }       $mtd:"key_size"() -> usize { $ret 224usize; } }
$cls: "SECP256R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256r1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECP384R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp384r1"; }       $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "SECP521R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp521r1"; }       $mtd:"key_size"() -> usize { $ret 521usize; } }
$cls: "SECP256K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256k1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECT163K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163k1"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233k1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283k1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409k1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571k1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "SECT163R2"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163r2"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233r1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283r1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409r1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571r1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "BrainpoolP256R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP256r1"; } $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "BrainpoolP384R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP384r1"; } $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "BrainpoolP512R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP512r1"; } $mtd:"key_size"() -> usize { $ret 512usize; } }

$trait: EllipticCurveSignatureAlgorithm {
    $fn:"algorithm"(&self) -> &dyn HashAlgorithm;
}

$cls: "Prehashed" {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Prehashed;
    $mtd:"digest_size"(&self) -> usize;
}

$cls: "ECDSA" $impl EllipticCurveSignatureAlgorithm {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> ECDSA;
    $static $method: "new_prehashed"(&Prehashed prehashed) -> ECDSA;
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"deterministic"(&self, bool enable) -> ECDSA;
}

$cls: "ECDH" {
    $static $method: "exchange"(&EllipticCurvePrivateKey priv_key, &EllipticCurvePublicKey peer_pub) -> Result[Vec<u8>, InvalidKey];
}

$cls: "EllipticCurvePublicNumbers" {
    $static $method: "new"(Vec<u8> x, Vec<u8> y, &dyn EllipticCurve curve) -> EllipticCurvePublicNumbers;
    $mtd:"public_key"(&self) -> Result[EllipticCurvePublicKey, InvalidKey];
}

$cls: "EllipticCurvePrivateNumbers" {
    $static $method: "new"(Vec<u8> private_value, &EllipticCurvePublicNumbers public_numbers) -> EllipticCurvePrivateNumbers;
    $mtd:"private_key"(&self) -> Result[EllipticCurvePrivateKey, InvalidKey];
}

$cls: "EllipticCurvePublicKey" {
    $mtd:"curve"(&self) -> &dyn EllipticCurve;
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_numbers"(&self) -> EllipticCurvePublicNumbers;
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"verify"(&self, &$buf[u8] signature, &$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Result[void, InvalidSignature];
    $static $method: "from_encoded_point"(&dyn EllipticCurve curve, &$buf[u8] data) -> Result[EllipticCurvePublicKey, InvalidKey];
    $mtd:"eq"(&self, &EllipticCurvePublicKey other) -> bool;
}

$cls: "EllipticCurvePrivateKey" {
    $mtd:"curve"(&self) -> &dyn EllipticCurve;
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> EllipticCurvePublicKey;
    $mtd:"exchange"[$const_time](&self, &ECDH algorithm, &EllipticCurvePublicKey peer_public_key) -> Result[Vec<u8>, InvalidKey];
    $mtd:"sign"[$const_time](&self, &$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Vec<u8>;
    $mtd:"private_numbers"(&self) -> EllipticCurvePrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
}

$fn:"ec_generate_private_key"(&dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, UnsupportedAlgorithm];
$fn:"ec_derive_private_key"(Vec<u8> private_value, &dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, InvalidKey];
$fn:"get_curve_for_oid"(&ObjectIdentifier oid) -> Result[Box<dyn EllipticCurve>, UnsupportedAlgorithm];
$fn:"encode_dss_signature"(Vec<u8> r, Vec<u8> s) -> Vec<u8>;
$fn:"decode_dss_signature"(&$buf[u8] signature) -> Result[(Vec<u8>, Vec<u8>), InvalidSignature];

# ==========================================
# C. PyCA Edwards & Montgomery Key Classes (ed25519 / ed448 / x25519 / x448)
# ==========================================
$cls: "Ed25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"public_bytes_raw"(&self) -> Vec<u8>;
    $mtd:"verify"(&self, &$buf[u8, 64] signature, &$buf[u8] data) -> Result[void, InvalidSignature];
}
$cls: "Ed25519PrivateKey" {
    $static $method: "generate"() -> Ed25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PrivateKey, InvalidKey];
    $mtd:"public_key"(&self) -> Ed25519PublicKey;
    $mtd:"sign"[$const_time](&self, &$buf[u8] data) -> Vec<u8>;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
    $mtd:"private_bytes_raw"(&self) -> Vec<u8>;
}

$cls: "Ed448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 57] data) -> Result[Ed448PublicKey, InvalidKey];
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"public_bytes_raw"(&self) -> Vec<u8>;
    $mtd:"verify"(&self, &$buf[u8, 114] signature, &$buf[u8] data) -> Result[void, InvalidSignature];
}
$cls: "Ed448PrivateKey" {
    $static $method: "generate"() -> Ed448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 57] data) -> Result[Ed448PrivateKey, InvalidKey];
    $mtd:"public_key"(&self) -> Ed448PublicKey;
    $mtd:"sign"[$const_time](&self, &$buf[u8] data) -> Vec<u8>;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
    $mtd:"private_bytes_raw"(&self) -> Vec<u8>;
}

$cls: "X25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[X25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"public_bytes_raw"(&self) -> Vec<u8>;
}
$cls: "X25519PrivateKey" {
    $static $method: "generate"() -> X25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[X25519PrivateKey, InvalidKey];
    $mtd:"public_key"(&self) -> X25519PublicKey;
    $mtd:"exchange"[$const_time](&self, &X25519PublicKey peer_public_key) -> Result[Vec<u8>, InvalidKey];
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
    $mtd:"private_bytes_raw"(&self) -> Vec<u8>;
}

$cls: "X448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 56] data) -> Result[X448PublicKey, InvalidKey];
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"public_bytes_raw"(&self) -> Vec<u8>;
}
$cls: "X448PrivateKey" {
    $static $method: "generate"() -> X448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 56] data) -> Result[X448PrivateKey, InvalidKey];
    $mtd:"public_key"(&self) -> X448PublicKey;
    $mtd:"exchange"[$const_time](&self, &X448PublicKey peer_public_key) -> Result[Vec<u8>, InvalidKey];
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
    $mtd:"private_bytes_raw"(&self) -> Vec<u8>;
}

# ==========================================
# D. Pairing-Friendly BN254 & BIP-327 MuSig2
# ==========================================
$cls: "Bn254" {
    $static $method: "g1_mul"(Vec<u8> pt, Vec<u8> scalar) -> Vec<u8>;
    $static $method: "g2_mul"(Vec<u8> pt, Vec<u8> scalar) -> Vec<u8>;
    $static $method: "pairing_check"(Vec<Vec<u8>> g1_pts, Vec<Vec<u8>> g2_pts) -> bool;
}

$cls: "MuSig2" {
    $static $method: "key_agg"(Vec<Vec<u8>> pubkeys) -> Result[Vec<u8>, InvalidKey];
    $static $method: "nonce_gen"(Vec<u8> sec_key, Vec<u8> agg_pk, Vec<u8> msg) -> (Vec<u8>, Vec<u8>);
    $static $method: "partial_sign"(Vec<u8> sec_nonce, Vec<u8> sec_key, Vec<u8> agg_nonce, Vec<Vec<u8>> pubkeys, Vec<u8> msg) -> Vec<u8>;
    $static $method: "partial_sig_agg"(Vec<Vec<u8>> partial_sigs, Vec<u8> agg_nonce) -> Result[Vec<u8>, InvalidSignature];
}

$export: {
    FfdheGroupSize, FfdheGroup, X25519, X448, HpkeMode, HpkeContext,
    EllipticCurveId, WeierstrassPoint, Ristretto255, BlsG1Point, BlsG2Point,
    BlsSig, Bls12_381, Ecdsa, Ed25519Signer, SchnorrBip340, FrostThreshold,
    VrfOutput, VrfProof, EcVrf,
    DHParameterNumbers, DHPublicNumbers, DHPrivateNumbers, DHParameters, DHPublicKey, DHPrivateKey,
    dh_generate_parameters, GroupDh,
    EllipticCurve, EllipticCurveSignatureAlgorithm, Prehashed, ECDSA, ECDH,
    SECP192R1, SECP224R1, SECP256R1, SECP384R1, SECP521R1, SECP256K1,
    SECT163K1, SECT233K1, SECT283K1, SECT409K1, SECT571K1,
    SECT163R2, SECT233R1, SECT283R1, SECT409R1, SECT571R1,
    BrainpoolP256R1, BrainpoolP384R1, BrainpoolP512R1,
    EllipticCurvePublicNumbers, EllipticCurvePrivateNumbers, EllipticCurvePublicKey, EllipticCurvePrivateKey,
    ec_generate_private_key, ec_derive_private_key, get_curve_for_oid,
    encode_dss_signature, decode_dss_signature,
    Ed25519PublicKey, Ed25519PrivateKey, Ed448PublicKey, Ed448PrivateKey,
    X25519PublicKey, X25519PrivateKey, X448PublicKey, X448PrivateKey,
    Bn254, MuSig2,
    $state_ecc_session_idle, $state_ecc_point_validated,
    $state_ecc_montgomery_ladder_exec, $state_ecc_frost_dkg_committed,
    $state_ecc_frost_shares_aggregated, $state_ecc_invalid_curve_fault,
    EccAndFrostThresholdStateMachine
};
```

---

# 6. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::dh`, `ecc`)

## 1. Error Taxonomy (`DhEccError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DhEccError` -> `@error_band("E7470..E7489")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7470..E7489")
$enum: DhEccError : u16 {
    InvalidKey           = 7470,   # wrong length, scalar == 0 or >= order, or off-curve / small-subgroup point
    InvalidSignature     = 7471,   # DER/raw signature malformed, non-canonical S, or verification failed
    SmallSubgroup        = 7472,   # X25519/X448 all-zero shared secret or BLS12-381 point not in prime-order G1/G2
    UnsupportedCurve     = 7473,   # unknown OID or curve disabled by fips_only profile (e.g. SECP256K1/Ed25519 under strict FIPS)
    HpkeSeqOverflow      = 7474,   # HPKE AEAD sequence counter reached 2^64 - 1
    FrostThresholdFault  = 7475,   # duplicate participant_id, < t shares, or invalid Feldman VSS commitment
    MuSig2NonceFault     = 7476    # zero aggregate nonce or partial signature verification failure
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Zeroization | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `DHParameters` / `FfdheGroup` | Immutable safe-prime `(p, g, q)` | `Send + Sync`; share across threads | `dh_generate_parameters` O(bits³); `exchange` O(bits³) | Prefer `GroupDh::rfc7919` over ad-hoc generation |
| `X25519PrivateKey` / `X448PrivateKey` | Locked 32B/56B scalar, `$secure_zero` on `$drop` | `&self` for `exchange`/`public_key`: safe to share | O(1) fixed-time Montgomery ladder (~45 µs X25519) | Clamping & all-zero shared-secret check mandatory |
| `HpkeContext` | Owns AEAD key + 64-bit sequence counter in locked memory | `&mut self` for `seal`/`open` (strictly sequential nonce) | O(len) per message + O(1) setup | `setup_sender`/`setup_receiver` zeroize ephemeral KEM secret |
| `EllipticCurvePrivateKey` | Locked scalar; no `Copy` | `&self` for `sign`/`exchange` | P-256 ~50 µs; P-384 ~180 µs; P-521 ~400 µs | `sign` uses RFC 6979 deterministic nonce by default |
| `Ed25519PrivateKey` / `Ed448PrivateKey` | Locked seed + derived prefix; zeroed on `$drop` | `&self` for `sign` | Ed25519 sign ~25 µs, verify ~65 µs | `verify_strict` enforces canonical `S < L` and cofactor clearing |
| `Bls12_381` | Stateless static methods over compressed G1 (48B) / G2 (96B) | `Send + Sync` | Pairing ~1.2 ms; multi-pairing amortizes final exponentiation | Proofs-of-Possession (`sign_pop`) prevent rogue-key attacks |
| `FrostThreshold` / `MuSig2` | Round state owned per signer; secret nonces **single-use** | `&mut` per round | O(n) in participants | `MuSig2::partial_sign` consumes/zeroes `sec_nonce` to prevent reuse |

## 3. Normative Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| X25519 / X448 all-zero shared secret | Always rejected with `Err(InvalidKey)` / `Err(SmallSubgroup)` per RFC 7748 §6.1 |
| Weierstrass SEC1 point decoding (`from_encoded_point`) | Validates prefix (`0x02`/`0x03`/`0x04`), field bounds `< p`, curve equation $y^2 = x^3 + ax + b$, and non-infinity; rejects invalid points |
| ECDSA signature malleability | `sign_rfc6979` normalizes $s \le n/2$ (low-S); `verify` accepts standard DER and checks $0 < r, s < n$ |
| `Ed25519Signer::verify_strict` | Rejects small-order public keys/R, non-canonical $S \ge \ell$, and trailing bytes |
| `DHParameters` validation | Rejects `p` composite, `g < 2`, or `key_size < 2048` in default profile |
| `Bls12_381::aggregate_signatures([])` | Empty signature list returns `Err(InvalidKey)` |
| `HpkeContext::seal` after $2^{64}-1$ messages | Returns `Err(HpkeSeqOverflow)` and refuses to encrypt |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::dh`, `ecc`) | C (`OpenSSL 3`) | C++ (`Botan 3`) | Python (`cryptography`) | Rust (`ring` / `Dalek` / `RustCrypto`) | Java (`JCA` / `BouncyCastle`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| X25519 / X448 | `X25519PrivateKey`, `X448PrivateKey` | `EVP_PKEY_X25519` | `Curve25519_PrivateKey` | `asymmetric.x25519` | `x25519_dalek` / `ring::agreement` | `XECPrivateKey` (`X25519`) |
| Ed25519 / Ed448 | `Ed25519PrivateKey`, `Ed448PrivateKey` | `EVP_PKEY_ED25519` | `Ed25519_PrivateKey` | `asymmetric.ed25519` | `ed25519_dalek` | `EdECPrivateKey` (`Ed25519`) |
| ECDSA / ECDH | `ECDSA`, `ECDH`, `EllipticCurve*` | `EVP_PKEY_EC` | `ECDSA_PrivateKey` | `asymmetric.ec` | `p256` / `k256` / `ring::signature` | `ECPrivateKey` / `Signature` |
| HPKE (RFC 9180) | `HpkeContext` | `OSSL_HPKE_CTX` | `HPKE` | `hpke` (3rd-party) | `hpke` crate | `HPKE` (BC) |
| BLS12-381 | `Bls12_381` | `blst` (C) | N/A | `py_ecc` / `blspy` | `blst` / `bls12_381` | `jblst` |

## 5. Platform Notes & Test / Benchmark Guidance

- **ISA Acceleration**: x86-64 uses `BMI2`/`ADX` (`mulx`, `adcx`, `adox`) for Curve25519/P-256/secp256k1/BLS12-381 field arithmetic; ARM64 uses `UMULH`/NEON 4-way parallel Edwards; portable constant-time 64-bit limbs otherwise.
- **Wycheproof & RFC KATs**: Run Project Wycheproof ECDH, ECDSA, and EdDSA edge-case test vectors (small-order points, twist points, high-S, non-canonical DER) in `$test`.

```vetra
$test: "x25519_rejects_all_zero_peer_key" {
    $var: Ed25519PrivateKey ed_sk <- Ed25519PrivateKey::generate();
    $var: X25519PrivateKey sk <- X25519PrivateKey::generate();
    $var: X25519PublicKey zero_pk <- X25519PublicKey::from_public_bytes(&[0u8; 32])?;
    assert_true(sk.exchange(&zero_pk).is_err());
    $var: $buf[u8] sig <- ed_sk.sign(b"vetra-test");
    assert_true(ed_sk.public_key().verify(&sig, b"vetra-test").is_ok());
}

$bench: "ed25519_sign_and_verify" {
    $var: Ed25519PrivateKey sk <- Ed25519PrivateKey::generate();
    $var: Ed25519PublicKey pk <- sk.public_key();
    $var: $buf[u8] sig <- sk.sign(b"benchmark-payload-64-bytes");
    pk.verify(&sig, b"benchmark-payload-64-bytes")?;
}
```
