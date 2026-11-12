# STANDARD CRYPTOGRAPHIC MATH, FINITE FIELDS & CSPRNG LIBRARY ($std::crypto::math, rng)

- **NOTE**: This specification defines **`$std::crypto::math`** and **`$std::crypto::rng`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides constant-time (`$const_time`) fixed-width multi-precision integers `CtBigUint<LIMBS>`, **Montgomery CIOS** & **Barrett** modular reduction, **Montgomery ladder `pow_mod`**, Bernstein–Yang (`divstep`) constant-time modular inverse, Prime Fields $\mathbb{F}_p$, Tower Extension Fields $\mathbb{F}_{p^2}/\mathbb{F}_{p^6}/\mathbb{F}_{p^{12}}$, Binary Fields $\mathbb{F}_{2^m}$ (`CLMUL`/`PMULL`), **Number-Theoretic Transform (`NttPlan`)**, `Baillie-PSW` primality testing, Tonelli–Shanks modular roots; plus **NIST SP 800-90A/B/C CSPRNGs (`OsCsprng`, `CtrDrbgAes256`, `HmacDrbgSha512`, `ChaCha20Rng`)**, continuous entropy health monitors, unbiased uniform rejection sampling, and CSPRNG Fisher–Yates shuffles.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. CONSTANT-TIME BIGINT & MODULAR ARITHMETIC (`$std::crypto::math`)

## 1. Fixed-Width `CtBigUint<LIMBS>` & Side-Channel-Free Montgomery Arithmetic

```vetra
# 64-bit limb count compile-time constant (e.g., 4=256-bit, 8=512-bit, 32=2048-bit, 64=4096-bit)
$struct: CtBigUint<const LIMBS: u32> {
    $arr[u64, LIMBS]: limbs_le; # Little-endian u64 limbs

    $fn:"zero"() -> CtBigUint<LIMBS>;
    $fn:"from_be_bytes"(&$buf[u8] be) -> Result<CtBigUint<LIMBS>, string>;
    $fn:"to_be_bytes"($self_ref) -> $buf[u8];
    $fn:"ct_eq"[$const_time]($self_ref, &$self other) -> bool;
    $fn:"ct_cswap"[$const_time](bool swap, &mut $self a, &mut $self b) -> void;
    $fn:"adc"[$const_time]($self_ref, &$self rhs) -> ($self, u64); # (sum, carry)
    $fn:"sbb"[$const_time]($self_ref, &$self rhs) -> ($self, u64); # (diff, borrow)
    $fn:"mul_wide"[$const_time]($self_ref, &$self rhs) -> CtBigUint<{LIMBS * 2}>;
    $fn:"barrett_reduce"[$const_time](&CtBigUint<{LIMBS * 2}> wide, &$self modulus, &$self mu) -> $self;
    $fn:"montgomery_mul"[$const_time]($self_ref, &$self rhs, &$self modulus, u64 n0_inv) -> $self;
    $fn:"pow_mod_ladder"[$const_time]($self_ref, &$self exp, &$self modulus) -> $self; # Always runs full bit-loop
    $fn:"inv_mod_divstep"[$const_time]($self_ref, &$self modulus) -> Option<$self>;     # Bernstein-Yang
}
```

## 2. Finite Fields ($\mathbb{F}_p$, $\mathbb{F}_{p^k}$, $\mathbb{F}_{2^m}$), `NTT` & Primality Testing

