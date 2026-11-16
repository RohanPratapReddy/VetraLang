# advmath_discrete_math: status of the document

`done`, `subset`, `blocked` (needs floats, generics, closures, async or another module). Rigorous tests still to write: property tests against an independent oracle for every built function, overflow and domain edges, every status code.

| Item | Status | Notes |
| :--- | :--- | :--- |
| CRT, phi, Moebius, Jacobi, factorisation, Walsh and ANF, closure, DFA, master theorem, GF(256), Reed-Solomon parity, Hamming | subset | integer, fixed point Q32.32 and exact rational forms; checked arithmetic, status codes |
| exported names of the document | subset | kept as data in the surface part; every function name has a stub answering `ADV_E_GATE` |
| floating point routines (f32, f64, complex float) | blocked | float rung G2f; the stubs answer the gate code |
| generic element types, closures as function slots, async, state machine `$stmac` | blocked | generics G3a, closures, async; function slots are polynomials or tables here |
| SAT, proof checking, NFA and regex, CFG parsing, decoders, group and ring computations | blocked | see the stubs |
| logic part: sat_solve (DPLL, 64 variables), bool_simplify (Quine-McCluskey primes), nfa_to_dfa, regex_to_nfa, cfg_parse (CYK), proof_check (resolution), partial_order_info, ring_ideal, field_poly_irreducible (Rabin), rs_decode (GF(256)), bch_decode (length 15) | done | integer, level one; big_o_of is in advmath_float |
