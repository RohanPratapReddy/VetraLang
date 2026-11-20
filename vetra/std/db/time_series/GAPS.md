# time_series: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| bucket start, resample with sum, min, max, count, first, last, mean | functions | built | `tsdb_*` |
| line protocol integer point | function | built | `tsdb_line_point` |
| float, string, boolean fields; multiple fields; batching | functions | stub | |
| gap filling, interpolation, rolling windows, rate, quantiles | functions | stub | |
| retention, continuous queries, compression, out of order writes | functions | stub | storage engine |
| client classes (InfluxDB, QuestDB, Timescale) | classes | stub | |

## Value container mapping

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| series times and values | scalar signed dense runs of 64 bits (struct record around them) | values are int64 only; float series would use bit pattern runs, none exist; no line protocol image wrap |
| series name, step, origin | text, scalar int | tags and field sets do not exist in the module |
