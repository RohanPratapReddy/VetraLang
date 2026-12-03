# STANDARD LIBRARY AND THIRD PARTY LIBRARY MAPPING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Sources (read only): `docs/std/ledger/python.tsv` and `docs/std/ledger/python_libraries.tsv`. The tables were produced by script on 2026-12-03; the ledgers are being edited by other work, so counts drift.
- **NOTE**: this document gives the lowering **policy** per unit. The per-symbol truth stays in the ledger; nothing here changes a ledger row.

## 1. The rule for a symbol

In `$mode: native_transpile` a standard library symbol is usable only if one of the following holds, in this order:

1. the engine handles it at translation time (class builder, typing, decorators);
2. it lowers to VBF operations or to a name of the closed `frt_py_*` table;
3. its ledger row has status `built` (or `subset` and the used signature lies in the subset) **and** the mapping row has a behaviour test against CPython (doc 16).

Otherwise: `ERR_PYL_STD_UNMAPPED`, naming the symbol, with the hint to use `$mode: vm_bridge`. A ledger status alone never makes a symbol usable, because ledger rows record that a Vetra facility exists, not that it matches CPython behaviour (decision D-PY-15).

Calls into a mapped Vetra module use `0x83` import words (module import: kind 1, binding 2, section `IMPI`); calls into runtime support use the `FRIT` form (doc 18 Section 3.3).

## 2. Disposition classes

| Class | Meaning under `native_transpile` | Under `vm_bridge` |
| :-: | :--- | :--- |
| E | handled mostly by the engine; the rest by rule 3 | reference behaviour |
| M | mapping target: symbols become usable one by one under rules 2 and 3 | reference behaviour |
| B | no native mapping planned in the first stages: refused | reference behaviour, capability bound |
| X | refused: needs reflection, the interpreter, or an unsafe loader | allowed only as far as doc 9 Section 2 permits (`ctypes`, runtime loaders and `pickle` of outside data stay refused) |

## 3. Totals of the standard library ledger

| Rows | built | subset | stub | blocked | unmapped | out of scope | top level units |
| --: | --: | --: | --: | --: | --: | --: | --: |
| 20667 | 336 | 904 | 34 | 53 | 17084 | 2256 | 192 |

| Class | Units | Rows |
| :-: | --: | --: |
| E | 16 | 652 |
| M | 67 | 5472 |
| B | 67 | 11493 |
| X | 42 | 3050 |

## 4. Notes on the principal units

| Unit | Lowering note |
| :--- | :--- |
| `builtins` | doc 3 Section 9 |
| `typing`, `annotationlib`, `__future__` | translation time (doc 2) |
| `dataclasses`, `enum`, `abc`, `functools`, `contextlib` | generated or built in (docs 5, 7) |
| `itertools` | fused loops or iterator state structs; bit-exact order |
| `collections` | `deque`, `Counter`, `defaultdict`, `OrderedDict`, `namedtuple` with constant arguments, `ChainMap` over typed maps |
| `asyncio`, `threading`, `concurrent`, `queue`, `contextvars` | docs 7 and 8 |
| `math`, `cmath`, `statistics`, `random`, `fractions`, `decimal` | doc 6 |
| `os`, `pathlib`, `io`, `shutil`, `tempfile`, `glob` | capability bound; text mode defaults to UTF-8 (PEP 686); newline translation reproduced |
| `sys` | doc 9 Section 6 |
| `re` | the Vetra regex engine in its `PythonRe` dialect; unsupported dialect features refuse at translation for constant patterns and raise for runtime patterns |
| `json` | typed load and dump: the target type is static; `json.loads` into `object` yields the closed union of JSON types |
| `datetime`, `zoneinfo`, `time` | the time zone database is a pinned input |
| `logging` | handlers and formatters with constant configuration; `dictConfig` with class paths refused |
| `subprocess` | argument vectors only |
| `unittest`, `doctest` | test code runs under `vm_bridge`; doctests execute strings and are refused natively |
| `sqlite3`, `ssl`, `socket`, `http`, `email`, `xml`, `urllib` | first stages `vm_bridge`; later through ledger mappings |
| `math.integer`, `profiling`, `compression.zstd` | new units of 3.14 and 3.15; not yet separate ledger units |

