# STANDARD DATAFRAME, SERIES & TABULAR ANALYTICS LIBRARY ($std::dataframe / $std::pandas)

- **NOTE**: This specification defines the complete, exhaustive **Standard DataFrame, Series & Tabular Analytics Library** (`$std::dataframe`, aliased as `$std::pandas`, `$default` scope), providing full class and functional parity with Python **Pandas** (`Series`, `DataFrame`, full `Index` hierarchy, Nullable/Arrow/Extension DTypes, `NA`/`NaN`/`NaT` three-valued logic, `loc`/`iloc`/`at`/`iat`/`IndexSlice`, `.str`/`.dt`/`.cat`/`.sparse` accessors, `GroupBy`, `Rolling`/`Expanding`/`EWM` windows, `Resampler`, `DateOffset`s & Holiday Calendars, `merge`/`concat`/`pivot`/`melt`/`cut`/`qcut`, full I/O connectors, `Styler`, `PlotAccessor`, global options, testing assertions, and extension APIs) engineered natively atop Vetra's `$vmem` zero-copy columnar buffers, default **Copy-on-Write (`CoW`)**, `$std::simd` vectorization, `$borrow_checker`, `$std::routines` / `$tc` parallel execution, and `$std::$file:*` codecs. All timestamp datatypes (`Timestamp`, `Datetime64`, `DatetimeTZ`, `WallClockStamp`, `DatetimeIndex`, `DatetimeProperties`) strictly enforce the canonical **64-bit Big-Endian `WALL-CLOCK-STAMP`** binary layout paired with the **Global (`0`) / Local (`1`) ~320-zone IANA (`TZ-IANA`) registry**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and replaced with `$xxx` identifiers.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (execution model, Hyper-Async)**: eager in-memory operations are `COMPUTE` (non-blocking, fan-out to `$tc` workers inside the call, never a blocking gate); every reader/writer/connector and `LazyFrame::collect` is `ASYNC` and returns `$handle[Result[T, E]]`; heavy operations have `*_async` twins; see Section 14 for the class of each operation and Section 15.7 for the connector signatures. No `SYNC-GATE` is used by this library.
- **NOTE (errors)**: the library carries two error enums, `DataFrameError` (`E8540..E8559`) and `DataFrameIoError` (`E8580..E8599`), defined in Section 17.1; the Python-style names that earlier drafts used in signatures (`ValueError`, `KeyError`, `OutOfRange`, `AssertionError`, `FileFormatError`, `SystemError`) are replaced by them. A signature without `Result` is total for valid arguments; contract violations are `$panic` with the `ERR_DF_*` code, and a `try_<name>` twin returns the `Result` (Section 14.1).
- **NOTE (upstream parity)**: parity target is pandas 2.2/3.0 (CoW default, `ME`/`QE`/`YE`/`h`/`min` aliases, `Series.list`/`.struct`, `DataFrame.map`), the Polars `LazyFrame`/`Expr` model (Section 16), and the Arrow C Data/Stream interchange (replaces `__dataframe__`).

---

## TABLE OF CONTENTS

1. Architecture, `$default` registration, copy-on-write & sub-namespace layout
2. Missing sentinels, nullable / Arrow / extension dtypes & scalars (including the 64-bit `WALL-CLOCK-STAMP`)
3. Complete index hierarchy
4. `Series` class
5. `DataFrame` class
6. Indexer views, `IndexSlice` & expression engine
7. Domain accessors (`.str`, `.dt`, `.cat`, `.sparse`)
8. GroupBy, windowing & resampling
9. Top-level functions & date offsets
10. I/O connectors
11. Styling, plotting, options, testing & extension API
12. Decorators, `$pl` pipelines, state machines, `$export`, worked examples
13. scikit-learn interoperability
14. Execution model, async twins, compute thresholds & numerics
15. Additional classes (item access, `StringMethods`, `SeriesGroupBy`, Arrow accessors, date offsets, holiday calendars, I/O readers & stores)
16. Lazy execution (`LazyFrame`, `Expr`, optimizer)
17. Supplemental reference (errors, ownership, edge cases, cross-language map, migration, tests)

---

# 1. ARCHITECTURE, `$default` REGISTRATION, COPY-ON-WRITE & SUB-NAMESPACE LAYOUT

```text
+---------------------------------------------------------------------------------------------------+
|  $std::dataframe ($std::pandas, $default Scope -> Arrow Columnar $vmem / $simd / CoW / $pl / $tc) |
|                                                                                                   |
|  [I/O Sources: $std:$file:{csv,json,excel,columnar,binaryfmt,markup,textdoc}, $std::db, $std::sqlalchemy] |
|         │  Zero-Copy $vmem.$tier5_storage mmap / Arrow RecordBatch / Schema Inference             |
|         ▼                                                                                         |
|  [Columnar Block / Arrow Engine ($vmem.$tier2_dram & $tier0_cache, CoW Ref-Counted Columns)]      |
|   ├── Index Hierarchy (Index, RangeIndex, MultiIndex, Categorical, Interval, Datetime/Td/Period)  |
|   ├── Series[T] (1D Labeled Columnar Vector + .str / .dt / .cat / .sparse Accessors)              |
|   └── DataFrame (2D Heterogeneous Tabular Container + loc/iloc/at/iat/IndexSlice + query/eval)    |
|         │                                                                                         |
|         ├──► Split-Apply-Combine ($tc Parallel GroupBy, NamedAgg, Grouper)                        |
|         ├──► Windowing & Resampling (Rolling, Expanding, EWM, BaseIndexer, Resampler, DateOffset) |
|         ├──► Relational & Reshaping (merge, merge_asof, concat, pivot_table, melt, stack/unstack) |
|         └──► Output & Interop (Styler HTML/LaTeX/Excel, Plot -> $std::graphics, $std::linalg Mat) |
+---------------------------------------------------------------------------------------------------+
```

## 1.1 Sub-Namespace Layout & `$vmem` Affinity

| Sub-Namespace | Primary Responsibilities | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std::dataframe::dtypes`** | `NA`/`NaN`/`NaT`, primitives, Nullable `Int*`/`Float*`/`Boolean`/`StringDtype`, `CategoricalDtype`, `DatetimeTZDtype`, **64-bit Big-Endian `WallClockStamp64` (`WALL-CLOCK-STAMP`)**, Global/Local ~320-zone `IanaTzDatabase`, `TimedeltaDtype`, `PeriodDtype`, `IntervalDtype`, `SparseDtype`, `ArrowDtype`, `Timestamp`/`Timedelta`/`Period`/`Interval`/`Categorical`, `ExtensionDtype`/`ExtensionArray` | `.rodata` / `$vmem.$tier0_cache` |
| **`$std::dataframe::index`** | `Index`, `RangeIndex`, `CategoricalIndex`, `MultiIndex`, `IntervalIndex`, `DatetimeIndex`, `TimedeltaIndex`, `PeriodIndex`, SwissTable O(1) hash lookup | `$vmem.$tier0_cache` / `$tier2_dram` |
| **`$std::dataframe::series`** | `Series` creation, attributes, indexing, binary/arithmetic ops, reductions/stats, sorting, ranking, missing ops, rolling/groupby hooks, conversions | `$vmem.$tier0_cache` + SIMD |
| **`$std::dataframe::frame`** | `DataFrame` creation (`from_dict`, `from_records`, `from_arrow`, `from_struct`), attributes, indexing, arithmetic, stats, reshaping, joins, time-series, serialization | `$vmem.$tier2_dram` / `$tier1_vram` |
| **`$std::dataframe::indexing`** | `LocIndexer`, `IlocIndexer`, `AtIndexer`, `IatIndexer`, `IndexSlice` (`idx[...]`), `query()` & `eval()` compiled vectorized expression ASTs, CoW tracking | `$vmem.$tier0_cache` / Stack |
| **`$std::dataframe::accessors`** | `StringMethods` (`.str`), `DatetimeProperties` (`.dt`), `CategoricalAccessor` (`.cat`), `SparseAccessor` (`.sparse`) | `$std::simd` / `$std::regex` |
| **`$std::dataframe::groupby`** | `DataFrameGroupBy`, `SeriesGroupBy`, `NamedAgg`, `Grouper`, parallel hash/sort grouping across `$worker_pool` & `$tc` | `$vmem.$tier0_cache` / `$tc` |
| **`$std::dataframe::window`** | `Rolling`, `Expanding`, `ExponentialMovingWindow` (`EWM`), `BaseIndexer`, `FixedForwardWindowIndexer`, `VariableOffsetWindowIndexer`, `$std::signals::windows` | `$vmem.$tier0_cache` / SIMD |
| **`$std::dataframe::resample`** | `Resampler` (`DatetimeIndex`/`TimedeltaIndex`/`PeriodIndex` up/downsampling, `ohlc`, `asfreq`, `interpolate`, `origin`/`offset`) | `$vmem.$tier0_cache` / `$pl` |
| **`$std::dataframe::tseries`** | `DateOffset`s (`BDay`, `BusinessHour`, `CDay`, `MonthEnd`/`Begin`, `Quarter*`, `Year*`, `FY5253`, `Easter`, `Tick`..`Nano`) & Holiday Calendars | Stack / `.rodata` LUT |
| **`$std::dataframe::ops`** | Top-level functions: `concat`, `merge`, `merge_ordered`, `merge_asof`, `melt`, `pivot`, `pivot_table`, `crosstab`, `cut`, `qcut`, `get_dummies`, `from_dummies`, `factorize`, `unique`, `lreshape`, `wide_to_long`, `isna`, `notna`, `to_numeric`, `to_datetime`, `to_timedelta`, `*_range`, `infer_freq`, `hash_pandas_object` | `$vmem.$tier2_dram` / `$pl` |
| **`$std::dataframe::io`** | Unified readers/writers bridged to `$std:$file:*` & `$std::backend::orm`: CSV/TSV/FWF, JSON, Excel, Parquet/Arrow/Feather/ORC, SQL/HDF5, HTML/XML, Markdown, Stata/SAS/SPSS/GBQ, Clipboard | `$vmem.$tier5_storage` mmap |
| **`$std::dataframe::style`** | `Styler` (`df.style` CSS/HTML/LaTeX/Excel conditional styling) & `PlotAccessor` (`df.plot` / `s.plot` + `plotting` charts via `$std::graphics` / `$std::disp`) | `$tier2_dram` / `$tier1_vram` |
| **`$std::dataframe::options`** | Global runtime configuration (`get_option`, `set_option`, `reset_option`, `describe_option`, `option_context`) | Thread-local / Global state |
| **`$std::dataframe::testing`** | Structural & numeric equality verifiers (`assert_frame_equal`, `assert_series_equal`, `assert_index_equal`, `assert_extension_array_equal`) | Test / Diagnostic harness |
| **`$std::dataframe::api`** | Custom accessor registration (`$@ register_dataframe_accessor`, `register_series_accessor`, `register_index_accessor`) & dtype introspection predicates | Compile-time / Trait dispatch |

## 1.2 `$default` Prelude Ingestion & Copy-on-Write (`CoW`) Invariant

```vetra
# Automatic $default standard library ingestion
at $env:$path::$default <- "std.dataframe" get .
at $env:$path::$default <- "std.dataframe.frame" get { "DataFrame", "Series" }
at $env:$path::$default <- "std.dataframe.ops" get { "concat", "merge", "merge_asof", "pivot_table", "cut", "qcut", "date_range" }
at $env:$path::$default <- "std.dataframe.io" get { "read_csv", "read_parquet", "read_excel", "read_json", "read_sql" }

# Copy-on-Write (CoW) Reference-Counted Column Sharing:
# - Slicing, selecting columns (df["a"]), head()/tail(), and loc/iloc views share underlying $vmem
#   Arrow column buffers with zero allocation (refcount > 1).
# - Any mutating write (df_sub.loc[...] <- val) triggers lazy single-column detachment only if refcount > 1,
#   eliminating Pandas 1.x SettingWithCopyWarning ambiguity and enforcing $borrow_checker aliasing safety.
```

---

# 2. MISSING SENTINELS, NULLABLE / ARROW / EXTENSION DTYPES & SCALARS (`$std::dataframe::dtypes`)

## 2.1 Missing Sentinels & Three-Valued Kleene Logic

| Sentinel | Applicable DTypes | Comparison / Boolean Behavior | Notes |
| :--- | :--- | :--- | :--- |
| **`NA`** | Nullable `Int*`/`UInt*`, `Float*`, `BooleanDtype`, `StringDtype`, `ArrowDtype` | **Three-valued Kleene logic**: `NA & false == false`, `NA \| true == true`, `NA & true == NA`, `NA == NA -> NA` | Checked via `isna()`/`notna()`, never `==` |
| **`NaN`** | IEEE-754 `float32`, `float64`, `Float32Dtype`, `Float64Dtype` | `NaN != NaN` under IEEE-754; coerced cleanly by `isna()`, `fillna()`, `skipna: true` | Hardware FPU/SIMD mask support |
| **`NaT`** | `Timestamp`, `Timedelta`, `Period`, `DatetimeIndex`, `TimedeltaIndex`, `PeriodIndex` | Timestamp types use Big-Endian `NAT_WALLCLOCK_BE` (`0xFFFF_FFFF_FFFF_FFFF`, invalid calendar `MM=15, ss=63, ms=1023, tz_iana=511`); `Timedelta`/`Period` use `int64::MIN` (`-9223372036854775808`) | Zero extra validity bitmap overhead for primitive temporal columns |

## 2.2 Complete DType System & Domain Scalars
Arrow logical types (decimal, nested list/struct/map, date/time, dictionary, large strings) map onto `DType::ArrowBacked` / `DType::Categorical` as tabulated in Section 15.4; `$vmem` tier behaviour and checked-arithmetic rules are in Section 14.

```vetra
$enum: TimeUnit : uint8 { Second = 0, Milli = 1, Micro = 2, Nano = 3 }
$enum: TzScope : uint8 { Global = 0, Local = 1 }
$enum: ClosedSide : uint8 { Right = 0, Left = 1, Both = 2, Neither = 3 }
$enum: MissingKind : uint8 { Valid = 0, NaSentinel = 1, FloatNaN = 2, TemporalNaT = 3 }
$enum: JoinHow : uint8 { Inner = 0, Outer = 1, Left = 2, Right = 3, Cross = 4 }
$enum: DropnaHow : uint8 { Any = 0, All = 1 }
$enum: FillMethod : uint8 { None = 0, FfillPad = 1, BfillBackfill = 2, Nearest = 3 }
$enum: InterpMethod : uint8 { Linear = 0, Time = 1, Index = 2, Values = 3, Nearest = 4, Zero = 5, Slinear = 6, Quadratic = 7, Cubic = 8, Polynomial = 9, Spline = 10, Pchip = 11, Akima = 12, Pad = 13 }
$enum: RankMethod : uint8 { Average = 0, Min = 1, Max = 2, First = 3, Dense = 4 }
$enum: KeepDuplicates : uint8 { First = 0, Last = 1, KeepNone = 2 }
$enum: QuantileInterp : uint8 { Linear = 0, Lower = 1, Higher = 2, Midpoint = 3, Nearest = 4 }
$enum: AsofDirection : uint8 { Backward = 0, Forward = 1, Nearest = 2 }

$enum: DType : uint8 {
    # Machine primitives (NumPy-aligned)
    Int8 = 0, Int16 = 1, Int32 = 2, Int64 = 3,
    UInt8 = 4, UInt16 = 5, UInt32 = 6, UInt64 = 7,
    Float16 = 8, Float32 = 9, Float64 = 10,
    Bool = 11, Complex64 = 12, Complex128 = 13,
    Bytes = 14, ObjectAny = 15,
    # Nullable Pandas Extension DTypes (Kleene NA)
    NullableInt8 = 16, NullableInt16 = 17, NullableInt32 = 18, NullableInt64 = 19,
    NullableUInt8 = 20, NullableUInt16 = 21, NullableUInt32 = 22, NullableUInt64 = 23,
    NullableFloat32 = 24, NullableFloat64 = 25,
    NullableBoolean = 26, StringUtf8 = 27, StringArrow = 28,
    # Rich Domain DTypes (ALL Timestamp columns use 64-bit Big-Endian WALL-CLOCK-STAMP backing)
    Categorical = 29, Datetime64 = 30, DatetimeTZ = 31, WallClockStamp = 32,
    Timedelta64 = 33, Period = 34, Interval = 35, Sparse = 36, ArrowBacked = 37, CustomExtension = 38
}

$struct: NAScalar {
    $fn:"bool_and"(bool other) -> Option[bool];
    $fn:"bool_or"(bool other) -> Option[bool];
    $fn:"bool_xor"() -> NAScalar;
    $fn:"repr"() -> str;
}

$const: NAScalar NA = NAScalar {};
$const: int64 NAT_RAW_I64 = -9223372036854775808;
$const: uint64 NAT_WALLCLOCK_BE = 0xFFFF_FFFF_FFFF_FFFF;
$const: uint16 TZ_IANA_NAIVE = 511;
$const: usize IANA_TZ_COUNT = 320;

$struct: CategoricalDtype {
    $field: Vec[ScalarValue] categories;
    $field: bool ordered;
    $fn:"new"(Vec[ScalarValue] categories, bool ordered) -> CategoricalDtype;
}

$struct: DatetimeTZDtype {
    $field: TimeUnit unit;
    $field: str tz;                      # Canonical IANA timezone e.g. "UTC", "America/New_York"
    $field: TzScope tz_scope;            # 0 = Global timezone, 1 = Local timezone
    $field: uint16 tz_iana;              # 9-bit IANA index (0..511; 0..319 canonical active)
}

$struct: PeriodDtype {
    $field: str freq;                    # e.g. "D", "ME", "QE-DEC", "YE"
}

$struct: IntervalDtype {
    $field: DType subtype;
    $field: ClosedSide closed;
}

$struct: SparseDtype {
    $field: DType subtype;
    $field: ScalarValue fill_value;
}

$struct: ArrowDtype {
    $field: ArrowDataType arrow_type;    # Bridges directly to $std:$file:columnar::ArrowDataType
}

# Temporal & Domain Scalars (Timestamp strictly backed by 64-bit Big-Endian WALL-CLOCK-STAMP)
$struct: Timestamp {
    $field: WallClockStamp64 stamp;      # Mandatory 64-bit Big-Endian WALL-CLOCK-STAMP primary word
    $field: TimeUnit unit;               # Precision view; sub-ms nanosecond remainder stored in sub_ms_ns
    $field: uint32 sub_ms_ns;            # 0..999_999 optional sub-millisecond nanoseconds
    $field: Option[str] tz;

    $fn:"now"(Option[str] tz) -> Timestamp;
    $fn:"utcnow"() -> Timestamp;
    $fn:"from_wallclock_be"(uint64 raw_be, Option[TimeUnit] unit, uint32 sub_ms_ns) -> Result[Timestamp, DataFrameError];
    $fn:"to_wallclock_be"() -> uint64;
    $fn:"parse"(str iso_or_fmt, Option[str] format, Option[str] tz) -> Result[Timestamp, DataFrameError];
    $fn:"from_ymd_hms"(uint16 y, uint8 m, uint8 d, uint8 hh, uint8 mm, uint8 ss, int64 ns, Option[str] tz) -> Timestamp;
    $fn:"tz_localize"(Option[str] tz, str ambiguous, str nonexistent) -> Result[Timestamp, DataFrameError];
    $fn:"tz_convert"(Option[str] tz) -> Result[Timestamp, DataFrameError];
    $fn:"tz_scope"() -> TzScope;
    $fn:"tz_iana"() -> uint16;
    $fn:"is_dst"() -> bool;
    $fn:"is_leap_second"() -> bool;
    $fn:"is_leap_year"() -> bool;
    $fn:"is_time_slew"() -> bool;
    $fn:"am_pm"() -> uint8;         # 0 = AM, 1 = PM
    $fn:"millisecond"() -> uint16;  # 0..999 (10-bit ms field)
    $fn:"normalize"() -> Timestamp;
    $fn:"round"(str freq) -> Timestamp;
    $fn:"floor"(str freq) -> Timestamp;
    $fn:"ceil"(str freq) -> Timestamp;
    $fn:"to_period"(str freq) -> Period;
    $fn:"to_julian_date"() -> float64;
    $fn:"day_name"() -> str;
    $fn:"month_name"() -> str;
    $fn:"strftime"(str fmt) -> String;
    $fn:"isocalendar"() -> (int32, uint8, uint8);
    $fn:"as_unit"(TimeUnit new_unit) -> Timestamp;
}

$struct: Timedelta {
    $field: int64 value;
    $field: TimeUnit unit;

    $fn:"from_components"(int64 days, int64 hours, int64 minutes, int64 seconds, int64 millis, int64 micros, int64 nanos) -> Timedelta;
    $fn:"parse"(str text) -> Result[Timedelta, DataFrameError];
    $fn:"total_seconds"() -> float64;
    $fn:"components"() -> (int64, int64, int64, int64, int64, int64, int64);
    $fn:"round"(str freq) -> Timedelta;
    $fn:"floor"(str freq) -> Timedelta;
    $fn:"ceil"(str freq) -> Timedelta;
    $fn:"isoformat"() -> String;
    $fn:"as_unit"(TimeUnit new_unit) -> Timedelta;
}

$struct: Period {
    $field: int64 ordinal;
    $field: str freq;

    $fn:"now"(str freq) -> Period;
    $fn:"parse"(str text, str freq) -> Result[Period, DataFrameError];
    $fn:"asfreq"(str freq, str how) -> Period;
    $fn:"to_timestamp"(Option[str] freq, str how) -> Timestamp;
    $fn:"start_time"() -> Timestamp;
    $fn:"end_time"() -> Timestamp;
    $fn:"strftime"(str fmt) -> String;
}

$struct: Interval[T] {
    $field: T left;
    $field: T right;
    $field: ClosedSide closed;

    $fn:"contains"(T point) -> bool;
    $fn:"overlaps"(const &Interval[T] other) -> bool;
    $fn:"mid"() -> float64;
    $fn:"length"() -> T;
    $fn:"is_empty"() -> bool;
}

$cls: ($name <- "Categorical") {
    $attr: categories: Index;
    $attr: codes: Arr[int32];
    $attr: ordered: bool;

    $static $method: "from_codes"(const &[int32] codes, Index categories, bool ordered) -> Result[Categorical, DataFrameError];
    $method: "add_categories"(const &[ScalarValue] new_cats) -> Categorical;
    $method: "remove_categories"(const &[ScalarValue] removals) -> Categorical;
    $method: "remove_unused_categories"() -> Categorical;
    $method: "reorder_categories"(const &[ScalarValue] new_cats, bool ordered) -> Result[Categorical, DataFrameError];
    $method: "rename_categories"(const &[ScalarValue] new_names) -> Result[Categorical, DataFrameError];
    $method: "set_categories"(const &[ScalarValue] new_cats, bool ordered) -> Categorical;
    $method: "as_ordered"() -> Categorical;
    $method: "as_unordered"() -> Categorical;
}

# Custom Extension Type & Array Traits
$trait: ExtensionDtype {
    $fn:"type_name"() -> str;
    $fn:"na_value"() -> ScalarValue;
    $fn:"construct_array_type"() -> str;
    $fn:"construct_from_string"(str s) -> Result[Self, DataFrameError];
}

$trait: ExtensionArray {
    $fn:"dtype"() -> &dyn ExtensionDtype;
    $fn:"len"() -> usize;
    $fn:"isna"() -> Arr[bool];
    $fn:"take"(const &[int64] indices, bool allow_fill, ScalarValue fill_value) -> Self;
    $fn:"copy"() -> Self;
    $fn:"concat_same_type"(const &[&Self] to_concat) -> Self;
    $fn:"fillna"(ScalarValue value) -> Self;
    $fn:"dropna"() -> Self;
    $fn:"unique"() -> Self;
    $fn:"factorize"(bool use_na_sentinel) -> (Arr[int64], Self);
}
```

## 2.3 Mandatory 64-Bit Big-Endian `WALL-CLOCK-STAMP` Format & Scoped IANA Timezone Registry (`~320` Zones)

**Canonical Storage & Wire Invariant**: Every timestamp datatype in `$std::dataframe` (`Timestamp`, `Datetime64`, `DatetimeTZ`, `WallClockStamp`, `DatetimeIndex`, `Series`/`DataFrame` temporal columns, and `.dt` accessors) **MUST** encode and store its primary 64-bit timestamp word strictly in the **64-bit Big-Endian `WALL-CLOCK-STAMP`** format defined below:

```yaml
TIMESTAMP:
  SIZE: 64
  TYPE: "WALL-CLOCK-STAMP"
  ENDIANNESS: "Big-Endian"
  FORMAT: "DST << 63 | LEAP-SECOND << 62 | LEAP-YEAR-CHECK << 61 | TIME-SLEW << 60 | AM-PM << 59 | TZ-SCOPE << 58 | TZ-IANA << 49 | YYYY << 35 | MM << 31 | DD << 26 | HH << 22 | mm << 16 | ss << 10 | ms"
  FIELDS:
    - DST:             { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "Daylight-saving-time active flag" }
    - LEAP-SECOND:     { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "Leap-second insertion flag" }
    - LEAP-YEAR-CHECK: { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "Leap-year validity flag" }
    - TIME-SLEW:       { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "Clock-slew-in-progress flag" }
    - AM-PM:           { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "0=AM, 1=PM (12h annotation over the 24h HH field)" }
    - TZ-SCOPE:        { SIZE: 1,  RANGE: "0..1",     DESCRIPTION: "Timezone scope flag: 0=GLOBAL timezone, 1=LOCAL timezone" }
    - TZ-IANA:         { SIZE: 9,  RANGE: "0..511",   DESCRIPTION: "IANA-registered timezone index (tz database zone id)" }
    - YYYY:            { SIZE: 14, RANGE: "0..16383", DESCRIPTION: "Year" }
    - MM:              { SIZE: 4,  RANGE: "1..12",    DESCRIPTION: "Month" }
    - DD:              { SIZE: 5,  RANGE: "1..31",    DESCRIPTION: "Day of month" }
    - HH:              { SIZE: 4,  RANGE: "0..23",    DESCRIPTION: "Hour (upper bits with AM-PM annotation)" }
    - mm:              { SIZE: 6,  RANGE: "0..59",    DESCRIPTION: "Minute" }
    - ss:              { SIZE: 6,  RANGE: "0..59",    DESCRIPTION: "Second" }
    - ms:              { SIZE: 10, RANGE: "0..1023",  DESCRIPTION: "Millisecond" }
  BIT_SUM: "1+1+1+1+1+10+14+4+5+4+6+6+10 = 64"
