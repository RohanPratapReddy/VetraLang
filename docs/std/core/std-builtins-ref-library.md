# BUILTINS REFERENCE & EXCEPTION HIERARCHY CHECKLIST LIBRARY ($std::builtins_ref)

- **NOTE**: This document is the per-name checklist of the Python `builtins` module (every builtin function, type, constant) and of the complete builtin exception hierarchy, mapped to Vetra. It defines no new runtime; it records where each name lives and its status: **built** (exists in a named Vetra library), **subset** (partial, difference stated), **stub** (registered not-implemented error), **oos** (out of scope, reason).
- **NOTE**: All identifiers are snake_case without digits or hyphens; Vetra uses the `$xxx` form (no dunder names). Scope is public variables/constants, functions and classes only.
- **NOTE (floats)**: entries touching `float`/`complex` (`float`, `complex`, `round`, `pow` with float, `divmod` on float) depend on the float gate; they are documented with the signature and marked `float gate`.

## 1. Purpose and dependencies

| Dependency | Use |
| :--- | :--- |
| `std-exceptions-library.md` | exception classes, `ExceptionGroup`, `ExceptionPtr` |
| `std-string-methods-library.md` | `str`/`bytes` methods and the formatting builtins |
| `std-strings-and-format-library.md` | `format`, `repr`, `ascii` |
| `std-collections-library.md`, `std-stl-containers-library.md` | `list dict set frozenset tuple bytearray memoryview` equivalents |
| `std-iterators-and-algorithms-library.md` | `iter next map filter zip enumerate reversed sorted sum min max all any` |
| `std-functional-dataclasses-library.md`, `std-future-typing-annotations-library.md` | `property classmethod staticmethod super type object` |
| `std-io-library.md`, `std-fs-library.md` | `open input print` |

Status codes used below: B built, S subset, T stub, O oos.

## 2. Builtin constants

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `None` | `$none` / `Option::None` | B | no implicit truthiness |
| `True`, `False` | `true`, `false` | B | `bool` is not an integer subtype |
| `Ellipsis` / `...` | `$ellipsis` | S | slice/index placeholder in `$arr` indexing only |
| `NotImplemented` | `Err(NotImplementedOp)` | S | binary-operator fallback is trait based, see std-concepts-and-traits |
| `__debug__` | `$debug` | B | compile-time bool, false under `--release` |
| `copyright`, `credits`, `license` | `build_info_text(kind: str) -> str` | S | one function, kinds `copyright credits license` |
| `exit`, `quit` | `exit(code: int32) -> $never` | B | maps to process exit (std-process) |

## 3. Builtin functions (every name)

