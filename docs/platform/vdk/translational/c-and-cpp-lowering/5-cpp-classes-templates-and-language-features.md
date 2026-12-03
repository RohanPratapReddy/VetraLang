# 5. C++ (C++98 to C++23)

All of chapters 2 to 4 applies to C++, with the C++ rules where they differ. Base subset: C++20 as in translational-engine 26.2.1; C++23 items are extended. Provider: `clang++`; the ABI is Itanium on non-Windows targets. The Microsoft C++ ABI is refused in the first phase (OQ-CCL-09).

## 5.1 Names and overloads

| Construct | Lowering |
| :--- | :--- |
| namespaces, `using`, ADL, inline namespaces | resolved by the provider; entities identified by mangled name; namespaces recorded in `RFNM` role 8 |
| function and operator overloading, default arguments | the provider selects; default arguments are expressions evaluated at the call site |
| user-defined conversions, `explicit`, conditional `explicit` | calls to the selected functions |
| user-defined literals | call or constant |
| `operator<=>`, rewritten candidates (C++20) | the rewritten expression of the provider |
| explicit object parameter (`this auto&&`, C++23), static `operator()` and `operator[]`, multidimensional subscript | ordinary parameter lists |
| `extern "C"` | unmangled name, `ABI_C` at boundaries |

## 5.2 Classes and objects

| Construct | Lowering |
| :--- | :--- |
| data members, static members | struct fields (chapter 3), globals |
| non-static member functions | functions with a leading object pointer |
| constructors, delegating and inheriting constructors, member initialiser lists | functions; initialisation order is bases, then members in declaration order |
| copy and move, implicit special members | the provider's implicit definitions are lowered like written ones; trivial ones become `memcpy` or aggregate load/store |
| destructors | functions; Itanium variants: complete (D1), base (D2), deleting (D0). Identical variants are one entity |
| `friend`, access control, `final` | no run-time form |
| pointers to data members | integer offset, null is -1 (Itanium) |
| pointers to member functions | two-word struct (function address or vtable offset, `this` adjustment); the call branches on the low bit; both forms checked as in Section 5.4 |
| unions with non-trivial members, `std::variant` | explicit construction and destruction as written |
| placement `new`, explicit destructor call, `std::launder`, `std::start_lifetime_as` (C++23) | construction at a pointer; lifetime tools have no run-time form |
| `new` / `delete` | allocation call, construction under an unwind edge that releases on failure; array `new` stores the Itanium cookie where required |

## 5.3 Inheritance

| Form | St | Lowering |
| :--- | :-: | :--- |
| single non-virtual | base (L2) | base is the leading subobject; conversion is `ptrcast` |
| multiple non-virtual | base | conversion adds the base offset (`gep.byte`), null preserved by a branch or `select` |
| virtual bases | **refused** in the base subset | extended design: vbase offsets in the vtable, VTT and construction vtables exactly per Itanium 2.5 and 2.6; enabled only after the layout differential tests pass (proposal CCL-P15). `FTYP` `fclass` records one base id, so multiple and virtual inheritance cannot be described there (limit CCL-L12) |

## 5.4 Virtual dispatch

A vtable is a read-only `DATA` blob with `RELOC`: `offset_to_top`, `RTTI` address, then function slots, with the object's vptr pointing at the **address point** (after the first two entries). Thunks for `this` adjustment and covariant returns are small functions ending in `tailcall`.

A virtual call is: load vptr, `gep.elem.ps` to the slot index given by the provider's vtable dump, load the function pointer, verify it (`frt_cpp_vcall_check`: the target belongs to the translated set of methods for that slot; trap otherwise), then `call.ind` or `invoke.ind`. Devirtualisation is performed only where the source proves the dynamic type (`final` class, `final` method, qualified call).

During construction and destruction the vptr is set to the vtable of the class being constructed, as the ABI requires. A pure virtual slot points to a function that traps.

A class derived from a foreign library class whose vtable is not part of the translation cannot be built, because VBF data cannot name an unknown foreign symbol (limit CCL-L11); it is refused, or the boundary is written in L0 stubs.

## 5.5 RTTI

| Construct | Lowering |
| :--- | :--- |
| `type_info` objects | read-only data per type: inert name string, kind, base list |
| `typeid(expr)` on a polymorphic glvalue | load from vtable slot -1; null pointer operand throws `std::bad_typeid` |
| `dynamic_cast` to `void*` | add `offset_to_top` |
| `dynamic_cast` down or across | `frt_cpp_dyncast` over the translated tables; no name lookup |
| types from foreign libraries | their RTTI is not reachable: refused (translational-engine 26.2.1: RTTI across a boundary) |
| `type_info::name`, `hash_code` | the mangled name and a hash of it; strings are never used to find code (PGX-2) |

