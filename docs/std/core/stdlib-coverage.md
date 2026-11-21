# Python standard library coverage (PDF "Python Standard and Core Libraries")

- **NOTE**: Source: the owner PDF (33 pages). Pages 1 and 2 list the Python standard library (about 290 modules) and 60 third-party Python libraries; pages 3 to 33 repeat the same question for other ecosystems (C and C++, Rust, Go, Java, JavaScript, TypeScript, Fortran and further). This pass works the Python standard library list of page 1 and 2 in the PDF's grouping; the other lists are not Python and stay open (section 4).
- **NOTE**: How the table was made: the public names of every module were enumerated with a private CPython 3.14 oracle (outside the repository) and compared with the backticked names in `docs/std/**`. "Names missing" is `missing/total` of that census (constants in tables are often counted as missing when they are listed without backticks, so the number is an upper bound). The built code for a module exists when a folder of the main doc's name exists under `vetra/std`.

## 1. Built in this pass (doc + code + small tests, `tests/stdlib/misc_modules`)

| Library | Doc | Code | Test cases | Status |
| :--- | :--- | :--- | :--- | :--- |
| `graphlib` | `std-algorithms-library.md` (section 53) | `vetra/std/core/algorithms/topological` | `topological_sorter_basic` (oracle CPython: order, cycle lists) | built, int64 nodes |
| `sched` | `std-sched-library.md` | `vetra/std/core/sched` | `sched_basic` (oracle CPython, scripted clock) | built, int64 ticks and argument |
| `contextvars` | `std-contextvars-library.md` | `vetra/std/core/contextvars` | `contextvars_basic` | built; `Context.run` stub |
| `configparser` | `std-config-readers-library.md` | `vetra/std/core/config_readers` | `config_readers/basic`, `ini_extras` (oracle CPython) | subset; both interpolations, getfloat, items, write built; proxies out of scope |
| `html.entities` | `std-html-entities-library.md` | `vetra/std/core/html_entities` | `html_entities_basic` (252 names checked) | built; `html5` table stub |
| `tomllib` | `std-config-readers-library.md` | `vetra/std/core/config_readers` | `toml_scalars`, `toml_tree`, `toml_documents`, `toml_invalid`, `toml_hostile` (oracle CPython) | built |
| `zoneinfo` | `std-zoneinfo-library.md` | `vetra/std/core/zoneinfo` | `vetra/tests/stdlib/core/zoneinfo` (oracle GNU date, zic, CPython zoneinfo) | built |
| `annotationlib` | `std-annotationlib-library.md` | `vetra/std/core/annotationlib` | `vetra/tests/stdlib/core/annotationlib` (oracle CPython) | built over text annotations; code object helpers out of scope |
| `cmath` | `std-cmath-library.md` | existing `vetra/std/core/scalar_dtypes` | existing complex tests | name map only, no duplicate module |

Gate: `sh vetra/tests/stdlib/misc_modules/run.sh` (6 cases pass, path B skipped as in the other suites).

## 2. Library by library table (all Python standard library modules of the PDF)

Status words: `doc+code (names listed)` the module has a doc and a code folder, the column "names missing" says how many public names the doc does not mention; `doc only, code remaining` the doc exists, no code folder of that name; `no doc: remaining` nothing covers it yet.

