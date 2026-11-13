# STANDARD DATAFRAME, SERIES & TABULAR ANALYTICS LIBRARY ($std::dataframe / $std::pandas)

- **NOTE**: This specification defines the complete, exhaustive **Standard DataFrame, Series & Tabular Analytics Library** (`$std::dataframe`, aliased as `$std::pandas`, `$default` scope), providing full class and functional parity with Python **Pandas** (`Series`, `DataFrame`, full `Index` hierarchy, Nullable/Arrow/Extension DTypes, `NA`/`NaN`/`NaT` three-valued logic, `loc`/`iloc`/`at`/`iat`/`IndexSlice`, `.str`/`.dt`/`.cat`/`.sparse` accessors, `GroupBy`, `Rolling`/`Expanding`/`EWM` windows, `Resampler`, `DateOffset`s & Holiday Calendars, `merge`/`concat`/`pivot`/`melt`/`cut`/`qcut`, full I/O connectors, `Styler`, `PlotAccessor`, global options, testing assertions, and extension APIs) engineered natively atop Vetra's `$vmem` zero-copy columnar buffers, default **Copy-on-Write (`CoW`)**, `$std::simd` vectorization, `$borrow_checker`, `$std::routines` / `$tc` parallel execution, and `$std::$file:*` codecs. All timestamp datatypes (`Timestamp`, `Datetime64`, `DatetimeTZ`, `WallClockStamp`, `DatetimeIndex`, `DatetimeProperties`) strictly enforce the canonical **64-bit Big-Endian `WALL-CLOCK-STAMP`** binary layout paired with the **Global (`0`) / Local (`1`) ~320-zone IANA (`TZ-IANA`) registry**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and replaced with `$xxx` identifiers.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

## 1. Sub-Namespace Layout & `$vmem` Affinity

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

## 2. `$default` Prelude Ingestion & Copy-on-Write (`CoW`) Invariant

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

## 1. Missing Sentinels & Three-Valued Kleene Logic

| Sentinel | Applicable DTypes | Comparison / Boolean Behavior | Notes |
| :--- | :--- | :--- | :--- |
| **`NA`** | Nullable `Int*`/`UInt*`, `Float*`, `BooleanDtype`, `StringDtype`, `ArrowDtype` | **Three-valued Kleene logic**: `NA & false == false`, `NA \| true == true`, `NA & true == NA`, `NA == NA -> NA` | Checked via `isna()`/`notna()`, never `==` |
| **`NaN`** | IEEE-754 `float32`, `float64`, `Float32Dtype`, `Float64Dtype` | `NaN != NaN` under IEEE-754; coerced cleanly by `isna()`, `fillna()`, `skipna: true` | Hardware FPU/SIMD mask support |
| **`NaT`** | `Timestamp`, `Timedelta`, `Period`, `DatetimeIndex`, `TimedeltaIndex`, `PeriodIndex` | Timestamp types use Big-Endian `NAT_WALLCLOCK_BE` (`0xFFFF_FFFF_FFFF_FFFF`, invalid calendar `MM=15, ss=63, ms=1023, tz_iana=511`); `Timedelta`/`Period` use `int64::MIN` (`-9223372036854775808`) | Zero extra validity bitmap overhead for primitive temporal columns |

## 2. Complete DType System & Domain Scalars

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
    $fn:"from_wallclock_be"(uint64 raw_be, Option[TimeUnit] unit, uint32 sub_ms_ns) -> Result[Timestamp, ValueError];
    $fn:"to_wallclock_be"(&self) -> uint64;
    $fn:"parse"(str iso_or_fmt, Option[str] format, Option[str] tz) -> Result[Timestamp, ValueError];
    $fn:"from_ymd_hms"(uint16 y, uint8 m, uint8 d, uint8 hh, uint8 mm, uint8 ss, int64 ns, Option[str] tz) -> Timestamp;
    $fn:"tz_localize"(&self, Option[str] tz, str ambiguous, str nonexistent) -> Result[Timestamp, ValueError];
    $fn:"tz_convert"(&self, Option[str] tz) -> Result[Timestamp, ValueError];
    $fn:"tz_scope"(&self) -> TzScope;
    $fn:"tz_iana"(&self) -> uint16;
    $fn:"is_dst"(&self) -> bool;
    $fn:"is_leap_second"(&self) -> bool;
    $fn:"is_leap_year"(&self) -> bool;
    $fn:"is_time_slew"(&self) -> bool;
    $fn:"am_pm"(&self) -> uint8;         # 0 = AM, 1 = PM
    $fn:"millisecond"(&self) -> uint16;  # 0..999 (10-bit ms field)
    $fn:"normalize"(&self) -> Timestamp;
    $fn:"round"(&self, str freq) -> Timestamp;
    $fn:"floor"(&self, str freq) -> Timestamp;
    $fn:"ceil"(&self, str freq) -> Timestamp;
    $fn:"to_period"(&self, str freq) -> Period;
    $fn:"to_julian_date"(&self) -> float64;
    $fn:"day_name"(&self) -> str;
    $fn:"month_name"(&self) -> str;
    $fn:"strftime"(&self, str fmt) -> String;
    $fn:"isocalendar"(&self) -> (int32, uint8, uint8);
    $fn:"as_unit"(&self, TimeUnit new_unit) -> Timestamp;
}

