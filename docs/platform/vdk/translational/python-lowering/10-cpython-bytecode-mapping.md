# CPYTHON 3.15.2 BYTECODE MAPPING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md).
- **NOTE (role)**: bytecode is **not** an input of the lowering (D-PY-04). This table shows for every instruction number of `Include/opcode_ids.h` (tag `v3.15.2`) where its effect is in the lowered program, so that nothing of the reference's execution model is silently missing. Listings from the 3.14.4 host differ in details (for example the operands of `GET_ITER` and `POP_ITER`).
- **NOTE (generated)**: the tables were produced from the header file by a script that fails if a number is left uncovered.

## 1. Classes

| Class | Meaning |
| :--- | :--- |
| lowered | the effect is realised by the VBF operations listed |
| absorbed | stack-machine or interpreter bookkeeping, or work done at translation time; no operation |
| not used | never produced for an accepted program, or exists only inside the reference implementation |

The **words** column gives the lead words (doc 18) of the operations named, in the same order, with the default header; async operations carry the async execution class, floating operations the strict float field. The proposed mirror words (P-PY-20) are all of the form `0x20_hhhhhh_0C000nnn`. A lowering through a `frt_py_*` import is the `call` word preceded by the import's `0x83` word.

## 2. Instructions 0 to 128

| No. | Instruction | Class | Construct | Lowering | VBF operations | Words |
| --: | :--- | :--- | :--- | :--- | :--- | :--- |
| 0 | `CACHE` | absorbed | inline cache slot | none: caches belong to the reference interpreter | - | - |
| 1 | `BINARY_SLICE` | lowered | `a[b:c]` | slice routine | `call` | `0x20_02E040_010C00C0` |
| 2 | `BUILD_TEMPLATE` | lowered | t-string `Template` | struct build | `insert`, `call` | `0x20_02E040_010C00BC` `0x20_02E040_010C00C0` |
| 3 | `BINARY_OP_INPLACE_ADD_UNICODE` | lowered | string accumulation | builder append | `call` | `0x20_02E040_010C00C0` |
| 4 | `CALL_FUNCTION_EX` | lowered | `f(*a, **k)` | static expansion or variadic parameter passing | `call` | `0x20_02E040_010C00C0` |
| 5 | `CHECK_EG_MATCH` | lowered | `except* E` | group split | `call`, `brif` | `0x20_02E040_010C00C0` `0x20_02E040_010C0002` |
| 6 | `CHECK_EXC_MATCH` | lowered | `except E` | class id range test | `exc.class`, `icmp.eq`, `brif` | `0x20_02E040_010C01F3` `0x20_02E040_010C0058` `0x20_02E040_010C0002` |
| 7 | `CLEANUP_THROW` | lowered | throw during delegation | handler of the delegation loop: `StopIteration` ends it, other classes re-raise | `exc.class`, `brif`, `resume` | `0x20_02E040_010C01F3` `0x20_02E040_010C0002` `0x20_02E040_010C0008` |
| 8 | `DELETE_SUBSCR` | lowered | `del a[b]` | runtime or `__delitem__` | `call` | `0x20_02E040_010C00C0` |
| 9 | `END_FOR` | absorbed | loop exit bookkeeping | branch to the `else`/exit block | `br` | `0x20_02E040_010C0001` |
| 10 | `END_SEND` | absorbed | delegation exit | block parameter of the delegation exit | - | - |
| 11 | `EXIT_INIT_CHECK` | absorbed | `__init__` must return None | translation-time check (doc 5 Section 6) | - | - |
| 12 | `FORMAT_SIMPLE` | lowered | `{x}` | formatter for the static type | `call` | `0x20_02E040_010C00C0` |
| 13 | `FORMAT_WITH_SPEC` | lowered | `{x:spec}` | formatter with parsed or runtime spec | `call` | `0x20_02E040_010C00C0` |
| 14 | `GET_AITER` | lowered | `async for` setup | static call of `__aiter__` | `call` | `0x20_02E040_010C00C0` |
| 15 | `GET_ANEXT` | lowered | `async for` step | call of the async generator resume, then await | `call`, `async.await` | `0x20_02E040_010C00C0` `0x20_12E040_010C00DB` |
| 16 | `GET_LEN` | lowered | length in `match` | `extract` of the length | `extract`, `call` | `0x20_02E040_010C00BB` `0x20_02E040_010C00C0` |
| 17 | `RESERVED` | not used | reserved number | never in a code object | - | - |
| 18 | `INTERPRETER_EXIT` | absorbed | C stack frame return | none: host entry is an ordinary `ret` | - | - |
| 19 | `LOAD_BUILD_CLASS` | absorbed | `class` statement | translation-time class builder (doc 5) | - | - |
| 20 | `LOAD_LOCALS` | not used | class namespace object | used only by class bodies (translation time); `locals()` refused | - | - |
| 21 | `MAKE_FUNCTION` | lowered | function object creation | entity reference or closure pair | `faddr`, `insert` | `0x20_02E040_010C0016` `0x20_02E040_010C00BC` |
| 22 | `MATCH_KEYS` | lowered | mapping pattern keys | lookups | `call` | `0x20_02E040_010C00C0` |
| 23 | `MATCH_MAPPING` | lowered | mapping pattern | static type or class id test | `brif` | `0x20_02E040_010C0002` |
| 24 | `MATCH_SEQUENCE` | lowered | sequence pattern | static type or class id test | `brif` | `0x20_02E040_010C0002` |
| 25 | `NOP` | absorbed | no operation | none | - | - |
| 26 | `NOT_TAKEN` | absorbed | branch marker for monitoring | none | - | - |
| 27 | `POP_EXCEPT` | lowered | leave handler | restore previous exception | `store.n` | `0x20_02E040_010C00AB` |
| 28 | `POP_ITER` | absorbed | discard iterator | drop of the iterator value | - | - |
| 29 | `POP_TOP` | absorbed | discard stack top | drop of an unused value (destructor call if it owns a resource) | - | - |
| 30 | `PUSH_EXC_INFO` | lowered | enter handler | save current exception in task state | `store.n` | `0x20_02E040_010C00AB` |
| 31 | `PUSH_NULL` | absorbed | call protocol padding | none | - | - |
| 32 | `RETURN_GENERATOR` | lowered | generator or coroutine creation | constructor entity: allocate state, return handle (doc 7) | `call`, `store`, `ret` | `0x20_02E040_010C00C0` `0x20_02E040_010C0089` `0x20_02E040_010C0000` |
| 33 | `RETURN_VALUE` | lowered | `return` | `ret` | `ret` | `0x20_02E040_010C0000` |
| 34 | `SETUP_ANNOTATIONS` | absorbed | annotations dictionary | annotations are type facts | - | - |
| 35 | `STORE_SLICE` | lowered | `a[b:c] = v` | splice routine | `call` | `0x20_02E040_010C00C0` |
| 36 | `STORE_SUBSCR` | lowered | `a[b] = v` | bounds + `gep.elem` + `store`, or runtime | `bounds`, `gep.elem`, `store`, `call` | `0x20_02E040_010C00BD` `0x20_02E040_010C008B` `0x20_02E040_010C0089` `0x20_02E040_010C00C0` |
| 37 | `TO_BOOL` | lowered | truth test | doc 3 Section 5.2 | `icmp.ne`, `fcmp`, `call` | `0x20_02E040_010C0059` `0x20_02EA40_010C0062` `0x20_02E040_010C00C0` |
| 38 | `UNARY_INVERT` | lowered | `~x` | `not` | `not` | `0x20_02E040_010C0043` |
| 39 | `UNARY_NEGATIVE` | lowered | `-x` | checked negate or `fneg` | `sub.ovf.s`, `fneg` | `0x20_02E040_010C0026` `0x20_02EA40_010C006E` |
| 40 | `UNARY_NOT` | lowered | `not x` | `xor` with 1 | `xor` | `0x20_02E040_010C0042` |
| 41 | `WITH_EXCEPT_START` | lowered | call `__exit__` with the exception | static call and truth test | `call`, `brif` | `0x20_02E040_010C00C0` `0x20_02E040_010C0002` |
| 42 | `BINARY_OP` | lowered | binary and in-place operators, subscript (Section 2) | by static type | `add.ovf.s`, `sub.ovf.s`, `mul.ovf.s`, `sdiv.fl`, `srem.fl`, `fadd`, `fsub`, `fmul`, `fdiv`, `and`, `or`, `xor`, `shl.def`, `call` | `0x20_02E040_010C0021` `0x20_02E040_010C0026` `0x20_02E040_010C002B` `0x20_02E040_010C003C` (further: `srem.fl` `0x010C003D`, `fadd` `0x010C0068`, `fsub` `0x010C0069`, `fmul` `0x010C006A`, `fdiv` `0x010C006B`, `and` `0x010C0040`, `or` `0x010C0041`, `xor` `0x010C0042`, `shl.def` `0x010C0044`, `call` `0x010C00C0`) |
| 43 | `BUILD_INTERPOLATION` | lowered | t-string field | struct build | `insert` | `0x20_02E040_010C00BC` |
| 44 | `BUILD_LIST` | lowered | list display | `frt_py_list_new` and stores | `call`, `store` | `0x20_02E040_010C00C0` `0x20_02E040_010C0089` |
| 45 | `BUILD_MAP` | lowered | dict display | runtime | `call` | `0x20_02E040_010C00C0` |
| 46 | `BUILD_SET` | lowered | set display | runtime | `call` | `0x20_02E040_010C00C0` |
| 47 | `BUILD_SLICE` | lowered | `slice` object | struct `insert` | `insert` | `0x20_02E040_010C00BC` |
| 48 | `BUILD_STRING` | lowered | f-string assembly | string builder | `call` | `0x20_02E040_010C00C0` |
| 49 | `BUILD_TUPLE` | lowered | tuple display | `insert` chain or `cref` | `insert`, `cref` | `0x20_02E040_010C00BC` `0x20_02E040_010C0014` |
| 50 | `CALL` | lowered | call, positional | `call`, `call.ind`, `invoke` | `call`, `call.ind`, `invoke` | `0x20_02E040_010C00C0` `0x20_02E040_010C00C1` `0x20_02E040_010C0006` |
| 51 | `CALL_INTRINSIC_1` | lowered | intrinsic, one argument (Section 3) | by intrinsic | `call` | `0x20_02E040_010C00C0` |
| 52 | `CALL_INTRINSIC_2` | lowered | intrinsic, two arguments (Section 3) | by intrinsic | `call` | `0x20_02E040_010C00C0` |
| 53 | `CALL_KW` | lowered | call with keywords | bound at translation time | `call` | `0x20_02E040_010C00C0` |
| 54 | `COMPARE_OP` | lowered | `< <= == != > >=` | `icmp`, `fcmp`, runtime or method call | `icmp.eq`, `icmp.ne`, `icmp.slt`, `icmp.sle`, `fcmp`, `call` | `0x20_02E040_010C0058` `0x20_02E040_010C0059` `0x20_02E040_010C005E` `0x20_02E040_010C005F` (further: `fcmp` `0x010C0062`, `call` `0x010C00C0`) |
| 55 | `CONTAINS_OP` | lowered | `in`, `not in` | runtime or method call | `call` | `0x20_02E040_010C00C0` |
| 56 | `CONVERT_VALUE` | lowered | `!s !r !a` | `str`, `repr`, `ascii` | `call` | `0x20_02E040_010C00C0` |
| 57 | `COPY` | absorbed | duplicate stack item | SSA reuse | - | - |
| 58 | `COPY_FREE_VARS` | absorbed | copy closure cells into frame | environment parameter | - | - |
| 59 | `DELETE_ATTR` | lowered | `del o.name` | bound flag or deleter | `store.n`, `call` | `0x20_02E040_010C00AB` `0x20_02E040_010C00C0` |
| 60 | `DELETE_DEREF` | lowered | `del` of a cell | clear bound flag | `store.n` | `0x20_02E040_010C00AB` |
| 61 | `DELETE_FAST` | lowered | `del local` | drop, clear bound flag | `store.n` | `0x20_02E040_010C00AB` |
| 62 | `DELETE_GLOBAL` | lowered | `del` global | clear bound flag | `gaddr`, `store.n` | `0x20_02E040_010C0015` `0x20_02E040_010C00AB` |
| 63 | `DELETE_NAME` | absorbed | module or class scope delete | bound flag | - | - |
| 64 | `DICT_MERGE` | lowered | `**m` in a call | static expansion or merge with duplicate-key `TypeError` | `call` | `0x20_02E040_010C00C0` |
| 65 | `DICT_UPDATE` | lowered | `**m` in dict display | runtime merge | `call` | `0x20_02E040_010C00C0` |
| 66 | `END_ASYNC_FOR` | lowered | `async for` end | class test for `StopAsyncIteration`, else re-raise | `exc.class`, `brif`, `resume` | `0x20_02E040_010C01F3` `0x20_02E040_010C0002` `0x20_02E040_010C0008` |
| 67 | `EXTENDED_ARG` | absorbed | wide oparg prefix | none: word operands are 32 bit | - | - |
| 68 | `FOR_ITER` | lowered | loop step | counted or index loop, resume call, or `__next__` | `icmp.slt`, `brif`, `call` | `0x20_02E040_010C005E` `0x20_02E040_010C0002` `0x20_02E040_010C00C0` |
| 69 | `GET_AWAITABLE` | absorbed | `await` operand check | static: the operand type is awaitable | - | - |
| 70 | `GET_ITER` | lowered | `iter(x)` | static iterator construction or counted loop | `call` | `0x20_02E040_010C00C0` |
| 71 | `IMPORT_FROM` | lowered | `from m import x` | static binding or load | `gaddr`, `load.n` | `0x20_02E040_010C0015` `0x20_02E040_010C00AA` |
| 72 | `IMPORT_NAME` | lowered | `import` | module init once cell (doc 9) | `call` | `0x20_02E040_010C00C0` |
| 73 | `IS_OP` | lowered | `is`, `is not` | pointer or tag comparison | `icmp.eq`, `icmp.ne` | `0x20_02E040_010C0058` `0x20_02E040_010C0059` |
| 74 | `JUMP_BACKWARD` | lowered | loop back edge | `br` with poll | `br`, `frt.poll` | `0x20_02E040_010C0001` `0x20_12E040_010C01F4` |
| 75 | `JUMP_BACKWARD_NO_INTERRUPT` | lowered | delegation back edge | `br` | `br` | `0x20_02E040_010C0001` |
| 76 | `JUMP_FORWARD` | lowered | forward jump | `br` | `br` | `0x20_02E040_010C0001` |
| 77 | `LIST_APPEND` | lowered | list comprehension append | capacity test and `store` | `store`, `call` | `0x20_02E040_010C0089` `0x20_02E040_010C00C0` |
| 78 | `LIST_EXTEND` | lowered | `*x` in list display | runtime extend | `call` | `0x20_02E040_010C00C0` |
| 79 | `LOAD_ATTR` | lowered | `o.name` | static resolution (doc 5 Section 3): field, method, property | `gep.field.p`, `load.n`, `call` | `0x20_02E040_010C00AD` `0x20_02E040_010C00AA` `0x20_02E040_010C00C0` |
| 80 | `LOAD_COMMON_CONSTANT` | lowered | interpreter constants (Section 3) | constant, builtin or class id | `cref` | `0x20_02E040_010C0014` |
| 81 | `LOAD_CONST` | lowered | constant | `iconst*`, `fconst`, `cref` | `iconst`, `fconst`, `cref` | `0x20_02E040_010C0010` `0x20_02EA40_010C0012` `0x20_02E040_010C0014` |
| 82 | `LOAD_DEREF` | lowered | read free or cell variable | `gep.field.p` + `load.n` | `gep.field.p`, `load.n` | `0x20_02E040_010C00AD` `0x20_02E040_010C00AA` |
| 83 | `LOAD_FAST` | lowered | read local | SSA value or `load.n` of a state or cell slot | `load.n` | `0x20_02E040_010C00AA` |
| 84 | `LOAD_FAST_AND_CLEAR` | absorbed | comprehension variable isolation | fresh SSA name for the inlined comprehension | - | - |
| 85 | `LOAD_FAST_BORROW` | absorbed | superinstruction or borrowed local read | SSA use; borrow analysis replaces the reference-count distinction | - | - |
| 86 | `LOAD_FAST_BORROW_LOAD_FAST_BORROW` | absorbed | superinstruction or borrowed local read | SSA use; borrow analysis replaces the reference-count distinction | - | - |
| 87 | `LOAD_FAST_CHECK` | lowered | read of possibly unbound local | bound flag test, raise `UnboundLocalError` | `brif` | `0x20_02E040_010C0002` |
| 88 | `LOAD_FAST_LOAD_FAST` | absorbed | superinstruction or borrowed local read | SSA use; borrow analysis replaces the reference-count distinction | - | - |
| 89 | `LOAD_FROM_DICT_OR_DEREF` | absorbed | class body name lookup | resolved by the translation-time class builder | - | - |
| 90 | `LOAD_FROM_DICT_OR_GLOBALS` | absorbed | class body or annotation scope lookup | resolved at translation time | - | - |
| 91 | `LOAD_GLOBAL` | lowered | read global or builtin | `cref` for constants, `gaddr` + `load.n` for variables, direct entity for functions | `cref`, `gaddr`, `load.n` | `0x20_02E040_010C0014` `0x20_02E040_010C0015` `0x20_02E040_010C00AA` |
| 92 | `LOAD_NAME` | absorbed | module or class scope read | symbol resolution (doc 2) | - | - |
| 93 | `LOAD_SMALL_INT` | lowered | small integer constant | `iconst.64` | `iconst.64` | `0x20_02E040_010C001B` |
| 94 | `LOAD_SPECIAL` | absorbed | special method lookup for `with` | static method resolution | - | - |
| 95 | `LOAD_SUPER_ATTR` | lowered | `super().name` | static MRO resolution | `call` | `0x20_02E040_010C00C0` |
| 96 | `MAKE_CELL` | lowered | create closure cell | box allocation (`frt_py_obj_new`) or frame slot | `alloca`, `call` | `0x20_02E040_010C0090` `0x20_02E040_010C00C0` |
| 97 | `MAP_ADD` | lowered | dict comprehension insert | runtime | `call` | `0x20_02E040_010C00C0` |
| 98 | `MATCH_CLASS` | lowered | class pattern | class id test and field loads | `icmp.eq`, `gep.field.p`, `load.n` | `0x20_02E040_010C0058` `0x20_02E040_010C00AD` `0x20_02E040_010C00AA` |
| 99 | `POP_JUMP_IF_FALSE` | lowered | conditional jump | `brif` on the truth or tag test | `brif` | `0x20_02E040_010C0002` |
| 100 | `POP_JUMP_IF_NONE` | lowered | conditional jump | `brif` on the truth or tag test | `brif` | `0x20_02E040_010C0002` |
| 101 | `POP_JUMP_IF_NOT_NONE` | lowered | conditional jump | `brif` on the truth or tag test | `brif` | `0x20_02E040_010C0002` |
| 102 | `POP_JUMP_IF_TRUE` | lowered | conditional jump | `brif` on the truth or tag test | `brif` | `0x20_02E040_010C0002` |
| 103 | `RAISE_VARARGS` | lowered | `raise` | construct and throw (runtime), unwind edge | `invoke`, `resume`, `call` | `0x20_02E040_010C0006` `0x20_02E040_010C0008` `0x20_02E040_010C00C0` |
| 104 | `RERAISE` | lowered | re-raise in cleanup | `resume` | `resume` | `0x20_02E040_010C0008` |
| 105 | `SEND` | lowered | `yield from` / `await` step | call of the sub-resume function with status test | `call`, `brif` | `0x20_02E040_010C00C0` `0x20_02E040_010C0002` |
| 106 | `SET_ADD` | lowered | set comprehension add | runtime | `call` | `0x20_02E040_010C00C0` |
| 107 | `SET_FUNCTION_ATTRIBUTE` | absorbed | defaults, kwdefaults, annotations, closure | definition-time evaluation; closure environment store | - | - |
| 108 | `SET_UPDATE` | lowered | `*x` in set display | runtime | `call` | `0x20_02E040_010C00C0` |
| 109 | `STORE_ATTR` | lowered | `o.name = v` | field store or setter | `gep.field.p`, `store.n`, `call` | `0x20_02E040_010C00AD` `0x20_02E040_010C00AB` `0x20_02E040_010C00C0` |
| 110 | `STORE_DEREF` | lowered | write free or cell variable | `gep.field.p` + `store.n` | `gep.field.p`, `store.n` | `0x20_02E040_010C00AD` `0x20_02E040_010C00AB` |
| 111 | `STORE_FAST` | lowered | write local | SSA definition or `store.n` | `store.n` | `0x20_02E040_010C00AB` |
| 112 | `STORE_FAST_LOAD_FAST` | absorbed | superinstruction | as its parts | - | - |
| 113 | `STORE_FAST_STORE_FAST` | absorbed | superinstruction | as its parts | - | - |
| 114 | `STORE_GLOBAL` | lowered | `global` write | `gaddr` + `store.n` | `gaddr`, `store.n` | `0x20_02E040_010C0015` `0x20_02E040_010C00AB` |
| 115 | `STORE_NAME` | absorbed | module or class scope write | symbol resolution; module globals use `store.n` | - | - |
| 116 | `SWAP` | absorbed | reorder stack | SSA renaming | - | - |
| 117 | `UNPACK_EX` | lowered | starred assignment | length test, loads, new list | `load`, `call` | `0x20_02E040_010C0088` `0x20_02E040_010C00C0` |
| 118 | `UNPACK_SEQUENCE` | lowered | tuple assignment | `extract`, or length test and loads | `extract`, `trap.if`, `load` | `0x20_02E040_010C00BB` `0x20_02E040_010C00BE` `0x20_02E040_010C0088` |
| 119 | `YIELD_VALUE` | lowered | `yield` | store live values and resume point, return status 0 | `store.n`, `ret` | `0x20_02E040_010C00AB` `0x20_02E040_010C0000` |
| 128 | `RESUME` | lowered | function entry, resume after yield or await | entry block; resume labels of generator state; cancellation poll | `frt.poll`, `switch` | `0x20_12E040_010C01F4` `0x20_02E040_010C0003` |

