# vbf_operations: status against docs/platform/vbf/6-operation-set.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| integer arithmetic, bitwise, shifts, comparison, select, conversions, immediates, compact forms | done (all rows of the table: see table.vtra) |
| memory: load, store, gep, alloca, extract, insert, bounds, trap, ptrcast, call | done |
| control: ret forms, br, brif, brcmp (register and immediate), unreachable, trap | done |
| checked arithmetic, saturating and overflow forms, bit counting, rotates | blocked: assigned opcodes refused with V9.05 |
| floating point: fconst, fadd fsub fmul fdiv frem fma fneg fabs fsqrt, fcmp (16 predicates), fcvt, fptoui fptosi (and .sat), uitofp sitofp, bitcast (int and float of equal size) | done for f16, bf16, f32, f64 (decode, typing, text, encode); f80 and f128 blocked (FLOATX) |
| ptrtoint, inttoptr, cref (constant pool), gaddr (global entities) | done |
| vector, atomics, domain operations (graph, tensor, async) | blocked: refused with V9.05 |
| layout.* and target.query operations | blocked |
| rigorous tests (every operation with accepted and rejected operand types) | open |

Done in `vbf_logic::ops` (level eight): checked, saturating, rotate, bit count and float64 evaluators (the refused rows of the table are still refused by the typing in `table.vtra`); vector, atomic and domain operations stay blocked.