```vetra
$struct: PrimeField<const MOD_HEX: string> {
    CtBigUint<8> mont_rep;
    $fn:"add"[$const_time]($self_ref, &$self rhs) -> $self;
    $fn:"sub"[$const_time]($self_ref, &$self rhs) -> $self;
    $fn:"mul"[$const_time]($self_ref, &$self rhs) -> $self;
    $fn:"inv"[$const_time]($self_ref) -> Option<$self>;
    $fn:"sqrt_tonelli_shanks"($self_ref) -> Option<$self>;
    $fn:"legendre_symbol"($self_ref) -> i8; # +1, -1, 0
}

# Towering extensions for BLS12-381 & BN254 bilinear pairings
$struct: Fp2  { $arr[CtBigUint<6>, 2]: c;  $fn:"mul"[$const_time]($self_ref, &Fp2 rhs) -> Fp2; }
$struct: Fp6  { $arr[Fp2, 3]: c;           $fn:"mul"[$const_time]($self_ref, &Fp6 rhs) -> Fp6; }
$struct: Fp12 { $arr[Fp6, 2]: c;           $fn:"cyclotomic_exp"[$const_time]($self_ref, &$buf[u8] scalar) -> Fp12; }

$class: "GaloisBinaryField" {
    # Carry-less PCLMULQDQ / ARM PMULL GF(2^128) & GF(2^m) polynomial multiplication
    $fn:"gf128_mul_clmul"[$const_time](u128 a, u128 b) -> u128;
    $fn:"gf256_inv"[$const_time](u8 x) -> u8; # AES S-Box field inverse
}

$class: "NttPlan" {
    # Fast O(N log N) Number-Theoretic Transform over friendly prime Z_q (Kyber 3329, Dilithium 8380417, Goldilocks)
    $fn:"new"(u32 degree_pow2, u64 prime_q, u64 primitive_root) -> Result<NttPlan, string>;
    $fn:"forward_ntt"($self_ref, &mut $list<u64> coeffs) -> void;
    $fn:"inverse_ntt"($self_ref, &mut $list<u64> evals) -> void;
    $fn:"pointwise_poly_mul"($self_ref, &$list<u64> a_hat, &$list<u64> b_hat) -> $list<u64>;
}

$class: "PrimeGen" {
    $fn:"is_probable_prime_bpsw"(CtBigUint<16> &n) -> bool; # Baillie-PSW (Miller-Rabin + strong Lucas)
    $fn:"generate_safe_prime"(u32 bit_length, &mut OsCsprng rng) -> Result<CtBigUint<32>, string>;
    $fn:"next_prime"(CtBigUint<16> &start) -> CtBigUint<16>;
    $fn:"gcd_ct"[$const_time](CtBigUint<16> &a, CtBigUint<16> &b) -> CtBigUint<16>;
    $fn:"lcm"(CtBigUint<16> &a, CtBigUint<16> &b) -> CtBigUint<32>;
    $fn:"mod_exp_crt"[$const_time](CtBigUint<16> &base, CtBigUint<16> &dp, CtBigUint<16> &dq, CtBigUint<16> &p, CtBigUint<16> &q, CtBigUint<16> &qinv) -> Result<CtBigUint<32>, string>; # Garner CRT + fault verify
    $fn:"jacobi_symbol"(CtBigUint<16> &a, CtBigUint<16> &n) -> i8;
}
```

## 3. Python `secrets` Stdlib CSPRNG Parity (`$std::crypto::rng` / `Secrets`)

```vetra
$cls: "Secrets" {
    $static $field: u32 DEFAULT_ENTROPY; # 32 bytes
    $static $method: "token_bytes"(Option[u32] nbytes <- None) -> Zeroizing[$buf[u8]];
    $static $method: "token_hex"(Option[u32] nbytes <- None) -> str;
    $static $method: "token_urlsafe"(Option[u32] nbytes <- None) -> str;
    $static $method: "randbelow"(u64 exclusive_upper_bound) -> u64;
    $static $method: "randbits"(u32 k) -> CtBigUint[4];
    $static $method: "choice"[T](&$list[T] sequence) -> Result[&T, str];
    $static $method: "compare_digest"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
}
```

---

# 2. CRYPTOGRAPHIC RANDOM NUMBER GENERATORS (`$std::crypto::rng`)

## 1. Hardware Entropy, NIST SP 800-90A DRBGs & Continuous Health Tests

