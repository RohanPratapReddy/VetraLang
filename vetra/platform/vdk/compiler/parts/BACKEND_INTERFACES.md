# Interfaces of the back end (emitter, templates, image, codegen)

This file is the contract between the parser and the code generation parts. The parser (expression, statement and declaration parts) calls the `cg_*` hooks of section 4 with typed operands while it parses, exactly as the primitive compiler emits code while it parses; nothing here needs a syntax tree. The back end author owns this file and the parts `emitter`, `templates` (generated), `image` and `codegen`. Behaviour follows `../../spec/primitive_code_layout.md`; every hook says which bytes it emits.

Order in `order.txt`: after the core parts, `emitter`, `templates`, `image`, `codegen` (each part requires the ones before it). Prefixes: `em_`, `tp_`, `im_`, `cg_`. The back end uses the core API of `INTERFACES.md` only: `st_get`, `st_set`, `st_add`, `sr_copy`, `sr_set`, `sy_*`, `ar_alloc`, `ar_base`, `ar_cap`, `dg_*`, `mg_*`.

## 1. Conventions

| Topic | Rule |
| :--- | :--- |
| Positions | Every position is an offset in bytes from the first code byte (or from the start of the data pool, or of the writable segment). No address is passed out, printed or stored in output. |
| Labels | A function is identified by a label, a small integer chosen by the parser: `1 .. LABEL_MAX - 1` (16,383 functions). Label `MAIN_LABEL` (0) is reserved for the call from the start stub to `main`; the parser never uses it. The parser may use the symbol index of the function as its label as long as it stays below `LABEL_MAX`. |
| Slots | Frame slots are numbers: parameter `i` is slot `i`, locals are numbered by `cg_slot_new` in declaration order and never reused. The back end turns a slot into `[rbp - 8 * (1 + slot)]` and chooses the one or four byte displacement (slots below 16 use one byte). |
| Line for failures | A hook that can fail names the line through `SL_CUR_LINE`. The parser stores the line of the token it is examining there before it calls such a hook (the primitive compiler reports the line of the current token). |
| Failures | Fatal, through `dg_fail*` (single error, exit status 1). Texts and tags are those of the primitive compiler (`../../spec/primitive_messages.table`); capacity messages are the core's region messages (`dg_fail_region`). The table below lists them. |
| Values | A hook returns `0` unless the hook says otherwise. Boolean-like arguments are `0` or non-zero. |
| Typing | The parser decides signedness, shift kind and narrowing and passes them as arguments (section 3). The back end never sees a type. |

### Failure texts

| Cause | Tag | Text | Raised by |
| :--- | :-: | :--- | :--- |
| code buffer full | 2 | `code buffer full; --arena-mb N enlarges it` (core wording) | every emission |
| patch table full | 2 | `patch table full; ...` | `em_fix_add` (strings, buffers, forward calls) |
| data buffer full | 2 | `data buffer full; ...` | `im_data_add` (string literals) |
| frame too large | 2 | `function frame too large` | slot above `0x0FFFFFFF`, more than `0x0FFFFFF0` slots at `cg_fn_end` |
| field index too large | 2 | `struct field index too large` | field index above `0x0FFFFFFF` |
| more than 6 parameters | 1 | `more than 6 parameters` | `cg_fn_param` with index above 5 |
| more than 6 call arguments | 1 | `more than 6 call arguments` | `cg_pop_args` |
| wrong argument count | 1 | `wrong number of arguments for an intrinsic` | `cg_sys` |
| loops nested too deep | 2 | `loops nested deeper than 64 levels` | `cg_while_open` at the 65th open loop |
| nesting too deep | 2 | `nesting too deep` | more than `CTL_MAX` open conditionals and logical operators |
| break or continue outside a loop | 1 | `$break outside of a loop`, `$continue outside of a loop` | `cg_break`, `cg_continue` |
| main missing | 4 | `function main is not defined` | `cg_finish` (the parser sets `SL_CUR_LINE` to the end-of-input line first) |
| call of an undefined function | 4 | `function <name> is not defined` | `cg_finish`, only for a label whose name was given by `cg_fn_name` (normally the parser reports an unknown function at the call itself) |
| label table full | 2 | `function label table full` | a label of `LABEL_MAX` or more |
| output file | 6 | `cannot create output file: errno N`, `cannot write output file: errno N`, `cannot close output file: errno N` | `im_write` (line 0) |
| rel32 out of range | 4 | `rel32 displacement out of range` | patching (unreachable below 2 GiB of code) |
| call sequence errors | 1 | `internal error: ...` | a caller closed a frame it did not open |

