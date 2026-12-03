# C EXTENSIONS, THE C API, THE BUFFER PROTOCOL AND ARRAY CODE

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Refines TE Sections 5, 6, 26.12.5 and [`../../../../engines/tensor-engine.md`](../../../../engines/tensor-engine.md).

## 1. Ground rule

A C extension module is compiled against the CPython C API: its functions take `PyObject *`. Lowered code has **no** `PyObject`. Therefore an extension module cannot be called from `native_transpile` code. The engine offers exactly three ways:

| Way | When | Cost |
| :--- | :--- | :--- |
| R1 replacement | the module's used surface has a Vetra implementation with the same semantics (table in doc 12) | none |
| R2 underlying C library | the extension wraps a plain C library: the unit imports that library as C (`ffi_direct` on the C side) and a small translated Python or Vetra layer provides the surface | ABI stub |
| R3 interpreter | the module stays an extension, loaded by the pinned interpreter inside a `vm_bridge` block | payload, handles, copies or DLPack |

There is no fourth way: the engine does not emulate the C API. Emulation (a `PyObject` facade over managed objects) is recorded as Q-PY-10; the default is **no**.

## 2. The C API under `vm_bridge`

The interpreter and the extension behave exactly as in the reference. Lowered code never sees API symbols; it sees handles.

| Topic | Rule |
| :--- | :--- |
| handle | `FTYP` `fhandle`; creation `frt_py_handle_retain` / release `frt_py_handle_release`, paired on every path including unwind |
| thread state | entry through `frt_py_payload_enter`; the gate `frt_py_gil_gate` attaches the thread state. From 3.15 `PyGILState_*` is soft deprecated and the finalisation-safe interface of PEP 788 is used where the provider has it |
| free-threaded provider | a module that does not declare free-threading support re-enables the GIL in the reference; the engine records the module's declaration in the pins and, under `$gil: disable`, refuses such a module (`ERR_PYL_EXTENSION_NEEDS_GIL`) |
| subinterpreters | multi-phase initialisation (PEP 489) and per-interpreter GIL support (PEP 684) declarations are honoured; `$isolate: subinterp` is pending in TE (R2-B4-11) |
| ABI | the extension must match the provider ABI tag: `cp3XX`, `abi3`, free-threaded `cp3XXt`, or `abi3t` (3.15, PEP 803; module export hook `PyModExport_*` and slots of PEP 793/820). Each loaded extension binary is pinned by hash in `translate.pins` |
| crash | process isolation is required for unvetted extensions; a crash surfaces as `ERR_TRN_FOREIGN_CRASH` |
| exceptions | converted to `Err(ForeignError::Python{...})` at the block boundary |
| callbacks into Vetra | through a handle to an exported function; depth 64; foreign threads attach (TE 6) |

Words: every distribution is named by a `0x82` word; entry into the payload is the pair `frt.enter` (`0x20_22E040_010C01F0`, sync gate) and `frt.leave` (`…010C01F1`) around `pay.run` (`0x20_12E040_010C01F2`).

## 3. Buffer protocol

| Producer to consumer | Rule |
| :--- | :--- |
| Vetra `Slice[T]`, `$buf` to Python | exposed as a `memoryview` with the format code of `T`, readonly unless the borrow is exclusive; the borrow lasts until `PyBuffer_Release`; pinned `$vmem` region |
| Python buffer to Vetra | requested with strides and format; accepted formats: native sizes of `? b B h H i I l L q Q n N e f d Zf Zd`; other formats and suboffsets refused (`ERR_TRN_DLPACK_MISMATCH` family) |
| lifetime | a lowered view never outlives the exporting object; escape is a borrow error |
| mutation during a borrow | exporter resize raises `BufferError` as in the reference |
| inside native code | `__buffer__`/`__release_buffer__` classes (PEP 688) are translated calls |
| `bytes` writer APIs | `PyBytesWriter` (PEP 782) is a matter of the extension only |

## 4. DLPack