| Python module | Main doc (docs/std) | Code folder (vetra/std) | Tests (vetra/tests/stdlib) | Names missing from docs (census) | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `string` | core/std-string-methods-library.md | core/string/methods | string_methods | 0/12 | doc+code (names listed) |
| `re` | core/std-regex-library.md | core/regex | regex | 9/31 | doc+code (names listed) |
| `difflib` | core/std-string-methods-library.md | core/string/methods | string_methods | 0/12 | doc+code (names listed) |
| `textwrap` | core/std-string-methods-library.md | core/string/methods | string_methods | 0/6 | doc+code (names listed) |
| `unicodedata` | core/std-string-methods-library.md | core/string/methods | string_methods | 1/16 | doc+code (names listed) |
| `stringprep` | core/std-text-locale-library.md | core/text_locale | - | 7/27 | doc+code (names listed) |
| `readline` | core/std-interactive-shell-library.md | core/interactive_shell | interactive_shell | n/a/? | doc+code (names listed) |
| `rlcompleter` | core/std-interactive-shell-library.md | core/interactive_shell | interactive_shell | 0/1 | doc+code (names listed) |
| `json` | file/std-file-json-jsonl-library.md | file/json_jsonl | - | 0/7 | doc+code (names listed) |
| `csv` | file/std-file-csv-tsv-library.md | file/csv_tsv | - | 4/21 | doc+code (names listed) |
| `configparser` | core/std-config-readers-library.md | core/config_readers | misc_modules | 0 (new this pass) | subset built |
| `tomllib` | core/std-config-readers-library.md | core/config_readers | misc_modules | 0 (new this pass) | built |
| `xml.etree.ElementTree` | file/std-file-xml-html-library.md | file/xml_html | - | 7/26 | doc+code (names listed) |
| `xml.dom.minidom` | none | - | - | 24/36 | no doc: remaining |
| `xml.dom.pulldom` | file/std-file-xml-html-library.md | file/xml_html | - | 0/16 | doc+code (names listed) |
| `xml.sax` | file/std-file-xml-html-library.md | file/xml_html | - | 0/12 | doc+code (names listed) |
| `xml.parsers.expat` | file/std-file-xml-html-library.md | file/xml_html | - | 3/16 | doc+code (names listed) |
| `html` | core/std-html-entities-library.md | core/html_entities | - | 0/2 | doc+code (names listed) |
| `html.parser` | file/std-file-xml-html-library.md | file/xml_html | - | 0/1 | doc+code (names listed) |
| `html.entities` | core/std-html-entities-library.md | core/html_entities | misc_modules | 0 (new this pass) | built (html5 table stub) |
| `pickle` | file/std-file-sqlite-hdf5-binary-library.md | - | - | 44/82 | doc only, code remaining |
| `copyreg` | core/std-serialization-and-marshal-library.md | - | - | 3/5 | doc only, code remaining |
| `shelve` | file/std-file-sqlite-hdf5-binary-library.md | - | - | 0/4 | doc only, code remaining |
| `marshal` | core/std-serialization-and-marshal-library.md | - | - | 0/5 | doc only, code remaining |
| `plistlib` | file/std-file-xml-html-library.md | file/xml_html | - | 1/8 | doc+code (names listed) |
| `netrc` | core/std-user-credentials-library.md | core/user_credentials | - | 0/2 | doc+code (names listed) |
| `mailbox` | systems/std-ring0-synchronizers-library.md | - | - | 0/17 | doc only, code remaining |
| `mimetypes` | core/std-url-tools-library.md | core/url_tools | - | 0/14 | doc+code (names listed) |
| `email` | core/std-mail-protocols-library.md | core/mail_protocols | - | 3/17 | doc+code (names listed) |
| `base64` | core/std-encoding-library.md | core/encoding | encoding | 0/22 | doc+code (names listed) |
| `binascii` | core/std-hash-library.md | core/hash | hash | 0/14 | doc+code (names listed) |
| `quopri` | core/std-encoding-library.md | core/encoding | encoding | 1/4 | doc+code (names listed) |
| `datetime` | core/std-time-library.md | core/time | time | 2/9 | doc+code (names listed) |
| `zoneinfo` | core/std-zoneinfo-library.md | core/zoneinfo | zoneinfo | 0 (new this pass) | built |
| `calendar` | core/std-time-library.md | core/time | time | 15/45 | doc+code (names listed) |
| `collections` | core/std-data-structures-library.md | core/data_structures | data_structures | 0/9 | doc+code (names listed) |
| `heapq` | graphs/std-data-structures-library.md | graphs/trees_containers | - | 0/13 | doc+code (names listed) |
| `bisect` | core/std-algorithms-library.md | core/algorithms | - | 0/6 | doc+code (names listed) |
| `array` | dsa/std-data-structures-library.md | dsa/dsa | dsa | 0/3 | doc+code (names listed) |
| `weakref` | core/std-higher-order-functions-library.md | core/higher_order_functions | - | 2/13 | doc+code (names listed) |
| `types` | core/std-future-typing-annotations-library.md | core/future_typing_annotations | - | 6/33 | doc+code (names listed) |
| `copy` | core/std-io-library.md | core/io | io | 0/4 | doc+code (names listed) |
| `pprint` | core/std-pretty-print-library.md | core/pretty_print | - | 0/7 | doc+code (names listed) |
| `enum` | core/std-text-locale-library.md | core/text_locale | - | 0/30 | doc+code (names listed) |
| `graphlib` | core/std-algorithms-library.md | core/algorithms/topological | misc_modules | 0 (new this pass) | built |
| `dataclasses` | file/std-file-json-jsonl-library.md | file/json_jsonl | - | 0/13 | doc+code (names listed) |
| `typing` | core/std-future-typing-annotations-library.md | core/future_typing_annotations | - | 6/105 | doc+code (names listed) |
| `annotationlib` | core/std-annotationlib-library.md | core/annotationlib | annotationlib | 0 (new this pass) | built over text annotations |
| `math` | math/std-math-library.md | math/math | math | 2/62 | doc+code (names listed) |
| `math.integer` | none | - | math | n/a/? | no doc: remaining |
| `cmath` | core/std-cmath-library.md | core/complex | complex | 0 (mapped this pass) | doc (map) + existing code |
| `decimal` | core/std-string-methods-library.md | core/string/methods | string_methods | 20/39 | doc+code (names listed) |
| `fractions` | math/std-numerics-library.md | math/numerics/base | - | 0/1 | doc+code (names listed) |
| `random` | math/std-numerics-library.md | math/numerics/base | - | 2/26 | doc+code (names listed) |
| `statistics` | devtools/std-tracemalloc-timeit-library.md | devtools/tracemalloc_timeit | tracemalloc_timeit | 0/22 | doc+code (names listed) |
| `numbers` | math/std-numerics-library.md | math/numerics/base | - | 0/5 | doc+code (names listed) |
| `itertools` | core/std-algorithms-library.md | - | - | 0/20 | doc only, code remaining |
| `functools` | cache/std-cache-library.md | cache/cache | cache | 0/15 | doc+code (names listed) |
| `operator` | core/std-utilities-library.md | core/utilities | utilities | 0/57 | doc+code (names listed) |
| `contextlib` | core/std-higher-order-functions-library.md | core/higher_order_functions | - | 0/14 | doc+code (names listed) |
| `contextvars` | core/std-contextvars-library.md | core/contextvars | misc_modules | 0 (new this pass) | built (run stub) |
| `io` | core/std-io-library.md | core/io | io | 5/24 | doc+code (names listed) |
| `pathlib` | core/std-fs-library.md | core/fs | fs | 5/7 | doc+code (names listed) |
| `os` | core/std-os-services-library.md | core/os_services | - | 204/393 | doc+code (names listed) |
| `os.path` | core/std-os-services-library.md | core/os_services | - | 14/42 | doc+code (names listed) |
| `fileinput` | file/std-file-text-markdown-library.md | file/text_markdown | - | 3/12 | doc+code (names listed) |
| `stat` | core/std-fs-library.md | core/fs | - | 84/88 | doc+code (names listed) |
| `filecmp` | core/std-fs-library.md | core/fs | - | 1/5 | doc+code (names listed) |
| `tempfile` | core/std-fs-library.md | core/fs | fs | 5/13 | doc+code (names listed) |
| `glob` | core/std-fs-library.md | core/fs | fs | 0/4 | doc+code (names listed) |
| `fnmatch` | core/std-string-methods-library.md | core/string/methods | string_methods | 0/5 | doc+code (names listed) |
| `linecache` | core/std-fs-library.md | core/fs | - | 0/4 | doc+code (names listed) |
| `shutil` | core/std-fs-library.md | core/fs | fs | 7/25 | doc+code (names listed) |
| `mmap` | core/std-clib-library.md | core/clib | clib | 32/37 | doc+code (names listed) |
| `sqlite3` | file/std-file-sqlite-hdf5-binary-library.md | - | - | 155/210 | doc only, code remaining |
| `dbm` | db/std-db-nosql-library.md | db/nosql | - | 0/3 | doc+code (names listed) |
| `compression.zstd` | file/std-file-archive-bundle-library.md | file/archive_bundle | - | n/a/? | doc+code (names listed) |
| `zlib` | core/std-compress-library.md | core/compress | compress | 23/29 | doc+code (names listed) |
| `gzip` | core/std-compress-library.md | core/compress | compress | 1/5 | doc+code (names listed) |
| `bz2` | core/std-compress-library.md | core/compress | compress | 2/6 | doc+code (names listed) |
| `lzma` | core/std-compress-library.md | core/compress | compress | 30/36 | doc+code (names listed) |
| `zipfile` | file/std-file-archive-bundle-library.md | file/archive_bundle | - | 8/14 | doc+code (names listed) |
| `tarfile` | file/std-file-archive-bundle-library.md | file/archive_bundle | - | 14/25 | doc+code (names listed) |
| `concurrent.futures` | core/std-concurrency-library.md | core/concurrency | - | 3/14 | doc+code (names listed) |
| `subprocess` | systems/std-process-library.md | systems/process | - | 6/14 | doc+code (names listed) |
| `sched` | core/std-sched-library.md | core/sched | misc_modules | 0 (new this pass) | built |
| `queue` | core/std-logging-lib-library.md | core/logging_lib | - | 0/7 | doc+code (names listed) |
| `threading` | core/std-concurrency-library.md | core/concurrency | - | 1/28 | doc+code (names listed) |
| `multiprocessing` | systems/std-process-library.md | systems/process | - | 16/37 | doc+code (names listed) |
| `asyncio` | core/std-routines-library.md | core/routines | - | 38/95 | doc+code (names listed) |
| `signal` | core/std-clib-library.md | core/clib | clib | 39/69 | doc+code (names listed) |
| `socket` | net/std-net-library.md | net/net | net | 420/503 | doc+code (names listed) |
| `ssl` | crypto/std-crypto-secure-transport-library.md | crypto/secure_transport | - | 94/132 | doc+code (names listed) |
| `select` | db/std-db-orm-library.md | db/orm | - | 26/33 | doc+code (names listed) |
| `selectors` | core/std-io-library.md | core/io | io | 6/15 | doc+code (names listed) |
| `ipaddress` | net/std-net-library.md | net/net | net | 0/19 | doc+code (names listed) |
| `http.client` | net/std-net-library.md | net/http_client | - | 0/19 | doc+code (names listed) |
| `http.server` | core/std-http-servers-library.md | core/http_servers | - | 0/7 | doc+code (names listed) |
| `http.cookies` | core/std-http-servers-library.md | core/http_servers | - | 0/3 | doc+code (names listed) |
| `http.cookiejar` | net/std-net-library.md | net/http_client | - | 0/8 | doc+code (names listed) |
| `urllib.request` | core/std-url-tools-library.md | core/url_tools | - | 0/32 | doc+code (names listed) |
| `urllib.parse` | core/std-url-tools-library.md | core/url_tools | - | 0/21 | doc+code (names listed) |
| `urllib.error` | core/std-url-tools-library.md | core/url_tools | - | 0/3 | doc+code (names listed) |
| `urllib.robotparser` | core/std-url-tools-library.md | core/url_tools | - | 0/1 | doc+code (names listed) |
| `ftplib` | core/std-legacy-net-clients-library.md | core/legacy_net_clients | - | 1/7 | doc+code (names listed) |
| `poplib` | core/std-mail-protocols-library.md | core/mail_protocols | - | 0/3 | doc+code (names listed) |
| `imaplib` | core/std-mail-protocols-library.md | core/mail_protocols | - | 0/7 | doc+code (names listed) |
| `smtplib` | core/std-mail-protocols-library.md | core/mail_protocols | - | 9/14 | doc+code (names listed) |
| `uuid` | core/std-identifiers-library.md | core/identifiers | - | 2/27 | doc+code (names listed) |
| `socketserver` | net/std-net-library.md | net/net | net | 0/18 | doc+code (names listed) |
| `xmlrpc` | core/std-http-servers-library.md | core/http_servers | - | n/a/? | doc+code (names listed) |
| `xmlrpc.client` | core/std-http-servers-library.md | core/http_servers | - | 2/53 | doc+code (names listed) |
| `xmlrpc.server` | core/std-http-servers-library.md | core/http_servers | - | 1/29 | doc+code (names listed) |
| `webbrowser` | core/std-url-tools-library.md | core/url_tools | - | 0/6 | doc+code (names listed) |
| `wsgiref` | core/std-http-servers-library.md | core/http_servers | - | n/a/? | doc+code (names listed) |
| `hashlib` | crypto/std-crypto-primitives-library.md | crypto/primitives | - | 14/19 | doc+code (names listed) |
| `hmac` | crypto/std-crypto-library.md | - | - | 3/7 | doc only, code remaining |
| `secrets` | crypto/std-crypto-library.md | - | - | 3/8 | doc only, code remaining |
| `sys` | core/std-hooks-library.md | core/hooks | - | 1/79 | doc+code (names listed) |
| `sysconfig` | core/std-sys-runtime-library.md | core/sys_runtime | - | 0/11 | doc+code (names listed) |
| `builtins` | devtools/std-icecream-library.md | devtools/icecream | icecream | 1/150 | doc+code (names listed) |
| `__main__` | core/std-sys-runtime-library.md | core/sys_runtime | - | n/a/? | doc+code (names listed) |
| `warnings` | ml-dl/std-deep-learning-library.md | - | - | 0/9 | doc only, code remaining |
| `atexit` | core/std-hooks-library.md | core/hooks | - | 0/2 | doc+code (names listed) |
| `traceback` | core/std-errors-library.md | core/errors | - | 0/20 | doc+code (names listed) |
| `gc` | core/std-hooks-library.md | core/hooks | - | 0/25 | doc+code (names listed) |
| `inspect` | core/std-debug-library.md | core/debug | debug | 44/107 | doc+code (names listed) |
| `site` | core/std-sys-runtime-library.md | core/sys_runtime | - | 3/31 | doc+code (names listed) |
| `platform` | core/std-platform-info-library.md | core/platform_info | - | 2/36 | doc+code (names listed) |
| `errno` | core/std-clib-library.md | core/clib | clib | 81/135 | doc+code (names listed) |
| `ctypes` | core/std-native-ffi-library.md | core/native_ffi | - | 11/76 | doc+code (names listed) |
| `msvcrt` | core/std-windows-services-library.md | core/windows_services | - | n/a/? | doc+code (names listed) |
| `winreg` | core/std-windows-services-library.md | core/windows_services | - | n/a/? | doc+code (names listed) |
| `winsound` | core/std-windows-services-library.md | core/windows_services | - | n/a/? | doc+code (names listed) |
| `pwd` | core/std-unix-services-library.md | core/unix_services | - | 2/4 | doc+code (names listed) |
| `grp` | core/std-unix-services-library.md | core/unix_services | - | 2/4 | doc+code (names listed) |
| `termios` | core/std-unix-services-library.md | core/unix_services | - | 231/242 | doc+code (names listed) |
| `tty` | core/std-unix-services-library.md | core/unix_services | - | 2/4 | doc+code (names listed) |
| `pty` | core/std-unix-services-library.md | core/unix_services | - | 0/3 | doc+code (names listed) |
| `fcntl` | core/std-fs-library.md | core/fs | fs | 69/75 | doc+code (names listed) |
| `resource` | core/std-unix-services-library.md | core/unix_services | - | 18/27 | doc+code (names listed) |
| `syslog` | core/std-unix-services-library.md | core/unix_services | - | 32/40 | doc+code (names listed) |
| `logging` | core/std-logging-lib-library.md | core/logging_lib | - | 0/45 | doc+code (names listed) |
| `logging.config` | core/std-logging-lib-library.md | core/logging_lib | - | 1/27 | doc+code (names listed) |
| `logging.handlers` | core/std-logging-lib-library.md | core/logging_lib | - | 0/31 | doc+code (names listed) |
| `faulthandler` | core/std-errors-library.md | core/errors | - | 0/9 | doc+code (names listed) |
| `pdb` | core/std-debug-library.md | core/debug | debug | 2/11 | doc+code (names listed) |
| `bdb` | devtools/std-pdb-library.md | devtools/pdb | pdb | 0/3 | doc+code (names listed) |
| `profile` | core/std-profiler-library.md | core/profiler | profiler | 0/3 | doc+code (names listed) |
| `cProfile` | core/std-profiling-and-inspection-library.md | - | - | 0/3 | doc only, code remaining |
| `pstats` | devtools/std-cprofile-library.md | devtools/cprofile | cprofile | 0/4 | doc+code (names listed) |
| `timeit` | devtools/std-tracemalloc-timeit-library.md | devtools/tracemalloc_timeit | tracemalloc_timeit | 1/4 | doc+code (names listed) |
| `trace` | math/std-linalg-vectors-matrices-library.md | math/linalg/vectors_matrices | trace | 0/2 | doc+code (names listed) |
| `tracemalloc` | core/std-profiling-and-inspection-library.md | - | - | 11/26 | doc only, code remaining |
| `unittest` | core/std-testing-library.md | core/testing | testing | 0/22 | doc+code (names listed) |
| `unittest.mock` | core/std-testing-library.md | core/testing | testing | 0/16 | doc+code (names listed) |
| `doctest` | core/std-testing-library.md | core/testing | testing | 0/33 | doc+code (names listed) |
| `pydoc` | devtools/std-devtools-cli-library.md | devtools/cli | - | 0/1 | doc+code (names listed) |
| `tabnanny` | core/std-lang-services-library.md | core/lang_services | - | 0/3 | doc+code (names listed) |
| `pyclbr` | core/std-lang-services-library.md | core/lang_services | - | 0/4 | doc+code (names listed) |
| `py_compile` | core/std-lang-services-library.md | core/lang_services | - | 0/4 | doc+code (names listed) |
| `compileall` | core/std-lang-services-library.md | core/lang_services | - | 0/3 | doc+code (names listed) |
| `dis` | core/std-lang-services-library.md | core/lang_services | - | 0/27 | doc+code (names listed) |
| `code` | core/std-errors-library.md | - | - | 0/4 | doc only, code remaining |
| `codeop` | core/std-interactive-shell-library.md | core/interactive_shell | interactive_shell | 0/3 | doc+code (names listed) |
| `symtable` | core/std-lang-services-library.md | core/lang_services | - | 0/6 | doc+code (names listed) |
| `token` | net/std-net-library.md | net/http_client | - | 62/76 | doc+code (names listed) |
| `keyword` | core/std-syntax-highlighting-library.md | core/syntax_highlighting | syntax_highlighting | 0/4 | doc+code (names listed) |
| `tokenize` | ml-dl/std-deep-learning-library.md | - | - | 62/83 | doc only, code remaining |
| `ast` | devtools/std-ast-library.md | - | - | 93/153 | doc only, code remaining |
| `importlib` | devtools/std-deptry-library.md | devtools/deptry | deptry | 0/4 | doc+code (names listed) |
| `importlib.metadata` | devtools/std-deptry-library.md | devtools/deptry | deptry | 0/12 | doc+code (names listed) |
| `importlib.resources` | none | - | - | 0/12 | no doc: remaining |
| `importlib.machinery` | none | - | - | 0/17 | no doc: remaining |
| `importlib.util` | none | - | - | 0/12 | no doc: remaining |
| `pkgutil` | core/std-import-system-library.md | core/import_system | - | 0/8 | doc+code (names listed) |
| `modulefinder` | core/std-import-system-library.md | core/import_system | - | 0/13 | doc+code (names listed) |
| `runpy` | core/std-import-system-library.md | core/import_system | - | 0/2 | doc+code (names listed) |
| `zipimport` | core/std-import-system-library.md | core/import_system | - | 0/2 | doc+code (names listed) |
| `venv` | devtools/std-basedpyright-library.md | devtools/basedpyright | basedpyright | 0/13 | doc+code (names listed) |
| `ensurepip` | core/std-import-system-library.md | core/import_system | - | 0/2 | doc+code (names listed) |
| `zipapp` | file/std-file-archive-bundle-library.md | file/archive_bundle | - | 0/3 | doc+code (names listed) |
| `gettext` | core/std-text-locale-library.md | core/text_locale | - | 0/16 | doc+code (names listed) |
| `locale` | core/std-string-methods-library.md | core/string/methods | string_methods | 0/23 | doc+code (names listed) |
| `tkinter` | core/std-builtins-ref-library.md | core/builtins_ref | - | n/a/? | doc+code (names listed) |
| `tkinter.ttk` | none | - | - | n/a/? | no doc: remaining |
| `tkinter.scrolledtext` | none | - | - | n/a/? | no doc: remaining |
| `tkinter.messagebox` | none | - | - | n/a/? | no doc: remaining |
| `turtle` | core/std-builtins-ref-library.md | core/builtins_ref | - | 0/-1 | doc+code (names listed) |

