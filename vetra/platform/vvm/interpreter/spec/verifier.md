# The bytecode verifier

`vc_verify` (verify_*.vtra) runs 13 checks in order and stops at the first failure; nothing unverified is ever loaded (`vmtool run` verifies first). The failure payload is one line: `<check>: fn=<name or -> pc=<word index in the function> <text>[ <argument>]`; all texts are in `verifier_messages.tbl` (149 reject cases in `tests/platform/vvm/interpreter/verifier/reject` compare them exactly). Checks 1 to 6 run over all functions one after the other, 7 to 13 likewise, one check at a time over the whole module.

| # | Check | What is checked |
| :-: | :-- | :-- |
| 1 | header | magic, sizes, section table, alignment, bounds, `file_size`, `isa_rev`, flags, reserved bytes, required sections, CRC of each section, both digests, SIGNED, function table (ids, names, code ranges, alignment, order, flags, nret) |
| 2 | profile | `profile_mask` is non-empty and within the built profiles (integer only); every opcode belongs to a profile in the mask |
| 3 | opcode | opcode defined and not internal-only, ILLEGAL only in padding, instruction fits the function, WIDE well formed (prefix word, widenable opcode, high-byte word, high bytes only for registers, function flag), unused fields zero, selectors in range (trap reason, access kind, EXT kind, MOVE flag, XCALL flags and count), padding words NOP or ILLEGAL |
| 4 | regbounds | every register operand below `nregs`, scratch register not written, call windows fit (`W + max(argc, nret) <= nregs`), requested results do not exceed the callee's, RET operands match `nret` |
| 5 | branch | jump targets inside the function and on instruction starts, back-edge targets are OSR_ENTRY, no fall-through off the end, call targets exist |
| 6 | consts | pool and globals structure, kinds against the profile mask, DATA ranges, NUL termination, native descriptors against the host table, indices of LOAD_CONST/CALL_NATIVE/LOAD_GLOBAL/cache |
| 7 | typestate | forward dataflow over basic blocks (see below) |
| 8 | refmap | the REFMAP records equal the bitmaps recomputed at every safepoint |
| 9 | ownmove | a register moved with `MOVE ..., 1` is not read before it is written again (may-be-moved set, union at joins) |
| 10 | stack | at most 255 registers without WIDE, `argc <= nregs`, call window plus callee frame within 65535, no call window overlapping an address-taken register |
| 11 | exc | table inside the section, at most 4096 entries, ranges within the function and on instruction starts, handlers outside their range, kinds 0..2, sorted by start then end descending, properly nested, depth fields equal the nesting |
| 12 | native | every CALL_NATIVE's capability class is granted by the session (`--caps`, default all) |
| 13 | osr | each OSR_ENTRY has exactly one record (header pc and loop id match, ids unique), live registers in range and with the kind the typestate has there |

## Kind lattice

Kinds: BOT 0, I64 1, F64 2, REF 3, HANDLE 4, UNIT 5, TOP 6. Join: equal kinds stay; anything joined with BOT is BOT; two different kinds give TOP. This differs from the design text, which orders BOT below the concrete kinds: with that order a register assigned on only one path would join to an integer and be readable, which is unsound, so here BOT means "undefined on some path" and absorbs. Chain length per register is three, so the worklist terminates. Reads require I64 (the only kind this profile produces; TOP and F64/REF/HANDLE/UNIT failures need opcodes of other profiles and are reachable only there). Function entry: `v0..argc-1` are I64, the rest BOT; address-taken registers (operands of `LEA_REG`, which needs the ADDR_TAKEN_REGS flag) are pinned I64 everywhere. A call sets `W..` to BOT and then `W..W+nret-1` to I64. Unreachable code is decoded and bounds-checked but not type-checked; its recomputed reference bitmaps are zero. Limits: 8192 blocks and `blocks * nregs <= 8388608` per function.

## Deopt and OSR maps

Track A needs only the OSR map above (kinds 0 i64, 1 f64, 2 ref, 3 unit, ref flag equal to kind 2) and the safepoint bitmap (state before the instruction, bit set for kind REF). The scope-descriptor encoding for compiled tiers (deopt ids, virtual objects, location kinds) is not needed by the interpreter and is left to the compiled tiers.
