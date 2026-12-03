# 3. THE LANGUAGE, CONSTRUCT BY CONSTRUCT

- **NOTE**: Status **DESIGN**, managed profile. Index: [`0-index.md`](0-index.md). `rt:name` means `frt_rb_name`.

# 3.1 Lexical structure and literals

| Construct | Lowering |
| :--- | :--- |
| comments, `=begin`/`=end`, `__END__` and `DATA` | trivia; `DATA` is a constant byte string |
| leading `\|\|`, `&&`, `and`, `or` continuation (4.0), leading `.` | reader |
| numbers, including rational `r` and imaginary `i` | constants built at init when not small |
| strings, interpolation, heredocs (squiggly), `%` literals, adjacent concatenation, character literals | `rt:str_new`, interpolation calls `to_s` by dispatch |
| arrays, hashes, shorthand `{x:, y:}`, ranges (endless, beginless), regexps (with `o` flag cache) | runtime constructors; constant folding only for immutable literals |

# 3.2 Variables, assignment, operators

| Construct | Lowering |
| :--- | :--- |
| locals | SSA values; captured or fiber-live ones in environment or frame slots; use before assignment on a path yields `nil` as the language does |
| `@ivar`, `@@cvar`, `$gvar`, constants `A::B` | shape lookup, class chain lookup, global table, constant lookup through lexical scopes then ancestors with `const_missing` for guest definitions; constant caches invalidated by the version |
| multiple assignment, splats, nested targets, `*nil` (4.0: yields no elements without calling `to_a`) | specified evaluation order |
| `op=`, `\|\|=`, `&&=` | receiver and index evaluated once |
| arithmetic and comparison operators | method calls; small-integer and float fast paths guarded by a "basic operator redefined" flag per class and operator |
| `&&`, `\|\|`, `not`, `and`, `or`, `!` | branches (`!` dispatches when redefined) |
| `&.` | `nil` test, arguments not evaluated on the nil edge |
| ternary, flip-flop | branches; flip-flop keeps a frame boolean |
| `defined?(x)` | static or table query without calling |
| rightward assignment `=>`, boolean pattern test `in` | pattern lowering |

# 3.3 Control flow

| Construct | Lowering |
| :--- | :--- |
| `if`, `unless`, modifiers | `brif`; value is the last expression, else `nil` |
| `while`, `until`, `begin ... end while`, `loop` | loop blocks; poll on back edge; `loop` rescues `StopIteration` |
| `for x in e` | call of `e.each` with a block assigning the outer local |
| `case`/`when` | `===` calls in order; `switch` only for small-integer literals with unredefined `===` |
| `case`/`in` | patterns: value, array, find, hash, alternative, binding, pin, guard; `deconstruct` and `deconstruct_keys` called as specified; no match raises `NoMatchingPatternError` or `NoMatchingPatternKeyError` |
| `break`, `next`, `redo` | `break` and `next` per file 4; `redo` is refused by this set (`ERR_RBL_REDO`) |
| `return` | `ret`, or non-local exit (file 4) |
| `BEGIN`, `END`, `at_exit` | init order and exit handler list |
| `catch`/`throw` | tagged non-local exit |

# 3.4 Definitions

| Construct | Lowering |
| :--- | :--- |
| `def`, endless `def f(x) = e`, singleton `def self.f`, operator methods | one VBF function each; the `def` expression registers it at run time and yields the symbol |
| parameters: required, optional, rest, post, keywords, double splat, block, destructuring, anonymous forwarding `*`, `**`, `&`, `...`, `it`, numbered `_1` | argument adaptation prologue; arity errors are `ArgumentError` |
| `class`, `module`, `class << self`, superclass expressions, reopening | run-time registration; the body is a function with `self` the class |
| `public`, `private`, `protected`, `module_function`, `attr_*` | method table operations |
| `alias`, `undef`, `remove_method` | table operations plus version bump |
| `Struct.new`, `Data.define` | runtime class construction from symbols |
