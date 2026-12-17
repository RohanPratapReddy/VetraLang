# Audit of the std ledger against `vetra/vdk/vre/vlib` (2026-12-16, second pass)

This replaces the first pass of the same day.

## Update after steps 1 and 2 (same day)

The tables below describe the state before this work. After filling the math gaps, exporting the hidden names and generating `_base/os/elf_format` from the host `elf.h` (nothing compiled or run):

| Result | Before | After |
| :--- | ---: | ---: |
| found | 3,576 | 7,520 |
| other width | 616 | 652 |
| other parameters | 428 | 568 |
| not exported | 623 | 0 |
| weak | 1,000 | 1,144 |
| stub | 2 | 2 |
| missing | 295,526 | 291,887 |
| out of scope | 67,113 | 67,111 |

Found, other width and other parameters together: 4,620 → 8,740 rows (1.5 % → 2.9 % of in scope). `elf.h`: 3,407 of 3,410; missing are the union arm names `Elf32_gptab.gt_header` and `gt_entry` (C unions are folded into their `$struct`) and `Elf_Symndx`, which `elf.h` does not define. The script now also indexes struct fields.

## Step 3, first batch: strings and text (code only, nothing compiled)

Added `container/string/{go_strings,go_bytes,go_unicode}.vtra` and `os/clib/text/{string_gnu,ctype_wide,wchar,stdlib_more}.vtra`. Audit after this batch: found 7,839, missing 291,507; found, other width and other parameters together 8,740 to 9,068 rows.

Not written: float parsing (`strtod`, `wcstod`), float formatting (`strfrom*`), allocating copies (`strdup`), wide stdio, Go's per-script Unicode tables. Python, JavaScript, Rust and Java string methods mostly exist as `VetraStr` methods or `text_*` functions under other names and were not duplicated.

## Name mappings and containers (nothing compiled)

`tools/ledger_audit.py` now holds hand-checked tables of functions that exist in `vlib` under another name (strings, lists, maps, sets, heaps); a `~` entry has a different contract and counts as other parameters. Every target is verified against the index. Added `container/ds/linear/functional_ops.vtra` and `container/ds/heap/heapq.vtra`. Audit now: found 8,519, other width 652, other parameters 787, weak 1,146, missing 290,667. Methods that are language built-ins on `$list`, `$dict` and `$set` and have no `vlib` function still count as missing.

## Step 3, iterators, time, files and OS (nothing compiled)

Added `algorithm/functional/{operator_fns,go_sort}.vtra`, `time/{js_date,py_calendar}.vtra`, `time/clocks/duration_ext.vtra`, `os/clib/system/time_more.vtra` and `fs/go_path.vtra`; more name mappings (C++ algorithms, Rust iterators and Duration, system calls). Audit: found 9,063, other width 652, other parameters 990, missing 289,918.

## Step 4a, encoding, hashing, random and crypto (nothing compiled)

