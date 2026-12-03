# NAMES, SCOPES, CLOSURES AND STATIC TYPES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Reference: language reference chapter 4 (execution model).

## 1. Blocks and scopes

| Block | Scope kind | Visible to nested functions |
| :--- | :--- | :-: |
| module | global | through global lookup |
| function body, `lambda` | function | yes |
| class body | class | **no** |
| comprehension (list, set, dict) | inlined into the enclosing function (reference behaviour since 3.12, PEP 709) with private iteration variables | n/a |
| generator expression | function | yes |
| type parameter list, `type` statement value, bound, constraint, default | annotation scope (lazy; can see an enclosing class namespace) | n/a |
| annotations (3.14, PEP 649/749) | annotation scope, evaluated on demand | n/a |

## 2. Binding analysis (engine's own symbol table)

For every block the engine computes, per name, exactly one class:

| Class | Condition | Lowered storage |
| :--- | :--- | :--- |
| `LOCAL` | bound in a function block and not declared `global`/`nonlocal`, not captured | SSA value or `alloca` slot |
| `CELL` | local of this block, referenced by a nested function | see Section 3 |
| `FREE` | referenced, bound in an enclosing function | environment field or by-value capture |
| `GLOBAL_EXPLICIT` | declared `global` | module global entity |
| `GLOBAL_IMPLICIT` | referenced, bound nowhere in the function chain | module global entity or builtin |
| `BUILTIN` | resolves to no module binding and is in the closed builtin table | direct operation or runtime import |
| `CLASS_MEMBER` | bound in a class body | class shape entry (doc 5) |
| `PARAM` | parameter | block parameter of the entry block |
| `ANNOT_LAZY` | referenced only from an annotation scope | type information only |

Binding operations: assignment (all target forms), augmented and annotated assignment, `:=`, `for` and comprehension targets, `with ... as`, `except ... as`, capture patterns, `import`, `def`, `class`, `type`, type parameters, `del` (which binds the name to the block as well).

### 2.1 Rules that must be reproduced

| Rule | Lowering consequence |
| :--- | :--- |
| a name bound anywhere in a function is local in the whole function | a read before binding is `UnboundLocalError`: definite assignment analysis; if a read may be unbound, the slot carries an `i1` "bound" flag and the read branches to a raise block |
| `del x` unbinds | the flag is cleared; the value is dropped (doc 8) |
| `except E as e` deletes `e` at the end of the handler | explicit unbind on every handler exit |
| the walrus in a comprehension binds in the containing function (not in a class body: provider error) | the target is a slot of the containing function |
| the first iterable of a comprehension is evaluated in the enclosing scope | evaluated before the inlined loop; a class-body comprehension cannot see class names except there |
| `global` after use, `nonlocal` without an enclosing binding, parameter declared global | provider errors |
| private name mangling | applied by the engine to every identifier `__x` (not ending in two underscores) inside a class body, including in nested functions, before symbol analysis |
| class body lookup order | class namespace, then global, then builtin; with closures `LOAD_FROM_DICT_OR_DEREF` order. Evaluated at translation time by the class builder (doc 5) |

### 2.2 Module globals

Module code runs once, in order. The engine computes for each global:

| Global kind | Condition | Lowering |
| :--- | :--- | :--- |
| constant | bound exactly once at module top level to a constant expression, never rebound anywhere | `CNST`/`DATA` entry; reads are `cref` |
| frozen definition | bound once by `def`, `class`, `import`, `type`; never rebound | direct entity reference (`call X`) |
| variable | anything else | `global` entity with a static type; read `gaddr` + `load.n`; write `store.n` |
| conditionally defined | bound in only one branch of top level control flow | variable with a bound flag; `NameError` branch on read |

A function that writes a global which another module imported by value sees no change there (same as the reference, because `from m import x` copies the binding). `import m` followed by `m.x` reads the live global.

Module top level code becomes the **init function** of the block (`PGLM` flag `INIT_PHASE`), run once under a once cell in import order (doc 9).

### 2.3 Dynamic namespace access