$struct: Timedelta {
    $field: int64 value;
    $field: TimeUnit unit;

    $fn:"from_components"(int64 days, int64 hours, int64 minutes, int64 seconds, int64 millis, int64 micros, int64 nanos) -> Timedelta;
    $fn:"parse"(str text) -> Result[Timedelta, ValueError];
    $fn:"total_seconds"(&self) -> float64;
    $fn:"components"(&self) -> (int64, int64, int64, int64, int64, int64, int64);
    $fn:"round"(&self, str freq) -> Timedelta;
    $fn:"floor"(&self, str freq) -> Timedelta;
    $fn:"ceil"(&self, str freq) -> Timedelta;
    $fn:"isoformat"(&self) -> String;
    $fn:"as_unit"(&self, TimeUnit new_unit) -> Timedelta;
}

$struct: Period {
    $field: int64 ordinal;
    $field: str freq;

    $fn:"now"(str freq) -> Period;
    $fn:"parse"(str text, str freq) -> Result[Period, ValueError];
    $fn:"asfreq"(&self, str freq, str how) -> Period;
    $fn:"to_timestamp"(&self, Option[str] freq, str how) -> Timestamp;
    $fn:"start_time"(&self) -> Timestamp;
    $fn:"end_time"(&self) -> Timestamp;
    $fn:"strftime"(&self, str fmt) -> String;
}

$struct: Interval[T] {
    $field: T left;
    $field: T right;
    $field: ClosedSide closed;

    $fn:"contains"(&self, T point) -> bool;
    $fn:"overlaps"(&self, const &Interval[T] other) -> bool;
    $fn:"mid"(&self) -> float64;
    $fn:"length"(&self) -> T;
    $fn:"is_empty"(&self) -> bool;
}

$cls: ($name <- "Categorical") {
    $attr: categories: Index;
    $attr: codes: Arr[int32];
    $attr: ordered: bool;

    $static $method: "from_codes"(const &[int32] codes, Index categories, bool ordered) -> Result[Categorical, ValueError];
    $method: "add_categories"(const &[ScalarValue] new_cats) -> Categorical;
    $method: "remove_categories"(const &[ScalarValue] removals) -> Categorical;
    $method: "remove_unused_categories"() -> Categorical;
    $method: "reorder_categories"(const &[ScalarValue] new_cats, bool ordered) -> Result[Categorical, ValueError];
    $method: "rename_categories"(const &[ScalarValue] new_names) -> Result[Categorical, ValueError];
    $method: "set_categories"(const &[ScalarValue] new_cats, bool ordered) -> Categorical;
    $method: "as_ordered"() -> Categorical;
    $method: "as_unordered"() -> Categorical;
}

# Custom Extension Type & Array Traits
$trait: ExtensionDtype {
    $fn:"type_name"(&self) -> str;
    $fn:"na_value"(&self) -> ScalarValue;
    $fn:"construct_array_type"(&self) -> str;
    $fn:"construct_from_string"(str s) -> Result[Self, ValueError];
}

