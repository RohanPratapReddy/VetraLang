# native_ffi: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 simple types | subset | kinds, size, alignment, signedness; value conversion and `CValue` classes need classes/generics |
| 2.2 arrays, pointers | subset | `array_size`, `array_index_ok`, buffer sizing, `string_at_len`; `CArray[T]`, `CPointer[T]`, `cast`, `byref`, `resize` blocked-by-rung (classes, generics) |
| 2.3 Structure, Union | subset | offsets, pack, bit fields, size, byte order flag; named `define`, `fields()` blocked-by-rung (classes) |
| 3 CDLL, Function, callbacks | blocked-by-intrinsic | stubs return the negated code; no dynamic linker or call trampoline; callbacks need closures |
| 3 errno, last error | subset | `get_errno`/`set_errno` done; last error `ERR_FFI_PLATFORM_ONLY` |
| 4 ctypes.util | subset | `find_library_name`, `find_msvcrt_name` pure; `dllist` stub |
| 5 wintypes | subset | scalar aliases and POINT/RECT/SIZE/SMALL_RECT/FILETIME/MSG layouts; WIN32_FIND_DATA not built |
| 6 errors | done | |
| float types | blocked-by-rung | layout only (`ERR_FFI_FLOAT_GATE` for values) |

Rigorous tests needed later: every simple type per data model, pack/bit field matrix, prototype errors, find_library matrix.
