# STATEMENTS, PATTERNS AND TYPE PARAMETERS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Reference: language reference chapters 7 and 8.

## 1. Simple statements

| Statement | Lowering |
| :--- | :--- |
| `Expr` | evaluate, drop the result. A discarded coroutine object is `ERR_PYL_COROUTINE_NEVER_AWAITED` (the reference only warns). In interactive mode printing does not exist |
| `Assign` | evaluate the right side once; assign targets **left to right** (`a = x[i] = f()`); within a target, receiver and index are evaluated at assignment time |
| tuple / list target | iterate the source completely first, then assign left to right; length check with the messages `too many values to unpack (expected N)` / `not enough values to unpack (expected N, got M)`; static tuples need no check; one starred target collects the middle into a new `list` |
| `a, b = b, a` | parallel block arguments; no temporaries in memory |
| `AugAssign` | doc 3 Section 5.6 |
| `AnnAssign` | the annotation is a type fact; without a value it binds nothing; on a non-name target the target sub-expressions are still evaluated |
| `Return` | value moved to the caller; enclosing `finally` and `with` exits run first (the value is computed before them and may be replaced by a `return` inside `finally`, which lint `W_PYL_RETURN_IN_FINALLY` flags; the reference warns since 3.14) |
| `Delete` | name: unbind (doc 2); attribute: only fields declared deletable (bound flag); item: container removal; multiple targets left to right |
| `Pass` | nothing |
| `Break`, `Continue` | branch to the loop exit or header, running intervening `finally`/`with` exits |
| `Raise` | doc 7 Section 6 |
| `Assert` | when `__debug__`: test, else raise `AssertionError(msg)`; the message expression is evaluated only on failure |
| `Global`, `Nonlocal` | affect symbol classes only |
| `Import`, `ImportFrom` (including `lazy`) | doc 9 |
| `TypeAlias` (`type X[T] = ...`) | type information; a use of the alias object as a value supports only equality, `repr`, `__value__` on closed types |

## 2. Compound statements

### 2.1 `if` / `elif` / `else`

`brif` chains. `if __name__ == "__main__":` at module level is resolved at translation time: the block is part of the entry function when the module is the unit's entry, removed otherwise. `if TYPE_CHECKING:` bodies are used for types only. `sys.platform`, `sys.version_info` tests are constant folded for the **target** platform and provider version, and recorded in the cache key.

### 2.2 `while`

```text
bb_head:  cond -> brif bb_body, bb_else
bb_body:  ...        -> br bb_head          (continue -> bb_head)
bb_else:  ...        -> br bb_exit          (else clause: only on normal exhaustion)
bb_exit:                                    (break -> bb_exit)
```

Every back edge carries a cancellation and fuel point: `frt.poll` (`0x20_12E040_010C01F4`) inside translated regions that may run long, so that host cancellation (`KeyboardInterrupt` equivalent) works.

### 2.3 `for`

| Source (static type) | Lowering |
| :--- | :--- |
| `range` | counted loop on `i64`; the step sign selects the comparison; overflow of the last increment cannot occur because the trip count is computed first |
| `list` | index loop re-reading `len` every iteration (mutation during iteration behaves as in the reference) |
| `tuple`, `str`, `bytes` | index loop (code point iteration for `str`) |
| `dict`, views | entry index loop with the version stamp; size change raises `RuntimeError("dictionary changed size during iteration")` |
| `set` | entry loop, same rule with the set message |
| generator | resume loop (doc 7) |
| class with `__iter__`/`__next__` | calls; `StopIteration` is recognised through the typed `Option` form of `__next__` (the lowered `__next__` returns a result tag instead of raising) |
| class with only `__getitem__` | index loop until `IndexError` |
| `zip`, `enumerate`, `reversed`, `map`, `filter` | fused |

`else` runs on exhaustion, not after `break`. The loop target keeps its last value after the loop and is unbound if the loop body never ran (bound flag).

### 2.4 `try`

Handler selection, `else`, `finally` and `except*` are specified in doc 7 Section 6. `except A, B:` without parentheses (3.14) is the same as `except (A, B):`.

### 2.5 `with`, `async with`

```text
mgr = EXPR;  exit = mgr.__exit__ (resolved statically);  v = mgr.__enter__()
TARGET = v                         (a failure here is inside the protected region)
BODY
on normal completion, return, break, continue:  exit(None, None, None)
on exception e:                                  if not truth(exit(type(e), e, tb)): re-raise
```

Several items nest left to right. The lowering uses `invoke` with a cleanup block per item. For managers known to ignore their arguments and never suppress (files, locks, translated `contextlib` managers without `try` around `yield`) the exceptional path calls the exit and resumes. `contextlib.suppress`, `redirect_stdout`, `contextmanager` are in doc 7 Section 7. The traceback argument is available only as `None`-or-opaque; inspecting it is refused.