`globals()`, `locals()`, `vars()`, `dir()` without a static type, frame objects (`sys._getframe`, `inspect.currentframe`), writing into `__dict__`, and `del` of a builtin are refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN` for name-driven reads and writes, TE 26.12). Since PEP 667 `locals()` in a function returns a snapshot; the engine does not provide even the snapshot at L1/L2 (proposal P-PY-05 would allow it for a frozen set of names).

## 3. Closures

### 3.1 Capture strategy

| Case | Strategy |
| :--- | :--- |
| captured variable never rebound after the closure is created and its value is immutable or a managed reference | **by value**: copied into the environment |
| captured variable rebound later (late binding), or written through `nonlocal` | **cell**: a one-field box in the managed arena (or in the frame when the closure cannot escape); both the frame and the environment hold the cell pointer |
| the closure never escapes (called directly, passed to a non-retaining callee) | **lambda lifting**: free variables become extra parameters, no environment, direct `call` |

Late binding is semantic: `[lambda: i for i in range(3)]` yields three closures that all return 2; this forces a cell for `i`.

### 3.2 Representation

A function value has `FTYP` `fclosure`: `struct { ptr fn, ptr env }`, `env` 0 none, 1 owned box, 3 runtime handle (managed). The lifted function takes the environment pointer as its first parameter. Calls through a function value are `call.ind` with the declared function type; a call to a statically known function is `call`.

| Operation on a function value | Rule |
| :--- | :--- |
| equality, `is` | identity of the closure object |
| `__name__`, `__qualname__`, `__doc__`, `__module__` | constants when the function is statically known; otherwise refused |
| `__closure__`, `__code__`, `__globals__`, `__defaults__` writes | refused |
| default values | evaluated **once** at definition execution, left to right; constant defaults go to `DATA`; non-constant or mutable defaults live in a module global (or in the closure environment for nested functions) created by the definition site, so that the well-known shared mutable default behaves as in the reference. This refines TE 26.12.3, which refused non-constant defaults (D-PY-12) |

## 4. Static types

### 4.1 Type lattice

| Static type | Values | VBF form (details in doc 6 and 13) |
| :--- | :--- | :--- |
| `Never` | no value | `never` |
| `NoneType` | `None` | `void` as a result; otherwise tag of `foption` |
| `bool` | | `i1` in values, `i8` in memory |
| `int{w}` | `w` = 64 (default), or `int1k`, or `big` | `i64`, `i1024`, runtime handle |
| fixed-width annotations | `$std` fixed types made visible to Python as `vetra.int32` and so on (proposal P-PY-06) | `iN` |
| `float` | | `f64` |
| `complex` | | `vec(f64, 2)` |
| `str`, `bytes`, `bytearray`, `memoryview` | | `fstr`, `fslice`, structs |
| `tuple[T1, ..., Tn]`, `tuple[T, ...]` | | `struct`; homogeneous variable length is `(ptr, len)` |
| `list[T]`, `dict[K, V]`, `set[T]`, `frozenset[T]`, `frozendict[K, V]`, `deque[T]` | | managed or owned handle |
| `range`, `slice` | | structs |
| class instance `C` (closed world, with subclasses) | | pointer to object, class id in header |
| `Optional[T]` | | `foption` (null niche for pointer types) |
| closed union `A \| B` | at most 64 members | tagged struct |
| `Literal[...]` | | base type, with compile-time range facts |
| `Callable[[A], R]` | | `fclosure` |
| `Iterator[T]`, `Generator[Y, S, R]`, `Coroutine`, `AsyncIterator[T]`, `Awaitable[T]` | | state pointer plus resume function (doc 7) |
| `Protocol` P | structural | `fdyn` (data pointer, vtable), built per concrete class at the use site |
| `TypedDict`, `NamedTuple`, `dataclass`, `Enum` | | struct, struct, class, closed enum |
| `type[C]` | a class object | class id `i32` over the closed hierarchy |
| `Any`, `object` used operationally, unknown | | **no L1/L2 form** (D-PY-05) |

`object` is permitted as a static type only where the program applies nothing but identity, `repr`, `str`, equality by identity and pattern or `isinstance` tests over the closed world; it is then a tagged managed reference.

Word form (doc 18 Section 6.1): `NoneType` `0x21_000000_00000000`, `bool` `0x21_000000_30000000`, `int` `0x21_000000_40004000`, `int1k` `0x21_000000_40040000`, `float` `0x21_000000_60004000`; every other row of this table is referenced by a type row index (`0x80000000 | type_uid` in an operand word).

### 4.2 Sources of type facts, in priority order

1. literals and constructors of closed builtins;
2. annotations on parameters, returns, variables and class fields (PEP 484, 526, 604, 646, 695, 696);
3. stub files (`.pyi`) pinned by hash, for vetted signatures only;
4. flow-sensitive inference inside a function, and bottom-up over the call graph of the unit for unannotated **private** functions;
5. nothing else. Run-time observations of the reference interpreter are never a source of types.

### 4.3 What static typing may be used for (decision D-PY-09)

| Use | Allowed | Condition |
| :--- | :-: | :--- |
| choosing a representation and operation | yes | every value that enters the typed region from outside is checked at the boundary |
| direct call and devirtualisation | yes | closed world: no subclass outside the unit |
| removing an `isinstance` test | yes | the static type proves it on every path |
| removing bounds, bound-variable, division or overflow checks | only from range facts proved by analysis, never from an annotation alone | |
| trusting `cast()`, `# type: ignore`, `TypeGuard`/`TypeIs` bodies | no | `cast` lowers to a checked conversion; guard functions are lowered and their result is verified by a class test where the narrowing is used for layout |
| `@final`, `Final` | yes, after checking that the unit does not violate them (a violation is a diagnostic) | |
| memory safety | **never** depends on an annotation | |

