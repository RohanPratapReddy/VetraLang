# 2. VALUES, OBJECTS, STRINGS AND MEMORY

- **NOTE**: Status **DESIGN**, managed profile; the base mapping is engine 26.14.3. Index: [`0-index.md`](0-index.md).

# 2.1 The value word `rbv`

An `i64`:

| Low bits | Meaning |
| :--- | :--- |
| `...1` | small Integer `n`, stored as `2n + 1` (63-bit range) |
| `..010` | static Symbol: id in the upper bits |
| `..100` | special: `nil` = `0x04`, `false` = `0x0C`, `true` = `0x14`, internal undefined = `0x1C` |
| `..000` | heap reference: handle `index` (bits 3 to 34) and `generation` (bits 35 to 50) |
| `..110` | reserved; reading it is `trap` reason `type` |

Truthiness: false exactly for `nil` and `false` (two compares). Floats are heap objects unless proven unboxed `f64`. Integers outside the small range are heap bignums; there is one Integer class. Handle dereference is checked as in the JavaScript set; no pointer is built from data.

# 2.2 Objects and classes

| Part | Layout |
| :--- | :--- |
| header | class reference, flags (frozen, shareable, has singleton), instance variable shape |
| instance variables | shape-indexed slots; dynamic names allowed |
| class and module record | name, superclass, ancestor chain (with prepended and included module entries), method table, constant table, class variables, version number |
| singleton class | created on demand |
| method entry | code pointer, arity record, visibility, owner, flags (alias, undefined marker) |
| call site cache | `(class, global version) -> method entry` in the module data image |
| built-in kinds | String, Array, Hash (insertion ordered), Set, Range, Regexp, MatchData, Proc, Method, UnboundMethod, Fiber, Thread, Ractor, Exception, Struct, Data, Rational, Complex, Time, IO, Enumerator, Enumerator::Lazy |

# 2.3 Strings, symbols, encodings

| Topic | Rule |
| :--- | :--- |
| strings | mutable byte buffer plus encoding; code range cache; UTF-8, US-ASCII and ASCII-8BIT fully; other encodings refused at first (`ERR_RBL_ENCODING`) |
| literals | without the magic comment, literals are "chilled": mutation works and emits the deprecation warning of the reference; with `frozen_string_literal: true` they are frozen and shared |
| symbols | literals are static ids in a closed `DATA` table; `to_sym` of run-time text creates a collectable dynamic symbol object (a heap kind, not a static id). The base profile refuses it |
| `Regexp` | own engine with the reference syntax (named groups, look-around, atomic groups, absence operator, Unicode properties), step budget; `$~` and relatives are frame locals |
| numbers | `Float` is binary64 with shortest round-trip printing; `Integer` arithmetic never overflows; `/` and `%` floor; `Rational`, `Complex` in runtime support |

# 2.4 Memory safety and collection

| Topic | Rule |
| :--- | :--- |
| policy | cyclic, shared object graphs: the heap of a Ractor is one collected arena (VVM 6 collected arenas are the target home) |
| algorithm | precise, non-moving mark and sweep in runtime support (`GC.compact` is accepted and does nothing) |
| roots | globals, constants, symbol table, fiber and thread stacks' shadow chains, `at_exit` handlers, pinned handles |
| shadow frames | as in the JavaScript set: entry-block `alloca`, `frt_rb_gc_frame_push` and `_pop`, live references stored before safepoints; one chain per fiber |
| safepoints | calls, allocation, `frt_rb_poll` on call-free back edges |
| captured variables | environment records on the heap; `binding` is refused, so an environment holds only captured names |
| finalisation | `ObjectSpace.define_finalizer`, `WeakRef`, `ObjectSpace::WeakMap`, `WeakKeyMap`: processed at deterministic collection points; excluded from differential comparison |
| frozen and shareable | `freeze` sets a flag every mutator tests (`FrozenError`); deeply shareable objects live in a process-wide immutable arena |
| `$vmem` | `IO::Buffer` and binary buffers are separate extents with `bounds` before every access |
| stacks | each fiber and thread has a reserved `$vmem` range with a guard; exhaustion raises `SystemStackError` at a configured depth |
