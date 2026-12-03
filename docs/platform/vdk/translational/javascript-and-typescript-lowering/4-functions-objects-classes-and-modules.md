# 4. FUNCTIONS, OBJECTS, CLASSES, ITERATION AND MODULES

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md).

# 4.1 Calling convention

Every guest function is a VBF function of one **uniform type**, used for `call.ind`:

```text
 %jsfn = fn(ptr<realm>, ptr<fnobj>, i64 this, ptr<i64> args, i32 argc, i64 new_target) -> i64
```

| Rule | Statement |
| :--- | :--- |
| arguments | caller-owned array (an `alloca` or part of its shadow frame); a missing argument reads as `undefined` through an `argc` comparison; extra arguments are ignored unless `arguments` or rest is used |
| specialised entry | a function whose callers are all known and whose parameters are proven unboxed may get a second entity with a static signature, called with `call`; the uniform entry then checks and forwards |
| function object | ordinary object of kind function: `(code pointer from faddr, environment pointer, flags, home object, fields initialiser, realm)` |
| dynamic call | `rt:check_callable`, load code pointer, `call.ind` or `invoke.ind` with `%jsfn` |
| direct call | allowed only when the callee binding is provably unchanged (a module-level function declaration that is never assigned) |
| recursion depth | the prologue compares the realm depth counter; excess throws `RangeError` |

# 4.2 Kinds of functions

| Source | Facts |
| :--- | :--- |
| declaration, expression (named: own binding), arrow | arrows have no own `this`, `arguments`, `super`, `new.target`; they capture those of the enclosing function through the environment; arrows have no `[[Construct]]` |
| methods, getters, setters, computed names | non-constructors with a home object for `super` |
| defaults, rest, destructured parameters | parameter initialisation code at entry, with the separate parameter scope the language requires |
| `arguments` | unmapped (strict or non-simple parameters): a copy. Mapped (sloppy, simple parameters): the parameters live in an environment record and the arguments object is an exotic view of it |
| generator, async, async generator | Section 4.7 and file 5 |
| `bind`, `call`, `apply` | bound function kind; `call`/`apply` are intrinsics that build the argument array |
| `name`, `length` | data properties set at creation |
| closures | environment record chain (file 2 Section 2.5); the capture analysis is per function from scan A |

# 4.3 `this`

| Call form | `this` value |
| :--- | :--- |
| `f()` | `undefined`; a sloppy callee substitutes the global object in its prologue |
| `o.m()`, `o[k]()` | the base object of the reference |
| primitive base | passed unwrapped; a sloppy callee boxes it |
| `call`, `apply`, `bind` | the given value |
| derived constructor | uninitialised until `super()` returns; reading it throws `ReferenceError` |
| module top level | `undefined`; CommonJS: `module.exports` |

# 4.4 Construction and prototypes

| Topic | Rule |
| :--- | :--- |
| `new F(a)` | `rt:construct(F, args, new_target)`: base constructors create the object from `new_target.prototype` before the body; a returned object replaces it |
| prototype chain | `proto` word of the header; `[[Get]]` walks it; `Object.setPrototypeOf` and `__proto__` accessor allowed with the cycle check; a realm epoch invalidates inline caches |
| property descriptors, accessors, `Object.defineProperty`, `freeze`, `seal`, `preventExtensions` | runtime support, full ordinary semantics (lifts the typed-profile refusal, JSQ-02) |
| `Proxy`, `Reflect` | exotic kind and plain built-ins; trap methods are fetched from the guest handler by their fixed names; invariant checks as specified (PROPOSED, JSQ-02) |
| monkey patching built-ins | allowed inside the realm; intrinsic fast paths are guarded by per-intrinsic realm flags |

# 4.5 Classes

| Source | Lowering |
| :--- | :--- |
| class declaration, expression | constructor function object plus prototype object built by initialisation code in element order |
| `extends E` | `E` evaluated and checked (`null` allowed); both prototype links set |
| `super()`, `super.m()`, `super[k] = v` | construct of the home constructor's prototype with the current `new.target`; property access starting at the home object's prototype with the current `this` |
| instance fields, computed field names | names evaluated once at class definition; values by a synthetic field initialiser function run after `this` binds |
| static fields, static blocks | run in order during class definition |
| private fields, methods, accessors (`#x`) | per-class private name keys that are invisible to enumeration, `Reflect` and proxies; brand check on access (`TypeError`) |
| `accessor` keyword | TypeScript only here (file 6) |
| optimisation | a class whose shape is stable gets fixed slot offsets guarded by a shape comparison; the guard failure takes the generic path |

# 4.6 Iteration

`Symbol.iterator` and `Symbol.asyncIterator` protocols; iterator closing on abrupt exit; the iterator helper methods and `Iterator.concat` are runtime support objects. A `for of` over an array, string, typed array, `Map` or `Set` is a counted loop only under the unmodified-iterator realm flag, and it re-reads `length` each step as the array iterator does.

# 4.7 Generators

A generator is lowered to a **resumable function** with existing operations only; no stack switching is needed.

| Part | Form |
| :--- | :--- |
| frame | heap object: `struct { i32 state; i32 mode; i64 sent; i64 this; ...live slots }`; the slot map is a constant used by the collector |
| resume entity | `fn(ptr<realm>, ptr<frame>, i64 sent, i32 mode) -> struct { i64 value; i32 done }` |
| entry | `switch` on `state` to the continuation block of each `yield` |
| `yield v` | store live values, set `state`, return `(v, 0)` |
| resumption | `mode` 0 `next(x)`, 1 `return(x)` (runs `finally` blocks), 2 `throw(x)` (throws at the yield point) |
| `yield*` | delegation loop forwarding all three modes, as specified |
| running and finished states | re-entry throws `TypeError`; finished returns `(undefined, 1)` |
| control flow | the resume function must stay reducible per VBF rules: a continuation inside a loop is entered through the dispatch block, and loops that contain a `yield` are rewritten as a state dispatch inside one outer loop when the direct form would be irreducible |

Real: for `function* g(){ const x = yield 1; yield x*2 }`, `next()`, `next(21)`, `next()` give `1`, `42`, `done true`.

# 4.8 Modules

| Topic | Rule |
| :--- | :--- |
| static `import`, `export`, re-export, `export *`, `export * as ns` | resolved at translation time; ambiguous or missing bindings are translation errors, as the language makes them link errors |
| live bindings | importers load through the exporter's environment slot |
| namespace object | exotic frozen-like object listing export names sorted by code unit |
| cycles | linking and evaluation order of the module records; TDZ errors reproduce |
| evaluation | one VBF function per module; a generated link function calls them in order; initialisation is the block init phase (PGX-11) |
| top-level `await` | the module function is a resumable function; dependants wait on its promise (async module evaluation order) |
| `import()` | literal or provably closed set: `rt:import(module_index)` returns a promise and evaluates once |
| import attributes, JSON modules | `with { type: "json" }` modules become constant data parsed at translation time; other types refused |
| `import.meta` | object with `url` as a logical `vetra:` URL (no host path), `filename` and `dirname` logical |
| CommonJS | module wrapper function with `require`, `module`, `exports`; `require("literal")` links statically and evaluates lazily on first call, preserving partial exports in cycles; `require(ESM)` follows the pinned Node rules |

# 4.9 Evaluation of code from strings

Refused (file 1 Section 1.4). There is no interpreter of guest source in the runtime, no payload that evaluates strings, and `Function.prototype.constructor` of every function throws a `TypeError` whose message names the policy, so the refusal cannot be bypassed through the prototype chain. This run-time throw is needed because the call is not visible syntactically.
