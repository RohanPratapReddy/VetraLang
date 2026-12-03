# 4. DISPATCH, DYNAMIC FEATURES, BLOCKS, EXITS AND EXCEPTIONS

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md).

# 4.1 Calls

Every method body has one uniform VBF type:

```text
 %rbfn = fn(ptr<ractor>, i64 self, ptr<i64> args, i32 argc, ptr<kwrec> kw, i64 block) -> i64
```

| Step | Rule |
| :--- | :--- |
| lookup | per-site cache on `(class, version)`; miss: walk the ancestor chain; visibility checked by call form |
| invoke | `call.ind` or `invoke.ind` with the method's code pointer; direct `call` only behind a version guard |
| not found | call `method_missing(name, *args, &blk)`; the default raises `NoMethodError` with the reference message shape |
| `respond_to?` | table query, then `respond_to_missing?` |
| `super`, implicit-argument `super` | lookup after the owner in the ancestor chain; the implicit form passes the current parameter variables |
| `send`, `public_send`, `__send__`, `method`, `define_method`, `instance_method`, `bind_call` | the run-time symbol searches guest method tables only (PROPOSED, RBQ-03); it can never name a host function; built-in methods reachable this way are those of the closed built-in table, and the refused ones of file 1 are not in it |
| `ObjectSpace`, `eval` family reached through `send` | absent from the table, so they raise `NoMethodError` with the policy note |

# 4.2 Open classes and modules

| Feature | Rule |
| :--- | :--- |
| adding or replacing methods at any time, including on core classes | table write; global version bump; operator fast-path flags cleared |
| `include`, `prepend`, `extend` | ancestor chain edit with the reference ordering |
| refinements (`refine`, `using`, `import_methods`) | `using` is lexical: the reader knows which call sites are in scope and their lookup consults the activated refinement set first |
| `instance_eval`, `class_eval`, `class_exec`, `instance_exec` with a **block** | the block runs with `self` (and the definee) substituted: a hidden parameter of every block function |
| `Object#freeze` on classes, `ractor` restrictions | flags |
| hooks `inherited`, `included`, `prepended`, `extended`, `method_added`, `const_missing` | called by the runtime when defined by the guest |

# 4.3 Blocks, procs, lambdas

| Item | Rule |
| :--- | :--- |
| block | `(code, environment, self, definee, home frame tag)`; passed as the `block` argument; materialised as a Proc only when named (`&blk`, `proc`) |
| `yield`, `block_given?` | indirect call; missing block raises `LocalJumpError` |
| argument semantics | proc: auto-splat and padding; lambda and method-like: strict arity |
| `Symbol#to_proc`, `method(:x).to_proc`, composition `>>`, `<<`, `curry` | runtime support |
| optimisation | a block passed to a known built-in iterator (under unredefined flags) is inlined into a loop |

# 4.4 Non-local exits

All are one mechanism on VBF exception handling: `resume` of a control record `struct { kind; tag; value }`.

| Exit | Behaviour |
| :--- | :--- |
| `break` in a block | unwinds to the call that received the block; its pad matches the tag and yields the value |
| `return` in a proc or block | unwinds to the home method; if that frame has returned, `LocalJumpError` (the home frame keeps a liveness flag in the environment) |
| `next` | ordinary `ret` of the block function |
| `return` in a lambda | ordinary `ret` |
| `throw tag, v` | unwinds to the matching `catch`; none: `UncaughtThrowError` raised at the `throw` |
| `ensure` | runs on every path, control records included; an explicit exit inside `ensure` overrides |
| rescue clauses | never catch control records |

The base profile refuses an escaping proc with `return` (engine 26.14.8); the managed profile gives the language's `LocalJumpError`.

# 4.5 Exceptions

| Construct | Rule |
| :--- | :--- |
| `raise`, `fail`, `exception` protocol, `cause` | build the object, capture the backtrace lazily, `resume` |
| `begin`/`rescue`/`else`/`ensure`, modifier `rescue`, method-body clauses | calls inside are `invoke`; the pad tests each clause with `===` in order, binds `$!` and the variable, else `resume` |
| `retry` | branch back to the start of the protected region |
| default clause | `StandardError` only |
| interpreter conditions | division by zero, frozen modification, stack depth, interrupt: guest exceptions, never VBF traps |
| uncaught | printed to the error stream, status 1; `at_exit` handlers run |
| boundary | `Err(ForeignError::Ruby{class_name, message})` |

# 4.6 Evaluation of code from strings

Refused (PGX-1) in every profile: `eval`, string forms of `instance_eval`, `class_eval`, `module_eval`, `Binding#eval`, `RubyVM::InstructionSequence.compile`, `ERB#result`. Visible calls are translation errors (`ERR_RBL_EVAL`); calls reached by name at run time raise `NotImplementedError` naming the policy. `binding` is refused.
