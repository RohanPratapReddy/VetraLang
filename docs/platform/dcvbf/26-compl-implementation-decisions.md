# DCVBF AND VBF CORE: DECISIONS TAKEN BY THE REFERENCE COMPILER (compl)

- **NOTE**: This file lists every place where the implementation in `vetra/vdk/tools/vetrac/compl` had to choose because a convention is pending, a section is not built, or the compiler has no information the format asks for. Each row names the default that was taken so that it can be changed in one place. Written 2026-11-30 while the owner was away; nothing here changes a normative file.
- **NOTE (status)**: what is built is in Section 1; what is not built is in Section 3; the questions for the owner are in Section 4.

## 1. Built

| Area | State |
| :--- | :--- |
| VBF core declaration sections | `META`, `IMPI` (native modules), `TYPS`, `CNST` (data addresses and byte constants), `DATA` (with relocations: data and function addresses inside data), `ENTY` (functions, one global for the data image); function bodies `FLOW` in SSA with canonical block order, `gaddr` |
| canonical forms | dead pure instruction removal, immediate forms, `neg`, fused compare and branch, `ret.i`, `store.i`, `load.n`, `store.n`, compact constants, types and constants numbered in order of first use |
| verifier | `compl --verify-core FILE [--canonical]` |
| back end | reads the core only (the provisional function section exists only in the bootstrap compiler) |
| control flow and checks (2026-12-01) | `bounds` and `trap.if` (an index check or a conditional trap is one instruction of the block, there is no trap block); `switch` for an integer `$match` of three or more distinct values (a chain with a repeated value stays a chain); block parameters (edges with arguments, a first edge and later edges to one block, the implicit result of an invoke); `invoke`, `invoke.ind`, `tailcall`, `tailcall.ind`, `resume` and the feature `EH` in the verifier and the back end; the verifier accepts blocks with any number of successors |
| vectors (2026-12-01) | the block operations of the language are written as vector loads, the lane-wise operation and a vector store, with the type `vec` (TYPS tag 4) and the feature `VECTOR`. Blocks of 16 bytes: `__simd_add8__` to `__simd_mullo16__` and `__simd_movemask__`; blocks of 32, 64, 128 and 256 bytes: the same names with the prefix `__simd32_`, `__simd64_`, `__simd128_` and `__simd256_` (no `movemask` above 64 bytes; the lane index of `lane` and `put` is below 64). Lane operations (all block sizes): `<p>lane<w>_<k>(a)` reads lane k (`vec.extract`), `put<w>_<k>(dst, a, value)` writes it (`vec.insert`), `reduce_<add mul and or xor smin smax umax umin><w>(a)` (`vec.reduce`, byte 0 to 7 and 13), `select<w>(dst, mask, a, b)` (`vec.select`), `zip_lo<w>` and `zip_hi<w>(dst, a, b)` (`vec.shuffle` with the interleaving mask); `<w>` is 8, 16, 32 or 64. Memory forms: `gather32/64(dst, base, index, mask, pass)`, `scatter32/64(src, base, index, mask)`, `maskload<w>(dst, base, mask, pass)`, `maskstore<w>(src, base, mask)` (`vec.gather`, `vec.scatter`, `vec.maskedload`, `vec.maskedstore`; the index block has lanes of the width of the data lanes). The back end keeps a vector in a frame region of 8 to 512 bytes (a multiple of 8; the core accepts integer and float vectors up to 512 bytes and 512 lanes, the mask key holds up to 1023 lanes) and unrolls the lanes; a lane that a mask turns off neither reads nor writes memory; the mask of a comparison has its own key (lane count and lane width, `vec` of `i1`), a mask is also an integer vector of the width of the data lanes. A vector travels by value like an aggregate (below) |
| aggregate values (2026-12-01) | TYPS `struct` (tag 7: layout byte, alignment, fields) and `union` (tag 13), `array` (tag 6) as value types; `extract` (`BB`) and `insert` (`BC`) on struct and array values, `zero`, `load` and `store` of aggregate types, `alloca` of an aggregate; the verifier types the field index and the field type (`V12.15`), the back end keeps an aggregate in a frame region with the layout of the type table (layout 0 orders the fields by descending alignment, ties by declaration; 1 declaration order with padding; 2 packed; 3 one field; an explicit alignment raises the alignment of the struct). The source form is `__agg_get__(s, i)` (field or element `i`, a constant, of the struct or array value `s`; a scalar or an aggregate field, an aggregate result is a fresh region) and `__agg_put__(s, i, v)` (a copy of `s` with that field replaced; `v` is a scalar or an aggregate value); the struct must lie in C order with natural alignment (so that the language layout and the core layout agree), the field access reaches nested aggregates as well. The writer builds the struct (tag 7) or array (tag 6) entry from the type of the language, loads the whole value, extracts or inserts, and stores the result into a fresh region, so the compiler itself writes aggregate values (`tests/vetrac/compl/lang/agg_source.vtra`); more forms are tested with hand-written bodies (`tests/vetrac/compl/agg_check.py`, which also holds the float vectors of 256 bytes). Vectors and aggregates go by value as follows: an argument is a pointer to a region that the caller owns and the callee only reads, a result comes back through a hidden pointer that is the first argument (the convention of the language for results that travel in memory, `sret`), a block parameter is a region of its own into which each edge copies the value; the mask of a comparison is not passed. A native service takes none of them, and an `invoke` gives no such result |
| block parameters from the slots (`--ssa`, 2026-12-01) | with `--ssa` the compiler promotes the frame slots whose address is never taken (an alloca read and written directly with the machine type of the slot) to values: join blocks get block parameters (iterated dominance frontier, renaming down the dominator tree, a slot read before it is written starts as zero, parameters that nothing reads are dropped) and the edges to them carry the arguments; the stores, loads, pointer casts and allocas of those slots are gone. The default is off: the module differs (smaller) and its hashes change. Tested by running every case of `lang/` with the flag (`tests/vetrac/compl/ssa_check.sh`) |
| exceptions (2026-12-01) | the statements `$try { ... }` followed by one or more clauses `$catch (name) { ... }`, `$catch (name: kind) { ... }`, `$catch (name: kind, kind_name) { ... }` with an optional filter `$except (condition)` before the block, and `$throw payload;` and `$throw kind, payload;` (kind and payload are `int64`, kind is 0 when absent, the kind after the colon is a constant). The kind is the value that travels through the core; the payload goes through a hidden global (`$exc_payload`, in the data image). The first clause whose kind matches and whose filter holds runs with `name` bound to the payload; when none does, the exception goes on to the next enclosing handler (payload stored back, `resume`). `$defer statement;` (a statement or a block) and `$drop call;` run their statement when the scope is left: at the end of the block, by `$ret` (after the result is computed), `$break` and `$continue`, and when an exception unwinds through the scope, in the reverse order of their appearance; each is a `$try` region whose handler runs the statement and throws on. `$drop` is the call form of `$defer`. Destructors: a struct or class with a method `drop($cslf) -> void` (`$mtd: drop() -> void` in a class) is dropped automatically: a local variable of that type (`$var`, not `$const`) gets a region like a `$defer` after its initialization, so `drop` runs at the end of the block, by `$ret`, `$break`, `$continue` and by an exception, in reverse order with the other deferred statements and objects. The call is direct on the static type (no virtual dispatch); a copy of an object is a second object that is dropped too; temporaries and parameters are not dropped. The writer turns every call inside a `$try` body (direct or indirect) into an `invoke` whose unwind edge goes to the handler block, a `$throw` inside a body into a branch to the handler block with the value as argument, and a `$throw` outside a body into `resume` (the value converted to the pointer of the pad; the feature `EH` is set). The back end registers a handler only around such a call: before the call it fills a record of 32 bytes in the frame (link to the previous handler, `rsp`, `rbp`, the address of the trampoline of the unwind edge) and puts it at the head of the chain, after a normal return it takes it off again; so a `return`, a `break` or a jump out of the body needs no cleanup. `resume` stores the value, takes the innermost handler off the chain, restores its `rsp` and `rbp` and jumps to its trampoline (an empty chain is a trap); the trampoline reads the value and enters the handler block. The head of the chain and the thrown value are the last 16 bytes of the data image (a module that uses the statements gets them reserved). The handler sees the variables as they were when the throwing call was made, because they live in the frame; `--ssa` handles functions with exceptions as the others: the edges to a handler (unwind edges of invokes, the branch of a `$throw` inside a body) carry the values of the promoted slots after the exception pointer, the continuation of an invoke after its result. |
| tree sections by default (2026-12-01) | with `--emit-dcvbf` the compiler now writes the source tree sections `RMAP`, `RTRV`, `RLIT`, `RAST`, `RIMP` and `RRES`; `--no-tree` gives the previous output without them, and `--emit-tree` is accepted and has no further effect |
| arithmetic (2026-12-01) | the signed `%` of the language is `srem.fl` (the truncating `srem` of the core is lowered as `a - (a / b) * b`); `fabs` (intrinsics `__fabs64__` and `__fabs32__`); all 14 float predicates (intrinsics `__fcmp_<oeq ogt oge olt ole one ord uno ueq ugt uge ult ule une>__(a, b)` on `float64`) |
| DCVBF | manifest, wraps for tier 1 and tier 2 keys, sections `RSRC`, `RNAM`, `RTX1`, `RTX2`; sealing with XChaCha20-Poly1305 in segments; VLZ inner compression |
| certificates | `VCERT` files per `seal/12`: issue, parse, chain validation (signatures, validity, CA and path length, scope and constraint narrowing, subject binding, constraints `recovery_hashes` and `recovery_max_tier`) |
| authorization | at emission (`--recipient-vc`) and at recovery (`--dcv-recover --vc ... --anchor`) |
| commands | `--emit-dcvbf`, `--dcv-recover`, `--dcv-strip`, `--dcv-inspect`, `--vc-issue`, `--vc-verify`, `--verify-core`, `--crypto` |

