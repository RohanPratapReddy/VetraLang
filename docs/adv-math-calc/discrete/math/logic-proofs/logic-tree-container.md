# LOGIC AND PROOF TREE CONTAINER — `LogicTree` (`$std::tree::logic`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `logic-and-proof.md`

- **NOTE**: New **sub-namespace member** `$std::tree::logic` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1031 entries** of [`logic-and-proof.md`](./logic-and-proof.md) (396 table rows + 635 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16421..E16428` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"logic and proof: propositional, first-order, modal, SAT and proof theory with fallbacks"*

```mermaid
flowchart LR
    CAT["logic-and-proof.md<br/>(1031 entries)"] --> BLD["LogicTreeBuilder"] --> V[".vlogic (mmap, CRC32C)"] --> TREE["LogicTree"] --> EMIT["LogicEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **11 Parts**, **62 Chapters**, **97 Groups**, **1031 Leaves** (635 rules + 396 rows), **171 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **18376 B (~17.9 KiB)**; Cold (Tier 4) = 16N: 16496 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: LogicLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: LogicBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: LogicLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vlogic` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`LogicEpochGuard`); `.vlogic` magic `"VLOGIC"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16421..E16428`)
```vetra
$struct: $state_logictree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_logictree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_logictree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_logictree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_logictree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_logictree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_logictree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "logic_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_logictree_empty;
    $transition: ($from <- &$state_logictree_empty,          $to <- &$state_logictree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_logictree_ingesting; }
    $transition: ($from <- &$state_logictree_ingesting,      $to <- &$state_logictree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_logictree_canonicalizing; }
    $transition: ($from <- &$state_logictree_canonicalizing, $to <- &$state_logictree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_logictree_phf_building; }
    $transition: ($from <- &$state_logictree_phf_building,   $to <- &$state_logictree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_logictree_frozen_ready; }
    $transition: ($from <- &$state_logictree_empty,          $to <- &$state_logictree_mmap_readonly,  $guard <- (vlogic_opened == true))            { $current_state <- &$state_logictree_mmap_readonly; }
    $transition: ($from <- &$state_logictree_mmap_readonly,  $to <- &$state_logictree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_logictree_corrupted; }
}
$struct: LogicRuleNotFound        { u32 code <- 16421u; str error_id <- "E16421"; str head; str message; }
$struct: LogicOutsideValidity     { u32 code <- 16422u; str error_id <- "E16422"; u32 leaf; str validity_note; str message; }
$struct: LogicCatalogCorruptError { u32 code <- 16428u; str error_id <- "E16428"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { LogicLeafHot, LogicBranchRecord, LogicLeafCold,
               $state_logictree_empty, $state_logictree_ingesting, $state_logictree_canonicalizing, $state_logictree_phf_building, $state_logictree_frozen_ready, $state_logictree_mmap_readonly, $state_logictree_corrupted,
               LogicRuleNotFound, LogicOutsideValidity, LogicCatalogCorruptError },
    $stmac:  { logic_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`logic-and-proof.md`](./logic-and-proof.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **PROPOSITIONAL LOGIC: SYNTAX, SEMANTICS AND CONNECTIVES** | 0 | 159 | 159 |
| P01.C01 | Propositional Language and Valuations | 0 | 20 | 20 |
| P01.C02 | Binary Connectives and Functional Completeness | 20 | 46 | 26 |
| P01.C03 | Equivalence Laws Table | 46 | 79 | 33 |
| P01.C04 | Tautologies and Rules of Inference | 79 | 104 | 25 |
| P01.C05 | Normal Forms and Encodings | 104 | 124 | 20 |
| P01.C06 | Hilbert-Style Proof Systems | 124 | 135 | 11 |
| P01.C07 | Resolution and Proof Complexity | 135 | 159 | 24 |
| **P02** | **FIRST-ORDER LOGIC: SYNTAX, SEMANTICS, THEORY AND DECIDABILITY** | 159 | 284 | 125 |
| P02.C01 | First-Order Syntax and Semantics | 159 | 172 | 13 |
| P02.C02 | Quantifier Laws Table | 172 | 194 | 22 |
| P02.C03 | Normal Forms and Herbrand Theory | 194 | 202 | 8 |
| P02.C04 | Unification and First-Order Resolution | 202 | 215 | 13 |
| P02.C05 | Completeness and Model-Theoretic Theorems | 215 | 235 | 20 |
| P02.C06 | Incompleteness, Undecidability and Decidable Fragments | 235 | 259 | 24 |
| P02.C07 | Classical Theories and Decision Complexity Table | 259 | 284 | 25 |
| **P03** | **NATURAL DEDUCTION, SEQUENT CALCULI AND CONSTRUCTIVE LOGIC** | 284 | 335 | 51 |
| P03.C01 | Natural Deduction Rules | 284 | 304 | 20 |
| P03.C02 | Sequent Calculi | 304 | 320 | 16 |
| P03.C03 | Intuitionistic and Constructive Logic | 320 | 335 | 15 |
| **P04** | **PROOF TECHNIQUES AND PRINCIPLES** | 335 | 402 | 67 |
| P04.C01 | Induction and Well-Ordering | 335 | 352 | 17 |
| P04.C02 | Contradiction, Contraposition and Direct Methods | 352 | 367 | 15 |
| P04.C03 | Counting and Extremal Principles | 367 | 382 | 15 |
| P04.C04 | Worked Checked Induction Identities | 382 | 402 | 20 |
| **P05** | **SECOND-ORDER, MODAL AND TEMPORAL LOGICS** | 402 | 472 | 70 |
| P05.C01 | Second-Order and Higher-Order Logic | 402 | 415 | 13 |
| P05.C02 | Modal Logic Syntax and Semantics | 415 | 425 | 10 |
| P05.C03 | Frame Correspondence Table | 425 | 455 | 30 |
| P05.C04 | Temporal Logics | 455 | 472 | 17 |
| **P06** | **SAT AND SMT: ALGORITHMS, COMPLEXITY AND THRESHOLDS** | 472 | 542 | 70 |
| P06.C01 | SAT Complexity and Tractable Classes | 472 | 487 | 15 |
| P06.C02 | DPLL and CDCL Algorithms | 487 | 508 | 21 |
| P06.C03 | Random k-SAT Thresholds | 508 | 520 | 12 |
| P06.C04 | SMT Theories and Decision Procedures | 520 | 542 | 22 |
| **P07** | **TYPE THEORY AND THE CURRY-HOWARD CORRESPONDENCE** | 542 | 594 | 52 |
| P07.C01 | Simply Typed Lambda Calculus | 542 | 558 | 16 |
| P07.C02 | Polymorphism and Dependent Types | 558 | 574 | 16 |
| P07.C03 | Non-Classical and Substructural Logics | 574 | 594 | 20 |
| **P08** | **CLASSICAL ARGUMENT FORMS, INTUITIONISTIC THEOREM TABLES AND MODAL REDUCTIONS** | 594 | 660 | 66 |
| P08.C01 | Aristotelian Syllogisms | 594 | 599 | 5 |
| P08.C02 | Valid Syllogistic Forms | 599 | 623 | 24 |
| P08.C03 | Intuitionistic Provability Table | 623 | 653 | 30 |
| P08.C04 | Modal Reduction Laws | 653 | 660 | 7 |
| **P09** | **FIRST-ORDER AXIOM SYSTEMS, PARADOXES AND PROOF STRATEGIES** | 660 | 799 | 139 |
| P09.C01 | Standard First-Order Axiom Systems | 660 | 680 | 20 |
| P09.C02 | Paradoxes and Resolutions | 680 | 699 | 19 |
| P09.C03 | SAT Encodings of Standard Problems | 699 | 717 | 18 |
| P09.C04 | Proof Templates by Statement Shape | 717 | 750 | 33 |
| P09.C05 | Verification Logics and Program Reasoning | 750 | 765 | 15 |
| P09.C06 | Complexity of Logical Decision Problems | 765 | 799 | 34 |
| **P10** | **MODEL THEORY, AUTOMATED REASONING AND FORMAL PROOF PRACTICE** | 799 | 918 | 119 |
| P10.C01 | Model Theory Beyond Completeness | 799 | 815 | 16 |
| P10.C02 | Automated Reasoning Landscape | 815 | 830 | 15 |
| P10.C03 | Formal Mathematics Landmarks | 830 | 838 | 8 |
| P10.C04 | Compactness and Finitary Consequences | 838 | 849 | 11 |
| P10.C05 | Arithmetisation and Godel's Machinery | 849 | 862 | 13 |
| P10.C06 | Extensions of First-Order Logic | 862 | 878 | 16 |
| P10.C07 | Phase Transitions of Related Random Problems | 878 | 888 | 10 |
| P10.C08 | Classic Reasoning Puzzles Checked by Search | 888 | 894 | 6 |
| P10.C09 | First-Order Definability Table | 894 | 911 | 17 |
| P10.C10 | Finite Model Theory Landmarks | 911 | 918 | 7 |
| **P11** | **FALLBACK AND APPROXIMATION METHODS: LOGIC, SAT AND PROOF** | 918 | 1031 | 113 |
| P11.C01 | Diagnosis and Method Selection | 918 | 928 | 10 |
| P11.C02 | Preprocessing, Inprocessing and Structure Exploitation | 928 | 946 | 18 |
| P11.C03 | Local Search and Message Passing | 946 | 957 | 11 |
| P11.C04 | Portfolio, Restart and Parallel Strategies | 957 | 965 | 8 |
| P11.C05 | Bounded and Unbounded Model Checking | 965 | 979 | 14 |
| P11.C06 | SMT Theory Fallbacks and Combination Costs | 979 | 995 | 16 |
| P11.C07 | Quantified Formulas, QBF and Dependency Quantifiers | 995 | 1002 | 7 |
| P11.C08 | Approximate Counting and Sampling | 1002 | 1011 | 9 |
| P11.C09 | Proof-Size Control and Certification | 1011 | 1021 | 10 |
| P11.C10 | Failure Modes and Diagnostics | 1021 | 1031 | 10 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `logic-and-proof.md`, 1262 lines, SHA-256 `5cdf4fdd308313243018e68a55f51e5e98dd95f7db78650c00d28f87bd29c848` |
| Table rows parsed | 396 |
| Rule lines parsed | 635 |
| **Leaves emitted below** | **1031** |
| Source pipe-lines accounted for | 479 = 396 rows + 635 rule rows + 16 header rows + 16 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1031 of 1031 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — PROPOSITIONAL LOGIC: SYNTAX, SEMANTICS AND CONNECTIVES  (leaves 0..158)


#### P01.C01 Propositional Language and Valuations  (leaves 0..19, 20 leaves)

> Scope: Logic and proof (discrete counterpart): propositional logic (syntax, valuations, the 16 binary connectives, functional completeness, equivalence laws and tautology tables, normal forms NNF/CNF/DNF/ANF, Tseitin and Plaisted-Greenbaum encodings, cardinality encodings, Hilbert systems and the deduction theorem, soundness/completeness/compactness/interpolation, resolution and proof-complexity results, tableaux), first-order logic (syntax, Tarski semantics, quantifier laws with counterexamples, prenex and Skolem forms, Herbrand theory, unification, first-order resolution, completeness, compactness, Lowenheim-Skolem, Lindstrom, Godel incompleteness, undecidability and decidable fragments, classical theories and their decision complexity), natural deduction and sequent calculus (LK, LJ, cut elimination, subformula property, Kripke semantics, Heyting algebras, Glivenko, substructural and linear logic at definition level), proof techniques (induction in all standard forms, well-ordering, contradiction, contraposition, pigeonhole, extremal principle, infinite descent, double counting, invariants, diagonalisation, constructive versus non-constructive, worked checked examples), second-order and higher-order logic, modal logic (K, T, D, B, 4, 5, S4, S5, GL, frame correspondence, bisimulation, complexity), temporal logics (LTL, CTL, mu-calculus), SAT and SMT facts (DPLL, CDCL, complexity classes of fragments, Schaefer dichotomy, random k-SAT thresholds, DPLL(T), theory combination, decidable theories), simple type theory and Curry-Howard at definition level, proof theory and reverse-mathematics links (ordinal analysis, Goodstein, Ackermann), and a final part of fallback and approximation methods for when exact decision is infeasible (SAT pre/inprocessing, local search, incomplete and portfolio solvers, bounded model checking, SMT theory combination, proof-size control). Boolean algebra and circuits are in boolean-algebra-logic-circuits (M06) and automata and computability in automata-formal-languages (M07).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `628fb15b` | `Rule` | `Formula Grammar: formulas over atoms P` | `p \| (not A) \| (A and B) \| (A or B) \| (A implies B) \| (A iff B) \| true \| false (inductively generated; unique readability holds with parentheses or in Polish notation)` |
| 1 | `890a7ad7` | `Rule` | `Valuation: a function v: P` | `{0,1} extended uniquely to all formulas by the truth tables (the extension is unique by structural recursion on the unique-readability of formulas)` |
| 2 | `5aba2fd0` | `Rule` | `Satisfiable Formula` | `A is satisfiable iff some valuation v has v(A)=1; A is unsatisfiable iff none does` |
| 3 | `90fd740b` | `Rule` | `Tautology and Contradiction` | `A is a tautology (valid) iff v(A)=1 for every v; A is a contradiction iff v(A)=0 for every v; A is a tautology iff (not A) is unsatisfiable` |
| 4 | `d49100bc` | `Rule` | `Semantic Entailment` | `Gamma \|= A iff every valuation satisfying all of Gamma satisfies A; Gamma \|= A iff Gamma union {not A} is unsatisfiable` |
| 5 | `01f903d4` | `Rule` | `Logical Equivalence` | `A equiv B iff A and B have equal truth tables iff (A iff B) is a tautology iff A \|= B and B \|= A (a congruence: replacing a subformula by an equivalent one preserves equivalence)` |
| 6 | `17224540` | `Rule` | `Substitution Theorem` | `if A is a tautology and every atom p is replaced uniformly by a formula B_p then the result is a tautology (substitution instances of tautologies are tautologies; replacing non-uniformly is not allowed)` |
| 7 | `4008ea5b` | `Rule` | `Truth Table Size` | `a formula with n distinct atoms has 2**n rows; deciding validity by truth tables costs O(2**n * size) time and is coNP-complete in general` |
| 8 | `2fb93317` | `Rule` | `Number of Truth Functions` | `there are 2**(2**n) distinct n-ary Boolean functions (2, 4, 16, 256, 65536 for n=0..4); every one is the truth function of some formula over n atoms` |
| 9 | `c768308c` | `Rule` | `Satisfaction Counting` | `the number of satisfying valuations of an n-atom formula is between 0 and 2**n; counting them (#SAT) is #P-complete (Valiant) even for monotone 2-CNF` |
| 10 | `ab1755ed` | `Rule` | `Monotonicity of Entailment` | `if Gamma \|= A and Gamma is a subset of Delta then Delta \|= A (classical logic is monotone; non-monotonic logics drop this)` |
| 11 | `21afeba6` | `Rule` | `Deduction Theorem Semantic Form` | `Gamma union {A} \|= B iff Gamma \|= (A implies B)` |
| 12 | `d37d391e` | `Rule` | `Compactness Statement` | `Gamma is satisfiable iff every finite subset of Gamma is satisfiable (propositional compactness; proof by Tychonoff on {0,1}**P or by Lindenbaum extension)` |
| 13 | `b7fc5efa` | `Rule` | `Finite Entailment Form of Compactness` | `Gamma \|= A iff some finite subset Gamma_0 of Gamma has Gamma_0 \|= A` |
| 14 | `7c9f1b9c` | `Rule` | `Lindenbaum Lemma` | `every consistent set of propositional formulas extends to a maximal consistent set, which determines a valuation (Zorn for uncountable atom sets, enumeration for countable)` |
| 15 | `65818c58` | `Rule` | `Interpolation Theorem Propositional` | `if A \|= B then there is C using only atoms common to A and B with A \|= C and C \|= B (Craig; C is A with its non-common atoms existentially quantified out; with no common atoms C is true or false; checked on the standard worked pair and on 100+ random pairs)` |
| 16 | `2facad1f` | `Rule` | `Beth Definability Propositional` | `an atom implicitly defined by a theory is explicitly definable by a formula in the remaining atoms (a corollary of interpolation)` |
| 17 | `633cab48` | `Rule` | `Duality Principle: replacing and by or, or by and, true by false, false by true in a formula without implies/iff gives the dual A*, and A* equiv not A[p` | `not p]; if A equiv B then A* equiv B*` |
| 18 | `63adb0f0` | `Rule` | `Self-Duality` | `a formula A is self-dual iff A* equiv A (examples: p, not p, majority of three atoms, p xor q xor r)` |
| 19 | `34ea1962` | `Rule` | `Propositional Logic Decision Complexity` | `SAT is NP-complete (Cook-Levin), TAUT is coNP-complete, equivalence of two formulas is coNP-complete, model checking one valuation is in P (linear time, formula-value problem is NC1-complete)` |


#### P01.C02 Binary Connectives and Functional Completeness  (leaves 20..45, 26 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **The 16 binary connectives** | |
| 20 | `9e3523f9` | `Row` | `constant false and true` | `0 and 1 (arity 0 viewed as binary: rows 0000 and 1111)` |
| 21 | `5cf2f815` | `Row` | `and (conjunction)` | `row (p,q)=(11,10,01,00) -> 1000` |
| 22 | `391663bf` | `Row` | `or (disjunction)` | `1110` |
| 23 | `40d1321a` | `Row` | `implies` | `1011` |
| 24 | `ddf748b4` | `Row` | `converse implies (q implies p)` | `1101` |
| 25 | `59a3504e` | `Row` | `iff (biconditional)` | `1001` |
| 26 | `b298fe03` | `Row` | `xor (exclusive or, p != q)` | `0110` |
| 27 | `b5969b3e` | `Row` | `nand (Sheffer stroke)` | `0111` |
| 28 | `eb90af04` | `Row` | `nor (Peirce arrow)` | `0001` |
| 29 | `0767bfc5` | `Row` | `p and not q (nonimplication)` | `0100` |
| 30 | `126324cc` | `Row` | `q and not p (converse nonimplication)` | `0010` |
| 31 | `0ab322b0` | `Row` | `projections p, q and negations not p, not q` | `1100, 1010, 0011, 0101` |
| | | | **Functional completeness (machine-checked by closure on 2 variables)** | |
| 32 | `146d2345` | `Row` | `{not, and}` | `complete` |
| 33 | `fbcd703f` | `Row` | `{not, or}` | `complete` |
| 34 | `2b752851` | `Row` | `{not, implies}` | `complete` |
| 35 | `4d9fb2c0` | `Row` | `{nand}` | `complete (not p = p nand p, p and q = not(p nand q))` |
| 36 | `db8dd3d4` | `Row` | `{nor}` | `complete (dual of nand)` |
| 37 | `139cdc57` | `Row` | `{implies, false}` | `complete (not p = p implies false, p or q = (p implies q) implies q)` |
| 38 | `a4532205` | `Row` | `{and, xor, true}` | `complete (Zhegalkin/ANF basis: not p = p xor true)` |
| 39 | `c50d508b` | `Row` | `{and, or}` | `not complete (all such functions are monotone and fix 1,...,1)` |
| 40 | `4a68a67c` | `Row` | `{xor, iff, constants}` | `not complete (all functions are affine over GF(2))` |
| 41 | `0f7735b5` | `Row` | `{implies} alone` | `not complete (every composed function maps all-true to true)` |
| 42 | `6bf6daa0` | `Row` | `{and, xor} without constants` | `not complete (preserves the all-zero input)` |
| | | | **Post classification** | |
| 43 | `d33c170c` | `Row` | `Post's criterion` | `a set of Boolean functions is complete iff it contains a non-0-preserving, a non-1-preserving, a non-monotone, a non-affine and a non-self-dual function` |
| 44 | `1ce9f8c9` | `Row` | `Number of Post classes` | `5 maximal clones T0, T1, M, L, D (0-preserving, 1-preserving, monotone, linear, self-dual); Post lattice is countably infinite` |
| 45 | `007755f4` | `Row` | `Minimal complete single functions` | `exactly nand and nor among binary functions (Sheffer functions); there are more among ternary functions` |


#### P01.C03 Equivalence Laws Table  (leaves 46..78, 33 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Basic algebraic laws (all verified by truth table)** | |
| 46 | `986fa846` | `Row` | `Commutativity` | `p and q equiv q and p; p or q equiv q or p; p iff q equiv q iff p; p xor q equiv q xor p` |
| 47 | `4f2dba8b` | `Row` | `Associativity` | `(p and q) and r equiv p and (q and r); same for or, iff, xor; implies is NOT associative` |
| 48 | `e22054c6` | `Row` | `Idempotence` | `p and p equiv p; p or p equiv p` |
| 49 | `dfc1d0bb` | `Row` | `Identity` | `p and true equiv p; p or false equiv p` |
| 50 | `445ec9d5` | `Row` | `Domination` | `p and false equiv false; p or true equiv true` |
| 51 | `3a40fc3d` | `Row` | `Complement` | `p and not p equiv false; p or not p equiv true` |
| 52 | `4d30a607` | `Row` | `Double negation` | `not not p equiv p (classical; fails intuitionistically)` |
| 53 | `22679610` | `Row` | `Absorption` | `p or (p and q) equiv p; p and (p or q) equiv p` |
| 54 | `b136cdbd` | `Row` | `Distributivity of and over or` | `p and (q or r) equiv (p and q) or (p and r)` |
| 55 | `bb875f8b` | `Row` | `Distributivity of or over and` | `p or (q and r) equiv (p or q) and (p or r)` |
| 56 | `7f09f952` | `Row` | `De Morgan for and` | `not (p and q) equiv (not p) or (not q)` |
| 57 | `5d358080` | `Row` | `De Morgan for or` | `not (p or q) equiv (not p) and (not q)` |
| | | | **Implication and biconditional** | |
| 58 | `74f7bc13` | `Row` | `Material implication` | `p implies q equiv (not p) or q` |
| 59 | `e8d84e57` | `Row` | `Contraposition` | `p implies q equiv (not q) implies (not p)` |
| 60 | `8c652878` | `Row` | `Negated implication` | `not (p implies q) equiv p and not q` |
| 61 | `eead97c8` | `Row` | `Exportation` | `(p and q) implies r equiv p implies (q implies r)` |
| 62 | `6368224b` | `Row` | `Distribution of implies over and (right)` | `p implies (q and r) equiv (p implies q) and (p implies r)` |
| 63 | `1f8b9e1c` | `Row` | `Distribution of implies over or (left)` | `(p or q) implies r equiv (p implies r) and (q implies r)` |
| 64 | `5d65850f` | `Row` | `Implication with or on the right` | `p implies (q or r) equiv (p implies q) or (p implies r) (classically valid, both equal (not p) or q or r; not intuitionistically valid)` |
| 65 | `08f09c16` | `Row` | `Implication with and on the left` | `(p and q) implies r equiv (p implies r) or (q implies r) (classically valid, both equal (not p) or (not q) or r; not intuitionistically valid)` |
| 66 | `1c5ceb96` | `Row` | `Biconditional as two implications` | `p iff q equiv (p implies q) and (q implies p)` |
| 67 | `187fb3c4` | `Row` | `Biconditional as DNF` | `p iff q equiv (p and q) or (not p and not q)` |
| 68 | `1aff9bfc` | `Row` | `Negated biconditional` | `not (p iff q) equiv p xor q equiv (p iff not q)` |
| 69 | `9084cefc` | `Row` | `iff associativity` | `(p iff q) iff r equiv p iff (q iff r)` |
| 70 | `eee23532` | `Row` | `xor associativity` | `(p xor q) xor r equiv p xor (q xor r) (parity of three)` |
| 71 | `84553c55` | `Row` | `and distributes over xor` | `p and (q xor r) equiv (p and q) xor (p and r)` |
| 72 | `4e316900` | `Row` | `If-then-else` | `ite(p,q,r) equiv (p and q) or (not p and r) equiv (p implies q) and (p or r)` |
| 73 | `1c64c9d5` | `Row` | `Shannon expansion` | `f equiv (p and f[p->true]) or (not p and f[p->false])` |
| 74 | `41fa441f` | `Row` | `Linearity (Dummett)` | `(p implies q) or (q implies p) is a classical tautology (not intuitionistic; valid in Godel-Dummett logic LC)` |
| | | | **Non-equivalences (counterexamples)** | |
| 75 | `cb579062` | `Row` | `implies not associative` | `(p implies q) implies r not equiv p implies (q implies r) (take p=q=r=0: left 0, right 1)` |
| 76 | `499085f3` | `Row` | `implies not commutative` | `p implies q not equiv q implies p` |
| 77 | `7c1a5e8e` | `Row` | `converse error` | `p implies q does not entail q implies p (affirming the consequent, valuation p=0,q=1)` |
| 78 | `7162ae2b` | `Row` | `inverse error` | `p implies q does not entail (not p) implies (not q) (denying the antecedent)` |


#### P01.C04 Tautologies and Rules of Inference  (leaves 79..103, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Valid argument forms (machine-checked tautologies)** | |
| 79 | `c6f876ac` | `Row` | `Modus ponens` | `p, p implies q \|= q` |
| 80 | `bb3fd7ea` | `Row` | `Modus tollens` | `p implies q, not q \|= not p` |
| 81 | `0000b428` | `Row` | `Hypothetical syllogism` | `(p implies q) and (q implies r) implies (p implies r)` |
| 82 | `0ce9c31c` | `Row` | `Disjunctive syllogism` | `p or q, not p \|= q` |
| 83 | `e3a4e731` | `Row` | `Resolution rule` | `(p or q) and (not p or r) implies (q or r)` |
| 84 | `25a6c719` | `Row` | `Constructive dilemma` | `(p implies r) and (q implies r) and (p or q) implies r` |
| 85 | `f4c496b5` | `Row` | `Proof by cases` | `p or q, p implies r, q implies r \|= r` |
| 86 | `bdd8c172` | `Row` | `Ex falso quodlibet` | `(p and not p) implies q (explosion; fails in paraconsistent logics)` |
| 87 | `2f8ed88b` | `Row` | `Addition and simplification` | `p implies (p or q); (p and q) implies p` |
| 88 | `bdd96b93` | `Row` | `Conjunction introduction` | `p, q \|= p and q` |
| 89 | `dab17092` | `Row` | `Reductio ad absurdum` | `(not p implies false) implies p (classical; intuitionistic only gives (p implies false) implies not p)` |
| 90 | `bc4d3471` | `Row` | `Law of excluded middle` | `p or not p (classical tautology, not intuitionistic)` |
| 91 | `6535533d` | `Row` | `Peirce's law` | `((p implies q) implies p) implies p (classical, not intuitionistic; implies LEM given ex falso)` |
| 92 | `655f4faa` | `Row` | `Weakening axiom` | `p implies (q implies p)` |
| 93 | `8b4341e5` | `Row` | `Distribution axiom` | `(p implies (q implies r)) implies ((p implies q) implies (p implies r))` |
| 94 | `a9fb7ae9` | `Row` | `Contraposition axiom` | `(not q implies not p) implies (p implies q)` |
| 95 | `b3427719` | `Row` | `Law of the contrapositive for iff` | `(p iff q) iff (not p iff not q)` |
| 96 | `9cbb1060` | `Row` | `Clavius` | `(not p implies p) implies p` |
| 97 | `da7c42bf` | `Row` | `Pseudo-Scotus` | `not p implies (p implies q)` |
| 98 | `616eec0b` | `Row` | `Conditional proof` | `from Gamma, p \|= q infer Gamma \|= p implies q` |
| 99 | `614ed2ae` | `Row` | `Classical axiom equivalence` | `over intuitionistic propositional logic adding any one of excluded middle, double negation elimination, Peirce's law or Clavius' law (not p implies p) implies p yields classical logic` |
| | | | **Fallacies (invalid forms; counterexample valuations)** | |
| 100 | `cf6099d2` | `Row` | `Affirming the consequent` | `p implies q, q does not entail p (p=0,q=1)` |
| 101 | `f29d6921` | `Row` | `Denying the antecedent` | `p implies q, not p does not entail not q (p=0,q=1)` |
| 102 | `d26d1141` | `Row` | `Undistributed disjunction` | `p or q, p does not entail not q (p=q=1)` |
| 103 | `dbdfeb05` | `Row` | `Quantifier shift fallacy` | `forall x exists y R(x,y) does not entail exists y forall x R(x,y) (checked on a 2-element domain)` |


#### P01.C05 Normal Forms and Encodings  (leaves 104..123, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 104 | `f5aa42e3` | `Rule` | `Negation Normal Form` | `NNF has negation only on atoms and connectives and, or only; obtained by De Morgan and double negation in linear time if implies and iff have been eliminated, but eliminating nested iff/xor can square the size repeatedly (exponential in nesting depth)` |
| 105 | `84c21c66` | `Rule` | `Conjunctive Normal Form` | `CNF is a conjunction of clauses (disjunctions of literals); every formula is equivalent to a CNF and to a DNF (from the truth table, canonical forms have up to 2**n terms)` |
| 106 | `62300972` | `Rule` | `Disjunctive Normal Form` | `DNF is a disjunction of terms (conjunctions of literals); DNF satisfiability is trivial (linear), DNF validity is coNP-complete (dual of CNF)` |
| 107 | `4afe061c` | `Rule` | `Canonical Forms` | `the canonical DNF has one minterm per satisfying valuation and the canonical CNF one maxterm per falsifying valuation (up to 2**n of each; the minimal forms are in boolean-algebra-logic-circuits M06)` |
| 108 | `ac822e72` | `Rule` | `Algebraic Normal Form` | `ANF (Zhegalkin polynomial) writes f uniquely as xor of and-monomials, f = a_0 xor a_1 x_1 xor ... xor a_12 x_1 x_2 xor ..., with 2**n coefficients obtained by the Moebius transform (butterfly, n*2**(n-1) xors)` |
| 109 | `b3c93f3d` | `Rule` | `Exponential Blowup Example` | `(x_1 and y_1) or ... or (x_n and y_n) has only equivalent CNFs with at least 2**n clauses, the distributed CNF has exactly 2**n clauses of width n (checked n<=8; minimal CNF is the same since all are prime implicates)` |
| 110 | `5f80fa36` | `Rule` | `Parity Needs 2**(n-1) Clauses` | `any CNF or DNF for the parity of n variables needs at least 2**(n-1) clauses or terms of width n (each falsifying assignment needs its own full-width clause; checked for n<=6)` |
| 111 | `26cd6908` | `Rule` | `Tseitin Transformation` | `replace each subformula by a fresh variable and add its defining clauses; AND gate o = a and b gives (not o or a)(not o or b)(o or not a or not b) (3 clauses), OR gives 3 clauses, XOR and IFF give 4 clauses of width 3, NOT needs no variable; result is equisatisfiable, linear size, and the models of the CNF correspond one-to-one with the models of the formula (checked by model counting)` |
| 112 | `7ab0c265` | `Rule` | `Plaisted-Greenbaum Transformation` | `define each subformula only in the direction of its polarity (positive occurrence needs only o implies definition), halving gate clauses (AND positive: 2 clauses; the standard DNF example has 6 clauses versus 10 for full Tseitin); equisatisfiable but not model-count preserving` |
| 113 | `d91d6fd6` | `Rule` | `Clause Splitting to 3-CNF` | `a clause (l_1 or ... or l_k) with k>3 becomes k-2 clauses of width 3 using k-3 fresh variables, (l_1 or l_2 or y_1) and (not y_1 or l_3 or y_2) and ... and (not y_(k-3) or l_(k-1) or l_k) (equisatisfiable, projected models preserved; checked k=4..8)` |
| 114 | `68427358` | `Rule` | `CNF to 2-CNF Impossibility` | `2-CNF formulas define exactly the sets of assignments closed under the majority operation (median-closed), so 3-clauses cannot in general be encoded in 2-CNF without extra structure` |
| 115 | `188eb218` | `Rule` | `Horn Characterisation` | `a set of assignments is definable by a Horn CNF iff it is closed under coordinatewise and (meet); dual-Horn iff closed under or; affine (XOR-SAT) iff closed under x xor y xor z; bijunctive (2-CNF) iff closed under majority` |
| 116 | `e4395858` | `Rule` | `Shannon Cofactor Decomposition` | `f = (x and f_x) or (not x and f_not-x); iterating gives the BDD of M06; the decision tree has depth at most n and at most 2**(n+1)-1 nodes` |
| 117 | `ad35ba18` | `Rule` | `At-Most-One Pairwise Encoding` | `n variables need n(n-1)/2 binary clauses (not x_i or not x_j), no auxiliary variables` |
| 118 | `59686412` | `Rule` | `At-Most-One Sequential Counter` | `Sinz encoding uses n-1 auxiliary variables and 3n-4 clauses (n>=3) (verified by projection for n=2..7)` |
| 119 | `e7086d9d` | `Rule` | `At-Most-k Sequential Counter` | `Sinz encoding of sum x_i <= k uses (n-1)k auxiliary variables and 2nk + n - 3k - 1 clauses (formula verified for (n,k) in {(4,2),(5,2),(5,3),(6,2)}, projection checked where feasible)` |
| 120 | `f5932395` | `Rule` | `At-Most-One Binary Encoding` | `n*ceil(log2 n) binary clauses with ceil(log2 n) auxiliary variables (x_i implies the bit pattern of i); weaker propagation than pairwise or sequential encodings` |
| 121 | `87509d27` | `Rule` | `Cardinality Network Sizes` | `sorting-network based encodings (Batcher odd-even merge) use O(n*log**2 n) clauses and variables, totalizer encodings use O(n log n) variables and O(n**2) clauses for general bounds, product encoding for at-most-one uses about 2n + 4*sqrt(n) clauses` |
| 122 | `e8a8f31a` | `Rule` | `XOR Chain Encoding` | `a parity constraint on k variables needs 2**(k-1) clauses of width k directly; a chain of k-1 binary xor gates with k-2 auxiliary variables and 4 clauses per gate needs 4(k-1) clauses and is the standard encoding` |
| 123 | `a050ea2c` | `Rule` | `Pseudo-Boolean to CNF Translations` | `a pseudo-Boolean constraint sum a_i x_i <= b can be encoded via BDD, adder or sorting-network translation; the BDD translation can be exponential in size but is arc-consistent, adder encodings are polynomial but weaker in propagation` |


#### P01.C06 Hilbert-Style Proof Systems  (leaves 124..134, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 124 | `96469391` | `Rule` | `Lukasiewicz Axioms` | `A1 p implies (q implies p); A2 (p implies (q implies r)) implies ((p implies q) implies (p implies r)); A3 (not q implies not p) implies (p implies q); rule modus ponens (sound and complete for implication-negation formulas; all three axioms verified as tautologies)` |
| 125 | `f4156299` | `Rule` | `Mendelson A3 Variant` | `(not q implies not p) implies ((not q implies p) implies q) replaces A3 and gives an equivalent complete system (verified as tautology)` |
| 126 | `329edb62` | `Rule` | `Identity Derivation` | `p implies p is derived in 5 steps from A1, A2 and MP (A1 instance, A2 instance, MP, A1 instance, MP; the proof checker validates each line)` |
| 127 | `8846625c` | `Rule` | `Deduction Theorem` | `Gamma, A \|- B iff Gamma \|- A implies B, by induction on proof length using A1 and A2 (for first-order logic with generalisation: only if generalisation was not applied to a variable free in A)` |
| 128 | `5a5624e4` | `Rule` | `Hilbert Proof Length Translation` | `the deduction-theorem translation turns an n-line proof of B from Gamma, A into a proof of A implies B with O(n) lines (at most 5 lines per original line); Frege systems with different finite complete sets of sound rules polynomially simulate each other (Cook-Reckhow)` |
| 129 | `1afc854b` | `Rule` | `Single Axiom Systems` | `complete one-axiom bases exist for implication-negation (Meredith 1953) and for the Sheffer stroke (Nicod 1917) with one or two rules` |
| 130 | `c77ef37d` | `Rule` | `Positive and Minimal Logics` | `implication-only logic with axioms A1, A2 and modus ponens is the positive implicational (intuitionistic) fragment; adding Peirce's law gives classical implicational logic; adding ex falso gives intuitionistic logic with false` |
| 131 | `8f69980c` | `Rule` | `Strong Soundness and Completeness Propositional` | `Gamma \|- A iff Gamma \|= A for Hilbert, natural deduction, sequent and tableau systems (Post 1921 weak completeness, Kalmar 1935 proof by tautology induction)` |
| 132 | `5e974fa3` | `Rule` | `Kalmar Lemma` | `for any valuation v, the literals true under v prove the formula A if v(A)=1 and prove not A if v(A)=0 (induction on A; basis of Kalmar's completeness proof)` |
| 133 | `db36cd51` | `Rule` | `Consistency Equivalence` | `a set Gamma is consistent iff it is satisfiable (completeness in model-existence form), Gamma \|- A iff Gamma union {not A} is inconsistent` |
| 134 | `9139f519` | `Rule` | `Cook-Reckhow Theorem` | `NP = coNP iff there is a propositional proof system in which every tautology has a polynomial-size proof; no superpolynomial lower bound for Frege systems is known` |


#### P01.C07 Resolution and Proof Complexity  (leaves 135..158, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 135 | `63789b11` | `Rule` | `Resolution Rule` | `from clauses (A or p) and (B or not p) derive the resolvent (A or B); it is sound and refutation-complete for CNF (a CNF is unsatisfiable iff the empty clause is derivable; machine-checked by saturation against brute force on 200 random CNFs)` |
| 136 | `aff9cf06` | `Rule` | `Resolution Refutation as DAG` | `a refutation is a DAG whose leaves are input clauses and whose root is the empty clause; its size is the number of clauses, its width the largest clause size, its space the maximum number of clauses held in memory` |
| 137 | `100ebe29` | `Rule` | `Davis-Putnam Variable Elimination` | `replace all clauses containing x or not x by all non-tautological resolvents on x; preserves satisfiability; a step can turn p+q clauses into p*q, but at most 3**n distinct clauses exist over n variables so memory is at most exponential (equisatisfiability machine-checked on 200 random 3-CNFs)` |
| 138 | `f62a3fc5` | `Rule` | `Unit Resolution` | `resolution where one parent is a unit clause; refutation-complete exactly for Horn formulas (linear time with counters); unit propagation = boolean constraint propagation` |
| 139 | `849a8a72` | `Rule` | `Subsumption` | `clause C subsumes D if C is a subset of D, then D can be deleted without changing satisfiability; self-subsuming resolution strengthens D to D minus a literal` |
| 140 | `c336f8f4` | `Rule` | `Pure Literal Rule` | `if a literal occurs with only one polarity, setting it true is safe (deleting its clauses); not needed for completeness of DPLL` |
| 141 | `08380845` | `Rule` | `Tree-Like versus DAG Resolution` | `a DPLL run on an unsatisfiable CNF is a tree-like resolution refutation and conversely; tree-like resolution is exponentially weaker than DAG resolution (Ben-Sasson, Impagliazzo, Wigderson)` |
| 142 | `fe768dd5` | `Rule` | `Regular Resolution` | `no variable is resolved twice on any root-to-leaf path; it is exponentially separated from general resolution (Alekhnovich, Johannsen, Pitassi, Urquhart)` |
| 143 | `cf2ec02b` | `Rule` | `Pigeonhole Formula PHP` | `n+1 pigeons in n holes has variables p_(i,j), n+1 clauses (each pigeon somewhere) and n*C(n+1,2) conflict clauses, n(n+1) variables, unsatisfiable (clause count formula and unsatisfiability machine-checked for n=1..4)` |
| 144 | `cda1efb8` | `Rule` | `Haken Pigeonhole Bound` | `every resolution refutation of PHP with n+1 pigeons and n holes has size 2**(Omega(n)) (Haken 1985)` |
| 145 | `02765e19` | `Rule` | `Tseitin Formulas on Expanders` | `parity formulas on a bounded-degree expander with odd total charge need resolution size 2**(Omega(n)) (Urquhart 1987), while they have polynomial proofs over GF(2) (Gaussian elimination)` |
| 146 | `d3962837` | `Rule` | `Random k-CNF Resolution Bound` | `a random k-CNF (k>=3) with m = Delta*n clauses and Delta a large enough constant is unsatisfiable with high probability and needs resolution size 2**(Omega(n)) (Chvatal-Szemeredi 1988)` |
| 147 | `7643f78d` | `Rule` | `Ben-Sasson-Wigderson Width-Size` | `if F on n variables has initial width w_F and minimum refutation width w then every resolution refutation has size S >= exp(Omega((w - w_F)**2 / n)); tree-like refutations satisfy S >= 2**(w - w_F)` |
| 148 | `ed9952c4` | `Rule` | `Resolution Width and Space` | `refutation width is at most the clause space (Atserias-Dalmau); space lower bounds follow from width lower bounds for PHP and Tseitin` |
| 149 | `ab16ac06` | `Rule` | `CDCL Simulates Resolution` | `CDCL with non-deterministic decisions and restarts polynomially simulates general resolution (Pipatsrisawat-Darwiche 2011, Atserias-Fichte-Thurley 2011); deterministic heuristics are only known to simulate with specific assumptions` |
| 150 | `d8030cc0` | `Rule` | `Cutting Planes` | `integer-linear proofs from constraints sum a_i x_i >= b with division and addition; PHP has polynomial-size cutting planes proofs, exponential lower bounds are known for monotone-interpolation formulas (Pudlak 1997)` |
| 151 | `39f18562` | `Rule` | `Frege Systems` | `Hilbert-style systems with finite complete sound rule sets; PHP has polynomial-size Frege proofs (Buss 1987); no superpolynomial lower bound for general Frege is known` |
| 152 | `d09c6a39` | `Rule` | `Bounded-Depth Frege` | `PHP needs exponential size for constant-depth Frege (Ajtai 1988; Pitassi-Beame-Impagliazzo and Krajicek-Pudlak-Woods exponential bound)` |
| 153 | `c81f3617` | `Rule` | `Extended Frege` | `Frege plus the extension rule p <-> A with fresh p; p-simulates all known standard propositional proof systems, lower bounds are open` |
| 154 | `e1eac7e6` | `Rule` | `Nullstellensatz and Polynomial Calculus` | `clauses are encoded as polynomials and refuted by ideal membership; PHP needs polynomial calculus degree Omega(n) over every field (Razborov 1998), hence exponential size by the size-degree relation of Impagliazzo-Pudlak-Sgall` |
| 155 | `0a1c5c3c` | `Rule` | `Cook-Reckhow Simulation Order` | `Extended Frege p-simulates Frege which p-simulates cutting planes with small coefficients, which p-simulates resolution and tree-like systems; truth tables are exponential in all of them` |
| 156 | `19944d9d` | `Rule` | `Tableau Method Propositional` | `signed formulas, alpha rules (T and, F or, F implies, T not, F not) and beta rules (F and, T or, T implies) build a binary tree; a branch closes on T p and F p; a formula is valid iff the tableau of F A closes, the method is a cut-free sequent calculus in tree form` |
| 157 | `6e9ed8d8` | `Rule` | `Hintikka Set` | `a saturated, non-contradictory set of signed formulas is satisfiable; every open complete branch yields a countermodel (basis of the tableau completeness proof)` |
| 158 | `2e34220b` | `Rule` | `Resolution Search Space` | `saturation by resolution is exponential in the number of variables (at most 3**n distinct clauses), DPLL on n variables has at most 2**n leaves` |


### Part P02 — FIRST-ORDER LOGIC: SYNTAX, SEMANTICS, THEORY AND DECIDABILITY  (leaves 159..283)


#### P02.C01 First-Order Syntax and Semantics  (leaves 159..171, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 159 | `b79bcb3d` | `Rule` | `Signature and Terms` | `a signature lists constant, function (with arity) and relation (with arity) symbols; terms are variables, constants and f(t_1,...,t_n); atomic formulas are R(t_1,...,t_n) and t_1 = t_2` |
| 160 | `98411ce4` | `Rule` | `Formulas and Binding` | `formulas close atoms under not, and, or, implies, iff, forall x, exists x; an occurrence of x is bound by the nearest enclosing quantifier on x, otherwise free; a sentence has no free variables` |
| 161 | `a32d179e` | `Rule` | `Capture-Avoiding Substitution` | `A[x := t] replaces free x by t after renaming bound variables of A that occur in t; alpha-equivalent formulas (bound renaming) are logically equivalent` |
| 162 | `3b2a3e66` | `Rule` | `Structure` | `M = (D, interpretations) with a non-empty domain D (the non-empty-domain convention makes forall x P implies exists x P valid; it fails over an empty domain)` |
| 163 | `af7c04b1` | `Rule` | `Tarski Satisfaction` | `M, s \|= forall x A iff M, s[x := d] \|= A for all d in D; exists x A iff for some d; relations and functions interpreted directly; equality interpreted as identity` |
| 164 | `2d7ed3eb` | `Rule` | `Satisfiability and Validity` | `a sentence is valid iff true in every structure, satisfiable iff true in some; Gamma \|= A as in the propositional case; A is valid iff not A is unsatisfiable` |
| 165 | `87fb2aa6` | `Rule` | `Elementary Equivalence and Isomorphism` | `isomorphic structures are elementarily equivalent (satisfy the same sentences); the converse holds for finite structures only (Th(M) determines finite M up to isomorphism)` |
| 166 | `4421dc16` | `Rule` | `Theory and Model Class` | `Th(M) is the set of sentences true in M, a theory is a deductively closed set of sentences, Mod(T) its models; T is complete if T \|- A or T \|- not A for every sentence A` |
| 167 | `fd028ea6` | `Rule` | `Many-Sorted Logic` | `domains split into sorts, each symbol has a sorted type; reducible to one-sorted logic with unary sort predicates, preserving completeness and compactness` |
| 168 | `9eb76a28` | `Rule` | `Equality Axioms` | `reflexivity, substitutivity for functions and relations (Leibniz); in logic without equality an equivalence-relation congruence quotient yields a normal model` |
| 169 | `add1dd8a` | `Rule` | `Skolem Function` | `eliminate exists y by a fresh function symbol of the universally quantified variables to its left; the Skolemised formula is equisatisfiable (not equivalent) and needs the axiom of choice for infinite domains in general` |
| 170 | `244dbe4f` | `Rule` | `Expansion by Definitions` | `adding a defined symbol with a defining sentence is conservative (every sentence of the old language provable afterwards was provable before)` |
| 171 | `42cb67e5` | `Rule` | `Trakhtenbrot Theorem` | `the set of first-order sentences having a finite model is recursively enumerable but not decidable, so finite validity is not recursively enumerable and no completeness theorem holds for finite structures` |


#### P02.C02 Quantifier Laws Table  (leaves 172..193, 22 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Valid equivalences and implications (machine-checked on domains of size at most 3)** | |
| 172 | `b3edfaad` | `Row` | `Negation of forall` | `not forall x A equiv exists x not A` |
| 173 | `e67ef1eb` | `Row` | `Negation of exists` | `not exists x A equiv forall x not A` |
| 174 | `95c9669c` | `Row` | `forall distributes over and` | `forall x (A and B) equiv (forall x A) and (forall x B)` |
| 175 | `efd9dd64` | `Row` | `exists distributes over or` | `exists x (A or B) equiv (exists x A) or (exists x B)` |
| 176 | `62b40bf2` | `Row` | `forall over or (one side)` | `forall x (A or B) implies (forall x A) or exists x B; if x is not free in A then forall x (A or B) equiv A or forall x B` |
| 177 | `e9d1b58a` | `Row` | `exists over and (one side)` | `exists x (A and B) equiv A and exists x B if x not free in A; in general exists x (A and B) implies (exists x A) and (exists x B)` |
| 178 | `14c97946` | `Row` | `forall over implies` | `forall x (A implies B) equiv A implies forall x B if x not free in A` |
| 179 | `2d475864` | `Row` | `exists over implies` | `exists x (A implies B) equiv A implies exists x B if x not free in A (needs non-empty domain)` |
| 180 | `4eecf62f` | `Row` | `Antecedent quantifier flip` | `forall x (A implies B) equiv (exists x A) implies B if x not free in B; exists x (A implies B) equiv (forall x A) implies B if x not free in B` |
| 181 | `20e15ec6` | `Row` | `Monotonicity of forall` | `forall x (A implies B) implies (forall x A implies forall x B)` |
| 182 | `83168dec` | `Row` | `Monotonicity of exists` | `forall x (A implies B) implies (exists x A implies exists x B)` |
| 183 | `d307005b` | `Row` | `Union of universals` | `(forall x A) or (forall x B) implies forall x (A or B)` |
| 184 | `14f7c7ea` | `Row` | `Instantiation` | `forall x A implies A[x := t]; A[x := t] implies exists x A (t substitutable)` |
| 185 | `ee8e8ebc` | `Row` | `Non-empty domain` | `forall x A implies exists x A` |
| 186 | `fab27e32` | `Row` | `Quantifier swap` | `exists x forall y R(x,y) implies forall y exists x R(x,y) (valid); the converse is invalid (2-element counterexample R = identity)` |
| 187 | `3ce4d4bf` | `Row` | `Same-kind swap` | `forall x forall y A equiv forall y forall x A; exists x exists y A equiv exists y exists x A` |
| 188 | `1f989bef` | `Row` | `Drinker paradox` | `exists x (P(x) implies forall y P(y)) (valid in every non-empty domain)` |
| 189 | `483cd3d4` | `Row` | `Vacuous quantification` | `forall x A equiv A and exists x A equiv A when x is not free in A (non-empty domain)` |
| | | | **Invalid converses (counterexamples found by search on 2 elements)** | |
| 190 | `97cc1cc9` | `Row` | `exists over and converse` | `(exists x A) and (exists x B) does not imply exists x (A and B)` |
| 191 | `dac97ed1` | `Row` | `forall over or converse` | `forall x (A or B) does not imply (forall x A) or (forall x B)` |
| 192 | `55590599` | `Row` | `forall implies converse` | `(forall x A implies forall x B) does not imply forall x (A implies B)` |
| 193 | `121fd074` | `Row` | `Infinite-only sentences` | `forall x exists y R(x,y) and irreflexive R and transitive R has no finite model (checked: none on 1 to 4 elements) but has an infinite one (the order < on N)` |


#### P02.C03 Normal Forms and Herbrand Theory  (leaves 194..201, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 194 | `024a9bac` | `Rule` | `Prenex Normal Form` | `every formula is equivalent to Q_1 x_1 ... Q_n x_n M with M quantifier-free (rename bound variables apart, eliminate implies and iff, pull quantifiers out with the laws above); the prefix is not unique and its alternation depth depends on the order of extraction` |
| 195 | `955d3c27` | `Rule` | `Skolem Normal Form` | `from prenex form eliminate each exists by a Skolem function of the preceding universals; A is satisfiable iff its universal Skolem form A_s is satisfiable, and A_s \|= A but not conversely (equisatisfiable, not equivalent)` |
| 196 | `ba83edf6` | `Rule` | `Herbrand Universe and Base` | `the Herbrand universe is the set of ground terms (with one constant added if none exists); the Herbrand base is the set of ground atoms; a Herbrand interpretation assigns truth values to the base` |
| 197 | `b4ff383f` | `Rule` | `Herbrand Theorem` | `a universal sentence (Skolem form) is unsatisfiable iff some finite set of ground instances of its matrix is propositionally unsatisfiable (via compactness; basis of resolution and of the Gilmore, Davis-Putnam, tableau methods)` |
| 198 | `23649a66` | `Rule` | `Herbrand Expansion Complexity` | `the shortest unsatisfiable set of ground instances can be non-elementary larger than the original proof size (cut elimination cost)` |
| 199 | `8222bfea` | `Rule` | `Isomorphism Counting Remark` | `a first-order theory in a finite signature has only finitely many models of each finite size up to isomorphism, and a complete theory with an infinite model has models of all infinite sizes by upward Lowenheim-Skolem` |
| 200 | `b838f7bb` | `Rule` | `Herbrand's Theorem for Exists Formulas` | `a prenex sentence exists x_1...x_n A (A quantifier-free) is valid iff a finite disjunction of its ground instances is a propositional tautology (dual form; Herbrand 1930)` |
| 201 | `81c8e573` | `Rule` | `Gentzen Midsequent Theorem` | `a provable prenex sentence has a cut-free LK proof with a propositional midsequent separating propositional rules from quantifier rules` |


#### P02.C04 Unification and First-Order Resolution  (leaves 202..214, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 202 | `e41b0cfb` | `Rule` | `Unifier and MGU` | `a unifier of terms s, t is a substitution sigma with s sigma = t sigma; a most general unifier (mgu) exists iff a unifier exists and is unique up to variable renaming (Robinson 1965)` |
| 203 | `4516fa37` | `Rule` | `Robinson Unification Algorithm` | `decompose f(s_1..)=f(t_1..), clash on distinct function symbols fails, eliminate variable x = t if x not in t (occurs check), else fail; correct but exponential in the worst case on tree representation` |
| 204 | `dc8d39e6` | `Rule` | `Unification Complexity` | `linear-time unification exists (Paterson-Wegman 1978, Martelli-Montanari near-linear) on DAG representation; the fully expanded mgu of x_(i+1) = f(x_i, x_i), i<n has 2**(n+1)-1 nodes while the shared representation has n bindings (machine-checked n=10)` |
| 205 | `1ec31510` | `Rule` | `Occurs Check` | `x = f(x) has no finite unifier; Prolog systems omit the check by default and can build cyclic terms (unsound unless sound-unification is enabled)` |
| 206 | `7d673d51` | `Rule` | `Unification Examples` | `f(x, g(y)) = f(h(z), w) has mgu {x := h(z), w := g(y)}; f(x, x) = f(a, b) fails (clash a, b) (both checked)` |
| 207 | `a73e8b66` | `Rule` | `First-Order Resolution` | `from clauses (A or L) and (B or not L') with sigma = mgu(L, L') derive (A or B) sigma, after renaming apart; with factoring it is sound and refutation-complete (Robinson)` |
| 208 | `056f8d13` | `Rule` | `Factoring Necessity` | `factoring (unifying two literals of one clause) is needed for completeness: {P(x) or P(y), not P(u) or not P(v)} cannot be refuted by binary resolution alone since every resolvent has two literals` |
| 209 | `8b4bc9e7` | `Rule` | `Resolution Refinements` | `ordered resolution (literals maximal in an order), hyper-resolution, semantic resolution, SLD resolution (Horn clauses, complete for definite programs) and set-of-support are complete restrictions; linear resolution is complete for first-order logic; paramodulation handles equality` |
| 210 | `cdcd1517` | `Rule` | `Superposition Calculus` | `ordered paramodulation with term orderings (KBO, LPO) is refutation-complete for first-order logic with equality (Bachmair-Ganzinger); basis of E and Vampire provers` |
| 211 | `98b2e430` | `Rule` | `Lifting Lemma` | `any ground resolution step lifts to a first-order step with an mgu (key lemma in completeness of first-order resolution via Herbrand)` |
| 212 | `4eb58e6e` | `Rule` | `Knuth-Bendix Completion` | `orient equations by a reduction ordering into rewrite rules and add critical pairs until confluent; terminates only for some equational theories (word problem for finitely presented groups is undecidable in general)` |
| 213 | `db314e22` | `Rule` | `Church-Rosser and Confluence` | `a rewriting system is confluent iff locally confluent when terminating (Newman's lemma)` |
| 214 | `4311f8aa` | `Rule` | `Horn Clause Logic Programming` | `SLD resolution over definite Horn clauses computes the least Herbrand model; satisfiability of Horn clauses with function symbols is undecidable (Turing complete); function-free Datalog is EXPTIME-complete in combined and P-complete in data complexity` |


#### P02.C05 Completeness and Model-Theoretic Theorems  (leaves 215..234, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 215 | `13dcec14` | `Rule` | `Godel Completeness Theorem` | `Gamma \|- A iff Gamma \|= A for first-order logic (Godel 1929, Henkin 1949 proof by constant witnesses and maximal consistent extensions)` |
| 216 | `b7d8878c` | `Rule` | `Compactness Theorem FOL` | `a set of first-order sentences has a model iff every finite subset has a model (consequence of completeness or of Los' ultraproduct theorem)` |
| 217 | `05a32ab3` | `Rule` | `Downward Lowenheim-Skolem` | `a satisfiable theory in a countable language has a countable model; generally a structure of size kappa has an elementary substructure of every infinite size lambda with card(L) <= lambda <= kappa` |
| 218 | `04232142` | `Rule` | `Upward Lowenheim-Skolem` | `a theory with an infinite model has models of every infinite cardinality kappa >= card(L) (via compactness with kappa new constants)` |
| 219 | `5995f913` | `Rule` | `Skolem Paradox` | `ZFC if consistent has a countable model although it proves the existence of uncountable sets (uncountable inside the model, not externally)` |
| 220 | `99e20fdd` | `Rule` | `Lindstrom Theorem` | `first-order logic is the strongest abstract logic with the compactness theorem and the downward Lowenheim-Skolem property (for countable signatures)` |
| 221 | `cd6e6a41` | `Rule` | `Tarski-Vaught Test` | `a substructure N of M is elementary iff every formula with parameters from N that has a witness in M has a witness in N` |
| 222 | `03f8c0b4` | `Rule` | `Los Ultraproduct Theorem` | `an ultraproduct product M_i / U satisfies A iff {i : M_i \|= A} is in U; gives compactness and non-standard models` |
| 223 | `37d0aff4` | `Rule` | `Non-Standard Models` | `any theory with arbitrarily large finite models has an infinite model; every countable non-standard model of PA has order type N + Z*Q (a copy of Z for each rational)` |
| 224 | `d601c193` | `Rule` | `Categoricity Theorems` | `Los-Vaught test (a theory with no finite models, categorical in some infinite cardinal kappa >= card(L), is complete) and Morley's theorem (countable language: categorical in one uncountable cardinal implies categorical in all)` |
| 225 | `6641c9a2` | `Rule` | `Example Categorical Theories` | `dense linear orders without endpoints (aleph_0-categorical, Cantor), algebraically closed fields of fixed characteristic (categorical in every uncountable cardinal, Steinitz), vector spaces over a fixed field, the pure theory of an infinite set (categorical in all infinite cardinals)` |
| 226 | `cf2aeb86` | `Rule` | `Quantifier Elimination` | `theories with QE include dense linear orders, algebraically closed fields, real closed fields (Tarski-Seidenberg), Presburger arithmetic in the language with divisibility predicates and constants, and the theory of infinite sets` |
| 227 | `38619654` | `Rule` | `Interpolation First-Order` | `Craig interpolation holds for first-order logic (interpolant in the common non-logical symbols); Beth definability and Robinson consistency follow` |
| 228 | `0cc4f4e5` | `Rule` | `Ehrenfeucht-Fraisse Games` | `the duplicator wins the n-round game on A, B iff A and B satisfy the same sentences of quantifier rank at most n; used to show parity, connectivity and graph evenness are not first-order definable on finite structures` |
| 229 | `bd4637f5` | `Rule` | `Locality Theorems` | `Hanf and Gaifman locality bound first-order definability by neighbourhoods of bounded radius, so reachability and connectivity are not first-order definable on finite graphs` |
| 230 | `14ed521a` | `Rule` | `Finite Model Property` | `a theory has the FMP if every satisfiable sentence has a finite model; fails for first-order logic (an axiom of infinity has only infinite models) and holds for monadic first-order logic, Bernays-Schonfinkel-Ramsey, and modal K` |
| 231 | `b0a8db45` | `Rule` | `Cantor Back-and-Forth Theorem` | `countable dense linear orders without endpoints are pairwise isomorphic (back-and-forth) and the theory is complete and decidable` |
| 232 | `ce5a9872` | `Rule` | `Beth Definability Theorem` | `a relation implicitly defined in a theory is explicitly definable by a formula (from Craig interpolation)` |
| 233 | `597da0dd` | `Rule` | `Robinson Joint Consistency` | `if T is a complete theory in L_1 intersect L_2, T_1 contains T and is consistent in L_1, T_2 contains T and is consistent in L_2, then T_1 union T_2 is consistent` |
| 234 | `7693606c` | `Rule` | `Non-Axiomatisable Classes` | `by compactness the classes of finite groups, of connected graphs, of well-orders and of torsion groups are not first-order axiomatisable, while the classes of infinite fields and of fields of characteristic zero are` |


#### P02.C06 Incompleteness, Undecidability and Decidable Fragments  (leaves 235..258, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 235 | `3df2e9f9` | `Rule` | `Church-Turing Undecidability of Validity` | `first-order validity is recursively enumerable (completeness plus proof enumeration) but not decidable (Church 1936, Turing 1936); it is Sigma_1-complete` |
| 236 | `ce99f2f1` | `Rule` | `Godel First Incompleteness` | `every consistent, effectively axiomatised theory that interprets Robinson arithmetic Q has a true but unprovable sentence (Godel with omega-consistency; Rosser with simple consistency)` |
| 237 | `b0843cef` | `Rule` | `Godel Second Incompleteness` | `such a theory T (satisfying Hilbert-Bernays-Lob derivability conditions) cannot prove Con(T)` |
| 238 | `d3cb47a8` | `Rule` | `Hilbert-Bernays-Lob Derivability Conditions` | `(D1) T \|- A implies T \|- Prov_T(A); (D2) T \|- Prov(A implies B) implies (Prov(A) implies Prov(B)); (D3) T \|- Prov(A) implies Prov(Prov(A))` |
| 239 | `d5c14b16` | `Rule` | `Lob Theorem` | `if T \|- Prov_T(A) implies A then T \|- A (modal form: box(box p implies p) implies box p, the axiom of GL)` |
| 240 | `e9b4f904` | `Rule` | `Tarski Undefinability` | `truth in the standard model of arithmetic is not definable by an arithmetic formula; arithmetic truth is not even in the arithmetical hierarchy` |
| 241 | `4c8097c4` | `Rule` | `Robinson Arithmetic Q` | `seven axioms (successor injective, zero not a successor, every non-zero is a successor, recursive definitions of + and *) with no induction; finitely axiomatised, essentially undecidable` |
| 242 | `f34caf4e` | `Rule` | `Peano Arithmetic` | `Q plus the induction schema for all first-order formulas; second-order PA with the full induction axiom is categorical (Dedekind) but has no complete proof calculus` |
| 243 | `907fad9e` | `Rule` | `Gentzen Consistency Proof` | `PA is consistent by transfinite induction up to epsilon_0 (quantifier-free induction below epsilon_0 within primitive recursive arithmetic); the proof-theoretic ordinal of PA is epsilon_0` |
| 244 | `3ba73bef` | `Rule` | `Goodstein Theorem` | `every Goodstein sequence reaches 0 (provable in ZFC); it is not provable in PA (Kirby-Paris 1982); G(3) = 3, 3, 3, 2, 1, 0 and G(4) starts 4, 26, 41, 60, 83, 109, ... (computed)` |
| 245 | `42ae3a1f` | `Rule` | `Paris-Harrington Principle` | `a finite Ramsey statement true in the standard model but unprovable in PA (Paris-Harrington 1977); Kruskal's tree theorem and Friedman's finite forms are unprovable in stronger systems` |
| 246 | `3b417ac3` | `Rule` | `Ackermann Function` | `A(0,n) = n+1, A(m+1,0) = A(m,1), A(m+1,n+1) = A(m, A(m+1,n)); computable and total but not primitive recursive; A(1,n) = n+2, A(2,n) = 2n+3, A(3,n) = 2**(n+3)-3 (A(3,0..3) = 5, 13, 29, 61 and A(4,0) = 13 checked)` |
| 247 | `e262b38b` | `Rule` | `Rice and Halting Links` | `the set of Godel numbers of provable sentences of a consistent theory is r.e. and creative; Rice's theorem for programs is in the automata and computability catalog` |
| 248 | `3b14caed` | `Rule` | `Decidable Prefix and Fragment Classes` | `the Bernays-Schonfinkel-Ramsey class exists* forall* (NEXPTIME-complete, with equality), the Ackermann class exists* forall exists* (relational, with equality), the Godel class exists* forall**2 exists* without equality (Godel, Kalmar, Schutte), the monadic class (Lowenheim 1915, NEXPTIME-complete), the two-variable fragment FO2 (Mortimer 1975, NEXPTIME-complete by Gradel-Kolaitis-Vardi)` |
| 249 | `db7562f0` | `Rule` | `Undecidable Fragments` | `the prefix classes forall exists forall (Kahr-Moore-Wang) and forall**3 exists (Suranyi), the Godel class exists* forall**2 exists* with equality (Goldfarb 1984), FO3, theories of groups and rings, the word problem for finitely presented groups (Novikov-Boone), PA and ZFC` |
| 250 | `654d5b58` | `Rule` | `Two-Variable Logic Extensions` | `C2 (counting quantifiers, two variables) is decidable and NEXPTIME-complete (Pratt-Hartmann); FO2 with two equivalence relations is decidable in 2NEXPTIME, with three undecidable` |
| 251 | `acef9934` | `Rule` | `Guarded Fragments` | `the guarded fragment GF (quantifiers guarded by atoms) is 2EXPTIME-complete and has finite model property; with bounded arity or width it is EXPTIME-complete; the guarded negation fragment and the loosely guarded fragment extend it, modal logic embeds as the guarded two-variable fragment` |
| 252 | `43018dba` | `Rule` | `Monadic Second-Order Over Words and Trees` | `MSO over finite and infinite words equals regular languages (Buchi-Elgot-Trakhtenbrot, Buchi); MSO over the infinite binary tree is decidable (Rabin 1969) with non-elementary complexity` |
| 253 | `313b88f1` | `Rule` | `Courcelle Theorem` | `every MSO2 property is decidable in time f(treewidth, formula) * n on graphs given with a tree decomposition (f is a tower of exponentials in the formula size in general); MSO1 on bounded clique-width` |
| 254 | `310e9432` | `Rule` | `Fagin Theorem` | `existential second-order logic captures NP on finite structures; full second-order logic captures the polynomial hierarchy (Stockmeyer)` |
| 255 | `ed85cd94` | `Rule` | `Immerman-Vardi Theorem` | `on ordered finite structures FO plus least fixed point equals P, FO plus transitive closure equals NL, FO plus deterministic transitive closure equals L, FO equals uniform AC0, FO plus majority quantifiers equals uniform TC0` |
| 256 | `0889872c` | `Rule` | `Descriptive Complexity Open Problem` | `no logic is known that captures P on all finite (unordered) structures; it is the Gurevich conjecture that none exists` |
| 257 | `aaed6f5b` | `Rule` | `0-1 Law` | `for first-order sentences the proportion of labelled graphs on n vertices satisfying A tends to 0 or 1 (Glebskii-Kogan-Liogon'kii-Talanov, Fagin), the limit theory is the theory of the Rado graph (extension axioms)` |
| 258 | `97bfe887` | `Rule` | `Rado Graph` | `the unique countable graph satisfying all extension axioms; it is aleph_0-categorical, universal for countable graphs, homogeneous and has a quantifier-eliminating complete theory` |


#### P02.C07 Classical Theories and Decision Complexity Table  (leaves 259..283, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Decidable theories with quantifier elimination** | |
| 259 | `31d59e13` | `Row` | `Pure equality (infinite sets)` | `complete, decidable; models differ only by size` |
| 260 | `7c6f7ae9` | `Row` | `Dense linear order without endpoints (Q,<)` | `QE, complete, decidable; aleph_0-categorical (Cantor)` |
| 261 | `d1c42658` | `Row` | `Presburger arithmetic (N,+,<)` | `decidable (Presburger 1929); decision needs time 2**(2**(c*n)) at least (Fischer-Rabin) and at most 2**(2**(2**(p*n))) (Oppen); alternating-exponential completeness (Berman)` |
| 262 | `499f68c3` | `Row` | `Existential Presburger / integer linear programming` | `NP-complete (Borosh-Treybig bounds on solution size, Scarpellini)` |
| 263 | `3e2c7d99` | `Row` | `Skolem arithmetic (N,*)` | `decidable (Skolem 1930), non-elementary` |
| 264 | `cacd8944` | `Row` | `Real closed fields (R,+,*,<)` | `decidable with QE (Tarski 1948, Seidenberg); CAD (Collins) is doubly exponential in the number of variables; existential fragment is in PSPACE (Canny)` |
| 265 | `ae9a88c9` | `Row` | `Real addition (R,+,<)` | `QE by Fourier-Motzkin; linear programming feasibility is in P (ellipsoid, interior-point); QF_LRA with Booleans is NP-complete` |
| 266 | `4a1eeec9` | `Row` | `Algebraically closed fields ACF_p` | `QE and decidable (Tarski, Chevalley); complete for each characteristic; categorical in all uncountable cardinalities` |
| 267 | `8f286137` | `Row` | `Theory of finite fields` | `decidable (Ax 1968); pseudo-finite fields` |
| 268 | `7eda0e99` | `Row` | `Abelian groups` | `decidable (Szmielew 1955); groups in general undecidable` |
| 269 | `3497a7fe` | `Row` | `Boolean algebras` | `decidable (Tarski 1949), complexity at least alternating exponential; atomless Boolean algebra is complete` |
| 270 | `88703c8f` | `Row` | `Linear arithmetic over Z with divisibility` | `QE (Cooper 1972), triply exponential upper bound` |
| 271 | `05d794e9` | `Row` | `Theory of trees and lists with constructors` | `decidable (Malcev, Oppen): equality of constructor terms` |
| 272 | `0e5e89af` | `Row` | `Theory of arrays (property fragment)` | `decidable (Bradley-Manna-Sipma) for universally quantified guarded index formulas` |
| | | | **Undecidable theories** | |
| 273 | `b23b19bf` | `Row` | `Th(N,+,*)` | `undecidable and not arithmetically definable; essentially undecidable already for Q` |
| 274 | `5757ff1b` | `Row` | `Th(Z,+,*)` | `undecidable (reduces to N by Lagrange four squares)` |
| 275 | `53016d38` | `Row` | `Th(Q,+,*)` | `undecidable (Julia Robinson 1949; Z defined in Q)` |
| 276 | `10eaa8cb` | `Row` | `Existential Th(Z,+,*)` | `Diophantine equations undecidable (Matiyasevich-Davis-Putnam-Robinson, 1970), already for 9 unknowns` |
| 277 | `5fe8135a` | `Row` | `Hilbert's tenth problem over Q` | `open (rational Diophantine solvability)` |
| 278 | `dfddadf5` | `Row` | `Th(C,+,*) and Th(R,+,*)` | `decidable (ACF_0 and RCF); contrasts with Z and Q` |
| 279 | `e6f6ac36` | `Row` | `Th(R,+,*,exp)` | `decidable if Schanuel's conjecture holds (Macintyre-Wilkie), unconditionally unknown` |
| 280 | `d984a5dd` | `Row` | `Th(R,+,*,sin)` | `undecidable since sin on all of R defines Z; restricted analytic functions give o-minimal expansions (Gabrielov)` |
| 281 | `ab6c4cbf` | `Row` | `Group theory, ring theory, lattice theory` | `undecidable (Tarski, Rabin)` |
| 282 | `93cfc40e` | `Row` | `ZFC, ZF` | `essentially undecidable (if consistent)` |
| 283 | `aa7c0353` | `Row` | `Free groups` | `the first-order theory is decidable (Sela and Kharlampovich-Myasnikov, solution of Tarski's problem: all nonabelian free groups are elementarily equivalent)` |


### Part P03 — NATURAL DEDUCTION, SEQUENT CALCULI AND CONSTRUCTIVE LOGIC  (leaves 284..334)


#### P03.C01 Natural Deduction Rules  (leaves 284..303, 20 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Propositional rules (Gentzen NJ; brackets mean discharged assumptions)** | |
| 284 | `468cf275` | `Row` | `and-introduction` | `from A and B infer A and B` |
| 285 | `f1b0e3f6` | `Row` | `and-elimination` | `from A and B infer A; from A and B infer B` |
| 286 | `79c5c509` | `Row` | `implies-introduction` | `from a derivation of B with the assumption [A] infer A implies B and discharge A` |
| 287 | `a7a66dca` | `Row` | `implies-elimination` | `modus ponens: from A implies B and A infer B` |
| 288 | `75c66207` | `Row` | `or-introduction` | `from A infer A or B; from B infer A or B` |
| 289 | `d1f586d0` | `Row` | `or-elimination` | `from A or B, a derivation of C from [A], and a derivation of C from [B], infer C and discharge A and B` |
| 290 | `d01ca719` | `Row` | `not-introduction` | `from a derivation of false from [A] infer not A (not A defined as A implies false)` |
| 291 | `ead9f8c4` | `Row` | `false-elimination` | `from false infer any A (ex falso quodlibet; present in NJ, absent in minimal logic)` |
| 292 | `0fca3ceb` | `Row` | `classical rule NK` | `reductio ad absurdum: from false derived from [not A] infer A (adds DNE, LEM, Peirce)` |
| 293 | `61d18d37` | `Row` | `iff rules` | `introduction from A implies B and B implies A; elimination to either implication` |
| | | | **Quantifier rules** | |
| 294 | `d9611fe6` | `Row` | `forall-introduction` | `from A(y) with y not free in any open assumption infer forall x A(x) (eigenvariable condition)` |
| 295 | `fee96bbb` | `Row` | `forall-elimination` | `from forall x A(x) infer A(t)` |
| 296 | `22eff5fc` | `Row` | `exists-introduction` | `from A(t) infer exists x A(x)` |
| 297 | `f11349b9` | `Row` | `exists-elimination` | `from exists x A(x) and a derivation of C from [A(y)] with y not free in C or other open assumptions infer C` |
| 298 | `e42e997c` | `Row` | `equality rules` | `reflexivity t = t, and substitution of equals: from s = t and A(s) infer A(t)` |
| | | | **Metatheory** | |
| 299 | `9b0ea6b8` | `Row` | `Normalization (Prawitz)` | `every derivation in NJ reduces to a normal form (no introduction immediately followed by its elimination); normal derivations have the subformula property` |
| 300 | `3e6c31ff` | `Row` | `Strong normalization` | `every reduction sequence terminates (Prawitz for NJ, equal to strong normalization of simply typed lambda calculus by Curry-Howard)` |
| 301 | `730b3ba1` | `Row` | `Harmony` | `introduction and elimination rules of a connective are in harmony iff the detour reduction exists (Dummett, Prawitz); tonk violates it` |
| 302 | `22e46152` | `Row` | `Disjunction property` | `in intuitionistic logic if \|- A or B then \|- A or \|- B; with existence property if \|- exists x A(x) then \|- A(t) for some term t (closed case)` |
| 303 | `ea88e33f` | `Row` | `Natural deduction versus Hilbert` | `every Hilbert proof translates to ND and conversely (deduction theorem); ND proofs are shorter in the worst case only polynomially` |


#### P03.C02 Sequent Calculi  (leaves 304..319, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 304 | `14775b68` | `Rule` | `Sequent` | `an expression Gamma => Delta with finite multisets (or sets) of formulas, read as the conjunction of Gamma implies the disjunction of Delta; Gamma => A with a single succedent formula is the intuitionistic form` |
| 305 | `06583234` | `Rule` | `LK Axioms and Structural Rules` | `axiom A => A; weakening, contraction, exchange on both sides; cut: from Gamma => Delta, A and A, Gamma' => Delta' infer Gamma, Gamma' => Delta, Delta'` |
| 306 | `33251042` | `Rule` | `LK Logical Rules` | `and-left: from A, B, Gamma => Delta infer A and B, Gamma => Delta; and-right: from Gamma => Delta, A and Gamma => Delta, B infer Gamma => Delta, A and B; or is dual; implies-left: from Gamma => Delta, A and B, Gamma => Delta infer A implies B, Gamma => Delta; implies-right: from A, Gamma => Delta, B infer Gamma => Delta, A implies B; negation moves a formula across the arrow` |
| 307 | `b99058d7` | `Rule` | `LK Quantifier Rules` | `forall-left instantiates with any term, forall-right requires a fresh eigenvariable not free in the conclusion; exists-left needs the eigenvariable, exists-right instantiates by any term` |
| 308 | `5ee23c33` | `Rule` | `LJ` | `sequent calculus LK restricted to at most one formula on the right of the arrow; yields intuitionistic logic; weakening and contraction on the right are removed` |
| 309 | `0d84cc40` | `Rule` | `Cut Elimination Hauptsatz` | `every LK proof can be transformed into a cut-free proof of the same sequent (Gentzen 1934); cut-free proofs have the subformula property` |
| 310 | `df1be7fd` | `Rule` | `Cut Elimination Cost` | `eliminating cuts can increase proof size non-elementarily (tower of exponentials of height proportional to the cut rank; Statman, Orevkov lower bounds)` |
| 311 | `61ee472e` | `Rule` | `Subformula Property Consequences` | `cut-free provability gives consistency of the calculus (the empty sequent is not derivable), decidability for propositional logic, Herbrand's theorem and interpolation (Maehara's method)` |
| 312 | `2bab8239` | `Rule` | `Proof Search Termination` | `backward proof search with the invertible propositional LK rules terminates because each rule removes a connective, and decides validity (a formula is valid iff every branch ends in an axiom); the branching tree has at most 2**size leaves; the prover was machine-checked against truth tables on 3000 random formulas over 3 atoms` |
| 313 | `eb67c864` | `Rule` | `Contraction-Free Systems G3` | `the systems G3c, G3i have admissible weakening and contraction, all rules invertible (G3c) and terminating proof search; Dyckhoff's LJT is a terminating calculus for intuitionistic propositional logic` |
| 314 | `d22e99ca` | `Rule` | `Maehara Interpolation` | `Craig interpolation is read off a cut-free LK proof of A => B by induction on the proof, giving the interpolant in the common vocabulary` |
| 315 | `e7291b72` | `Rule` | `Gentzen Systems Equivalence` | `LK proves exactly the formulas provable in NK and in Hilbert systems; the cut-free fragment is the analytic part` |
| 316 | `76e973e5` | `Rule` | `Sequent Calculus for Modal K and S4` | `box-right for K: from Gamma => A infer box Gamma => box A; for S4: from box Gamma => A infer box Gamma => box A; both with cut elimination; S5 has no ordinary cut-free single-sequent calculus with the subformula property (hypersequents or labels are used)` |
| 317 | `bedb6aa0` | `Rule` | `Hypersequents and Labelled Calculi` | `hypersequents (Avron) give cut-free calculi for S5, Godel-Dummett logic LC, and labelled sequents (Negri) internalise Kripke semantics for all first-order definable frame classes` |
| 318 | `46dbd32b` | `Rule` | `Display and Deep Inference` | `display calculus (Belnap) and deep inference (calculus of structures, Guglielmi) generalise sequent calculus and retain cut elimination while allowing rules inside formula contexts` |
| 319 | `ab8b0b1e` | `Rule` | `Sequent Calculus Soundness and Completeness Statement` | `Gamma => Delta is derivable (with cut) iff Gamma \|= Delta for classical LK, completeness provable by constructing a countermodel from an open saturated branch` |


#### P03.C03 Intuitionistic and Constructive Logic  (leaves 320..334, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 320 | `63e32922` | `Rule` | `BHK Interpretation` | `a proof of A and B is a pair of proofs; of A or B a tagged proof of one disjunct; of A implies B a function turning proofs of A into proofs of B; of exists x A a witness and a proof of A(witness); not A is a function from proofs of A to false` |
| 321 | `b051fcd1` | `Rule` | `Kripke Semantics for IPC` | `a finite or infinite partially ordered set of worlds with a persistent valuation (if w <= u and w forces p then u forces p); w forces A implies B iff every u >= w forcing A forces B; w forces not A iff no u >= w forces A` |
| 322 | `81abcf97` | `Rule` | `Kripke Countermodels (machine-checked)` | `on the two-world chain with p true only at the top, the root fails excluded middle, double-negation elimination and Peirce's law; there are Kripke models of at most 3 worlds refuting De Morgan's law not (p and q) implies (not p or not q); contraposition p implies q implies (not q implies not p) and not not (p or not p) are forced in all models up to 3 worlds` |
| 323 | `887648eb` | `Rule` | `Intuitionistic Propositional Logic Complexity` | `IPC validity is PSPACE-complete (Statman 1979); the implicational fragment is also PSPACE-complete; it has the finite model property (Kripke models of exponential size), versus coNP-completeness for classical logic` |
| 324 | `bdcedeaf` | `Rule` | `Heyting Algebra` | `a bounded lattice with relative pseudo-complement a => b = max{c : c and a <= b}; open sets of a topological space form a Heyting algebra; IPC is complete for all Heyting algebras (Lindenbaum algebra); Boolean algebras are the Heyting algebras with not not a = a` |
| 325 | `f91e2d20` | `Rule` | `Glivenko Theorem` | `a propositional formula A is classically provable iff not not A is intuitionistically provable (not true for quantifiers)` |
| 326 | `cf7d2545` | `Rule` | `Negative Translation` | `Godel-Gentzen (also Kolmogorov, Kuroda) embeds classical first-order logic in intuitionistic logic, PA into Heyting arithmetic HA, so HA and PA are equiconsistent` |
| 327 | `99955838` | `Rule` | `Friedman A-Translation` | `replacing false by an arbitrary formula in a negative translation shows that PA and HA prove the same Pi_2 sentences (and Pi_2 conservativity yields program extraction from classical proofs)` |
| 328 | `903c414f` | `Rule` | `Markov Principle and Church Thesis` | `Markov's principle (not not exists n P(n) implies exists n P(n) for decidable P) holds in Russian constructivism and recursive realizability but is not provable in HA; Church's thesis CT0 is consistent with HA and contradicts classical logic (via LEM)` |
| 329 | `b27a02ba` | `Rule` | `Dummett Logic LC` | `IPC plus (p implies q) or (q implies p); complete for linearly ordered Kripke frames, with an infinite-valued Godel truth-table semantics` |
| 330 | `6da7ef26` | `Rule` | `Minimal Logic` | `implication and conjunction/disjunction without ex falso; not A is defined as A implies a fixed atom` |
| 331 | `ae0a5306` | `Rule` | `Weak Excluded Middle` | `not p or not not p, the logic KC (De Morgan logic) adds it and is complete for directed frames` |
| 332 | `53845ff8` | `Rule` | `Realizability` | `Kleene realizability interprets IPC and HA with recursive functions as witnesses; every realizable sentence has a computable witness; used to prove the disjunction and existence properties of HA` |
| 333 | `ffb24e48` | `Rule` | `Constructive Reverse Mathematics` | `excluded middle, double negation elimination, Peirce's law, weak excluded middle and De Morgan's law are separate non-intuitionistic principles; the omniscience principles satisfy LPO implies WLPO implies LLPO with no reverse implication provable constructively` |
| 334 | `112ebdb1` | `Rule` | `Disjunction Elimination Detour` | `a proof of C using or-elimination right after or-introduction is reduced by substituting the sub-derivation, the permutative conversion moves an elimination into the branches of an or-elimination to reach normal form` |


### Part P04 — PROOF TECHNIQUES AND PRINCIPLES  (leaves 335..401)


#### P04.C01 Induction and Well-Ordering  (leaves 335..351, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 335 | `492f9514` | `Rule` | `Weak Induction` | `if P(0) and for all n, P(n) implies P(n+1), then P(n) for all n in N (P(n_0) base for n >= n_0)` |
| 336 | `8464c6e3` | `Rule` | `Strong (Complete) Induction` | `if for all n, (for all m < n, P(m)) implies P(n), then P(n) for all n; no separate base case is needed (the base is the vacuous case n = 0)` |
| 337 | `ed851208` | `Rule` | `Well-Ordering Principle` | `every non-empty subset of N has a least element; equivalent to induction over N (minimal counterexample method)` |
| 338 | `8210501d` | `Rule` | `Structural Induction` | `to prove P for all elements of an inductively defined set (formulas, trees, lists, terms) prove P for the base constructors and show each constructor preserves P` |
| 339 | `e67922ec` | `Rule` | `Well-Founded Induction` | `for a well-founded relation < (no infinite descending chain) if for all x, (for all y < x, P(y)) implies P(x) then P(x) for all x; the principle holds exactly for well-founded relations` |
| 340 | `c468ca35` | `Rule` | `Transfinite Induction` | `the same for ordinals; three cases zero, successor, limit; proves the recursion theorem and Zermelo well-ordering consequences` |
| 341 | `861ee31d` | `Rule` | `Noetherian Induction` | `induction on a partial order with the ascending chain condition (or descending condition) used for confluence, Dickson's lemma, Hilbert basis arguments` |
| 342 | `180d7aca` | `Rule` | `Backward Cauchy Induction` | `prove P(2**k) for all k and P(n) implies P(n-1) (used for AM-GM for n variables)` |
| 343 | `4cae1639` | `Rule` | `Double and Nested Induction` | `induction on pairs with lexicographic order (Ackermann termination, Euclid's gcd), or on a measure function mapping into a well-founded set` |
| 344 | `4cbf20f9` | `Rule` | `Induction Pitfalls` | `induction fails without the base case (all horses have the same colour: step n=1 to 2 fails), and the induction hypothesis must be strong enough (strengthen the claim)` |
| 345 | `ba5807c4` | `Rule` | `Induction Loading` | `strengthen a statement so that the induction step goes through (e.g. sum of odd numbers equals n**2 via a more general statement, or the tiling of a deficient 2**n x 2**n board by L-trominoes by induction on n)` |
| 346 | `709b93b8` | `Rule` | `Principle of Descent` | `Fermat's infinite descent shows a Diophantine equation has no positive solution by producing a smaller solution from any one (x**2 = 2*y**2 has none; verified up to 2000 on y)` |
| 347 | `0c3bb89c` | `Rule` | `Equivalence of Induction Forms` | `weak induction, strong induction and the well-ordering principle are equivalent over N (proved by minimal counterexample and by induction on the bounded statement)` |
| 348 | `011f62ee` | `Rule` | `Peano Induction Axiom Second-Order` | `induction as a single second-order axiom forall P (P(0) and forall n (P(n) implies P(n+1)) implies forall n P(n)) versus the first-order schema with one instance per formula` |
| 349 | `c5fc34b9` | `Rule` | `Recursion Theorem` | `for any a and function g there is a unique function f on N with f(0) = a, f(n+1) = g(f(n)) (proved by induction; the foundation of definitions by recursion)` |
| 350 | `02cc1dfe` | `Rule` | `Loop Invariants` | `an invariant holds before the loop, is preserved by one iteration, and with the exit condition implies the postcondition (Hoare logic rule: {I and B} S {I} entails {I} while B do S {I and not B}); termination by a ranking function into a well-founded order` |
| 351 | `f3c5f2d7` | `Rule` | `Hoare Triples` | `{P} S {Q} means if P holds before S and S terminates then Q holds after (partial correctness); total correctness adds termination` |


#### P04.C02 Contradiction, Contraposition and Direct Methods  (leaves 352..366, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 352 | `774d624a` | `Rule` | `Direct Proof` | `assume the hypothesis and derive the conclusion through logical consequences` |
| 353 | `77bccdb2` | `Rule` | `Proof by Contraposition` | `prove p implies q by proving not q implies not p (equivalent, valid constructively)` |
| 354 | `0da839a1` | `Rule` | `Proof by Contradiction` | `to prove p assume not p and derive false (classically valid); constructively, deriving false from p proves only not p, and deriving false from not p proves only not not p` |
| 355 | `76752bf5` | `Rule` | `Reductio Versus Negation Introduction` | `assume p to derive false proves not p constructively; assume not p to derive false proves p only with double negation elimination` |
| 356 | `4f092515` | `Rule` | `Proof by Cases` | `if p or q and each implies r then r; exhaustive and sometimes cases with symmetry (without loss of generality requires an explicit symmetry argument)` |
| 357 | `6400ee08` | `Rule` | `Existence Proofs` | `constructive proofs exhibit a witness; non-constructive proofs show non-existence leads to contradiction or use counting (pigeonhole); the classic example: there are irrational a, b with a**b rational (either sqrt(2)**sqrt(2) or its power sqrt(2)**(sqrt(2)*sqrt(2)) = 2 works; Gelfond-Schneider shows the former is irrational)` |
| 358 | `20e7e706` | `Rule` | `Uniqueness Proofs` | `assume two objects satisfy the property and show equal; or show the existence of one and that two differ implies contradiction` |
| 359 | `f13fb4a8` | `Rule` | `Proof by Construction and Counterexample` | `a single counterexample refutes a universal claim; the universal claim over a finite set can be proved by exhaustion (case checking by computer is proof only with a verified checker)` |
| 360 | `654e2af4` | `Rule` | `Proof by Exhaustion` | `reduce to finitely many cases and verify each; the four colour theorem (Appel-Haken 1976 with 1,936 reducible configurations, Robertson-Sanders-Seymour-Thomas 1997 with 633, verified in Coq by Gonthier 2005)` |
| 361 | `243325a6` | `Rule` | `Computer-Assisted Proofs` | `Kepler conjecture (Hales, formal proof Flyspeck completed 2014), the Boolean Pythagorean triples problem (1..7824 can be 2-coloured without a monochromatic triple but 1..7825 cannot; SAT proof of about 200 TB, Heule-Kullmann-Marek 2016), Schur number S(5) = 160 (Heule 2017), Keller's conjecture decided in dimension 7 (Brakensiek-Heule-Mackey-Narvaez 2020)` |
| 362 | `f0c007c5` | `Rule` | `Probabilistic Method` | `prove existence of a structure by showing that a random one has the property with positive probability (Erdos 1947: R(k,k) > 2**(k/2) for k >= 3 follows from C(n,k) * 2**(1 - C(k,2)) < 1)` |
| 363 | `7b4c3c3b` | `Rule` | `Constructive Versus Classical` | `an existential claim exists x P(x) proved by contradiction need not give an algorithm; double negation shift and Markov's principle mark the gap; Kleene realizability extracts programs from constructive proofs` |
| 364 | `58bcd3b5` | `Rule` | `Diagonal Argument` | `to show a collection of sequences or functions is not enumerable build a sequence that differs from the n-th at position n (Cantor: R is uncountable; the halting problem; Russell's paradox; Godel's fixed point lemma)` |
| 365 | `d0f1c7eb` | `Rule` | `Fixed Point Lemma` | `for any formula B(x) with one free variable there is a sentence G with T \|- G iff B(code of G) (Godel diagonal lemma, basis of incompleteness and Tarski undefinability)` |
| 366 | `c4dd3b8c` | `Rule` | `Principle of Explosion Use` | `from a contradiction anything follows; proof checkers use it to close absurd branches` |


#### P04.C03 Counting and Extremal Principles  (leaves 367..381, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 367 | `94d8b783` | `Rule` | `Pigeonhole Principle` | `if more than k*m objects are placed in k boxes some box has more than m; ceil(N/k) objects at least in some box (checked for N <= 7, k = 3)` |
| 368 | `5807a389` | `Rule` | `Infinite Pigeonhole` | `if infinitely many objects go into finitely many boxes some box has infinitely many` |
| 369 | `021c96cd` | `Rule` | `Generalised Pigeonhole Divisibility Example` | `among any n+1 numbers chosen from 1..2n two are such that one divides the other (checked for n <= 8; the set {n+1,...,2n} of n numbers has no such pair)` |
| 370 | `20caca37` | `Rule` | `Erdos-Szekeres Theorem` | `every sequence of n**2+1 distinct reals contains a monotone subsequence of length n+1; the bound is tight (the sequence 3,2,1,6,5,4,9,8,7 of length 9 has no monotone subsequence of length 4) (exhaustive for n = 1, 2 and 20000 random permutations of 10)` |
| 371 | `4380bd9c` | `Rule` | `Dirichlet Approximation` | `for real alpha and N >= 1 there are integers p, q with 1 <= q <= N and \|q*alpha - p\| < 1/N (pigeonhole on fractional parts); gives infinitely many p/q with \|alpha - p/q\| < 1/q**2` |
| 372 | `b5c29fd0` | `Rule` | `Ramsey R(3,3) = 6` | `every 2-colouring of the edges of K6 has a monochromatic triangle (checked over all 2**15 colourings) and K5 has the pentagon colouring without one (checked)` |
| 373 | `2ce52d71` | `Rule` | `Double Counting` | `count pairs (x, S) with x in S in two ways to equate sums; proves sum of degrees = 2*card(E) (handshake lemma, checked for all graphs on up to 6 vertices), sum_k k*C(n,k) = n*2**(n-1), Fisher's inequality and Sperner's lemma` |
| 374 | `2941f25e` | `Rule` | `Handshake Lemma` | `the sum of the degrees of a finite graph is twice the number of edges, so the number of odd-degree vertices is even` |
| 375 | `39bffcd9` | `Rule` | `Parity and Colouring Arguments` | `the mutilated chessboard (two opposite corners removed) cannot be tiled by dominoes since 32 squares of one colour and 30 of the other remain (counted); the 15-puzzle parity invariant on permutations decides solvability` |
| 376 | `55da48d8` | `Rule` | `Invariants and Monovariants` | `a quantity that does not change under moves proves unreachability; a quantity that strictly decreases in a well-founded order proves termination (Euclid, sorting, chip-firing)` |
| 377 | `9d443e87` | `Rule` | `Extremal Principle` | `choose the object maximising or minimising a quantity and derive structure (a graph with n vertices and no triangle has at most floor(n**2/4) edges, Mantel); the Sylvester-Gallai theorem via the minimal distance` |
| 378 | `4ac793cb` | `Rule` | `Inclusion-Exclusion Argument` | `count the union as alternating sums of intersections; the sieve of Eratosthenes-Legendre and derangement count D_n = n! * sum_(k=0..n) (-1)**k/k! come from it` |
| 379 | `83a14dd6` | `Rule` | `Bijective Proof` | `show two sets have equal size by an explicit bijection (Prufer codes for n**(n-2) labelled trees, Catalan families; Dyck path counts checked: C(2n,n)/(n+1) for n <= 8)` |
| 380 | `c7122652` | `Rule` | `Generating Function Proof and WZ Method` | `identities are proved by comparing generating functions, and hypergeometric identities are certified by Wilf-Zeilberger pairs; see recurrence-relations-generating-functions M09` |
| 381 | `64d33a5f` | `Rule` | `Euclid Infinitude of Primes` | `the number product(p_i) + 1 has a prime factor outside any finite list, but it need not itself be prime (2*3*5*7*11*13 + 1 = 30031 = 59 * 509, checked); see discrete-number-theory M05` |


#### P04.C04 Worked Checked Induction Identities  (leaves 382..401, 20 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Sums (induction on n; first four checked exactly to n = 200)** | |
| 382 | `d860e731` | `Row` | `Gauss sum` | `sum_(k=0..n) k = n*(n+1)/2` |
| 383 | `173a05d4` | `Row` | `Sum of odd numbers` | `sum_(k=0..n-1) (2*k+1) = n**2` |
| 384 | `3969eac5` | `Row` | `Sum of cubes` | `sum_(k=0..n) k**3 = (n*(n+1)/2)**2 (Nicomachus)` |
| 385 | `1d401299` | `Row` | `Telescoping reciprocals` | `sum_(k=1..n) 1/(k*(k+1)) = n/(n+1)` |
| 386 | `3856f919` | `Row` | `Geometric sum` | `sum_(k=0..n) r**k = (r**(n+1) - 1)/(r - 1) for r != 1` |
| | | | **Divisibility and inequalities** | |
| 387 | `4e4e0f9b` | `Row` | `Product of three consecutive` | `n**3 - n is divisible by 6 for every integer n` |
| 388 | `4db3851c` | `Row` | `Cube plus twice` | `n**3 + 2*n is divisible by 3` |
| 389 | `a0758b1e` | `Row` | `Exponential beats square` | `2**n >= n**2 for n >= 4 (base case n = 4 with equality; false for n = 3: 8 < 9)` |
| 390 | `4ed206a4` | `Row` | `Bernoulli inequality` | `(1 + x)**n >= 1 + n*x for x >= -1 and integer n >= 0 (checked at 25 rational values)` |
| 391 | `c3d2e299` | `Row` | `Fibonacci bound` | `F_n < 2**n for n >= 1 with F_0 = 0, F_1 = 1` |
| | | | **Fibonacci identities (checked to n = 40)** | |
| 392 | `2618b327` | `Row` | `Sum of Fibonacci` | `sum_(k=1..n) F_k = F_(n+2) - 1` |
| 393 | `3f3b62db` | `Row` | `Sum of squares` | `F_n**2 + F_(n+1)**2 = F_(2*n+1)` |
| 394 | `9f69c79f` | `Row` | `Cassini` | `F_(n+1)*F_(n-1) - F_n**2 = (-1)**n` |
| | | | **Strong induction and coin problems** | |
| 395 | `79c448ae` | `Row` | `Postage with stamps 4 and 5` | `every amount n >= 12 is 4a + 5b with a, b >= 0; 11 is not (Frobenius number of {4,5} is 4*5 - 4 - 5 = 11)` |
| 396 | `100e162a` | `Row` | `Chicken McNugget` | `with pack sizes 6, 9, 20 the largest unreachable total is 43 (checked)` |
| 397 | `17b565b4` | `Row` | `Frobenius for two coprime values` | `the largest non-representable integer is a*b - a - b` |
| 398 | `9fa45cd6` | `Row` | `Every integer n >= 2 has a prime factor` | `strong induction on n via minimal divisor` |
| | | | **Parity and number-theoretic basics** | |
| 399 | `a506bfd7` | `Row` | `Square parity` | `n**2 is even iff n is even (exhaustive mod 2)` |
| 400 | `6bb5b5d4` | `Row` | `Irrationality of sqrt(2)` | `no positive integers with x**2 = 2*y**2; proof by descent or minimal counterexample (checked to y < 2000)` |
| 401 | `c0318e12` | `Row` | `Catalan numbers by Dyck words` | `the number of balanced parenthesisations of 2n symbols is C(2n,n)/(n+1) (1,1,2,5,14,42,132,429,1430 for n=0..8) (exhaustive for n <= 8)` |


### Part P05 — SECOND-ORDER, MODAL AND TEMPORAL LOGICS  (leaves 402..471)


#### P05.C01 Second-Order and Higher-Order Logic  (leaves 402..414, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 402 | `44d4f143` | `Rule` | `Second-Order Syntax` | `adds variables ranging over sets or relations (and functions) of the domain, with quantifiers forall X, exists X; atomic formulas X(t_1,...,t_k)` |
| 403 | `803239cd` | `Rule` | `Full (Standard) Semantics` | `second-order variables range over all subsets (k-ary relations) of the domain; under it second-order logic is strictly more expressive than first-order logic` |
| 404 | `c052ef3b` | `Rule` | `Henkin Semantics` | `second-order variables range over a designated family of relations (a general model); under it second-order logic is just a many-sorted first-order logic, with completeness, compactness and Lowenheim-Skolem` |
| 405 | `ae2aea9f` | `Rule` | `Second-Order Categoricity` | `second-order PA is categorical (Dedekind: every full model is isomorphic to N) and the second-order theory of complete ordered fields is categorical for R` |
| 406 | `a8df4f7e` | `Rule` | `Expressive Power of Full SO` | `finiteness, infinity (Dedekind-infinite), well-ordering, connectedness and reachability of graphs and the continuum hypothesis (as a sentence whose validity decides CH) are expressible by second-order sentences` |
| 407 | `ade0d0b4` | `Rule` | `Failure of Metatheorems` | `full second-order logic has no sound, complete and effective proof calculus and fails compactness and the Lowenheim-Skolem theorems; the set of its validities is not definable in arithmetic (it is as hard as truth in full second-order arithmetic)` |
| 408 | `3c54be23` | `Rule` | `Leibniz Equality in SO` | `a = b iff forall P (P(a) iff P(b)); induction as a single axiom; the ancestral of a relation R is defined by forall X (closure conditions)` |
| 409 | `2a5867aa` | `Rule` | `Monadic Second-Order Logic MSO` | `second-order quantification restricted to unary predicates (sets); over words equals regular languages (Buchi-Elgot-Trakhtenbrot), over trees equals regular tree languages (Thatcher-Wright), decidable over the infinite binary tree (Rabin); MSO over finite graphs defines 3-colourability, Hamiltonicity (MSO2)` |
| 410 | `de162ba8` | `Rule` | `Existential SO and the Polynomial Hierarchy` | `over finite structures Sigma_k^1 captures Sigma_k^p (Fagin for k=1, Stockmeyer, Meyer); monadic existential SO is strictly weaker than NP on graphs (Fagin 1975: connectivity is not definable in monadic existential SO)` |
| 411 | `4fdd3b8e` | `Rule` | `Henkin Completeness for Higher Order` | `completeness and compactness hold for Henkin semantics for every finite order, but standard semantics loses them` |
| 412 | `7f01340d` | `Rule` | `Simple Type Theory Hierarchy: types e, t and a` | `b with higher-order quantification (Church 1940); equal in expressive power to the Henkin higher-order logic; HOL provers and proof assistants (Isabelle/HOL, HOL Light) implement it` |
| 413 | `da746099` | `Rule` | `Reverse Mathematics Big Five` | `RCA0 (recursive comprehension), WKL0 (weak Konig's lemma), ACA0 (arithmetical comprehension), ATR0 (arithmetical transfinite recursion), Pi_1^1-CA0; proof-theoretic ordinals omega**omega, omega**omega, epsilon_0, Gamma_0, psi(Omega_omega) respectively; most classical theorems are equivalent over RCA0 to one of them` |
| 414 | `bc198959` | `Rule` | `Proof-Theoretic Ordinals` | `Heyting arithmetic and PA have epsilon_0, Kripke-Platek set theory KP has the Bachmann-Howard ordinal, ATR0 has Gamma_0 (Feferman-Schutte), ZFC is beyond all known ordinal notations; Gentzen proved the epsilon_0 bound by cut elimination with infinitary rules` |


#### P05.C02 Modal Logic Syntax and Semantics  (leaves 415..424, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 415 | `09ba4a3c` | `Rule` | `Modal Language` | `propositional formulas plus unary operators box (necessity) and diamond (possibility) with diamond A = not box not A; formulas of this form are evaluated in Kripke models` |
| 416 | `e9269ffe` | `Rule` | `Kripke Model` | `a triple (W, R, V) with a set of worlds W, an accessibility relation R and valuation V; w forces box A iff every R-successor of w forces A; diamond A iff some successor does` |
| 417 | `d1119bf4` | `Rule` | `Frame Validity` | `a formula is valid on a frame (W, R) iff true at all worlds of every model on it; validity on the class of all frames is the logic K` |
| 418 | `ef4cc86f` | `Rule` | `Normal Modal Logic` | `a set of formulas containing propositional tautologies, the axiom K and closed under modus ponens, necessitation (from A infer box A) and uniform substitution` |
| 419 | `c53e0954` | `Rule` | `Axiom K` | `box (A implies B) implies (box A implies box B); valid on every frame (machine-checked on all frames up to 3 worlds and all valuations)` |
| 420 | `7bbbdd88` | `Rule` | `Standard Modal Axioms` | `T box A implies A; D box A implies diamond A; B A implies box diamond A; 4 box A implies box box A; 5 diamond A implies box diamond A; GL box(box A implies A) implies box A; Grz box(box(A implies box A) implies A) implies A` |
| 421 | `96d925f0` | `Rule` | `Duality and Distribution` | `box (A and B) equiv box A and box B; diamond (A or B) equiv diamond A or diamond B; box A or box B implies box (A or B) (converse invalid); diamond (A and B) implies diamond A and diamond B` |
| 422 | `f12d0f5b` | `Rule` | `Standard Translation` | `a modal formula translates into first-order logic with one free variable and two variables overall, ST_x(box A) = forall y (R(x,y) implies ST_y(A)); modal logic is a fragment of FO2 and of the guarded fragment` |
| 423 | `277315ce` | `Rule` | `Modal Depth and Bisimulation` | `bisimilar worlds satisfy the same modal formulas (Hennessy-Milner for image-finite models); a first-order formula is invariant under bisimulation iff it is equivalent to a modal formula (van Benthem characterisation theorem)` |
| 424 | `d4f211f5` | `Rule` | `Unravelling and Tree Model Property` | `every modal formula satisfiable at a world is satisfiable in a tree model of depth equal to its modal depth; K has the finite model property` |


#### P05.C03 Frame Correspondence Table  (leaves 425..454, 30 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Axiom to frame condition (machine-checked on all frames up to 3 worlds and all valuations)** | |
| 425 | `e4c0983f` | `Row` | `T: box A implies A` | `valid on a frame iff R is reflexive` |
| 426 | `68ed4033` | `Row` | `D: box A implies diamond A` | `valid iff R is serial (every world has a successor)` |
| 427 | `80ebc8d1` | `Row` | `B: A implies box diamond A` | `valid iff R is symmetric` |
| 428 | `bd298a11` | `Row` | `4: box A implies box box A` | `valid iff R is transitive` |
| 429 | `563a2994` | `Row` | `5: diamond A implies box diamond A` | `valid iff R is Euclidean (wRu and wRv imply uRv)` |
| 430 | `078e0c2f` | `Row` | `GL (Lob): box(box A implies A) implies box A` | `valid iff R is transitive and conversely well-founded (on finite frames: transitive and irreflexive)` |
| 431 | `01af950e` | `Row` | `Grz: box(box(A implies box A) implies A) implies A` | `valid iff R is reflexive, transitive and conversely well-founded except for reflexive points (finite: partial orders)` |
| 432 | `f2b1c3aa` | `Row` | `Dc: diamond A implies box A` | `valid iff R is a partial function` |
| 433 | `5ca0f7c1` | `Row` | `Convergence (G): diamond box A implies box diamond A` | `valid iff R is directed (wRu, wRv imply a common successor)` |
| 434 | `f1a3411d` | `Row` | `Linearity-type axiom 3: box(box A implies B) or box(box B implies A)` | `valid on transitive frames iff there is no branching to the right (R-successors are linearly ordered)` |
| | | | **Named systems** | |
| 435 | `ce0c068a` | `Row` | `K` | `all normal modal logic base; valid on all frames; PSPACE-complete (Ladner 1977)` |
| 436 | `ef488843` | `Row` | `KT = T` | `reflexive frames; PSPACE-complete` |
| 437 | `2aeeb64a` | `Row` | `KD` | `serial frames; PSPACE-complete; deontic logic` |
| 438 | `1aee9d1a` | `Row` | `K4` | `transitive frames; PSPACE-complete` |
| 439 | `449af512` | `Row` | `S4 = KT4` | `reflexive and transitive frames; PSPACE-complete; models intuitionistic logic via the Godel-McKinsey-Tarski translation and topological interior` |
| 440 | `817822b0` | `Row` | `S5 = KT5 = KTB4` | `equivalence relations or universal frames; NP-complete (Ladner)` |
| 441 | `94dd06bd` | `Row` | `KD45` | `serial, transitive, Euclidean frames; NP-complete; doxastic (belief) logic` |
| 442 | `24eeacd8` | `Row` | `KB` | `symmetric frames; PSPACE-complete` |
| 443 | `d9c49a44` | `Row` | `GL (provability logic)` | `transitive, conversely well-founded; PSPACE-complete; Solovay: GL is the logic of provability in PA, box A read as Prov(code of A)` |
| 444 | `720afc76` | `Row` | `Grz (Grzegorczyk)` | `modal companion of intuitionistic logic; fixed points and arithmetical interpretation as provability-and-truth` |
| 445 | `4f6f5ff5` | `Row` | `S4.3` | `reflexive, transitive and connected (no branching) frames; the logic of linear orders as frames (Dummett-Lemmon)` |
| 446 | `b1d1ddb2` | `Row` | `Dyn: PDL` | `propositional dynamic logic with [a]A modalities and regular operators; EXPTIME-complete satisfiability (Fischer-Ladner, Pratt)` |
| 447 | `b83780ef` | `Row` | `Epistemic S5_n` | `n agents each with an equivalence relation; satisfiability PSPACE-complete for n >= 2, common knowledge makes it EXPTIME-complete` |
| 448 | `13c4278b` | `Row` | `Modal mu-calculus` | `K plus least and greatest fixed points; model checking in NP intersect coNP and in quasi-polynomial time (Calude-Jain-Khoussainov-Li-Stephan 2017); satisfiability EXPTIME-complete` |
| | | | **Metatheorems** | |
| 449 | `daef6696` | `Row` | `Sahlqvist theorem` | `every Sahlqvist formula corresponds to a first-order frame condition computable by an algorithm and is canonical, hence the logic is Kripke complete` |
| 450 | `81dcc1d6` | `Row` | `Goldblatt-Thomason` | `a first-order definable class of frames is modally definable iff closed under generated subframes, disjoint unions, p-morphic images and reflects ultrafilter extensions` |
| 451 | `4dc0c53a` | `Row` | `Canonical model` | `the canonical frame of a normal logic is built from maximal consistent sets; it validates the logic for canonical formulas (T, D, B, 4, 5 are canonical), GL is not canonical` |
| 452 | `e46143df` | `Row` | `Kripke-incomplete logics` | `there are consistent normal modal logics not complete with respect to any class of Kripke frames (Fine, van Benthem 1970s)` |
| 453 | `77818ebd` | `Row` | `Interpolation` | `K, T, S4, S5 have Craig interpolation, GL too; there are modal logics without interpolation (Maksimova classification)` |
| 454 | `6e1e9bda` | `Row` | `Finite model property` | `K, T, S4, S5, KD, GL, Grz have the FMP so they are decidable` |


#### P05.C04 Temporal Logics  (leaves 455..471, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 455 | `76d72c88` | `Rule` | `LTL Syntax` | `formulas over atoms with not, or, and temporal operators X (next) and U (until); derived F A = true U A, G A = not F not A, A R B = not(not A U not B), A W B = (A U B) or G A` |
| 456 | `3a3a0550` | `Rule` | `LTL Semantics` | `formulas are evaluated on infinite words w = w_0 w_1 ...; w, i \|= A U B iff for some j >= i, w, j \|= B and for all k with i <= k < j, w, k \|= A` |
| 457 | `6e7bf055` | `Rule` | `LTL Expansion Laws` | `A U B equiv B or (A and X(A U B)); G A equiv A and X G A; F A equiv A or X F A; A R B equiv B and (A or X(A R B)) (all machine-checked on random ultimately periodic words)` |
| 458 | `c6cf13ea` | `Rule` | `LTL Dualities and Normal Forms` | `not X A equiv X not A; not (A U B) equiv (not A) R (not B); A W B equiv (A U B) or G A; (A W B) and F B equiv A U B (checked)` |
| 459 | `fabbf96f` | `Rule` | `Fairness Patterns` | `G F p (infinitely often) and F G p (eventually always) are dual (not G F p equiv F G not p); G F (p or q) equiv G F p or G F q; F G (p and q) equiv F G p and F G q; but G F p and G F q does not imply G F (p and q) (alternating counterexample {a},{b},{a},{b},... checked)` |
| 460 | `299f2554` | `Rule` | `LTL Satisfiability and Model Checking Complexity` | `PSPACE-complete (Sistla-Clarke 1985); model checking a Kripke structure M costs O(\|M\| * 2**(O(\|A\|))) via the Buchi automaton of size at most 2**(O(\|A\|)) (Vardi-Wolper), and is PSPACE-complete in the formula` |
| 461 | `88eef6fc` | `Rule` | `Kamp Theorem` | `future-only LTL has the expressive power of first-order logic over (N,<) on infinite words (Kamp 1968, Gabbay-Pnueli-Shelah-Stavi 1980), equivalently the star-free omega-regular languages` |
| 462 | `93c670f9` | `Rule` | `Safety and Liveness` | `a safety property is closed (violated in a finite prefix), a liveness property is dense; every property is the intersection of a safety and a liveness property (Alpern-Schneider)` |
| 463 | `532e2f3a` | `Rule` | `CTL` | `path quantifiers A and E with temporal operators X, F, G, U in pairs (AX, EX, AF, EF, AG, EG, A[B U C], E[B U C]); CTL model checking is O(\|M\| * \|A\|) (Clarke-Emerson-Sistla)` |
| 464 | `e525b766` | `Rule` | `CTL Fixpoint Characterisations` | `EF A = mu Z. (A or EX Z), EG A = nu Z. (A and EX Z), E[A U B] = mu Z. (B or (A and EX Z)); AF A = not EG not A, AG A = not EF not A (checked on 300 random Kripke structures)` |
| 465 | `ba9d4f76` | `Rule` | `CTL and CTL* Complexity` | `CTL satisfiability is EXPTIME-complete (Emerson-Halpern), CTL* satisfiability is 2EXPTIME-complete (Vardi-Stockmeyer, Emerson-Jutla), CTL* model checking is PSPACE-complete` |
| 466 | `50d64211` | `Rule` | `CTL versus LTL Expressiveness` | `neither is contained in the other: AF AG p (CTL) is not expressible in LTL, and F G p (LTL) is not expressible in CTL; CTL* contains both` |
| 467 | `f8288630` | `Rule` | `Real-Time Temporal Logics` | `MITL (metric temporal logic with non-punctual intervals) has EXPSPACE-complete satisfiability (Alur-Feder-Henzinger); MTL with punctual intervals is undecidable over infinite timed words and decidable but non-primitive-recursive over finite timed words in pointwise semantics (Ouaknine-Worrell 2005)` |
| 468 | `9ca28172` | `Rule` | `Past Operators` | `adding previous and since to LTL does not increase expressiveness over infinite words but makes some properties exponentially more succinct (Laroussinie-Markey-Schnoebelen)` |
| 469 | `e213d6f6` | `Rule` | `Hybrid and Dynamic Logics` | `hybrid logic adds nominals and the satisfaction operator @, dynamic logic PDL adds program modalities; PDL satisfiability EXPTIME-complete` |
| 470 | `8addd11e` | `Rule` | `Mu-Calculus Parity Games` | `model checking mu-calculus is equivalent to solving parity games, which lie in UP intersect coUP (Jurdzinski) and quasi-polynomial time n**(O(log d))` |
| 471 | `b1d4bd57` | `Rule` | `Linear Temporal Logic Over Finite Traces` | `LTLf (finite words) is PSPACE-complete, equivalent to star-free regular languages (De Giacomo-Vardi), used in planning and business-process specification` |


### Part P06 — SAT AND SMT: ALGORITHMS, COMPLEXITY AND THRESHOLDS  (leaves 472..541)


#### P06.C01 SAT Complexity and Tractable Classes  (leaves 472..486, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 472 | `ff03d9a8` | `Rule` | `Cook-Levin Theorem` | `SAT is NP-complete (Cook 1971, Levin 1973); 3-SAT is NP-complete (Karp 1972, one of the 21 problems); k-SAT is NP-complete for every k >= 3` |
| 473 | `01e18e4c` | `Rule` | `2-SAT Linear Time` | `2-SAT is solved in O(n + m) by strongly connected components of the implication graph (formula unsatisfiable iff x and not x lie in one component for some x; Aspvall-Plass-Tarjan 1979; machine-checked against brute force on 500 random instances); 2-SAT is NL-complete` |
| 474 | `3090b99d` | `Rule` | `Horn-SAT Linear Time` | `unit propagation from the facts computes the least model in O(size) (Dowling-Gallier 1984); HORN-SAT is P-complete (checked against brute force on 500 instances)` |
| 475 | `4495304b` | `Rule` | `XOR-SAT` | `systems of parity constraints are solved by Gaussian elimination over GF(2) in O(n**3); counting solutions is also polynomial (2**(n - rank) when consistent)` |
| 476 | `d1e27c32` | `Rule` | `Schaefer Dichotomy` | `for any finite set of Boolean relations the constraint problem is in P if all relations are 0-valid, all 1-valid, Horn, dual-Horn, bijunctive (2-CNF) or affine, and NP-complete otherwise (Schaefer 1978); there are no intermediate cases` |
| 477 | `725e95cf` | `Rule` | `Variants` | `1-in-3-SAT and not-all-equal 3-SAT (NAE-3SAT, even without negations) are NP-complete (Schaefer); Max-2-SAT is NP-hard with a 0.9401 approximation (Lewin-Livnat-Zwick) and Max-3-SAT admits a 7/8-approximation by random assignment, optimal unless P = NP (Hastad)` |
| 478 | `bf9545be` | `Rule` | `Counting and Quantified Versions` | `#SAT is #P-complete (even #2-SAT and #Horn-SAT), QBF is PSPACE-complete (Stockmeyer-Meyer), SAT with k alternations is Sigma_k^p-complete, MAJSAT is PP-complete, UNIQUE-SAT is in US, Valiant-Vazirani: SAT randomly reduces to UNIQUE-SAT` |
| 479 | `bf807037` | `Rule` | `Exponential Time Hypothesis` | `3-SAT has no 2**(o(n)) algorithm (Impagliazzo-Paturi 2001); the Strong ETH: for every eps > 0 some k has k-SAT requiring time 2**((1-eps)*n)` |
| 480 | `6e99d65e` | `Rule` | `Best Worst-Case 3-SAT Bounds` | `three-way clause branching gives T(n) = T(n-1) + T(n-2) + T(n-3), O(1.8393**n) (tribonacci root, computed), Monien-Speckenmeyer O(1.619**n), Schoning random walk O((4/3)**n) = O(1.3334**n), PPSZ O(1.308**n) for unique 3-SAT extended to general 3-SAT by Hertli with O(1.30704**n), deterministic Moser-Scheder O(1.3303**n)` |
| 481 | `4ca27c79` | `Rule` | `Schoning Algorithm` | `restart a random assignment, then perform 3n steps in each of which a random literal of a random unsatisfied clause is flipped; the success probability per try for k-SAT is at least (k/(2*(k-1)))**n up to polynomial factors (the exact sum sum_j C(n,j) 2**(-n) (k-1)**(-j) equals (k/(2(k-1)))**n, verified for k=3,4,5), giving base 4/3 for 3-SAT, 3/2 for 4-SAT and 8/5 for 5-SAT` |
| 482 | `c233869c` | `Rule` | `Lovasz Local Lemma for SAT` | `a k-CNF in which each clause shares variables with at most 2**k/e - 1 other clauses is satisfiable; the Moser-Tardos algorithm (resample variables of an unsatisfied clause) finds a solution in expected polynomial time` |
| 483 | `660c09d0` | `Rule` | `Bounded-Occurrence k-SAT` | `a k-CNF in which every variable occurs at most 2**k/(e*k) times is satisfiable (each clause then meets fewer than 2**k/e others, local lemma); 3-SAT with at most 3 occurrences per variable is always satisfiable (Tovey), with at most 4 occurrences it is NP-complete` |
| 484 | `98073ab9` | `Rule` | `Renameable Horn and Backdoor Sets` | `formulas that become Horn after renaming variables are recognised in linear time (Lewis, Aspvall via 2-SAT); a strong backdoor set of size b into a tractable class gives a 2**b * poly algorithm; finding such a backdoor is fixed-parameter tractable for Horn and 2-CNF` |
| 485 | `0b165461` | `Rule` | `Parameterised and Structural Tractability` | `SAT is fixed-parameter tractable in treewidth of the primal graph (time 2**tw * poly), in incidence-graph treewidth and in clique-width of the incidence graph with larger exponents` |
| 486 | `4aa30b66` | `Rule` | `Resolution Width Algorithm` | `formulas with resolution width w are decided in n**O(w) time by generating all resolvents of width at most w (Ben-Sasson-Wigderson)` |


#### P06.C02 DPLL and CDCL Algorithms  (leaves 487..507, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 487 | `3e400462` | `Rule` | `DPLL Procedure` | `pick a branching variable after unit propagation and pure literal elimination, recurse on both truth values, backtrack chronologically (Davis-Putnam 1960, Davis-Logemann-Loveland 1962); worst-case 2**n leaves, equals tree-like resolution; machine-checked against brute force on 400 random instances` |
| 488 | `cd398fd3` | `Rule` | `Unit Propagation Watched Literals` | `the two-watched-literal scheme (Chaff, Moskewicz et al 2001) visits a clause only when a watched literal becomes false, giving amortised O(1) per falsified literal and no work on backtracking; counters are used for Horn linear time` |
| 489 | `1f042e42` | `Rule` | `CDCL Overview` | `conflict-driven clause learning interleaves decisions, propagation, conflict analysis by resolution on the implication graph producing an asserting clause, non-chronological backjumping, restarts, and clause database reduction (GRASP, Marques-Silva and Sakallah 1996; Chaff 2001; MiniSat 2003)` |
| 490 | `2d1cbc53` | `Rule` | `First UIP Learning` | `resolve the conflict clause backwards along the trail until exactly one literal of the current decision level remains (the first unique implication point); the learned clause is asserting and the backjump level is the second highest level in it (implemented and compared with brute force on 300 random 3-CNF instances; learned-clause count positive)` |
| 491 | `6bb6f57d` | `Rule` | `Conflict Clause Minimisation` | `recursive minimisation drops literals of the learned clause that are implied by the other literals through the implication graph (Sorensson-Biere 2009), and binary-implication strengthening shortens learned clauses further; both are standard in MiniSat-style solvers` |
| 492 | `4826fbab` | `Rule` | `VSIDS and Variants` | `variable activity is bumped on each conflict analysis and decays exponentially (MiniSat implements decay 0.95 by growing the bump increment by 1/0.95); the VMTF queue (Biere-Froehlich), learning rate branching (LRB) and CHB are alternatives` |
| 493 | `885e7d76` | `Rule` | `Phase Saving and Target Phases` | `assignments restored on backjump use the last assigned polarity (Pipatsrisawat-Darwiche 2007); target phases and rephasing bias the search towards the longest conflict-free assignment found` |
| 494 | `539ca6ee` | `Rule` | `Restart Policies` | `Luby sequence 1,1,2,1,1,2,4,... (unit times a base interval of about 100 conflicts), geometric (factor 1.5 or 2), and glucose-style dynamic restarts when the recent average LBD exceeds the long-term average by a factor 1/0.8; restarts are essential for heavy-tail runtime distribution behaviour` |
| 495 | `a95160d2` | `Rule` | `Learned Clause Management` | `the literal block distance (LBD, Audemard-Simon) of a clause counts distinct decision levels; clauses with LBD <= 2 are kept forever, the rest are deleted in tiers of activity every few thousand conflicts` |
| 496 | `21cc0ce2` | `Rule` | `Preprocessing and Inprocessing` | `bounded variable elimination, subsumption, self-subsuming resolution, blocked clause elimination, failed literal probing, equivalent literal substitution, vivification and covered clause elimination (SatELite, Een-Biere 2005); inprocessing interleaves them with search` |
| 497 | `d971daca` | `Rule` | `Look-Ahead Solvers` | `march-style solvers use look-ahead heuristics (reduction counts) and cubes; they excel on small hard combinatorial instances and are used for cube-and-conquer (Heule-Kullmann)` |
| 498 | `c5b332e8` | `Rule` | `Cube-and-Conquer` | `a look-ahead solver splits the formula into cubes (partial assignments) solved by CDCL in parallel; used for the Pythagorean triples and Schur number five proofs` |
| 499 | `d3edd33a` | `Rule` | `Proof Logging` | `DRAT proofs (Wetzler-Heule-Hunt) record the learned and deleted clauses and are checked by drat-trim or formally verified checkers; LRAT adds hints for linear-time checking; a proof of the Pythagorean triple problem was 200 TB uncompressed` |
| 500 | `870723d0` | `Rule` | `Parallel and Distributed SAT` | `portfolio solvers (different seeds, heuristics) and clause-sharing (limited by LBD and size) achieve super-linear speedups on some instances and little on others; cube-and-conquer scales to thousands of cores` |
| 501 | `cf82809b` | `Rule` | `SAT Competition Landscape` | `top solvers (Kissat, CaDiCaL, MapleSAT lineage, Glucose, Lingeling) win main track on industrial and crafted instances; instances with millions of variables and tens of millions of clauses are solved routinely` |
| 502 | `1fa3595e` | `Rule` | `Incremental SAT and Assumptions` | `solving under assumption literals (MiniSat interface) shares learned clauses across calls and returns a final conflict clause (an unsat core over assumptions); basis for MaxSAT core-guided search and bounded model checking` |
| 503 | `201c13be` | `Rule` | `Unsat Cores and MUS` | `a minimal unsatisfiable subset is a core with no unsatisfiable proper subset, found by deletion, insertion or dichotomic algorithms with O(m) SAT calls; QuickXplain and MARCO enumerate all MUSes and MCSes` |
| 504 | `198dc7d1` | `Rule` | `MaxSAT Algorithms` | `branch and bound with lower bounds (unit propagation based), core-guided algorithms (Fu-Malik, OLL, PM2), implicit hitting set and stratification; the weighted case is NP-hard to approximate within 7/8 + eps for Max-3-SAT` |
| 505 | `9657a2ab` | `Rule` | `AllSAT and Model Counting` | `#SAT solvers (sharpSAT, Cachet, d4) use component caching and CDCL with cached components; knowledge compilation to d-DNNF or OBDD gives counting in time linear in the compiled size` |
| 506 | `fe53ad83` | `Rule` | `Backbones and Satisfiability Phase Structure` | `the backbone of a formula is the set of literals true in every model; computed by n SAT calls with assumptions; random 3-SAT shows a jump in backbone size at the threshold` |
| 507 | `36d232b6` | `Rule` | `Davis-Putnam Versus DPLL` | `DP eliminates variables by resolution (space exponential), DPLL splits on variables (linear space, tree-like resolution); CDCL combines the linear-space trail with DAG-like resolution through learned clauses` |


#### P06.C03 Random k-SAT Thresholds  (leaves 508..519, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 508 | `984f6df3` | `Rule` | `Random k-SAT Model` | `m = alpha*n clauses chosen independently and uniformly among the 2**k * C(n,k) clauses with k distinct variables; alpha is the clause density (clause-to-variable ratio)` |
| 509 | `86e2fe00` | `Rule` | `Threshold Conjecture` | `there is a critical density alpha_k such that the formula is satisfiable with high probability for alpha < alpha_k and unsatisfiable with high probability for alpha > alpha_k (Friedgut 1999 proved a sharp threshold exists with a possibly n-dependent location alpha_k(n))` |
| 510 | `646b61df` | `Rule` | `2-SAT Threshold` | `alpha_2 = 1 exactly (Chvatal-Reed, Goerdt, Fernandez de la Vega 1992); the transition has a critical window of width n**(-1/3) (Bollobas-Borgs-Chayes-Kim-Wilson); at ratio 1 about 0.875 of instances with n = 300 are satisfiable (simulation), at 0.5 all and at 1.8 none` |
| 511 | `35f61583` | `Rule` | `3-SAT Threshold Value` | `alpha_3 is about 4.267 (numerical and 1RSB prediction 4.2667, Mertens-Mezard-Zecchina), rigorous bounds about 3.52 <= alpha_3 <= 4.49 (Kaporis-Kirousis-Lalas and Hajiaghayi-Sorkin lower bound; Diaz-Kaporis-Kemkes-Kirousis-Perez-Wormald upper bound; rounded values); the easy-hard peak of DPLL cost lies near 4.26 (Selman-Mitchell-Levesque 1996)` |
| 512 | `e04dd704` | `Rule` | `Small-n Simulation` | `with n = 30 variables and uniformly random 3-clauses the fraction of satisfiable instances in 30 trials was 1.00 at ratio 3.0, 0.67 at ratio 4.27 and 0.03 at ratio 5.5 (finite-size smoothing, machine-run)` |
| 513 | `0ccc8a68` | `Rule` | `k-SAT Threshold Values` | `numerical 1RSB estimates alpha_4 about 9.93, alpha_5 about 21.12, alpha_6 about 43.37, alpha_7 about 87.79, alpha_10 about 708.9 (Mertens-Mezard-Zecchina)` |
| 514 | `64b10c50` | `Rule` | `Large k Threshold` | `Ding-Sly-Sun proved alpha_k = 2**k * ln 2 - (1 + ln 2)/2 + o_k(1) for all large k (2015, proof of the satisfiability conjecture); earlier first-moment upper bound 2**k * ln 2 and second-moment lower bound 2**k * ln 2 - O(k) (Achlioptas-Peres, Achlioptas-Moore)` |
| 515 | `8e99681c` | `Rule` | `First-Moment Upper Bound` | `the expected number of solutions is 2**n * (1 - 2**(-k))**(alpha*n), which tends to 0 for alpha > ln 2 / (-ln(1 - 2**(-k))) (about 5.19 for k=3), so alpha_3 <= 5.19; sharper bounds use more refined arguments` |
| 516 | `1c1a611e` | `Rule` | `Algorithmic Thresholds` | `pure local algorithms (unit-clause, shortest-clause, WalkSAT) succeed up to roughly 2**k * ln k / k; the clustering/shattering of solution space starts around the same density; no polynomial algorithm is known to find solutions between that density and alpha_k` |
| 517 | `2efc0a13` | `Rule` | `Survey Propagation` | `message passing derived from the cavity method solves random 3-SAT instances with n = 10**6 at densities up to about 4.2 (Mezard-Parisi-Zecchina 2002), and has no guarantee on structured instances` |
| 518 | `cdfb1a61` | `Rule` | `Unsatisfiable Random Formulas Hardness` | `above the threshold resolution (hence DPLL and CDCL) needs 2**(Omega(n)) steps on random 3-CNF with m = Delta*n for large constant Delta (Chvatal-Szemeredi); whether any propositional proof system refutes random 3-CNF at constant density in polynomial size is open` |
| 519 | `c816a429` | `Rule` | `Random XOR-SAT Threshold` | `for random k-XOR-SAT the satisfiability threshold equals the 2-core emergence density; alpha_3 about 0.918 for k=3 (known exactly; Dubois-Mandler, Pittel-Sorkin), for 2-XOR-SAT it is 1/2` |


#### P06.C04 SMT Theories and Decision Procedures  (leaves 520..541, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 520 | `064dca6a` | `Rule` | `SMT Problem` | `decide satisfiability of a first-order formula where some symbols are interpreted by a fixed background theory (or combination of theories); quantifier-free fragments have names in SMT-LIB such as QF_UF, QF_IDL, QF_LRA, QF_LIA, QF_BV, QF_AX, QF_UFLIA, QF_AUFLIA, QF_NRA, QF_NIA, QF_FP and QF_S` |
| 521 | `d7c371b7` | `Rule` | `DPLL(T) Architecture` | `a CDCL SAT solver enumerates Boolean abstractions of theory atoms; a theory solver checks conjunctions of theory literals, returns explanations (theory lemmas), and optionally propagates implied literals (Nieuwenhuis-Oliveras-Tinelli 2006); the lazy approach beats eager bit-blasting on most arithmetic benchmarks` |
| 522 | `3627b5d3` | `Rule` | `Eager versus Lazy` | `eager reduction to SAT encodes the whole theory (bit-blasting for bit-vectors, Ackermannization for uninterpreted functions with n**2 constraints), lazy DPLL(T) calls the theory solver incrementally` |
| 523 | `a5ed72e1` | `Rule` | `Equality with Uninterpreted Functions EUF` | `decided by congruence closure in O(n log n) (Downey-Sethi-Tarjan, Nelson-Oppen); QF_UF with Booleans is NP-complete; Ackermann reduction replaces each f(x_i) by a variable and adds congruence constraints x_i = y_i implies f_i = f_j (quadratically many)` |
| 524 | `fab0143a` | `Rule` | `Difference Logic IDL and RDL` | `atoms x - y <= c; satisfiability of a conjunction iff the constraint graph has no negative cycle, checked by Bellman-Ford in O(n*m) or incremental algorithms; QF_IDL with Booleans is NP-complete` |
| 525 | `78518ad1` | `Rule` | `Linear Real Arithmetic LRA` | `the general simplex algorithm with bounds on variables (Dutertre-de Moura 2006) decides conjunctions of linear constraints, exponential in the worst case but fast in practice, with rational numbers and infinitesimals for strict inequalities (delta-rationals); Fourier-Motzkin elimination is doubly exponential in the worst case; polynomial complexity via ellipsoid and interior point methods` |
| 526 | `cd10971c` | `Rule` | `Linear Integer Arithmetic LIA` | `NP-complete for conjunctions (Borosh-Treybig, Papadimitriou polynomial bounds on solution size); solved by branch and bound, cutting planes (Gomory), the omega test, and bounded-variable elimination with cuts; solvers combine simplex with cuts and branching` |
| 527 | `eba69189` | `Rule` | `Bit-Vector Theory BV` | `fixed-width machine arithmetic; NP-complete with unary-encoded widths and NEXPTIME-complete with binary-encoded widths for the quantifier-free fragment with arbitrary bit-width parameters; solved by bit-blasting to SAT with rewriting and word-level propagation` |
| 528 | `3e73cc1f` | `Rule` | `Array Theory` | `read-over-write axioms select(store(a,i,v),j) = if i = j then v else select(a,j), extensionality a = b iff select(a,i) = select(b,i) for all i; the quantifier-free theory is NP-complete and decided by lemma-on-demand` |
| 529 | `716126a4` | `Rule` | `Nonlinear Real Arithmetic NRA` | `decidable by Tarski (CAD, doubly exponential in the number of variables); CAD and virtual substitution, incremental linearisation and interval constraint propagation are the practical algorithms; QF_NRA is in PSPACE (Canny)` |
| 530 | `355774cf` | `Rule` | `Nonlinear Integer Arithmetic NIA` | `undecidable (Matiyasevich-Davis-Putnam-Robinson) so solvers are incomplete (bit-blasting with bounds, linearisation)` |
| 531 | `20a6d5a5` | `Rule` | `Floating-Point Theory` | `IEEE 754 operations with all rounding modes are decided by reduction to bit-vectors through symbolic circuits (adders, multipliers, dividers, square root, fused multiply-add, conversions), which makes multiplication and division the dominant cost` |
| 532 | `e39deefb` | `Rule` | `String Theory with Length Constraints` | `word equations are decidable (Makanin 1977) in PSPACE (Plandowski 1999); word equations with length constraints and regular constraints are decidable for large fragments but the general problem is open; practical solvers use automata and lazy case splitting` |
| 533 | `6f417526` | `Rule` | `Nelson-Oppen Combination` | `for theories over disjoint signatures that are stably infinite, the union is decidable if each is; iterate: each solver purifies its literals, the solvers exchange implied equalities between shared variables (convex theories) or case-split on arrangements of shared variables (non-convex theories); complexity is polynomial overhead for convex theories and exponential in the number of shared variables otherwise` |
| 534 | `f1b4859f` | `Rule` | `Convexity and Stable Infiniteness` | `a theory is convex if any disjunction of equalities implied by a conjunction of literals implies one of the disjuncts; EUF and LRA are convex, LIA and arrays are not; stable infiniteness holds for theories with infinite models, but bit-vectors (finite) are not stably infinite, which requires other combination methods` |
| 535 | `f88ede90` | `Rule` | `Model-Based Theory Combination` | `instead of deducing all implied equalities, each theory solver proposes a model and equalities true in the model are tried lazily (de Moura-Bjorner 2008); Z3 uses it with a relevancy filter and E-matching for quantified formulas` |
| 536 | `ecacabc3` | `Rule` | `Shostak and Polite Combination` | `Shostak's method combines canonizers and solvers; polite theories (Ranise-Ringeissen-Zarba) allow combination with finite-domain theories such as bit-vectors` |
| 537 | `b9958846` | `Rule` | `Quantifier Instantiation` | `E-matching on triggers, model-based quantifier instantiation (MBQI), conflict-based instantiation, and syntax-guided synthesis; quantified formulas over linear arithmetic with uninterpreted functions are undecidable in general, but effectively propositional logic (BSR) with uninterpreted symbols is decidable` |
| 538 | `1eb29c0d` | `Rule` | `Effectively Propositional Logic EPR` | `the Bernays-Schonfinkel-Ramsey class with uninterpreted predicates, NEXPTIME-complete, solved by instantiation over the Herbrand universe of constants` |
| 539 | `ca1eb454` | `Rule` | `SMT-LIB Standard` | `logics are named by combination (QF_ for quantifier-free, then theory letters: A arrays, UF uninterpreted functions, BV bit-vectors, IDL difference logic, LIA integer linear, LRA real linear, NIA, NRA nonlinear, FP floating point, S strings); the benchmark library has hundreds of thousands of benchmarks and SMT-COMP ranks solvers yearly` |
| 540 | `ce6e2a8a` | `Rule` | `Z3, CVC5, Yices and MathSAT Features` | `DPLL(T) with theory propagation, incremental solving with push and pop, unsat cores, proof production, interpolation (Craig) from refutation proofs, model generation and optimisation (OptiMathSAT, Z3 Optimize) are standard` |
| 541 | `142a8cf0` | `Rule` | `Craig Interpolation in SMT` | `interpolants are extracted from resolution proofs (McMillan, Pudlak) in linear time in the proof size for propositional logic and for EUF, LRA, LIA with cuts; used for model checking (interpolation-based model checking, IC3 and PDR)` |


### Part P07 — TYPE THEORY AND THE CURRY-HOWARD CORRESPONDENCE  (leaves 542..593)


#### P07.C01 Simply Typed Lambda Calculus  (leaves 542..557, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 542 | `0a498e9f` | `Rule` | `Types and Terms: types are base types and arrow types a` | `b (right associative); terms are variables, abstraction lambda x:a. M and application M N; typing judgement Gamma \|- M : a with rules var, abs (from Gamma, x:a \|- M : b infer Gamma \|- lambda x:a. M : a -> b) and app` |
| 543 | `32673c31` | `Rule` | `Beta and Eta Reduction` | `(lambda x. M) N reduces to M[x := N]; eta: lambda x. M x equals M if x not free in M; the reduction is confluent (Church-Rosser)` |
| 544 | `514076e0` | `Rule` | `Subject Reduction` | `if Gamma \|- M : a and M reduces to N then Gamma \|- N : a (types are preserved by reduction)` |
| 545 | `a605ab9f` | `Rule` | `Strong Normalization` | `every well-typed simply typed term has no infinite reduction sequence (Tait 1967 by computability predicates); the length of normalisation sequences is non-elementary in the term size (Statman, Schwichtenberg)` |
| 546 | `bc92151d` | `Rule` | `Typability and Inhabitation` | `type checking and type inference for simply typed lambda calculus are decidable (linear time via unification for inference; principal types exist, Hindley); inhabitation (is there a closed term of type a) is PSPACE-complete (Statman 1979) and equals provability in intuitionistic implicational logic` |
| 547 | `2709c5d2` | `Rule` | `Principal Types (machine-checked by unification): I : a` | `a; K : a -> b -> a; S : (a -> b -> c) -> (a -> b) -> a -> c; B : (b -> c) -> (a -> b) -> a -> c; C : (a -> b -> c) -> b -> a -> c; Church numeral two : (a -> a) -> a -> a` |
| 548 | `b82c3b61` | `Rule` | `Self-Application Untypable: omega = lambda x. x x has no simple type (occurs check fails: a = a` | `b), hence Omega = omega omega and the Y combinator are untypable in simply typed lambda calculus` |
| 549 | `11ae093a` | `Rule` | `Curry-Howard Correspondence Table: types correspond to propositions, programs to proofs, beta reduction to normalisation of proofs, implication to function type a` | `b, conjunction to product a x b, disjunction to sum a + b, true to unit, false to empty type, negation not a to a -> false` |
| 550 | `ba4c8d15` | `Rule` | `Propositions as Types for Quantifiers` | `forall x:A. B(x) corresponds to the dependent product Pi x:A. B(x), exists x:A. B(x) to the dependent sum Sigma x:A. B(x); equality to the identity type` |
| 551 | `d551a946` | `Rule` | `Classical Logic and Control` | `Peirce's law corresponds to the control operator call/cc (Griffin 1990), double negation translation to continuation-passing style, excluded middle to catching a continuation` |
| 552 | `9532cdfc` | `Rule` | `Combinatory Logic` | `S and K combinators suffice to define every lambda term (bracket abstraction), with S K K = I; typed S, K axioms are the Hilbert axioms A2, A1 of implicational logic` |
| 553 | `c91b1107` | `Rule` | `Lambda Calculus Fixed Points` | `Y = lambda f. (lambda x. f(x x))(lambda x. f(x x)) satisfies Y f = f(Y f) in the untyped calculus; typed systems with a fixed point operator are inconsistent as logics` |
| 554 | `0052ca96` | `Rule` | `Church Encodings: numerals n = lambda f x. f**n x have type (a` | `a) -> a -> a, booleans true = lambda a b. a and false = lambda a b. b; pairs, sums and lists need System F; the numeric functions definable by simply typed terms on Church numerals are the extended polynomials (Schwichtenberg 1975)` |
| 555 | `b35dbbb9` | `Rule` | `Normalization by Evaluation` | `compute the normal form of a typed term by interpreting it in a model and reading back; used in Agda, Coq and Lean for definitional equality` |
| 556 | `c3519c26` | `Rule` | `Simply Typed Calculus With Products and Sums` | `adding pairs, projections, injections and case gives the full intuitionistic propositional logic by Curry-Howard; beta-eta equality with sums needs permutative conversions and is decidable (Ghani 1995)` |
| 557 | `f5091a55` | `Rule` | `Extensional Equality of Typed Terms` | `beta-eta equality of simply typed terms is decidable but non-elementary (Statman 1979); Friedman's completeness theorem says it coincides with equality in the full set-theoretic model over infinite base sets` |


#### P07.C02 Polymorphism and Dependent Types  (leaves 558..573, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 558 | `64f4558e` | `Rule` | `System F` | `polymorphic lambda calculus with forall a. type quantification (Girard, Reynolds); strongly normalizing, and its strong normalization implies the consistency of second-order arithmetic (and is not provable in it); Curry-style type inference (typability) and type checking are undecidable (Wells 1994), Church-style explicitly typed checking is decidable` |
| 559 | `dc92106e` | `Rule` | `Hindley-Milner` | `let-polymorphism with prenex type schemes; type inference by algorithm W or J is complete and principal (Damas-Milner 1982) and DEXPTIME-complete (Kfoury-Tiuryn-Urzyczyn, Mairson 1990) because of exponentially large types in nested lets` |
| 560 | `9340b197` | `Rule` | `Lambda Cube` | `eight systems built from three dimensions (polymorphism, type operators, dependent types) from simply typed lambda calculus to the Calculus of Constructions (Barendregt); all are strongly normalizing` |
| 561 | `51022aae` | `Rule` | `Calculus of Constructions` | `Coquand-Huet system with dependent products and a sort Prop, impredicative; extended with inductive types gives the Calculus of Inductive Constructions of Coq and Lean` |
| 562 | `4bf67a2b` | `Rule` | `Martin-Lof Type Theory` | `types Pi, Sigma, identity, W, universes, with judgements for type formation, term formation, and equalities; intensional versus extensional type theory (extensional equality reflection makes type checking undecidable)` |
| 563 | `3aff59f7` | `Rule` | `Girard Paradox` | `the inconsistency of the impredicative universe Type : Type (Girard 1972, Hurkens simplification); it breaks consistency of the proof-as-programs interpretation and forces universe hierarchies` |
| 564 | `6f7c7ee7` | `Rule` | `Universes and Predicativity` | `a cumulative hierarchy Type_0 : Type_1 : ... avoids the paradox; Prop impredicative versus Set predicative in Coq; large elimination of inductive predicates is restricted for consistency (proof irrelevance)` |
| 565 | `c82bcf12` | `Rule` | `Inductive Types and Recursion` | `formation, introduction, elimination (recursor) and computation rules; strictly positive occurrences guarantee consistency and normalisation; examples nat, list, vectors indexed by length, accessibility predicates for well-founded recursion` |
| 566 | `edbde43f` | `Rule` | `Homotopy Type Theory` | `univalence axiom (equivalent types are equal), higher inductive types, and the interpretation of types as spaces; identity types are path spaces and Voevodsky's univalence makes Type a univalent universe (cubical type theory gives it computational content)` |
| 567 | `bf5c0909` | `Rule` | `Proof Assistants and Foundations` | `Coq and Lean (CIC), Agda and Idris (Martin-Lof with dependent pattern matching), Isabelle/HOL (simple type theory), HOL Light, ACL2 (first-order logic with induction)` |
| 568 | `8a3f20a4` | `Rule` | `Realizability and Extraction` | `a constructive proof of forall x exists y P(x,y) yields a program computing y from x by Kleene realizability or the Curry-Howard reading; Coq extraction erases the Prop-valued parts to OCaml, Haskell or Scheme` |
| 569 | `3f8202d0` | `Rule` | `Linear Types and Resource Logic` | `linear lambda calculus without weakening and contraction corresponds to the multiplicative linear logic proofs; Rust ownership and session types are applications at the definition level` |
| 570 | `9cba93d7` | `Rule` | `Modal Types` | `S4 box corresponds to staged computation (box a as code of type a), necessity to closed code (Davies-Pfenning); monads correspond to a lax modality (Moggi)` |
| 571 | `ba1f24d6` | `Rule` | `Session Types and Behavioural Types` | `typing of channels by linear logic propositions (Caires-Pfenning) gives deadlock freedom by construction` |
| 572 | `b56e3bdf` | `Rule` | `Refinement Types and Liquid Types` | `types with predicates {x:int \| x > 0} checked by SMT solver validity queries; subtyping reduces to validity of implications in quantifier-free arithmetic with uninterpreted functions` |
| 573 | `346a151e` | `Rule` | `Gradual Types and Contracts` | `dynamically checked casts with blame; the gradually guaranteed property states that adding type annotations does not change the behaviour of programs unless a cast fails` |


#### P07.C03 Non-Classical and Substructural Logics  (leaves 574..593, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 574 | `52fa0563` | `Rule` | `Linear Logic Connectives` | `multiplicatives tensor and par, additives with (and) and plus (or), exponentials ! (of course) and ? (why not), units 1, bottom, top, 0, linear implication A -o B = (A perp) par B; negation is an involution, proofs are resource-sensitive (Girard 1987)` |
| 575 | `5310c826` | `Rule` | `Linear Logic Complexity` | `multiplicative linear logic MLL is NP-complete, MALL is PSPACE-complete, full propositional linear logic LL is undecidable (Lincoln-Mitchell-Scedrov-Shankar 1990), and the affine and relevant fragments have varying decidability` |
| 576 | `fe3f345e` | `Rule` | `Relevance Logic` | `the logic R (relevant implication) rejects p implies (q implies p) (weakening) and ex falso; R is undecidable (Urquhart 1984) while the implicational fragment of R is decidable (Kripke, Belnap-Wallace)` |
| 577 | `f98bb2d1` | `Rule` | `Lambek Calculus` | `sequent calculus without weakening, contraction and exchange, with left and right division / and backslash; used for categorial grammar; the associative Lambek calculus is NP-complete (Pentus 2006) and generates exactly context-free languages (Pentus 1993)` |
| 578 | `81a7fb89` | `Rule` | `Many-Valued Logics` | `Kleene K3 strong (values 0, 1/2, 1, with min, max, 1-x), Lukasiewicz L3 with implication min(1, 1 - x + y), Godel logic with implication y if x > y else 1, product logic; Lukasiewicz infinite-valued logic is complete for MV-algebras (Chang) and its tautologies are coNP-complete` |
| 579 | `46b5928d` | `Rule` | `Fuzzy t-Norm Logics` | `connectives defined by a continuous t-norm and its residuum; the basic logic BL (Hajek) is complete for BL-algebras; the three prominent t-norms are minimum (Godel), product, and Lukasiewicz max(0, x + y - 1)` |
| 580 | `d50ba4f1` | `Rule` | `Belnap Four-Valued Logic` | `values true, false, both, neither (FDE, first-degree entailment) handles inconsistent or incomplete information without explosion; logic of bilattices` |
| 581 | `72baf508` | `Rule` | `Paraconsistent Logics` | `logics in which a contradiction does not entail everything (da Costa C systems, LP of Priest with truth values t, f and both); disjunctive syllogism and ex falso fail in LP` |
| 582 | `6daf526b` | `Rule` | `Non-Monotonic Reasoning` | `default logic (Reiter), circumscription (McCarthy), autoepistemic logic and answer set programming allow conclusions to be retracted; stable model semantics (Gelfond-Lifschitz) computes answer sets of logic programs, existence is NP-complete for normal programs` |
| 583 | `7e70d8ee` | `Rule` | `Answer Set Programming` | `solving normal logic programs under stable model semantics via SAT with loop formulas (Lin-Zhao) or unfounded sets (clasp); an answer set exists test is NP-complete, brave reasoning for disjunctive programs is Sigma_2^p-complete` |
| 584 | `d40a3cf2` | `Rule` | `Description Logics` | `ALC (attributive language with complement) is a notational variant of multi-modal logic K and is EXPTIME-complete for TBox satisfiability; SHOIN(D) underlies OWL-DL (NEXPTIME-complete), SROIQ underlies OWL 2 DL (2NEXPTIME-complete), the lightweight EL (P-complete) and DL-Lite (AC0 query rewriting) families underlie OWL 2 profiles` |
| 585 | `1fb0e55b` | `Rule` | `Logic Programming and Datalog` | `Datalog (Horn clauses with no function symbols) evaluates in polynomial time in data (P-complete), with stratified negation, well-founded semantics and fixpoint semantics via the immediate consequence operator T_P (least fixed point equals least Herbrand model)` |
| 586 | `950926b8` | `Rule` | `Situation Calculus and Event Calculus` | `first-order (and second-order) action formalisms with the frame problem solved by successor-state axioms (Reiter) or circumscription` |
| 587 | `ba939a8c` | `Rule` | `Epistemic and Doxastic Logic` | `knowledge K_a satisfies S5 (veridical, introspective) and belief B_a satisfies KD45; common knowledge C is the transitive closure of the union of the agents' accessibilities; the coordinated attack problem shows common knowledge cannot be attained over unreliable channels (Halpern-Moses)` |
| 588 | `fe21df1b` | `Rule` | `Public Announcement Logic` | `dynamic epistemic logic with [A!]B read as after announcing A, B holds; as expressive as epistemic logic without common knowledge (reduction axioms) but exponentially more succinct` |
| 589 | `b3d2a3b9` | `Rule` | `Deontic Logic` | `obligation O as a modality in KD (O A implies not O not A); the contrary-to-duty paradoxes (Chisholm) show limits of standard deontic logic, dyadic deontic logic and STIT logic are refinements` |
| 590 | `902ff5d7` | `Rule` | `Separation Logic and Hoare Logic` | `separation logic adds the separating conjunction * and the magic wand -* to Hoare logic for reasoning about heaps (O'Hearn-Reynolds); the frame rule {P} C {Q} implies {P * R} C {Q * R}; entailment in the symbolic-heap fragment is decidable in polynomial time for lists and undecidable with the wand and general quantifiers` |
| 591 | `bee07b0d` | `Rule` | `Boolean Algebra Link` | `the Lindenbaum-Tarski algebra of classical propositional logic is a free Boolean algebra; for IPC it is a free Heyting algebra, for S4 an interior algebra; algebraic completeness theorems follow` |
| 592 | `4cfb8f94` | `Rule` | `Stone and Priestley Dualities` | `Boolean algebras are dual to Stone spaces (compact totally disconnected Hausdorff), Heyting algebras to Esakia spaces; models of propositional logic are ultrafilters, compactness is the compactness of the Stone space` |
| 593 | `d5ecac35` | `Rule` | `Topological Semantics` | `S4 is complete for topological interior (Tarski-McKinsey), for the real line, the rationals and every dense-in-itself separable metric space (McKinsey-Tarski); intuitionistic logic is complete for open sets of R, with truth value an open set` |


### Part P08 — CLASSICAL ARGUMENT FORMS, INTUITIONISTIC THEOREM TABLES AND MODAL REDUCTIONS  (leaves 594..659)


#### P08.C01 Aristotelian Syllogisms  (leaves 594..598, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 594 | `633541bb` | `Rule` | `Syllogism Structure` | `a categorical syllogism has major premise (middle term M, predicate term P), minor premise (subject term S, M) and conclusion S-P, each of form A (all X are Y), E (no X is Y), I (some X is Y) or O (some X is not Y); four figures by the position of M give 4*64 = 256 forms (enumerated by brute force over Venn-region models)` |
| 595 | `09a6a1ae` | `Rule` | `Valid Syllogisms Count` | `exactly 15 forms are valid without existential import (modern reading) and 24 with existential import (all three terms non-empty); the 9 extra forms are the weakened (subaltern) moods (machine-checked)` |
| 596 | `4d2208e4` | `Rule` | `Existential Import` | `under the modern reading A and E statements make no existence claim, so the 9 weakened forms (Barbari, Celaront, Cesaro, Camestros, Darapti, Felapton, Bramantip, Camenos, Fesapo) fail when a term is empty` |
| 597 | `f63e94fb` | `Rule` | `Square of Opposition` | `A and E are contraries (not both true), I and O subcontraries (not both false), A and O contradictories, E and I contradictories; under the modern reading only the contradictory relations survive` |
| 598 | `f59e722a` | `Rule` | `Syllogism Mnemonic` | `the vowels in the medieval names give the mood and the initial consonant B, C, D, F names the figure-1 mood to which the form reduces by conversion (s, p, m, c letters)` |


#### P08.C02 Valid Syllogistic Forms  (leaves 599..622, 24 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Figure 1 (M-P, S-M)** | |
| 599 | `c61c9baf` | `Row` | `Barbara AAA` | `all M are P, all S are M, so all S are P` |
| 600 | `411e7d3e` | `Row` | `Celarent EAE` | `no M is P, all S are M, so no S is P` |
| 601 | `c4a8d33b` | `Row` | `Darii AII` | `all M are P, some S is M, so some S is P` |
| 602 | `d61925c9` | `Row` | `Ferio EIO` | `no M is P, some S is M, so some S is not P` |
| 603 | `bb7c988f` | `Row` | `Barbari AAI` | `weakened Barbara; valid only with existential import` |
| 604 | `479ddf9a` | `Row` | `Celaront EAO` | `weakened Celarent; valid only with existential import` |
| | | | **Figure 2 (P-M, S-M)** | |
| 605 | `b2223ca1` | `Row` | `Cesare EAE` | `no P is M, all S are M, so no S is P` |
| 606 | `24abe713` | `Row` | `Camestres AEE` | `all P are M, no S is M, so no S is P` |
| 607 | `cd167d44` | `Row` | `Festino EIO` | `no P is M, some S is M, so some S is not P` |
| 608 | `77932a26` | `Row` | `Baroco AOO` | `all P are M, some S is not M, so some S is not P` |
| 609 | `9aadfc8c` | `Row` | `Cesaro EAO and Camestros AEO` | `weakened Cesare and Camestres (existential import)` |
| | | | **Figure 3 (M-P, M-S)** | |
| 610 | `c85d69ce` | `Row` | `Datisi AII` | `all M are P, some M is S, so some S is P` |
| 611 | `7f18b07a` | `Row` | `Disamis IAI` | `some M is P, all M are S, so some S is P` |
| 612 | `0b76c5ee` | `Row` | `Ferison EIO` | `no M is P, some M is S, so some S is not P` |
| 613 | `5140afa2` | `Row` | `Bocardo OAO` | `some M is not P, all M are S, so some S is not P` |
| 614 | `929508b2` | `Row` | `Darapti AAI and Felapton EAO` | `the weakened forms; need M non-empty (existential import)` |
| | | | **Figure 4 (P-M, M-S)** | |
| 615 | `0a788290` | `Row` | `Camenes AEE` | `all P are M, no M is S, so no S is P` |
| 616 | `f2c3ebbb` | `Row` | `Dimaris IAI` | `some P is M, all M are S, so some S is P` |
| 617 | `f967530f` | `Row` | `Fresison EIO` | `no P is M, some M is S, so some S is not P` |
| 618 | `acff73cb` | `Row` | `Bramantip AAI, Camenos AEO and Fesapo EAO` | `the weakened forms (existential import)` |
| | | | **Invalid patterns** | |
| 619 | `790c3bf2` | `Row` | `Undistributed middle` | `all P are M, all S are M, so all S are P is invalid (cats and dogs are mammals)` |
| 620 | `b8124264` | `Row` | `Illicit major or minor` | `a term distributed in the conclusion but not in its premise is invalid` |
| 621 | `a6f47b87` | `Row` | `Exclusive premises` | `two negative premises prove nothing; two particular premises prove nothing` |
| 622 | `7fffc6a3` | `Row` | `Rules of validity` | `the middle term is distributed at least once; a term distributed in the conclusion is distributed in its premise; a negative conclusion needs exactly one negative premise; a particular conclusion needs a particular premise (unless existential import)` |


#### P08.C03 Intuitionistic Provability Table  (leaves 623..652, 30 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Intuitionistically provable (forced in every Kripke model up to 3 worlds; standard IPC theorems)** | |
| 623 | `6c9f6406` | `Row` | `Introduction of double negation` | `p implies not not p` |
| 624 | `f26e87ba` | `Row` | `Triple negation` | `not not not p implies not p, hence not p iff not not not p` |
| 625 | `e8d84e57` | `Row` | `Contraposition` | `(p implies q) implies (not q implies not p)` |
| 626 | `7a9cf5f0` | `Row` | `Non-contradiction` | `not (p and not p)` |
| 627 | `c7116a73` | `Row` | `Disjunctive syllogism with negation` | `((p or q) and not p) implies q` |
| 628 | `5a25a378` | `Row` | `Or to implication` | `(not p or q) implies (p implies q)` |
| 629 | `9697c703` | `Row` | `Excluded middle refuted` | `not not (p or not p)` |
| 630 | `5d358080` | `Row` | `De Morgan for or` | `not (p or q) iff (not p and not q)` |
| 631 | `4b85a8bd` | `Row` | `De Morgan, valid half` | `(not p or not q) implies not (p and q)` |
| 632 | `bed3fd98` | `Row` | `Distributivity` | `p and (q or r) iff (p and q) or (p and r)` |
| 633 | `eead97c8` | `Row` | `Exportation` | `((p and q) implies r) iff (p implies (q implies r))` |
| 634 | `77a7fb65` | `Row` | `Or on the left` | `((p or q) implies r) iff ((p implies r) and (q implies r))` |
| 635 | `b45ce93d` | `Row` | `Double negation of implication` | `not not (p implies q) implies (not not p implies not not q)` |
| 636 | `4813321b` | `Row` | `Double negation of and` | `not not (p and q) iff (not not p and not not q)` |
| 637 | `5468cbf8` | `Row` | `Not p from p implies not p` | `(p implies not p) implies not p` |
| 638 | `19d744eb` | `Row` | `Glivenko instance` | `not not (((p implies q) implies p) implies p) (Peirce under a double negation)` |
| | | | **Not intuitionistically provable (refuted in a Kripke model of at most 3 worlds)** | |
| 639 | `34f4b27a` | `Row` | `Excluded middle` | `p or not p` |
| 640 | `6385c6ac` | `Row` | `Double negation elimination` | `not not p implies p` |
| 641 | `6535533d` | `Row` | `Peirce's law` | `((p implies q) implies p) implies p` |
| 642 | `e55de38b` | `Row` | `De Morgan converse` | `not (p and q) implies (not p or not q)` |
| 643 | `5b071c12` | `Row` | `Contraposition converse` | `(not q implies not p) implies (p implies q)` |
| 644 | `92161f37` | `Row` | `Implication to disjunction` | `(p implies q) implies (not p or q)` |
| 645 | `c05e1706` | `Row` | `Weak excluded middle` | `not p or not not p (valid in KC only)` |
| 646 | `ec2de9a2` | `Row` | `Dummett linearity` | `(p implies q) or (q implies p) (valid in LC only)` |
| 647 | `8c652878` | `Row` | `Negated implication` | `not (p implies q) implies (p and not q)` |
| 648 | `0157d7ec` | `Row` | `Implication splitting` | `((p and q) implies r) implies ((p implies r) or (q implies r))` |
| | | | **Classical-only quantifier laws** | |
| 649 | `efcd91d6` | `Row` | `Quantifier De Morgan` | `not forall x A implies exists x not A is not intuitionistically provable; exists x not A implies not forall x A is` |
| 650 | `21e4d82c` | `Row` | `Drinker formula` | `exists x (P(x) implies forall y P(y)) is not intuitionistic; classical` |
| 651 | `958ef04d` | `Row` | `Double negation shift` | `forall x not not A(x) implies not not forall x A(x) is classically valid and not provable intuitionistically (nor in Heyting arithmetic)` |
| 652 | `141ee749` | `Row` | `Independence of premise` | `(not A implies exists x B(x)) implies exists x (not A implies B(x)) is not intuitionistic` |


#### P08.C04 Modal Reduction Laws  (leaves 653..659, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 653 | `b4eb57aa` | `Rule` | `S4 Reduction Laws` | `in S4 box box A iff box A and diamond diamond A iff diamond A, hence only 7 distinct positive modalities remain: identity, box, diamond, box diamond, diamond box, box diamond box, diamond box diamond (checked by function equality on all reflexive transitive frames up to 4 worlds and all subsets; 14 with negation)` |
| 654 | `c9a75933` | `Rule` | `S5 Reduction Laws` | `in S5 every iterated modality reduces to identity, box or diamond (3 positive modalities, 6 with negation); box diamond A iff diamond A, diamond box A iff box A (checked on all frames up to 4 worlds)` |
| 655 | `cb058e59` | `Rule` | `K Has Infinitely Many Modalities` | `in K the strings box**n and diamond**n are pairwise non-equivalent, so there are infinitely many distinct modalities; KT also has infinitely many` |
| 656 | `c60ce970` | `Rule` | `S5 Theorems` | `in S5 diamond box A implies box A, box (diamond A implies B) iff (diamond A implies box B), and every modal formula is equivalent to one of modal depth at most 1 (first-degree normal form); in S4 the law box diamond box diamond A iff box diamond A holds` |
| 657 | `9cf56c2c` | `Rule` | `Provability Logic GL Facts` | `GL proves box A implies box box A (axiom 4 is derivable from the Lob axiom) and does not prove box A implies A; by the de Jongh-Sambin fixed point theorem every formula with the variable p only under boxes has a unique fixed point up to GL-equivalence, e.g. p iff box p has fixed point true (Lob) and p iff not box p has fixed point not box false (Godel sentence equivalent to consistency)` |
| 658 | `5c18f954` | `Rule` | `Godel-McKinsey-Tarski Translation` | `prefixing box to every atom and to every implication (and translating the connectives homomorphically) embeds IPC into S4 and into Grz: IPC proves A iff S4 proves tr(A) iff Grz proves tr(A); S4 and its extensions up to Grz are the modal companions of IPC` |
| 659 | `ec5b58f4` | `Rule` | `Prior Tense Logic` | `tense logic K_t has operators G (always in the future), H (always in the past), F and P with the connecting axioms A implies G P A and A implies H F A; it is complete for all frames, and adding transitivity, linearity and density axioms characterises the orders of time` |


### Part P09 — FIRST-ORDER AXIOM SYSTEMS, PARADOXES AND PROOF STRATEGIES  (leaves 660..798)


#### P09.C01 Standard First-Order Axiom Systems  (leaves 660..679, 20 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Order and lattice theories** | |
| 660 | `d41f5c72` | `Row` | `Partial order` | `reflexive, antisymmetric, transitive (3 universal axioms); strict partial order: irreflexive and transitive` |
| 661 | `983b564f` | `Row` | `Total order` | `partial order plus totality x <= y or y <= x; the finite total orders are axiomatised up to size by cardinality sentences` |
| 662 | `5a60be6e` | `Row` | `Dense linear order without endpoints DLO` | `total order plus density (x < y implies exists z, x < z < y) plus no least and no greatest element; complete, aleph_0-categorical, quantifier elimination` |
| 663 | `8b573e05` | `Row` | `Lattice` | `two binary operations meet and join, associative, commutative, absorption (6 equations); bounded lattice adds 0 and 1` |
| 664 | `153a2eb9` | `Row` | `Boolean algebra` | `a complemented distributive lattice; finitely axiomatisable by equations; atomless Boolean algebras form a complete theory` |
| | | | **Algebraic theories** | |
| 665 | `f57f458d` | `Row` | `Groups` | `associativity, identity e, inverse (3 axioms in the language {*, e, inverse}); the class is a variety, abelian groups add commutativity; torsion-free is an infinite axiom set` |
| 666 | `8c7ddae8` | `Row` | `Rings and fields` | `commutative ring axioms plus 1 != 0 and every non-zero element invertible (fields); fields of characteristic p add p = 0, characteristic zero adds the infinite set n != 0` |
| 667 | `676e130f` | `Row` | `Ordered fields and RCF` | `ordered field plus every positive element is a square plus every odd-degree polynomial has a root (infinite schema); real closed field theory has quantifier elimination, is complete and decidable` |
| 668 | `97eacf4e` | `Row` | `Algebraically closed fields ACF` | `fields plus a schema asserting every monic polynomial of degree n >= 1 has a root; ACF_p complete for p prime or 0; not finitely axiomatisable` |
| 669 | `28e40b70` | `Row` | `Vector spaces over a field F` | `abelian group axioms plus a unary scalar operation for each element of F; the theory of infinite vector spaces over F is complete (categorical in all infinite cardinals above card(F))` |
| 670 | `72053dfc` | `Row` | `Graphs` | `a symmetric irreflexive binary relation; the theory of random graphs is axiomatised by the extension axioms (for finite disjoint sets U, V exists z adjacent to all of U and none of V)` |
| | | | **Arithmetic and set theories** | |
| 671 | `c47d606e` | `Row` | `Peano arithmetic` | `0 is not a successor, successor injective, recursive axioms for + and *, plus the induction schema over all formulas; not finitely axiomatisable (Ryll-Nardzewski)` |
| 672 | `7b7aa164` | `Row` | `Robinson arithmetic Q` | `7 axioms, finite, no induction; weakest essentially undecidable theory in standard use` |
| 673 | `9f701da6` | `Row` | `Presburger arithmetic` | `0, successor, + with induction schema (no multiplication); complete and decidable` |
| 674 | `5cba73f4` | `Row` | `Zermelo-Fraenkel ZF` | `extensionality, foundation (regularity), pairing, union, power set, infinity, separation schema, replacement schema; ZFC adds the axiom of choice; not finitely axiomatisable (reflection principle, Montague and Levy)` |
| 675 | `a0735aee` | `Row` | `Von Neumann-Bernays-Godel NBG` | `finitely axiomatisable class theory conservative over ZFC for set-theoretic statements; Morse-Kelley is stronger` |
| 676 | `8eea3bed` | `Row` | `Second-order PA and ZFC2` | `categorical (Dedekind, Zermelo quasi-categoricity) with full semantics but with no complete deductive system` |
| | | | **Facts about axiomatisability** | |
| 677 | `3758319b` | `Row` | `Finite axiomatisability` | `groups, rings, fields, DLO, Boolean algebras, Q and NBG have finite axiomatisations; PA (Ryll-Nardzewski), ZFC (reflection), ACF_p and RCF (compactness) are not finitely axiomatisable` |
| 678 | `294a6203` | `Row` | `Complete theories` | `ACF_p, RCF, DLO, the theory of the random graph, Presburger arithmetic and true arithmetic Th(N) are complete; PA, ZFC and group theory are not` |
| 679 | `f0ad3a84` | `Row` | `Conservativity and relative consistency` | `adding a defined symbol is conservative; NBG is conservative over ZF; Con(ZF) implies Con(ZFC) (Godel's constructible universe) and Con(ZFC + not CH) (Cohen forcing)` |


#### P09.C02 Paradoxes and Resolutions  (leaves 680..698, 19 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Set-theoretic paradoxes** | |
| 680 | `decc007e` | `Row` | `Russell paradox` | `R = {x : x not in x} gives R in R iff R not in R; resolved by restricting comprehension to Separation (ZF) or by types` |
| 681 | `43628c37` | `Row` | `Cantor paradox` | `the power set of any set X has strictly greater cardinality than X (diagonal), so the set of all sets (whose power set is inside itself) is contradictory` |
| 682 | `552c3014` | `Row` | `Burali-Forti paradox` | `the set of all ordinals would be an ordinal larger than all its members; resolved by treating Ord as a proper class` |
| 683 | `dda991b5` | `Row` | `Curry paradox` | `the sentence C = if C then A proves A for any A in logics with naive truth or unrestricted comprehension and contraction; it holds without negation, so paraconsistent logics need substructural restrictions` |
| | | | **Semantic paradoxes** | |
| 684 | `7f068f55` | `Row` | `Liar` | `this sentence is false; resolved by Tarski's hierarchy of languages, by Kripke fixed points with truth value gaps or by dialetheism (LP)` |
| 685 | `84a0c7e0` | `Row` | `Berry paradox` | `the least integer not definable in under sixty letters; resolved by distinguishing language and metalanguage; underlies Chaitin's incompleteness theorem for Kolmogorov complexity` |
| 686 | `317b0729` | `Row` | `Grelling-Nelson` | `heterological is a word that does not describe itself; analogous to Russell and resolved by the same hierarchy` |
| 687 | `73a5c6bd` | `Row` | `Richard paradox` | `defining a real number by diagonalising over definable reals; resolved by stratified definability` |
| 688 | `2cb1418f` | `Row` | `Yablo paradox` | `an infinite sequence of sentences each stating all later ones are false is contradictory without self-reference in the usual sense` |
| 689 | `2151e5e7` | `Row` | `Knower paradox (Kaplan-Montague)` | `a sentence stating its own unknowability, an epistemic form of the liar; a modal version of Godel's theorem` |
| | | | **Philosophical and vagueness paradoxes** | |
| 690 | `66489d62` | `Row` | `Sorites` | `a heap minus one grain is a heap implies zero grains is a heap; treated by supervaluationism, fuzzy logics (graded truth), epistemicism` |
| 691 | `5cfe858f` | `Row` | `Hempel's raven paradox` | `a non-black non-raven confirms all ravens are black by contraposition; discussed in Bayesian confirmation theory` |
| 692 | `e255ead0` | `Row` | `Barber paradox` | `the barber who shaves exactly those who do not shave themselves cannot exist (first-order sentence unsatisfiable: forall x (S(b,x) iff not S(x,x)) yields S(b,b) iff not S(b,b))` |
| 693 | `8a4067b3` | `Row` | `Skolem paradox` | `countable models of ZFC contain uncountable sets from their internal view; not a contradiction` |
| 694 | `f223440a` | `Row` | `Unexpected hanging` | `resolved by separating knowledge from provability (the judge's announcement cannot be known by the prisoner)` |
| 695 | `b96d2224` | `Row` | `Prisoner and Monty Hall` | `probabilistic reasoning puzzles resolved by explicit conditional probability (the Monty Hall switch wins with probability 2/3)` |
| | | | **Logical consequences of paradox schemas** | |
| 696 | `3c1c23f0` | `Row` | `Diagonal lemma pattern` | `all of Cantor, Russell, the liar, the halting problem, Godel's and Tarski's theorems and Lawvere's fixed point theorem are instances of one diagonal pattern (a surjection A -> (A -> B) forces every function B -> B to have a fixed point)` |
| 697 | `7f1ffd53` | `Row` | `Tarski undefinability from the liar` | `in any consistent theory containing arithmetic the set of true sentence codes is not definable` |
| 698 | `00de674f` | `Row` | `Lob paradox` | `the same as Curry with the provability predicate: if Prov(A) implies A is provable then A is provable (Lob), the basis of the second incompleteness theorem` |


#### P09.C03 SAT Encodings of Standard Problems  (leaves 699..716, 18 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Combinatorial puzzles** | |
| 699 | `49d3ac0f` | `Row` | `n-queens` | `variables x_(r,c), n(n-1)/2 row-conflict clauses per row and per column pairwise, one clause per row (at least one queen), and diagonal conflict pairs; for n = 8 there are 8 + 2*8*28 + 280 = 736 clauses, solutions 2, 10, 4, 40 for n = 4, 5, 6, 7 (counted from the encoding), 92 for n = 8` |
| 700 | `41195b18` | `Row` | `Sudoku` | `9*9*9 = 729 variables x_(r,c,d); cell, row, column and box constraints each give 81 at-least-one and 81*36 pairwise at-most-one clauses, total 4*(81 + 2916) = 11988 clauses plus unit clauses for the givens` |
| 701 | `a89de7bd` | `Row` | `Graph k-colouring` | `n*k variables, n at-least-one clauses, n*C(k,2) at-most-one clauses, card(E)*k edge clauses (5-cycle with k = 3 gives 35 clauses and 30 models, matching the chromatic polynomial (k-1)**5 - (k-1) = 30; K4 with 3 colours is unsatisfiable, with 4 colours has 24 models)` |
| 702 | `2e225141` | `Row` | `Pigeonhole` | `(n+1) at-least-one clauses plus n*C(n+1,2) conflict clauses, unsatisfiable; the standard hard instance for resolution` |
| 703 | `45ebb98b` | `Row` | `Latin square and quasigroup` | `n**3 variables with exactly-one constraints on rows, columns and symbols; quasigroup completion is a classical phase-transition benchmark` |
| 704 | `4724965b` | `Row` | `Hamiltonian cycle` | `n**2 position variables with permutation constraints (O(n**3) clauses by pairwise encoding) and edge-existence clauses for consecutive positions` |
| 705 | `a3d70135` | `Row` | `Clique and independent set` | `k*n position variables and edge-consistency clauses (O(k**2 * n**2)) or sequential-counter at-least-k` |
| 706 | `a23acaee` | `Row` | `Vertex cover` | `edge clauses (u or v) per edge plus an at-most-k cardinality encoding on the chosen vertices` |
| | | | **Verification and planning encodings** | |
| 707 | `06aadee7` | `Row` | `Equivalence checking by miter` | `feed two circuits the same inputs, xor corresponding outputs and OR them; equivalent iff the Tseitin CNF is unsatisfiable (combinational equivalence, co-NP)` |
| 708 | `ce8c11f7` | `Row` | `Bounded model checking` | `unroll the transition relation k times, assert initial states at step 0 and the negated property within the bound; a satisfying assignment is a counterexample of length <= k (a 3-bit counter reaches 7 first at depth 7: the encoding is unsatisfiable for k <= 6 and satisfiable for k >= 7, machine-checked)` |
| 709 | `6ed16e34` | `Row` | `SAT-based planning` | `one propositional layer per time step with action variables, frame axioms (explanatory or classical), and mutex constraints; Kautz-Selman SATPLAN; parallel plans reduce horizon` |
| 710 | `88db9ec0` | `Row` | `Termination and synthesis` | `ranking-function and invariant synthesis as SAT or SMT queries with templates; CEGIS loops alternate synthesis and verification` |
| | | | **Extremal combinatorics found by SAT** | |
| 711 | `f6389513` | `Row` | `Ramsey numbers R(3,3)=6 and R(3,4)=9` | `R(3,3)=6 checked exhaustively; R(4,4)=18 and R(4,5)=25 are known (McKay-Radziszowski); R(5,5) is known to lie between 43 and 46` |
| 712 | `54bd09ec` | `Row` | `Schur numbers` | `S(1..4) = 1, 4, 13, 44 (largest n such that 1..n splits into k sum-free sets; S(1..3) machine-checked, S(4) from the literature), S(5) = 160 (Heule 2017)` |
| 713 | `3877c0d9` | `Row` | `Van der Waerden numbers` | `W(2,3) = 9 and W(2,4) = 35 (machine-checked by exhaustive search), W(2,5) = 178, W(3,3) = 27, W(2,6) = 1132 (Kouril-Paul 2008)` |
| 714 | `c8b2381c` | `Row` | `Boolean Pythagorean triples` | `1..7824 can be 2-coloured without a monochromatic triple, 1..7825 cannot (Heule-Kullmann-Marek 2016, 200 TB proof)` |
| 715 | `5fa1d5a0` | `Row` | `Keller conjecture and empty hexagon` | `dimension 7 decided by SAT (2020); every 30 points in general position contain an empty hexagon (Heule-Scheucher 2024)` |
| 716 | `ed871967` | `Row` | `Erdos discrepancy` | `every +/-1 sequence of length 1161 has discrepancy at least 3 while length 1160 with discrepancy 2 exists (Konev-Lisitsa 2014 by SAT); the full conjecture was proved by Tao (2015)` |


#### P09.C04 Proof Templates by Statement Shape  (leaves 717..749, 33 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Propositional shapes** | |
| 717 | `507da3af` | `Row` | `Prove p implies q` | `assume p and derive q (direct), or assume not q and derive not p (contrapositive), or assume p and not q and derive a contradiction` |
| 718 | `1e3b6863` | `Row` | `Prove p and q` | `prove each separately` |
| 719 | `35c4d76d` | `Row` | `Prove p or q` | `prove one disjunct, or assume not p and prove q (equivalent classically to not p implies q), or split into cases whose union is exhaustive` |
| 720 | `96472985` | `Row` | `Prove p iff q` | `prove both p implies q and q implies p, or a chain of equivalences` |
| 721 | `c549f966` | `Row` | `Prove not p` | `assume p and derive a contradiction (negation introduction, valid constructively)` |
| 722 | `ac73307d` | `Row` | `Prove several statements equivalent` | `a cycle of implications p_1 implies p_2 implies ... implies p_n implies p_1 (n implications instead of n(n-1))` |
| 723 | `bc7bd520` | `Row` | `Use p or q` | `proof by cases: derive the goal from each disjunct` |
| 724 | `1c4d270c` | `Row` | `Use p implies q` | `modus ponens, or modus tollens with not q` |
| | | | **Quantifier shapes** | |
| 725 | `fb4e9b5e` | `Row` | `Prove forall x P(x)` | `take an arbitrary x about which nothing but the domain is assumed and prove P(x) (universal generalisation, the eigenvariable must not occur in open assumptions)` |
| 726 | `8c8bf5fc` | `Row` | `Prove exists x P(x)` | `exhibit a witness t and prove P(t) (constructive), or argue by contradiction, counting, or the probabilistic method` |
| 727 | `072374dd` | `Row` | `Use forall x P(x)` | `instantiate with any term t` |
| 728 | `861a848f` | `Row` | `Use exists x P(x)` | `name a witness c fresh (existential instantiation, elimination rule): continue with P(c) for a new constant c and conclude a statement not mentioning c` |
| 729 | `3488a295` | `Row` | `Prove exists unique x P(x)` | `existence plus uniqueness (P(a) and P(b) imply a = b), written exists! x P(x) equiv exists x (P(x) and forall y (P(y) implies y = x))` |
| 730 | `ea943d48` | `Row` | `Disprove forall x P(x)` | `give a counterexample (exists x not P(x))` |
| 731 | `fd7e46c2` | `Row` | `Disprove exists x P(x)` | `prove forall x not P(x)` |
| 732 | `12b0b6f6` | `Row` | `Prove forall x (P(x) implies Q(x))` | `let x be arbitrary with P(x) and show Q(x)` |
| 733 | `e4948bb0` | `Row` | `Several variables` | `forall x forall y P(x,y) by two arbitrary elements; for forall x exists y the witness y may depend on x, for exists y forall x it may not` |
| | | | **Set and function shapes** | |
| 734 | `8a0dae37` | `Row` | `Prove A subset of B` | `let x be in A and show x is in B` |
| 735 | `be71a44b` | `Row` | `Prove A = B` | `prove A subset of B and B subset of A (double inclusion) or chain of set identities` |
| 736 | `5ec578ce` | `Row` | `Prove f injective` | `assume f(a) = f(b) and show a = b (equivalently a != b implies f(a) != f(b))` |
| 737 | `32a352cf` | `Row` | `Prove f surjective` | `for arbitrary y construct x with f(x) = y` |
| 738 | `cfe32e7d` | `Row` | `Prove f bijective with inverse g` | `show g(f(x)) = x and f(g(y)) = y` |
| 739 | `ff1b0fb4` | `Row` | `Prove two sets equinumerous` | `exhibit a bijection, or injections both ways (Cantor-Schroeder-Bernstein)` |
| 740 | `26ffeeac` | `Row` | `Prove a set is infinite` | `give an injection from N, or from the set into a proper subset, or show no finite list exhausts it` |
| 741 | `d6ba3419` | `Row` | `Prove a relation is an equivalence` | `verify reflexive, symmetric and transitive` |
| 742 | `23d931ce` | `Row` | `Prove well-definedness` | `show the definition on a quotient does not depend on the representative chosen` |
| | | | **Structural shapes** | |
| 743 | `6b51e566` | `Row` | `Prove a property for all natural numbers` | `induction (weak, strong), well-ordering, or descent` |
| 744 | `83dac4f3` | `Row` | `Prove a property for all formulas, terms or trees` | `structural induction on construction` |
| 745 | `3ff6f1fc` | `Row` | `Prove a statement about all elements of a recursively defined set` | `induction on the recursive definition` |
| 746 | `00499831` | `Row` | `Prove termination` | `exhibit a measure into a well-founded order that strictly decreases` |
| 747 | `b044c43b` | `Row` | `Prove algorithm correctness` | `loop invariants, pre/post conditions and Hoare logic or induction on input size` |
| 748 | `f070e1fe` | `Row` | `Prove impossibility` | `an invariant, a counting or parity argument, a diagonal argument, or reduction to a known impossible case` |
| 749 | `eefea9ae` | `Row` | `Prove existence of an extremal object` | `maximise or minimise a quantity over a finite or well-ordered set and exploit minimality` |


#### P09.C05 Verification Logics and Program Reasoning  (leaves 750..764, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 750 | `c44a56df` | `Rule` | `Hoare Logic Rules` | `assignment {P[x := e]} x := e {P}; sequence {P} S1 {R}, {R} S2 {Q} give {P} S1; S2 {Q}; conditional with {P and B} S1 {Q} and {P and not B} S2 {Q}; while loop with invariant I: {I and B} S {I} gives {I} while B do S {I and not B}; consequence rule strengthens preconditions and weakens postconditions` |
| 751 | `bfd2b765` | `Rule` | `Weakest Precondition Calculus` | `wp(x := e, Q) = Q[x := e]; wp(S1; S2, Q) = wp(S1, wp(S2, Q)); wp(if B then S1 else S2, Q) = (B implies wp(S1, Q)) and (not B implies wp(S2, Q)); wp(skip, Q) = Q; wp is conjunctive and monotone (Dijkstra)` |
| 752 | `c9a5f947` | `Rule` | `Strongest Postcondition and Verification Conditions` | `sp(x := e, P) = exists x_0 (x = e[x := x_0] and P[x := x_0]); verification condition generation reduces a Hoare triple with invariants to first-order implications discharged by SMT solvers (Why3, Boogie, Dafny, Frama-C WP)` |
| 753 | `38678ef9` | `Rule` | `Loop Invariant Synthesis` | `invariants are found by templates, abstract interpretation, Craig interpolation, IC3/PDR and machine learning; a strengthened invariant must be inductive (initiation, consecution) and imply the property (sufficiency)` |
| 754 | `9411faf1` | `Rule` | `Total Correctness and Variants` | `a variant expression v in a well-founded order with {I and B and v = k} S {I and v < k}; the termination argument for gcd by Euclid uses v = b` |
| 755 | `ba252fcf` | `Rule` | `Floyd's Inductive Assertion Method` | `cut points in the control flow graph with assertions, verification conditions along each path between cut points; partial correctness is an inductive-invariant check, termination needs ranking functions at cut points` |
| 756 | `1b224d99` | `Rule` | `Separation Logic Frame Rule: {P} C {Q} implies {P * R} C {Q * R} when C does not modify variables free in R; the heap points-to assertion x` | `v and the separating conjunction give local reasoning` |
| 757 | `f57dc15b` | `Rule` | `Incorrectness Logic` | `under-approximate triples [P] C [Q] where Q is reachable post-states, supporting bug finding without false positives (O'Hearn 2019)` |
| 758 | `e804390c` | `Rule` | `Refinement Calculus and Event-B` | `correctness by construction through refinement steps between abstract and concrete specifications (Back, Morgan); Event-B proof obligations are discharged by Rodin provers` |
| 759 | `6d983db9` | `Rule` | `Specification Logics` | `TLA+ (temporal logic of actions, Lamport) combines first-order set theory and LTL for specifying concurrent systems, with model checker TLC and prover TLAPS; Alloy uses relational first-order logic with bounded SAT-based analysis (small scope hypothesis)` |
| 760 | `de6a27f9` | `Rule` | `Symbolic Execution` | `executing programs on symbolic inputs with path conditions queried by SMT solvers; path explosion is exponential in the number of branches (2**k paths for k independent branches), mitigated by merging and summarisation` |
| 761 | `2bf131d7` | `Rule` | `Invariant Strengthening` | `when an invariant is not inductive the counterexample to induction (CTI) of the failed step guides the strengthening; IC3 does this with clause generalisation per frame` |
| 762 | `c0e0b562` | `Rule` | `Rely-Guarantee and Owicki-Gries` | `proof systems for shared-memory concurrency with interference-freedom checks; the number of checks grows quadratically in the number of assertions and atomic actions` |
| 763 | `c4d35fa5` | `Rule` | `Type Systems as Verification Logics` | `the Curry-Howard reading makes type checking a proof-checking problem; refinement and dependent types verify programs inside the type checker` |
| 764 | `eb660407` | `Rule` | `Abstract Interpretation Soundness` | `a Galois connection (alpha, gamma) between concrete and abstract domains gives sound over-approximation of reachable states with widening for termination (Cousot-Cousot 1977)` |


#### P09.C06 Complexity of Logical Decision Problems  (leaves 765..798, 34 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Propositional problems** | |
| 765 | `18f6a9f7` | `Row` | `SAT` | `NP-complete` |
| 766 | `17383712` | `Row` | `TAUT (validity)` | `coNP-complete` |
| 767 | `f39a955c` | `Row` | `2-SAT` | `NL-complete (linear time)` |
| 768 | `e6be2659` | `Row` | `HORN-SAT` | `P-complete (linear time)` |
| 769 | `4495304b` | `Row` | `XOR-SAT` | `in P by Gaussian elimination over GF(2); complete for parity-L` |
| 770 | `33036826` | `Row` | `#SAT` | `#P-complete (also for 2-SAT and Horn)` |
| 771 | `4def68d4` | `Row` | `QBF` | `PSPACE-complete (for k alternations Sigma_k^p or Pi_k^p)` |
| 772 | `fd96a7fb` | `Row` | `DQBF (dependency quantified Boolean formulas)` | `NEXPTIME-complete` |
| 773 | `781c3783` | `Row` | `Boolean formula value problem` | `in NC1 (Buss 1987), ALOGTIME-complete under DLOGTIME reductions` |
| 774 | `2b84f9a6` | `Row` | `Boolean circuit value problem` | `P-complete` |
| 775 | `05bff95d` | `Row` | `Circuit-SAT` | `NP-complete; Circuit equivalence coNP-complete` |
| 776 | `4b984c5d` | `Row` | `Minimum DNF (smallest equivalent DNF)` | `Sigma_2^p-complete (Umans 2001) and Sigma_2^p-hard to approximate within n**(1/4 - eps)` |
| 777 | `61f780a0` | `Row` | `MAX-SAT` | `NP-hard; 7/8-approximation for MAX-3-SAT optimal unless P = NP; MAX-2-SAT 0.94` |
| | | | **First-order and modal problems** | |
| 778 | `0e548420` | `Row` | `FO validity` | `undecidable, r.e.` |
| 779 | `8a48cb71` | `Row` | `FO model checking (combined complexity)` | `PSPACE-complete; data complexity in AC0` |
| 780 | `68731564` | `Row` | `Conjunctive query evaluation and containment` | `NP-complete` |
| 781 | `e71be899` | `Row` | `Finite satisfiability of FO` | `undecidable (Trakhtenbrot), r.e.` |
| 782 | `8e494eb1` | `Row` | `FO2 satisfiability` | `NEXPTIME-complete` |
| 783 | `df49d9bf` | `Row` | `Modal K, T, S4 satisfiability` | `PSPACE-complete` |
| 784 | `96483d9f` | `Row` | `Modal S5 satisfiability` | `NP-complete` |
| 785 | `3e388029` | `Row` | `Intuitionistic propositional validity` | `PSPACE-complete` |
| 786 | `3ad2d314` | `Row` | `LTL satisfiability and model checking` | `PSPACE-complete` |
| 787 | `2c4b2553` | `Row` | `CTL satisfiability` | `EXPTIME-complete; CTL model checking P-complete` |
| 788 | `c0fabf11` | `Row` | `CTL* satisfiability` | `2EXPTIME-complete` |
| 789 | `6fd4f94a` | `Row` | `PDL satisfiability` | `EXPTIME-complete` |
| 790 | `35c624d8` | `Row` | `Modal mu-calculus model checking` | `in NP intersect coNP, quasi-polynomial time` |
| 791 | `c077fb70` | `Row` | `MSO over finite words` | `non-elementary` |
| 792 | `9f701da6` | `Row` | `Presburger arithmetic` | `2EXPSPACE upper bound, NTIME(2**(2**(c*n))) lower bound` |
| 793 | `1c0e20d4` | `Row` | `Real closed fields` | `the full first-order theory needs doubly exponential time in the number of variables, with a matching lower bound (Davenport-Heintz, Weispfenning); existential fragment in PSPACE` |
| 794 | `d7837d55` | `Row` | `Linear logic provability` | `undecidable (LL), PSPACE-complete (MALL), NP-complete (MLL)` |
| 795 | `e88e8578` | `Row` | `Word equations` | `in PSPACE (Plandowski), NP-hard` |
| | | | **Proof-system problems** | |
| 796 | `bec49fde` | `Row` | `Frege proof length` | `NP = coNP iff polynomially bounded proofs exist for some system (Cook-Reckhow)` |
| 797 | `22839495` | `Row` | `Minimal resolution proof size` | `NP-hard to compute and hard to approximate (Alekhnovich-Buss-Moran-Pitassi)` |
| 798 | `9d313eb3` | `Row` | `Automatizability` | `resolution is not automatizable unless P = NP (Atserias-Muller 2019), tree-like resolution is automatizable in quasi-polynomial time (Beame-Pitassi)` |


### Part P10 — MODEL THEORY, AUTOMATED REASONING AND FORMAL PROOF PRACTICE  (leaves 799..917)


#### P10.C01 Model Theory Beyond Completeness  (leaves 799..814, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 799 | `ec9e720f` | `Rule` | `Types and Saturation` | `a complete n-type over a set A of parameters is a maximal consistent set of formulas in n free variables; a model is kappa-saturated if it realises every type over fewer than kappa parameters; a complete countable theory has a countable saturated model iff it has countably many complete n-types for every n` |
| 800 | `8b10ca0f` | `Rule` | `Omitting Types Theorem` | `a countable theory T and a non-isolated type p: there is a countable model of T omitting p; an isolated type is realised in every model` |
| 801 | `0cac8591` | `Rule` | `Ryll-Nardzewski Theorem` | `a complete countable theory is aleph_0-categorical iff for each n there are only finitely many complete n-types iff for each n there are only finitely many formulas in n free variables up to equivalence` |
| 802 | `668d7a07` | `Rule` | `Stability and Morley Rank` | `a theory is kappa-stable if over any set of size kappa there are only kappa types; omega-stable theories (algebraically closed fields, vector spaces over a fixed field, the theory of an equivalence relation with infinitely many infinite classes) have Morley rank and prime models over sets; Shelah's classification theory sorts theories into stable, simple, NIP and others` |
| 803 | `e04efbe8` | `Rule` | `O-Minimality` | `an ordered structure is o-minimal if every definable subset of the line is a finite union of points and intervals; real closed fields (Tarski), R_an and R_exp (Wilkie) are o-minimal; used in tameness results` |
| 804 | `0de879e7` | `Rule` | `Quantifier Elimination Criteria` | `a theory has QE iff every primitive existential formula exists y (conjunction of atomic and negated atomic) is equivalent to a quantifier-free formula, test used for DLO, ACF, RCF, Presburger with divisibility` |
| 805 | `e370b8de` | `Rule` | `Ultraproducts and Ultrapowers` | `the ultrapower of N by a non-principal ultrafilter is a non-standard model of true arithmetic; the hyperreals *R satisfy transfer (the same first-order sentences as R)` |
| 806 | `5c79e28a` | `Rule` | `Transfer Principle` | `every first-order sentence true in R is true in *R (Los), used for infinitesimal calculus (Robinson) and for compactness arguments` |
| 807 | `23d1f781` | `Rule` | `Elementary Chains and Union` | `the union of an elementary chain of models is an elementary extension of each; basis of Lowenheim-Skolem constructions and Tarski-Vaught` |
| 808 | `8ab2217e` | `Rule` | `Preservation Theorems` | `a theory is preserved under substructures iff axiomatised by universal sentences (Los-Tarski); under unions of chains iff by exists-forall sentences (Chang-Los-Suszko); under homomorphic images iff by positive sentences (Lyndon)` |
| 809 | `0b9a811c` | `Rule` | `Interpolation and Definability` | `Craig interpolation holds for first-order logic; Beth: implicit definability implies explicit definability; Lyndon interpolation gives monotone interpolants` |
| 810 | `835b3438` | `Rule` | `Hrushovski Constructions and Zilber's Trichotomy` | `counterexamples to Zilber's conjecture about strongly minimal sets; Mordell-Lang for function fields by model theory (Hrushovski 1996)` |
| 811 | `269eb0a8` | `Rule` | `Ax-Grothendieck Theorem` | `every injective polynomial map from C**n to C**n is surjective, proved by compactness: it holds over algebraic closures of finite fields, transferred to characteristic zero by the Lefschetz principle (ACF_0 and ACF_p are linked by the sentences true in all large characteristics)` |
| 812 | `0e5d5c91` | `Rule` | `Lefschetz Principle` | `a first-order sentence in the language of rings is true in ACF_0 iff true in ACF_p for all but finitely many primes p iff true for infinitely many p` |
| 813 | `e1a17c98` | `Rule` | `Existentially Closed Structures` | `Robinson's model completeness; ACF is the model companion of the theory of fields, RCF of ordered fields, and DLO is the model completion of linear orders (through Fraisse amalgamation)` |
| 814 | `1d9bcc24` | `Rule` | `Fraisse Limits` | `a Fraisse class (hereditary, joint embedding, amalgamation) has a unique countable homogeneous limit (Q for finite linear orders, the random graph for finite graphs, the Urysohn space for finite metric spaces rational-valued)` |


#### P10.C02 Automated Reasoning Landscape  (leaves 815..829, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 815 | `cf1ecfbc` | `Rule` | `Resolution Provers` | `Vampire, E, SPASS and Prover9 implement superposition (ordered resolution plus equality) with term indexing (discrimination trees, code trees) and the given-clause loop; the TPTP library and the CASC competition track performance` |
| 816 | `b75df6f9` | `Rule` | `Given-Clause Algorithm` | `maintain passive and active clause sets; select a given clause by weight or age ratio (pick-given ratio), infer with the active set, simplify (forward and backward subsumption, demodulation), add to passive; redundant clauses are deleted` |
| 817 | `a24c942c` | `Rule` | `Term Orderings` | `the Knuth-Bendix order (KBO, symbol weights plus a precedence) and the lexicographic path order (LPO) orient equations; refutation completeness of superposition needs a simplification ordering that is total on ground terms` |
| 818 | `a4ffd2f6` | `Rule` | `Equational Reasoning` | `Knuth-Bendix completion, rewriting modulo AC (associativity-commutativity), E-unification (decidable for syntactic, AC, undecidable for general theories); equational unification type hierarchy: unitary, finitary, infinitary, nullary` |
| 819 | `f8bec8e4` | `Rule` | `Higher-Order Unification` | `undecidable in general (Huet 1973, Goldfarb 1981), semi-decidable; Huet's pre-unification and Miller pattern unification (linear-time decidable fragment with unique mgu, used in lambda Prolog and Isabelle)` |
| 820 | `a3b3c9e4` | `Rule` | `Tableaux Provers and Connection Method` | `leanCoP and other connection provers use clause structure with free variables and iterative deepening; model elimination (Loveland) is a refinement of linear resolution` |
| 821 | `2b4b6402` | `Rule` | `Instance-Based Methods` | `Inst-Gen and iProver generate instances guided by SAT solvers (propositional abstraction of the Herbrand base) and are complete for first-order logic with sound model generation` |
| 822 | `c3b52b3c` | `Rule` | `Finite Model Finders` | `Paradox, Mace4 and SAT-based searches check small domains (a finite model of size n requires n**arity ground atoms and n**k ground instances per k-ary quantifier block); sound for satisfiability, never for validity` |
| 823 | `f950f9f9` | `Rule` | `Hammers and Proof Reconstruction` | `Sledgehammer (Isabelle) and CoqHammer translate goals to first-order logic with relevance filtering of lemmas, call ATPs, and reconstruct proofs via metis or SMT certificates` |
| 824 | `e7242de2` | `Rule` | `Interactive Theorem Provers` | `Coq, Lean, Isabelle, HOL Light, Agda, Mizar and ACL2 verify proofs with a small trusted kernel (de Bruijn criterion); formal verification of the Four Colour Theorem, Odd Order Theorem (Gonthier 2012, 170000 lines), Kepler conjecture, CompCert and seL4 are landmark developments` |
| 825 | `430e7bf5` | `Rule` | `Proof Terms and Certificates` | `proofs are checked by independent small checkers (DRAT, LRAT, Alethe for SMT, TSTP derivations for ATPs); the checker is much smaller than the solver and can be verified` |
| 826 | `dffd8d91` | `Rule` | `Neural and Learning-Guided Provers` | `premise selection, clause selection and tactic prediction with learned models (DeepMath, GPT-f, AlphaProof); the kernel still verifies every proof so errors cost time but never soundness` |
| 827 | `cfe84637` | `Rule` | `Proof Search in Lean and Isabelle Tactics` | `tactics like simp, omega, linarith, ring, decide, norm_num and aesop automate fragments (linear arithmetic by Fourier-Motzkin or simplex certificates, ring identities by normalisation) producing kernel-checked terms` |
| 828 | `7184af7f` | `Rule` | `Quantifier Elimination Tactics` | `CAD-based tactics for real closed fields (e.g. Z3 nlsat), Cooper-based omega for Presburger, and Positivstellensatz certificates by SOS programming for polynomial inequalities, certificates checked by exact rational arithmetic` |
| 829 | `137cecdc` | `Rule` | `Higher-Order Logic Provers` | `Satallax, Leo-III and Zipperposition with higher-order superposition extend first-order saturation with combinators or lambda-superposition (Bentkamp et al)` |


#### P10.C03 Formal Mathematics Landmarks  (leaves 830..837, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 830 | `8dc8a556` | `Rule` | `Formalised Theorems` | `Four Colour Theorem (Coq 2005), Odd Order Theorem (Coq 2012), Kepler conjecture (HOL Light and Isabelle, Flyspeck 2014), Prime Number Theorem (Isabelle 2004, HOL Light), the Liquid Tensor Experiment (Lean 2022), sphere eversion (Lean 2022) and the ongoing Fermat's Last Theorem formalisation project (Lean)` |
| 831 | `f3ee9290` | `Rule` | `Verified Software` | `CompCert C compiler (Coq), seL4 microkernel (Isabelle, 2009 functional correctness), CakeML, Fiat Crypto (used in Chrome), HACL* (F*), and the verified TLS stack miTLS; the proofs have tens to hundreds of thousands of lines` |
| 832 | `f275b322` | `Rule` | `Proof Size Anecdotes` | `the Coq proof of the Odd Order Theorem is about 170000 lines with 15000 definitions and 4200 theorems; the Four Colour Theorem proof is tens of thousands of lines; the Flyspeck project needed years of work and substantial computation (approximate figures)` |
| 833 | `16c3f9c3` | `Rule` | `Mizar Mathematical Library` | `over 1,300 articles and 60,000 theorems (approximate) in a declarative Tarski-Grothendieck set theory language; the Journal of Formalized Mathematics` |
| 834 | `d61434d6` | `Rule` | `Metamath` | `a minimal formal system (set.mm) with about 40,000 proofs verified by a checker of a few hundred lines, with all proofs fully expanded to axioms` |
| 835 | `23266117` | `Rule` | `Lean Mathlib and Isabelle AFP` | `community libraries organised by topic, with the Archive of Formal Proofs holding thousands of entries and Mathlib hundreds of thousands of theorems (approximate)` |
| 836 | `2c907494` | `Rule` | `Normalisation and Consistency of Type Theories` | `strong normalisation of a type theory implies its consistency (no closed term of the empty type) and makes proof checking decidable; by Godel's second theorem the normalisation proof lies beyond the strength of the theory itself` |
| 837 | `25aa8142` | `Rule` | `De Bruijn Criterion and Independent Checking` | `a proof assistant should produce proofs checkable by a small independent verifier; soundness bugs in SMT solvers have been found by fuzzing, which is why certificates and verified checkers are preferred` |


#### P10.C04 Compactness and Finitary Consequences  (leaves 838..848, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 838 | `2a81aead` | `Rule` | `Konig Lemma` | `every infinite, finitely branching tree has an infinite branch; equivalent over RCA0 to ACA0 for general trees, while weak Konig's lemma (binary trees) is the base of WKL0` |
| 839 | `3f9554fe` | `Rule` | `De Bruijn-Erdos Theorem` | `an infinite graph is k-colourable iff every finite subgraph is k-colourable (compactness, or Zorn); the finite subgraph version fails for infinite chromatic number` |
| 840 | `b437be36` | `Rule` | `Infinite Hall Theorem` | `a family of finite sets indexed by an infinite set has a system of distinct representatives iff Hall's condition holds for every finite subfamily (compactness); false for infinite sets in the family` |
| 841 | `a718bf35` | `Rule` | `Compactness and Ramsey` | `the infinite Ramsey theorem implies the finite one by compactness; the finite Ramsey theorem is provable in PA while its Paris-Harrington strengthening, true by the same compactness argument, is not` |
| 842 | `c25b89e9` | `Rule` | `Compactness for Orders` | `every partial order extends to a linear order (Szpilrajn), by compactness from the finite case (this needs the Boolean prime ideal theorem for arbitrary orders)` |
| 843 | `1ab4ad1d` | `Rule` | `Compactness Proof Pattern` | `to show an infinite structure exists, show every finite set of its finitary constraints is satisfiable and apply compactness (graph colouring, linear extensions, Hall's theorem, tilings of the whole plane from tilings of arbitrarily large squares)` |
| 844 | `485f64fd` | `Rule` | `Non-Compactness of Stronger Logics` | `second-order logic, the infinitary logic L_(omega_1,omega) and first-order logic with the quantifier Q_0 (there exist infinitely many) lack compactness, while the quantifier Q_1 (there exist uncountably many) keeps countable compactness (Keisler)` |
| 845 | `fad4f241` | `Rule` | `Tychonoff Link` | `propositional compactness is exactly compactness of the Cantor space {0,1}**P; the Boolean prime ideal theorem (BPI) is equivalent to the compactness theorem for propositional logic and strictly weaker than the axiom of choice` |
| 846 | `d75c4736` | `Rule` | `Completeness Equivalents` | `over RCA0 the completeness theorem for countable first-order theories is equivalent to WKL0 (Simpson), and the Henkin construction on a decidable theory gives a model computable from the halting problem 0'` |
| 847 | `45637339` | `Rule` | `Herbrand Compactness` | `unsatisfiability of a universal sentence is witnessed by a finite set of ground instances (a refutation tree is finite by Konig)` |
| 848 | `229a0535` | `Rule` | `Computable Models` | `the finitely axiomatised theory Q has no computable consistent complete extension (essential undecidability); the complete consistent extensions of PA form the PA degrees, which contain low degrees by the low basis theorem (Jockusch-Soare)` |


#### P10.C05 Arithmetisation and Godel's Machinery  (leaves 849..861, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 849 | `d16813df` | `Rule` | `Primitive Recursive Functions` | `closure of zero, successor, projections under composition and primitive recursion; includes addition, multiplication, exponentiation, bounded sums and products, bounded minimisation, divisibility, primality (decidable predicates), the n-th prime and sequence coding` |
| 850 | `84d30723` | `Rule` | `Godel Numbering` | `assign codes to symbols, formulas and proofs by prime factorisation or pairing functions; syntactic operations (substitution, proof checking) become primitive recursive, so the provability predicate Prov_T(x) is Sigma_1` |
| 851 | `ca0c7bb1` | `Rule` | `Beta Function Lemma` | `Godel's beta(c, d, i) = c mod (1 + (i+1)*d) represents any finite sequence a_0..a_(n-1) by suitable c, d (Chinese remainder theorem) so recursion is definable in first-order arithmetic with + and *` |
| 852 | `56510307` | `Rule` | `Representability` | `every recursive function is representable in Q, and every recursive set is strongly representable; Q is Sigma_1-complete (true Sigma_1 sentences are provable in Q)` |
| 853 | `aa9e5b57` | `Rule` | `Arithmetical Hierarchy` | `Sigma_n and Pi_n classes of arithmetic formulas with n alternating blocks of unbounded quantifiers; Sigma_1 = r.e. sets (Kleene normal form theorem), Delta_1 = recursive; strict hierarchy by diagonalisation; Post's theorem relates level n to the Turing jump 0**(n)` |
| 854 | `d30193e8` | `Rule` | `Omega-Consistency and Rosser` | `Godel's first theorem needs omega-consistency (or 1-consistency); Rosser's sentence R says that every proof of R is preceded by a shorter proof of not R, which needs only simple consistency` |
| 855 | `f2c0f753` | `Rule` | `Provable Sigma_1 Completeness and Reflection` | `T proves A implies Prov_T(A) for Sigma_1 sentences A (Sigma_1-completeness, formalised in PA); the local reflection scheme Prov(A) implies A for all A is not provable in T by Lob's theorem` |
| 856 | `aaef1d09` | `Rule` | `Consistency Statements Ordering` | `Con(T) is Pi_1; T + Con(T) is stronger than T, giving the iterated consistency hierarchy T_0 = T, T_(n+1) = T_n + Con(T_n) and the Turing progression of Feferman (completeness of Pi_1 truths along ordinal notations)` |
| 857 | `c0000550` | `Rule` | `Truth Predicates` | `for each n there is a Sigma_n truth predicate for Sigma_n sentences (partial truth definitions), but no arithmetical truth predicate for all sentences (Tarski)` |
| 858 | `c881af66` | `Rule` | `Tennenbaum Theorem` | `no countable non-standard model of PA has recursive addition or multiplication (1959)` |
| 859 | `4824775b` | `Rule` | `Independent Sentences of PA` | `Paris-Harrington (1977), Kanamori-McAloon and Friedman's finite forms of Kruskal's theorem and the graph minor theorem are true, finite and expressible in arithmetic but unprovable in PA (or stronger systems)` |
| 860 | `fa497bbf` | `Rule` | `Hilbert's Programme` | `Hilbert's finitary consistency programme for arithmetic is refuted by the second incompleteness theorem in its original form; relative versions persist (Gentzen's epsilon_0, proof mining, predicative analysis up to Gamma_0 of Feferman-Schutte)` |
| 861 | `69df07fe` | `Rule` | `Conservation Results` | `WKL0 is conservative over primitive recursive arithmetic for Pi_2 sentences (Friedman), ACA0 is conservative over PA for arithmetical sentences, ZFC is conservative over ZF for arithmetical sentences (indeed Pi^1_2, by Shoenfield absoluteness and constructible universe)` |


#### P10.C06 Extensions of First-Order Logic  (leaves 862..877, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 862 | `9aadc496` | `Rule` | `Infinitary Logic L_(kappa,lambda)` | `allows conjunctions and disjunctions of fewer than kappa formulas and blocks of fewer than lambda quantifiers; L_(omega_1,omega) defines the standard model N up to isomorphism (every element is a numeral, a countable disjunction) and by Scott's isomorphism theorem every countable structure is characterised up to isomorphism by one L_(omega_1,omega) sentence` |
| 863 | `1220c3fd` | `Rule` | `Barwise Compactness and Completeness` | `the countable fragments L_A of L_(infinity,omega) over countable admissible sets are complete and compact in the Barwise sense; Lopez-Escobar interpolation holds in L_(omega_1,omega)` |
| 864 | `b3e7bdd3` | `Rule` | `Generalised Quantifiers` | `Mostowski-Lindstrom quantifiers (there exist infinitely many, there exist uncountably many, most, even) extend first-order logic; the logic with Q_0 (infinitely many) is not compact in the strong sense but retains the Lowenheim-Skolem property down to countable models` |
| 865 | `2edd067f` | `Rule` | `Free Logic` | `quantifier rules without the assumption that every term denotes (instantiation guarded by an existence predicate E!(t)); removes the nonempty domain commitment` |
| 866 | `2ef2fb42` | `Rule` | `Definite Descriptions` | `Russell's theory treats the F is G as exists x (F(x) and forall y (F(y) implies y = x) and G(x)), preserving the law of excluded middle but with scope ambiguity; Frege-Strawson versions use presuppositions` |
| 867 | `57a78355` | `Rule` | `Independence-Friendly Logic` | `Hintikka-Sandu IF logic with slashed quantifiers expresses Henkin (branching) quantifiers and is equivalent in expressive power to existential second-order logic, so it is not compact` |
| 868 | `cbeb9989` | `Rule` | `Fixed-Point Logics` | `FO(LFP), FO(PFP) and FO(IFP) extend FO by inflationary, least and partial fixed points; capture P and PSPACE on ordered structures (Immerman-Vardi, Abiteboul-Vianu); mu-calculus over transition systems is the modal fragment` |
| 869 | `806db3db` | `Rule` | `Counting Logics` | `FO with counting quantifiers (exists at least k) restricted to two variables, C2, is decidable (NEXPTIME-complete); the finite-variable logic C**(k+1) matches the k-dimensional Weisfeiler-Leman refinement (Cai-Furer-Immerman), and CFI graphs show that no fixed C**k captures P` |
| 870 | `343ce917` | `Rule` | `Weisfeiler-Leman and Logic` | `two graphs are distinguished by the k-dimensional Weisfeiler-Leman algorithm iff some sentence of C**(k+1) separates them; one-dimensional WL equals colour refinement equals C**2 and is complete on trees and forests` |
| 871 | `d682f0fc` | `Rule` | `Linear and Hybrid Quantifiers` | `branching quantifiers, Henkin quantifiers and dependence logic (Vaananen) interpret formulas by team semantics; dependence logic is equivalent to existential second-order logic on sentences` |
| 872 | `86c48139` | `Rule` | `Team Semantics` | `truth defined for sets of assignments (teams); inclusion logic is equivalent to greatest-fixed-point logic and expresses graph reachability, while independence logic captures existential second-order logic` |
| 873 | `ce810c2d` | `Rule` | `Coalgebraic Logic` | `modal logics for coalgebras via predicate liftings generalise Kripke semantics (probabilistic, neighbourhood and weighted frames), with Hennessy-Milner theorems for expressive functors` |
| 874 | `1394caaf` | `Rule` | `Neighbourhood Semantics` | `a neighbourhood function N(w) of sets of worlds replaces accessibility, with box A true at w iff the truth set of A lies in N(w); classical modal logic E (congruence rule only) is complete for neighbourhood frames, and Montague-Scott semantics encodes non-normal logics` |
| 875 | `cfe05b5a` | `Rule` | `Probabilistic and Graded Modal Logics` | `graded modalities diamond_k A (at least k successors satisfy A) give description logics with number restrictions; probabilistic logic with operators L_r A (probability at least r) is complete for Markov chain models with weak completeness` |
| 876 | `aa617926` | `Rule` | `Quantified Modal Logic` | `the Barcan formula forall x box A implies box forall x A is valid on a frame iff domains do not grow along accessibility (D(v) is a subset of D(w) when wRv); the converse Barcan formula iff domains do not shrink; monadic quantified modal logic over K is undecidable (Kripke 1962)` |
| 877 | `2101de51` | `Rule` | `Intensional and Hyperintensional Logics` | `Montague grammar with intensional types (possible worlds), the logic of Kripke's rigid designators and Carnap-Lewis intensions; Fine's truthmaker semantics and hyperintensional operators distinguish necessarily equivalent sentences` |


#### P10.C07 Phase Transitions of Related Random Problems  (leaves 878..887, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 878 | `5b5896ee` | `Rule` | `Random 2+p-SAT` | `a random formula with (1-p)*alpha*n 2-clauses and p*alpha*n 3-clauses behaves like 2-SAT (satisfiable with high probability iff alpha*(1-p) < 1) for p up to a tricritical value p_0 between 0.4 and 0.696 (Achlioptas-Kirousis-Kranakis-Krizanc), with the statistical-physics estimate p_0 about 0.413 (Monasson et al), interpolating between alpha_2 = 1 and alpha_3` |
| 879 | `34c4db17` | `Rule` | `Random k-XOR-SAT Structure` | `unsatisfiability arises from linear dependencies, and the threshold coincides with the appearance of a core in the underlying random hypergraph; solution space has no clustering gap beyond the threshold and is solved by Gaussian elimination, unlike k-SAT` |
| 880 | `b9e6d662` | `Rule` | `Random Graph Colouring` | `the chromatic number of the binomial random graph G(n, d/n) is concentrated on two consecutive values (Achlioptas-Naor), and the k-colouring threshold average degree is 2 k ln k - ln k - 1 + o_k(1) (Coja-Oghlan et al); 3-colourability threshold average degree is about 4.69 (numerical)` |
| 881 | `5048fc6c` | `Rule` | `Random NAE-k-SAT and 1-in-k-SAT` | `thresholds for not-all-equal k-SAT are about 2**(k-1) ln 2 - ln 2 / 2 - 1/4 + o(1) (Coja-Oghlan and Panagiotou) and for random 1-in-3-SAT (exactly one true literal) about 0.62 clause-to-variable ratio (numerical)` |
| 882 | `04e97e0d` | `Rule` | `Random CSP Model RB` | `the Xu-Li model of random constraint satisfaction has an exactly located satisfiability threshold and a forced-satisfiable variant, used for hard benchmark generation` |
| 883 | `1c95d935` | `Rule` | `Pseudo-Boolean Random Thresholds` | `random linear constraints sum a_i x_i <= b over 0/1 variables show sharp thresholds depending on the coefficient distribution` |
| 884 | `e56e5205` | `Rule` | `Number Partitioning Threshold` | `for n random integers of m bits a perfect partition exists with high probability iff m/n < 1 (Borgs-Chayes-Pittel 2001, Mertens), so the problem has a sharp phase transition and the number of solutions is sharply concentrated below the threshold` |
| 885 | `47e330a5` | `Rule` | `Clustering and Condensation Thresholds` | `in random k-SAT the solution space splits into exponentially many clusters at density about 2**k * ln k / k, a condensation density lies below alpha_k, and above alpha_k there is no solution; Ding-Sly-Sun prove alpha_k by a first-moment computation that is exact for the weighted cluster count` |
| 886 | `3090783d` | `Rule` | `Overlap Gap Property` | `above the algorithmic threshold the solution space has gaps between overlap values that obstruct stable (local) algorithms (Gamarnik-Sudan); lower bounds for algorithms such as WalkSAT-type and message-passing derive from it` |
| 887 | `d8eaf8dd` | `Rule` | `Statistical Physics Methods` | `replica symmetric, 1RSB and full RSB cavity predictions locate thresholds; survey propagation and belief propagation with decimation derive from them; rigorous proofs for large k use the second moment on the number of cluster-weighted solutions` |


#### P10.C08 Classic Reasoning Puzzles Checked by Search  (leaves 888..893, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 888 | `30eb4ab0` | `Rule` | `Einstein Zebra Puzzle` | `the 15-constraint puzzle (five houses, nationalities, colours, drinks, cigarettes, pets) has exactly one solution, with the Japanese owning the zebra and the Norwegian drinking water (verified by exhaustive search over all permutations)` |
| 889 | `5ad2da04` | `Rule` | `Knights and Knaves` | `islanders are knights (always truthful) or knaves (always lying); a statement S by a person x is encoded as K(x) iff S, so single statements reduce to propositional satisfiability and the puzzle is solved by truth table` |
| 890 | `ef6678dd` | `Rule` | `Muddy Children Puzzle` | `n children each see the others' foreheads, the father announces at least one is muddy; with k muddy children the muddy ones declare on the k-th round (induction on k, shown by public announcement logic with knowledge S5_n)` |
| 891 | `fbda9758` | `Rule` | `Three Wise Men and Hat Puzzles` | `common knowledge and public announcements turn the puzzles into epistemic updates; with finitely many hats and monotone information the reasoning is induction on the number of rounds` |
| 892 | `a94d0e9b` | `Rule` | `Monty Hall and Conditional Puzzles` | `solved by an explicit sample space and Bayes' rule, switching wins with probability 2/3 (enumerate the 3 car positions times the host's choices)` |
| 893 | `07bad954` | `Rule` | `Liar and Truth-teller Chains` | `chains of sentences each asserting the next is false (an odd cycle is paradoxical, an even cycle is two consistent assignments), analysed by 2-colouring of the dependency graph` |


#### P10.C09 First-Order Definability Table  (leaves 894..910, 17 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Not first-order definable (Ehrenfeucht-Fraisse, compactness or Gaifman locality)** | |
| 894 | `5a20b03e` | `Row` | `Even cardinality of a finite set` | `not definable by any first-order sentence in the empty signature (duplicator wins n-round games on sets of sizes n and n+1)` |
| 895 | `720dcad1` | `Row` | `Even cardinality of a finite linear order` | `not first-order definable in the language of order (orders of size 2**n and 2**n + 1 agree on rank n)` |
| 896 | `1f4bf0a1` | `Row` | `Connectivity of finite graphs` | `not first-order definable (locality; two cycles versus one cycle)` |
| 897 | `96861fb3` | `Row` | `Graph reachability and transitive closure` | `not first-order definable on finite graphs (needs fixed points or SO)` |
| 898 | `6e4666a8` | `Row` | `Acyclicity of finite graphs and 2-colourability` | `not first-order definable (locality)` |
| 899 | `387529f8` | `Row` | `Finiteness of a structure` | `not first-order definable (compactness: finite models of arbitrary size force an infinite model)` |
| 900 | `c5bd2abf` | `Row` | `Well-order of a linear order` | `not first-order definable (compactness: descending chains of constants)` |
| 901 | `8b4fdbde` | `Row` | `Torsion group` | `not first-order axiomatisable (compactness with elements of unbounded order)` |
| 902 | `b12230af` | `Row` | `The standard model of arithmetic N` | `not characterised up to isomorphism by any first-order theory (non-standard models exist)` |
| 903 | `1fb79f35` | `Row` | `Uncountability` | `not first-order definable (downward Lowenheim-Skolem)` |
| | | | **First-order definable properties** | |
| 904 | `fcbe4632` | `Row` | `Having at least k elements` | `exists x_1 ... x_k pairwise distinct` |
| 905 | `b3320790` | `Row` | `Having exactly k elements` | `at least k and not at least k+1` |
| 906 | `3da45fb0` | `Row` | `Graph has diameter at most d` | `for every x, y there is a path of length at most d expressed with d-1 existentials (fixed d)` |
| 907 | `6a1be921` | `Row` | `Graph contains a fixed subgraph H` | `a sentence with card(V(H)) existential quantifiers` |
| 908 | `6b5a5000` | `Row` | `Graph is a clique, is triangle-free, has maximum degree at most d` | `quantifier-bounded first-order sentences` |
| 909 | `6586e957` | `Row` | `Group is abelian, nilpotent of class at most c` | `an equation sentence` |
| 910 | `96acedc7` | `Row` | `Dense order, no endpoints` | `single sentences` |


#### P10.C10 Finite Model Theory Landmarks  (leaves 911..917, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 911 | `e0d62f0c` | `Rule` | `Fagin-Stockmeyer Correspondences` | `over ordered finite structures existential SO equals NP (Fagin), Sigma_k^1 equals Sigma_k^p and full SO equals the polynomial hierarchy (Stockmeyer), FO(PFP) equals PSPACE (Abiteboul-Vianu)` |
| 912 | `7bf8147c` | `Rule` | `Immerman Result on Evenness` | `the fixed-point logic FO(LFP) over unordered finite structures cannot define evenness of the domain size, which is why capturing P needs an order or other extension` |
| 913 | `a9ae2f84` | `Rule` | `Failure of Classical Theorems on Finite Structures` | `compactness, completeness (Trakhtenbrot), Craig interpolation (Rosen) and the preservation theorems of Los-Tarski (Tait) and Lyndon (Ajtai-Gurevich) fail over finite structures` |
| 914 | `b17d4873` | `Rule` | `Locality and Zero-One Laws` | `first-order sentences have limiting probabilities 0 or 1 on uniform random graphs (Glebskii et al, Fagin); the 0-1 law also holds for FO(LFP) and finite-variable infinitary logic, but fails for monadic second-order logic (Kaufmann-Shelah)` |
| 915 | `c2662352` | `Rule` | `Query Languages` | `relational algebra and relational calculus equal first-order logic (Codd), conjunctive queries are NP-complete for combined complexity and in AC0 for data complexity; Datalog adds recursion; FO with aggregation cannot express connectivity` |
| 916 | `2e79d26c` | `Rule` | `Courcelle Applications` | `on graphs of bounded treewidth every MSO property (3-colourability, Hamiltonicity, vertex cover size) is decidable in linear time; the multiplicative constant is a tower of exponentials in the formula` |
| 917 | `5b3e2003` | `Rule` | `Descriptive Complexity Table` | `FO = AC0, FO plus majority = TC0, FO plus DTC = L, FO plus TC = NL, FO plus LFP = P, FO plus PFP = PSPACE, existential SO = NP, SO = PH (all on ordered finite structures)` |


### Part P11 — FALLBACK AND APPROXIMATION METHODS: LOGIC, SAT AND PROOF  (leaves 918..1030)


#### P11.C01 Diagnosis and Method Selection  (leaves 918..927, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 918 | `8c28af9a` | `Rule` | `Fragment Detection First` | `before any search test the cheap tractable classes in O(n + m): Horn and dual-Horn (count positive or negative literals per clause), 2-CNF (clause width), affine (XOR constraints recovered by gate detection), renameable Horn (a 2-SAT instance on the renaming variables), 0-valid and 1-valid; a hit gives a linear-time or Gaussian-elimination exact decision and the CDCL machinery is not needed (see 2-SAT Linear Time, Horn-SAT Linear Time, XOR-SAT, Schaefer Dichotomy)` |
| 919 | `be125538` | `Rule` | `Treewidth Diagnosis` | `compute a min-fill or min-degree elimination ordering of the primal or incidence graph in about O(n**2) time; if the width bound w is at most about 25 to 30 then dynamic programming over the tree decomposition decides SAT in O(2**w * poly) and counts models by the same table with polynomial weights, and knowledge compilation to d-DNNF has size at most n * 2**w` |
| 920 | `f5c81aa0` | `Rule` | `Structure Versus Randomness` | `uniform random k-CNF near density alpha_k is hard for every known solver (exponential in n); industrial instances have modularity-like community structure and heavy-tailed variable occurrence and are routinely solved with 10**6 variables by CDCL; measure the clause-to-variable ratio, the primal-graph modularity and the fraction of binary clauses to classify an instance before choosing a method` |
| 921 | `196907d7` | `Rule` | `Counting-Hard Pattern Detection` | `pigeonhole-type cardinality constraints (at-most-one over large sets, matching and scheduling formulations), parity constraints and multiplier equivalence are exponentially hard for plain CDCL (resolution lower bounds: Haken, Urquhart, and for multipliers via algebraic arguments), so detect them by pattern (pairwise at-most-one groups, XOR cycles, adder-tree miters) and switch to cardinality detection with cutting planes, Gauss-Jordan reasoning or algebraic (polynomial calculus) reasoning` |
| 922 | `ebff31d6` | `Rule` | `Heavy-Tail Diagnosis` | `run the solver on k >= 20 random seeds or variable orderings; a coefficient of variation of the runtime above 1 or a median far below the mean indicates a heavy-tailed (Pareto-like) distribution, in which case randomised restarts or a parallel portfolio give an expected speed-up; a near-constant runtime means search is deterministic in effect and more seeds do not help` |
| 923 | `1fdaa41e` | `Rule` | `Algorithm Selection Learning` | `SATzilla-style selection predicts the runtime of each solver from cheap instance features (variable and clause counts, ratio, balance of literal polarities, graph measures, probing statistics, short local-search and CDCL probe runs) and runs the predicted fastest, optionally with presolvers; the feature computation must cost much less than the solving time budget` |
| 924 | `40bdf169` | `Rule` | `Choosing Between Encodings` | `pairwise at-most-one for n <= 5 or 6, sequential counter or product encoding for larger n, totalizer or sorting network when the bound k varies and incremental tightening is needed, binary encoding only when propagation strength is irrelevant; the choice alters propagation strength more than size (see At-Most-One Sequential Counter, Cardinality Network Sizes)` |
| 925 | `bdc4d106` | `Rule` | `First-Order Method Choice` | `Horn or Datalog goals go to SLD or bottom-up evaluation, effectively propositional (BSR) goals are instantiated and sent to SAT, finite-model queries go to a finite model finder in increasing domain size, equational goals to superposition with KBO or LPO, higher-order goals to higher-order superposition or hammers with first-order translation (see Automated Reasoning Landscape)` |
| 926 | `8491f4cf` | `Rule` | `Theory Solver Selection` | `bounded-width bit-vector problems with few multipliers are bit-blasted (an n-bit adder costs O(n) gates, a multiplier or divider O(n**2), a barrel shifter O(n log n)), linear arithmetic uses simplex with branch and cut, difference constraints use negative-cycle detection, nonlinear real constraints use CAD-based or incremental-linearisation solvers, nonlinear integer constraints are incomplete by undecidability` |
| 927 | `3dc78f46` | `Rule` | `Decision Procedure Versus Search Switching` | `if a formula is in a theory with a decision procedure that is polynomial for the fragment (difference logic, EUF congruence closure, convex linear arithmetic) use the theory solver inside DPLL(T) rather than encoding to SAT; if the arithmetic is wide and nonlinear, bit-blast under a bound and increase the bound as an under-approximation` |


#### P11.C02 Preprocessing, Inprocessing and Structure Exploitation  (leaves 928..945, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 928 | `9139306f` | `Rule` | `Bounded Variable Elimination` | `eliminate variable x by replacing the clauses containing x or not x with all non-tautological resolvents when the number of resolvents does not exceed the number of removed clauses plus a growth bound (SatELite, Een-Biere 2005; solvers raise the bound in steps and limit the occurrence count); satisfiability is preserved, a reconstruction stack stores the removed clauses to extend models, and the cost per variable is O(occ(x)**2) clause resolutions with subsumption checking` |
| 929 | `f57c5757` | `Rule` | `Blocked Clause Elimination` | `a clause C is blocked on literal l in C if every resolvent of C with a clause containing not l is tautological; deleting blocked clauses preserves satisfiability (Kullmann, Jarvisalo-Biere-Heule) and can eliminate structure that blocks local search; covered clause elimination generalises it; model reconstruction flips the blocking literal when needed` |
| 930 | `3bc872ad` | `Rule` | `Equivalent Literal Substitution` | `strongly connected components of the binary implication graph (Tarjan, O(n + m)) are literals that must be equal; replace each component by a representative literal and remove duplicate and tautological clauses` |
| 931 | `2e43dc08` | `Rule` | `Failed Literal Probing` | `assume literal l and propagate; if a conflict arises then not l is a unit; restricting probes to roots of the binary implication graph (Lynce-Marques-Silva) keeps the cost to one propagation per root, and hyper-binary resolution adds the implied binary clauses found on the way` |
| 932 | `cbb12d1e` | `Rule` | `Vivification` | `for a clause C, assume the negation of its literals one at a time and propagate; if a conflict or an implied literal occurs, C is shortened or removed (Piette-Hamadi-Sais, Luo et al); the cost is one propagation per clause literal and it strengthens both original and learned clauses` |
| 933 | `5fc032b9` | `Rule` | `Subsumption and Self-Subsuming Resolution` | `backward subsumption uses occurrence lists on the literal with the fewest occurrences and a 64-bit clause signature (one AND test) as a filter before the subset check; self-subsuming resolution strengthens D to D minus l when C minus l' subsets D for a resolving pair` |
| 934 | `41f1330e` | `Rule` | `Bounded Variable Addition` | `a biclique of m * n binary clauses (a_i or b_j) is replaced by m + n clauses (a_i or x), (not x or b_j) with one fresh variable, a quadratic-to-linear compression that preserves projected models (checked for m = 3, n = 4: 12 clauses to 7) and is expressible in DRAT as extended resolution (Manthey-Heule-Biere 2012)` |
| 935 | `926a45cb` | `Rule` | `Gauss-Jordan Inprocessing` | `detect XOR constraints from clause patterns (2**(k-1) clauses over k variables), keep them in a GF(2) matrix and propagate with row reduction during search (CryptoMiniSat); polynomial on Tseitin-type formulas where resolution is exponential (a Tseitin system on K4 with odd total charge is refuted by GF(2) elimination, checked)` |
| 936 | `07219ed4` | `Rule` | `Cardinality Detection and Pseudo-Boolean Reasoning` | `recover at-most-k constraints from pairwise clause groups and from adder encodings, solve with cutting-plane reasoning (division and saturation rules, as in RoundingSat), which gives polynomial-size refutations of the pigeonhole principle that resolution cannot have` |
| 937 | `ccb39873` | `Rule` | `Extension Variables and Extended Resolution` | `introducing a definition y <-> (a and b) is a conservative step; Cook 1976 gave polynomial-size extended resolution proofs of the pigeonhole principle; modern solvers use it implicitly through bounded variable addition and through re-encoding of cardinality constraints` |
| 938 | `55ddd5ba` | `Rule` | `Algebraic Proof Methods for Arithmetic Circuits` | `equivalence of multiplier circuits is hard for CDCL; computer-algebra approaches (Groebner basis or polynomial calculus with modular elimination over rewritten gate polynomials, e.g. AMulet and related tools) verify multipliers with a certified proof in the PAC format` |
| 939 | `76d91eca` | `Rule` | `Symmetry Breaking` | `compute the automorphism group of the formula graph (colour-refinement plus search, nauty, Bliss or saucy) and add lex-leader constraints for generators (Shatter, BreakID: O(n) clauses per generator, static) or learn symmetric clauses dynamically; for the pigeonhole formula it removes the S_(n+1) x S_n symmetry, but static lex-leader constraints for generators only partially break the symmetry` |
| 940 | `9d6dbc4f` | `Rule` | `Lookahead Cubes` | `a lookahead solver (march) picks branching literals by measured propagation gain and cuts the tree when the number of free variables falls below a threshold (depth or variable-count cutoff), producing cubes that CDCL solves in parallel; this is the cube-and-conquer scheme behind the Pythagorean triples and Schur five proofs` |
| 941 | `76122faa` | `Rule` | `Dynamic Programming on Tree Decompositions` | `SAT in O(2**w * n) and counting in O(2**w * n) arithmetic operations on bounded-width structure; implementations compile the formula to a join tree with projected counting (DPMC, sharpSAT-TD) and are competitive with component-caching solvers for width below about 20` |
| 942 | `a0dd4ed6` | `Rule` | `Knowledge Compilation` | `d-DNNF, SDD and OBDD representations support model counting, conditioning and weighted counting in time linear in the compiled size; the compilation can be exponential, so use a compiler with a time and size budget (c2d, D4) and fall back to sampling when it fails` |
| 943 | `2d43c0d1` | `Rule` | `BDD Variable Ordering` | `optimal ordering is NP-complete (Bollig-Wegener); heuristics are static (interleaving related bits) or dynamic (Rudell sifting: move each variable through all positions, keep the best); an n-bit adder has a linear-size OBDD under interleaved ordering and exponential size under the separated ordering, while the middle output bit of an n-bit multiplier needs exponential OBDD size for every ordering (Bryant 1991)` |
| 944 | `01ef7167` | `Rule` | `Ackermann and Congruence Encodings` | `eliminating uninterpreted function applications f(x_i) by fresh variables and adding congruence constraints x_i = x_j implies f_i = f_j costs n*(n-1)/2 constraints per function symbol (quadratic), versus congruence closure in O(n log n) lazily` |
| 945 | `bd2399d1` | `Rule` | `Small-Model Bounds` | `ILP feasibility has a solution whose entries are bounded by n*(m*a)**(2*m+1) for m constraints, n variables and coefficients of absolute value at most a (Papadimitriou), so bounded-domain encodings to SAT are complete once the bound is large enough, at the price of bit-blasting width O(m log(m*a))` |


#### P11.C03 Local Search and Message Passing  (leaves 946..956, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 946 | `3c65fc18` | `Rule` | `WalkSAT and Focused Random Walk` | `pick a random unsatisfied clause, with noise probability p flip a random variable of it, otherwise flip the variable of minimum break count (the freebie move with break 0 is taken when available); noise is tuned between about 0.5 and 0.6 for random 3-SAT, and make and break counts are maintained incrementally in O(occurrences of the flipped variable) per flip` |
| 947 | `8fc344b0` | `Rule` | `probSAT Break-Only Rule` | `choose a variable x of the unsatisfied clause with probability proportional to (eps + break(x))**(-cb) (polynomial form, eps = 0.9 and cb about 2.06 for 3-SAT) or cb**(-break(x)) (exponential form, cb about 2.5 for 3-SAT, 3.7 for 5-SAT, 5.4 for 7-SAT) (Balint-Schoning 2012); it needs no restarts or noise and solves large random 3-SAT up to density about 4.2` |
| 948 | `557e7266` | `Rule` | `Papadimitriou 2-SAT Random Walk` | `for a satisfiable 2-CNF the unbiased focused random walk finds a solution in expected at most n**2 flips (gambler's ruin on the Hamming distance to a fixed solution, which decreases with probability at least 1/2 at each step); simulation on n = 20 satisfiable instances gave a mean of about 27 flips, far below the bound 400` |
| 949 | `ffd5dd4f` | `Rule` | `Schoning Restarts as an Exact Method` | `restart after 3n flips and repeat about (4/3)**n times for 3-SAT; the random walk with restarts is the only incomplete method with a proven exponential-time guarantee (see Schoning Algorithm)` |
| 950 | `054081df` | `Rule` | `GSAT and Tabu Variants` | `flip the variable with the largest net gain in satisfied clauses (including sideways moves) with random restarts (Selman-Levesque-Mitchell 1992); tabu lists and plateau walks avoid cycling, and weighted versions add clause weights that increase on unsatisfied clauses (breakout method)` |
| 951 | `3568c6a3` | `Rule` | `Clause Weighting Local Search` | `SAPS (scaling and probabilistic smoothing), PAWS (pure additive weighting), Sparrow (weights with probability distribution over break values), yalsat and CCAnr (configuration checking: a variable may flip only if a neighbour variable changed since its last flip, which prevents short cycles) are the state of the art for structured satisfiable instances` |
| 952 | `f8ed67d0` | `Rule` | `Local Search Inside CDCL` | `solvers such as Kissat and CaDiCaL periodically run a short local search (WalkSAT or probSAT style) from the saved phases and use the best assignment as the target phase (rephasing), which finds solutions faster on satisfiable instances with no effect on unsatisfiable ones` |
| 953 | `e4d1c592` | `Rule` | `Survey and Belief Propagation Decimation` | `survey propagation passes messages along the factor graph (O(k) work per clause-variable edge per iteration) and fixes the most biased variables, then calls local search or unit propagation; it solves random 3-SAT with 10**6 variables up to density about 4.2 (Mezard-Parisi-Zecchina) while BP-guided decimation provably fails above density of order 2**k * ln k / k (Coja-Oghlan)` |
| 954 | `e184b10d` | `Rule` | `Failure Modes of Local Search` | `it cannot prove unsatisfiability, stalls on plateaus when break counts are uniformly positive, performs poorly on instances with long implication chains and equivalence structure (miters, bounded model checking) where unit propagation is essential, and its flip rate (millions per second) is useless when satisfying assignments are exponentially rare and isolated (frozen variables above the clustering density)` |
| 955 | `5f6c8bbb` | `Rule` | `Simulated Annealing and Parallel Tempering` | `for MaxSAT and weighted constraint problems replace greedy flips by Metropolis moves at temperature T; parallel tempering exchanges replicas at neighbouring temperatures and improves ergodicity on rugged landscapes; no guarantee but standard on spin-glass-like random instances` |
| 956 | `8a43a5ff` | `Rule` | `Approximation Algorithms for MaxSAT` | `random assignment satisfies 1 - 2**(-k) of the clauses of a k-CNF in expectation, Johnson's derandomised greedy achieves the same deterministically, SDP rounding gives 0.878 for MAX-2-SAT (Goemans-Williamson), improved to 0.940 (Lewin-Livnat-Zwick), and Hastad's theorem shows 7/8 for MAX-3-SAT is optimal unless P = NP` |


#### P11.C04 Portfolio, Restart and Parallel Strategies  (leaves 957..964, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 957 | `3aeabdaa` | `Rule` | `Luby Universal Restart Strategy` | `restart after t_i * u conflicts with t = 1, 1, 2, 1, 1, 2, 4, 1, 1, 2, 1, 1, 2, 4, 8, ... (checked), whose first 2**k - 1 terms sum to k * 2**(k-1); it is within a logarithmic factor of the optimal fixed restart cutoff for any runtime distribution (Luby-Sinclair-Zuckerman) without knowing the distribution` |
| 958 | `037f7428` | `Rule` | `Dynamic Restarts and Blocking` | `glucose-style restarts when the average LBD of the last 50 conflicts exceeds the global average by a factor 1/0.8, blocked when the trail is unusually large (the solver is close to a solution); stable and focused modes alternate with geometric growth of the mode lengths in current solvers` |
| 959 | `116df753` | `Rule` | `Parallel Portfolio Speed-Up Law` | `running k independent randomised copies and stopping at the first finish has expected time E[min of k i.i.d. runs]; the speed-up is about k for an exponential runtime distribution, superlinear for heavy-tailed distributions, and 1 for deterministic runtimes; sequential round-robin interleaving of k solvers costs at most k times the best solver` |
| 960 | `1ae3ac4e` | `Rule` | `Clause Sharing Policy` | `exchange learned clauses of LBD at most 2 and size at most 8 (or by adaptive thresholds) between portfolio members, import at restart points, filter duplicates by hashing; unrestricted sharing floods memory and slows propagation, no sharing wastes learning` |
| 961 | `50c51fae` | `Rule` | `Cube-and-Conquer Scheduling` | `the lookahead phase produces cubes in a tree; load imbalance is the main loss, so use many more cubes than cores (10 to 100 times), order by predicted difficulty, and stop remaining cubes when one is satisfiable; for unsatisfiable instances the total work is the sum over cubes and can exceed the sequential time on easy instances` |
| 962 | `67963379` | `Rule` | `Divide-and-Conquer by Variable Partition` | `guiding-path or scattering partitions assign the first d decisions on 2**d subproblems; with dynamic work stealing the overhead stays small but imbalance can be large because the subtree sizes are heavy-tailed` |
| 963 | `bee5f0ac` | `Rule` | `Anytime and Interruptible Solving` | `run a fast incomplete method (local search or preprocessing with a short budget) before the complete solver, and give the complete solver the remaining budget, reusing learned units and phases; for MaxSAT report the best model found and the current lower bound so that the gap certifies approximation quality` |
| 964 | `1c7bdbeb` | `Rule` | `Distributed Solving Hazards` | `communication cost is dominated by clause sharing, memory per node by learned clause databases (the database grows roughly linearly with conflicts until reduction), and reproducibility requires deterministic synchronisation barriers, which reduce speed-up` |


#### P11.C05 Bounded and Unbounded Model Checking  (leaves 965..978, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 965 | `247461e1` | `Rule` | `BMC Encoding Cost` | `unrolling a transition relation of size size(T) for k steps gives O(k * size(T)) clauses and k * state-width variables, with a property clause over all k+1 frames; a 3-bit counter has a counterexample to "value is never 7" first at k = 7 (checked); bugs of depth d need k >= d, so the method is a refutation technique and proves absence of bugs only to depth k` |
| 966 | `5a32c6e5` | `Rule` | `Completeness Thresholds and Diameter` | `BMC becomes complete at k equal to the reachability diameter (longest shortest path from the initial states) or the recurrence diameter (longest loop-free path), which can be exponential in the number of state bits and is itself hard to compute (a QBF problem)` |
| 967 | `8a3b75b8` | `Rule` | `k-Induction` | `prove the property for k steps from the initial states (base case = BMC) and show that k consecutive good states cannot be followed by a bad state (step case); the simple-path constraint that states of a path are pairwise distinct adds C(k+1,2) disequality constraints of O(state width) clauses each, makes the method complete for finite systems at k at least the recurrence diameter, and non-inductive properties need strengthening invariants` |
| 968 | `b7bd0546` | `Rule` | `IC3 and Property-Directed Reachability` | `maintain frames F_0 = Init, F_1, ... of clauses over-approximating the states reachable in at most i steps with F_i implies F_(i+1) and F_i and T implies F_(i+1) primed; block each counterexample to induction by a relative-inductive clause generalised by dropping literals, propagate clauses forward, and stop when F_i equals F_(i+1) (an inductive invariant) (Bradley 2011); every SAT call involves one transition step, so there is no unrolling cost` |
| 969 | `12868870` | `Rule` | `Interpolation-Based Model Checking` | `split the BMC refutation into A (initial states and one step) and B (remaining steps plus bad) and take the Craig interpolant as an over-approximate image; iterate until the interpolant implies the accumulated reached set (McMillan 2003); the interpolant size is linear in the proof size` |
| 970 | `d012ec54` | `Rule` | `CEGAR and Lazy Abstraction` | `abstract the program or system (predicate abstraction or localisation), model-check the abstraction, replay a counterexample on the concrete model by BMC, and on spuriousness refine with the unsat core or interpolants; lazy abstraction refines only along the explored path (Henzinger et al, McMillan Impact)` |
| 971 | `4ceee175` | `Rule` | `Symbolic Model Checking with BDDs` | `represent state sets and the transition relation as BDDs, compute images by relational product with early quantification and a partitioned (clustered) transition relation; this verified systems with about 10**20 states in 1990 (Burch-Clarke-McMillan-Dill) and with dynamic reordering handles larger designs, but fails on multiplier-like logic and wide data paths` |
| 972 | `bd7a986d` | `Rule` | `Constrained Horn Clauses and Spacer` | `verification conditions of programs become constrained Horn clauses over arithmetic and arrays, solved by PDR over theories using model-based projection to generalise (Spacer, Komuravelli-Gurfinkel-Chaki); the decidable fragments are linear arithmetic with recursion-free clauses, in general the problem is undecidable` |
| 973 | `1e88a32f` | `Rule` | `Partial Order Reduction` | `explicit-state exploration with ample, persistent or stubborn sets and sleep sets explores one representative interleaving of independent actions, replacing up to n! orderings of n independent steps by a small number of orderings while preserving deadlocks (and LTL without next when the stuttering and visibility conditions hold)` |
| 974 | `14550f2c` | `Rule` | `Symmetry Reduction` | `quotient the state space by the group of process permutations (up to factor n! for n symmetric processes) by storing canonical representatives; computing canonical forms is graph-isomorphism hard, so approximate orbit representatives are used` |
| 975 | `99b9490f` | `Rule` | `Bitstate Hashing` | `store states in a Bloom filter with k hash functions and m bits; after n states the false-positive (missed state) probability is (1 - e**(-k*n/m))**k, so coverage degrades gracefully but gives no proof (Holzmann supertrace)` |
| 976 | `6e73a081` | `Rule` | `Statistical Model Checking` | `estimate the probability of a property by sampling N >= ln(2/delta) / (2 * eps**2) random executions so that the estimate is within eps of the truth with confidence at least 1 - delta (Chernoff-Hoeffding; eps = 0.01 and delta = 0.01 need 26492 samples); sequential probability ratio tests reduce samples when the true value is far from the threshold; rare events need importance splitting or cross-entropy methods` |
| 977 | `4a6f5cfe` | `Rule` | `LTL Model Checking Pipeline` | `translate the negated formula to a Buchi automaton of size up to 2**(O(length)) (on-the-fly tableau translation), take the product with the system and search for an accepting lasso by nested depth-first search or Tarjan SCC in O(size(M) * size(A)); SAT-based LTL BMC encodes a loop selector for the lasso with O(k * formula length) variables (Biere et al)` |
| 978 | `418b9a62` | `Rule` | `Determinisation Costs` | `determinising a Buchi automaton to Rabin or parity form costs 2**(O(n log n)) states (Safra, Piterman), so avoid it by using alternating, limit-deterministic or generalised Buchi automata for model checking, and use deterministic automata only for synthesis` |


#### P11.C06 SMT Theory Fallbacks and Combination Costs  (leaves 979..994, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 979 | `a5faabb3` | `Rule` | `Incremental Linearisation` | `abstract each nonlinear term x * y by a fresh variable and refine with lemmas (sign and zero lemmas, monotonicity, tangent planes at the model point) only when the linear model violates the product (Cimatti-Griggio-Irfan-Roveri); effective on moderate-degree nonlinear integer and real problems, incomplete for unsatisfiable nonlinear integers where termination is not guaranteed` |
| 980 | `372455ea` | `Rule` | `MCSAT and NLSAT` | `model-constructing satisfiability assigns theory variables incrementally and explains conflicts by a single CAD cell computed on demand (Jovanovic-de Moura 2012), avoiding the full projection; worst-case doubly exponential in the number of variables, usually fast with good variable orders` |
| 981 | `844f17f0` | `Rule` | `Interval Constraint Propagation and Delta-Decisions` | `contract boxes with interval arithmetic and branch (branch-and-prune); dReal decides the delta-weakening of a formula over bounded reals: unsat answers are exact, sat answers mean a delta-perturbation of the constraints is satisfiable (Gao-Avigad-Clarke); it handles transcendental functions that no CAD can` |
| 982 | `c52b0aea` | `Rule` | `Virtual Substitution and Cylindrical Decomposition Tradeoff` | `virtual substitution (Weispfenning) eliminates variables of degree at most 2 or 3 with symbolic test points and is far cheaper than CAD for low degree; CAD handles any degree with doubly exponential cost in the number of variables; choose by degree and number of quantified variables` |
| 983 | `7b0e7f60` | `Rule` | `Sum-of-Squares Certificates for Polynomial Constraints` | `Positivstellensatz refutations of degree 2d need a Gram matrix of dimension C(n + d, d) (66 for n = 10, d = 2), solved by semidefinite programming and rounded to rational certificates checked in exact arithmetic; complete in principle (Stengle), practical only for small n and d` |
| 984 | `8cf3b96b` | `Rule` | `Cutting Planes and Branch-and-Cut for LIA` | `Gomory mixed-integer cuts and cuts from proofs (Dillig-Dillig), unit-two-variable-per-inequality special cases, the Omega test (exact elimination when a coefficient is plus or minus 1, otherwise dark and grey shadows); modern SMT solvers combine simplex, bound propagation, cuts and branching with diophantine equation solving (Griggio)` |
| 985 | `2702e89a` | `Rule` | `Automata-Based Presburger` | `construct a finite automaton for each atom and perform projection and determinisation per quantifier (LASH, MONA-style), with non-elementary worst case; it supports unbounded quantifier alternation where DPLL(T) cannot, and Cooper elimination with unit propagation is the alternative for small quantified instances` |
| 986 | `7cd0a410` | `Rule` | `Fourier-Motzkin Growth and Alternatives: eliminating a variable with p lower and q upper bounds yields p * q inequalities, and repeated elimination of n variables can square the count each time, from m inequalities to about (m/2)**(2**n) (recurrence m` | `(m/2)**2 gives 16, 64, 1024, 262144 for 16 inequalities); use simplex for feasibility and Fourier-Motzkin only for projection with redundancy removal (Chernikova, Imbert acceleration)` |
| 987 | `571efda7` | `Rule` | `Model-Based Theory Combination Versus Arrangements` | `Nelson-Oppen over n shared variables for non-convex theories may need to try every arrangement, the Bell number B(n) of equivalence relations (B(10) = 115975, checked), so use model-based combination that asks for an equality only when the current model makes it true (de Moura-Bjorner), plus relevancy filtering` |
| 988 | `65eff13b` | `Rule` | `Combination with Finite-Domain Theories` | `bit-vectors are not stably infinite, so plain Nelson-Oppen is unsound; use polite theory combination (Ranise-Ringeissen-Zarba), gentle theories (Jovanovic-Barrett) or push bit-vector reasoning to bit-blasted SAT with the shared equalities encoded as XNOR gates` |
| 989 | `8eb62f6c` | `Rule` | `Bit-Vector Abstraction and Refinement` | `under-approximate by reducing widths or restricting values (a SAT answer is a valid model after check, an unsat answer is only for the restriction) and over-approximate by replacing multipliers and dividers with uninterpreted functions (an unsat answer is valid, a sat answer needs refinement lemmas); alternate until the two meet` |
| 990 | `44b5b5f1` | `Rule` | `Array Lemmas on Demand` | `instantiate read-over-write and extensionality lemmas only for indices appearing in the formula (weak equivalence graph, Christ-Hoenicke); the array property fragment (Bradley-Manna-Sipma) instantiates universally quantified guarded formulas over the index set, at a cost polynomial in the number of index terms to the power of the quantifier count` |
| 991 | `2022e3d7` | `Rule` | `Quantifier Instantiation Strategies` | `E-matching with triggers (Simplify, Z3) instantiates modulo congruence classes and risks matching loops; model-based quantifier instantiation (Ge-de Moura) checks the current candidate model against the quantified formula and adds counterexample instances, and is complete for the essentially uninterpreted fragment; counterexample-guided quantifier instantiation (Reynolds et al) uses model values or bounds for linear arithmetic; finite model finding handles satisfiable cases; enumerative instantiation is a complete fallback for finite-signature fragments` |
| 992 | `6919507c` | `Rule` | `String and Regular Constraint Solving` | `lazy length abstraction, normal forms for concatenation equalities, regular membership by Brzozowski derivatives or automata, bounded-length SAT encodings as an incomplete fallback; the satisfiability of word equations with length constraints is open, so solvers are incomplete` |
| 993 | `907bb940` | `Rule` | `Floating-Point Reasoning` | `bit-blast with symbolic multiplier, divider and square-root circuits (SymFPU style) for exactness, or ICP with rounding-aware interval arithmetic for speed on wide formats, or search by real-valued optimisation of a distance function (XSat style, incomplete); use abstraction to the reals for properties insensitive to rounding` |
| 994 | `63e1e856` | `Rule` | `Optimisation Modulo Theories` | `branch-and-bound on the objective inside DPLL(T) with simplex over rationals (Sebastiani-Tomasi), lexicographic, Pareto and MaxSMT by core-guided search; the linear objective over LRA is solved exactly, over LIA by cuts and branching, with anytime lower and upper bounds` |


#### P11.C07 Quantified Formulas, QBF and Dependency Quantifiers  (leaves 995..1001, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 995 | `13a6675c` | `Rule` | `QBF Solving by QCDCL` | `extend CDCL to quantifier prefixes with universal reduction (delete trailing universal literals from learned clauses) and long-distance resolution (Zhang-Malik); learned cubes for satisfiable branches; memory and proof size are exponential in the worst case since QBF is PSPACE-complete` |
| 996 | `e4cd965f` | `Rule` | `QBF by Expansion and CEGAR` | `expansion solvers (RAReQS) expand universal variables incrementally by CEGAR over abstractions: a 2QBF exists x forall y phi is decided by alternating a SAT call for a candidate x on the instances collected so far with a SAT call refuting it by a counterexample y, which is added as a new instance; at most 2**(number of y variables) iterations, typically few` |
| 997 | `90bbcef2` | `Rule` | `Dependency Schemes and QBF Preprocessing` | `standard and reflexive resolution-path dependency schemes weaken the prefix order so more variables can be reordered or eliminated; QBCE, universal expansion with a size limit and equivalence reasoning (Bloqqer) typically shrink instances before search; the certificates are QRAT proofs` |
| 998 | `87c7d348` | `Rule` | `QBF Certificates` | `a true QBF has Skolem-function certificates and a false one has Herbrand-function certificates of possibly exponential size; extraction from QCDCL and expansion proofs is polynomial in the proof size` |
| 999 | `599e0762` | `Rule` | `DQBF Solving` | `dependency quantified Boolean formulas (Henkin quantifiers, each existential with its own dependency set) are NEXPTIME-complete; solvers eliminate dependencies by expansion or by reduction to QBF when the dependency sets form a chain, with HQS using elimination sets chosen by a minimum-cost heuristic` |
| 1000 | `f78c9806` | `Rule` | `Synthesis and Strategy Problems as QBF` | `bounded synthesis of controllers and winning strategies for safety games are exists-forall problems solved by CEGIS; reactive synthesis for LTL is 2EXPTIME-complete, with GR(1) specifications in polynomial time (cubic in the state space)` |
| 1001 | `00f85286` | `Rule` | `Incomplete Quantifier Reasoning for SMT` | `when MBQI and E-matching do not terminate, run enumerative instantiation with a bounded depth and a finite model finder in parallel; sat is credible only with a model, unsat only with an instantiation proof, and timeouts are the typical outcome for undecidable cases` |


#### P11.C08 Approximate Counting and Sampling  (leaves 1002..1010, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1002 | `87c79524` | `Rule` | `Karp-Luby-Madras DNF Counting` | `the number of satisfying assignments of a DNF with m terms is estimated by sampling a term proportional to its model count, a uniform model of it, and scoring one when the sampled term is the first satisfied term; the estimator is unbiased and an FPRAS needs O(m * log(1/delta) / eps**2) samples (a test with 12 terms over 14 variables gave 8102 against the exact 8092 with 40000 samples)` |
| 1003 | `d631b993` | `Rule` | `Hashing-Based Approximate Model Counting` | `add m random XOR constraints (each variable included with probability 1/2, a 2-universal hash family) until a cell contains at most a pivot number of models, then estimate the count as cell size * 2**m; repeating and taking the median boosts confidence to 1 - delta with O(log n * log(1/delta) / eps**2) SAT oracle calls in the improved algorithm (ApproxMC, Chakraborty-Meel-Vardi); long XORs make solvers slow, so sparse XOR and Gaussian-integrated solvers are used heuristically` |
| 1004 | `2e56baa8` | `Rule` | `Stockmeyer Approximate Counting` | `counting within a factor 1 + 1/poly is in BPP**NP by hashing with random linear maps (Stockmeyer 1983); no approximation within any constant factor is possible in polynomial time unless NP = RP for general #SAT because SAT reduces to approximating the count` |
| 1005 | `b50bc70e` | `Rule` | `Almost-Uniform Sampling by Hashing` | `UniGen-style samplers pick a hash cell of expected small size and sample uniformly within it by enumeration, giving a distribution within a multiplicative tolerance of uniform with a guarantee that depends on the hash independence; approximately exchangeable with counting for self-reducible problems (Jerrum-Valiant-Vazirani)` |
| 1006 | `4eeca48c` | `Rule` | `Partial Rejection Sampling` | `for k-CNF in the extremal local lemma regime resample only the violated clauses and their neighbours, producing exactly uniform solutions (Guo-Jerrum-Liu 2019) in expected near-linear time when the clauses overlap in a restricted way` |
| 1007 | `e743719c` | `Rule` | `MCMC Approximate Counting for Bounded-Degree k-CNF` | `Glauber dynamics on solutions with the Moitra or Jain-Pham-Vuong path coupling yields an FPRAS when each variable occurs in at most d clauses and k is at least about a constant times log d; counting is hard to approximate (no FPRAS unless NP = RP) once d is above roughly 2**(k/2) (Bezakova-Galanis-Goldberg-Stefankovic)` |
| 1008 | `acfa4e76` | `Rule` | `Model Counting by Component Caching and Compilation` | `exact counters (sharpSAT, Cachet, D4, GPMC) split the residual formula into variable-disjoint components, cache the component counts by canonical key, and use CDCL-style learning; running time is exponential in the treewidth of the dynamically decomposed structure` |
| 1009 | `7ca209c0` | `Rule` | `Weighted Counting and Probabilistic Inference` | `weighted model counting reduces Bayesian network inference and probabilistic logic programs to CNF counting with chance variables, giving exact inference in time exponential in treewidth, or approximate with hashing or sampling with rigorous (eps, delta) guarantees` |
| 1010 | `22eea57d` | `Rule` | `Random Sampling of Solutions by Local Search and Hashing` | `WalkSAT with noise samples biased solutions (not uniform); to estimate the number of solutions of a satisfiable instance combine SAT oracle sampling with a Markov chain (Jerrum-Sinclair-style) only when connectivity is guaranteed, which fails above the clustering density of random k-SAT` |


#### P11.C09 Proof-Size Control and Certification  (leaves 1011..1020, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1011 | `bbfbc8a0` | `Rule` | `DRAT and LRAT Certificates` | `a DRAT proof lists learned clauses (each must have the reverse unit propagation property or be resolution asymmetric tautologies) and deletions; backward checking (drat-trim) first marks the core lemmas and verifies only those, trimming the proof; LRAT adds unit-propagation hints so that checking takes time linear in the proof, and verified checkers (cake_lpr) certify unsatisfiability with a formally proven kernel` |
| 1012 | `4e413b97` | `Rule` | `Proof Size Versus Solving Time` | `proof size grows with the number of learned clauses times their average length, typically megabytes to hundreds of gigabytes for hard industrial instances; the Boolean Pythagorean triples proof was about 200 TB before compression and was reduced to about 68 GB for verification, and the Schur number five proof was roughly 2 petabytes (Heule)` |
| 1013 | `3e7ee75d` | `Rule` | `Cube-Wise Proof Splitting` | `certify an unsatisfiable cube-and-conquer run by a proof per cube plus a proof that the cubes cover all assignments (a tautology check on the cube tree), so that proofs are checked in parallel and individually small` |
| 1014 | `0caf92cf` | `Rule` | `Reducing Proof Size` | `disable or limit preprocessing that creates many clauses (bounded variable addition produces definitions), turn off clause minimisation extensions that lengthen justification, delete clauses aggressively (deletions are cheap in DRAT), use binary proof format, and compress by pivot recycling and lower-unit promotion` |
| 1015 | `18ae0508` | `Rule` | `SAT Model Certificates` | `a satisfying assignment is checked in time linear in the formula size, but only if preprocessing model reconstruction is applied correctly (BVE and BCE stacks); validate the final model against the original formula, never the preprocessed one` |
| 1016 | `a3150be4` | `Rule` | `SMT Proof Production` | `proofs are emitted in Alethe, LFSC or CPC formats with theory lemmas justified by Farkas coefficients for linear arithmetic (checked in exact rationals), congruence chains for EUF, and bit-blasting proofs for bit-vectors; the checker only needs to verify each step locally` |
| 1017 | `e13452f1` | `Rule` | `Farkas Lemma Certificates` | `an infeasible system A x <= b has a nonnegative combination y with y**T A = 0 and y**T b < 0, giving a linear-size certificate verified by one matrix-vector product in exact arithmetic` |
| 1018 | `04c9ecdd` | `Rule` | `Interpolant Size Control` | `interpolants extracted from resolution proofs have size linear in the proof size (McMillan, Pudlak); smaller interpolants come from smaller proofs, from interpolation systems chosen by strength (strong, weak, or the symmetric system), and from post-processing by BDD or SAT-based minimisation` |
| 1019 | `6ba2d48b` | `Rule` | `Unsatisfiable Core Minimisation` | `shrink a core by iterating the solver on the core (until fixpoint), by clause-set trimming through the proof, or by deletion-based MUS extraction with at most one solver call per clause (m calls) and recursive model rotation for speed; the result is minimal (no clause removable), not minimum` |
| 1020 | `3010af77` | `Rule` | `Independent Result Validation` | `run a second solver of different design, replay counterexamples through a simulator, fuzz the solver with a delta-debugging reducer (ddSMT, cnfdd), and compare answers across solvers on the same instances to detect soundness bugs before trusting a result` |


#### P11.C10 Failure Modes and Diagnostics  (leaves 1021..1030, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1021 | `95349179` | `Rule` | `Memory Blow-Up Diagnosis` | `for CDCL watch the learned clause database size, trail length and BVE occurrence growth; memory exhaustion usually comes from unbounded learned clauses (tune reduction by LBD tiers), from preprocessing resolvent growth (bounded elimination), or from enormous proofs (switch off logging or proof streaming)` |
| 1022 | `8ee9be29` | `Rule` | `Plateau and Thrashing Diagnosis` | `a solver that restarts rapidly with few propagations per conflict is on a hard combinatorial core; check conflicts per second (10**4 to 10**5 per core is typical on industrial instances, 10**3 or less on hard crafted), mean LBD of learned clauses (small is good), and decision level at conflicts` |
| 1023 | `7c789b8a` | `Rule` | `Encoding Pathology Diagnosis` | `poor propagation shows as many decisions per conflict (weak encodings of cardinality or arithmetic) or as exponentially many models in a symmetric search space; remedies are stronger encodings (sequential counter, totaliser), symmetry breaking, or channeling constraints between redundant encodings` |
| 1024 | `7afd4d5d` | `Rule` | `Unexpected Satisfiability Statuses` | `if a solver returns unsat on a formula believed satisfiable, check clause generation with a model checker on small sizes, then the encoding of the property and the frame axioms, then the solver; if a model fails the original formula, suspect preprocessing reconstruction or an unsound extension, and replay with the simplest solver` |
| 1025 | `0501b420` | `Rule` | `Timeout Triage` | `classify timeouts by running a short local search (satisfiable-looking), a short lookahead (hard combinatorial), and a structural analysis (treewidth, XOR content); satisfiable-looking instances go to local search or CDCL with phase hints, combinatorial ones to cube-and-conquer, structured ones to compilation or algebraic methods` |
| 1026 | `ef1b2fbf` | `Rule` | `Incompleteness Awareness for Undecidable Theories` | `for nonlinear integer arithmetic, general quantifiers and strings with lengths, solvers answer unknown or time out; treat sat with a model and unsat with a proof as the only definitive answers and report unknown otherwise` |
| 1027 | `b129ac2a` | `Rule` | `Soundness Risks of Incomplete Preprocessing` | `aggressive inprocessing combined with assumptions or incremental solving requires freezing assumption variables from elimination and substitution; bugs here are the main source of wrong unsat answers in incremental interfaces` |
| 1028 | `e3ec4621` | `Rule` | `Numerical Pitfalls in Arithmetic Solvers` | `floating-point simplex implementations can be unsound; sound solvers use exact rational arithmetic (with fast paths in machine integers and overflow detection) and certify infeasibility by Farkas lemma; delta-decision procedures are exact only up to the declared delta` |
| 1029 | `4901d7a9` | `Rule` | `Scaling Laws for Back-of-the-Envelope Estimates` | `exhaustive truth table 2**n evaluations (n = 30 needs about 10**9, feasible; n = 60 infeasible), Schoning 1.3334**n (n = 100 gives about 3 * 10**12 expected flips), brute-force Presburger and CAD blow-ups are doubly exponential, and model counting by DP is 2**w for width w; use these to decide before launching` |
| 1030 | `f6261de9` | `Rule` | `Choosing an Approximation Class` | `exact decision (SAT, SMT) when the structure allows, bounded verification (BMC, bounded domain) when only counterexamples matter, abstraction (CEGAR, over-approximation) when only proofs matter, sampling and hashing when counts matter, local search when only satisfying assignments of a satisfiable instance matter` |


# 17. REGENERATION
Rebuild `.vlogic` from `logic-and-proof.md` whenever the embedded SHA-256 (§16.3) changes.