Added `strings_format/go_strconv.vtra`, `codec/go_varint.vtra`, `math/random/mersenne.vtra` (CPython's `random` sequence), `crypto/secrets.vtra` and `crypto/hashlib.vtra`. Compression needed no new code. No test vectors have been run against MT19937 or the new digests. Audit: found 9,093, missing 289,811.

## Step 4b and 5a, networking and C system constants (nothing compiled)

Added `vetra_net/netaddr.vtra` (IP addresses and prefixes) and `vetra_net/dns.vtra` (hosts file and a UDP stub resolver: no search domains, TCP retry or DNSSEC). Databases were already covered by `stdlib/db`. `tools/gen_cconst_vtra.py` generated 3,453 integer constants into `os/clib/constants/` from this machine's x86_64 glibc headers. The audit now matches a C constant by its exact name anywhere under `_base`, so part of the earlier missing count was never missing. Audit: found 12,773, missing 286,077; C constants still missing 2,096.

## Where the plan stands

Go `syscall` and the Python modules over C headers now match the same constants by name: found 13,879, missing 284,923. Of the missing rows, 193,673 are third-party libraries, 25,642 Java, 17,614 Rust, 15,388 Python, 10,133 Go, 9,496 C++, 6,237 C and 5,452 JavaScript standard library. None of the new code has been compiled or run.

## Testing (added later on 2026-12-16)

The new and moved files compile, and `tests/vdk/vlib_run/run.sh` runs behaviour tests for part of them: random generator, hashes, `strconv`, paths, IP addresses, DNS messages, sorting, calendar, C and Go strings, bytes and Unicode (every code point), generated constants, `Parameter` dtypes, activations, special and numerical functions, `nn` gradients, layer outputs and losses. Fixed on the way: 19 files that did not compile, eight generators and hashes that trapped on overflow, and Go `unicode` predicates and case mappings that were wrong outside ASCII and Latin. Not behaviour tested: most calculus and discrete maths, live DNS queries, the older `ml` code.

### The `bd.vtra` not-implemented functions

All 1,928 are gone. `tools/adv_math_gen/catalog_overlay.py` resolves the table cells that called them:

- named functions call `_base/math/special/catalog_functions`, and `n(n+1)/2` now multiplies;
- a one-letter or Greek function of one argument that the formula leaves open (`p(t)`, `x'(t)`) is supplied by the caller, as `f(x)` already was (1,660 cells in the last pass);
- matrix and set operations, distribution notation, prose and functions of several open arguments became text cells holding the formula, which engines report as unsupported (4,002 cells in the last pass).

No cell that computed before became text. Checked by compiling all 122 table entry points and accessors, and by `tests/vdk/vlib_run/resolved_*_test.vtra` (148 rows of three packages against CPython on the workbook formulas). The `plain_*.vtra` build form was not regenerated: it treats these rows as before. `tests/vdk/engines/math`: the Python checks point at the old `vdk/engines` path and do not run, and case 10 of `selftest.vtra`, which loads no catalog table, fails.

## Constants of the missing libraries

Generated from each language's own tooling, so no value is typed by hand:

| Source | Generator | Output |
| :--- | :--- | :--- |
| Rust `libc` (Linux, macOS, Windows) | `tools/gen_rust_libc_vtra.py` (rustc) | `_base/os/libc_consts/` |
| Go standard library and modules | `tools/port_consts/goconst` (go/types) | `ports/go/` |
| Python standard library and packages | `tools/port_consts/pyconst.py` | `ports/python/` |
| Node | `tools/port_consts/jsconst.js` | `ports/javascript/` |
| JDK | `tools/port_consts/JavaConst.java` | `ports/java/` |

All modules compile and `tests/vdk/vlib_run/ports_test.vtra` reads some back. Audit: found 13,879 → 50,599, missing 284,923 → 248,168. These are values only: no function, method or type of those libraries was ported. About 116,000 of the missing rows are functions and methods, 84,000 constants and variables (49,000 of them `libc` values of platforms whose Rust target is not installed here; most others are not numbers or strings), 28,000 types and 11,000 fields.

## Python and Go standard library functions (started)

Written and checked against CPython and Go on the same inputs: Go `math/bits`; Python `statistics`, `ntpath`, `colorsys`, `curses.ascii`, `quopri`, `difflib` (without `HtmlDiff`), the `calendar` text layout and `base64.a85encode`/`a85decode`; Go `encoding/ascii85`. Fixed on the way: `math_wrapping_*`, `math_overflowing_*` and the narrow unsigned subtraction in `stdlib/math/elementary` trapped on overflow. About 3,000 function and method rows of the two standard libraries remain.

## Re-audit (end of 2026-12-16)

Found 49,871, missing 248,842; two runs give identical output.

| Kind | Found | Missing |
| :--- | ---: | ---: |
| constants and variables | 46,375 | 84,668 |
| functions and methods | 3,165 | 116,252 |
| types, fields and other | 331 | 47,922 |

- The same-name rule was crediting C, Go and Python constants with values from the macOS `libc` module (842 rows). Fixed.
- `tools/verify_consts.py` compares the values of name-matched constants with gcc, rustc, go/types and Python. 22 rows held another value (kernel against C library baud rates, `vlib` logging facility numbers, older Go `syscall` values) and now count as weak; `CLONE_INTO_CGROUP`, which the Rust crate truncates to 0, was removed. It could not read or evaluate about 270 rows, so those are unchecked.
- 630 of 645 package indexes compile with the compiler used here. The other 15 are under `mvc/`, last changed 2026-12-05; some need a target this check does not set, the rest report operand type errors.
- All 25 programs of `tests/vdk/vlib_run` pass.

## Added on 2026-12-17

Each checked against CPython or Go on the same inputs: `encodings.punycode`; Python `math` (`comb`, `perm`, `prod`, `fsum`, `sumprod`, `dist`, `isclose`, `degrees`, `radians`, `ulp`); Go `math` (`Erfinv`, `Erfcinv`, `Nextafter32`, `Pow10`, float bits); Go `encoding/json` `Valid`, `Compact`, `Indent`, `HTMLEscape`; the `text/template` HTML and JavaScript escapers; `fnmatch.translate`, `glob.translate` and `glob.escape`; `struct`; Go `image/color` RGB, YCbCr and CMYK conversions.

## How it was checked

`tools/ledger_audit.py` processes every row of every ledger table (`python3 -I tools/ledger_audit.py <output dir>`; it writes `rows.tsv`, one line per ledger row, `families.tsv`, `regress.tsv` and `summary.txt`). Two runs give identical output. `pdf_inventory.tsv` is checked against the ledger ids.

**It compares names, definition kinds, parameter counts and export lists. It does not check behaviour, parameter types or return types, and nothing was compiled or run.**

| Result | Meaning |
| :--- | :--- |
| found | exported definition of a compatible kind under a matching or mapped name |
| other width | an `f32`, `f128` or `long double` name that only has a double precision implementation |
| other parameters | name matches, parameter count differs |
| not exported | defined, but the module does not export it |
| weak | name-only evidence: incompatible kind, a same-named method on a same-named type, or a generic name such as `new` |
| missing | nothing found under any candidate or mapped name |

## Changes from the first pass

* **Renamed math families are mapped**: C and C++ math and complex, Fortran intrinsics, Go `math` and `math/cmplx`, Python `math` and `cmath`, JavaScript `Math`, Rust `f32` and `f64`.
* **Script bugs fixed**: only the first definition on a line was indexed; `$cls` methods were counted as free functions; export status was read per file instead of from `vpi.vtra`.
* **False matches removed**: for example Go `cmplx.Asin` had matched the real-valued `asin`.

## Result

| | Rows | Share of in scope |
| :--- | ---: | ---: |
| ledger rows | 368,884 | |
| out of scope by the ledger's rules | 67,113 | |
| **in scope** | **301,771** | 100 % |
| found | 3,576 | 1.19 % |
| other width | 616 | 0.20 % |
| other parameters | 428 | 0.14 % |
| not exported | 623 | 0.21 % |
| weak | 1,000 | 0.33 % |
| stub | 2 | 0.00 % |
| **missing** | **295,526** | **97.93 %** |

A defensible coverage figure is **1.5 %** (found, other width, other parameters). Counting unexported definitions too gives 1.7 %. Of the found rows only 369 have their name in a file under `tests/`, and that does not show a test passed.

For 88,210 missing rows some definition ends in the same last word. Most of the ledger is library API (Rust `libc`, Go OpenTelemetry constants and so on) where that is usually coincidence, but further renamed families outside math may be hiding there. This audit does not map them.

## Renamed math families

| Family | Rows | Found | Other width | Other parameters | Weak | Missing |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| C / C++ math | 1,028 | 533 | 454 | 14 | 0 | 27 |
| C narrowing (`fadd`…) | 6 | 0 | 6 | 0 | 0 | 0 |
| C / C++ complex | 183 | 0 | 114 | 50 | 1 | 18 |
| Fortran intrinsics | 107 | 105 | 0 | 0 | 0 | 2 |
| Go `math` | 60 | 52 | 0 | 7 | 0 | 1 |
| Go `math/cmplx` | 27 | 4 | 0 | 15 | 0 | 8 |
| Python `math` | 49 | 45 | 0 | 3 | 0 | 1 |
| Python `cmath` | 23 | 1 | 0 | 15 | 0 | 7 |
| JavaScript `Math` | 31 | 30 | 0 | 0 | 0 | 1 |
| Rust `f64` | 65 | 64 | 0 | 1 | 0 | 0 |
| Rust `f32` | 65 | 22 | 42 | 1 | 0 | 0 |

The math core is largely there. What the families lack, under the mapped names:

* `modf`, `atan2pi`, `canonicalize` (and their width variants)
* `creal`, `cimag`; `erfc_scaled` (Fortran)
* Go `cmplx`: `Cot`, `Inf`, `IsInf`, `IsNaN`, `Log10`, `NaN`, `Polar`, `Rect`
* Python `cmath`: `isclose`, `isfinite`, `isinf`, `isnan`, `log10`, `polar`, `rect`
* JavaScript `Math.sign`

"Other width" means `sinl`, `sinf128` and many `sinf` forms run in double precision only. "Other parameters" in the complex families is mostly by design: `num_cabs(a, b)` and the like take the real and imaginary parts separately.

## Real gaps

* **`elf.h`: all 3,410 rows missing.** `vlib` has only the constants of its own ELF loader (`_base/os/native_ffi/elf.vtra`), so there is nothing to map.
* Also wholly missing: the Rust `libc` platform modules and the Go OpenTelemetry `semconv` packages (the largest units after `elf.h`).
* `topics` (458 rows) use free-form family names that this method cannot match.

## Per file

| File | Rows | Found | Other width / parameters | Not exported | Weak | Missing | Out of scope |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| c | 14,950 | 560 | 649 | 35 | 9 | 13,634 | 63 |
| cpp | 10,339 | 297 | 75 | 0 | 140 | 9,820 | 7 |
| fortran | 451 | 105 | 0 | 0 | 0 | 346 | 0 |
| go | 16,245 | 331 | 40 | 80 | 93 | 11,236 | 4,465 |
| java | 53,993 | 42 | 2 | 7 | 48 | 25,736 | 28,158 |
| javascript | 6,043 | 233 | 17 | 30 | 4 | 5,539 | 220 |
| python | 20,667 | 1,554 | 123 | 420 | 138 | 16,183 | 2,249 |
| rust | 50,487 | 175 | 70 | 20 | 362 | 18,360 | 31,500 |
| typescript | 777 | 6 | 0 | 0 | 2 | 486 | 283 |
| go_libraries | 57,993 | 15 | 5 | 8 | 11 | 57,954 | 0 |
| python_libraries | 39,446 | 136 | 13 | 3 | 31 | 39,263 | 0 |
| rust_libraries (+2 stubs) | 96,592 | 122 | 50 | 20 | 162 | 96,068 | 168 |
| other six library files and topics | 901 | 0 | 0 | 0 | 0 | 901 | 0 |

## The ledger's own claims

| Claim in the ledger | Today |
| :--- | :--- |
| 1,067 `built` | 568 found, 200 other parameters, 4 not exported, 231 weak, 64 missing |
| 1,762 `subset` | 919 found, 73 other parameters, 610 not exported, 120 weak, 40 missing |
| 209 `blocked` | 11 now found, 1 weak, 197 missing |
| 298,671 `unmapped` | 2,047 found, 616 other width, 153 other parameters |
| 51,783 `vetra_module` values under `_base/` or `stdlib/` | all folders exist; 2 rows name a definition the folder lacks (`python:re:error` → `RegexError`, `python:re.Match:span` → `Match`) |

104 rows marked `built` or `subset` have nothing matching now; 12 of them record a name that appears nowhere in `vlib` (`SPAN_DYNAMIC_EXTENT`, `span_size_bytes`, `heap_pop`, `heap_push`, `counter_fromkeys`, `cell_get`, `cell_set`, `chain_new`).

## Owner documents (`pdf_inventory.tsv`, 4,409 rows)

Every `ledger_id` resolves. The `status` column says `unmapped` for every row, so it was never filled. (The first pass also confirmed that every name of the curated lists and transcriptions has an inventory row, and every raw dump row has a ledger row.)

| Document | Rows | Found, or other width / parameters | Weak | Missing | Out of scope |
| :--- | ---: | ---: | ---: | ---: | ---: |
| stdlib | 2,304 | 62 | 22 | 2,061 | 159 |
| libc_on_diff_os_kernels | 819 | 195 | 0 | 624 | 0 |
| all_clibs | 433 | 91 | 0 | 342 | 0 |
| dsa | 353 | 2 | 0 | 351 | 0 |
| pylib | 111 | 0 | 0 | 108 | 3 |
| code_compression | 86 | 0 | 2 | 84 | 0 |
| standard_io_assembly | 48 | 10 | 0 | 38 | 0 |
| the other six | 255 | 1 | 0 | 254 | 0 |

## Problems in the ledger folder

1. `summary.md` reports every row as `unmapped`, while the tables hold 1,067 `built`, 1,762 `subset`, 67,131 `out_of_scope`, 209 `blocked` and 44 `stub`.
2. `summary.md` totals 368,426 rows and `coverage.md` 368,884; the difference is the 458 `topics` rows.
3. `status`, `test` and `coverage.md` describe the former `vetra/std` tree. The generating tools exist only on branch `dev`.
4. `reports/other_c.tsv`, `other_cpp.tsv`, `other_fortran.tsv` and `other_java.tsv` have no header line.

## Suggested order of work

1. Close the small math gaps listed above.
2. Decide whether the unexported definitions should be exported (mostly constants in `_base/os`).
3. Decide whether `elf.h`, Rust `libc` and OpenTelemetry constant sets are wanted at all; marking them out of scope would change the picture more than any implementation work.
4. Re-point `status_fill.sh` at `vlib` and regenerate `status`, `coverage.md` and `summary.md`.

## Addendum 2026-12-17: coverage by functionality (modules added after this audit)

The name audit above cannot see these, because they follow wire formats and protocols and not the ledger's names. Each was checked against an independent reference (the tool or library named) on generated inputs; the test is in `tests/vdk/vlib_run/` unless stated.

| Area | Module (`vlib/_base/...`) | Checked against | Not covered |
| :--- | :--- | :--- | :--- |
| Executable formats | ELF/DWARF/JVM, Mach-O, PE | readelf/objdump, otool, pefile-style dumps | symbol demangling, signature verification |
| WebAssembly | binary reader/validator | wabt | execution |
| Messaging | MQTT, AMQP 0-9-1, Kafka wire | protocol specs, broker traces | compression codecs, consumer groups, live sockets |
| Cloud SDK pieces | SigV4, GCS and Azure request signing, OTLP/Zipkin/Jaeger encoders | vendor documented test vectors | live network clients |
| Geospatial | GeoJSON, shapefile | GDAL | projections |
| Numerics | BigFloat, CAS | mpmath, sympy | BigFloat `sin`/`cos` for \|x\| >= 2^62; CAS beyond canonical forms |
| Security | Kerberos messages, X.509/RSA, XML-DSig, SAML 2.0 | MIT krb5, openssl, libxml2 | Kerberos live client, replay cache, rc4; SAML encryption, logout, artifact binding |
| Fonts and images | TrueType/OpenType tables and layout, WebP lossless (VP8L), HEIF/AVIF container | FreeType, HarfBuzz, libwebp | lossy WebP, animation, HEIF pixel decode |
| Data access | PostgreSQL client in the shape of PEP 249 (`stdlib/db/core/pg_client.vtra`) | psql 18.7 against a protocol server | other databases, TLS, sockets |
| Configuration | `yaml_tree` (YAML reader) | PyYAML with libyaml, about 50,000 generated documents | unknown tags are ignored, duplicate keys are an error, depth limit 200, alias limit 1,000,000, input limit 16 MiB; a mutation check showed the first suite missed 31 of 108 changes; 482 further cases (`yaml_tree_extra_test`) exposed seven real differences from libyaml (now fixed) and killed 19 of those 31, 7 survive and are believed, not proven, to be equivalent changes, the rest were not re-run; hex and octal integers beyond 4096 decimal digits stay strings |
| Kubernetes | `kube_api` kubeconfig load, merge and path resolution | PyYAML (structure), Go `filepath` (paths) | merge rules are written from the kubectl documentation and unverified against client-go; no live client |
| Docker | `docker_api` request builders, response errors, stream demultiplexing, JSON decoding, registry auth, config.json lookup, host parse | docker/docker and docker/cli v28.3.3 Go packages on 2,675 requests and 2,400+ response and credential cases | no sockets, hijacked streams, API version negotiation, credential helper execution, `DOCKER_AUTH_CONFIG`; random Go map order cases are made deterministic here; the text of a JSON syntax error is not reproduced |

Not done: H.264, VP9, AV1, HEVC, AAC and full Opus (not feasible to implement and verify in this environment).
