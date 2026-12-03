# 1. PIPELINE, FRONT END AND PROFILES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 1.1 Pipeline

```text
 .rb files, vendored gems
   | P0 presence: ruby probe and hash pin
   | P1 judge:   ruby -c (syntax only; nothing of the program runs)
   | P2 read:    Vetra reader, per method or top-level statement
   | P3 scope:   local variable resolution, capture, block and non-local exit analysis, literal require closure
   | P4 lower:   one VBF function per method body, block body, class body, file body
   | P5 init:    file bodies as init functions in require order
   | P6 link:    symbol table, FRIT, PGLM, FTYP, verifier check 19
   v
 .vbf (+ DCVBF), as section bytes and 64-bit word runs
```

Class bodies, `define_method` calls and monkey patches are **executed**, not evaluated at translation time: the translator never runs guest code (engine Section 24.1 and PGX-11).

# 1.2 Provider and front end

| Item | Base (engine 26.14.2, unchanged) | Managed (proposed) |
| :--- | :--- | :--- |
| provider | `ruby`, 3.3.0 or newer | `ruby`, 4.0.0 or newer |
| parsing | `Ripper` helper | Vetra reader; no helper program |
| judge | the helper | `["ruby", "--disable-gems", "-c", "<file>"]` with `RUBYOPT`, `RUBYLIB`, `GEM_HOME` cleared, offline |
| disagreement | | provider accepts, reader rejects: `ERR_RBL_READER_DISAGREES` |
| sealed payload | instruction sequence binary tied to the interpreter build | not used |

An alternative front end is the provider's own tree dump; its text is not a stable interface and is not used (RBQ-02).

# 1.3 Profiles and refusals

| Construct | Base | Managed |
| :--- | :--- | :--- |
| open classes, singleton methods, `prepend`, refinements | refused | supported (file 4) |
| `method_missing`, `respond_to_missing?`, `send`, `public_send`, `define_method`, `const_get`, `instance_variable_get/set` | refused (PGX-2) | supported over guest tables only (PROPOSED, RBQ-03) |
| `Thread`, `Mutex`, `Queue`, `Ractor` | refused | supported (file 5) |
| `Integer` | checked `int64` or `int1k` | unbounded |
| `eval`, `instance_eval`/`class_eval`/`module_eval` with a string, `Binding#eval`, `ERB` evaluation | refused | refused (PGX-1) |
| `require`, `load` with a computed path, `$LOAD_PATH` mutation | refused | refused (PGX-3) |
| `require`/`require_relative`/`autoload` with a literal path inside the closed set | refused (a fused import replaces them) | linked statically, run once on first call |
| `Marshal.load` of external data, `YAML.unsafe_load` | refused | refused (PGX-10); `Marshal` of in-process values for deep copy only |
| backticks, `%x`, `system` and `spawn` with a single shell string | refused | refused; argument-vector forms behind a capability (PGX-6) |
| C extensions, `Fiddle`, `ffi` gem | refused | refused (PGX-9) unless replaced by a translated or Vetra implementation |
| `ObjectSpace` enumeration, `_id2ref`, `TracePoint`, `set_trace_func`, `callcc`, `Ruby::Box` | refused | refused |

# 1.4 Loading and packages

| Topic | Rule |
| :--- | :--- |
| closed set | the entry file, files reached by literal `require` and `require_relative`, vendored gems listed with hashes |
| gems | activated by the vendored lock file; no `rubygems` run, no install hooks, no network |
| `require` order | run-time order is preserved: each file body is an init function guarded by a loaded flag; circular require behaves as in Ruby (partially defined) |
| magic comments | `frozen_string_literal`, `encoding`, `shareable_constant_value`, `warn_indent` honoured by the reader |
| `__FILE__`, `__dir__`, `__LINE__`, `caller` | logical `vetra:` paths; lines are program data |
| block limits | one `PGLM` block per file; more than 4096 files are split by gem into modules |

# 1.5 Determinism of the lowering

Symbols, literals, call sites and methods are numbered in source order over files sorted by logical path. No host path or time enters the output.
