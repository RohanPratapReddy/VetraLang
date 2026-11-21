# native_ffi: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 simple types | subset | kinds, size, alignment, signedness; value conversion and `CValue` classes need classes/generics |
| 2.2 arrays, pointers | subset | `array_size`, `array_index_ok`, buffer sizing, `string_at_len`; `CArray[T]`, `CPointer[T]`, `cast`, `byref`, `resize` blocked-by-rung (classes, generics) |
| 2.3 Structure, Union | subset | offsets, pack, bit fields, size, byte order flag; named `define`, `fields()` blocked-by-rung (classes) |
| 3 CDLL open, symbol, close | built | the ELF loader of `elf.vtra` (relocations, imports from the host table, constructors and destructors, page protections); tests `elf_loader` (gcc built object: calls with three and six arguments, data, string tables, pointer tables, an import from the host, a callback into this program, constructor effect, hostile images, handle reuse, 16 slots) |
| 3 Function call | built (six integer arguments) | `ffi_function_call` by the System V integer convention; more than six arguments need stack argument passing the compiler does not offer a call form for; float arguments and results travel in integer registers in this compiler (`float rung`) while C uses vector registers: `ERR_FFI_FLOAT_GATE` stays for them |
| 3 callbacks | built (function pointers) | `ffi_callback_address`: functions of this program are C callable (same convention); callbacks from closures with captures need closures |
| 3 errno, last error | subset | `get_errno`/`set_errno` hold the copy of this module (no libc errno in a static program); last error answers `ERR_FFI_PLATFORM_ONLY` (Windows only, correct rejection) |
| 4 ctypes.util | built | `find_library_name`, `find_msvcrt_name` pure; `ffi_find_library` searches the standard directories; `dllist_count` is the host program plus the loaded objects |
| 5 wintypes | subset | scalar aliases and POINT/RECT/SIZE/SMALL_RECT/FILETIME/MSG layouts; WIN32_FIND_DATA not built |
| 6 errors | done | |
| float types | blocked-by-rung | layout only (`ERR_FFI_FLOAT_GATE` for values) |
| system libc and other libraries with thread local storage | not loadable | the loader refuses PT_TLS and unresolved imports: calling into a real libc needs a dynamic linker's TLS and IFUNC machinery; recorded in docs/std/language-feature-requests.md |

Rigorous tests needed later: every simple type per data model, pack/bit field matrix, prototype errors, find_library matrix.
