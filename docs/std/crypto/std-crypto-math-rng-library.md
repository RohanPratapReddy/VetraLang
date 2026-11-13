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
    $fn:"from_be_bytes"(&$buf[u8] be) -> Result[CtBigUint<LIMBS>, string];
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
    $fn:"new"(u32 degree_pow2, u64 prime_q, u64 primitive_root) -> Result[NttPlan, string];
    $fn:"forward_ntt"($self_ref, &mut $list<u64> coeffs) -> void;
    $fn:"inverse_ntt"($self_ref, &mut $list<u64> evals) -> void;
    $fn:"pointwise_poly_mul"($self_ref, &$list<u64> a_hat, &$list<u64> b_hat) -> $list<u64>;
}

$class: "PrimeGen" {
    $fn:"is_probable_prime_bpsw"(CtBigUint<16> &n) -> bool; # Baillie-PSW (Miller-Rabin + strong Lucas)
    $fn:"generate_safe_prime"(u32 bit_length, &mut OsCsprng rng) -> Result[CtBigUint<32>, string];
    $fn:"next_prime"(CtBigUint<16> &start) -> CtBigUint<16>;
    $fn:"gcd_ct"[$const_time](CtBigUint<16> &a, CtBigUint<16> &b) -> CtBigUint<16>;
    $fn:"lcm"(CtBigUint<16> &a, CtBigUint<16> &b) -> CtBigUint<32>;
    $fn:"mod_exp_crt"[$const_time](CtBigUint<16> &base, CtBigUint<16> &dp, CtBigUint<16> &dq, CtBigUint<16> &p, CtBigUint<16> &q, CtBigUint<16> &qinv) -> Result[CtBigUint<32>, string]; # Garner CRT + fault verify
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
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] dest) -> Result[void, string];
    $fn:"next_u64"(&mut $self) -> u64;
    $fn:"uniform_range_u64"(&mut $self, u64 low_inc, u64 high_exc) -> u64; # Lemire rejection (zero modulo bias)
    $fn:"shuffle<T>"(&mut $self, &mut $list<T> items) -> void;              # Fisher-Yates CSPRNG
}

$class: "CtrDrbgAes256" {
    # NIST SP 800-90A AES-256-CTR DRBG with derivation function & mandatory reseed tracking
    $fn:"from_entropy"(bool prediction_resistance) -> Result[CtrDrbgAes256, string];
    $fn:"reseed"(&mut $self, &$buf[u8] additional_input) -> Result[void, string];
    $fn:"generate"(&mut $self, &mut $buf[u8] out, &$buf[u8] add_input) -> Result[void, string];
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

---

# 4. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, EDGE CASES, RNG TRAITS, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::math`, `rng`)

## 1. Error Taxonomy (`MathRngError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MathRngError` -> `@error_band("E7530..E7549")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7530..E7549")
$enum: MathRngError : u16 {
    InvalidLength       = 7530,   # from_be_bytes input longer than LIMBS*8 bytes
    NonCanonical        = 7531,   # value >= modulus where a reduced value is required
    NotInvertible       = 7532,   # gcd(a, m) != 1 in inv_mod_divstep / PrimeField::inv
    EvenModulus         = 7533,   # Montgomery requires odd modulus (n0_inv undefined)
    BadNttParams        = 7534,   # degree not power of two, or q != 1 (mod 2N), or root order wrong
    EntropyUnavailable  = 7535,   # getrandom / BCryptGenRandom / RDSEED all failed
    HealthTestFailed    = 7536,   # SP 800-90B RCT/APT tripped; generator halted
    ReseedRequired      = 7537,   # DRBG generate() past reseed_interval (2^48 calls CTR_DRBG, 2^48 HMAC_DRBG)
    RequestTooLarge     = 7538,   # single generate() > 2^19 bits per SP 800-90A (65536 bytes)
    BoundZero           = 7539    # randbelow(0) / uniform_range with low >= high
}

$struct: MathRngFault { MathRngError kind; string where_fn; Option[u64] detail; }
```

## 2. Ownership, Thread-Safety & Complexity Matrix

| Type | Ownership / Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `CtBigUint<LIMBS>` | Stack value (`LIMBS*8` bytes), `Copy`; zeroed by `$secure_zero` when wrapped in `Zeroizing` | Immutable value type, `Send + Sync` | `adc`/`sbb`/`ct_eq` O(L); `mul_wide` O(L²); `montgomery_mul` O(L²) | Never heap-allocates; safe to hold in `$tier1_secure_sram` |
| `PrimeField<MOD>` | Stack, Montgomery form | `Send + Sync` | `add`/`sub` O(L); `mul` O(L²); `inv` O(L² · bits) via divstep | `sqrt_tonelli_shanks` is **variable-time** (public inputs only) |
| `NttPlan` | Heap twiddle tables (`N` u64), shared via `Shared<NttPlan>` | `forward_ntt` takes `&self`: concurrent use of one plan is safe; polynomial buffer is exclusive `&mut` | O(N log N) | Plan construction O(N) |
| `PrimeGen` | Stateless static methods | Safe; RNG argument is `&mut` exclusive | `generate_safe_prime(2048)` ≈ seconds; parallelizes across `$routine` workers | Not constant time (public output) |
| `OsCsprng` | Zero-sized handle; kernel holds state | `Send + Sync`; each call is atomic w.r.t. the kernel pool | O(n) bytes | Falls back RDSEED → `getrandom(2)` → `/dev/urandom` (never blocks after boot seeding) |
| `CtrDrbgAes256` / `HmacDrbgSha512` | Owns key `K` and value `V` in locked memory; zeroized on `$drop` | `&mut self`: one owner; wrap in `Mutex` to share, or use per-`$routine` clones seeded via `reseed` | O(n) | Fork/clone safety: a cloned DRBG **must** reseed before use (`E_RNG_FORK_UNSAFE` is returned as `ReseedRequired`) |
| `ChaCha20Rng` | Owns 32-byte seed + 64-byte block counter state | `&mut self` | O(n) | Deterministic: **not** for secrets unless seeded from `OsCsprng` |

## 3. Edge Cases & Normative Behaviors

| Case | Required behavior |
| :--- | :--- |
| `from_be_bytes` with leading zero bytes | Accepted; value left-padded; length `<= LIMBS*8` required, else `InvalidLength` |
| `montgomery_mul` with even `modulus` | Compile-time `const` check when modulus is literal; otherwise `Err(EvenModulus)` from `ModCtx::new` |
| `inv_mod_divstep(0, m)` | `None` (never panics); runs full fixed iteration count `ceil((49*bits+57)/17)` regardless |
| `pow_mod_ladder` with `exp == 0` | Returns `1 mod m`; loop still executes `bits(exp_width)` iterations |
| `uniform_range_u64(lo, hi)` where `hi <= lo` | `Err(BoundZero)` on the `Result` variants; the `u64`-returning form `$panic`s with `BoundZero` |
| `Secrets::randbelow(1)` | Returns `0` without consuming entropy |
| NTT length 1 | Identity transform |
| `shuffle` of 0 or 1 items | No-op, consumes no entropy |
| DRBG output after `$drop` | Impossible (move semantics); state buffers overwritten with `0x00` then `0xFF` then `0x00` |

## 4. Additional APIs (Rust `rand_core`, Java `SecureRandom`, C++ `<random>`, Python `random.SystemRandom` Mapping)

```vetra
# Rust rand_core::{RngCore, CryptoRng, SeedableRng, TryRngCore} / C++ UniformRandomBitGenerator
$trait: CryptoRngCore {
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] dest) -> void;
    $fn:"try_fill_bytes"(&mut $self, &mut $buf[u8] dest) -> Result[void, MathRngError];
    $fn:"next_u32"(&mut $self) -> u32;
    $fn:"next_u64"(&mut $self) -> u64;
}