## 3. Largest remaining name groups (from the census, for the extension pass)

Constant tables that the docs do not list name by name: `socket` (AF_*, SO_*, IPPROTO_* about 420), `termios` (B*, about 230), `os` (CLD_*, O_*, W*, about 200), `sqlite3` (SQLITE_* result codes, about 155), `ssl` (ALERT_DESCRIPTION_*, about 90), `ast` (node classes, about 90), `stat` (FILE_ATTRIBUTE_*, about 84), `errno` (about 80 names), `fcntl` (about 70), `token` and `tokenize` token names (about 60 each), `pickle` opcodes (about 44), `inspect` CO_* and state constants (about 44), `signal` (about 39), `asyncio` (38), `mmap` MADV_* (32), `syslog` LOG_* (32), `lzma` FILTER_*/CHECK_* (30), `select` EPOLL* (26), `xml.dom.minidom` node classes (24), `zlib` Z_* (23), `decimal` contexts and traps (20), `codecs` BOM_* (20), `resource` RLIMIT_* (18), `multiprocessing` (16), `calendar` month and day names (15), `os.path` (14), `tarfile` errors and formats (14), `hashlib` constructors (14), `tracemalloc` (11), `re` flags (9), `smtplib` exceptions (9), `zipfile` constants (8). These are table extensions of existing docs (add-only rows plus constants in the module) and are the next batch.

