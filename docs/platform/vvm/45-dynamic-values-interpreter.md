# 45. Dynamic values in the interpreter (Python style, not type safe)

Status: **design, nothing built** (2026-12-05). The executor in `vdk/vre/vvm` is held until the compiler is complete, and on 2026-12-04 parts of it
did not compile. Source layout and spellings: [`../vdk/26-indented-layout-front-end.md`](../vdk/26-indented-layout-front-end.md).

Rows marked **proposed** were choices of this design. The owner accepted the recommendations on 2026-12-05 (Section 10).

## 1. Scope

Owner (2026-12-04): non type safe, Python like behaviour only through the Python style wrapper run by the interpreter, not anywhere else.

So a dynamic module is a file marked `$layout: indented dynamic;`, built with `python_layout` and `dynamic_values` on, and run only by the
interpreter. "Not type safe" means that type mistakes appear when the program runs, not when it is built. It does **not** mean that memory can be
corrupted: a wrong type raises an error.

Owner (2026-12-05): the loosely typed forms of the conventions, mixed type values (`$list[any]`, `**kwargs` as a dictionary of `any`) and
attributes added or removed at run time (the class `$attr` stage), also exist only here. Native builds refuse them.

## 2. Approach: no new instructions

A dynamic operation lowers to a call into a **dynamic runtime** written in Vetra, in typed brace source. The bytecode format keeps its
instruction set.

```text
 a + b            ->  dyn_add(a, b)
 o.name           ->  dyn_get_attribute(o, "name")
 o.name = v       ->  dyn_set_attribute(o, "name", v)
 f(x, k=1)        ->  dyn_call(f, [x], {"k": 1})
 if v:            ->  $if (dyn_truth(v))
 for x in v:      ->  dyn_iterate(v), dyn_next(...)
```

The runtime is ordinary checked code, so the unsafe freedom of Python exists only as behaviour of the values, not as unchecked machine access.

## 3. Values

| Kind | Held as | Notes |
| :--- | :--- | :--- |
| `None`, `bool` | tag | |
| `int` | 64 bits | overflow raises `OverflowError`, never wraps (**proposed**; unlimited integers later) |
| `float` | `float64` | |
| `str`, `bytes` | counted object, not changeable | |
| `list`, `dict`, `set` | counted object | shared by every name that refers to it |
| `tuple` | counted object, not changeable | |
| function, method, closure | counted object | |
| class, instance | counted object with a name table | attributes may be added and removed |
| module | counted object | |
| typed handle | counted wrapper of a typed value | opaque: passed on or given back to typed code |

A variable holds a reference to a value. `b = a` gives a second name for the same object, as in Python.

## 4. Memory

| Rule | Content |
| :--- | :--- |
| ownership | the runtime owns every object; dynamic code never frees one |
| release | reference counting, plus a collector for cycles (**proposed**) |
| safety | indexes are checked; a freed object cannot be reached; no addresses or pointers exist at this level |
| borrow checking | the build time borrow checker has nothing to prove between dynamic names; the guarantee comes from counting. Typed code and the runtime itself stay fully checked |
| threads | one interpreter thread owns an object graph; threads exchange copies (**proposed**) |
| limits | memory budget and call depth limit, both settable; exceeding them raises an error, the host stays alive |

## 5. Crossing into typed code

Dynamic code may import typed modules. The reverse is refused.

| Direction | Action |
| :--- | :--- |
| `int`, `float`, `bool` into a typed parameter | tag checked; sized parameters also range checked |
| `str`, `bytes` | lent for the call; if the typed side keeps it, copied |
| `list`, `dict`, `set`, `tuple` | each element checked and copied into a typed container. Changes by the callee are not seen unless the parameter is `&mut`, in which case it is copied back after the call (**proposed**) |
| result out of typed code | converted into a dynamic value |
| a typed struct | into a typed handle; fields declared public can be read |
| a result reference or view | copied; dynamic code never holds a view of typed memory |
| a callback given to typed code | refused in the first version |
| `$secret`, raw pointers, `$unsafe` functions | refused |

A failed check raises `TypeError` (or `OverflowError` for a range) that names the function, the parameter and the user's line. Nothing is converted
silently, except `int` to `float` where the parameter is a float and the value is exact.

Cost: containers are copied at every crossing. Programs with large data should keep it in a typed handle.

## 6. Errors

| Dynamic error | Raised for |
| :--- | :--- |
| `TypeError` | operation not defined for these kinds; failed crossing check |
| `NameError` | reading a name that is not set |
| `AttributeError`, `KeyError`, `IndexError` | missing attribute, key, position |
| `ZeroDivisionError`, `OverflowError`, `ValueError` | arithmetic and value errors |
| `RecursionError`, `MemoryError` | limits of Section 4 |

An uncaught error prints the chain of user lines and ends with a status that is not zero, after buffered output is written. A fault inside typed
code remains a trap and ends the program.

## 7. What is refused

| Item | Reason |
| :--- | :--- |
| `eval`, `exec`, `compile` of text; imports whose name comes from data at run time | no execution of injected text (**proposed**) |
| loading objects that run code while loading | same |
| calls to the operating system that bypass the library | all access goes through typed library functions |
| native compilation, kernels, bare metal profiles | owner rule |
| use of a dynamic module by typed code | owner rule |

## 8. Running and debugging

- The mode is `interpret` ([`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md)). The module carries a
  mark that makes the launcher refuse `native` and `tiered`; the field that carries it is still to be assigned in the format tables. Without that
  mark the owner rule would rest on the compiler alone.
- The verifier checks dynamic modules like any other module.
- The debugger shows user lines, and values with their run time kind; runtime frames are hidden unless asked for.
- A prompt (read, run, print) is **not** planned in the first version.

## 9. Build order

| Order | Work | Needs | Done when |
| :--- | :--- | :--- | :--- |
| D1 | executor builds and runs typed modules again | the held executor work | existing executor tests pass |
| D2 | dynamic runtime library: values, counting, containers, errors; Vetra tests of its own | compiler | leak and cycle tests pass, also under limits |
| D3 | dynamic lowering of the layout; mark and launcher refusal | layout steps L1 and L2, D1, D2 | scripts give the expected output; native build of them is refused; a module with the mark does not run natively |
| D4 | crossing into typed code, classes, exceptions, debugger view | D3 | each row of Section 5 has an accepted and a refused test |

D2 can be written and tested as typed code before the executor works.

Speed is not a goal of the first version: every operation is a checked call. An earlier build of the executor was recorded (2026-11-21, page 37,
Section 17.1) as 12 to 16 times slower than native code on loop and call heavy typed programs; that is not a measurement of the present sources,
and dynamic programs can be expected to be slower again.

## 10. Decisions (recommendations accepted by the owner, 2026-12-05)

| Question | Decision | Not taken |
| :--- | :--- | :--- |
| Integer size | 64 bits, overflow raises | unlimited integers from the start |
| Release of memory | counting with a cycle collector | tracing collector only |
| Containers at the typed border | checked copy | shared adapter objects (faster, much harder to keep safe) |
| `eval` and `exec` | never | behind a further switch |
| First executor step | D1 before the layout steps are finished, so both lines move | wait for the compiler to be complete |
