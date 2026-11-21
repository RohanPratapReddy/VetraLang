# RESULTS: benchmark gate of the VBF executor

Written by bench_gate.sh. Every figure below is **measured** (host and date in the first line of the table); the targets of docs/platform/vvm/37 section 14 are guidance and are not repeated here.

```text
# measured 2026-11-21 on Linux 7.0.0-38-generic x86_64, 5 samples per cell, median wall time of the whole process in milliseconds
program                  size     mode               ms   x_native   x_interp startup_ms         ok
bench_call_chain         5000     native           5.71        1.0       0.51          -         ok
bench_call_chain         5000     oracle           5.12        0.9       0.46          -         ok
bench_call_chain         5000     interpret       11.17        2.0       1.00          -         ok
bench_call_chain         5000     tiered          70.82       12.4       6.34          -         ok
bench_call_chain         200000   native          10.55        1.0       0.08       5.59         ok
bench_call_chain         200000   oracle          10.44        1.0       0.08       4.98         ok
bench_call_chain         200000   interpret      132.34       12.5       1.00       8.06         ok
bench_call_chain         200000   tiered         138.76       13.2       1.05      69.08         ok
bench_call_fib           15       native           5.56        1.0       0.71          -         ok
bench_call_fib           15       oracle           5.24        0.9       0.67          -         ok
bench_call_fib           15       interpret        7.82        1.4       1.00          -         ok
bench_call_fib           15       tiered          75.51       13.6       9.66          -         ok
bench_call_fib           23       native           5.63        1.0       0.21       5.43         ok
bench_call_fib           23       oracle           5.63        1.0       0.21       4.51         ok
bench_call_fib           23       interpret       26.32        4.7       1.00     -26.87         ok
bench_call_fib           23       tiered          70.12       12.5       2.66      85.62         ok
bench_callable_dispatch  5000     native           5.05        1.0       0.45          -         ok
bench_callable_dispatch  5000     interpret       11.32        2.2       1.00          -         ok
bench_callable_dispatch  5000     tiered         105.06       20.8       9.28          -         ok
bench_callable_dispatch  200000   native           9.84        1.0       0.08       4.93         ok
bench_callable_dispatch  200000   interpret      125.51       12.8       1.00       8.39         ok
bench_callable_dispatch  200000   tiered         198.35       20.2       1.58     102.67         ok
bench_container_fill     65536    native           7.91        1.0       0.14          -         ok
bench_container_fill     65536    oracle           6.98        0.9       0.13          -         ok
bench_container_fill     65536    interpret       55.44        7.0       1.00          -         ok
bench_container_fill     65536    tiered          63.77        8.1       1.15          -         ok
bench_container_fill     655360   native          30.23        1.0       0.06       5.43         ok
bench_container_fill     655360   oracle          18.34        0.6       0.04       5.72         ok
bench_container_fill     655360   interpret      485.73       16.1       1.00       7.63         ok
bench_container_fill     655360   tiered         507.07       16.8       1.04      14.51         ok
bench_float_math         5000     native           5.29        1.0       0.62          -         ok
bench_float_math         5000     interpret        8.58        1.6       1.00          -         ok
bench_float_math         5000     tiered          17.12        3.2       2.00          -         ok
bench_float_math         200000   native          10.93        1.0       0.12       5.15         ok
bench_float_math         200000   interpret       90.68        8.3       1.00       6.47         ok
bench_float_math         200000   tiered          98.41        9.0       1.09      15.04         ok
bench_float_poly         5000     native           4.73        1.0       0.52          -         ok
bench_float_poly         5000     interpret        9.17        1.9       1.00          -         ok
bench_float_poly         5000     tiered          17.24        3.6       1.88          -         ok
bench_float_poly         200000   native          10.07        1.0       0.09       4.59         ok
bench_float_poly         200000   interpret      118.21       11.7       1.00       6.37         ok
bench_float_poly         200000   tiered         127.70       12.7       1.08      14.41         ok
bench_loop_calls         20000    native           4.93        1.0       0.39          -         ok
bench_loop_calls         20000    oracle           5.38        1.1       0.42          -         ok
bench_loop_calls         20000    interpret       12.70        2.6       1.00          -         ok
bench_loop_calls         20000    tiered          74.18       15.0       5.84          -         ok
bench_loop_calls         1000000  native          18.93        1.0       0.06       4.64         ok
bench_loop_calls         1000000  oracle          20.35        1.1       0.07       5.07         ok
bench_loop_calls         1000000  interpret      301.95       16.0       1.00       6.80         ok
bench_loop_calls         1000000  tiered          92.08        4.9       0.30      73.81         ok
bench_loop_nested        20000    native           5.67        1.0       0.38          -         ok
bench_loop_nested        20000    oracle           5.89        1.0       0.39          -         ok
bench_loop_nested        20000    interpret       14.95        2.6       1.00          -         ok
bench_loop_nested        20000    tiered          23.04        4.1       1.54          -         ok
bench_loop_nested        1000000  native          24.47        1.0       0.07       5.29         ok
bench_loop_nested        1000000  oracle          29.01        1.2       0.08       5.42         ok
bench_loop_nested        1000000  interpret      372.31       15.2       1.00       7.66         ok
bench_loop_nested        1000000  tiered         386.40       15.8       1.04      15.62         ok
bench_loop_sum           20000    native           5.60        1.0       0.44          -         ok
bench_loop_sum           20000    oracle           5.37        1.0       0.42          -         ok
bench_loop_sum           20000    interpret       12.67        2.3       1.00          -         ok
bench_loop_sum           20000    tiered          21.51        3.8       1.70          -         ok
bench_loop_sum           1000000  native          16.73        1.0       0.06       5.37         ok
bench_loop_sum           1000000  oracle          19.36        1.2       0.07       5.08         ok
bench_loop_sum           1000000  interpret      271.93       16.3       1.00       7.38         ok
bench_loop_sum           1000000  tiered         283.40       16.9       1.04      16.17         ok
bench_string_scan        65536    native           8.81        1.0       0.14          -         ok
bench_string_scan        65536    oracle           6.76        0.8       0.11          -         ok
bench_string_scan        65536    interpret       61.69        7.0       1.00          -         ok
bench_string_scan        65536    tiered          71.51        8.1       1.16          -         ok
bench_string_scan        655360   native          18.78        1.0       0.07       7.70         ok
bench_string_scan        655360   oracle           9.32        0.5       0.03       6.48         ok
bench_string_scan        655360   interpret      284.80       15.2       1.00      36.90         ok
bench_string_scan        655360   tiered         288.48       15.4       1.01      47.40         ok
```