$trait: ExtensionArray {
    $fn:"dtype"(&self) -> &dyn ExtensionDtype;
    $fn:"len"(&self) -> usize;
    $fn:"isna"(&self) -> Arr[bool];
    $fn:"take"(&self, const &[int64] indices, bool allow_fill, ScalarValue fill_value) -> Self;
    $fn:"copy"(&self) -> Self;
    $fn:"concat_same_type"(const &[&Self] to_concat) -> Self;
    $fn:"fillna"(&self, ScalarValue value) -> Self;
    $fn:"dropna"(&self) -> Self;
    $fn:"unique"(&self) -> Self;
    $fn:"factorize"(&self, bool use_na_sentinel) -> (Arr[int64], Self);
}
```

## 3. Mandatory 64-Bit Big-Endian `WALL-CLOCK-STAMP` Format & Scoped IANA Timezone Registry (`~320` Zones)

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
    $fn:"resolve"(str name_or_alias) -> Result[IanaZoneEntry, ValueError];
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
    ) -> Result[WallClockStamp64, ValueError];
    $static $method: "from_u64_be"(uint64 raw_be) -> Result[WallClockStamp64, ValueError];
    $static $method: "from_be_bytes"(const &[8]uint8 bytes) -> Result[WallClockStamp64, ValueError];
    $static $method: "from_epoch_ms"(int64 epoch_ms, Option[str] tz, bool time_slew) -> Result[WallClockStamp64, ValueError];
    $static $method: "nat"() -> WallClockStamp64;  # Returns NAT_WALLCLOCK_BE (0xFFFF_FFFF_FFFF_FFFF)

    $method: "to_u64_be"(&self) -> uint64;
    $method: "to_be_bytes"(&self) -> [8]uint8;
    $method: "to_epoch_ms"(&self) -> Result[int64, ValueError];
    $method: "is_nat"(&self) -> bool;
    $method: "validate"(&self) -> Result[void, ValueError];

    # Individual Bit-Field Extractors (Big-Endian bit positions 63..0)
    $method: "dst"(&self) -> bool;               # bit 63
    $method: "leap_second"(&self) -> bool;       # bit 62
    $method: "leap_year_check"(&self) -> bool;   # bit 61
    $method: "time_slew"(&self) -> bool;         # bit 60
    $method: "am_pm"(&self) -> uint8;            # bit 59 (0=AM, 1=PM)
    $method: "tz_scope"(&self) -> TzScope;       # bit 58 (0=GLOBAL, 1=LOCAL)
    $method: "tz_iana"(&self) -> uint16;         # bits 57..49 (0..511)
    $method: "year"(&self) -> uint16;            # bits 48..35 (0..16383)
    $method: "month"(&self) -> uint8;            # bits 34..31 (1..12)
    $method: "day"(&self) -> uint8;              # bits 30..26 (1..31)
    $method: "hour24"(&self) -> uint8;           # (am_pm * 12) + hh_bits -> 0..23
    $method: "hour12"(&self) -> uint8;           # 1..12 UI representation
    $method: "minute"(&self) -> uint8;           # bits 21..16 (0..59)
    $method: "second"(&self) -> uint8;           # bits 15..10 (0..59 / 60 leap)
    $method: "millisecond"(&self) -> uint16;     # bits 9..0 (0..999)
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
    $method: "get_loc"(ScalarValue key) -> Result[IndexLocResult, KeyError]; # Int | Slice | BoolMask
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
    $method: "astype"(DType new_dtype) -> Result[Index, ValueError];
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
    $method: "reorder_categories"(const &[ScalarValue] cats, bool ordered) -> Result[CategoricalIndex, ValueError];
    $method: "rename_categories"(const &[ScalarValue] names) -> Result[CategoricalIndex, ValueError];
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
    $method: "tz_localize"(Option[str] tz, str ambiguous, str nonexistent) -> Result[DatetimeIndex, ValueError];
    $method: "tz_convert"(Option[str] tz) -> Result[DatetimeIndex, ValueError];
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
    $method: "astype"(DType dtype, bool copy) -> Result[Series, ValueError];
    $method: "convert_dtypes"(bool infer_objects, bool convert_string, bool convert_integer, bool convert_boolean, bool convert_floating) -> Series;
    $method: "infer_objects"() -> Series;
    $method: "copy"(bool deep) -> Series;
    $method: "to_numpy"(Option[DType] dtype, bool copy) -> Arr[uint8];
    $method: "to_linalg_vec"[T]() -> Result[$std::linalg::Vec[T], ValueError];
    $method: "to_list"() -> Vec[ScalarValue];
    $method: "to_dict"() -> $dict;
    $method: "to_frame"(Option[str] name) -> DataFrame;
    $method: "memory_usage"(bool index, bool deep) -> usize;

    # Indexing & Iteration
    $method: "get"(ScalarValue key, ScalarValue default_val) -> ScalarValue;
    $method: "keys"() -> Index;
    $method: "items"() -> Vec[(ScalarValue, ScalarValue)];
    $method: "pop"(ScalarValue item) -> Result[ScalarValue, KeyError];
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
    $method: "update"(mut &self, const &Series other) -> void;
    $method: "repeat"(usize repeats) -> Series;
    $method: "squeeze"() -> ScalarOrSeries;
    $method: "asof"(const &Index where_idx, Option[str] subset) -> SeriesOrScalar;
    $method: "shift"(int64 periods, Option[str] freq, Option[ScalarValue] fill_value) -> Series;
    $method: "first_valid_index"() -> Option[ScalarValue];
    $method: "last_valid_index"() -> Option[ScalarValue];
    $method: "resample"(str rule, ClosedSide closed, str label, Option[str] origin, Option[Timedelta] offset) -> Resampler;
    $method: "tz_convert"(Option[str] tz, bool copy) -> Result[Series, ValueError];
    $method: "tz_localize"(Option[str] tz, str ambiguous, str nonexistent, bool copy) -> Result[Series, ValueError];
    $method: "at_time"(str time, bool asof) -> Series;
    $method: "between_time"(str start_time, str end_time, bool inclusive) -> Series;
    $method: "to_period"(Option[str] freq) -> Series;
    $method: "to_timestamp"(Option[str] freq, str how) -> Series;
    # Serialization shortcuts
    $method: "to_csv"(Option[str] path_or_buf, str sep, bool header, bool index) -> Result[Option[String], FileFormatError];
    $method: "to_json"(Option[str] path_or_buf, str orient) -> Result[Option[String], FileFormatError];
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
    $method: "astype"(const &DtypeMap dtype, bool copy) -> Result[DataFrame, ValueError];
    $method: "convert_dtypes"(bool infer_objects, bool convert_string, bool convert_integer, bool convert_boolean, bool convert_floating) -> DataFrame;
    $method: "infer_objects"() -> DataFrame;
    $method: "copy"(bool deep) -> DataFrame;
    $method: "set_flags"(bool allows_duplicate_labels) -> DataFrame;
    $method: "memory_usage"(bool index, bool deep) -> Series;
    $method: "to_arrow"() -> RecordBatch;
    $method: "to_mat"[T]() -> Result[$std::linalg::Mat[T], ValueError];
    $method: "to_tensor"[T]() -> Result[$std::linalg::Tensor[T], ValueError];
    $method: "to_numpy"(Option[DType] dtype, bool copy) -> Arr[uint8];
    $method: "to_dict"(str orient, bool into_ordered) -> $dict;
    $method: "to_records"(bool index, Option[Vec[str]] column_dtypes) -> Vec[$dict];

    # Indexing, Iteration & Expression Engine
    $method: "head"(int64 n) -> DataFrame;
    $method: "tail"(int64 n) -> DataFrame;
    $method: "insert"(mut &self, usize loc, str column, const &SeriesOrVec value, bool allow_duplicates) -> Result[void, ValueError];
    $method: "isetitem"(mut &self, usize loc, const &SeriesOrVec value) -> void;
    $method: "keys"() -> Index;
    $method: "items"() -> Vec[(ScalarValue, Series)];
    $method: "iterrows"() -> Vec[(ScalarValue, Series)];
    $method: "itertuples"(bool index, Option[str] name) -> Vec[RowTuple];
    $method: "pop"(str item) -> Result[Series, KeyError];
    $method: "xs"(ScalarValue key, uint8 axis, LevelKey level, bool drop_level) -> SeriesOrFrame;
    $method: "get"(str key, Option[Series] default_val) -> Option[Series];
    $method: "isin"(const &IsinSpec values) -> DataFrame;
    $method: "where"(const &DataFrame cond, const &OtherSpec other) -> DataFrame;
    $method: "mask"(const &DataFrame cond, const &OtherSpec other) -> DataFrame;
    $method: "query"(str expr, bool inplace) -> Result[DataFrame, ValueError];
    $method: "eval"(str expr, bool inplace) -> Result[SeriesOrFrame, ValueError];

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
    $method: "join"(const &DataFrame other, Option[str] on, JoinHow how, str lsuffix, str rsuffix, bool sort) -> DataFrame;
    $method: "merge"(const &DataFrame right, JoinHow how, Option[const &[str]] on, Option[const &[str]] left_on, Option[const &[str]] right_on, bool left_index, bool right_index, bool sort, (str, str) suffixes, Option[str] validate) -> DataFrame;
    $method: "update"(mut &self, const &DataFrame other, bool overwrite, Option[const &DataFrame] filter_func, str errors) -> void;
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
    $method: "tz_convert"(Option[str] tz, uint8 axis) -> Result[DataFrame, ValueError];
    $method: "tz_localize"(Option[str] tz, uint8 axis, str ambiguous, str nonexistent) -> Result[DataFrame, ValueError];

    # Serialization Outputs (delegating cleanly to $std::dataframe::io & $std::$file:*)
    $method: "to_csv"(Option[str] path_or_buf, str sep, bool index, bool header) -> Result[Option[String], FileFormatError];
    $method: "to_parquet"(str path, ParquetCompression compression, bool index) -> Result[void, FileFormatError];
    $method: "to_feather"(str path) -> Result[void, FileFormatError];
    $method: "to_orc"(str path) -> Result[void, FileFormatError];
    $method: "to_excel"(str excel_writer, str sheet_name, bool index) -> Result[void, FileFormatError];
    $method: "to_json"(Option[str] path_or_buf, str orient, bool lines) -> Result[Option[String], FileFormatError];
    $method: "to_sql"(str name, str con, str if_exists, bool index) -> Result[usize, SystemError];
    $method: "to_hdf"(str path_or_buf, str key, str mode) -> Result[void, FileFormatError];
    $method: "to_html"(Option[str] buf, bool index, bool escape) -> Option[String];
    $method: "to_xml"(Option[str] path_or_buffer, str root_name, str row_name) -> Result[Option[String], FileFormatError];
    $method: "to_latex"(Option[str] buf, bool index) -> Option[String];
    $method: "to_markdown"(Option[str] buf, bool index) -> Option[String];
    $method: "to_string"(Option[usize] max_rows, Option[usize] max_cols) -> String;
    $method: "to_stata"(str path, bool write_index) -> Result[void, FileFormatError];
    $method: "to_clipboard"(bool excel, str sep) -> Result[void, SystemError];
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
    $method: "get"(const &RowSelector rows, Option[const &ColSelector] cols) -> Result[ScalarOrSeriesOrFrame, KeyError];
    $method: "set"(mut &self, const &RowSelector rows, Option[const &ColSelector] cols, const &AssignValue val) -> Result[void, KeyError];
}

$cls: ($name <- "IlocIndexer") {
    $method: "get"(const &PosSelector rows, Option[const &PosSelector] cols) -> Result[ScalarOrSeriesOrFrame, OutOfRange];
    $method: "set"(mut &self, const &PosSelector rows, Option[const &PosSelector] cols, const &AssignValue val) -> Result[void, OutOfRange];
}

$cls: ($name <- "AtIndexer") {
    $method: "get"(ScalarValue row_label, Option[ScalarValue] col_label) -> Result[ScalarValue, KeyError];
    $method: "set"(mut &self, ScalarValue row_label, Option[ScalarValue] col_label, ScalarValue val) -> Result[void, KeyError];
}

$cls: ($name <- "IatIndexer") {
    $method: "get"(int64 row_pos, Option[int64] col_pos) -> Result[ScalarValue, OutOfRange];
    $method: "set"(mut &self, int64 row_pos, Option[int64] col_pos, ScalarValue val) -> Result[void, OutOfRange];
}
```