## 3. Operand tables

### 3.1 `BINARY_OP` argument (`NB_*`)

| Arg | Operator | In place | `int` lowering | `float` lowering |
| --: | :--- | --: | :--- | :--- |
| 0 | `+` | 13 | `add.ovf.s` | `fadd` |
| 1 | `&` | 14 | `and` | type error |
| 2 | `//` | 15 | zero test, `sdiv.fl` | `frt_py_divmod` |
| 3 | `<<` | 16 | range test, `shl.def` | type error |
| 4 | `@` | 17 | type error | type error (arrays: doc 11) |
| 5 | `*` | 18 | `mul.ovf.s` | `fmul` |
| 6 | `%` | 19 | zero test, `srem.fl` | `frt_py_divmod` |
| 7 | `\|` | 20 | `or` | type error |
| 8 | `**` | 21 | `frt_py_int_pow` | `frt_py_float_pow` |
| 9 | `>>` | 22 | range test, `ashr.def` | type error |
| 10 | `-` | 23 | `sub.ovf.s` | `fsub` |
| 11 | `/` | 24 | `frt_py_int_truediv` | zero test, `fdiv` |
| 12 | `^` | 25 | `xor` | type error |
| 26 | subscript `a[b]` | - | doc 3 Section 7.2 | |

### 3.2 `CALL_INTRINSIC_1`

