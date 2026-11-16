# STANDARD DISCRETE MATH LIBRARY ($std::advmath::discrete_math)

- **NOTE**: signature-level host for `adv-math-calc/discrete/math/*` ([`DISCRETE-INDEX.md`](../../adv-math-calc/discrete/DISCRETE-INDEX.md)); module `advmath_discrete_math.vtra`. snake_case identifiers; all `COMPUTE` on caller buffers; errors `MathError` in `E12000`..`E12999` slice (PENDING exact numbers); big values via `$std::numerics` bigint. Rule lookup via tree containers; every method has an exact path and a `*_approx`/fallback where noted.

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `gcd_ext`, `mod_inverse`, `crt_solve` | ints/moduli | `Result[(g,x,y)]` | `NotCoprime`, `ZeroModulus` | none | `number-theory` |
| `is_prime`, `factorize`, `euler_phi`, `mobius`, `jacobi` | `bigint` | bool/factors/int | `Overflow` | probabilistic test above bound | `number-theory` |
| `bool_simplify`, `walsh_spectrum`, `anf_of` | truth table | minimal form/spectrum | `TooManyVars` | heuristic minimiser | `boolean-algebra` |
| `sat_solve`, `proof_check` | CNF / proof term | model / verdict | `Unsat`, `Timeout` | incomplete search | `logic-proofs` |
| `relation_closure`, `partial_order_info` | relation | closure/Hasse | `NotRelation` | none | `sets-relations-functions` |
| `dfa_minimize`, `nfa_to_dfa`, `regex_to_nfa`, `cfg_parse` | automaton/grammar | automaton/tree | `StateLimit` | lazy subset | `automata-languages` |
| `rs_encode`, `rs_decode`, `bch_decode`, `hamming_code` | symbols | codeword | `Uncorrectable` | erasure-only | `coding-crypto` |
| `master_theorem`, `big_o_of` | recurrence | bound | `NotApplicable` | numeric fit | `algorithm-complexity` |
| `group_order`, `ring_ideal`, `field_poly_irreducible` | structure | invariants | `NotFinite` | none | `algebraic-structures` |

Cross-hosted (see index): combinatorics/probability/genfuncs -> combinatorics-prob; graph theory/optimisation -> graphs; discrete linear algebra -> linalg; geometry -> geometry-fields.
