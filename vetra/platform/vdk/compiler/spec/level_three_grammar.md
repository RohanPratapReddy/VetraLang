# Language level 3: lexical and syntactic specification

Normative. Level 3 is the language level above level 2 (`language_ladder.md`): the intrinsics that make every Linux system call and the processor's atomic and timing instructions reachable, a few small front end rules that the standard library asked for, and nothing else (no new type, no new declaration form). It extends `primitive_language.md` sections 2 and 3 and `level_one_a_grammar.md` to `level_two_grammar.md`; every rule of those documents that is not mentioned here is unchanged. The requests that led to it are the rows of `tests/tools/compiler_requests.table`; the decisions that were open are the rows `OE-nn` of `ladder_owner_decisions_e.md`.

## 1. Features

The ids start a new series (`F3.01` .. `F3.07`). A feature that is off behaves exactly as level 2 for the constructs it governs (`lev.feat`).

| Id | Name (for `--feat` and for corpus categories) | Feature bit | Construct |
| :--- | :--- | :-: | :--- |
| F3.01 | `syscallform` | 32 | the raw system call form `$sys_call(number, a1 .. a6)` with the number and 0 to 6 arguments; the token `$sys_call` |
| F3.02 | `atomics` | 33 | the atomic intrinsics `atomic_<operation>_<width>`: load, store, exchange, compare-exchange, fetch-add, fetch-sub, fetch-and, fetch-or, fetch-xor over 8, 16, 32 and 64 bit unsigned integers |
| F3.03 | `cpuops` | 34 | the processor intrinsics `fence_full`, `fence_store`, `fence_load`, `cpu_pause`, `cpu_rdtsc` |
| F3.04 | `narrowmemory` | 35 | the narrow memory intrinsics `load_u16`, `load_u32`, `load_i8`, `load_i16`, `load_i32`, `store_u16`, `store_u32` |
| F3.05 | `narrowaddress` | 36 | the address of a local variable or parameter of a type narrower than 64 bits: the operator `&x` and `addr_of(x)` with canonical re-reads of the variable |
| F3.06 | `stdroot` | 37 | the import root spelling `$std::name` meaning the root `std` given by `--root std=DIR` |
| F3.07 | `arrayarguments` | 38 | an array literal as an argument for a slice parameter |

The default feature mask of level 3 becomes bits 1 to 38 (`LV_ALL_FEATURES` = 549755813886). The features of levels 1 and 2 keep their ids and bits (1 to 31); bits 32 to 38 have no effect below level 3 (`lev.feat`: a list that names a feature of a higher level than the effective level is accepted and the construct is not there). The mask is a 64 bit word: feature ids above 31 exist only from this level on, which `lv_on_three` of `LADDER_INTERFACES_E.md` section 5 expresses.

Dependencies (a list that names a feature without the feature it depends on is accepted and the construct then fails with the message of level 2): `atomics`, `cpuops`, `narrowmemory` and `syscallform` need no other feature of level 3; the sized result types of `atomic_*_u16`, `atomic_*_u32`, `load_*` and `store_*` need `sized` (F1.04) to be nameable in a declaration, the typed pointers of the examples need `pointers` (F1.20), `narrowaddress` needs `pointers` for `&x` (not for `addr_of`), `arrayarguments` needs `slices`, `arrays` and `aggregates` (F1.23, F1.22, F1.31).

`--feat` names: `syscallform atomics cpuops narrowmemory narrowaddress stdroot arrayarguments`. The series spelling `F3.01` .. `F3.07` maps to the ids 32 .. 38 (`F3.00` and `F3.08` are not features). `--lang 3` and `$lang: 3;` select level 3; `$lang: 4;` is `lang.unavailable`.

## 2. New tokens

One new keyword, produced only when the effective level is at least 3 and `syscallform` is on (below, the lexer reports `unknown $-keyword` exactly as before):

| Kind | Spelling | Dump name |
| :--- | :--- | :--- |
| `KW_SYS_CALL` | `$sys_call` | `KW_SYS_CALL` |

The six `$sys_*` keywords of the primitive language are unchanged. Every other construct of this level is an identifier.

## 3. Grammar

```text
primary        += "$sys_call" "(" expr { "," expr } ")" ;           (* 1 to 7 operands: the number first *)
primary        += INTRINSIC "(" [ expr { "," expr } ] ")" ;         (* INTRINSIC: a name of section 4, resolved before any function of that name *)
```

`&x` and `addr_of(x)` keep their grammar (`level_one_b_grammar.md`, `primitive_language.md`); `$import: $std::a::b;` keeps the grammar of the import path (`level_one_a_grammar.md` `lex1.path`: the path text is scanned up to the semicolon). No statement, declaration or type form is added.

## 4. The names of the intrinsics

All intrinsic names are ordinary identifiers. While the feature that governs a name is on (and the level is at least 3) the name is **reserved**: a function of that name is `function name is reserved for an intrinsic` (the message of the memory intrinsics), and a call resolves to the intrinsic, never to a function. With the feature off the name is an ordinary identifier again.

| Feature | Names |
| :--- | :--- |
| `atomics` | `atomic_<op>_<w>` with `<w>` one of `u8 u16 u32 u64` and `<op>` one of `load load_acquire load_relaxed store store_release store_relaxed exchange compare_exchange compare_exchange_ok fetch_add fetch_sub fetch_and fetch_or fetch_xor` (14 operations, 56 names) |
| `cpuops` | `fence_full fence_store fence_load cpu_pause cpu_rdtsc` |
| `narrowmemory` | `load_u16 load_u32 load_i8 load_i16 load_i32 store_u16 store_u32` |

A name that merely starts like one (`atomic_load`, `atomic_load_u128`, `atomic_swap_u32`) is no intrinsic.
