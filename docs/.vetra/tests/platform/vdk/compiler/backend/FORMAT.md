# backend: the code generator of the bootstrap compiler against the primitive compiler

`run.sh` tests the parts `emitter`, `templates`, `image` and `codegen` (contract: `platform/vdk/compiler/parts/codegen/BACKEND_INTERFACES.md`) without a parser. It builds a driver from the compiler parts that the back end needs plus `driver.vtra` (compiled by the release primitive compiler), feeds it hook scripts, and compares what comes out with the primitive compiler's own output. Nothing here is taken from the code under test: expected bytes come from `platform/vdk/compiler/spec/primitive_templates.table`, from the primitive compiler's files, from `readelf`, and from the primitive test corpus's committed expectations.

## Files

| File | Role |
| :--- | :--- |
| `run.sh` | the layer; `QUICK=1` keeps every eighth corpus program and every eighth generated arithmetic program |
| `selftest.sh` | proof that the layer can fail: mutated parts and a tampered table must make `run.sh` fail with a named failure |
| `driver.vtra` | the test main: reads a hook script, calls the `cg_*` hooks, finishes, writes the image |
| `translate_to_hooks.awk` | the test front end: translates a VALID primitive-language program into a hook script (tokens, pre-scan, precedence climbing, the typing rules that select code, block scopes for slots); no error checking |
| `cases/` | hand-written hook scripts with expectations (below) |

## Hook scripts

One hook per line, tokens separated by single spaces, no comments. `init` first, `finish` last; between them the hooks of `BACKEND_INTERFACES.md` section 4 by their short name (`fn_begin 1 1`, `int 2a`, `binary_end ADD 0`, `call 1 3`, `if_test`, `string 616263 3`). Argument forms: counts, slots, labels and flags are decimal; `int` takes the literal's 64-bit pattern in lowercase hexadecimal; `string` takes the decoded bytes in hexadecimal (`-` for an empty string) and the byte count; kinds are named (`ADD SUB MUL AND OR XOR SHL SHR EQ NE LT LE GT GE DIV MOD`, `NEG NOT LNOT`, `OPEN READ WRITE CLOSE MMAP EXIT`, `U8 I64`). The translator also writes the values it expects the back end to return (`slot_new 3`, `buf_declare 10 0`): the driver checks them.

Driver: `driver <hooks> <output|-> [--arena-mb N] [--dump-code]` (`-` writes no file; `--dump-code` prints the code as `em_dump_hex` does). Test-only ops: `line N` (sets `SL_CUR_LINE`, the line a failure reports), `raw N` (N zero bytes into the code), `slots N` (forces the slot count of the open function), `bssres N` (prints the result of `cg_buf_declare(N)`), `rep N <hook line>` (executes the rest of the line N times). A failure ends the driver through the compiler's diagnostic path: one line on standard error, source name `hooks`, line = `SL_CUR_LINE` (or the script line for a malformed script), exit status 1.

## What `run.sh` checks