## 2. Part `emitter` (`em_`)

REQUIRES `state, strings, syscalls, messages, diagnostics, regions`. The code buffer is the region `RG_CODE`, mapped whole on `em_init`; the part keeps its own cursor so emission is contiguous. Every store checks the room first (cursor, bytes written and capacity are exact; a write that does not fit changes nothing).

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `em_init()` | 0 | maps the code and fix-up regions, empties cursor, fix-up table and label table |
| `em_cur()` | bytes emitted | the code offset of the next byte |
| `em_base()` | address of the first code byte | for the image writer and tests only |
| `em_bytes(src, n)` | offset of the first byte | copies n bytes |
| `em_u8(v)`, `em_u32(v)`, `em_u64(v)` | offset of the first byte | little endian |
| `em_put(off, v, n)` | 0 | overwrites n already emitted bytes with the low n bytes of v |
| `em_get_u32(off)` | the value | |
| `em_patch_rel32(site, target)` | 0 | stores `target - (site + 4)` at offset `site`; out of range or outside the code is fatal |
| `em_patch_here(site)` | 0 | the jump at `site` lands on the next byte |
| `em_chain_push(head, site)` | new head | threads the pending jump `site` into a chain (its field holds the old head; 0 ends a chain) |
| `em_chain_resolve(head, target)` | jumps patched | every pending jump of the chain lands on `target` |
| `em_jmp()`, `em_jcc(cc)`, `em_call()` | offset of the rel32 field | `E9`, `0F 80+cc`, `E8` with a zero displacement |
| `em_setcc(cc)` | offset | `0F 90+cc C0 0F B6 C0` |
| `em_mov_eax(v)`, `em_mov_rax_simm32(v)`, `em_mov_rax_imm64(v)` | offset | `B8`, `48 C7 C0`, `48 B8` |
| `em_int(v)` | offset | the literal form by value: below 2^32 `B8`; a sign extended int32 `48 C7 C0`; else `48 B8` |
| `em_frame_op(rex, op, reg, slot)`, `em_local(op, slot)`, `em_spill(argno, slot)` | offset | frame slot access; `op` 8B load, 89 store, 8D lea |
| `em_field(op, modrm, index)` | offset | `[rax + 8 * index]`, disp8 up to offset 127, else disp32 |
| `em_label_define(label, off)` | calls patched | defines a label; every pending call is patched |
| `em_label_defined(label)`, `em_label_offset(label)` | 1/0, offset or -1 | |
| `em_label_name(label, cstr)` | 0 | name for the unresolved-function diagnostic |
| `em_call_label(label)` | offset of the rel32 | `E8`; patched at once for a defined label, else a pending record |
| `em_fix_add(site, kind, label)` | record index | kinds `FX_CALL`, `FX_DATA`, `FX_BSS` (the last two are imm64 sites, resolved by `im_resolve`) |
| `em_dump_hex(fd)` | 0 or `-errno` | the whole code, 32 bytes per line, lowercase hexadecimal, one line feed per line (the `--dump-code` format) |

## 3. Parts `templates` (`tp_`, generated) and `image` (`im_`)

`templates.vtra` is generated by `../../tools/generate_templates.sh` from `../../spec/primitive_templates.table` and is never edited: one function `tp_<name>()` per fixed instruction sequence (49 of them), each emitting its bytes and returning the offset of the first. The generator checks every sequence against the named row of the table before writing; `--check` verifies the committed part.

| `image` function | Returns | Notes |
| :--- | :--- | :--- |
| `im_init()` | 0 | maps the data pool; empties it and the writable segment |
| `im_prelude()` | 0 | the 93 prelude bytes: start stub (24 bytes, call to main pending on `MAIN_LABEL`) and trap stub (69 bytes) |
| `im_data_add(src, n)` | offset in the data pool | appends n bytes and one NUL (no merging, no alignment) |
| `im_bss_reserve(size)` | offset, or -1 | next `$buf` object, 16-byte aligned, in call order; -1 when size is below 1 or the end would pass 4,294,967,295 (nothing changes) |
| `im_layout()` | 0 | computes `T`, `R`, `F`, `B`, `M` (spec section 1.2) |
| `im_resolve()` | records patched | adds `0x400000 + R` to string sites and `B` to buffer sites; `main` or a called function never defined is fatal |
| `im_header()` | address of the 176 byte header | built from the layout |
| `im_write(path)` | 0 | creates the file (mode 0755 reduced by the umask: waiver W1), writes header, code, padding, data, padding; call only after the whole compilation succeeded |