| Python | Vetra signature | St | Notes |
| :--- | :--- | :-: | :--- |
| `abs` | `abs[T: Signed](T x) -> T` | B | overflow on min int: `Err(BuiltinOverflow)` in checked form |
| `aiter` | `aiter[T](A: AsyncIterable[T]) -> AsyncIterator[T]` | B | |
| `all` | `all(I: Iterable[bool]) -> bool` | B | short-circuit |
| `anext` | `anext[T](AsyncIterator[T] it, Option[T] dflt) -> $future[Option[T]]` | B | |
| `any` | `any(I: Iterable[bool]) -> bool` | B | |
| `ascii` | `ascii[T: Debug](&T x) -> str` | B | escapes non-ASCII |
| `bin` | `bin(int64 x) -> str` | B | `0b` prefix |
| `breakpoint` | `breakpoint() -> void` | B | std-debug hook |
| `callable` | `is_callable[T](&T x) -> bool` | B | compile-time via trait `Fn` |
| `chr` | `chr(uint32 cp) -> Result[str, BuiltinError]` | B | `ERR_BUILTIN_CODEPOINT_RANGE` above 0x10FFFF |
| `compile` | `compile(str src, str name, str mode) -> Result[CodeObject, BuiltinError]` | T | `ERR_BUILTIN_DYNAMIC_CODE_UNSUPPORTED`; ahead-of-time language |
| `delattr` | `delattr` | O | no runtime attribute table; use reflection of std-profiling-and-inspection |
| `dir` | `dir[T]() -> slice[str]` | S | compile-time member listing via reflection |
| `divmod` | `divmod[T: Integer](T a, T b) -> Result[(T, T), BuiltinError]` | B | float form float gate; floor semantics |
| `enumerate` | `enumerate[T](I: Iterable[T], int64 start) -> Iterator[(int64, T)]` | B | |
| `eval` | `eval` | T | same error as `compile` |
| `exec` | `exec` | T | same error as `compile` |
| `filter` | `filter[T](Fn[(T) -> bool] f, I: Iterable[T]) -> Iterator[T]` | B | |
| `format` | `format[T: Display](&T x, str spec) -> Result[str, BuiltinError]` | B | spec grammar in std-strings-and-format |
| `getattr` | `getattr` | O | see `delattr` |
| `globals`, `locals` | `globals`, `locals` | O | no dynamic scopes; use `$const` tables |
| `hasattr` | `has_member[T](str name) -> bool` | S | compile-time |
| `hash` | `hash[T: Hash](&T x) -> uint64` | B | std-hash, seeded per process |
| `help` | `help` | O | interactive tool; see docs tooling |
| `hex` | `hex(int64 x) -> str` | B | `0x` prefix |
| `id` | `id[T](&T x) -> uint64` | B | address; not stable across moves |
| `input` | `input(str prompt) -> Result[str, IoError]` | B | std-io |
| `isinstance` | `is_instance[T](&Any x) -> bool` | B | `$typeid` interval test |
| `issubclass` | `is_subclass[A, B]() -> bool` | B | compile-time |
| `iter` | `iter[T](I: Iterable[T]) -> Iterator[T]` | B | sentinel form: `iter_until(Fn f, T sentinel)` |
| `len` | `len[T: Sized](&T x) -> uint64` | B | |
| `map` | `map[T, U](Fn[(T) -> U] f, I: Iterable[T]) -> Iterator[U]` | B | multi-iterable form via `zip` |
| `max`, `min` | `max[T: Ord](I: Iterable[T]) -> Option[T]`, `max_by_key` | B | default form via `Option::unwrap_or` |
| `next` | `next[T](&Iterator[T] it) -> Option[T]` | B | |
| `oct` | `oct(int64 x) -> str` | B | `0o` prefix |
| `open` | `open(str path, str mode) -> Result[File, IoError]` | B | std-io/std-fs |
| `ord` | `ord(str ch) -> Result[uint32, BuiltinError]` | B | single code point |
| `pow` | `pow[T: Integer](T base, T exp, Option[T] modulus) -> Result[T, BuiltinError]` | B | modular form; float form float gate |
| `print` | `print(args: slice[&Display], str sep, str end) -> Result[void, IoError]` | B | |
| `repr` | `repr[T: Debug](&T x) -> str` | B | |
| `reversed` | `reversed[T](I: DoubleEnded[T]) -> Iterator[T]` | B | |
| `round` | `round(float64 x, int32 ndigits) -> float64` | S | float gate; banker rounding |
| `setattr` | `setattr` | O | see `delattr` |
| `sorted` | `sorted[T: Ord](I: Iterable[T]) -> list[T]`, `sorted_by_key` | B | stable |
| `sum` | `sum[T: Add](I: Iterable[T], T start) -> T` | B | |
| `vars` | `vars` | O | see `delattr` |
| `zip` | `zip(I...) -> Iterator[tuple]`, `zip_strict` | B | strict form raises on length mismatch |
| `__import__` | `import_module` | S | owned by the import-system library |
| `__build_class__` | none | O | interpreter internal |

## 4. Builtin types (classes with methods)