| Arg | Intrinsic | Treatment |
| --: | :--- | :--- |
| 1 | `PRINT` | not used (interactive mode) |
| 2 | `IMPORT_STAR` | static name list (doc 9) |
| 3 | `STOPITERATION_ERROR` | generator handler converting to `RuntimeError` |
| 4 | `ASYNC_GEN_WRAP` | absorbed: yield status of the async generator resume function |
| 5 | `UNARY_POSITIVE` | doc 3 Section 5.1 |
| 6 | `LIST_TO_TUPLE` | copy into an immutable sequence |
| 7 | `TYPEVAR` | translation time (monomorphisation) |
| 8 | `PARAMSPEC` | translation time |
| 9 | `TYPEVARTUPLE` | translation time |
| 10 | `SUBSCRIPT_GENERIC` | translation time |
| 11 | `TYPEALIAS` | translation time |

### 3.3 `CALL_INTRINSIC_2`

| Arg | Intrinsic | Treatment |
| --: | :--- | :--- |
| 1 | `PREP_RERAISE_STAR` | `frt_py_eg_combine` |
| 2 | `TYPEVAR_WITH_BOUND` | translation time |
| 3 | `TYPEVAR_WITH_CONSTRAINTS` | translation time |
| 4 | `SET_FUNCTION_TYPE_PARAMS` | translation time |
| 5 | `SET_TYPEPARAM_DEFAULT` | translation time |

