# dataframe: status of the document sections

Rigorous tests still to write: pandas parity corpus (sort stability, group order, join cardinality), null handling table, large frames, store exhaustion, CSV edge cases, multi-key groups and joins.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 dtypes, nulls | subset | int64, text, bool, null; float64 only as the separate `DfFloatCol` (floatcol part: push, parse, fixed point text, sum mean min max var std; sample variance); not yet a `DfFrame` dtype (no bit cast between float64 and the int64 slots); no decimals, categoricals, timestamps, time zones |
| 3 indexes | blocked | implicit range index only |
| 4 Series, 5 DataFrame | subset | construct, select, head, tail, take, filter, sort (multi key, stable, nulls last), dropna, derived column, cumsum, statistics |
| 6 indexers, query/eval | blocked | no expression engine; filters are column-op-scalar |
| 7 accessors (.str, .dt, .cat) | blocked | not built |
| 8.1 groupby | subset | one key, count sum min max mean nunique first last; sorted keys; no transform, apply, multi key |
| 8.2 windowing, resample | blocked | not built |
| 9.1 merge, concat, pivot | subset | inner and left join on one key; no outer, right, asof, concat, pivot, melt |
| 10 I/O | subset | CSV in and out (comma only), aligned text table; no Parquet, JSON, Excel, SQL |
| 11 to 13 styling, plotting, ML interop | blocked | not built |
| 17.1 error bands | done | `DataFrameError` defined; `DataFrameIoError` (8580 .. 8599) not defined |