### 4.4 Gradual boundaries

A value crossing into a typed function from the Vetra side, from a payload, or from a managed `object` is checked: exact class for `int`, `float`, `str` (an `int` is accepted where `float` is annotated and converted, as the typing rules say; `bool` where `int` is annotated is accepted and widened), length and element type for containers at copy boundaries (element checks happen during the copy), class id for instances. Failure raises `TypeError` with the parameter name, surfaced as `Err` at the fusion boundary.

An exported function must annotate every parameter and the result (`ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`, TE 26.12.8).

### 4.5 Inference algorithm

Per function, on the control flow graph:

1. each definition gets a type from its expression;
2. joins take the least upper bound: equal types, else a closed union, else (for classes) the nearest common base whose used operations all members support, else failure;
3. iterate to a fixed point; widening after 8 rounds turns an unstable union into failure;
4. `isinstance`, `issubclass`, `is None`, equality with literals, pattern matching and `TypeIs` narrow along edges;
5. failure at any value that is used by an operation produces the diagnostic `ERR_PYL_TYPE_UNRESOLVED` with the definition spans that disagree.

Empty containers take their element type from the first use that constrains it within the function; if none does, an annotation is required. `list` that receives `int` and later `float` becomes `list[int | float]` (tagged), it is never silently converted to `list[float]` because printing would differ.

## 5. Specialisation and deoptimisation

| Layer | What happens | Deoptimisation |
| :--- | :--- | :--- |
| translation time (`native_transpile`) | monomorphisation: one function entity per requested instantiation of type parameters (PEP 695 generics, `TypeVar`), recorded in `INST`; constant defaults and `Literal` arguments may specialise | **none**: there is no speculative assumption in the emitted VBF, so there is nothing to deoptimise |
| closed unions and `Protocol` | `switch` on the tag or class id, or `call.ind` through a vtable | none |
| boundary guards | a failed check raises; it does not fall back to a dynamic path | none |
| VVM tiering of the emitted VBF | the executor may speculate on profile data and must deoptimise to the interpreter (vvm 5, vvm 37 Section 10); this is invisible to Python semantics | owned by the VVM |
| `vm_bridge` payloads | CPython's specialising interpreter and JIT behave as in the reference; the engine neither controls nor depends on them | owned by CPython |

A profile from the reference interpreter may be used **only** to pick which instantiations to build eagerly and to order `switch` cases; it must not change results or remove checks, and builds stay deterministic because the profile is a pinned input of the cache key.

## 6. Annotations at run time (PEP 649, PEP 749)

Annotations are not evaluated while the module runs. `__annotations__`, `__annotate__`, `annotationlib.get_annotations` and `typing.get_type_hints`:

| Use | Rule |
| :--- | :--- |
| consumed at translation time (dataclass fields, `NamedTuple`, `TypedDict`) | yes, by the class builder |
| read at run time of a statically known object, format `STRING` | constant strings in `DATA` when requested (they are part of the program text, hence plain VBF may hold them as data) |
| format `VALUE` | only when every annotation names a type of the closed world; returns the engine's type descriptor, which supports equality, `repr` and `isinstance`; anything else refused |
| evaluation with side effects | refused (an annotation containing a call other than the typing constructors) |
