# 11. VERIFICATION AND CONFORMANCE TEST PLAN

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). **No test exists or was run.**

# 11.1 Verification layers

| Layer | Check |
| :--- | :--- |
| input | pins, hashes, dump grammar or exporter version |
| lowering self-checks | every MIR local typed; every layout offset reproduced; every unwind edge accounted; every instance reference resolved |
| VBF verifier | all checks including 19 `polyglot` |
| word form | word run to bytes and back is the identity; reserved payloads absent from fields |
| recovery | recompile check of DCVBF 24 Section 7 |
| determinism | two builds, equal `core_hash` and `full_hash` |

The VBF verifier proves format and type consistency, not equivalence with Rust. Equivalence is tested differentially. A formal proof of the lowering is not planned.

# 11.2 Differential testing

| Level | Oracle | Compared |
| :--- | :--- | :--- |
| programs | the same corpus built by the pinned `rustc` natively, debug and release | standard output, exit status, panic message and location |
| libraries | `core` and `alloc` test suites and vendored crate tests, translated (`full`) | pass or fail, with a versioned exclusion list |
| arithmetic | generated inputs over all widths and operators | exact values and failures |
| layout | `size_of`, `align_of`, `offset_of!`, discriminants | exact |
| unsafe corpus | programs accepted without undefined behaviour by the MIR interpreter tool, when pinned | exact; programs with undefined behaviour are excluded, not compared |
| concurrency | litmus tests (message passing, store buffering, IRIW, release sequences) | observed outcomes are a subset of the allowed set |
| LLVM IR cross-check | sampled functions | disagreement is investigated, not auto-resolved |
| fuzzing | random well-typed programs from a pinned generator; mutated dumps against the parser | equal results; no crash |

Excluded from comparison: addresses, hash iteration order with random seeds, thread interleaving, timing, `type_name` and `TypeId` across pins, NaN payloads, stack depth at overflow.

# 11.3 Conformance gates

| Gate | Content | Passes when |
| :-: | :--- | :--- |
| G1 | provider, pins, offline, sandbox refusals | all refusal tests give the stated code |
| G2 | scalars, control flow, `base` | corpus equal to native |
| G3 | aggregates, enums, niches, layout | layout and value tests equal |
| G4 | borrows, drops, panics, unwinding | drop order traces equal |
| G5 | generics, traits, `dyn`, closures, iterators | corpus equal; instance limits hold |
| G6 | async, threads, atomics | results equal; litmus allowed |
| G7 | `unsafe`, FFI, constants | boundary and ABI tests against a pinned C compiler |
| G8 | library coverage by ledger area | share of ledger rows with a passing test |
| G9 | words and recovery | round trips, recompile check |
| G10 | determinism and security | double build; hostile corpus |

# 11.4 Test plan (names follow snake_case; engine 26.5.9 tests are included unchanged)

| Test | Checks | Expected |
| :--- | :--- | :--- |
| `rust_sum_sq_typed_core` | engine sample | `55` |
| `rust_index_panic_converted` | out of range index | `Err(RustPanic)` with the Rust message |
| `rust_overflow_profile_split` | `i32::MAX + 1` | trap or panic in `$dev`, wrap in `$release` |
| `rust_build_script_refused` | crate with `build.rs` | refusal |
| `rust_proc_macro_refused` | derive from a vendored crate | E1-2509 |
| `rust_allow_list_hash_change_refused` | edited allow-listed crate | E1-2510 |
| `rust_sandbox_network_denied` | macro that opens a socket | E1-2511 |
| `rust_config_file_refused` | `.cargo/config.toml` with a wrapper | E1-2506 |
| `rust_include_outside_refused` | `include_str!` of an absolute host path | E1-2514 |
| `rust_repr_c_layout_agrees` | `#[repr(C)] { u8, u32 }` | size 8, offset 4 |
| `rust_repr_rust_reorder_preserved` | `{ u8, u64, u16 }` | offsets equal to `rustc` |
| `rust_niche_option_ref` | `Option<&u64>` | size of a pointer, null is `None` |
| `rust_shift_overflow_masks` | release shift by width | masked value |
| `rust_min_div_neg_one` | `i64::MIN / -1` | panic |
| `rust_float_as_int_saturates` | `f64::NAN as i32`, `1e30 as i32` | `0`, `i32::MAX` |
| `rust_drop_order_unwind` | nested values, panic in the middle | trace equal |
| `rust_double_panic_aborts` | drop panics during unwind | abort |
| `rust_catch_unwind_payload` | payload downcast | equal string |
| `rust_dyn_upcast` | supertrait upcast and call | equal |
| `rust_closure_capture_disjoint` | field captures | equal |
| `rust_match_u128_discriminants` | wide switch values | equal |
| `rust_iterator_chain_equal` | adapters | equal |
| `rust_polymorphic_recursion_refused` | unbounded instances | E1-2525 |
| `rust_async_cancel_drops` | drop a pending future | drop trace equal |
| `rust_atomic_message_passing` | release and acquire litmus | no stale read |
| `rust_thread_local_dtor` | destructor at thread end | runs once |
| `rust_asm_refused` | `asm!` | E1-2530 |
| `rust_unwind_abi_refused` | `extern "C-unwind"` | E1-2535 |
| `rust_const_relocations` | nested `&'static` constants | equal output |
| `rust_two_builds_identical` | double build | equal hashes |
| `rust_word_run_roundtrip` | words to bytes and back | identity |
| `rust_recovery_text_exact` | recover a block | byte identical |
| `rust_recompile_semantic_hash` | recompile check | equal |
