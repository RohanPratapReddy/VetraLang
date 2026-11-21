# Language level 1b: diagnostics

The messages that exist only at language level 1b (typed memory). Text, tag and key are the rows of `ladder_messages_b.table` (the machine-readable copy; the generator turns a table key `diag_x` into the constant `MSG_X`). All are single-error, one line `[ERR_BOOT_0nn] <message> (<source>:<line>)`; the source is the unit that contains the offending token (`argv[1]` verbatim for the root). Every message of level 0 and level 1a that a level-1b construct can also raise keeps its text and line rule (examples: `unknown name`, `expected ';'`, `expected ']'`, `unknown type name`, `void is not a valid variable type`, `void is not a valid parameter type`, `redefinition of a parameter or local variable in the same function`, `the left side of <- must be a variable or a struct field`, `$break outside of a loop`, `name is a reserved type name`, `buffer size must be at least 1`, `total $buf size exceeds 4 GiB`, `E1042 implicit narrowing conversion; use an explicit cast`, `integer literal does not fit the type`, `invalid cast`, `not a constant expression`, `more than 255 parameters`, `nesting too deep`, `loops nested deeper than 64 levels`, `type table full; ...` the region message of the core).

Gating: a construct whose feature is off (or the level is 0) raises the level-0 message of the primitive compiler, never one below (the table of section 14 of the semantics lists them). The registry codes `E1000` (type mismatch) and `E1044` (array over the maximum object size) are the codes of `docs/conventions/error-handling-and-diagnostics.md` section 3.2; like `E1042` of level 1a they start the message.

| Key | Tag | Table key | Message | Line |
| :--- | :-: | :--- | :--- | :--- |
| `deref.type` | 1 | `diag_dereference_not_pointer` | dereference of a value that is not a typed pointer | the `*` token |
| `address.operand` | 1 | `diag_address_not_lvalue` | cannot take the address of this expression | the `&` token |
| `address.narrow` | 1 | `diag_address_narrow` | cannot take the address of a variable or field narrower than 64 bits | the `&` token |
| `index.base` | 1 | `diag_index_base` | indexing a value that is not an array, slice or string | the `[` token |
| `index.integer` | 1 | `diag_index_not_integer` | index is not an integer | the first token of the index or bound expression |
| `slice.base` | 1 | `diag_slice_base` | slicing a value that is not an array, slice or string | the `[` token |
| `member.unknown` | 1 | `diag_member_unknown` | unknown member; arrays, slices and strings have len and ptr | the member name |
| `member.assign` | 1 | `diag_member_assign` | len and ptr cannot be assigned | the member name |
| `slice.make.pointer` | 1 | `diag_slice_make_pointer` | the first argument of $slice must be a pointer | the first token of the argument |
| `slice.make.count` | 1 | `diag_slice_make_count` | the second argument of $slice must be an integer | the first token of the argument |
| `sizeof.void` | 1 | `diag_sizeof_void` | void has no size | the type name `void` |
| `type.mismatch` | 1 | `diag_type_mismatch` | E1000 type mismatch | the first token of the converted expression |
| `arith.pointer` | 1 | `diag_pointer_arithmetic` | a typed pointer takes only + or - with an integer | the operator token |
| `operand.notscalar` | 1 | `diag_operand_not_scalar` | a slice, string or array cannot be an operand of this operator | the operator token (for a unary operator: the operator; for `op=`: the operator token) |
| `compare.slice` | 1 | `diag_compare_slice` | only strings and byte slices can be compared with == and != | the operator token |
| `array.value` | 1 | `diag_array_by_value` | an array cannot be passed or returned by value | the type name of the parameter or result; for an argument the first token of the argument |
| `field.type` | 1 | `diag_field_type` | a struct field cannot hold a slice, string or array | the field's type token |
| `type.element.void` | 1 | `diag_element_void` | void cannot be a pointer, array or slice element type | the element type token |
| `type.element.struct` | 1 | `diag_element_struct` | a struct type cannot be a pointer, array or slice element type | the element type token |
| `array.length.zero` | 1 | `diag_array_length_zero` | array length must be at least 1 | the first token of the length expression |
| `array.size` | 1 | `diag_array_too_large` | E1044 array is larger than the maximum object size | the `Arr` token |
| `array.frame` | 1 | `diag_array_frame_size` | an array in a function frame is limited to 65536 bytes; declare a $buf | the name of the variable |
| `foreach.base` | 1 | `diag_foreach_base` | $for over a value that is not an array, slice or string | the first token of the collection expression |
| `foreach.element` | 1 | `diag_foreach_element` | $for over this element type needs the &name form | the loop variable's name |