TE Section 5.1 applies: `DLManagedTensor` and the versioned form, rank at most 32, NumPy strides in bytes converted to elements with a divisibility check, stream ordering on devices, deleter called exactly once. The read-only flag of the versioned form maps to a shared borrow; the legacy form is treated as shared read-only unless the program declares exclusive access.

## 5. Array code (NumPy-like)

### 5.1 Position

Under `vm_bridge` arrays are NumPy (or torch, jax) arrays. Under `native_transpile` a **declared subset** of array operations may be lowered to the tensor engine when the unit opts in with `$arrays: tensor` (proposal P-PY-08). Without the opt-in `import numpy` is refused in `native_transpile`.

The opt-in is needed because the semantics differ and the engine will not hide it:

| Topic | NumPy | Vetra tensor engine | Opt-in rule |
| :--- | :--- | :--- | :--- |
| promotion of `int64` with `float32` | `float64` | integer with float gives that float (`float32`) | the lowering inserts the casts that reproduce NumPy |
| Python scalar with array (NEP 50) | scalar adopts the array dtype | explicit | reproduced by casts |
| integer overflow | silent wrap | per tensor engine | reproduced with wrapping operations: here wrapping **is** the source semantics |
| integer division by zero | `0` with warning | error or defined result | reproduced by masking |
| reduction order and accumulator | pairwise summation | accumulator types and deterministic reductions (2.3, 2.7) | results may differ in last bits: stated per operation; tolerance in tests |
| views | aliasing views | borrowed views | writes through overlapping views must be provably well ordered, else refused |
| object arrays, structured dtypes, `datetime64` arithmetic, `where=` with uninitialised outputs | supported | no | refused |

### 5.2 Mapped surface (first stage)

| Surface | Lowering |
| :--- | :--- |
| creation (`zeros ones full empty arange linspace asarray`) | tensor creation; `empty` is zero filled (no uninitialised reads) |
| elementwise arithmetic, comparisons, `where` | pointwise class `P` operators, broadcasting of TE tensor 2.2 (same rule as NumPy) |
| `@`, `dot`, `matmul` | contraction class `M`; registry word `0x23_hhhhhh_00000000` (`$matmul`) used as the operation identity; `bmm` `…0000000C` |
| `sum mean min max argmax prod cumsum` | reduction class `R` with explicit `dtype` and axis |
| indexing: integers, slices, `None`, `...` | views |
| boolean and integer array indexing | copies |
| `reshape transpose concatenate stack split` | layout class `L` |
| random generators | bit generators must be exact (`PCG64`) or refused |
| autograd of torch-like code | the tensor engine graph and autograd sections; `GRAD` rows are pending work, so training loops stay L3 |

Static types: `Arr[float64, N, M]` annotations (TE 26.12.5) with symbolic dimensions; shapes unknown at translation are checked at run time (tensor errors `E9001`..`E9007`).

Plain VBF reaches tensors only through runtime imports (`frt_py_tensor_*`(+)) or `GRPH`; the tensor operations of the registry are language-level words, not VBF operations (gap G-PY-09).

## 6. `ctypes`, `cffi`, Cython, Rust and C++ bindings

| Tool | Treatment |
| :--- | :--- |
| `ctypes` | refused in lowered code and in payload helpers (PGX-9); replaced by a typed C import (`ffi_direct` on the C side) |
| `cffi` | `cdef` strings are headers: converted by the C front end into a C import; `dlopen` of arbitrary names refused |
| Cython `.pyx` | a different language: not lowered; built by Cython as an extension (R3) |
| pybind11, nanobind, PyO3, SWIG modules | extensions (R3), or R2 on the underlying C++/Rust through their own lowering sets |
| mypyc, Numba, Triton decorators | not recognised in `native_transpile`; Triton and CUDA kernels go through the GPU languages of TE Sections 31 to 39 |

## 7. Embedding and reverse direction

Generating a CPython extension module from Vetra code belongs to the reverse direction of TE Section 25 and is outside this set.