Modules with no or thin doc: `xml.dom.minidom` full node classes, `math.integer` (3.15 addition), `importlib.resources`, `importlib.machinery`, `importlib.util`, the `tkinter` family (decision: out of scope, GUI toolkit; `std/devtools/gui` is the native equivalent), `turtle` (same), `pydoc`, `unittest.mock`, `doctest`, `shelve`, `dbm`, `plistlib`, `copyreg`, `tempfile` code (doc in `std-fs-library.md` only), `venv`, `ensurepip`, `zipapp`, `modulefinder`, `msvcrt`, `winsound` (Windows only decision entries exist in `std-windows-services-library.md`).

## 4. Not done in this pass

- Third-party Python libraries of the PDF (requests, numpy, pandas, torch, fastapi, and so on): covered, where at all, by the `backend`, `ml-dl`, `db`, `file`, `cache`, `devtools` doc sets; the debugging libraries (ipdb, icecream, pysnooper, pudb, debugpy, rich) belong to the other agent's `docs/std/devtools` work.
- The C and C++, Rust, Go, Java, JavaScript, TypeScript and Fortran lists (PDF pages 6 to 33) were not worked: they are not Python libraries and would need their own mapping documents.
- Rigorous tests for every module: the final pass (this pass has small known-answer cases only).