## 5.6 Templates and concepts

| Construct | Lowering |
| :--- | :--- |
| function, class, variable and alias templates; specialisations; packs; folds; CTAD; deduction guides | **only instantiated results** are lowered. Templates themselves have no VBF form |
| explicit requests from Vetra (`get "sum3<int>"`) | the lowering adds an explicit instantiation to a generated unit given to the provider |
| `constexpr if`, discarded branches | absent in the instantiation |
| concepts, `requires`, SFINAE | provider only |
| identical instantiations across units | merged by mangled name; bodies must agree |
| limits | instantiation depth 900, instance count 4096; exceeding is `ERR_TRANSLATE_LIMIT_EXCEEDED` |
| recovery | instance provenance in `RINS`; `INST`/`GENI` rows may map instances to a generic entry when one exists; `RFRC` `0x23` keeps the instantiation text and `0x05` its origin |
| exported templates to Vetra as generics | not supported: a Vetra type parameter cannot instantiate a C++ template after translation (closed world) |

## 5.7 Constant evaluation

`constexpr`, `consteval`, `constinit`, `if consteval` (C++23), static reflection-free constant templates: **evaluated by the provider**. The lowering takes the values it reports for constant expressions and writes `CNST`/`DATA`. A `constexpr` function that is also used at run time is lowered as an ordinary function (the run-time branch of `if consteval`). An object that must be constant-initialised but whose value the provider does not print is refused rather than recomputed by a second evaluator. `static_assert` is the provider's.

## 5.8 Lifetime and RAII

Destructors run in reverse order of construction at every exit of the owning scope: normal flow, `break`, `continue`, `return`, `goto` out and unwinding. Temporaries are destroyed at the end of the full expression, with lifetime extension as the provider marks it; range-`for` temporaries follow the dialect (C++23 extends them). Partly constructed objects destroy exactly the constructed subobjects (a pad per construction step; shared pads are merged). Arrays destroy elements in reverse order.

Static storage: constant initialisation is data. Dynamic initialisation needs an initialisation point (limit CCL-L10): in an executable module the generated entry function calls the unit initialisers before `main` and registers destructors, run in reverse order at exit. Function-local statics use a guard (`atomic.load` acquire, a slow path with `cmpxchg` and the wait provided by the support library, release store); a throwing initialiser resets the guard. A **library** module with dynamic initialisers is refused until CCL-P12.

## 5.9 Lambdas and function objects

A lambda is a struct of its captures plus a function with the closure pointer as first parameter. A captureless lambda converted to a function pointer yields a plain function. Generic lambdas are instantiations. By-reference captures are pointers; escaping a dead frame is undefined in the source and is caught only by Section 4.3. `std::function` is ordinary translated library code or an opaque L2 handle; across the boundary it is an `fclosure`. Capture lists are kept in `RFRC` `0x09`.

## 5.10 Other features by standard

| Standard | Features | Treatment |
| :--- | :--- | :--- |
| C++98/03 | classes, templates, exceptions, RTTI, namespaces, STL | sections above, chapters 6 and 8 |
| C++11 | `auto`, `decltype`, rvalue references, lambdas, `constexpr`, variadics, `nullptr`, `enum class`, range `for`, `thread_local`, atomics, `noexcept`, user literals, attributes | resolved by provider or sections above |
| C++14 | generic lambdas, relaxed `constexpr`, variable templates, sized deallocation | as above; sized `operator delete` passes the size |
| C++17 | structured bindings, `if constexpr`, folds, inline variables, guaranteed elision, over-aligned `new`, sequencing rules | bindings are references into a hidden object or `tuple` protocol calls |
| C++20 | concepts, modules, coroutines, ranges, `<=>`, `consteval`, `constinit`, designated initialisers, `[[likely]]`, `std::atomic_ref`, `std::jthread` | modules below; coroutines in chapter 6 |
| C++23 | explicit object parameter, `if consteval`, `[[assume]]`, `std::expected`, `std::mdspan`, `std::print`, `std::generator`, `import std`, extended floating types | extended; `[[assume]]` ignored; `std::unreachable` traps; extended floats per chapter 3 |

## 5.11 Modules and headers

Named modules, partitions and header units are built by the provider in dependency order from a declared module map; the build is closed: every imported module is a declared input. One module unit lowers like one translation unit. Module linkage is not exported from VBF; only entities exported to Vetra appear in `EXPT`. Binary module interface files are provider-private caches keyed by the pin and are never shipped. `import std;` is extended and needs the pinned library's module sources. Global-module-fragment macros behave as in headers.