## 2. Defaults taken where a convention is pending

| Pending item | Default taken | Where |
| :--- | :--- | :--- |
| `R14-VBF2-09` native namespace ids | namespace 1 = Linux system call table (ordinal = call number), namespace 2 = processor services (1 time stamp counter, 2 pause) | `vbfcore` writer, `core_backend` reader |
| `R8-VBF-09` capability classes of natives | 1 files for most calls, 2 memory for `mmap` family, 3 exit for `exit` and `exit_group`; processor services use 1 | writer |
| trap reasons of the compiler | overflow to 2, divide by zero to 1, no match to 8, unreachable to 7, bounds to 6 | writer and `lw_trap_kind` |
| shifts | the `.def` forms in every profile: the language gives 0 (the sign fill) for a count at least the width, also in `$dev` | writer |
| dictionary of the text streams | `RTX1` uses `dict_id 0`; `RTX2` uses `dict_id 2` primed with the plaintext of `RTX1` only (dictionary 1 of the spec is not frozen, so it counts as empty) | `dcv_build` |
| fidelity | the compiler keeps no syntax tree, so the canonical text is empty (tool line `compl-no-tree/1`) and the layout script of each file inserts the whole file: `fidelity` 2 is claimed and checked by the recovery (byte identical), but no `RAST` exists | `dcv_build` |
| names | `RNAM` holds the local function names that fit the symbol set; a function whose name does not (operators, instances) has no row | `dcv_build` |
| wraps | `--recipient` wraps the tier 1 key and the master key to the key; `--recipient-tier1` adds a tier 1 wrap for a second key; wraps sorted by key id and tier | `dcv_build` |
| `recovery_policy` | always 1 (recoverable only with a VC authorizing source recovery); `recovery_authority` zero unless `--authority` | `dcv_build` |
| raw keys | `--recipient KEY` and `--dcv-recover --raw-key` exist for the first stage (owner decision); the tool prints a warning that no authorization was checked | `dcv_build`, `dcv_recover_cli` |
| certificate scope bits and constraint tags | exactly the tables of `seal/12` | `vc_*` |
| revocation | not built: validation prints a warning and treats the chain as unrevoked | `vc_validate` |
| time | the local clock (`$sys_time`) unless `--at N` | commands |
| `vcfpack` (header.pdf container) | magic `0xCF`, version flags `0x10`, CRC-4 polynomial x^4 + x + 1, SEC-DED over the non power of two positions of a 71 bit Hamming code; Reed-Solomon polynomial `0x11D` with roots alpha^0 up to alpha^(2t-1) | `vcfpack.vtra` |
| `vcfpack` ecc modes and stripes (2026-12-01) | `ecc_mode` 1 binary BCH: `t = ecc_n + 1` bit errors per 256 bit cluster over GF(2^m), m 9 up to t 28, 10 up to 76, 11 up to 128 (polynomials `0x211`, `0x409`, `0x805`), generator = product of the distinct minimal polynomials of alpha^1, alpha^3 .. alpha^(2t-1), entry of `ceil(m t / 8)` bytes, data bit k (byte k / 8, bit k % 8) is the coefficient of x^(deg + 255 - k), parity bit i is bit i % 8 of byte i / 8; `ecc_mode` 2 erasure-only: entry of `ecc_n + 1` Reed-Solomon bytes (same field and roots as mode 0) that rebuild that many bytes of the cluster or of its entry at **positions given by the caller** (`unpack --erased=START:LEN,...`, file offsets; there is no channel in the container that locates them); `stripe_parity` s: data clusters in groups of 16, per group s parity clusters `P_j = sum alpha^(i j) D_i` over GF(2^8) (rebuilds any s lost clusters of a group), stored after the ecc entries, each followed by an entry of the data clusters' mode and strength; a cluster is lost when its own code fails | `vcfpack.vtra` |