## 5. All standard library units

The module column is the ledger's own `vetra_module` value (most frequent per unit), copied without correction; some assignments look doubtful and are for the ledger owner to check (G-PY-14).

| Unit | Class | Rows | built | subset | out of scope | Ledger module |
| :--- | :-: | --: | --: | --: | --: | :--- |
| `__future__` | E | 22 | 0 | 0 | 0 | `core/generic_programming` |
| `_thread` | X | 33 | 0 | 0 | 0 | `core/os_services` |
| `abc` | E | 10 | 0 | 0 | 0 | `core/generic_programming` |
| `annotationlib` | E | 14 | 5 | 0 | 3 | `core/annotationlib` |
| `argparse` | M | 41 | 1 | 6 | 0 | `core/cli_args` |
| `array` | M | 46 | 0 | 0 | 0 | `dsa/dsa` |
| `ast` | X | 211 | 0 | 0 | 211 | `core/debug` |
| `asyncio` | M | 894 | 0 | 0 | 0 | `_base/routines` |
| `atexit` | M | 3 | 0 | 0 | 0 | `core/hooks` |
| `base64` | M | 27 | 0 | 3 | 0 | `core/encoding` |
| `bdb` | X | 77 | 0 | 0 | 77 | `devtools/pdb` |
| `binascii` | M | 15 | 0 | 0 | 0 | `core/hash` |
| `bisect` | M | 7 | 5 | 2 | 0 | `_base/algorithm/search` |
| `builtins` | M | 454 | 0 | 23 | 22 | `devtools/icecream` |
| `bz2` | B | 31 | 0 | 0 | 0 | `_base/encoding` |
| `cProfile` | X | 13 | 0 | 0 | 13 | `core/debug` |
| `calendar` | M | 122 | 7 | 0 | 0 | `_base/time` |
| `cmath` | M | 31 | 0 | 0 | 0 | `existingvetra/std/core/scalar_dtypes` |
| `cmd` | B | 32 | 0 | 0 | 0 | `core/string/methods` |
| `code` | X | 16 | 0 | 0 | 16 | `core/debug` |
| `codecs` | B | 128 | 0 | 1 | 0 | `core/encoding` |
| `codeop` | X | 7 | 1 | 2 | 4 | `core/interactive_shell` |
| `collections` | M | 115 | 0 | 6 | 2 | `core/data_structures` |
| `colorsys` | M | 10 | 0 | 2 | 0 | `stdlib/graphics_flow` |
| `compileall` | X | 57 | 1 | 1 | 55 | `core/lang_services` |
| `compression` | B | 163 | 0 | 0 | 0 | `stdlib/file` |
| `concurrent` | M | 105 | 0 | 2 | 0 | `_base/concurrency` |
| `configparser` | B | 75 | 0 | 0 | 0 | `vetra/std/core/config_readers` |
| `contextlib` | E | 40 | 0 | 0 | 0 | `_base/generics` |
| `contextvars` | M | 18 | 7 | 0 | 0 | `vetra/std/core/contextvars` |
| `copy` | E | 7 | 0 | 0 | 0 | `_base/stdio` |
| `copyreg` | X | 10 | 0 | 0 | 0 | `core/serialization_marshal` |
| `csv` | M | 63 | 1 | 0 | 0 | `stdlib/file` |
| `ctypes` | X | 350 | 3 | 5 | 0 | `core/native_ffi` |
| `curses` | B | 462 | 0 | 1 | 0 | `core/pretty_print` |
| `dataclasses` | E | 27 | 0 | 0 | 0 | `stdlib/file` |
| `datetime` | M | 96 | 1 | 0 | 0 | `_base/time` |
| `dbm` | B | 29 | 0 | 0 | 0 | `stdlib/db` |
| `decimal` | M | 173 | 0 | 1 | 0 | `core/string/methods` |
| `difflib` | M | 30 | 0 | 0 | 0 | `core/string/methods` |
| `dis` | X | 85 | 1 | 1 | 72 | `core/lang_services` |
| `doctest` | B | 140 | 0 | 0 | 0 | `core/testing` |
| `email` | B | 607 | 0 | 17 | 0 | `core/mail_protocols` |
| `encodings` | B | 1656 | 0 | 4 | 0 | `core/encoding` |
| `ensurepip` | X | 53 | 1 | 0 | 50 | `core/import_system` |
| `enum` | E | 55 | 0 | 0 | 0 | `core/text_locale` |
| `errno` | M | 136 | 0 | 0 | 0 | `core/clib` |
| `faulthandler` | X | 10 | 0 | 0 | 0 | `_base/errors` |
| `fcntl` | B | 76 | 0 | 0 | 0 | `_base/fs` |
| `filecmp` | M | 20 | 0 | 0 | 0 | `_base/fs` |
| `fileinput` | M | 23 | 0 | 0 | 0 | `stdlib/file` |
| `fnmatch` | M | 6 | 0 | 3 | 0 | `core/string/methods` |
| `fractions` | M | 10 | 0 | 0 | 0 | `stdlib/math` |
| `ftplib` | B | 76 | 5 | 9 | 0 | `core/legacy_net_clients` |
| `functools` | E | 37 | 0 | 0 | 0 | `cache/cache` |
| `gc` | X | 26 | 1 | 17 | 0 | `core/sys_runtime` |
| `genericpath` | M | 17 | 1 | 0 | 0 | `_base/fs` |
| `getopt` | M | 13 | 2 | 3 | 0 | `core/cli_args` |
| `getpass` | M | 7 | 0 | 0 | 0 | `core/os_services` |
| `gettext` | B | 34 | 12 | 0 | 0 | `core/text_locale` |
| `glob` | M | 10 | 0 | 0 | 0 | `_base/fs` |
| `graphlib` | E | 10 | 0 | 0 | 0 | `vetra/std/core/algorithms/topological` |
| `grp` | B | 12 | 3 | 0 | 0 | `core/unix_services` |
| `gzip` | B | 35 | 0 | 0 | 0 | `_base/encoding` |
| `hashlib` | M | 43 | 2 | 2 | 0 | `stdlib/crypto` |
| `heapq` | M | 14 | 0 | 0 | 0 | `graphs/trees_containers` |
| `hmac` | M | 16 | 1 | 0 | 0 | `core/hash` |
| `html` | M | 55 | 0 | 0 | 0 | `stdlib/file` |
| `http` | B | 490 | 3 | 14 | 1 | `net/http_client` |
| `imaplib` | B | 136 | 0 | 3 | 0 | `core/mail_protocols` |
| `importlib` | X | 421 | 1 | 0 | 420 | `devtools/deptry` |
| `inspect` | X | 198 | 0 | 0 | 198 | `core/debug` |
| `io` | M | 174 | 4 | 2 | 0 | `_base/stdio` |
| `ipaddress` | M | 56 | 0 | 1 | 0 | `stdlib/net` |
| `itertools` | E | 22 | 0 | 0 | 0 | `_base/algorithm` |
| `json` | M | 83 | 2 | 0 | 0 | `stdlib/file` |
| `keyword` | E | 5 | 0 | 0 | 5 | `core/syntax_highlighting` |
| `linecache` | M | 8 | 0 | 0 | 0 | `_base/fs` |
| `locale` | M | 91 | 0 | 0 | 0 | `core/string/methods` |
| `logging` | M | 335 | 10 | 28 | 0 | `core/logging_lib` |
| `lzma` | B | 59 | 0 | 0 | 0 | `_base/encoding` |
| `mailbox` | B | 110 | 0 | 0 | 0 | `stdlib/net` |
| `marshal` | X | 6 | 0 | 0 | 0 | `core/serialization_marshal` |
| `math` | M | 63 | 0 | 0 | 0 | `stdlib/math` |
| `mimetypes` | B | 23 | 0 | 6 | 0 | `core/url_tools` |
| `mmap` | B | 54 | 4 | 2 | 0 | `core/clib` |
| `modulefinder` | X | 30 | 0 | 0 | 28 | `core/import_system` |
| `msvcrt` | B | 27 | 24 | 1 | 0 | `core/windows_services` |
| `multiprocessing` | B | 732 | 0 | 0 | 0 | `systems/process` |
| `netrc` | B | 4 | 1 | 1 | 0 | `core/user_credentials` |
| `nt` | B | 1 | 0 | 0 | 0 | `_base/fs` |
| `ntpath` | M | 44 | 1 | 0 | 0 | `_base/fs` |
| `nturl2path` | B | 3 | 0 | 0 | 0 | `_base/fs` |
| `numbers` | E | 19 | 0 | 0 | 0 | `stdlib/math` |
| `opcode` | X | 21 | 0 | 0 | 21 | `core/debug` |
| `operator` | E | 58 | 0 | 0 | 0 | `core/utilities` |
| `optparse` | B | 114 | 1 | 10 | 0 | `core/cli_args` |
| `os` | M | 533 | 10 | 202 | 2 | `core/os_services` |
| `pathlib` | M | 329 | 8 | 0 | 0 | `_base/fs` |
| `pdb` | X | 165 | 0 | 0 | 165 | `core/debug` |
| `pickle` | X | 112 | 0 | 68 | 0 | `core/serialization_marshal` |
| `pickletools` | X | 98 | 0 | 0 | 0 | `core/serialization_marshal` |
| `pkgutil` | X | 27 | 5 | 1 | 19 | `core/import_system` |
| `platform` | B | 42 | 2 | 21 | 0 | `core/platform_info` |
| `plistlib` | B | 34 | 0 | 0 | 0 | `stdlib/file` |
| `poplib` | B | 32 | 0 | 1 | 0 | `core/mail_protocols` |
| `posix` | B | 379 | 1 | 1 | 0 | `_base/fs` |
| `posixpath` | M | 43 | 1 | 0 | 0 | `_base/fs` |
| `pprint` | M | 13 | 0 | 1 | 0 | `core/pretty_print` |
| `profile` | X | 28 | 0 | 0 | 23 | `core/profiler` |
| `pstats` | X | 47 | 0 | 0 | 47 | `devtools/cprofile` |
| `pty` | B | 14 | 2 | 2 | 0 | `core/unix_services` |
| `pwd` | B | 15 | 3 | 0 | 0 | `core/unix_services` |
| `py_compile` | X | 8 | 0 | 3 | 5 | `core/lang_services` |
| `pyclbr` | X | 5 | 0 | 0 | 5 | `core/lang_services` |
| `pydoc` | X | 164 | 0 | 0 | 164 | `stdlib/devtools` |
| `pydoc_data` | X | 1 | 0 | 0 | 1 | - |
| `pyexpat` | B | 60 | 0 | 0 | 0 | `core/serialization_marshal` |
| `queue` | M | 43 | 0 | 0 | 0 | `core/logging_lib` |
| `quopri` | B | 16 | 0 | 0 | 0 | `core/encoding` |
| `random` | M | 63 | 0 | 0 | 0 | `stdlib/math` |
| `re` | M | 78 | 1 | 2 | 0 | `_base/re` |
| `readline` | B | 29 | 1 | 9 | 0 | `core/interactive_shell` |
| `reprlib` | E | 19 | 0 | 0 | 0 | `core/string/methods` |
| `resource` | B | 46 | 8 | 3 | 0 | `core/unix_services` |
| `rlcompleter` | X | 6 | 0 | 0 | 0 | `core/interactive_shell` |
| `runpy` | X | 4 | 0 | 0 | 2 | `core/import_system` |
| `sched` | M | 17 | 0 | 0 | 0 | `vetra/std/core/sched` |
| `secrets` | M | 16 | 0 | 0 | 0 | `stdlib/math` |
| `select` | B | 41 | 0 | 0 | 0 | `stdlib/db` |
| `selectors` | B | 29 | 0 | 0 | 0 | `_base/stdio` |
| `shelve` | X | 48 | 0 | 0 | 0 | `core/serialization_marshal` |
| `shlex` | M | 28 | 0 | 2 | 0 | `core/string/methods` |
| `shutil` | M | 30 | 0 | 0 | 0 | `_base/fs` |
| `signal` | B | 121 | 2 | 1 | 0 | `core/clib` |
| `site` | X | 26 | 0 | 3 | 0 | `core/sys_runtime` |
| `smtplib` | B | 63 | 0 | 10 | 0 | `core/mail_protocols` |
| `socket` | B | 628 | 2 | 13 | 0 | `stdlib/net` |
| `socketserver` | B | 82 | 0 | 0 | 0 | `stdlib/net` |
| `sqlite3` | B | 533 | 2 | 0 | 0 | `stdlib/db` |
| `sre_compile` | B | 103 | 0 | 2 | 0 | `_base/re` |
| `sre_constants` | B | 102 | 0 | 2 | 0 | `_base/re` |
| `sre_parse` | B | 115 | 0 | 2 | 0 | `_base/re` |
| `ssl` | B | 283 | 0 | 0 | 0 | `stdlib/crypto` |
| `stat` | M | 89 | 14 | 20 | 0 | `_base/fs` |
| `statistics` | M | 143 | 0 | 4 | 0 | `devtools/tracemalloc_timeit` |
| `string` | M | 41 | 0 | 1 | 0 | `core/string/methods` |
| `stringprep` | B | 28 | 8 | 0 | 0 | `core/text_locale` |
| `struct` | M | 16 | 0 | 0 | 0 | `core/serialization_marshal` |
| `subprocess` | B | 26 | 0 | 0 | 0 | `systems/process` |
| `symtable` | X | 72 | 0 | 2 | 70 | `core/lang_services` |
| `sys` | M | 78 | 0 | 0 | 0 | `core/hooks` |
| `sysconfig` | X | 17 | 0 | 6 | 0 | `core/sys_runtime` |
| `syslog` | B | 41 | 3 | 9 | 0 | `core/unix_services` |
| `tabnanny` | X | 21 | 0 | 1 | 20 | `core/lang_services` |
| `tarfile` | B | 149 | 0 | 0 | 0 | `stdlib/file` |
| `tempfile` | M | 42 | 0 | 2 | 0 | `_base/fs` |
| `termios` | B | 243 | 11 | 84 | 0 | `core/unix_services` |
| `textwrap` | M | 13 | 4 | 0 | 0 | `core/string/methods` |
| `threading` | M | 95 | 2 | 1 | 0 | `_base/concurrency` |
| `time` | M | 53 | 9 | 0 | 0 | `_base/time` |
| `timeit` | B | 15 | 0 | 0 | 0 | `devtools/tracemalloc_timeit` |
| `tkinter` | X | 186 | 0 | 0 | 186 | `core/builtins_ref` |
| `token` | B | 77 | 3 | 70 | 4 | `core/lang_services` |
| `tokenize` | X | 155 | 0 | 0 | 155 | `core/debug` |
| `tomllib` | M | 4 | 3 | 0 | 0 | `core/config_readers/toml_reader` |
| `trace` | X | 20 | 2 | 0 | 18 | `stdlib/math` |
| `traceback` | M | 41 | 7 | 0 | 1 | `_base/errors` |
| `tracemalloc` | X | 42 | 0 | 0 | 0 | `_base/mem` |
| `tty` | B | 254 | 6 | 93 | 0 | `core/unix_services` |
| `turtle` | X | 132 | 0 | 0 | 132 | `core/builtins_ref` |
| `types` | E | 107 | 0 | 0 | 0 | `core/future_typing_annotations` |
| `typing` | E | 200 | 5 | 1 | 0 | `core/future_typing_annotations` |
| `unicodedata` | M | 31 | 0 | 0 | 0 | `core/string/methods` |
| `unittest` | B | 540 | 2 | 4 | 0 | `core/testing` |
| `urllib` | B | 248 | 0 | 28 | 0 | `core/url_tools` |
| `uuid` | M | 42 | 15 | 12 | 0 | `core/identifiers` |
| `venv` | X | 18 | 0 | 0 | 18 | `devtools/basedpyright` |
| `warnings` | M | 14 | 0 | 0 | 0 | `core/logging_lib` |
| `wave` | B | 46 | 0 | 0 | 0 | `stdlib/graphics_flow` |
| `weakref` | M | 58 | 0 | 0 | 0 | `_base/generics` |
| `webbrowser` | B | 74 | 0 | 0 | 0 | `core/url_tools` |
| `winreg` | B | 75 | 49 | 1 | 0 | `core/windows_services` |
| `winsound` | B | 19 | 19 | 0 | 0 | `core/windows_services` |
| `wsgiref` | B | 196 | 1 | 20 | 0 | `core/http_servers` |
| `xml` | B | 1081 | 3 | 2 | 0 | `core/serialization_marshal` |
| `xmlrpc` | B | 174 | 0 | 15 | 0 | `core/http_servers` |
| `zipapp` | B | 7 | 0 | 0 | 0 | `stdlib/file` |
| `zipfile` | B | 124 | 0 | 0 | 0 | `stdlib/file` |
| `zipimport` | X | 24 | 1 | 0 | 21 | `core/import_system` |
| `zlib` | M | 30 | 0 | 0 | 0 | `_base/encoding` |
| `zoneinfo` | M | 15 | 9 | 0 | 0 | `_base/time` |