# Marker: only types certified for secret generation implement CryptoRngCore (ChaCha20Rng does only via ReseedingCsprng)
$class: "ReseedingCsprng" {
    # rand::rngs::ReseedingRng analogue: wraps any CryptoRngCore core and reseeds from OsCsprng every `threshold` bytes
    $fn:"new"(ChaCha20Rng core, u64 threshold_bytes) -> ReseedingCsprng;
    $fn:"fill_bytes"(&mut $self, &mut $buf[u8] dest) -> void;
    $fn:"force_reseed"(&mut $self) -> Result[void, MathRngError];
}

$class: "CtOps" {
    # subtle::{Choice, ConditionallySelectable, ConstantTimeLess} analogue
    $static $fn:"ct_select"[$const_time](bool choice, &CtBigUint[4] a, &CtBigUint[4] b) -> CtBigUint[4];
    $static $fn:"ct_is_zero"[$const_time](&CtBigUint[4] a) -> bool;
    $static $fn:"ct_lt"[$const_time](&CtBigUint[4] a, &CtBigUint[4] b) -> bool;
    $static $fn:"ct_gt"[$const_time](&CtBigUint[4] a, &CtBigUint[4] b) -> bool;
    $static $fn:"constant_time_eq"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;  # length is public; contents are not leaked
}

$class: "CtBigUintText" {
    $static $fn:"from_hex"(string hex) -> Result[CtBigUint[8], MathRngError];   # variable-time parse: public input only
    $static $fn:"to_hex"[$const_time](&CtBigUint[8] v) -> Zeroizing[string];
    $static $fn:"shl_ct"[$const_time](&CtBigUint[8] v, u32 bits) -> CtBigUint[8];
    $static $fn:"shr_ct"[$const_time](&CtBigUint[8] v, u32 bits) -> CtBigUint[8];
}