## 2b. The source map of generated code and the expansion links (owner request 2026-12-01)

`RMAP` now has a row for **every** instruction of a function, so that absence no longer carries a meaning. A row whose `len` is 0 is an instruction that the compiler generated (`0x8909`: no source offset, or a function that no file of the tree contains); its `file_delta` and `start_delta` are 0 (the running span start does not move) and its `node` is the node of the nearest instruction before it that has a source, else the first one after it, else the expansion node of the function. A function without any source and without an expansion node has no rows. After the entity rows follows the **expansion table** (`expansion_count` `ULEB`, then rows sorted by uid: `uid_delta` `ULEB`, `node` `ULEB`): the functions that were made from another place, mapped to the **invocation** node (`0x8903`): an instance of a generic function or method to the outermost grouped node at its instantiation site (`pick[int64](...)` is the site `0x8901`), and a function of a state machine to the `$stmac` statement. A lambda function is linked to its lambda expression (the grouped node `0x9200`, anchored at the `$lambda` keyword), and a decorator wrapper function (a decorator is a separate wrapper function per `$@` application, not inlined code) to the `$@` statement of its application; the instructions of a wrapper keep the spans of the decorator body, resolved in the module of the decorator. The reader of a version 2.0 module that lacks the table stops after the entities.

## 2c. Language additions for the vbf tools (owner request 2026-12-01)