| Python type | Vetra | St | Methods and notes |
| :--- | :--- | :-: | :--- |
| `object` | root `Any` / `$cls` base | B | `$eq $hash $repr` via traits |
| `type` | `$typeid[T]` | S | `name`, `parent`, `is_derived_from`; no metaclasses |
| `bool` | `bool` | B | |
| `int` | `int64`, `bigint` | B | `bit_length count_ones to_bytes from_bytes as_integer_ratio is_integer`; arbitrary precision is `bigint` |
| `float` | `float64` | S | float gate: `hex fromhex is_integer as_integer_ratio` |
| `complex` | `complex128` | S | float gate: `real imag conjugate` |
| `str` | `str` | B | full method set in std-string-methods (`capitalize casefold center count encode endswith expandtabs find format format_map index isalnum isalpha isascii isdecimal isdigit isidentifier islower isnumeric isprintable isspace istitle isupper join ljust lower lstrip maketrans partition removeprefix removesuffix replace rfind rindex rjust rpartition rsplit rstrip split splitlines startswith strip swapcase title translate upper zfill`) |
| `bytes` | `slice[uint8]`, `Bytes` | B | `decode hex fromhex` plus the `str`-like methods |
| `bytearray` | `ByteBuf` | B | `append extend insert pop remove clear copy reverse` |
| `memoryview` | `&slice[uint8]` view | S | `cast tolist tobytes release nbytes itemsize format shape` modelled by `View[T]` of std-memory-ops-and-casting |
| `list` | `list[T]` | B | `append clear copy count extend index insert pop remove reverse sort` |
| `tuple` | `tuple` | B | `count index` |
| `dict` | `map[K, V]` | B | `clear copy fromkeys get items keys pop popitem setdefault update values` |
| `set` | `set[T]` | B | `add clear copy difference difference_update discard intersection intersection_update isdisjoint issubset issuperset pop remove symmetric_difference symmetric_difference_update union update` |
| `frozenset` | `frozen_set[T]` | B | non-mutating set methods |
| `range` | `range` | B | `start stop step count index` |
| `slice` | `slice_spec` | B | `start stop step indices` |
| `enumerate`, `filter`, `map`, `reversed`, `zip` | iterator adaptors | B | section 3 |
| `property` | `$property` | B | `getter setter deleter` |
| `classmethod`, `staticmethod` | associated function `Type::name` | B | |
| `super` | `$super` | B | |

## 5. Exception hierarchy checklist (complete)

Vetra mapping rule: every Python exception is a class of `std-exceptions-library.md`; an exact-name class exists where listed, otherwise the Vetra name in the second column is the subclass added by this checklist (add-only). Indentation shows the parent. All classes carry `message: str`, `what()`, `code()`.

```
BaseException
 +-- BaseExceptionGroup                (python: also ExceptionGroup subclass)
 +-- GeneratorExit                     -> RoutineExit
 +-- KeyboardInterrupt                 -> InterruptSignal
 +-- SystemExit                        -> ProcessExit
 +-- Exception
      +-- ArithmeticError
      |    +-- FloatingPointError       (float gate)
      |    +-- OverflowError
      |    +-- ZeroDivisionError
      +-- AssertionError
      +-- AttributeError               -> MemberError
      +-- BufferError
      +-- EOFError
      +-- ExceptionGroup               [Exception, BaseExceptionGroup]
      +-- ImportError
      |    +-- ModuleNotFoundError
      +-- LookupError
      |    +-- IndexError              -> OutOfRange alias
      |    +-- KeyError                -> KeyNotFound
      +-- MemoryError                  -> BadAlloc alias
      +-- NameError
      |    +-- UnboundLocalError
      +-- OSError                      -> SystemError alias
      |    +-- BlockingIOError
      |    +-- ChildProcessError
      |    +-- ConnectionError
      |    |    +-- BrokenPipeError
      |    |    +-- ConnectionAbortedError
      |    |    +-- ConnectionRefusedError
      |    |    +-- ConnectionResetError
      |    +-- FileExistsError
      |    +-- FileNotFoundError
      |    +-- InterruptedError
      |    +-- IsADirectoryError
      |    +-- NotADirectoryError
      |    +-- PermissionError
      |    +-- ProcessLookupError
      |    +-- TimeoutError
      +-- ReferenceError               -> DanglingRefError
      +-- RuntimeError
      |    +-- NotImplementedError
      |    +-- PythonFinalizationError -> RuntimeFinalizationError
      |    +-- RecursionError          -> StackDepthError
      +-- StopAsyncIteration
      +-- StopIteration
      +-- SyntaxError
      |    +-- IndentationError
      |         +-- TabError
      +-- SystemError                  -> InternalError
      +-- TypeError
      +-- ValueError
      |    +-- UnicodeError
      |         +-- UnicodeDecodeError
      |         +-- UnicodeEncodeError
      |         +-- UnicodeTranslateError
      +-- Warning
           +-- BytesWarning
           +-- DeprecationWarning
           +-- EncodingWarning
           +-- FutureWarning
           +-- ImportWarning
           +-- PendingDeprecationWarning
           +-- ResourceWarning
           +-- RuntimeWarning
           +-- SyntaxWarning
           +-- UnicodeWarning
           +-- UserWarning
```

