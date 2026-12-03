# DATA MODEL, CLASSES, ATTRIBUTES AND DECORATORS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Reference: language reference chapter 3 (data model). Refines TE Sections 4.3, 23.2.4 and 26.12.3.

## 1. Objects, values, types

| Reference concept | Lowered form |
| :--- | :--- |
| every value is an object | values of `int`, `bool`, `float`, `complex`, `NoneType`, fixed tuples are plain VBF values; everything else is a struct, a handle or a pointer to a managed object |
| identity | pointer identity for mutable objects and instances; refused for value types (doc 3 Section 5.7) |
| type | static type, plus a class id in the object header for class instances |
| mutability | as the type says; `frozen` dataclasses, tuples, `str`, `bytes`, `frozenset`, `frozendict` are never written |
| `object` header | `struct { i32 class_id, i32 flags }` followed by fields; managed objects add the arena header of doc 8 |

## 2. The class builder runs at translation time (closed world)

A `class` statement is executed **by the engine**, not at run time:

1. evaluate the base list (must be statically known classes; `*bases` of a constant tuple allowed);
2. choose the metaclass (Section 9);
3. execute the class body abstractly: assignments with constant or definition values, `def`, nested `class`, `if` on constant conditions; other statements (loops over runtime data, calls with effects) are refused (`ERR_PYL_CLASS_BODY_DYNAMIC`);
4. compute the C3 linearisation; an inconsistent hierarchy is a translation error with the CPython message;
5. apply `__set_name__` for descriptors, then `__init_subclass__` of the parents when their bodies are in the permitted set;
6. build the **shape**: ordered instance fields, class constants, class variables, method table;
7. apply class decorators (Section 8);
8. emit the type rows and methods.

Class body expressions with effects that must happen at run time (for example `x = load_config()`) become part of the module init function, writing a class variable (a module global in the lowered form).

### 2.1 Field discovery

| Source | Field |
| :--- | :--- |
| `__slots__` (constant) | exactly those |
| annotated class variables of a dataclass, `NamedTuple`, `TypedDict` | the declared fields in order |
| assignments to `self.x` in `__init__` and in methods | fields, in first-assignment order, base fields first |
| annotation in class body without value | field declaration |
| assignment to `obj.x` outside the class for an undeclared `x` | refused (`ERR_PYL_ATTRIBUTE_UNKNOWN`): shapes are closed |
| `del self.x` | field gets a bound flag |

Instances never have a dynamic `__dict__`.

### 2.2 Layout

Single inheritance: base fields are a prefix of the derived layout. Multiple inheritance: fields are laid out in reverse MRO order; where a class appears as a base in layouts with different offsets, its methods are specialised per concrete class, or access goes through a per-class offset table (loaded once per method). Class ids are assigned in preorder of the primary-base tree.

## 3. Attribute lookup

The reference algorithm (`object.__getattribute__`) is applied **statically** for `o.name` with `o: C`:

| Order | Candidate | Result |
| :-: | :--- | :--- |
| 1 | data descriptor in the MRO (property with or without setter, a descriptor class with `__set__` or `__delete__`) | call of its `__get__` |
| 2 | instance field `name` | field load, with bound test if needed |
| 3 | non-data descriptor or function in the MRO | method binding, or `__get__` call |
| 4 | plain class attribute | class variable or constant |
| 5 | `__getattr__` | see Section 4 |
| 6 | none | `ERR_PYL_ATTRIBUTE_UNKNOWN` at translation |

When subclasses override a name with a different kind (a field overriding a property, say), the access is a `switch` on the class id over the closed set.

Writes: data descriptor `__set__`; else field store (drop old, store new); a write that would create a class-shadowing instance attribute of a class variable declares a field with a bound flag whose unbound state reads the class variable.

Class attribute writes at run time (`C.count += 1`) are allowed for declared class variables; replacing a method at run time (`C.f = g`, monkeypatching) is refused.

## 4. Dynamic attributes

