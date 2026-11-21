# Profiler module: interfaces and conventions

Facade `../profiler.vtra`, parts in this folder; import `$stdlib::profiler` (or one part). The part `clock` is level 3 (raw `clock_gettime` system call 228), the others level 1 (allocation wrapper needs `$stdlib::mem`). A unit that imports the facade must be level 3.

| Final spelling | Spelling here |
| :--- | :--- |
| `f64` seconds, ratios | integer nanoseconds, permille |
| `Result[T, ProfilerError]` | status `int64`, 0 success, otherwise the code (`PROF_E_*`) |
| class `Profiler`, `$@` decorators | `ProfSession` record and functions `prof_*` over caller storage |
| `Histogram` | 512 logarithmic buckets, eight linear sub buckets per power of two |
| clock | `ProfClock { ctx, now }`: `prof_clock_native`, `prof_clock_native_id`, `prof_clock_script` (deterministic tests) |

Parts: `errors`, `clock`, `hist` (`prof_hist_*`), `spans` (`prof_start/pause/resume/stop/begin/end`, `prof_counter_*`), `sampler` (`SampleSet`, `prof_frame_intern`, `prof_sample_add`, `prof_ss_fold`), `export` (`prof_export_folded/speedscope/chrome/pprof`), `memprof` (`AllocProf`, `AllocProf_as_allocator`, leak and site statistics).
Depends on `debug::textout` for the writer and `mem::interface` for the allocator type.
`fit` (level 8): `prof_linear_fit`, `prof_drift_slope`, `prof_estimate_exponent`, `prof_ln`, `prof_timed_call[A, R]`.