| Group | Names | Check |
| :--- | :--- | :--- |
| build | `build` | the parts and the driver pass `amalgam.sh` (headers, order, names, budget) and the primitive compiler accepts the unit |
| generator | `generator_current`, `generator_tamper` | `tools/generate_templates.sh --check` is current; the generator rejects a table copy with one wrong byte |
| rows | `row/<name>` (118) | the micro-program of each row of the template table goes through translator and driver; the code after the 93 prelude bytes equals the row's bytes exactly (the call displacement of the prelude is the only masked field: it depends on the position of `main`); string and buffer addresses are NOT masked, the layout must match |
| corpus | `codegen/`, `disasm/`, `end_to_end/`, `parse/a-*`, `selfhost/` | the image written through the hooks is byte identical to the file the primitive compiler writes (header, code, padding, data) |
| run | `run/<name>` | every end-to-end image runs: stdout and exit status equal the committed `.out` and `.rc` (stdin, arguments and data files as in the primitive layer) |
| arith | `arith/<category>`, `arith-run/<category>` | the 30 generated arithmetic programs (seed 1, 10 random pairs): image identity and the committed expected results |
| cases | `case/<name>` | `cases/NAME.hooks` with `NAME.args` (driver options), `NAME.rc` (exit status, default 0), `NAME.want` (the exact standard error, default empty), `NAME.out` (exact standard output), `NAME.output` (output path, default a scratch file), `NAME.oracle` (a `codegen/<case>` golden of the primitive layer: the code after the prelude must equal its hexadecimal body). A failing case must leave no output file. |
| limits | `limits/*` | 64 nested loops and 4096 nested conditionals work; the data pool takes eight 1 MiB strings at `--arena-mb 17` and refuses the ninth |
| elf | `elf/<name>` | `readelf -h -l` accepts the image without a warning and shows `EXEC`, x86-64, entry `0x4000b0`, two `LOAD` segments (`R E`, `RW`, align `0x1000`), no section headers, and prints exactly what it prints for the primitive compiler's file |
| determinism | `determinism/<name>` | the same hook script under `env -i`, another working directory and `--arena-mb 17` and 64 gives the same bytes |