### 3.4 `LOAD_COMMON_CONSTANT`

| Arg | Constant | Treatment |
| --: | :--- | :--- |
| 0, 1 | `AssertionError`, `NotImplementedError` | exception class ids |
| 2 to 6 | `tuple`, `all`, `any`, `list`, `set` | builtins, inlined |
| 7 | `None` | unit or option tag |
| 8 | `""` | `DATA` constant |
| 9, 10 | `True`, `False` | `0x24_000000_0000002E`, `0x24_000000_0000002F` |
| 11 | `-1` | `iconst.8` immediate (rule W-IMM escapes the reserved chunk) |

### 3.5 Other operands

| Operand | Values | Treatment |
| :--- | :--- | :--- |
| `RESUME` | 0 function start, 1 after `yield`, 2 `yield from`, 3 `await`, 4 generator expression start | resume point numbering of the state struct |
| `RAISE_VARARGS` | 0 re-raise, 1 raise, 2 raise from | doc 7 Section 6.2 |
| `CONVERT_VALUE` | `str`, `repr`, `ascii` | formatter call |
| `MAKE_FUNCTION` / `SET_FUNCTION_ATTRIBUTE` | defaults, keyword defaults, annotations, closure, annotate | doc 2 Sections 3 and 6 |
| exception table | start, end, target, depth, lasti | `invoke` unwind edges (feature `EH`) |