## 4. Part `codegen` (`cg_`): the hooks the parser calls

Every hook is called at the point of the parse where the primitive compiler emits the same bytes. "rax holds X" means the parser has already called the hooks that compute X. Conventions of the table: `flag` of `cg_binary_end` and `kind` arguments use the constants of `constants.tbl` (`BOP_*`, `UOP_*`, `NK_*`, `MK_*`, `SC_*`).

### Setup and end

| Hook | When | Bytes / effect |
| :--- | :--- | :--- |
| `cg_init()` | once, first | `em_init`, `im_init`, the 93 prelude bytes |
| `cg_finish()` | after the last declaration | layout, `im_resolve` (string and buffer addresses); fatal when `main` or a called function is undefined |
| `cg_buf_declare(size)` | pre-scan, for each `$buf` in declaration order | returns the offset of the object (or -1: the parser reports `total $buf size exceeds 4 GiB`; for size 0 `buffer size must be at least 1`) |
| `cg_fn_name(label, cstr)` | optional, any time | name used only if a call to the label is never resolved |

### Functions

| Hook | When | Bytes / effect |
| :--- | :--- | :--- |
| `cg_fn_begin(label, ismain)` | after the signature, before the body | defines the label (pending calls are patched) and, if `ismain`, the start stub's call; resets temporaries, slots, jump chains; emits `55 48 89 E5 48 81 EC imm32` |
| `cg_fn_param(index, kind)` | for each parameter in order | `mov [rbp-8*(1+i)], <argument register>`; for `NK_UINT8` / `NK_BOOL` also reload, narrow, store |
| `cg_slot_new()` | for each `$var` | returns the new slot number |
| `cg_fn_end(isvoid)` | after the closing brace is consumed | patches the frame size, lands every `$ret` jump here, `xor eax, eax` if void, `leave ; ret` |
| `cg_ret(kind)` | `$ret [e];` after the value (if any) | narrows by `kind` (return type), then `E9 rel32` to the epilogue |

### Operands

| Hook | rax / effect | Bytes |
| :--- | :--- | :--- |
| `cg_int(v)` | integer literal (64-bit pattern) | `B8 imm32` / `48 C7 C0 simm32` / `48 B8 imm64` by value |
| `cg_bool(v)` | `true` / `false` | `B8 01000000` / `B8 00000000` |
| `cg_string(ptr, len)` | string literal: the decoded bytes (len, may contain NUL) | appended to the data pool with a NUL; `48 B8 imm64` with a data fix-up. Call in source order of the main pass; strings of the pre-scan and function names are not passed |
| `cg_buf_ref(offset)` | a `$buf` name (offset from `cg_buf_declare`) | `48 B8 imm64` with a segment fix-up |
| `cg_local_load(slot)` | local or parameter read | `48 8B 45 d8` / `48 8B 85 d32` |
| `cg_field_load(slot, index)` | `s.f` read | local read then `48 8B 40 d8` / `48 8B 80 d32` |
| `cg_addr_of(slot)` | `addr_of(x)` | `48 8D 45 d8` / `48 8D 85 d32` |

### Operators

| Hook | When | Bytes |
| :--- | :--- | :--- |
| `cg_unary(kind)` | after the operand | `UOP_NEG` `48 F7 D8`; `UOP_NOT` `48 F7 D0`; `UOP_LNOT` `48 85 C0 0F 94 C0 0F B6 C0` |
| `cg_binary_begin()` | after the left operand | `50` (push rax); temporaries +1 |
| `cg_binary_end(op, flag)` | after the right operand | `48 89 C3 58` then the operation; temporaries -1 |
| `cg_and_left()` / `cg_and_right()` | `&&` after the left / right operand | `test; je end` ... `test; setne; movzx`, jump lands |
| `cg_or_left()` / `cg_or_right()` | `\|\|` after the left / right operand | `test; je R; mov eax, 1; jmp end` R: ... `test; setne; movzx` |
| `cg_narrow(kind)` | before a store to a `uint8` / `bool` target | `NK_UINT8` `0F B6 C0`; `NK_BOOL` `48 85 C0 0F 95 C0 0F B6 C0`; `NK_NONE` nothing |

