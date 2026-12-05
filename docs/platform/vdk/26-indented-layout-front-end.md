# 26. Indented layout front end (Python style source)

Status: **steps L1 and L2 written, mostly untested** (2026-12-05): `compl --enable=python_layout` reads indented files for the forms of Section 7.1; everything else of this
page is design. `--enable=dynamic_values` is refused. `vetra run` does not pass the switch yet. Interpreter side:
[`../vvm/45-dynamic-values-interpreter.md`](../vvm/45-dynamic-values-interpreter.md).

Rows marked **proposed** were choices of this design. The owner accepted the recommendations on 2026-12-05 (Section 13); building them is queued
for the compiler pass.

## 1. What the owner asked (2026-12-04)

1. A thin wrapper in the compiler: code written in a Python style, verbose, with indentation, colons and Python conventions, including use that is
   not type safe, as in Python.
2. Switches in the compiler and the command line for this and for the other language features.
3. Behaviour that is not type safe is possible **only** through this wrapper run by the interpreter, not anywhere else.

## 2. Two levels

| Level | Switches | Types | Runs on | Native programs |
| :--- | :--- | :--- | :--- | :--- |
| layout | `python_layout` | static, checked, partly inferred | native build or interpreter | yes |
| dynamic | `python_layout` and `dynamic_values` | values carry their type at run time | interpreter only | refused |

The layout level is only a different way to write Vetra: same checks, same ownership, same program. The dynamic level is where Python behaviour
lives. Brace source (the normal language) is not changed by either switch.

## 3. Rules that never change

- Memory safety and borrow checking cannot be switched off.
- The kernel preset refuses both switches.
- The standard library, the toolchain tree and the prelude are never read in the dynamic level.
- A brace module may import a layout module. A brace module or a statically typed layout module may **not** import a dynamic module.
- `$secret` values cannot become dynamic values.
- No evaluation of text as code (**proposed**, Section 13).

## 4. Marking a source file (proposed)

The file keeps the `.vtra` ending and states its layout in the first statement:

```vetra
$layout: indented;      # layout level
```

```vetra
$layout: indented dynamic;      # dynamic level
```

A mark is obeyed only when the matching switch is on; otherwise it is an error that names the switch. The mark is per file, so brace libraries
and indented application files can be built together.

```text
vetra compile --enable=python_layout app.vtra
vetra run     --enable=python_layout,dynamic_values script.vtra
```

`vetra run` does not take the switches today (`compile`, `build`, `check` and `emit-vbf` do); this design adds them to it. `vetra run` of a
dynamic source then starts the interpreter by itself; `vetra compile` of it is refused.

## 5. How the wrapper works

```text
 indented source
    -> layout lexer      (line ends, INDENT and DEDENT tokens, brackets continue a line)
    -> layout rewrite    (Python spellings to core forms; line and column kept)
    -> compl front end   (names, types, ownership: unchanged)
    -> layout level:  bytecode -> native program, or interpreter
       dynamic level: dynamic lowering -> bytecode that calls the dynamic runtime -> interpreter
```

It is a pass in front of `compl`, not a second compiler. Diagnostics always point at the line the user wrote. `$` forms stay usable inside
indented files, so nothing of the language becomes unreachable.

## 6. Layout rules

| Topic | Rule |
| :--- | :--- |
| blocks | a line ending in `:` opens a block; the block is the following lines indented deeper |
| indentation | spaces only; a tab in indentation is an error; one file may use any consistent width |
| empty block | `pass` |
| line ends | end a statement; inside `( )`, `[ ]`, `{ }` or after a trailing `\` the line continues |
| semicolons | allowed between statements on one line |
| comments | `#` and `/? ... ?/` as in the core language; `//` is floored division, never a comment |
| docstrings | `'''` or `"""` as the first statement, as in the core |
| braces | `{ }` mean dictionary and set literals only; they do not open blocks |

## 7. Spellings

"Core" is the form the rewrite produces. "Support" says what is known about the core form in `compl` on 2026-12-05: **tested** means a passing
language test uses it (found by text search, not rechecked for this page); **check** means support must be confirmed first; **missing** means
it has to be built.

