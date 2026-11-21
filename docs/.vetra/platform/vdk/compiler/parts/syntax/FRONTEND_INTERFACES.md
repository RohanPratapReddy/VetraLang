# Interfaces of the front end (check-while-parse) and what a back end consumes

This file belongs to the front end parts: `token_cursor` (`tc_`), `nodes` (`nd_`), `symbols` (`sm_`), `types` (`ty_`), `attribution` (`at_`), `intrinsics` (`in_`), `prescan` (`ps_`), `expression_parser` (`pe_`), `statement_parser` (`pt_`), `declaration_parser` (`pd_`) and the check-only driver `driver_check` (`dc_`). It is written against `INTERFACES.md` (the core) and `../../spec/primitive_language.md` (the language). A change of a signature or of a node layout is announced here first; additions are append-only.

## 1. What the front end does

The front end accepts and rejects exactly the language of `primitive_language.md` and reports the first error with the tag, line and message text of the primitive compiler. It is organised like the primitive compiler's single pass, with a tree between the parser and the code generator:

1. The lexer part scans the whole source into the token region (`lx_unit`). A lexical error anywhere in the file is therefore reported before any grammar error (rule `decl.prescan.lexfirst`).
2. `pd_init()` runs the declaration **pre-scan** (`ps_run`): two lenient passes over the tokens register every struct, every function signature (name, parameter count, return type word) and every buffer (name, size, segment offset). It never reports a grammar error; a declaration it cannot read is simply not registered (rule `decl.prescan.lenient`, quirk Q8).
3. `pd_next()` is the **main pass**, one top-level declaration per call, in file order. It parses the declaration and attributes every node as soon as its tokens are consumed (check-while-parse), so semantic errors surface in source order exactly as in the primitive compiler. A function body becomes a tree of nodes in the function node region; the region is rewound at the start of the next `pd_next`, so the tree of a function is valid only until then.
4. `pd_finish()` is the end-of-input check: no function named `main` is `ERR_BOOT_004 function main is not defined` at the line of the end of input.

Driver loop (this is `dc_check` of `driver_check.vtra`; a code-generating driver adds one line):

```text
tk_kw_init(); lx_unit(src, len, 0);        # lexer
pd_init();                                 # symbol tables, cursor on the first token, pre-scan
loop:  kind <- pd_next();                  # DK_EOF, DK_STRUCT, DK_BUF or DK_FN
       if kind == DK_EOF: break
       if kind == DK_FN:  <generate the code of pd_function() here>      # a back end walks the tree (section 4)
       if kind == DK_BUF: <declare the buffer: pd_record() has SM_ADDR and SM_SIZE>
pd_finish();                               # main missing
```

The back end therefore never sees an erroneous function: every tree it receives is a checked one. Emission errors that remain are capacity errors (waiver W4).

`--no-emit` (the development flag of the check-only driver) is simply the loop above without the code generation line. `driver_check` provides `dc_run(argc, argv)`; the program entry `main` of a check-only build is `$fn:"main"(int64 argc, ptr argv) -> int64 { $ret dc_run(argc, argv); }`, appended by the test layer (the part header grammar of `amalgam.sh` does not allow a PROVIDES entry named `main`). The command line is `check <source> [-o <ignored>] [--no-emit] [--eol-semicolons] [--arena-mb N]`; exit 0 and no output for an accepted program, exit 1 and the one diagnostic line otherwise, exit 2 for a usage error.

