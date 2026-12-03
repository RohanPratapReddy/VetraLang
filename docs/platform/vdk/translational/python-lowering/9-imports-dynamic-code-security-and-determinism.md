# IMPORTS, DYNAMIC CODE, SECURITY AND DETERMINISM

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Refines TE Sections 1.5, 13, 24 and 26.12.7.

## 1. Import system

### 1.1 Resolution at translation time

| Item | Rule |
| :--- | :--- |
| search roots | the descriptor's source roots, then the engine's `$std` mapping (doc 12), then pinned distributions of `.venv` (only for `vm_bridge` or `ffi_direct`). `sys.path` of the host, the current directory, `.pth` files and `PYTHONPATH` are never used |
| shadowing | a unit file named like a standard module (`random.py`) is an error `ERR_PYL_MODULE_SHADOWS_STD` |
| packages | regular packages with `__init__.py`; namespace packages only within one root |
| relative imports | resolved against the package |
| `import a.b.c` | initialises `a`, `a.b`, `a.b.c` in order and binds `a` |
| `from m import x` | binds the value (constants, definitions) or copies the variable's current value |
| `import *` | module level only; the name list is `__all__` (constant) or all public names; recorded in the cache key |
| cycles | reproduced: a partially initialised module is visible; a read of a not yet bound name raises the same `ImportError`/`AttributeError`; where every cycle member only defines functions and classes, the cycle is resolved statically |
| `sys.modules` writes, `importlib.reload`, import hooks, finders, loaders, `zipimport`, `__path__` changes | refused |
| `importlib.import_module("lit")` | rewritten to a static import |
| `try: import x except ImportError:` | decided at translation time for the target; the chosen branch is recorded in the cache key |

### 1.2 Words

| Import | Words |
| :--- | :--- |
| Vetra or translated module | `0x83` with kind 0 (module) or 1 (selective), binding 2 native transpile, section `IMPI`; payload `[pkg_slot:11 \| sym_ordinal:20]` |
| runtime support function | `0x83_CA3318_8xxxxxxx` (dense `FRIT` row) |
| extension symbol (`ffi_direct`) | `0x83` kind 5, binding 4, section `IMPI` |
| distribution used by a payload | `0x82_863031_ssssffff` |

### 1.3 Initialisation order

Each module has an init function guarded by a once cell. Eager imports call it at the import statement. `PGLM` block flag `INIT_PHASE` marks blocks whose init must run before the host entry.

### 1.4 Lazy imports (PEP 810, 3.15)

`lazy import m` and `lazy from m import x`: module scope only; the name is bound to a lazy binding; the first use calls the init function and may raise `ImportError` **there**, with the same message. Lowered as a once-guarded init at each first-use site that cannot be dominated by an earlier one. `__lazy_modules__` constants are honoured; `-X lazy_imports=all|none` and `sys.set_lazy_imports[_filter]` are refused in source and fixed by the descriptor.

### 1.5 `__main__`, `__name__`, `__file__`, `__spec__`

`__name__` and `__package__` constants; `__file__`: refused in a plain-VBF build (a path would be a name in the core), allowed as a descriptor-provided data string; `__spec__`, `__loader__`, `__builtins__` refused; `__cached__` no longer exists (removed in 3.15).

## 2. Dynamic code (decision D-PY-10)

| Construct | `native_transpile` | `vm_bridge` |
| :--- | :--- | :--- |
| `eval`, `exec`, `compile` | refused, no opt-in | inside a build-time payload only on literal source that is part of the pinned block; runtime strings: **refused** |
| `eval` of a literal expression (`eval("1+2")`) | refused as well: write the expression | |
| `ast.literal_eval` | allowed: a data parser (`frt_py_literal_eval`(+)) into the expected static type | |
| `__import__`, `importlib` with runtime name | refused | refused |
| `getattr`/`setattr` with runtime name | refused | allowed only on objects created inside the payload |
| `pickle`, `marshal`, `shelve`, `yaml.load` (unsafe) loading | refused (PGX-10) | refused for data from outside the unit |
| `code`, `codeop`, `runpy`, `timeit` with strings, `doctest` | refused | refused |
| `types.FunctionType`, `types.CodeType`, `ctypes`, `__code__` replacement, `sys._getframe` | refused | refused for `ctypes`, frames |
| `annotationlib` evaluation of unknown strings | refused | |
| remote code (download then import, `pip` at run time) | refused | refused |
| `exec`-based library internals (`dataclasses`, `namedtuple`, `enum`) | replaced by the engine's generators (doc 5) | as in the reference |