### 2.6 `def`, `async def`, `class`

Definitions are executed in order at module or function level:

1. evaluate decorators (top to bottom);
2. evaluate positional defaults, then keyword-only defaults, left to right;
3. create type parameter scope (no run time effect in lowered code);
4. create the function or class (static for top level);
5. apply decorators bottom to top (doc 5 Section 8);
6. bind the name.

A conditional or repeated definition of the same name creates distinct entities; the name is then a variable of a function-value type, and the signatures must agree.

## 3. `match`

### 3.1 Compilation

The subject is evaluated once. Cases are tried in order. The patterns are compiled into a decision tree that preserves the observable order of user-visible operations (`__eq__`, `__len__`, `__getitem__`, `keys`/`get`, attribute loads, guards); tests on builtin types may be merged into `switch` (`…010C0003`) on tags, class ids or integer literals. Bindings happen only when the whole pattern succeeded, before the guard; a failed guard leaves them bound (as in the reference).

### 3.2 Patterns

| Node | Test and binding |
| :--- | :--- |
| `MatchValue` (literal, `-1`, `+1`, `1+2j`, dotted name) | `subject == value` |
| `MatchSingleton` `None True False` | identity (`is`) |
| `MatchSequence` | subject is a sequence by the closed list (`list`, `tuple`, `range`, `array`, `deque`, classes registered as `Sequence`); **never** `str`, `bytes`, `bytearray`; length test (`==` or `>=` with a star); subpatterns by index from both ends |
| `MatchStar` | binds a new `list` of the middle; `*_` binds nothing and copies nothing |
| `MatchMapping` | subject is a mapping; for each key (literal or dotted name) a lookup; duplicate keys raise `ValueError`; `**rest` is a new dict without the matched keys |
| `MatchClass` | class id test (`isinstance`); positional subpatterns through `__match_args__` (constant), the self-subject form for `bool int float str bytes bytearray list dict set tuple frozenset frozendict`; keyword subpatterns by attribute; an unset attribute fails the match |
| `MatchAs` | bind, with optional sub-pattern; `_` binds nothing |
| `MatchOr` | alternatives in order; all bind the same names (provider check) and one join block |
| guard | evaluated after binding; false continues with the next case |

If no case matches, execution continues after the statement. No exhaustiveness error is raised, but when the static type is a closed union or enum the engine reports `W_PYL_MATCH_NOT_EXHAUSTIVE` and marks the fall-through edge with the same code as the reference (continue).

### 3.3 Mapping to VBF

| Shape | Operations |
| :--- | :--- |
| enum or union tag | `switch` on the tag |
| class hierarchy | load class id, `switch` or range tests (ids are assigned in preorder so that `isinstance` is one unsigned range test) |
| integer literals | `switch` |
| string literals | length test, then `frt_py_str_eq`(+), or a hash-switch followed by equality |
| sequences | `icmp` on length, `gep.elem`, `load` |

The `match` statement is recorded for recovery as `RFRC` common item `0x01` (switch/match).

## 4. Type parameter lists (PEP 695, 696)

| Node | Lowering |
| :--- | :--- |
| `TypeVar` (bound, constraints, default) | monomorphisation: one instance per requested type argument set, rows in `INST`; the bound selects the member set; constraints give a closed instance set |
| `ParamSpec` | instantiation over the concrete signature of the wrapped callable |
| `TypeVarTuple` | instantiation per arity |
| generic class | one layout per instantiation; `isinstance(x, Box)` accepts every instantiation (class id set); `Box[int]` at run time is the constructor of that instance |
| variance, `infer_variance` | checking only |
| recursion in instantiation | depth limit 32 distinct nested instantiations, then `ERR_PYL_GENERIC_DEPTH` |

Where the type argument is unknown because a generic is used with values of a union type, one instance for the union is built.

## 5. Module top level

Statements of a module lower into its init function in source order. Exceptions raised there propagate to the importer and mark the module failed (a second import runs it again in the reference; the engine runs the once cell again, resetting the module globals).

## 6. Interactive and script forms

| Form | Treatment |
| :--- | :--- |
| `#!` line | `RTRV` trivia |
| REPL constructs (`Interactive` mode) | refused: translation works on files and blocks |
| `.start` files (3.15, PEP 829), `site`, `sitecustomize` | never executed |

## 7. Fused blocks

For a `$lang_block` body block (TE Section 21), the block is lowered as a function whose parameters are the capture list and whose results are the out list. `return` at block level is refused; assignment to a captured name that is not in the out list is local to the block and reported (`W_PYL_CAPTURE_REBOUND`).