`flag` of `cg_binary_end`: for `BOP_SHR` non-zero means the arithmetic shift (left operand `int64` or a literal), zero the logical one; for `BOP_LT .. BOP_GE`, `BOP_DIV`, `BOP_MOD` non-zero means signed (effective type `int64`; a literal-literal operation counts as `int64`), zero unsigned; ignored otherwise. `BOP_EQ`/`BOP_NE` always compare all 64 bits.

### Stores, calls, intrinsics

| Hook | When | Bytes |
| :--- | :--- | :--- |
| `cg_local_store(slot)` | after the (narrowed) value of `$var`, assignment | `48 89 45 d8` / `48 89 85 d32` |
| `cg_field_store(slot, index)` | after the (narrowed) value of `s.f <- e` | `48 89 C1`, local read, `48 89 48 d8` / `48 89 88 d32` |
| `cg_call_arg()` | after each call argument (also of `$sys_*`) | `50`; temporaries +1 |
| `cg_call(label, nargs)` | after the last argument | pops last first (`5F 5E 5A 59 41 58 41 59` order by index), pad `48 83 EC 08` / `48 83 C4 08` when the remaining temporaries are odd, `E8 rel32` |
| `cg_sys(kind, nargs)` | after the last argument of `$sys_*` | pops, then the syscall sequence; no pad; count must match (3 for open, read, write; 1 for close, mmap, exit) |
| `cg_load_u8()`, `cg_load_i64()` | after the address | `0F B6 00`, `48 8B 00` |
| `cg_store_begin()` | `store_u8` / `store_i64`, after the pointer | `50`; temporaries +1 |
| `cg_store_end(kind)` | after the value | `48 89 C2 58` then `88 10` (`MK_U8`) or `48 89 10` (`MK_I64`); temporaries -1 |

### Control flow

| Hook | When |
| :--- | :--- |
| `cg_if_open()` | the `$if` keyword is consumed, before its condition |
| `cg_if_test()` | after each condition (the `$if` and every `$else $if`): `test rax, rax ; je next` |
| `cg_if_else()` | a block ended and `$else` follows: `jmp end`, the failed condition lands here; for `$else $if` call `cg_if_test` again after the new condition; for a plain `$else` nothing more |
| `cg_if_close()` | after the last block: pending jumps land here |
| `cg_while_open()` | the `$while` keyword is consumed, before the condition (the loop head is here; the 65th open loop is fatal) |
| `cg_while_test()` | after the condition: `test; je exit` |
| `cg_while_close()` | after the body: `jmp head`, exit and every `$break` land here |
| `cg_break()`, `cg_continue()` | `$break;`, `$continue;` after the semicolon: `E9 rel32` to the exit (pending) or the head (patched at once). `cg_loop_depth()` is 0 outside a loop; the parser reports the error with its own line |

Queries: `cg_depth()` (temporaries waiting), `cg_loop_depth()`.

## 5. Order of calls for a function

```text
cg_init()                                         once
cg_buf_declare(size)                              for each $buf, declaration order (pre-scan)
for each function in definition order:
    cg_fn_name(label, name)                       optional
    cg_fn_begin(label, ismain)
    cg_fn_param(i, kind)                          i = 0 .. n-1
    ... statements: expression hooks, cg_slot_new + cg_local_store for $var, control flow hooks ...
    cg_fn_end(isvoid)
cg_finish()
im_write(path)                                    only when everything succeeded
```

The temporary count (`cg_depth`) is kept by the back end: `cg_binary_begin`, `cg_call_arg` and `cg_store_begin` raise it, `cg_binary_end`, `cg_call` / `cg_sys` / `cg_pop_args` and `cg_store_end` lower it, so the parser never counts.

## 6. Symbol budget

The back end parts count 347 estimated symbols together (every global, field, parameter and local counts once): emitter 124, templates 49, image 49, codegen 125. The core parts plus these four measure 740 (`sh ../../tools/amalgam.sh --budget` prints the figure for the whole unit, 3.0% of the 32,768 ceiling together with the other parts of today).

## 7. Tests

`tests/platform/vdk/compiler/backend/` (see its `FORMAT.md`): every row of the template table byte for byte, the images of the primitive corpus (codegen, disasm, end to end, parse, self-hosting programs) and of the generated arithmetic programs byte identical to the primitive compiler's output, hand-written hook scripts, capacity and nesting boundaries with their messages, ELF validity, determinism, and a mutation self-test.