## 2. Functions a driver or back end may call

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `pd_init()` | 0 | after `lx_unit`; sets up everything below |
| `pd_next()` | `DK_EOF` (0), `DK_STRUCT` (1), `DK_BUF` (2), `DK_FN` (3) | parses and checks one declaration; releases the previous tree |
| `pd_function()` | address of the `ND_FUNCTION` root of the function parsed by the last `pd_next` | valid until the next `pd_next` |
| `pd_record()` | symbol record of the struct, buffer or function declared by the last `pd_next` (0 when it has none) | section 5 |
| `pd_bss_size()` | bytes of the `$buf` segment so far (final after `pd_finish`) | offsets are the primitive compiler's: each buffer starts at the running size rounded up to 16 |
| `pd_is_main(rec)` | 1 when the function record is named `main` | no signature check |
| `pd_finish()` | 0 | never returns when `main` is missing |
| `nd_get(node, word)` | the word `NF_*` of a node | section 3 |
| `ty_kind(tw)`, `ty_struct(tw)` | type kind of a type word, struct record | section 4 |
| `at_signed(flags)`, `at_shift_arith(flags)` | 1/0 decisions of a binary node | section 3 |
| `sm_get(rec, word)`, `sm_kind(rec)`, `sm_index_of(rec)` | symbol record words | section 5 |

State used by the front end lives in the slots `SL_RANGE_FRONT + k` (`constants.tbl`, section `front`); a back end must not write them. Buffers owned by the front end: `sm_lstack`, `sm_bstack`, `tc_namebuf`.

## 3. The syntax tree

A node is `ND_BYTES` (64) bytes: eight 8-byte words, addressed by the node's address. `nd_get(node, NF_x)`:

| Word | Meaning |
| :--- | :--- |
| `NF_KIND` | node kind `ND_*` |
| `NF_TYPE` | type word of the value of an expression (section 4); for declarations and assignments the declared type of the target |
| `NF_LINE` | line of the first token of the construct (the operator for binary nodes) |
| `NF_A`, `NF_B`, `NF_C`, `NF_D` | operands, below |
| `NF_NEXT` | next sibling: statements of a block, call or intrinsic arguments, parameters; 0 at the end |

Operands by node kind (`type` = `NF_TYPE`):

| Kind | type | a | b | c | d |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ND_INT` | literal | value (64-bit pattern) | | | |
| `ND_STR` | ptr | address of the decoded bytes (NUL terminated) | number of bytes | | |
| `ND_BOOL` | bool | 0 or 1 | | | |
| `ND_LOCAL` | declared type of the variable | frame slot | | | |
| `ND_BUF` | ptr | the buffer's symbol record (`SM_ADDR` = segment offset) | | | |
| `ND_FIELD` | declared type of the field | slot of the struct variable | byte offset of the field (8 per field index) | | |
| `ND_UNARY` | result type | operand node | operator token kind (`TK_OP_MINUS`, `TK_OP_BANG`, `TK_OP_TILDE`) | | |
| `ND_BINARY` | result type | left node | right node | operator token kind (`TK_OP_PLUS` .. `TK_OP_PERCENT`, shifts, comparisons) | decision word (below) |
| `ND_AND`, `ND_OR` | bool | left node | right node | | |
| `ND_CALL` | return type of the callee (void is a type) | callee's symbol record | first argument | argument count | |
| `ND_INTRIN` | result type | intrinsic id `IN_*` | first argument (second via `NF_NEXT`) | argument count | |
| `ND_ADDROF` | ptr | frame slot of the local or parameter | | | |
| `ND_SYS` | int64 | keyword token kind `TK_KW_SYS_*` | first argument | argument count | |
| `ND_VAR` | declared type | frame slot | initializer node | | |
| `ND_ASSIGN` | declared type of the target | frame slot | value node | | |
| `ND_FIELDSET` | declared type of the field | slot of the struct variable | value node | byte offset | |
| `ND_IF` | | condition node | `ND_BLOCK` (then) | else part: 0, an `ND_BLOCK`, or the `ND_IF` of the next `$else $if` link | |
| `ND_WHILE` | | condition node | `ND_BLOCK` (body) | | |
| `ND_BREAK`, `ND_CONTINUE` | | | | | |
| `ND_RET` | the function's return type | value node or 0 | | | |
| `ND_EXPR` | | expression node (value discarded) | | | |
| `ND_BLOCK` | | first statement | | | |
| `ND_FUNCTION` | return type | function symbol record | first `ND_PARAM` | first statement of the body | number of frame slots (parameters + locals) |
| `ND_PARAM` | declared type | frame slot (= index) | | | |

The decision word of a binary node packs the attribution of its operands: `at_flag_eff(d)` the effective type kind (the left kind, or the right kind when the left is a literal, or int64 for two literals), `at_flag_left(d)`, `at_flag_right(d)` the operand kinds. The back end needs only two decisions: `at_signed(d)` (1 when the effective type is int64: signed relational operators and signed `//`, `%`) and `at_shift_arith(d)` (1 when the left operand is int64 or a literal: `>&s` is the arithmetic shift). All other code choices depend on the operator alone. Literals are never folded (`-1` is `ND_UNARY(TK_OP_MINUS, ND_INT 1)`); `uint8` and `bool` results are never narrowed inside an expression.