## 4. Specialised instructions (129 to 232)

These are written into running code by the adaptive interpreter. They never come out of the reference compiler. Each is the base instruction under a run time type assumption; the engine obtains the same code shape from **static** types, with no deoptimisation (doc 2 Section 5).

| No. | Instruction | Base instruction | Static counterpart |
| --: | :--- | :--- | :--- |
| 129 | `BINARY_OP_ADD_FLOAT` | `BINARY_OP` | operand types `float` |
| 130 | `BINARY_OP_ADD_INT` | `BINARY_OP` | operand types `int` |
| 131 | `BINARY_OP_ADD_UNICODE` | `BINARY_OP` | `str` operands |
| 132 | `BINARY_OP_EXTEND` | `BINARY_OP` | static operator selection |
| 133 | `BINARY_OP_MULTIPLY_FLOAT` | `BINARY_OP` | operand types `float` |
| 134 | `BINARY_OP_MULTIPLY_INT` | `BINARY_OP` | operand types `int` |
| 135 | `BINARY_OP_SUBSCR_DICT` | `BINARY_OP` | `dict` receiver |
| 136 | `BINARY_OP_SUBSCR_GETITEM` | `BINARY_OP` | static `__getitem__` |
| 137 | `BINARY_OP_SUBSCR_LIST_INT` | `BINARY_OP` | operand types `int` |
| 138 | `BINARY_OP_SUBSCR_LIST_SLICE` | `BINARY_OP` | `list` receiver |
| 139 | `BINARY_OP_SUBSCR_STR_INT` | `BINARY_OP` | operand types `int` |
| 140 | `BINARY_OP_SUBSCR_TUPLE_INT` | `BINARY_OP` | operand types `int` |
| 141 | `BINARY_OP_SUBSCR_USTR_INT` | `BINARY_OP` | `str` operand |
| 142 | `BINARY_OP_SUBTRACT_FLOAT` | `BINARY_OP` | operand types `float` |
| 143 | `BINARY_OP_SUBTRACT_INT` | `BINARY_OP` | operand types `int` |
| 144 | `CALL_ALLOC_AND_ENTER_INIT` | `CALL` | constructor sequence (doc 5 Section 6) |
| 145 | `CALL_BOUND_METHOD_EXACT_ARGS` | `CALL` | statically bound method |
| 146 | `CALL_BOUND_METHOD_GENERAL` | `CALL` | statically bound method |
| 147 | `CALL_BUILTIN_CLASS` | `CALL` | closed builtin table |
| 148 | `CALL_BUILTIN_FAST` | `CALL` | closed builtin table |
| 149 | `CALL_BUILTIN_FAST_WITH_KEYWORDS` | `CALL` | closed builtin table |
| 150 | `CALL_BUILTIN_O` | `CALL` | closed builtin table |
| 151 | `CALL_EX_NON_PY_GENERAL` | `CALL` | direct `call` of a unit function |
| 152 | `CALL_EX_PY` | `CALL` | direct `call` of a unit function |
| 153 | `CALL_ISINSTANCE` | `CALL` | class id test |
| 154 | `CALL_KW_BOUND_METHOD` | `CALL_KW` | statically bound method |
| 155 | `CALL_KW_NON_PY` | `CALL_KW` | direct `call` of a unit function |
| 156 | `CALL_KW_PY` | `CALL_KW` | direct `call` of a unit function |
| 157 | `CALL_LEN` | `CALL` | `len` inline |
| 158 | `CALL_LIST_APPEND` | `CALL` | `list` receiver |
| 159 | `CALL_METHOD_DESCRIPTOR_FAST` | `CALL` | statically bound method |
| 160 | `CALL_METHOD_DESCRIPTOR_FAST_WITH_KEYWORDS` | `CALL` | statically bound method |
| 161 | `CALL_METHOD_DESCRIPTOR_NOARGS` | `CALL` | statically bound method |
| 162 | `CALL_METHOD_DESCRIPTOR_O` | `CALL` | statically bound method |
| 163 | `CALL_NON_PY_GENERAL` | `CALL` | direct `call` of a unit function |
| 164 | `CALL_PY_EXACT_ARGS` | `CALL` | direct `call` of a unit function |
| 165 | `CALL_PY_GENERAL` | `CALL` | direct `call` of a unit function |
| 166 | `CALL_STR_1` | `CALL` | `str` operand |
| 167 | `CALL_TUPLE_1` | `CALL` | `tuple` receiver |
| 168 | `CALL_TYPE_1` | `CALL` | class id load |
| 169 | `COMPARE_OP_FLOAT` | `COMPARE_OP` | operand types `float` |
| 170 | `COMPARE_OP_INT` | `COMPARE_OP` | operand types `int` |
| 171 | `COMPARE_OP_STR` | `COMPARE_OP` | `str` operand |
| 172 | `CONTAINS_OP_DICT` | `CONTAINS_OP` | `dict` receiver |
| 173 | `CONTAINS_OP_SET` | `CONTAINS_OP` | `set` receiver |
| 174 | `FOR_ITER_GEN` | `FOR_ITER` | generator operand |
| 175 | `FOR_ITER_LIST` | `FOR_ITER` | `list` receiver |
| 176 | `FOR_ITER_RANGE` | `FOR_ITER` | `range` loop |
| 177 | `FOR_ITER_TUPLE` | `FOR_ITER` | `tuple` receiver |
| 178 | `FOR_ITER_VIRTUAL` | `FOR_ITER` | index-based iteration or delegation without an iterator object |
| 179 | `GET_ITER_SELF` | `GET_ITER` | iterator is its own iterator |
| 180 | `GET_ITER_VIRTUAL` | `GET_ITER` | index-based iteration or delegation without an iterator object |
| 181 | `JUMP_BACKWARD_JIT` | `JUMP_BACKWARD` | back edge (the VVM has its own tiering) |
| 182 | `JUMP_BACKWARD_NO_JIT` | `JUMP_BACKWARD` | back edge (the VVM has its own tiering) |
| 183 | `LOAD_ATTR_CLASS` | `LOAD_ATTR` | class attribute |
| 184 | `LOAD_ATTR_CLASS_WITH_METACLASS_CHECK` | `LOAD_ATTR` | class attribute |
| 185 | `LOAD_ATTR_GETATTRIBUTE_OVERRIDDEN` | `LOAD_ATTR` | refused hook |
| 186 | `LOAD_ATTR_INSTANCE_VALUE` | `LOAD_ATTR` | declared field |
| 187 | `LOAD_ATTR_METHOD_LAZY_DICT` | `LOAD_ATTR` | `dict` receiver |
| 188 | `LOAD_ATTR_METHOD_NO_DICT` | `LOAD_ATTR` | `dict` receiver |
| 189 | `LOAD_ATTR_METHOD_WITH_VALUES` | `LOAD_ATTR` | statically bound method |
| 190 | `LOAD_ATTR_MODULE` | `LOAD_ATTR` | module global |
| 191 | `LOAD_ATTR_NONDESCRIPTOR_NO_DICT` | `LOAD_ATTR` | `dict` receiver |
| 192 | `LOAD_ATTR_NONDESCRIPTOR_WITH_VALUES` | `LOAD_ATTR` | plain class attribute |
| 193 | `LOAD_ATTR_PROPERTY` | `LOAD_ATTR` | property access |
| 194 | `LOAD_ATTR_SLOT` | `LOAD_ATTR` | declared field |
| 195 | `LOAD_ATTR_WITH_HINT` | `LOAD_ATTR` | field or table entry |
| 196 | `LOAD_GLOBAL_BUILTIN` | `LOAD_GLOBAL` | closed builtin table |
| 197 | `LOAD_GLOBAL_MODULE` | `LOAD_GLOBAL` | module global |
| 198 | `LOAD_SUPER_ATTR_ATTR` | `LOAD_SUPER_ATTR` | static types |
| 199 | `LOAD_SUPER_ATTR_METHOD` | `LOAD_SUPER_ATTR` | statically bound method |
| 200 | `RESUME_CHECK` | `RESUME` | entry poll |
| 201 | `RESUME_CHECK_JIT` | `RESUME` | back edge (the VVM has its own tiering) |
| 202 | `SEND_ASYNC_GEN` | `SEND` | generator operand |
| 203 | `SEND_GEN` | `SEND` | generator operand |
| 204 | `SEND_VIRTUAL` | `SEND` | index-based iteration or delegation without an iterator object |
| 205 | `STORE_ATTR_INSTANCE_VALUE` | `STORE_ATTR` | declared field |
| 206 | `STORE_ATTR_SLOT` | `STORE_ATTR` | declared field |
| 207 | `STORE_ATTR_WITH_HINT` | `STORE_ATTR` | field or table entry |
| 208 | `STORE_SUBSCR_DICT` | `STORE_SUBSCR` | `dict` receiver |
| 209 | `STORE_SUBSCR_LIST_INT` | `STORE_SUBSCR` | operand types `int` |
| 210 | `TO_BOOL_ALWAYS_TRUE` | `TO_BOOL` | `bool` operand |
| 211 | `TO_BOOL_BOOL` | `TO_BOOL` | `bool` operand |
| 212 | `TO_BOOL_INT` | `TO_BOOL` | operand types `int` |
| 213 | `TO_BOOL_LIST` | `TO_BOOL` | `list` receiver |
| 214 | `TO_BOOL_NONE` | `TO_BOOL` | `bool` operand |
| 215 | `TO_BOOL_STR` | `TO_BOOL` | `str` operand |
| 216 | `UNPACK_SEQUENCE_LIST` | `UNPACK_SEQUENCE` | `list` receiver |
| 217 | `UNPACK_SEQUENCE_TUPLE` | `UNPACK_SEQUENCE` | `tuple` receiver |
| 218 | `UNPACK_SEQUENCE_TWO_TUPLE` | `UNPACK_SEQUENCE` | `tuple` receiver |

