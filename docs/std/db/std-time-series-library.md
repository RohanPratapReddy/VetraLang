# TIME SERIES LIBRARY ($std::db::time_series)

- **NOTE**: One function module for time series storage and query primitives. Source libraries merged: influxdb-client (line protocol, `GROUP BY time`), questdb (`SAMPLE BY`, ILP), TimescaleDB `time_bucket`, pandas `resample`, Prometheus range aggregation, statsforecast and prophet input shaping (regular grids). Forecasting models are `std-machine-learning-library.md`; storage engines (TSM, partitions, compression) are `std-db-nosql-library.md`. Pure `COMPUTE`.
- **NOTE**: Snake_case, no brand names in identifiers. Times and values are int64 (timestamps in the unit chosen by the caller).

## 1. Purpose and internals
Resampling groups sorted samples into aligned buckets: `bucket_start = origin + floor((t - origin) / step) * step`; each non empty bucket yields one row with an aggregate (sum, min, max, count, first, last, mean). Empty buckets produce no row here (fill policies are the caller's). The InfluxDB line protocol is `measurement[,tag=v...] field=value[i] [timestamp]` with commas and spaces escaped in the measurement; integer fields end in `i`.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `time_bucket(step, ts, origin)`, `date_bin`, `floor(ts/step)*step`, pandas `Grouper(freq)` origin | `tsdb_bucket_start(ts, step, origin)` |
| `GROUP BY time(1m)`, `SAMPLE BY 1m`, `resample('1min').sum()` and `.min .max .count .first .last .mean` | `tsdb_resample(ts, val, step, origin, agg, out_ts, out_val, &n)` with `TSDB_SUM .. TSDB_MEAN` |
| line protocol write (`Point(...).tag().field()`, ILP sender) | `tsdb_line_point(measurement, tags, field, value, ts, out, &len)` |
| floating point fields, multiple fields, string and boolean fields, tag escaping, batching, precision flags, retention policies, continuous queries, downsampling tasks, gap filling (`fill(previous)`), interpolation, rolling windows, `rate()`, `histogram_quantile`, compression (gorilla, delta of delta), out of order writes | stubs (GAPS.md) |
## 3. Error band
`ERR_TSDB_FULL` 1, `ERR_TSDB_ORDER` 2, `ERR_TSDB_ARG` 3.
## 4. Design in Vetra code format
```vetra
$fn:"tsdb_resample"(&[int64] ts, &[int64] val, int64 step, int64 origin, uint64 agg, &[int64] out_ts, &[int64] out_val, &uint64 n) -> int64;
```
## 5. Edge cases and notes
Times before the origin floor correctly (bucket of -5 with step 60 is -60). Unsorted input is rejected, not sorted. Mean is the integer quotient (toward zero). The line protocol writer escapes the measurement only; tag keys and values must already be escaped by the caller.
## 6. Test plan
`tests/stdlib/misc_modules/time_series_basic`: bucket arithmetic with origins and negative times, every aggregate on a 5 sample series, errors, line protocol. Later: random series against a straightforward model, 100000 samples.

## Value container mapping

The module stores its values in the unified value container (docs/conventions/unified-value-container-format.md section 15), as the storage format only.

* `tsdb_series_to_container` / `tsdb_series_from_container` (`time_series_container` part): a series (name text, step and origin int, count uint, times as a signed 64 bit run, values as a signed 64 bit run) as one record; decoding rechecks time order.

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| series times and values | scalar signed dense runs of 64 bits (struct record around them) | values are int64 only; float series would use bit pattern runs, none exist; no line protocol image wrap |
| series name, step, origin | text, scalar int | tags and field sets do not exist in the module |