Frame slots: parameters take slots 0..n-1 in order; each `$var` takes the next slot, never reused (also not after its block ends). The slot numbers in the tree are the numbers the back end's `cg_slot_new` hands out when `ND_VAR` nodes are visited in tree order.

## 4. Type words

An `int64` whose low 32 bits are the type kind (`TY_INT64` 1, `TY_UINT64` 2, `TY_UINT8` 3, `TY_BOOL` 4, `TY_PTR` 5, `TY_VOID` 6, `TY_STRUCT` 7, `TY_LIT` 8) and whose high 32 bits are 1 + the slot index of the struct record for a struct type, else 0. `ty_kind(tw)` and `ty_struct(tw)` take them apart. `TY_LIT` is the type of an integer literal and of a shift or arithmetic result of two literals; it never names a declared type. A struct-typed value is a pointer. The only narrowing targets are `TY_UINT8` and `TY_BOOL`.

## 5. Symbol records

Eight words (`sm_get(rec, SM_x)`): `SM_KEY`, `SM_KIND` (kind `SK_*` in the low byte, flags `SYF_*` above), `SM_ADDR`, `SM_SIZE`, `SM_NPARAM`, `SM_NAME` (address of the NUL-terminated name), `SM_NAMELEN`, `SM_TYPE`. Function: `SM_NPARAM` parameters, `SM_TYPE` return type word, `SM_ADDR` is -1 from the pre-scan on; **the back end sets it to the code offset when it emits the function** (the front end only reads the flag `SYF_DEFINED`). Buffer: `SM_ADDR` segment offset, `SM_SIZE` bytes. Struct: `SM_SIZE` 8 per field, `SM_NPARAM` fields. The label of a function in `cg_call` / `cg_fn_begin` is `sm_label(rec)` (= `SM_SIZE` of a function record): 1, 2, ... in order of registration (pre-scan order for the functions the pre-scan could read), always below `LABEL_MAX` for a program of fewer than 16,383 functions; the name for `cg_fn_name` is `sm_get(rec, SM_NAME)`.

## 6. Mapping of the tree to the hooks of `codegen.vtra`

The primitive compiler emits while it parses; `codegen.vtra` offers one hook per point of that single pass. A tree walker that visits the nodes below in this order produces the same hook sequence. (`tree_emitter.vtra`, prefix `te_`, is this walker: `te_function(pd_function())` for a `DK_FN`, `te_buffer(pd_record())` for a `DK_BUF`, `te_finish()` after the loop (it calls `pd_finish` and `cg_finish`); the table is its specification. With the back end of `BACKEND_INTERFACES.md` it produces output byte-identical to the primitive compiler on the whole differential corpus.) `K(tw)` is `NK_UINT8`, `NK_BOOL` or `NK_NONE` from the kind of a type word; `flag` below is the decision of section 3.

