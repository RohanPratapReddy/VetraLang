# 3. THE LANGUAGE, CONSTRUCT BY CONSTRUCT

- **NOTE**: Status **DESIGN**, full profile. Index: [`0-index.md`](0-index.md). `rt:name` means `frt_go_name`.

# 3.1 Source, declarations, scope

| Construct | Lowering |
| :--- | :--- |
| lexical grammar, automatic semicolons, identifiers, literals (including binary, octal, hex floats, `_`, imaginary, raw strings) | reader |
| `const`, `type`, `var`, `:=`, redeclaration, shadowing, blank identifier, predeclared names | checker; no run-time form for constants and types |
| exported names, internal packages, import forms (dot, blank, alias) | checker; blank import keeps initialisation |
| `new(T)`, `new(expr)` (1.26) | allocation (or `alloca`) initialised with zero or the value |
| composite literals, including embedded or any valid field selector as key (1.27), keyed array and slice literals, maps | field stores in evaluation order; the map literal calls `rt:map_assign` |
| `make` for slice, map, channel | runtime allocation with the size checks that panic |
| `len`, `cap`, `append`, `copy`, `delete`, `clear`, `min`, `max`, `complex`, `real`, `imag`, `close`, `panic`, `recover`, `print`, `println` | built-ins: inline where simple, else runtime |

# 3.2 Expressions

| Construct | Lowering |
| :--- | :--- |
| `+ - *` on integers | `add.wrap`, `sub.wrap`, `mul.wrap` |
| `/`, `%` | zero test and panic; then the case divisor `-1` is separated (`x / -1` is `neg.wrap x`, `x % -1` is 0) and the rest uses `sdiv`, `srem` or `udiv`, `urem`. Real: `-7/2` is `-3`, `-7%2` is `-1`; `int8(127)+1` is `-128` |
| shifts `<< >>` | negative signed count panics; count at least the width gives 0 (or the sign for signed `>>`): compare and `select` around `shl.def`, `lshr.def`, `ashr.def` |
| `& \| ^ &^`, unary `^` | `and`, `or`, `xor`, `and` with `not` |
| comparisons | numeric `icmp`/`fcmp` (ordered; `!=` is `une`); strings through runtime; structs and arrays field-wise; interfaces compare descriptor then value and panic on uncomparable dynamic types |
| `&& \|\| !` | branches |
| string `+`, indexing, slicing, iteration | runtime concatenation; byte index with check |
| index, slice `a[l:h:m]` | checks in specification order, pointer by `gep.elem` |
| selectors, automatic dereference and address, method values `x.M`, method expressions `T.M` | method value binds the receiver at evaluation time (real: a value-receiver method value keeps the old struct after a later mutation) |
| calls, variadics, multiple results, spread `s...` | multiple results as a `struct` result; variadic builds a slice |
| evaluation order | function calls, receives and logical operations left to right as specified; where Go leaves order unspecified the lowering uses left to right |
| function literals | closure record; captured variables by reference (variable is a heap cell if the closure or the variable escapes) |
| type assertion `x.(T)`, comma-ok | descriptor compare; interface target: itab lookup in the closed table |
| receive `<-ch`, comma-ok | file 4 |
| address `&x`, `&T{}`, pointer indirection | escape analysis, null test |

# 3.3 Statements

| Construct | Lowering |
| :--- | :--- |
| assignment, tuple assignment, `op=`, `++`, `--` | right side and index operands evaluated first, then stores left to right |
| `if`, init statements | `brif` |
| `switch` (expression, no tag, `fallthrough`) | ordered compare chain; `switch` terminator for dense distinct integer constants |
| type switch, generic types included | descriptor compares; interface cases by itab lookup |
| `for` forms | block parameters; per-iteration copies of loop variables (1.22) made only when captured or addressed (real: three closures over `i` return `0 1 2`) |
| `range` over array, pointer to array, slice | length evaluated once; value copied |
| `range` over string | UTF-8 decode inline with replacement character |
| `range` over map | `rt:map_iter_init`, `rt:map_iter_next`; start position from the deterministic seeded generator |
| `range` over channel | receive until closed |
| `range` over integer | counted loop |
| `range` over function iterator (`func(yield func(K,V) bool)`) | the body becomes a synthesised closure; `break`, `continue` to outer labels, `return` and `goto` out of the body set a control cell that is tested after the iterator returns; calling `yield` after it returned false panics, as specified; `defer` inside the body registers on the enclosing function |
| labels, `break`, `continue`, `goto` | `br`; the specification's `goto` restrictions keep scopes valid; irreducible graphs from `goto` are rewritten with a dispatch block (`ERR_GOL_CONTROL_FLOW` over budget) |
| `return`, named results | results in SSA or cells (cells when a deferred function can read or write them) |
| `go`, `select`, send | file 4 |
| `defer` | file 5 |

# 3.4 Methods, interfaces, embedding

| Topic | Rule |
| :--- | :--- |
| value and pointer receivers | receiver is the first parameter; wrappers for promotion through embedded fields and for pointer-to-value calls (nil panics) |
| interface satisfaction | decided by the checker; itabs emitted for every (interface, concrete) pair that can be converted statically; pairs reachable only through assertions are built from the closed type set at link time |
| dynamic call | load method pointer from itab, `call.ind` or `invoke.ind`; devirtualised when the concrete type is proven |
| nil interface versus interface holding nil pointer | distinct representations (real: an interface holding a nil `*S` is not equal to `nil`) |
| embedded interfaces, type sets, `comparable`, unions in constraints | checker only |

# 3.5 Generics

| Topic | Rule |
| :--- | :--- |
| instantiation | full monomorphisation per distinct type argument list; no dictionary passing; identical shapes may be merged only when the produced bytes are identical |
| inference, core types, type parameter methods | checker |
| generic methods (1.27) | monomorphised like functions; they never enter itabs (interface methods cannot declare type parameters and generic methods do not satisfy them) |
| recursive instantiation | bounded by count and depth (`ERR_GOL_INSTANTIATION_LIMIT`) |
| type switch and conversion on a type parameter | resolved per instance |
| recovery | `RINS` records instances; `RFRC` common item `0x05` generic origin |

# 3.6 `unsafe` and `reflect` (full profile)

`reflect.TypeOf`, `ValueOf`, field and method enumeration, `Set` on addressable exported values and calls of a method value obtained by constant index are served from type descriptors. Anything that picks code by a string not known at translation time is refused (statically where visible, else a panic with the policy message). `fmt` and `encoding/json` work through the same descriptors; JSON decoding builds only types that appear in the program.