The lexer and the unified engine of `bytecode/vbf` are written in the high-level dialect and now compile with compl. What the compiler gained for them (tests `lang/tuple_basic` and `lang/wrapping_ops`, `vbf_engine_check.sh`):

| Addition | Meaning |
| :--- | :--- |
| tuple types `(A, B, ...)` | an anonymous struct with the fields `_0`, `_1`, ...; equal element types are one type, so `Result[(uint32, uint64), E]` instantiates once; at most 16 elements; one element in parentheses is that element |
| tuple literals `(a, b, ...)` | the element types are the wanted ones (a tuple return type, a declared variable, a generic payload) or, without a want, the types of the values (an integer literal is `int64`, a float literal `float64`) |
| `t.0`, `t.1` | the field `_0`, `_1` (a number after the dot) |
| tuple patterns | `Variant((a, b))` binds the elements of a tuple payload; `_` skips one |
| `mut` in a pattern | accepted before a name (the names of a pattern are always variables that can change) |
| `&[a, b, c]` | a list literal where a `&$list[T]` is wanted: the list is built in a temporary and its address is passed |
| `list <- []` | an assignment to a user type gives the target type as the wanted type of the right side (a list literal there needs it) |
| `wrapping_add`, `wrapping_sub`, `wrapping_mul` | the operation wraps in every profile (the plain operators trap in `dev`); the FNV hashes of the tools use them |

The sources of the two tools were also brought to the language as it is specified: comments are `#` (the scanner read `//` as floor division), shifts are `<&s` and `>&s` (`<<` and `>>` are the multi-scale comparisons), the loop jumps are `$break` and `$continue`, and an integer becomes an enum through a function that matches the number (`_vbf_section_kind_from`, `_kw_bank_from`, ...), because an integer is not converted to an enum. What the engine lost with the five libraries that do not exist is in `.dmp/.not-implemented/vbf-engine-missing-libraries.md`.

## 3. Not built