There is no flag that turns on unrestricted dynamic code. A future sandboxed evaluator for restricted expressions would be a new, separate design (Q-PY-09).

## 3. Capabilities

Every effect on the outside world goes through a runtime import that declares a capability (`FRIT` `cap`).

| Capability | Python surface |
| :--- | :--- |
| standard streams | `print`, `input`, `sys.stdin/stdout/stderr` |
| file system (path scoped) | `open`, `pathlib`, `os` file functions, `shutil`, `tempfile` |
| network | `socket`, `ssl`, `urllib`, `http`, asyncio streams |
| process | `subprocess`: argument vectors only; `shell=True` refused |
| clock | `time`, `datetime.now`, `monotonic` |
| entropy | `random` unseeded, `secrets`, `os.urandom`, `uuid4` |
| environment | `os.environ` read of listed names; writes refused |
| threads | `threading`, executors |

A missing capability is `ERR_TRANSLATE_CAPABILITY_MISSING` at build time.

## 4. Security rules

| Rule | Statement |
| :--- | :--- |
| PY-S1 | the front end executes no code of the translated program (parse only) |
| PY-S2 | the provider runs with `-I -S`, argument vectors, minimal environment, resource limits, no network |
| PY-S3 | all provider output is untrusted and revalidated |
| PY-S4 | payload code objects are produced at build time from pinned source, hashed in `FPAY`, loaded only by index (`pay.run`, `0x20_12E040_0C0001F2`); the payload loader verifies the hash before `marshal` decoding; no payload bytes come from outside the module |
| PY-S5 | a payload runs in the isolation level of its block (`vm_runtime` or `process`); `in_domain` is forbidden for payloads |
| PY-S6 | no Python value crosses the boundary without a marshaling row (`FTYP`) and checks |
| PY-S7 | integer overflow, bounds and null conditions are errors, never wrap or undefined |
| PY-S8 | format strings from data cannot reach attributes |
| PY-S9 | regular expressions from data run with the step limit of the Vetra regex engine; the `PythonRe` dialect is used (registry `$rgx_flag_pythonre`, `0x23` sheet) |
| PY-S10 | hash tables are seeded per process unless `$determinism: exact`, where a fixed seed is combined with collision limits |
| PY-S11 | archive, XML and decompression functions keep the reference's safe defaults and add size limits |
| PY-S12 | names and source text exist only in encrypted DCVBF tiers; plain VBF holds neither |
| PY-S13 | `assert` is never used by the lowering for its own safety checks |

## 5. Determinism

### 5.1 Build determinism

Same source bytes, descriptor, pins and engine build give byte-identical VBF and word runs. Sources of nondeterminism removed: dictionary order inside the engine (sorted traversals), absolute paths (relative to the workspace), time stamps (none), parallel lowering (results committed in declaration order), provider hash randomisation (`PYTHONHASHSEED=0`).

Cache key: TE 1.3, extended with the constant-folded platform conditions of doc 4 Section 2.1 and the resolved import set.

### 5.2 Run determinism

| `$determinism` | Guarantees |
| :--- | :--- |
| `fast` | as the reference |
| `reproducible` | fixed hash seed, fixed set order (already), deterministic parallel reductions |
| `exact` | additionally: virtual clock and seeded entropy supplied by the descriptor, single-lane scheduling, no `gc`-timing dependent finalisers |

## 6. Interpreter-level interfaces

| Interface | Treatment |
| :--- | :--- |
| `sys.argv`, `sys.exit`, `sys.maxsize`, `sys.platform`, `sys.version_info`, `sys.byteorder`, `sys.float_info`, `sys.int_info` | provided with target values (`version_info` = the pinned provider's) |
| `sys.path`, `sys.modules`, `sys.meta_path` | refused |
| `sys.setrecursionlimit` | sets the engine counter, bounded by the descriptor |
| `sys.intern` | identity function |
| `sys.monitoring` (PEP 669), `sys.audit`, `faulthandler`, `pdb`, `cProfile`, `profiling` (PEP 799) | refused in translated code; native debugging uses Vetra tools with the DCVBF map |
| `-X` options, `PYTHON*` variables | ignored |