## 5. Instrumented instructions (233 to 253)

Installed at run time for `sys.monitoring` (PEP 669), tracing and profiling. `sys.monitoring`, `sys.settrace` and `sys.setprofile` are refused in translated code, so none of these has a lowering. Native instrumentation of the lowered program uses the DCVBF span map.

| No. | Instruction | Class | Base |
| --: | :--- | :--- | :--- |
| 233 | `INSTRUMENTED_END_FOR` | not used | `END_FOR` |
| 234 | `INSTRUMENTED_POP_ITER` | not used | `POP_ITER` |
| 235 | `INSTRUMENTED_END_SEND` | not used | `END_SEND` |
| 236 | `INSTRUMENTED_FOR_ITER` | not used | `FOR_ITER` |
| 237 | `INSTRUMENTED_INSTRUCTION` | not used | monitoring only |
| 238 | `INSTRUMENTED_JUMP_FORWARD` | not used | `JUMP_FORWARD` |
| 239 | `INSTRUMENTED_NOT_TAKEN` | not used | `NOT_TAKEN` |
| 240 | `INSTRUMENTED_POP_JUMP_IF_TRUE` | not used | `POP_JUMP_IF_TRUE` |
| 241 | `INSTRUMENTED_POP_JUMP_IF_FALSE` | not used | `POP_JUMP_IF_FALSE` |
| 242 | `INSTRUMENTED_POP_JUMP_IF_NONE` | not used | `POP_JUMP_IF_NONE` |
| 243 | `INSTRUMENTED_POP_JUMP_IF_NOT_NONE` | not used | `POP_JUMP_IF_NOT_NONE` |
| 244 | `INSTRUMENTED_RESUME` | not used | `RESUME` |
| 245 | `INSTRUMENTED_RETURN_VALUE` | not used | `RETURN_VALUE` |
| 246 | `INSTRUMENTED_YIELD_VALUE` | not used | `YIELD_VALUE` |
| 247 | `INSTRUMENTED_END_ASYNC_FOR` | not used | `END_ASYNC_FOR` |
| 248 | `INSTRUMENTED_LOAD_SUPER_ATTR` | not used | `LOAD_SUPER_ATTR` |
| 249 | `INSTRUMENTED_CALL` | not used | `CALL` |
| 250 | `INSTRUMENTED_CALL_KW` | not used | `CALL_KW` |
| 251 | `INSTRUMENTED_CALL_FUNCTION_EX` | not used | `CALL_FUNCTION_EX` |
| 252 | `INSTRUMENTED_JUMP_BACKWARD` | not used | `JUMP_BACKWARD` |
| 253 | `INSTRUMENTED_LINE` | not used | monitoring only |