| Indented form | Core | Support |
| :--- | :--- | :--- |
| `def add(a: int, b: int = 0) -> int:` | `$fn: add(int64 a, int64 b <- 0) -> int64 { }` | tested |
| `def f(*names: str)` | variadic parameter `...str names` | tested |
| `def f(**options)` | dictionary of `any`: dynamic level only | missing |
| `f(a, b=2)` | named argument `b <- 2` (the rewrite turns `=` into `<-`) | `<-` built; `=` is not accepted by the core |
| `return x` | `$ret x;`. `return` is a spelling of indented files only | tested |
| `return a, b` | `$ret (a, b);` | tested; unpacking `a, b = f()` is missing |
| `x = 1` (first time) / again | `$var:` declaration with inferred type / `x <- 1;` | tested |
| `x += 1` | compound assignment | tested |
| `if` / `elif` / `else` | `$if` / `else $if` / `else` | tested |
| `a if c else b` | conditional expression | check |
| `while c:` , `break`, `continue` | `while`, `$break`, `$continue` | tested |
| `for i in range(a, b, s):` | range loop, with step | tested |
| `for k in d:` | loop over a container | tested |
| `for ... else`, `while ... else` | a flag around the loop | missing |
| `and`, `or`, `not` | `&&`, `\|\|`, `!` | tested |
| `==`, `!=` | exact comparison. The core `==` compares floats with a tolerance, so the rewrite must not use it for floats | check |
| `x is None`, `x is not None` | `Option` test. `is` between other values is refused in the layout level | check |
| `x in c`, `x not in c` | `c.contains(x)` | tested for dictionaries |
| `a < b < c` | `a < b && b < c`, `b` evaluated once | missing |
| `a / b`, `a // b`, `a % b` | true, floored, floored remainder (sign of the divisor, as in Python) | `//`, `%` tested; `/` on integers is refused in program sources until the second stage |
| `a ** b` | power | check |
| `a << n`, `a >> n` | `a <&s n`, `a >&s n`. In the core, `<<` and `>>` are comparisons | tested |
| `&`, `\|`, `^`, `~` | the same bit operators | tested |
| `f"{x}"` | f-string | tested |
| `a[i]`, `a[i:j]`, `a[-1]` | index, slice; negative index counted from the end | slices tested; negative index check |
| `[x*x for x in v if x > 0]` | a loop filling a new list | missing |
| `$lambda(x): x + 1` | the core lambda, used as it is; `lambda x:` is refused with this spelling in the message (Section 7a) | tested with parameter types |
| `yield v` | `$yld v;`. `yield` is a spelling of indented files only | tested |
| `match` / `case` | `$match` | tested for enums |
| `class C:` with `self` | Section 7a | partly |
| `@decorator` | `$@ decorator` (Section 7a for the other `@` lines) | tested with hook blocks |
| `with x as n:` | scope with release at its end | check |
| `try` / `except` / `finally` | `$try` / `$catch`; `finally` through a deferred block | see Section 10 |
| `raise E(...)` | `$throw` | see Section 10 |
| `assert c, "m"` | `$assert` | tested |
| `print(...)`, `input()` | console functions of the library | print built |
| `import a.b`, `from a import b` | the core import forms | tested |
| `global x`, `nonlocal x` | write to a module variable / enclosing variable | check |
| `del x` | end of the value's life; later use is an error | missing |
| `async def`, `await` | `$async $fn`, `$await` | tested |

A Python spelling that is not in this table is a compile error that says so. It is never silently given a different meaning.

## 7.1 What is written (steps L1 and L2, parts of L3)

The source is `vetra/vdk/tools/vetrac/compl/bytecode/layout.vtra`; the tests are `tests/vetrac/compl/lang/layout_*` and `err_layout_*`. A
diagnostic names the line and column the user wrote. Only the forms of step L1 as first written have been run; everything since is written and
**untested** (owner, 2026-12-05: tests come after the ordered code).