## 5. Libraries of the other PDF lists, by function module

- **NOTE**: Pages 3 to 33 list third-party Python libraries and the standard and core libraries of C, C++, Rust, Go, Java, JavaScript, TypeScript and Fortran. Libraries doing the same job from any language map to ONE function-named module; brand names appear only in doc text. Status: `covered` an existing function module and doc handle the job; `NEW` built in the latest passes; `partial` names what remains. Every library name of the inventory (about 900) now occurs in a mapping table of a `docs/std` document (case-insensitive text check, 0 names without a row).

| Function module (area) | Doc (docs/std) | Code (vetra/std) | Status | Brand names in docs |
| :--- | :--- | :--- | :--- | :--- |
| `http_client` | net/std-net-library.md | net/http_client | covered | 19/19 |
| `web_server` | backend/std-backend-api-library.md | backend/api | covered (servers in core/std-http-servers-library.md) | 41/41 |
| `schema_validation` | core/std-schema-rules-library.md | core/schema_rules | NEW this pass: rule engine; regex, formats, nested shapes stubs | 16/16 |
| `data_arrays` | math/std-linalg-tensors-library.md | math/linalg/tensors | covered | 7/7 |
| `dataframes` | db/std-dataframe-library.md | db/dataframe | covered | 12/12 |
| `distributed_compute` | backend/std-backend-workers-library.md | backend/workers | covered (workflow orchestrators partial) | 13/13 |
| `symbolic_math` | math/std-advanced-math-library.md | math/advanced_math/float | covered (arbitrary precision: core/scalar_dtypes, fraction) | 5/5 |
| `gpu_arrays` | ml-dl/std-deep-learning-library.md | ml_dl/deep_learning | covered (device arrays) | 2/2 |
| `plotting` | graphics-flow/std-charts-library.md | graphics_flow/charts | NEW this pass: scale, histogram, bar, line, scatter, heat map; rest stubs | 13/13 |
| `dashboards` | file/std-notebook-cells-library.md | file/notebook_cells | NEW this pass for notebooks (cells, execution order); app frameworks mapped to backend fullstack | 12/12 |
| `classical_ml` | ml-dl/std-machine-learning-library.md | ml_dl/machine_learning/estimator | covered by family docs (trees, linear, unsupervised, preprocessing, eval) | 35/35 |
| `deep_learning` | ml-dl/std-deep-learning-library.md | ml_dl/deep_learning | covered | 20/20 |
| `nlp_llm` | ml-dl/std-deep-learning-library.md | ml_dl/deep_learning | covered (llm serving, agents, langchain docs) | 37/37 |
| `vector_search` | db/std-vector-index-library.md | db/vector_index | NEW this pass: exact index; approximate indexes and service clients stubs | 14/14 |
| `vision_audio` | ml-dl/std-deep-learning-library.md | ml_dl/deep_learning | covered at domain level, library rows remaining | 13/13 |
| `experiment_tracking` | ml-dl/std-machine-learning-library.md | ml_dl/machine_learning/base | partial: tracking and evaluation harness rows remaining | 11/11 |
| `model_serving` | ml-dl/std-deep-learning-library.md | ml_dl/deep_learning | covered | 11/11 |
| `cli_framework` | core/std-cli-args-library.md | core/cli_args | covered | 13/13 |
| `terminal_output` | core/std-pretty-print-library.md | core/pretty_print | covered (progress bars and tables in devtools tui) | 13/13 |
| `config_loading` | file/std-file-yaml-toml-ini-library.md | file/yaml_toml_ini | partial: dotenv and layered config rows remaining; INI reader built in core/config_readers | 9/9 |
| `date_time_libs` | core/std-time-library.md | core/time | covered by civil time, zones pending | 9/9 |
| `retry_resilience` | backend/std-backend-workers-library.md | backend/workers | covered (retry and backoff in the workers and sync docs) | 2/2 |
| `iteration_utils` | core/std-algorithms-library.md | core/algorithms | covered (sorted containers: dsa containers) | 9/9 |
| `logging_observability` | core/std-logging-lib-library.md | core/logging_lib | covered (tracing: loom observability) | 20/20 |
| `test_runner` | core/std-testing-library.md | core/testing | covered | 40/40 |
| `code_quality` | core/std-lint-and-analysis-library.md | core/lint_analysis | covered | 14/14 |
| `packaging_build` | loom/std-loom-build-deploy-library.md | loom/build_deploy | covered (installer in platform) | 19/19 |
| `orm_sql` | db/std-db-orm-library.md | db/orm | covered | 38/38 |
| `key_value_stores` | db/std-db-nosql-library.md | db/nosql | covered | 19/19 |
| `document_stores` | db/std-db-nosql-library.md | db/nosql | covered | 7/7 |
| `timeseries_stores` | db/std-time-series-library.md | db/time_series | NEW this pass: buckets, resampling, line protocol | 2/2 |
| `html_xml_parsing` | file/std-file-xml-html-library.md | file/xml_html | covered | 12/12 |
| `browser_automation` | net/std-net-library.md | net/browser_scraping | covered | 4/4 |
| `pdf_office` | file/std-file-pdf-docx-library.md | file/pdf_docx | covered | 15/15 |
| `markup_templates` | file/std-file-text-markdown-library.md | file/text_markdown | covered | 7/7 |
| `config_formats` | file/std-file-json-jsonl-library.md | file/json_jsonl | covered (yaml toml in file/yaml_toml_ini) | 24/24 |
| `binary_formats` | core/std-serialization-and-marshal-library.md | core/serialization_marshal | covered | 11/11 |
| `columnar_lakehouse` | file/std-lakehouse-tables-library.md | file/lakehouse_tables | NEW this pass for table formats (snapshots); parquet files in file/parquet_arrow | 4/4 |
| `scientific_storage` | file/std-file-sqlite-hdf5-binary-library.md | file/sqlite_hdf_five_binary | covered | 7/7 |
| `geospatial` | file/std-geospatial-formats-library.md | file/geospatial_formats | NEW this pass: geohash, text points, tiff and shapefile headers; projections stubs | 9/9 |
| `graph_analysis` | graphs/std-algorithms-library.md | graphs/algorithms | covered | 4/4 |
| `archive_compression` | core/std-compress-library.md | core/compress | covered (archive bundle in file/archive_bundle) | 11/11 |
| `image_audio_3d` | file/std-model-formats-library.md | file/model_formats | NEW this pass: mesh and drawing headers; image and audio in file/media_formats | 9/9 |
| `filesystem_abstraction` | file/std-object-store-library.md | file/object_store | NEW this pass (object stores); local files core/fs; user directories core/application_dirs | 13/13 |
| `cloud_storage_sdk` | file/std-object-store-library.md | file/object_store | NEW this pass: uris, listing, multipart plans; sdk calls stubs | 10/10 |
| `container_orchestration` | systems/std-container-images-library.md | systems/container_images | NEW this pass: image references, digests, quantities; engine calls stubs | 6/6 |
| `remote_execution` | net/std-remote-shell-library.md | net/remote_shell | NEW this pass: targets, host patterns, quoting; protocol stubs | 7/7 |
| `crypto_tls` | crypto/std-crypto-secure-transport-library.md | crypto/secure_transport | covered | 19/19 |
| `network_packets` | net/std-message-queue-library.md | net/message_queue | NEW this pass: queue delivery semantics; packet crafting and rpc stubs | 17/17 |
| `concurrency_runtime` | core/std-concurrency-library.md | core/concurrency | covered | 16/16 |
| `error_handling` | core/std-errors-library.md | core/errors | covered | 6/6 |
| `rust_macros` | core/std-higher-order-functions-library.md | core/higher_order_functions | covered (derive and attribute macros); compiler plugin API out of scope | 8/8 |
| `random_text_utils` | core/std-regex-library.md | core/regex | covered; short ids built as core/identifiers | 12/12 |
| `gui_graphics` | graphics-flow/std-graphics-library.md | graphics_flow/graphics | covered | 11/11 |
| `linear_algebra_native` | math/std-linalg-decompositions-solvers-library.md | math/linalg/decompositions_solvers | covered | 13/13 |
| `fortran_ecosystem` | math/std-numerics-library.md | math/numerics/base | partial: Fortran bit intrinsics built as core/bit_fields; module-level libraries mapped to numerics, strings, testing | 8/8 |

