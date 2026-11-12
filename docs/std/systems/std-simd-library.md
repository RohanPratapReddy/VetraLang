# EXPLICIT VECTORIZATION & SIMD INTRINSICS STANDARD LIBRARY SPECIFICATION ($std::simd)

- **NOTE**: This specification defines 128, 256, and 512-bit explicit vectorization types (`f32x16`, `i64x8`), shuffle masks, horizontal reductions, and AVX-512 / ARM SVE hardware mappings for `$std::simd`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::simd` maps directly onto hardware CPU vector registers (`zmm0-zmm31` on x86, `q0-q31` on ARM):

| Sub-Namespace | Description | Register Width | Target ISA |
| :--- | :--- | :--- | :--- |
| **`$std::simd::v128`** | 128-bit packed vectors (`f32x4`, `i32x4`, `u8x16`) | 128-bit | SSE4.2 / ARM NEON |
| **`$std::simd::v256`** | 256-bit packed vectors (`f32x8`, `f64x4`, `i64x4`) | 256-bit | AVX2 |
| **`$std::simd::v512`** | 512-bit wide packed vectors (`f32x16`, `i64x8`, `f64x8`) | 512-bit | AVX-512 / ARM SVE |
| **`$std::simd::mask`** | Predication and condition mask vectors (`m32x16`, `m64x8`) | Opmask Regs | `k0-k7` / Predicate Regs |

---

# 2. 512-BIT EXPLICIT VECTOR TYPES ($std::simd::v512)

```vetra
$struct: f32x16 {
    $arr[f32, [16]]: elements;

    $fn:"splat"(f32 val) -> f32x16;
    $fn:"load_aligned"(&$buf[f32] source, u64 offset) -> f32x16;
    $fn:"store_aligned"(&mut $buf[f32] dest, u64 offset) -> void;

    $fn:"add"(&f32x16 other) -> f32x16;
    $fn:"mul"(&f32x16 other) -> f32x16;
    $fn:"fma"(&f32x16 mult, &f32x16 acc) -> f32x16; # Fused multiply-add: (self * mult) + acc
    $fn:"reduce_sum"() -> f32;
    $fn:"reduce_max"() -> f32;
}

$struct: i64x8 {
    $arr[i64, [8]]: elements;

    $fn:"splat"(i64 val) -> i64x8;
    $fn:"add"(&i64x8 other) -> i64x8;
    $fn:"bitwise_and"(&i64x8 other) -> i64x8;
    $fn:"bitwise_or"(&i64x8 other) -> i64x8;
}
```

---

# 2B. 128-BIT & 256-BIT VECTOR REGISTER ABSTRACTIONS (`$std::simd::v128` & `$std::simd::v256`)

Implements the 128-bit (`SSE4.2` / `ARM NEON`) and 256-bit (`AVX2` / `SVE`) vector register structs promised in Section 1:

```vetra
# 128-bit SIMD Register Types ($std::simd::v128)
$struct: f32x4 {
    $arr[f32, 4]: lanes;
    $fn:"splat"(f32 val) -> f32x4;
    $fn:"load_aligned"(*const f32 ptr) -> f32x4;
    $fn:"store_aligned"(*mut f32 ptr) -> void;
    $fn:"fma"(f32x4 b, f32x4 c) -> f32x4;
}

$struct: i32x4 {
    $arr[i32, 4]: lanes;
    $fn:"splat"(i32 val) -> i32x4;
}

$struct: u8x16 {
    $arr[u8, 16]: lanes;
    $fn:"cmpeq_mask"(u8x16 other) -> u16;
}

# 256-bit SIMD Register Types ($std::simd::v256)
$struct: f32x8 {
    $arr[f32, 8]: lanes;
    $fn:"splat"(f32 val) -> f32x8;
    $fn:"load_aligned"(*const f32 ptr) -> f32x8;
    $fn:"store_aligned"(*mut f32 ptr) -> void;
    $fn:"fma"(f32x8 b, f32x8 c) -> f32x8;
    $fn:"reduce_add"() -> f32;
}

$struct: f64x4 {
    $arr[f64, 4]: lanes;
    $fn:"splat"(f64 val) -> f64x4;
    $fn:"fma"(f64x4 b, f64x4 c) -> f64x4;
    $fn:"reduce_add"() -> f64;
}