```

### Bit-Slice Map & Bijective `AM-PM` + `HH` / `TZ-SCOPE` + `TZ-IANA` Semantics

| Bit Slice | Width | Field | Encoding / Range Rule |
| :--- | :--- | :--- | :--- |
| `[63]` | 1 bit | `DST` | `1` when daylight-saving time is active in the resolved `TZ-IANA` zone at `(YYYY, MM, DD, HH, mm, ss)`, else `0` |
| `[62]` | 1 bit | `LEAP-SECOND` | `1` during an active UTC leap-second insertion (`ss == 60` valid in 6-bit `ss`), else `0` |
| `[61]` | 1 bit | `LEAP-YEAR-CHECK` | `1` iff `(YYYY % 4 == 0 && YYYY % 100 != 0) \|\| (YYYY % 400 == 0)` |
| `[60]` | 1 bit | `TIME-SLEW` | `1` when hardware/NTP/PTP clock slew discipline is active, else `0` |
| `[59]` | 1 bit | `AM-PM` | `0 = AM` (`00:00..11:59`), `1 = PM` (`12:00..23:59`). Paired with 4-bit `HH` (`hour24 % 12`, values `0..11`) so `hour24 = (am_pm * 12) + hh_bits` encodes all `0..23` hours bijectively (`hour12` UI helper returns `12` when `hh_bits == 0`) |
| `[58]` | 1 bit | `TZ-SCOPE` | `0 = GLOBAL timezone` (UTC / GMT / TAI / GPS / fixed `Etc/GMT*`), `1 = LOCAL timezone` (geographic IANA regional zone) |
| `[57:49]` | 9 bits | `TZ-IANA` | Index `0..511` into `IanaTzDatabase` (`0..319` = `320` canonical active IANA `tzdb` zones; `320..510` reserved for future `tzdb` additions / site overrides; `511` = `TZ_IANA_NAIVE` timezone-naive marker) |
| `[48:35]` | 14 bits | `YYYY` | Proleptic Gregorian year `0..16383` |
| `[34:31]` | 4 bits | `MM` | Month `1..12` (`15` appears only in sentinel `NAT_WALLCLOCK_BE`) |
| `[30:26]` | 5 bits | `DD` | Day of month `1..31` |
| `[25:22]` | 4 bits | `HH` | 4-bit half-day hour `0..11` (`hour24 = (AM-PM << 0) * 12 + HH`, full range `0..23`) |
| `[21:16]` | 6 bits | `mm` | Minute `0..59` |
| `[15:10]` | 6 bits | `ss` | Second `0..59` (or `60` when `LEAP-SECOND == 1`) |
| `[9:0]` | 10 bits | `ms` | Millisecond `0..999` (`0..1023` physical 10-bit field; `1023` inside `NAT_WALLCLOCK_BE`) |

### Scoped IANA Timezone Database Partitioning (`320` Canonical Zones across Global & Local)

| `TZ-IANA` Range | `TZ-SCOPE` | Zone Count | IANA Category / Canonical Zones |
| :--- | :--- | :--- | :--- |
| **`0..29`** | `0` (`Global`) | `30` | Universal & fixed-offset global zones: `UTC`, `Etc/UTC`, `GMT`, `Etc/GMT`, `TAI`, `GPS`, `Etc/GMT+1..+12`, `Etc/GMT-1..-14` |
| **`30..69`** | `1` (`Local`) | `40` | `Africa/*` canonical regional zones (`Africa/Abidjan`, `Africa/Cairo`, `Africa/Casablanca`, `Africa/Johannesburg`, `Africa/Lagos`, `Africa/Nairobi`, ...) |
| **`70..169`** | `1` (`Local`) | `100` | `America/*` canonical regional zones (`America/New_York`, `America/Chicago`, `America/Denver`, `America/Los_Angeles`, `America/Toronto`, `America/Mexico_City`, `America/Sao_Paulo`, `America/Argentina/Buenos_Aires`, ...) |
| **`170..181`** | `1` (`Local`) | `12` | `Antarctica/*` & `Arctic/*` canonical zones (`Antarctica/McMurdo`, `Antarctica/Palmer`, `Arctic/Longyearbyen`, ...) |
| **`182..245`** | `1` (`Local`) | `64` | `Asia/*` canonical regional zones (`Asia/Kolkata`, `Asia/Tokyo`, `Asia/Shanghai`, `Asia/Singapore`, `Asia/Dubai`, `Asia/Seoul`, `Asia/Hong_Kong`, `Asia/Riyadh`, `Asia/Jakarta`, ...) |
| **`246..255`** | `1` (`Local`) | `10` | `Atlantic/*` canonical zones (`Atlantic/Azores`, `Atlantic/Bermuda`, `Atlantic/Reykjavik`, `Atlantic/Canary`, ...) |
| **`256..269`** | `1` (`Local`) | `14` | `Australia/*` canonical zones (`Australia/Sydney`, `Australia/Melbourne`, `Australia/Brisbane`, `Australia/Perth`, `Australia/Adelaide`, ...) |
| **`270..309`** | `1` (`Local`) | `40` | `Europe/*` canonical zones (`Europe/London`, `Europe/Paris`, `Europe/Berlin`, `Europe/Zurich`, `Europe/Amsterdam`, `Europe/Rome`, `Europe/Madrid`, `Europe/Istanbul`, ...) |
| **`310..319`** | `1` (`Local`) | `10` | `Indian/*` & `Pacific/*` canonical zones (`Pacific/Auckland`, `Pacific/Honolulu`, `Pacific/Fiji`, `Indian/Mauritius`, `Indian/Maldives`, ...) |
| **`320..510`** | `0 \| 1` | `191` slots | Reserved expansion headroom inside 9-bit `0..511` `tzdb` table for new IANA releases / backward link aliases |
| **`511`** (`0x1FF`) | `0` / Naive | `1` | `TZ_IANA_NAIVE`: timezone-naive wall-clock timestamp (no localized `tz`) |

```vetra
$struct: IanaZoneEntry {
    $field: uint16 tz_iana_id;           # 0..319 canonical active (or 511 naive)
    $field: TzScope scope;               # Global = 0, Local = 1
    $field: str iana_name;               # Canonical IANA identifier e.g. "UTC", "America/New_York", "Asia/Kolkata"
    $field: int32 std_offset_sec;        # Standard UTC offset in seconds
    $field: bool observes_dst;
    $field: str region;                  # e.g. "Global", "America", "Europe", "Asia", "Africa", ...
}

$struct: IanaTzDatabase {
    # Static .rodata 320-entry canonical table + SwissTable name/alias resolver
    $fn:"resolve"(str name_or_alias) -> Result[IanaZoneEntry, DataFrameError];
    $fn:"by_id"(uint16 tz_iana_id) -> Option[IanaZoneEntry];
    $fn:"is_global"(uint16 tz_iana_id) -> bool;
    $fn:"is_local"(uint16 tz_iana_id) -> bool;
    $fn:"list_global"() -> &[IanaZoneEntry];
    $fn:"list_local"() -> &[IanaZoneEntry];
    $fn:"count"() -> usize;              # Returns 320 canonical IANA entries (capacity 512)
}

$struct: WallClockStamp64 {
    $field: [8]uint8 be_bytes;           # Big-Endian 64-bit WALL-CLOCK-STAMP storage (MSB = bit 63 DST)

    $static $method: "pack"(
        bool dst, bool leap_second, bool leap_year_check, bool time_slew,
        TzScope tz_scope, uint16 tz_iana,
        uint16 year, uint8 month, uint8 day,
        uint8 hour24, uint8 minute, uint8 second, uint16 millis
    ) -> Result[WallClockStamp64, DataFrameError];
    $static $method: "from_u64_be"(uint64 raw_be) -> Result[WallClockStamp64, DataFrameError];
    $static $method: "from_be_bytes"(const &[8]uint8 bytes) -> Result[WallClockStamp64, DataFrameError];
    $static $method: "from_epoch_ms"(int64 epoch_ms, Option[str] tz, bool time_slew) -> Result[WallClockStamp64, DataFrameError];
    $static $method: "nat"() -> WallClockStamp64;  # Returns NAT_WALLCLOCK_BE (0xFFFF_FFFF_FFFF_FFFF)

    $method: "to_u64_be"() -> uint64;
    $method: "to_be_bytes"() -> [8]uint8;
    $method: "to_epoch_ms"() -> Result[int64, DataFrameError];
    $method: "is_nat"() -> bool;
    $method: "validate"() -> Result[void, DataFrameError];

    # Individual Bit-Field Extractors (Big-Endian bit positions 63..0)
    $method: "dst"() -> bool;               # bit 63
    $method: "leap_second"() -> bool;       # bit 62
    $method: "leap_year_check"() -> bool;   # bit 61
    $method: "time_slew"() -> bool;         # bit 60
    $method: "am_pm"() -> uint8;            # bit 59 (0=AM, 1=PM)
    $method: "tz_scope"() -> TzScope;       # bit 58 (0=GLOBAL, 1=LOCAL)
    $method: "tz_iana"() -> uint16;         # bits 57..49 (0..511)
    $method: "year"() -> uint16;            # bits 48..35 (0..16383)
    $method: "month"() -> uint8;            # bits 34..31 (1..12)
    $method: "day"() -> uint8;              # bits 30..26 (1..31)
    $method: "hour24"() -> uint8;           # (am_pm * 12) + hh_bits -> 0..23
    $method: "hour12"() -> uint8;           # 1..12 UI representation
    $method: "minute"() -> uint8;           # bits 21..16 (0..59)
    $method: "second"() -> uint8;           # bits 15..10 (0..59 / 60 leap)
    $method: "millisecond"() -> uint16;     # bits 9..0 (0..999)
}
```

---

# 3. COMPLETE INDEX HIERARCHY (`$std::dataframe::index`)

All index types share an immutable, hash-accelerated structural contract (`Index`) backed by SwissTable O(1) lookup (`$std::collections::HashMap`) built lazily on first `get_loc` / `get_indexer` / `join`.

```vetra
$cls: ($name <- "Index") {
    $attr: name: Option[str];
    $attr: dtype: DType;
    $attr: size: usize;
    $attr: nbytes: usize;
    $attr: is_unique: bool;
    $attr: has_duplicates: bool;
    $attr: is_monotonic_increasing: bool;
    $attr: is_monotonic_decreasing: bool;
    $attr: hasnans: bool;
    $attr: inferred_type: str;

    $static $method: "new"(Vec[ScalarValue] data, Option[DType] dtype, Option[str] name) -> Index;
    # Lookups & Indexers
    $method: "get_loc"(ScalarValue key) -> Result[IndexLocResult, DataFrameError]; # Int | Slice | BoolMask
    $method: "get_indexer"(const &Index target, FillMethod method, Option[int64] limit) -> Arr[int64];
    $method: "get_indexer_non_unique"(const &Index target) -> (Arr[int64], Arr[int64]);
    $method: "slice_indexer"(Option[ScalarValue] start, Option[ScalarValue] end, Option[int64] step) -> Range[usize];
    $method: "searchsorted"(ScalarValue value, str side) -> usize;
    # Set Operations
    $method: "union"(const &Index other, Option[bool] sort) -> Index;
    $method: "intersection"(const &Index other, Option[bool] sort) -> Index;
    $method: "difference"(const &Index other, Option[bool] sort) -> Index;
    $method: "symmetric_difference"(const &Index other, Option[str] result_name, Option[bool] sort) -> Index;
    # Filtering, Deduplication, Sorting & Conversion
    $method: "isin"(const &[ScalarValue] values) -> Arr[bool];
    $method: "duplicated"(KeepDuplicates keep) -> Arr[bool];
    $method: "drop_duplicates"(KeepDuplicates keep) -> Index;
    $method: "unique"() -> Index;
    $method: "nunique"(bool dropna) -> usize;
    $method: "value_counts"(bool normalize, bool sort, bool ascending, bool dropna) -> Series;
    $method: "sort_values"(bool ascending, bool return_indexer, str na_position) -> Index;
    $method: "argsort"(bool ascending) -> Arr[int64];
    $method: "reindex"(const &Index target, FillMethod method, Option[int64] limit) -> (Index, Option[Arr[int64]]);
    $method: "map"($fn(ScalarValue) -> ScalarValue mapper) -> Index;
    $method: "where"(const &[bool] cond, ScalarValue other) -> Index;
    $method: "putmask"(const &[bool] mask, ScalarValue value) -> Index;
    $method: "fillna"(ScalarValue value) -> Index;
    $method: "dropna"(DropnaHow how) -> Index;
    $method: "insert"(int64 loc, ScalarValue item) -> Index;
    $method: "delete"(const &[int64] locs) -> Index;
    $method: "append"(const &[&Index] others) -> Index;
    $method: "repeat"(usize repeats) -> Index;
    $method: "take"(const &[int64] indices) -> Index;
    $method: "astype"(DType new_dtype) -> Result[Index, DataFrameError];
    $method: "rename"(Option[str] new_name) -> Index;
    $method: "set_names"(Vec[Option[str]] names) -> Index;
    $method: "to_series"(Option[Index] index, Option[str] name) -> Series;
    $method: "to_frame"(bool index, Option[str] name) -> DataFrame;
    $method: "to_list"() -> Vec[ScalarValue];
    $method: "memory_usage"(bool deep) -> usize;
    $method: "equals"(const &Index other) -> bool;
}

# 1. RangeIndex — O(1) memory arithmetic progression index
$cls: ($name <- "RangeIndex"; $extends <- "Index") {
    $attr: start: int64;
    $attr: stop: int64;
    $attr: step: int64;
    $static $method: "new"(int64 start, int64 stop, int64 step, Option[str] name) -> RangeIndex;
    $static $method: "from_range"(Range[int64] r, Option[str] name) -> RangeIndex;
}

# 2. CategoricalIndex — Fixed vocabulary index
$cls: ($name <- "CategoricalIndex"; $extends <- "Index") {
    $attr: categories: Index;
    $attr: codes: Arr[int32];
    $attr: ordered: bool;
    $method: "add_categories"(const &[ScalarValue] cats) -> CategoricalIndex;
    $method: "remove_categories"(const &[ScalarValue] cats) -> CategoricalIndex;
    $method: "reorder_categories"(const &[ScalarValue] cats, bool ordered) -> Result[CategoricalIndex, DataFrameError];
    $method: "rename_categories"(const &[ScalarValue] names) -> Result[CategoricalIndex, DataFrameError];
    $method: "set_categories"(const &[ScalarValue] cats, bool ordered) -> CategoricalIndex;
    $method: "as_ordered"() -> CategoricalIndex;
    $method: "as_unordered"() -> CategoricalIndex;
}

# 3. MultiIndex — Hierarchical multi-level index
$cls: ($name <- "MultiIndex"; $extends <- "Index") {
    $attr: levels: Vec[Index];
    $attr: codes: Vec[Arr[int32]];
    $attr: names: Vec[Option[str]];
    $attr: nlevels: usize;
    $attr: levshape: Vec[usize];

    $static $method: "from_arrays"(Vec[Vec[ScalarValue]] arrays, Option[Vec[str]] names) -> MultiIndex;
    $static $method: "from_tuples"(Vec[Vec[ScalarValue]] tuples, Option[Vec[str]] names) -> MultiIndex;
    $static $method: "from_product"(Vec[Vec[ScalarValue]] iterables, Option[Vec[str]] names) -> MultiIndex;
    $static $method: "from_frame"(const &DataFrame df, Option[Vec[str]] names) -> MultiIndex;
    $method: "get_level_values"(LevelKey level) -> Index;
    $method: "set_levels"(Vec[Index] levels, Option[Vec[LevelKey]] level) -> MultiIndex;
    $method: "set_codes"(Vec[Arr[int32]] codes, Option[Vec[LevelKey]] level) -> MultiIndex;
    $method: "swaplevel"(LevelKey i, LevelKey j) -> MultiIndex;
    $method: "reorder_levels"(Vec[LevelKey] order) -> MultiIndex;
    $method: "droplevel"(LevelKey level) -> Index;
    $method: "remove_unused_levels"() -> MultiIndex;
    $method: "to_flat_index"() -> Index;
    $method: "sortlevel"(LevelKey level, bool ascending, bool sort_remaining) -> (MultiIndex, Arr[int64]);
    $method: "truncate"(Option[ScalarValue] before, Option[ScalarValue] after) -> MultiIndex;
}

# 4. IntervalIndex — Bin & range interval index
$cls: ($name <- "IntervalIndex"; $extends <- "Index") {
    $attr: left: Index;
    $attr: right: Index;
    $attr: mid: Index;
    $attr: length: Index;
    $attr: closed: ClosedSide;
    $attr: is_non_overlapping_monotonic: bool;

    $static $method: "from_breaks"(const &[float64] breaks, ClosedSide closed, Option[str] name) -> IntervalIndex;
    $static $method: "from_arrays"(const &Index left, const &Index right, ClosedSide closed) -> IntervalIndex;
    $static $method: "from_tuples"(const &[(float64, float64)] data, ClosedSide closed) -> IntervalIndex;
    $method: "overlaps"(const &Interval[float64] other) -> Arr[bool];
    $method: "contains"(float64 point) -> Arr[bool];
    $method: "set_closed"(ClosedSide closed) -> IntervalIndex;
}

# 5. DatetimeIndex, 6. TimedeltaIndex, 7. PeriodIndex
# DatetimeIndex stores dense contiguous 64-bit Big-Endian WallClockStamp64 elements in $vmem
$cls: ($name <- "DatetimeIndex"; $extends <- "Index") {
    $attr: tz: Option[str];
    $attr: tz_scope: TzScope;
    $attr: tz_iana: uint16;
    $attr: freq: Option[str];
    $attr: unit: TimeUnit;
    $attr: is_dst: Arr[bool];           $attr: is_leap_second: Arr[bool];
    $attr: is_time_slew: Arr[bool];     $attr: am_pm: Arr[uint8];
    $attr: year: Index;       $attr: month: Index;       $attr: day: Index;
    $attr: hour: Index;       $attr: minute: Index;      $attr: second: Index;
    $attr: millisecond: Index;$attr: microsecond: Index; $attr: nanosecond: Index;
    $attr: quarter: Index;
    $attr: dayofweek: Index;  $attr: dayofyear: Index;   $attr: is_leap_year: Arr[bool];
    $attr: is_month_start: Arr[bool];  $attr: is_month_end: Arr[bool];
    $attr: is_quarter_start: Arr[bool];$attr: is_quarter_end: Arr[bool];
    $attr: is_year_start: Arr[bool];   $attr: is_year_end: Arr[bool];

    $method: "as_wallclock_be"() -> Arr[uint64];
    $method: "isocalendar"() -> DataFrame;
    $method: "normalize"() -> DatetimeIndex;
    $method: "strftime"(str date_format) -> Index;
    $method: "snap"(str freq) -> DatetimeIndex;
    $method: "tz_localize"(Option[str] tz, str ambiguous, str nonexistent) -> Result[DatetimeIndex, DataFrameError];
    $method: "tz_convert"(Option[str] tz) -> Result[DatetimeIndex, DataFrameError];
    $method: "to_period"(Option[str] freq) -> PeriodIndex;
    $method: "to_julian_date"() -> Index;
    $method: "indexer_at_time"(str time, bool asof) -> Arr[int64];
    $method: "indexer_between_time"(str start_time, str end_time, bool include_start, bool include_end) -> Arr[int64];
    $method: "mean"() -> Timestamp;
    $method: "std"() -> Timedelta;
    $method: "round"(str freq) -> DatetimeIndex;
    $method: "floor"(str freq) -> DatetimeIndex;
    $method: "ceil"(str freq) -> DatetimeIndex;
}

$cls: ($name <- "TimedeltaIndex"; $extends <- "Index") {
    $attr: days: Index; $attr: seconds: Index; $attr: microseconds: Index; $attr: nanoseconds: Index;
    $method: "components"() -> DataFrame;
    $method: "total_seconds"() -> Index;
    $method: "round"(str freq) -> TimedeltaIndex;
    $method: "floor"(str freq) -> TimedeltaIndex;
    $method: "ceil"(str freq) -> TimedeltaIndex;
}

$cls: ($name <- "PeriodIndex"; $extends <- "Index") {
    $attr: freq: str; $attr: qyear: Index; $attr: start_time: DatetimeIndex; $attr: end_time: DatetimeIndex;
    $method: "asfreq"(str freq, str how) -> PeriodIndex;
    $method: "to_timestamp"(Option[str] freq, str how) -> DatetimeIndex;
    $method: "strftime"(str fmt) -> Index;
}
```

---

# 4. `Series` CLASS & COMPLETE API (`$std::dataframe::series`)

`Series` is a 1D labeled columnar container stored in `$vmem.$tier2_dram` (with SIMD chunk residency in `$tier0_cache`), paired with an `Index` and domain accessors (`.str`, `.dt`, `.cat`, `.sparse`, `.plot`). All timestamp `Series` (`Datetime64`, `DatetimeTZ`, `WallClockStamp`) store contiguous **64-bit Big-Endian `WallClockStamp64`** elements.

```vetra
$cls: ($name <- "Series") {
    # Attributes & Properties
    $attr: index: Index;
    $attr: dtype: DType;
    $attr: name: Option[str];
    $attr: shape: (usize,);
    $attr: ndim: usize;              # Always 1
    $attr: size: usize;
    $attr: nbytes: usize;
    $attr: empty: bool;
    $attr: hasnans: bool;
    $attr: is_unique: bool;
    $attr: is_monotonic_increasing: bool;
    $attr: is_monotonic_decreasing: bool;
    $attr: attrs: $dict;
    $attr: flags: DataFlags;

    # Indexer & Domain Accessor Properties
    $attr: loc: LocIndexer;
    $attr: iloc: IlocIndexer;
    $attr: at: AtIndexer;
    $attr: iat: IatIndexer;
    $attr: str: StringMethods;
    $attr: dt: DatetimeProperties;
    $attr: cat: CategoricalAccessor;
    $attr: sparse: SparseAccessor;
    $attr: plot: PlotAccessor;

    # Creation & Conversions
    $static $method: "new"(Vec[ScalarValue] data, Option[Index] index, Option[DType] dtype, Option[str] name, bool copy) -> Series;
    $static $method: "from_dict"($dict data, Option[DType] dtype, Option[str] name) -> Series;
    $static $method: "from_vec"[T](const &Vec[T] vec, Option[Index] index, Option[str] name) -> Series;
    $static $method: "from_linalg_vec"[T](const &$std::linalg::Vec[T] vec, Option[Index] index, Option[str] name) -> Series;
    $static $method: "from_arrow"(const &RecordBatch batch, usize col_idx) -> Series;
    $method: "astype"(DType dtype, bool copy) -> Result[Series, DataFrameError];
    $method: "convert_dtypes"(bool infer_objects, bool convert_string, bool convert_integer, bool convert_boolean, bool convert_floating) -> Series;
    $method: "infer_objects"() -> Series;
    $method: "copy"(bool deep) -> Series;
    $method: "to_numpy"(Option[DType] dtype, bool copy) -> Arr[uint8];
    $method: "to_linalg_vec"[T]() -> Result[$std::linalg::Vec[T], DataFrameError];
    $method: "to_list"() -> Vec[ScalarValue];
    $method: "to_dict"() -> $dict;
    $method: "to_frame"(Option[str] name) -> DataFrame;
    $method: "memory_usage"(bool index, bool deep) -> usize;

    # Indexing & Iteration
    $method: "get"(ScalarValue key, ScalarValue default_val) -> ScalarValue;
    $method: "keys"() -> Index;
    $method: "items"() -> Vec[(ScalarValue, ScalarValue)];
    $method: "pop"(ScalarValue item) -> Result[ScalarValue, DataFrameError];
    $method: "xs"(ScalarValue key, LevelKey level, bool drop_level) -> Series;
    $method: "head"(int64 n) -> Series;
    $method: "tail"(int64 n) -> Series;

    # Binary Arithmetic & Comparison Operators (with index alignment + fill_value)
    $method: "add"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "sub"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "mul"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "div"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "truediv"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "floordiv"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "mod"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "pow"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "radd"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rsub"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rmul"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rtruediv"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rfloordiv"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rmod"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "rpow"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "dot"(const &SeriesOrMat other) -> ScalarOrSeries;
    $method: "lt"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "gt"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "le"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "ge"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "ne"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "eq"(const &SeriesOrScalar other, Option[ScalarValue] fill_value) -> Series;
    $method: "combine"(const &Series other, $fn(ScalarValue, ScalarValue) -> ScalarValue func, Option[ScalarValue] fill_value) -> Series;
    $method: "combine_first"(const &Series other) -> Series;
    $method: "round"(int32 decimals) -> Series;
    $method: "between"(ScalarValue left, ScalarValue right, str inclusive) -> Series;
    $method: "clip"(Option[ScalarValue] lower, Option[ScalarValue] upper) -> Series;

    # Function Application, GroupBy & Windowing
    $method: "apply"($fn(ScalarValue) -> ScalarValue func) -> Series;
    $method: "agg"(const &AggSpec func) -> ScalarOrSeries;
    $method: "aggregate"(const &AggSpec func) -> ScalarOrSeries;
    $method: "transform"(const &AggSpec func) -> Series;
    $method: "map"(const &MapperOrDict arg, Option[str] na_action) -> Series;
    $method: "pipe"[R]($fn(&Series) -> R func) -> R;
    $method: "groupby"(const &GroupKeySpec by, Option[LevelKey] level, bool sort, bool observed, bool dropna) -> SeriesGroupBy;
    $method: "rolling"(WindowSpec window, Option[usize] min_periods, bool center, Option[str] win_type, Option[str] on, ClosedSide closed, usize step) -> Rolling;
    $method: "expanding"(usize min_periods) -> Expanding;
    $method: "ewm"(Option[float64] com, Option[float64] span, Option[float64] halflife, Option[float64] alpha, usize min_periods, bool adjust, bool ignore_na) -> ExponentialMovingWindow;

    # Computations & Descriptive Statistics (SIMD-accelerated)
    $method: "abs"() -> Series;
    $method: "all"(bool skipna) -> bool;
    $method: "any"(bool skipna) -> bool;
    $method: "autocorr"(int64 lag) -> float64;
    $method: "corr"(const &Series other, str method, Option[usize] min_periods) -> float64;
    $method: "cov"(const &Series other, Option[usize] min_periods, int32 ddof) -> float64;
    $method: "count"() -> usize;
    $method: "cummax"(bool skipna) -> Series;
    $method: "cummin"(bool skipna) -> Series;
    $method: "cumprod"(bool skipna) -> Series;
    $method: "cumsum"(bool skipna) -> Series;
    $method: "describe"(Option[const &[float64]] percentiles) -> Series;
    $method: "diff"(int64 periods) -> Series;
    $method: "factorize"(bool sort, bool use_na_sentinel) -> (Arr[int64], Index);
    $method: "kurt"(bool skipna) -> float64;
    $method: "kurtosis"(bool skipna) -> float64;
    $method: "max"(bool skipna) -> ScalarValue;
    $method: "mean"(bool skipna) -> float64;
    $method: "median"(bool skipna) -> float64;
    $method: "min"(bool skipna) -> ScalarValue;
    $method: "mode"(bool dropna) -> Series;
    $method: "nlargest"(usize n, KeepDuplicates keep) -> Series;
    $method: "nsmallest"(usize n, KeepDuplicates keep) -> Series;
    $method: "pct_change"(int64 periods, Option[str] fill_method) -> Series;
    $method: "prod"(bool skipna, usize min_count) -> ScalarValue;
    $method: "quantile"(float64 q, QuantileInterp interpolation) -> ScalarValue;
    $method: "rank"(RankMethod method, bool numeric_only, str na_option, bool ascending, bool pct) -> Series;
    $method: "sem"(bool skipna, int32 ddof) -> float64;
    $method: "skew"(bool skipna) -> float64;
    $method: "std"(bool skipna, int32 ddof) -> float64;
    $method: "sum"(bool skipna, usize min_count) -> ScalarValue;
    $method: "var"(bool skipna, int32 ddof) -> float64;
    $method: "unique"() -> Arr[ScalarValue];
    $method: "nunique"(bool dropna) -> usize;
    $method: "value_counts"(bool normalize, bool sort, bool ascending, Option[usize] bins, bool dropna) -> Series;
    $method: "idxmax"(bool skipna) -> Option[ScalarValue];
    $method: "idxmin"(bool skipna) -> Option[ScalarValue];
    $method: "argmax"(bool skipna) -> int64;
    $method: "argmin"(bool skipna) -> int64;

    # Reindexing, Missing Data, Sorting, Reshaping & Time Series
    $method: "align"(const &Series other, JoinHow join, Option[ScalarValue] fill_value, FillMethod method) -> (Series, Series);
    $method: "drop"(const &[ScalarValue] labels) -> Series;
    $method: "drop_duplicates"(KeepDuplicates keep) -> Series;
    $method: "duplicated"(KeepDuplicates keep) -> Series;
    $method: "equals"(const &Series other) -> bool;
    $method: "isin"(const &[ScalarValue] values) -> Series;
    $method: "reindex"(const &Index index, FillMethod method, Option[ScalarValue] fill_value, Option[int64] limit) -> Series;
    $method: "reindex_like"(const &Series other, FillMethod method) -> Series;
    $method: "rename"(const &RenameSpec index) -> Series;
    $method: "rename_axis"(const &RenameAxisSpec mapper) -> Series;
    $method: "reset_index"(Option[LevelKey] level, bool drop, Option[str] name) -> SeriesOrFrame;
    $method: "sample"(Option[usize] n, Option[float64] frac, bool replace, Option[const &Series] weights, Option[uint64] random_state) -> Series;
    $method: "set_axis"(const &Index labels, bool copy) -> Series;
    $method: "take"(const &[int64] indices) -> Series;
    $method: "truncate"(Option[ScalarValue] before, Option[ScalarValue] after, bool copy) -> Series;
    $method: "where"(const &Series cond, ScalarValue other) -> Series;
    $method: "mask"(const &Series cond, ScalarValue other) -> Series;
    $method: "case_when"(const &[(Series, SeriesOrScalar)] caselist) -> Series;
    $method: "add_prefix"(str prefix) -> Series;
    $method: "add_suffix"(str suffix) -> Series;
    $method: "filter"(Option[const &[ScalarValue]] items, Option[str] like, Option[str] regex) -> Series;
    $method: "bfill"(Option[int64] limit) -> Series;
    $method: "ffill"(Option[int64] limit) -> Series;
    $method: "dropna"() -> Series;
    $method: "fillna"(ScalarValue value, Option[int64] limit) -> Series;
    $method: "interpolate"(InterpMethod method, Option[int64] limit, str limit_direction) -> Series;
    $method: "isna"() -> Series;
    $method: "notna"() -> Series;
    $method: "replace"(const &ReplaceSpec to_replace, const &ReplaceSpec value, bool regex) -> Series;
    $method: "argsort"(str kind, str na_position) -> Series;
    $method: "sort_values"(bool ascending, str kind, str na_position, bool ignore_index) -> Series;
    $method: "sort_index"(Option[LevelKey] level, bool ascending, str na_position, bool sort_remaining) -> Series;
    $method: "swaplevel"(LevelKey i, LevelKey j) -> Series;
    $method: "unstack"(LevelKey level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "explode"(bool ignore_index) -> Series;
    $method: "searchsorted"(ScalarValue value, str side) -> int64;
    $method: "compare"(const &Series other, bool align_axis, bool keep_shape, bool keep_equal) -> DataFrame;
    $method: "update"(const &Series other) -> void;
    $method: "repeat"(usize repeats) -> Series;
    $method: "squeeze"() -> ScalarOrSeries;
    $method: "asof"(const &Index where_idx, Option[str] subset) -> SeriesOrScalar;
    $method: "shift"(int64 periods, Option[str] freq, Option[ScalarValue] fill_value) -> Series;
    $method: "first_valid_index"() -> Option[ScalarValue];
    $method: "last_valid_index"() -> Option[ScalarValue];
    $method: "resample"(str rule, ClosedSide closed, str label, Option[str] origin, Option[Timedelta] offset) -> Resampler;
    $method: "tz_convert"(Option[str] tz, bool copy) -> Result[Series, DataFrameError];
    $method: "tz_localize"(Option[str] tz, str ambiguous, str nonexistent, bool copy) -> Result[Series, DataFrameError];
    $method: "at_time"(str time, bool asof) -> Series;
    $method: "between_time"(str start_time, str end_time, bool inclusive) -> Series;
    $method: "to_period"(Option[str] freq) -> Series;
    $method: "to_timestamp"(Option[str] freq, str how) -> Series;
    # Serialization shortcuts
    $method: "to_csv"(Option[str] path_or_buf, str sep, bool header, bool index) -> Result[Option[String], DataFrameIoError];
    $method: "to_json"(Option[str] path_or_buf, str orient) -> Result[Option[String], DataFrameIoError];
    $method: "to_markdown"(Option[str] buf, bool index) -> String;
    $method: "to_string"(Option[usize] max_rows) -> String;
}
```

---

# 5. `DataFrame` CLASS & COMPLETE API (`$std::dataframe::frame`)

`DataFrame` manages a 2D heterogeneous collection of equal-length Arrow/Vetra `Series` columns indexed by row `index: Index` and column `columns: Index`, with Copy-on-Write column reference counting and multi-core `$tc` parallel execution for scans, joins, sorting, and `GroupBy`. Every timestamp column (`Datetime64`, `DatetimeTZ`, `WallClockStamp`) strictly adheres to the **64-bit Big-Endian `WALL-CLOCK-STAMP`** column buffer format.

```vetra
$cls: ($name <- "DataFrame") {
    # Core Structural Attributes
    $attr: index: Index;
    $attr: columns: Index;
    $attr: dtypes: Series;
    $attr: shape: (usize, usize);
    $attr: ndim: usize;              # Always 2
    $attr: size: usize;              # rows * cols
    $attr: empty: bool;
    $attr: axes: (Index, Index);
    $attr: attrs: $dict;
    $attr: flags: DataFlags;

    # Indexer, Style & Plot Accessor Properties
    $attr: loc: LocIndexer;
    $attr: iloc: IlocIndexer;
    $attr: at: AtIndexer;
    $attr: iat: IatIndexer;
    $attr: style: Styler;
    $attr: plot: PlotAccessor;
    $attr: T: DataFrame;             # Transpose property

    # Creation & Conversion
    $static $method: "new"($dict data, Option[Index] index, Option[Index] columns, Option[DType] dtype, bool copy) -> DataFrame;
    $static $method: "from_dict"($dict data, str orient, Option[DType] dtype, Option[Index] columns) -> DataFrame;
    $static $method: "from_records"(Vec[$dict] records, Option[Index] index, Option[Vec[str]] exclude, Option[Vec[str]] columns) -> DataFrame;
    $static $method: "from_arrow"(const &RecordBatch batch) -> DataFrame;
    $static $method: "from_struct_vec"[T](const &Vec[T] items) -> DataFrame;
    $static $method: "from_mat"[T](const &$std::linalg::Mat[T] mat, Option[Index] index, Option[Index] columns) -> DataFrame;
    $method: "info"(bool verbose, Option[usize] max_cols, bool memory_usage, bool show_counts) -> String;
    $method: "select_dtypes"(Option[const &[DType]] include, Option[const &[DType]] exclude) -> DataFrame;
    $method: "astype"(const &DtypeMap dtype, bool copy) -> Result[DataFrame, DataFrameError];
    $method: "convert_dtypes"(bool infer_objects, bool convert_string, bool convert_integer, bool convert_boolean, bool convert_floating) -> DataFrame;
    $method: "infer_objects"() -> DataFrame;
    $method: "copy"(bool deep) -> DataFrame;
    $method: "set_flags"(bool allows_duplicate_labels) -> DataFrame;
    $method: "memory_usage"(bool index, bool deep) -> Series;
    $method: "to_arrow"() -> RecordBatch;
    $method: "to_mat"[T]() -> Result[$std::linalg::Mat[T], DataFrameError];
    $method: "to_tensor"[T]() -> Result[$std::linalg::Tensor[T], DataFrameError];
    $method: "to_numpy"(Option[DType] dtype, bool copy) -> Arr[uint8];
    $method: "to_dict"(str orient, bool into_ordered) -> $dict;
    $method: "to_records"(bool index, Option[Vec[str]] column_dtypes) -> Vec[$dict];

    # Indexing, Iteration & Expression Engine
    $method: "head"(int64 n) -> DataFrame;
    $method: "tail"(int64 n) -> DataFrame;
    $method: "insert"(usize loc, str column, const &SeriesOrVec value, bool allow_duplicates) -> Result[void, DataFrameError];
    $method: "isetitem"(usize loc, const &SeriesOrVec value) -> void;
    $method: "keys"() -> Index;
    $method: "items"() -> Vec[(ScalarValue, Series)];
    $method: "iterrows"() -> Vec[(ScalarValue, Series)];
    $method: "itertuples"(bool index, Option[str] name) -> Vec[RowTuple];
    $method: "pop"(str item) -> Result[Series, DataFrameError];
    $method: "xs"(ScalarValue key, uint8 axis, LevelKey level, bool drop_level) -> SeriesOrFrame;
    $method: "get"(str key, Option[Series] default_val) -> Option[Series];
    $method: "isin"(const &IsinSpec values) -> DataFrame;
    $method: "where"(const &DataFrame cond, const &OtherSpec other) -> DataFrame;
    $method: "mask"(const &DataFrame cond, const &OtherSpec other) -> DataFrame;
    $method: "query"(str expr, bool inplace) -> Result[DataFrame, DataFrameError];
    $method: "eval"(str expr, bool inplace) -> Result[SeriesOrFrame, DataFrameError];

    # Binary Arithmetic & Comparison Operators
    $method: "add"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "sub"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "mul"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "div"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "truediv"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "floordiv"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "mod"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "pow"(const &FrameOrSeriesOrScalar other, uint8 axis, Option[LevelKey] level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "dot"(const &FrameOrSeries other) -> SeriesOrFrame;
    $method: "lt"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "gt"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "le"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "ge"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "ne"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "eq"(const &FrameOrSeriesOrScalar other, uint8 axis) -> DataFrame;
    $method: "combine"(const &DataFrame other, $fn(Series, Series) -> Series func, Option[ScalarValue] fill_value, bool overwrite) -> DataFrame;
    $method: "combine_first"(const &DataFrame other) -> DataFrame;

    # Function Application, GroupBy & Windowing
    $method: "apply"($fn(Series) -> SeriesOrScalar func, uint8 axis, bool raw, Option[str] result_type) -> SeriesOrFrame;
    $method: "map"($fn(ScalarValue) -> ScalarValue func, Option[str] na_action) -> DataFrame;
    $method: "pipe"[R]($fn(&DataFrame) -> R func) -> R;
    $method: "agg"(const &AggSpec func, uint8 axis) -> SeriesOrFrame;
    $method: "aggregate"(const &AggSpec func, uint8 axis) -> SeriesOrFrame;
    $method: "transform"(const &AggSpec func, uint8 axis) -> DataFrame;
    $method: "groupby"(const &GroupKeySpec by, uint8 axis, Option[LevelKey] level, bool as_index, bool sort, bool observed, bool dropna) -> DataFrameGroupBy;
    $method: "rolling"(WindowSpec window, Option[usize] min_periods, bool center, Option[str] win_type, Option[str] on, uint8 axis, ClosedSide closed, usize step) -> Rolling;
    $method: "expanding"(usize min_periods, uint8 axis) -> Expanding;
    $method: "ewm"(Option[float64] com, Option[float64] span, Option[float64] halflife, Option[float64] alpha, usize min_periods, bool adjust, bool ignore_na, uint8 axis) -> ExponentialMovingWindow;

    # Computations & Descriptive Statistics
    $method: "abs"() -> DataFrame;
    $method: "all"(uint8 axis, bool bool_only, bool skipna) -> Series;
    $method: "any"(uint8 axis, bool bool_only, bool skipna) -> Series;
    $method: "clip"(Option[ScalarValue] lower, Option[ScalarValue] upper, uint8 axis) -> DataFrame;
    $method: "corr"(str method, usize min_periods, bool numeric_only) -> DataFrame;
    $method: "corrwith"(const &FrameOrSeries other, uint8 axis, bool drop, str method, bool numeric_only) -> Series;
    $method: "count"(uint8 axis, bool numeric_only) -> Series;
    $method: "cov"(Option[usize] min_periods, int32 ddof, bool numeric_only) -> DataFrame;
    $method: "cummax"(uint8 axis, bool skipna) -> DataFrame;
    $method: "cummin"(uint8 axis, bool skipna) -> DataFrame;
    $method: "cumprod"(uint8 axis, bool skipna) -> DataFrame;
    $method: "cumsum"(uint8 axis, bool skipna) -> DataFrame;
    $method: "describe"(Option[const &[float64]] percentiles, Option[const &[DType]] include, Option[const &[DType]] exclude) -> DataFrame;
    $method: "diff"(int64 periods, uint8 axis) -> DataFrame;
    $method: "kurt"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "max"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "mean"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "median"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "min"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "mode"(uint8 axis, bool numeric_only, bool dropna) -> DataFrame;
    $method: "pct_change"(int64 periods, Option[str] fill_method, uint8 axis) -> DataFrame;
    $method: "prod"(uint8 axis, bool skipna, bool numeric_only, usize min_count) -> Series;
    $method: "quantile"(const &[float64] q, uint8 axis, bool numeric_only, QuantileInterp interpolation) -> SeriesOrFrame;
    $method: "rank"(uint8 axis, RankMethod method, bool numeric_only, str na_option, bool ascending, bool pct) -> DataFrame;
    $method: "round"(int32 decimals) -> DataFrame;
    $method: "sem"(uint8 axis, bool skipna, int32 ddof, bool numeric_only) -> Series;
    $method: "skew"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "sum"(uint8 axis, bool skipna, bool numeric_only, usize min_count) -> Series;
    $method: "std"(uint8 axis, bool skipna, int32 ddof, bool numeric_only) -> Series;
    $method: "var"(uint8 axis, bool skipna, int32 ddof, bool numeric_only) -> Series;
    $method: "nunique"(uint8 axis, bool dropna) -> Series;
    $method: "value_counts"(Option[const &[str]] subset, bool normalize, bool sort, bool ascending, bool dropna) -> Series;
    $method: "idxmax"(uint8 axis, bool skipna, bool numeric_only) -> Series;
    $method: "idxmin"(uint8 axis, bool skipna, bool numeric_only) -> Series;

    # Reindexing, Label Manipulation & Missing Data
    $method: "add_prefix"(str prefix, uint8 axis) -> DataFrame;
    $method: "add_suffix"(str suffix, uint8 axis) -> DataFrame;
    $method: "align"(const &DataFrame other, JoinHow join, Option[uint8] axis, Option[ScalarValue] fill_value) -> (DataFrame, DataFrame);
    $method: "drop"(Option[const &[ScalarValue]] labels, uint8 axis, Option[const &[ScalarValue]] index, Option[const &[ScalarValue]] columns, str errors) -> DataFrame;
    $method: "drop_duplicates"(Option[const &[str]] subset, KeepDuplicates keep, bool ignore_index) -> DataFrame;
    $method: "duplicated"(Option[const &[str]] subset, KeepDuplicates keep) -> Series;
    $method: "equals"(const &DataFrame other) -> bool;
    $method: "filter"(Option[const &[str]] items, Option[str] like, Option[str] regex, Option[uint8] axis) -> DataFrame;
    $method: "reindex"(Option[const &Index] index, Option[const &Index] columns, FillMethod method, Option[ScalarValue] fill_value, Option[int64] limit) -> DataFrame;
    $method: "reindex_like"(const &DataFrame other, FillMethod method, Option[int64] limit) -> DataFrame;
    $method: "rename"(Option[const &RenameSpec] index, Option[const &RenameSpec] columns, bool copy, str errors) -> DataFrame;
    $method: "rename_axis"(const &RenameAxisSpec mapper, uint8 axis) -> DataFrame;
    $method: "reset_index"(Option[LevelKey] level, bool drop, Option[str] name, bool allow_duplicates) -> DataFrame;
    $method: "sample"(Option[usize] n, Option[float64] frac, bool replace, Option[const &Series] weights, Option[uint64] random_state, uint8 axis, bool ignore_index) -> DataFrame;
    $method: "set_axis"(const &Index labels, uint8 axis, bool copy) -> DataFrame;
    $method: "set_index"(const &[str] keys, bool drop, bool append, bool verify_integrity) -> DataFrame;
    $method: "take"(const &[int64] indices, uint8 axis) -> DataFrame;
    $method: "truncate"(Option[ScalarValue] before, Option[ScalarValue] after, uint8 axis) -> DataFrame;
    $method: "bfill"(uint8 axis, Option[int64] limit) -> DataFrame;
    $method: "ffill"(uint8 axis, Option[int64] limit) -> DataFrame;
    $method: "dropna"(uint8 axis, DropnaHow how, Option[usize] thresh, Option[const &[str]] subset, bool ignore_index) -> DataFrame;
    $method: "fillna"(const &FillSpec value, uint8 axis, Option[int64] limit) -> DataFrame;
    $method: "interpolate"(InterpMethod method, uint8 axis, Option[int64] limit, str limit_direction) -> DataFrame;
    $method: "isna"() -> DataFrame;
    $method: "notna"() -> DataFrame;
    $method: "replace"(const &ReplaceSpec to_replace, const &ReplaceSpec value, bool regex) -> DataFrame;

    # Reshaping, Sorting, Combining & Time Series
    $method: "droplevel"(LevelKey level, uint8 axis) -> DataFrame;
    $method: "pivot"(Option[const &[str]] columns, Option[const &[str]] index, Option[const &[str]] values) -> DataFrame;
    $method: "pivot_table"(Option[const &[str]] values, Option[const &[str]] index, Option[const &[str]] columns, const &AggSpec aggfunc, Option[ScalarValue] fill_value, bool margins, bool dropna, str margins_name, bool observed) -> DataFrame;
    $method: "reorder_levels"(Vec[LevelKey] order, uint8 axis) -> DataFrame;
    $method: "sort_values"(const &[str] by, uint8 axis, bool ascending, str kind, str na_position, bool ignore_index) -> DataFrame;
    $method: "sort_index"(uint8 axis, Option[LevelKey] level, bool ascending, str na_position, bool sort_remaining, bool ignore_index) -> DataFrame;
    $method: "nlargest"(usize n, const &[str] columns, KeepDuplicates keep) -> DataFrame;
    $method: "nsmallest"(usize n, const &[str] columns, KeepDuplicates keep) -> DataFrame;
    $method: "swaplevel"(LevelKey i, LevelKey j, uint8 axis) -> DataFrame;
    $method: "stack"(LevelKey level, bool dropna, bool future_stack) -> SeriesOrFrame;
    $method: "unstack"(LevelKey level, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "melt"(Option[const &[str]] id_vars, Option[const &[str]] value_vars, str var_name, str value_name, bool ignore_index) -> DataFrame;
    $method: "explode"(const &[str] column, bool ignore_index) -> DataFrame;
    $method: "squeeze"(Option[uint8] axis) -> ScalarOrSeriesOrFrame;
    $method: "transpose"() -> DataFrame;
    $method: "assign"(const &[(str, ExprOrFn)] kwargs) -> DataFrame;
    $method: "compare"(const &DataFrame other, uint8 align_axis, bool keep_shape, bool keep_equal, (str, str) result_names) -> DataFrame;
    $method: "join"(const &DataFrame other, Option[str] on, JoinHow how, str lsuffix, str rsuffix, bool sort, Option[str] validate) -> DataFrame;
    $method: "merge"(const &DataFrame right, JoinHow how, Option[const &[str]] on, Option[const &[str]] left_on, Option[const &[str]] right_on, bool left_index, bool right_index, bool sort, (str, str) suffixes, Option[str] indicator, Option[str] validate) -> DataFrame;
    $method: "update"(const &DataFrame other, bool overwrite, Option[const &DataFrame] filter_func, str errors) -> void;
    $method: "asfreq"(str freq, FillMethod method, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "asof"(const &Index where_idx, Option[const &[str]] subset) -> DataFrame;
    $method: "shift"(int64 periods, Option[str] freq, uint8 axis, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "first_valid_index"() -> Option[ScalarValue];
    $method: "last_valid_index"() -> Option[ScalarValue];
    $method: "resample"(str rule, uint8 axis, ClosedSide closed, str label, Option[str] origin, Option[Timedelta] offset) -> Resampler;
    $method: "at_time"(str time, bool asof, uint8 axis) -> DataFrame;
    $method: "between_time"(str start_time, str end_time, bool inclusive, uint8 axis) -> DataFrame;
    $method: "to_period"(Option[str] freq, uint8 axis) -> DataFrame;
    $method: "to_timestamp"(Option[str] freq, str how, uint8 axis) -> DataFrame;
    $method: "tz_convert"(Option[str] tz, uint8 axis) -> Result[DataFrame, DataFrameError];
    $method: "tz_localize"(Option[str] tz, uint8 axis, str ambiguous, str nonexistent) -> Result[DataFrame, DataFrameError];

    # Serialization Outputs (delegating cleanly to $std::dataframe::io & $std::$file:*)
    $method: "to_csv"(Option[str] path_or_buf, str sep, bool index, bool header) -> Result[Option[String], DataFrameIoError];
    $method: "to_parquet"(str path, ParquetCompression compression, bool index) -> Result[void, DataFrameIoError];
    $method: "to_feather"(str path) -> Result[void, DataFrameIoError];
    $method: "to_orc"(str path) -> Result[void, DataFrameIoError];
    $method: "to_excel"(str excel_writer, str sheet_name, bool index) -> Result[void, DataFrameIoError];
    $method: "to_json"(Option[str] path_or_buf, str orient, bool lines) -> Result[Option[String], DataFrameIoError];
    $method: "to_sql"(str name, str con, str if_exists, bool index) -> Result[usize, DataFrameIoError];
    $method: "to_hdf"(str path_or_buf, str key, str mode) -> Result[void, DataFrameIoError];
    $method: "to_html"(Option[str] buf, bool index, bool escape) -> Option[String];
    $method: "to_xml"(Option[str] path_or_buffer, str root_name, str row_name) -> Result[Option[String], DataFrameIoError];
    $method: "to_latex"(Option[str] buf, bool index) -> Option[String];
    $method: "to_markdown"(Option[str] buf, bool index) -> Option[String];
    $method: "to_string"(Option[usize] max_rows, Option[usize] max_cols) -> String;
    $method: "to_stata"(str path, bool write_index) -> Result[void, DataFrameIoError];
    $method: "to_clipboard"(bool excel, str sep) -> Result[void, DataFrameIoError];
}
```

---

# 6. INDEXER VIEWS, `IndexSlice` & EXPRESSION ENGINE (`$std::dataframe::indexing`)

| Construct | Selection Rule | Slice End Semantics | Return Behavior |
| :--- | :--- | :--- | :--- |
| **`loc`** | Label, label list, label slice, boolean mask, callable `$fn(&Frame) -> Mask` | **Inclusive** of both start and stop labels | Scalar / `Series` / `DataFrame` (CoW view) |
| **`iloc`** | Zero-based integer position, integer list/slice, boolean mask | **Exclusive** of stop index | Scalar / `Series` / `DataFrame` (CoW view) |
| **`at`** | Fast O(1) single-label scalar lookup `(row_label, col_label)` | N/A (single cell) | Direct `ScalarValue` / mutable CoW cell write |
| **`iat`** | Fast O(1) single-position scalar lookup `(row_idx, col_idx)` | N/A (single cell) | Direct `ScalarValue` / mutable CoW cell write |
| **`IndexSlice`** | `idx[lvl0_slice, lvl1_slice]` helper for multi-level `MultiIndex` queries | Per-level inclusive | Cross-section slice passed into `.loc[...]` |

```vetra
$struct: IndexSlice {
    $fn:"new"() -> IndexSlice;
    $fn:"select"(const &[LevelSliceSpec] levels) -> MultiIndexSlice;
}

$cls: ($name <- "LocIndexer") {
    $method: "get"(const &RowSelector rows, Option[const &ColSelector] cols) -> Result[ScalarOrSeriesOrFrame, DataFrameError];
    $method: "set"(const &RowSelector rows, Option[const &ColSelector] cols, const &AssignValue val) -> Result[void, DataFrameError];
}

$cls: ($name <- "IlocIndexer") {
    $method: "get"(const &PosSelector rows, Option[const &PosSelector] cols) -> Result[ScalarOrSeriesOrFrame, DataFrameError];
    $method: "set"(const &PosSelector rows, Option[const &PosSelector] cols, const &AssignValue val) -> Result[void, DataFrameError];
}

$cls: ($name <- "AtIndexer") {
    $method: "get"(ScalarValue row_label, Option[ScalarValue] col_label) -> Result[ScalarValue, DataFrameError];
    $method: "set"(ScalarValue row_label, Option[ScalarValue] col_label, ScalarValue val) -> Result[void, DataFrameError];
}

$cls: ($name <- "IatIndexer") {
    $method: "get"(int64 row_pos, Option[int64] col_pos) -> Result[ScalarValue, DataFrameError];
    $method: "set"(int64 row_pos, Option[int64] col_pos, ScalarValue val) -> Result[void, DataFrameError];
}
```

- **`eval()` & `query()` Compiled SIMD AST**: Parses arithmetic (`+`, `-`, `*`, `/`, `**`, `//`, `%`), boolean (`&`, `|`, `~`, `and`, `or`, `not`), membership (`in`, `not in`), local `@var` bindings, and chained comparisons (`10 <= col <= 50`) into fused `$std::simd` column kernels without allocating intermediate `Series`.

---

# 7. DOMAIN ACCESSORS: `.str`, `.dt`, `.cat`, `.sparse` (`$std::dataframe::accessors`)

## 7.1 `StringMethods` (`Series.str`) — SIMD UTF-8 & `$std::regex` Engine
The method families below are specified as a full class (signatures, parameters, `NA` rules) in Section 15.2.
All `.str` methods automatically propagate `NA` without raising null-dereference exceptions:
- **Case & Normalization**: `lower`, `upper`, `title`, `capitalize`, `swapcase`, `casefold`, `normalize` (`NFC`/`NFKC`/`NFD`/`NFKD`).
- **Padding, Stripping & Trimming**: `strip`, `lstrip`, `rstrip`, `removeprefix`, `removesuffix`, `pad`, `center`, `ljust`, `rjust`, `zfill`, `wrap`.
- **Splitting, Slicing & Concatenation**: `len`, `slice`, `slice_replace`, `cat`, `split`, `rsplit`, `partition`, `rpartition`, `get`, `join`, `repeat`, `translate`.
- **Pattern Matching & Extraction (`$std::regex`)**: `contains`, `match`, `fullmatch`, `startswith`, `endswith`, `find`, `rfind`, `index`, `rindex`, `count`, `replace`, `extract` (captures to `DataFrame`), `extractall` (`MultiIndex` `DataFrame`), `findall`, `get_dummies`.
- **Character Predicates & Encoding**: `isalnum`, `isalpha`, `isdigit`, `isspace`, `islower`, `isupper`, `istitle`, `isnumeric`, `isdecimal`, `encode`, `decode`.

## 7.2 `DatetimeProperties` (`Series.dt`), `CategoricalAccessor` (`Series.cat`), `SparseAccessor` (`Series.sparse`)

```vetra
$cls: ($name <- "DatetimeProperties") {
    # Datetime fields (extracted vectorially via SIMD masks over Big-Endian WallClockStamp64 columns)
    $attr: date: Series;         $attr: time: Series;          $attr: timetz: Series;
    $attr: year: Series;         $attr: month: Series;         $attr: day: Series;
    $attr: hour: Series;         $attr: minute: Series;        $attr: second: Series;
    $attr: millisecond: Series;  $attr: microsecond: Series;   $attr: nanosecond: Series;
    $attr: dst: Series;          $attr: leap_second: Series;   $attr: time_slew: Series;
    $attr: am_pm: Series;        $attr: tz_scope: Series;      $attr: tz_iana: Series;
    $attr: wallclock_u64: Series;
    $attr: quarter: Series;
    $attr: dayofweek: Series;    $attr: day_of_week: Series;   $attr: weekday: Series;
    $attr: dayofyear: Series;    $attr: day_of_year: Series;   $attr: days_in_month: Series;
    $attr: is_month_start: Series;  $attr: is_month_end: Series;
    $attr: is_quarter_start: Series;$attr: is_quarter_end: Series;
    $attr: is_year_start: Series;   $attr: is_year_end: Series;
    $attr: is_leap_year: Series;    $attr: tz: Option[str];    $attr: unit: TimeUnit;
    # Timedelta fields
    $attr: days: Series;         $attr: seconds: Series;       $attr: microseconds: Series;
    $attr: nanoseconds: Series;  $attr: components: DataFrame;
    # Period fields
    $attr: qyear: Series;        $attr: start_time: Series;    $attr: end_time: Series;

    $method: "to_wallclock_be"() -> Arr[uint64];
    $method: "isocalendar"() -> DataFrame;
    $method: "to_period"(Option[str] freq) -> Series;
    $method: "to_pydatetime"() -> Arr[Timestamp];
    $method: "tz_localize"(Option[str] tz, str ambiguous, str nonexistent) -> Series;
    $method: "tz_convert"(Option[str] tz) -> Series;
    $method: "normalize"() -> Series;
    $method: "strftime"(str date_format) -> Series;
    $method: "round"(str freq) -> Series;
    $method: "floor"(str freq) -> Series;
    $method: "ceil"(str freq) -> Series;
    $method: "month_name"(Option[str] locale) -> Series;
    $method: "day_name"(Option[str] locale) -> Series;
    $method: "total_seconds"() -> Series;
    $method: "as_unit"(TimeUnit new_unit) -> Series;
}

$cls: ($name <- "CategoricalAccessor") {
    $attr: categories: Index; $attr: ordered: bool; $attr: codes: Series;
    $method: "rename_categories"(const &[ScalarValue] new_names) -> Series;
    $method: "reorder_categories"(const &[ScalarValue] new_cats, bool ordered) -> Series;
    $method: "add_categories"(const &[ScalarValue] new_cats) -> Series;
    $method: "remove_categories"(const &[ScalarValue] removals) -> Series;
    $method: "remove_unused_categories"() -> Series;
    $method: "set_categories"(const &[ScalarValue] new_cats, bool ordered) -> Series;
    $method: "as_ordered"() -> Series;
    $method: "as_unordered"() -> Series;
}

$cls: ($name <- "SparseAccessor") {
    $attr: density: float64; $attr: fill_value: ScalarValue; $attr: npoints: usize; $attr: sp_values: Arr[ScalarValue];
    $static $method: "from_coo"(const &$std::linalg::SparseMat[float64] coo, bool dense_index) -> Series;
    $method: "to_coo"(const &[LevelKey] row_levels, const &[LevelKey] column_levels, bool sort_labels) -> ($std::linalg::SparseMat[float64], Index, Index);
    $method: "to_dense"() -> Series;
}
```

---

# 8. GROUPBY, WINDOWING (`Rolling`, `Expanding`, `EWM`) & RESAMPLING (`groupby`, `window`, `resample`)

## 8.1 Split-Apply-Combine (`DataFrameGroupBy` / `SeriesGroupBy` / `NamedAgg` / `Grouper`)

```vetra
$struct: NamedAgg {
    $field: str column;
    $field: AggFuncSpec aggfunc;         # e.g. "sum", "mean", "std", or custom $fn
}

$struct: Grouper {
    $field: Option[str] key;
    $field: Option[LevelKey] level;
    $field: Option[str] freq;
    $field: uint8 axis;
    $field: bool sort;
    $field: bool dropna;
    $field: ClosedSide closed;
    $field: str label;
    $field: str origin;
}

$cls: ($name <- "DataFrameGroupBy") {
    $attr: groups: $dict;
    $attr: indices: $dict;
    $attr: ngroups: usize;

    $method: "get_group"(ScalarValue name) -> DataFrame;
    $method: "apply"($fn(DataFrame) -> SeriesOrFrame func, bool include_groups) -> SeriesOrFrame;
    $method: "agg"(const &GroupAggSpec func) -> DataFrame;     # Supports NamedAgg tuples
    $method: "aggregate"(const &GroupAggSpec func) -> DataFrame;
    $method: "transform"(const &GroupAggSpec func) -> DataFrame;
    $method: "pipe"[R]($fn(&DataFrameGroupBy) -> R func) -> R;
    $method: "filter"($fn(DataFrame) -> bool func, bool dropna) -> DataFrame;
    $method: "head"(usize n) -> DataFrame;
    $method: "tail"(usize n) -> DataFrame;
    $method: "nth"(const &[int64] n, Option[str] dropna) -> DataFrame;
    $method: "first"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "last"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "ohlc"() -> DataFrame;
    $method: "mean"(bool numeric_only) -> DataFrame;
    $method: "median"(bool numeric_only) -> DataFrame;
    $method: "sum"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "prod"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "min"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "max"(bool numeric_only, usize min_count) -> DataFrame;
    $method: "std"(int32 ddof, bool numeric_only) -> DataFrame;
    $method: "var"(int32 ddof, bool numeric_only) -> DataFrame;
    $method: "sem"(int32 ddof, bool numeric_only) -> DataFrame;
    $method: "skew"(bool numeric_only, bool skipna) -> DataFrame;
    $method: "count"() -> DataFrame;
    $method: "size"() -> Series;
    $method: "nunique"(bool dropna) -> DataFrame;
    $method: "value_counts"(Option[const &[str]] subset, bool normalize, bool sort, bool ascending, bool dropna) -> Series;
    $method: "describe"() -> DataFrame;
    $method: "idxmax"(uint8 axis, bool skipna, bool numeric_only) -> DataFrame;
    $method: "idxmin"(uint8 axis, bool skipna, bool numeric_only) -> DataFrame;
    $method: "cumcount"(bool ascending) -> Series;
    $method: "cumsum"() -> DataFrame;
    $method: "cumprod"() -> DataFrame;
    $method: "cummin"() -> DataFrame;
    $method: "cummax"() -> DataFrame;
    $method: "diff"(int64 periods) -> DataFrame;
    $method: "pct_change"(int64 periods) -> DataFrame;
    $method: "shift"(int64 periods, Option[str] freq, Option[ScalarValue] fill_value) -> DataFrame;
    $method: "bfill"(Option[int64] limit) -> DataFrame;
    $method: "ffill"(Option[int64] limit) -> DataFrame;
    $method: "rank"(RankMethod method, bool ascending, bool pct) -> DataFrame;
    $method: "quantile"(float64 q, QuantileInterp interpolation, bool numeric_only) -> DataFrame;
    $method: "corr"(str method, bool numeric_only) -> DataFrame;
    $method: "cov"(int32 ddof, bool numeric_only) -> DataFrame;
    $method: "sample"(Option[usize] n, Option[float64] frac, bool replace, Option[uint64] random_state) -> DataFrame;
    $method: "take"(const &[int64] indices) -> DataFrame;
    $method: "rolling"(WindowSpec window, Option[usize] min_periods) -> RollingGroupby;
    $method: "expanding"(usize min_periods) -> ExpandingGroupby;
    $method: "ewm"(Option[float64] com, Option[float64] span, Option[float64] halflife, Option[float64] alpha) -> ExponentialMovingWindowGroupby;
    $method: "resample"(str rule) -> ResamplerGroupby;
}
```

## 8.2 Windowing (`Rolling`, `Expanding`, `ExponentialMovingWindow`, `BaseIndexer`) & `Resampler`

```vetra
$trait: BaseIndexer {
    $fn:"get_window_bounds"(usize num_values, Option[usize] min_periods, Option[bool] center, Option[ClosedSide] closed, Option[usize] step) -> (Arr[int64], Arr[int64]);
}

$struct: FixedForwardWindowIndexer { $field: usize window_size; }
$struct: VariableOffsetWindowIndexer { $field: DatetimeIndex index; $field: str offset; }

$cls: ($name <- "Rolling") {
    # Supports fixed integer windows, BaseIndexer, or time-offset strings ("7D", "15min")
    # Spectral windows (`win_type`) delegate directly to $std::signals::windows::WindowSuite
    $method: "count"() -> SeriesOrFrame;   $method: "sum"() -> SeriesOrFrame;
    $method: "mean"() -> SeriesOrFrame;    $method: "median"() -> SeriesOrFrame;
    $method: "var"(int32 ddof) -> SeriesOrFrame;
    $method: "std"(int32 ddof) -> SeriesOrFrame;
    $method: "min"() -> SeriesOrFrame;     $method: "max"() -> SeriesOrFrame;
    $method: "corr"(Option[const &SeriesOrFrame] other, bool pairwise) -> SeriesOrFrame;
    $method: "cov"(Option[const &SeriesOrFrame] other, bool pairwise, int32 ddof) -> SeriesOrFrame;
    $method: "skew"() -> SeriesOrFrame;    $method: "kurt"() -> SeriesOrFrame;
    $method: "sem"(int32 ddof) -> SeriesOrFrame;
    $method: "quantile"(float64 q, QuantileInterp interpolation) -> SeriesOrFrame;
    $method: "rank"(RankMethod method, bool ascending, bool pct) -> SeriesOrFrame;
    $method: "apply"($fn(&[float64]) -> float64 func, bool raw) -> SeriesOrFrame;
    $method: "agg"(const &AggSpec func) -> SeriesOrFrame;
}

$cls: ($name <- "Expanding") {
    $method: "count"() -> SeriesOrFrame;   $method: "sum"() -> SeriesOrFrame;
    $method: "mean"() -> SeriesOrFrame;    $method: "median"() -> SeriesOrFrame;
    $method: "var"(int32 ddof) -> SeriesOrFrame;
    $method: "std"(int32 ddof) -> SeriesOrFrame;
    $method: "min"() -> SeriesOrFrame;     $method: "max"() -> SeriesOrFrame;
    $method: "corr"(Option[const &SeriesOrFrame] other, bool pairwise) -> SeriesOrFrame;
    $method: "cov"(Option[const &SeriesOrFrame] other, bool pairwise, int32 ddof) -> SeriesOrFrame;
    $method: "skew"() -> SeriesOrFrame;    $method: "kurt"() -> SeriesOrFrame;
    $method: "sem"(int32 ddof) -> SeriesOrFrame;
    $method: "quantile"(float64 q, QuantileInterp interpolation) -> SeriesOrFrame;
    $method: "rank"(RankMethod method, bool ascending, bool pct) -> SeriesOrFrame;
    $method: "apply"($fn(&[float64]) -> float64 func, bool raw) -> SeriesOrFrame;
    $method: "agg"(const &AggSpec func) -> SeriesOrFrame;
}

$cls: ($name <- "ExponentialMovingWindow") {
    $method: "mean"(bool numeric_only) -> SeriesOrFrame;
    $method: "std"(bool bias, bool numeric_only) -> SeriesOrFrame;
    $method: "var"(bool bias, bool numeric_only) -> SeriesOrFrame;
    $method: "sum"(bool numeric_only) -> SeriesOrFrame;
    $method: "corr"(Option[const &SeriesOrFrame] other, bool pairwise, bool numeric_only) -> SeriesOrFrame;
    $method: "cov"(Option[const &SeriesOrFrame] other, bool pairwise, bool bias, bool numeric_only) -> SeriesOrFrame;
}

$cls: ($name <- "Resampler") {
    $attr: groups: $dict; $attr: indices: $dict;
    $method: "get_group"(ScalarValue name) -> SeriesOrFrame;
    $method: "asfreq"(Option[ScalarValue] fill_value) -> SeriesOrFrame;
    $method: "ffill"(Option[int64] limit) -> SeriesOrFrame;
    $method: "bfill"(Option[int64] limit) -> SeriesOrFrame;
    $method: "nearest"(Option[int64] limit) -> SeriesOrFrame;
    $method: "fillna"(str method, Option[int64] limit) -> SeriesOrFrame;
    $method: "interpolate"(InterpMethod method, Option[int64] limit) -> SeriesOrFrame;
    $method: "ohlc"() -> DataFrame;
    $method: "count"() -> SeriesOrFrame;   $method: "nunique"() -> SeriesOrFrame;
    $method: "first"(usize min_count) -> SeriesOrFrame;
    $method: "last"(usize min_count) -> SeriesOrFrame;
    $method: "min"(usize min_count) -> SeriesOrFrame;
    $method: "max"(usize min_count) -> SeriesOrFrame;
    $method: "mean"() -> SeriesOrFrame;    $method: "median"() -> SeriesOrFrame;
    $method: "sum"(usize min_count) -> SeriesOrFrame;
    $method: "prod"(usize min_count) -> SeriesOrFrame;
    $method: "std"(int32 ddof) -> SeriesOrFrame;
    $method: "var"(int32 ddof) -> SeriesOrFrame;
    $method: "sem"(int32 ddof) -> SeriesOrFrame;
    $method: "size"() -> Series;
    $method: "quantile"(float64 q) -> SeriesOrFrame;
    $method: "apply"($fn(SeriesOrFrame) -> ScalarOrSeriesOrFrame func) -> SeriesOrFrame;
    $method: "agg"(const &AggSpec func) -> SeriesOrFrame;
    $method: "transform"($fn(Series) -> Series func) -> SeriesOrFrame;
    $method: "pipe"[R]($fn(&Resampler) -> R func) -> R;
}
```

---

# 9. TOP-LEVEL FUNCTIONS (`ops`) & DATE OFFSETS / HOLIDAY CALENDARS (`tseries`)

## 9.1 General Top-Level Functions (`$std::dataframe::ops` — `pd.*`)

```vetra
# Reshaping, Relational Combining & Discretization
$fn:"concat"(const &[SeriesOrFrame] objs, uint8 axis, JoinHow join, bool ignore_index, Option[const &[str]] keys, Option[const &[str]] names, bool verify_integrity, bool sort) -> SeriesOrFrame;
$fn:"merge"(const &DataFrame left, const &DataFrame right, JoinHow how, Option[const &[str]] on, Option[const &[str]] left_on, Option[const &[str]] right_on, bool left_index, bool right_index, bool sort, (str, str) suffixes, Option[str] indicator, Option[str] validate) -> DataFrame;
$fn:"merge_ordered"(const &DataFrame left, const &DataFrame right, Option[const &[str]] on, Option[const &[str]] left_on, Option[const &[str]] right_on, Option[str] fill_method, Option[str] left_by, Option[str] right_by, (str, str) suffixes, JoinHow how) -> DataFrame;
$fn:"merge_asof"(const &DataFrame left, const &DataFrame right, Option[str] on, Option[str] left_on, Option[str] right_on, bool left_index, bool right_index, Option[const &[str]] by, Option[const &[str]] left_by, Option[const &[str]] right_by, (str, str) suffixes, Option[TimedeltaOrFloat] tolerance, bool allow_exact_matches, AsofDirection direction) -> DataFrame;

$fn:"melt"(const &DataFrame frame, Option[const &[str]] id_vars, Option[const &[str]] value_vars, str var_name, str value_name, bool ignore_index) -> DataFrame;
$fn:"pivot"(const &DataFrame data, Option[const &[str]] columns, Option[const &[str]] index, Option[const &[str]] values) -> DataFrame;
$fn:"pivot_table"(const &DataFrame data, Option[const &[str]] values, Option[const &[str]] index, Option[const &[str]] columns, const &AggSpec aggfunc, Option[ScalarValue] fill_value, bool margins, bool dropna, str margins_name, bool observed) -> DataFrame;
$fn:"crosstab"(const &[Series] index, const &[Series] columns, Option[const &Series] values, Option[Vec[str]] rownames, Option[Vec[str]] colnames, Option[AggFuncSpec] aggfunc, bool margins, str margins_name, bool dropna, str normalize) -> DataFrame;
$fn:"lreshape"(const &DataFrame data, const &$dict groups, bool dropna) -> DataFrame;
$fn:"wide_to_long"(const &DataFrame df, const &[str] stubnames, const &[str] i, str j, str sep, str suffix) -> DataFrame;

$fn:"cut"(const &Series x, const &BinSpec bins, bool right, Option[const &[str]] labels, bool retbins, int32 precision, bool include_lowest, bool ordered) -> (SeriesOrCategorical, Option[Arr[float64]]);
$fn:"qcut"(const &Series x, const &QuantileBinSpec q, Option[const &[str]] labels, bool retbins, int32 precision, str duplicates) -> (SeriesOrCategorical, Option[Arr[float64]]);
$fn:"get_dummies"(const &SeriesOrFrame data, Option[const &[str]] prefix, str prefix_sep, bool dummy_na, Option[const &[str]] columns, bool sparse, bool drop_first, DType dtype) -> DataFrame;
$fn:"from_dummies"(const &DataFrame data, Option[str] sep, Option[ScalarValue] default_category) -> DataFrame;
$fn:"factorize"(const &SeriesOrArr values, bool sort, bool use_na_sentinel) -> (Arr[int64], Index);
$fn:"unique"(const &SeriesOrIndex values) -> Arr[ScalarValue];

# Missing Checks, Parsing, Range Generators & Hashing
$fn:"isna"(const &AnyDataObj obj) -> BoolMaskOrScalar;
$fn:"isnull"(const &AnyDataObj obj) -> BoolMaskOrScalar;
$fn:"notna"(const &AnyDataObj obj) -> BoolMaskOrScalar;
$fn:"notnull"(const &AnyDataObj obj) -> BoolMaskOrScalar;
$fn:"to_numeric"(const &SeriesOrArr arg, str errors, Option[str] downcast, Option[str] dtype_backend) -> SeriesOrArr;
$fn:"to_datetime"(const &AnyDateInput arg, str errors, bool dayfirst, bool yearfirst, bool utc, Option[str] format, Option[TimeUnit] unit, Option[str] origin) -> DatetimeIndexOrSeriesOrScalar; # Output elements packed as 64-bit Big-Endian WallClockStamp64
$fn:"to_timedelta"(const &AnyTdInput arg, Option[TimeUnit] unit, str errors) -> TimedeltaIndexOrSeriesOrScalar;
$fn:"date_range"(Option[Timestamp] start, Option[Timestamp] end, Option[usize] periods, Option[str] freq, Option[str] tz, bool normalize, Option[str] name, str inclusive, TimeUnit unit) -> DatetimeIndex;
$fn:"bdate_range"(Option[Timestamp] start, Option[Timestamp] end, Option[usize] periods, str freq, Option[str] tz, bool normalize, Option[str] weekmask, Option[const &[Timestamp]] holidays) -> DatetimeIndex;
$fn:"period_range"(Option[Period] start, Option[Period] end, Option[usize] periods, Option[str] freq, Option[str] name) -> PeriodIndex;
$fn:"timedelta_range"(Option[Timedelta] start, Option[Timedelta] end, Option[usize] periods, Option[str] freq, Option[str] name, str closed) -> TimedeltaIndex;
$fn:"interval_range"(Option[float64] start, Option[float64] end, Option[usize] periods, Option[float64] freq, Option[str] name, ClosedSide closed) -> IntervalIndex;
$fn:"infer_freq"(const &DatetimeIndexOrTimedeltaIndex index) -> Option[str];
$fn:"hash_pandas_object"(const &AnyDataObj obj, bool index, str encoding, str hash_key, bool categorize) -> Series;
$fn:"show_versions"(bool as_json) -> String;
```

## 9.2 Date Offsets & Holiday Calendars (`$std::dataframe::tseries`)
The offset base trait `DateOffsetLike`, the `DateOffset`/`Tick` structs, per-type parameters, the pandas 2.2 alias migration rule and the holiday-calendar types (`Holiday`, `Observance`, `AbstractHolidayCalendar`) are specified in Sections 15.5 and 15.6.

| Offset Family | Concrete Types (`$struct` / `$cls`) | Frequency Aliases |
| :--- | :--- | :--- |
| **Calendar & Business Days** | `DateOffset`, `BusinessDay` (`BDay`), `BusinessHour`, `CustomBusinessDay` (`CDay`), `CustomBusinessHour` | `"D"`, `"B"`, `"bh"`, `"C"`, `"cbh"` |
| **Months & Semi-Months** | `MonthEnd`, `MonthBegin`, `BusinessMonthEnd`, `BusinessMonthBegin`, `SemiMonthEnd`, `SemiMonthBegin` | `"ME"`, `"MS"`, `"BME"`, `"BMS"`, `"SME"`, `"SMS"` |
| **Weeks & Anchored** | `Week`, `WeekOfMonth`, `LastWeekOfMonth` | `"W"`, `"W-MON".."W-SUN"`, `"WOM-*"`, `"LWOM-*"` |
| **Quarters, Years & Fiscal** | `QuarterEnd`, `QuarterBegin`, `BQuarterEnd`, `BQuarterBegin`, `YearEnd`, `YearBegin`, `BYearEnd`, `BYearBegin`, `FY5253`, `FY5253Quarter`, `Easter` | `"QE"`, `"QS"`, `"BQE"`, `"YE"`, `"YS"`, `"RE-*"` |
| **Fixed Duration Ticks** | `Tick`, `Day`, `Hour`, `Minute`, `Second`, `Milli`, `Micro`, `Nano` | `"D"`, `"h"`, `"min"`, `"s"`, `"ms"`, `"us"`, `"ns"` |
| **Holiday Calendars** | `$trait: AbstractHolidayCalendar`, `USFederalHolidayCalendar`, `Holiday` (`observance` rules: `nearest_workday`, `sunday_to_monday`, `next_monday`) | Used by `CDay` & `bdate_range` |

---

# 10. COMPLETE I/O CONNECTORS (`$std::dataframe::io`)

Every I/O connector delegates directly to Vetra's zero-copy `$std:$file:*` parsers and `$std::backend::orm` SQL pools with `$vmem` memory-mapped streaming. Timestamp columns read or written across CSV, Parquet/Arrow/Feather/ORC, Excel, JSON, SQL, and HDF5 strictly normalize into and preserve the **64-bit Big-Endian `WALL-CLOCK-STAMP`** format (using SIMD epoch <-> `WallClockStamp64` transcoders when interoperating with external Unix-epoch Parquet/Arrow schemas):

| Pandas I/O Function / Class | Underlying Vetra Backend | Key Capabilities |
| :--- | :--- | :--- |
| `read_csv`, `read_table`, `read_fwf`, `to_csv` | [`$std:$file:csv`](../file/std-file-csv-tsv-library.md) | SIMD delimiter/quote parsing, `chunksize` streaming iterator, `usecols`, `dtype`, `parse_dates`, `na_values`, formula-injection sanitizer |
| `read_json`, `json_normalize`, `to_json` | [`$std:$file:json`](../file/std-file-json-jsonl-library.md) | `orient` (`split`, `records`, `index`, `columns`, `values`, `table`), `lines: true` (`.jsonl`), nested JSON flattening via `json_normalize` |
| `read_excel`, `ExcelFile`, `ExcelWriter`, `to_excel` | [`$std:$file:excel`](../file/std-file-excel-library.md) | Multi-sheet dict loading, `.xlsx`/`.xlsm`/`.xls`/`.xlsb`/`.ods`, streaming SAX writer, `Styler` export |
| `read_parquet`, `to_parquet`, `read_feather`, `to_feather`, `read_orc`, `to_orc` | [`$std:$file:columnar`](../file/std-file-parquet-arrow-library.md) | Zero-copy Arrow mmap, column pruning, row-group predicate pushdown (`filters`), Zstd/Snappy/LZ4, optional `$tier1_vram` DMA |
| `read_sql`, `read_sql_table`, `read_sql_query`, `to_sql` | [`$std:$file:binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md) & [`$std::backend::orm`](../backend/std-backend-orm-auth-library.md) | SQLite WAL, Postgres, MySQL parameterized queries, `chunksize`, `if_exists` (`fail`/`replace`/`append`), batch insert |
| `read_hdf`, `to_hdf`, `HDFStore` | [`$std:$file:binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md) | HDF5 fixed & PyTables-style queryable tables (`where` clauses, `append`, `select`, `put`, `get`) |
| `read_html`, `to_html`, `read_xml`, `to_xml` | [`$std:$file:markup`](../file/std-file-xml-html-library.md) | HTML `<table>` extraction (`match`, `attrs`), XPath XML extraction (`xpath`, `namespaces`, default XXE lockout) |
| `read_markdown`, `to_markdown` | [`$std:$file:textdoc`](../file/std-file-text-markdown-library.md) | GFM Markdown table parsing & formatted rendering (`tabulate` table styles) |
| `read_stata`, `to_stata`, `read_sas`, `read_spss`, `read_gbq`, `to_gbq`, `read_clipboard`, `to_clipboard`, `read_vdf`, `to_vdf` | `$std:$file:*` / OS Clipboard / Safe Binary | Statistical formats (`.dta`, `.sas7bdat`/`.xpt`, `.sav`), BigQuery SQL, OS clipboard, and safe schema-verified Vetra binary frames (`read_pickle`/`to_pickle` safe adapter without arbitrary code execution) |

> All connectors above are **ASYNC** (Section 14.1): readers return `$handle[Result[DataFrame, DataFrameIoError]]`; option structs, `ChunkReader`, `ExcelFile`, `ExcelWriter`, `HDFStore` and the full reader signatures are in Section 15.7. The pre-existing `Result[..., DataFrameIoError]` signatures of the writer methods in Sections 4-5 denote the awaited value.

---

# 11. STYLING (`Styler`), PLOTTING (`PlotAccessor`), OPTIONS, TESTING & EXTENSION API

```vetra
# 1. Styler (df.style) — Conditional formatting for HTML, LaTeX & Excel
$cls: ($name <- "Styler") {
    $method: "format"(const &FormatSpec formatter, Option[const &SubsetSpec] subset, Option[str] na_rep, Option[int32] precision) -> Styler;
    $method: "format_index"(const &FormatSpec formatter, uint8 axis) -> Styler;
    $method: "relabel_index"(const &[str] labels, uint8 axis) -> Styler;
    $method: "hide"(Option[const &SubsetSpec] subset, uint8 axis) -> Styler;
    $method: "set_table_styles"(const &TableStylesSpec styles, bool overwrite) -> Styler;
    $method: "set_table_attributes"(str attributes) -> Styler;
    $method: "set_properties"(Option[const &SubsetSpec] subset, const &$dict css_props) -> Styler;
    $method: "set_caption"(str caption) -> Styler;
    $method: "set_sticky"(uint8 axis) -> Styler;
    $method: "apply"($fn(SeriesOrFrame) -> SeriesOrFrame func, uint8 axis, Option[const &SubsetSpec] subset) -> Styler;
    $method: "map"($fn(ScalarValue) -> str func, Option[const &SubsetSpec] subset) -> Styler;
    $method: "highlight_null"(str color, Option[const &SubsetSpec] subset) -> Styler;
    $method: "highlight_max"(Option[const &SubsetSpec] subset, str color, uint8 axis) -> Styler;
    $method: "highlight_min"(Option[const &SubsetSpec] subset, str color, uint8 axis) -> Styler;
    $method: "highlight_between"(Option[const &SubsetSpec] subset, str color, Option[float64] left, Option[float64] right) -> Styler;
    $method: "highlight_quantile"(Option[const &SubsetSpec] subset, str color, float64 q_left, float64 q_right) -> Styler;
    $method: "background_gradient"(str cmap, float64 low, float64 high, uint8 axis, Option[const &SubsetSpec] subset) -> Styler;
    $method: "text_gradient"(str cmap, float64 low, float64 high, uint8 axis, Option[const &SubsetSpec] subset) -> Styler;
    $method: "bar"(Option[const &SubsetSpec] subset, Option[uint8] axis, str color, str align) -> Styler;
    $method: "concat"(const &Styler other) -> Styler;
    $method: "to_html"(bool sparse_index, bool sparse_columns) -> String;
    $method: "to_latex"() -> String;
    $method: "to_excel"(str excel_writer, str sheet_name) -> Result[void, DataFrameIoError];
    $method: "to_string"() -> String;
}

# 2. PlotAccessor (df.plot / s.plot) — Rendered via $std::graphics, $std::disp & SVG
$cls: ($name <- "PlotAccessor") {
    $method: "line"(Option[str] x, Option[const &[str]] y, PlotConfig cfg) -> RenderHandle;
    $method: "bar"(Option[str] x, Option[const &[str]] y, bool stacked, PlotConfig cfg) -> RenderHandle;
    $method: "barh"(Option[str] x, Option[const &[str]] y, bool stacked, PlotConfig cfg) -> RenderHandle;
    $method: "hist"(Option[const &[str]] by, usize bins, PlotConfig cfg) -> RenderHandle;
    $method: "box"(Option[const &[str]] by, PlotConfig cfg) -> RenderHandle;
    $method: "kde"(Option[float64] bw_method, Option[const &[float64]] ind, PlotConfig cfg) -> RenderHandle;
    $method: "density"(Option[float64] bw_method, Option[const &[float64]] ind, PlotConfig cfg) -> RenderHandle;
    $method: "area"(Option[str] x, Option[const &[str]] y, bool stacked, PlotConfig cfg) -> RenderHandle;
    $method: "pie"(Option[str] y, bool subplots, PlotConfig cfg) -> RenderHandle;
    $method: "scatter"(str x, str y, Option[str] s, Option[str] c, PlotConfig cfg) -> RenderHandle;
    $method: "hexbin"(str x, str y, Option[str] C, usize gridsize, PlotConfig cfg) -> RenderHandle;
}

# Specialized Exploratory Plots ($std::dataframe::style::plotting)
$fn:"scatter_matrix"(const &DataFrame frame, float64 alpha, str diagonal, PlotConfig cfg) -> RenderHandle;
$fn:"andrews_curves"(const &DataFrame frame, str class_column, usize samples, PlotConfig cfg) -> RenderHandle;
$fn:"parallel_coordinates"(const &DataFrame frame, str class_column, PlotConfig cfg) -> RenderHandle;
$fn:"lag_plot"(const &Series series, int64 lag, PlotConfig cfg) -> RenderHandle;
$fn:"autocorrelation_plot"(const &Series series, PlotConfig cfg) -> RenderHandle;
$fn:"bootstrap_plot"(const &Series series, usize size, usize samples, PlotConfig cfg) -> RenderHandle;
$fn:"radviz"(const &DataFrame frame, str class_column, PlotConfig cfg) -> RenderHandle;

# 3. Global Options ($std::dataframe::options)
$fn:"get_option"(str pat) -> OptionValue;
$fn:"set_option"(str pat, OptionValue val) -> Result[void, DataFrameError];
$fn:"reset_option"(str pat) -> void;
$fn:"describe_option"(str pat, bool print_desc) -> String;
$fn:"option_context"(const &[(str, OptionValue)] pairs, $fn() -> void body) -> void;
# Key options: "display.max_rows", "display.max_columns", "display.precision",
# "mode.copy_on_write" (true), "compute.use_simd" (true), "compute.num_workers", "io.parquet.engine"

# 4. Testing Assertions ($std::dataframe::testing)
$fn:"assert_frame_equal"(const &DataFrame left, const &DataFrame right, bool check_dtype, bool check_index_type, bool check_exact, float64 rtol, float64 atol, bool check_like) -> Result[void, DataFrameError];
$fn:"assert_series_equal"(const &Series left, const &Series right, bool check_dtype, bool check_names, bool check_exact, float64 rtol, float64 atol) -> Result[void, DataFrameError];
$fn:"assert_index_equal"(const &Index left, const &Index right, bool exact, bool check_names, bool check_exact, float64 rtol, float64 atol) -> Result[void, DataFrameError];
$fn:"assert_extension_array_equal"(const &dyn ExtensionArray left, const &dyn ExtensionArray right, bool check_dtype, bool check_exact) -> Result[void, DataFrameError];

# 5. Extension Accessor Registration & Type Predicates ($std::dataframe::api)
$dec: register_dataframe_accessor(str name) { $after($cls_target) <- bind_frame_ext(name, $cls_target); }
$dec: register_series_accessor(str name)    { $after($cls_target) <- bind_series_ext(name, $cls_target); }
$dec: register_index_accessor(str name)     { $after($cls_target) <- bind_index_ext(name, $cls_target); }
$fn:"infer_dtype"(const &AnyDataObj value, bool skipna) -> str;
$fn:"is_integer_dtype"(DType dt) -> bool;    $fn:"is_float_dtype"(DType dt) -> bool;
$fn:"is_bool_dtype"(DType dt) -> bool;       $fn:"is_numeric_dtype"(DType dt) -> bool;
$fn:"is_string_dtype"(DType dt) -> bool;     $fn:"is_categorical_dtype"(DType dt) -> bool;
$fn:"is_datetime64_any_dtype"(DType dt) -> bool;
```

---

# 12. `$@` DECORATORS, `$pl` PIPELINES, FORMAL `$stmac` STATE MACHINES & `$export`

## 12.1 Attachable `$@` Decorators & `$pl` Vectorized ETL Pipeline

```vetra
$dec: CopyOnWrite(bool enabled <- true) {
    $before($target) <- enforce_cow_epoch(enabled);
}

$dec: ColumnarSimd(bool use_avx_sve <- true, VmemTier tier <- VmemTier.Tier0Cache) {
    $around($proceed) <- run_vectorized_column_kernel(use_avx_sve, tier, $proceed);
}

$dec: ParquetPushdown(const &[str] cols, const &[ColumnPredicate] predicates) {
    $before($target) <- bind_parquet_zonemap_filter(cols, predicates);
}

$dec: GroupByParallel(usize workers <- 0, bool sort_keys <- true) {
    $around($proceed) <- dispatch_tc_groupby_pool(workers, sort_keys, $proceed);
}

$pl: ($name <- "pl_dataframe_vectorized_etl"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "dataframe_etl_tc";
    $stage: "SCAN"   <- $routine:"parquet_mmap_scan"()       ||> $latch[SCAN_PROJ];
    $stage: "FILTER" <- $micro_routine:"simd_eval_query"()   ||> $latch[PROJ_FILT];
    $stage: "GROUP"  <- $routine:"tc_parallel_groupby_agg"() ||> $latch[GRP_JOIN];
    $stage: "COMMIT" <- $micro_routine:"atomic_write_arrow"();
}
```

## 12.2 Formal State Machines (`$stmac` with Individual `$struct: $state_*`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
# FSM 1: DataFrame Copy-on-Write Column Execution (5 states)
$struct: $state_df_allocated    { $id: 0; $name: "DF_ALLOCATED";     $cow_refcount: uint32; }
$struct: $state_df_shared_view  { $id: 1; $name: "DF_SHARED_COW_VIEW"; $shared_cols: usize; }
$struct: $state_df_detached_cow { $id: 2; $name: "DF_DETACHED_WRITE";  $copied_col: str; }
$struct: $state_df_simd_eval    { $id: 3; $name: "DF_SIMD_EVALUATING"; $active_lanes: uint16; }
$struct: $state_df_disposed     { $id: 4; $name: "DF_DISPOSED"; }

$stmac: ($name <- "dataframe_cow_execution_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_df_allocated;
    $transition: ($from <- &$state_df_allocated,   $to <- &$state_df_shared_view,  $guard <- (slice_or_select_requested == true))  { $current_state <- &$state_df_shared_view; }
    $transition: ($from <- &$state_df_shared_view, $to <- &$state_df_detached_cow, $guard <- (mutating_write && cow_refcount > 1)) { $current_state <- &$state_df_detached_cow; }
    $transition: ($from <- &$state_df_detached_cow,$to <- &$state_df_simd_eval,    $guard <- (column_buffer_owned == true))       { $current_state <- &$state_df_simd_eval; }
    $transition: ($from <- &$state_df_simd_eval,   $to <- &$state_df_disposed,     $guard <- (scope_dropped == true))             { $current_state <- &$state_df_disposed; }
}

# FSM 2: Parallel GroupBy Split-Apply-Combine (5 states)
$struct: $state_gb_hashing      { $id: 0; $name: "GB_HASHING_KEYS";       $ngroups: usize; }
$struct: $state_gb_partitioned  { $id: 1; $name: "GB_PARTITIONED_BUCKETS"; $buckets: usize; }
$struct: $state_gb_applying     { $id: 2; $name: "GB_WORKER_APPLYING";    $workers: usize; }
$struct: $state_gb_combining    { $id: 3; $name: "GB_COMBINING_RESULT"; }
$struct: $state_gb_ready        { $id: 4; $name: "GB_RESULT_READY";       $rows_out: usize; }

$stmac: ($name <- "groupby_split_apply_combine_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_gb_hashing;
    $transition: ($from <- &$state_gb_hashing,     $to <- &$state_gb_partitioned, $guard <- (key_hashes_built == true))       { $current_state <- &$state_gb_partitioned; }
    $transition: ($from <- &$state_gb_partitioned, $to <- &$state_gb_applying,    $guard <- (tc_workers_dispatched == true))  { $current_state <- &$state_gb_applying; }
    $transition: ($from <- &$state_gb_applying,    $to <- &$state_gb_combining,   $guard <- (all_buckets_finished == true))   { $current_state <- &$state_gb_combining; }
    $transition: ($from <- &$state_gb_combining,   $to <- &$state_gb_ready,       $guard <- (index_reattached == true))       { $current_state <- &$state_gb_ready; }
}

# FSM 3: Streaming Columnar & File I/O Pipeline (5 states)
$struct: $state_dfio_opening    { $id: 0; $name: "DFIO_OPENING_SOURCE";  $path: str; }
$struct: $state_dfio_schema     { $id: 1; $name: "DFIO_INFERRING_SCHEMA"; $cols: usize; }
$struct: $state_dfio_chunk      { $id: 2; $name: "DFIO_STREAMING_CHUNK"; $chunk_rows: usize; }
$struct: $state_dfio_coerce     { $id: 3; $name: "DFIO_COERCING_TYPES"; }
$struct: $state_dfio_done       { $id: 4; $name: "DFIO_COMPLETED";       $total_rows: usize; }

$stmac: ($name <- "dataframe_io_streaming_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dfio_opening;
    $transition: ($from <- &$state_dfio_opening, $to <- &$state_dfio_schema, $guard <- (mmap_or_fd_open == true))     { $current_state <- &$state_dfio_schema; }
    $transition: ($from <- &$state_dfio_schema,  $to <- &$state_dfio_chunk,  $guard <- (dtypes_resolved == true))     { $current_state <- &$state_dfio_chunk; }
    $transition: ($from <- &$state_dfio_chunk,   $to <- &$state_dfio_coerce, $guard <- (batch_decoded == true))       { $current_state <- &$state_dfio_coerce; }
    $transition: ($from <- &$state_dfio_coerce,  $to <- &$state_dfio_done,   $guard <- (eof_reached == true))         { $current_state <- &$state_dfio_done; }
}
```

## 12.3 Complete Export Declarations (`$export`)

```vetra
$export: {
    $enum: {
        TimeUnit, TzScope, ClosedSide, MissingKind, JoinHow, DropnaHow, FillMethod, InterpMethod,
        RankMethod, KeepDuplicates, QuantileInterp, AsofDirection, DType
    };
    $enum: {
        JoinKind, ExecEngine, Observance, SheetSelector, DataFrameError, DataFrameIoError
    };
    $const: { NA, NAT_RAW_I64, NAT_WALLCLOCK_BE, TZ_IANA_NAIVE, IANA_TZ_COUNT };
    $trait: { ExtensionDtype, ExtensionArray, BaseIndexer, AbstractHolidayCalendar, DateOffsetLike, ChunkReader, ArrowRowSource };
    $struct: {
        NAScalar, CategoricalDtype, DatetimeTZDtype, PeriodDtype, IntervalDtype, SparseDtype, ArrowDtype,
        WallClockStamp64, IanaZoneEntry, IanaTzDatabase,
        Timestamp, Timedelta, Period, Interval, IndexSlice, NamedAgg, Grouper,
        FixedForwardWindowIndexer, VariableOffsetWindowIndexer, MlFeatureTargetSplit,
        DateOffset, BusinessDay, BusinessHour, CustomBusinessDay, CustomBusinessHour,
        MonthEnd, MonthBegin, BusinessMonthEnd, BusinessMonthBegin, SemiMonthEnd, SemiMonthBegin,
        Week, WeekOfMonth, LastWeekOfMonth, QuarterEnd, QuarterBegin, BQuarterEnd, BQuarterBegin,
        YearEnd, YearBegin, BYearEnd, BYearBegin, FY5253, FY5253Quarter, Easter,
        Tick, Day, Hour, Minute, Second, Milli, Micro, Nano, USFederalHolidayCalendar, Holiday,
        CsvReadOptions, JsonReadOptions, ExcelReadOptions, ParquetReadOptions, SqlReadOptions, DfSerializeOptions, PlanCost, CustomBusinessMonthEnd, CustomBusinessMonthBegin,
        $state_df_allocated, $state_df_shared_view, $state_df_detached_cow, $state_df_simd_eval, $state_df_disposed,
        $state_gb_hashing, $state_gb_partitioned, $state_gb_applying, $state_gb_combining, $state_gb_ready,
        $state_dfio_opening, $state_dfio_schema, $state_dfio_chunk, $state_dfio_coerce, $state_dfio_done
    };
    $cls: {
        Categorical, Index, RangeIndex, CategoricalIndex, MultiIndex, IntervalIndex,
        DatetimeIndex, TimedeltaIndex, PeriodIndex, Series, DataFrame,
        LocIndexer, IlocIndexer, AtIndexer, IatIndexer,
        StringMethods, DatetimeProperties, CategoricalAccessor, SparseAccessor,
        DataFrameGroupBy, SeriesGroupBy, Rolling, Expanding, ExponentialMovingWindow, Resampler,
        ExcelFile, ExcelWriter, HDFStore, Styler, PlotAccessor, SklearnDataFrameBridge,
        StructAccessor, ListAccessor, SparseFrameAccessor, Expr, WhenBuilder, WhenThenBuilder, LazyFrame, LazyGroupBy,
        RollingGroupby, ExpandingGroupby, ExponentialMovingWindowGroupby, ResamplerGroupby
    };
    $fn: {
        concat, merge, merge_ordered, merge_asof, melt, pivot, pivot_table, crosstab,
        cut, qcut, get_dummies, from_dummies, factorize, unique, lreshape, wide_to_long,
        isna, isnull, notna, notnull, to_numeric, to_datetime, to_timedelta,
        date_range, bdate_range, period_range, timedelta_range, interval_range, infer_freq,
        hash_pandas_object, show_versions,
        read_csv, read_table, read_fwf, read_json, json_normalize, read_excel,
        read_parquet, read_feather, read_orc, read_sql, read_sql_table, read_sql_query,
        read_hdf, read_html, read_xml, read_markdown, read_stata, read_sas, read_spss,
        read_gbq, read_clipboard, read_vdf, read_pickle, read_csv_chunks, read_excel_sheet, concat_async, merge_asof_async,
        scatter_matrix, andrews_curves, parallel_coordinates, lag_plot, autocorrelation_plot, bootstrap_plot, radviz,
        to_feature_matrix_target, make_column_selector, wrap_transformer_output,
        get_option, set_option, reset_option, describe_option, option_context,
        assert_frame_equal, assert_series_equal, assert_index_equal, assert_extension_array_equal,
        infer_dtype, is_integer_dtype, is_float_dtype, is_bool_dtype, is_numeric_dtype,
        is_string_dtype, is_categorical_dtype, is_datetime64_any_dtype
    };
    $dec: {
        CopyOnWrite, ColumnarSimd, ParquetPushdown, GroupByParallel,
        register_dataframe_accessor, register_series_accessor, register_index_accessor
    };
    $pl: { pl_dataframe_vectorized_etl };
    $stmac: { dataframe_cow_execution_fsm, groupby_split_apply_combine_fsm, dataframe_io_streaming_fsm };
}
```

## 12.4 End-to-End Worked Examples

### Example 1 — `Series`, `DataFrame`, `MultiIndex`, `loc`/`IndexSlice`, `query`/`eval` & `NA` Logic
```vetra
$import: $std::dataframe;
$import: $std::io;

$fn:"example_frame_basics"() -> Result[void, DataFrameError] {
    Series s <- Series::new([10, 20, NA, 40], None, Some(DType.NullableInt64), Some("qty"), false);
    Series doubled <- s.mul(2, Some(0));

    MultiIndex midx <- MultiIndex::from_product([["US", "EU"], ["Q1", "Q2"]], Some(["region", "quarter"]));
    DataFrame df <- DataFrame::new(
        { "revenue": [120.5, 145.0, 98.2, 112.4], "cost": [70.0, 82.0, 61.0, 68.0] },
        Some(midx), None, None, false
    );

    DataFrame enriched <- df.eval("profit = revenue - cost", false)?;
    DataFrame high_rev <- enriched.query("revenue > 110.0 and profit > 45.0", false)?;
    ScalarOrSeriesOrFrame eu_slice <- high_rev.loc.get(IndexSlice::select(["EU", :]), Some(["revenue", "profit"]))?;
    $std::io::println("EU slice rows: {}", eu_slice.shape);
    $ret Ok(());
}
```

### Example 2 — `GroupBy` (`NamedAgg` + `transform`), Time-Window `Rolling` / `EWM`, `Resampler` & `merge_asof`
```vetra
$@ GroupByParallel(workers <- 8, sort_keys <- true)
$@ ColumnarSimd(use_avx_sve <- true, tier <- VmemTier.Tier0Cache)
$fn:"example_timeseries_analytics"() -> Result[void, DataFrameIoError] {   # reads are ASYNC: awaited with .await?
    DataFrame trades <- $std::dataframe::io::read_parquet("ticks.parquet", Some(["ts", "symbol", "price", "qty"]), ParquetReadOptions {}).await?;
    DataFrame quotes <- $std::dataframe::io::read_csv("quotes.csv", CsvReadOptions {}).await?;

    # Point-in-time as-of join within 50ms backward tolerance
    DataFrame aligned <- $std::dataframe::ops::merge_asof(
        trades.sort_values(["ts"], 0, true, "quicksort", "last", false),
        quotes.sort_values(["ts"], 0, true, "quicksort", "last", false),
        Some("ts"), None, None, false, false, Some(["symbol"]), None, None,
        ("_trade", "_quote"), Some(Timedelta::parse("50ms")?), true, AsofDirection.Backward
    );

    # Split-Apply-Combine with NamedAgg + Rolling 15-min & EWM smoothing + 1-hour OHLC Resample
    DataFrame summary <- aligned.groupby(["symbol"], 0, None, true, true, true, true)
        .agg({ "vwap_max": NamedAgg { column: "price", aggfunc: "max" },
               "total_vol": NamedAgg { column: "qty",   aggfunc: "sum" } });

    DataFrame ts_indexed <- aligned.set_index(["ts"], true, false, false);
    DataFrame roll_avg <- ts_indexed.rolling("15min", Some(1), false, None, None, ClosedSide.Right, 1).mean();
    DataFrame ohlc_1h  <- ts_indexed["price"].resample("1h", ClosedSide.Left, "left", None, None).ohlc();

    # Conditional HTML styling report + SQLite persistence
    String html <- summary.style.highlight_max(None, "#d4f7dc", 0).background_gradient("viridis", 0.0, 0.0, 0, None).to_html(true, true);
    ohlc_1h.to_sql("ohlc_hourly", "sqlite:///market.db", "replace", true).await?;     # ASYNC writer
    $std::io::println("Styled report bytes: {}", html.len());
    $ret Ok(());
}
```

### Example 3 — Canonical 64-Bit Big-Endian `WALL-CLOCK-STAMP` Columns & Global/Local IANA Timezones
```vetra
$import: $std::dataframe;
$import: $std::io;

$fn:"example_wallclock_timestamps"() -> Result[void, DataFrameError] {
    # Look up Global (TZ-SCOPE = 0) and Local (TZ-SCOPE = 1) zones inside the ~320-zone IANA table
    IanaZoneEntry utc_zone <- IanaTzDatabase::resolve("UTC")?;              # tz_scope = Global (0), tz_iana = 0
    IanaZoneEntry ny_zone  <- IanaTzDatabase::resolve("America/New_York")?; # tz_scope = Local (1)

    # Pack exact 64-bit Big-Endian WALL-CLOCK-STAMP values (2024 leap year, 14:35:22.415 PM)
    WallClockStamp64 wc_global <- WallClockStamp64::pack(
        false, false, true, false, utc_zone.scope, utc_zone.tz_iana_id, 2024, 7, 15, 14, 35, 22, 415
    )?;
    Timestamp ts_utc <- Timestamp::from_wallclock_be(wc_global.to_u64_be(), Some(TimeUnit.Milli), 0)?;
    Timestamp ts_ny  <- ts_utc.tz_convert(Some("America/New_York"))?;

    DataFrame events <- DataFrame::new({
        "event_utc": [ts_utc, Timestamp::from_ymd_hms(2024, 12, 31, 23, 59, 59, 0, Some("UTC"))],
        "event_ny":  [ts_ny,  ts_utc.tz_convert(Some("Asia/Tokyo"))?]
    }, None, None, Some(DType.WallClockStamp), false);

    # Vectorized .dt inspection over Big-Endian WALL-CLOCK-STAMP bitfields
    Series scopes <- events["event_ny"].dt.tz_scope;   # [1 (Local), 1 (Local)]
    Series dsts   <- events["event_ny"].dt.dst;        # [true (EDT), false (JST)]
    Arr[uint64] be_words <- events["event_utc"].dt.to_wallclock_be();
    $std::io::println("NY DST flag={}, first BE word=0x{:016X}, tz_count={}",
        dsts.iat.get(0I64, None)?, be_words[0], IanaTzDatabase::count());
    $ret Ok(());
}
```

---

---

# 13. `$std::dataframe::ml_interop` — `scikit-learn` (`$std::ml`) DataFrame Interoperability

Bridges tabular [`DataFrame`](std-dataframe-library.md) / [`Series`](std-dataframe-library.md) directly into `$std::ml` / `$std::sklearn` estimators (`set_output(transform="pandas")` compatibility, schema preservation, and zero-copy `(X, y)` splits). Execution class: `COMPUTE` when `copy <- false` (column buffers are shared through the CoW refcount; the `Mat` view is built without copying for a single numeric dtype and with one column-major gather otherwise).

```vetra
$struct: MlFeatureTargetSplit {
    DataFrame X_features;
    Option[Series] y_target;
    $list[String] feature_names_in;
}

$cls: "SklearnDataFrameBridge" {
    $mtd:"to_feature_matrix_target"(const &DataFrame df, String target_col, bool copy <- false) -> Result[MlFeatureTargetSplit, DataFrameError];
    $mtd:"make_column_selector"(const &DataFrame df, Option[String] pattern <- None, Option[$list[DType]] dtype_include <- None, Option[$list[DType]] dtype_exclude <- None) -> $list[String];
    $mtd:"wrap_transformer_output"(const &Mat[float64] X_transformed, const &$list[String] feature_names_out, Option[&Index] index <- None) -> DataFrame;
}

$fn:"to_feature_matrix_target"(const &DataFrame df, String target_col, bool copy <- false) -> Result[MlFeatureTargetSplit, DataFrameError];
$fn:"make_column_selector"(const &DataFrame df, Option[String] pattern <- None, Option[$list[DType]] dtype_include <- None, Option[$list[DType]] dtype_exclude <- None) -> $list[String];
$fn:"wrap_transformer_output"(const &Mat[float64] X_transformed, const &$list[String] feature_names_out, Option[&Index] index <- None) -> DataFrame;
```

---

# 14. EXECUTION MODEL, ASYNC TWINS, COMPUTE THRESHOLDS & NUMERICS

## 14.1 Execution classes of the library

Vetra is Hyper-Async: no DataFrame operation may block a worker while it waits for storage, a network, a database or a long computation. The classes used in this document:

| Class | Meaning in `$std::dataframe` | Examples |
| :--- | :--- | :--- |
| `COMPUTE` | non-blocking CPU work executed on the calling routine; never parks, bounded by the data already in memory; fan-out to `$tc` workers is allowed *inside* the call (the caller cooperatively joins them) | element access (`at`, `iat`, `loc.get` of scalars), `head`/`tail`/slicing (CoW views), arithmetic and comparison, `isna`, `fillna`, `astype`, `describe`, `sort_values`, `groupby(...).agg`, `merge`, `concat`, `rolling(...).mean()`, `eval`/`query`, `style`/`to_string` rendering |
| `ASYNC` | returns `$handle[Result[T, E]]`; completes through `$intr` / `$intr_cycle`; never parks the worker | every reader and writer in Section 10 and 15.7 (`read_csv`, `to_parquet`, `read_sql`, `to_excel`, ...), `LazyFrame::collect`, `*_async` twins in 14.2 |
| `SYNC-GATE` | not used by this library; the minimal gates (top-half ISR ack, `__pipeline__` slot commit, TLB commit, capability/ECC trap, constant-time zeroization, strict durability fence) belong to the runtime. The only gate-adjacent step is the strict durability fence at the end of `to_*(..., fsync <- true)` writers, executed by the file layer |

- **Return-type convention**: in Sections 4-12 and 15, a method or function that Table 14.3 lists as `ASYNC` is written with its *resolved* result type (`-> Result[Option[String], DataFrameIoError]`); the actual call returns `$handle[<that type>]` and is awaited with `.await?` (see the examples). Methods that are `COMPUTE` return their written type directly.
- **Total vs. fallible**: a `COMPUTE` signature without `Result` is total for valid arguments; a contract violation (unknown label, bad `how`, unsorted `merge_asof` key, ragged lengths) is a `$panic` whose payload is the `ERR_DF_*` code, and every such method has a `try_<name>` twin with the same parameters returning `Result[T, DataFrameError]` (the convention of [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md)). Methods already declared with `Result` are their own `try_` form.
- **Cancellation**: dropping or cancelling an `ASYNC` handle cancels outstanding chunk reads and worker tasks at the next chunk boundary (default chunk `2^16` rows) and releases `$vmem` regions; the handle completes with `ERR_DF_CANCELLED` / `ERR_DFIO_CANCELLED`. Eager `COMPUTE` operations observe cancellation only through the surrounding `$handle` (an eager call on a cancelled routine unwinds at the next chunk boundary).

## 14.2 Compute thresholds and `*_async` twins

Eager `COMPUTE` operations that process more than `compute.async_threshold_rows` (default `1_048_576`) rows are executed as `$tc` fan-out on `$worker_pool` with the calling routine yielding cooperatively (it is never a blocking gate). For explicit control every heavy operation has a twin returning `$handle[...]`:

```vetra
# twins (same parameters as the eager method; result is the awaited type of the eager method)
$cls: ($name <- "DataFrame") {
    $method: "merge_async"(const &DataFrame right, JoinHow how, Option[const &[str]] on, Option[const &[str]] left_on, Option[const &[str]] right_on, bool left_index, bool right_index, bool sort, (str, str) suffixes, Option[str] indicator, Option[str] validate) -> $handle[Result[DataFrame, DataFrameError]];
    $method: "sort_values_async"(const &[str] by, uint8 axis, bool ascending, str kind, str na_position, bool ignore_index) -> $handle[Result[DataFrame, DataFrameError]];
    $method: "groupby_agg_async"(const &GroupKeySpec by, const &GroupAggSpec func) -> $handle[Result[DataFrame, DataFrameError]];
    $method: "pivot_table_async"(Option[const &[str]] values, Option[const &[str]] index, Option[const &[str]] columns, const &AggSpec aggfunc) -> $handle[Result[DataFrame, DataFrameError]];
    $method: "describe_async"() -> $handle[Result[DataFrame, DataFrameError]];
    $method: "to_arrow_async"() -> $handle[Result[RecordBatch, DataFrameError]];
}
$fn:"concat_async"(const &[SeriesOrFrame] objs, uint8 axis, JoinHow join, bool ignore_index) -> $handle[Result[SeriesOrFrame, DataFrameError]];
$fn:"merge_asof_async"(const &DataFrame left, const &DataFrame right, Option[str] on, Option[const &[str]] by, AsofDirection direction, Option[TimedeltaOrFloat] tolerance) -> $handle[Result[DataFrame, DataFrameError]];
```

> **PENDING CONVENTION (R2-F1-08)**: `DataFrame`, `DataFrameGroupBy` and `Series` class bodies are re-opened in Sections 14.2, 15.1 and 15.3 to add members (additive class bodies); if conventions require a single body per class they merge into Sections 5, 8.1 and 4 unchanged.

## 14.3 Class, complexity and memory table of the major operations

| Operation | Class | Time | Extra memory / `$vmem` behaviour |
| :--- | :--- | :--- | :--- |
| `head`, `tail`, `iloc`/`loc` slicing, column select, `copy(false)` | `COMPUTE` | `O(1)` (CoW view) | none; `refcount > 1` until a write detaches the touched column |
| arithmetic / comparison / `where` / `clip` / `fillna` / `isna` | `COMPUTE` | `O(N)` fused SIMD kernels | one output buffer per column in `$tier2_dram` (`$tier0_cache` tiles of `32 KiB`) |
| `sum`/`mean`/`std`/`var`/`min`/`max`/`count`/`nunique` | `COMPUTE` | `O(N)`; `nunique` hash `O(N)` | `O(1)`; `nunique` `O(unique)` |
| `sort_values` (single key) | `COMPUTE` | `O(N)` radix for 8/16/32/64-bit integers and floats (order-preserving key transform), `O(N log N)` merge/introsort for strings | `2N` index buffer; external merge sort when the working set exceeds the `$tier2_dram` budget: runs spill to `$tier3_cxl` then `$tier5_storage` |
| `groupby(...).agg` | `COMPUTE` | `O(N)` hash grouping (SwissTable of key hashes), parallel two-phase: per-worker partial aggregates, merge `O(G * workers)` | `O(G)` states; `sort=true` adds `O(G log G)` |
| `merge`/`join` | `COMPUTE` | hash join `O(N + M)` (build side = smaller; radix-partitioned when the build table exceeds `$tier0_cache` * 8) | build table `O(min(N, M))`; Grace-hash spill above budget |
| `merge_asof` | `COMPUTE` | `O(N + M)` after sort check (inputs must be sorted on the key: `ERR_DF_MERGE` otherwise) | `O(1)` extra |
| `concat` | `COMPUTE` | `O(total rows)`; same-dtype Arrow buffers are concatenated by `memcpy` (or chained chunks lazily when `lazy_concat <- true`) | one output buffer per column |
| `pivot`/`pivot_table`/`melt`/`stack`/`unstack` | `COMPUTE` | `O(N + output)` | output `O(rows * cols)` |
| `rolling(w).mean/sum/var` | `COMPUTE` | `O(N)` with online (Welford / running-sum with compensation) updates; `min`/`max` `O(N)` via monotonic deque; `median`/`quantile`/`rank` `O(N log w)` (indexable skiplist) | `O(w)` |
| `ewm(...).mean/var` | `COMPUTE` | `O(N)` recursion `y_t = (1-a)*y_{t-1} + a*x_t` (adjust: weights accumulated) | `O(1)` |
| `resample(...).agg` | `COMPUTE` | `O(N)` after the time index is verified monotonic (`O(N log N)` otherwise) | `O(bins)` |
| `cut`/`qcut` | `COMPUTE` | `cut`: `O(N log B)` binary search per element; `qcut`: `O(N)` introselect per quantile | `O(N)` codes |
| `query`/`eval` | `COMPUTE` | `O(N)` fused expression kernels; no intermediate `Series` | mask `N/8` bytes |
| `apply`/`map`/`agg(custom fn)` | `COMPUTE` | `O(N)` calls to user code, cannot be vectorised (documented slow path) | `O(N)` |
| `read_*` / `to_*` (all connectors) | `ASYNC` | storage/network bound | streaming; mmap on `$tier5_storage`, `chunksize` bounds RAM |
| `LazyFrame::collect` | `ASYNC` | optimised plan | per-node working set, streaming engine for out-of-core |

## 14.4 Numerics and determinism

- **Fixed reduction tree**: float `sum`/`mean`/`var`/`std`/`corr`/`cov` use pairwise summation over fixed `128`-element blocks combined in a fixed binary tree, so a result is bit-identical for any `compute.num_workers` and any SIMD width (x86-64 AVX-512, ARM64 NEON/SVE2, GPU). `var`/`std` use the two-pass (mean then squared deviation) algorithm with `ddof`; online (Welford) updates are used only by `rolling`/`expanding`/`ewm`.
- **NaN / NA semantics** follow Section 2: aggregations skip `NaN`/`NA`/`NaT` when `skipna <- true`; `min_count` makes an all-missing sum `NA` instead of `0`; `NaN` ordering in sorts is controlled by `na_position`.
- **Integer arithmetic** on non-nullable integer dtypes wraps modulo `2^w` only for `*_wrapping` helpers; the default operators are checked: overflow returns `ERR_DF_DTYPE_CAST` (eager `$panic`, or `Err` through `try_*`). `div` is true division (float result); `floordiv`/`mod` follow Python/NumPy sign rules (result sign follows the divisor).
- **Float to string** formatting (CSV, `to_string`, `Styler`) uses the shortest round-trip representation (Ryu/Grisu-class) with `display.precision` applied only by rendering functions.

---

# 15. ADDITIONAL CLASSES: ITEM ACCESS, `StringMethods`, `SeriesGroupBy`, ARROW ACCESSORS, DATE OFFSETS, HOLIDAY CALENDARS, I/O READERS & CONNECTORS

## 15.1 Item access, interchange and constructors

`df["a"]` (column), `df[mask]` (row filter), `df[["a", "b"]]` (column list) are sugar for the following methods; `df["a"] <- series` is `set_column`. All are `COMPUTE`.

```vetra
$cls: ($name <- "DataFrame") {
    $attr: sparse: SparseFrameAccessor;                                                     # DataFrame.sparse (see 15.4)
    $method: "get_column"(str name) -> Result[Series, DataFrameError];                      # CoW view; ERR_DF_KEY_NOT_FOUND if absent
    $method: "get_columns"(const &[str] names) -> Result[DataFrame, DataFrameError];
    $method: "select_mask"(const &Series mask) -> Result[DataFrame, DataFrameError];        # boolean row filter; mask must be aligned (ERR_DF_SHAPE_MISMATCH otherwise)
    $method: "set_column"(str name, const &SeriesOrVec value) -> Result[void, DataFrameError];   # detaches the column from shared views (CoW)
    $method: "delete_column"(str name) -> Result[void, DataFrameError];
    $method: "to_interchange"() -> ArrowCDataInterface;                                     # Arrow C Data/Stream interface (replaces the pandas DataFrame interchange protocol; zero-copy)
    $static $method: "from_interchange"(const &ArrowCDataInterface src, bool allow_copy <- true) -> Result[DataFrame, DataFrameError];
    $static $method: "from_db_result"(const &ArrowRowSource rows) -> $handle[Result[DataFrame, DataFrameIoError]];   # ASYNC: consumes a database result set as Arrow batches (std-db-library.md); column types map by the Arrow table in 15.5
    $static $method: "from_arrow_stream"(const &ArrowStream stream) -> $handle[Result[DataFrame, DataFrameIoError]];  # ASYNC
    $method: "ravel_values"() -> Arr[ScalarValue];                                          # row-major flat copy (pandas `values.ravel()`)
    $method: "hist"(Option[const &[str]] column, usize bins, PlotConfig cfg) -> RenderHandle;
    $method: "boxplot"(Option[const &[str]] column, Option[str] by, PlotConfig cfg) -> RenderHandle;
}

$cls: ($name <- "Series") {
    $method: "hist"(usize bins, PlotConfig cfg) -> RenderHandle;
    $method: "ravel_values"() -> Arr[ScalarValue];
    $method: "to_pickle_safe"(str path, DfSerializeOptions opts) -> $handle[Result[void, DataFrameIoError]];   # schema-verified Vetra binary frame (no code execution); see read_pickle in 15.7
    $method: "buffer_refcount"() -> uint32;                                                 # CoW refcount of the backing Arrow buffer (diagnostics/tests)
    $method: "list"() -> ListAccessor;                                                      # ArrowDtype list columns
    $method: "struct_"() -> StructAccessor;                                                 # ArrowDtype struct columns
}

$trait: ArrowRowSource {
    $fn:"schema"() -> ArrowSchema;
    $fn:"next_batch"() -> $handle[Result[Option[RecordBatch], DataFrameIoError]];
}
```

> **PENDING CONVENTION (R2-F1-03)**: `std-db-library.md` Section 8.6 refers to `$std::dataframe::from_db_result` with a `ResultSet` type; the trait name `ArrowRowSource` above is proposed so that any driver result set (SQLite, libpq, MySQL, ODBC) satisfies it; the `std-db-library` owner should implement the trait on `ResultSet`.

## 15.2 `StringMethods` (`Series.str`) — full class

All methods propagate `NA` (result `NA`, never an error), operate on UTF-8 Arrow string buffers with SIMD `vpshufb`/`tbl` fast paths for ASCII runs, and compile regex patterns once per call through [`$std::regex`](../core/std-regex-library.md) (patterns are cached by an `LRU` of 256 entries). `expand`/`extract` return `DataFrame`; every other method returns a `Series` of the same index. Class `COMPUTE`.

```vetra
$cls: ($name <- "StringMethods") {
    # case / normalization
    $method: "lower"() -> Series;              $method: "upper"() -> Series;             $method: "title"() -> Series;
    $method: "capitalize"() -> Series;         $method: "swapcase"() -> Series;          $method: "casefold"() -> Series;
    $method: "normalize"(str form) -> Result[Series, DataFrameError];                    # NFC | NFKC | NFD | NFKD (Unicode 15.1 tables)
    # length / slicing / joining
    $method: "len"() -> Series;                                                          # bytes of UTF-8 or code points: counts Unicode scalar values
    $method: "slice"(Option[int64] start, Option[int64] stop, Option[int64] step) -> Series;
    $method: "slice_replace"(Option[int64] start, Option[int64] stop, str repl) -> Series;
    $method: "get"(int64 i) -> Series;         $method: "repeat"(const &RepeatSpec repeats) -> Series;
    $method: "cat"(Option[const &SeriesOrVec] others, str sep, Option[str] na_rep, str join) -> SeriesOrString;
    $method: "join"(str sep) -> Series;                                                  # joins list-valued elements
    # padding / stripping
    $method: "strip"(Option[str] to_strip) -> Series;      $method: "lstrip"(Option[str] to_strip) -> Series;
    $method: "rstrip"(Option[str] to_strip) -> Series;     $method: "removeprefix"(str prefix) -> Series;
    $method: "removesuffix"(str suffix) -> Series;
    $method: "pad"(int64 width, str side, str fillchar) -> Series;
    $method: "center"(int64 width, str fillchar) -> Series;   $method: "ljust"(int64 width, str fillchar) -> Series;
    $method: "rjust"(int64 width, str fillchar) -> Series;    $method: "zfill"(int64 width) -> Series;
    $method: "wrap"(int64 width) -> Series;                   $method: "translate"(const &$dict table) -> Series;
    # splitting
    $method: "split"(Option[str] pat, int64 n, bool expand, bool regex) -> SeriesOrFrame;
    $method: "rsplit"(Option[str] pat, int64 n, bool expand) -> SeriesOrFrame;
    $method: "partition"(str sep, bool expand) -> SeriesOrFrame;      $method: "rpartition"(str sep, bool expand) -> SeriesOrFrame;
    # matching / extraction ($std::regex)
    $method: "contains"(str pat, bool case, bool regex, Option[bool] na) -> Series;
    $method: "match"(str pat, bool case) -> Series;           $method: "fullmatch"(str pat, bool case) -> Series;
    $method: "startswith"(const &StrOrTuple pat, Option[bool] na) -> Series;   $method: "endswith"(const &StrOrTuple pat, Option[bool] na) -> Series;
    $method: "find"(str sub, int64 start, Option[int64] end) -> Series;        $method: "rfind"(str sub, int64 start, Option[int64] end) -> Series;
    $method: "index"(str sub, int64 start, Option[int64] end) -> Result[Series, DataFrameError];   # ERR_DF_VALUE when absent
    $method: "rindex"(str sub, int64 start, Option[int64] end) -> Result[Series, DataFrameError];
    $method: "count"(str pat, bool regex) -> Series;          $method: "replace"(str pat, str repl, int64 n, bool regex, bool case) -> Series;
    $method: "extract"(str pat, bool expand) -> SeriesOrFrame;                 # named groups become column names
    $method: "extractall"(str pat) -> DataFrame;                               # MultiIndex (original index, match number)
    $method: "findall"(str pat) -> Series;                                     # list of matches per element
    $method: "get_dummies"(str sep) -> DataFrame;
    # predicates / codecs
    $method: "isalnum"() -> Series;   $method: "isalpha"() -> Series;    $method: "isdigit"() -> Series;    $method: "isspace"() -> Series;
    $method: "islower"() -> Series;   $method: "isupper"() -> Series;    $method: "istitle"() -> Series;    $method: "isnumeric"() -> Series;
    $method: "isdecimal"() -> Series;
    $method: "encode"(str encoding, str errors) -> Series;                      # string -> bytes
    $method: "decode"(str encoding, str errors) -> Series;                      # bytes -> string
}
```

- **Regex safety**: patterns use the linear-time RE2-class engine of `$std::regex` (no catastrophic backtracking); look-around / backreferences require `regex <- true` with the backtracking engine and are subject to the engine's step budget (`ERR_DF_VALUE` on budget exhaustion).
- **Locale independence**: case mapping uses Unicode default (locale-free) tables; `title` capitalises per UAX #29 word boundaries.

## 15.3 `SeriesGroupBy` and groupby-window variants

`SeriesGroupBy` exposes the same aggregation, transformation, selection and window methods as `DataFrameGroupBy` (Section 8.1) but over a single value column and returns `Series` instead of `DataFrame`; the few methods that exist only for the series case are listed here.

```vetra
$cls: ($name <- "SeriesGroupBy") {
    $attr: groups: $dict;   $attr: indices: $dict;   $attr: ngroups: usize;
    # every method of DataFrameGroupBy (agg, aggregate, transform, apply, pipe, filter, head, tail, nth, first, last, mean, median, sum, prod, min, max, std, var, sem, skew, count, size, nunique, cumcount, cumsum, cumprod, cummin, cummax, diff, pct_change, shift, bfill, ffill, rank, quantile, sample, take, rolling, expanding, ewm, resample, get_group, ohlc, value_counts, idxmax, idxmin) with Series return types
    $method: "unique"() -> Series;                                  # per-group unique values (list-valued)
    $method: "nlargest"(usize n, KeepDuplicates keep) -> Series;    $method: "nsmallest"(usize n, KeepDuplicates keep) -> Series;
    $method: "is_monotonic_increasing"() -> Series;                 $method: "is_monotonic_decreasing"() -> Series;
    $method: "describe"() -> DataFrame;                             $method: "hist"(usize bins, PlotConfig cfg) -> RenderHandle;
    $method: "corr"(const &Series other, str method, Option[usize] min_periods) -> Series;   # per-group correlation with another aligned series
}

$cls: ($name <- "DataFrameGroupBy") {
    # additive members (Section 8.1 holds the main body)
    $method: "ngroup"(bool ascending) -> Series;                          # group number of every row (pandas `GroupBy.ngroup`)
    $method: "iter_groups"() -> Vec[(ScalarValue, DataFrame)];             # (key, CoW view) pairs in group order (pandas `for key, df in gb`)
}

$cls: ($name <- "RollingGroupby") {
    # rolling windows evaluated per group; the method set of Rolling (count, sum, mean, median, var, std, min, max, corr, cov, skew, kurt, sem, quantile, rank, apply, agg)
}
$cls: ($name <- "ExpandingGroupby") {
    # per-group expanding windows; the method set of Expanding
}
$cls: ($name <- "ExponentialMovingWindowGroupby") {
    # per-group EWM; the method set of ExponentialMovingWindow
}
$cls: ($name <- "ResamplerGroupby") {
    # per-group resampling; the method set of Resampler
}
```

## 15.4 Arrow-backed `list` / `struct` accessors and Arrow type mapping

```vetra
$cls: ($name <- "ListAccessor") {                                       # Series.list (ArrowDtype(list<T>)) -- pandas 2.2 `Series.list`
    $method: "len"() -> Series;       $method: "flatten"() -> Series;   $method: "get"(int64 i) -> Series;   $method: "slice"(Option[int64] start, Option[int64] stop, Option[int64] step) -> Series;
}

$cls: ($name <- "SparseFrameAccessor") {                                # DataFrame.sparse (all columns SparseDtype)
    $attr: density: float64;
    $static $method: "from_spmatrix"(const &$std::linalg::SparseMat[float64] m, Option[Index] index, Option[Index] columns) -> DataFrame;
    $method: "to_coo"() -> $std::linalg::SparseMat[float64];
    $method: "to_dense"() -> DataFrame;
}

$cls: ($name <- "StructAccessor") {                                     # Series.struct (ArrowDtype(struct<...>))
    $method: "field"(const &FieldRef name_or_index) -> Result[Series, DataFrameError];
    $method: "explode"() -> DataFrame;                                  # one column per field
    $attr: dtypes: Series;
}
```

| Arrow logical type | `DType` / `ArrowDtype` mapping | Notes |
| :--- | :--- | :--- |
| `int8..int64`, `uint8..uint64`, `float16/32/64` | `Int*`/`UInt*`/`Float*` (nullable variants when a validity bitmap exists) | validity bitmap to `NA` (Kleene) |
| `bool` | `Bool` / `NullableBoolean` | bit-packed in Arrow; unpacked lazily for SIMD |
| `utf8`, `large_utf8`, `utf8_view` | `StringArrow` | dictionary-encoded when cardinality `< 50%` and `categorical <- true` |
| `binary`, `large_binary`, `fixed_size_binary(n)` | `Bytes` / `ArrowBacked` | |
| `date32`, `date64` | `ArrowBacked(date)`; `to_datetime` converts to `WallClockStamp` | stamp has no date-only form; `date` carries `00:00:00.000` |
| `timestamp[s|ms|us|ns, tz]` | `Datetime64` / `DatetimeTZ` -> `WallClockStamp64` | **lossy beyond ms**: stamp resolution is 1 ms; sub-millisecond digits live in the companion `sub_ms_ns` column (`TimeUnit::Micro`/`Nano`), see Section 2.3 |
| `time32`, `time64` | `ArrowBacked(time)` | |
| `duration[unit]` | `Timedelta64` | `int64::MIN` = `NaT` |
| `decimal128(p, s)`, `decimal256(p, s)` | `ArrowBacked(decimal)` | exact; arithmetic keeps `p`/`s` rules of Arrow compute; `sum` returns `decimal(p+10, s)` |
| `list<T>`, `large_list<T>`, `fixed_size_list<T>[n]` | `ArrowBacked(list)` + `ListAccessor` | |
| `struct<...>` | `ArrowBacked(struct)` + `StructAccessor` | |
| `map<K, V>` | `ArrowBacked(map)` | converted to list of structs by `explode` |
| `dictionary<K, V>` | `Categorical` | `ordered <- false` unless the schema says otherwise |
| `null` | `ObjectAny` all-`NA` | |

## 15.5 Date offsets (`$std::dataframe::tseries`)

```vetra
$trait: DateOffsetLike {
    $fn:"n"() -> int64;                                  # multiple (e.g. 3 for "3D")
    $fn:"rule_code"() -> str;                            # frequency alias, e.g. "ME", "QE-DEC", "W-MON", "bh"
    $fn:"normalize"() -> bool;
    $fn:"is_on_offset"(const &Timestamp ts) -> bool;
    $fn:"apply"(const &Timestamp ts) -> Result[Timestamp, DataFrameError];      # ts + offset (calendar arithmetic respecting month length / business days)
    $fn:"rollforward"(const &Timestamp ts) -> Result[Timestamp, DataFrameError];   # first on-offset date >= ts
    $fn:"rollback"(const &Timestamp ts) -> Result[Timestamp, DataFrameError];      # last on-offset date <= ts
    $fn:"apply_index"(const &DatetimeIndex idx) -> Result[DatetimeIndex, DataFrameError];   # vectorised over a column of WallClockStamp64
    $fn:"is_fixed"() -> bool;                            # true for Tick-like (24h days when tz-naive)
}

$struct: DateOffset {                                         # relativedelta-style: calendar + clock parts, applied component-wise
    $field: int64 years;  $field: int64 months;  $field: int64 weeks;  $field: int64 days;
    $field: int64 hours;  $field: int64 minutes; $field: int64 seconds;
    $field: int64 milliseconds;  $field: int64 microseconds;  $field: int64 nanoseconds;
    $field: Option[uint8] year; $field: Option[uint8] month; $field: Option[uint8] day;   # absolute replacements
    $field: Option[uint8] weekday;                                                        # 0 = Monday
    $field: bool normalize;   $field: int64 n;
}

$struct: Tick { $field: int64 n; $field: TimeUnit unit; $fn:"nanos"() -> int64; }  # Day/Hour/Minute/Second/Milli/Micro/Nano are Tick specialisations
```

| Concrete type | Rule code(s) | Parameters / behaviour |
| :--- | :--- | :--- |
| `BusinessDay` (`BDay`) | `"B"` | `n`, `weekmask` default `Mon..Fri`; adding rolls over weekends |
| `CustomBusinessDay` (`CDay`) | `"C"` | `weekmask`, `holidays` (`$list[Timestamp]` or calendar), |
| `BusinessHour` / `CustomBusinessHour` | `"bh"` / `"cbh"` | `start` (default `09:00`), `end` (`17:00`), calendar of `BDay`/`CDay` |
| `MonthEnd` / `MonthBegin` | `"ME"` / `"MS"` | day `28..31` / `1`; `n` months |
| `BusinessMonthEnd` / `BusinessMonthBegin` | `"BME"` / `"BMS"` | last/first business day of month |
| `CustomBusinessMonthEnd` / `CustomBusinessMonthBegin` | `"CBME"` / `"CBMS"` | with holiday calendar |
| `SemiMonthEnd` / `SemiMonthBegin` | `"SME"` / `"SMS"` | `day_of_month` default 15; second anchor = month end / first |
| `Week` | `"W"`, `"W-MON".."W-SUN"` | optional `weekday`; `Week(weekday=None)` is a 7-day tick |
| `WeekOfMonth` / `LastWeekOfMonth` | `"WOM-1MON"`, `"LWOM-FRI"` | `week` in `0..3` (or last), `weekday` |
| `QuarterEnd` / `QuarterBegin` | `"QE-JAN".."QE-DEC"` / `"QS-*"` | `startingMonth` (default `12` -> `QE-DEC`) |
| `BQuarterEnd` / `BQuarterBegin` | `"BQE-*"` / `"BQS-*"` | business-day variants |
| `YearEnd` / `YearBegin` | `"YE-*"` / `"YS-*"` | `month` anchor (default `12`) |
| `BYearEnd` / `BYearBegin` | `"BYE-*"` / `"BYS-*"` | business-day variants |
| `FY5253` / `FY5253Quarter` | `"RE-*"` (52-53 week) | `weekday`, `startingMonth`, `variation` (`nearest` / `last`), `qtr_with_extra_week` |
| `Easter` | `"Easter"` | Western Easter Sunday (computus), `n` years |
| `Day`, `Hour`, `Minute`, `Second`, `Milli`, `Micro`, `Nano` | `"D"`, `"h"`, `"min"`, `"s"`, `"ms"`, `"us"`, `"ns"` | fixed `Tick` durations (`Day` is 24 h only for tz-naive; calendar day for tz-aware across DST) |

- **Alias migration note**: the pre-2.2 aliases (`"M"`, `"Q"`, `"A"`/`"Y"`, `"H"`, `"T"`, `"S"`, `"L"`, `"U"`, `"N"`) are rejected with `ERR_DF_FREQ_INVALID` and a diagnostic hint naming the replacement; `"ME"`, `"QE"`, `"YE"`, `"h"`, `"min"`, `"s"`, `"ms"`, `"us"`, `"ns"` are the canonical aliases of this library.
- **DST and `WALL-CLOCK-STAMP`**: `Tick` offsets of `Hour` and smaller add elapsed time (the `DST` bit is re-derived); `Day` and calendar offsets keep the wall-clock time and re-resolve the zone offset; a result in a nonexistent local time raises `ERR_DF_TZ` unless `nonexistent` is given.

## 15.6 Holiday calendars

```vetra
$enum: Observance : uint8 { None = 0, NearestWorkday = 1, SundayToMonday = 2, NextMonday = 3, PreviousFriday = 4, NextMondayOrTuesday = 5, FridayAfter = 6 }

$struct: Holiday {
    $field: str name;
    $field: Option[uint8] month;  $field: Option[uint8] day;                  # fixed-date holidays
    $field: Option[DateOffset] offset;                                        # relative holidays (e.g. Monday of the third week of January)
    $field: Option[Timestamp] start_date;  $field: Option[Timestamp] end_date;
    $field: Observance observance;
    $fn:"dates"(const &Timestamp start, const &Timestamp end) -> Result[DatetimeIndex, DataFrameError];
}

$trait: AbstractHolidayCalendar {
    $fn:"rules"() -> $list[Holiday];
    $fn:"holidays"(const &Timestamp start, const &Timestamp end) -> Result[DatetimeIndex, DataFrameError];   # COMPUTE; cached per (start, end) in `$tier2_dram`
    $fn:"merge"(const &AbstractHolidayCalendar other, bool inplace <- false) -> Result[Self, DataFrameError];
}

$struct: USFederalHolidayCalendar { $fn:"new"() -> USFederalHolidayCalendar; }   # New Year's Day, MLK Jr. Day, Presidents Day, Memorial Day, Juneteenth (from 2021), Independence Day, Labor Day, Columbus Day, Veterans Day, Thanksgiving, Christmas (all with US federal observance rules)
```

## 15.7 I/O connectors: option structs, readers, writers and stores (`$std::dataframe::io`)

Every connector is **ASYNC**: reads return `$handle[Result[DataFrame, DataFrameIoError]]` (or an iterator-style `ChunkReader` when `chunksize` is given); writes return `$handle[Result[void, DataFrameIoError]]`. All timestamp columns normalise into `WallClockStamp64` (millisecond resolution; finer Arrow/Parquet units keep `sub_ms_ns` in a companion buffer so that a round-trip is lossless).

```vetra
$struct: CsvReadOptions {
    str sep <- ",";                  Option[str] delimiter <- None;        Option[$list[str]] names <- None;
    Option[int64] header <- Some(0); Option[$list[str]] index_col <- None; Option[$list[str]] usecols <- None;
    Option[$dict] dtype <- None;     Option[$dict] converters <- None;     Option[$list[str]] na_values <- None;
    bool keep_default_na <- true;    Option[$list[str]] parse_dates <- None; Option[str] date_format <- None;
    Option[usize] nrows <- None;     usize skiprows <- 0;                  Option[usize] skipfooter <- None;
    str encoding <- "utf-8";         str compression <- "infer";           str on_bad_lines <- "error";   # error | warn | skip
    Option[usize] chunksize <- None; bool low_memory <- true;              bool sanitize_formulas <- true;
    str quotechar <- "\"";           Option[str] escapechar <- None;       Option[str] comment <- None;
    str thousands <- "";             str decimal <- ".";                   bool skip_blank_lines <- true;
    Option[usize] max_field_bytes <- Some(16777216usize);                 Option[f64] max_compression_ratio <- Some(200.0);   # zip/gzip-bomb guard
}

$struct: JsonReadOptions { str orient <- "columns"; bool lines <- false; Option[$dict] dtype <- None; bool convert_dates <- true; Option[usize] chunksize <- None; Option[usize] nrows <- None; str encoding <- "utf-8"; usize max_depth <- 256usize; }
$struct: ExcelReadOptions { Option[SheetSelector] sheet_name <- Some(SheetSelector::Index(0)); Option[int64] header <- Some(0); Option[$list[str]] names <- None; Option[$list[str]] usecols <- None; Option[usize] nrows <- None; usize skiprows <- 0; Option[$dict] dtype <- None; Option[$list[str]] parse_dates <- None; bool data_only <- true; str engine <- "auto"; }   # engine: auto | xlsx | xls | xlsb | ods
$struct: ParquetReadOptions { Option[$list[str]] columns <- None; Option[$list[ColumnPredicate]] filters <- None; bool use_threads <- true; bool memory_map <- true; Option[usize] row_groups_per_batch <- None; str dtype_backend <- "numpy_nullable"; }
$struct: SqlReadOptions { Option[$list[str]] index_col <- None; Option[$list[str]] parse_dates <- None; Option[$dict] params <- None; Option[usize] chunksize <- None; str dtype_backend <- "numpy_nullable"; }
$struct: DfSerializeOptions { bool include_index <- true; str compression <- "zstd"; bool verify_schema <- true; }
$enum: SheetSelector { Index(usize), Name(str), All, Many($list[SheetSelector]) }

$trait: ChunkReader {                                       # `chunksize` / `iterator` result for read_csv / read_json / read_sql / read_parquet
    $fn:"next_chunk"() -> $handle[Result[Option[DataFrame], DataFrameIoError]];   # ASYNC; None at EOF
    $fn:"get_chunk"(usize rows) -> $handle[Result[DataFrame, DataFrameIoError]];
    $fn:"close"() -> void;                           # COMPUTE: releases the file/mmap/connection
}

# readers (ASYNC)
$fn:"read_csv"(str path_or_url, CsvReadOptions opts <- CsvReadOptions {}) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_csv_chunks"(str path_or_url, CsvReadOptions opts) -> Result[ChunkReader, DataFrameIoError];     # opts.chunksize must be Some(n)
$fn:"read_table"(str path_or_url, CsvReadOptions opts <- CsvReadOptions { sep: "\t" }) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_fwf"(str path_or_url, Option[$list[(usize, usize)]] colspecs, Option[$list[usize]] widths, CsvReadOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_json"(str path_or_url, JsonReadOptions opts <- JsonReadOptions {}) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"json_normalize"(const &JsonValue data, Option[$list[str]] record_path, Option[$list[str]] meta, str sep <- ".", Option[usize] max_level <- None) -> Result[DataFrame, DataFrameError];   # COMPUTE: flattens nested records
$fn:"read_excel"(str path_or_url, ExcelReadOptions opts <- ExcelReadOptions {}) -> $handle[Result[$dict, DataFrameIoError]];   # sheet name -> DataFrame (a single sheet is returned as a one-entry dict; use `read_excel_sheet` for DataFrame)
$fn:"read_excel_sheet"(str path_or_url, ExcelReadOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_parquet"(str path_or_url, Option[$list[str]] columns, ParquetReadOptions opts <- ParquetReadOptions {}) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_feather"(str path, Option[$list[str]] columns) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_orc"(str path, Option[$list[str]] columns) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_sql"(str sql_or_table, const &DbConnection con, SqlReadOptions opts <- SqlReadOptions {}) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_sql_query"(str sql, const &DbConnection con, SqlReadOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_sql_table"(str table, const &DbConnection con, Option[str] schema, SqlReadOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_hdf"(str path, Option[str] key, Option[str] where_clause, Option[$list[str]] columns) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_html"(str path_or_url_or_html, Option[str] match_pattern, Option[$dict] attrs, Option[int64] header) -> $handle[Result[$list[DataFrame], DataFrameIoError]];
$fn:"read_xml"(str path_or_url_or_xml, Option[str] xpath, Option[$dict] namespaces, XmlParserKind parser) -> $handle[Result[DataFrame, DataFrameIoError]];   # XXE / external entities disabled by default
$fn:"read_markdown"(str text_or_path) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_stata"(str path, bool convert_categoricals <- true, Option[usize] chunksize <- None) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_sas"(str path, Option[str] format, Option[usize] chunksize) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_spss"(str path, Option[$list[str]] usecols, bool convert_categoricals <- true) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_gbq"(str query, str project_id, Option[$dict] configuration) -> $handle[Result[DataFrame, DataFrameIoError]];
$fn:"read_clipboard"(Option[str] sep) -> $handle[Result[DataFrame, DataFrameIoError]];      # ERR_DFIO_CLIPBOARD_UNAVAILABLE without a display server / permission
$fn:"read_vdf"(str path, DfSerializeOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];    # Vetra safe binary frame
$fn:"read_pickle"(str path, DfSerializeOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]]; # schema-verified adapter; never executes code; foreign Python pickles are rejected with ERR_DFIO_UNTRUSTED_INPUT_REJECTED
```

```vetra
$cls: ($name <- "ExcelFile") {                               # pandas.ExcelFile: parse several sheets of one workbook without re-reading the container
    $static $method: "open"(str path_or_bytes, str engine <- "auto") -> $handle[Result[ExcelFile, DataFrameIoError]];
    $attr: sheet_names: $list[str];
    $method: "parse"(const &SheetSelector sheet, ExcelReadOptions opts) -> $handle[Result[DataFrame, DataFrameIoError]];
    $method: "close"() -> void;
}

$cls: ($name <- "ExcelWriter") {                             # backed by $std:$file:excel XlsxStreamWriter (constant memory) or Workbook (styles)
    $static $method: "create"(str path, str engine <- "xlsx", bool inline_strings <- true) -> $handle[Result[ExcelWriter, DataFrameIoError]];
    $method: "write_frame"(const &DataFrame df, str sheet_name, bool index, Option[const &Styler] styler) -> $handle[Result[void, DataFrameIoError]];
    $method: "close"() -> $handle[Result[void, DataFrameIoError]];                  # finalises central directory and the strict durability fence (fsync) before completing
}

$cls: ($name <- "HDFStore") {                                # PyTables-style queryable store over $std:$file:binaryfmt HDF5
    $static $method: "open"(str path, str mode <- "r") -> $handle[Result[HDFStore, DataFrameIoError]];
    $method: "put"(str key, const &DataFrame df, str format <- "fixed", Option[$list[str]] data_columns) -> $handle[Result[void, DataFrameIoError]];
    $method: "append"(str key, const &DataFrame df) -> $handle[Result[void, DataFrameIoError]];                    # table format only: ERR_DFIO_SCHEMA_MISMATCH on column/dtype drift
    $method: "get"(str key) -> $handle[Result[DataFrame, DataFrameIoError]];
    $method: "select"(str key, Option[str] where_clause, Option[$list[str]] columns, Option[usize] chunksize) -> $handle[Result[DataFrame, DataFrameIoError]];   # ERR_DFIO_HDF_KEY if the key is not table format
    $method: "keys"() -> $list[str];                           # COMPUTE
    $method: "remove"(str key) -> $handle[Result[void, DataFrameIoError]];
    $method: "close"() -> $handle[Result[void, DataFrameIoError]];
}
```

- **Writers** (methods of `DataFrame`/`Series` in Sections 4-5: `to_csv`, `to_json`, `to_parquet`, `to_feather`, `to_orc`, `to_excel`, `to_sql`, `to_hdf`, `to_html`, `to_xml`, `to_latex`, `to_markdown`, `to_stata`, `to_clipboard`, `to_pickle_safe`) are ASYNC when they touch storage, a network or the OS clipboard, and `COMPUTE` when they return a `String` (`path_or_buf` is `None`): the signature then shows the awaited type with `Option[String]`.
- **Streaming and memory**: CSV/JSONL/Parquet readers parse in `2^16`-row chunks on `$routine`s while the file is memory-mapped from `$tier5_storage`; the output Arrow buffers are allocated in `$tier2_dram` (or directly in `$tier1_vram` for `ParquetReadOptions.device <- gpu`).
- **Safety**: `max_compression_ratio` and `max_field_bytes` bound decompression bombs and pathological fields (`ERR_DFIO_ROW_LIMIT_EXCEEDED`); formula-injection sanitisation (`=`, `+`, `-`, `@` prefix) applies to CSV/Excel writers by default; XML/HTML parsers disable external entities and DTD loading; `read_pickle` is schema-verified (no object deserialisation).

---

# 16. LAZY EXECUTION: `LazyFrame`, `Expr` AND THE QUERY OPTIMIZER (`$std::dataframe::lazy`)

`LazyFrame` records a logical plan (a DAG of relational nodes) instead of executing eagerly; `collect()` optimises the plan and runs it on the `$tc` traffic controller. It is the equivalent of Polars `LazyFrame` / Arrow Acero `Declaration` / Spark `Dataset` and backs the `LazyPlanError` (`ERR_DF_LAZY_PLAN`) code of the error enum. Every entry point that touches storage is `ASYNC`; plan construction is `COMPUTE` (`O(1)` per node, no data touched).

```vetra
$enum: JoinKind : uint8 { Inner = 0, Left = 1, Right = 2, Full = 3, Cross = 4, Semi = 5, Anti = 6, AsOf = 7 }
$enum: ExecEngine : uint8 { InMemory = 0, Streaming = 1, Gpu = 2 }      # Streaming: out-of-core morsel-driven; Gpu: operators with $tier1_vram kernels, others fall back to InMemory

# Column expression. Built from `col`, `lit`, operators and namespaced functions; evaluated in vectorised fused kernels.
$cls: ($name <- "Expr") {
    $static $method: "col"(str name) -> Expr;                    # column reference; `col("*")` selects all, `col("^re$")` regex-selects
    $static $method: "lit"(const &ScalarValue v) -> Expr;
    $static $method: "when"(const &Expr predicate) -> WhenBuilder;      # when(p).then(a).when(q).then(b).otherwise(c)
    $method: "alias"(str name) -> Expr;
    $method: "cast"(DType dtype, bool strict <- true) -> Expr;          # strict: failing casts are an error at collect (ERR_DF_DTYPE_CAST); non-strict yields NA
    # arithmetic / comparison / boolean (operators are sugar for these methods)
    $method: "add"(const &Expr other) -> Expr;     $method: "sub"(const &Expr other) -> Expr;    $method: "mul"(const &Expr other) -> Expr;
    $method: "div"(const &Expr other) -> Expr;     $method: "floordiv"(const &Expr other) -> Expr; $method: "mod"(const &Expr other) -> Expr;
    $method: "pow"(const &Expr other) -> Expr;     $method: "neg"() -> Expr;                    $method: "abs"() -> Expr;
    $method: "eq"(const &Expr other) -> Expr;      $method: "ne"(const &Expr other) -> Expr;    $method: "lt"(const &Expr other) -> Expr;
    $method: "le"(const &Expr other) -> Expr;      $method: "gt"(const &Expr other) -> Expr;    $method: "ge"(const &Expr other) -> Expr;
    $method: "and_"(const &Expr other) -> Expr;    $method: "or_"(const &Expr other) -> Expr;   $method: "not_"() -> Expr;
    $method: "is_null"() -> Expr;  $method: "is_not_null"() -> Expr;  $method: "fill_null"(const &Expr value) -> Expr;  $method: "is_in"(const &Expr values) -> Expr;
    $method: "is_between"(const &Expr lo, const &Expr hi, ClosedSide closed) -> Expr;
    # aggregations (usable in select/agg/over)
    $method: "sum"() -> Expr;  $method: "mean"() -> Expr;  $method: "median"() -> Expr;  $method: "min"() -> Expr;  $method: "max"() -> Expr;
    $method: "std"(int32 ddof) -> Expr;  $method: "var"(int32 ddof) -> Expr;  $method: "count"() -> Expr;  $method: "n_unique"() -> Expr;
    $method: "first"() -> Expr;  $method: "last"() -> Expr;  $method: "quantile"(float64 q, QuantileInterp interpolation) -> Expr;
    $method: "cum_sum"() -> Expr;  $method: "cum_max"() -> Expr;  $method: "cum_min"() -> Expr;  $method: "cum_prod"() -> Expr;
    $method: "shift"(int64 n) -> Expr;  $method: "diff"(int64 n) -> Expr;  $method: "pct_change"(int64 n) -> Expr;  $method: "rank"(RankMethod method) -> Expr;
    # windows
    $method: "over"(const &$list[Expr] partition_by) -> Expr;                          # window function: partitioned evaluation without a self-join
    $method: "rolling_mean"(WindowSpec window, Option[usize] min_periods) -> Expr;    $method: "rolling_sum"(WindowSpec window, Option[usize] min_periods) -> Expr;
    $method: "rolling_std"(WindowSpec window, Option[usize] min_periods, int32 ddof) -> Expr;  $method: "ewm_mean"(float64 alpha, bool adjust) -> Expr;
    # namespaces: expr.str -> StringExprNs (same names as StringMethods), expr.dt -> DatetimeExprNs (same names as DatetimeProperties), expr.cat, expr.list, expr.struct_
    $attr: str: StringExprNs;  $attr: dt: DatetimeExprNs;  $attr: cat: CategoricalExprNs;  $attr: list: ListExprNs;  $attr: struct_: StructExprNs;
}

$cls: ($name <- "WhenBuilder") {
    $method: "then"(const &Expr value) -> WhenThenBuilder;
}
$cls: ($name <- "WhenThenBuilder") {
    $method: "when"(const &Expr predicate) -> WhenBuilder;
    $method: "otherwise"(const &Expr value) -> Expr;
}

$cls: ($name <- "LazyFrame") {
    # sources (plan nodes only; no I/O until collect). ASYNC-free: they validate paths and read schema footers lazily at plan time via `schema_async`.
    $static $method: "scan_csv"(str path_or_glob, CsvReadOptions opts) -> LazyFrame;
    $static $method: "scan_parquet"(str path_or_glob, ParquetReadOptions opts) -> LazyFrame;         # row-group / column pruning and predicate pushdown from the footer statistics
    $static $method: "scan_ipc"(str path_or_glob) -> LazyFrame;
    $static $method: "scan_ndjson"(str path_or_glob, JsonReadOptions opts) -> LazyFrame;
    $static $method: "from_frame"(const &DataFrame df) -> LazyFrame;
    $method: "schema_async"() -> $handle[Result[Schema, DataFrameIoError]];                            # ASYNC: resolves the schema without scanning (footer / first chunk)
    # transformations
    $method: "select"(const &$list[Expr] exprs) -> LazyFrame;
    $method: "with_columns"(const &$list[Expr] exprs) -> LazyFrame;
    $method: "drop"(const &$list[str] columns) -> LazyFrame;
    $method: "rename"(const &$dict mapping) -> LazyFrame;
    $method: "filter"(const &Expr predicate) -> LazyFrame;
    $method: "sort"(const &$list[Expr] by, const &$list[bool] descending, str nulls <- "last") -> LazyFrame;
    $method: "unique"(Option[const &$list[str]] subset, KeepDuplicates keep) -> LazyFrame;
    $method: "limit"(usize n) -> LazyFrame;    $method: "head"(usize n) -> LazyFrame;    $method: "tail"(usize n) -> LazyFrame;    $method: "slice"(int64 offset, usize length) -> LazyFrame;
    $method: "group_by"(const &$list[Expr] keys, bool maintain_order <- false) -> LazyGroupBy;
    $method: "group_by_dynamic"(str index_column, str every, Option[str] period, Option[str] offset, ClosedSide closed, const &$list[Expr] keys) -> LazyGroupBy;   # time-bucketed aggregation (resample equivalent)
    $method: "rolling"(str index_column, str period, str offset, ClosedSide closed, const &$list[Expr] keys) -> LazyGroupBy;
    $method: "join"(const &LazyFrame other, const &$list[Expr] left_on, const &$list[Expr] right_on, JoinKind how, (str, str) suffix, Option[str] validate) -> LazyFrame;
    $method: "join_asof"(const &LazyFrame other, str left_on, str right_on, Option[const &$list[str]] by, AsofDirection strategy, Option[str] tolerance) -> LazyFrame;
    $method: "unpivot"(Option[const &$list[str]] on, Option[const &$list[str]] index, str variable_name, str value_name) -> LazyFrame;   # melt
    $method: "pivot"(const &$list[str] on, const &$list[str] index, const &$list[str] values, const &AggSpec agg) -> LazyFrame;           # materialises the pivot column set eagerly at collect
    $method: "explode"(const &$list[str] columns) -> LazyFrame;
    $method: "cache"() -> LazyFrame;                                                                   # marks a shared subplan: evaluated once (CSE) and held in $tier2_dram
    $method: "map_batches"($fn(DataFrame) -> DataFrame func, bool streamable <- false) -> LazyFrame;   # opaque UDF barrier: disables pushdown across it
    # inspection
    $method: "explain"(bool optimized <- true) -> String;                                              # COMPUTE: textual plan (tree) incl. the pushdown annotations
    $method: "plan_cost"() -> PlanCost;                                                                # COMPUTE: estimated rows/bytes per node and peak $vmem per tier
    # execution
    $method: "collect"(ExecEngine engine <- ExecEngine::InMemory, Option[Deadline] deadline <- None) -> $handle[Result[DataFrame, DataFrameError]];   # ASYNC
    $method: "collect_into_arrow"() -> $handle[Result[RecordBatch, DataFrameError]];                                                                # ASYNC
    $method: "fetch"(usize n_rows) -> $handle[Result[DataFrame, DataFrameError]];                       # ASYNC: runs the plan on the first n_rows of each source (debugging; unoptimised aggregations are not exact)
    $method: "sink_parquet"(str path, ParquetWriteOptions opts) -> $handle[Result[void, DataFrameIoError]];   # ASYNC streaming sink: constant memory
    $method: "sink_csv"(str path, CsvWriteOptions opts) -> $handle[Result[void, DataFrameIoError]];
}

$cls: ($name <- "LazyGroupBy") {
    $method: "agg"(const &$list[Expr] aggs) -> LazyFrame;
    $method: "head"(usize n) -> LazyFrame;   $method: "tail"(usize n) -> LazyFrame;
    $method: "apply"($fn(DataFrame) -> DataFrame func, Schema output_schema) -> LazyFrame;   # per-group UDF (barrier)
}

$struct: PlanCost { u64 est_rows_out; u64 est_bytes_scanned; u64 peak_tier2_bytes; u64 peak_tier1_bytes; u64 spill_bytes; }
```

## 16.1 Optimizer passes (applied in this order; each is semantics-preserving)

| Pass | Effect | Disabled by |
| :--- | :--- | :--- |
| Type coercion & constant folding | resolves supertypes (`int32 + float64`), folds `lit` subtrees, simplifies `x * 1`, `x + 0`, `true AND p` | never |
| Predicate pushdown | moves `filter` below `select`/`with_columns` (when it does not reference new columns), `join` (per side), `group_by` (key-only predicates), and into scans (`scan_parquet` row-group statistics: min/max/null-count, Bloom filter, page index) | `map_batches`, `cache` boundary |
| Projection pushdown | reads only referenced columns (Parquet column chunks, CSV `usecols`) | `col("*")` at the sink |
| Slice pushdown | `limit/head/slice` stops scans early (row-group granularity) | `sort`, `group_by` above it |
| Common-subplan elimination (CSE) | identical subtrees (hash of the canonical plan) are computed once; `cache()` forces it | `ExecEngine::Streaming` (re-reads instead) |
| Join reordering / build-side choice | smaller estimated input becomes the hash build side; filters evaluated before joins | `validate` set to a cardinality hint |
| Expression fusion | consecutive element-wise expressions become one SIMD kernel without intermediate buffers | UDFs |
| Streaming conversion | operators with an out-of-core implementation (scan, filter, project, group-by with spill, hash join with Grace partitioning, sort with external merge) run morsel-driven when `engine == Streaming` | operators lacking a streaming form fall back to `InMemory` for that sub-plan (reported by `explain`) |

- **Errors**: an unknown column, an incompatible dtype in a join key, or a pushdown-illegal cycle is reported when the plan is *built* or at `collect` as `ERR_DF_LAZY_PLAN` (with the offending node id and a plan excerpt in the diagnostic cause chain); runtime failures use the normal `ERR_DF_*` / `ERR_DFIO_*` codes.
- **Determinism**: the optimiser never reorders floating-point reductions; `maintain_order <- true` pins group output order to first appearance; otherwise group order is unspecified (documented, to permit parallel hash tables).

```vetra
$fn:"example_lazy_pipeline"() -> Result[$void, DataFrameError] {
    $var: LazyFrame lf <- LazyFrame::scan_parquet("events/*.parquet", ParquetReadOptions {})
        .filter(&Expr::col("ts").ge(&Expr::lit(&Timestamp::from_ymd_hms(2024u16, 6u8, 1u8, 0u8, 0u8, 0u8, 0I64, Some("UTC")).into())))
        .with_columns(&[Expr::col("price").mul(&Expr::col("qty")).alias("notional")])
        .group_by(&[Expr::col("symbol")], false)
        .agg(&[
            Expr::col("notional").sum().alias("turnover"),
            Expr::col("price").mean().alias("avg_px"),
            Expr::col("qty").n_unique().alias("distinct_qty")
        ])
        .sort(&[Expr::col("turnover")], &[true], "last")
        .limit(20usize);
    $std::io::println("{}", lf.explain(true));                       # shows the filter and the 4 projected columns pushed into the Parquet scan
    $var: DataFrame top <- lf.collect(ExecEngine::Streaming, None).await?;
    $std::io::println("rows={}", top.shape.0);
    $ret Ok(());
}
```

---

# 17. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP, MIGRATION & TEST/BENCH GUIDANCE (`$std::dataframe`)

## 17.1 Error taxonomy (`DataFrameError`, `DataFrameIoError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DataFrameError` -> `@error_band("E8540..E8559")` (registered), `DataFrameIoError` -> `@error_band("E8580..E8599")` (claimed from the DB-family overflow block `E8500..E8599`, see `band-claims.txt`). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The former short names (`KeyError`, `IndexOutOfBounds`, ...) are kept as the "legacy name" column; signatures throughout this document that previously named `ValueError`, `KeyError`, `OutOfRange`, `AssertionError` now use `DataFrameError`, and `FileFormatError`/`SystemError` use `DataFrameIoError`.

```vetra
@error_band("E8540..E8559")
$enum: DataFrameError : uint16 {
    ERR_DF_KEY_NOT_FOUND            = 8540,   # legacy KeyError: missing column or index label
    ERR_DF_INDEX_OUT_OF_BOUNDS      = 8541,   # legacy IndexOutOfBounds: iloc / iat positional index >= len (or < -len)
    ERR_DF_SHAPE_MISMATCH           = 8542,   # legacy ShapeMismatch: column length mismatch or incompatible merge/concat shape
    ERR_DF_DTYPE_CAST               = 8543,   # legacy DTypeCastError: astype() overflow or unparseable string-to-numeric/timestamp (strict)
    ERR_DF_DUPLICATE_INDEX          = 8544,   # legacy DuplicateIndexError: reindex or verify_integrity failed on duplicate labels
    ERR_DF_LAZY_PLAN                = 8545,   # legacy LazyPlanError: optimizer rejected an invalid expression / missing column / illegal plan
    ERR_DF_VALUE                    = 8546,   # invalid argument value (bad `how`, negative `n`, unparsable alias, regex budget exceeded)
    ERR_DF_MERGE                    = 8547,   # merge/join precondition failed (validate=one_to_one, missing keys, unsorted merge_asof key)
    ERR_DF_PARSE                    = 8548,   # to_datetime / to_numeric / Timedelta::parse with errors="raise"
    ERR_DF_TZ                       = 8549,   # ambiguous or nonexistent local time, unknown zone, tz_iana outside 0..319|511
    ERR_DF_OUT_OF_BOUNDS_DATETIME   = 8550,   # timestamp not representable by WALL-CLOCK-STAMP (year > 16383, ms field overflow)
    ERR_DF_ASSERTION                = 8551,   # testing.assert_* mismatch (diagnostic names first differing label/value)
    ERR_DF_QUERY_SYNTAX             = 8552,   # query()/eval() parse error or undefined @variable / column
    ERR_DF_NOT_UNIQUE               = 8553,   # operation requires a unique index (get_loc scalar, reindex)
    ERR_DF_COW_VIOLATION            = 8554,   # in-place write through a read-only view / borrow-checker aliasing violation
    ERR_DF_RESOURCE_EXHAUSTED       = 8555,   # $vmem tiers exhausted and spilling is disabled
    ERR_DF_CANCELLED                = 8556,   # $handle cancelled
    ERR_DF_UNSUPPORTED              = 8557,   # operation not defined for the dtype (mean of string, rank of complex, ...)
    ERR_DF_FREQ_INVALID             = 8558,   # unknown offset alias (pre-2.2 "M"/"H"/"T"...), or non-fixed freq where a Tick is required
    ERR_DF_EMPTY_DATA               = 8559    # idxmax/idxmin of all-NA or empty data with skipna, or aggregation requiring non-empty input
}

@error_band("E8580..E8599")
$enum: DataFrameIoError : uint16 {
    ERR_DFIO_FILE_NOT_FOUND         = 8580,
    ERR_DFIO_PERMISSION_DENIED      = 8581,
    ERR_DFIO_PARSE                  = 8582,   # tokenizer / field-count / quoting error (pandas ParserError)
    ERR_DFIO_EMPTY_DATA             = 8583,   # no columns to parse (pandas EmptyDataError)
    ERR_DFIO_ENCODING               = 8584,   # invalid byte sequence for the declared encoding
    ERR_DFIO_SCHEMA_MISMATCH        = 8585,   # append/union with different columns or dtypes; Parquet schema evolution conflict
    ERR_DFIO_UNSUPPORTED_FORMAT     = 8586,   # unknown extension / engine / compression
    ERR_DFIO_COMPRESSION            = 8587,   # corrupt compressed stream
    ERR_DFIO_SQL                    = 8588,   # database error (wraps a DbErrorKind code in the cause chain)
    ERR_DFIO_EXCEL                  = 8589,   # spreadsheet error (wraps an ExcelError code)
    ERR_DFIO_HDF_KEY                = 8590,   # key missing, or `where` on a fixed-format key
    ERR_DFIO_CLIPBOARD_UNAVAILABLE  = 8591,
    ERR_DFIO_TIMEOUT                = 8592,   # remote read/write timed out
    ERR_DFIO_CANCELLED              = 8593,
    ERR_DFIO_WRITE_FAILED           = 8594,   # disk full / short write / fsync failure
    ERR_DFIO_UNTRUSTED_INPUT_REJECTED = 8595, # read_pickle foreign pickle, XML external entity, path traversal in an archive member
    ERR_DFIO_ROW_LIMIT_EXCEEDED     = 8596,   # max_field_bytes / max_compression_ratio / max rows exceeded
    ERR_DFIO_URL_FETCH              = 8597,   # HTTP status >= 400 or TLS failure
    ERR_DFIO_VALIDATION             = 8598,   # strict dtype coercion failed while reading
    ERR_DFIO_TRUNCATED              = 8599    # premature end of input
}

# `?` conversions (FromError rules): reader errors that surface through eager frame methods
$impl: FromError[DataFrameIoError] for DataFrameError { $fn:"from_err"(DataFrameIoError e) -> DataFrameError; }   # maps to ERR_DF_VALUE with the I/O code preserved in the cause chain
$impl: FromError[DataFrameError] for DataFrameIoError { $fn:"from_err"(DataFrameError e) -> DataFrameIoError; }   # maps to ERR_DFIO_VALIDATION
```

| pandas / Polars exception | Vetra code |
| :--- | :--- |
| `KeyError` (label / column) | `ERR_DF_KEY_NOT_FOUND` |
| `IndexError` (iloc) | `ERR_DF_INDEX_OUT_OF_BOUNDS` |
| `ValueError` (length mismatch / bad argument) | `ERR_DF_SHAPE_MISMATCH` / `ERR_DF_VALUE` |
| `TypeError` / `ArrowInvalid` (cast) | `ERR_DF_DTYPE_CAST` / `ERR_DF_UNSUPPORTED` |
| `pandas.errors.MergeError` | `ERR_DF_MERGE` |
| `OutOfBoundsDatetime` / `OutOfBoundsTimedelta` | `ERR_DF_OUT_OF_BOUNDS_DATETIME` |
| `AmbiguousTimeError` / `NonExistentTimeError` | `ERR_DF_TZ` |
| `SettingWithCopyError` / `ChainedAssignmentError` | impossible under CoW (`ERR_DF_COW_VIOLATION` only for read-only views) |
| `pandas.errors.ParserError` / `EmptyDataError` | `ERR_DFIO_PARSE` / `ERR_DFIO_EMPTY_DATA` |
| `UnicodeDecodeError` | `ERR_DFIO_ENCODING` |
| `polars.exceptions.ColumnNotFoundError` / `SchemaError` / `ComputeError` | `ERR_DF_LAZY_PLAN` / `ERR_DFIO_SCHEMA_MISMATCH` / `ERR_DF_VALUE` |
| `AssertionError` from `pandas.testing` | `ERR_DF_ASSERTION` |

## 17.2 Ownership, thread-safety & complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Execution class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `DataFrame` / `Series` | Columnar Arrow-aligned buffers in `$vmem.$tier2_dram` (or `$tier1_vram` for GPU) with Copy-on-Write reference counting (atomic refcount per column buffer) | `Send + Sync` (immutable views); mutating operations for `inplace` / `set_column`; concurrent readers never block | Column select O(1); `groupby` O(N) hash; `join` O(N + M) | `COMPUTE` (readers/writers `ASYNC`) | Zero-copy slice & Arrow C Data export |
| `Index` family | Immutable; lookup hash built lazily once (`OnceCell`, thread-safe) | `Send + Sync` | `get_loc` O(1) after O(n) build; `RangeIndex` O(1) memory | `COMPUTE` | Duplicates allowed, `is_unique` cached |
| `LazyFrame` / `Expr` | Owns logical query plan DAG (small, `$tier2_dram`); executes via predicate/projection pushdown on `collect()` | `Send + Sync`; plans are immutable values (each method returns a new plan) | Plan build O(1) per node; `collect()` parallelized across `$routine`s | `COMPUTE` (build) / `ASYNC` (collect) | Streams out-of-core datasets larger than RAM |
| `DataFrameGroupBy` / `SeriesGroupBy` | Holds group index (`Arr[int64]` row ids per group) + key hash table | `Send + Sync` for reads | build O(N); each agg O(N) | `COMPUTE` | Result index = group keys |
| `Rolling`/`Expanding`/`EWM`/`Resampler` | Borrow the source frame (no copy) + `O(w)` state | per-window object `&mut` during evaluation, not shared | O(N) (O(N log w) for quantile/median/rank) | `COMPUTE` | |
| `ExcelWriter` / `HDFStore` / `ChunkReader` | Own file handles / mmaps | mutating operations; single consumer | streaming | `ASYNC` | `close()` is mandatory-drop (the destructor closes without error reporting) |
| `IanaTzDatabase` | Immutable embedded TZDB compiled into binary | `Send + Sync` | O(1) zone lookup | `COMPUTE` | Powers Big-Endian `WALL-CLOCK-STAMP` `.dt` ops |

## 17.3 Edge cases & normative behaviors

| Case | Required Behavior |
| :--- | :--- |
| `NaN` vs `None`/`NA` vs `NaT` | IEEE `NaN != NaN` in arithmetic, but `groupby(dropna=true)` and `isna()` treat `NaN`, `None`, and `NaT` uniformly as missing |
| Chained indexing (`df[mask]["col"] = val`) | Copy-on-Write semantics guarantee predictable behavior (never mutates a temporary copy silently, never mutates the parent); use `df.loc.set(...)` to write to the parent |
| Empty `DataFrame` aggregation (`sum`, `mean`, `min`, `max`) | `sum` returns `0` (numeric); `mean`/`min`/`max` return `NA`/`NaN`; `idxmax` -> `ERR_DF_EMPTY_DATA` |
| `join` with duplicate join keys | Produces Cartesian product of matching rows (standard relational join); validate with `validate="one_to_one"` (`ERR_DF_MERGE`) |
| `merge_asof` with unsorted keys | `ERR_DF_MERGE` (never silently sorts) |
| Pre-2.2 frequency alias `"M"`, `"H"`, `"T"` | `ERR_DF_FREQ_INVALID` with replacement hint (`"ME"`, `"h"`, `"min"`) |
| Timestamp with year `> 16383` or sub-ms input | `ERR_DF_OUT_OF_BOUNDS_DATETIME` for the year; sub-millisecond digits are preserved in `sub_ms_ns` and survive Parquet/Arrow round-trips |
| `to_datetime(errors="raise")` on `"2024-02-30"` | `ERR_DF_PARSE`; `errors="coerce"` yields `NaT` |
| Local time in a DST gap / overlap | `ERR_DF_TZ` unless `nonexistent` / `ambiguous` (`"shift_forward"`, `"NaT"`, `"infer"`, bool mask) is supplied |
| Integer overflow in `cumsum`/`sum` of non-nullable ints | `ERR_DF_DTYPE_CAST` (checked); use `astype(Float64)` or a wider type |
| Reading CSV with `max_compression_ratio` exceeded | `ERR_DFIO_ROW_LIMIT_EXCEEDED` (decompression-bomb guard) |
| `read_pickle` of a foreign pickle | `ERR_DFIO_UNTRUSTED_INPUT_REJECTED` (no code execution, ever) |
| Cancelling `collect()` mid-scan | all scan tasks stop at the next row-group/chunk; partial results are discarded; `ERR_DF_CANCELLED` |
| Mutating a column that is shared by `k` views | exactly one copy of that single column is created (refcount decremented); other columns stay shared |

## 17.4 Cross-language equivalence map

| Concept | Vetra (`$std::dataframe`) | C++ (`Apache Arrow` / `DataFrame`) | Python (`pandas` / `polars`) | Rust (`polars` / `datafusion`) | Java (`Tablesaw` / `Spark Dataset`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Eager table | `DataFrame`, `Series` | `arrow::Table` | `pandas.DataFrame`, `polars.DataFrame` | `polars::prelude::DataFrame` | `tech.tablesaw.api.Table` |
| Lazy query DAG | `LazyFrame`, `Expr` | `acero::Declaration` | `polars.LazyFrame` | `polars::lazy::LazyFrame`, DataFusion `LogicalPlan` | `Dataset<Row>` (Catalyst) |
| GroupBy / Rolling | `groupby`, `rolling`, `ewm` | `acero` aggregate | `df.groupby`, `df.rolling` | `df.group_by` | `Table.summarize` |
| Index / MultiIndex | `Index`, `MultiIndex`, `IndexSlice` | N/A (columns only) | `pandas.Index`, `MultiIndex` | N/A (polars has no index) | N/A |
| Timestamps | `WallClockStamp64` (64-bit BE) | `arrow::TimestampType` | `datetime64[ns]` | `chrono::DateTime` | `java.time.Instant` |
| ML bridge | `SklearnDataFrameBridge` | N/A | `sklearn` (`set_output`) | `linfa` | `Smile DataFrame` |
| Interchange | `to_interchange` / `from_interchange` (Arrow C Data) | Arrow C Data Interface | `__dataframe__` protocol | `arrow2`/`arrow-rs` FFI | Arrow Java C Data |

## 17.5 Migration table (pandas / Polars -> Vetra)

| pandas / Polars | Vetra |
| :--- | :--- |
| `pd.read_csv("f.csv", usecols=["a"], dtype={"a": "Int64"})` | `read_csv("f.csv", CsvReadOptions { usecols: Some(["a"]), dtype: Some({"a": DType.NullableInt64}) }).await?` |
| `df.groupby("k").agg(total=("v", "sum"))` | `df.groupby(["k"], ...).agg({"total": NamedAgg { column: "v", aggfunc: "sum" }})` |
| `df.loc[df.x > 3, "y"]` | `df.loc.get(&mask, Some(["y"]))` or `df.query("x > 3")` |
| `df["new"] = df.a + df.b` | `df.eval("new = a + b", false)?` or `df.set_column("new", &sum)?` |
| `pd.merge(a, b, on="k", how="left")` | `merge(&a, &b, JoinHow.Left, Some(["k"]), ...)` / `a.merge_async(...)` |
| `s.str.contains("x", regex=False)` | `s.str.contains("x", true, false, None)` |
| `df.resample("1h").mean()` | `df.resample("1h", ...).mean()` |
| `pl.scan_parquet(p).filter(pl.col("a") > 1).collect()` | `LazyFrame::scan_parquet(p, ...).filter(&Expr::col("a").gt(&Expr::lit(&1))).collect(...).await?` |
| `df.to_parquet("o.parquet")` | `df.to_parquet("o.parquet", ...).await?` |
| `df.style.highlight_max()` | `df.style.highlight_max(None, "#d4f7dc", 0)` |
| `pd.DataFrame.__dataframe__()` | `df.to_interchange()` |

## 17.6 Test & benchmark guidance

```vetra
$test: "dataframe_cow_and_ml_bridge_smoke" {
    $var: DataFrame df <- DataFrame::new({ "x": [1.0, 2.0, 3.0], "y": [0I64, 1I64, 0I64] }, None, None, None, false);
    $var: MlFeatureTargetSplit split <- to_feature_matrix_target(&df, "y", false)?;
    assert_eq(split.feature_names_in.len(), 1usize);
}

$test: "dataframe_cow_detaches_only_written_column" {
    $var: DataFrame a <- DataFrame::new({ "p": [1.0, 2.0], "q": [3.0, 4.0] }, None, None, None, false);
    $var: DataFrame b <- a.copy(false);                                 # shares both columns (refcount 2)
    b.at.set(0I64, Some("p"), 9.0)?;                                     # detaches only column "p"
    assert_eq(a.at.get(0I64, Some("p"))?, 1.0);                          # parent unchanged
    assert_eq(a.get_column("q")?.buffer_refcount(), 2u32);              # column q is still shared; p was detached
}

$test: "dataframe_errors_are_registered_codes" {
    $var: DataFrame df <- DataFrame::new({ "a": [1, 2] }, None, None, None, false);
    assert_eq(df.get_column("zz").unwrap_err(), DataFrameError::ERR_DF_KEY_NOT_FOUND);
    assert_eq(df.query("a >", false).unwrap_err(), DataFrameError::ERR_DF_QUERY_SYNTAX);
    assert_eq(try_date_range(Some(Timestamp::from_ymd_hms(2024u16, 1u8, 1u8, 0u8, 0u8, 0u8, 0I64, None)), None, Some(3usize), Some("M"), None, false, None, "both", TimeUnit.Milli).unwrap_err(), DataFrameError::ERR_DF_FREQ_INVALID);
}

$test: "dataframe_deterministic_float_sum_across_worker_counts" {
    $var: Series s <- Series::from_vec(&[1.0e16, 1.0, -1.0e16, 1.0, 0.5, 0.25], None, None);
    set_option("compute.num_workers", OptionValue::Int(1))?;
    $var: ScalarValue a <- s.sum(true, 0usize);
    set_option("compute.num_workers", OptionValue::Int(8))?;
    $var: ScalarValue b <- s.sum(true, 0usize);
    assert_eq(a, b);                                                      # fixed reduction tree
}

$test: "dataframe_groupby_sum_exact" {
    $var: DataFrame df <- DataFrame::new({ "k": [1I64, 2I64, 1I64, 2I64], "v": [10.0, 20.0, 30.0, 40.0] }, None, None, None, false);
    $var: DataFrame g <- df.groupby(["k"], 0u8, None, true, true, false, true).sum(false, 0usize);
    assert_eq(g.shape, (2usize, 1usize));
    assert_eq(g.at.get(1I64, Some("v"))?, 40.0);
    assert_eq(g.at.get(2I64, Some("v"))?, 60.0);
}

$bench: "dataframe_groupby_sum_1m_rows" {
    $var: Vec[int64] ks <- Vec::with_capacity(1_000_000usize);
    $var: Vec[float64] vs <- Vec::with_capacity(1_000_000usize);
    for i from 0 to 1000000 { ks.push((i % 1000) as int64); vs.push(i as float64); }          # 1 M rows, 1000 groups
    $var: DataFrame df <- DataFrame::new({ "k": ks, "v": vs }, None, None, None, false);
    $var: DataFrame _ <- df.groupby_agg_async(&["k"], &{ "v": "sum" }).await?;
}

$bench: "dataframe_lazy_parquet_pushdown" {
    $var: DataFrame top <- LazyFrame::scan_parquet("bench/events.parquet", ParquetReadOptions {})
        .filter(&Expr::col("a").gt(&Expr::lit(&100I64.into())))
        .select(&[Expr::col("a"), Expr::col("b")])
        .collect(ExecEngine::Streaming, None).await?;
}
```

- **Round-trip tests** (`$test`): every connector pair (`to_csv`/`read_csv`, `to_parquet`/`read_parquet`, `to_excel`/`read_excel`, `to_json`/`read_json`, `to_hdf`/`read_hdf`, `to_sql`/`read_sql`) must reproduce an index, a nullable-int column with `NA`, a `DatetimeTZ` column (both a Global and a Local zone) and a `Categorical` column bit-for-bit; the `WALL-CLOCK-STAMP` word and the `sub_ms_ns` companion survive each round-trip.
- **Property tests**: `merge(a, b, how=Inner)` row multiset equals the nested-loop reference; `groupby(...).sum()` equals a sequential fold with the fixed reduction tree; `rolling(w).mean()` equals the naive `O(N w)` mean within `1 ulp` per window.
- **Fuzzing** (`$fuzz`): readers (`read_csv`, `read_json`, `read_excel`, `read_parquet`) are fuzzed with structure-aware mutations; they must return `ERR_DFIO_*` and never abort the process.


## Additional source libraries: dataframes (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `vaex` | out of core dataframes with lazy expressions | dataframe module lazy frame and memory mapped columns |
| `modin` | pandas api on parallel engines | dataframe module with the parallel executor |
| `ibis` | portable dataframe expressions compiled to engines | dataframe expression layer; engines through the db modules |
| `narwhals` | compatibility layer over dataframe libraries | one dataframe trait in the dataframe module covers it |
| `fugue` | runs the same code on several engines | dataframe module with the distributed workers module |
| `koalas` | pandas api on a cluster engine (now merged elsewhere) | dataframe module with the workers module |
| `awkward` | jagged arrays | ragged array containers of the tensor and container docs |