| Node | Hook sequence |
| :--- | :--- |
| `ND_INT` | `cg_int(a)` |
| `ND_STR` | `cg_string(a, b)` |
| `ND_BOOL` | `cg_bool(a)` |
| `ND_LOCAL` | `cg_local_load(slot)` |
| `ND_BUF` | `cg_buf_ref(SM_ADDR of the record)` |
| `ND_FIELD` | `cg_field_load(slot, offset / 8)` |
| `ND_UNARY` | operand; `cg_unary(UOP_NEG` for `-`, `UOP_NOT` for `~`, `UOP_LNOT` for `!)` |
| `ND_BINARY` | left; `cg_binary_begin()`; right; `cg_binary_end(op, flag)` with `flag = at_shift_arith(d)` for `>&s` and `at_signed(d)` for the relational operators, `//` and `%` |
| `ND_AND` | left; `cg_and_left()`; right; `cg_and_right()` |
| `ND_OR` | left; `cg_or_left()`; right; `cg_or_right()` |
| `ND_CALL` | each argument: expression, `cg_call_arg()`; then `cg_call(sm_label(callee), argc)` |
| `ND_INTRIN` load | argument; `cg_load_u8()` or `cg_load_i64()` |
| `ND_INTRIN` store | pointer argument; `cg_store_begin()`; value argument; `cg_store_end(MK_U8 or MK_I64)` |
| `ND_ADDROF` | `cg_addr_of(slot)` |
| `ND_SYS` | each argument: expression, `cg_call_arg()`; then `cg_sys(SC_*, argc)` |
| `ND_VAR` | initializer; `cg_narrow(K(type))`; `cg_slot_new()` (equals `a`); `cg_local_store(a)` |
| `ND_ASSIGN` | value; `cg_narrow(K(type))`; `cg_local_store(a)` |
| `ND_FIELDSET` | value; `cg_narrow(K(type))`; `cg_field_store(slot, offset / 8)` |
| `ND_EXPR` | the expression |
| `ND_RET` | value (if any); `cg_ret(K(type))` |
| `ND_BREAK`, `ND_CONTINUE` | `cg_break()`, `cg_continue()` |
| `ND_WHILE` | `cg_while_open()`; condition; `cg_while_test()`; body statements; `cg_while_close()` |
| `ND_IF` chain | `cg_if_open()` once; for each link: condition, `cg_if_test()`, then statements; if the link has an else part: `cg_if_else()`, then either the next link (condition, `cg_if_test()` ...) or the `ND_BLOCK` statements; finally `cg_if_close()` once |
| `ND_FUNCTION` | `cg_fn_name(label, name)` (optional); `cg_fn_begin(label, pd_is_main(rec))`; for each parameter `cg_fn_param(index, K(type))`; the body statements; `cg_fn_end(return type is void)` |
| `DK_BUF` | `cg_buf_declare(SM_SIZE)`; for a program without errors the offset it returns equals `SM_ADDR` of `pd_record()` |
| end | `cg_finish()` after `pd_finish()` |

Nothing in the tree depends on the order of evaluation inside the walker except the sequence above. String literals reach `cg_string` in source order (function-name literals are not nodes), which is the primitive compiler's data pool order.

## 7. Diagnostics and lines

Every error ends the compilation through `dg_fail_*` with the tag, text and line of the primitive compiler. The line is the line of the token being examined when the error is detected (`tc_fail`), the line of the identifier for name errors (`unknown name`, `a struct name is not a value`, `a function name is not a value (call it with arguments)`, `called name is not a function`, `field access on a value that is not a struct`, `function <name> is not defined`), the line of the token after the closing parenthesis for `wrong number of arguments in call`, the line of the `$while` for `loops nested deeper than 64 levels`, the line of the closing brace for `missing return at the end of a non-void function`, and the line of the end of input for `function main is not defined`. `tests/platform/vdk/compiler/frontend/` compares all of it with the primitive compiler over its whole corpus.

Nesting: one combined counter of `NEST_LIMIT` (2000) units like the primitive compiler (each statement, each block, each expression climb, each unary operator counts one) and a scope stack of the same depth; beyond it `ERR_BOOT_002 nesting too deep` at the current token. The language limits (60-byte identifiers by the lexer, 6 parameters, 6 call arguments, 64 nested loops, buffer ends below 4 GiB) are identical. Capacities are the front end's own (waiver W2): the global table holds 32,768 live records (functions, structs, buffers, fields) and the local table of one function 32,768 records; a full table is the usual region diagnostic `symbol table full`.