Case inventory (all in `cases/`): the missing and the undefined function, frame size boundaries (`0x0FFFFFF0` slots pass, one more fails; slot and field index `0x0FFFFFFF` pass, one more fails), seven parameters, seven call arguments, a system call with the wrong argument count, loops and conditionals nested too deep, `$break` and `$continue` outside a loop, code buffer exactly full and one byte over, patch table exactly full and one record over (the prelude's call to `main` is a record), label table boundary, `$buf` reservations at the 4 GiB boundary, output file creation failure, a malformed script, and 18 hand-written reproductions of primitive `codegen` goldens (`NAME.oracle`).

## Output

One line per failure `FAIL backend/<name>: <detail>`, a line with the symbol estimate of the unit, and a last line `backend: N passed, M failed, K skipped`. Exit status 0 only when nothing failed. `T_VERBOSE=1` also prints the passes.

## Self-test

`sh selftest.sh` mutates one thing at a time in a copy of the parts (a template byte, the signed comparison condition, the alignment pad parity, the literal form, the writable segment address, the data address, the entry point, the loop limit, the frame rounding, the `$break` target) and a copy of the table (one wrong byte); each must make `run.sh` fail with the named failure; the untouched parts must pass.

## Language level 1a groups (`ladder_group.sh`, `ladder/`, `asm_oracle.sh`, `stubs/`, `prelude.asm`)

The parts `template_extensions`, `codegen_extensions` and `runtime_stubs` are part of the driver unit, and the driver knows the extra ops `lang N` (sets the effective level; the new hooks do nothing without it), `xt NAME [hex]` (emits the template function of a row of the ladder table and fills its hole), `bytes HEX`, and one op per new hook (`loop_open`, `for_test`, `switch_label ARM LO HI` with hexadecimal 64-bit patterns, `panic`, `assert_open`, `call_open N`, `call_stack_arg I`, `xcall LABEL N`, ...; a stack parameter is `fn_param I KIND` with I of 6 or more). Every expectation comes from GNU as, never from the parts: `asm_oracle.sh` turns an Intel syntax listing into bytes (labels, rel32 jumps filled from the label offsets, `.bytes` for the one encoding as will not produce, `{STR+K}` for the address of a string, `.stub NAME` for the runtime stubs assembled from `stubs/NAME.s`, the 93 byte prelude from `prelude.asm` with `--prelude`).

| Group | Names | Check |
| :--- | :--- | :--- |
| generator | `generator_ladder_tamper/*`, `generator_ladder_stale` | the generator rejects ladder tables with an odd hex string, an unknown hole kind, a short panic stub, a duplicate row and an empty text; `--check` notices a part that lacks a row |
| rows | `ladder_row/<id>` | every row of `spec/ladder_templates.table`: the row bytes (with the hole filled) equal the text column assembled by as (the two stubs: `stubs/*.s`) and equal what the template function emits |
| hook scripts | `ladder/<name>` | `ladder/NAME.hooks` through the driver equals `NAME.asm` (the file named in `NAME.oracle`, the listings of `../ladder_levels/cases/byte_templates`) assembled by as; with `NAME.run` the image is also executed (`NAME.err`, `NAME.out` are the expected stderr and stdout, `NAME.run` the exit status) |
| calls | `ladder_call/<mode>_<params>_<index>_p<pending>_f<forward>` | generated functions of 7 to 255 parameters called with distinct arguments, executed: the result is one parameter or a weighted sum; the callee runs `movaps xmm0, [rsp]`, which faults unless the stack is 16 byte aligned inside the callee |
| limits | `ladder_limit/*` | 64 nested `$loop` and `$for` pass and the 65th is the loop depth message, the loop kinds share the counter, 2048 nested switches and stack-argument calls pass and the next one is "nesting too deep"; every hook of the new constructs emits nothing without the level |

## Typed memory groups (`memory_group.sh`, `memory/cases.txt`, `gen_memory.awk`, `stubs/rt_trap_bounds.s`, `stubs/rt_str_eq.s`)

The parts `memory_templates` and `memory_codegen` join the driver unit; the driver knows `feat HEX` (sets the feature mask; the memory hooks need the level and one of the bits 13 to 19), `depth N` (checks the count of waiting temporaries), `xv NAME [hex]` (a template function of `spec/ladder_templates_b.table`) and one op per hook with the prefix `m_` (`m_load KIND`, `m_store_open SHAPE`, `m_store_close SHAPE DETAIL`, `m_store_pop KIND`, `m_index_open KIND`, `m_index_close KIND COUNT SIZE`, `m_scale SIZE`, `m_slice_open`, `m_slice_lo`, `m_slice_hi_default`, `m_slice_close SIZE`, `m_array_length N`, `m_member_length`, `m_make_open`, `m_make_close`, `m_fat_load SLOT`, `m_fat_store SLOT`, `m_zero_fill SLOT M`, `m_copy_open`, `m_copy_close SIZE`, `m_field_address OFFSET`, `m_call_arg_fat INDEX`, `m_param_fat SLOT`, `m_compare_open`, `m_compare_close NEGATE`; numbers are decimal). `MEMORY_ONLY=1` ends `run.sh` after these groups; `KEEP_DRIVER=PATH` keeps a copy of the driver.

| Group | Names | Check |
| :--- | :--- | :--- |
| generator | `generator_memory_tamper/*`, `generator_memory_stale` | the generator rejects memory tables with an odd hex string, an unknown hole kind and a duplicate row, and `--check` notices a part that lacks a row |
| rows | `memory_row/<id>` | every row: bytes equal the text assembled by as (the two stubs: `stubs/*.s`) and equal what `xv_<id>` emits |
| hand cases | `memory/<name>` | `memory/cases.txt` (format in the header of `memory_group.sh`): the code of the hooks equals the listing assembled by as; the `run_*` cases carry no listing and are executed (exit status and the 29 byte bounds line on standard error) |
| grid | `memory_gen/<name>` | `gen_memory.awk`: index counts times element sizes, slice forms, fat slots, zero fill, fat arguments over the sixth slot, parameters, field offsets, each against its own listing |
| off | `memory_off/*` | at level 0, with no feature bit and with only level-1a bits every hook emits nothing; each of the seven bits switches the hooks on |

## Aggregate groups (`aggregate_group.sh`, `aggregate/cases.txt`, `driver_aggregate.vtra`)

The aggregate hooks need the symbol, type and token parts (the static pre-scan and the walker use them), so this group builds a second driver from every compiler part except `driver` (order from `order.txt`) plus `driver.vtra` (its dispatch line gets one more handler) and `driver_aggregate.vtra`. The extra ops: `xa NAME [hex]` (a row of `ladder_templates_c.table`), `a_code_address L`, `a_call_open N`, `a_call_pointer N`, `a_return_copy SLOT SIZE`, `a_repeat SLOT M COUNT SIZE`, `a_field_address OFFSET`, `s_leaf OFFSET WIDTH KIND HEXVALUE`, `s_end N`, and a tree builder for the walker: `ty NAME array ELEM COUNT`, `ty NAME struct SIZE ALIGN`, `fn_record NAME LABEL`, `nd NAME KIND TYPE A B C D` (operands decimal or `@NAME`), `link PARENT CHILD`, `te_expr NAME`, `te_stmt NAME`, `te_fn NAME`. The feature mask of `@head` is `1ffe000` (bits 13 to 24).

| Group | Names | Check |
| :--- | :--- | :--- |
| build | `aggregate_build` | the unit amalgamates and the primitive compiler accepts it |
| generator | `generator_aggregate_tamper/*`, `generator_aggregate_stale` | the generator rejects an odd hex string, an unknown hole, a duplicate row, an empty text; `--check` notices a part that lacks a row |
| rows | `aggregate_row/<id>` | every row of the aggregate table: bytes equal the text assembled by as and equal what `xa_<id>` emits |
| hand cases | `aggregate/<name>` | the hook or tree script equals the listing assembled by as (prelude included); `@fail TEXT` cases expect exit status 1, that exact line and no output file; `@databytes N` gives the data pool size for the `{BSS+K}` placeholder of `asm_oracle.sh` |
| off | `aggregate_off/*` | at level 0 and without the feature bits every hook emits nothing; each of the bits 20 to 24 switches the hooks on |

`AGGREGATE_ONLY=1` ends `run.sh` after these groups.

## Payload enum groups (`sum_group.sh`, `sum/cases.txt`, `driver_sum.vtra`)

The unit of the aggregate groups also carries the parts `sum_codegen` and `sum_walker`; `driver_sum.vtra` is appended to `driver.vtra` and `driver_aggregate.vtra` and adds the ops `u_tag_store SLOT M TAG`, `u_match_open`, `u_match_slot SLOT`, `u_arm_test KIND HEXVALUE`, `u_bind SLOT OFFSET TYPE K M`, `u_arm_exit`, `u_patch` (the jump of the last `u_arm_test` lands here; the tests of the arms wait on a side stack), `u_match_close`, the type form `ty NAME sum SIZE ALIGN` (an enum record of the laid out size) and the node kinds `SUM_LIT MATCH MATCH_ARM MATCH_BIND BINARY WHILE BREAK CONTINUE` of the tree builder; `@star @plus @minus` name the operator tokens. The feature mask of `@head` for this group is `ffffe000` (bits 13 to 31) at level 2. The trees use a struct type of the size and alignment of the enum (the layout part has its own layer and the category `payload_layout`).

| Group | Names | Check |
| :--- | :--- | :--- |
| hand cases | `sum/<name>` | `sum/cases.txt` (format of `aggregate/cases.txt`): the hooks and trees of the tag store, the arm tests (variant, literal, wildcard), the bindings of every access kind, the aggregate and slice bindings, the end-jump chain of nested matches and the walker for `ND_SUM_LIT` and `ND_MATCH` equal their listings assembled by GNU as (the worked sequences of `level_two_semantics.md` section 15 among them); the `run_*` cases are executed and their exit status checked |
| off | `sum_off/<name>` | below level 2, at level 0, without a sum feature bit and with the other bits only no hook emits anything; each of the bits 25 to 31 switches the hooks on |

`SUM_ONLY=1 sh run.sh` runs the group alone (the ladder, memory and aggregate groups are skipped); `KEEP_AGG=PATH` keeps the unit of the aggregate driver; `SUM_CASES=FILE` replaces `sum/cases.txt`. `selftest.sh` mutates `sum_codegen` and `sum_walker` (the tag value, the tag load, the skip jump, the end chain, the frame stack, the field offset, the walker's tag, last arm and hidden slot) in a copy of every part and also tampers one listing; each must fail the group.