### 5.1 Standard and core libraries of the non-Python languages (area level)

| Area (sources) | Function module | Status |
| :--- | :--- | :--- |
| Collections and containers: C++ `<vector> <deque> <list> <map> <set> <queue> <stack> <array> <span> <mdspan> <hive> <inplace_vector>`, Rust `Vec HashMap BTreeMap VecDeque BinaryHeap LinkedList`, Go `container/heap list ring`, `slices maps`, Java `java.util` collections, JS `Array Map Set WeakMap WeakSet`, Python builtins | `core/data_structures` | covered |
| Algorithms and ranges: `<algorithm> <ranges> <numeric>`, Rust `Iterator`, Go `sort slices`, Java `java.util.stream`, JS iterator helpers | `core/algorithms` | covered |
| Strings, text, formatting: `<string> <string_view> <format> <charconv> <regex> <text_encoding>`, Rust `String str char fmt`, Go `strings strconv unicode regexp text/template`, Java `java.text java.util.regex`, JS `String RegExp Intl` | `core/string/methods`, `core/strings_format`, `core/regex`, `core/text_locale` | covered |
| Numbers and math: `<cmath> <complex> <numbers> <random> <valarray> <linalg> <simd>`, Rust `num`, Go `math math/big math/cmplx math/rand`, Java `java.math`, JS `Math BigInt Number`, Fortran numeric and math intrinsics | `math/math`, `core/complex`, `core/scalar_dtypes`, `core/scalar_dtypes`, `math/numerics/base`, `math/linalg_*`, `math/advmath_*` | covered; Fortran bit intrinsics NEW as `core/bit_fields` |
| Time and dates: `<chrono> <ctime>`, Rust `std::time`, Go `time`, Java `java.time`, JS `Date Temporal`, Fortran `date_and_time system_clock cpu_time` | `core/time` | covered (zone database pending) |
| Memory, pointers, smart pointers, allocators: `<memory> <memory_resource> <scoped_allocator>`, Rust `Box Rc Arc Cow ptr mem`, Go `unsafe runtime weak unique`, Java `java.lang.ref java.lang.foreign`, JS `WeakRef FinalizationRegistry ArrayBuffer` | `core/mem`, `core/memory/resources`, `core/memory/ops_casting` | covered (finalization registry mapped to hooks) |
| Concurrency and atomics: `<thread> <mutex> <atomic> <future> <latch> <barrier> <semaphore> <stop_token>`, Rust `thread sync mpsc atomic`, Go `sync sync/atomic context`, Java `java.util.concurrent`, JS `Promise Atomics Worker`, Fortran coarrays and atomics | `core/concurrency`, `core/sync`, `core/sync/lazy` | covered |
| Errors and diagnostics: `<exception> <system_error> <expected> <stacktrace> <source_location> <contracts>`, Rust `Result Option Error panic backtrace`, Go `errors`, Java exceptions, JS `Error` family, `assert.h` | `core/errors`, `core/exceptions`, `core/diagnostics` | covered |
| Type traits, concepts, generics, reflection: `<type_traits> <concepts> <meta>`, Rust traits, Go `reflect`, Java `java.lang.reflect java.lang.invoke`, JS `Proxy Reflect`, TypeScript utility types (`Partial Required Readonly Record Pick Omit Exclude Extract NonNullable Parameters ReturnType InstanceType Awaited Uppercase`), `lib.*.d.ts` declaration sets | `core/concepts_traits`, `core/generics_templates`, `core/lang_services`, `core/future_typing_annotations` | covered (declaration libraries are compile time metadata) |
| I/O, files, paths, streams: `<iostream> <fstream> <filesystem> <print> <syncstream>`, Rust `std::io std::fs std::path`, Go `io os bufio path embed`, Java `java.io java.nio`, Node `fs path stream buffer readline`, Fortran units | `core/io`, `core/streams`, `core/fs`, `core/fs` | covered |
| Processes, OS, environment: C `<stdlib.h> <signal.h> <setjmp.h>`, Rust `process env`, Go `os/exec os/signal os/user runtime/debug`, Node `process child_process os worker_threads cluster`, Fortran `execute_command_line get_command_argument` | `core/os_services`, `core/process` (systems), `core/sys_runtime`, `core/unix_services`, `core/user_credentials` | covered (os and sys stay separate) |
| Networking and HTTP: `Asio`, Rust `std::net`, Go `net net/http net/rpc net/mail net/smtp net/textproto net/url`, Java `java.net java.net.http`, Node `http https http2 net dgram dns tls url querystring`, browser `fetch Headers Request Response AbortController URL URLSearchParams WebSocket EventSource` | `net/net`, `net/http_client`, `core/http_servers`, `core/url_tools`, `core/mail_protocols`, `core/legacy_net_clients` | covered; `AbortController` and `EventSource` rows remaining |
| Serialization and encodings: Go `encoding/*`, Rust `serde` family, Java `javax.xml org.w3c.dom org.xml.sax`, JS `JSON structuredClone TextEncoder`, C++ `nlohmann` family, protobuf, flatbuffers | `core/encoding`, `core/serialization_marshal`, `file/json_jsonl`, `file/xml_html`, `file/yaml_toml_ini` | covered; `structuredClone`, `TextEncoder` rows remaining |
| Cryptography and hashing: Go `crypto/* hash/*`, Java `java.security javax.crypto javax.net.ssl`, Node `crypto tls`, Rust `ring sha2 argon2 rustls`, C++ OpenSSL family | `crypto/*`, `core/hash` | covered |
| Archives and compression: Go `archive/* compress/*`, Java `java.util.zip java.util.jar`, Node `zlib`, Python family | `core/compress`, `file/archive_bundle` | covered |
| Databases: Go `database/sql`, Java `java.sql javax.sql javax.transaction.xa`, browser `IndexedDB localStorage sessionStorage Cache`, SQLite and key value engines | `db/*`, `file/sqlite_hdf_five_binary` | covered; browser storage rows remaining |
| Logging, testing, profiling: Go `log log/slog testing runtime/pprof runtime/trace`, Java `java.util.logging javax.management`, Node `test assert perf_hooks diagnostics_channel v8 vm`, C `assert.h` | `core/logging_lib`, `core/testing`, `core/profiler`, `core/profiling_inspection`, `core/debug` | covered |
| Language tooling: Go `go/ast go/parser go/token go/types go/format`, Java `javax.tools java.lang.classfile`, Node `module`, TypeScript compiler options | `core/lang_services`, `core/lint_analysis`, `core/import_system` | covered at area level |
| Graphics, GUI, audio, imaging: Go `image/*`, Java `java.awt javax.swing javax.imageio javax.sound javax.print`, browser `DOM Canvas WebGL WebGPU AudioContext MediaDevices WebRTC`, C++ Qt, SDL, GLFW, Vulkan, OpenGL, Skia | `graphics_flow/graphics`, `graphics_flow/disp`, `devtools/gui` (owned by another agent) | covered at area level; toolkits are decision entries |
| Java naming, directory, scripting, management: `javax.naming javax.script java.lang.management javax.management` | `loom/observability`, `core/sys_runtime` | partial: naming and directory services remaining |
| Fortran scientific libraries: BLAS, LAPACK, FFTW, ARPACK, PETSc, MINPACK, QUADPACK, HDF5, NetCDF and others | `math/linalg_*`, `math/transforms`, `math/numerics/base`, `file/sqlite_hdf_five_binary` | covered at area level |