Aliases: `EnvironmentError`, `IOError` = `OSError`; `WindowsError` = `OSError` (decision: Windows only, alias provided on all platforms, `winerror` attribute is `Option[uint32]`).

### 5.1 Per-class checklist

| Python | Vetra class | Parent (Vetra) | St | Attributes / notes |
| :--- | :--- | :--- | :-: | :--- |
| BaseException | `Exception` | root | B | `args`, `with_traceback`, `add_note`, `notes`, `cause`, `context`, `suppress_context` map to `message`, `backtrace`, `add_suppressed`, nested chain |
| BaseExceptionGroup | `ExceptionGroup` | `Exception` | B | `message exceptions split subgroup derive` -> `members split subgroup leaf_exceptions` |
| GeneratorExit | `RoutineExit` | `Exception` | S | thrown into a closing generator/routine |
| KeyboardInterrupt | `InterruptSignal` | `Exception` | S | raised on SIGINT when enabled |
| SystemExit | `ProcessExit` | `Exception` | B | `code: int32` |
| ArithmeticError | `ArithmeticError` | `RuntimeError` | B | std-exceptions domain subtree |
| FloatingPointError | `FloatingPointError` | `ArithmeticError` | S | float gate |
| OverflowError | `OverflowError` | `ArithmeticError` | B | |
| ZeroDivisionError | `ZeroDivisionError` | `ArithmeticError` | B | |
| AssertionError | `AssertionError` | `LogicError` | B | |
| AttributeError | `MemberError` | `LogicError` | S | `name`, `obj_type`; mostly compile-time |
| BufferError | `BufferError` | `RuntimeError` | B | |
| EOFError | `EofError` | `IoFailure` | B | |
| ExceptionGroup | `ExceptionGroup` | `Exception` | B | |
| ImportError | `ImportError` | `RuntimeError` | S | `name`, `path` |
| ModuleNotFoundError | `ModuleNotFoundError` | `ImportError` | S | |
| LookupError | `LookupError` | `LogicError` | B | |
| IndexError | `OutOfRange` | `LookupError` | B | |
| KeyError | `KeyNotFound` | `LookupError` | B | `key` payload |
| MemoryError | `BadAlloc` | `RuntimeError` | B | `requested_bytes` |
| NameError | `NameError` | `LogicError` | S | compile-time in Vetra; runtime only for dynamic lookups |
| UnboundLocalError | `UnboundLocalError` | `NameError` | S | compile-time use-before-init |
| OSError | `SystemError` | `RuntimeError` | B | `errno strerror filename filename2 winerror` -> `code path1 path2 winerror` |
| BlockingIOError | `WouldBlock` | `SystemError` | B | `characters_written` |
| ChildProcessError | `ChildProcessError` | `SystemError` | B | |
| ConnectionError | `ConnectionError` | `SystemError` | B | |
| BrokenPipeError | `BrokenPipeError` | `ConnectionError` | B | |
| ConnectionAbortedError | `ConnectionAbortedError` | `ConnectionError` | B | |
| ConnectionRefusedError | `ConnectionRefusedError` | `ConnectionError` | B | |
| ConnectionResetError | `ConnectionResetError` | `ConnectionError` | B | |
| FileExistsError | `FileExistsError` | `SystemError` | B | |
| FileNotFoundError | `FileNotFoundError` | `SystemError` | B | |
| InterruptedError | `InterruptedError` | `SystemError` | B | EINTR |
| IsADirectoryError | `IsADirectoryError` | `SystemError` | B | |
| NotADirectoryError | `NotADirectoryError` | `SystemError` | B | |
| PermissionError | `PermissionError` | `SystemError` | B | |
| ProcessLookupError | `ProcessLookupError` | `SystemError` | B | |
| TimeoutError | `TimeoutError` | `SystemError` | B | `elapsed_ns` |
| ReferenceError | `DanglingRefError` | `RuntimeError` | S | weak reference expired |
| RuntimeError | `RuntimeError` | `Exception` | B | |
| NotImplementedError | `NotImplementedError` | `RuntimeError` | B | stub libraries use this |
| PythonFinalizationError | `RuntimeFinalizationError` | `RuntimeError` | S | use after shutdown began |
| RecursionError | `StackDepthError` | `RuntimeError` | B | `limit` |
| StopAsyncIteration | `StopAsyncIteration` | `Exception` | S | iterator protocol uses `Option`; class exists for interop |
| StopIteration | `StopIteration` | `Exception` | S | `value`; same note |
| SyntaxError | `SyntaxError` | `Exception` | B | `msg filename lineno offset text end_lineno end_offset` |
| IndentationError | `IndentationError` | `SyntaxError` | B | |
| TabError | `TabError` | `IndentationError` | B | |
| SystemError | `InternalError` | `Exception` | B | internal compiler/runtime fault |
| TypeError | `TypeError` | `LogicError` | S | compile-time in Vetra; runtime for `Any` downcasts (`BadCast`) |
| ValueError | `ValueError` | `LogicError` | B | alias of `InvalidArgument` semantics |
| UnicodeError | `UnicodeError` | `ValueError` | B | |
| UnicodeDecodeError | `UnicodeDecodeError` | `UnicodeError` | B | `encoding object start end reason` |
| UnicodeEncodeError | `UnicodeEncodeError` | `UnicodeError` | B | same |
| UnicodeTranslateError | `UnicodeTranslateError` | `UnicodeError` | B | |
| Warning | `Warning` | `Exception` | B | warnings are values routed by std-diagnostics filters |
| BytesWarning .. UserWarning (11) | same names | `Warning` | B | `BytesWarning DeprecationWarning EncodingWarning FutureWarning ImportWarning PendingDeprecationWarning ResourceWarning RuntimeWarning SyntaxWarning UnicodeWarning UserWarning` |