## Notes on the tiered rows (machine code is now installed and run)

* `tiered` now installs real machine code: the first hot function makes the in process lowering lower the whole module once (reads `catalog.table` and the x86_64 `dictionary.table`, about 8 MB, and lowers every function), the image is mapped write then read and execute, and the interpreter enters accepted functions through an indirect call (`native.vtra`). That one time cost is about 65 ms on this host and is the reason `tiered` loses on programs that run for less than about 100 ms of interpreter time (the small sizes and `bench_call_fib 23`); it is not hidden in the table.
* `tiered` wins when the hot work is in functions that are called repeatedly: `bench_loop_calls` (large) runs in about 0.3 of the `interpret` time. Programs whose hot loop is in the once-called `main` do not tier up (no OSR, doc 37 Section 9 rule 4), and functions that address data (`gaddr`, `faddr`, string constants) or call indirectly are refused by the closure rule and stay interpreted (the rows of those programs equal `interpret` plus the fixed cost).
* Proof that machine code ran: `tests/platform/vvm/vbf_interpreter/fixtures/native_marker.vtra` returns, per call, whether the address of a local object lies on the machine stack (1) or in the interpreter arena (0); `--exec-mode=tiered --tierup=10:100` returns 90 of 100 (the calls after the threshold), `--tierup=1:2` returns 99, `interpret` returns 0; `--diag` prints `installed=` and `native_calls=`.
* Hook overhead (`vx_run` with no hook and no budget, against the same tree before the hook points; `interpret`, a 3,000,000 iteration loop, mean of nine runs, three rounds): 778/783, 778/793, 788/785 ms (base/new), a difference of 0 to 2 percent, below the 3 percent bound.