$struct: i64x4 {
    $arr[i64, 4]: lanes;
    $fn:"splat"(i64 val) -> i64x4;
}
```

---

# 3. SHUFFLE MASKS & CONDITIONAL VECTOR PREDICATION ($std::simd::mask)

Branch-free algorithms utilizing vector masks:

```vetra
$struct: m32x16 {
    u16 bitmask;

    $fn:"select"(f32x16 if_true, f32x16 if_false) -> f32x16;
    $fn:"any"() -> bool;
    $fn:"all"() -> bool;
}

$fn:"vector_blend"(m32x16 mask, f32x16 a, f32x16 b) -> f32x16;
$fn:"vector_permute"(f32x16 source, i32x16 indices) -> f32x16;
```

---

# 4. STATE MACHINE LIFECYCLE MODEL ($stmac)

The execution stages of a pipelined SIMD tensor processing kernel are governed by `simd_vector_pipeline_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_simd_unaligned {
    $id: 0;
    $name: "SIMD_UNALIGNED_BUFFER";
}

$struct: $state_simd_aligned_load {
    $id: 1;
    $name: "SIMD_ALIGNED_LOAD";
}

$struct: $state_simd_fma_exec {
    $id: 2;
    $name: "SIMD_FMA_EXECUTING";
}

$struct: $state_simd_masked_store {
    $id: 3;
    $name: "SIMD_MASKED_STORE";
}

$struct: $state_simd_drained {
    $id: 4;
    $name: "SIMD_PIPELINE_DRAINED";
}

$struct: $state_simd_vzeroupper {
    $id: 5;
    $name: "SIMD_AVX_VZEROUPPER_CLEAN";
}

# State machine declaration
$stmac: ($name <- "simd_vector_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_simd_unaligned;

    $transition: ($from <- &$state_simd_unaligned, $to <- &$state_simd_aligned_load, $guard <- (buffer_aligned_64b == true)) {
        $current_state <- &$state_simd_aligned_load;
    }

    $transition: ($from <- &$state_simd_aligned_load, $to <- &$state_simd_fma_exec, $guard <- (vector_registers_loaded == true)) {
        $current_state <- &$state_simd_fma_exec;
    }

    $transition: ($from <- &$state_simd_fma_exec, $to <- &$state_simd_masked_store, $guard <- (fma_complete == true)) {
        $current_state <- &$state_simd_masked_store;
    }

    $transition: ($from <- &$state_simd_masked_store, $to <- &$state_simd_drained, $guard <- (cache_lines_flushed == true)) {
        $current_state <- &$state_simd_drained;
    }

    $transition: ($from <- &$state_simd_drained, $to <- &$state_simd_vzeroupper, $guard <- (upper_lanes_zeroed == true)) {
        $current_state <- &$state_simd_vzeroupper;
    }
}
```

---

# 5. NANO-ROUTINE & WARP-ROUTINE SIMD LANE MAPPING (`$pico_routine` / `SIME`)

Maps Tier 1 `$nano_routine` and Tier 0 `$pico_routine` (`$warp_routine`) executions directly across wide hardware vector lanes (`AVX-512` `zmm` / `ARM SVE2` `z0-z31`) inside `SIME` parallel pipelines:

## 1. Predicated Vector Lane Dispatch (`SimdWarpRoutineBatch`)
- Executes `16` (`f32x16`) or `8` (`i64x8`) independent `$nano_routine` data elements per single lockstep clock cycle using mask registers (`m32x16` / `k0-k7` / `P0-P15`) for divergent branch predication without spawning scalar OS threads.
- Pairs seamlessly with `$pipelining: parallel` (`SIME`) so multiple SIMD units run overlapped fetch/decode/FMA/masked-store stages across `$tc` `$worker_pool` cores.

```vetra
$struct: SimdWarpRoutineBatch {
    $active_lane_mask: m32x16;
    $lanes_f32: f32x16;
    $pipeline_depth: uint8;
}

$pico_routine: "sime_predicated_saxpy"(f32x16 a, f32x16 x, f32x16 y, m32x16 mask) -> f32x16 {
    @lane_predicated(mask);
    ret (a * x) + y;
}
```


---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $fn: {vector_blend, vector_permute, sime_predicated_saxpy},
    $struct: {f32x4, i32x4, u8x16, f32x8, f64x4, i64x4, f32x16, i64x8, m32x16, $state_simd_unaligned, $state_simd_aligned_load, $state_simd_fma_exec, $state_simd_masked_store, $state_simd_drained, $state_simd_vzeroupper, SimdWarpRoutineBatch},
    $stmac: { simd_vector_pipeline_fsm }
}
```