## 6. Third party libraries

### 6.1 Totals

| Rows | built | subset | stub | blocked | unmapped | ledger units | libraries named |
| --: | --: | --: | --: | --: | --: | --: | --: |
| 39446 | 35 | 19 | 7 | 1 | 39384 | 5402 | 33 |

Some rows come from owner documents or package indexes and were not checked against an installed distribution; they are not evidence of an API.

### 6.2 Policy

| Case | Treatment |
| :--- | :--- |
| pure Python distribution, statically typed enough | may be lowered as part of the unit only when its sources are vendored into the unit and pass the same rules; this is expected to be rare |
| distribution with a Vetra replacement (rule R1 of doc 11) | per symbol, as Section 1 |
| everything else | `vm_bridge` with a pinned distribution in `.venv` (`0x82` word per distribution) |
| array libraries | doc 11 Section 5 |
| installers and build tools (`setuptools`, `pip`) | not translated |

### 6.3 Largest libraries in the ledger

| Library | Rows | built | subset | First-stage treatment |
| :--- | --: | --: | --: | :--- |
| `pygments` | 14974 | 3 | 6 | `vm_bridge` |
| `rich` | 4990 | 4 | 1 | `vm_bridge` |
| `botocore` | 2810 | 6 | 0 | `vm_bridge` |
| `cryptography` | 2533 | 12 | 1 | `vm_bridge` |
| `jinja2` | 1874 | 4 | 0 | `vm_bridge` |
| `setuptools` | 1773 | 0 | 0 | not translated |
| `pyyaml` | 1286 | 0 | 1 | `vm_bridge` |
| `markdown-it-py` | 1221 | 0 | 4 | `vm_bridge` |
| `urllib3` | 1083 | 0 | 0 | `vm_bridge` |
| `click` | 865 | 0 | 0 | `vm_bridge` |
| `pyasn1` | 849 | 0 | 0 | `vm_bridge` |
| `s3transfer` | 606 | 0 | 0 | `vm_bridge` |
| `(index only)` | 576 | 0 | 0 | `vm_bridge` |
| `more-itertools` | 524 | 0 | 4 | `vm_bridge` |
| `boto3` | 506 | 0 | 0 | `vm_bridge` |
| `requests` | 487 | 0 | 0 | `vm_bridge` |
| `pyopenssl` | 485 | 0 | 0 | `vm_bridge` |
| `python-dateutil` | 391 | 0 | 0 | `vm_bridge` |
| `packaging` | 378 | 0 | 0 | `vm_bridge` |
| `pyjwt` | 296 | 0 | 0 | `vm_bridge` |
| `typing-extensions` | 218 | 3 | 1 | `vm_bridge` |
| `wheel` | 161 | 3 | 1 | not translated |
| `configobj` | 118 | 0 | 0 | `vm_bridge` |
| `jmespath` | 103 | 0 | 0 | `vm_bridge` |
| `idna` | 78 | 0 | 0 | `vm_bridge` |
| `attrs` | 76 | 0 | 0 | `vm_bridge` |
| `scipy` | 59 | 0 | 0 | `vm_bridge` |
| `diskcache` | 27 | 0 | 0 | `vm_bridge` |
| `aiocache` | 23 | 0 | 0 | `vm_bridge` |
| `transformers` | 20 | 0 | 0 | `vm_bridge` |
| `jax` | 19 | 0 | 0 | `vm_bridge` |
| `cachetools` | 18 | 0 | 0 | `vm_bridge` |
| `requests-cache` | 12 | 0 | 0 | `vm_bridge` |
| `certifi` | 7 | 0 | 0 | `vm_bridge` |