## 6. Built for the other lists (doc + code + small tests in `tests/stdlib/misc_modules`)

| Function module | Doc | Code | Merges |
| :--- | :--- | :--- | :--- |
| `bit_fields` | `core/std-bit-fields-library.md` | `core/bit_fields` | Fortran bit intrinsics with C++, Rust, Java, Go, Python bit functions |
| `application_dirs` | `core/std-application-dirs-library.md` | `core/application_dirs` | platformdirs, Rust dirs and directories, Go os user directories, XDG |
| `compact_ids` | `core/std-identifiers-library.md` | `core/identifiers` | ULID libraries, shortuuid, nanoid, base-n helpers |
| `charts` | `graphics-flow/std-charts-library.md` | `graphics_flow/charts` | matplotlib, seaborn, plotly, altair, bokeh and the other plotting libraries |
| `schema_rules` | `core/std-schema-rules-library.md` | `core/schema_rules` | pydantic, marshmallow, cerberus, pandera, zod, ajv and the other validators |
| `abort_signals` | `net/std-web-platform-library.md` | `net/web_platform` | AbortController, Go context, stop tokens, cancellation tokens |
| `event_streams` | `net/std-web-platform-library.md` | `net/web_platform` | EventSource and server-sent event libraries |
| `browser_storage` | `net/std-web-platform-library.md` | `net/web_platform` | localStorage and sessionStorage |
| `message_queue` | `net/std-message-queue-library.md` | `net/message_queue` | Kafka, NATS, AMQP, SQS, Redis queue clients (delivery semantics) |
| `object_store` | `file/std-object-store-library.md` | `file/object_store` | S3, GCS, Azure Blob SDKs, fsspec, obstore |
| `time_series` | `db/std-time-series-library.md` | `db/time_series` | InfluxDB, QuestDB, TimescaleDB, pandas resample |
| `vector_index` | `db/std-vector-index-library.md` | `db/vector_index` | faiss, hnswlib, usearch, chromadb, qdrant, milvus, weaviate, pinecone, pgvector |
| `geospatial_formats` | `file/std-geospatial-formats-library.md` | `file/geospatial_formats` | geopandas, shapely, rasterio, fiona, pyogrio, laspy, gpxpy, geopy, geohash |
| `model_formats` | `file/std-model-formats-library.md` | `file/model_formats` | trimesh, pyvista, open3d, ezdxf, cadquery |
| `container_images` | `systems/std-container-images-library.md` | `systems/container_images` | docker, podman, kubernetes clients, skopeo, testcontainers |
| `remote_shell` | `net/std-remote-shell-library.md` | `net/remote_shell` | paramiko, fabric, asyncssh, pyinfra, ansible connections |
| `directory_services` | `net/std-directory-services-library.md` | `net/directory_services` | ldap3, python-ldap, go-ldap, JNDI |
| `lakehouse_tables` | `file/std-lakehouse-tables-library.md` | `file/lakehouse_tables` | pyiceberg, deltalake, hudi |
| `notebook_cells` | `file/std-notebook-cells-library.md` | `file/notebook_cells` | jupytext, nbconvert, papermill, marimo |