All 24 are tag 1 (`ERR_BOOT_001`). The only capacity message of this rung is the type table region (`MT_TYPE_MAX` records), reported through the core's region diagnostic with tag 2.

## Which construct raises which message (selection rules)

| Situation | Key |
| :--- | :--- |
| `*p` with `p` of any type other than `&T` (an integer, `ptr`, a slice, an array, a struct) | `deref.type` |
| `&` of a literal, a call, an arithmetic expression, a buffer name, `addr_of(...)` | `address.operand` |
| `&x` of a `bool uint8 int8 int16 int32 uint16 uint32` local, parameter or struct field | `address.narrow` |
| `&s` of a struct variable or struct field | `type.element.struct` |
| `p[i]` with `p` a `&T`, a `ptr`, an integer or a struct | `index.base` |
| `a[i]` with a bool, pointer, slice or array index | `index.integer` |
| `s[a:b]` on a pointer, an integer or a struct | `slice.base` |
| `s.foo`, `a.size` on a slice, string or array | `member.unknown` |
| `s.len <- 1`, `a.ptr <- p`, `s.len += 1` | `member.assign` |
| `$slice(5, 1)` | `slice.make.pointer`; `$slice(p, q)` with a pointer count: `slice.make.count` |
| `$var: &int32 p <- n;` (integer variable), `s <- p` (slice from pointer), `a <- b` with different array types, a `$ret` or argument of a mismatching type with a new kind involved | `type.mismatch` |
| `p * 2`, `p & 1`, `-p`, `p - q` (two typed pointers), `p + q` | `arith.pointer` |
| `s + 1`, `a == b` (arrays), `-s`, `s < t`, `s == 0` | `operand.notscalar` |
| `x == y` with two slices of an element type other than `uint8` | `compare.slice` |
| a parameter of type `Arr[...]`, a result of that type, an array argument | `array.value` |
| a struct field of type `&[T]`, `str` or `Arr[...]` | `field.type` |
| `&void`, `&[void]`, `Arr[void:4]`, `$buf[void:4]` | `type.element.void` |
| `&S`, `&[S]`, `Arr[S:4]`, `$buf[S:4]` with a struct `S` | `type.element.struct` |
| `Arr[T:0]` | `array.length.zero` |
| `Arr[uint64:4294967296]`, `Arr[Arr[uint8:65536]:65536]` | `array.size` |
| a local `$var: Arr[int64:9000] a;` (72000 bytes) | `array.frame` |
| `$for (x in n)` with an integer, pointer or string literal collection | `foreach.base` |
| `$for (x in slices)` where the element is a slice, string or array | `foreach.element` |
| `$sizeof(void)` | `sizeof.void` |
| a cast to or from a slice, string or array | `invalid cast` (level 1a key `cast.invalid`) |
| a constant that is not constant inside `Arr[T:n]` | `not a constant expression` (`const.notconst`) |

## Precedence of detection

The detection order of level 1a holds (lexical errors of a unit first, then the pre-scan silently, then the main pass in token order of the merged stream, `function main is not defined` last). Inside the main pass an expression's errors surface in token order: for `a[i]` the base is attributed before the index, so `index.base` precedes `index.integer`; for a store, the type of the right side is converted (`type.mismatch`) after both sides are parsed and attributed, at the line of the first token of the right side. The pre-scan reads signatures and buffer declarations leniently: a signature whose compound types it cannot read (a length that is not yet a constant it can evaluate) is left to the main pass, which reports the error in source order.

## Run-time trap (not a compiler diagnostic)

| Text | Raised by | Exit status |
| :--- | :--- | :--- |
| `vetra: runtime trap (bounds)` followed by a line feed, 29 bytes in all, on descriptor 2 | a failed index or slice check (`rt_trap_bounds`) | 1 |

No file or line is printed (`bounds.trap` in the semantics).