```vetra
$class: "OsCsprng" {
    # Combines kernel CSPRNG (getrandom / BCryptGenRandom) + hardware RDSEED/RNDR
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] dest) -> Result<void, string>;
    $fn:"next_u64"(&mut $self) -> u64;
    $fn:"uniform_range_u64"(&mut $self, u64 low_inc, u64 high_exc) -> u64; # Lemire rejection (zero modulo bias)
    $fn:"shuffle<T>"(&mut $self, &mut $list<T> items) -> void;              # Fisher-Yates CSPRNG
}

$class: "CtrDrbgAes256" {
    # NIST SP 800-90A AES-256-CTR DRBG with derivation function & mandatory reseed tracking
    $fn:"from_entropy"(bool prediction_resistance) -> Result<CtrDrbgAes256, string>;
    $fn:"reseed"(&mut $self, &$buf[u8] additional_input) -> Result<void, string>;
    $fn:"generate"(&mut $self, &mut $buf[u8] out, &$buf[u8] add_input) -> Result<void, string>;
}

$class: "HmacDrbgSha512" {
    # Used for RFC 6979 deterministic ECDSA nonces & FIPS 140-3 DRBG
    $fn:"new"(&$buf[u8] entropy, &$buf[u8] personalization) -> HmacDrbgSha512;
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] out) -> void;
}

$class: "ChaCha20Rng" {
    $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha20Rng;
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] out) -> void;
}
```

## 2. NIST SP 800-90B Entropy Health Monitor & DRBG Lifecycle (`$stmac`)

```vetra
$struct: $state_rng_unseeded       { bool health_self_test_passed; }
$struct: $state_rng_seeded_ready   { u64 reseed_counter; u32 health_rct_failures; }
$struct: $state_rng_reseed_needed  { u64 calls_since_reseed; }
$struct: $state_rng_health_fault   { string sp800_90b_error; }

$stmac: ($name <- "crypto_drbg_health_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_rng_unseeded, $struct:$state_rng_seeded_ready,
        $struct:$state_rng_reseed_needed, $struct:$state_rng_health_fault
    ];
    $init: $struct:$state_rng_unseeded;
    $transition: (from: $state_rng_unseeded,     to: $state_rng_seeded_ready,  on: seed_ok, if: $state_rng_unseeded.health_self_test_passed === true);
    $transition: (from: $state_rng_seeded_ready, to: $state_rng_reseed_needed, on: reseed_limit_reached);
    $transition: (from: $state_rng_reseed_needed,to: $state_rng_seeded_ready,  on: reseed_ok);
    $transition: (from: *,                       to: $state_rng_health_fault,  on: rct_or_apt_failure);
}

$class: "EntropyHealthMonitor" {
    # NIST SP 800-90B Repetition Count Test (RCT) & Adaptive Proportion Test (APT)
    $fn:"new"(u32 alpha_cutoff) -> EntropyHealthMonitor;
    $fn:"feed_sample"(&mut $self, u64 raw_noise_word) -> bool; # false halts DRBG output immediately
}

$test: "crypto_math_montgomery_and_ntt_smoke" {
    $var: NttPlan plan <- NttPlan::new(4u, 3329u64, 17u64)?;
    $var: $list<u64> coeffs <- [1, 2, 3, 4];
    $var: $list<u64> orig <- [1, 2, 3, 4];
    plan.forward_ntt(&mut coeffs);
    plan.inverse_ntt(&mut coeffs);
    assert_eq(coeffs, orig);
}
```

---

# 3. EXTENDED DRBG STATES, CONSTANT-TIME MONTGOMERY PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_rng_kat_self_testing {
    u32 nist_kat_vector_index;
    bool kat_passed;
}

$struct: $state_rng_zeroized_shutdown {
    bool state_v_and_key_k_wiped;
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_ct_montgomery_ntt_pipeline"(&mut NttPlan plan, &mut $list<u64> poly_a, &mut $list<u64> poly_b) -> $list<u64> {
    $pl: (serial, SIME) {
        $stage: "cooley_tukey_forward_ntt" {
            plan.forward_ntt(poly_a);
            plan.forward_ntt(poly_b);
        }
        $stage: "gentleman_sande_pointwise_and_intt" {
            # Pointwise modular multiplication in NTT domain
        }
    }
    $ret plan.pointwise_poly_mul(poly_a, poly_b);
}

$export: {
    CtBigUint, PrimeField, Fp2, Fp6, Fp12, GaloisBinaryField,
    NttPlan, PrimeGen, OsCsprng, CtrDrbgAes256, HmacDrbgSha512,
    ChaCha20Rng, EntropyHealthMonitor, Secrets, crypto_drbg_health_fsm,
    $state_rng_unseeded, $state_rng_seeded_ready, $state_rng_reseed_needed,
    $state_rng_health_fault, $state_rng_kat_self_testing, $state_rng_zeroized_shutdown,
    execute_ct_montgomery_ntt_pipeline
};
```
