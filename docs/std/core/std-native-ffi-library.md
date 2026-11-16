# NATIVE FOREIGN-FUNCTION INTERFACE LIBRARY ($std::native_ffi)

- **NOTE**: Covers every public variable, function and class of Python `ctypes`, `ctypes.util` and `ctypes.wintypes`. This is the dynamic (run-time-bound) counterpart of the static `$extern` boundary in [`std-clib-library.md`](std-clib-library.md); `$xxx` conventions apply.
- **NOTE (execution classes)**: loading a library (`CDLL.open`, `find_library`) is `ASYNC`. Calling a foreign function is `SYNC-GATE` by default (it blocks the OS thread); a function declared with `blocking <- true` runs on the blocking pool and is `ASYNC`. Layout queries (`sizeof`, `alignment`, `addressof`, `byref`, `cast`) are `COMPUTE`.
- **NOTE (safety)**: every dynamic call is `$unsafe`; the safe layer validates argument count and types against the declared prototype, null pointers, buffer bounds and lifetime of borrowed buffers.

---

## 1. Purpose and dependencies

Load shared libraries, describe C types and layouts, build structs/unions/arrays, take pointers, create callbacks and call foreign functions at run time. Dependencies: [`std-clib-library.md`](std-clib-library.md) (errno, `FfiBoundary` state machine, C type aliases), [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (raw pointers, casts), [`std-mem-library.md`](std-mem-library.md), [`std-fs-library.md`](std-fs-library.md) (library search), [`std-windows-services-library.md`](std-windows-services-library.md) (`windll`, `HRESULT` helpers).

| Sub-namespace | Python source |
| :--- | :--- |
| `$std::native_ffi::types` | simple C data types, `Array`, pointers, `py_object` replacement |
| `$std::native_ffi::layout` | `Structure`, `Union`, byte-order variants, bit fields |
| `$std::native_ffi::loader` | `CDLL` family, `LibraryLoader`, `cdll`/`pydll`/`windll`/`oledll` |
| `$std::native_ffi::call` | prototypes, `FUNCTYPE` factories, callbacks, errno |
| `$std::native_ffi::util` | `ctypes.util` |
| `$std::native_ffi::wintypes` | `ctypes.wintypes` |

## 2. Types and core classes

```vetra
$class: "CType" {                                  # base of every C data type descriptor (_SimpleCData, Structure, Array, _Pointer)
    $fn:"size"() -> u64;                          # sizeof
    $fn:"align"() -> u64;                         # alignment
    $fn:"from_address"(u64 addr) -> Result[CValue, FfiError];       # $unsafe; ERR_FFI_NULL_POINTER
    $fn:"from_buffer"(&mut $arr[u8] buf, u64 offset <- 0) -> Result[CValue, FfiError];       # shares memory, borrow-checked; ERR_FFI_BUFFER_TOO_SMALL
    $fn:"from_buffer_copy"(&$arr[u8] buf, u64 offset <- 0) -> Result[CValue, FfiError];
    $fn:"from_param"(Value v) -> Result[CValue, FfiError];            # argument conversion used by prototypes
    $fn:"in_dll"(&CDLL lib, str name) -> Result[CValue, FfiError];    # exported variable; ERR_FFI_SYMBOL_NOT_FOUND
}
$class: "CValue" {                                 # instance: simple scalar, struct, union, array or pointer
    $field: CType ctype;
    $fn:"value"() -> Value;  $fn:"set_value"(Value v) -> Result[$void, FfiError];    # simple types only
    $fn:"address"() -> u64;                                           # addressof
    $fn:"bytes"() -> &$arr[u8];                                       # memoryview of storage
}
```

### 2.1 Simple types (`_SimpleCData` subclasses)

| Python | Vetra | C type / size | Notes |
| :--- | :--- | :--- | :--- |
| `c_bool` | `c_bool` | `_Bool` 1 | |
| `c_byte` / `c_ubyte` | `c_byte` / `c_ubyte` | `signed char` / `unsigned char` 1 | |
| `c_char` | `c_char` | `char` 1 | value is a one-byte `$arr[u8]` |
| `c_char_p` | `c_char_p` | `char*` | NUL-terminated bytes; `value()` -> `Option[$arr[u8]]` |
| `c_wchar` / `c_wchar_p` | `c_wchar` / `c_wchar_p` | `wchar_t` / `wchar_t*` | 4 bytes POSIX, 2 bytes Windows |
| `c_short` / `c_ushort` | same | 2 | |
| `c_int` / `c_uint` | same | 4 | |
| `c_long` / `c_ulong` | same | 8 LP64, 4 LLP64 (Windows) | |
| `c_longlong` / `c_ulonglong` | same | 8 | |
| `c_int8` `c_int16` `c_int32` `c_int64` / `c_uint8` `c_uint16` `c_uint32` `c_uint64` | same | exact width | aliases of the sized C types |
| `c_size_t` / `c_ssize_t` | same | pointer width | |
| `c_time_t` | `c_time_t` | `time_t` | |
| `c_float` / `c_double` / `c_longdouble` | same | 4 / 8 / 16 (x86-64 ELF), 8 (Windows, AArch64 Darwin) | [float gate] value conversion; layout only until floats land |
| `c_void_p` / `c_voidp` | `c_void_p` | `void*` | `value()` -> `Option[u64]` |
| `HRESULT` | `HRESULT` | `i32` | Windows; raises on failure code in checked calls |
| `py_object` | out of scope | | decision: no interpreter objects; replaced by `ObjectHandle` (opaque `*void` that round-trips a `$rc`/`$arc` handle through C callbacks) |

### 2.2 Arrays and pointers

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `Array` | `CArray[T]` | `new(u64 length)`, `len()`, `get(u64) -> Result[CValue, FfiError]`, `set(u64, Value)`, `slice(u64, u64)`, `bytes()`; `_length_`/`_type_` as `length()`/`element_type()`; `ERR_FFI_INDEX_RANGE` |
| `ARRAY(type, length)` | `array_type(CType t, u64 length) -> CType` | (`T * n` operator form is `array_type`) |
| `POINTER(type)` | `pointer_type(CType t) -> CType` | cached per `t` |
| `pointer(obj)` | `pointer(&CValue obj) -> CValue` | |
| `_Pointer` | `CPointer[T]` | `contents()` -> `Result[CValue, FfiError]` (`ERR_FFI_NULL_POINTER`), `set_contents`, `get(i64 index)`, `set(i64, Value)` (unchecked bounds, `$unsafe`), `is_null()`, `bool` test |
| `SetPointerType(pointer, cls)` | `set_pointer_type(&mut CType ptr, CType target) -> Result[$void, FfiError]` | for forward references |
| `byref(obj, offset)` | `byref(&CValue obj, u64 offset <- 0) -> CRef` | light pointer for call arguments |
| `addressof(obj)` | `addressof(&CValue obj) -> u64` | |
| `cast(obj, type)` | `cast(&CValue obj, CType t) -> Result[CValue, FfiError]` | `ERR_FFI_CAST_INVALID` |
| `sizeof(obj_or_type)` | `sizeof(CType t) -> u64` / `sizeof_value(&CValue v) -> u64` | |
| `alignment(obj_or_type)` | `alignment(CType t) -> u64` | |
| `resize(obj, size)` | `resize(&mut CValue obj, u64 size) -> Result[$void, FfiError]` | size >= `sizeof(type)` (`ERR_FFI_RESIZE_INVALID`) |
| `memmove(dst, src, count)` / `memset(dst, c, count)` | `memmove(u64 dst, u64 src, u64 count) -> $void` / `memset(u64 dst, u8 c, u64 count) -> $void` | `$unsafe` |
| `string_at(ptr, size)` / `wstring_at(ptr, size)` | `string_at(u64 ptr, i64 size <- -1) -> $arr[u8]` / `wstring_at(u64 ptr, i64 size <- -1) -> str` | |
| `create_string_buffer(init, size)` / `c_buffer` | `create_string_buffer(Value init, Option[u64] size <- None) -> CArray[c_char]` | `init` is length or bytes; always NUL-terminated |
| `create_unicode_buffer(init, size)` | `create_unicode_buffer(Value init, Option[u64] size <- None) -> CArray[c_wchar]` | |
| `c_buffer` | alias of `create_string_buffer` | |

### 2.3 Structures and unions

```vetra
$class: "Structure" {                                 # ctypes.Structure; Vetra form: derive and declare fields in a StructLayout
    $fn:"define"(str name, $arr[FieldDecl] fields, LayoutOpts opts <- LayoutOpts::default()) -> Result[CType, FfiError];
    # instance
    $fn:"get"(str field) -> Result[Value, FfiError];   $fn:"set"(str field, Value v) -> Result[$void, FfiError];
    $fn:"field_offset"(str field) -> Result[u64, FfiError];  $fn:"field_size"(str field) -> Result[u64, FfiError];
}
$class: "Union" { /* same surface; all fields at offset 0 */ }
$struct: FieldDecl  { $field: str name; $field: CType ctype; $field: Option[u8] bit_width; }                    # _fields_ entry; bit_width = bit field
$struct: LayoutOpts { $field: Option[u8] pack; $field: $arr[str] anonymous; $field: ByteOrder order; $field: bool swapped; }   # _pack_, _anonymous_, byte order
$enum: ByteOrder : u8 { Native = 0, Little = 1, Big = 2 }
```

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `Structure` / `Union` | `Structure` / `Union` | `ERR_FFI_FIELD_UNKNOWN`, `ERR_FFI_LAYOUT_INVALID` (zero-size, duplicate field, `pack` not a power of two) |
| `BigEndianStructure` / `LittleEndianStructure` | `Structure.define(..., LayoutOpts{ order <- ByteOrder::Big })` | named constructors `big_endian_structure(...)`, `little_endian_structure(...)` |
| `BigEndianUnion` / `LittleEndianUnion` | `big_endian_union(...)` / `little_endian_union(...)` | |
| `_fields_` / `_pack_` / `_anonymous_` / `_layout_` (`"ms"` / `"gcc-sysv"`) | `FieldDecl` list / `LayoutOpts.pack` / `LayoutOpts.anonymous` / `LayoutOpts.abi` (`LayoutAbi::Ms | GccSysv`) | |
| `_swappedbytes_` / `_type_` / `_length_` | `LayoutOpts.swapped` / `element_type()` / `length()` | |
| field descriptors (`.offset`, `.size`, `.bit_offset`, `.bit_size`, `.is_bitfield`) | `FieldInfo { offset, size, bit_offset, bit_size, is_bitfield }` via `fields() -> $arr[FieldInfo]` | |

## 3. Library loading and calling

```vetra
$class: "CDLL" {                                                    # cdecl (all platforms)
    $fn:"open"(Option[str] name, u32 mode <- DEFAULT_MODE, Option[u64] handle <- None, bool use_errno <- false, bool use_last_error <- false, Option[u32] winmode <- None) -> $handle[Result[CDLL, FfiError]];   # ASYNC; None = the main program
    $fn:"symbol"(str name) -> Result[Function, FfiError];                        # __getattr__/__getitem__; ERR_FFI_SYMBOL_NOT_FOUND
    $fn:"symbol_ordinal"(u16 ordinal) -> Result[Function, FfiError];             # Windows
    $fn:"name"() -> str;   $fn:"handle"() -> u64;   $fn:"close"() -> Result[$void, FfiError];      # dlclose/FreeLibrary; _handle/_name
}
$class: "PyDLL"  : CDLL { }       # decision: kept as alias of CDLL; no interpreter lock exists to hold
$class: "WinDLL" : CDLL { }       # stdcall (x86 Windows); alias of CDLL elsewhere with ERR_FFI_PLATFORM_ONLY on open
$class: "OleDLL" : WinDLL { }     # HRESULT-checking calls; Windows only

$class: "LibraryLoader" {                                           # cdll / pydll / windll / oledll
    $fn:"load"(str name) -> $handle[Result[CDLL, FfiError]];                      # LoadLibrary
    $fn:"attr"(str name) -> $handle[Result[CDLL, FfiError]];                      # cdll.libc style
}
$var: LibraryLoader cdll;  $var: LibraryLoader pydll;  $var: LibraryLoader windll;  $var: LibraryLoader oledll;
$var: CDLL pythonapi;      # decision: absent; `runtime_api()` returns the Vetra runtime C ABI table instead
$const: i32 RTLD_LOCAL = 0;  $const: i32 RTLD_GLOBAL = 256 /* Linux, 8 Darwin, 0 Windows */;  $const: u32 DEFAULT_MODE;
$const: u32 SIZEOF_TIME_T;
```

```vetra
$class: "Function" {                                                # _CFuncPtr (instance returned by symbol())
    $field: Option[CType] restype;  $field: Option[$arr[CType]] argtypes;           # defaults: restype = c_int; argtypes = None (inferred, unchecked)
    $field: Option[$fn(CValue) -> Result[CValue, FfiError]] errcheck;
    $fn:"call"($arr[Value] args) -> Result[Value, FfiError];                        # SYNC-GATE; ERR_FFI_ARG_COUNT / ERR_FFI_ARG_TYPE / ERR_FFI_CALL_FAILED
    $fn:"call_blocking"($arr[Value] args) -> $handle[Result[Value, FfiError]];      # ASYNC: runs on the blocking pool
    $fn:"address"() -> u64;
}
```

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `CFUNCTYPE(restype, *argtypes, use_errno, use_last_error)` | `cfunctype(Option[CType] restype, $arr[CType] argtypes, bool use_errno <- false, bool use_last_error <- false) -> FuncType` | `FuncType.wrap(Function)`, `FuncType.callback($fn(...) -> Value) -> Result[Callback, FfiError]` |
| `PYFUNCTYPE(restype, *argtypes)` | alias of `cfunctype` | |
| `WINFUNCTYPE(restype, *argtypes, ...)` | `winfunctype(...)` | stdcall on 32-bit Windows, cdecl elsewhere |
| `_CFuncPtr` | `Function` | |
| `_FUNCFLAG_*` constants | `FuncFlags` bit set: `Cdecl, UseErrno, UseLastError, Stdcall` | private in Python, public typed set here |
| callback object | `Callback` | `address() -> u64`; must outlive native use (`ERR_FFI_CALLBACK_DROPPED` raised in debug builds when invoked after drop); exceptions inside callbacks become `ERR_FFI_CALLBACK_RAISED` reported through `unraisable_hook` |
| `ArgumentError` | `FfiError::ERR_FFI_ARG_TYPE` | |
| `get_errno()` / `set_errno(v)` | `get_errno() -> i32` / `set_errno(i32) -> i32` | private per-thread copy swapped around calls made with `use_errno` |
| `get_last_error()` / `set_last_error(v)` / `GetLastError()` | same | Windows; `ERR_FFI_PLATFORM_ONLY` elsewhere |
| `FormatError(code)` / `WinError(code, descr)` | `format_error(u32 code <- last) -> str` / `win_error(Option[u32] code, Option[str] descr) -> FfiError` | Windows |
| `DllCanUnloadNow()` / `DllGetClassObject(...)` | `dll_can_unload_now() -> i32` / `dll_get_class_object(...)` | COM server helpers, Windows only |
| `ctypes.c_*` helper `_SimpleCData` / `_CData` / `_CDataType` / `_check_size` / `_reset_cache` | out of scope | private |

## 4. `ctypes.util`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `find_library(name)` | `find_library(str name) -> $handle[Option[str]]` | `ASYNC`; POSIX: `ld.so.cache`, `LD_LIBRARY_PATH`, standard dirs; Darwin: dyld framework paths; Windows: `PATH` |
| `find_msvcrt()` | `find_msvcrt() -> Option[str]` | `None` off Windows |
| `dllist()` | `dllist() -> $arr[str]` | loaded shared objects of this process |
| `_findLib_*` / `test()` | out of scope | private |

## 5. `ctypes.wintypes`

Type aliases (layout-only; usable on all targets, calls need Windows): `BYTE WORD DWORD ULONG LONG BOOL BOOLEAN CHAR WCHAR SHORT USHORT FLOAT DOUBLE INT UINT HANDLE HWND HMODULE HINSTANCE HDC HICON HBRUSH HBITMAP HCURSOR HMENU HKEY HGLOBAL HLOCAL HRGN HRSRC HFONT HGDIOBJ HHOOK HKL HLSURF HMETAFILE HENHMETAFILE HMONITOR HPEN HPALETTE HSTR HTASK HWINSTA HDESK HDWP HACCEL HCOLORSPACE LPARAM WPARAM LPCOLESTR LPOLESTR OLESTR LPCWSTR LPWSTR LPCSTR LPSTR LPBYTE LPBOOL LPDWORD LPWORD LPHANDLE LPLONG LPCVOID LPVOID LPINT LPUINT PBOOL PBOOLEAN PBYTE PCHAR PDWORD PFLOAT PHANDLE PHKEY PINT PLARGE_INTEGER PLCID PLONG PSHORT PSIZE PSMALL_RECT PUINT PULARGE_INTEGER PULONG PUSHORT PWCHAR PWIN32_FIND_DATAA PWIN32_FIND_DATAW RGB SC_HANDLE SERVICE_STATUS_HANDLE LCID LGRPID ATOM COLORREF LARGE_INTEGER ULARGE_INTEGER VARIANT_BOOL`.
Structure classes: `POINT POINTL RECT RECTL SIZE SIZEL SMALL_RECT MSG FILETIME WIN32_FIND_DATAA WIN32_FIND_DATAW`; `tagMSG tagPOINT tagRECT tagSIZE` alias names kept. Each is a `Structure` with the documented field names (`x y`, `left top right bottom`, `cx cy`, `hWnd message wParam lParam time pt`, `dwLowDateTime dwHighDateTime`, ...). Decision: pointer/handle widths follow the target (`HANDLE` = `c_void_p`, `LPARAM` = `c_ssize_t`).

## 6. Errors

Band `PENDING`, enum `FfiError`: `ERR_FFI_LIBRARY_NOT_FOUND`, `ERR_FFI_LIBRARY_LOAD_FAILED`, `ERR_FFI_SYMBOL_NOT_FOUND`, `ERR_FFI_ARG_COUNT`, `ERR_FFI_ARG_TYPE`, `ERR_FFI_CALL_FAILED`, `ERR_FFI_NULL_POINTER`, `ERR_FFI_BUFFER_TOO_SMALL`, `ERR_FFI_INDEX_RANGE`, `ERR_FFI_CAST_INVALID`, `ERR_FFI_RESIZE_INVALID`, `ERR_FFI_FIELD_UNKNOWN`, `ERR_FFI_LAYOUT_INVALID`, `ERR_FFI_CALLBACK_DROPPED`, `ERR_FFI_CALLBACK_RAISED`, `ERR_FFI_PLATFORM_ONLY`, `ERR_FFI_SEALED_DENIED` (sealed builds may forbid dynamic loading; see platform sealing rules), `ERR_FFI_FLOAT_GATE` (float value conversion before the float gate).

## 7. Security and safety

- Dynamic loading is capability-gated (`$cap: ffi_load`); sealed installs allow only a signed allow-list of libraries.
- Prototype (`argtypes`/`restype`) mismatch is detected before the call; unprototyped calls are `$unsafe` and warn in lint.
- `from_buffer`/`byref` borrow the buffer: the borrow checker prevents resizing or freeing it while a pointer exists.
- Callbacks may run on foreign threads: they enter the runtime through `$std::routines::attach_foreign_thread` and may not park.

## 8. Examples

```vetra
at $env:$path::$default <- "std.native_ffi" get { "CDLL", "find_library", "c_int", "create_string_buffer" }

$async $fn:"call_abs"() -> Result[i64, FfiError] {
    $var: Option[str] p <- await find_library("c");
    $var: CDLL libc <- await CDLL.open(p, DEFAULT_MODE, None, false, false, None)?;
    $var: Function f <- libc.symbol("abs")?;
    f.argtypes <- Some([c_int]); f.restype <- Some(c_int);
    $ret Ok(f.call([Value::I64(-7)])?.as_i64());
}
```

```vetra
$var: CType Point <- Structure.define("Point", [FieldDecl{name:"x", ctype:c_int, bit_width:None}, FieldDecl{name:"y", ctype:c_int, bit_width:None}])?;
assert_eq(sizeof(Point), 8u);
```

## 9. Test list

1. Sizes/alignments of every simple type per target (LP64, LLP64).
2. `Structure`/`Union` offsets with `pack`, bit fields, big/little order, anonymous members.
3. `CArray` index bounds, slice, `create_string_buffer` NUL termination, `string_at`/`wstring_at`.
4. `CPointer` null checks, `cast` round-trips, `byref` offset.
5. `CDLL.open` on libc, missing library, missing symbol; `close`.
6. Prototype enforcement: wrong count/type errors before the call.
7. `errno` capture with `use_errno`; Windows last-error on Windows only.
8. Callback invoked from `qsort`; dropped callback detection; callback error path.
9. `find_library` for `c` and a missing name; `dllist` includes libc.
10. `wintypes` struct layouts (`RECT`, `POINT`, `FILETIME`, `MSG`) per bitness.
11. Off-platform (`windll`, `OleDLL`) return `ERR_FFI_PLATFORM_ONLY`.