Total checklist: 71 builtin functions/types/constants (sections 2-4) and 70 exception names including aliases (section 5).

## 6. Error band

Band `BuiltinsRefError`: numbers PENDING (registry owner assigns; not E13365..E13370, which belong to `ExceptionError`).

| Name | Meaning |
| :--- | :--- |
| `ERR_BUILTIN_CODEPOINT_RANGE` | `chr` above 0x10FFFF or surrogate |
| `ERR_BUILTIN_NOT_SINGLE_CHAR` | `ord` on a string of length other than one |
| `ERR_BUILTIN_DIVISION_BY_ZERO` | `divmod` / `pow` with zero divisor or modulus |
| `ERR_BUILTIN_OVERFLOW` | checked `abs`/`pow`/`divmod` overflow |
| `ERR_BUILTIN_BAD_FORMAT_SPEC` | `format` spec rejected |
| `ERR_BUILTIN_DYNAMIC_CODE_UNSUPPORTED` | `compile`/`eval`/`exec` |
| `ERR_BUILTIN_LENGTH_MISMATCH` | `zip_strict` |

## 7. Decisions

| Item | Decision |
| :--- | :--- |
| dynamic attribute builtins (`getattr setattr delattr vars globals locals`) | out of scope; compile-time reflection only |
| `eval exec compile` | stub; embedding use goes through the language-services library |
| `help`, `copyright`, `credits`, `license` | tool output, one `build_info_text` function |
| exceptions already unified with C++ names | alias, never duplicate |
| `tkinter`, `turtle` (GUI) | out of scope: no native GUI library; ported scripts use the graphics library |
| removed Python modules (imp, distutils, lib2to3, aifc, sunau, chunk, imghdr, sndhdr, binhex, formatter, parser, symbol, macpath, msilib, crypt, spwd) | out of scope: removed upstream; replacement named in the gap table |

## 8. Examples

```vetra
$var: str s <- hex(255);                     # "0xff"
$var: Result[uint32, BuiltinsRefError] cp <- ord("a");
$try { $throw KeyNotFound { message: "k" }; } $catch (LookupError e) { black_box(e.what()); }
```

## 9. Tests

1. Every name of sections 2-4 resolves from `$import std::builtins_ref`.
2. Hierarchy test: for each row of 5.1, `is_subclass[child, parent]()` holds.
3. Alias test: `OutOfRange` caught by `$catch (LookupError)`; `IOError` equals `SystemError`.
4. `chr`/`ord` round trip over all code points; `divmod` floor semantics for negative operands.
5. Stub tests: `compile`/`eval`/`exec` return the registered error.
6. Checklist count test: 71 and 70.