## 6. Instructions 254 to 266


| No. | Instruction | Class | Construct | Lowering | VBF operations | Words |
| --: | :--- | :--- | :--- | :--- | :--- | :--- |
| 254 | `ENTER_EXECUTOR` | not used | JIT executor entry | runtime rewrite of the reference; never in compiled code objects | - | - |
| 255 | `TRACE_RECORD` | not used | JIT trace recording | reference JIT only | - | - |
| 256 | `ANNOTATIONS_PLACEHOLDER` | not used | pseudo instruction: compiler placeholder for annotation setup | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 257 | `JUMP` | not used | pseudo instruction: direction-free jump | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 258 | `JUMP_IF_FALSE` | not used | pseudo instruction: non-popping conditional | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 259 | `JUMP_IF_TRUE` | not used | pseudo instruction: non-popping conditional | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 260 | `JUMP_NO_INTERRUPT` | not used | pseudo instruction: jump without eval-breaker check | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 261 | `LOAD_CLOSURE` | not used | pseudo instruction: closure cell load | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 262 | `POP_BLOCK` | not used | pseudo instruction: end of protected region | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 263 | `SETUP_CLEANUP` | not used | pseudo instruction: protected region start | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 264 | `SETUP_FINALLY` | not used | pseudo instruction: protected region start | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 265 | `SETUP_WITH` | not used | pseudo instruction: protected region start | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |
| 266 | `STORE_FAST_MAYBE_NULL` | not used | pseudo instruction: compiler store form | exists only inside the reference compiler; the engine builds blocks and `invoke` edges directly | - | - |

## 7. Coverage

| Group | Count |
| :--- | --: |
| entries of `opcode_ids.h` covered | 245 |
| base, pseudo and executor entries: lowered | 89 |
| base, pseudo and executor entries: absorbed | 30 |
| base, pseudo and executor entries: not used | 15 |
| specialised | 90 |
| instrumented (not used) | 21 |

Numbers 120 to 127 and 219 to 232 are unassigned in 3.15.2.

## 8. Rules derived from the reference execution model

| Reference mechanism | Consequence for the lowering |
| :--- | :--- |
| value stack | replaced by SSA; evaluation order is kept (rule E-1) |
| exception table | `invoke` and `resume`; the saved exception for nested handlers is task state |
| eval breaker (signals, thread switch, async exceptions) | `frt.poll` on back edges and entry of translated regions |
| inline caches and specialisation | monomorphic static code |
| reference counts | doc 8 |
| `co_lnotab` removed, `co_positions` | `RFMP` spans (doc 13) |