- **`eval()` & `query()` Compiled SIMD AST**: Parses arithmetic (`+`, `-`, `*`, `/`, `**`, `//`, `%`), boolean (`&`, `|`, `~`, `and`, `or`, `not`), membership (`in`, `not in`), local `@var` bindings, and chained comparisons (`10 <= col <= 50`) into fused `$std::simd` column kernels without allocating intermediate `Series`.

---

# 7. DOMAIN ACCESSORS: `.str`, `.dt`, `.cat`, `.sparse` (`$std::dataframe::accessors`)

## 1. `StringMethods` (`Series.str`) — SIMD UTF-8 & `$std::regex` Engine
All `.str` methods automatically propagate `NA` without raising null-dereference exceptions:
- **Case & Normalization**: `lower`, `upper`, `title`, `capitalize`, `swapcase`, `casefold`, `normalize` (`NFC`/`NFKC`/`NFD`/`NFKD`).
- **Padding, Stripping & Trimming**: `strip`, `lstrip`, `rstrip`, `removeprefix`, `removesuffix`, `pad`, `center`, `ljust`, `rjust`, `zfill`, `wrap`.
- **Splitting, Slicing & Concatenation**: `len`, `slice`, `slice_replace`, `cat`, `split`, `rsplit`, `partition`, `rpartition`, `get`, `join`, `repeat`, `translate`.
- **Pattern Matching & Extraction (`$std::regex`)**: `contains`, `match`, `fullmatch`, `startswith`, `endswith`, `find`, `rfind`, `index`, `rindex`, `count`, `replace`, `extract` (captures to `DataFrame`), `extractall` (`MultiIndex` `DataFrame`), `findall`, `get_dummies`.
- **Character Predicates & Encoding**: `isalnum`, `isalpha`, `isdigit`, `isspace`, `islower`, `isupper`, `istitle`, `isnumeric`, `isdecimal`, `encode`, `decode`.