Constant tables added as data in the existing modules: errno, os flags, signal, select poll, mmap (`core/os_services`), fcntl, termios (`core/unix_services`), zlib and lzma (`core/compress`), token kinds, inspect flags, ast node kinds (`core/lang_services`), pickle opcodes (`core/serialization_marshal`), socket (`net/net`), sqlite3 result codes (`file/sqlite_hdf_five_binary`), ssl (`crypto/secure_transport`); about 1450 constants (`stat`, `syslog` and `resource` were already complete in code). Name checklists added to the docs for `xml.dom.minidom`, `math.integer`, `importlib.resources`, `importlib.machinery`, `importlib.util` and the three `tkinter` submodules.

## 7. Remaining

1. Per-name mapping rows for the Python standard library names listed in section 3 that are string or class tables rather than integer constants (codecs BOM bytes, decimal rounding names, `ast` node attributes), and the per-method rows of the new modules' stubs (each GAPS.md).
2. Stubs inside the new modules: regex and format rules (`schema_rules`), approximate indexes and service clients (`vector_index`), projections and geometry algorithms (`geospatial_formats`), protocol clients (`message_queue`, `remote_shell`, `directory_services`, `object_store`, `container_images`), kernels and rich outputs (`notebook_cells`), full mesh and solid loaders (`model_formats`), non integer values (needs the float rung).
3. Web platform rows not built: `structuredClone`, `TextEncoder`/`TextDecoder`, `IndexedDB` (mapped to the db nosql documents).
4. Rigorous tests for every module built in this task; extension of the registered error bands numbering.