| Accepted | Notes |
| :--- | :--- |
| `def name(a: int, b: int = 3, *rest: str) -> T:`, `async def`, `-> None`, docstrings | annotations and the result are required |
| `if` / `elif` / `else`, `while`, `break`, `continue`, `pass`, `return`, `yield` | the body goes on the following lines |
| a condition that is a whole number, text, list, dictionary, set or `Option` | the test (not zero, not empty, present) is written out |
| `for x in range(a)`, `range(a, b)`, `range(a, b, s)`, `for x in container` | `s` is a written whole number; `x` is a new name and is not assigned in the loop |
| `x: T = v`, `x = v` (first assignment declares), `x += v`, `a, b = f()` | a name is known in the block that first assigns it and the blocks inside |
| `[1, 2]`, `{"a": 1}`, `{1, 2}` as a first value | the type comes from the first element, which is written as a literal; otherwise write the type |
| a module level `x: T = v`; `global x` | a constant, or a module variable when a function names it `global` |
| `a if c else b` | the core conditional expression (not for texts and other aggregates yet) |
| `x in c`, `x not in c`, `x is None`, `x is not None` | `contains`, `is_none`, `is_some` |
| `a[-1]` with a written number after a name or field; `a[i:j]`, `a[:j]`, `a[i:]` | a slice is a view of the same elements, not a copy |
| `'text'`, `f'..'`, `f"{a and b}"` | single quotes mean text here; the expressions in braces are translated |
| `class C:`, `class C(P):`, fields `x: T = v`, `self`, `__init__`, `__del__`, `@staticmethod`, `super().m()` | fields assigned in `__init__` from a parameter or a literal need no declaration |
| `@dataclass` before a class | a `$struct` |
| other `@name` lines | decorators (`$@ name`); `@repr`, `@align`, `@inline`, `@cold`, `@namespace` and `@word:` lines are core lines |
| `a < b < c` | the middle operand is a name or a number |
| `while` / `for` with `else` | a flag around the loop |
| `with value as name:` | the value lives to the end of the block, where it is released; there is no `__exit__` |
| `try`, `except Kind:`, `except Exception:`, `except:`, `except Kind as e:`, `finally:`, `raise Kind("text")`, bare `raise` | the built in kinds of Section 10 and `EOFError`; the message is written text; `e` is that text (empty when the error came from brace code, or when another indented `raise` ran in between); `finally` runs on every way out, and `return`, `break` and `continue` that would leave it are refused (written, compiled only) |
| `[e for x in v if c]`, `{k: v for ..}`, `{e for ..}`, `list(..)`, `set(..)`, `sum(..)`, `any(..)`, `all(..)` of a generator expression, with any number of `for` and `if` parts | as the value of a new annotated name, of an assignment to a name whose type was written, or of `return` (the function's result type is used); `any` and `all` stop at the answer (written, compiled only) |
| `None`, `return None`, a bare `return`; `Optional[T]` values | `None` is the empty option; a written literal, or a name of a written type that is not optional, given to an optional name, field default, parameter default or result is wrapped; anything else is written `Some(x)`; `== None` is refused in favour of `is None` (written, compiled only) |
| `del a, b` | for a local of the function, in the block that first assigned it: the value is moved away; reading the name later is refused; assigning it again in that block brings it back (written, compiled only) |
| `def` inside a function, `nonlocal` | a closure held by a local (parameters without defaults and `*`; no `async`; it cannot call itself); names around it are read as they are when it runs; assigning one needs `nonlocal`; `nonlocal` is refused in a function that returns a function (written, compiled only) |
| `print(a, b, sep=.., end=.., flush=..)`, `input(prompt)` | each value is turned into text the core way (`true`, not `True`) and written to the standard output at once, so `flush` has nothing left to do; `file=` and `*values` are refused; `input` raises `EOFError` at the end of the input; a file that defines `print` or `input` keeps its own (written, compiled only) |
| `and`, `or`, `not`, `True`, `False`, `==`, `!=` (exact), `<<`, `>>`, `//`, `%`, `a, b` as a result | `not` takes the following comparisons, as in Python |
| `list[T]`, `dict[K, V]`, `set[T]`, `tuple[A, B]`, `Optional[T]`, `T \| None`, `int`, `float`, `&T`, `&mut T` | |
| `assert c, "m"`, lines joined by brackets or `\`, `;` between simple statements, `#` and `/? ?/` comments | |
| lines that start with a `$` word | core lines, copied with what their braces hold |

Method names of lists, dictionaries and texts are those of the core (`push`, not `append`), and values are turned into text the core way.

Tools (written, compiled only): `vfmt` formats an indented file by its own rules (four spaces a level, continuation lines move with their
statement, trailing blanks dropped, at most two blank lines, one final newline; strings kept; a tab in indentation or an indentation that
matches no block is refused; never turned into braces). `@test` before `def name() -> None:` at module level is the core `$test` block of
that name. `vetra compile`, `build`, `check` and `emit-vbf` hand `--enable=python_layout` to the compiler.

Not written, and what each needs: `vetra run` itself is not built (it waits for the runtime and the held executor), so it takes the
switches when it exists. `vlint`, `vdoc` and editor support read the written source; they need the compiler to hand out the rewritten
program with its position map (an option of `compl`, not written). The dynamic level needs the held executor: D1 (the executor builds and
runs typed modules, including the container `compl --emit-vbf` writes today), the dynamic runtime library (D2, can be typed code first), a
module mark in the format tables that makes the launcher refuse `native` and `tiered` (not assigned), and then the dynamic lowering (D3).

Refused by name, because the core would read them otherwise or they are not translated yet: a bit operation next to a comparison without
parentheses, `-a ** b`, a comprehension anywhere else (as an argument, a generator expression kept in a name, `min` and `max` of one),
`del` of an element or attribute, `lambda x:`, `import` in Python spelling, slices with a step, a precision without a type letter in a
format, strings inside the braces of a formatted string, a block body on the line of its header, tabs in indentation, and the mark in a
kernel or with `dynamic`.

## 7a. Structs, functions and classes

Follows [`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md). What `compl` accepts of that
document today is recorded in [`../../audit/structs-and-functions.md`](../../audit/structs-and-functions.md); several rows below need the core
work listed there first.

| Topic | Rule in indented files |
| :--- | :--- |
| methods | `def m(self, x: int) -> int:`. `self` as the first parameter is a spelling of indented files (the core has no receiver parameter, Section 4.5 of the convention); it reads as `$cslf`. A method without `self` needs `@staticmethod` |
| classes | `class C:` is `$cls`; `class C(P):` sets `$parent`; one parent only |
| `__init__`, `__del__` | the class constructor and destructor (`$init`, `$drop`; today the compiler accepts `$build` and `drop()`) |
| other `__x__` names | refused (`E0802`) until each is given a core meaning |
| `super().m()` | `$super.m()`; missing in the core today |
| privacy | `_x`, `x_`, `$_x` keep the convention's meaning (Section 4.4) |
| returning the receiver | `-> C` returns a new value; `return self` for chaining is written `-> &$cslf`; missing in the core today |
| data classes | `@dataclass class P:` with annotated fields is a `$struct`; instances are built with named fields |
| same name twice | refused: no overloading by types or count |
| defaults | evaluated at each call, unlike Python; a defaulted parameter may not precede a required one |
| `*args` | one element type, `...T`; the compile time packs of the convention (Section 30.7) keep their `$var *name` spelling |
| brace bodied `$` constructs | after a `$` construct (`$stmac:`, `$pl:`, `$struct:` resource forms) braces open a core block that is copied unchanged; otherwise braces are dictionary and set literals |
| `@` lines | the core attributes (`@repr`, `@align`, `@inline`, `@cold`, `@namespace`, ...) and the modification forms `@fn:`, `@struct:`, `@cls:` keep their core meaning; every other `@name` before a definition is a decorator |

## 8. Types in the layout level

| Written | Vetra type |
| :--- | :--- |
| `int` | `int64` |
| `float` | `float64` |
| `bool`, `str`, `bytes` | the core types |
| `list[T]`, `dict[K, V]`, `set[T]` | `$list[T]`, `$dict[K, V]`, `$set[T]` |
| `tuple[A, B]` | `(A, B)` |
| `Optional[T]`, `T \| None` | `Option[T]` |
| `None` as a result | `void` |
| any sized name (`int32`, `uint8`, `float32`, ...) | itself |

Rules (**proposed**):

1. Parameters and results of functions are written. Local variables are inferred from their first assignment. Class fields are declared in the
   class body, or inferred from assignments in `__init__` when each field has one clear type.
2. A variable keeps one type. Assigning another type is an error.
3. A name belongs to the whole function, as in Python. Reading it on a path where it was not assigned is a compile error.
4. A condition may be a `bool`, a number (not zero), a string, list, dictionary or set (not empty) or an `Option` (present). The rewrite writes
   the test out; no value changes its type.
5. `int` has 64 bits. Overflow follows the build profile of the core; there is no unlimited integer.

## 9. Where it differs from Python

These follow from keeping the layout level a safe, static Vetra program. The dynamic level removes the first four.

| Python | Layout level |
| :--- | :--- |
| `b = a` makes two names for one list | ownership: the list moves to `b`, or is borrowed; using `a` after a move is a compile error. Write `a.clone()` for a copy |
| a list holds mixed types | one element type |
| attributes can be added at run time | fields are fixed |
| unlimited integers | 64 bits |
| `eval`, `exec`, changing classes at run time, `pickle` | not available |
| the Python standard library | not available; imports name Vetra modules |

This is not a Python implementation: existing Python programs will in general not run unchanged.

## 10. Exceptions

The core throws and catches numbers (`$throw code, value`, `$catch (e: 3)`). Python needs classes, messages and a hierarchy.

| Step | Content |
| :--- | :--- |
| first | `raise` and `except` for a fixed set of built in kinds (`ValueError`, `TypeError`, `KeyError`, `IndexError`, `ZeroDivisionError`, `RuntimeError`), each a reserved code with a message kept by the layout runtime; `except Exception` catches all of them |
| later | user exception classes with single inheritance, matched by a table made at compile time |
| not planned | exception groups, tracebacks as objects |

The `exceptions` switch applies: with it off, `raise` and `try` are refused. Core traps (bounds, overflow) stay traps in the layout level.

## 11. Other feature switches

The switches of [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md), Section 3.3.4a, apply to the
rewritten program: `class` needs `classes`, a parent needs `inheritance`, list and dictionary literals need `containers`, `async def` needs
`async`. The message names the switch and the line written by the user.

## 12. Tools and build order

| Tool | Needed |
| :--- | :--- |
| `vfmt` | formats indented files by their own rules; never turns them into brace files |
| `vlint`, editor support, `vdoc` | read the rewritten program, report user positions |
| `vtest` | runs `$test` functions written as `@test def ...` (**proposed**) |

| Order | Work | Needs | Done when |
| :--- | :--- | :--- | :--- |
| L1 | layout lexer and mark; rewrite of functions, variables, conditions, loops, operators; `--enable=python_layout` | switches (built) | paired programs, one brace and one indented, give identical output; wrong indentation and unknown spellings are refused with the right line |
| L2 | inference rules of Section 8, classes, literals, f-strings, slices | L1 | same pairing; each rule has an accepted and a refused case |
| L3 | the "missing" rows of Section 7 | L2 | each row has a test |
| L4 | exceptions, first step | L2 | catch, message, re-raise, `finally` |
| L5 | formatter and tools | L2 | formatting twice changes nothing |
| D1 to D4 | dynamic level | interpreter page, Section 9 | see there |

## 13. Decisions (recommendations accepted by the owner, 2026-12-05)

| Question | Decision | Not taken |
| :--- | :--- | :--- |
| How a file is marked | a `$layout:` first statement in a `.vtra` file | a second file ending |
| Annotations in the layout level | required on parameters and results | infer across functions (slow, unclear errors) |
| `int` in the layout level | 64 bits | unlimited integers (needs a big number runtime first) |
| `eval`, `exec`, loading code or objects from data | never, in either level; follows the rule against remote execution and injected input | allow in the dynamic level behind another switch |
| Aliasing in the layout level | keep ownership; ask for `clone()` | copy silently (hidden cost, surprising results) |
| `$` forms in indented files | allowed | refused |
| Lambdas | the core `$lambda` spelling (owner decision R3-4 of the convention) | accept `lambda x:` |
| `self`, `return`, `yield`, `__init__` | accepted as spellings of indented files only | require `$cslf`, `$ret`, `$yld`, `$init` |
| `$list[any]`, `**kwargs` of `any`, run time `$attr` | dynamic files only; native builds refuse them | keep them in brace source |
| Braces and `@` lines | as in Section 7a | braces only for literals |
