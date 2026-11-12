# GENERAL UTILITIES, VOCABULARY SUM TYPES, CHRONO, FUNCTIONAL & SOURCE LOCATION ($std::util)

- **NOTE**: This specification defines the complete General Utilities Standard Library (`$std::util`), covering `<utility>` (`Pair`, `exchange`, `swap`, `move`, `forward`, `IntegerSequence`, integer comparisons), `<tuple>` (`Tuple`, `tie`, `apply`, `tuple_cat`), vocabulary sum/type-erased types (`<optional>`, `<variant>`, `<any>`, `<expected>`), `<functional>` (`Function`, `MoveOnlyFunction`, `ReferenceWrapper`, `invoke`, `bind`, `Hash`, functors), `<chrono>` (clocks, durations, time points, calendars, timezones bridging [`std-time-library.md`](file:///d:/MODEL%20PLATFORM/Vetra/docs/std/core/std-time-library.md)), and `<source_location>` (`SourceLocation` replacing legacy C file/line macros with safe `$comptime` metadata). For **`$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, and `$std::inspect`**, see [`std-functional-dataclasses-library.md`](std-functional-dataclasses-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Constructs | Memory / Lowering |
| :--- | :--- | :--- | :--- |
| **`$std::util::core`** | `<utility>` | `Pair[T1, T2]`, `make_pair`, `swap`, `exchange`, `forward`, `move`, `as_const`, `IntegerSequence`, `cmp_equal..cmp_greater_equal`, `in_range` | Zero-overhead Register / Move |
| **`$std::util::tuple`** | `<tuple>` | `Tuple[Types...]`, `make_tuple`, `tie`, `tuple_cat`, `apply`, `make_from_tuple`, `TupleSize`, `ignore` | Inline Stack Record |
| **`$std::util::vocab`** | `<optional>`, `<variant>`, `<any>`, `<expected>` | `Optional[T]`, `Variant[Types...]`, `Monostate`, `Any`, `Expected[T, E]`, `Unexpected[E]` | Tagged Union / SBO Buffer |
| **`$std::util::functional`** | `<functional>` | `Function[Sig]`, `MoveOnlyFunction[Sig]`, `ReferenceWrapper`, `invoke`, `bind`, `bind_front`, `not_fn`, `Hash[T]`, op functors | Inline SBO / Zero-Cost Dispatch |
| **`$std::util::chrono`** | `<chrono>` | `ChronoDuration`, `TimePoint`, `SystemClock`, `SteadyClock`, `HighResolutionClock`, `UtcClock`, `YearMonthDay`, `ZonedTime` | `RDTSC` / Monotonic Kernel Clock |
| **`$std::util::source_location`** | `<source_location>` | `SourceLocation` (`current`, `line`, `column`, `file_name`, `function_name`) | `.rodata` `$comptime` Struct |

---

# 2. CORE UTILITIES & TUPLES (`<utility>`, `<tuple>`)

```vetra
$struct: Pair[T1, T2] {
    $field: T1 first;
    $field: T2 second;
    $fn:"new"(T1 a, T2 b) -> Pair[T1, T2];
    $fn:"swap"(&mut Pair[T1, T2] other) -> void;
}

$struct: IntegerSequence[T: Integral, Ints...] {
    $fn:"size"() -> u64;
}
$type: IndexSequence[Ints...] <- IntegerSequence[u64, Ints...];

$struct: IgnoreTag {}
$const: IgnoreTag ignore <- IgnoreTag {};

$fn:"make_pair"[T1, T2](T1 a, T2 b) -> Pair[T1, T2];
$fn:"swap"[T](&mut T a, &mut T b) -> void;
$fn:"exchange"[T, U <- T](&mut T obj, U new_val) -> T;
$fn:"move_val"[T](&mut T obj) -> T;
$fn:"forward_val"[T](T arg) -> T;
$fn:"as_const"[T](&T x) -> &T;
$fn:"in_range"[R: Integral, T: Integral](T value) -> bool;
$fn:"cmp_equal"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_less"[T: Integral, U: Integral](T a, U b) -> bool;

$class: "Tuple"[Types...] {
    $fn:"get"[I: u64]() -> &ElemAt[I];
    $fn:"size"() -> u64;
}
$fn:"make_tuple"(*args) -> Tuple;
$fn:"tie"(*mut_refs) -> Tuple;
$fn:"tuple_cat"(*tuples) -> Tuple;
$fn:"apply"[Fn, Tup](Fn f, Tup t) -> auto;
```

---

# 3. VOCABULARY TYPES (`<optional>`, `<variant>`, `<any>`, `<expected>`)

```vetra
# 1. Optional[T] (<optional>)
$struct: NullOptTag {}
$const: NullOptTag nullopt <- NullOptTag {};

$class: "Optional"[T] {
    $field: bool has_val;
    $field: T storage;

    $fn:"has_value"() -> bool { ret has_val; }
    $fn:"value"() -> Result<&T, string>;
    $fn:"value_or"(T default_val) -> T;
    $fn:"and_then"[Fn](Fn f) -> auto;
    $fn:"transform"[Fn](Fn f) -> auto;
    $fn:"or_else"[Fn](Fn f) -> Optional[T];
    $fn:"reset"() -> void;
}

# 2. Type-Safe Tagged Union Variant[Types...] (<variant>)
$struct: Monostate {}
$struct: BadVariantAccess { $field: str message; }

$class: "Variant"[Types...] {
    $field: u64 active_idx;
    $fn:"index"() -> u64 { ret active_idx; }
    $fn:"valueless_by_exception"() -> bool;
}
$fn:"holds_alternative"[T, Types...](&Variant[Types...] v) -> bool;
$fn:"variant_get"[T, Types...](&Variant[Types...] v) -> Result<&T, BadVariantAccess>;
$fn:"variant_visit"[Visitor, Variants...](Visitor vis, *Variants) -> auto;

# 3. Type-Erased Single Value Any (<any> — RTTI-Safe Alternative to C void*)
# Unlike C void* (which erases its target type after compilation), Any pairs obj_ptr with rtti_ptr (*const TypeInfo)
# so runtime code can inspect val.type() == $typeid[T] before safe checked any_cast[T].
$struct: BadAnyCast { $field: str message; }

$class: "Any" {
    $field: *const TypeInfo rtti_ptr;
    $field: *void obj_ptr;
    $fn:"has_value"() -> bool;
    $fn:"type"() -> &TypeInfo;                # Returns runtime $typeid descriptor of stored value
    $fn:"reset"() -> void;
}
$fn:"any_cast"[T](&Any operand) -> Result<&T, BadAnyCast>;
$fn:"make_any"[T](*args) -> Any;

# 4. Expected[T, E] (<expected> — C++23, interops natively with Result[T, E])
$struct: Unexpected[E] { $field: E err; }
$struct: UnexpectTag   {}
$const: UnexpectTag unexpect <- UnexpectTag {};

$class: "Expected"[T, E] {
    $field: bool ok_flag;
    $fn:"has_value"() -> bool { ret ok_flag; }
    $fn:"value"() -> Result<&T, E>;
    $fn:"error"() -> &E;
    $fn:"value_or"(T fallback) -> T;
    $fn:"and_then"[Fn](Fn f) -> auto;
    $fn:"or_else"[Fn](Fn f) -> auto;
    $fn:"to_result"() -> Result[T, E];
}
```

---

# 4. FUNCTION OBJECTS, CHRONO & SOURCE LOCATION (`<functional>`, `<chrono>`, `<source_location>`)

## 1. Function Wrappers & Operators (`<functional>`)
```vetra
$class: "Function"[Sig] {
    $fn:"is_bound"() -> bool;
    $fn:"call"(*args) -> auto;
    $fn:"swap"(&mut Function[Sig] other) -> void;
}

$class: "MoveOnlyFunction"[Sig] {
    $fn:"is_bound"() -> bool;
    $fn:"call"(*args) -> auto;
}

$struct: ReferenceWrapper[T] {
    $field: *mut T ptr;
    $fn:"get"() -> &mut T;
}

$struct: Plus[T]        { $fn:"apply"(T a, T b) -> T { ret a + b; } }
$struct: Minus[T]       { $fn:"apply"(T a, T b) -> T { ret a - b; } }
$struct: Multiplies[T]  { $fn:"apply"(T a, T b) -> T { ret a * b; } }
$struct: Divides[T]     { $fn:"apply"(T a, T b) -> T { ret a / b; } }
$struct: EqualTo[T]     { $fn:"apply"(&T a, &T b) -> bool { ret a == b; } }
$struct: LessCmp[T]     { $fn:"apply"(&T a, &T b) -> bool { ret a < b; } }
$struct: GreaterCmp[T]  { $fn:"apply"(&T a, &T b) -> bool { ret a > b; } }
$struct: Hash[T]        { $fn:"compute"(&T key) -> u64; }

$fn:"invoke"[Fn](Fn f, *args) -> auto;
$fn:"bind_front"[Fn](Fn f, *bound_args) -> auto;
$fn:"not_fn"[Pred](Pred p) -> auto;
```

## 2. Chrono Clocks, Durations & Calendars (`<chrono>`)
```vetra
$struct: ChronoDuration[Rep <- i64, Period <- nano] {
    $field: Rep count_val;
    $fn:"count"() -> Rep { ret count_val; }
}

$type: Nanoseconds  <- ChronoDuration[i64, nano];
$type: Microseconds <- ChronoDuration[i64, micro];
$type: Milliseconds <- ChronoDuration[i64, milli];
$type: Seconds      <- ChronoDuration[i64, Ratio[1, 1]];
$type: Minutes      <- ChronoDuration[i64, Ratio[60, 1]];
$type: Hours        <- ChronoDuration[i64, Ratio[3600, 1]];

$struct: TimePoint[Clock, Dur <- Nanoseconds] {
    $field: Dur d;
    $fn:"time_since_epoch"() -> Dur { ret d; }
}

$cls: ($name <- "SystemClock")         { $static $method: "now"() -> TimePoint[SystemClock, Nanoseconds]; }
$cls: ($name <- "SteadyClock")         { $static $method: "now"() -> TimePoint[SteadyClock, Nanoseconds]; }
$cls: ($name <- "HighResolutionClock") { $static $method: "now"() -> TimePoint[HighResolutionClock, Nanoseconds]; }

$struct: YearMonthDay { $field: i16 year; $field: u8 month; $field: u8 day; }
$struct: ZonedTime    { $field: str tz_name; $field: i64 utc_nanos; }
```

## 3. Compile-Time Source Location (`<source_location>`)
Replaces legacy C preprocessor macros cleanly under `$xxx` rules (`$source_location`):
```vetra
$struct: SourceLocation {
    $field: str file;
    $field: str func;
    $field: u32 line_num;
    $field: u32 col_num;

    $static $method: "current"() -> SourceLocation;
    $fn:"line"() -> u32 { ret line_num; }
    $fn:"column"() -> u32 { ret col_num; }
    $fn:"file_name"() -> str { ret file; }
    $fn:"function_name"() -> str { ret func; }
}
```

---

# 5. FORMAL STATE MACHINE: VARIANT & EXPECTED TYPE-SAFE DISPATCH ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_util_uninit        { $id: 0; $name: "VOCAB_UNINITIALIZED"; }
$struct: $state_util_value_active  { $id: 1; $name: "VOCAB_VALUE_ACTIVE"; $type_idx: uint64; }
$struct: $state_util_error_active  { $id: 2; $name: "VOCAB_UNEXPECTED_OR_EMPTY"; }
$struct: $state_util_bad_access    { $id: 3; $name: "VOCAB_BAD_ACCESS_TRAP"; }
$struct: $state_util_monadic_mapped { $id: 4; $name: "VOCAB_MONADIC_TRANSFORMED"; }
$struct: $state_util_any_cast_ok   { $id: 5; $name: "VOCAB_ANY_RTTI_MATCHED"; }

$stmac: ($name <- "variant_expected_dispatch_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_util_uninit;

    $transition: ($from <- &$state_util_uninit, $to <- &$state_util_value_active, $guard <- (constructed_value == true)) {
        $current_state <- &$state_util_value_active;
    }
    $transition: ($from <- &$state_util_uninit, $to <- &$state_util_error_active, $guard <- (constructed_err_or_empty == true)) {
        $current_state <- &$state_util_error_active;
    }
    $transition: ($from <- &$state_util_error_active, $to <- &$state_util_bad_access, $guard <- (unchecked_get_attempted == true)) {
        $current_state <- &$state_util_bad_access;
    }
    $transition: ($from <- &$state_util_value_active, $to <- &$state_util_monadic_mapped, $guard <- (and_then_or_transform_called == true)) {
        $current_state <- &$state_util_monadic_mapped;
    }
    $transition: ($from <- &$state_util_value_active, $to <- &$state_util_any_cast_ok, $guard <- (rtti_typeid_verified == true)) {
        $current_state <- &$state_util_any_cast_ok;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { ignore, nullopt, unexpect },
    $struct: { Pair, IntegerSequence, IgnoreTag, NullOptTag, Monostate, BadVariantAccess, BadAnyCast, Unexpected, UnexpectTag, ReferenceWrapper, Plus, Minus, Multiplies, Divides, EqualTo, LessCmp, GreaterCmp, Hash, ChronoDuration, TimePoint, YearMonthDay, ZonedTime, SourceLocation, $state_util_uninit, $state_util_value_active, $state_util_error_active, $state_util_bad_access, $state_util_monadic_mapped, $state_util_any_cast_ok },
    $obj:   { Tuple, Optional, Variant, Any, Expected, Function, MoveOnlyFunction, SystemClock, SteadyClock, HighResolutionClock },
    $fn:    { make_pair, swap, exchange, move_val, forward_val, as_const, in_range, cmp_equal, cmp_less, make_tuple, tie, tuple_cat, apply, holds_alternative, variant_get, variant_visit, any_cast, make_any, invoke, bind_front, not_fn },
    $stmac: { variant_expected_dispatch_fsm }
}
```

---

# 7. PRACTICAL EXPECTED & SOURCE LOCATION EXAMPLE

```vetra
at $env:$path::$default <- "std.util" get { "Expected", "SourceLocation", "SteadyClock" }

$fn:"trace_timed_call"(SourceLocation loc <- SourceLocation::current()) -> u32 {
    $var: auto t0 <- SteadyClock::now();
    ret loc.line();
}
```
