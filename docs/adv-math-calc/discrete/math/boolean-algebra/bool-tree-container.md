# BOOLEAN ALGEBRA AND LOGIC CIRCUITS TREE CONTAINER — `BoolTree` (`$std::tree::bool`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `boolean-algebra-logic-circuits.md`

- **NOTE**: New **sub-namespace member** `$std::tree::bool` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 793 entries** of [`boolean-algebra-logic-circuits.md`](./boolean-algebra-logic-circuits.md) (342 table rows + 451 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16471..E16478` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"Boolean algebra and digital logic: identities, function classes, circuits, representations and synthesis fallbacks"*

```mermaid
flowchart LR
    CAT["boolean-algebra-logic-circuits.md<br/>(793 entries)"] --> BLD["BoolTreeBuilder"] --> V[".vbool (mmap, CRC32C)"] --> TREE["BoolTree"] --> EMIT["BoolEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **13 Parts**, **53 Chapters**, **86 Groups**, **793 Leaves** (451 rules + 342 rows), **153 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **14482 B (~14.1 KiB)**; Cold (Tier 4) = 16N: 12688 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: BoolLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: BoolBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: BoolLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vbool` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`BoolEpochGuard`); `.vbool` magic `"VBOOL"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16471..E16478`)
```vetra
$struct: $state_booltree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_booltree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_booltree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_booltree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_booltree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_booltree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_booltree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "bool_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_booltree_empty;
    $transition: ($from <- &$state_booltree_empty,          $to <- &$state_booltree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_booltree_ingesting; }
    $transition: ($from <- &$state_booltree_ingesting,      $to <- &$state_booltree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_booltree_canonicalizing; }
    $transition: ($from <- &$state_booltree_canonicalizing, $to <- &$state_booltree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_booltree_phf_building; }
    $transition: ($from <- &$state_booltree_phf_building,   $to <- &$state_booltree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_booltree_frozen_ready; }
    $transition: ($from <- &$state_booltree_empty,          $to <- &$state_booltree_mmap_readonly,  $guard <- (vbool_opened == true))            { $current_state <- &$state_booltree_mmap_readonly; }
    $transition: ($from <- &$state_booltree_mmap_readonly,  $to <- &$state_booltree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_booltree_corrupted; }
}
$struct: BoolRuleNotFound        { u32 code <- 16471u; str error_id <- "E16471"; str head; str message; }
$struct: BoolOutsideValidity     { u32 code <- 16472u; str error_id <- "E16472"; u32 leaf; str validity_note; str message; }
$struct: BoolCatalogCorruptError { u32 code <- 16478u; str error_id <- "E16478"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { BoolLeafHot, BoolBranchRecord, BoolLeafCold,
               $state_booltree_empty, $state_booltree_ingesting, $state_booltree_canonicalizing, $state_booltree_phf_building, $state_booltree_frozen_ready, $state_booltree_mmap_readonly, $state_booltree_corrupted,
               BoolRuleNotFound, BoolOutsideValidity, BoolCatalogCorruptError },
    $stmac:  { bool_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`boolean-algebra-logic-circuits.md`](./boolean-algebra-logic-circuits.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **BOOLEAN ALGEBRA: AXIOMS, STRUCTURE AND LAWS** | 0 | 76 | 76 |
| P01.C01 | Axiomatisations and Structure | 0 | 21 | 21 |
| P01.C02 | Boolean Identities Table | 21 | 59 | 38 |
| P01.C03 | Expansions and Spectral Forms | 59 | 76 | 17 |
| **P02** | **BOOLEAN FUNCTION COUNTS, EQUIVALENCE CLASSES AND POST'S LATTICE** | 76 | 176 | 100 |
| P02.C01 | Counting Boolean Functions | 76 | 98 | 22 |
| P02.C02 | Asymptotics and Bounds for Counts | 98 | 105 | 7 |
| P02.C03 | Equivalence Classes of Boolean Functions | 105 | 114 | 9 |
| P02.C04 | Machine-Counted Class Sizes of Post Clones | 114 | 132 | 18 |
| P02.C05 | Post's Lattice of Clones | 132 | 137 | 5 |
| P02.C06 | Clone Table | 137 | 162 | 25 |
| P02.C07 | Boolean Function Complexity Measures | 162 | 176 | 14 |
| **P03** | **CANONICAL FORMS AND TWO-LEVEL MINIMISATION** | 176 | 221 | 45 |
| P03.C01 | Canonical and Normal Forms | 176 | 214 | 38 |
| P03.C02 | Machine-Checked Two-Level Statistics | 214 | 221 | 7 |
| **P04** | **GATES, UNIVERSAL SETS AND GATE-LEVEL COSTS** | 221 | 259 | 38 |
| P04.C01 | Gates and Universal Constructions | 221 | 240 | 19 |
| P04.C02 | Gate-Level Delay and Cost Models | 240 | 259 | 19 |
| **P05** | **CIRCUIT COMPLEXITY: COUNTING, BOUNDS AND CLASSES** | 259 | 304 | 45 |
| P05.C01 | Models and Measures | 259 | 270 | 11 |
| P05.C02 | Lower Bounds on Explicit Functions | 270 | 291 | 21 |
| P05.C03 | Circuit Classes and Their Inclusions | 291 | 304 | 13 |
| **P06** | **ADDERS: RIPPLE, LOOKAHEAD, PREFIX, SELECT AND SKIP** | 304 | 366 | 62 |
| P06.C01 | Adder Fundamentals | 304 | 337 | 33 |
| P06.C02 | Simulated Adder Netlists | 337 | 366 | 29 |
| **P07** | **MULTIPLIERS, DIVIDERS, ALU AND DATAPATH BLOCKS** | 366 | 407 | 41 |
| P07.C01 | Multiplier Architectures | 366 | 383 | 17 |
| P07.C02 | Simulated Reduction Trees | 383 | 391 | 8 |
| P07.C03 | Division and Square Root | 391 | 399 | 8 |
| P07.C04 | ALU and Combinational Datapath | 399 | 407 | 8 |
| **P08** | **SEQUENTIAL LOGIC: LATCHES, FLIP-FLOPS, COUNTERS, STATE MACHINES AND TIMING** | 407 | 459 | 52 |
| P08.C01 | Latches and Flip-Flops | 407 | 420 | 13 |
| P08.C02 | Flip-Flop Timing and Metastability | 420 | 432 | 12 |
| P08.C03 | Counters, Shift Registers and LFSRs | 432 | 449 | 17 |
| P08.C04 | State Machines | 449 | 459 | 10 |
| **P09** | **NUMBER REPRESENTATIONS: INTEGERS, FIXED POINT, GRAY, BCD AND FLOATING POINT** | 459 | 537 | 78 |
| P09.C01 | Integer Representations | 459 | 471 | 12 |
| P09.C02 | Fixed-Point and Quantisation | 471 | 479 | 8 |
| P09.C03 | BCD and Decimal Codes | 479 | 491 | 12 |
| P09.C04 | Gray Code | 491 | 499 | 8 |
| P09.C05 | IEEE 754 Binary Formats | 499 | 519 | 20 |
| P09.C06 | IEEE 754 Format Table | 519 | 537 | 18 |
| **P10** | **ERROR DETECTION AND CORRECTION CIRCUITS** | 537 | 577 | 40 |
| P10.C01 | Parity, Hamming and SECDED Circuits | 537 | 556 | 19 |
| P10.C02 | Cyclic Redundancy Checks | 556 | 561 | 5 |
| P10.C03 | CRC Catalogue Table | 561 | 577 | 16 |
| **P11** | **HAZARDS, RACES AND GLITCH ANALYSIS** | 577 | 599 | 22 |
| P11.C01 | Combinational Hazards | 577 | 592 | 15 |
| P11.C02 | Asynchronous Circuit Hazards and Races | 592 | 599 | 7 |
| **P12** | **BINARY DECISION DIAGRAMS AND OTHER DECISION DIAGRAMS** | 599 | 643 | 44 |
| P12.C01 | ROBDD Definition and Operations | 599 | 610 | 11 |
| P12.C02 | Sizes of Standard Functions | 610 | 625 | 15 |
| P12.C03 | Variable Ordering | 625 | 631 | 6 |
| P12.C04 | Other Decision Diagram Families | 631 | 643 | 12 |
| **P13** | **FALLBACK AND APPROXIMATION METHODS: BOOLEAN ALGEBRA AND LOGIC CIRCUITS** | 643 | 793 | 150 |
| P13.C01 | Diagnosis and Method Selection | 643 | 659 | 16 |
| P13.C02 | Heuristic Two-Level Minimisation | 659 | 669 | 10 |
| P13.C03 | Multilevel Logic Optimisation and AIG Methods | 669 | 688 | 19 |
| P13.C04 | SAT-Based Exact Synthesis and Resubstitution | 688 | 695 | 7 |
| P13.C05 | BDD Ordering Heuristics and Size Control | 695 | 707 | 12 |
| P13.C06 | Approximate and Error-Tolerant Circuits | 707 | 737 | 30 |
| P13.C07 | Precision, Word-Length and Exactness Fallbacks | 737 | 753 | 16 |
| P13.C08 | Logic Locking and Obfuscation Fallbacks | 753 | 760 | 7 |
| P13.C09 | Sequential and Datapath Synthesis Fallbacks | 760 | 768 | 8 |
| P13.C10 | Verification, Certification and Error Control | 768 | 776 | 8 |
| P13.C11 | Failure Modes and Diagnostics | 776 | 793 | 17 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `boolean-algebra-logic-circuits.md`, 1016 lines, SHA-256 `2c4e41e48fe81c5316a0d5405ab29e02352fe7e938ce528f93a0e38f7ff7156a` |
| Table rows parsed | 342 |
| Rule lines parsed | 451 |
| **Leaves emitted below** | **793** |
| Source pipe-lines accounted for | 433 = 342 rows + 451 rule rows + 20 header rows + 20 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 793 of 793 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — BOOLEAN ALGEBRA: AXIOMS, STRUCTURE AND LAWS  (leaves 0..75)


#### P01.C01 Axiomatisations and Structure  (leaves 0..20, 21 leaves)

> Scope: Boolean algebra and digital logic (discrete counterpart of the continuous catalogs): axiomatisations and structure of Boolean algebras (Huntington, Robbins, Stone, free and finite algebras, Boolean rings), identity tables, expansions (Shannon, Davio, ANF/Reed-Muller, Walsh, Fourier, Boolean derivative), counts of Boolean functions and equivalence classes (P, NP, NPN, monotone/Dedekind, threshold, self-dual, unate, symmetric, degenerate, bent), Post's lattice of clones with bases and machine-counted class sizes, functional completeness and Sheffer functions, canonical and minimal two-level forms (minterms, implicants, Karnaugh, Quine-McCluskey, Petrick, Espresso statements), gates and universal-set constructions with gate counts, circuit complexity (Shannon counting, Lupanov, known lower bounds, AC/NC/TC classes, monotone bounds), adders (ripple, carry-lookahead, carry-select, prefix adders Kogge-Stone/Brent-Kung/Sklansky/Han-Carlson with simulated gate counts and depths), multipliers (array, Wallace, Dadda, Booth, Baugh-Wooley), dividers, shifters, ALU and combinational building blocks, sequential logic (latches, flip-flops, counters, shift registers, LFSR, state machines, timing), number representations (two-complement, Gray, BCD, IEEE 754 formats and decoding, minifloat and decimal formats), error detection and correction circuits (parity, Hamming, SECDED, CRC, TMR), hazards and races, BDD/ZDD and other decision diagrams with machine-computed sizes, and a final part of fallback and approximation methods (heuristic two-level and multilevel minimisation, AIG rewriting, SAT-based exact synthesis, BDD ordering heuristics, approximate and stochastic circuits, precision and word-length control, logic locking) with order laws, costs, constants, failure modes and diagnostics. Propositional logic, SAT and proof systems are in M01 (logic-and-proof); set-theoretic Boolean lattices and order theory in M02; automata, minimisation of finite automata and complexity classes in M07; coding theory proper in M11.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `de44b45c` | `Rule` | `Boolean Algebra Definition` | `a set B with two binary operations and, or, a unary complement not and constants 0 != 1 such that and/or are commutative, associative and distribute over each other, 0 and 1 are the identities of or and and, and x and not x = 0, x or not x = 1; equivalently a complemented distributive bounded lattice (lattice view in M02)` |
| 1 | `1d59798a` | `Rule` | `Huntington Axioms 1904` | `commutativity of + and *, distributivity of each over the other, identities x + 0 = x and x * 1 = x, and complements x + x' = 1, x * x' = 0 form a complete axiom set for Boolean algebra (associativity, idempotence, absorption and uniqueness of complements are theorems)` |
| 2 | `c00a054f` | `Rule` | `Huntington 1933 Equation` | `a commutative and associative algebra with + and ' satisfying (x' + y')' + (x' + y)' = x is a Boolean algebra` |
| 3 | `a1fd56ca` | `Rule` | `Robbins Algebra` | `commutative, associative algebra with n(n(x + y) + n(x + n(y))) = x; the Robbins conjecture (every Robbins algebra is Boolean) was proved by automated reasoning (McCune 1996, EQP)` |
| 4 | `a8b498f2` | `Rule` | `Sheffer Single Axiom` | `Boolean algebra can be axiomatised by one equation in the single operation nand (Sheffer 1913 stroke); the shortest known single axiom uses six occurrences of the stroke (McCune et al. 2002)` |
| 5 | `f049ce6c` | `Rule` | `Two-Element Algebra Completeness` | `an identity holds in every Boolean algebra iff it holds in the two-element algebra {0,1}; checking an identity in n variables needs at most 2**n evaluations and is coNP-complete in general (tautology problem, M01)` |
| 6 | `b3c58f67` | `Rule` | `Finite Boolean Algebras` | `every finite Boolean algebra is isomorphic to the power set of its set of atoms, so it has exactly 2**k elements and there is exactly one Boolean algebra of size 2**k up to isomorphism and none of any other finite size` |
| 7 | `ca7f1a6b` | `Rule` | `Free Boolean Algebra` | `the free Boolean algebra on n generators is the algebra of n-variable Boolean functions, has 2**(2**n) elements and 2**n atoms (the minterms); on countably many generators it is the countable atomless Boolean algebra (unique up to isomorphism)` |
| 8 | `0831c516` | `Rule` | `Atoms and Join-Irreducibles` | `in a finite Boolean algebra every element is the join of the atoms below it and this representation is unique; the minterms of n variables are the atoms of the free algebra` |
| 9 | `46c05fd7` | `Rule` | `Order Relation` | `x <= y iff x and y = x iff x or y = y iff x and not y = 0 iff not x or y = 1; implicant relation of functions f <= g means f(a) <= g(a) for all points a` |
| 10 | `c11ca161` | `Rule` | `Stone Representation Theorem` | `every Boolean algebra is isomorphic to the algebra of clopen subsets of its Stone space (compact totally disconnected Hausdorff); finite case is the power-set theorem; dualities in M01 (Stone and Priestley Dualities) and M02` |
| 11 | `687d5a57` | `Rule` | `Boolean Ring Correspondence` | `(B, xor, and) is a commutative ring with x*x = x and x + x = 0 (characteristic 2) and every such Boolean ring arises from a unique Boolean algebra with x or y = x xor y xor (x and y), not x = x xor 1 (Stone 1936)` |
| 12 | `1ca7f564` | `Rule` | `Boolean Ring Polynomials` | `every element of the free Boolean ring on n generators is a unique multilinear polynomial over GF(2) with 2**n monomials (algebraic normal form), so a Boolean function has exactly one ANF` |
| 13 | `1e9f4843` | `Rule` | `Duality Principle` | `interchanging and with or and 0 with 1 in a valid Boolean identity gives a valid identity; the dual f^d(x) = not f(not x) satisfies (f^d)^d = f, f is self-dual iff f^d = f` |
| 14 | `6dc0f303` | `Rule` | `Self-Dual Function Count` | `there are 2**(2**(n-1)) self-dual functions of n >= 1 variables (value at x determines value at the complement of x); equivalently self-dual n-variable functions correspond to all functions of n-1 variables` |
| 15 | `83d44165` | `Rule` | `Complement Uniqueness` | `in a distributive lattice a complement, if it exists, is unique; in a Boolean algebra x and y = 0 and x or y = 1 imply y = not x` |
| 16 | `f2e28f2c` | `Rule` | `Boolean Algebra of Subsets Instance` | `for a universe U the power set with intersection, union, set complement, empty set and U is a Boolean algebra (set identities in M02); every finite Boolean algebra arises this way` |
| 17 | `001bd3aa` | `Rule` | `Interval Subalgebra` | `for a in a Boolean algebra B the interval [0,a] is a Boolean algebra with relative complement a and not x, and B is isomorphic to [0,a] x [0,not a]` |
| 18 | `b7f31ccc` | `Rule` | `Homomorphism and Ideals` | `ideals of a Boolean algebra correspond to ring ideals of the Boolean ring, prime ideals equal maximal ideals and correspond to ultrafilters (M02); quotient by an ideal is again a Boolean algebra` |
| 19 | `81de753f` | `Rule` | `Complete and Atomic Algebras` | `a power set algebra is complete and atomic; Lindenbaum-Tarski algebra of propositional logic on infinitely many variables is atomless and countable, so not complete (M01)` |
| 20 | `2c229d9a` | `Rule` | `Boolean Satisfiability Link` | `a formula is satisfiable iff its Lindenbaum class is not 0 in the free algebra; satisfiability, algorithms and thresholds are in M01 (SAT and SMT part)` |


#### P01.C02 Boolean Identities Table  (leaves 21..58, 38 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Basic laws (verified exhaustively on three variables)** | |
| 21 | `cf757aa6` | `Row` | `commutativity` | `x + y = y + x and x*y = y*x` |
| 22 | `57a1baeb` | `Row` | `associativity` | `(x + y) + z = x + (y + z) and (x*y)*z = x*(y*z)` |
| 23 | `fe65371d` | `Row` | `distributivity of and over or` | `x*(y + z) = x*y + x*z` |
| 24 | `cc0c17eb` | `Row` | `distributivity of or over and` | `x + y*z = (x + y)*(x + z)` |
| 25 | `a945349b` | `Row` | `identity` | `x + 0 = x and x*1 = x` |
| 26 | `8f82d1b5` | `Row` | `domination` | `x + 1 = 1 and x*0 = 0` |
| 27 | `5282471d` | `Row` | `complement` | `x + x' = 1 and x*x' = 0` |
| 28 | `dbbc5026` | `Row` | `idempotence` | `x + x = x and x*x = x` |
| 29 | `438260d4` | `Row` | `involution` | `(x')' = x` |
| 30 | `356fc6f0` | `Row` | `absorption` | `x + x*y = x and x*(x + y) = x` |
| | | | **De Morgan and derived laws** | |
| 31 | `6731e687` | `Row` | `De Morgan or` | `(x + y)' = x'*y'` |
| 32 | `0ff57cdb` | `Row` | `De Morgan and` | `(x*y)' = x' + y'` |
| 33 | `353e3d5d` | `Row` | `generalised De Morgan` | `(f(x1,...,xn))' = f^d(x1',...,xn') with f^d the dual function` |
| 34 | `45838076` | `Row` | `redundancy` | `x + x'*y = x + y and x*(x' + y) = x*y` |
| 35 | `bbef92ce` | `Row` | `adjacency (uniting)` | `x*y + x*y' = x and (x + y)*(x + y') = x` |
| 36 | `0bcf8924` | `Row` | `consensus (sum form)` | `x*y + x'*z + y*z = x*y + x'*z` |
| 37 | `52c662a8` | `Row` | `consensus (product form)` | `(x + y)*(x' + z)*(y + z) = (x + y)*(x' + z)` |
| 38 | `38649f24` | `Row` | `multiplexer POS form` | `x*y + x'*z = (x' + y)*(x + z)` |
| 39 | `00b67f77` | `Row` | `Shannon in one step` | `f = x*f(1,...) + x'*f(0,...)` |
| | | | **Exclusive-or and equivalence** | |
| 40 | `17255eea` | `Row` | `definition of xor` | `x xor y = x*y' + x'*y = (x + y)*(x*y)'` |
| 41 | `9c6d47db` | `Row` | `xor via or` | `x + y = x xor y xor x*y` |
| 42 | `eee23532` | `Row` | `xor associativity` | `(x xor y) xor z = x xor (y xor z)` |
| 43 | `47e32dd1` | `Row` | `xor distributes over and` | `x*(y xor z) = x*y xor x*z` |
| 44 | `427c5d9b` | `Row` | `xor with constants` | `x xor 0 = x and x xor 1 = x' and x xor x = 0 and x xor x' = 1` |
| 45 | `462447fa` | `Row` | `xnor` | `x xnor y = (x xor y)' = x xor y xor 1 = x*y + x'*y'` |
| 46 | `86f0deb4` | `Row` | `xor of n variables` | `x1 xor ... xor xn = 1 iff an odd number of xi equal 1` |
| 47 | `07422ac3` | `Row` | `complement through xor` | `(x xor y)' = x' xor y = x xor y'` |
| 48 | `d02a1195` | `Row` | `majority forms` | `maj(x,y,z) = x*y + y*z + x*z = (x + y)*(y + z)*(x + z) = x*y xor y*z xor x*z` |
| | | | **Implication, conditional and threshold forms** | |
| 49 | `5a6e3970` | `Row` | `implication` | `x -> y = x' + y = (x*y')'` |
| 50 | `dd5531e4` | `Row` | `biconditional` | `x <-> y = (x -> y)*(y -> x) = x xnor y` |
| 51 | `723e3c37` | `Row` | `contraposition` | `(x -> y) = (y' -> x')` |
| 52 | `5b6c7187` | `Row` | `conditional (if-then-else)` | `ite(x,y,z) = x*y + x'*z = (x -> y)*(x' -> z)` |
| 53 | `2e2549c4` | `Row` | `ite negation` | `(ite(x,y,z))' = ite(x,y',z')` |
| 54 | `49f6255d` | `Row` | `ite symmetry` | `ite(x,y,z) = ite(x',z,y)` |
| 55 | `8c93dc3b` | `Row` | `majority self-duality` | `maj(x',y',z') = (maj(x,y,z))'` |
| 56 | `dbb467cf` | `Row` | `majority with constants` | `maj(x,y,0) = x*y and maj(x,y,1) = x + y` |
| 57 | `cf380c36` | `Row` | `nand and nor` | `x nand y = (x*y)' and x nor y = (x + y)' and neither is associative` |
| 58 | `871360d7` | `Row` | `nand to basic` | `x' = x nand x and x*y = (x nand y) nand (x nand y) and x + y = (x nand x) nand (y nand y)` |


#### P01.C03 Expansions and Spectral Forms  (leaves 59..75, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 59 | `759ed735` | `Rule` | `Shannon Expansion` | `f(x1,...,xn) = xi * f\|xi=1 + xi' * f\|xi=0 (also (xi + f\|xi=0)(xi' + f\|xi=1)); iterating on all variables gives the minterm canonical form and the decision tree behind BDDs (compare Shannon Cofactor Decomposition in M01)` |
| 60 | `efa0f556` | `Rule` | `Positive Davio Expansion` | `f = f\|xi=0 xor xi*(f\|xi=0 xor f\|xi=1) = f0 xor xi*df/dxi, the Reed-Muller step used by positive-polarity ANF and by KFDDs` |
| 61 | `81beb416` | `Rule` | `Negative Davio Expansion` | `f = f\|xi=1 xor xi'*(f\|xi=0 xor f\|xi=1), used for negative-polarity Reed-Muller forms` |
| 62 | `fc0cdf16` | `Rule` | `Boolean Derivative` | `df/dxi = f\|xi=0 xor f\|xi=1 equals 1 exactly at the points where flipping xi flips f; f does not depend on xi iff df/dxi = 0; chain d(f xor g) = df xor dg, d(f*g) = f*dg xor g*df xor df*dg` |
| 63 | `12be4755` | `Rule` | `Quantification Operators` | `existential quantification (smoothing) exists xi f = f\|xi=0 + f\|xi=1, universal quantification (consensus) forall xi f = f\|xi=0 * f\|xi=1, and the Boolean derivative f\|xi=0 xor f\|xi=1; all three are computed on BDDs by one Apply on the two cofactors` |
| 64 | `ac822e72` | `Rule` | `Algebraic Normal Form` | `unique representation f = xor over S subset of {1..n} of a_S * prod_(i in S) xi with a_S in {0,1}; a_S = xor over x <= chi_S of f(x) (Moebius inversion on the subset lattice)` |
| 65 | `bd2d691e` | `Rule` | `ANF Degree Rule` | `the algebraic degree of f equals n iff f has an odd number of true points (the coefficient of x1...xn is the parity of the weight); degree of f xor g <= max of degrees` |
| 66 | `4ba21d55` | `Rule` | `Fast Moebius Transform` | `ANF coefficients from a truth table of 2**n bits by an in-place butterfly with n*2**(n-1) XORs (machine-checked n = 3, 5, 8: 12, 80, 1024); the transform is its own inverse over GF(2)` |
| 67 | `14851a6d` | `Rule` | `Reed-Muller Polarities` | `fixed-polarity Reed-Muller forms use xi or xi' consistently, 2**n polarities per function, each unique; mixed-polarity (Kronecker) forms allow Shannon, positive-Davio or negative-Davio per variable (3**n expansion trees)` |
| 68 | `5b71c549` | `Rule` | `Walsh-Hadamard Transform` | `W_f(a) = sum_x (-1)**(f(x) + a.x) with f in {0,1}; computed with n*2**n additions by the fast butterfly (machine-checked 24, 160, 2048 operations for n = 3, 5, 8); inverse is the same transform divided by 2**n` |
| 69 | `00ec6c62` | `Rule` | `Parseval for Walsh Spectrum` | `sum_a W_f(a)**2 = 2**(2n) for every Boolean function; W_f(0) = 2**n - 2*wt(f)` |
| 70 | `8bc25463` | `Rule` | `Nonlinearity` | `NL(f) = 2**(n-1) - max_a abs(W_f(a))/2 is the Hamming distance to the nearest affine function; machine-checked maxima 1, 2, 6 for n = 2, 3, 4 and 10 for majority of 5 variables` |
| 71 | `252f4824` | `Rule` | `Fourier Expansion over the Cube: for F: {-1,1}**n` | `{-1,1}, F = sum_S Fhat(S) chi_S with chi_S(x) = prod_(i in S) x_i, Fhat(S) = E[F chi_S]; Parseval sum_S Fhat(S)**2 = 1; degree and spectrum relate to sensitivity and influence` |
| 72 | `6a73d6c2` | `Rule` | `Probability Polynomial` | `the multilinear polynomial f*(p1,...,pn) = sum over true points of prod (pi or 1 - pi) gives Pr[f = 1] for independent inputs with Pr[xi = 1] = pi; parity gives (1 - prod(1 - 2 pi))/2 (piling-up lemma)` |
| 73 | `0cfa3c8d` | `Rule` | `Symmetric Function Representation` | `a symmetric function of n variables is determined by its value vector (v_0,...,v_n) on input weights, so there are 2**(n+1) symmetric functions (machine-checked 8, 16, 32 for n = 2, 3, 4)` |
| 74 | `78cf56b1` | `Rule` | `Cofactor Counting` | `an n-variable function has 2n single-variable cofactors; the number of distinct subfunctions after fixing a set of variables determines the width of the BDD level for that order (see Variable Ordering below)` |
| 75 | `15f0e489` | `Rule` | `Cube Counting` | `the Boolean n-cube has 3**n subcubes (product terms), C(n,j)*2**(n-j) of dimension j, and a term with k literals covers 2**(n-k) minterms` |


### Part P02 — BOOLEAN FUNCTION COUNTS, EQUIVALENCE CLASSES AND POST'S LATTICE  (leaves 76..175)


#### P02.C01 Counting Boolean Functions  (leaves 76..97, 22 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Totals and basic subfamilies (n = 0, 1, 2, ...)** | |
| 76 | `54952b47` | `Row` | `all functions of n variables` | `2**(2**n): 2, 4, 16, 256, 65536, 4294967296, 18446744073709551616 for n = 0..6` |
| 77 | `8f54db78` | `Row` | `functions with exactly k true points` | `C(2**n, k); balanced functions (k = 2**(n-1)): 2, 6, 70, 12870 for n = 1..4 (machine-checked)` |
| 78 | `49e00ee8` | `Row` | `0-preserving f(0...0) = 0 and 1-preserving f(1...1) = 1` | `2**(2**n - 1) each; both together 2**(2**n - 2) (n = 3: 128, 128, 64; n = 4: 32768, 32768, 16384, machine-checked)` |
| 79 | `ae6dacdd` | `Row` | `self-dual functions` | `2**(2**(n-1)): 2, 4, 16, 256 for n = 1..4; a self-dual function preserves 0 iff it preserves 1, so exactly half of them are in P` |
| 80 | `3ac7fbb8` | `Row` | `affine functions (a0 + a1 x1 + ... + an xn over GF(2))` | `2**(n+1): 4, 8, 16, 32 for n = 1..4; linear (a0 = 0): 2**n` |
| 81 | `1e30cb01` | `Row` | `symmetric functions` | `2**(n+1): 4, 8, 16, 32 for n = 1..4 (machine-checked)` |
| 82 | `4c7b5679` | `Row` | `unate functions (monotone or antimonotone in each variable)` | `4, 14, 104, 2170 for n = 1..4 (machine-checked); n = 3 equals the number of threshold functions 104` |
| 83 | `553d6066` | `Row` | `degenerate functions (independent of some variable), n >= 1` | `2, 6, 38, 942, 325262 for n = 1..5 (OEIS A005530; first four machine-checked)` |
| 84 | `9aa7c5cb` | `Row` | `nondegenerate functions (depend on all n variables)` | `sum_(k=0..n) (-1)**(n-k) * C(n,k) * 2**(2**k): 2, 2, 10, 218, 64594, 4294642034 for n = 0..5 (OEIS A000371; n <= 4 machine-checked)` |
| | | | **Monotone functions: Dedekind numbers M(n)** | |
| 85 | `ae5641d5` | `Row` | `values n = 0..9` | `2, 3, 6, 20, 168, 7581, 7828354, 2414682040998, 56130437228687557907788, 286386577668298411128469151667598498812366 (OEIS A000372; n <= 6 machine-recounted)` |
| 86 | `79f60a1b` | `Row` | `equivalent objects` | `monotone functions of n variables = antichains of subsets of an n-set = elements of the free distributive lattice on n generators = upsets of the Boolean lattice = one more than the number of abstract simplicial complexes on n labelled points` |
| 87 | `1157decb` | `Row` | `recurrence by pairs` | `M(n) = number of pairs (f,g) of monotone (n-1)-variable functions with f <= g (used to machine-check M(6) = 7828354 by 57 million bit tests)` |
| 88 | `989baa29` | `Row` | `M(5) refutes Birkhoff conjecture` | `M(5) = 7581 is not divisible by (2**5 - 1)(2**5 - 2) = 930, disproving the conjecture of divisibility by (2**n - 1)(2**n - 2)` |
| 89 | `9b96a649` | `Row` | `parity of M(n)` | `M(n) is even when n is even; M(9) is congruent to 6 mod 210 (Jakel/Van Hirtum et al. 2023; checked on the tabulated value)` |
| 90 | `54667749` | `Row` | `M(9) computation` | `computed in 2023 independently by Jakel (matrix multiplication with symmetries of the free distributive lattice found by Formal Concept Analysis, arXiv 2304.00895) and by Van Hirtum et al. (FPGA supercomputing); no closed form is known` |
| | | | **Further monotone and self-dual counts** | |
| 91 | `309215e6` | `Row` | `self-dual monotone functions n = 0..9` | `0, 1, 2, 4, 12, 81, 2646, 1422564, 229809982112, 423295099074735261880 (OEIS A001206, Hosten-Morris numbers; n <= 5 machine-checked)` |
| 92 | `0eb9c5b1` | `Row` | `meaning of A001206` | `maximal intersecting families, nondominated coteries on n players, and monotone functions in T0^2 on n-1 variables (machine-checked: intersecting monotone functions 2, 4, 12, 81 for n = 1..4)` |
| 93 | `976fa400` | `Row` | `nondegenerate monotone functions` | `2, 1, 2, 9, 114, 6894, 7785062 for n = 0..6 (OEIS A006126, antichain covers)` |
| 94 | `d5e13fd7` | `Row` | `single complete (Sheffer) functions` | `machine-counted by Post's criterion: 2 binary (nand, nor), 56 ternary, 16256 quaternary; none of one variable` |
| 95 | `e3d349a7` | `Row` | `bent functions` | `8 for n = 2 and 896 for n = 4 (machine-checked by Walsh flatness), 5425430528 for n = 6 (literature), none for odd n; every machine-checked 4-variable bent function has algebraic degree 2 = n/2 (Rothaus bound deg <= n/2 for n >= 4)` |
| 96 | `a3cd6ae4` | `Row` | `threshold functions n = 0..8` | `2, 4, 14, 104, 1882, 94572, 15028134, 8378070864, 17561539552946 (OEIS A000609; n <= 4 machine-checked by weight search)` |
| 97 | `bb4d24bb` | `Row` | `self-dual threshold link` | `the number of self-dual threshold functions of n+1 variables equals the number of threshold functions of n variables (Muroga/King)` |


#### P02.C02 Asymptotics and Bounds for Counts  (leaves 98..104, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 98 | `d9991203` | `Rule` | `Dedekind Number Bounds` | `C(n, floor(n/2)) <= log2 M(n) <= C(n, floor(n/2)) * (1 + O(log n / n)) (Kleitman 1969 and Kleitman-Markowsky 1975 upper bound; lower bound counts subfamilies of the middle layer, Sperner)` |
| 99 | `ce8dbbc0` | `Rule` | `Korshunov Asymptotics` | `M(n) = (1 + o(1)) * 2**C(n,n/2) * exp(a(n)) for even n with a(n) = C(n, n/2 - 1) * (2**(-n/2) + n**2 * 2**(-n-5) - n * 2**(-n-4)); odd n has a related formula with b(n) + c(n); the formula errs by 9.8, 10.2, 4.1, -3.3 percent at n = 2, 4, 6, 8` |
| 100 | `56a034fc` | `Rule` | `Dedekind Summation Formula` | `M(n) = sum_(k=1..2**(2**n)) prod_(j=1..2**n-1) prod_(i=0..j-1) (1 - b_i(k) * b_j(k) * prod_m (1 - b_m(i) + b_m(i) * b_m(j))) (Kisielewicz), exact but useless for computation (2**(2**n) terms)` |
| 101 | `4bf5bdbb` | `Rule` | `Threshold Count Asymptotics` | `the number T(n) of threshold functions satisfies 2**(n**2 * (1 - 10/ln n)) <= T(n) <= 2*sum_(k=0..n) C(2**n - 1, k) <= 2**(n**2 - log2(n!) + 1) (Zuev 1989 lower bound, Schlafli-Cover upper bound), so log2 T(n) = n**2 (1 - o(1)), far below the 2**n of log2 of all functions` |
| 102 | `cca74061` | `Rule` | `Cover Counting Formula` | `N points in general position in R**d have exactly 2 * sum_(k=0..d-1) C(N-1, k) dichotomies by homogeneous hyperplanes (Schlafli, Cover 1965); threshold functions are separable dichotomies of the 2**n cube vertices with d = n+1, which are not in general position, so only the upper bound 2*sum_(k=0..n) C(2**n - 1, k) holds (3882 versus the true 1882 for n = 4)` |
| 103 | `2d4fbc22` | `Rule` | `Fraction of Threshold Functions` | `the proportion of n-variable functions that are threshold is 1, 0.875, 0.406, 0.0287, 2.2e-5 for n = 1..5 (14/16, 104/256, 1882/65536, 94572/2**32, computed from the table), dropping doubly exponentially` |
| 104 | `aac2ba2d` | `Rule` | `Almost All Functions Complex` | `all but a vanishing fraction of the 2**(2**n) functions are not monotone, not unate, not threshold, not read-once and not symmetric; the count of any family of size 2**(o(2**n)) is negligible (counting argument behind Shannon's theorem)` |


#### P02.C03 Equivalence Classes of Boolean Functions  (leaves 105..113, 9 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Classes under variable permutation (P) and phase changes** | |
| 105 | `deb02be5` | `Row` | `P-classes n = 0..6 (permute inputs)` | `2, 4, 12, 80, 3984, 37333248, 25626412338274304 (OEIS A003180; n <= 4 machine-checked by orbit counting; also number of unlabeled hypergraphs allowing empty edges)` |
| 106 | `1f3cd634` | `Row` | `NP-classes n = 0..6 (permute and complement inputs)` | `2, 3, 6, 22, 402, 1228158, 400507806843728 (OEIS A000616; n <= 4 machine-checked)` |
| 107 | `607377e4` | `Row` | `NPN-classes n = 0..6 (also complement output)` | `1, 2, 4, 14, 222, 616126, 200253952527184 (OEIS A000370; n <= 4 machine-checked)` |
| 108 | `6989488b` | `Row` | `NPN asymptotics` | `number of NPN classes ~ 2**(2**n) / (n! * 2**(n+1)) (Harrison 1966), because the group of order n!*2**(n+1) acts almost freely` |
| | | | **Use of classes** | |
| 109 | `b9cb2704` | `Row` | `group order` | `the NPN group acting on n-variable functions has order 2**(n+1) * n! (768 for n = 4); orbits of size 768 or smaller` |
| 110 | `71ad4f99` | `Row` | `4-input classes in synthesis` | `222 NPN classes of 4-input functions are the complete library of cut functions for rewriting and mapping (Boolean matching by canonical form, see Fallback part)` |
| 111 | `c9d56e07` | `Row` | `5-input classes` | `616126 NPN classes make exhaustive 5-input exact synthesis possible (Knuth TAOCP 7.1.2 tabulates all) but 6-input classes (about 2e14) are out of reach` |
| 112 | `c79d8b3e` | `Row` | `canonical form cost` | `computing the canonical NPN form of an n-input truth table by brute force costs 2**(n+1)*n! table permutations; practical exact algorithms prune with signatures (cofactor counts, symmetries)` |
| 113 | `ff3045f1` | `Row` | `affine-equivalence classes` | `OEIS A000214 lists 3, 5, 10, 32, 382, 15768919 as classes of Boolean functions under the affine group AG(n,2) (index offset not re-derived here)` |


#### P02.C04 Machine-Counted Class Sizes of Post Clones  (leaves 114..131, 18 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Sizes of clone intersections on n variables (n = 1, 2, 3, 4)** | |
| 114 | `2289503e` | `Row` | `P0 (0-preserving)` | `2, 8, 128, 32768` |
| 115 | `551394b9` | `Row` | `P (0- and 1-preserving)` | `1, 4, 64, 16384` |
| 116 | `45734f0e` | `Row` | `M (monotone)` | `3, 6, 20, 168 (Dedekind)` |
| 117 | `039b353d` | `Row` | `M and P (monotone, constant-preserving)` | `1, 4, 18, 166` |
| 118 | `bcde63f9` | `Row` | `M and P0` | `2, 5, 19, 167` |
| 119 | `e192182b` | `Row` | `D (self-dual)` | `2, 4, 16, 256` |
| 120 | `70021ee6` | `Row` | `D and P (self-dual, constant-preserving)` | `1, 2, 8, 128 = 2**(2**(n-1) - 1)` |
| 121 | `8b3c47ed` | `Row` | `D and M (self-dual monotone, clone generated by maj)` | `1, 2, 4, 12 (OEIS A001206 shifted)` |
| 122 | `5f890e4e` | `Row` | `A (affine)` | `4, 8, 16, 32` |
| 123 | `88bad43c` | `Row` | `A and D (affine self-dual)` | `2, 4, 8, 16` |
| 124 | `422baa14` | `Row` | `A and P (affine and constant-preserving)` | `1, 2, 4, 8` |
| 125 | `7ca5b409` | `Row` | `U (essentially unary: constants and literals)` | `4, 6, 8, 10 = 2n + 2` |
| 126 | `aded3daa` | `Row` | `U and M (constants and variables)` | `3, 4, 5, 6 = n + 2` |
| 127 | `c9ec4088` | `Row` | `Lambda (conjunctions of variables and the constant 0)` | `3, 5, 9, 17 = 2**n + 1` |
| 128 | `3c3ffa4e` | `Row` | `V (disjunctions of variables and the constant 1)` | `3, 5, 9, 17 = 2**n + 1` |
| 129 | `fdfc4466` | `Row` | `T0**2 (f(a) = f(b) = 1 implies a and b nonzero)` | `2, 6, 40, 1376` |
| 130 | `3111010e` | `Row` | `T0**3` | `2, 6, 38, 944` |
| 131 | `4df567af` | `Row` | `M and T0**2 (intersecting monotone functions)` | `2, 4, 12, 81` |


#### P02.C05 Post's Lattice of Clones  (leaves 132..136, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 132 | `6efc0453` | `Rule` | `Clone Definition` | `a clone on {0,1} is a set of Boolean functions closed under composition and containing all projections; for a set B of connectives [B] is the smallest clone containing B; Post (1941) described all clones` |
| 133 | `51c9a4e6` | `Rule` | `Post Lattice Size` | `the lattice of clones on {0,1} is countably infinite, every clone is finitely generated, and there are eight infinite families indexed by k >= 2 plus finitely many other clones; the lattice of clones on three or more elements has the cardinality of the continuum (Janov-Muchnik 1959)` |
| 134 | `bf0ee0ad` | `Rule` | `Post Symmetry: duality f` | `f^d (not f(not x)) is an automorphism of the lattice exchanging 0 and 1 roles (P0 with P1, T0**k with T1**k, Lambda with V)` |
| 135 | `ff282e46` | `Rule` | `Post Functional Completeness` | `a set of connectives is functionally complete iff it is contained in none of the five maximal clones T0 (0-preserving), T1 (1-preserving), M (monotone), A (affine) and D (self-dual); restated criterion in M01 (Post classification)` |
| 136 | `2ba569a2` | `Rule` | `Threshold Function th(n,k)` | `th(n,k)(x) = 1 iff at least k of x1..xn are 1; th(n,1) is the n-fold or, th(n,n) the n-fold and, th(3,2) = maj; these generate the infinite families of Post's lattice` |


#### P02.C06 Clone Table  (leaves 137..161, 25 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Clones containing both constants or large (basis)** | |
| 137 | `4c9e732d` | `Row` | `all functions` | `basis or, not (also nand, nor)` |
| 138 | `2289503e` | `Row` | `P0 (0-preserving)` | `basis or, xor` |
| 139 | `34a18186` | `Row` | `P1 (1-preserving)` | `basis and, implies` |
| 140 | `2f43e846` | `Row` | `P (constant-preserving)` | `basis x ? y : z (if-then-else)` |
| 141 | `45734f0e` | `Row` | `M (monotone)` | `basis and, or, 0, 1` |
| 142 | `f3b7dd79` | `Row` | `MP0, MP1, MP` | `bases and/or/0, and/or/1, and/or` |
| 143 | `e192182b` | `Row` | `D (self-dual)` | `basis maj, not` |
| 144 | `28ce5f79` | `Row` | `DP` | `basis maj, x xor y xor z` |
| 145 | `43ce89fa` | `Row` | `DM` | `basis maj alone (monotone self-dual functions)` |
| 146 | `5f890e4e` | `Row` | `A (affine)` | `basis xnor (equivalence), 0` |
| 147 | `cf2fcbd4` | `Row` | `AD, AP0, AP1, AP` | `bases not with x xor y xor z, xor, xnor, x xor y xor z` |
| 148 | `16bbabf9` | `Row` | `U (essentially unary)` | `basis not, 0` |
| 149 | `a223d7a1` | `Row` | `UD, UM, UP0, UP1` | `bases not, constants 0 and 1 together, 0, 1` |
| 150 | `fa2aa996` | `Row` | `Lambda, LambdaP0, LambdaP1, LambdaP` | `bases and/0/1, and/0, and/1, and` |
| 151 | `2fac5438` | `Row` | `V, VP0, VP1, VP` | `bases or/0/1, or/0, or/1, or` |
| | | | **Infinite families (k >= 2)** | |
| 152 | `d9107686` | `Row` | `T0**k` | `basis th(k+1,k) with nonimplication (x and not y); consists of f with f(a1) = ... = f(ak) = 1 implying a1 and ... and ak nonzero; T0**inf = nonimplication` |
| 153 | `202f6fa3` | `Row` | `T1**k` | `basis th(k+1,2) with implication; dual of T0**k; T1**inf = implication` |
| 154 | `5e54e128` | `Row` | `PT0**k, PT1**k` | `constant-preserving subclones of the T families; bases th(k+1,k) with x and (y -> z) and th(k+1,2) with x or (y xor z)` |
| 155 | `2a2f17ea` | `Row` | `MT0**k, MT1**k` | `monotone subclones with constants; bases th(k+1,k) with 0 and th(k+1,2) with 1` |
| 156 | `b2d2cc16` | `Row` | `MPT0**k, MPT1**k` | `monotone constant-preserving subclones; MPT0**2 basis maj with x and (y or z); for k >= 3 basis th(k+1,k) (resp. th(k+1,2)) alone` |
| 157 | `5b31b1af` | `Row` | `bottom clone` | `the clone of projections only, basis empty` |
| | | | **Containments to remember** | |
| 158 | `361d0f64` | `Row` | `maximal clones` | `T0 = P0, T1 = P1, M, A, D are exactly the five maximal clones` |
| 159 | `07b6df9a` | `Row` | `minimal clones` | `the minimal nontrivial clones are generated by: constant 0, constant 1, not (negation), and, or, maj (self-dual monotone), and x xor y xor z (Post)` |
| 160 | `c8575789` | `Row` | `chain of T families` | `T0**2 contains T0**3 contains ... contains T0**inf, and the intersection of all T0**k is T0**inf (functions bounded above by a variable)` |
| 161 | `9ab2f30b` | `Row` | `maj in the lattice` | `DM = [maj] consists exactly of the monotone self-dual functions (machine count 1, 2, 4, 12 for n = 1..4, projections included)` |


#### P02.C07 Boolean Function Complexity Measures  (leaves 162..175, 14 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Query and combinatorial measures** | |
| 162 | `3bb41e16` | `Row` | `sensitivity s(f)` | `max over x of the number of coordinates i with f(x) != f(x xor e_i); machine-checked: parity s = n, majority of n (odd) s = (n+1)/2 (n = 3, 5, 7, 9: 2, 3, 4, 5)` |
| 163 | `031fcfd7` | `Row` | `block sensitivity bs(f)` | `maximum number of disjoint blocks of coordinates, each flipping f at some input; s <= bs <= D(f)` |
| 164 | `072cb23a` | `Row` | `certificate complexity C(f)` | `max over x of the smallest set of coordinates fixing f(x); bs <= C <= D` |
| 165 | `3f13550d` | `Row` | `decision tree depth D(f)` | `minimum worst-case number of queries; D(f) <= C0(f)*C1(f) (certificate product)` |
| 166 | `ad505d1a` | `Row` | `polynomial degree deg(f)` | `degree of the unique real multilinear polynomial in {0,1} variables; deg <= D` |
| 167 | `bbbcf990` | `Row` | `Sensitivity Theorem (Huang 2019)` | `bs(f) <= s(f)**4 and deg(f) >= sqrt(s(f)); previously open for 30 years (Nisan-Szegedy sensitivity conjecture)` |
| 168 | `472908ed` | `Row` | `polynomial relations among measures` | `D(f) <= deg(f)**3 (Midrijanis), D(f) <= bs(f)**3 (Nisan), bs(f) <= deg(f)**2 (Nisan-Szegedy), so s, bs, C, D, deg are polynomially related for total functions` |
| 169 | `c8b74e54` | `Row` | `parity` | `s = bs = C = D = deg = n (full complexity, but circuit size n-1 over xor gates)` |
| 170 | `98fbf0ee` | `Row` | `OR of n variables` | `s = bs = C = D = n, deg = n, quantum query complexity Theta(sqrt n) (Grover)` |
| | | | **Influence and spectrum** | |
| 171 | `fbe59788` | `Row` | `influence of variable i` | `Inf_i(f) = Pr over uniform x of [f(x) != f(x xor e_i)]; total influence I(f) = sum_i Inf_i(f) = average sensitivity` |
| 172 | `718642f7` | `Row` | `total influence examples` | `parity I = n (machine-checked); majority of odd n has I = n*C(n-1,(n-1)/2)/2**(n-1) ~ sqrt(2n/pi) (machine-checked 1.5, 1.875, 2.1875, 2.4609 for n = 3, 5, 7, 9)` |
| 173 | `32355b65` | `Row` | `Poincare inequality` | `for F: {-1,1}**n -> {-1,1}, Var(F) = 4*Pr[F = 1]*Pr[F = -1] = sum over nonempty S of Fhat(S)**2 <= sum_S \|S\| Fhat(S)**2 = I(F)` |
| 174 | `79177345` | `Row` | `edge-isoperimetric inequality` | `a vertex set S of the n-cube has at least \|S\|*(n - log2 \|S\|) edges leaving it, with equality for subcubes (Harper, Bernstein, Hart)` |
| 175 | `57993e5b` | `Row` | `KKL theorem` | `every balanced f has a variable with Inf_i >= c*log n / n (Kahn-Kalai-Linial 1988); Friedgut junta theorem: f of influence I is epsilon-close to a junta on 2**(O(I/epsilon)) variables` |


### Part P03 — CANONICAL FORMS AND TWO-LEVEL MINIMISATION  (leaves 176..220)


#### P03.C01 Canonical and Normal Forms  (leaves 176..213, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 176 | `b73f17c8` | `Rule` | `Minterm Definition` | `the minterm m_i of n variables is the product of all n literals true exactly at the input whose binary index is i; there are 2**n minterms (the atoms of the free algebra), m_i * m_j = 0 for i != j and sum_i m_i = 1` |
| 177 | `08c8322e` | `Rule` | `Maxterm Definition` | `the maxterm M_i is the sum of all n literals false exactly at index i, with M_i = (m_i)'; there are 2**n maxterms and M_i + M_j = 1 for i != j` |
| 178 | `37389881` | `Rule` | `Canonical Sum of Products` | `f = sum over true points i of m_i, unique for each function (the full disjunctive normal form); it has weight(f) terms and n * weight(f) literals` |
| 179 | `c9464a19` | `Rule` | `Canonical Product of Sums` | `f = product over false points i of M_i, unique (full conjunctive normal form); conversion between the forms exchanges the sets of true and false indices` |
| 180 | `70c055aa` | `Rule` | `Shorthand Notation` | `f = Sigma m(i1,...,ik) lists minterm indices of the ON-set, f = Pi M(j1,...) the maxterm indices of the OFF-set, and Sigma d(...) the don't-care set of an incompletely specified function; Sigma m and Pi M index sets partition {0,...,2**n - 1}` |
| 181 | `93549f21` | `Rule` | `Cost Measures` | `two-level cost is counted as number of terms, number of literals, number of gate inputs, or product lines of a PLA (area proportional to (2n + m) * p for n inputs, m outputs and p product terms); multilevel cost uses factored literals or gate equivalents` |
| 182 | `2e795cca` | `Rule` | `Parity Needs Exponential Normal Forms` | `the n-variable parity function has 2**(n-1) prime implicants and both its minimum DNF and CNF have 2**(n-1) terms of n literals (machine-checked prime counts 4, 8, 16, 32 for n = 3..6)` |
| 183 | `51093514` | `Rule` | `Terms Needed in Machine-Checked Cases` | `over all 4-variable functions the minimum SOP has at most 8 terms and 32 literals (achieved by parity and xnor), distribution of minimum term counts for nonzero functions 1:81, 2:1804, 3:13472, 4:28904, 5:17032, 6:3704, 7:512, 8:26 (exact search over all 65535 functions)` |
| 184 | `6787aa36` | `Rule` | `Minimum SOP Table for Fewer Variables` | `nonzero 2-variable functions need 1 term (9 functions) or 2 terms (6); 3-variable nonzero functions need 1 (27), 2 (130), 3 (88) or 4 (10) terms (machine-checked, minimum terms first)` |
| 185 | `e39fd6e9` | `Rule` | `Maximal Number of Prime Implicants` | `a function of n variables can have up to about 3**n / n prime implicants (Chandra-Markowsky 1978, order of magnitude); exact maxima machine-found: 6 for n = 3 and 13 for n = 4` |
| 186 | `a00495be` | `Rule` | `Blake Canonical Form` | `the disjunction of all prime implicants (Blake 1937, the complete sum) is the unique irredundant-with-absorption representation containing every prime; it is obtained from any SOP by iterated consensus and absorption` |
| 187 | `45dd0d77` | `Rule` | `Iterated Consensus Method` | `repeatedly add consensus terms (x*A + x'*B gives A*B when A*B has no complementary pair) and delete absorbed terms until stable (Quine 1952, Tison 1967 organises it by variable); output is the set of all primes` |
| 188 | `f0cd0b27` | `Rule` | `Quine's Theorem` | `a minimum-cost SOP for a function (cost monotone in term size) uses only prime implicants; hence two-level minimisation is a prime generation step followed by a set covering step` |
| 189 | `1c8fb9bc` | `Rule` | `Karnaugh Map Adjacency` | `a Karnaugh map orders rows and columns by the reflected Gray code so that cells differ in exactly one variable between neighbours (including wraparound); a rectangle of 2**k true cells aligned to the grid is a product term of n - k literals` |
| 190 | `bb367cbe` | `Rule` | `Karnaugh Map Limits` | `maps are practical to 4 variables, usable to 6 (stacked layers, adjacent layers also adjacent), and unusable beyond; for 5 variables mirror symmetry about the centre line adds adjacencies` |
| 191 | `5f98fdbd` | `Rule` | `Don't-Care Exploitation` | `treat don't-care cells as 1 for enlarging prime implicants but do not require them to be covered; with d don't cares there are 2**d completions and exact minimisation chooses the best implicitly` |
| 192 | `2dd22842` | `Rule` | `Implicant Definitions` | `an implicant is a product term contained in f; a prime implicant is an implicant no proper subterm of which is an implicant; an essential prime covers a minterm no other prime covers; a cover is irredundant if no term can be removed` |
| 193 | `6cb676c0` | `Rule` | `Essential Prime Rule` | `all essential primes belong to every minimum cover; after removing the minterms they cover, row dominance and column dominance reductions apply to the covering matrix` |
| 194 | `e9c4c6af` | `Rule` | `Cyclic Prime Chart` | `when no essential prime exists and no dominance applies the chart is cyclic; the smallest example f = Sigma m(0,1,2,5,6,7) has six primes (00-, 0-0, -01, -10, 1-1, 11-), no essential prime and two minimum covers of 3 terms (machine-checked)` |
| 195 | `67e0f246` | `Rule` | `Quine-McCluskey Worked Example` | `f = Sigma m(4,8,10,11,12,15) + d(9,14) has prime implicants -100, 10--, 1--0, 1-1- (written A B C D) and a unique 3-term minimum cover BC'D' + AB' + AC (machine-checked; matches the standard textbook example)` |
| 196 | `a76ceef9` | `Rule` | `Quine-McCluskey Procedure` | `group minterms (and don't cares) by number of ones, combine terms from adjacent groups differing in one bit to terms with a dash, mark combined terms, repeat; unmarked terms are the primes; then solve the covering table` |
| 197 | `5f01e004` | `Rule` | `Quine-McCluskey Complexity` | `running time and memory grow exponentially in n (up to about 3**n/n primes) and the covering step is set cover (NP-hard); practical limit near 10-15 inputs for the classical tabular form and somewhat more with implicit methods` |
| 198 | `c5e02fd3` | `Rule` | `Minimum DNF Hardness` | `computing a minimum DNF from a truth table is NP-complete (Masek 1979) and and NP-hard to approximate within a factor n**gamma for some constant gamma > 0 (Umans 1999)` |
| 199 | `cbb3b076` | `Rule` | `Petrick's Method` | `write the covering condition as a product over minterms of sums of the primes covering them, multiply out with absorption and pick the product with fewest terms (or lowest cost); exponential in the worst case` |
| 200 | `60b764e2` | `Rule` | `Covering Table Reductions` | `essential columns, row dominance (drop a minterm whose cover set contains another's) and column dominance (drop a prime covered at no greater cost by another) iterate to a cyclic core; Gimpel's reduction handles some cyclic cores` |
| 201 | `36dd9957` | `Rule` | `Multi-Output Minimisation` | `shared product terms across outputs reduce PLA area; the primes of interest are multi-output primes (tags of outputs sharing a term) and minimisation of multi-output functions is again a covering problem (Quine-McCluskey extension, Espresso-MV)` |
| 202 | `5b7b704c` | `Rule` | `Positional Cube Notation` | `each variable is coded with two bits (one per phase) with 10 and 01 for the two literals, 11 for absent (dash) and 00 for a void cube; cube intersection is bitwise and, supercube is bitwise or, cofactors are shifts` |
| 203 | `ec1bb0fb` | `Rule` | `Espresso Loop` | `EXPAND (grow each cube to a prime against the OFF-set), IRREDUNDANT (select a minimal subcover), REDUCE (shrink cubes to enable a different expansion), repeated until the cost stops decreasing; the result is prime and irredundant but not guaranteed minimum; reported savings are orders of magnitude in time and memory against Quine-McCluskey (Brayton et al. 1984)` |
| 204 | `e8eee00b` | `Rule` | `Espresso Unate Recursive Paradigm` | `tautology checking, cover complement and containment are computed by Shannon recursion on the most binate variable with unate-cover shortcuts; unate covers are tautologies iff they contain the universal cube` |
| 205 | `d931cd32` | `Rule` | `Espresso-Exact and Scherzo` | `exact minimisation generates all primes (by consensus or implicit methods) and solves unate covering by branch and bound with reductions; ZDD-based implicit methods (Coudert-Madre, Minato) handle thousands of primes without enumeration` |
| 206 | `b1f23c80` | `Rule` | `Espresso Software` | `original ESPRESSO C code version 2.3 dated 1988 from Berkeley, ESPRESSO-AB/EQNTOTT update 9.0 of 2008, Logic Friday GUI and PyEDA bindings; input is a PLA truth table with type fd (ON and DC sets) or fr (ON and OFF sets)` |
| 207 | `dab195b4` | `Rule` | `Hazard-Free Two-Level Minimisation` | `Nowick-Dill method computes dynamic-hazard-free primes (dhf-primes) covering the required cubes while avoiding privileged cubes; the minimum hazard-free cover can be larger than the minimum cover and may not exist for some transitions` |
| 208 | `47cb369a` | `Rule` | `Lower Bounds for Covers` | `an independent set of minterms no two of which share an implicant gives a lower bound on the number of terms in any cover; a fooling set of size 2**(n-1) for parity proves its DNF size` |
| 209 | `d1043820` | `Rule` | `Ashenhurst-Curtis Decomposition` | `f(X) = g(h(A), B) with A and B disjoint (simple disjoint decomposition) exists iff the decomposition chart for bound set A has column multiplicity at most 2; general Curtis decomposition with column multiplicity mu needs ceil(log2 mu) intermediate functions` |
| 210 | `fd3497f0` | `Rule` | `Column Multiplicity Bound` | `for a bound set of size b out of n variables the column multiplicity satisfies mu <= min(2**b, 2**(2**(n-b))); decompositions are the basis of LUT mapping and functional decomposition in synthesis` |
| 211 | `d297d44f` | `Rule` | `Sum-of-Products versus Factored Form` | `a factored form (parenthesised expression tree) with L literals needs at most L - 1 two-input gates; factoring reduces literals, e.g. ac + ad + bc + bd = (a + b)(c + d) from 8 to 4 literals` |
| 212 | `d9d5336c` | `Rule` | `Algebraic Division` | `weak (algebraic) division F = Q*D + R treats variables as independent symbols so that Q and D have disjoint support; kernels and co-kernels (Brayton-McMullen 1982) are the candidate divisors for multilevel factoring (see Fallback part)` |
| 213 | `74a03689` | `Rule` | `Boolean Division and Don't Cares` | `Boolean division uses identities x*x' = 0 and x*x = x and external or internal don't cares (satisfiability, observability) to find more divisors than algebraic division at higher cost` |


#### P03.C02 Machine-Checked Two-Level Statistics  (leaves 214..220, 7 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Exhaustive over all functions** | |
| 214 | `b4982928` | `Row` | `n = 2: nonzero functions by minimum terms` | `1 term: 9, 2 terms: 6` |
| 215 | `1b1e2d29` | `Row` | `n = 3: nonzero functions by minimum terms` | `1: 27, 2: 130, 3: 88, 4: 10` |
| 216 | `19d02c6e` | `Row` | `n = 4: nonzero functions by minimum terms` | `1: 81, 2: 1804, 3: 13472, 4: 28904, 5: 17032, 6: 3704, 7: 512, 8: 26` |
| 217 | `6330e7f9` | `Row` | `max literals in a minimum SOP (terms first)` | `4, 12, 32 for n = 2, 3, 4` |
| 218 | `9bbf00f4` | `Row` | `maximum prime implicants` | `6 for n = 3, 13 for n = 4` |
| 219 | `b0c2b632` | `Row` | `greedy prime-cover heuristic suboptimal` | `4096 of the 65535 nonzero 4-variable functions (6.25 percent); 66 of 300 random 5-variable functions at density 1/2 (maximum excess 2 terms)` |
| | | | **Hazard property of the complete sum** | |
| 220 | `eebe6cb7` | `Row` | `SOP of all primes is static-1-hazard-free` | `machine-checked for every 3- and 4-variable function: every pair of adjacent true minterms lies in a common prime (Eichelberger 1965)` |


### Part P04 — GATES, UNIVERSAL SETS AND GATE-LEVEL COSTS  (leaves 221..258)


#### P04.C01 Gates and Universal Constructions  (leaves 221..239, 19 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Gate counts in NAND2 (machine-verified; NOR2 duals identical)** | |
| 221 | `abee47aa` | `Row` | `NOT` | `1 NAND (tie inputs)` |
| 222 | `d83f171c` | `Row` | `AND2` | `2 NAND` |
| 223 | `d1f7f302` | `Row` | `OR2` | `3 NAND` |
| 224 | `37bb9f04` | `Row` | `XOR2` | `4 NAND (shared nand(x,y) fed to two more nands)` |
| 225 | `3ae7d498` | `Row` | `XNOR2` | `5 NAND` |
| 226 | `28a6d970` | `Row` | `MUX2 (data a, b select s)` | `4 NAND including the select inverter` |
| 227 | `ecbea234` | `Row` | `half adder` | `5 NAND (xor 4 plus the shared nand inverted)` |
| 228 | `804bfbbc` | `Row` | `full adder` | `9 NAND2 (standard construction; minimality 9 is a literature result, not re-proved here)` |
| | | | **Two-input gate counts over all 16 binary gates (machine-computed exact minima)** | |
| 229 | `b8eb5b3d` | `Row` | `maj3 = ab + ac + bc` | `4 gates (complemented inputs and outputs free)` |
| 230 | `1aca3a37` | `Row` | `xor3` | `2 gates` |
| 231 | `9bd4c074` | `Row` | `mux x1 ? x2 : x3` | `3 gates` |
| 232 | `da02b782` | `Row` | `and3 and or3` | `2 gates` |
| 233 | `3d4bbc19` | `Row` | `hardest 3-variable functions` | `24 of the 256 functions need 4 gates; counts by cost 0..4 are 8, 30, 114, 80, 24 (exhaustive search over circuits with sharing)` |
| | | | **Static CMOS transistor counts** | |
| 234 | `d339a2da` | `Row` | `inverter` | `2 transistors` |
| 235 | `c19fafca` | `Row` | `NAND2 and NOR2` | `4 each; NANDk and NORk use 2k` |
| 236 | `e22e803a` | `Row` | `AND2 and OR2` | `6 (NAND/NOR plus inverter)` |
| 237 | `a20293cc` | `Row` | `AOI21 and OAI21` | `6; AOI22 and OAI22 8` |
| 238 | `eb53b46b` | `Row` | `XOR2 from four NAND2` | `16; a complex-gate static form with input inverters 12; pass-gate XOR variants fewer but with degraded swing or weaker drive` |
| 239 | `66cd4099` | `Row` | `mirror full adder` | `28 transistors (Weste-Harris), carry from an inverting majority gate and sum from the inverted carry` |


#### P04.C02 Gate-Level Delay and Cost Models  (leaves 240..258, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 240 | `2a24b45d` | `Rule` | `Logical Effort Delay` | `gate delay d = g*h + p in units of tau where g is logical effort, h electrical effort (load over input capacitance) and p parasitic delay; inverter g = 1, p = 1; NANDk g = (k+2)/3, p = k; NORk g = (2k+1)/3, p = k; two-input XOR g about 4 (Sutherland-Sproull-Harris)` |
| 241 | `90027d55` | `Rule` | `FO4 Delay` | `an inverter driving four identical inverters has delay (g = 1, h = 4, p = 1) = 5 tau, the technology-independent FO4 unit used to quote logic depth` |
| 242 | `0812dfbb` | `Rule` | `Optimal Stage Effort` | `a path of N stages with path effort F = G*B*H has minimum delay N*F**(1/N) + P and best stage effort near 3.6 to 4, so the best number of stages is about log4(F)` |
| 243 | `9842aa03` | `Rule` | `Gate Equivalents` | `area is quoted in NAND2 equivalents (1 GE); typical standard-cell ratios inverter 0.5-0.67, NAND2 1, XOR2 2-3, full adder 5-7, D flip-flop 4-7 GE` |
| 244 | `1da2dd2e` | `Rule` | `Tree Depth for Wide Gates` | `an n-input AND, OR or XOR built from 2-input gates needs n - 1 gates and depth ceil(log2 n); with k-input gates depth ceil(log_k n); balanced XOR tree of 16 inputs: 15 XOR2 and depth 4 (machine-checked)` |
| 245 | `a71e3262` | `Rule` | `Fan-In Limits` | `practical standard-cell libraries stop at 4-input NAND/NOR and 4-input AOI because series stacks of more than 4 transistors slow sharply (quadratic RC growth)` |
| 246 | `5408f335` | `Rule` | `Equality Comparator` | `n-bit equality a = b costs n XNOR plus an n-input AND tree: 2n - 1 two-input gates and depth 1 + ceil(log2 n)` |
| 247 | `94db9899` | `Rule` | `Magnitude Comparator` | `a > b is the carry-out of a + not b computed as a prefix problem (propagate-generate pairs with the same operator as adders), depth O(log n) and size O(n)` |
| 248 | `e0c804a7` | `Rule` | `Decoder` | `an n-to-2**n decoder needs 2**n n-input ANDs; predecoding in groups of two or three variables with a second AND level reduces gate count and fan-in at the price of one more level` |
| 249 | `15448548` | `Rule` | `Encoder and Priority Encoder` | `a 2**n-to-n encoder uses n OR gates of 2**(n-1) inputs; the priority encoder resolves multiple active lines by masking lower-priority inputs with a prefix OR chain` |
| 250 | `0ac39f00` | `Rule` | `Multiplexer Tree` | `a 2**k-to-1 multiplexer is a tree of 2**k - 1 two-way multiplexers with depth k; AND-OR form uses 2**k ANDs and one 2**k-input OR; OBDD-shaped (machine-checked BDD sizes 3, 7, 15 for k = 1..3 with select variables first)` |
| 251 | `37700c95` | `Rule` | `Demultiplexer` | `a 1-to-2**k demultiplexer is the decoder gated by the data bit, 2**k ANDs of k + 1 inputs` |
| 252 | `72bb7818` | `Rule` | `Barrel Shifter` | `shifting or rotating n bits by any amount uses ceil(log2 n) stages of n two-way multiplexers (n*ceil(log2 n) multiplexers) and depth ceil(log2 n); arithmetic shifts add sign fill, funnel shifters merge two words` |
| 253 | `a666999e` | `Rule` | `Leading-Zero Counter` | `the number of leading zeros of an n-bit word has ceil(log2(n+1)) bits and is computed by a tree combining (all-zero, count) pairs with depth O(log n) and O(n) gates (Oklobdzija)` |
| 254 | `df944379` | `Rule` | `Population Count` | `the number of ones of n bits is computed by a tree of full and half adders with n - floor(log2 n) - 1 full adders when column-compressing (machine-checked n < 2000) and depth O(log n)` |
| 255 | `a4884786` | `Rule` | `Majority and Threshold Circuits` | `maj3 needs four 2-input gates over all 16 gates and also with and/or only (ab + c(a + b)); majority of n bits has monotone formulas of size O(n**5.3) (probabilistic proof, Valiant 1984) and explicit polynomial-size ones via sorting networks (AKS)` |
| 256 | `fa0c6212` | `Rule` | `Constant-Depth Wide-Gate Circuits` | `an unbounded fan-in AND/OR layer computes any function in depth 2 (DNF) with 2**(n-1) gates worst case, so depth-2 is universal but exponential in size for parity` |
| 257 | `80e48554` | `Rule` | `Wired Logic and Tri-State` | `open-collector or tri-state outputs realise wired-AND or bus-multiplexing; at most one driver may be active, enforced by one-hot enables (timing hazards on enable overlap)` |
| 258 | `0f1ba876` | `Rule` | `Gate Symbols and Bubble Pushing` | `an inverting bubble can be moved across a gate by De Morgan, turning NAND into OR with inverted inputs; bubble pushing converts AND-OR to NAND-NAND and OR-AND to NOR-NOR at equal gate count` |


### Part P05 — CIRCUIT COMPLEXITY: COUNTING, BOUNDS AND CLASSES  (leaves 259..303)


#### P05.C01 Models and Measures  (leaves 259..269, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 259 | `4a1c845e` | `Rule` | `Boolean Circuit` | `a directed acyclic graph with n inputs and gates from a basis (B2 = all 16 two-input functions, U2 = B2 without xor and xnor, or and/or/not with fan-in 2 or unbounded); size = number of gates, depth = longest input-output path, formula = circuit whose gates have fan-out 1 (a tree), formula size = number of leaves` |
| 260 | `0503a8b8` | `Rule` | `Complexity Measures` | `C(f) minimum circuit size, D(f) minimum depth, L(f) minimum formula size over the chosen basis; D(f) >= ceil(log2 n) for f depending on all n inputs with fan-in 2, C(f) <= L(f), D(f) = O(log L(f)) (Spira, Brent depth reduction)` |
| 261 | `d613c588` | `Rule` | `Basis Dependence` | `sizes over B2 and U2 differ by a constant factor at most 3 (replace xor by three gates) and the exponents of polynomial bounds are basis independent` |
| 262 | `de78965a` | `Rule` | `Shannon Counting Argument` | `the number of circuits with s two-input gates over B2 on n inputs is at most (n+s) * (16*(n+s)**2)**s, which falls below 2**(2**n) unless s >= (1 - o(1)) * 2**n / n, so almost all n-variable functions need circuits of size about 2**n / n (Shannon 1949)` |
| 263 | `de7c9548` | `Rule` | `Lupanov Upper Bound` | `every n-variable function has a circuit of size (1 + o(1)) * 2**n / n over B2 and over U2 (Lupanov 1958), so the Shannon function max_f C(f) equals (1 + o(1)) 2**n / n; for formulas the corresponding value is (1 + o(1)) * 2**n / log2 n (Lupanov)` |
| 264 | `57546319` | `Rule` | `Machine-Computed Counting Bound` | `the count prod_(i=0..s-1) 16*C(n+i,2) * (n+s) >= 2**(2**n) first holds at s = 2, 2, 4, 7, 13, 23, 41, 75, 136 for n = 3..11 (against 2**n/n = 2.7, 4, 6.4, 10.7, 18.3, 32, 56.9, 102, 186); the true maximum for n = 3 is 4 (exhaustive, below)` |
| 265 | `d284ae57` | `Rule` | `Exact Circuit Sizes for Three Variables` | `exhaustive search over circuits with sharing over B2 (negation and constants free) shows 8 functions need 0 gates, 30 need 1, 114 need 2, 80 need 3 and 24 need 4 (maximum 4, machine-computed); majority and exactly-one-of-three need 4, xor3 needs 2, mux needs 3` |
| 266 | `f604550f` | `Rule` | `Exact Sizes for Four and Five Variables` | `Knuth (TAOCP 7.1.2) tabulated exact minimum gate counts over B2 for all 222 NPN classes of 4-variable functions (maximum 7) and for all 616126 NPN classes of 5 variables (maximum 12); 6-variable exact values are out of reach by exhaustion` |
| 267 | `4792ce7d` | `Rule` | `Circuit Minimisation Problem MCSP` | `given a truth table and s decide whether C(f) <= s; in NP, not known to be NP-complete (tied to natural-proofs barriers by Kabanets-Cai 2000); the partial-function version was shown NP-hard (Hirahara 2022)` |
| 268 | `dd187e7f` | `Rule` | `Size Hierarchy` | `for s(n) up to about 2**n / n, circuits of size s + O(s) compute strictly more functions than size s, by counting` |
| 269 | `c6ede317` | `Rule` | `Time to Circuit Translation` | `a language in TIME(t(n)) has circuits of size O(t(n) log t(n)) (Pippenger-Fischer), O(t(n)) for oblivious machines; P is contained in P/poly, so a superpolynomial circuit lower bound for an NP function would separate P from NP` |


#### P05.C02 Lower Bounds on Explicit Functions  (leaves 270..290, 21 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **General circuits** | |
| 270 | `fdb175c7` | `Row` | `best explicit bounds for n-input functions over B2` | `2n (Paul 1977), 2.5n (Stockmeyer), 3n - o(n) (Blum 1984), (3 + 1/86)n - o(n) (Find-Golovnev-Hirsch-Kulikov 2016), 3.1n - o(n) (Li-Yang 2022); no superlinear bound is known for any function in NP` |
| 271 | `4c2571fa` | `Row` | `parity over B2` | `exactly n - 1 xor gates` |
| 272 | `d30d996c` | `Row` | `parity over U2 (and/or with free negation)` | `exactly 3(n - 1) gates (Schnorr 1974)` |
| 273 | `c1af4282` | `Row` | `lower bounds over U2` | `5n - o(n) (Iwama-Morizumi 2002), improving 4.5n (Lachish-Raz 2001)` |
| | | | **Formulas** | |
| 274 | `82f55ff9` | `Row` | `Subbotovskaya 1961` | `parity needs De Morgan formulas of size Omega(n**1.5) by random restrictions` |
| 275 | `3a83f3f9` | `Row` | `Khrapchenko 1971` | `parity needs De Morgan formula size at least n**2 (leaves), tight` |
| 276 | `122cc67f` | `Row` | `Neciporuk 1966` | `explicit functions need formula size Omega(n**2 / log n) over B2` |
| 277 | `8e254017` | `Row` | `Andreev function and Hastad 1998` | `formula size n**(3 - o(1)) over De Morgan; Tal 2014 refined to n**3 / (log**2 n * (log log n)**3)` |
| | | | **Constant depth** | |
| 278 | `4502384e` | `Row` | `Ajtai 1983, Furst-Saxe-Sipser 1984` | `parity is not in AC0 (polynomial size, constant depth, unbounded fan-in and/or)` |
| 279 | `93b8138a` | `Row` | `Hastad 1986/1987` | `depth-d circuits for parity need size 2**(Omega(n**(1/(d-1)))), tight up to the constant in the exponent` |
| 280 | `aa7e8f58` | `Row` | `Hastad switching lemma` | `a width-w DNF hit by a random restriction leaving each variable free with probability p becomes a decision tree of depth at least t with probability at most (5*p*w)**t` |
| 281 | `230ce78f` | `Row` | `Razborov-Smolensky 1987` | `AC0 circuits with mod-p gates (p prime) need exponential size for mod-q with q not a power of p; majority is not in AC0[p] of subexponential size` |
| 282 | `7733ed19` | `Row` | `Williams 2011, Murray-Williams 2018` | `NEXP is not in ACC0 and NQP is not in ACC0 (algorithmic method from faster satisfiability for ACC0 circuits)` |
| | | | **Monotone circuits** | |
| 283 | `ec511425` | `Row` | `Razborov 1985` | `monotone circuits for the clique function need size n**(Omega(log n)); Alon-Boppana 1987 improved this to exponential, 2**(Omega((n/log n)**(1/3))) for a suitable clique size` |
| 284 | `a00b52be` | `Row` | `Andreev 1985, Tardos 1988` | `explicit NP function with exponential monotone complexity; a function in P (Tardos, from the Lovasz theta function) with exponential monotone but polynomial general complexity` |
| 285 | `8c396dc2` | `Row` | `Rossman 2008` | `bounded-depth circuits (with negations) deciding k-clique on n-vertex graphs for constant k need size Omega(n**(k/4))` |
| 286 | `4dac5cb2` | `Row` | `majority` | `monotone circuits of size O(n log n) via AKS sorting networks (depth O(log n)); monotone formulas of size O(n**5.3) by Valiant's probabilistic construction` |
| | | | **Barriers** | |
| 287 | `19ab0169` | `Row` | `natural proofs (Razborov-Rudich 1997)` | `a constructive, large combinatorial property useful against P/poly would break strong pseudorandom generators; known AC0 and ACC-type proofs are natural` |
| 288 | `38a40df6` | `Row` | `relativization and algebrization` | `diagonalisation-based proofs relativize and cannot separate P from NP (Baker-Gill-Solovay 1975); algebrizing techniques also fail (Aaronson-Wigderson 2008)` |
| 289 | `64dd1d08` | `Row` | `Karp-Lipton` | `if NP has polynomial-size circuits then the polynomial hierarchy collapses to its second level; Adleman: BPP is in P/poly` |
| 290 | `796bd52e` | `Row` | `Kannan 1982` | `the class Sigma_2 intersect Pi_2 contains functions with no circuits of size n**k for any fixed k` |


#### P05.C03 Circuit Classes and Their Inclusions  (leaves 291..303, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 291 | `163c2479` | `Rule` | `NC Hierarchy` | `NC**i is the class of functions with polynomial-size, depth O(log**i n) circuits of fan-in 2 and/or/not; NC = union of NC**i; NC**0 has constant depth so each output depends on O(1) inputs` |
| 292 | `781d0d70` | `Rule` | `AC Hierarchy` | `AC**i is the same with unbounded fan-in and/or gates; AC**0 contains addition and comparison but not parity or majority; NC**i is contained in AC**i is contained in NC**(i+1)` |
| 293 | `ecfdf78e` | `Rule` | `TC and ACC Classes` | `TC**i adds majority (threshold) gates of unbounded fan-in; ACC0[m] adds mod-m gates to AC0; chain NC0 < AC0 < AC0[p] < ACC0 <= TC0 <= NC1 (strictness of the first steps is known, TC0 versus NC1 is open)` |
| 294 | `c9e90294` | `Rule` | `Class Inclusion Chain` | `NC0, AC0, ACC0, TC0, NC1, L (logspace), NL, AC1, NC2, ..., NC, P with each class contained in the next; whether NC = P is open (circuit value is P-complete and believed not parallelisable)` |
| 295 | `1bada7b5` | `Rule` | `Uniformity` | `DLOGTIME-uniform families have a deterministic log-time machine that reads n in binary and answers questions about gate types and wiring; DLOGTIME-uniform AC0 equals first-order logic with BIT predicates (Barrington-Immerman-Straubing), see finite model theory in M01 and complexity classes in M07` |
| 296 | `c4fe783c` | `Rule` | `Spira and Brent Depth Reduction` | `a formula of size s can be rebalanced to depth O(log s) (Spira 1971), so polynomial-size formulas are exactly the class NC1 (polynomial-size, logarithmic-depth bounded fan-in circuits)` |
| 297 | `097722f1` | `Rule` | `Barrington's Theorem` | `NC1 equals the languages decided by width-5 polynomial-length permutation branching programs (Barrington 1989), by a commutator-based simulation of formulas in the group A5` |
| 298 | `8c45c806` | `Rule` | `Karchmer-Wigderson Games` | `the minimum depth of a circuit computing f equals the communication complexity of the game in which two players holding x in f**-1(1) and y in f**-1(0) must find a coordinate where they differ; depth lower bounds follow from communication bounds` |
| 299 | `91ade88f` | `Rule` | `Arithmetic in Circuit Classes` | `addition and comparison of n-bit numbers are in AC0, iterated addition and multiplication in TC0 (carry-save trees plus majority, Wallace-tree style), division and iterated multiplication also in DLOGTIME-uniform TC0 (Hesse-Allender-Barrington 2002)` |
| 300 | `d29a3427` | `Rule` | `Multiplication Complexity` | `schoolbook O(n**2), Karatsuba O(n**1.585), Schonhage-Strassen O(n log n log log n), Harvey-van der Hoeven 2021 O(n log n) bit operations (algorithmic statements belong to the algorithm-complexity and number-theory catalogs)` |
| 301 | `ea1c4685` | `Rule` | `Symmetric Function Upper Bounds` | `every symmetric function has circuits of size O(n) over B2 (about 4.5n + o(n) by Demenkov-Kojevnikov-Kulikov-Yaroslavtsev 2010, majority included); mod-3 has circuits of size 3n + o(n); popcount by column compression needs n - floor(log2 n) - 1 full adders (machine-checked)` |
| 302 | `616755e0` | `Rule` | `Branching Program Bounds` | `Neciporuk gives n**2 / log**2 n lower bounds for deterministic branching programs of explicit functions; OBDD sizes appear in the BDD part; polynomial-size branching programs capture nonuniform logspace L/poly` |
| 303 | `a51453a5` | `Rule` | `Random Restrictions` | `fixing each variable independently to 0 or 1 or leaving it free (probability p of free) shrinks formula size by about p**1.5 (Subbotovskaya), improved to p**(2 - o(1)) (Hastad), and collapses AC0 circuits, the engine of the constant-depth lower bounds` |


### Part P06 — ADDERS: RIPPLE, LOOKAHEAD, PREFIX, SELECT AND SKIP  (leaves 304..365)


#### P06.C01 Adder Fundamentals  (leaves 304..336, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 304 | `b7076974` | `Rule` | `Half Adder` | `sum = a xor b and carry = a and b (2 gates, depth 1; 5 NAND2); the pair counts the ones among two bits` |
| 305 | `794e3cfc` | `Rule` | `Full Adder` | `sum = a xor b xor cin and cout = a*b + cin*(a xor b) = maj(a, b, cin) (5 two-input gates; depth 3 from the a and b inputs and 2 from cin); a full adder is a (3,2) counter: a + b + cin = sum + 2*cout (machine-checked over all inputs)` |
| 306 | `6e3d9e9a` | `Rule` | `Generate and Propagate` | `g_i = a_i and b_i and p_i = a_i xor b_i (or t_i = a_i or b_i, the transmit form); carries obey c_(i+1) = g_i + p_i * c_i and sum s_i = p_i xor c_i; with t_i in place of p_i the carry equation still holds because g_i implies t_i` |
| 307 | `3c6198fb` | `Rule` | `Ripple-Carry Adder` | `n full adders in a chain with 5n - 3 two-input gates when the first stage is a half adder (machine-checked 37, 77, 157, 317 for n = 8, 16, 32, 64) and depth 2n - 1; delay linear in n through the carry chain` |
| 308 | `fc9a5228` | `Rule` | `Carry-Lookahead Equations` | `c_(i+1) = g_i + p_i*g_(i-1) + p_i*p_(i-1)*g_(i-2) + ... + p_i...p_0*c_0 flattens the chain into two-level logic with fan-in growing with i, so wide blocks use block generate G and block propagate P: G = g3 + p3 g2 + p3 p2 g1 + p3 p2 p1 g0 and P = p3 p2 p1 p0 for four bits` |
| 309 | `fd2da2d1` | `Rule` | `Group Carry Lookahead` | `4-bit lookahead units combine blocks hierarchically (as in the 74182 unit); for n = 4**k the carry delay is about 2k gate-group delays, so O(log_4 n) with fan-in 4, and the cost is O(n) gates` |
| 310 | `68ab5663` | `Rule` | `Parallel-Prefix Formulation` | `define the associative operator (g2,p2) o (g1,p1) = (g2 + p2*g1, p2*p1) (more significant operand first); the carry into bit i + 1 is the first component of the prefix (g_i,p_i) o ... o (g_0,p_0), so any prefix network is an adder carry network (Brent-Kung 1982)` |
| 311 | `2b894b0d` | `Rule` | `Prefix Network Costs` | `gate count of a prefix adder in 2-input AND/OR/XOR gates equals 2n + 3 * (number of prefix operator cells) (machine-checked for every architecture below, n = 4..64), because each cell costs 3 gates and the n - 1 final cells need no propagate; depth is the number of cell levels times 2 plus a constant` |
| 312 | `0599f1d4` | `Rule` | `Snir Lower Bound` | `a prefix circuit on n inputs with size s and depth d satisfies s + d >= 2n - 2 (Snir 1986), so networks cannot be simultaneously minimal in size and depth; Kogge-Stone, Sklansky and Brent-Kung sit at different corners of the tradeoff` |
| 313 | `ce7374c4` | `Rule` | `Kogge-Stone Adder` | `ceil(log2 n) levels of prefix cells with fan-out 2 and span doubling per level; n*log2(n) - n + 1 cells for n a power of two (machine-checked 17, 49, 129, 321 for n = 8, 16, 32, 64), simulated depth 2*log2(n) + 1 gate delays; wiring congestion and area grow as n log n (Kogge-Stone 1973)` |
| 314 | `09947b1a` | `Rule` | `Brent-Kung Adder` | `2*log2(n) - 1 cell levels and 2n - 2 - log2(n) cells (machine-checked 11, 26, 57, 120), simulated depth 4*log2(n) - 2 gate delays; minimum cell count among logarithmic-depth regular networks, low fan-out and wiring (Brent-Kung 1982, area O(n log n) layout in time O(log n))` |
| 315 | `7a18a49d` | `Rule` | `Sklansky Adder` | `log2(n) cell levels and (n/2)*log2(n) cells (machine-checked 12, 32, 80, 192), simulated depth 2*log2(n) + 2; fan-out doubles each level up to n/2, so real delay grows with buffering (Sklansky 1960 conditional-sum structure)` |
| 316 | `f9a5bb99` | `Rule` | `Han-Carlson Adder` | `Kogge-Stone on the odd positions plus one extra level, log2(n) + 1 cell levels and (n/2)*log2(n) cells (machine-checked 12, 32, 80, 192), simulated depth 2*log2(n) + 3; halves the wiring of Kogge-Stone for one more level` |
| 317 | `f4655fc0` | `Rule` | `Ladner-Fischer Family` | `prefix networks of depth log2(n) + k for k = 0, 1, 2, ... interpolate between the Sklansky-like minimum-depth extreme and the linear-size Brent-Kung-like extreme; for fixed k the size is linear in n with a constant that decreases as k grows (Ladner-Fischer 1980)` |
| 318 | `5c5d4486` | `Rule` | `Knowles Family` | `Kogge-Stone variants with fan-out 2**j at level j chosen from the sequence [x1,x2,...], trading wire count against fan-out; [1,1,1,1] is Kogge-Stone (Knowles 1999)` |
| 319 | `6c924037` | `Rule` | `Lynch-Swartzlander and Hybrid Adders` | `hybrids use Manchester carry chains in dynamic or pass-transistor logic; lower area than Kogge-Stone with log depth but need a process that supports the chain` |
| 320 | `18e5e0fb` | `Rule` | `Ling Adder` | `with transmit t_i and pseudo-carry H_(i+1) = g_i + c_i the carry satisfies c_(i+1) = t_i * H_(i+1) and H_(i+1) = g_i + t_(i-1) * H_i, so the carry network needs one fewer gate delay in the first level and the sum is s_i = p_i xor (t_(i-1) H_i) (machine-checked exhaustively n = 6; Ling 1981)` |
| 321 | `4280974c` | `Rule` | `Carry-Skip Adder` | `ripple blocks each with a block-propagate AND and a skip OR: cout = ripple_cout + P_block * cin; block size b gives delay about (n/b + b) skip steps, optimum b near sqrt(n/2) and O(sqrt n) delay; variable blocks and two skip levels improve to O(n**(1/3)), multilevel to O(log n); false paths make static depth pessimistic` |
| 322 | `770c1745` | `Rule` | `Carry-Select Adder` | `each block computed twice (carry-in 0 and 1) by ripple adders and selected by a multiplexer chain once the true carry arrives; uniform blocks give depth O(sqrt n) with uniform size sqrt n, variable block sizes increasing by one per block (about sqrt(2n) blocks) keep each block just in time; cost about twice the ripple adder plus multiplexers` |
| 323 | `089cb433` | `Rule` | `Conditional-Sum Adder` | `recursive carry-select halving the block size to bits, depth O(log n) and O(n log n) gates with fan-out up to n/2 (Sklansky); the bottom level pairs 2-bit conditional sums` |
| 324 | `d42894bc` | `Rule` | `Carry-Increment Adder` | `ripple blocks with a prefix chain on block carries and an incrementer per block; less area than carry-select at similar depth (Zimmermann 1997 survey of adder architectures for cell-based design)` |
| 325 | `0e0c4f62` | `Rule` | `Carry-Save Adder` | `a row of n independent full adders reduces three n-bit operands to two (sum vector and carry vector shifted left) in constant depth (2 XOR delays), the basis of multi-operand addition and multiplier reduction trees` |
| 326 | `6ae59d16` | `Rule` | `4:2 Compressor` | `two cascaded full adders map four bits of equal weight plus a carry-in to sum, carry and carry-out with x1+x2+x3+x4+cin = sum + 2*(carry + cout); cout does not depend on cin (machine-checked), so compressors chain horizontally without a carry ripple` |
| 327 | `60cfcfee` | `Rule` | `Redundant and Signed-Digit Adders` | `carry-free signed-digit addition (digit set {-1,0,1} in radix 2, Avizienis 1961) adds two n-digit numbers in constant depth independent of n; conversion back to binary needs a carry-propagate adder` |
| 328 | `d37d875b` | `Rule` | `Residue Adders` | `in a residue number system with pairwise coprime moduli (for example 2**k - 1, 2**k, 2**k + 1) addition is independent per modulus; modulo 2**k - 1 uses an end-around carry adder, modulo 2**k + 1 a diminished-one adder` |
| 329 | `d7e86e3b` | `Rule` | `End-Around Carry` | `one's-complement addition adds the carry-out back into the least significant position; modulo 2**n - 1 adders implement the same by a second carry-propagate pass or a cyclic prefix network` |
| 330 | `842fd1e9` | `Rule` | `Incrementer` | `x + 1 needs n - 1 AND gates for the prefix of low-order ones plus n xor (or half-adder chain), depth O(log n) with a prefix AND tree; decrement uses the prefix of low-order zeros` |
| 331 | `826e9f73` | `Rule` | `Adder-Subtractor` | `a - b = a + not b + 1; one adder with b xor sub on each b bit and carry-in sub implements both; sign flags N (msb), Z (all zero), C (carry-out) and V = c_(n-1) xor c_n` |
| 332 | `964f8f41` | `Rule` | `Comparison from Subtraction Flags` | `unsigned a < b iff C = 0 after a + not b + 1 (borrow), signed a < b iff N xor V = 1, a = b iff Z = 1, unsigned a > b iff C = 1 and Z = 0 (machine-checked exhaustively n = 6)` |
| 333 | `2791a7a2` | `Rule` | `Saturating and Overflow Arithmetic` | `two's-complement overflow occurs iff the carries into and out of the sign bit differ, equivalently both operands share a sign that the result lacks; saturation replaces the result by 2**(n-1) - 1 or -2**(n-1) (machine-checked n = 6)` |
| 334 | `a4158152` | `Rule` | `BCD Adder` | `decimal digits add with a binary 4-bit adder and +6 correction when the sum exceeds 9 (carry K = C4 + S3*(S2 + S1)); machine-checked for all digit pairs and carry-in` |
| 335 | `c87e6d3e` | `Rule` | `Adder Selection Rules` | `ripple for short words and area-critical paths, carry-select or carry-skip for medium widths in standard-cell flows, Brent-Kung or Han-Carlson when wiring and power matter, Kogge-Stone or Sklansky with buffering for the fastest 32-128 bit adders, Ling variants in custom logic` |
| 336 | `50a4550d` | `Rule` | `Adder Delay Lower Bound` | `any adder in a bounded fan-in basis has depth at least log2 n + O(1) because the most significant output depends on all 2n inputs (information-theoretic fan-in bound), so prefix adders are within a constant factor of optimal depth` |


#### P06.C02 Simulated Adder Netlists  (leaves 337..365, 29 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Simulated adder netlists n = 8 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| 337 | `afc04671` | `Row` | `ripple-carry 8-bit` | `prefix cells none, gates 37 (AND 15, OR 7, XOR 15), depth 15` |
| 338 | `50236a76` | `Row` | `Kogge-Stone 8-bit` | `prefix cells 17, gates 67 (AND 35, OR 17, XOR 15), depth 7` |
| 339 | `dad2d813` | `Row` | `Sklansky 8-bit` | `prefix cells 12, gates 52 (AND 25, OR 12, XOR 15), depth 8` |
| 340 | `3be3c7bc` | `Row` | `Brent-Kung 8-bit` | `prefix cells 11, gates 49 (AND 23, OR 11, XOR 15), depth 10` |
| 341 | `3a70fc47` | `Row` | `Han-Carlson 8-bit` | `prefix cells 12, gates 52 (AND 25, OR 12, XOR 15), depth 9` |
| | | | **Simulated adder netlists n = 16 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| 342 | `350c951c` | `Row` | `ripple-carry 16-bit` | `prefix cells none, gates 77 (AND 31, OR 15, XOR 31), depth 31` |
| 343 | `e5643e7d` | `Row` | `Kogge-Stone 16-bit` | `prefix cells 49, gates 179 (AND 99, OR 49, XOR 31), depth 9` |
| 344 | `4bb54976` | `Row` | `Sklansky 16-bit` | `prefix cells 32, gates 128 (AND 65, OR 32, XOR 31), depth 10` |
| 345 | `0c589ec3` | `Row` | `Brent-Kung 16-bit` | `prefix cells 26, gates 110 (AND 53, OR 26, XOR 31), depth 14` |
| 346 | `1708dfaa` | `Row` | `Han-Carlson 16-bit` | `prefix cells 32, gates 128 (AND 65, OR 32, XOR 31), depth 11` |
| 347 | `0ffa4d52` | `Row` | `carry-skip block 4 16-bit` | `gates 92 (AND 43, OR 18, XOR 31, NOT 0), structural depth 34` |
| 348 | `a2ad84ce` | `Row` | `carry-skip block 8 16-bit` | `gates 86 (AND 39, OR 16, XOR 31, NOT 0), structural depth 32` |
| 349 | `49d43e4b` | `Row` | `carry-select uniform blocks of 4 16-bit` | `gates 149 (AND 67, OR 39, XOR 40, NOT 3), structural depth 16` |
| | | | **Simulated adder netlists n = 32 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| 350 | `fba6ee8a` | `Row` | `ripple-carry 32-bit` | `prefix cells none, gates 157 (AND 63, OR 31, XOR 63), depth 63` |
| 351 | `c5377373` | `Row` | `Kogge-Stone 32-bit` | `prefix cells 129, gates 451 (AND 259, OR 129, XOR 63), depth 11` |
| 352 | `3bc26d58` | `Row` | `Sklansky 32-bit` | `prefix cells 80, gates 304 (AND 161, OR 80, XOR 63), depth 12` |
| 353 | `f3bc69cd` | `Row` | `Brent-Kung 32-bit` | `prefix cells 57, gates 235 (AND 115, OR 57, XOR 63), depth 18` |
| 354 | `3ee71d14` | `Row` | `Han-Carlson 32-bit` | `prefix cells 80, gates 304 (AND 161, OR 80, XOR 63), depth 13` |
| 355 | `37da1dbc` | `Row` | `carry-skip block 4 32-bit` | `gates 192 (AND 91, OR 38, XOR 63, NOT 0), structural depth 70` |
| 356 | `ccb9cc30` | `Row` | `carry-skip block 8 32-bit` | `gates 184 (AND 87, OR 34, XOR 63, NOT 0), structural depth 66` |
| 357 | `c5fdf8d5` | `Row` | `carry-select uniform blocks of 4 32-bit` | `gates 325 (AND 147, OR 87, XOR 84, NOT 7), structural depth 28` |
| | | | **Simulated adder netlists n = 64 (2-input AND/OR/XOR gates, unit gate delay, exhaustively or randomly checked)** | |
| 358 | `64fd3f51` | `Row` | `ripple-carry 64-bit` | `prefix cells none, gates 317 (AND 127, OR 63, XOR 127), depth 127` |
| 359 | `35c373ac` | `Row` | `Kogge-Stone 64-bit` | `prefix cells 321, gates 1091 (AND 643, OR 321, XOR 127), depth 13` |
| 360 | `5373fe7b` | `Row` | `Sklansky 64-bit` | `prefix cells 192, gates 704 (AND 385, OR 192, XOR 127), depth 14` |
| 361 | `4e41fe02` | `Row` | `Brent-Kung 64-bit` | `prefix cells 120, gates 488 (AND 241, OR 120, XOR 127), depth 22` |
| 362 | `fee1c707` | `Row` | `Han-Carlson 64-bit` | `prefix cells 192, gates 704 (AND 385, OR 192, XOR 127), depth 15` |
| 363 | `1aab63af` | `Row` | `carry-skip block 4 64-bit` | `gates 392 (AND 187, OR 78, XOR 127, NOT 0), structural depth 142` |
| 364 | `f0fd7fb3` | `Row` | `carry-skip block 8 64-bit` | `gates 380 (AND 183, OR 70, XOR 127, NOT 0), structural depth 134` |
| 365 | `dd79274a` | `Row` | `carry-select uniform blocks of 4 64-bit` | `gates 677 (AND 307, OR 183, XOR 172, NOT 15), structural depth 52` |


### Part P07 — MULTIPLIERS, DIVIDERS, ALU AND DATAPATH BLOCKS  (leaves 366..406)


#### P07.C01 Multiplier Architectures  (leaves 366..382, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 366 | `903e5340` | `Rule` | `Partial Product Matrix` | `the product of n-bit unsigned a and b is the sum of n**2 bits a_i*b_j of weight 2**(i+j) arranged in columns; generation costs n**2 AND gates in one gate delay and the reduction of the columns is the whole problem` |
| 367 | `f0637a63` | `Rule` | `Braun Array Multiplier` | `carry-save rows with a ripple final adder, n*(n-2) full adders and n half adders, total 6n**2 - 8n two-input gates and depth 4n - 4 for n >= 3 (machine-checked n = 3..16: 30, 64, 168, 320, 1408 gates for n = 3, 4, 6, 8, 16 and depth 8, 12, 20, 28, 60)` |
| 368 | `54c8a080` | `Rule` | `Wallace Tree` | `reduce each column greedily with (3,2) counters (full adders) and (2,2) counters at every stage until every column has at most two bits, then add the two rows with a fast adder (Wallace 1964); O(log n) stages of constant depth each so multiplication is in O(log n) depth` |
| 369 | `a973ef55` | `Rule` | `Wallace Stage Count` | `stage counts follow the height sequence 2, 3, 4, 6, 9, 13, 19, 28, 42, 63, 94 (each term floor(3/2) times the previous): n rows need as many stages as there are terms of the sequence below n (machine-checked stage counts 3, 3, 4, 5, 6, 7, 8 for n = 5, 6, 8, 12, 16, 24, 32, identical for Wallace and Dadda)` |
| 370 | `bdf2f476` | `Rule` | `Dadda Multiplier` | `reduces only as much as the next height d_j in 2, 3, 4, 6, 9, 13, ... requires, postponing work to later stages (Dadda 1965); full adders n**2 - 4n + 3 and half adders n - 1 for n x n, final adder of 2n - 2 bits (machine-checked n = 3..32, 8 x 8 gives 35 full and 7 half adders as in the standard figure)` |
| 371 | `762dc460` | `Rule` | `Wallace versus Dadda` | `both have the same number of stages; Dadda uses fewer counters but a wider final adder; the greedy Wallace variant simulated here costs 36 full and 25 half adders at 8 x 8 (textbook figures with fewer half adders show 38 full adders), so exact counts depend on the variant while the stage counts agree` |
| 372 | `e4de8de1` | `Rule` | `Reduction Tree Delay` | `with a 3:2 counter delay of two XOR delays the multiplier delay is one AND + about 2*log_(1.5)(n/2) XOR delays for the tree + the final adder delay; 4:2 compressor trees reduce stage count by roughly one third` |
| 373 | `d7c83141` | `Rule` | `Booth Radix-4 Recoding` | `with the overlapping triple (y_(2i+1), y_(2i), y_(2i-1)) the digit is -2*y_(2i+1) + y_(2i) + y_(2i-1) in {-2,-1,0,1,2}, so a signed n-bit multiplier needs n/2 partial products (machine-checked for all 8-bit signed multipliers: digits reproduce y); an unsigned n-bit multiplier needs n/2 + 1` |
| 374 | `167ec606` | `Rule` | `Booth Digit Table: bits 000` | `0, 001 -> +a, 010 -> +a, 011 -> +2a, 100 -> -2a, 101 -> -a, 110 -> -a, 111 -> 0 (select signals: one = y_(2i) xor y_(2i-1), two = a function of all three bits, neg = y_(2i+1)); negative digits add a correction bit at the partial product LSB` |
| 375 | `6ed09df7` | `Rule` | `Higher-Radix Booth` | `radix-8 recoding halves rows again but needs the hard multiple 3a computed by an adder before the tree; radix-2**k generally needs the odd multiples 3a, 5a, ... precomputed` |
| 376 | `f30d72c8` | `Rule` | `Baugh-Wooley Two's-Complement Multiplier` | `signed a*b mod 2**(2n) equals the unsigned partial product sum with the 2n-2 cross terms a_i b_(n-1) and a_(n-1) b_i (i < n-1) complemented and constants 2**n and 2**(2n-1) added (machine-checked exhaustively n = 5)` |
| 377 | `01fec8f8` | `Rule` | `Sign Extension Trick` | `the sign extension of every partial product is replaced by one inverted sign bit per row plus a constant row (1 in the extension columns), removing the long sign-extension columns in two's-complement array and Booth multipliers` |
| 378 | `df47837c` | `Rule` | `Squarer` | `x**2 = sum_i x_i * 2**(2i) + sum_(i<j) x_i x_j * 2**(i+j+1) needs about n**2/2 partial product bits instead of n**2 because symmetric terms double and x_i * x_i = x_i` |
| 379 | `de54e081` | `Rule` | `Multiply-Accumulate and FMA` | `a fused multiply-add merges the accumulator into the partial-product tree as an extra row, giving a single rounding; the floating-point FMA aligns the addend, uses a leading-zero anticipator and one final rounding` |
| 380 | `ba909a74` | `Rule` | `Truncated and Approximate Multipliers` | `discarding the least significant columns and adding a compensation constant reduces area roughly in proportion to the discarded partial products at an error bounded by the weights of the discarded columns; DRUM and logarithmic multipliers trade error for area (see Fallback part)` |
| 381 | `6e722095` | `Rule` | `Karatsuba and Toom-Cook in Hardware` | `Karatsuba reduces multiplications from 4 to 3 per halving (n**1.585) at the cost of extra additions; hardware break-even is near 32-64 bits; Toom-3 uses 5 multiplications of third-size operands (n**1.465)` |
| 382 | `dea1c293` | `Rule` | `Constant Multiplication` | `multiplication by a fixed constant uses shift-add networks with canonical signed digit (CSD) recoding, at most ceil(n/2) nonzero digits and no two adjacent nonzero digits; multiple-constant multiplication shares subexpressions (Hartley 1996, Dempster-Macleod)` |


#### P07.C02 Simulated Reduction Trees  (leaves 383..390, 8 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Simulated reduction trees for the 4 x 4 unsigned multiplier (product verified, final adder excluded)** | |
| 383 | `b1d5f760` | `Row` | `Wallace (greedy 3:2 and 2:2 per column) 4x4` | `4 full adders, 6 half adders, 2 reduction stages, 4 final-adder columns of height 2` |
| 384 | `2b0b095f` | `Row` | `Dadda 4x4` | `3 full adders, 3 half adders, 2 reduction stages, 6 final-adder columns of height 2` |
| | | | **Simulated reduction trees for the 8 x 8 unsigned multiplier (product verified, final adder excluded)** | |
| 385 | `1ce125f0` | `Row` | `Wallace (greedy 3:2 and 2:2 per column) 8x8` | `36 full adders, 25 half adders, 4 reduction stages, 11 final-adder columns of height 2` |
| 386 | `d27a5cff` | `Row` | `Dadda 8x8` | `35 full adders, 7 half adders, 4 reduction stages, 14 final-adder columns of height 2` |
| | | | **Simulated reduction trees for the 16 x 16 unsigned multiplier (product verified, final adder excluded)** | |
| 387 | `0591a466` | `Row` | `Wallace (greedy 3:2 and 2:2 per column) 16x16` | `196 full adders, 78 half adders, 6 reduction stages, 25 final-adder columns of height 2` |
| 388 | `400ee9ed` | `Row` | `Dadda 16x16` | `195 full adders, 15 half adders, 6 reduction stages, 30 final-adder columns of height 2` |
| | | | **Simulated reduction trees for the 32 x 32 unsigned multiplier (product verified, final adder excluded)** | |
| 389 | `ea876676` | `Row` | `Wallace (greedy 3:2 and 2:2 per column) 32x32` | `900 full adders, 216 half adders, 8 reduction stages, 55 final-adder columns of height 2` |
| 390 | `e5f10189` | `Row` | `Dadda 32x32` | `899 full adders, 31 half adders, 8 reduction stages, 62 final-adder columns of height 2` |


#### P07.C03 Division and Square Root  (leaves 391..398, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 391 | `94af20cd` | `Rule` | `Restoring Division` | `n iterations each subtract the divisor, test the sign and restore if negative; one n-bit carry-propagate subtract per quotient bit gives O(n * t_add) latency` |
| 392 | `bf8dcf5f` | `Rule` | `Non-Restoring Division` | `remainder digit alternates between adding and subtracting the divisor (quotient digits in {-1,+1}), one add/subtract per bit and no restore step, with a final correction and conversion of the {-1,+1} digit string to binary` |
| 393 | `f4cddc87` | `Rule` | `SRT Division` | `quotient digits in a redundant set {-a,...,a} chosen from a few leading bits of the remainder and divisor (Sweeney-Robertson-Tocher); radix 2 with digits {-1,0,1} and a normalised divisor in [1/2, 1) needs a 3-bit remainder estimate; radix 4 with {-2..2} and redundancy rho = 2/3 uses a table indexed by about 7 remainder bits and 4 divisor bits; carry-save remainder avoids carry propagation` |
| 394 | `1f01f50a` | `Rule` | `Pentium FDIV Bug` | `the 1994 Intel Pentium radix-4 SRT divider had five missing entries in its quotient-selection lookup table, causing rare errors in the fourth significant digit; the table must satisfy containment inequalities for every cell` |
| 395 | `c62aa284` | `Rule` | `Newton-Raphson Reciprocal` | `x_(k+1) = x_k * (2 - d*x_k) satisfies 1 - d*x_(k+1) = (1 - d*x_k)**2 (quadratic convergence); with seed x_0 = 48/17 - 32/17 * d on d in [1/2, 1] the relative error is at most 1/17 (2**-4.09) and machine-checked maxima after 1..4 iterations are 2**-8.2, 2**-16.3, 2**-32.7, 2**-65.4, so 3 iterations suffice for single and 4 for double precision before the final correction` |
| 396 | `0623deba` | `Rule` | `Goldschmidt Division` | `multiply numerator and denominator by successive factors F_k = 2 - D_k so that D_k tends to 1 and N_k to the quotient; the two multiplications per step are independent (pipelinable) but rounding errors do not self-correct like Newton` |
| 397 | `2863156c` | `Rule` | `Digit-Recurrence Square Root` | `shares hardware with SRT division, one digit per iteration with residual w_(j+1) = r*w_j - s_(j+1)*(2*S_j + s_(j+1)*r**(-(j+1))); reciprocal square root by Newton y_(k+1) = y_k*(3 - x*y_k**2)/2 converges quadratically` |
| 398 | `ca539bd1` | `Rule` | `CORDIC` | `rotation by pseudo-rotations x' = x - d*y*2**-i, y' = y + d*x*2**-i, z' = z - d*atan(2**-i), d = +1 or -1 by the sign of z; gain K = prod_(i>=0) sqrt(1 + 2**(-2i)) = 1.6467602581 (1/K = 0.6072529350, machine-checked) and after N iterations the angle error is about 2**-(N-1) (measured sine errors 7.6e-3, 3.0e-5, 1.2e-7, 4.6e-10 for N = 8, 16, 24, 32); only shifts and adds are needed` |


#### P07.C04 ALU and Combinational Datapath  (leaves 399..406, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 399 | `db782c64` | `Rule` | `ALU Structure` | `a bit-slice ALU computes add, subtract, and, or, xor, set-less-than and pass operations; the adder dominates delay and operation select adds a multiplexer; flags N, Z, C and V come from the adder (see Adders part)` |
| 400 | `50944dbe` | `Rule` | `74181 ALU` | `the classic 4-bit ALU with mode input M and select inputs S3..S0 computes 16 logic functions (M = 1) and 16 arithmetic functions (M = 0, carry-in selected) with carry-lookahead outputs group generate and group propagate` |
| 401 | `c5bb4102` | `Rule` | `Zero and Sign Detect` | `zero detect of n bits is an n-input NOR tree of n - 1 two-input gates and depth ceil(log2 n); the sign is the top bit; parity flag is an xor tree` |
| 402 | `6954c662` | `Rule` | `Shifter and Rotator` | `barrel shifters (see Barrel Shifter) with n*ceil(log2 n) multiplexers, funnel shifters for double-word shifts, and logical, arithmetic and rotate modes selected by the fill bit` |
| 403 | `37efb502` | `Rule` | `ROM and PLA as Universal Circuits` | `any m-output function of n inputs is a ROM with 2**n words of m bits (decoder plus OR array, area 2**n * m) or a PLA with an AND plane of p product lines and an OR plane (area about (2n + m) * p); both are exponential in n for random functions` |
| 404 | `50d3542d` | `Rule` | `Lookup Table Mapping` | `a k-input LUT realises any function of k variables (2**(2**k) functions) with 2**k configuration bits; an n-input function with n > k needs at most 2**(n-k+1) - 1 k-LUTs by Shannon expansion (2**(n-k) LUTs for the leaves plus a multiplexer tree), the loose upper bound used before decomposition` |
| 405 | `757d3636` | `Rule` | `Datapath Bit-Slicing and Regularity` | `wide datapaths replicate one cell per bit; regular structures (array multipliers, Brent-Kung trees) trade logic depth for wiring regularity and are preferred when routing dominates delay` |
| 406 | `1cc47d08` | `Rule` | `Pipeline Registers in Datapaths` | `inserting registers after reduction stages cuts the clock period to about one stage delay plus register overhead at the cost of latency; multiplier pipelines usually register after the Booth encoder, after the tree and after the final adder` |


### Part P08 — SEQUENTIAL LOGIC: LATCHES, FLIP-FLOPS, COUNTERS, STATE MACHINES AND TIMING  (leaves 407..458)


#### P08.C01 Latches and Flip-Flops  (leaves 407..419, 13 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Characteristic equations (machine-checked over all inputs)** | |
| 407 | `673c1836` | `Row` | `SR latch/flip-flop` | `Q+ = S + R'*Q with the constraint S*R = 0 (S = R = 1 forbidden); NOR latch holds on 00, sets on 10, resets on 01` |
| 408 | `c1e8770c` | `Row` | `NAND SR latch (active-low inputs)` | `Q+ = S' + R*Q in terms of the asserted-low inputs; both inputs low is forbidden and both high holds` |
| 409 | `43940867` | `Row` | `D latch (level-sensitive)` | `Q+ = D while the enable is high and Q holds while low (transparent latch); two opposite-phase latches form a master-slave edge-triggered D flip-flop` |
| 410 | `3a239972` | `Row` | `D flip-flop` | `Q+ = D at the active clock edge` |
| 411 | `9188c382` | `Row` | `T flip-flop` | `Q+ = T xor Q (toggles when T = 1)` |
| 412 | `628cc869` | `Row` | `JK flip-flop` | `Q+ = J*Q' + K'*Q (J = K = 1 toggles, J = K = 0 holds, no forbidden input)` |
| | | | **Excitation (what the input must be for a desired transition Q -> Q+)** | |
| 413 | `c10bf213` | `Row` | `D` | `D = Q+` |
| 414 | `d10c0b43` | `Row` | `T` | `T = Q xor Q+` |
| 415 | `45f11f62` | `Row` | `JK` | `(0,0): J = 0, K = x; (0,1): J = 1, K = x; (1,0): J = x, K = 1; (1,1): J = x, K = 0` |
| 416 | `65029950` | `Row` | `SR` | `(0,0): S = 0, R = x; (0,1): S = 1, R = 0; (1,0): S = 0, R = 1; (1,1): S = x, R = 0` |
| | | | **Conversions (machine-checked)** | |
| 417 | `01a5af86` | `Row` | `JK from D` | `J = D, K = D' gives Q+ = D; JK from T: J = K = T gives Q+ = Q xor T` |
| 418 | `aed2982f` | `Row` | `SR from JK` | `S = J*Q', R = K*Q (never both 1) gives Q+ = J*Q' + K'*Q` |
| 419 | `7d5eb2dc` | `Row` | `D from JK` | `D = J*Q' + K'*Q is the JK next-state function fed to a D flip-flop` |


#### P08.C02 Flip-Flop Timing and Metastability  (leaves 420..431, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 420 | `ede69704` | `Rule` | `Setup and Hold Times` | `data must be stable t_su before and t_h after the active clock edge; a violation can drive the flip-flop metastable (output between logic levels for an unbounded but exponentially distributed time)` |
| 421 | `3cdc0504` | `Rule` | `Clock-to-Output Delay` | `t_cq (minimum and maximum) is the delay from clock edge to a stable Q; the register-to-register path timing uses t_cq,max for setup and t_cq,min for hold` |
| 422 | `e61f407d` | `Rule` | `Maximum Clock Frequency` | `T >= t_cq,max + t_logic,max + t_su + t_skew (setup constraint on every register-to-register path), so f_max = 1/T_min; reducing logic depth by pipelining shortens T at the cost of latency` |
| 423 | `e4307c4f` | `Rule` | `Hold Constraint` | `t_cq,min + t_logic,min >= t_h + t_skew; hold violations are independent of frequency and are fixed by delay insertion` |
| 424 | `53c2cece` | `Rule` | `Clock Skew and Jitter` | `positive skew (capture clock later than launch) helps setup and hurts hold on that path; jitter and uncertainty are subtracted from the available period` |
| 425 | `4512ff4a` | `Rule` | `Metastability MTBF` | `MTBF = exp(t_r/tau) / (T_w * f_clk * f_data) with resolution time t_r, device time constant tau, vulnerability window T_w and event rates; each added synchroniser stage multiplies MTBF by exp(T/tau)` |
| 426 | `ebb3a002` | `Rule` | `Two-Flop Synchroniser` | `a single-bit asynchronous input is sampled by two cascaded flip-flops in the destination domain; multi-bit buses require Gray coding, handshakes or asynchronous FIFOs because skew breaks binary encoding` |
| 427 | `5cc52649` | `Rule` | `Asynchronous FIFO Pointers` | `read and write pointers are kept in Gray code (one bit changes per increment, machine-checked adjacency for n <= 11) so a pointer sampled mid-transition is off by at most one; FIFO depth is a power of two for the wraparound to preserve the property` |
| 428 | `800dfaf9` | `Rule` | `Reset Strategies` | `synchronous reset adds a gate to the D path, asynchronous reset needs recovery and removal times; reset deassertion is synchronised to the clock to avoid metastability across the register file` |
| 429 | `6a250f14` | `Rule` | `Clock Gating and Latch Time Borrowing` | `an enable latch plus AND gate suppresses clock pulses without glitches; two-phase latch designs let a slow stage borrow time from its neighbour as long as the loop total fits the cycle` |
| 430 | `49845efa` | `Rule` | `Retiming` | `moving registers across combinational nodes preserves input-output behaviour when the number of registers on every cycle is unchanged; minimum period retiming is solved in polynomial time (Leiserson-Saxe 1983, O(V*E*log V) with the W and D matrices)` |
| 431 | `a464b993` | `Rule` | `Static Timing Analysis` | `arrival times propagate through the gate DAG in linear time (longest and shortest paths); slack = required - arrival; false paths and multi-cycle paths are declared by constraints` |


#### P08.C03 Counters, Shift Registers and LFSRs  (leaves 432..448, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 432 | `af588359` | `Rule` | `Ripple Counter` | `n toggle flip-flops each clocked by the previous output give a modulus 2**n counter in n flip-flops with total delay n*t_cq before the top bit settles; output decode glitches during ripple` |
| 433 | `156b6041` | `Rule` | `Synchronous Binary Counter` | `all flip-flops share one clock and bit i toggles when all lower bits are 1; the incrementer needs n - 1 XOR, n - 2 AND and one NOT in a chain (machine-checked gate counts 1 NOT + 3 XOR + 2 AND for n = 4 and 1 + 15 + 14 for n = 16), depth n - 1 for the AND chain or O(log n) with a prefix tree` |
| 434 | `faf45fa4` | `Rule` | `Counter Modulus` | `a counter with N states needs ceil(log2 N) flip-flops; modulo-N counting by synchronous reset or load on the terminal count N - 1; decade (BCD) counters reset on 9` |
| 435 | `5b45bd96` | `Rule` | `Switching Activity of Counters` | `over one full period an n-bit binary counter has 2**(n+1) - 2 bit toggles in 2**n steps, i.e. 2 - 2**(1-n) toggles per clock on average (1.875 for n = 4), a reflected Gray counter exactly 1 per clock, a Johnson counter 1 and a ring counter 2` |
| 436 | `96e10e4d` | `Rule` | `Ring Counter` | `an n-bit one-hot circulating shift register has exactly n states (machine-checked period 2..8 for n = 2..8) and needs no decoding but only n of the 2**n states are used` |
| 437 | `0482577c` | `Rule` | `Johnson Counter` | `the twisted ring counter (inverted feedback) cycles through 2n states (machine-checked 4, 6, ..., 16 for n = 2..8); each state decodes with one two-input AND, and only one bit changes per clock` |
| 438 | `071ff00a` | `Rule` | `Gray Counter` | `the reflected-binary count g = b xor (b >> 1) changes one bit per step including the wrap (machine-checked for n <= 11); it needs a binary counter plus xor layer or a dedicated toggle-bit logic` |
| 439 | `cc4a5abb` | `Rule` | `Shift Register Types` | `serial-in serial-out, serial-in parallel-out, parallel-in serial-out and universal (load, shift left, shift right, hold) built from D flip-flops and 4-way multiplexers; an n-stage register delays the input by n cycles` |
| 440 | `1f7beceb` | `Rule` | `LFSR Definition` | `a linear feedback shift register of degree n shifts a word and feeds back the XOR of tapped bits; with connection polynomial p(x) of degree n over GF(2) the sequence period divides 2**n - 1 and the nonzero-state period equals the order of x modulo p` |
| 441 | `42d1b2fa` | `Rule` | `Maximal-Length LFSR` | `the period is exactly 2**n - 1 iff p is primitive; the number of primitive polynomials of degree n is phi(2**n - 1)/n (machine-checked 1, 2, 2, 6, 6, 18, 16, 48, 60, 176, 144, 630, 756 for n = 2..14 by exhaustive primitivity tests)` |
| 442 | `a70c5f58` | `Rule` | `Primitive Trinomials` | `x**n + x**k + 1 with a single XOR exists for n = 2, 3, 4, 5, 6, 7, 9, 10, 11, 15, 17, 18, 20, 21, 22, 23, 25, 28, 29, 31, 33, 35, 36, 39 (machine-checked n <= 40; none for n = 8, 12, 13, 14, 16, 19, 24, 26, 27, 30, 32, 34, 37, 38, 40)` |
| 443 | `85e4c59b` | `Rule` | `PRBS Polynomials` | `the standard test sequences use primitive trinomials PRBS7 x**7 + x**6 + 1, PRBS9 x**9 + x**5 + 1, PRBS11 x**11 + x**9 + 1, PRBS15 x**15 + x**14 + 1, PRBS23 x**23 + x**18 + 1 and PRBS31 x**31 + x**28 + 1 (all verified primitive); period 2**n - 1` |
| 444 | `d7f9a540` | `Rule` | `LFSR Tap Examples` | `Fibonacci LFSRs with taps (3,2), (4,3), (5,3), (7,6), (8,6,5,4) and (16,15,13,4) have periods 7, 15, 31, 127, 255, 65535 (machine-checked by simulation)` |
| 445 | `29c74430` | `Rule` | `Galois versus Fibonacci Form` | `the Galois (internal-XOR) form has at most one XOR gate in any path, giving a shorter critical path, and generates the same sequence up to a state reindexing for the same polynomial` |
| 446 | `cd98240a` | `Rule` | `All-Zero Lockup and de Bruijn Extension` | `an XOR-feedback LFSR locks at the all-zero state; adding a NOR of the other n - 1 bits into the feedback XOR extends the cycle to the full 2**n states (de Bruijn sequence of order n, there are 2**(2**(n-1) - n) such sequences)` |
| 447 | `390446d8` | `Rule` | `Nonlinear Feedback Shift Registers` | `feedback functions with nonlinear terms (Grain, Trivium, Bivium) give sequences with high linear complexity; period analysis in the pseudorandomness part of M11` |
| 448 | `48cee244` | `Rule` | `Cyclic Redundancy Check as LFSR` | `CRC is polynomial division over GF(2) carried out by an LFSR (see Error Detection part)` |


#### P08.C04 State Machines  (leaves 449..458, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 449 | `05943570` | `Rule` | `Moore and Mealy Machines` | `a Moore machine's output depends on the state only, a Mealy machine's on state and input; the Mealy machine often needs fewer states but its outputs can glitch with input changes and must be registered for clean timing` |
| 450 | `31593f28` | `Rule` | `State Table and Diagram` | `the next-state function delta and output function lambda in tabular form; minimal logic is obtained from K-maps or minimisation of the encoded tables` |
| 451 | `ca80d70c` | `Rule` | `Mealy-Moore Conversion` | `every Mealy machine with s states and r distinct outputs has an equivalent Moore machine with at most s*r states, and every Moore machine is a Mealy machine with the same states` |
| 452 | `b42d8569` | `Rule` | `State Minimisation` | `completely specified machines are minimised in O(s log s) by partition refinement (Hopcroft 1971, equivalence classes by Myhill-Nerode, see M07), incompletely specified machines require the NP-hard compatible-set covering problem (Pfleeger 1973) and a closed cover` |
| 453 | `0acbb0e3` | `Rule` | `State Assignment Counts` | `there are (2**k)! / (2**k - s)! injective assignments of s states to k-bit codes; for s = 2**k bijections form orbits of size k! * 2**k under variable permutation and complementing, giving 3 distinct assignments for 4 states in 2 bits and 840 for 8 states in 3 bits (machine-computed)` |
| 454 | `0c7dc89c` | `Rule` | `State Encodings` | `binary minimises flip-flops, Gray encodings reduce switching, one-hot uses s flip-flops with one hot bit and shallow next-state logic (fast, FPGA-friendly), Johnson and output-coded encodings are special cases; the assignment problem is NP-hard (heuristics NOVA, JEDI, MUSTANG in Fallback part)` |
| 455 | `1f0e50e7` | `Rule` | `Sequence Detectors` | `a Mealy detector for an overlapping binary pattern of length L needs L states, a Moore detector L + 1 (KMP failure-link automaton; strings ending in the pattern have a minimal DFA of L + 1 states)` |
| 456 | `e7b675a6` | `Rule` | `Synchronous Design Rule` | `all state changes occur at clock edges and combinational feedback is forbidden; asynchronous (fundamental-mode) machines require race-free state assignment and are analysed with flow tables` |
| 457 | `321c9f41` | `Rule` | `Flow Tables and Races` | `in an asynchronous machine two state variables changing simultaneously cause a race (critical if the final state depends on the order, noncritical otherwise); race-free assignments add unused states or use one-hot / Gray-adjacent transitions (Huffman, Tracey)` |
| 458 | `c42043f0` | `Rule` | `Essential Hazards` | `a hazard in asynchronous sequential logic where an input change races its own delayed copies through the next-state logic; it cannot be removed by logic redundancy, only by delay constraints` |


### Part P09 — NUMBER REPRESENTATIONS: INTEGERS, FIXED POINT, GRAY, BCD AND FLOATING POINT  (leaves 459..536)


#### P09.C01 Integer Representations  (leaves 459..470, 12 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **n-bit signed and unsigned encodings** | |
| 459 | `0c547726` | `Row` | `unsigned` | `values 0..2**n - 1, arithmetic modulo 2**n` |
| 460 | `4d6736a7` | `Row` | `sign-magnitude` | `values -(2**(n-1) - 1)..2**(n-1) - 1 with two zeros (+0 and -0); addition needs sign comparison` |
| 461 | `a0e453b9` | `Row` | `one's complement` | `values -(2**(n-1) - 1)..2**(n-1) - 1 with two zeros; negate by bit inversion, addition with end-around carry` |
| 462 | `2f33593f` | `Row` | `two's complement` | `values -2**(n-1)..2**(n-1) - 1 with one zero and an asymmetric range; negate = invert + 1; arithmetic modulo 2**n is the same circuit as unsigned` |
| 463 | `4fac86a7` | `Row` | `offset binary (excess-2**(n-1))` | `value v stored as v + 2**(n-1), used in ADC codes and (with the related bias 2**(w-1) - 1) for IEEE exponents; order preserving as unsigned` |
| 464 | `7712f784` | `Row` | `negabinary (base -2)` | `n bits represent -2*(2**n - 1)/3 .. (2**n - 1)/3 for even n and -(2**n - 2)/3 .. (2**(n+1) - 1)/3 for odd n (machine-checked n <= 8; n = 4 gives -10..5), every integer has a unique representation, no sign bit` |
| | | | **Two's-complement facts (machine-checked n = 6)** | |
| 465 | `757cbb5b` | `Row` | `negate` | `-x = ~x + 1 = ~(x - 1); negating the minimum -2**(n-1) returns itself (overflow)` |
| 466 | `3209d4e9` | `Row` | `sign extension` | `replicating the sign bit preserves the value; truncation preserves it iff the discarded bits equal the new sign bit` |
| 467 | `ddcdb81e` | `Row` | `overflow of addition` | `occurs iff both operands have the same sign and the result the opposite, equivalently carry into the sign bit differs from carry out` |
| 468 | `953838d3` | `Row` | `arithmetic right shift` | `x >> k equals floor(x / 2**k) (machine-checked, -7 >> 1 = -4) while C-style division truncates toward zero (-7 / 2 = -3)` |
| 469 | `5d6194f3` | `Row` | `multiplication` | `the low n bits of the product are the same for signed and unsigned operands; the upper half differs, which is why signed and unsigned multiply-high instructions exist` |
| 470 | `acf66e44` | `Row` | `comparison` | `signed a < b iff N xor V after a - b, unsigned a < b iff no carry out of a + ~b + 1` |


#### P09.C02 Fixed-Point and Quantisation  (leaves 471..478, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 471 | `ffd69bcb` | `Rule` | `Fixed-Point Qm.n Format` | `m integer and n fractional bits (plus sign) represent multiples of 2**-n in [-2**m, 2**m - 2**-n]; addition is exact when no overflow, a product of Qm1.n1 and Qm2.n2 is exact in Q(m1+m2).(n1+n2) and is rounded or truncated to the working format` |
| 472 | `0925e12a` | `Rule` | `Quantisation Error Model` | `rounding to a grid of spacing Delta gives error uniform in [-Delta/2, Delta/2] with variance Delta**2/12 (measured 0.0765, 0.0825, 0.0865 against 1/12 = 0.0833 for 8, 12, 16-bit sine quantisation at integer grid); truncation has bias -Delta/2` |
| 473 | `d9956b0c` | `Rule` | `SQNR of Uniform Quantisation` | `a full-scale sine quantised to B bits has SQNR 6.02*B + 1.76 dB (machine-measured 50.2, 74.0, 97.9 dB for B = 8, 12, 16 against 49.9, 74.0, 98.1)` |
| 474 | `9cba865e` | `Rule` | `Rounding Modes for Fixed Point` | `truncation (floor), round half up, round half away from zero, round half to even (unbiased), stochastic rounding (unbiased in expectation); round-half-to-even avoids drift in long accumulations` |
| 475 | `969cc3e2` | `Rule` | `Saturation versus Wraparound` | `wrapping two's-complement overflow turns a large positive into a large negative; saturating arithmetic clamps at the extremes and is required in many DSP and image kernels` |
| 476 | `f8afb63e` | `Rule` | `Block Floating Point` | `a block of fixed-point values shares one exponent chosen from the maximum magnitude (used in FFT and neural accelerators); small values in a block lose relative precision because only the mantissa width B bits is available per element` |
| 477 | `35b739ac` | `Rule` | `Logarithmic Number System` | `a value is stored as sign and fixed-point log2 magnitude so multiplication is addition; addition needs a table-based function log2(1 + 2**d) (Gaussian logarithm) and costs more than float addition` |
| 478 | `1d00d656` | `Rule` | `Residue Number System` | `integers modulo a set of pairwise coprime moduli m_1..m_k represent values in [0, M) with M the product; addition and multiplication are carry-free per channel and reconstruction uses the Chinese remainder theorem (number-theory catalog); sign detection, comparison and division are hard` |


#### P09.C03 BCD and Decimal Codes  (leaves 479..490, 12 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Four-bit decimal codes** | |
| 479 | `ec1657f1` | `Row` | `8421 BCD` | `digit d stored as its binary value 0000..1001, six of sixteen patterns unused; adder needs +6 correction` |
| 480 | `dd8597c2` | `Row` | `excess-3` | `digit d stored as d + 3 (0011..1100), self-complementing: 9's complement is bitwise inversion (machine-checked)` |
| 481 | `84e221c5` | `Row` | `2421 (Aiken)` | `weights 2,4,2,1 with digits 0-4 as 0000..0100 and 5-9 as 1011..1111, self-complementing (machine-checked)` |
| 482 | `69e79311` | `Row` | `5421` | `weights 5,4,2,1, an alternative weighted code that is not self-complementing` |
| 483 | `0b34debc` | `Row` | `2-out-of-5` | `ten codewords with exactly two ones among five bits (C(5,2) = 10), detects any single-bit error` |
| 484 | `30005e6d` | `Row` | `biquinary` | `two-bit-pair-plus-five-bit one-hot code, error checking by one-hot constraints (7 bits per digit)` |
| 485 | `6f0752a1` | `Row` | `Gray BCD (Glixon)` | `consecutive digits differ in one bit including 9 to 0 for rotary decimal encoders` |
| | | | **Packing and conversion** | |
| 486 | `9ec3e7de` | `Row` | `packed BCD` | `two digits per byte; 4 bits per digit encode 10 values, overhead 4/log2(10) = 1.204 against pure binary (20 percent)` |
| 487 | `75a8d4a1` | `Row` | `densely packed decimal (DPD)` | `three digits in 10 bits using 1000 of the 1024 patterns, overhead 10/(3*log2 10) = 1.0034 (0.34 percent); used by IEEE 754 decimal formats` |
| 488 | `8ff373a9` | `Row` | `double dabble (shift-and-add-3)` | `binary to BCD by repeatedly adding 3 to every BCD digit >= 5 before each left shift of the binary word (machine-checked 16-bit); reverse is shift-and-subtract-3` |
| 489 | `a5133926` | `Row` | `BCD correction adder` | `add digit pairs in binary, add 6 when the sum exceeds 9 or the carry is set, carry K = C4 + S3*(S2 + S1) (machine-checked for all digit pairs)` |
| 490 | `72c80210` | `Row` | `9's and 10's complement` | `decimal subtraction by adding the 10's complement (9's complement + 1) with end-around carry in 9's complement form; excess-3 gives the 9's complement by inversion` |


#### P09.C04 Gray Code  (leaves 491..498, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 491 | `7223eefc` | `Rule` | `Reflected Binary Gray Code` | `g = b xor (b >> 1) and the inverse b = prefix xor of g (b_i = g_i xor b_(i+1)); consecutive values differ in one bit, cyclically (machine-checked for n <= 11)` |
| 492 | `11614986` | `Rule` | `Recursive Construction` | `R_1 = 0, 1 and R_(n+1) = 0R_n followed by 1 R_n reversed; the 2**n codewords form a Hamiltonian cycle on the n-cube` |
| 493 | `5c709ecb` | `Rule` | `Transition Sequence` | `step k (1 <= k < 2**n) flips bit v_2(k) (the ruler function), so bit j changes 2**(n-1-j) times in the open sequence; the cyclic wrap flips the top bit once more (machine-checked n <= 11)` |
| 494 | `b1e59fc2` | `Rule` | `Gray Code Counting` | `the number of Hamiltonian cycles of the n-cube is 1, 6, 1344, 906545760 for n = 2..5 (undirected; n <= 4 machine-checked as 2, 12, 2688 directed cycles from vertex 0)` |
| 495 | `3bb0f00c` | `Rule` | `Gray Code Increment` | `the next Gray word flips bit 0 if the parity of the word is even, otherwise flips the bit left of the least significant set bit; so a Gray counter needs only parity and priority logic` |
| 496 | `922ecd8f` | `Rule` | `Balanced and Single-Track Gray Codes` | `balanced codes equalise the transition counts of the bits (for every n there is a cyclic Gray code whose counts differ by at most 2, Bhat-Savage 1996); single-track codes use one track pattern shifted along the circle (rotary encoders)` |
| 497 | `21689685` | `Rule` | `Non-Binary Gray Codes` | `reflected n-ary Gray codes change one digit by +1 or -1 per step (modular variants wrap); used in multiple-valued logic and flash-memory level coding` |
| 498 | `eae94e83` | `Rule` | `Gray Code in Karnaugh Maps and Hazard Avoidance` | `row and column labels follow the Gray code so adjacency equals Hamming distance one; counters crossing clock domains use Gray encoding to make sampling errors off by one` |


#### P09.C05 IEEE 754 Binary Formats  (leaves 499..518, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 499 | `0e4c84c6` | `Rule` | `Binary Floating-Point Value` | `a finite number is (-1)**s * 2**e * (b_0 . f) with precision p digits; normal numbers have biased exponent 1..2**w - 2 and hidden bit 1 so value (-1)**s * 2**(E - bias) * (1 + F/2**(p-1)); subnormals have E = 0 and value (-1)**s * 2**(1 - bias) * (F/2**(p-1))` |
| 500 | `f71c071a` | `Rule` | `Special Encodings` | `E = 0 and F = 0 are signed zeros; E all ones and F = 0 are signed infinities; E all ones and F != 0 are NaNs with the top fraction bit distinguishing quiet NaN (set) from signaling NaN (clear) and the rest a payload` |
| 501 | `70fea60a` | `Rule` | `Parameters from Field Widths` | `bias = 2**(w-1) - 1, emax = bias, emin = 1 - bias, max finite (2 - 2**(1-p)) * 2**emax, min normal 2**emin, min subnormal 2**(emin - p + 1), epsilon 2**(1-p), unit roundoff u = 2**-p for round to nearest` |
| 502 | `5cb265cc` | `Rule` | `Decoding Verified` | `struct-level decode matches float32 and float64 hardware values (1.0 = 0x3F800000 and 0x3FF0000000000000, 0.1 = 0x3DCCCCCD and 0x3FB999999999999A, max float32 3.4028235e38 = 0x7F7FFFFF, min subnormal float32 1.4e-45 = 0x00000001, float64 5e-324 = 0x1, half 65504 = 0x7BFF and 2**-24 = 0x0001)` |
| 503 | `ffe88404` | `Rule` | `Encoding Counts` | `binary32 has 2**32 patterns of which 16777214 are NaNs, 2 infinities and 4278190079 distinct finite values (4261412864 normal encodings and 16777214 nonzero subnormal encodings); binary64 has 9007199254740990 NaN patterns and 18437736874454810623 distinct finite values; binary16 has 2046 NaN patterns and 63487 distinct finite values (machine-computed)` |
| 504 | `d250877a` | `Rule` | `Spacing and Ulp` | `in [2**e, 2**(e+1)) the spacing is 2**(e-p+1) and there are 2**(p-1) floats; ulp(1.0) = 2.22e-16 for double and 2**-23 for single; doubling the value doubles the spacing (machine-checked)` |
| 505 | `8e344a2a` | `Rule` | `Rounding Modes: roundTiesToEven (default), roundTiesToAway, roundTowardPositive, roundTowardNegative and roundTowardZero; ties-to-even gives 2**53 + 1` | `2**53 and 2**53 + 3 -> 2**53 + 4 in double (machine-checked)` |
| 506 | `9b4c049c` | `Rule` | `Correct Rounding Requirement` | `addition, subtraction, multiplication, division, square root, fused multiply-add and conversions must return the exactly rounded result of the infinitely precise value (IEEE 754-2008, FMA added); elementary functions such as exp, log, sin are recommended but not required to be correctly rounded` |
| 507 | `21b1bdd7` | `Rule` | `Rounding Error Bound` | `for round to nearest \|fl(x) - x\| <= u*\|x\| for normal x with u = 2**-p, so the standard model fl(a op b) = (a op b)(1 + delta), \|delta\| <= u (machine-measured max relative product error 1.107e-16 below u = 1.110e-16)` |
| 508 | `d478ec3c` | `Rule` | `Sterbenz Lemma` | `if y/2 <= x <= 2y in a binary format with subnormals then x - y is computed exactly (no violation in 100000 random double cases); the basis of cancellation-free error-free transformations` |
| 509 | `9974fbc8` | `Rule` | `0.1 in Binary` | `0.1 is stored as 3602879701896397 / 2**55 in double and 13421773 / 2**27 in single, so 0.1 + 0.2 = 0x3FD3333333333334 differs from 0.3 = 0x3FD3333333333333 (the sum is 0.30000000000000004)` |
| 510 | `3ee084e2` | `Rule` | `Round-Trip Decimal Digits` | `a binary format of precision p needs ceil(1 + p*log10(2)) decimal digits to identify every value (5 half, 9 single, 17 double, 21 x87, 36 quad) and preserves floor((p-1)*log10(2)) digits from decimal to binary and back (3, 6, 15, 18, 33)` |
| 511 | `bcc258ae` | `Rule` | `Shortest Round-Trip Printing` | `the shortest decimal that parses back to the same binary value is produced by Steele-White/Dragon4, Grisu with fallback, Ryu (Adams 2018, exact fixed tables, no big numbers) or Schubfach; all are exact up to the choice of tie handling` |
| 512 | `f3e1483f` | `Rule` | `Exceptions` | `invalid operation (0/0, inf - inf, sqrt of negative, signaling NaN) returns a quiet NaN; division by zero returns signed infinity; overflow returns infinity or the largest finite per rounding mode; underflow when a tiny inexact result arises; inexact whenever the rounded result differs; flags are sticky` |
| 513 | `80ff0aa4` | `Rule` | `Underflow Detection` | `tininess may be detected before rounding or after rounding; gradual underflow (subnormals) guarantees x - y = 0 iff x = y` |
| 514 | `43e7896f` | `Rule` | `Comparison and Total Order` | `comparisons with NaN are unordered (all of <, =, > false, != true); the totalOrder predicate orders -NaN < -inf < ... < -0 < +0 < ... < +inf < +NaN and is implemented by flipping all bits of negative encodings and the sign bit of positive ones (machine-checked on 5000 doubles)` |
| 515 | `4b1179b5` | `Rule` | `Signed Zero and Branch Cuts` | `+0 and -0 compare equal but 1/+0 = +inf and 1/-0 = -inf; atan2, sqrt and complex branch cuts depend on the sign of zero (Kahan)` |
| 516 | `6ac6434b` | `Rule` | `Fused Multiply-Add Properties` | `fma(a,b,c) = round(a*b + c) with one rounding; it gives exact product error a*b - round(a*b) = fma(a, b, -round(a*b)) (used in error-free transformations and correctly rounded division/sqrt iterations)` |
| 517 | `75de6ed1` | `Rule` | `Nearly Exact Operations` | `scaling by a power of two (scaleB) is exact barring overflow and underflow; nextUp and nextDown step one ulp; remainder is exact; logB extracts the exponent; classification predicates isNormal, isSubnormal, isFinite, isNaN, isInfinite` |
| 518 | `92553764` | `Rule` | `Conversion Facts` | `integers up to 2**p convert exactly to a p-bit significand format (2**24 to float, 2**53 to double); float to integer conversion truncates or rounds per mode and overflows to implementation-defined results in many languages` |


#### P09.C06 IEEE 754 Format Table  (leaves 519..536, 18 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Binary interchange and common formats (machine-computed from the field widths)** | |
| 519 | `8ed6a4bb` | `Row` | `binary16 (half)` | `sign 1, exponent 5, stored significand 10, precision p = 11, bias 15, emin -14, emax 15, max finite 6.5504e+4, min normal 6.1035e-5, min subnormal 5.9605e-8, epsilon 2**(1-p) = 9.7656e-4, decimal digits preserved 3, round-trip 5` |
| 520 | `6d98a37e` | `Row` | `bfloat16` | `sign 1, exponent 8, stored significand 7, precision p = 8, bias 127, emin -126, emax 127, max finite 3.3895e+38, min normal 1.1755e-38, min subnormal 9.1835e-41, epsilon 2**(1-p) = 7.8125e-3, decimal digits preserved 2, round-trip 4` |
| 521 | `efcc30ea` | `Row` | `binary32 (single)` | `sign 1, exponent 8, stored significand 23, precision p = 24, bias 127, emin -126, emax 127, max finite 3.4028e+38, min normal 1.1755e-38, min subnormal 1.4013e-45, epsilon 2**(1-p) = 1.1921e-7, decimal digits preserved 6, round-trip 9` |
| 522 | `711c9c9f` | `Row` | `TF32 (19-bit compute format)` | `sign 1, exponent 8, stored significand 10, precision p = 11, bias 127, emin -126, emax 127, max finite 3.4012e+38, min normal 1.1755e-38, min subnormal 1.1479e-41, epsilon 2**(1-p) = 9.7656e-4, decimal digits preserved 3, round-trip 5` |
| 523 | `373c36b2` | `Row` | `binary64 (double)` | `sign 1, exponent 11, stored significand 52, precision p = 53, bias 1023, emin -1022, emax 1023, max finite 1.7977e+308, min normal 2.2251e-308, min subnormal 4.9407e-324, epsilon 2**(1-p) = 2.2204e-16, decimal digits preserved 15, round-trip 17` |
| 524 | `92d533db` | `Row` | `x87 extended (80-bit, explicit integer bit)` | `sign 1, exponent 15, stored significand 64, precision p = 64, bias 16383, emin -16382, emax 16383, max finite 1.1897e+4932, min normal 3.3621e-4932, min subnormal 3.6452e-4951, epsilon 2**(1-p) = 1.0842e-19, decimal digits preserved 18, round-trip 21 (the leading integer bit is stored explicitly; total width 80)` |
| 525 | `00cef0a3` | `Row` | `binary128 (quad)` | `sign 1, exponent 15, stored significand 112, precision p = 113, bias 16383, emin -16382, emax 16383, max finite 1.1897e+4932, min normal 3.3621e-4932, min subnormal 6.4752e-4966, epsilon 2**(1-p) = 1.9259e-34, decimal digits preserved 33, round-trip 36` |
| 526 | `f6373cc0` | `Row` | `binary256 (octuple)` | `sign 1, exponent 19, stored significand 236, precision p = 237, bias 262143, emin -262142, emax 262143, max finite 1.6113e+78913, min normal 2.4824e-78913, min subnormal 2.2480e-78984, epsilon 2**(1-p) = 9.0557e-72, decimal digits preserved 71, round-trip 73` |
| | | | **Minifloat and decimal formats** | |
| 527 | `8c3e3afb` | `Row` | `FP8 E4M3 (OCP/NVIDIA)` | `sign 1, exponent 4, mantissa 3, bias 7, no infinities and a single NaN pattern per sign (S.1111.111), max finite 448, min subnormal 2**-9 = 0.001953125 (machine-decoded over all 256 codes, 2 NaN encodings)` |
| 528 | `c25c5c28` | `Row` | `FP8 E5M2` | `sign 1, exponent 5, mantissa 2, bias 15, IEEE-style infinities and NaNs, max finite 57344, min subnormal 2**-16 = 1.52587890625e-5 (machine-decoded, 6 NaN and 2 infinity encodings)` |
| 529 | `9526cbe8` | `Row` | `FP4 E2M1` | `magnitudes 0, 0.5, 1, 1.5, 2, 3, 4, 6 (machine-decoded), sign bit doubles the set, no infinities or NaNs` |
| 530 | `2594e8c0` | `Row` | `microscaling (MX) formats` | `a block of 32 elements of FP8, FP6 or FP4 shares one 8-bit power-of-two scale (E8M0) in the OCP microscaling specification` |
| 531 | `b4ee790d` | `Row` | `decimal32` | `decimal digits p = 7, emax 96, emin -95, bias 101, max 9.999999e96 (BID or DPD encoding)` |
| 532 | `30e2704e` | `Row` | `decimal64` | `p = 16, emax 384, emin -383, bias 398, max 9.999999999999999e384` |
| 533 | `332fb3b5` | `Row` | `decimal128` | `p = 34, emax 6144, emin -6143, bias 6176, max 9.99...9e6144 (34 nines)` |
| 534 | `da7aed6e` | `Row` | `decimal cohorts` | `decimal formats are not normalised: 1.0 and 1.00 are distinct encodings of the same value (a cohort); quantize and sameQuantum operations manage exponents` |
| 535 | `f70cf175` | `Row` | `posit (Gustafson 2017)` | `tapered precision with regime, exponent and fraction fields, one zero, one NaR (not a real), no infinities or subnormals; definition-level only, not part of IEEE 754` |
| 536 | `2423a252` | `Row` | `double-double` | `an unevaluated sum of two doubles gives about 106 bits (p about 106 significand bits, 31-32 decimal digits) with the exponent range of double, built from TwoSum and TwoProduct (see Fallback part)` |


### Part P10 — ERROR DETECTION AND CORRECTION CIRCUITS  (leaves 537..576)


#### P10.C01 Parity, Hamming and SECDED Circuits  (leaves 537..555, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 537 | `f6450edf` | `Rule` | `Parity Bit` | `even (odd) parity appends the xor (xnor) of the data bits so the total number of ones is even (odd); it detects every odd number of bit errors and no even number; the generator is an xor tree of n - 1 XOR2 gates with depth ceil(log2 n)` |
| 538 | `03b6806c` | `Rule` | `Two-Dimensional Parity` | `parity over rows and columns of a bit matrix detects all 1, 2 and 3 bit errors and corrects any single error (the row and column parities that fail locate the bit)` |
| 539 | `d533d628` | `Rule` | `Hamming Single-Error-Correcting Bound` | `k data bits need r check bits with 2**r >= k + r + 1 (machine-computed r = 2, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9 for k = 1, 4, 8, 11, 16, 26, 32, 57, 64, 120, 128, 247, 256); equality gives the perfect Hamming codes (2**r - 1, 2**r - 1 - r)` |
| 540 | `5ef5fc09` | `Rule` | `SECDED Check Bits` | `single-error-correcting double-error-detecting (extended Hamming) codes need r + 1 checks, giving (72,64) with 8, (39,32) with 7, (22,16) with 6 and (13,8) with 5 check bits (from the r column above)` |
| 541 | `939ae449` | `Rule` | `Hamming (7,4) Code` | `parity bits at positions 1, 2, 4 cover the positions whose binary index contains that bit; the three-bit syndrome equals the position of a single error (machine-checked: all 16 codewords, all 7 single errors corrected); minimum distance 3, weight distribution 1, 0, 0, 7, 7, 0, 0, 1 (machine-computed)` |
| 542 | `6ba31d23` | `Rule` | `Extended Hamming (8,4) Code` | `adding an overall parity bit gives minimum distance 4 and weight distribution 1 at 0, 14 at 4, 1 at 8 (machine-computed); a nonzero syndrome with overall parity 0 signals an uncorrectable double error` |
| 543 | `4b4048b2` | `Rule` | `Hamming Encoder and Decoder Cost` | `each check bit is an xor of a subset of the bits, in (7,4) three XOR3 (two XOR2 each) on the encoder side and three XOR4 syndromes plus a 3-to-8 decoder and seven correcting XORs on the decoder side; the correction path adds a decoder delay and is the critical path of memory ECC` |
| 544 | `6fc8e5bd` | `Rule` | `Hsiao SECDED Codes` | `parity-check columns of odd weight (all columns distinct) make every double error give an even-weight syndrome and a single error an odd-weight one, reducing gates and delay against extended Hamming; the (72,64) Hsiao matrix uses 56 columns of weight 3 (C(8,3) = 56) and 8 of weight 5` |
| 545 | `0e8d309e` | `Rule` | `Chipkill and Symbol Codes` | `server memory uses Reed-Solomon or other symbol-correcting codes over bytes or nibbles to survive the failure of a whole DRAM device; scrubbing reads and rewrites to stop error accumulation (codes proper in M11)` |
| 546 | `7fa24975` | `Rule` | `Berger Code` | `appending the binary count of zero bits of a k-bit word (ceil(log2(k+1)) check bits: 3, 4, 5, 6, 7 for k = 4, 8, 16, 32, 64) detects all unidirectional errors (Berger 1961), optimal among separable codes for this error type` |
| 547 | `dfe33f64` | `Rule` | `m-out-of-n Codes` | `all words with exactly m ones among n bits detect all unidirectional errors (any 0-to-1 only or 1-to-0 only error changes the weight); the code has C(n,m) words and 2-out-of-5 is the decimal case` |
| 548 | `e707a0f5` | `Rule` | `Two-Rail Code and Checkers: each bit travels with its complement; a two-rail checker tree built from (x,y)` | `(x1*y1 + x2*y2, x1*y2 + x2*y1) cells is self-checking, producing a valid pair only if all input pairs were valid (Carter-Schneider)` |
| 549 | `cd835dee` | `Rule` | `Residue and AN Arithmetic Codes` | `an operand carries its residue modulo a check base m (often 2**a - 1 for cheap mod logic), arithmetic results are checked against the residues of the operands; errors multiple of m go undetected; AN codes multiply the data by a constant A (such as 3) so legal values are multiples of A` |
| 550 | `e211bbfa` | `Rule` | `Triple Modular Redundancy` | `three copies feed a majority voter maj3; reliability R_TMR = 3*R**2 - 2*R**3 (0.972 for R = 0.9, 0.99970 for R = 0.99, equal to R at R = 0.5, machine-computed) so TMR helps only for R > 0.5; the voter and the clock are single points of failure unless replicated` |
| 551 | `20c53081` | `Rule` | `N-Modular Redundancy` | `majority of N = 2f + 1 modules masks f failures with reliability sum_(k >= f+1) C(N,k) R**k (1-R)**(N-k) (0.99144 for N = 5 and R = 0.9); duplication with comparison only detects` |
| 552 | `96be0647` | `Rule` | `Totally Self-Checking Circuits` | `a circuit is fault-secure if every single fault yields either the correct codeword or a noncodeword output and self-testing if every fault is revealed by some codeword input; the combination (TSC) allows concurrent error detection with codes` |
| 553 | `0f6ddd52` | `Rule` | `Single Stuck-At Fault Model` | `each of the 2 * (number of lines) stuck-at-0 and stuck-at-1 faults is considered; a test vector for line x stuck-at-v activates the fault (x = not v) and propagates the difference to an output, with condition (not v xor x)*dF/dx = 1 using the Boolean derivative; fault collapsing by equivalence and dominance reduces the list` |
| 554 | `6b7b7717` | `Rule` | `Test Generation` | `ATPG is NP-complete (Ibarra-Sahni 1975); D-algorithm (Roth 1966), PODEM (Goel 1981), FAN and modern SAT-based test generation succeed in practice on industrial circuits; scan chains turn registers into controllable and observable points` |
| 555 | `2ef509ee` | `Rule` | `Signature Analysis and BIST` | `a linear feedback register (MISR) compacts the output stream into a signature; for random error streams the aliasing probability is about 2**-n for an n-bit register (measured 0.0038 against 2**-8 = 0.0039 with an 8-bit CRC polynomial on 64-bit error patterns)` |


#### P10.C02 Cyclic Redundancy Checks  (leaves 556..560, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 556 | `e76e149c` | `Rule` | `CRC Definition` | `for message polynomial M(x) over GF(2) and generator G(x) of degree r, the check bits are the remainder of x**r * M(x) divided by G(x); the codeword is divisible by G; with initial value, bit reflection and final xor parameters the standard catalogue entries are defined by their check value on the ASCII string 123456789` |
| 557 | `144ab2e5` | `Rule` | `CRC Detection Properties` | `a CRC with an r-bit generator having nonzero constant term detects all burst errors of length at most r (machine-checked for CRC-16 poly 0x1021 on all burst patterns of length 1..16 in 64-bit frames), detects a fraction 1 - 2**-(r-1) of bursts of length r + 1 and 1 - 2**-r of longer bursts (exactly 40 of 1310720 length-17 bursts undetected in the check, as predicted)` |
| 558 | `fd9f4124` | `Rule` | `CRC and Parity Factor` | `if (x + 1) divides G(x) every odd-weight error is detected; if G has period (order of x) larger than the frame length all double errors are detected` |
| 559 | `4e9b3b28` | `Rule` | `CRC Linearity` | `CRC is affine over GF(2): crc(a xor b) = crc(a) xor crc(b) xor crc(0...0); CRCs of concatenations combine by multiplying by x**(8n) modulo G (as in zlib crc32_combine)` |
| 560 | `3abc8fbe` | `Rule` | `CRC Software Algorithms` | `bitwise shift register (one bit per iteration), byte-wise table of 256 entries, slicing-by-4 and slicing-by-8 with 4 or 8 tables, and carry-less multiplication folding (PCLMULQDQ) at several bytes per cycle; hardware uses parallel LFSR unrolling by the matrix power A**w for w bits per clock` |


#### P10.C03 CRC Catalogue Table  (leaves 561..576, 16 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Machine-verified check values on 123456789 (width, polynomial, init, reflect in/out, xor out)** | |
| 561 | `a6d28f0e` | `Row` | `CRC-5/USB` | `width 5, poly 0x05, init 0x1F, reflected, xorout 0x1F, check 0x19` |
| 562 | `bc89e305` | `Row` | `CRC-8 (SMBus)` | `width 8, poly 0x07, init 0, not reflected, xorout 0, check 0xF4` |
| 563 | `9d7c19a7` | `Row` | `CRC-16/CCITT-FALSE` | `width 16, poly 0x1021, init 0xFFFF, not reflected, xorout 0, check 0x29B1` |
| 564 | `e6be72de` | `Row` | `CRC-16/XMODEM` | `width 16, poly 0x1021, init 0, not reflected, xorout 0, check 0x31C3` |
| 565 | `39a2742c` | `Row` | `CRC-16/ARC` | `width 16, poly 0x8005, init 0, reflected, xorout 0, check 0xBB3D` |
| 566 | `98d5b626` | `Row` | `CRC-16/MODBUS` | `width 16, poly 0x8005, init 0xFFFF, reflected, xorout 0, check 0x4B37` |
| 567 | `041f465e` | `Row` | `CRC-24/OPENPGP` | `width 24, poly 0x864CFB, init 0xB704CE, not reflected, xorout 0, check 0x21CF02` |
| 568 | `aa0633b8` | `Row` | `CRC-32 (ISO-HDLC, Ethernet, zlib, PNG)` | `width 32, poly 0x04C11DB7, init 0xFFFFFFFF, reflected, xorout 0xFFFFFFFF, check 0xCBF43926 (equals zlib.crc32)` |
| 569 | `63129335` | `Row` | `CRC-32C (Castagnoli, iSCSI, SSE4.2 crc32 instruction)` | `width 32, poly 0x1EDC6F41, init 0xFFFFFFFF, reflected, xorout 0xFFFFFFFF, check 0xE3069283` |
| 570 | `e32e065c` | `Row` | `CRC-32/MPEG-2` | `width 32, poly 0x04C11DB7, init 0xFFFFFFFF, not reflected, xorout 0, check 0x0376E6E7` |
| 571 | `94990183` | `Row` | `CRC-32/BZIP2` | `width 32, poly 0x04C11DB7, init 0xFFFFFFFF, not reflected, xorout 0xFFFFFFFF, check 0xFC891918` |
| 572 | `81ff01f5` | `Row` | `CRC-64/ECMA-182` | `width 64, poly 0x42F0E1EBA9EA3693, init 0, not reflected, xorout 0, check 0x6C40DF5F0B497347` |
| 573 | `077c60e1` | `Row` | `CRC-64/XZ` | `width 64, poly 0x42F0E1EBA9EA3693, init all ones, reflected, xorout all ones, check 0x995DC9BBDF1939FA` |
| | | | **Non-CRC checksums (machine-checked)** | |
| 574 | `e708c24a` | `Row` | `Fletcher-16` | `two running sums modulo 255; check values 0xC8F0 for abcde, 0x2057 for abcdef and 0x0627 for abcdefgh` |
| 575 | `a7b70e13` | `Row` | `Adler-32` | `sums A (init 1) and B modulo 65521 (largest prime below 2**16, machine-checked), value B*65536 + A; Wikipedia gives 0x11E60398 (equals zlib.adler32)` |
| 576 | `2b20d0c6` | `Row` | `Internet checksum (RFC 1071)` | `ones' complement sum of 16-bit words, transmitted complemented so that recomputing over data plus checksum gives 0xFFFF (machine-checked); detects all single-bit errors but is blind to word reordering and to 0x0000 versus 0xFFFF` |


### Part P11 — HAZARDS, RACES AND GLITCH ANALYSIS  (leaves 577..598)


#### P11.C01 Combinational Hazards  (leaves 577..591, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 577 | `f232c489` | `Rule` | `Static-1 Hazard` | `the output should stay 1 across a single input change but momentarily drops to 0; occurs in AND-OR circuits when two adjacent true minterms are covered by different product terms, as in f = AB + A'C with B = C = 1 and A changing` |
| 578 | `9e6e9f36` | `Rule` | `Static-0 Hazard` | `the output should stay 0 but briefly rises to 1; a two-level AND-OR realisation of a sum of products has no static-0 hazards under single input change, a two-level OR-AND realisation has no static-1 hazards` |
| 579 | `5c91c94e` | `Rule` | `Dynamic Hazard` | `the output changes more than once (for example 1, 0, 1, 0) when it should change once; needs at least three paths of different delay from the changing input, so it appears in multilevel circuits` |
| 580 | `7f3e5f29` | `Rule` | `Function Hazard` | `a hazard caused by two or more inputs changing together; it exists in the function itself and cannot be removed by adding gates, only avoided by constraining the input changes (or by delays)` |
| 581 | `4b4e7385` | `Rule` | `Single-Input-Change Theorem` | `a two-level SOP circuit is free of static-1 hazards under every single input change iff every pair of adjacent true minterms is covered by a common product term; the SOP of all prime implicants always has this property (Eichelberger 1965; machine-checked for all 3- and 4-variable functions)` |
| 582 | `43a4c479` | `Rule` | `Consensus Term Fix` | `adding the consensus term BC to f = AB + A'C removes the static-1 hazard when A changes with B = C = 1 (Huffman); machine-simulated with unit gate delays the output sequence is 1, 1, 0, 1, 1, 1 without BC and constant 1 with it` |
| 583 | `52444c02` | `Rule` | `Cost of Hazard-Free Minimum Covers` | `among nonconstant functions no minimum-term cover is static-1-hazard-free for 0 of 14 functions of two variables, 52 of 254 of three variables and 41288 of 65534 of four variables (machine-computed, all minimum-term covers enumerated), so hazard-free two-level logic often needs extra terms` |
| 584 | `e21a3930` | `Rule` | `Multiple-Input-Change Hazards` | `for a transition between two input points the required cubes (the transition cube for static transitions) must each be covered by a single product term and privileged cubes must not be intersected partially (Nowick-Dill, Eichelberger); the problem may have no solution when a function hazard exists` |
| 585 | `0d1cc625` | `Rule` | `Dynamic Hazards in Two-Level Logic` | `a two-level AND-OR circuit with no static hazards under single input change has no dynamic hazards for single input changes; multilevel networks need path-based analysis (Kung 1992 hazard-preserving transformations)` |
| 586 | `1f8279af` | `Rule` | `Ternary Simulation` | `evaluate the circuit in the three-valued algebra {0, 1, X} with X for the changing signal (Eichelberger 1965, Brzozowski-Seger); an X at the output after the two-pass procedure signals a potential static hazard, an exact test for combinational hazards of the gate-level netlist under unbounded delays` |
| 587 | `32a6c733` | `Rule` | `Hazard Detection on Karnaugh Maps` | `two adjacent true cells not sharing a loop reveal a static-1 hazard; adjacent zero cells in a POS design reveal static-0; extra redundant loops add the consensus terms` |
| 588 | `598e4a41` | `Rule` | `Glitch Power` | `a glitching node toggles more than the functional minimum; in array multipliers and long adder chains a large share of dynamic power is glitches, reduced by path balancing, retiming and registering intermediate values` |
| 589 | `6163a582` | `Rule` | `Delay Models` | `a transport (pure) delay model lets every pulse through; an inertial delay model filters pulses shorter than the gate delay; hazards in unit-delay simulation are conservative for inertial and exact for transport models` |
| 590 | `e17f243e` | `Rule` | `Contamination versus Propagation Delay` | `t_pd is the maximum and t_cd the minimum delay from input change to output change; glitches and hold violations arise from t_cd < t_pd mismatches along reconvergent paths` |
| 591 | `d8d2059f` | `Rule` | `Gate Delay Elmore Estimate` | `an RC line has 50 percent delay about 0.69 R*C for a lumped load and 0.38 R*C for a distributed line of total resistance R and capacitance C` |


#### P11.C02 Asynchronous Circuit Hazards and Races  (leaves 592..598, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 592 | `46c36c98` | `Rule` | `Muller C-Element` | `the output follows the inputs when they agree and holds otherwise, Q+ = a*b + Q*(a + b) (machine-checked); the basic state-holding gate of speed-independent and delay-insensitive asynchronous circuits` |
| 593 | `5bec4d4d` | `Rule` | `Critical Race` | `in a fundamental-mode machine a critical race arises when the final stable state depends on which of two simultaneously changing state variables flips first; noncritical races lead to the same final state either way` |
| 594 | `6ee29b5b` | `Rule` | `Race-Free State Assignment` | `for a flow table assign state codes so that every transition changes one variable (or races are noncritical); Huffman's method adds extra states and Tracey's method (1966) uses multiple codes per state with transition-adjacency conditions` |
| 595 | `4bd7ce73` | `Rule` | `Hazard-Free Latch Behaviour` | `an SR latch built from a cross-coupled pair needs both set and reset inputs not to overlap; a D latch implemented as AB + A'C-style multiplexer needs the consensus term to avoid a glitch when the enable switches while D = Q = 1` |
| 596 | `4c9cf2f6` | `Rule` | `Mutual Exclusion and Arbiters` | `a mutual-exclusion element decides between nearly simultaneous requests and can go metastable for unbounded time with exponentially decaying probability (see MTBF); arbiters are the unavoidable source of metastability in asynchronous systems` |
| 597 | `ff6023e7` | `Rule` | `Burst-Mode and Fundamental-Mode Machines` | `Nowick-Yun burst-mode machines allow multiple input changes in a burst followed by output bursts and are synthesised with hazard-free two-level logic (3D tool)` |
| 598 | `07fb9de5` | `Rule` | `Self-Timed and Delay-Insensitive Codes` | `dual-rail and 1-of-n encodings with a return-to-zero protocol make data validity self-evident, removing hazards at the cost of two wires per bit and completion detection trees` |


### Part P12 — BINARY DECISION DIAGRAMS AND OTHER DECISION DIAGRAMS  (leaves 599..642)


#### P12.C01 ROBDD Definition and Operations  (leaves 599..609, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 599 | `dbce8bf5` | `Rule` | `ROBDD Definition` | `a rooted DAG with two terminals 0 and 1 and decision nodes labelled by variables in a fixed order along every path, each with a low (variable = 0) and a high (variable = 1) child; reduced by merging isomorphic subgraphs and removing nodes whose two children coincide (Bryant 1986), after which the diagram is canonical for the function and order` |
| 600 | `c2413b2a` | `Rule` | `Canonicity Consequences` | `equivalence of two functions is pointer equality after construction, tautology and satisfiability tests are O(1), number of satisfying assignments is computed in O(size) by one bottom-up pass weighting skipped levels by powers of two` |
| 601 | `502bfca8` | `Rule` | `Apply Operation` | `f op g for any binary connective is computed by simultaneous Shannon recursion with a memoisation table in O(\|f\| * \|g\|) time and result size at most \|f\| * \|g\|; ITE(f,g,h) is the universal operator with the same bound product` |
| 602 | `644b1a7f` | `Rule` | `Restriction and Quantification` | `restrict(f, x = b) is O(\|f\|); exists x f and forall x f are Apply of the two restrictions (O(\|f\|**2) for one variable); composition f(g/x) is ITE(g, f\|x=1, f\|x=0)` |
| 603 | `7a5e9abb` | `Rule` | `Relational Product` | `the image of a state set S under transition relation T is exists x (S(x) and T(x,x')) fused into one pass by and-exists; the engine of symbolic model checking (McMillan, Burch-Clarke-Dill-Hwang 1990, states 10**20 and beyond)` |
| 604 | `9c126a6e` | `Rule` | `Complemented Edges` | `marking an edge as negating the target makes negation O(1) and roughly halves the node count; canonicity is kept by allowing the mark only on low edges (single terminal), a convention many packages use (CUDD, Brace-Rudell-Bryant)` |
| 605 | `faf69fb2` | `Rule` | `Shared Multi-Rooted BDDs` | `a vector of functions over one variable order is stored in a single shared DAG so common subfunctions are stored once; equality of any two outputs is a pointer comparison` |
| 606 | `93b8ea51` | `Rule` | `Unique and Computed Tables` | `nodes are hash-consed in a unique table so reduction is automatic; Apply results are cached in a lossy computed table; garbage collection reclaims dead nodes and dynamic reordering is triggered when the table doubles` |
| 607 | `6e3a6bd9` | `Rule` | `Maximum ROBDD Size` | `the largest ROBDD of an n-variable function has 2 + sum_(i=0..n-1) min(2**i, 2**(2**(n-i)) - 2**(2**(n-i-1))) nodes including terminals, which is about 2**n / n (machine-checked: maximum 3, 5, 9 decision nodes for n = 2, 3, 4)` |
| 608 | `68c28644` | `Rule` | `Level Counts for Random Functions` | `all 65536 four-variable functions under one fixed order have between 0 and 9 decision nodes with counts 2, 8, 48, 236, 960, 3248, 8928, 17666, 23280, 11160 for 0..9 nodes (machine-computed); for n = 3 the counts are 2, 6, 24, 62, 88, 74 for 0..5 nodes` |
| 609 | `cdcb4096` | `Rule` | `Decision Tree Size` | `the unreduced tree of n variables has 2**n - 1 decision nodes and 2**n leaves; reduction by merging collapses it to the BDD` |


#### P12.C02 Sizes of Standard Functions  (leaves 610..624, 15 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Machine-computed ROBDD decision-node counts** | |
| 610 | `08dfe18f` | `Row` | `parity of n variables (any order)` | `2n - 1 nodes (3, 7, 11, 15, 19 for n = 2, 4, 6, 8, 10)` |
| 611 | `6dc88f5f` | `Row` | `AND (or OR) of n variables` | `n nodes` |
| 612 | `cc9930dd` | `Row` | `x1 x2 + x3 x4 + ... + x(n-1) xn with the natural order` | `n nodes (4, 6, 8, 10, 12 for n = 4, 6, 8, 10, 12)` |
| 613 | `7cc568e4` | `Row` | `the same function with order x1 x3 x5 ... then x2 x4 ...` | `2**(n/2 + 1) - 2 nodes (6, 14, 30, 62, 126 for n = 4..12), exponential` |
| 614 | `3df14b84` | `Row` | `carry-out of an n-bit adder, bits interleaved a_i b_i in either significance order` | `3n - 1 nodes (5, 8, 11, 14, 17 for n = 2..6)` |
| 615 | `6f3ceeae` | `Row` | `the same carry-out with all a bits before all b bits` | `2**(n+1) - 2 nodes (6, 14, 30, 62, 126 for n = 2..6)` |
| 616 | `9af8112d` | `Row` | `majority of n variables (symmetric threshold)` | `floor((n+1)**2 / 4) nodes (4, 6, 9, 12, 16, 20 for n = 3..8)` |
| 617 | `5eef292a` | `Row` | `symmetric functions in general` | `O(n**2) nodes in any order because the width of level i is at most i + 1` |
| 618 | `8556075b` | `Row` | `multiplexer with k select bits and 2**k data bits, select bits first` | `2**(k+1) - 1 nodes (3, 7, 15 for k = 1, 2, 3); with selects last 5, 29, 509 nodes` |
| 619 | `6036a4fa` | `Row` | `hidden weighted bit HWB(x) = x[wt(x)] for n = 3..7` | `minimum over orders / maximum over orders: 3 / 5, 7 / 9, 14 / 15, 21 / 25, 31 / 41; 55 nodes for n = 8 in natural order` |
| 620 | `486fe7e7` | `Row` | `middle product bit of n x n multiplication` | `minimum / maximum over orders 6 / 7 for n = 2 and 12 / 22 for n = 3; 41 nodes for n = 4 in natural order` |
| | | | **Exponential lower bounds (literature)** | |
| 621 | `5d6194f3` | `Row` | `multiplication` | `the middle bit of the product of two n-bit numbers has no OBDD smaller than 2**(floor(n/2))/61 - 4 nodes in any order (Woelfel 2005; Bryant 1991 gave 2**(n/8))` |
| 622 | `e78a70ff` | `Row` | `hidden weighted bit` | `OBDD size 2**(Omega(n)) in any order (Bryant 1991), regarded as the simplest function with exponential BDDs` |
| 623 | `aace5773` | `Row` | `integer multiplication` | `a polynomial-size OBDD for multiplication would put integer factorisation in P/poly, which is not known to be false` |
| 624 | `9b560a21` | `Row` | `Boolean functions in general` | `almost all functions need OBDDs of size Theta(2**n / n)` |


#### P12.C03 Variable Ordering  (leaves 625..630, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 625 | `b70e7582` | `Rule` | `Order Sensitivity` | `the BDD size depends on the function and the variable order from linear to exponential (example above 2 n versus 2**(n/2 + 1)); good orders place related variables near each other (interleaving the bits of arithmetic operands)` |
| 626 | `58b814a3` | `Rule` | `Exact Ordering by Dynamic Programming` | `Friedman-Supowit (1990) computes an optimal order in O(n**2 * 3**n) time and O(2**n) space by building optimal ordered prefixes over variable subsets (machine-checked equal to brute force over all permutations on random functions of 5 and 6 variables)` |
| 627 | `f30c559b` | `Rule` | `Ordering Hardness` | `deciding whether a given order can be improved (is there an order giving at most k nodes) is NP-complete (Bollig-Wegener 1996) and approximating the optimum within any constant factor is NP-hard (Sieling 2002), so practical packages use heuristics` |
| 628 | `ebb69d00` | `Rule` | `Sifting Reordering` | `Rudell's sifting (1993) moves each variable through every position by adjacent level swaps (each swap costs the nodes at the two levels) and leaves it at the best position; it is the default in CUDD; window permutation and group sifting restrict or bind moves` |
| 629 | `97f88426` | `Rule` | `Static Ordering Heuristics` | `topological order from the circuit netlist, depth-first fan-in order, interleaving of operand bits, and FORCE (centre-of-gravity placement from hypergraph) give initial orders before dynamic reordering` |
| 630 | `5a6ed8d3` | `Rule` | `Quantum Ordering Algorithm` | `a minimum OBDD with its order is found in O*(2.77286**n) quantum time and space with exponentially small error (Tani, arXiv 1909.12658; also adapts to ZDDs) against the classical O*(3**n) dynamic program of Friedman-Supowit` |


#### P12.C04 Other Decision Diagram Families  (leaves 631..642, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 631 | `a9d911e3` | `Rule` | `ZDD Zero-Suppressed Decision Diagram` | `Minato 1993 modified the reduction rule so a node whose high edge goes to the 0-terminal is removed (instead of nodes with equal children), which is canonical and tuned to sparse families of sets; the number of 1-paths equals the number of sets` |
| 632 | `fc3dd3fb` | `Rule` | `ZDD Size Examples` | `the family of all k-subsets of an n-set has k*(n - k + 1) ZDD nodes while the BDD of the indicator function has (k + 1)*(n - k + 1) - 1 (machine-checked n, k = 6,2; 8,2; 8,3; 10,3 giving ZDD 10, 14, 18, 24 and BDD 14, 20, 23, 31); a single set of size 1 over 20 variables takes 1 ZDD node and 20 BDD nodes` |
| 633 | `a61bae07` | `Rule` | `ZDD Operations` | `union, intersection, difference, product, quotient, change(v), subset0, subset1 and count are computed recursively with caching; ZDDs solve combinatorial problems (frequent itemsets, graph path and tiling enumeration, knight's tours, N-queens) and two-level minimisation implicitly` |
| 634 | `60bee96f` | `Rule` | `Free BDD and Read-Once Branching Programs` | `a free BDD (FBDD) tests each variable at most once on every path but with path-dependent orders; polynomial size FBDDs are strictly more powerful than OBDDs for functions such as the permutation matrix function, while equivalence checking becomes randomised` |
| 635 | `d29d856e` | `Rule` | `Multi-Terminal BDD and Algebraic Decision Diagrams` | `terminals take real or integer values so MTBDDs/ADDs represent pseudo-Boolean functions, vectors and matrices (sparse matrix algorithms, probabilistic model checking)` |
| 636 | `d5d4012a` | `Rule` | `Binary Moment Diagrams` | `BMDs and *BMDs represent word-level arithmetic functions with the moment decomposition f = f_0 + x*(f_1 - f_0) (linear in each variable, integer edge weights); n-bit multipliers have linear-size *BMDs (Bryant-Chen 1995) so arithmetic circuits can be verified when ordinary BDDs blow up` |
| 637 | `768529b0` | `Rule` | `Kronecker Functional Decision Diagrams` | `KFDDs choose among Shannon, positive Davio and negative Davio expansions per variable (3**n decomposition type lists); parity of n variables has n decision nodes in an all-positive-Davio diagram (every high edge goes to the constant 1) versus 2n - 1 in an ROBDD` |
| 638 | `7d6c2612` | `Rule` | `SDD and d-DNNF` | `sentential decision diagrams (Darwiche 2011) generalise OBDDs with a vtree and are canonical; d-DNNF circuits give linear-time model counting and weighted model counting and are the targets of knowledge compilers (c2d, d4); BDD is a special case via decision nodes` |
| 639 | `0b7430ea` | `Rule` | `Branching Programs` | `a branching program is a DAG with variable-labelled branching nodes; OBDD inside FBDD inside general branching programs; width-5 polynomial-length programs equal NC1 (Barrington) and polynomial-size branching programs capture L/poly` |
| 640 | `e341194a` | `Rule` | `Quantum Decision Diagrams` | `QMDD and LIQUi\|> style structures represent unitary matrices or state vectors by hierarchical decomposition with complex edge weights; reuse of identical blocks provides compression analogous to BDD merging` |
| 641 | `865f6ee0` | `Rule` | `BDD Software` | `CUDD (Somenzi), BuDDy, Sylvan (parallel multi-core), CMU BDD; Adiar implements Reduce and Apply as I/O-efficient external-memory algorithms (Solvsten et al., arXiv 2104.12101)` |
| 642 | `b69dd530` | `Rule` | `Applications of BDDs` | `logic synthesis and technology mapping, combinational and sequential equivalence checking, symbolic model checking, fault-tree analysis, product configuration, Bayesian network inference, Datalog evaluation and private information retrieval` |


### Part P13 — FALLBACK AND APPROXIMATION METHODS: BOOLEAN ALGEBRA AND LOGIC CIRCUITS  (leaves 643..792)


#### P13.C01 Diagnosis and Method Selection  (leaves 643..658, 16 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Choosing by size of the problem** | |
| 643 | `f11139c2` | `Row` | `up to 4 inputs` | `exact minimisation by Karnaugh map or Quine-McCluskey; optimal multilevel circuit by lookup in the 222-class NPN database (exact sizes tabulated by Knuth)` |
| 644 | `6be0dec5` | `Row` | `5 inputs` | `exact synthesis by SAT or table lookup over the 616126 NPN classes is feasible; two-level exact minimisation is instantaneous` |
| 645 | `31ede453` | `Row` | `6 to about 16 inputs, dense truth table` | `exact two-level minimisation if the number of primes stays below a few hundred thousand (implicit ZDD primes beyond); otherwise heuristic Espresso loop` |
| 646 | `0a7a33b7` | `Row` | `more than 16 inputs or many outputs` | `heuristic two-level (Espresso, multi-output) or multilevel AIG rewriting scripts; truth tables are no longer an option beyond about 36 variables (2**36 bits = 8 GiB)` |
| 647 | `79aaed98` | `Row` | `function given as a netlist` | `AIG with structural hashing and SAT sweeping for equivalence and optimisation; BDDs only when a good order is known or found by sifting` |
| 648 | `be1a596d` | `Row` | `arithmetic structure (adders, multipliers, comparators)` | `word-level methods (algebraic rewriting, *BMD) and architecture selection from the Adders and Multipliers parts, not generic logic minimisation` |
| 649 | `04a3127e` | `Row` | `exact cost unnecessary or error allowed` | `approximate logic synthesis and approximate arithmetic with stated error metrics, certified by exact error computation` |
| | | | **Choosing by the structure of the function** | |
| 650 | `27132de8` | `Row` | `symmetric function` | `counter-based realisation (popcount then threshold) or BDD of O(n**2) nodes; two-level form is exponential for parity and thresholds` |
| 651 | `4c88d4fc` | `Row` | `unate or monotone function` | `unate recursive paradigm (covers are tautologies iff they contain the universal cube); minimal DNF is unique (the set of minimal true points)` |
| 652 | `b628ca17` | `Row` | `XOR-rich or linear-over-GF(2) function` | `ANF or Reed-Muller form, XAG with multiplicative-complexity minimisation, Davio decompositions; sum of products explodes` |
| 653 | `b4704867` | `Row` | `thin-fan-in control logic` | `BDD or AIG; BDDs excellent when a good order exists (interleaved related variables)` |
| 654 | `08f2f696` | `Row` | `hidden weighted bit, multiplier-like` | `BDDs blow up (exponential for every order) so use SAT or algebraic methods` |
| 655 | `188a3705` | `Row` | `many equivalent internal nodes (optimised versus original netlist)` | `SAT sweeping (FRAIG): simulation signatures propose merges, SAT proves them` |
| | | | **Rules** | |
| 656 | `6093602e` | `Rule` | `Truth Table Feasibility Limit` | `an n-input truth table occupies 2**n bits (128 MiB at n = 30, 8 GiB at n = 36) and bit-parallel simulation processes 64 input patterns per machine word; beyond roughly 40 inputs exhaustive enumeration is impossible even on GPUs and only symbolic or sampled methods remain` |
| 657 | `a6d9fa4b` | `Rule` | `Order of Cost Laws Used to Choose` | `Quine-McCluskey needs time and memory up to about 3**n / n, Espresso is polynomial in the cover sizes per iteration, BDD size is bounded by about 2**n / n in the worst case but linear for structured functions, SAT-based exact synthesis cost grows exponentially in the number of gates r (the unsatisfiable proof for size r - 1 dominates)` |
| 658 | `f916fd61` | `Rule` | `Cost of Exact versus Heuristic Minimisation Measured` | `the greedy prime-cover heuristic is suboptimal on 6.25 percent of the 65535 nonzero 4-variable functions (4096 functions: excess 1 term for 4094 of them and 2 terms for 2 of them) and on 22 percent (66 of 300) of random 5-variable functions at density 1/2 with maximum excess 2 terms; the gap grows with n, which is why exact covering is run on the reduced cyclic core` |


#### P13.C02 Heuristic Two-Level Minimisation  (leaves 659..668, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 659 | `cb6ef752` | `Rule` | `Espresso Cost and Convergence` | `each EXPAND-IRREDUNDANT-REDUCE iteration is polynomial in the cover sizes (\|ON\| cubes, \|OFF\| cubes, n variables); typically two to five iterations run before the cost stops improving, and the final cover is prime and irredundant but only locally minimal` |
| 660 | `c38264b7` | `Rule` | `Espresso Failure Modes` | `local minima when REDUCE/EXPAND cannot trade a term (cost stalls above the optimum), huge OFF-sets for functions with small ON-set (expansion tests against the OFF-set are expensive; use the complement-free signature variant), and many-output functions where output phase and sharing decisions dominate` |
| 661 | `1ef0c562` | `Rule` | `Espresso-Signature` | `an exact minimiser that restricts covering to the primes generated from signature cubes (for each minterm the intersection of all primes containing it), shrinking the prime table by orders of magnitude on many benchmarks (McGeer-Sanghavi-Brayton-Sangiovanni-Vincentelli 1993)` |
| 662 | `0330ca17` | `Rule` | `Espresso Exact Mode` | `primes by consensus, then branch-and-bound unate covering with essential, dominance and Gimpel reductions; lower bound from a maximal independent set of rows (a set of minterms pairwise not covered by one prime), upper bound from a greedy cover; the independent-set bound is at most the LP relaxation bound` |
| 663 | `66ba5237` | `Rule` | `Implicit Prime Generation` | `store sets of primes as a ZDD over 2n literal variables and compute all primes without enumerating them (Coudert-Madre, Minato); handles functions with astronomically many primes where enumeration fails, then solves covering with implicit reductions (Scherzo)` |
| 664 | `b96eed04` | `Rule` | `Set Cover Guarantee of Greedy Covering` | `choosing at every step the prime that covers most uncovered minterms yields a cover within a factor H(\|ON\|) = 1 + 1/2 + ... + 1/\|ON\| (about ln \|ON\| + 1) of the minimum (Chvatal 1979), and covers (1 - 1/e) of the achievable weight within the first k picks of the maximum-coverage version` |
| 665 | `618fe44a` | `Rule` | `SAT and MaxSAT Minimum DNF` | `encode k terms by 2n selection variables per term (positive literal, negative literal, absent), clauses force every ON minterm to be covered and forbid every OFF minterm; iterate k downward; handles functions whose prime table explodes at the cost of an encoding of size O(k * 2**n) clauses` |
| 666 | `20a668d2` | `Rule` | `Output Phase Assignment` | `for m outputs a PLA may implement either each output or its complement (2**m choices), chosen by heuristics (Espresso opoall) to minimise shared product terms` |
| 667 | `1bfb70d8` | `Rule` | `Don't-Care Exploitation Heuristics` | `assign don't cares to maximise cube sharing across outputs and to enlarge primes; exact don't-care assignment is a covering problem over the 2**d completions solved implicitly by minimising the ON plus DC cover with DC cubes not required` |
| 668 | `0ee57ae8` | `Rule` | `Approximate Two-Level Minimisation under Error Budget` | `choose terms by greatest minterms covered per literal until the uncovered ON fraction is at most the permitted error rate; the greedy partial cover guarantee is the (1 - 1/e) maximum-coverage bound; evaluate the exact error rate by counting covered minterms` |


#### P13.C03 Multilevel Logic Optimisation and AIG Methods  (leaves 669..687, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 669 | `455d16de` | `Rule` | `Kernel and Co-Kernel Extraction` | `a kernel of an SOP F is a cube-free quotient F / c for a cube c (the co-kernel); common kernels give shared divisors for multilevel factoring (Brayton-McMullen 1982); the number of kernels can be exponential so extraction is limited to level-0 kernels or bounded depth` |
| 670 | `42449ea8` | `Rule` | `Algebraic Weak Division` | `for given F and D the quotient Q (the largest cube set with Q*D contained in F with disjoint support) and the remainder R = F - Q*D are unique and computed in O(\|F\| * \|D\|) by intersecting the cube quotients` |
| 671 | `f6dd0d33` | `Rule` | `Rectangle Covering` | `common-cube and kernel extraction is cast as covering the cube-literal matrix by maximal rectangles (Rudell, Rajski-Vasudevamurthy); greedy value function counts literals saved` |
| 672 | `f312b4f7` | `Rule` | `Factoring Quality` | `the literal count of the factored form is the standard area proxy; quick factoring uses one divisor per step and good factoring chooses the best kernel; neither is optimal, and optimal factoring of an SOP is NP-hard` |
| 673 | `a71120fc` | `Rule` | `Internal Don't Cares` | `satisfiability don't cares (input patterns that cannot occur at a node), observability don't cares (patterns that do not affect any output) and compatible observability don't cares (CODC, valid simultaneously for several nodes) are computed with BDDs or SAT, restricted to a window of a few logic levels to bound cost` |
| 674 | `e154a05d` | `Rule` | `AIG Structure` | `an and-inverter graph has two-input AND nodes and complemented edges, converts any gate network in linear time, and is hashed so structurally equal nodes merge (structural hashing); the representation of choice in ABC` |
| 675 | `66c16c57` | `Rule` | `DAG-Aware Rewriting` | `for each node enumerate its 4-input cuts, compute the NPN class (222 classes, machine count) of the cut function and replace the cone by a precomputed minimum-size subgraph when the net node count (counting nodes saved by the maximum fan-out-free cone and shared logic) decreases (Mishchenko-Chatterjee-Brayton 2006); one pass is near linear in the AIG size` |
| 676 | `b5eeb64f` | `Rule` | `AIG Balancing` | `AND trees are collected into supergates and rebuilt by repeatedly merging the two earliest-arriving leaves; the resulting depth is the minimum possible for unit-delay two-input gates, ceil(log2 sum_i 2**a_i) for leaf arrival levels a_i (machine-checked against a subset dynamic program on 20000 random instances)` |
| 677 | `49422e02` | `Rule` | `Refactoring and Resubstitution` | `refactoring collapses a node's cone to a larger cut (up to about 10 inputs), factors the SOP and keeps the result if smaller; resubstitution expresses a node as a function of existing divisors (up to 1 to 3 added gates) found by simulation signatures verified by SAT or BDD` |
| 678 | `7fa510a9` | `Rule` | `ABC Optimisation Scripts` | `the standard script resyn2 is balance; rewrite; refactor; balance; rewrite; rewrite -z; balance; refactor -z; rewrite -z; balance, run repeatedly until the node count is stable; heavier flows (dch, deepsyn, iterated random restarts) escape local minima by structural choices` |
| 679 | `9df71df7` | `Rule` | `SAT Sweeping (FRAIG)` | `random simulation partitions nodes into candidate equivalence classes by signatures, SAT calls prove or refute each pair (counterexamples refine the classes), and proved-equal nodes are merged; cost is dominated by the number of SAT calls on the hardest pair (Mishchenko-Chatterjee-Jiang-Brayton 2005)` |
| 680 | `8b9c4fa2` | `Rule` | `Choice Nodes and Structural Bias` | `dch computes functionally equivalent structural alternatives and stores them as choice nodes so the mapper is not locked into the structure of one synthesis result` |
| 681 | `6bf4478a` | `Rule` | `Cut Enumeration and Priority Cuts` | `k-feasible cuts of a node are all sets of at most k nodes separating it from the inputs; their number grows quickly with k, so priority cuts keep only the best C cuts per node (C near 8) ranked by delay then area flow (Mishchenko-Cho-Chatterjee-Brayton 2007)` |
| 682 | `4cd56fec` | `Rule` | `FlowMap Depth-Optimal LUT Mapping` | `for a unit-delay model the minimum-depth K-LUT mapping of a DAG is found in polynomial time by labelling each node with the minimum height of a K-feasible min-cut via max-flow (Cong-Ding 1994); minimising the LUT count is NP-hard, so area recovery uses area flow and exact local area heuristics (DAOmap)` |
| 683 | `a1bda83f` | `Rule` | `Boolean Matching for Standard Cells` | `the cut function is canonicalised under NPN (permutation, input and output negation) and looked up in the library hash of NPN classes; inputs up to 5 or 6 are handled by canonical-form hashing, larger by supergates (compositions of library cells precomputed up to a depth)` |
| 684 | `2c22bb7a` | `Rule` | `Bi-Decomposition` | `f = g op h with disjoint or overlapping supports for op in OR, AND, XOR; existence is tested by BDD or SAT (Mishchenko-Steinbach-Perkowski 2001) and yields balanced low-depth structures` |
| 685 | `e9450eb6` | `Rule` | `Curtis Bound-Set Selection` | `decomposition is attempted for bound sets of size 2 to k and kept when the column multiplicity is at most 2**(k-1) (so that the new subfunction saves a variable); sets are chosen by symmetry and support-sharing heuristics` |
| 686 | `8b0868d6` | `Rule` | `Fixed-Polarity Reed-Muller Search` | `all 2**n polarities give distinct FPRM forms; the best polarity is searched exhaustively for small n and by greedy bit flipping or genetic search for larger n; the transform per polarity uses the n*2**(n-1)-XOR butterfly (machine-counted)` |
| 687 | `50b0ec47` | `Rule` | `Multiplicative Complexity` | `the number of AND gates in an XOR-AND graph is lower bounded by deg(f) - 1; all 4-variable functions need at most 3 AND gates and all 5-variable functions at most 4 (Turan-Peralta 2014); it governs cost in garbled-circuit, MPC and homomorphic encryption settings where XOR is free` |


#### P13.C04 SAT-Based Exact Synthesis and Resubstitution  (leaves 688..694, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 688 | `e3a6bf57` | `Rule` | `Exact Synthesis Encoding` | `for r gates on n inputs introduce selection variables choosing the two fan-ins of each gate (O(r*(n + r)**2) of them), operator variables (4 free bits per gate for a normal-form two-input gate) and one simulation variable per gate per truth-table row (r * 2**n), with clauses O(r * 2**n * (n + r)**2) tying them together (Kojevnikov-Kulikov-Yaroslavtsev 2009, single-selection-variable form of Haaswijk-Soeken-Mishchenko-De Micheli)` |
| 689 | `8af1bb16` | `Rule` | `Symmetry Breaking in Exact Synthesis` | `fix a topological gate order (each gate's fan-in index below its own), force every gate to be used, forbid dominated operators, order the fan-in pair lexicographically and fix DAG shapes by enumerating fences (Knuth); these cut the search by orders of magnitude` |
| 690 | `61e74fe3` | `Rule` | `Incremental and Lazy Row Encoding` | `add only the truth-table rows that falsify the current model (counterexample guided), instead of all 2**n rows, so 5-input exact synthesis takes seconds and small 6-input functions minutes` |
| 691 | `82b0dd22` | `Rule` | `Exact Synthesis Limits` | `practical optimum proofs reach about 12 gates for 5-input functions and about 7 to 8 gates for general 6-input functions; the UNSAT proof at size r - 1 is the certificate of optimality and the dominant cost` |
| 692 | `4f3cd514` | `Rule` | `NPN Database for Rewriting` | `precomputed minimum AIGs for all 222 four-input NPN classes (and sometimes depth-optimal versions) are the library for DAG-aware rewriting; larger databases (5-input practical classes) are used by exact-synthesis based resynthesis` |
| 693 | `7a75619a` | `Rule` | `Craig Interpolation for Resubstitution` | `if a node f must equal a function of divisors g_i, an interpolant of the unsatisfiable formula (on-set conflicts) with the off-set yields a candidate resubstitution function without enumeration (Lee-Jiang-Huang 2008)` |
| 694 | `231b16bb` | `Rule` | `Cardinality and Weighted Variants` | `minimal AND count (multiplicative complexity), minimal depth, or minimal number of majority gates are obtained by changing the gate-operator constraints and the cost encoding (cardinality networks or totalizers) of the same SAT skeleton` |


#### P13.C05 BDD Ordering Heuristics and Size Control  (leaves 695..706, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 695 | `ca851bc8` | `Rule` | `Sifting Measured Behaviour` | `one pass of Rudell sifting (each variable tried at every position) from a random start order reached the exact optimum in 11 of 40 random 7-variable functions and reduced the mean excess over the optimum from 4.35 to 1.3 nodes (mean optimum 37.3 nodes), so sifting is a strong but not exact local search (machine-measured with full recomputation of sizes)` |
| 696 | `d320a610` | `Rule` | `Sifting on Structured Functions` | `for x1 x2 + x3 x4 + ... started from the worst order sifting recovers the optimum n nodes from 30, 62, 126 nodes at n = 8, 10, 12 (machine-checked), the typical case where related variables are separated and one pass brings them together` |
| 697 | `89b4afd0` | `Rule` | `Sifting Cost Law` | `moving one variable across all n positions costs n adjacent swaps, each proportional to the number of nodes on the two swapped levels, so a pass is O(n * \|BDD\|) swap work in the best case and the total grows with repeated passes until convergence; reordering is triggered when the node count doubles` |
| 698 | `6ed680f3` | `Rule` | `Window Permutation and Group Sifting` | `window permutation tries all k! orders of k adjacent variables (k = 2..4); group sifting and symmetric sifting move variables known to be symmetric or to belong to a related group as a block, preserving good interleavings found earlier` |
| 699 | `09114cbb` | `Rule` | `Global Ordering Heuristics` | `static orders from the netlist (depth-first from outputs, Fujita and Malik fan-in heuristics), operand-bit interleaving for arithmetic, FORCE hypergraph centre-of-gravity placement and genetic or annealing searches are used to start dynamic reordering from a reasonable point` |
| 700 | `c532ff45` | `Rule` | `Lower Bound by Level Width` | `any order has at least as many nodes at a level as there are distinct cofactors depending on that variable after fixing the variables above, which is the quantity the Friedman-Supowit dynamic program minimises; a bound on the minimum size follows from the width of the narrowest cut over variable subsets` |
| 701 | `bb46c54f` | `Rule` | `Partitioned BDDs` | `represent a function as a set of window functions each with its own variable order (Narayan et al. 1996), trading canonicity for size; useful when no single order works (for example parts of multipliers)` |
| 702 | `11ed8efc` | `Rule` | `Conjunctive Partitioning and Early Quantification` | `the transition relation is kept as a conjunction of clustered pieces (cluster size threshold of a few thousand nodes) and variables are quantified as soon as no later conjunct mentions them, ordering conjuncts by variable lifetime (Burch et al., IWLS95 heuristic of Ranjan et al.)` |
| 703 | `e9f425fd` | `Rule` | `BDD Approximation by Subsetting and Supersetting` | `when the exact BDD is too large a dense subset of the on-set is kept (remap under-approximation, short-paths, Ravi-Somenzi 1995) for under-approximate reachability or bug hunting, and a superset by merging nodes for over-approximate proofs` |
| 704 | `92f117ce` | `Rule` | `Switching to SAT` | `when the BDD node limit is exceeded (for example after reordering fails) a SAT-based or interpolation-based algorithm continues from the same model; hybrid SAT-BDD sweeping uses BDDs for small cones and SAT for large ones` |
| 705 | `bfeab98a` | `Rule` | `Word-Level Diagrams as Fallback` | `if bit-level BDDs of an arithmetic circuit blow up, binary moment diagrams or algebraic (Groebner basis) rewriting verify it in polynomial time for standard multiplier architectures (Bryant-Chen 1995; Kaufmann-Biere)` |
| 706 | `ef51d40f` | `Rule` | `External-Memory and Parallel BDDs` | `Adiar computes Reduce and Apply as iterative I/O-efficient algorithms for diagrams larger than main memory; Sylvan parallelises operations over shared unique and computed tables with lock-free hashing` |


#### P13.C06 Approximate and Error-Tolerant Circuits  (leaves 707..736, 30 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Lower-part OR adder (LOA), n = 8, lower k bits ORed, carry into the upper adder = AND of bit k-1 (machine-measured over all 65536 input pairs)** | |
| 707 | `a0c7790c` | `Row` | `k = 1` | `error rate 0.25, mean error distance 0.25, worst-case error 1, mean relative error 0.00135` |
| 708 | `a3c77dc5` | `Row` | `k = 2` | `error rate 0.4375, MED 0.625, WCE 2, MRED 0.00335` |
| 709 | `a2c77c32` | `Row` | `k = 3` | `error rate 0.578125, MED 1.375, WCE 4, MRED 0.00728` |
| 710 | `9dc77453` | `Row` | `k = 4` | `error rate 0.68359, MED 2.875, WCE 8, MRED 0.01489` |
| 711 | `9cc772c0` | `Row` | `k = 5` | `error rate 0.76270, MED 5.875, WCE 16, MRED 0.02930` |
| 712 | `9fc77779` | `Row` | `k = 6` | `error rate 0.82202, MED 11.875, WCE 32, MRED 0.05566` |
| 713 | `9ec775e6` | `Row` | `k = 7` | `error rate 0.86652, MED 23.875, WCE 64, MRED 0.10123` |
| 714 | `6e0f5760` | `Row` | `closed forms fitted to the table` | `error rate 1 - (3/4)**k, MED (3 * 2**(k-1) - 1)/8, WCE 2**(k-1) for uniformly random operands (matches all seven rows)` |
| | | | **Speculative carry-window adder, n = 8, each carry computed from the previous w bits only** | |
| 715 | `4c273120` | `Row` | `w = 1` | `error rate 0.6599, worst-case error 340` |
| 716 | `4f2735d9` | `Row` | `w = 2` | `error rate 0.3516, WCE 288` |
| 717 | `4e273446` | `Row` | `w = 3` | `error rate 0.1553, WCE 272` |
| 718 | `512738ff` | `Row` | `w = 4` | `error rate 0.0625, WCE 256` |
| 719 | `5027376c` | `Row` | `w = 5` | `error rate 0.0234, WCE 256` |
| 720 | `53273c25` | `Row` | `w = 6` | `error rate 0.00781, WCE 256` |
| 721 | `52273a92` | `Row` | `w = 7` | `error rate 0.00195, WCE 256` |
| 722 | `32b82e2e` | `Row` | `large n` | `error rate about (n - w)/2**(w + 2) (Monte Carlo n = 32: 0.0997, 0.0230, 0.0053, 0.0010 for w = 6, 8, 10, 12 against 0.1016, 0.0234, 0.0054, 0.0012)` |
| | | | **Rules** | |
| 723 | `75efb306` | `Rule` | `Carry Chain Statistics` | `for random operands the longest carry-propagation chain has mean about log2(n) - 0.7 (machine-measured 2.15, 3.26, 4.29, 5.32, 6.33 for n = 8, 16, 32, 64, 128), the basis of average-case asynchronous adders and speculative adders (Burks-Goldstine-von Neumann 1946)` |
| 724 | `70080a84` | `Rule` | `Speculation Needs Error Detection` | `the speculative adder has a small error rate but a worst-case error of at least 2**n (a wrongly dropped carry into the top bit; measured 256 for n = 8 and w >= 4), so variable-latency adders add an error detector and a correction cycle rather than accepting the error` |
| 725 | `6c2a2282` | `Rule` | `Error Metrics` | `error rate ER = Pr[result != exact], mean error distance MED = E\|result - exact\|, normalised MED = MED/(max exact value), mean relative error distance MRED = E[\|result - exact\|/exact], worst-case error WCE = max \|result - exact\| and bias E[result - exact]; relative metrics diverge near zero outputs` |
| 726 | `af7e8545` | `Rule` | `Exact Error Computation` | `ER = (number of satisfying inputs of the miter output)/2**n by BDD satisfy-count or #SAT; WCE is found by binary search with SAT on the miter interpreted as a binary number (log2 of the output range SAT calls), MED by weighted BDD or ADD traversal` |
| 727 | `152f1e9e` | `Rule` | `Monte Carlo Error Estimation` | `estimating an error probability to within epsilon with confidence 1 - delta needs N >= ln(2/delta)/(2*epsilon**2) samples (Hoeffding; 26492 for epsilon = delta = 0.01, 3800452 for 0.001), independent of n; rare errors (probability below epsilon) need importance sampling or exact counting` |
| 728 | `5cd412cd` | `Rule` | `Approximate Logic Synthesis Flow` | `repeat (pick a substitution or simplification that changes the function on few inputs, estimate the error by simulation on 10**4 to 10**6 random vectors, accept if under the budget) and finish with exact verification by BDD or SAT; SASIMI substitutes a signal by another almost-equal signal, ALSRAC resubstitutes using approximate care sets, and BLASYS factorises the truth table as Boolean matrices` |
| 729 | `a13d5979` | `Rule` | `Truncation and Compensation` | `truncating the t least significant columns of a multiplier gives a negative bias that a constant correction term cancels; the remaining error is bounded by the weight of the discarded columns; fixed-width multipliers keep n output bits with a variable correction from the dropped carries` |
| 730 | `d51dedcc` | `Rule` | `Logarithmic Multiplier (Mitchell)` | `approximating log2(1 + x) by x turns multiplication into addition of fixed-point logarithms; the result always underestimates, with maximum relative error 1/9 = 11.1 percent and mean about 3.8 percent (machine-measured over all 8-bit pairs: 0.1111 and 0.0376); piecewise corrections reduce the error at the cost of extra logic` |
| 731 | `11640b5f` | `Rule` | `Dynamic-Range Unbiased Multipliers` | `keep the k leading bits of each operand (leading-one detection), force the lowest kept bit to 1 to remove bias, multiply the k-bit values and shift back; the error is close to zero mean and its relative size roughly halves with each additional kept bit` |
| 732 | `fd79a501` | `Rule` | `Approximate Compressors` | `4:2 and 3:2 compressors with simplified truth tables (a few of the 32 input rows wrong) reduce partial-product reduction logic; error rate and error distance are evaluated exactly by enumerating the 2**5 inputs and weighting by column significance` |
| 733 | `c78fa89a` | `Rule` | `Stochastic Computing` | `a probability p in [0,1] is a random bit stream with density p; an AND gate multiplies independent streams (p * q), a multiplexer with select density 1/2 adds scaled (p + q)/2, a counter or accumulator converts back; the estimate has standard deviation sqrt(p*q*(1 - p*q)/L) for stream length L (machine-checked at L = 64..4096) so b-bit precision needs about 4**(b-1) bits` |
| 734 | `088a32fb` | `Rule` | `Stochastic Computing Failure Mode` | `correlated streams break the independence assumption (AND of a stream with itself yields p instead of p**2: measured 0.502 for p = 0.5 against 0.25, independent streams 0.252); streams need independent generators or decorrelating delays, and deterministic low-discrepancy (unary or Sobol) streams reduce the error from O(1/sqrt(L)) to about O(1/L)` |
| 735 | `94db5a7d` | `Rule` | `Timing-Speculative and Voltage-Scaled Logic` | `running below the worst-case voltage or period lets rarely exercised long paths fail; Razor-style shadow latches detect and replay (error-resilient), while pure approximate designs accept the errors; carry-chain statistics above give the failure probability of adders` |
| 736 | `83d3f29c` | `Rule` | `Error Accumulation in Pipelines` | `independent zero-mean errors add in variance, biased errors add linearly, and feedback loops (accumulators, recursive filters) amplify bias; an approximate block inside an accumulator needs unbiased rounding or a compensation term` |


#### P13.C07 Precision, Word-Length and Exactness Fallbacks  (leaves 737..752, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 737 | `db3df45b` | `Rule` | `Range Analysis for Integer Bits` | `interval arithmetic gives guaranteed but pessimistic bounds (dependency problem: x - x is not [0,0]), affine arithmetic tracks linear correlations, SMT or ILP and simulation-based dynamic analysis give tight or empirical ranges; integer bits are the ceiling of log2 of the maximum magnitude` |
| 738 | `197f5574` | `Rule` | `Fractional Bits from an Error Budget` | `each rounding adds noise of variance 2**(-2f)/12 for f fractional bits (machine-measured 0.0765 to 0.0865 at unit grid against 1/12 for sine data), and the output noise is the sum of such terms weighted by squared gains; word-length optimisation chooses f_i minimising cost subject to the output noise limit` |
| 739 | `82975090` | `Rule` | `Word-Length Search` | `greedy min+1 starts from the smallest uniform word length that meets the specification and increments the variable with the best error reduction per bit of cost (Constantinides-Cheung-Luk, Cantin-Sentieys); exhaustive search is exponential in the number of variables` |
| 740 | `94ca6ecb` | `Rule` | `Format Selection Rules` | `bfloat16 keeps the 8-bit exponent range of float32 for training, fp16 gives three more mantissa bits for narrow-range data, FP8 E4M3 serves forward activations and weights and E5M2 gradients (Micikevicius et al. 2022); block formats with a shared scale (MX) trade element range for storage` |
| 741 | `b8e27070` | `Rule` | `Stochastic Rounding` | `rounding up with probability equal to the fractional position makes the rounding error zero-mean, so accumulation error grows like sqrt(n)*u rather than n*u; machine-measured with an 11-bit significand accumulating 0.001 one hundred thousand times: round-to-nearest stagnates at 4.0 while stochastic rounding reaches 99.6 (exact 100)` |
| 742 | `85a60710` | `Rule` | `Error-Free Transformations` | `TwoSum (Knuth, 6 flops, no precondition) returns s = fl(a + b) and the exact error e with s + e = a + b; FastTwoSum needs \|a\| >= \|b\| (3 flops); Veltkamp splitting with constant 2**27 + 1 (134217729) and Dekker's product give TwoProduct in 17 flops, and with FMA e = fma(a, b, -p) in 2 flops; all exact barring overflow and underflow (machine-checked on 20000 random pairs)` |
| 743 | `08f02b64` | `Rule` | `Compensated Summation Comparison` | `measured on 100000 numbers in [0,1] plus a cancelling pair of size 1e8: naive and Kahan summation both have error 1.07e-9 (0.048 u sum\|x\|) because Kahan fails when a summand exceeds the running sum, while Neumaier's variant and Ogita-Rump-Oishi Sum2 give 1.6e-12 (7.2e-5 u sum\|x\|); on wide-dynamic-range data naive 6.3e-6, Kahan and pairwise 3.6e-7, Neumaier and Sum2 1.1e-7` |
| 744 | `136aafa3` | `Rule` | `Summation Error Bounds` | `recursive summation (n - 1) u sum\|x_i\|, pairwise summation about log2(n) u sum\|x_i\|, Kahan 2u + O(n u**2) times sum\|x_i\| (Higham), Sum2 of Ogita-Rump-Oishi u\|s\| + gamma_(n-1)**2 sum\|x_i\| (as accurate as double-double summation); worst-case bounds exceed measured errors by factors of 10**5 or more` |
| 745 | `935ce9a6` | `Rule` | `Double-Double and Quad-Double` | `a number is an unevaluated sum of two (four) doubles giving about 106 (212) bits; addition costs about 20 flops and multiplication about 10 flops with FMA; failure modes are loss of the 2**-106 relative guarantee near overflow, subnormals and an invalid renormalisation` |
| 746 | `ada77076` | `Rule` | `Interval Arithmetic with Outward Rounding` | `lower bounds rounded toward -inf and upper bounds toward +inf give enclosures that are guaranteed but overestimate by the dependency problem and the wrapping effect; used for validated numerics (certified predicate evaluation and verified solvers)` |
| 747 | `cbc00224` | `Rule` | `Adaptive Exact Predicates` | `Shewchuk's orient2d first evaluates the determinant in floating point and accepts it if \|det\| exceeds the static bound (3 + 16 eps) * eps * (\|detleft\| + \|detright\|) with eps = 2**-53, then refines with expansion arithmetic only in near-degenerate cases (Shewchuk 1997); robust geometry predicates are the standard use of expansions` |
| 748 | `12542100` | `Rule` | `Reproducible Summation` | `results independent of summation order use pre-rounding to fixed exponent bins (Demmel-Nguyen) or long accumulators so that parallel and sequential sums agree bitwise` |
| 749 | `ff91fc8b` | `Rule` | `Exact Division by Constants` | `for a fixed divisor d an n-bit unsigned quotient is the high part of one multiplication, floor(x/d) = (x*m) >> (n + s) with m = ceil(2**(n+s)/d) valid when m*d - 2**(n+s) <= 2**s (Granlund-Montgomery); machine-checked exhaustively at 16 bits and on 100000 random 32-bit inputs` |
| 750 | `43f3e93c` | `Rule` | `Division by Constants Table` | `32-bit magic multipliers and shifts found by the search: d = 3: m = 0xAAAAAAAB, s = 1; d = 5: 0xCCCCCCCD, s = 2; d = 7: 0x124924925 (33 bits, needs a fixup or 64-bit multiply), s = 3; d = 10: 0xCCCCCCCD, s = 3; d = 1000: 0x10624DD3 (274877907), s = 6 (total shift 38)` |
| 751 | `8849d97d` | `Rule` | `Mixed-Precision Iterative Refinement` | `solve in low precision and correct the residual in high precision; converges when kappa(A) * u_low is below 1 (linear algebra catalog), the same pattern gives accurate dot products from low-precision multipliers with exact accumulators` |
| 752 | `03a68158` | `Rule` | `Correctly Rounded Functions` | `the table maker's dilemma means the hardest-to-round cases of elementary functions need working precision well above p (about 2p to 3p bits for binary64); libraries combine fast paths with a precise fallback guided by a rounding test (Ziv's strategy)` |


#### P13.C08 Logic Locking and Obfuscation Fallbacks  (leaves 753..759, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 753 | `a4f95541` | `Rule` | `Logic Locking Basics` | `XOR or XNOR key gates are inserted on internal wires so that the correct key restores the original function and a wrong key flips outputs; random insertion is broken by the SAT attack below, and fault-analysis-based placement (maximising output corruption, Rajendran et al. 2012) raises corruption but not SAT resistance` |
| 754 | `1aee17bf` | `Rule` | `SAT Attack` | `with an oracle and the locked netlist, find a distinguishing input pattern (DIP) with a miter on two key copies, query the oracle, add the I/O constraint to both copies and repeat until no DIP exists, then any satisfying key is correct (Subramanyan-Ray-Malik 2015); for random XOR locking the number of DIPs is small and the attack finishes in seconds on large benchmarks` |
| 755 | `dc00bb80` | `Rule` | `Point-Function Locks` | `SARLock flips the output only when the input equals the key and the key is wrong, so each DIP rules out exactly one wrong key and the attack needs 2**k - 1 DIPs for a k-bit key (machine-checked for k = 2..6: 3, 7, 15, 31, 63); Anti-SAT (Xie-Srivastava 2016) uses complementary blocks g and not g and also forces an exponential number of DIPs` |
| 756 | `6ef401b0` | `Rule` | `Locking with Low Error Rate and AppSAT` | `point-function locks make a wrong key almost correct (error rate 2**-k), so the approximate SAT attack (AppSAT) stops early with a key that has negligible output error even though it is not exact; combined schemes pair a point function with a high-corruption lock` |
| 757 | `571fc4c1` | `Rule` | `Stripped-Functionality Locking` | `SFLL-HD(h) strips the function on the inputs at Hamming distance h from the key and restores it with a key-dependent block, giving C(k, h) protected input patterns and a tunable tradeoff between SAT resistance and approximate-attack resistance` |
| 758 | `962b162c` | `Rule` | `Removal and Structural Attacks` | `point-function blocks are recognisable structurally (a large AND comparator) and can be removed by signal-probability-skew analysis; security claims therefore require evaluation against SAT, removal, bypass and machine-learning structural attacks` |
| 759 | `304e1a28` | `Rule` | `Precision Locking` | `a precision lock uses key bits to enable the accurate datapath (full adders, full multiplier columns) while a wrong key leaves an approximate datapath (for example the LOA lower part above) so the circuit works but at degraded accuracy; the achieved security is measured by the error metrics (ER, MED, WCE) of wrong keys and by whether a SAT attack with an error-bound constraint recovers a good key, and no standard security theorem is claimed for such schemes` |


#### P13.C09 Sequential and Datapath Synthesis Fallbacks  (leaves 760..767, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 760 | `8cd1e50e` | `Rule` | `Incompletely Specified State Minimisation` | `NP-hard (Pfleeger 1973); practical flow computes maximal compatibles by pairwise implied-pair tables, selects a closed minimal cover with branch and bound (exact STAMINA-style) or heuristic reduction, and verifies output equivalence on the specified behaviours` |
| 761 | `a5ebb7c6` | `Rule` | `State Assignment Heuristics` | `KISS and NOVA satisfy input-encoding constraints by embedding groups of states in subcubes, JEDI and MUSTANG minimise a weighted adjacency graph distance (fanin or fanout oriented), and one-hot encoding is the standard FPGA choice with shallow next-state logic` |
| 762 | `2a4dc85b` | `Rule` | `Register Retiming` | `minimum-period retiming solves W and D matrix constraints with shortest paths and feasibility checks (Leiserson-Saxe 1983, O(V*E*log V)); minimum-area retiming at a fixed period is a min-cost flow problem` |
| 763 | `b2bfaac9` | `Rule` | `Prefix Network Synthesis` | `graph-based and search-based heuristics build prefix adders under delay and area constraints (Zimmermann's timing-driven prefix synthesis, ETH thesis 1997, and the reinforcement-learning PrefixRL of Roy et al. 2021, which reports adders smaller than classical prefix baselines at equal delay) and are verified against the prefix operator associativity` |
| 764 | `1acee0cc` | `Rule` | `Compressor Tree Optimisation` | `three-greedy and delay-driven (TDM, Oklobdzija 1996) tree construction connects late-arriving bits to fast full adder inputs; integer linear programming finds minimum-compressor trees for FPGA generalised parallel counters (Kumm-Zipf)` |
| 765 | `8e25ab4a` | `Rule` | `Multiplier Architecture Choice` | `Booth radix-4 with Wallace or Dadda trees and a prefix final adder for general multipliers; array multipliers for regularity or small widths; constant coefficient multipliers by CSD shift-add networks; truncation for fixed-width outputs` |
| 766 | `50091b77` | `Rule` | `Bitwidth-Aware Synthesis` | `operand widths from range analysis let the tool prune unused partial products and carry chain stages, often saving more area than gate-level optimisation of full-width logic` |
| 767 | `37e815dc` | `Rule` | `Clock-Domain and Asynchronous Fallbacks` | `if synchronisers cannot be used (continuous-time interfaces), mutual-exclusion elements and handshake or dual-rail protocols replace sampling; Gray-code pointers plus two-flop synchronisers carry multi-bit counters across domains safely` |


#### P13.C10 Verification, Certification and Error Control  (leaves 768..775, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 768 | `dc24fac8` | `Rule` | `Miter-Based Equivalence Checking` | `two circuits are equivalent iff the xor-or miter over corresponding outputs is unsatisfiable; structural hashing and SAT sweeping reduce the miter to the difference cones before the final SAT call, and proof logs (DRAT, LRAT) certify the result (proof formats in M01)` |
| 769 | `4f857ef3` | `Rule` | `Random Simulation Detection Probability` | `if two circuits differ on a fraction q of inputs, N random vectors expose the difference with probability 1 - (1 - q)**N, so N = ln(1/delta)/q vectors give confidence 1 - delta; differences on exponentially few inputs (such as point functions) are invisible and need formal methods` |
| 770 | `be19c34e` | `Rule` | `Hard Miters` | `combinational equivalence of two different multiplier architectures defeats BDDs and CDCL solvers beyond small widths (runtime growing roughly exponentially with width even for 10 to 16 bits), because internal equivalences are few; algebraic rewriting or word-level BMDs are the fallback` |
| 771 | `582ccc1f` | `Rule` | `Algebraic Verification of Multipliers` | `the circuit is converted to polynomials over Z[x] with field relations x**2 = x for bits, gate polynomials are rewritten in reverse topological order by Groebner basis reduction and the specification polynomial a*b - sum 2**i z_i must reduce to zero (Kaufmann-Biere); works for array, Wallace and Dadda multipliers and needs extra work for Booth recoding` |
| 772 | `e7ed65f8` | `Rule` | `Schwartz-Zippel Identity Testing` | `two multilinear arithmetisations of Boolean functions that differ as polynomials of degree d differ at a random point of a field F with probability at least 1 - d/\|F\|, giving randomised equivalence tests for circuits (and BDD equivalence checks with random fingerprints)` |
| 773 | `3c48fdc2` | `Rule` | `Certified Optimality of Exact Synthesis` | `an UNSAT answer at size r - 1 with a checkable DRAT proof certifies that r gates are optimal; for two-level minimisation the lower-bound certificate is an independent set of minterms (no two covered by one prime)` |
| 774 | `4434b551` | `Rule` | `Certifying Approximate Circuits` | `report ER exactly by #SAT or BDD, WCE by SAT-bounded binary search, and mean metrics by BDD or sampling with Hoeffding intervals; approximate designs must state whether the metrics assume uniform random inputs, since real input distributions can change ER and bias by orders of magnitude` |
| 775 | `2eff54d6` | `Rule` | `Exhaustive Verification Limits` | `all 2**n inputs can be simulated for n up to about 32 on a CPU (4 billion patterns bit-parallel) and 40 on a GPU cluster; 32-bit adders have 2**64 input pairs, so adder verification relies on structure (prefix operator proofs) not enumeration` |


#### P13.C11 Failure Modes and Diagnostics  (leaves 776..792, 17 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Method: failure mode -> diagnostic -> remedy** | |
| 776 | `80d337a4` | `Row` | `Quine-McCluskey` | `prime table explosion (memory) -> count of terms at each combination pass growing above 10**6 -> switch to Espresso or implicit ZDD primes` |
| 777 | `2ccce9f3` | `Row` | `Espresso heuristic` | `cost stalls above optimum -> compare with exact covering on the reduced cyclic core, or with a different starting cover order -> run exact mode or random restarts` |
| 778 | `2c9b8143` | `Row` | `unate covering` | `branch and bound too slow -> gap between independent-set bound and best cover stays large -> add Gimpel reductions, LP bound or MaxSAT` |
| 779 | `8588091c` | `Row` | `BDD construction` | `node limit exceeded -> growth with each Apply, level widths exceeding 10**6 -> reorder (sifting), partition, switch to SAT or algebraic methods` |
| 780 | `49245c2a` | `Row` | `BDD for multiplier or hidden weighted bit` | `exponential size in every order -> sizes double per extra bit -> never use BDDs; use SAT, *BMD or algebraic methods` |
| 781 | `7142bab3` | `Row` | `AIG rewriting` | `node count stops decreasing -> repeated resyn2 reaches fixed point -> use structural choices (dch), deeper cuts, SAT-based resubstitution, or exact synthesis on small windows` |
| 782 | `afb4fd36` | `Row` | `SAT-based exact synthesis` | `timeouts for r above about 12 (5 inputs) or about 8 (6 inputs) -> UNSAT proof at r - 1 does not finish -> add fences and symmetry breaking, restrict topology, or accept a heuristic bound` |
| 783 | `709a2ed9` | `Row` | `approximate adder or multiplier` | `error much larger than the formula predicts -> inputs are not uniform (sparse or sign-extended operands) -> measure the error metrics on the real input trace` |
| 784 | `30dfad10` | `Row` | `speculative adder` | `rare but huge errors -> WCE of 2**n -> add detection and correction cycle, or choose the window w from the target error rate` |
| 785 | `e5209a5a` | `Row` | `stochastic computing` | `wrong products from correlated streams -> test self-AND density against p**2 -> use independent random sources or delay decorrelators` |
| 786 | `735040f3` | `Row` | `Kahan summation` | `no improvement over naive when a term exceeds the running sum -> compare with Neumaier or Sum2 on shuffled data -> use Neumaier, Sum2 or exact accumulators` |
| 787 | `b2489b33` | `Row` | `low-precision accumulation` | `stagnation when increments fall below half an ulp of the sum -> accumulated value stops growing -> use stochastic rounding, higher precision accumulator or block summation` |
| 788 | `7f3b4aa4` | `Row` | `fixed-point design` | `silent wraparound overflow -> compare against a floating-point golden model on stress vectors -> saturating arithmetic or more integer bits from range analysis` |
| 789 | `4b8794be` | `Row` | `SAT attack on a locked netlist` | `SARLock-type locks need 2**k DIPs -> DIP count grows linearly with oracle queries -> use AppSAT for an approximately correct key and evaluate the residual error rate` |
| 790 | `5676185d` | `Row` | `ripple or skip adder timing` | `static depth overstates delay (false paths) -> longest structural path exceeds the true sensitisable path -> use sensitisation-aware timing analysis` |
| 791 | `f805fe7a` | `Row` | `hazard-free two-level cover` | `no hazard-free cover exists for a multiple-input change (function hazard) -> required cube not contained in any implicant -> constrain input changes or add handshake` |
| 792 | `1e61b243` | `Row` | `metastability` | `synchroniser MTBF too low -> MTBF formula with resolution time -> add a flip-flop stage or lower the sampling rate` |


# 17. REGENERATION
Rebuild `.vbool` from `boolean-algebra-logic-circuits.md` whenever the embedded SHA-256 (§16.3) changes.