| Hook | Treatment |
| :--- | :--- |
| `__getattr__`, `__getattribute__`, `__setattr__`, `__delattr__` | refused as general hooks (TE 4.3, 26.12.3). One **proposed** closed form (P-PY-05b, not accepted until the owner agrees): `__setattr__` that only validates and calls `object.__setattr__` with the same name is inlined at every store |
| `__dir__` | refused |
| `__dict__`, `vars()` | refused; `dataclasses.asdict`/`astuple` are generated per class |
| module `__getattr__`/`__dir__` (PEP 562) | refused |
| `getattr(o, runtime_name)` | refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`) |

Under `vm_bridge` all of these work inside the payload.

## 5. Descriptors

| Descriptor | Lowering |
| :--- | :--- |
| function (method) | binding closure or direct call |
| `property`, `functools.cached_property` | getter/setter/deleter calls; cached property: field plus filled flag |
| `staticmethod`, `classmethod` | direct call; `classmethod` receives the class id as hidden argument |
| `__slots__` member | field |
| user descriptor class with `__get__`/`__set__`/`__delete__`/`__set_name__` | the descriptor instance is a class variable; accesses call its methods statically; its per-instance storage must be a declared field (a `WeakKeyDictionary` inside a descriptor follows doc 8) |
| replacing a descriptor at run time | refused |

## 6. Construction

`C(args)` lowers to:

1. `__new__`: only the inherited `object.__new__`, or the `NamedTuple`/immutable-builtin subclass forms generated by the engine; a user `__new__` that returns `super().__new__(cls)` after validation is accepted (it becomes `$static $mtd "new"`); returning another type or a cached instance of another class is refused;
2. allocate (owned or managed, doc 8);
3. call `__init__`; a raise during `__init__` destroys the partially built object, running no `__del__` of `C` before all of `__init__` succeeded (the reference **does** run `__del__` on a partially initialised object: classes with `__del__` therefore get bound flags and the finaliser runs, so behaviour matches);
4. a non-`None` return from `__init__` is a translation error.

Metaclass `__call__` overrides are refused (Section 9).

## 7. Special method table

Special methods are looked up **on the type**, never on the instance. "Static" means resolved at translation time from the static type; "virtual" means through the closed table.

| Group | Methods | Lowering |
| :--- | :--- | :--- |
| lifecycle | `__new__`, `__init__`, `__del__` | Section 6; `__del__` is `$drop` under the rules of doc 8 Section 4 |
| text | `__repr__`, `__str__`, `__format__`, `__bytes__` | calls; default `repr` contains an address (DIFF-4) |
| comparison | `__eq__ __ne__ __lt__ __le__ __gt__ __ge__` | doc 3 Section 5.7; defining `__eq__` without `__hash__` makes instances unhashable (translation error where hashed) |
| hashing, truth | `__hash__`, `__bool__`, `__len__`, `__length_hint__` | calls; hint used only for capacity |
| container | `__getitem__ __setitem__ __delitem__ __contains__ __iter__ __reversed__ __next__ __missing__ __class_getitem__` | calls; `__missing__` for `dict` subclasses; `__class_getitem__` only for type expressions |
| numeric | all forward, reflected (`__radd__`...) and in-place forms, `__neg__ __pos__ __abs__ __invert__ __index__ __int__ __float__ __complex__ __bool__ __round__ __trunc__ __floor__ __ceil__ __divmod__ __pow__ __matmul__` | static dispatch; `NotImplemented` becomes a result tag |
| call, context | `__call__`, `__enter__`, `__exit__`, `__aenter__`, `__aexit__` | calls |
| async | `__await__`, `__aiter__`, `__anext__` | doc 7; `__await__` only as the generated form or delegating to a coroutine |
| descriptor | `__get__ __set__ __delete__ __set_name__` | Section 5 |
| buffer | `__buffer__`, `__release_buffer__` | doc 11 Section 3 |
| copying, pickling | `__copy__`, `__deepcopy__` | calls; `__reduce__`, `__getstate__`, `__setstate__`: only for generated forms, `pickle` loading is refused |
| class hooks | `__init_subclass__`, `__instancecheck__`, `__subclasscheck__`, `__mro_entries__`, `__prepare__` | translation time only when pure; otherwise refused |
| match | `__match_args__` | constant |
| size, finalisation | `__sizeof__`, `__weakref__` | refused / doc 8 |
| annotations | `__annotate__`, `__annotations__`, `__type_params__` | doc 2 Section 6 |

The lowered module holds none of these names. In DCVBF the written name is in `RFNM` (word `0x81_AF60A9_…`, doc 18 Section 7).

## 8. Decorators

### 8.1 Closed table (handled by the class builder or lowering)

`property` (and `.setter`, `.deleter`), `staticmethod`, `classmethod`, `abc.abstractmethod`, `typing.final`, `typing.override`, `typing.overload` (bodies discarded), `typing.runtime_checkable`, `dataclasses.dataclass` (all parameters), `functools.total_ordering`, `functools.cache`, `functools.lru_cache`, `functools.cached_property`, `functools.wraps`, `functools.singledispatch` (closed registration set), `contextlib.contextmanager`, `contextlib.asynccontextmanager`, `enum.unique`, `enum.verify`, `warnings.deprecated`.

### 8.2 User decorators

| Shape | Treatment |
| :--- | :--- |
| a unit function that takes a callable and returns it unchanged (possibly registering it in a constant table at init) | executed at init, identity |
| returns a statically typed closure calling the argument (`def d(f: Callable[P, R]) -> Callable[P, R]`) | the decorated name is the closure; both are lowered; inlined when trivial |
| decorator factory with constant arguments | applied at translation time, specialised |
| anything that inspects the function (`__code__`, signature at run time) or returns a non-callable of unknown type | refused (`ERR_PYL_DECORATOR_UNSUPPORTED`) |

Order: decorator expressions are evaluated top to bottom, applications run bottom to top. The decorator list is recorded as `RFRC` common item `0x04` and Python item `0x20`.

### 8.3 Generated members

| Decorator | Generated |
| :--- | :--- |
| `dataclass` | `__init__` (with `default_factory` calls per construction, `__post_init__`, `InitVar`, `KW_ONLY`), `__repr__` (recursion-guarded), `__eq__`, ordering, `__hash__` per the reference table, frozen writes raise `FrozenInstanceError`, `slots`, `match_args` |
| `Enum`, `IntEnum`, `StrEnum`, `Flag`, `IntFlag` | closed enum: member table in `DATA`, `auto()` resolved at translation, aliases, iteration order, lookup by value (`C(v)` raises `ValueError`) and by name with literal or runtime string (a constant table lookup, which is data access, not reflection), `_missing_` only pure forms; functional API with constant arguments |
| `NamedTuple` | struct with tuple behaviour |
| `TypedDict` | struct when all keys are required and the dict does not escape to untyped code; otherwise `dict[str, closed union]` |

## 9. Metaclasses

| Metaclass | Treatment |
| :--- | :--- |
| `type` | default |
| `abc.ABCMeta` | abstract method set checked at instantiation (translation error); `register` with constant arguments adds to the `isinstance` set |
| `enum.EnumType` | Section 8.3 |
| `typing` internals (`Protocol`, `NamedTuple`, `TypedDict`, `Generic`) | built in |
| user metaclass whose `__new__`/`__init__` are pure functions of `(name, bases, namespace)` | **not accepted**: executing them needs a translation-time interpreter (open question Q-PY-07); refused with `ERR_PYL_METACLASS_UNSUPPORTED` |
| `type(name, bases, dict)` three-argument call | refused |

## 10. Protocols and abstract classes

A `Protocol` used as a parameter type is either monomorphised (call sites with concrete types) or lowered to `fdyn` (data pointer, vtable) when stored heterogeneously. Vtables are built per (protocol, class) pair actually used. `isinstance(x, P)` for a runtime-checkable protocol is answered from the closed class set.

## 11. Singletons and special objects

| Object | Treatment |
| :--- | :--- |
| `None` | unit or option tag |
| `NotImplemented` | translation-time result tag in operator methods |
| `Ellipsis` | own unit type |
| `sentinel("NAME")` (3.15, PEP 661) | distinct unit type per call site; identity tests resolved statically or by tag |
| `type` objects of closed classes | class id value: call (construct), compare, `__name__`, dict key |
| module objects | namespaces resolved statically; passing a module as a value is refused |
| code, frame, traceback objects | refused (traceback only opaque) |