| Item | Why |
| :--- | :--- |
| spans for the entity rows other than functions and the data image, trait object types, ranges that are not one expression (a struct literal, a lambda body of statements on one line) | the compiler has no such source form or keeps no offset for it; the imports (native services) have no source; those ranges stay flat tokens below their statement |
| `dcvbf_extra_hash` inside the seal manifest tag `0017` | there is no seal manifest in the compiler; the value of [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 6 is **computed** by `--dcv-verify` (2026-12-01) and is unchanged by `--dcv-rewrap`, which changes only `DCVW` (and so `full_hash`) |

## 4. Answers of the owner (2026-11-30) and what they changed

1. **Data that holds addresses: a new kind, not initializer code.** Built as the `RELOC` flag of a `DATA` blob (a list of slots, each filled with the address of a function entity or of a place in a blob when the module is laid out; `vbf/4` Section 6, rules V6.12 and V6.13) and the constant kind `bytes` (`vbf/4` Section 5). The global variables of a module are one `GLOBAL` entity (the data image: mutable, aligned to 16, initial contents the first blob through a `bytes` constant, or zero initialized) addressed with `gaddr` plus a byte offset; the reference compiler keeps one image, so a separate entity per variable is a later refinement. Only a module that uses vector operations still has no `FLOW`.
2. **Fidelity 2 without a tree was the default; the tree sections were an opt-in capability** (`--emit-tree`, Section 5). Changed on 2026-12-01 at the request of the owner: the tree sections are written by default with `--emit-dcvbf`, and `--no-tree` switches them off.
3. **Dictionary 1 is not frozen until the syntax and the standard library settle**; it is trained on the standard library sources and carries its hash. Nothing is emitted against it now.
4. **Shifts: a count at least the width gives 0 (the sign fill for an arithmetic right shift) in every profile**; the writer already emits the `.def` forms everywhere. `vbf/6` should state it as the profile independent rule.

## 5. The optional tree capability (`--emit-tree`), 2026-11-30

`compl FILE --emit-dcvbf --emit-tree --recipient KEY` adds the sections `RMAP` (51, tier 1), `RTRV` (53), `RLIT` (54), `RAST` (55), `RIMP` (56) and `RRES` (57) (tier 2). A section with no content is omitted. Without the flag nothing changes. `--dcv-recover` reads the tree when it is there (the canonical text is printed from the tree, the layout script turns it into the file, both hashes are checked) and falls back to the whole-file insert when it is not. `compl --tree-check FILE...` runs the scanner, the classifier, the printer, the layout script, the sections and the decoder over files that need not compile; it prints the schema each file got (and, for the test schema, the first token that had no code), and `--print` shows the canonical text.

| Item | Decision |
| :--- | :--- |
| schema | `ast_schema 1`: the construct registry of the owner's code tables (Appendix A and Part III, `.dmp/.fmt/vetra-types-and-constructs.md`). The spellings of the registry that the scanner can produce as one token (839 of them, aliases included) are compiled into the compiler as `bytecode/construct_words.vtra`, kept as a source file of its own (it was generated once from the tables). A module keeps the test schema `0x7F` (the flat token tree of the first version of this section, kept so that text which is not Vetra still round trips) only when a file does not classify completely: an unclosed or stray delimiter, a byte or an operator with no code, a `$word` or `@word` whose name is not a symbol |
| node kinds | file root `0x8600`; block `0x8602`; a statement is the binding `0x8604` (`$var`, `$val`, `$const`, `$static`), the import `0x8608`, the empty statement `0x8605`, the code of its first construct when that is a compound one (Part II: `$fn` `0x9000`, `$if` `0xC000`, ...), else the expression statement `0x8603`. Tokens: the registry code of the spelling (keywords and operators; an alias spelling is an attribute), comma `0x8406`, `;` outside a statement `0x8407`, `:` `::` `.` `0x8408` `0x8409` `0x840A`, quote, backtick and backslash `0x840B` `0x840D` `0x840E`, numbers `0x8200` (integer) and `0x8201` (float), strings `0x8202` `0x8204` `0x8205` `0x8206`, characters `0x8203`, `true` and `false` `0x8208`, names `0x8300` plus the role. Groups: parentheses `0x850E` (parenthesized), `0x860C` (argument list of a call), `0x860A` (parameter list of a `$fn`); brackets `0x850C`. The shape below a statement: call `0x8500` (callee, argument list of arguments `0x860D`), method call `0x8501`, index `0x8502` (base, bracket group), field `0x8504`, cast `0x8505`, unary `0x8506`, binary `0x8507` (operand, operator, operand, with the precedence levels of the parser: `\|\|`, `&&`, `\|`, `^`, `&`, comparison, shifts, `+ -`, `* / % //`), assignment `0x8508` (target, `<-`, value; a compound assignment is the operator `<-` with its spelling `+=` and so on as the written spelling), conditional expression `0x8509` (the Vetra form `$if (condition) { value } $else { value }`: `$if`, the parenthesized condition, block, `$else`, block) and lambda, which carries the code of its construct `0x9200` as a statement does (`$lambda`, an optional name block, the parameter list `0x860A`, the tokens of an optional `-> Type`, `:`, and the body: a block, or one expression that runs to the end of the range, else flat tokens). Written types are nodes where the position says a type is written (after the `:` of a binding, in a parameter list and after its `->`, after `as`, in the field of a body, in a lambda): a dtype is `0x8707` with the one written token as its child and the tag byte as attribute `0x8B09` (value type 9; base nibble and width nibble of the dtype table, aliases of the table such as `int` = `0x42`; the reader accepts only bytes that the table defines), a path `0x8700`, a generic application `0x8701` (named type, bracket group of types), an array type `0x8702` (`Arr` or `$arr`, bracket group), a reference `0x8703` (`&`, `mut`, type), `ptr` `0x8704`, a function type `0x8705` (`$fn` or `Fn`, parameter types, `->`, result), a tuple type `0x8706` (a parenthesized list of types where a type is written), a container reference `0x8708` (one written container spelling of the table of `vetra-containers.md` section 8, with the container byte as attribute `0x8B09`; a bracket group after it makes a generic application `0x8701`) and `_` `0x870C`. The reader checks every tag byte against the spelling of the one token below its node. A name that a file of the tree defines with a parameter group is a generic application `0x8701` (path node, bracket group of types) also in an expression, so `pick[int64](...)` is a call of a generic application; names from other files are not known to the tree and stay index expressions. A definition that has a bracket group of parameters after its name (`$fn`, `$struct`, `$enum`, `$union`, `$impl`, `$trait`, `$cls`, `$type`) wraps that group in the generic definition node `0x8907` (the definition tree below the statement is the generic tree itself, since the compiler keeps the whole text); a generic application in an expression stays an index expression, because the syntax does not tell them apart. A `$comptime` statement has the code `0x8902`. A written macro invocation `name!(...)` (the name, `!` and the parenthesis written without a gap; it is never an expression otherwise) is the node `0x8900` with the name, the `!` and the raw argument tokens in an argument list `0x860C`; a call whose callee is a generic application with explicit arguments, `name[args](...)`, is the template instantiation site `0x8901` (the generic application `0x8701` and the argument list) instead of the call `0x8500`. Their 64-bit words (owner decision 2026-12-01, classifier `0x84`, no new bits; rows `MOD-SITE-MACRO` and `MOD-SITE-INST` of `operational-bytecodes.vcf`): `0x84C0009880000000 + node` (kind 12 macro) and `0x84E0009880000000 + node` (kind 14 generic instance), section 9 `RAST`, flag `HAS_DCVBF_RECOVERY`, bit 31 set and the node id below. The compiler itself has no semantics for a macro invocation, so such a tree is tested by its round trip only. The tokens keep their order below the nodes, so the canonical text does not depend on the grouping; a range of a statement that does not parse as one expression stays flat |
| attributes | `0x8B00` written spelling (an alias of a registry code, `true`/`false`, a compound assignment), `0x8B0C` explicit semicolon, `0x8B0E` `lit_ref`, `0x8B0F` `uid_ref`; the import reference is `0x8608` written with the escape tag `0xFF` because category `0xB` has no tag for it |
| names | every identifier is a `uid_ref` into `RNAM`. A name that is called and is a function of the module refers to the uid of that function; every other name is a source-only row of `RNAM` after the residue rows, unique per (spelling, role), in order of first use, with its role (`0` function, `1` global, `2` value, `4` field, `5` type, `11` attribute name (the spelling after `@`), `12` name of an intrinsic or macro (the spelling after `$`)). The role comes from a fixed rule of the classifier: after `.` a field; before a parenthesis a function; after `$struct`, `$class`, `$enum`, `$union`, `$trait`, `$type`, `$alias`, `$newtype` or `->`, or before another word, a type; before `<-` in a `$const` or `$static` statement a global; else a value. A name is a symbol of at most 255 bytes. Because `RNAM` is tier 1, a holder of tier 1 sees every identifier spelling of a module that carries the tree |
| comments | line comments `#` and block comments `/? ... ?/`: `RTRV` position 0 leading (statement leading comments sit on lines of their own), 1 trailing on the same line, 2 after an opener, 3 dangling before a closer or `;`, 4 shebang, 5 file end; kind 3 counts the blank lines before a statement |
| statements | a statement ends at `;`, at a line end outside parentheses when the last token is not an operator or comma and the next line does not start with a binary operator, a dot or `$else`, or at `}`. A wrong guess changes the canonical text only, never the recovery |
| formatter | `compl-tree/1` is **frozen** as the formatter of this compiler: its rules (Section 5.1) are fixed for the identity `compl-tree/1`, the golden vectors of Section 5.2 are its conformance test, and any change of its output takes a new identity (`compl-tree/2`) with a new tool line. The module claims `fidelity` 2 with this identity: the recovery regenerates the canonical text with the printer, checks `canon_sha256`, applies the layout script and checks the original hash. The formatter of the language itself (`vetra fmt`, identity `vfmt::0:0:0`, `R14-DCV2-04`, rules in `docs/platform/vdk/21-vetra-fmt-formatter-specification.md`) is a different identity and is not replaced by this one |
| layout script | per gap between two units (token, delimiter or comment) the common prefix and suffix are copied, the rest skipped and inserted; the printer and the scanner must emit the same units in the same order (a mismatch is an internal error, so a bug cannot produce a wrong recovery silently) |
| imports | the statement `$import: path`, `path::name`, `path::*` or `path::{a, b}`: form 0 whole or glob, 1 one name, 2 a list; the texts are the module spelling and the selections as written (an `as` stays inside the selection text); no alias at statement level |
| residue | top level statements of `$const`, `$struct`, `$enum`, `$union`, `$type`, `$trait`, `$alias` whose name fits the symbol set: reason `0x8908` (evaluated at compile time, source retained), item kind 2 for a constant and 3 for a type; the name is an `RNAM` row of role 7 at uid `core_uid_count + index` |
| `RMAP` | per function that has a body and a file in the file table, a row for every instruction that has a source offset (the back end keeps the offset of the construct that produced the instruction, as the diagnostics do): `block` and `insn` in layout order of the written flow table (the terminator counted), the file, the span (start and length) and the node. The node is the outermost node the grouping made for that offset (a binary or assignment expression at its operator, a call, index, field, cast or unary expression at its start), else the token that starts there; an instruction with no such node, and the code the compiler generated without an offset, is not listed (absence means generated). The entity rows map a local function to the statement `$fn : name` that defines it, and the data image (the one global entity, when the module has global variables) to the first top-level `$var` statement in file order. Macro expansion does not exist in this compiler, so no row maps to an invocation |
| memory | the tree arrays are reserved from the source size and grow as far as the source does; 820 KB of compiler source takes a few seconds through `--tree-check` |

### 4.9 `--dcv-verify` and `--dcv-rewrap` (2026-12-01)

| Command | Behaviour |
| :--- | :--- |
| `compl --dcv-verify FILE [--seed HEX [--raw-key]]` | checks the container, the manifest (check 18) and `plain_core_hash`; prints `core_hash`, `full_hash` and `dcvbf_extra_hash`; with a seed it also runs the recovery (decrypt and byte comparison) without writing files unless `--out` is given |
| `compl --dcv-rewrap FILE --seed HEX [--add PUBHEX:TIER]... [--remove KEYIDHEX]... -o OUT` | a holder of a key opens the module, then wraps are added (only for a tier that the holder opens) or removed; only `DCVW` changes, so `core_hash` and `dcvbf_extra_hash` are the same and `full_hash` follows; a policy 1 module may not end with no wrap |

### 4.10 Dual control and the remaining VC constraints (2026-12-01)

| Matter | Decision |
| :--- | :--- |
| share wraps | `--share-recipient PUBHEX` (repeatable, at most 16) with `--threshold K` (2 to the number of approvers) splits the master key `K` into one share per approver; the share of approver `i` (point `x = i + 1`) is wrapped to the approver as a tier 2 key in a record with `wrap_kind` 1, `share_index` `i + 1` and `threshold` K; `recovery_features` bit 1 `SHARE_WRAP` is set; a direct `--recipient` may be given as well |
| sharing | Shamir over GF(2^8) (polynomial `0x11D`), byte by byte: the polynomial of degree `K - 1` has the key byte as its constant term and random coefficients (system entropy); any K shares give the key at `x = 0` by Lagrange interpolation; the commitment of tier 2 in `DCVM` confirms the result (this fixes the share encoding that `7` Section 7 leaves to the std library; the vectors R10-DCV-04 stay pending) |
| approval | `compl --dcv-approve FILE --seed HEX --to PUBHEX -o OUT [--vc ...] [--raw-key]`: the approver opens its share and wraps it to the requester; the 268 byte file is `DCVAPR01`, `rec_id`, plain core hash, tier 2, share index, threshold, 0, approver key, requester key, the 80 byte wrap, and the approver's Ed25519 signature over `vetra-dcvbf/v1/approval` NUL and the first 204 bytes; a policy 1 module needs a certificate of the approver with scope `source-recovery` and the constraint `recovery_approver` |
| recovery | `--dcv-recover ... --approval FILE` (repeatable): approvals for another module, for another requester, with a bad signature or that do not open are ignored with a warning; K distinct shares rebuild the master key (checked by the commitment) |
| `recovery_approvals` | `k` of the listed approver key ids must be among the approvals presented (distinct); a certificate that states it is refused for a direct wrap at emission (`--recipient-vc`), because no approvals exist then |
| `recovery_modules` | the module paths of the file names of the tier 1 text (`a/b.vtra` is `a::b`); the check runs after the tier 1 unwrap (R14-DCV2-10, the second option of `10` Section 4); any one file of the set matching an item is enough |
| `recovery_publishers`, `product_prefixes` | an emission may record `--publisher PUBHEX` (the key id of the publisher, as the tier 1 string `vetra-pub:<32 hex digits>`) and `--product NAME` (`vetra-prod:NAME`), add-only strings of `RTX1` after the file names and before the tool line; a module that records none has none and a certificate with the constraint does not match, as for an unsealed module in `10` Section 4; the strings are not authenticated by a seal (the compiler has none), so these two constraints are a gate of the same strength as the module names |
| matching at emission | `--recipient-vc` matches the constraints against the facts of the emission being written (module paths, publisher, product) |

### 5.0 The formatter `vfmt::0:0:0` in the recovery sections (owner request 2026-12-01)

`compl --emit-tree --fmt=vfmt` writes the tool line `vfmt::0:0:0` instead of `compl-tree/1`, and the canonical text of every file is the output of the formatter of [`../vdk/21-vetra-fmt-formatter-specification.md`](../vdk/21-vetra-fmt-formatter-specification.md) (the library `vetra/vdk/tools/vfmt/format.vtra`, which is also a part of the compiler). The recovery reads the tool line and selects the printer: `vfmt::0:0:0`, `compl-tree/1`, or `ERR_DCV_FORMATTER_MISMATCH` for any other identity of a module that has a tree.

| Matter | Decision |
| :--- | :--- |
| canonical text `C` | rebuilt from the tree alone: the units of the tree in source order, each preceded by the line breaks that the file had before it (0, 1 or 2; attribute `0x8B10` and the bits 6 and 7 of the `RTRV` items) or by a space, form a **pseudo source**; the formatter turns it into `C`; `canon_sha256` is the hash of `C` |
| layout base `U` | the same pseudo source formatted with the import runs and the name lists left in the order of the source; the units that `U` holds are the units of the file in source order; the units that the formatter drops (empty statements) and the bytes that it adds (`;`, braces, separators, spacing) are in the **gaps** of the script, which then skips and inserts as for any other difference; so the script (unchanged in format) goes from `U` to the file, and no permutation is stored |
| checks of the writer | the units of the scanner of the formatter equal the units of the tree (positions); the pseudo source has the same units as the file (kind and bytes); a file that does not classify completely (the test schema `0x7F`), that has an unscannable string or comment, or whose units differ is **refused** with a diagnostic (the module cannot use the identity) |
| reader | `C` and `U` are rebuilt from the decoded tree; `C` is hashed and compared with `canon_sha256`; the script is applied to `U`; the result is hashed and compared with the file hash |
| claims | the module claims the fidelity levels as before; with this identity level 1 (`canonical`) is the formatter of the language, not only the printer of the tree |
| default | `compl-tree/1` stays the default of `--emit-tree`; `--fmt=vfmt` selects the language formatter |

### 5.1 The rules of `compl-tree/1`

Four spaces of indent per block level; a block always spans lines (`{` ends its line, the statements follow one per line, `}` is on a line of its own); one statement per line; a single space between two tokens except: none around `.`, `:` (a single space after it) and `::`, none before `,` `;` `)` `]`, none after `(` `[`, none before `(` or `[` when it follows a name, `)` or `]`; comments: a leading comment on a line of its own at the indent of its statement, a trailing comment after two spaces on the line of its token, blank lines before a statement as counted by `RTRV` kind 3; the file ends with one end of line. The printer is total: any tree prints, whatever the text was.

### 5.2 Golden vectors of `compl-tree/1`

The tests keep the pairs below (source, canonical text) and compare the output of `compl --tree-check --print` with them.

Vector 1, source:

```
$fn: add(int64 a, int64 b) -> int64 { $ret a + b; }
```

canonical text:

```
$fn: add(int64 a, int64 b) -> int64 {
    $ret a + b;
}
```

Vector 2, source:

```
$var:int64 x<-f( 1,2 )  # note
$if (x>1) {x <- x*2;}
```

canonical text:

```
$var: int64 x <- f(1, 2)  # note
$if (x > 1) {
    x <- x * 2;
}
```

Vector 3, source:

```
# header

$fn: main() -> int64 {
  $var: int64 s <- 0;
  s += 3; /? c ?/
  $ret s;
}
```

canonical text:

```
# header

$fn: main() -> int64 {
    $var: int64 s <- 0;
    s += 3;  /? c ?/
    $ret s;
}
```