## 2. `DatetimeProperties` (`Series.dt`), `CategoricalAccessor` (`Series.cat`), `SparseAccessor` (`Series.sparse`)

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

## 1. Split-Apply-Combine (`DataFrameGroupBy` / `SeriesGroupBy` / `NamedAgg` / `Grouper`)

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

## 2. Windowing (`Rolling`, `Expanding`, `ExponentialMovingWindow`, `BaseIndexer`) & `Resampler`

```vetra
$trait: BaseIndexer {
    $fn:"get_window_bounds"(&self, usize num_values, Option[usize] min_periods, Option[bool] center, Option[ClosedSide] closed, Option[usize] step) -> (Arr[int64], Arr[int64]);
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

## 1. General Top-Level Functions (`$std::dataframe::ops` — `pd.*`)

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

## 2. Date Offsets & Holiday Calendars (`$std::dataframe::tseries`)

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
    $method: "to_excel"(str excel_writer, str sheet_name) -> Result[void, FileFormatError];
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
$fn:"set_option"(str pat, OptionValue val) -> Result[void, ValueError];
$fn:"reset_option"(str pat) -> void;
$fn:"describe_option"(str pat, bool print_desc) -> String;
$fn:"option_context"(const &[(str, OptionValue)] pairs, $fn() -> void body) -> void;
# Key options: "display.max_rows", "display.max_columns", "display.precision",
# "mode.copy_on_write" (true), "compute.use_simd" (true), "compute.num_workers", "io.parquet.engine"

# 4. Testing Assertions ($std::dataframe::testing)
$fn:"assert_frame_equal"(const &DataFrame left, const &DataFrame right, bool check_dtype, bool check_index_type, bool check_exact, float64 rtol, float64 atol, bool check_like) -> Result[void, AssertionError];
$fn:"assert_series_equal"(const &Series left, const &Series right, bool check_dtype, bool check_names, bool check_exact, float64 rtol, float64 atol) -> Result[void, AssertionError];
$fn:"assert_index_equal"(const &Index left, const &Index right, bool exact, bool check_names, bool check_exact, float64 rtol, float64 atol) -> Result[void, AssertionError];
$fn:"assert_extension_array_equal"(const &dyn ExtensionArray left, const &dyn ExtensionArray right, bool check_dtype, bool check_exact) -> Result[void, AssertionError];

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

## 1. Attachable `$@` Decorators & `$pl` Vectorized ETL Pipeline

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

## 2. Formal State Machines (`$stmac` with Individual `$struct: $state_*`)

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

## 3. Complete Export Declarations (`$export`)

```vetra
$export: {
    $enum: {
        TimeUnit, TzScope, ClosedSide, MissingKind, JoinHow, DropnaHow, FillMethod, InterpMethod,
        RankMethod, KeepDuplicates, QuantileInterp, AsofDirection, DType
    };
    $const: { NA, NAT_RAW_I64, NAT_WALLCLOCK_BE, TZ_IANA_NAIVE, IANA_TZ_COUNT };
    $trait: { ExtensionDtype, ExtensionArray, BaseIndexer, AbstractHolidayCalendar };
    $struct: {
        NAScalar, CategoricalDtype, DatetimeTZDtype, PeriodDtype, IntervalDtype, SparseDtype, ArrowDtype,
        WallClockStamp64, IanaZoneEntry, IanaTzDatabase,
        Timestamp, Timedelta, Period, Interval, IndexSlice, NamedAgg, Grouper,
        FixedForwardWindowIndexer, VariableOffsetWindowIndexer, MlFeatureTargetSplit,
        DateOffset, BusinessDay, BusinessHour, CustomBusinessDay, CustomBusinessHour,
        MonthEnd, MonthBegin, BusinessMonthEnd, BusinessMonthBegin, SemiMonthEnd, SemiMonthBegin,
        Week, WeekOfMonth, LastWeekOfMonth, QuarterEnd, QuarterBegin, BQuarterEnd, BQuarterBegin,
        YearEnd, YearBegin, BYearEnd, BYearBegin, FY5253, FY5253Quarter, Easter,
        Tick, Day, Hour, Minute, Second, Milli, Micro, Nano, USFederalHolidayCalendar,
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
        ExcelFile, ExcelWriter, HDFStore, Styler, PlotAccessor, SklearnDataFrameBridge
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
        read_gbq, read_clipboard, read_vdf, read_pickle,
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

## 4. End-to-End Worked Examples

### Example 1 — `Series`, `DataFrame`, `MultiIndex`, `loc`/`IndexSlice`, `query`/`eval` & `NA` Logic
```vetra
$import: $std::dataframe;
$import: $std::io;

$fn:"example_frame_basics"() -> Result[void, ValueError] {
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
$fn:"example_timeseries_analytics"() -> Result[void, FileFormatError] {
    DataFrame trades <- $std::dataframe::io::read_parquet("ticks.parquet", Some(["ts", "symbol", "price", "qty"]), None)?;
    DataFrame quotes <- $std::dataframe::io::read_csv("quotes.csv", None)?;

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
    ohlc_1h.to_sql("ohlc_hourly", "sqlite:///market.db", "replace", true)?;
    $std::io::println("Styled report bytes: {}", html.len());
    $ret Ok(());
}
```

### Example 3 — Canonical 64-Bit Big-Endian `WALL-CLOCK-STAMP` Columns & Global/Local IANA Timezones
```vetra
$import: $std::dataframe;
$import: $std::io;

$fn:"example_wallclock_timestamps"() -> Result[void, ValueError] {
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
        dsts.iloc.get_scalar(0)?, be_words[0], IanaTzDatabase::count());
    $ret Ok(());
}
```

---

## §16. `$std::dataframe::ml_interop` — `scikit-learn` (`$std::ml`) DataFrame Interoperability

Bridges tabular [`DataFrame`](std-dataframe-library.md) / [`Series`](std-dataframe-library.md) directly into `$std::ml` / `$std::sklearn` estimators (`set_output(transform="pandas")` compatibility, schema preservation, and zero-copy `(X, y)` splits):

```vetra
$struct: MlFeatureTargetSplit {
    DataFrame X_features;
    Option[Series] y_target;
    $list[String] feature_names_in;
}

$cls: "SklearnDataFrameBridge" {
    $mtd:"to_feature_matrix_target"(const &DataFrame df, String target_col, bool copy <- false) -> Result[MlFeatureTargetSplit, KeyError];
    $mtd:"make_column_selector"(const &DataFrame df, Option[String] pattern <- None, Option[$list[DType]] dtype_include <- None, Option[$list[DType]] dtype_exclude <- None) -> $list[String];
    $mtd:"wrap_transformer_output"(const &Mat[float64] X_transformed, const &$list[String] feature_names_out, Option[&Index] index <- None) -> DataFrame;
}

$fn:"to_feature_matrix_target"(const &DataFrame df, String target_col, bool copy <- false) -> Result[MlFeatureTargetSplit, KeyError];
$fn:"make_column_selector"(const &DataFrame df, Option[String] pattern <- None, Option[$list[DType]] dtype_include <- None, Option[$list[DType]] dtype_exclude <- None) -> $list[String];
$fn:"wrap_transformer_output"(const &Mat[float64] X_transformed, const &$list[String] feature_names_out, Option[&Index] index <- None) -> DataFrame;
```

---

## §17. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::dataframe`)

### 1. Error Taxonomy (`DataFrameError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DataFrameError` -> `@error_band("E8540..E8559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8540..E8559")
$enum: DataFrameError : u16 {
    KeyError             = 8540,   # Missing column or index label
    IndexOutOfBounds     = 8541,   # iloc / iat positional index >= len
    ShapeMismatch        = 8542,   # Column length mismatch or incompatible merge/concat shape
    DTypeCastError       = 8543,   # astype() overflow or unparseable string-to-numeric/timestamp
    DuplicateIndexError  = 8544,   # Reindex or verify_integrity failed on duplicate labels
    LazyPlanError        = 8545    # Polars-style LazyFrame optimizer rejected invalid expression or missing column
}
```

### 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `DataFrame` / `Series` | Columnar Arrow-aligned buffers in `$vmem.$tier2_dram` (or `$tier1_vram` for GPU) with Copy-on-Write (`Arc`) | `Send + Sync` (immutable views); `&mut self` for `inplace` | Column select O(1); `groupby` O(N) hash; `join` O(N + M) | Zero-copy slice & Arrow C Data export |
| `LazyFrame` | Owns logical query plan DAG; executes via predicate/projection pushdown on `collect()` | `Send + Sync` | Plan build O(1); `collect()` parallelized across `$routine`s | Streams out-of-core datasets larger than RAM |
| `IanaTzDatabase` | Immutable embedded TZDB compiled into binary | `Send + Sync` | O(1) zone lookup | Powers Big-Endian `WALL-CLOCK-STAMP` `.dt` ops |

### 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `NaN` vs `None`/`NA` vs `NaT` | IEEE `NaN != NaN` in arithmetic, but `groupby(dropna=true)` and `isna()` treat `NaN`, `None`, and `NaT` uniformly as missing |
| Chained indexing (`df[mask]["col"] = val`) | Copy-on-Write semantics guarantee predictable behavior (never mutates a temporary copy silently); use `df.loc.set(...)` |
| Empty `DataFrame` aggregation (`sum`, `mean`, `min`, `max`) | `sum` returns `0` (numeric); `mean`/`min`/`max` return `NA`/`NaN` |
| `join` with duplicate join keys | Produces Cartesian product of matching rows (standard relational join); validate with `validate="one_to_one"` |

### 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::dataframe`) | C++ (`Apache Arrow` / `DataFrame`) | Python (`pandas` / `polars`) | Rust (`polars` / `datafusion`) | Java (`Tablesaw` / `Spark Dataset`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Eager table | `DataFrame`, `Series` | `arrow::Table` | `pandas.DataFrame`, `polars.DataFrame` | `polars::prelude::DataFrame` | `tech.tablesaw.api.Table` |
| Lazy query DAG | `LazyFrame` | `acero::Declaration` | `polars.LazyFrame` | `polars::lazy::LazyFrame` | `Dataset<Row>` |
| GroupBy / Rolling | `groupby`, `rolling`, `ewm` | `acero` aggregate | `df.groupby`, `df.rolling` | `df.group_by` | `Table.summarize` |
| ML bridge | `SklearnDataFrameBridge` | N/A | `sklearn` (`set_output`) | `linfa` | `Smile DataFrame` |

### 5. Test & Benchmark Guidance

```vetra
$test: "dataframe_cow_and_ml_bridge_smoke" {
    $var: DataFrame df <- DataFrame::new({ "x": [1.0, 2.0, 3.0], "y": [0i64, 1i64, 0i64] }, None, None, None, false);
    $var: MlFeatureTargetSplit split <- to_feature_matrix_target(&df, "y", false)?;
    assert_eq(split.feature_names_in.len(), 1usize);
}

$bench: "dataframe_groupby_sum_1m_rows" {
    $var: DataFrame df <- DataFrame::new({ "k": [1i64, 2i64, 1i64, 2i64], "v": [10.0, 20.0, 30.0, 40.0] }, None, None, None, false);
    $var: DataFrame _ <- df.groupby(["k"]).sum()?;
}
```