$class: "ModCtx" {
    # Precomputed Montgomery context: n0_inv, R^2 mod m, so callers need not pass n0_inv manually
    $fn:"new"(CtBigUint[8] modulus) -> Result[ModCtx, MathRngError];
    $fn:"to_mont"[$const_time](&$self, &CtBigUint[8] x) -> CtBigUint[8];
    $fn:"from_mont"[$const_time](&$self, &CtBigUint[8] x) -> CtBigUint[8];
    $fn:"mul"[$const_time](&$self, &CtBigUint[8] a, &CtBigUint[8] b) -> CtBigUint[8];
    $fn:"pow"[$const_time](&$self, &CtBigUint[8] base, &CtBigUint[8] exp) -> CtBigUint[8];
}
```

## 5. Cross-Language Mapping

| Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `OsCsprng::fill_bytes` | `getrandom(2)`, `BCryptGenRandom` | `std::random_device` (entropy only) | `os.urandom`, `secrets.token_bytes` | `getrandom::fill`, `OsRng` | `SecureRandom.nextBytes` |
| `CryptoRngCore` | — | `UniformRandomBitGenerator` concept | `random.SystemRandom` | `RngCore + CryptoRng` | `java.util.Random` (non-crypto) / `SecureRandom` |
| `ReseedingCsprng` | — | — | — | `rand::rngs::ReseedingRng` | `SecureRandom.reseed` |
| `CtOps::constant_time_eq` | `CRYPTO_memcmp` | — | `hmac.compare_digest` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` |
| `CtBigUint` | GMP `mpz` / OpenSSL `BN` (variable-time) | Boost.Multiprecision | `int` (variable-time) | `crypto-bigint::Uint` | `BigInteger` (variable-time) |
| `NttPlan` | — | — | `numpy.fft` (float) | `ark-poly`/`concrete-ntt` | — |

> **NOTE**: `uniform_range_u64` uses Lemire's nearly-divisionless rejection; unlike `rand() % n` (C), `std::uniform_int_distribution` implementations that fold, or `random.randrange` fast paths, it has **zero modulo bias**. Never use `next_u64() % n` for secrets.

## 6. Known-Answer, Property & Benchmark Guidance

```vetra
$test: "crypto_math_ct_ops_and_ctx_properties" {
    $var: CtBigUint[4] a <- CtBigUint[4]::zero();
    assert(CtOps::ct_is_zero(&a));
    $var: ModCtx ctx <- ModCtx::new(CtBigUintText::from_hex("fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f")?.widen())?;
    $var: CtBigUint[8] two <- CtBigUint[8]::from_u64(2u64);
    $var: CtBigUint[8] inv <- two.inv_mod_divstep(&ctx.modulus).unwrap();
    $var: CtBigUint[8] one_m <- ctx.mul(&ctx.to_mont(&two), &ctx.to_mont(&inv));
    assert_eq(ctx.from_mont(&one_m), CtBigUint[8]::from_u64(1u64));      # 2 * 2^-1 == 1 (mod p)
}

$test: "rng_lemire_has_no_bias_for_small_bounds" {
    $var: OsCsprng rng <- OsCsprng::default();
    $var: $arr[u32, 6] hist <- [0, 0, 0, 0, 0, 0];
    $for: i in 0u32..600_000u32 { hist[rng.uniform_range_u64(0u64, 6u64) as u32] += 1u32; }
    $for: c in hist { assert(c > 98_000u32 && c < 102_000u32); }          # chi-square window, p > 1e-6
}

$test: "ctr_drbg_kat_nist_cavp_no_pr" {
    # NIST CAVP CTR_DRBG vectors (AES-256, df, no prediction resistance) are loaded as ordinary $test loops (GAP-SD-03)
    $for: v in KatFile::load("kat/ctr_drbg_aes256_df.rsp")? {
        $var: CtrDrbgAes256 d <- CtrDrbgAes256::from_entropy_kat(&v.entropy, &v.nonce, &v.personalization)?;
        $var: $buf[u8] out <- $buf[u8]::zeroed(v.expected.len());
        d.generate(&mut out, &v.add1)?; d.generate(&mut out, &v.add2)?;
        assert_eq(out, v.expected);
    }
}

$bench: "montgomery_mul_256_bit"(iterations: 5_000_000, warmup: 50_000) {
    $measure: [ "ipc", "cycles", "branch_misses" ];     # branch_misses MUST be 0 for $const_time kernels
    black_box(ctx_p256.mul(&bench_a, &bench_b));
}
```

- **Timing-leak verification**: run `$bench` under the `dudect`-style harness in [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) with two input classes (fixed vs random); a Welch t-statistic `|t| > 4.5` fails the build for any `[$const_time]` function.
- **Platform notes**: x86-64 uses `MULX`/`ADCX`/`ADOX` for `mul_wide`; AArch64 uses `UMULH`/`ADCS`; RISC-V without `Zbkb` falls back to portable 32×32 limb schedule (same results, slower). `GaloisBinaryField::gf128_mul_clmul` uses `PCLMULQDQ`/`PMULL`, with a bit-sliced constant-time fallback when neither exists.
- See also: [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md), [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md), [`std-crypto-library.md`](std-crypto-library.md).

```vetra
$export: {
    MathRngError, MathRngFault, CryptoRngCore, ReseedingCsprng, CtOps, CtBigUintText, ModCtx
};
```
