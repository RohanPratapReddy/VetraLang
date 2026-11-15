Scope: Logic and proof (discrete counterpart): propositional logic (syntax, valuations, the 16 binary connectives, functional completeness, equivalence laws and tautology tables, normal forms NNF/CNF/DNF/ANF, Tseitin and Plaisted-Greenbaum encodings, cardinality encodings, Hilbert systems and the deduction theorem, soundness/completeness/compactness/interpolation, resolution and proof-complexity results, tableaux), first-order logic (syntax, Tarski semantics, quantifier laws with counterexamples, prenex and Skolem forms, Herbrand theory, unification, first-order resolution, completeness, compactness, Lowenheim-Skolem, Lindstrom, Godel incompleteness, undecidability and decidable fragments, classical theories and their decision complexity), natural deduction and sequent calculus (LK, LJ, cut elimination, subformula property, Kripke semantics, Heyting algebras, Glivenko, substructural and linear logic at definition level), proof techniques (induction in all standard forms, well-ordering, contradiction, contraposition, pigeonhole, extremal principle, infinite descent, double counting, invariants, diagonalisation, constructive versus non-constructive, worked checked examples), second-order and higher-order logic, modal logic (K, T, D, B, 4, 5, S4, S5, GL, frame correspondence, bisimulation, complexity), temporal logics (LTL, CTL, mu-calculus), SAT and SMT facts (DPLL, CDCL, complexity classes of fragments, Schaefer dichotomy, random k-SAT thresholds, DPLL(T), theory combination, decidable theories), simple type theory and Curry-Howard at definition level, proof theory and reverse-mathematics links (ordinal analysis, Goodstein, Ackermann), and a final part of fallback and approximation methods for when exact decision is infeasible (SAT pre/inprocessing, local search, incomplete and portfolio solvers, bounded model checking, SMT theory combination, proof-size control). Boolean algebra and circuits are in boolean-algebra-logic-circuits (M06) and automata and computability in automata-formal-languages (M07).

==================== PROPOSITIONAL LOGIC: SYNTAX, SEMANTICS AND CONNECTIVES ====================

Propositional Language and Valuations:
Formula Grammar: formulas over atoms P -> p \| (not A) \| (A and B) \| (A or B) \| (A implies B) \| (A iff B) \| true \| false (inductively generated; unique readability holds with parentheses or in Polish notation)
Valuation: a function v: P -> {0,1} extended uniquely to all formulas by the truth tables (the extension is unique by structural recursion on the unique-readability of formulas)
Satisfiable Formula: A is satisfiable iff some valuation v has v(A)=1; A is unsatisfiable iff none does
Tautology and Contradiction: A is a tautology (valid) iff v(A)=1 for every v; A is a contradiction iff v(A)=0 for every v; A is a tautology iff (not A) is unsatisfiable
Semantic Entailment: Gamma \|= A iff every valuation satisfying all of Gamma satisfies A; Gamma \|= A iff Gamma union {not A} is unsatisfiable
Logical Equivalence: A equiv B iff A and B have equal truth tables iff (A iff B) is a tautology iff A \|= B and B \|= A (a congruence: replacing a subformula by an equivalent one preserves equivalence)
Substitution Theorem: if A is a tautology and every atom p is replaced uniformly by a formula B_p then the result is a tautology (substitution instances of tautologies are tautologies; replacing non-uniformly is not allowed)
Truth Table Size: a formula with n distinct atoms has 2**n rows; deciding validity by truth tables costs O(2**n * size) time and is coNP-complete in general
Number of Truth Functions: there are 2**(2**n) distinct n-ary Boolean functions (2, 4, 16, 256, 65536 for n=0..4); every one is the truth function of some formula over n atoms
Satisfaction Counting: the number of satisfying valuations of an n-atom formula is between 0 and 2**n; counting them (#SAT) is #P-complete (Valiant) even for monotone 2-CNF
Monotonicity of Entailment: if Gamma \|= A and Gamma is a subset of Delta then Delta \|= A (classical logic is monotone; non-monotonic logics drop this)
Deduction Theorem Semantic Form: Gamma union {A} \|= B iff Gamma \|= (A implies B)
Compactness Statement: Gamma is satisfiable iff every finite subset of Gamma is satisfiable (propositional compactness; proof by Tychonoff on {0,1}**P or by Lindenbaum extension)
Finite Entailment Form of Compactness: Gamma \|= A iff some finite subset Gamma_0 of Gamma has Gamma_0 \|= A
Lindenbaum Lemma: every consistent set of propositional formulas extends to a maximal consistent set, which determines a valuation (Zorn for uncountable atom sets, enumeration for countable)
Interpolation Theorem Propositional: if A \|= B then there is C using only atoms common to A and B with A \|= C and C \|= B (Craig; C is A with its non-common atoms existentially quantified out; with no common atoms C is true or false; checked on the standard worked pair and on 100+ random pairs)
Beth Definability Propositional: an atom implicitly defined by a theory is explicitly definable by a formula in the remaining atoms (a corollary of interpolation)
Duality Principle: replacing and by or, or by and, true by false, false by true in a formula without implies/iff gives the dual A*, and A* equiv not A[p -> not p]; if A equiv B then A* equiv B*
Self-Duality: a formula A is self-dual iff A* equiv A (examples: p, not p, majority of three atoms, p xor q xor r)
Propositional Logic Decision Complexity: SAT is NP-complete (Cook-Levin), TAUT is coNP-complete, equivalence of two formulas is coNP-complete, model checking one valuation is in P (linear time, formula-value problem is NC1-complete)

Binary Connectives and Functional Completeness:
| expression | result |
|---|---|
| **The 16 binary connectives** | |
| constant false and true | 0 and 1 (arity 0 viewed as binary: rows 0000 and 1111) |
| and (conjunction) | row (p,q)=(11,10,01,00) -> 1000 |
| or (disjunction) | 1110 |
| implies | 1011 |
| converse implies (q implies p) | 1101 |
| iff (biconditional) | 1001 |
| xor (exclusive or, p != q) | 0110 |
| nand (Sheffer stroke) | 0111 |
| nor (Peirce arrow) | 0001 |
| p and not q (nonimplication) | 0100 |
| q and not p (converse nonimplication) | 0010 |
| projections p, q and negations not p, not q | 1100, 1010, 0011, 0101 |
| **Functional completeness (machine-checked by closure on 2 variables)** | |
| {not, and} | complete |
| {not, or} | complete |
| {not, implies} | complete |
| {nand} | complete (not p = p nand p, p and q = not(p nand q)) |
| {nor} | complete (dual of nand) |
| {implies, false} | complete (not p = p implies false, p or q = (p implies q) implies q) |
| {and, xor, true} | complete (Zhegalkin/ANF basis: not p = p xor true) |
| {and, or} | not complete (all such functions are monotone and fix 1,...,1) |
| {xor, iff, constants} | not complete (all functions are affine over GF(2)) |
| {implies} alone | not complete (every composed function maps all-true to true) |
| {and, xor} without constants | not complete (preserves the all-zero input) |
| **Post classification** | |
| Post's criterion | a set of Boolean functions is complete iff it contains a non-0-preserving, a non-1-preserving, a non-monotone, a non-affine and a non-self-dual function |
| Number of Post classes | 5 maximal clones T0, T1, M, L, D (0-preserving, 1-preserving, monotone, linear, self-dual); Post lattice is countably infinite |
| Minimal complete single functions | exactly nand and nor among binary functions (Sheffer functions); there are more among ternary functions |

Equivalence Laws Table:
| expression | result |
|---|---|
| **Basic algebraic laws (all verified by truth table)** | |
| Commutativity | p and q equiv q and p; p or q equiv q or p; p iff q equiv q iff p; p xor q equiv q xor p |
| Associativity | (p and q) and r equiv p and (q and r); same for or, iff, xor; implies is NOT associative |
| Idempotence | p and p equiv p; p or p equiv p |
| Identity | p and true equiv p; p or false equiv p |
| Domination | p and false equiv false; p or true equiv true |
| Complement | p and not p equiv false; p or not p equiv true |
| Double negation | not not p equiv p (classical; fails intuitionistically) |
| Absorption | p or (p and q) equiv p; p and (p or q) equiv p |
| Distributivity of and over or | p and (q or r) equiv (p and q) or (p and r) |
| Distributivity of or over and | p or (q and r) equiv (p or q) and (p or r) |
| De Morgan for and | not (p and q) equiv (not p) or (not q) |
| De Morgan for or | not (p or q) equiv (not p) and (not q) |
| **Implication and biconditional** | |
| Material implication | p implies q equiv (not p) or q |
| Contraposition | p implies q equiv (not q) implies (not p) |
| Negated implication | not (p implies q) equiv p and not q |
| Exportation | (p and q) implies r equiv p implies (q implies r) |
| Distribution of implies over and (right) | p implies (q and r) equiv (p implies q) and (p implies r) |
| Distribution of implies over or (left) | (p or q) implies r equiv (p implies r) and (q implies r) |
| Implication with or on the right | p implies (q or r) equiv (p implies q) or (p implies r) (classically valid, both equal (not p) or q or r; not intuitionistically valid) |
| Implication with and on the left | (p and q) implies r equiv (p implies r) or (q implies r) (classically valid, both equal (not p) or (not q) or r; not intuitionistically valid) |
| Biconditional as two implications | p iff q equiv (p implies q) and (q implies p) |
| Biconditional as DNF | p iff q equiv (p and q) or (not p and not q) |
| Negated biconditional | not (p iff q) equiv p xor q equiv (p iff not q) |
| iff associativity | (p iff q) iff r equiv p iff (q iff r) |
| xor associativity | (p xor q) xor r equiv p xor (q xor r) (parity of three) |
| and distributes over xor | p and (q xor r) equiv (p and q) xor (p and r) |
| If-then-else | ite(p,q,r) equiv (p and q) or (not p and r) equiv (p implies q) and (p or r) |
| Shannon expansion | f equiv (p and f[p->true]) or (not p and f[p->false]) |
| Linearity (Dummett) | (p implies q) or (q implies p) is a classical tautology (not intuitionistic; valid in Godel-Dummett logic LC) |
| **Non-equivalences (counterexamples)** | |
| implies not associative | (p implies q) implies r not equiv p implies (q implies r) (take p=q=r=0: left 0, right 1) |
| implies not commutative | p implies q not equiv q implies p |
| converse error | p implies q does not entail q implies p (affirming the consequent, valuation p=0,q=1) |
| inverse error | p implies q does not entail (not p) implies (not q) (denying the antecedent) |

Tautologies and Rules of Inference:
| expression | result |
|---|---|
| **Valid argument forms (machine-checked tautologies)** | |
| Modus ponens | p, p implies q \|= q |
| Modus tollens | p implies q, not q \|= not p |
| Hypothetical syllogism | (p implies q) and (q implies r) implies (p implies r) |
| Disjunctive syllogism | p or q, not p \|= q |
| Resolution rule | (p or q) and (not p or r) implies (q or r) |
| Constructive dilemma | (p implies r) and (q implies r) and (p or q) implies r |
| Proof by cases | p or q, p implies r, q implies r \|= r |
| Ex falso quodlibet | (p and not p) implies q (explosion; fails in paraconsistent logics) |
| Addition and simplification | p implies (p or q); (p and q) implies p |
| Conjunction introduction | p, q \|= p and q |
| Reductio ad absurdum | (not p implies false) implies p (classical; intuitionistic only gives (p implies false) implies not p) |
| Law of excluded middle | p or not p (classical tautology, not intuitionistic) |
| Peirce's law | ((p implies q) implies p) implies p (classical, not intuitionistic; implies LEM given ex falso) |
| Weakening axiom | p implies (q implies p) |
| Distribution axiom | (p implies (q implies r)) implies ((p implies q) implies (p implies r)) |
| Contraposition axiom | (not q implies not p) implies (p implies q) |
| Law of the contrapositive for iff | (p iff q) iff (not p iff not q) |
| Clavius | (not p implies p) implies p |
| Pseudo-Scotus | not p implies (p implies q) |
| Conditional proof | from Gamma, p \|= q infer Gamma \|= p implies q |
| Classical axiom equivalence | over intuitionistic propositional logic adding any one of excluded middle, double negation elimination, Peirce's law or Clavius' law (not p implies p) implies p yields classical logic |
| **Fallacies (invalid forms; counterexample valuations)** | |
| Affirming the consequent | p implies q, q does not entail p (p=0,q=1) |
| Denying the antecedent | p implies q, not p does not entail not q (p=0,q=1) |
| Undistributed disjunction | p or q, p does not entail not q (p=q=1) |
| Quantifier shift fallacy | forall x exists y R(x,y) does not entail exists y forall x R(x,y) (checked on a 2-element domain) |

Normal Forms and Encodings:
Negation Normal Form: NNF has negation only on atoms and connectives and, or only; obtained by De Morgan and double negation in linear time if implies and iff have been eliminated, but eliminating nested iff/xor can square the size repeatedly (exponential in nesting depth)
Conjunctive Normal Form: CNF is a conjunction of clauses (disjunctions of literals); every formula is equivalent to a CNF and to a DNF (from the truth table, canonical forms have up to 2**n terms)
Disjunctive Normal Form: DNF is a disjunction of terms (conjunctions of literals); DNF satisfiability is trivial (linear), DNF validity is coNP-complete (dual of CNF)
Canonical Forms: the canonical DNF has one minterm per satisfying valuation and the canonical CNF one maxterm per falsifying valuation (up to 2**n of each; the minimal forms are in boolean-algebra-logic-circuits M06)
Algebraic Normal Form: ANF (Zhegalkin polynomial) writes f uniquely as xor of and-monomials, f = a_0 xor a_1 x_1 xor ... xor a_12 x_1 x_2 xor ..., with 2**n coefficients obtained by the Moebius transform (butterfly, n*2**(n-1) xors)
Exponential Blowup Example: (x_1 and y_1) or ... or (x_n and y_n) has only equivalent CNFs with at least 2**n clauses, the distributed CNF has exactly 2**n clauses of width n (checked n<=8; minimal CNF is the same since all are prime implicates)
Parity Needs 2**(n-1) Clauses: any CNF or DNF for the parity of n variables needs at least 2**(n-1) clauses or terms of width n (each falsifying assignment needs its own full-width clause; checked for n<=6)
Tseitin Transformation: replace each subformula by a fresh variable and add its defining clauses; AND gate o = a and b gives (not o or a)(not o or b)(o or not a or not b) (3 clauses), OR gives 3 clauses, XOR and IFF give 4 clauses of width 3, NOT needs no variable; result is equisatisfiable, linear size, and the models of the CNF correspond one-to-one with the models of the formula (checked by model counting)
Plaisted-Greenbaum Transformation: define each subformula only in the direction of its polarity (positive occurrence needs only o implies definition), halving gate clauses (AND positive: 2 clauses; the standard DNF example has 6 clauses versus 10 for full Tseitin); equisatisfiable but not model-count preserving
Clause Splitting to 3-CNF: a clause (l_1 or ... or l_k) with k>3 becomes k-2 clauses of width 3 using k-3 fresh variables, (l_1 or l_2 or y_1) and (not y_1 or l_3 or y_2) and ... and (not y_(k-3) or l_(k-1) or l_k) (equisatisfiable, projected models preserved; checked k=4..8)
CNF to 2-CNF Impossibility: 2-CNF formulas define exactly the sets of assignments closed under the majority operation (median-closed), so 3-clauses cannot in general be encoded in 2-CNF without extra structure
Horn Characterisation: a set of assignments is definable by a Horn CNF iff it is closed under coordinatewise and (meet); dual-Horn iff closed under or; affine (XOR-SAT) iff closed under x xor y xor z; bijunctive (2-CNF) iff closed under majority
Shannon Cofactor Decomposition: f = (x and f_x) or (not x and f_not-x); iterating gives the BDD of M06; the decision tree has depth at most n and at most 2**(n+1)-1 nodes
At-Most-One Pairwise Encoding: n variables need n(n-1)/2 binary clauses (not x_i or not x_j), no auxiliary variables
At-Most-One Sequential Counter: Sinz encoding uses n-1 auxiliary variables and 3n-4 clauses (n>=3) (verified by projection for n=2..7)
At-Most-k Sequential Counter: Sinz encoding of sum x_i <= k uses (n-1)k auxiliary variables and 2nk + n - 3k - 1 clauses (formula verified for (n,k) in {(4,2),(5,2),(5,3),(6,2)}, projection checked where feasible)
At-Most-One Binary Encoding: n*ceil(log2 n) binary clauses with ceil(log2 n) auxiliary variables (x_i implies the bit pattern of i); weaker propagation than pairwise or sequential encodings
Cardinality Network Sizes: sorting-network based encodings (Batcher odd-even merge) use O(n*log**2 n) clauses and variables, totalizer encodings use O(n log n) variables and O(n**2) clauses for general bounds, product encoding for at-most-one uses about 2n + 4*sqrt(n) clauses
XOR Chain Encoding: a parity constraint on k variables needs 2**(k-1) clauses of width k directly; a chain of k-1 binary xor gates with k-2 auxiliary variables and 4 clauses per gate needs 4(k-1) clauses and is the standard encoding
Pseudo-Boolean to CNF Translations: a pseudo-Boolean constraint sum a_i x_i <= b can be encoded via BDD, adder or sorting-network translation; the BDD translation can be exponential in size but is arc-consistent, adder encodings are polynomial but weaker in propagation

Hilbert-Style Proof Systems:
Lukasiewicz Axioms: A1 p implies (q implies p); A2 (p implies (q implies r)) implies ((p implies q) implies (p implies r)); A3 (not q implies not p) implies (p implies q); rule modus ponens (sound and complete for implication-negation formulas; all three axioms verified as tautologies)
Mendelson A3 Variant: (not q implies not p) implies ((not q implies p) implies q) replaces A3 and gives an equivalent complete system (verified as tautology)
Identity Derivation: p implies p is derived in 5 steps from A1, A2 and MP (A1 instance, A2 instance, MP, A1 instance, MP; the proof checker validates each line)
Deduction Theorem: Gamma, A \|- B iff Gamma \|- A implies B, by induction on proof length using A1 and A2 (for first-order logic with generalisation: only if generalisation was not applied to a variable free in A)
Hilbert Proof Length Translation: the deduction-theorem translation turns an n-line proof of B from Gamma, A into a proof of A implies B with O(n) lines (at most 5 lines per original line); Frege systems with different finite complete sets of sound rules polynomially simulate each other (Cook-Reckhow)
Single Axiom Systems: complete one-axiom bases exist for implication-negation (Meredith 1953) and for the Sheffer stroke (Nicod 1917) with one or two rules
Positive and Minimal Logics: implication-only logic with axioms A1, A2 and modus ponens is the positive implicational (intuitionistic) fragment; adding Peirce's law gives classical implicational logic; adding ex falso gives intuitionistic logic with false
Strong Soundness and Completeness Propositional: Gamma \|- A iff Gamma \|= A for Hilbert, natural deduction, sequent and tableau systems (Post 1921 weak completeness, Kalmar 1935 proof by tautology induction)
Kalmar Lemma: for any valuation v, the literals true under v prove the formula A if v(A)=1 and prove not A if v(A)=0 (induction on A; basis of Kalmar's completeness proof)
Consistency Equivalence: a set Gamma is consistent iff it is satisfiable (completeness in model-existence form), Gamma \|- A iff Gamma union {not A} is inconsistent
Cook-Reckhow Theorem: NP = coNP iff there is a propositional proof system in which every tautology has a polynomial-size proof; no superpolynomial lower bound for Frege systems is known

Resolution and Proof Complexity:
Resolution Rule: from clauses (A or p) and (B or not p) derive the resolvent (A or B); it is sound and refutation-complete for CNF (a CNF is unsatisfiable iff the empty clause is derivable; machine-checked by saturation against brute force on 200 random CNFs)
Resolution Refutation as DAG: a refutation is a DAG whose leaves are input clauses and whose root is the empty clause; its size is the number of clauses, its width the largest clause size, its space the maximum number of clauses held in memory
Davis-Putnam Variable Elimination: replace all clauses containing x or not x by all non-tautological resolvents on x; preserves satisfiability; a step can turn p+q clauses into p*q, but at most 3**n distinct clauses exist over n variables so memory is at most exponential (equisatisfiability machine-checked on 200 random 3-CNFs)
Unit Resolution: resolution where one parent is a unit clause; refutation-complete exactly for Horn formulas (linear time with counters); unit propagation = boolean constraint propagation
Subsumption: clause C subsumes D if C is a subset of D, then D can be deleted without changing satisfiability; self-subsuming resolution strengthens D to D minus a literal
Pure Literal Rule: if a literal occurs with only one polarity, setting it true is safe (deleting its clauses); not needed for completeness of DPLL
Tree-Like versus DAG Resolution: a DPLL run on an unsatisfiable CNF is a tree-like resolution refutation and conversely; tree-like resolution is exponentially weaker than DAG resolution (Ben-Sasson, Impagliazzo, Wigderson)
Regular Resolution: no variable is resolved twice on any root-to-leaf path; it is exponentially separated from general resolution (Alekhnovich, Johannsen, Pitassi, Urquhart)
Pigeonhole Formula PHP: n+1 pigeons in n holes has variables p_(i,j), n+1 clauses (each pigeon somewhere) and n*C(n+1,2) conflict clauses, n(n+1) variables, unsatisfiable (clause count formula and unsatisfiability machine-checked for n=1..4)
Haken Pigeonhole Bound: every resolution refutation of PHP with n+1 pigeons and n holes has size 2**(Omega(n)) (Haken 1985)
Tseitin Formulas on Expanders: parity formulas on a bounded-degree expander with odd total charge need resolution size 2**(Omega(n)) (Urquhart 1987), while they have polynomial proofs over GF(2) (Gaussian elimination)
Random k-CNF Resolution Bound: a random k-CNF (k>=3) with m = Delta*n clauses and Delta a large enough constant is unsatisfiable with high probability and needs resolution size 2**(Omega(n)) (Chvatal-Szemeredi 1988)
Ben-Sasson-Wigderson Width-Size: if F on n variables has initial width w_F and minimum refutation width w then every resolution refutation has size S >= exp(Omega((w - w_F)**2 / n)); tree-like refutations satisfy S >= 2**(w - w_F)
Resolution Width and Space: refutation width is at most the clause space (Atserias-Dalmau); space lower bounds follow from width lower bounds for PHP and Tseitin
CDCL Simulates Resolution: CDCL with non-deterministic decisions and restarts polynomially simulates general resolution (Pipatsrisawat-Darwiche 2011, Atserias-Fichte-Thurley 2011); deterministic heuristics are only known to simulate with specific assumptions
Cutting Planes: integer-linear proofs from constraints sum a_i x_i >= b with division and addition; PHP has polynomial-size cutting planes proofs, exponential lower bounds are known for monotone-interpolation formulas (Pudlak 1997)
Frege Systems: Hilbert-style systems with finite complete sound rule sets; PHP has polynomial-size Frege proofs (Buss 1987); no superpolynomial lower bound for general Frege is known
Bounded-Depth Frege: PHP needs exponential size for constant-depth Frege (Ajtai 1988; Pitassi-Beame-Impagliazzo and Krajicek-Pudlak-Woods exponential bound)
Extended Frege: Frege plus the extension rule p <-> A with fresh p; p-simulates all known standard propositional proof systems, lower bounds are open
Nullstellensatz and Polynomial Calculus: clauses are encoded as polynomials and refuted by ideal membership; PHP needs polynomial calculus degree Omega(n) over every field (Razborov 1998), hence exponential size by the size-degree relation of Impagliazzo-Pudlak-Sgall
Cook-Reckhow Simulation Order: Extended Frege p-simulates Frege which p-simulates cutting planes with small coefficients, which p-simulates resolution and tree-like systems; truth tables are exponential in all of them
Tableau Method Propositional: signed formulas, alpha rules (T and, F or, F implies, T not, F not) and beta rules (F and, T or, T implies) build a binary tree; a branch closes on T p and F p; a formula is valid iff the tableau of F A closes, the method is a cut-free sequent calculus in tree form
Hintikka Set: a saturated, non-contradictory set of signed formulas is satisfiable; every open complete branch yields a countermodel (basis of the tableau completeness proof)
Resolution Search Space: saturation by resolution is exponential in the number of variables (at most 3**n distinct clauses), DPLL on n variables has at most 2**n leaves

==================== FIRST-ORDER LOGIC: SYNTAX, SEMANTICS, THEORY AND DECIDABILITY ====================

First-Order Syntax and Semantics:
Signature and Terms: a signature lists constant, function (with arity) and relation (with arity) symbols; terms are variables, constants and f(t_1,...,t_n); atomic formulas are R(t_1,...,t_n) and t_1 = t_2
Formulas and Binding: formulas close atoms under not, and, or, implies, iff, forall x, exists x; an occurrence of x is bound by the nearest enclosing quantifier on x, otherwise free; a sentence has no free variables
Capture-Avoiding Substitution: A[x := t] replaces free x by t after renaming bound variables of A that occur in t; alpha-equivalent formulas (bound renaming) are logically equivalent
Structure: M = (D, interpretations) with a non-empty domain D (the non-empty-domain convention makes forall x P implies exists x P valid; it fails over an empty domain)
Tarski Satisfaction: M, s \|= forall x A iff M, s[x := d] \|= A for all d in D; exists x A iff for some d; relations and functions interpreted directly; equality interpreted as identity
Satisfiability and Validity: a sentence is valid iff true in every structure, satisfiable iff true in some; Gamma \|= A as in the propositional case; A is valid iff not A is unsatisfiable
Elementary Equivalence and Isomorphism: isomorphic structures are elementarily equivalent (satisfy the same sentences); the converse holds for finite structures only (Th(M) determines finite M up to isomorphism)
Theory and Model Class: Th(M) is the set of sentences true in M, a theory is a deductively closed set of sentences, Mod(T) its models; T is complete if T \|- A or T \|- not A for every sentence A
Many-Sorted Logic: domains split into sorts, each symbol has a sorted type; reducible to one-sorted logic with unary sort predicates, preserving completeness and compactness
Equality Axioms: reflexivity, substitutivity for functions and relations (Leibniz); in logic without equality an equivalence-relation congruence quotient yields a normal model
Skolem Function: eliminate exists y by a fresh function symbol of the universally quantified variables to its left; the Skolemised formula is equisatisfiable (not equivalent) and needs the axiom of choice for infinite domains in general
Expansion by Definitions: adding a defined symbol with a defining sentence is conservative (every sentence of the old language provable afterwards was provable before)
Trakhtenbrot Theorem: the set of first-order sentences having a finite model is recursively enumerable but not decidable, so finite validity is not recursively enumerable and no completeness theorem holds for finite structures

Quantifier Laws Table:
| expression | result |
|---|---|
| **Valid equivalences and implications (machine-checked on domains of size at most 3)** | |
| Negation of forall | not forall x A equiv exists x not A |
| Negation of exists | not exists x A equiv forall x not A |
| forall distributes over and | forall x (A and B) equiv (forall x A) and (forall x B) |
| exists distributes over or | exists x (A or B) equiv (exists x A) or (exists x B) |
| forall over or (one side) | forall x (A or B) implies (forall x A) or exists x B; if x is not free in A then forall x (A or B) equiv A or forall x B |
| exists over and (one side) | exists x (A and B) equiv A and exists x B if x not free in A; in general exists x (A and B) implies (exists x A) and (exists x B) |
| forall over implies | forall x (A implies B) equiv A implies forall x B if x not free in A |
| exists over implies | exists x (A implies B) equiv A implies exists x B if x not free in A (needs non-empty domain) |
| Antecedent quantifier flip | forall x (A implies B) equiv (exists x A) implies B if x not free in B; exists x (A implies B) equiv (forall x A) implies B if x not free in B |
| Monotonicity of forall | forall x (A implies B) implies (forall x A implies forall x B) |
| Monotonicity of exists | forall x (A implies B) implies (exists x A implies exists x B) |
| Union of universals | (forall x A) or (forall x B) implies forall x (A or B) |
| Instantiation | forall x A implies A[x := t]; A[x := t] implies exists x A (t substitutable) |
| Non-empty domain | forall x A implies exists x A |
| Quantifier swap | exists x forall y R(x,y) implies forall y exists x R(x,y) (valid); the converse is invalid (2-element counterexample R = identity) |
| Same-kind swap | forall x forall y A equiv forall y forall x A; exists x exists y A equiv exists y exists x A |
| Drinker paradox | exists x (P(x) implies forall y P(y)) (valid in every non-empty domain) |
| Vacuous quantification | forall x A equiv A and exists x A equiv A when x is not free in A (non-empty domain) |
| **Invalid converses (counterexamples found by search on 2 elements)** | |
| exists over and converse | (exists x A) and (exists x B) does not imply exists x (A and B) |
| forall over or converse | forall x (A or B) does not imply (forall x A) or (forall x B) |
| forall implies converse | (forall x A implies forall x B) does not imply forall x (A implies B) |
| Infinite-only sentences | forall x exists y R(x,y) and irreflexive R and transitive R has no finite model (checked: none on 1 to 4 elements) but has an infinite one (the order < on N) |

Normal Forms and Herbrand Theory:
Prenex Normal Form: every formula is equivalent to Q_1 x_1 ... Q_n x_n M with M quantifier-free (rename bound variables apart, eliminate implies and iff, pull quantifiers out with the laws above); the prefix is not unique and its alternation depth depends on the order of extraction
Skolem Normal Form: from prenex form eliminate each exists by a Skolem function of the preceding universals; A is satisfiable iff its universal Skolem form A_s is satisfiable, and A_s \|= A but not conversely (equisatisfiable, not equivalent)
Herbrand Universe and Base: the Herbrand universe is the set of ground terms (with one constant added if none exists); the Herbrand base is the set of ground atoms; a Herbrand interpretation assigns truth values to the base
Herbrand Theorem: a universal sentence (Skolem form) is unsatisfiable iff some finite set of ground instances of its matrix is propositionally unsatisfiable (via compactness; basis of resolution and of the Gilmore, Davis-Putnam, tableau methods)
Herbrand Expansion Complexity: the shortest unsatisfiable set of ground instances can be non-elementary larger than the original proof size (cut elimination cost)
Isomorphism Counting Remark: a first-order theory in a finite signature has only finitely many models of each finite size up to isomorphism, and a complete theory with an infinite model has models of all infinite sizes by upward Lowenheim-Skolem
Herbrand's Theorem for Exists Formulas: a prenex sentence exists x_1...x_n A (A quantifier-free) is valid iff a finite disjunction of its ground instances is a propositional tautology (dual form; Herbrand 1930)
Gentzen Midsequent Theorem: a provable prenex sentence has a cut-free LK proof with a propositional midsequent separating propositional rules from quantifier rules

Unification and First-Order Resolution:
Unifier and MGU: a unifier of terms s, t is a substitution sigma with s sigma = t sigma; a most general unifier (mgu) exists iff a unifier exists and is unique up to variable renaming (Robinson 1965)
Robinson Unification Algorithm: decompose f(s_1..)=f(t_1..), clash on distinct function symbols fails, eliminate variable x = t if x not in t (occurs check), else fail; correct but exponential in the worst case on tree representation
Unification Complexity: linear-time unification exists (Paterson-Wegman 1978, Martelli-Montanari near-linear) on DAG representation; the fully expanded mgu of x_(i+1) = f(x_i, x_i), i<n has 2**(n+1)-1 nodes while the shared representation has n bindings (machine-checked n=10)
Occurs Check: x = f(x) has no finite unifier; Prolog systems omit the check by default and can build cyclic terms (unsound unless sound-unification is enabled)
Unification Examples: f(x, g(y)) = f(h(z), w) has mgu {x := h(z), w := g(y)}; f(x, x) = f(a, b) fails (clash a, b) (both checked)
First-Order Resolution: from clauses (A or L) and (B or not L') with sigma = mgu(L, L') derive (A or B) sigma, after renaming apart; with factoring it is sound and refutation-complete (Robinson)
Factoring Necessity: factoring (unifying two literals of one clause) is needed for completeness: {P(x) or P(y), not P(u) or not P(v)} cannot be refuted by binary resolution alone since every resolvent has two literals
Resolution Refinements: ordered resolution (literals maximal in an order), hyper-resolution, semantic resolution, SLD resolution (Horn clauses, complete for definite programs) and set-of-support are complete restrictions; linear resolution is complete for first-order logic; paramodulation handles equality
Superposition Calculus: ordered paramodulation with term orderings (KBO, LPO) is refutation-complete for first-order logic with equality (Bachmair-Ganzinger); basis of E and Vampire provers
Lifting Lemma: any ground resolution step lifts to a first-order step with an mgu (key lemma in completeness of first-order resolution via Herbrand)
Knuth-Bendix Completion: orient equations by a reduction ordering into rewrite rules and add critical pairs until confluent; terminates only for some equational theories (word problem for finitely presented groups is undecidable in general)
Church-Rosser and Confluence: a rewriting system is confluent iff locally confluent when terminating (Newman's lemma)
Horn Clause Logic Programming: SLD resolution over definite Horn clauses computes the least Herbrand model; satisfiability of Horn clauses with function symbols is undecidable (Turing complete); function-free Datalog is EXPTIME-complete in combined and P-complete in data complexity

Completeness and Model-Theoretic Theorems:
Godel Completeness Theorem: Gamma \|- A iff Gamma \|= A for first-order logic (Godel 1929, Henkin 1949 proof by constant witnesses and maximal consistent extensions)
Compactness Theorem FOL: a set of first-order sentences has a model iff every finite subset has a model (consequence of completeness or of Los' ultraproduct theorem)
Downward Lowenheim-Skolem: a satisfiable theory in a countable language has a countable model; generally a structure of size kappa has an elementary substructure of every infinite size lambda with card(L) <= lambda <= kappa
Upward Lowenheim-Skolem: a theory with an infinite model has models of every infinite cardinality kappa >= card(L) (via compactness with kappa new constants)
Skolem Paradox: ZFC if consistent has a countable model although it proves the existence of uncountable sets (uncountable inside the model, not externally)
Lindstrom Theorem: first-order logic is the strongest abstract logic with the compactness theorem and the downward Lowenheim-Skolem property (for countable signatures)
Tarski-Vaught Test: a substructure N of M is elementary iff every formula with parameters from N that has a witness in M has a witness in N
Los Ultraproduct Theorem: an ultraproduct product M_i / U satisfies A iff {i : M_i \|= A} is in U; gives compactness and non-standard models
Non-Standard Models: any theory with arbitrarily large finite models has an infinite model; every countable non-standard model of PA has order type N + Z*Q (a copy of Z for each rational)
Categoricity Theorems: Los-Vaught test (a theory with no finite models, categorical in some infinite cardinal kappa >= card(L), is complete) and Morley's theorem (countable language: categorical in one uncountable cardinal implies categorical in all)
Example Categorical Theories: dense linear orders without endpoints (aleph_0-categorical, Cantor), algebraically closed fields of fixed characteristic (categorical in every uncountable cardinal, Steinitz), vector spaces over a fixed field, the pure theory of an infinite set (categorical in all infinite cardinals)
Quantifier Elimination: theories with QE include dense linear orders, algebraically closed fields, real closed fields (Tarski-Seidenberg), Presburger arithmetic in the language with divisibility predicates and constants, and the theory of infinite sets
Interpolation First-Order: Craig interpolation holds for first-order logic (interpolant in the common non-logical symbols); Beth definability and Robinson consistency follow
Ehrenfeucht-Fraisse Games: the duplicator wins the n-round game on A, B iff A and B satisfy the same sentences of quantifier rank at most n; used to show parity, connectivity and graph evenness are not first-order definable on finite structures
Locality Theorems: Hanf and Gaifman locality bound first-order definability by neighbourhoods of bounded radius, so reachability and connectivity are not first-order definable on finite graphs
Finite Model Property: a theory has the FMP if every satisfiable sentence has a finite model; fails for first-order logic (an axiom of infinity has only infinite models) and holds for monadic first-order logic, Bernays-Schonfinkel-Ramsey, and modal K
Cantor Back-and-Forth Theorem: countable dense linear orders without endpoints are pairwise isomorphic (back-and-forth) and the theory is complete and decidable
Beth Definability Theorem: a relation implicitly defined in a theory is explicitly definable by a formula (from Craig interpolation)
Robinson Joint Consistency: if T is a complete theory in L_1 intersect L_2, T_1 contains T and is consistent in L_1, T_2 contains T and is consistent in L_2, then T_1 union T_2 is consistent
Non-Axiomatisable Classes: by compactness the classes of finite groups, of connected graphs, of well-orders and of torsion groups are not first-order axiomatisable, while the classes of infinite fields and of fields of characteristic zero are

Incompleteness, Undecidability and Decidable Fragments:
Church-Turing Undecidability of Validity: first-order validity is recursively enumerable (completeness plus proof enumeration) but not decidable (Church 1936, Turing 1936); it is Sigma_1-complete
Godel First Incompleteness: every consistent, effectively axiomatised theory that interprets Robinson arithmetic Q has a true but unprovable sentence (Godel with omega-consistency; Rosser with simple consistency)
Godel Second Incompleteness: such a theory T (satisfying Hilbert-Bernays-Lob derivability conditions) cannot prove Con(T)
Hilbert-Bernays-Lob Derivability Conditions: (D1) T \|- A implies T \|- Prov_T(A); (D2) T \|- Prov(A implies B) implies (Prov(A) implies Prov(B)); (D3) T \|- Prov(A) implies Prov(Prov(A))
Lob Theorem: if T \|- Prov_T(A) implies A then T \|- A (modal form: box(box p implies p) implies box p, the axiom of GL)
Tarski Undefinability: truth in the standard model of arithmetic is not definable by an arithmetic formula; arithmetic truth is not even in the arithmetical hierarchy
Robinson Arithmetic Q: seven axioms (successor injective, zero not a successor, every non-zero is a successor, recursive definitions of + and *) with no induction; finitely axiomatised, essentially undecidable
Peano Arithmetic: Q plus the induction schema for all first-order formulas; second-order PA with the full induction axiom is categorical (Dedekind) but has no complete proof calculus
Gentzen Consistency Proof: PA is consistent by transfinite induction up to epsilon_0 (quantifier-free induction below epsilon_0 within primitive recursive arithmetic); the proof-theoretic ordinal of PA is epsilon_0
Goodstein Theorem: every Goodstein sequence reaches 0 (provable in ZFC); it is not provable in PA (Kirby-Paris 1982); G(3) = 3, 3, 3, 2, 1, 0 and G(4) starts 4, 26, 41, 60, 83, 109, ... (computed)
Paris-Harrington Principle: a finite Ramsey statement true in the standard model but unprovable in PA (Paris-Harrington 1977); Kruskal's tree theorem and Friedman's finite forms are unprovable in stronger systems
Ackermann Function: A(0,n) = n+1, A(m+1,0) = A(m,1), A(m+1,n+1) = A(m, A(m+1,n)); computable and total but not primitive recursive; A(1,n) = n+2, A(2,n) = 2n+3, A(3,n) = 2**(n+3)-3 (A(3,0..3) = 5, 13, 29, 61 and A(4,0) = 13 checked)
Rice and Halting Links: the set of Godel numbers of provable sentences of a consistent theory is r.e. and creative; Rice's theorem for programs is in the automata and computability catalog
Decidable Prefix and Fragment Classes: the Bernays-Schonfinkel-Ramsey class exists* forall* (NEXPTIME-complete, with equality), the Ackermann class exists* forall exists* (relational, with equality), the Godel class exists* forall**2 exists* without equality (Godel, Kalmar, Schutte), the monadic class (Lowenheim 1915, NEXPTIME-complete), the two-variable fragment FO2 (Mortimer 1975, NEXPTIME-complete by Gradel-Kolaitis-Vardi)
Undecidable Fragments: the prefix classes forall exists forall (Kahr-Moore-Wang) and forall**3 exists (Suranyi), the Godel class exists* forall**2 exists* with equality (Goldfarb 1984), FO3, theories of groups and rings, the word problem for finitely presented groups (Novikov-Boone), PA and ZFC
Two-Variable Logic Extensions: C2 (counting quantifiers, two variables) is decidable and NEXPTIME-complete (Pratt-Hartmann); FO2 with two equivalence relations is decidable in 2NEXPTIME, with three undecidable
Guarded Fragments: the guarded fragment GF (quantifiers guarded by atoms) is 2EXPTIME-complete and has finite model property; with bounded arity or width it is EXPTIME-complete; the guarded negation fragment and the loosely guarded fragment extend it, modal logic embeds as the guarded two-variable fragment
Monadic Second-Order Over Words and Trees: MSO over finite and infinite words equals regular languages (Buchi-Elgot-Trakhtenbrot, Buchi); MSO over the infinite binary tree is decidable (Rabin 1969) with non-elementary complexity
Courcelle Theorem: every MSO2 property is decidable in time f(treewidth, formula) * n on graphs given with a tree decomposition (f is a tower of exponentials in the formula size in general); MSO1 on bounded clique-width
Fagin Theorem: existential second-order logic captures NP on finite structures; full second-order logic captures the polynomial hierarchy (Stockmeyer)
Immerman-Vardi Theorem: on ordered finite structures FO plus least fixed point equals P, FO plus transitive closure equals NL, FO plus deterministic transitive closure equals L, FO equals uniform AC0, FO plus majority quantifiers equals uniform TC0
Descriptive Complexity Open Problem: no logic is known that captures P on all finite (unordered) structures; it is the Gurevich conjecture that none exists
0-1 Law: for first-order sentences the proportion of labelled graphs on n vertices satisfying A tends to 0 or 1 (Glebskii-Kogan-Liogon'kii-Talanov, Fagin), the limit theory is the theory of the Rado graph (extension axioms)
Rado Graph: the unique countable graph satisfying all extension axioms; it is aleph_0-categorical, universal for countable graphs, homogeneous and has a quantifier-eliminating complete theory

Classical Theories and Decision Complexity Table:
| expression | result |
|---|---|
| **Decidable theories with quantifier elimination** | |
| Pure equality (infinite sets) | complete, decidable; models differ only by size |
| Dense linear order without endpoints (Q,<) | QE, complete, decidable; aleph_0-categorical (Cantor) |
| Presburger arithmetic (N,+,<) | decidable (Presburger 1929); decision needs time 2**(2**(c*n)) at least (Fischer-Rabin) and at most 2**(2**(2**(p*n))) (Oppen); alternating-exponential completeness (Berman) |
| Existential Presburger / integer linear programming | NP-complete (Borosh-Treybig bounds on solution size, Scarpellini) |
| Skolem arithmetic (N,*) | decidable (Skolem 1930), non-elementary |
| Real closed fields (R,+,*,<) | decidable with QE (Tarski 1948, Seidenberg); CAD (Collins) is doubly exponential in the number of variables; existential fragment is in PSPACE (Canny) |
| Real addition (R,+,<) | QE by Fourier-Motzkin; linear programming feasibility is in P (ellipsoid, interior-point); QF_LRA with Booleans is NP-complete |
| Algebraically closed fields ACF_p | QE and decidable (Tarski, Chevalley); complete for each characteristic; categorical in all uncountable cardinalities |
| Theory of finite fields | decidable (Ax 1968); pseudo-finite fields |
| Abelian groups | decidable (Szmielew 1955); groups in general undecidable |
| Boolean algebras | decidable (Tarski 1949), complexity at least alternating exponential; atomless Boolean algebra is complete |
| Linear arithmetic over Z with divisibility | QE (Cooper 1972), triply exponential upper bound |
| Theory of trees and lists with constructors | decidable (Malcev, Oppen): equality of constructor terms |
| Theory of arrays (property fragment) | decidable (Bradley-Manna-Sipma) for universally quantified guarded index formulas |
| **Undecidable theories** | |
| Th(N,+,*) | undecidable and not arithmetically definable; essentially undecidable already for Q |
| Th(Z,+,*) | undecidable (reduces to N by Lagrange four squares) |
| Th(Q,+,*) | undecidable (Julia Robinson 1949; Z defined in Q) |
| Existential Th(Z,+,*) | Diophantine equations undecidable (Matiyasevich-Davis-Putnam-Robinson, 1970), already for 9 unknowns |
| Hilbert's tenth problem over Q | open (rational Diophantine solvability) |
| Th(C,+,*) and Th(R,+,*) | decidable (ACF_0 and RCF); contrasts with Z and Q |
| Th(R,+,*,exp) | decidable if Schanuel's conjecture holds (Macintyre-Wilkie), unconditionally unknown |
| Th(R,+,*,sin) | undecidable since sin on all of R defines Z; restricted analytic functions give o-minimal expansions (Gabrielov) |
| Group theory, ring theory, lattice theory | undecidable (Tarski, Rabin) |
| ZFC, ZF | essentially undecidable (if consistent) |
| Free groups | the first-order theory is decidable (Sela and Kharlampovich-Myasnikov, solution of Tarski's problem: all nonabelian free groups are elementarily equivalent) |

==================== NATURAL DEDUCTION, SEQUENT CALCULI AND CONSTRUCTIVE LOGIC ====================

Natural Deduction Rules:
| expression | result |
|---|---|
| **Propositional rules (Gentzen NJ; brackets mean discharged assumptions)** | |
| and-introduction | from A and B infer A and B |
| and-elimination | from A and B infer A; from A and B infer B |
| implies-introduction | from a derivation of B with the assumption [A] infer A implies B and discharge A |
| implies-elimination | modus ponens: from A implies B and A infer B |
| or-introduction | from A infer A or B; from B infer A or B |
| or-elimination | from A or B, a derivation of C from [A], and a derivation of C from [B], infer C and discharge A and B |
| not-introduction | from a derivation of false from [A] infer not A (not A defined as A implies false) |
| false-elimination | from false infer any A (ex falso quodlibet; present in NJ, absent in minimal logic) |
| classical rule NK | reductio ad absurdum: from false derived from [not A] infer A (adds DNE, LEM, Peirce) |
| iff rules | introduction from A implies B and B implies A; elimination to either implication |
| **Quantifier rules** | |
| forall-introduction | from A(y) with y not free in any open assumption infer forall x A(x) (eigenvariable condition) |
| forall-elimination | from forall x A(x) infer A(t) |
| exists-introduction | from A(t) infer exists x A(x) |
| exists-elimination | from exists x A(x) and a derivation of C from [A(y)] with y not free in C or other open assumptions infer C |
| equality rules | reflexivity t = t, and substitution of equals: from s = t and A(s) infer A(t) |
| **Metatheory** | |
| Normalization (Prawitz) | every derivation in NJ reduces to a normal form (no introduction immediately followed by its elimination); normal derivations have the subformula property |
| Strong normalization | every reduction sequence terminates (Prawitz for NJ, equal to strong normalization of simply typed lambda calculus by Curry-Howard) |
| Harmony | introduction and elimination rules of a connective are in harmony iff the detour reduction exists (Dummett, Prawitz); tonk violates it |
| Disjunction property | in intuitionistic logic if \|- A or B then \|- A or \|- B; with existence property if \|- exists x A(x) then \|- A(t) for some term t (closed case) |
| Natural deduction versus Hilbert | every Hilbert proof translates to ND and conversely (deduction theorem); ND proofs are shorter in the worst case only polynomially |

Sequent Calculi:
Sequent: an expression Gamma => Delta with finite multisets (or sets) of formulas, read as the conjunction of Gamma implies the disjunction of Delta; Gamma => A with a single succedent formula is the intuitionistic form
LK Axioms and Structural Rules: axiom A => A; weakening, contraction, exchange on both sides; cut: from Gamma => Delta, A and A, Gamma' => Delta' infer Gamma, Gamma' => Delta, Delta'
LK Logical Rules: and-left: from A, B, Gamma => Delta infer A and B, Gamma => Delta; and-right: from Gamma => Delta, A and Gamma => Delta, B infer Gamma => Delta, A and B; or is dual; implies-left: from Gamma => Delta, A and B, Gamma => Delta infer A implies B, Gamma => Delta; implies-right: from A, Gamma => Delta, B infer Gamma => Delta, A implies B; negation moves a formula across the arrow
LK Quantifier Rules: forall-left instantiates with any term, forall-right requires a fresh eigenvariable not free in the conclusion; exists-left needs the eigenvariable, exists-right instantiates by any term
LJ: sequent calculus LK restricted to at most one formula on the right of the arrow; yields intuitionistic logic; weakening and contraction on the right are removed
Cut Elimination Hauptsatz: every LK proof can be transformed into a cut-free proof of the same sequent (Gentzen 1934); cut-free proofs have the subformula property
Cut Elimination Cost: eliminating cuts can increase proof size non-elementarily (tower of exponentials of height proportional to the cut rank; Statman, Orevkov lower bounds)
Subformula Property Consequences: cut-free provability gives consistency of the calculus (the empty sequent is not derivable), decidability for propositional logic, Herbrand's theorem and interpolation (Maehara's method)
Proof Search Termination: backward proof search with the invertible propositional LK rules terminates because each rule removes a connective, and decides validity (a formula is valid iff every branch ends in an axiom); the branching tree has at most 2**size leaves; the prover was machine-checked against truth tables on 3000 random formulas over 3 atoms
Contraction-Free Systems G3: the systems G3c, G3i have admissible weakening and contraction, all rules invertible (G3c) and terminating proof search; Dyckhoff's LJT is a terminating calculus for intuitionistic propositional logic
Maehara Interpolation: Craig interpolation is read off a cut-free LK proof of A => B by induction on the proof, giving the interpolant in the common vocabulary
Gentzen Systems Equivalence: LK proves exactly the formulas provable in NK and in Hilbert systems; the cut-free fragment is the analytic part
Sequent Calculus for Modal K and S4: box-right for K: from Gamma => A infer box Gamma => box A; for S4: from box Gamma => A infer box Gamma => box A; both with cut elimination; S5 has no ordinary cut-free single-sequent calculus with the subformula property (hypersequents or labels are used)
Hypersequents and Labelled Calculi: hypersequents (Avron) give cut-free calculi for S5, Godel-Dummett logic LC, and labelled sequents (Negri) internalise Kripke semantics for all first-order definable frame classes
Display and Deep Inference: display calculus (Belnap) and deep inference (calculus of structures, Guglielmi) generalise sequent calculus and retain cut elimination while allowing rules inside formula contexts
Sequent Calculus Soundness and Completeness Statement: Gamma => Delta is derivable (with cut) iff Gamma \|= Delta for classical LK, completeness provable by constructing a countermodel from an open saturated branch

Intuitionistic and Constructive Logic:
BHK Interpretation: a proof of A and B is a pair of proofs; of A or B a tagged proof of one disjunct; of A implies B a function turning proofs of A into proofs of B; of exists x A a witness and a proof of A(witness); not A is a function from proofs of A to false
Kripke Semantics for IPC: a finite or infinite partially ordered set of worlds with a persistent valuation (if w <= u and w forces p then u forces p); w forces A implies B iff every u >= w forcing A forces B; w forces not A iff no u >= w forces A
Kripke Countermodels (machine-checked): on the two-world chain with p true only at the top, the root fails excluded middle, double-negation elimination and Peirce's law; there are Kripke models of at most 3 worlds refuting De Morgan's law not (p and q) implies (not p or not q); contraposition p implies q implies (not q implies not p) and not not (p or not p) are forced in all models up to 3 worlds
Intuitionistic Propositional Logic Complexity: IPC validity is PSPACE-complete (Statman 1979); the implicational fragment is also PSPACE-complete; it has the finite model property (Kripke models of exponential size), versus coNP-completeness for classical logic
Heyting Algebra: a bounded lattice with relative pseudo-complement a => b = max{c : c and a <= b}; open sets of a topological space form a Heyting algebra; IPC is complete for all Heyting algebras (Lindenbaum algebra); Boolean algebras are the Heyting algebras with not not a = a
Glivenko Theorem: a propositional formula A is classically provable iff not not A is intuitionistically provable (not true for quantifiers)
Negative Translation: Godel-Gentzen (also Kolmogorov, Kuroda) embeds classical first-order logic in intuitionistic logic, PA into Heyting arithmetic HA, so HA and PA are equiconsistent
Friedman A-Translation: replacing false by an arbitrary formula in a negative translation shows that PA and HA prove the same Pi_2 sentences (and Pi_2 conservativity yields program extraction from classical proofs)
Markov Principle and Church Thesis: Markov's principle (not not exists n P(n) implies exists n P(n) for decidable P) holds in Russian constructivism and recursive realizability but is not provable in HA; Church's thesis CT0 is consistent with HA and contradicts classical logic (via LEM)
Dummett Logic LC: IPC plus (p implies q) or (q implies p); complete for linearly ordered Kripke frames, with an infinite-valued Godel truth-table semantics
Minimal Logic: implication and conjunction/disjunction without ex falso; not A is defined as A implies a fixed atom
Weak Excluded Middle: not p or not not p, the logic KC (De Morgan logic) adds it and is complete for directed frames
Realizability: Kleene realizability interprets IPC and HA with recursive functions as witnesses; every realizable sentence has a computable witness; used to prove the disjunction and existence properties of HA
Constructive Reverse Mathematics: excluded middle, double negation elimination, Peirce's law, weak excluded middle and De Morgan's law are separate non-intuitionistic principles; the omniscience principles satisfy LPO implies WLPO implies LLPO with no reverse implication provable constructively
Disjunction Elimination Detour: a proof of C using or-elimination right after or-introduction is reduced by substituting the sub-derivation, the permutative conversion moves an elimination into the branches of an or-elimination to reach normal form

==================== PROOF TECHNIQUES AND PRINCIPLES ====================

Induction and Well-Ordering:
Weak Induction: if P(0) and for all n, P(n) implies P(n+1), then P(n) for all n in N (P(n_0) base for n >= n_0)
Strong (Complete) Induction: if for all n, (for all m < n, P(m)) implies P(n), then P(n) for all n; no separate base case is needed (the base is the vacuous case n = 0)
Well-Ordering Principle: every non-empty subset of N has a least element; equivalent to induction over N (minimal counterexample method)
Structural Induction: to prove P for all elements of an inductively defined set (formulas, trees, lists, terms) prove P for the base constructors and show each constructor preserves P
Well-Founded Induction: for a well-founded relation < (no infinite descending chain) if for all x, (for all y < x, P(y)) implies P(x) then P(x) for all x; the principle holds exactly for well-founded relations
Transfinite Induction: the same for ordinals; three cases zero, successor, limit; proves the recursion theorem and Zermelo well-ordering consequences
Noetherian Induction: induction on a partial order with the ascending chain condition (or descending condition) used for confluence, Dickson's lemma, Hilbert basis arguments
Backward Cauchy Induction: prove P(2**k) for all k and P(n) implies P(n-1) (used for AM-GM for n variables)
Double and Nested Induction: induction on pairs with lexicographic order (Ackermann termination, Euclid's gcd), or on a measure function mapping into a well-founded set
Induction Pitfalls: induction fails without the base case (all horses have the same colour: step n=1 to 2 fails), and the induction hypothesis must be strong enough (strengthen the claim)
Induction Loading: strengthen a statement so that the induction step goes through (e.g. sum of odd numbers equals n**2 via a more general statement, or the tiling of a deficient 2**n x 2**n board by L-trominoes by induction on n)
Principle of Descent: Fermat's infinite descent shows a Diophantine equation has no positive solution by producing a smaller solution from any one (x**2 = 2*y**2 has none; verified up to 2000 on y)
Equivalence of Induction Forms: weak induction, strong induction and the well-ordering principle are equivalent over N (proved by minimal counterexample and by induction on the bounded statement)
Peano Induction Axiom Second-Order: induction as a single second-order axiom forall P (P(0) and forall n (P(n) implies P(n+1)) implies forall n P(n)) versus the first-order schema with one instance per formula
Recursion Theorem: for any a and function g there is a unique function f on N with f(0) = a, f(n+1) = g(f(n)) (proved by induction; the foundation of definitions by recursion)
Loop Invariants: an invariant holds before the loop, is preserved by one iteration, and with the exit condition implies the postcondition (Hoare logic rule: {I and B} S {I} entails {I} while B do S {I and not B}); termination by a ranking function into a well-founded order
Hoare Triples: {P} S {Q} means if P holds before S and S terminates then Q holds after (partial correctness); total correctness adds termination

Contradiction, Contraposition and Direct Methods:
Direct Proof: assume the hypothesis and derive the conclusion through logical consequences
Proof by Contraposition: prove p implies q by proving not q implies not p (equivalent, valid constructively)
Proof by Contradiction: to prove p assume not p and derive false (classically valid); constructively, deriving false from p proves only not p, and deriving false from not p proves only not not p
Reductio Versus Negation Introduction: assume p to derive false proves not p constructively; assume not p to derive false proves p only with double negation elimination
Proof by Cases: if p or q and each implies r then r; exhaustive and sometimes cases with symmetry (without loss of generality requires an explicit symmetry argument)
Existence Proofs: constructive proofs exhibit a witness; non-constructive proofs show non-existence leads to contradiction or use counting (pigeonhole); the classic example: there are irrational a, b with a**b rational (either sqrt(2)**sqrt(2) or its power sqrt(2)**(sqrt(2)*sqrt(2)) = 2 works; Gelfond-Schneider shows the former is irrational)
Uniqueness Proofs: assume two objects satisfy the property and show equal; or show the existence of one and that two differ implies contradiction
Proof by Construction and Counterexample: a single counterexample refutes a universal claim; the universal claim over a finite set can be proved by exhaustion (case checking by computer is proof only with a verified checker)
Proof by Exhaustion: reduce to finitely many cases and verify each; the four colour theorem (Appel-Haken 1976 with 1,936 reducible configurations, Robertson-Sanders-Seymour-Thomas 1997 with 633, verified in Coq by Gonthier 2005)
Computer-Assisted Proofs: Kepler conjecture (Hales, formal proof Flyspeck completed 2014), the Boolean Pythagorean triples problem (1..7824 can be 2-coloured without a monochromatic triple but 1..7825 cannot; SAT proof of about 200 TB, Heule-Kullmann-Marek 2016), Schur number S(5) = 160 (Heule 2017), Keller's conjecture decided in dimension 7 (Brakensiek-Heule-Mackey-Narvaez 2020)
Probabilistic Method: prove existence of a structure by showing that a random one has the property with positive probability (Erdos 1947: R(k,k) > 2**(k/2) for k >= 3 follows from C(n,k) * 2**(1 - C(k,2)) < 1)
Constructive Versus Classical: an existential claim exists x P(x) proved by contradiction need not give an algorithm; double negation shift and Markov's principle mark the gap; Kleene realizability extracts programs from constructive proofs
Diagonal Argument: to show a collection of sequences or functions is not enumerable build a sequence that differs from the n-th at position n (Cantor: R is uncountable; the halting problem; Russell's paradox; Godel's fixed point lemma)
Fixed Point Lemma: for any formula B(x) with one free variable there is a sentence G with T \|- G iff B(code of G) (Godel diagonal lemma, basis of incompleteness and Tarski undefinability)
Principle of Explosion Use: from a contradiction anything follows; proof checkers use it to close absurd branches

Counting and Extremal Principles:
Pigeonhole Principle: if more than k*m objects are placed in k boxes some box has more than m; ceil(N/k) objects at least in some box (checked for N <= 7, k = 3)
Infinite Pigeonhole: if infinitely many objects go into finitely many boxes some box has infinitely many
Generalised Pigeonhole Divisibility Example: among any n+1 numbers chosen from 1..2n two are such that one divides the other (checked for n <= 8; the set {n+1,...,2n} of n numbers has no such pair)
Erdos-Szekeres Theorem: every sequence of n**2+1 distinct reals contains a monotone subsequence of length n+1; the bound is tight (the sequence 3,2,1,6,5,4,9,8,7 of length 9 has no monotone subsequence of length 4) (exhaustive for n = 1, 2 and 20000 random permutations of 10)
Dirichlet Approximation: for real alpha and N >= 1 there are integers p, q with 1 <= q <= N and \|q*alpha - p\| < 1/N (pigeonhole on fractional parts); gives infinitely many p/q with \|alpha - p/q\| < 1/q**2
Ramsey R(3,3) = 6: every 2-colouring of the edges of K6 has a monochromatic triangle (checked over all 2**15 colourings) and K5 has the pentagon colouring without one (checked)
Double Counting: count pairs (x, S) with x in S in two ways to equate sums; proves sum of degrees = 2*card(E) (handshake lemma, checked for all graphs on up to 6 vertices), sum_k k*C(n,k) = n*2**(n-1), Fisher's inequality and Sperner's lemma
Handshake Lemma: the sum of the degrees of a finite graph is twice the number of edges, so the number of odd-degree vertices is even
Parity and Colouring Arguments: the mutilated chessboard (two opposite corners removed) cannot be tiled by dominoes since 32 squares of one colour and 30 of the other remain (counted); the 15-puzzle parity invariant on permutations decides solvability
Invariants and Monovariants: a quantity that does not change under moves proves unreachability; a quantity that strictly decreases in a well-founded order proves termination (Euclid, sorting, chip-firing)
Extremal Principle: choose the object maximising or minimising a quantity and derive structure (a graph with n vertices and no triangle has at most floor(n**2/4) edges, Mantel); the Sylvester-Gallai theorem via the minimal distance
Inclusion-Exclusion Argument: count the union as alternating sums of intersections; the sieve of Eratosthenes-Legendre and derangement count D_n = n! * sum_(k=0..n) (-1)**k/k! come from it
Bijective Proof: show two sets have equal size by an explicit bijection (Prufer codes for n**(n-2) labelled trees, Catalan families; Dyck path counts checked: C(2n,n)/(n+1) for n <= 8)
Generating Function Proof and WZ Method: identities are proved by comparing generating functions, and hypergeometric identities are certified by Wilf-Zeilberger pairs; see recurrence-relations-generating-functions M09
Euclid Infinitude of Primes: the number product(p_i) + 1 has a prime factor outside any finite list, but it need not itself be prime (2*3*5*7*11*13 + 1 = 30031 = 59 * 509, checked); see discrete-number-theory M05

Worked Checked Induction Identities:
| expression | result |
|---|---|
| **Sums (induction on n; first four checked exactly to n = 200)** | |
| Gauss sum | sum_(k=0..n) k = n*(n+1)/2 |
| Sum of odd numbers | sum_(k=0..n-1) (2*k+1) = n**2 |
| Sum of cubes | sum_(k=0..n) k**3 = (n*(n+1)/2)**2 (Nicomachus) |
| Telescoping reciprocals | sum_(k=1..n) 1/(k*(k+1)) = n/(n+1) |
| Geometric sum | sum_(k=0..n) r**k = (r**(n+1) - 1)/(r - 1) for r != 1 |
| **Divisibility and inequalities** | |
| Product of three consecutive | n**3 - n is divisible by 6 for every integer n |
| Cube plus twice | n**3 + 2*n is divisible by 3 |
| Exponential beats square | 2**n >= n**2 for n >= 4 (base case n = 4 with equality; false for n = 3: 8 < 9) |
| Bernoulli inequality | (1 + x)**n >= 1 + n*x for x >= -1 and integer n >= 0 (checked at 25 rational values) |
| Fibonacci bound | F_n < 2**n for n >= 1 with F_0 = 0, F_1 = 1 |
| **Fibonacci identities (checked to n = 40)** | |
| Sum of Fibonacci | sum_(k=1..n) F_k = F_(n+2) - 1 |
| Sum of squares | F_n**2 + F_(n+1)**2 = F_(2*n+1) |
| Cassini | F_(n+1)*F_(n-1) - F_n**2 = (-1)**n |
| **Strong induction and coin problems** | |
| Postage with stamps 4 and 5 | every amount n >= 12 is 4a + 5b with a, b >= 0; 11 is not (Frobenius number of {4,5} is 4*5 - 4 - 5 = 11) |
| Chicken McNugget | with pack sizes 6, 9, 20 the largest unreachable total is 43 (checked) |
| Frobenius for two coprime values | the largest non-representable integer is a*b - a - b |
| Every integer n >= 2 has a prime factor | strong induction on n via minimal divisor |
| **Parity and number-theoretic basics** | |
| Square parity | n**2 is even iff n is even (exhaustive mod 2) |
| Irrationality of sqrt(2) | no positive integers with x**2 = 2*y**2; proof by descent or minimal counterexample (checked to y < 2000) |
| Catalan numbers by Dyck words | the number of balanced parenthesisations of 2n symbols is C(2n,n)/(n+1) (1,1,2,5,14,42,132,429,1430 for n=0..8) (exhaustive for n <= 8) |

==================== SECOND-ORDER, MODAL AND TEMPORAL LOGICS ====================

Second-Order and Higher-Order Logic:
Second-Order Syntax: adds variables ranging over sets or relations (and functions) of the domain, with quantifiers forall X, exists X; atomic formulas X(t_1,...,t_k)
Full (Standard) Semantics: second-order variables range over all subsets (k-ary relations) of the domain; under it second-order logic is strictly more expressive than first-order logic
Henkin Semantics: second-order variables range over a designated family of relations (a general model); under it second-order logic is just a many-sorted first-order logic, with completeness, compactness and Lowenheim-Skolem
Second-Order Categoricity: second-order PA is categorical (Dedekind: every full model is isomorphic to N) and the second-order theory of complete ordered fields is categorical for R
Expressive Power of Full SO: finiteness, infinity (Dedekind-infinite), well-ordering, connectedness and reachability of graphs and the continuum hypothesis (as a sentence whose validity decides CH) are expressible by second-order sentences
Failure of Metatheorems: full second-order logic has no sound, complete and effective proof calculus and fails compactness and the Lowenheim-Skolem theorems; the set of its validities is not definable in arithmetic (it is as hard as truth in full second-order arithmetic)
Leibniz Equality in SO: a = b iff forall P (P(a) iff P(b)); induction as a single axiom; the ancestral of a relation R is defined by forall X (closure conditions)
Monadic Second-Order Logic MSO: second-order quantification restricted to unary predicates (sets); over words equals regular languages (Buchi-Elgot-Trakhtenbrot), over trees equals regular tree languages (Thatcher-Wright), decidable over the infinite binary tree (Rabin); MSO over finite graphs defines 3-colourability, Hamiltonicity (MSO2)
Existential SO and the Polynomial Hierarchy: over finite structures Sigma_k^1 captures Sigma_k^p (Fagin for k=1, Stockmeyer, Meyer); monadic existential SO is strictly weaker than NP on graphs (Fagin 1975: connectivity is not definable in monadic existential SO)
Henkin Completeness for Higher Order: completeness and compactness hold for Henkin semantics for every finite order, but standard semantics loses them
Simple Type Theory Hierarchy: types e, t and a -> b with higher-order quantification (Church 1940); equal in expressive power to the Henkin higher-order logic; HOL provers and proof assistants (Isabelle/HOL, HOL Light) implement it
Reverse Mathematics Big Five: RCA0 (recursive comprehension), WKL0 (weak Konig's lemma), ACA0 (arithmetical comprehension), ATR0 (arithmetical transfinite recursion), Pi_1^1-CA0; proof-theoretic ordinals omega**omega, omega**omega, epsilon_0, Gamma_0, psi(Omega_omega) respectively; most classical theorems are equivalent over RCA0 to one of them
Proof-Theoretic Ordinals: Heyting arithmetic and PA have epsilon_0, Kripke-Platek set theory KP has the Bachmann-Howard ordinal, ATR0 has Gamma_0 (Feferman-Schutte), ZFC is beyond all known ordinal notations; Gentzen proved the epsilon_0 bound by cut elimination with infinitary rules

Modal Logic Syntax and Semantics:
Modal Language: propositional formulas plus unary operators box (necessity) and diamond (possibility) with diamond A = not box not A; formulas of this form are evaluated in Kripke models
Kripke Model: a triple (W, R, V) with a set of worlds W, an accessibility relation R and valuation V; w forces box A iff every R-successor of w forces A; diamond A iff some successor does
Frame Validity: a formula is valid on a frame (W, R) iff true at all worlds of every model on it; validity on the class of all frames is the logic K
Normal Modal Logic: a set of formulas containing propositional tautologies, the axiom K and closed under modus ponens, necessitation (from A infer box A) and uniform substitution
Axiom K: box (A implies B) implies (box A implies box B); valid on every frame (machine-checked on all frames up to 3 worlds and all valuations)
Standard Modal Axioms: T box A implies A; D box A implies diamond A; B A implies box diamond A; 4 box A implies box box A; 5 diamond A implies box diamond A; GL box(box A implies A) implies box A; Grz box(box(A implies box A) implies A) implies A
Duality and Distribution: box (A and B) equiv box A and box B; diamond (A or B) equiv diamond A or diamond B; box A or box B implies box (A or B) (converse invalid); diamond (A and B) implies diamond A and diamond B
Standard Translation: a modal formula translates into first-order logic with one free variable and two variables overall, ST_x(box A) = forall y (R(x,y) implies ST_y(A)); modal logic is a fragment of FO2 and of the guarded fragment
Modal Depth and Bisimulation: bisimilar worlds satisfy the same modal formulas (Hennessy-Milner for image-finite models); a first-order formula is invariant under bisimulation iff it is equivalent to a modal formula (van Benthem characterisation theorem)
Unravelling and Tree Model Property: every modal formula satisfiable at a world is satisfiable in a tree model of depth equal to its modal depth; K has the finite model property

Frame Correspondence Table:
| expression | result |
|---|---|
| **Axiom to frame condition (machine-checked on all frames up to 3 worlds and all valuations)** | |
| T: box A implies A | valid on a frame iff R is reflexive |
| D: box A implies diamond A | valid iff R is serial (every world has a successor) |
| B: A implies box diamond A | valid iff R is symmetric |
| 4: box A implies box box A | valid iff R is transitive |
| 5: diamond A implies box diamond A | valid iff R is Euclidean (wRu and wRv imply uRv) |
| GL (Lob): box(box A implies A) implies box A | valid iff R is transitive and conversely well-founded (on finite frames: transitive and irreflexive) |
| Grz: box(box(A implies box A) implies A) implies A | valid iff R is reflexive, transitive and conversely well-founded except for reflexive points (finite: partial orders) |
| Dc: diamond A implies box A | valid iff R is a partial function |
| Convergence (G): diamond box A implies box diamond A | valid iff R is directed (wRu, wRv imply a common successor) |
| Linearity-type axiom 3: box(box A implies B) or box(box B implies A) | valid on transitive frames iff there is no branching to the right (R-successors are linearly ordered) |
| **Named systems** | |
| K | all normal modal logic base; valid on all frames; PSPACE-complete (Ladner 1977) |
| KT = T | reflexive frames; PSPACE-complete |
| KD | serial frames; PSPACE-complete; deontic logic |
| K4 | transitive frames; PSPACE-complete |
| S4 = KT4 | reflexive and transitive frames; PSPACE-complete; models intuitionistic logic via the Godel-McKinsey-Tarski translation and topological interior |
| S5 = KT5 = KTB4 | equivalence relations or universal frames; NP-complete (Ladner) |
| KD45 | serial, transitive, Euclidean frames; NP-complete; doxastic (belief) logic |
| KB | symmetric frames; PSPACE-complete |
| GL (provability logic) | transitive, conversely well-founded; PSPACE-complete; Solovay: GL is the logic of provability in PA, box A read as Prov(code of A) |
| Grz (Grzegorczyk) | modal companion of intuitionistic logic; fixed points and arithmetical interpretation as provability-and-truth |
| S4.3 | reflexive, transitive and connected (no branching) frames; the logic of linear orders as frames (Dummett-Lemmon) |
| Dyn: PDL | propositional dynamic logic with [a]A modalities and regular operators; EXPTIME-complete satisfiability (Fischer-Ladner, Pratt) |
| Epistemic S5_n | n agents each with an equivalence relation; satisfiability PSPACE-complete for n >= 2, common knowledge makes it EXPTIME-complete |
| Modal mu-calculus | K plus least and greatest fixed points; model checking in NP intersect coNP and in quasi-polynomial time (Calude-Jain-Khoussainov-Li-Stephan 2017); satisfiability EXPTIME-complete |
| **Metatheorems** | |
| Sahlqvist theorem | every Sahlqvist formula corresponds to a first-order frame condition computable by an algorithm and is canonical, hence the logic is Kripke complete |
| Goldblatt-Thomason | a first-order definable class of frames is modally definable iff closed under generated subframes, disjoint unions, p-morphic images and reflects ultrafilter extensions |
| Canonical model | the canonical frame of a normal logic is built from maximal consistent sets; it validates the logic for canonical formulas (T, D, B, 4, 5 are canonical), GL is not canonical |
| Kripke-incomplete logics | there are consistent normal modal logics not complete with respect to any class of Kripke frames (Fine, van Benthem 1970s) |
| Interpolation | K, T, S4, S5 have Craig interpolation, GL too; there are modal logics without interpolation (Maksimova classification) |
| Finite model property | K, T, S4, S5, KD, GL, Grz have the FMP so they are decidable |

Temporal Logics:
LTL Syntax: formulas over atoms with not, or, and temporal operators X (next) and U (until); derived F A = true U A, G A = not F not A, A R B = not(not A U not B), A W B = (A U B) or G A
LTL Semantics: formulas are evaluated on infinite words w = w_0 w_1 ...; w, i \|= A U B iff for some j >= i, w, j \|= B and for all k with i <= k < j, w, k \|= A
LTL Expansion Laws: A U B equiv B or (A and X(A U B)); G A equiv A and X G A; F A equiv A or X F A; A R B equiv B and (A or X(A R B)) (all machine-checked on random ultimately periodic words)
LTL Dualities and Normal Forms: not X A equiv X not A; not (A U B) equiv (not A) R (not B); A W B equiv (A U B) or G A; (A W B) and F B equiv A U B (checked)
Fairness Patterns: G F p (infinitely often) and F G p (eventually always) are dual (not G F p equiv F G not p); G F (p or q) equiv G F p or G F q; F G (p and q) equiv F G p and F G q; but G F p and G F q does not imply G F (p and q) (alternating counterexample {a},{b},{a},{b},... checked)
LTL Satisfiability and Model Checking Complexity: PSPACE-complete (Sistla-Clarke 1985); model checking a Kripke structure M costs O(\|M\| * 2**(O(\|A\|))) via the Buchi automaton of size at most 2**(O(\|A\|)) (Vardi-Wolper), and is PSPACE-complete in the formula
Kamp Theorem: future-only LTL has the expressive power of first-order logic over (N,<) on infinite words (Kamp 1968, Gabbay-Pnueli-Shelah-Stavi 1980), equivalently the star-free omega-regular languages
Safety and Liveness: a safety property is closed (violated in a finite prefix), a liveness property is dense; every property is the intersection of a safety and a liveness property (Alpern-Schneider)
CTL: path quantifiers A and E with temporal operators X, F, G, U in pairs (AX, EX, AF, EF, AG, EG, A[B U C], E[B U C]); CTL model checking is O(\|M\| * \|A\|) (Clarke-Emerson-Sistla)
CTL Fixpoint Characterisations: EF A = mu Z. (A or EX Z), EG A = nu Z. (A and EX Z), E[A U B] = mu Z. (B or (A and EX Z)); AF A = not EG not A, AG A = not EF not A (checked on 300 random Kripke structures)
CTL and CTL* Complexity: CTL satisfiability is EXPTIME-complete (Emerson-Halpern), CTL* satisfiability is 2EXPTIME-complete (Vardi-Stockmeyer, Emerson-Jutla), CTL* model checking is PSPACE-complete
CTL versus LTL Expressiveness: neither is contained in the other: AF AG p (CTL) is not expressible in LTL, and F G p (LTL) is not expressible in CTL; CTL* contains both
Real-Time Temporal Logics: MITL (metric temporal logic with non-punctual intervals) has EXPSPACE-complete satisfiability (Alur-Feder-Henzinger); MTL with punctual intervals is undecidable over infinite timed words and decidable but non-primitive-recursive over finite timed words in pointwise semantics (Ouaknine-Worrell 2005)
Past Operators: adding previous and since to LTL does not increase expressiveness over infinite words but makes some properties exponentially more succinct (Laroussinie-Markey-Schnoebelen)
Hybrid and Dynamic Logics: hybrid logic adds nominals and the satisfaction operator @, dynamic logic PDL adds program modalities; PDL satisfiability EXPTIME-complete
Mu-Calculus Parity Games: model checking mu-calculus is equivalent to solving parity games, which lie in UP intersect coUP (Jurdzinski) and quasi-polynomial time n**(O(log d))
Linear Temporal Logic Over Finite Traces: LTLf (finite words) is PSPACE-complete, equivalent to star-free regular languages (De Giacomo-Vardi), used in planning and business-process specification

==================== SAT AND SMT: ALGORITHMS, COMPLEXITY AND THRESHOLDS ====================

SAT Complexity and Tractable Classes:
Cook-Levin Theorem: SAT is NP-complete (Cook 1971, Levin 1973); 3-SAT is NP-complete (Karp 1972, one of the 21 problems); k-SAT is NP-complete for every k >= 3
2-SAT Linear Time: 2-SAT is solved in O(n + m) by strongly connected components of the implication graph (formula unsatisfiable iff x and not x lie in one component for some x; Aspvall-Plass-Tarjan 1979; machine-checked against brute force on 500 random instances); 2-SAT is NL-complete
Horn-SAT Linear Time: unit propagation from the facts computes the least model in O(size) (Dowling-Gallier 1984); HORN-SAT is P-complete (checked against brute force on 500 instances)
XOR-SAT: systems of parity constraints are solved by Gaussian elimination over GF(2) in O(n**3); counting solutions is also polynomial (2**(n - rank) when consistent)
Schaefer Dichotomy: for any finite set of Boolean relations the constraint problem is in P if all relations are 0-valid, all 1-valid, Horn, dual-Horn, bijunctive (2-CNF) or affine, and NP-complete otherwise (Schaefer 1978); there are no intermediate cases
Variants: 1-in-3-SAT and not-all-equal 3-SAT (NAE-3SAT, even without negations) are NP-complete (Schaefer); Max-2-SAT is NP-hard with a 0.9401 approximation (Lewin-Livnat-Zwick) and Max-3-SAT admits a 7/8-approximation by random assignment, optimal unless P = NP (Hastad)
Counting and Quantified Versions: #SAT is #P-complete (even #2-SAT and #Horn-SAT), QBF is PSPACE-complete (Stockmeyer-Meyer), SAT with k alternations is Sigma_k^p-complete, MAJSAT is PP-complete, UNIQUE-SAT is in US, Valiant-Vazirani: SAT randomly reduces to UNIQUE-SAT
Exponential Time Hypothesis: 3-SAT has no 2**(o(n)) algorithm (Impagliazzo-Paturi 2001); the Strong ETH: for every eps > 0 some k has k-SAT requiring time 2**((1-eps)*n)
Best Worst-Case 3-SAT Bounds: three-way clause branching gives T(n) = T(n-1) + T(n-2) + T(n-3), O(1.8393**n) (tribonacci root, computed), Monien-Speckenmeyer O(1.619**n), Schoning random walk O((4/3)**n) = O(1.3334**n), PPSZ O(1.308**n) for unique 3-SAT extended to general 3-SAT by Hertli with O(1.30704**n), deterministic Moser-Scheder O(1.3303**n)
Schoning Algorithm: restart a random assignment, then perform 3n steps in each of which a random literal of a random unsatisfied clause is flipped; the success probability per try for k-SAT is at least (k/(2*(k-1)))**n up to polynomial factors (the exact sum sum_j C(n,j) 2**(-n) (k-1)**(-j) equals (k/(2(k-1)))**n, verified for k=3,4,5), giving base 4/3 for 3-SAT, 3/2 for 4-SAT and 8/5 for 5-SAT
Lovasz Local Lemma for SAT: a k-CNF in which each clause shares variables with at most 2**k/e - 1 other clauses is satisfiable; the Moser-Tardos algorithm (resample variables of an unsatisfied clause) finds a solution in expected polynomial time
Bounded-Occurrence k-SAT: a k-CNF in which every variable occurs at most 2**k/(e*k) times is satisfiable (each clause then meets fewer than 2**k/e others, local lemma); 3-SAT with at most 3 occurrences per variable is always satisfiable (Tovey), with at most 4 occurrences it is NP-complete
Renameable Horn and Backdoor Sets: formulas that become Horn after renaming variables are recognised in linear time (Lewis, Aspvall via 2-SAT); a strong backdoor set of size b into a tractable class gives a 2**b * poly algorithm; finding such a backdoor is fixed-parameter tractable for Horn and 2-CNF
Parameterised and Structural Tractability: SAT is fixed-parameter tractable in treewidth of the primal graph (time 2**tw * poly), in incidence-graph treewidth and in clique-width of the incidence graph with larger exponents
Resolution Width Algorithm: formulas with resolution width w are decided in n**O(w) time by generating all resolvents of width at most w (Ben-Sasson-Wigderson)

DPLL and CDCL Algorithms:
DPLL Procedure: pick a branching variable after unit propagation and pure literal elimination, recurse on both truth values, backtrack chronologically (Davis-Putnam 1960, Davis-Logemann-Loveland 1962); worst-case 2**n leaves, equals tree-like resolution; machine-checked against brute force on 400 random instances
Unit Propagation Watched Literals: the two-watched-literal scheme (Chaff, Moskewicz et al 2001) visits a clause only when a watched literal becomes false, giving amortised O(1) per falsified literal and no work on backtracking; counters are used for Horn linear time
CDCL Overview: conflict-driven clause learning interleaves decisions, propagation, conflict analysis by resolution on the implication graph producing an asserting clause, non-chronological backjumping, restarts, and clause database reduction (GRASP, Marques-Silva and Sakallah 1996; Chaff 2001; MiniSat 2003)
First UIP Learning: resolve the conflict clause backwards along the trail until exactly one literal of the current decision level remains (the first unique implication point); the learned clause is asserting and the backjump level is the second highest level in it (implemented and compared with brute force on 300 random 3-CNF instances; learned-clause count positive)
Conflict Clause Minimisation: recursive minimisation drops literals of the learned clause that are implied by the other literals through the implication graph (Sorensson-Biere 2009), and binary-implication strengthening shortens learned clauses further; both are standard in MiniSat-style solvers
VSIDS and Variants: variable activity is bumped on each conflict analysis and decays exponentially (MiniSat implements decay 0.95 by growing the bump increment by 1/0.95); the VMTF queue (Biere-Froehlich), learning rate branching (LRB) and CHB are alternatives
Phase Saving and Target Phases: assignments restored on backjump use the last assigned polarity (Pipatsrisawat-Darwiche 2007); target phases and rephasing bias the search towards the longest conflict-free assignment found
Restart Policies: Luby sequence 1,1,2,1,1,2,4,... (unit times a base interval of about 100 conflicts), geometric (factor 1.5 or 2), and glucose-style dynamic restarts when the recent average LBD exceeds the long-term average by a factor 1/0.8; restarts are essential for heavy-tail runtime distribution behaviour
Learned Clause Management: the literal block distance (LBD, Audemard-Simon) of a clause counts distinct decision levels; clauses with LBD <= 2 are kept forever, the rest are deleted in tiers of activity every few thousand conflicts
Preprocessing and Inprocessing: bounded variable elimination, subsumption, self-subsuming resolution, blocked clause elimination, failed literal probing, equivalent literal substitution, vivification and covered clause elimination (SatELite, Een-Biere 2005); inprocessing interleaves them with search
Look-Ahead Solvers: march-style solvers use look-ahead heuristics (reduction counts) and cubes; they excel on small hard combinatorial instances and are used for cube-and-conquer (Heule-Kullmann)
Cube-and-Conquer: a look-ahead solver splits the formula into cubes (partial assignments) solved by CDCL in parallel; used for the Pythagorean triples and Schur number five proofs
Proof Logging: DRAT proofs (Wetzler-Heule-Hunt) record the learned and deleted clauses and are checked by drat-trim or formally verified checkers; LRAT adds hints for linear-time checking; a proof of the Pythagorean triple problem was 200 TB uncompressed
Parallel and Distributed SAT: portfolio solvers (different seeds, heuristics) and clause-sharing (limited by LBD and size) achieve super-linear speedups on some instances and little on others; cube-and-conquer scales to thousands of cores
SAT Competition Landscape: top solvers (Kissat, CaDiCaL, MapleSAT lineage, Glucose, Lingeling) win main track on industrial and crafted instances; instances with millions of variables and tens of millions of clauses are solved routinely
Incremental SAT and Assumptions: solving under assumption literals (MiniSat interface) shares learned clauses across calls and returns a final conflict clause (an unsat core over assumptions); basis for MaxSAT core-guided search and bounded model checking
Unsat Cores and MUS: a minimal unsatisfiable subset is a core with no unsatisfiable proper subset, found by deletion, insertion or dichotomic algorithms with O(m) SAT calls; QuickXplain and MARCO enumerate all MUSes and MCSes
MaxSAT Algorithms: branch and bound with lower bounds (unit propagation based), core-guided algorithms (Fu-Malik, OLL, PM2), implicit hitting set and stratification; the weighted case is NP-hard to approximate within 7/8 + eps for Max-3-SAT
AllSAT and Model Counting: #SAT solvers (sharpSAT, Cachet, d4) use component caching and CDCL with cached components; knowledge compilation to d-DNNF or OBDD gives counting in time linear in the compiled size
Backbones and Satisfiability Phase Structure: the backbone of a formula is the set of literals true in every model; computed by n SAT calls with assumptions; random 3-SAT shows a jump in backbone size at the threshold
Davis-Putnam Versus DPLL: DP eliminates variables by resolution (space exponential), DPLL splits on variables (linear space, tree-like resolution); CDCL combines the linear-space trail with DAG-like resolution through learned clauses

Random k-SAT Thresholds:
Random k-SAT Model: m = alpha*n clauses chosen independently and uniformly among the 2**k * C(n,k) clauses with k distinct variables; alpha is the clause density (clause-to-variable ratio)
Threshold Conjecture: there is a critical density alpha_k such that the formula is satisfiable with high probability for alpha < alpha_k and unsatisfiable with high probability for alpha > alpha_k (Friedgut 1999 proved a sharp threshold exists with a possibly n-dependent location alpha_k(n))
2-SAT Threshold: alpha_2 = 1 exactly (Chvatal-Reed, Goerdt, Fernandez de la Vega 1992); the transition has a critical window of width n**(-1/3) (Bollobas-Borgs-Chayes-Kim-Wilson); at ratio 1 about 0.875 of instances with n = 300 are satisfiable (simulation), at 0.5 all and at 1.8 none
3-SAT Threshold Value: alpha_3 is about 4.267 (numerical and 1RSB prediction 4.2667, Mertens-Mezard-Zecchina), rigorous bounds about 3.52 <= alpha_3 <= 4.49 (Kaporis-Kirousis-Lalas and Hajiaghayi-Sorkin lower bound; Diaz-Kaporis-Kemkes-Kirousis-Perez-Wormald upper bound; rounded values); the easy-hard peak of DPLL cost lies near 4.26 (Selman-Mitchell-Levesque 1996)
Small-n Simulation: with n = 30 variables and uniformly random 3-clauses the fraction of satisfiable instances in 30 trials was 1.00 at ratio 3.0, 0.67 at ratio 4.27 and 0.03 at ratio 5.5 (finite-size smoothing, machine-run)
k-SAT Threshold Values: numerical 1RSB estimates alpha_4 about 9.93, alpha_5 about 21.12, alpha_6 about 43.37, alpha_7 about 87.79, alpha_10 about 708.9 (Mertens-Mezard-Zecchina)
Large k Threshold: Ding-Sly-Sun proved alpha_k = 2**k * ln 2 - (1 + ln 2)/2 + o_k(1) for all large k (2015, proof of the satisfiability conjecture); earlier first-moment upper bound 2**k * ln 2 and second-moment lower bound 2**k * ln 2 - O(k) (Achlioptas-Peres, Achlioptas-Moore)
First-Moment Upper Bound: the expected number of solutions is 2**n * (1 - 2**(-k))**(alpha*n), which tends to 0 for alpha > ln 2 / (-ln(1 - 2**(-k))) (about 5.19 for k=3), so alpha_3 <= 5.19; sharper bounds use more refined arguments
Algorithmic Thresholds: pure local algorithms (unit-clause, shortest-clause, WalkSAT) succeed up to roughly 2**k * ln k / k; the clustering/shattering of solution space starts around the same density; no polynomial algorithm is known to find solutions between that density and alpha_k
Survey Propagation: message passing derived from the cavity method solves random 3-SAT instances with n = 10**6 at densities up to about 4.2 (Mezard-Parisi-Zecchina 2002), and has no guarantee on structured instances
Unsatisfiable Random Formulas Hardness: above the threshold resolution (hence DPLL and CDCL) needs 2**(Omega(n)) steps on random 3-CNF with m = Delta*n for large constant Delta (Chvatal-Szemeredi); whether any propositional proof system refutes random 3-CNF at constant density in polynomial size is open
Random XOR-SAT Threshold: for random k-XOR-SAT the satisfiability threshold equals the 2-core emergence density; alpha_3 about 0.918 for k=3 (known exactly; Dubois-Mandler, Pittel-Sorkin), for 2-XOR-SAT it is 1/2

SMT Theories and Decision Procedures:
SMT Problem: decide satisfiability of a first-order formula where some symbols are interpreted by a fixed background theory (or combination of theories); quantifier-free fragments have names in SMT-LIB such as QF_UF, QF_IDL, QF_LRA, QF_LIA, QF_BV, QF_AX, QF_UFLIA, QF_AUFLIA, QF_NRA, QF_NIA, QF_FP and QF_S
DPLL(T) Architecture: a CDCL SAT solver enumerates Boolean abstractions of theory atoms; a theory solver checks conjunctions of theory literals, returns explanations (theory lemmas), and optionally propagates implied literals (Nieuwenhuis-Oliveras-Tinelli 2006); the lazy approach beats eager bit-blasting on most arithmetic benchmarks
Eager versus Lazy: eager reduction to SAT encodes the whole theory (bit-blasting for bit-vectors, Ackermannization for uninterpreted functions with n**2 constraints), lazy DPLL(T) calls the theory solver incrementally
Equality with Uninterpreted Functions EUF: decided by congruence closure in O(n log n) (Downey-Sethi-Tarjan, Nelson-Oppen); QF_UF with Booleans is NP-complete; Ackermann reduction replaces each f(x_i) by a variable and adds congruence constraints x_i = y_i implies f_i = f_j (quadratically many)
Difference Logic IDL and RDL: atoms x - y <= c; satisfiability of a conjunction iff the constraint graph has no negative cycle, checked by Bellman-Ford in O(n*m) or incremental algorithms; QF_IDL with Booleans is NP-complete
Linear Real Arithmetic LRA: the general simplex algorithm with bounds on variables (Dutertre-de Moura 2006) decides conjunctions of linear constraints, exponential in the worst case but fast in practice, with rational numbers and infinitesimals for strict inequalities (delta-rationals); Fourier-Motzkin elimination is doubly exponential in the worst case; polynomial complexity via ellipsoid and interior point methods
Linear Integer Arithmetic LIA: NP-complete for conjunctions (Borosh-Treybig, Papadimitriou polynomial bounds on solution size); solved by branch and bound, cutting planes (Gomory), the omega test, and bounded-variable elimination with cuts; solvers combine simplex with cuts and branching
Bit-Vector Theory BV: fixed-width machine arithmetic; NP-complete with unary-encoded widths and NEXPTIME-complete with binary-encoded widths for the quantifier-free fragment with arbitrary bit-width parameters; solved by bit-blasting to SAT with rewriting and word-level propagation
Array Theory: read-over-write axioms select(store(a,i,v),j) = if i = j then v else select(a,j), extensionality a = b iff select(a,i) = select(b,i) for all i; the quantifier-free theory is NP-complete and decided by lemma-on-demand
Nonlinear Real Arithmetic NRA: decidable by Tarski (CAD, doubly exponential in the number of variables); CAD and virtual substitution, incremental linearisation and interval constraint propagation are the practical algorithms; QF_NRA is in PSPACE (Canny)
Nonlinear Integer Arithmetic NIA: undecidable (Matiyasevich-Davis-Putnam-Robinson) so solvers are incomplete (bit-blasting with bounds, linearisation)
Floating-Point Theory: IEEE 754 operations with all rounding modes are decided by reduction to bit-vectors through symbolic circuits (adders, multipliers, dividers, square root, fused multiply-add, conversions), which makes multiplication and division the dominant cost
String Theory with Length Constraints: word equations are decidable (Makanin 1977) in PSPACE (Plandowski 1999); word equations with length constraints and regular constraints are decidable for large fragments but the general problem is open; practical solvers use automata and lazy case splitting
Nelson-Oppen Combination: for theories over disjoint signatures that are stably infinite, the union is decidable if each is; iterate: each solver purifies its literals, the solvers exchange implied equalities between shared variables (convex theories) or case-split on arrangements of shared variables (non-convex theories); complexity is polynomial overhead for convex theories and exponential in the number of shared variables otherwise
Convexity and Stable Infiniteness: a theory is convex if any disjunction of equalities implied by a conjunction of literals implies one of the disjuncts; EUF and LRA are convex, LIA and arrays are not; stable infiniteness holds for theories with infinite models, but bit-vectors (finite) are not stably infinite, which requires other combination methods
Model-Based Theory Combination: instead of deducing all implied equalities, each theory solver proposes a model and equalities true in the model are tried lazily (de Moura-Bjorner 2008); Z3 uses it with a relevancy filter and E-matching for quantified formulas
Shostak and Polite Combination: Shostak's method combines canonizers and solvers; polite theories (Ranise-Ringeissen-Zarba) allow combination with finite-domain theories such as bit-vectors
Quantifier Instantiation: E-matching on triggers, model-based quantifier instantiation (MBQI), conflict-based instantiation, and syntax-guided synthesis; quantified formulas over linear arithmetic with uninterpreted functions are undecidable in general, but effectively propositional logic (BSR) with uninterpreted symbols is decidable
Effectively Propositional Logic EPR: the Bernays-Schonfinkel-Ramsey class with uninterpreted predicates, NEXPTIME-complete, solved by instantiation over the Herbrand universe of constants
SMT-LIB Standard: logics are named by combination (QF_ for quantifier-free, then theory letters: A arrays, UF uninterpreted functions, BV bit-vectors, IDL difference logic, LIA integer linear, LRA real linear, NIA, NRA nonlinear, FP floating point, S strings); the benchmark library has hundreds of thousands of benchmarks and SMT-COMP ranks solvers yearly
Z3, CVC5, Yices and MathSAT Features: DPLL(T) with theory propagation, incremental solving with push and pop, unsat cores, proof production, interpolation (Craig) from refutation proofs, model generation and optimisation (OptiMathSAT, Z3 Optimize) are standard
Craig Interpolation in SMT: interpolants are extracted from resolution proofs (McMillan, Pudlak) in linear time in the proof size for propositional logic and for EUF, LRA, LIA with cuts; used for model checking (interpolation-based model checking, IC3 and PDR)

==================== TYPE THEORY AND THE CURRY-HOWARD CORRESPONDENCE ====================

Simply Typed Lambda Calculus:
Types and Terms: types are base types and arrow types a -> b (right associative); terms are variables, abstraction lambda x:a. M and application M N; typing judgement Gamma \|- M : a with rules var, abs (from Gamma, x:a \|- M : b infer Gamma \|- lambda x:a. M : a -> b) and app
Beta and Eta Reduction: (lambda x. M) N reduces to M[x := N]; eta: lambda x. M x equals M if x not free in M; the reduction is confluent (Church-Rosser)
Subject Reduction: if Gamma \|- M : a and M reduces to N then Gamma \|- N : a (types are preserved by reduction)
Strong Normalization: every well-typed simply typed term has no infinite reduction sequence (Tait 1967 by computability predicates); the length of normalisation sequences is non-elementary in the term size (Statman, Schwichtenberg)
Typability and Inhabitation: type checking and type inference for simply typed lambda calculus are decidable (linear time via unification for inference; principal types exist, Hindley); inhabitation (is there a closed term of type a) is PSPACE-complete (Statman 1979) and equals provability in intuitionistic implicational logic
Principal Types (machine-checked by unification): I : a -> a; K : a -> b -> a; S : (a -> b -> c) -> (a -> b) -> a -> c; B : (b -> c) -> (a -> b) -> a -> c; C : (a -> b -> c) -> b -> a -> c; Church numeral two : (a -> a) -> a -> a
Self-Application Untypable: omega = lambda x. x x has no simple type (occurs check fails: a = a -> b), hence Omega = omega omega and the Y combinator are untypable in simply typed lambda calculus
Curry-Howard Correspondence Table: types correspond to propositions, programs to proofs, beta reduction to normalisation of proofs, implication to function type a -> b, conjunction to product a x b, disjunction to sum a + b, true to unit, false to empty type, negation not a to a -> false
Propositions as Types for Quantifiers: forall x:A. B(x) corresponds to the dependent product Pi x:A. B(x), exists x:A. B(x) to the dependent sum Sigma x:A. B(x); equality to the identity type
Classical Logic and Control: Peirce's law corresponds to the control operator call/cc (Griffin 1990), double negation translation to continuation-passing style, excluded middle to catching a continuation
Combinatory Logic: S and K combinators suffice to define every lambda term (bracket abstraction), with S K K = I; typed S, K axioms are the Hilbert axioms A2, A1 of implicational logic
Lambda Calculus Fixed Points: Y = lambda f. (lambda x. f(x x))(lambda x. f(x x)) satisfies Y f = f(Y f) in the untyped calculus; typed systems with a fixed point operator are inconsistent as logics
Church Encodings: numerals n = lambda f x. f**n x have type (a -> a) -> a -> a, booleans true = lambda a b. a and false = lambda a b. b; pairs, sums and lists need System F; the numeric functions definable by simply typed terms on Church numerals are the extended polynomials (Schwichtenberg 1975)
Normalization by Evaluation: compute the normal form of a typed term by interpreting it in a model and reading back; used in Agda, Coq and Lean for definitional equality
Simply Typed Calculus With Products and Sums: adding pairs, projections, injections and case gives the full intuitionistic propositional logic by Curry-Howard; beta-eta equality with sums needs permutative conversions and is decidable (Ghani 1995)
Extensional Equality of Typed Terms: beta-eta equality of simply typed terms is decidable but non-elementary (Statman 1979); Friedman's completeness theorem says it coincides with equality in the full set-theoretic model over infinite base sets

Polymorphism and Dependent Types:
System F: polymorphic lambda calculus with forall a. type quantification (Girard, Reynolds); strongly normalizing, and its strong normalization implies the consistency of second-order arithmetic (and is not provable in it); Curry-style type inference (typability) and type checking are undecidable (Wells 1994), Church-style explicitly typed checking is decidable
Hindley-Milner: let-polymorphism with prenex type schemes; type inference by algorithm W or J is complete and principal (Damas-Milner 1982) and DEXPTIME-complete (Kfoury-Tiuryn-Urzyczyn, Mairson 1990) because of exponentially large types in nested lets
Lambda Cube: eight systems built from three dimensions (polymorphism, type operators, dependent types) from simply typed lambda calculus to the Calculus of Constructions (Barendregt); all are strongly normalizing
Calculus of Constructions: Coquand-Huet system with dependent products and a sort Prop, impredicative; extended with inductive types gives the Calculus of Inductive Constructions of Coq and Lean
Martin-Lof Type Theory: types Pi, Sigma, identity, W, universes, with judgements for type formation, term formation, and equalities; intensional versus extensional type theory (extensional equality reflection makes type checking undecidable)
Girard Paradox: the inconsistency of the impredicative universe Type : Type (Girard 1972, Hurkens simplification); it breaks consistency of the proof-as-programs interpretation and forces universe hierarchies
Universes and Predicativity: a cumulative hierarchy Type_0 : Type_1 : ... avoids the paradox; Prop impredicative versus Set predicative in Coq; large elimination of inductive predicates is restricted for consistency (proof irrelevance)
Inductive Types and Recursion: formation, introduction, elimination (recursor) and computation rules; strictly positive occurrences guarantee consistency and normalisation; examples nat, list, vectors indexed by length, accessibility predicates for well-founded recursion
Homotopy Type Theory: univalence axiom (equivalent types are equal), higher inductive types, and the interpretation of types as spaces; identity types are path spaces and Voevodsky's univalence makes Type a univalent universe (cubical type theory gives it computational content)
Proof Assistants and Foundations: Coq and Lean (CIC), Agda and Idris (Martin-Lof with dependent pattern matching), Isabelle/HOL (simple type theory), HOL Light, ACL2 (first-order logic with induction)
Realizability and Extraction: a constructive proof of forall x exists y P(x,y) yields a program computing y from x by Kleene realizability or the Curry-Howard reading; Coq extraction erases the Prop-valued parts to OCaml, Haskell or Scheme
Linear Types and Resource Logic: linear lambda calculus without weakening and contraction corresponds to the multiplicative linear logic proofs; Rust ownership and session types are applications at the definition level
Modal Types: S4 box corresponds to staged computation (box a as code of type a), necessity to closed code (Davies-Pfenning); monads correspond to a lax modality (Moggi)
Session Types and Behavioural Types: typing of channels by linear logic propositions (Caires-Pfenning) gives deadlock freedom by construction
Refinement Types and Liquid Types: types with predicates {x:int \| x > 0} checked by SMT solver validity queries; subtyping reduces to validity of implications in quantifier-free arithmetic with uninterpreted functions
Gradual Types and Contracts: dynamically checked casts with blame; the gradually guaranteed property states that adding type annotations does not change the behaviour of programs unless a cast fails

Non-Classical and Substructural Logics:
Linear Logic Connectives: multiplicatives tensor and par, additives with (and) and plus (or), exponentials ! (of course) and ? (why not), units 1, bottom, top, 0, linear implication A -o B = (A perp) par B; negation is an involution, proofs are resource-sensitive (Girard 1987)
Linear Logic Complexity: multiplicative linear logic MLL is NP-complete, MALL is PSPACE-complete, full propositional linear logic LL is undecidable (Lincoln-Mitchell-Scedrov-Shankar 1990), and the affine and relevant fragments have varying decidability
Relevance Logic: the logic R (relevant implication) rejects p implies (q implies p) (weakening) and ex falso; R is undecidable (Urquhart 1984) while the implicational fragment of R is decidable (Kripke, Belnap-Wallace)
Lambek Calculus: sequent calculus without weakening, contraction and exchange, with left and right division / and backslash; used for categorial grammar; the associative Lambek calculus is NP-complete (Pentus 2006) and generates exactly context-free languages (Pentus 1993)
Many-Valued Logics: Kleene K3 strong (values 0, 1/2, 1, with min, max, 1-x), Lukasiewicz L3 with implication min(1, 1 - x + y), Godel logic with implication y if x > y else 1, product logic; Lukasiewicz infinite-valued logic is complete for MV-algebras (Chang) and its tautologies are coNP-complete
Fuzzy t-Norm Logics: connectives defined by a continuous t-norm and its residuum; the basic logic BL (Hajek) is complete for BL-algebras; the three prominent t-norms are minimum (Godel), product, and Lukasiewicz max(0, x + y - 1)
Belnap Four-Valued Logic: values true, false, both, neither (FDE, first-degree entailment) handles inconsistent or incomplete information without explosion; logic of bilattices
Paraconsistent Logics: logics in which a contradiction does not entail everything (da Costa C systems, LP of Priest with truth values t, f and both); disjunctive syllogism and ex falso fail in LP
Non-Monotonic Reasoning: default logic (Reiter), circumscription (McCarthy), autoepistemic logic and answer set programming allow conclusions to be retracted; stable model semantics (Gelfond-Lifschitz) computes answer sets of logic programs, existence is NP-complete for normal programs
Answer Set Programming: solving normal logic programs under stable model semantics via SAT with loop formulas (Lin-Zhao) or unfounded sets (clasp); an answer set exists test is NP-complete, brave reasoning for disjunctive programs is Sigma_2^p-complete
Description Logics: ALC (attributive language with complement) is a notational variant of multi-modal logic K and is EXPTIME-complete for TBox satisfiability; SHOIN(D) underlies OWL-DL (NEXPTIME-complete), SROIQ underlies OWL 2 DL (2NEXPTIME-complete), the lightweight EL (P-complete) and DL-Lite (AC0 query rewriting) families underlie OWL 2 profiles
Logic Programming and Datalog: Datalog (Horn clauses with no function symbols) evaluates in polynomial time in data (P-complete), with stratified negation, well-founded semantics and fixpoint semantics via the immediate consequence operator T_P (least fixed point equals least Herbrand model)
Situation Calculus and Event Calculus: first-order (and second-order) action formalisms with the frame problem solved by successor-state axioms (Reiter) or circumscription
Epistemic and Doxastic Logic: knowledge K_a satisfies S5 (veridical, introspective) and belief B_a satisfies KD45; common knowledge C is the transitive closure of the union of the agents' accessibilities; the coordinated attack problem shows common knowledge cannot be attained over unreliable channels (Halpern-Moses)
Public Announcement Logic: dynamic epistemic logic with [A!]B read as after announcing A, B holds; as expressive as epistemic logic without common knowledge (reduction axioms) but exponentially more succinct
Deontic Logic: obligation O as a modality in KD (O A implies not O not A); the contrary-to-duty paradoxes (Chisholm) show limits of standard deontic logic, dyadic deontic logic and STIT logic are refinements
Separation Logic and Hoare Logic: separation logic adds the separating conjunction * and the magic wand -* to Hoare logic for reasoning about heaps (O'Hearn-Reynolds); the frame rule {P} C {Q} implies {P * R} C {Q * R}; entailment in the symbolic-heap fragment is decidable in polynomial time for lists and undecidable with the wand and general quantifiers
Boolean Algebra Link: the Lindenbaum-Tarski algebra of classical propositional logic is a free Boolean algebra; for IPC it is a free Heyting algebra, for S4 an interior algebra; algebraic completeness theorems follow
Stone and Priestley Dualities: Boolean algebras are dual to Stone spaces (compact totally disconnected Hausdorff), Heyting algebras to Esakia spaces; models of propositional logic are ultrafilters, compactness is the compactness of the Stone space
Topological Semantics: S4 is complete for topological interior (Tarski-McKinsey), for the real line, the rationals and every dense-in-itself separable metric space (McKinsey-Tarski); intuitionistic logic is complete for open sets of R, with truth value an open set

==================== CLASSICAL ARGUMENT FORMS, INTUITIONISTIC THEOREM TABLES AND MODAL REDUCTIONS ====================

Aristotelian Syllogisms:
Syllogism Structure: a categorical syllogism has major premise (middle term M, predicate term P), minor premise (subject term S, M) and conclusion S-P, each of form A (all X are Y), E (no X is Y), I (some X is Y) or O (some X is not Y); four figures by the position of M give 4*64 = 256 forms (enumerated by brute force over Venn-region models)
Valid Syllogisms Count: exactly 15 forms are valid without existential import (modern reading) and 24 with existential import (all three terms non-empty); the 9 extra forms are the weakened (subaltern) moods (machine-checked)
Existential Import: under the modern reading A and E statements make no existence claim, so the 9 weakened forms (Barbari, Celaront, Cesaro, Camestros, Darapti, Felapton, Bramantip, Camenos, Fesapo) fail when a term is empty
Square of Opposition: A and E are contraries (not both true), I and O subcontraries (not both false), A and O contradictories, E and I contradictories; under the modern reading only the contradictory relations survive
Syllogism Mnemonic: the vowels in the medieval names give the mood and the initial consonant B, C, D, F names the figure-1 mood to which the form reduces by conversion (s, p, m, c letters)

Valid Syllogistic Forms:
| expression | result |
|---|---|
| **Figure 1 (M-P, S-M)** | |
| Barbara AAA | all M are P, all S are M, so all S are P |
| Celarent EAE | no M is P, all S are M, so no S is P |
| Darii AII | all M are P, some S is M, so some S is P |
| Ferio EIO | no M is P, some S is M, so some S is not P |
| Barbari AAI | weakened Barbara; valid only with existential import |
| Celaront EAO | weakened Celarent; valid only with existential import |
| **Figure 2 (P-M, S-M)** | |
| Cesare EAE | no P is M, all S are M, so no S is P |
| Camestres AEE | all P are M, no S is M, so no S is P |
| Festino EIO | no P is M, some S is M, so some S is not P |
| Baroco AOO | all P are M, some S is not M, so some S is not P |
| Cesaro EAO and Camestros AEO | weakened Cesare and Camestres (existential import) |
| **Figure 3 (M-P, M-S)** | |
| Datisi AII | all M are P, some M is S, so some S is P |
| Disamis IAI | some M is P, all M are S, so some S is P |
| Ferison EIO | no M is P, some M is S, so some S is not P |
| Bocardo OAO | some M is not P, all M are S, so some S is not P |
| Darapti AAI and Felapton EAO | the weakened forms; need M non-empty (existential import) |
| **Figure 4 (P-M, M-S)** | |
| Camenes AEE | all P are M, no M is S, so no S is P |
| Dimaris IAI | some P is M, all M are S, so some S is P |
| Fresison EIO | no P is M, some M is S, so some S is not P |
| Bramantip AAI, Camenos AEO and Fesapo EAO | the weakened forms (existential import) |
| **Invalid patterns** | |
| Undistributed middle | all P are M, all S are M, so all S are P is invalid (cats and dogs are mammals) |
| Illicit major or minor | a term distributed in the conclusion but not in its premise is invalid |
| Exclusive premises | two negative premises prove nothing; two particular premises prove nothing |
| Rules of validity | the middle term is distributed at least once; a term distributed in the conclusion is distributed in its premise; a negative conclusion needs exactly one negative premise; a particular conclusion needs a particular premise (unless existential import) |

Intuitionistic Provability Table:
| expression | result |
|---|---|
| **Intuitionistically provable (forced in every Kripke model up to 3 worlds; standard IPC theorems)** | |
| Introduction of double negation | p implies not not p |
| Triple negation | not not not p implies not p, hence not p iff not not not p |
| Contraposition | (p implies q) implies (not q implies not p) |
| Non-contradiction | not (p and not p) |
| Disjunctive syllogism with negation | ((p or q) and not p) implies q |
| Or to implication | (not p or q) implies (p implies q) |
| Excluded middle refuted | not not (p or not p) |
| De Morgan for or | not (p or q) iff (not p and not q) |
| De Morgan, valid half | (not p or not q) implies not (p and q) |
| Distributivity | p and (q or r) iff (p and q) or (p and r) |
| Exportation | ((p and q) implies r) iff (p implies (q implies r)) |
| Or on the left | ((p or q) implies r) iff ((p implies r) and (q implies r)) |
| Double negation of implication | not not (p implies q) implies (not not p implies not not q) |
| Double negation of and | not not (p and q) iff (not not p and not not q) |
| Not p from p implies not p | (p implies not p) implies not p |
| Glivenko instance | not not (((p implies q) implies p) implies p) (Peirce under a double negation) |
| **Not intuitionistically provable (refuted in a Kripke model of at most 3 worlds)** | |
| Excluded middle | p or not p |
| Double negation elimination | not not p implies p |
| Peirce's law | ((p implies q) implies p) implies p |
| De Morgan converse | not (p and q) implies (not p or not q) |
| Contraposition converse | (not q implies not p) implies (p implies q) |
| Implication to disjunction | (p implies q) implies (not p or q) |
| Weak excluded middle | not p or not not p (valid in KC only) |
| Dummett linearity | (p implies q) or (q implies p) (valid in LC only) |
| Negated implication | not (p implies q) implies (p and not q) |
| Implication splitting | ((p and q) implies r) implies ((p implies r) or (q implies r)) |
| **Classical-only quantifier laws** | |
| Quantifier De Morgan | not forall x A implies exists x not A is not intuitionistically provable; exists x not A implies not forall x A is |
| Drinker formula | exists x (P(x) implies forall y P(y)) is not intuitionistic; classical |
| Double negation shift | forall x not not A(x) implies not not forall x A(x) is classically valid and not provable intuitionistically (nor in Heyting arithmetic) |
| Independence of premise | (not A implies exists x B(x)) implies exists x (not A implies B(x)) is not intuitionistic |

Modal Reduction Laws:
S4 Reduction Laws: in S4 box box A iff box A and diamond diamond A iff diamond A, hence only 7 distinct positive modalities remain: identity, box, diamond, box diamond, diamond box, box diamond box, diamond box diamond (checked by function equality on all reflexive transitive frames up to 4 worlds and all subsets; 14 with negation)
S5 Reduction Laws: in S5 every iterated modality reduces to identity, box or diamond (3 positive modalities, 6 with negation); box diamond A iff diamond A, diamond box A iff box A (checked on all frames up to 4 worlds)
K Has Infinitely Many Modalities: in K the strings box**n and diamond**n are pairwise non-equivalent, so there are infinitely many distinct modalities; KT also has infinitely many
S5 Theorems: in S5 diamond box A implies box A, box (diamond A implies B) iff (diamond A implies box B), and every modal formula is equivalent to one of modal depth at most 1 (first-degree normal form); in S4 the law box diamond box diamond A iff box diamond A holds
Provability Logic GL Facts: GL proves box A implies box box A (axiom 4 is derivable from the Lob axiom) and does not prove box A implies A; by the de Jongh-Sambin fixed point theorem every formula with the variable p only under boxes has a unique fixed point up to GL-equivalence, e.g. p iff box p has fixed point true (Lob) and p iff not box p has fixed point not box false (Godel sentence equivalent to consistency)
Godel-McKinsey-Tarski Translation: prefixing box to every atom and to every implication (and translating the connectives homomorphically) embeds IPC into S4 and into Grz: IPC proves A iff S4 proves tr(A) iff Grz proves tr(A); S4 and its extensions up to Grz are the modal companions of IPC
Prior Tense Logic: tense logic K_t has operators G (always in the future), H (always in the past), F and P with the connecting axioms A implies G P A and A implies H F A; it is complete for all frames, and adding transitivity, linearity and density axioms characterises the orders of time

==================== FIRST-ORDER AXIOM SYSTEMS, PARADOXES AND PROOF STRATEGIES ====================

Standard First-Order Axiom Systems:
| expression | result |
|---|---|
| **Order and lattice theories** | |
| Partial order | reflexive, antisymmetric, transitive (3 universal axioms); strict partial order: irreflexive and transitive |
| Total order | partial order plus totality x <= y or y <= x; the finite total orders are axiomatised up to size by cardinality sentences |
| Dense linear order without endpoints DLO | total order plus density (x < y implies exists z, x < z < y) plus no least and no greatest element; complete, aleph_0-categorical, quantifier elimination |
| Lattice | two binary operations meet and join, associative, commutative, absorption (6 equations); bounded lattice adds 0 and 1 |
| Boolean algebra | a complemented distributive lattice; finitely axiomatisable by equations; atomless Boolean algebras form a complete theory |
| **Algebraic theories** | |
| Groups | associativity, identity e, inverse (3 axioms in the language {*, e, inverse}); the class is a variety, abelian groups add commutativity; torsion-free is an infinite axiom set |
| Rings and fields | commutative ring axioms plus 1 != 0 and every non-zero element invertible (fields); fields of characteristic p add p = 0, characteristic zero adds the infinite set n != 0 |
| Ordered fields and RCF | ordered field plus every positive element is a square plus every odd-degree polynomial has a root (infinite schema); real closed field theory has quantifier elimination, is complete and decidable |
| Algebraically closed fields ACF | fields plus a schema asserting every monic polynomial of degree n >= 1 has a root; ACF_p complete for p prime or 0; not finitely axiomatisable |
| Vector spaces over a field F | abelian group axioms plus a unary scalar operation for each element of F; the theory of infinite vector spaces over F is complete (categorical in all infinite cardinals above card(F)) |
| Graphs | a symmetric irreflexive binary relation; the theory of random graphs is axiomatised by the extension axioms (for finite disjoint sets U, V exists z adjacent to all of U and none of V) |
| **Arithmetic and set theories** | |
| Peano arithmetic | 0 is not a successor, successor injective, recursive axioms for + and *, plus the induction schema over all formulas; not finitely axiomatisable (Ryll-Nardzewski) |
| Robinson arithmetic Q | 7 axioms, finite, no induction; weakest essentially undecidable theory in standard use |
| Presburger arithmetic | 0, successor, + with induction schema (no multiplication); complete and decidable |
| Zermelo-Fraenkel ZF | extensionality, foundation (regularity), pairing, union, power set, infinity, separation schema, replacement schema; ZFC adds the axiom of choice; not finitely axiomatisable (reflection principle, Montague and Levy) |
| Von Neumann-Bernays-Godel NBG | finitely axiomatisable class theory conservative over ZFC for set-theoretic statements; Morse-Kelley is stronger |
| Second-order PA and ZFC2 | categorical (Dedekind, Zermelo quasi-categoricity) with full semantics but with no complete deductive system |
| **Facts about axiomatisability** | |
| Finite axiomatisability | groups, rings, fields, DLO, Boolean algebras, Q and NBG have finite axiomatisations; PA (Ryll-Nardzewski), ZFC (reflection), ACF_p and RCF (compactness) are not finitely axiomatisable |
| Complete theories | ACF_p, RCF, DLO, the theory of the random graph, Presburger arithmetic and true arithmetic Th(N) are complete; PA, ZFC and group theory are not |
| Conservativity and relative consistency | adding a defined symbol is conservative; NBG is conservative over ZF; Con(ZF) implies Con(ZFC) (Godel's constructible universe) and Con(ZFC + not CH) (Cohen forcing) |

Paradoxes and Resolutions:
| expression | result |
|---|---|
| **Set-theoretic paradoxes** | |
| Russell paradox | R = {x : x not in x} gives R in R iff R not in R; resolved by restricting comprehension to Separation (ZF) or by types |
| Cantor paradox | the power set of any set X has strictly greater cardinality than X (diagonal), so the set of all sets (whose power set is inside itself) is contradictory |
| Burali-Forti paradox | the set of all ordinals would be an ordinal larger than all its members; resolved by treating Ord as a proper class |
| Curry paradox | the sentence C = if C then A proves A for any A in logics with naive truth or unrestricted comprehension and contraction; it holds without negation, so paraconsistent logics need substructural restrictions |
| **Semantic paradoxes** | |
| Liar | this sentence is false; resolved by Tarski's hierarchy of languages, by Kripke fixed points with truth value gaps or by dialetheism (LP) |
| Berry paradox | the least integer not definable in under sixty letters; resolved by distinguishing language and metalanguage; underlies Chaitin's incompleteness theorem for Kolmogorov complexity |
| Grelling-Nelson | heterological is a word that does not describe itself; analogous to Russell and resolved by the same hierarchy |
| Richard paradox | defining a real number by diagonalising over definable reals; resolved by stratified definability |
| Yablo paradox | an infinite sequence of sentences each stating all later ones are false is contradictory without self-reference in the usual sense |
| Knower paradox (Kaplan-Montague) | a sentence stating its own unknowability, an epistemic form of the liar; a modal version of Godel's theorem |
| **Philosophical and vagueness paradoxes** | |
| Sorites | a heap minus one grain is a heap implies zero grains is a heap; treated by supervaluationism, fuzzy logics (graded truth), epistemicism |
| Hempel's raven paradox | a non-black non-raven confirms all ravens are black by contraposition; discussed in Bayesian confirmation theory |
| Barber paradox | the barber who shaves exactly those who do not shave themselves cannot exist (first-order sentence unsatisfiable: forall x (S(b,x) iff not S(x,x)) yields S(b,b) iff not S(b,b)) |
| Skolem paradox | countable models of ZFC contain uncountable sets from their internal view; not a contradiction |
| Unexpected hanging | resolved by separating knowledge from provability (the judge's announcement cannot be known by the prisoner) |
| Prisoner and Monty Hall | probabilistic reasoning puzzles resolved by explicit conditional probability (the Monty Hall switch wins with probability 2/3) |
| **Logical consequences of paradox schemas** | |
| Diagonal lemma pattern | all of Cantor, Russell, the liar, the halting problem, Godel's and Tarski's theorems and Lawvere's fixed point theorem are instances of one diagonal pattern (a surjection A -> (A -> B) forces every function B -> B to have a fixed point) |
| Tarski undefinability from the liar | in any consistent theory containing arithmetic the set of true sentence codes is not definable |
| Lob paradox | the same as Curry with the provability predicate: if Prov(A) implies A is provable then A is provable (Lob), the basis of the second incompleteness theorem |

SAT Encodings of Standard Problems:
| expression | result |
|---|---|
| **Combinatorial puzzles** | |
| n-queens | variables x_(r,c), n(n-1)/2 row-conflict clauses per row and per column pairwise, one clause per row (at least one queen), and diagonal conflict pairs; for n = 8 there are 8 + 2*8*28 + 280 = 736 clauses, solutions 2, 10, 4, 40 for n = 4, 5, 6, 7 (counted from the encoding), 92 for n = 8 |
| Sudoku | 9*9*9 = 729 variables x_(r,c,d); cell, row, column and box constraints each give 81 at-least-one and 81*36 pairwise at-most-one clauses, total 4*(81 + 2916) = 11988 clauses plus unit clauses for the givens |
| Graph k-colouring | n*k variables, n at-least-one clauses, n*C(k,2) at-most-one clauses, card(E)*k edge clauses (5-cycle with k = 3 gives 35 clauses and 30 models, matching the chromatic polynomial (k-1)**5 - (k-1) = 30; K4 with 3 colours is unsatisfiable, with 4 colours has 24 models) |
| Pigeonhole | (n+1) at-least-one clauses plus n*C(n+1,2) conflict clauses, unsatisfiable; the standard hard instance for resolution |
| Latin square and quasigroup | n**3 variables with exactly-one constraints on rows, columns and symbols; quasigroup completion is a classical phase-transition benchmark |
| Hamiltonian cycle | n**2 position variables with permutation constraints (O(n**3) clauses by pairwise encoding) and edge-existence clauses for consecutive positions |
| Clique and independent set | k*n position variables and edge-consistency clauses (O(k**2 * n**2)) or sequential-counter at-least-k |
| Vertex cover | edge clauses (u or v) per edge plus an at-most-k cardinality encoding on the chosen vertices |
| **Verification and planning encodings** | |
| Equivalence checking by miter | feed two circuits the same inputs, xor corresponding outputs and OR them; equivalent iff the Tseitin CNF is unsatisfiable (combinational equivalence, co-NP) |
| Bounded model checking | unroll the transition relation k times, assert initial states at step 0 and the negated property within the bound; a satisfying assignment is a counterexample of length <= k (a 3-bit counter reaches 7 first at depth 7: the encoding is unsatisfiable for k <= 6 and satisfiable for k >= 7, machine-checked) |
| SAT-based planning | one propositional layer per time step with action variables, frame axioms (explanatory or classical), and mutex constraints; Kautz-Selman SATPLAN; parallel plans reduce horizon |
| Termination and synthesis | ranking-function and invariant synthesis as SAT or SMT queries with templates; CEGIS loops alternate synthesis and verification |
| **Extremal combinatorics found by SAT** | |
| Ramsey numbers R(3,3)=6 and R(3,4)=9 | R(3,3)=6 checked exhaustively; R(4,4)=18 and R(4,5)=25 are known (McKay-Radziszowski); R(5,5) is known to lie between 43 and 46 |
| Schur numbers | S(1..4) = 1, 4, 13, 44 (largest n such that 1..n splits into k sum-free sets; S(1..3) machine-checked, S(4) from the literature), S(5) = 160 (Heule 2017) |
| Van der Waerden numbers | W(2,3) = 9 and W(2,4) = 35 (machine-checked by exhaustive search), W(2,5) = 178, W(3,3) = 27, W(2,6) = 1132 (Kouril-Paul 2008) |
| Boolean Pythagorean triples | 1..7824 can be 2-coloured without a monochromatic triple, 1..7825 cannot (Heule-Kullmann-Marek 2016, 200 TB proof) |
| Keller conjecture and empty hexagon | dimension 7 decided by SAT (2020); every 30 points in general position contain an empty hexagon (Heule-Scheucher 2024) |
| Erdos discrepancy | every +/-1 sequence of length 1161 has discrepancy at least 3 while length 1160 with discrepancy 2 exists (Konev-Lisitsa 2014 by SAT); the full conjecture was proved by Tao (2015) |

Proof Templates by Statement Shape:
| expression | result |
|---|---|
| **Propositional shapes** | |
| Prove p implies q | assume p and derive q (direct), or assume not q and derive not p (contrapositive), or assume p and not q and derive a contradiction |
| Prove p and q | prove each separately |
| Prove p or q | prove one disjunct, or assume not p and prove q (equivalent classically to not p implies q), or split into cases whose union is exhaustive |
| Prove p iff q | prove both p implies q and q implies p, or a chain of equivalences |
| Prove not p | assume p and derive a contradiction (negation introduction, valid constructively) |
| Prove several statements equivalent | a cycle of implications p_1 implies p_2 implies ... implies p_n implies p_1 (n implications instead of n(n-1)) |
| Use p or q | proof by cases: derive the goal from each disjunct |
| Use p implies q | modus ponens, or modus tollens with not q |
| **Quantifier shapes** | |
| Prove forall x P(x) | take an arbitrary x about which nothing but the domain is assumed and prove P(x) (universal generalisation, the eigenvariable must not occur in open assumptions) |
| Prove exists x P(x) | exhibit a witness t and prove P(t) (constructive), or argue by contradiction, counting, or the probabilistic method |
| Use forall x P(x) | instantiate with any term t |
| Use exists x P(x) | name a witness c fresh (existential instantiation, elimination rule): continue with P(c) for a new constant c and conclude a statement not mentioning c |
| Prove exists unique x P(x) | existence plus uniqueness (P(a) and P(b) imply a = b), written exists! x P(x) equiv exists x (P(x) and forall y (P(y) implies y = x)) |
| Disprove forall x P(x) | give a counterexample (exists x not P(x)) |
| Disprove exists x P(x) | prove forall x not P(x) |
| Prove forall x (P(x) implies Q(x)) | let x be arbitrary with P(x) and show Q(x) |
| Several variables | forall x forall y P(x,y) by two arbitrary elements; for forall x exists y the witness y may depend on x, for exists y forall x it may not |
| **Set and function shapes** | |
| Prove A subset of B | let x be in A and show x is in B |
| Prove A = B | prove A subset of B and B subset of A (double inclusion) or chain of set identities |
| Prove f injective | assume f(a) = f(b) and show a = b (equivalently a != b implies f(a) != f(b)) |
| Prove f surjective | for arbitrary y construct x with f(x) = y |
| Prove f bijective with inverse g | show g(f(x)) = x and f(g(y)) = y |
| Prove two sets equinumerous | exhibit a bijection, or injections both ways (Cantor-Schroeder-Bernstein) |
| Prove a set is infinite | give an injection from N, or from the set into a proper subset, or show no finite list exhausts it |
| Prove a relation is an equivalence | verify reflexive, symmetric and transitive |
| Prove well-definedness | show the definition on a quotient does not depend on the representative chosen |
| **Structural shapes** | |
| Prove a property for all natural numbers | induction (weak, strong), well-ordering, or descent |
| Prove a property for all formulas, terms or trees | structural induction on construction |
| Prove a statement about all elements of a recursively defined set | induction on the recursive definition |
| Prove termination | exhibit a measure into a well-founded order that strictly decreases |
| Prove algorithm correctness | loop invariants, pre/post conditions and Hoare logic or induction on input size |
| Prove impossibility | an invariant, a counting or parity argument, a diagonal argument, or reduction to a known impossible case |
| Prove existence of an extremal object | maximise or minimise a quantity over a finite or well-ordered set and exploit minimality |

Verification Logics and Program Reasoning:
Hoare Logic Rules: assignment {P[x := e]} x := e {P}; sequence {P} S1 {R}, {R} S2 {Q} give {P} S1; S2 {Q}; conditional with {P and B} S1 {Q} and {P and not B} S2 {Q}; while loop with invariant I: {I and B} S {I} gives {I} while B do S {I and not B}; consequence rule strengthens preconditions and weakens postconditions
Weakest Precondition Calculus: wp(x := e, Q) = Q[x := e]; wp(S1; S2, Q) = wp(S1, wp(S2, Q)); wp(if B then S1 else S2, Q) = (B implies wp(S1, Q)) and (not B implies wp(S2, Q)); wp(skip, Q) = Q; wp is conjunctive and monotone (Dijkstra)
Strongest Postcondition and Verification Conditions: sp(x := e, P) = exists x_0 (x = e[x := x_0] and P[x := x_0]); verification condition generation reduces a Hoare triple with invariants to first-order implications discharged by SMT solvers (Why3, Boogie, Dafny, Frama-C WP)
Loop Invariant Synthesis: invariants are found by templates, abstract interpretation, Craig interpolation, IC3/PDR and machine learning; a strengthened invariant must be inductive (initiation, consecution) and imply the property (sufficiency)
Total Correctness and Variants: a variant expression v in a well-founded order with {I and B and v = k} S {I and v < k}; the termination argument for gcd by Euclid uses v = b
Floyd's Inductive Assertion Method: cut points in the control flow graph with assertions, verification conditions along each path between cut points; partial correctness is an inductive-invariant check, termination needs ranking functions at cut points
Separation Logic Frame Rule: {P} C {Q} implies {P * R} C {Q * R} when C does not modify variables free in R; the heap points-to assertion x -> v and the separating conjunction give local reasoning
Incorrectness Logic: under-approximate triples [P] C [Q] where Q is reachable post-states, supporting bug finding without false positives (O'Hearn 2019)
Refinement Calculus and Event-B: correctness by construction through refinement steps between abstract and concrete specifications (Back, Morgan); Event-B proof obligations are discharged by Rodin provers
Specification Logics: TLA+ (temporal logic of actions, Lamport) combines first-order set theory and LTL for specifying concurrent systems, with model checker TLC and prover TLAPS; Alloy uses relational first-order logic with bounded SAT-based analysis (small scope hypothesis)
Symbolic Execution: executing programs on symbolic inputs with path conditions queried by SMT solvers; path explosion is exponential in the number of branches (2**k paths for k independent branches), mitigated by merging and summarisation
Invariant Strengthening: when an invariant is not inductive the counterexample to induction (CTI) of the failed step guides the strengthening; IC3 does this with clause generalisation per frame
Rely-Guarantee and Owicki-Gries: proof systems for shared-memory concurrency with interference-freedom checks; the number of checks grows quadratically in the number of assertions and atomic actions
Type Systems as Verification Logics: the Curry-Howard reading makes type checking a proof-checking problem; refinement and dependent types verify programs inside the type checker
Abstract Interpretation Soundness: a Galois connection (alpha, gamma) between concrete and abstract domains gives sound over-approximation of reachable states with widening for termination (Cousot-Cousot 1977)

Complexity of Logical Decision Problems:
| expression | result |
|---|---|
| **Propositional problems** | |
| SAT | NP-complete |
| TAUT (validity) | coNP-complete |
| 2-SAT | NL-complete (linear time) |
| HORN-SAT | P-complete (linear time) |
| XOR-SAT | in P by Gaussian elimination over GF(2); complete for parity-L |
| #SAT | #P-complete (also for 2-SAT and Horn) |
| QBF | PSPACE-complete (for k alternations Sigma_k^p or Pi_k^p) |
| DQBF (dependency quantified Boolean formulas) | NEXPTIME-complete |
| Boolean formula value problem | in NC1 (Buss 1987), ALOGTIME-complete under DLOGTIME reductions |
| Boolean circuit value problem | P-complete |
| Circuit-SAT | NP-complete; Circuit equivalence coNP-complete |
| Minimum DNF (smallest equivalent DNF) | Sigma_2^p-complete (Umans 2001) and Sigma_2^p-hard to approximate within n**(1/4 - eps) |
| MAX-SAT | NP-hard; 7/8-approximation for MAX-3-SAT optimal unless P = NP; MAX-2-SAT 0.94 |
| **First-order and modal problems** | |
| FO validity | undecidable, r.e. |
| FO model checking (combined complexity) | PSPACE-complete; data complexity in AC0 |
| Conjunctive query evaluation and containment | NP-complete |
| Finite satisfiability of FO | undecidable (Trakhtenbrot), r.e. |
| FO2 satisfiability | NEXPTIME-complete |
| Modal K, T, S4 satisfiability | PSPACE-complete |
| Modal S5 satisfiability | NP-complete |
| Intuitionistic propositional validity | PSPACE-complete |
| LTL satisfiability and model checking | PSPACE-complete |
| CTL satisfiability | EXPTIME-complete; CTL model checking P-complete |
| CTL* satisfiability | 2EXPTIME-complete |
| PDL satisfiability | EXPTIME-complete |
| Modal mu-calculus model checking | in NP intersect coNP, quasi-polynomial time |
| MSO over finite words | non-elementary |
| Presburger arithmetic | 2EXPSPACE upper bound, NTIME(2**(2**(c*n))) lower bound |
| Real closed fields | the full first-order theory needs doubly exponential time in the number of variables, with a matching lower bound (Davenport-Heintz, Weispfenning); existential fragment in PSPACE |
| Linear logic provability | undecidable (LL), PSPACE-complete (MALL), NP-complete (MLL) |
| Word equations | in PSPACE (Plandowski), NP-hard |
| **Proof-system problems** | |
| Frege proof length | NP = coNP iff polynomially bounded proofs exist for some system (Cook-Reckhow) |
| Minimal resolution proof size | NP-hard to compute and hard to approximate (Alekhnovich-Buss-Moran-Pitassi) |
| Automatizability | resolution is not automatizable unless P = NP (Atserias-Muller 2019), tree-like resolution is automatizable in quasi-polynomial time (Beame-Pitassi) |

==================== MODEL THEORY, AUTOMATED REASONING AND FORMAL PROOF PRACTICE ====================

Model Theory Beyond Completeness:
Types and Saturation: a complete n-type over a set A of parameters is a maximal consistent set of formulas in n free variables; a model is kappa-saturated if it realises every type over fewer than kappa parameters; a complete countable theory has a countable saturated model iff it has countably many complete n-types for every n
Omitting Types Theorem: a countable theory T and a non-isolated type p: there is a countable model of T omitting p; an isolated type is realised in every model
Ryll-Nardzewski Theorem: a complete countable theory is aleph_0-categorical iff for each n there are only finitely many complete n-types iff for each n there are only finitely many formulas in n free variables up to equivalence
Stability and Morley Rank: a theory is kappa-stable if over any set of size kappa there are only kappa types; omega-stable theories (algebraically closed fields, vector spaces over a fixed field, the theory of an equivalence relation with infinitely many infinite classes) have Morley rank and prime models over sets; Shelah's classification theory sorts theories into stable, simple, NIP and others
O-Minimality: an ordered structure is o-minimal if every definable subset of the line is a finite union of points and intervals; real closed fields (Tarski), R_an and R_exp (Wilkie) are o-minimal; used in tameness results
Quantifier Elimination Criteria: a theory has QE iff every primitive existential formula exists y (conjunction of atomic and negated atomic) is equivalent to a quantifier-free formula, test used for DLO, ACF, RCF, Presburger with divisibility
Ultraproducts and Ultrapowers: the ultrapower of N by a non-principal ultrafilter is a non-standard model of true arithmetic; the hyperreals *R satisfy transfer (the same first-order sentences as R)
Transfer Principle: every first-order sentence true in R is true in *R (Los), used for infinitesimal calculus (Robinson) and for compactness arguments
Elementary Chains and Union: the union of an elementary chain of models is an elementary extension of each; basis of Lowenheim-Skolem constructions and Tarski-Vaught
Preservation Theorems: a theory is preserved under substructures iff axiomatised by universal sentences (Los-Tarski); under unions of chains iff by exists-forall sentences (Chang-Los-Suszko); under homomorphic images iff by positive sentences (Lyndon)
Interpolation and Definability: Craig interpolation holds for first-order logic; Beth: implicit definability implies explicit definability; Lyndon interpolation gives monotone interpolants
Hrushovski Constructions and Zilber's Trichotomy: counterexamples to Zilber's conjecture about strongly minimal sets; Mordell-Lang for function fields by model theory (Hrushovski 1996)
Ax-Grothendieck Theorem: every injective polynomial map from C**n to C**n is surjective, proved by compactness: it holds over algebraic closures of finite fields, transferred to characteristic zero by the Lefschetz principle (ACF_0 and ACF_p are linked by the sentences true in all large characteristics)
Lefschetz Principle: a first-order sentence in the language of rings is true in ACF_0 iff true in ACF_p for all but finitely many primes p iff true for infinitely many p
Existentially Closed Structures: Robinson's model completeness; ACF is the model companion of the theory of fields, RCF of ordered fields, and DLO is the model completion of linear orders (through Fraisse amalgamation)
Fraisse Limits: a Fraisse class (hereditary, joint embedding, amalgamation) has a unique countable homogeneous limit (Q for finite linear orders, the random graph for finite graphs, the Urysohn space for finite metric spaces rational-valued)

Automated Reasoning Landscape:
Resolution Provers: Vampire, E, SPASS and Prover9 implement superposition (ordered resolution plus equality) with term indexing (discrimination trees, code trees) and the given-clause loop; the TPTP library and the CASC competition track performance
Given-Clause Algorithm: maintain passive and active clause sets; select a given clause by weight or age ratio (pick-given ratio), infer with the active set, simplify (forward and backward subsumption, demodulation), add to passive; redundant clauses are deleted
Term Orderings: the Knuth-Bendix order (KBO, symbol weights plus a precedence) and the lexicographic path order (LPO) orient equations; refutation completeness of superposition needs a simplification ordering that is total on ground terms
Equational Reasoning: Knuth-Bendix completion, rewriting modulo AC (associativity-commutativity), E-unification (decidable for syntactic, AC, undecidable for general theories); equational unification type hierarchy: unitary, finitary, infinitary, nullary
Higher-Order Unification: undecidable in general (Huet 1973, Goldfarb 1981), semi-decidable; Huet's pre-unification and Miller pattern unification (linear-time decidable fragment with unique mgu, used in lambda Prolog and Isabelle)
Tableaux Provers and Connection Method: leanCoP and other connection provers use clause structure with free variables and iterative deepening; model elimination (Loveland) is a refinement of linear resolution
Instance-Based Methods: Inst-Gen and iProver generate instances guided by SAT solvers (propositional abstraction of the Herbrand base) and are complete for first-order logic with sound model generation
Finite Model Finders: Paradox, Mace4 and SAT-based searches check small domains (a finite model of size n requires n**arity ground atoms and n**k ground instances per k-ary quantifier block); sound for satisfiability, never for validity
Hammers and Proof Reconstruction: Sledgehammer (Isabelle) and CoqHammer translate goals to first-order logic with relevance filtering of lemmas, call ATPs, and reconstruct proofs via metis or SMT certificates
Interactive Theorem Provers: Coq, Lean, Isabelle, HOL Light, Agda, Mizar and ACL2 verify proofs with a small trusted kernel (de Bruijn criterion); formal verification of the Four Colour Theorem, Odd Order Theorem (Gonthier 2012, 170000 lines), Kepler conjecture, CompCert and seL4 are landmark developments
Proof Terms and Certificates: proofs are checked by independent small checkers (DRAT, LRAT, Alethe for SMT, TSTP derivations for ATPs); the checker is much smaller than the solver and can be verified
Neural and Learning-Guided Provers: premise selection, clause selection and tactic prediction with learned models (DeepMath, GPT-f, AlphaProof); the kernel still verifies every proof so errors cost time but never soundness
Proof Search in Lean and Isabelle Tactics: tactics like simp, omega, linarith, ring, decide, norm_num and aesop automate fragments (linear arithmetic by Fourier-Motzkin or simplex certificates, ring identities by normalisation) producing kernel-checked terms
Quantifier Elimination Tactics: CAD-based tactics for real closed fields (e.g. Z3 nlsat), Cooper-based omega for Presburger, and Positivstellensatz certificates by SOS programming for polynomial inequalities, certificates checked by exact rational arithmetic
Higher-Order Logic Provers: Satallax, Leo-III and Zipperposition with higher-order superposition extend first-order saturation with combinators or lambda-superposition (Bentkamp et al)

Formal Mathematics Landmarks:
Formalised Theorems: Four Colour Theorem (Coq 2005), Odd Order Theorem (Coq 2012), Kepler conjecture (HOL Light and Isabelle, Flyspeck 2014), Prime Number Theorem (Isabelle 2004, HOL Light), the Liquid Tensor Experiment (Lean 2022), sphere eversion (Lean 2022) and the ongoing Fermat's Last Theorem formalisation project (Lean)
Verified Software: CompCert C compiler (Coq), seL4 microkernel (Isabelle, 2009 functional correctness), CakeML, Fiat Crypto (used in Chrome), HACL* (F*), and the verified TLS stack miTLS; the proofs have tens to hundreds of thousands of lines
Proof Size Anecdotes: the Coq proof of the Odd Order Theorem is about 170000 lines with 15000 definitions and 4200 theorems; the Four Colour Theorem proof is tens of thousands of lines; the Flyspeck project needed years of work and substantial computation (approximate figures)
Mizar Mathematical Library: over 1,300 articles and 60,000 theorems (approximate) in a declarative Tarski-Grothendieck set theory language; the Journal of Formalized Mathematics
Metamath: a minimal formal system (set.mm) with about 40,000 proofs verified by a checker of a few hundred lines, with all proofs fully expanded to axioms
Lean Mathlib and Isabelle AFP: community libraries organised by topic, with the Archive of Formal Proofs holding thousands of entries and Mathlib hundreds of thousands of theorems (approximate)
Normalisation and Consistency of Type Theories: strong normalisation of a type theory implies its consistency (no closed term of the empty type) and makes proof checking decidable; by Godel's second theorem the normalisation proof lies beyond the strength of the theory itself
De Bruijn Criterion and Independent Checking: a proof assistant should produce proofs checkable by a small independent verifier; soundness bugs in SMT solvers have been found by fuzzing, which is why certificates and verified checkers are preferred

Compactness and Finitary Consequences:
Konig Lemma: every infinite, finitely branching tree has an infinite branch; equivalent over RCA0 to ACA0 for general trees, while weak Konig's lemma (binary trees) is the base of WKL0
De Bruijn-Erdos Theorem: an infinite graph is k-colourable iff every finite subgraph is k-colourable (compactness, or Zorn); the finite subgraph version fails for infinite chromatic number
Infinite Hall Theorem: a family of finite sets indexed by an infinite set has a system of distinct representatives iff Hall's condition holds for every finite subfamily (compactness); false for infinite sets in the family
Compactness and Ramsey: the infinite Ramsey theorem implies the finite one by compactness; the finite Ramsey theorem is provable in PA while its Paris-Harrington strengthening, true by the same compactness argument, is not
Compactness for Orders: every partial order extends to a linear order (Szpilrajn), by compactness from the finite case (this needs the Boolean prime ideal theorem for arbitrary orders)
Compactness Proof Pattern: to show an infinite structure exists, show every finite set of its finitary constraints is satisfiable and apply compactness (graph colouring, linear extensions, Hall's theorem, tilings of the whole plane from tilings of arbitrarily large squares)
Non-Compactness of Stronger Logics: second-order logic, the infinitary logic L_(omega_1,omega) and first-order logic with the quantifier Q_0 (there exist infinitely many) lack compactness, while the quantifier Q_1 (there exist uncountably many) keeps countable compactness (Keisler)
Tychonoff Link: propositional compactness is exactly compactness of the Cantor space {0,1}**P; the Boolean prime ideal theorem (BPI) is equivalent to the compactness theorem for propositional logic and strictly weaker than the axiom of choice
Completeness Equivalents: over RCA0 the completeness theorem for countable first-order theories is equivalent to WKL0 (Simpson), and the Henkin construction on a decidable theory gives a model computable from the halting problem 0'
Herbrand Compactness: unsatisfiability of a universal sentence is witnessed by a finite set of ground instances (a refutation tree is finite by Konig)
Computable Models: the finitely axiomatised theory Q has no computable consistent complete extension (essential undecidability); the complete consistent extensions of PA form the PA degrees, which contain low degrees by the low basis theorem (Jockusch-Soare)

Arithmetisation and Godel's Machinery:
Primitive Recursive Functions: closure of zero, successor, projections under composition and primitive recursion; includes addition, multiplication, exponentiation, bounded sums and products, bounded minimisation, divisibility, primality (decidable predicates), the n-th prime and sequence coding
Godel Numbering: assign codes to symbols, formulas and proofs by prime factorisation or pairing functions; syntactic operations (substitution, proof checking) become primitive recursive, so the provability predicate Prov_T(x) is Sigma_1
Beta Function Lemma: Godel's beta(c, d, i) = c mod (1 + (i+1)*d) represents any finite sequence a_0..a_(n-1) by suitable c, d (Chinese remainder theorem) so recursion is definable in first-order arithmetic with + and *
Representability: every recursive function is representable in Q, and every recursive set is strongly representable; Q is Sigma_1-complete (true Sigma_1 sentences are provable in Q)
Arithmetical Hierarchy: Sigma_n and Pi_n classes of arithmetic formulas with n alternating blocks of unbounded quantifiers; Sigma_1 = r.e. sets (Kleene normal form theorem), Delta_1 = recursive; strict hierarchy by diagonalisation; Post's theorem relates level n to the Turing jump 0**(n)
Omega-Consistency and Rosser: Godel's first theorem needs omega-consistency (or 1-consistency); Rosser's sentence R says that every proof of R is preceded by a shorter proof of not R, which needs only simple consistency
Provable Sigma_1 Completeness and Reflection: T proves A implies Prov_T(A) for Sigma_1 sentences A (Sigma_1-completeness, formalised in PA); the local reflection scheme Prov(A) implies A for all A is not provable in T by Lob's theorem
Consistency Statements Ordering: Con(T) is Pi_1; T + Con(T) is stronger than T, giving the iterated consistency hierarchy T_0 = T, T_(n+1) = T_n + Con(T_n) and the Turing progression of Feferman (completeness of Pi_1 truths along ordinal notations)
Truth Predicates: for each n there is a Sigma_n truth predicate for Sigma_n sentences (partial truth definitions), but no arithmetical truth predicate for all sentences (Tarski)
Tennenbaum Theorem: no countable non-standard model of PA has recursive addition or multiplication (1959)
Independent Sentences of PA: Paris-Harrington (1977), Kanamori-McAloon and Friedman's finite forms of Kruskal's theorem and the graph minor theorem are true, finite and expressible in arithmetic but unprovable in PA (or stronger systems)
Hilbert's Programme: Hilbert's finitary consistency programme for arithmetic is refuted by the second incompleteness theorem in its original form; relative versions persist (Gentzen's epsilon_0, proof mining, predicative analysis up to Gamma_0 of Feferman-Schutte)
Conservation Results: WKL0 is conservative over primitive recursive arithmetic for Pi_2 sentences (Friedman), ACA0 is conservative over PA for arithmetical sentences, ZFC is conservative over ZF for arithmetical sentences (indeed Pi^1_2, by Shoenfield absoluteness and constructible universe)

Extensions of First-Order Logic:
Infinitary Logic L_(kappa,lambda): allows conjunctions and disjunctions of fewer than kappa formulas and blocks of fewer than lambda quantifiers; L_(omega_1,omega) defines the standard model N up to isomorphism (every element is a numeral, a countable disjunction) and by Scott's isomorphism theorem every countable structure is characterised up to isomorphism by one L_(omega_1,omega) sentence
Barwise Compactness and Completeness: the countable fragments L_A of L_(infinity,omega) over countable admissible sets are complete and compact in the Barwise sense; Lopez-Escobar interpolation holds in L_(omega_1,omega)
Generalised Quantifiers: Mostowski-Lindstrom quantifiers (there exist infinitely many, there exist uncountably many, most, even) extend first-order logic; the logic with Q_0 (infinitely many) is not compact in the strong sense but retains the Lowenheim-Skolem property down to countable models
Free Logic: quantifier rules without the assumption that every term denotes (instantiation guarded by an existence predicate E!(t)); removes the nonempty domain commitment
Definite Descriptions: Russell's theory treats the F is G as exists x (F(x) and forall y (F(y) implies y = x) and G(x)), preserving the law of excluded middle but with scope ambiguity; Frege-Strawson versions use presuppositions
Independence-Friendly Logic: Hintikka-Sandu IF logic with slashed quantifiers expresses Henkin (branching) quantifiers and is equivalent in expressive power to existential second-order logic, so it is not compact
Fixed-Point Logics: FO(LFP), FO(PFP) and FO(IFP) extend FO by inflationary, least and partial fixed points; capture P and PSPACE on ordered structures (Immerman-Vardi, Abiteboul-Vianu); mu-calculus over transition systems is the modal fragment
Counting Logics: FO with counting quantifiers (exists at least k) restricted to two variables, C2, is decidable (NEXPTIME-complete); the finite-variable logic C**(k+1) matches the k-dimensional Weisfeiler-Leman refinement (Cai-Furer-Immerman), and CFI graphs show that no fixed C**k captures P
Weisfeiler-Leman and Logic: two graphs are distinguished by the k-dimensional Weisfeiler-Leman algorithm iff some sentence of C**(k+1) separates them; one-dimensional WL equals colour refinement equals C**2 and is complete on trees and forests
Linear and Hybrid Quantifiers: branching quantifiers, Henkin quantifiers and dependence logic (Vaananen) interpret formulas by team semantics; dependence logic is equivalent to existential second-order logic on sentences
Team Semantics: truth defined for sets of assignments (teams); inclusion logic is equivalent to greatest-fixed-point logic and expresses graph reachability, while independence logic captures existential second-order logic
Coalgebraic Logic: modal logics for coalgebras via predicate liftings generalise Kripke semantics (probabilistic, neighbourhood and weighted frames), with Hennessy-Milner theorems for expressive functors
Neighbourhood Semantics: a neighbourhood function N(w) of sets of worlds replaces accessibility, with box A true at w iff the truth set of A lies in N(w); classical modal logic E (congruence rule only) is complete for neighbourhood frames, and Montague-Scott semantics encodes non-normal logics
Probabilistic and Graded Modal Logics: graded modalities diamond_k A (at least k successors satisfy A) give description logics with number restrictions; probabilistic logic with operators L_r A (probability at least r) is complete for Markov chain models with weak completeness
Quantified Modal Logic: the Barcan formula forall x box A implies box forall x A is valid on a frame iff domains do not grow along accessibility (D(v) is a subset of D(w) when wRv); the converse Barcan formula iff domains do not shrink; monadic quantified modal logic over K is undecidable (Kripke 1962)
Intensional and Hyperintensional Logics: Montague grammar with intensional types (possible worlds), the logic of Kripke's rigid designators and Carnap-Lewis intensions; Fine's truthmaker semantics and hyperintensional operators distinguish necessarily equivalent sentences

Phase Transitions of Related Random Problems:
Random 2+p-SAT: a random formula with (1-p)*alpha*n 2-clauses and p*alpha*n 3-clauses behaves like 2-SAT (satisfiable with high probability iff alpha*(1-p) < 1) for p up to a tricritical value p_0 between 0.4 and 0.696 (Achlioptas-Kirousis-Kranakis-Krizanc), with the statistical-physics estimate p_0 about 0.413 (Monasson et al), interpolating between alpha_2 = 1 and alpha_3
Random k-XOR-SAT Structure: unsatisfiability arises from linear dependencies, and the threshold coincides with the appearance of a core in the underlying random hypergraph; solution space has no clustering gap beyond the threshold and is solved by Gaussian elimination, unlike k-SAT
Random Graph Colouring: the chromatic number of the binomial random graph G(n, d/n) is concentrated on two consecutive values (Achlioptas-Naor), and the k-colouring threshold average degree is 2 k ln k - ln k - 1 + o_k(1) (Coja-Oghlan et al); 3-colourability threshold average degree is about 4.69 (numerical)
Random NAE-k-SAT and 1-in-k-SAT: thresholds for not-all-equal k-SAT are about 2**(k-1) ln 2 - ln 2 / 2 - 1/4 + o(1) (Coja-Oghlan and Panagiotou) and for random 1-in-3-SAT (exactly one true literal) about 0.62 clause-to-variable ratio (numerical)
Random CSP Model RB: the Xu-Li model of random constraint satisfaction has an exactly located satisfiability threshold and a forced-satisfiable variant, used for hard benchmark generation
Pseudo-Boolean Random Thresholds: random linear constraints sum a_i x_i <= b over 0/1 variables show sharp thresholds depending on the coefficient distribution
Number Partitioning Threshold: for n random integers of m bits a perfect partition exists with high probability iff m/n < 1 (Borgs-Chayes-Pittel 2001, Mertens), so the problem has a sharp phase transition and the number of solutions is sharply concentrated below the threshold
Clustering and Condensation Thresholds: in random k-SAT the solution space splits into exponentially many clusters at density about 2**k * ln k / k, a condensation density lies below alpha_k, and above alpha_k there is no solution; Ding-Sly-Sun prove alpha_k by a first-moment computation that is exact for the weighted cluster count
Overlap Gap Property: above the algorithmic threshold the solution space has gaps between overlap values that obstruct stable (local) algorithms (Gamarnik-Sudan); lower bounds for algorithms such as WalkSAT-type and message-passing derive from it
Statistical Physics Methods: replica symmetric, 1RSB and full RSB cavity predictions locate thresholds; survey propagation and belief propagation with decimation derive from them; rigorous proofs for large k use the second moment on the number of cluster-weighted solutions

Classic Reasoning Puzzles Checked by Search:
Einstein Zebra Puzzle: the 15-constraint puzzle (five houses, nationalities, colours, drinks, cigarettes, pets) has exactly one solution, with the Japanese owning the zebra and the Norwegian drinking water (verified by exhaustive search over all permutations)
Knights and Knaves: islanders are knights (always truthful) or knaves (always lying); a statement S by a person x is encoded as K(x) iff S, so single statements reduce to propositional satisfiability and the puzzle is solved by truth table
Muddy Children Puzzle: n children each see the others' foreheads, the father announces at least one is muddy; with k muddy children the muddy ones declare on the k-th round (induction on k, shown by public announcement logic with knowledge S5_n)
Three Wise Men and Hat Puzzles: common knowledge and public announcements turn the puzzles into epistemic updates; with finitely many hats and monotone information the reasoning is induction on the number of rounds
Monty Hall and Conditional Puzzles: solved by an explicit sample space and Bayes' rule, switching wins with probability 2/3 (enumerate the 3 car positions times the host's choices)
Liar and Truth-teller Chains: chains of sentences each asserting the next is false (an odd cycle is paradoxical, an even cycle is two consistent assignments), analysed by 2-colouring of the dependency graph

First-Order Definability Table:
| expression | result |
|---|---|
| **Not first-order definable (Ehrenfeucht-Fraisse, compactness or Gaifman locality)** | |
| Even cardinality of a finite set | not definable by any first-order sentence in the empty signature (duplicator wins n-round games on sets of sizes n and n+1) |
| Even cardinality of a finite linear order | not first-order definable in the language of order (orders of size 2**n and 2**n + 1 agree on rank n) |
| Connectivity of finite graphs | not first-order definable (locality; two cycles versus one cycle) |
| Graph reachability and transitive closure | not first-order definable on finite graphs (needs fixed points or SO) |
| Acyclicity of finite graphs and 2-colourability | not first-order definable (locality) |
| Finiteness of a structure | not first-order definable (compactness: finite models of arbitrary size force an infinite model) |
| Well-order of a linear order | not first-order definable (compactness: descending chains of constants) |
| Torsion group | not first-order axiomatisable (compactness with elements of unbounded order) |
| The standard model of arithmetic N | not characterised up to isomorphism by any first-order theory (non-standard models exist) |
| Uncountability | not first-order definable (downward Lowenheim-Skolem) |
| **First-order definable properties** | |
| Having at least k elements | exists x_1 ... x_k pairwise distinct |
| Having exactly k elements | at least k and not at least k+1 |
| Graph has diameter at most d | for every x, y there is a path of length at most d expressed with d-1 existentials (fixed d) |
| Graph contains a fixed subgraph H | a sentence with card(V(H)) existential quantifiers |
| Graph is a clique, is triangle-free, has maximum degree at most d | quantifier-bounded first-order sentences |
| Group is abelian, nilpotent of class at most c | an equation sentence |
| Dense order, no endpoints | single sentences |

Finite Model Theory Landmarks:
Fagin-Stockmeyer Correspondences: over ordered finite structures existential SO equals NP (Fagin), Sigma_k^1 equals Sigma_k^p and full SO equals the polynomial hierarchy (Stockmeyer), FO(PFP) equals PSPACE (Abiteboul-Vianu)
Immerman Result on Evenness: the fixed-point logic FO(LFP) over unordered finite structures cannot define evenness of the domain size, which is why capturing P needs an order or other extension
Failure of Classical Theorems on Finite Structures: compactness, completeness (Trakhtenbrot), Craig interpolation (Rosen) and the preservation theorems of Los-Tarski (Tait) and Lyndon (Ajtai-Gurevich) fail over finite structures
Locality and Zero-One Laws: first-order sentences have limiting probabilities 0 or 1 on uniform random graphs (Glebskii et al, Fagin); the 0-1 law also holds for FO(LFP) and finite-variable infinitary logic, but fails for monadic second-order logic (Kaufmann-Shelah)
Query Languages: relational algebra and relational calculus equal first-order logic (Codd), conjunctive queries are NP-complete for combined complexity and in AC0 for data complexity; Datalog adds recursion; FO with aggregation cannot express connectivity
Courcelle Applications: on graphs of bounded treewidth every MSO property (3-colourability, Hamiltonicity, vertex cover size) is decidable in linear time; the multiplicative constant is a tower of exponentials in the formula
Descriptive Complexity Table: FO = AC0, FO plus majority = TC0, FO plus DTC = L, FO plus TC = NL, FO plus LFP = P, FO plus PFP = PSPACE, existential SO = NP, SO = PH (all on ordered finite structures)

==================== FALLBACK AND APPROXIMATION METHODS: LOGIC, SAT AND PROOF ====================

Diagnosis and Method Selection:
Fragment Detection First: before any search test the cheap tractable classes in O(n + m): Horn and dual-Horn (count positive or negative literals per clause), 2-CNF (clause width), affine (XOR constraints recovered by gate detection), renameable Horn (a 2-SAT instance on the renaming variables), 0-valid and 1-valid; a hit gives a linear-time or Gaussian-elimination exact decision and the CDCL machinery is not needed (see 2-SAT Linear Time, Horn-SAT Linear Time, XOR-SAT, Schaefer Dichotomy)
Treewidth Diagnosis: compute a min-fill or min-degree elimination ordering of the primal or incidence graph in about O(n**2) time; if the width bound w is at most about 25 to 30 then dynamic programming over the tree decomposition decides SAT in O(2**w * poly) and counts models by the same table with polynomial weights, and knowledge compilation to d-DNNF has size at most n * 2**w
Structure Versus Randomness: uniform random k-CNF near density alpha_k is hard for every known solver (exponential in n); industrial instances have modularity-like community structure and heavy-tailed variable occurrence and are routinely solved with 10**6 variables by CDCL; measure the clause-to-variable ratio, the primal-graph modularity and the fraction of binary clauses to classify an instance before choosing a method
Counting-Hard Pattern Detection: pigeonhole-type cardinality constraints (at-most-one over large sets, matching and scheduling formulations), parity constraints and multiplier equivalence are exponentially hard for plain CDCL (resolution lower bounds: Haken, Urquhart, and for multipliers via algebraic arguments), so detect them by pattern (pairwise at-most-one groups, XOR cycles, adder-tree miters) and switch to cardinality detection with cutting planes, Gauss-Jordan reasoning or algebraic (polynomial calculus) reasoning
Heavy-Tail Diagnosis: run the solver on k >= 20 random seeds or variable orderings; a coefficient of variation of the runtime above 1 or a median far below the mean indicates a heavy-tailed (Pareto-like) distribution, in which case randomised restarts or a parallel portfolio give an expected speed-up; a near-constant runtime means search is deterministic in effect and more seeds do not help
Algorithm Selection Learning: SATzilla-style selection predicts the runtime of each solver from cheap instance features (variable and clause counts, ratio, balance of literal polarities, graph measures, probing statistics, short local-search and CDCL probe runs) and runs the predicted fastest, optionally with presolvers; the feature computation must cost much less than the solving time budget
Choosing Between Encodings: pairwise at-most-one for n <= 5 or 6, sequential counter or product encoding for larger n, totalizer or sorting network when the bound k varies and incremental tightening is needed, binary encoding only when propagation strength is irrelevant; the choice alters propagation strength more than size (see At-Most-One Sequential Counter, Cardinality Network Sizes)
First-Order Method Choice: Horn or Datalog goals go to SLD or bottom-up evaluation, effectively propositional (BSR) goals are instantiated and sent to SAT, finite-model queries go to a finite model finder in increasing domain size, equational goals to superposition with KBO or LPO, higher-order goals to higher-order superposition or hammers with first-order translation (see Automated Reasoning Landscape)
Theory Solver Selection: bounded-width bit-vector problems with few multipliers are bit-blasted (an n-bit adder costs O(n) gates, a multiplier or divider O(n**2), a barrel shifter O(n log n)), linear arithmetic uses simplex with branch and cut, difference constraints use negative-cycle detection, nonlinear real constraints use CAD-based or incremental-linearisation solvers, nonlinear integer constraints are incomplete by undecidability
Decision Procedure Versus Search Switching: if a formula is in a theory with a decision procedure that is polynomial for the fragment (difference logic, EUF congruence closure, convex linear arithmetic) use the theory solver inside DPLL(T) rather than encoding to SAT; if the arithmetic is wide and nonlinear, bit-blast under a bound and increase the bound as an under-approximation

Preprocessing, Inprocessing and Structure Exploitation:
Bounded Variable Elimination: eliminate variable x by replacing the clauses containing x or not x with all non-tautological resolvents when the number of resolvents does not exceed the number of removed clauses plus a growth bound (SatELite, Een-Biere 2005; solvers raise the bound in steps and limit the occurrence count); satisfiability is preserved, a reconstruction stack stores the removed clauses to extend models, and the cost per variable is O(occ(x)**2) clause resolutions with subsumption checking
Blocked Clause Elimination: a clause C is blocked on literal l in C if every resolvent of C with a clause containing not l is tautological; deleting blocked clauses preserves satisfiability (Kullmann, Jarvisalo-Biere-Heule) and can eliminate structure that blocks local search; covered clause elimination generalises it; model reconstruction flips the blocking literal when needed
Equivalent Literal Substitution: strongly connected components of the binary implication graph (Tarjan, O(n + m)) are literals that must be equal; replace each component by a representative literal and remove duplicate and tautological clauses
Failed Literal Probing: assume literal l and propagate; if a conflict arises then not l is a unit; restricting probes to roots of the binary implication graph (Lynce-Marques-Silva) keeps the cost to one propagation per root, and hyper-binary resolution adds the implied binary clauses found on the way
Vivification: for a clause C, assume the negation of its literals one at a time and propagate; if a conflict or an implied literal occurs, C is shortened or removed (Piette-Hamadi-Sais, Luo et al); the cost is one propagation per clause literal and it strengthens both original and learned clauses
Subsumption and Self-Subsuming Resolution: backward subsumption uses occurrence lists on the literal with the fewest occurrences and a 64-bit clause signature (one AND test) as a filter before the subset check; self-subsuming resolution strengthens D to D minus l when C minus l' subsets D for a resolving pair
Bounded Variable Addition: a biclique of m * n binary clauses (a_i or b_j) is replaced by m + n clauses (a_i or x), (not x or b_j) with one fresh variable, a quadratic-to-linear compression that preserves projected models (checked for m = 3, n = 4: 12 clauses to 7) and is expressible in DRAT as extended resolution (Manthey-Heule-Biere 2012)
Gauss-Jordan Inprocessing: detect XOR constraints from clause patterns (2**(k-1) clauses over k variables), keep them in a GF(2) matrix and propagate with row reduction during search (CryptoMiniSat); polynomial on Tseitin-type formulas where resolution is exponential (a Tseitin system on K4 with odd total charge is refuted by GF(2) elimination, checked)
Cardinality Detection and Pseudo-Boolean Reasoning: recover at-most-k constraints from pairwise clause groups and from adder encodings, solve with cutting-plane reasoning (division and saturation rules, as in RoundingSat), which gives polynomial-size refutations of the pigeonhole principle that resolution cannot have
Extension Variables and Extended Resolution: introducing a definition y <-> (a and b) is a conservative step; Cook 1976 gave polynomial-size extended resolution proofs of the pigeonhole principle; modern solvers use it implicitly through bounded variable addition and through re-encoding of cardinality constraints
Algebraic Proof Methods for Arithmetic Circuits: equivalence of multiplier circuits is hard for CDCL; computer-algebra approaches (Groebner basis or polynomial calculus with modular elimination over rewritten gate polynomials, e.g. AMulet and related tools) verify multipliers with a certified proof in the PAC format
Symmetry Breaking: compute the automorphism group of the formula graph (colour-refinement plus search, nauty, Bliss or saucy) and add lex-leader constraints for generators (Shatter, BreakID: O(n) clauses per generator, static) or learn symmetric clauses dynamically; for the pigeonhole formula it removes the S_(n+1) x S_n symmetry, but static lex-leader constraints for generators only partially break the symmetry
Lookahead Cubes: a lookahead solver (march) picks branching literals by measured propagation gain and cuts the tree when the number of free variables falls below a threshold (depth or variable-count cutoff), producing cubes that CDCL solves in parallel; this is the cube-and-conquer scheme behind the Pythagorean triples and Schur five proofs
Dynamic Programming on Tree Decompositions: SAT in O(2**w * n) and counting in O(2**w * n) arithmetic operations on bounded-width structure; implementations compile the formula to a join tree with projected counting (DPMC, sharpSAT-TD) and are competitive with component-caching solvers for width below about 20
Knowledge Compilation: d-DNNF, SDD and OBDD representations support model counting, conditioning and weighted counting in time linear in the compiled size; the compilation can be exponential, so use a compiler with a time and size budget (c2d, D4) and fall back to sampling when it fails
BDD Variable Ordering: optimal ordering is NP-complete (Bollig-Wegener); heuristics are static (interleaving related bits) or dynamic (Rudell sifting: move each variable through all positions, keep the best); an n-bit adder has a linear-size OBDD under interleaved ordering and exponential size under the separated ordering, while the middle output bit of an n-bit multiplier needs exponential OBDD size for every ordering (Bryant 1991)
Ackermann and Congruence Encodings: eliminating uninterpreted function applications f(x_i) by fresh variables and adding congruence constraints x_i = x_j implies f_i = f_j costs n*(n-1)/2 constraints per function symbol (quadratic), versus congruence closure in O(n log n) lazily
Small-Model Bounds: ILP feasibility has a solution whose entries are bounded by n*(m*a)**(2*m+1) for m constraints, n variables and coefficients of absolute value at most a (Papadimitriou), so bounded-domain encodings to SAT are complete once the bound is large enough, at the price of bit-blasting width O(m log(m*a))

Local Search and Message Passing:
WalkSAT and Focused Random Walk: pick a random unsatisfied clause, with noise probability p flip a random variable of it, otherwise flip the variable of minimum break count (the freebie move with break 0 is taken when available); noise is tuned between about 0.5 and 0.6 for random 3-SAT, and make and break counts are maintained incrementally in O(occurrences of the flipped variable) per flip
probSAT Break-Only Rule: choose a variable x of the unsatisfied clause with probability proportional to (eps + break(x))**(-cb) (polynomial form, eps = 0.9 and cb about 2.06 for 3-SAT) or cb**(-break(x)) (exponential form, cb about 2.5 for 3-SAT, 3.7 for 5-SAT, 5.4 for 7-SAT) (Balint-Schoning 2012); it needs no restarts or noise and solves large random 3-SAT up to density about 4.2
Papadimitriou 2-SAT Random Walk: for a satisfiable 2-CNF the unbiased focused random walk finds a solution in expected at most n**2 flips (gambler's ruin on the Hamming distance to a fixed solution, which decreases with probability at least 1/2 at each step); simulation on n = 20 satisfiable instances gave a mean of about 27 flips, far below the bound 400
Schoning Restarts as an Exact Method: restart after 3n flips and repeat about (4/3)**n times for 3-SAT; the random walk with restarts is the only incomplete method with a proven exponential-time guarantee (see Schoning Algorithm)
GSAT and Tabu Variants: flip the variable with the largest net gain in satisfied clauses (including sideways moves) with random restarts (Selman-Levesque-Mitchell 1992); tabu lists and plateau walks avoid cycling, and weighted versions add clause weights that increase on unsatisfied clauses (breakout method)
Clause Weighting Local Search: SAPS (scaling and probabilistic smoothing), PAWS (pure additive weighting), Sparrow (weights with probability distribution over break values), yalsat and CCAnr (configuration checking: a variable may flip only if a neighbour variable changed since its last flip, which prevents short cycles) are the state of the art for structured satisfiable instances
Local Search Inside CDCL: solvers such as Kissat and CaDiCaL periodically run a short local search (WalkSAT or probSAT style) from the saved phases and use the best assignment as the target phase (rephasing), which finds solutions faster on satisfiable instances with no effect on unsatisfiable ones
Survey and Belief Propagation Decimation: survey propagation passes messages along the factor graph (O(k) work per clause-variable edge per iteration) and fixes the most biased variables, then calls local search or unit propagation; it solves random 3-SAT with 10**6 variables up to density about 4.2 (Mezard-Parisi-Zecchina) while BP-guided decimation provably fails above density of order 2**k * ln k / k (Coja-Oghlan)
Failure Modes of Local Search: it cannot prove unsatisfiability, stalls on plateaus when break counts are uniformly positive, performs poorly on instances with long implication chains and equivalence structure (miters, bounded model checking) where unit propagation is essential, and its flip rate (millions per second) is useless when satisfying assignments are exponentially rare and isolated (frozen variables above the clustering density)
Simulated Annealing and Parallel Tempering: for MaxSAT and weighted constraint problems replace greedy flips by Metropolis moves at temperature T; parallel tempering exchanges replicas at neighbouring temperatures and improves ergodicity on rugged landscapes; no guarantee but standard on spin-glass-like random instances
Approximation Algorithms for MaxSAT: random assignment satisfies 1 - 2**(-k) of the clauses of a k-CNF in expectation, Johnson's derandomised greedy achieves the same deterministically, SDP rounding gives 0.878 for MAX-2-SAT (Goemans-Williamson), improved to 0.940 (Lewin-Livnat-Zwick), and Hastad's theorem shows 7/8 for MAX-3-SAT is optimal unless P = NP

Portfolio, Restart and Parallel Strategies:
Luby Universal Restart Strategy: restart after t_i * u conflicts with t = 1, 1, 2, 1, 1, 2, 4, 1, 1, 2, 1, 1, 2, 4, 8, ... (checked), whose first 2**k - 1 terms sum to k * 2**(k-1); it is within a logarithmic factor of the optimal fixed restart cutoff for any runtime distribution (Luby-Sinclair-Zuckerman) without knowing the distribution
Dynamic Restarts and Blocking: glucose-style restarts when the average LBD of the last 50 conflicts exceeds the global average by a factor 1/0.8, blocked when the trail is unusually large (the solver is close to a solution); stable and focused modes alternate with geometric growth of the mode lengths in current solvers
Parallel Portfolio Speed-Up Law: running k independent randomised copies and stopping at the first finish has expected time E[min of k i.i.d. runs]; the speed-up is about k for an exponential runtime distribution, superlinear for heavy-tailed distributions, and 1 for deterministic runtimes; sequential round-robin interleaving of k solvers costs at most k times the best solver
Clause Sharing Policy: exchange learned clauses of LBD at most 2 and size at most 8 (or by adaptive thresholds) between portfolio members, import at restart points, filter duplicates by hashing; unrestricted sharing floods memory and slows propagation, no sharing wastes learning
Cube-and-Conquer Scheduling: the lookahead phase produces cubes in a tree; load imbalance is the main loss, so use many more cubes than cores (10 to 100 times), order by predicted difficulty, and stop remaining cubes when one is satisfiable; for unsatisfiable instances the total work is the sum over cubes and can exceed the sequential time on easy instances
Divide-and-Conquer by Variable Partition: guiding-path or scattering partitions assign the first d decisions on 2**d subproblems; with dynamic work stealing the overhead stays small but imbalance can be large because the subtree sizes are heavy-tailed
Anytime and Interruptible Solving: run a fast incomplete method (local search or preprocessing with a short budget) before the complete solver, and give the complete solver the remaining budget, reusing learned units and phases; for MaxSAT report the best model found and the current lower bound so that the gap certifies approximation quality
Distributed Solving Hazards: communication cost is dominated by clause sharing, memory per node by learned clause databases (the database grows roughly linearly with conflicts until reduction), and reproducibility requires deterministic synchronisation barriers, which reduce speed-up

Bounded and Unbounded Model Checking:
BMC Encoding Cost: unrolling a transition relation of size size(T) for k steps gives O(k * size(T)) clauses and k * state-width variables, with a property clause over all k+1 frames; a 3-bit counter has a counterexample to "value is never 7" first at k = 7 (checked); bugs of depth d need k >= d, so the method is a refutation technique and proves absence of bugs only to depth k
Completeness Thresholds and Diameter: BMC becomes complete at k equal to the reachability diameter (longest shortest path from the initial states) or the recurrence diameter (longest loop-free path), which can be exponential in the number of state bits and is itself hard to compute (a QBF problem)
k-Induction: prove the property for k steps from the initial states (base case = BMC) and show that k consecutive good states cannot be followed by a bad state (step case); the simple-path constraint that states of a path are pairwise distinct adds C(k+1,2) disequality constraints of O(state width) clauses each, makes the method complete for finite systems at k at least the recurrence diameter, and non-inductive properties need strengthening invariants
IC3 and Property-Directed Reachability: maintain frames F_0 = Init, F_1, ... of clauses over-approximating the states reachable in at most i steps with F_i implies F_(i+1) and F_i and T implies F_(i+1) primed; block each counterexample to induction by a relative-inductive clause generalised by dropping literals, propagate clauses forward, and stop when F_i equals F_(i+1) (an inductive invariant) (Bradley 2011); every SAT call involves one transition step, so there is no unrolling cost
Interpolation-Based Model Checking: split the BMC refutation into A (initial states and one step) and B (remaining steps plus bad) and take the Craig interpolant as an over-approximate image; iterate until the interpolant implies the accumulated reached set (McMillan 2003); the interpolant size is linear in the proof size
CEGAR and Lazy Abstraction: abstract the program or system (predicate abstraction or localisation), model-check the abstraction, replay a counterexample on the concrete model by BMC, and on spuriousness refine with the unsat core or interpolants; lazy abstraction refines only along the explored path (Henzinger et al, McMillan Impact)
Symbolic Model Checking with BDDs: represent state sets and the transition relation as BDDs, compute images by relational product with early quantification and a partitioned (clustered) transition relation; this verified systems with about 10**20 states in 1990 (Burch-Clarke-McMillan-Dill) and with dynamic reordering handles larger designs, but fails on multiplier-like logic and wide data paths
Constrained Horn Clauses and Spacer: verification conditions of programs become constrained Horn clauses over arithmetic and arrays, solved by PDR over theories using model-based projection to generalise (Spacer, Komuravelli-Gurfinkel-Chaki); the decidable fragments are linear arithmetic with recursion-free clauses, in general the problem is undecidable
Partial Order Reduction: explicit-state exploration with ample, persistent or stubborn sets and sleep sets explores one representative interleaving of independent actions, replacing up to n! orderings of n independent steps by a small number of orderings while preserving deadlocks (and LTL without next when the stuttering and visibility conditions hold)
Symmetry Reduction: quotient the state space by the group of process permutations (up to factor n! for n symmetric processes) by storing canonical representatives; computing canonical forms is graph-isomorphism hard, so approximate orbit representatives are used
Bitstate Hashing: store states in a Bloom filter with k hash functions and m bits; after n states the false-positive (missed state) probability is (1 - e**(-k*n/m))**k, so coverage degrades gracefully but gives no proof (Holzmann supertrace)
Statistical Model Checking: estimate the probability of a property by sampling N >= ln(2/delta) / (2 * eps**2) random executions so that the estimate is within eps of the truth with confidence at least 1 - delta (Chernoff-Hoeffding; eps = 0.01 and delta = 0.01 need 26492 samples); sequential probability ratio tests reduce samples when the true value is far from the threshold; rare events need importance splitting or cross-entropy methods
LTL Model Checking Pipeline: translate the negated formula to a Buchi automaton of size up to 2**(O(length)) (on-the-fly tableau translation), take the product with the system and search for an accepting lasso by nested depth-first search or Tarjan SCC in O(size(M) * size(A)); SAT-based LTL BMC encodes a loop selector for the lasso with O(k * formula length) variables (Biere et al)
Determinisation Costs: determinising a Buchi automaton to Rabin or parity form costs 2**(O(n log n)) states (Safra, Piterman), so avoid it by using alternating, limit-deterministic or generalised Buchi automata for model checking, and use deterministic automata only for synthesis

SMT Theory Fallbacks and Combination Costs:
Incremental Linearisation: abstract each nonlinear term x * y by a fresh variable and refine with lemmas (sign and zero lemmas, monotonicity, tangent planes at the model point) only when the linear model violates the product (Cimatti-Griggio-Irfan-Roveri); effective on moderate-degree nonlinear integer and real problems, incomplete for unsatisfiable nonlinear integers where termination is not guaranteed
MCSAT and NLSAT: model-constructing satisfiability assigns theory variables incrementally and explains conflicts by a single CAD cell computed on demand (Jovanovic-de Moura 2012), avoiding the full projection; worst-case doubly exponential in the number of variables, usually fast with good variable orders
Interval Constraint Propagation and Delta-Decisions: contract boxes with interval arithmetic and branch (branch-and-prune); dReal decides the delta-weakening of a formula over bounded reals: unsat answers are exact, sat answers mean a delta-perturbation of the constraints is satisfiable (Gao-Avigad-Clarke); it handles transcendental functions that no CAD can
Virtual Substitution and Cylindrical Decomposition Tradeoff: virtual substitution (Weispfenning) eliminates variables of degree at most 2 or 3 with symbolic test points and is far cheaper than CAD for low degree; CAD handles any degree with doubly exponential cost in the number of variables; choose by degree and number of quantified variables
Sum-of-Squares Certificates for Polynomial Constraints: Positivstellensatz refutations of degree 2d need a Gram matrix of dimension C(n + d, d) (66 for n = 10, d = 2), solved by semidefinite programming and rounded to rational certificates checked in exact arithmetic; complete in principle (Stengle), practical only for small n and d
Cutting Planes and Branch-and-Cut for LIA: Gomory mixed-integer cuts and cuts from proofs (Dillig-Dillig), unit-two-variable-per-inequality special cases, the Omega test (exact elimination when a coefficient is plus or minus 1, otherwise dark and grey shadows); modern SMT solvers combine simplex, bound propagation, cuts and branching with diophantine equation solving (Griggio)
Automata-Based Presburger: construct a finite automaton for each atom and perform projection and determinisation per quantifier (LASH, MONA-style), with non-elementary worst case; it supports unbounded quantifier alternation where DPLL(T) cannot, and Cooper elimination with unit propagation is the alternative for small quantified instances
Fourier-Motzkin Growth and Alternatives: eliminating a variable with p lower and q upper bounds yields p * q inequalities, and repeated elimination of n variables can square the count each time, from m inequalities to about (m/2)**(2**n) (recurrence m -> (m/2)**2 gives 16, 64, 1024, 262144 for 16 inequalities); use simplex for feasibility and Fourier-Motzkin only for projection with redundancy removal (Chernikova, Imbert acceleration)
Model-Based Theory Combination Versus Arrangements: Nelson-Oppen over n shared variables for non-convex theories may need to try every arrangement, the Bell number B(n) of equivalence relations (B(10) = 115975, checked), so use model-based combination that asks for an equality only when the current model makes it true (de Moura-Bjorner), plus relevancy filtering
Combination with Finite-Domain Theories: bit-vectors are not stably infinite, so plain Nelson-Oppen is unsound; use polite theory combination (Ranise-Ringeissen-Zarba), gentle theories (Jovanovic-Barrett) or push bit-vector reasoning to bit-blasted SAT with the shared equalities encoded as XNOR gates
Bit-Vector Abstraction and Refinement: under-approximate by reducing widths or restricting values (a SAT answer is a valid model after check, an unsat answer is only for the restriction) and over-approximate by replacing multipliers and dividers with uninterpreted functions (an unsat answer is valid, a sat answer needs refinement lemmas); alternate until the two meet
Array Lemmas on Demand: instantiate read-over-write and extensionality lemmas only for indices appearing in the formula (weak equivalence graph, Christ-Hoenicke); the array property fragment (Bradley-Manna-Sipma) instantiates universally quantified guarded formulas over the index set, at a cost polynomial in the number of index terms to the power of the quantifier count
Quantifier Instantiation Strategies: E-matching with triggers (Simplify, Z3) instantiates modulo congruence classes and risks matching loops; model-based quantifier instantiation (Ge-de Moura) checks the current candidate model against the quantified formula and adds counterexample instances, and is complete for the essentially uninterpreted fragment; counterexample-guided quantifier instantiation (Reynolds et al) uses model values or bounds for linear arithmetic; finite model finding handles satisfiable cases; enumerative instantiation is a complete fallback for finite-signature fragments
String and Regular Constraint Solving: lazy length abstraction, normal forms for concatenation equalities, regular membership by Brzozowski derivatives or automata, bounded-length SAT encodings as an incomplete fallback; the satisfiability of word equations with length constraints is open, so solvers are incomplete
Floating-Point Reasoning: bit-blast with symbolic multiplier, divider and square-root circuits (SymFPU style) for exactness, or ICP with rounding-aware interval arithmetic for speed on wide formats, or search by real-valued optimisation of a distance function (XSat style, incomplete); use abstraction to the reals for properties insensitive to rounding
Optimisation Modulo Theories: branch-and-bound on the objective inside DPLL(T) with simplex over rationals (Sebastiani-Tomasi), lexicographic, Pareto and MaxSMT by core-guided search; the linear objective over LRA is solved exactly, over LIA by cuts and branching, with anytime lower and upper bounds

Quantified Formulas, QBF and Dependency Quantifiers:
QBF Solving by QCDCL: extend CDCL to quantifier prefixes with universal reduction (delete trailing universal literals from learned clauses) and long-distance resolution (Zhang-Malik); learned cubes for satisfiable branches; memory and proof size are exponential in the worst case since QBF is PSPACE-complete
QBF by Expansion and CEGAR: expansion solvers (RAReQS) expand universal variables incrementally by CEGAR over abstractions: a 2QBF exists x forall y phi is decided by alternating a SAT call for a candidate x on the instances collected so far with a SAT call refuting it by a counterexample y, which is added as a new instance; at most 2**(number of y variables) iterations, typically few
Dependency Schemes and QBF Preprocessing: standard and reflexive resolution-path dependency schemes weaken the prefix order so more variables can be reordered or eliminated; QBCE, universal expansion with a size limit and equivalence reasoning (Bloqqer) typically shrink instances before search; the certificates are QRAT proofs
QBF Certificates: a true QBF has Skolem-function certificates and a false one has Herbrand-function certificates of possibly exponential size; extraction from QCDCL and expansion proofs is polynomial in the proof size
DQBF Solving: dependency quantified Boolean formulas (Henkin quantifiers, each existential with its own dependency set) are NEXPTIME-complete; solvers eliminate dependencies by expansion or by reduction to QBF when the dependency sets form a chain, with HQS using elimination sets chosen by a minimum-cost heuristic
Synthesis and Strategy Problems as QBF: bounded synthesis of controllers and winning strategies for safety games are exists-forall problems solved by CEGIS; reactive synthesis for LTL is 2EXPTIME-complete, with GR(1) specifications in polynomial time (cubic in the state space)
Incomplete Quantifier Reasoning for SMT: when MBQI and E-matching do not terminate, run enumerative instantiation with a bounded depth and a finite model finder in parallel; sat is credible only with a model, unsat only with an instantiation proof, and timeouts are the typical outcome for undecidable cases

Approximate Counting and Sampling:
Karp-Luby-Madras DNF Counting: the number of satisfying assignments of a DNF with m terms is estimated by sampling a term proportional to its model count, a uniform model of it, and scoring one when the sampled term is the first satisfied term; the estimator is unbiased and an FPRAS needs O(m * log(1/delta) / eps**2) samples (a test with 12 terms over 14 variables gave 8102 against the exact 8092 with 40000 samples)
Hashing-Based Approximate Model Counting: add m random XOR constraints (each variable included with probability 1/2, a 2-universal hash family) until a cell contains at most a pivot number of models, then estimate the count as cell size * 2**m; repeating and taking the median boosts confidence to 1 - delta with O(log n * log(1/delta) / eps**2) SAT oracle calls in the improved algorithm (ApproxMC, Chakraborty-Meel-Vardi); long XORs make solvers slow, so sparse XOR and Gaussian-integrated solvers are used heuristically
Stockmeyer Approximate Counting: counting within a factor 1 + 1/poly is in BPP**NP by hashing with random linear maps (Stockmeyer 1983); no approximation within any constant factor is possible in polynomial time unless NP = RP for general #SAT because SAT reduces to approximating the count
Almost-Uniform Sampling by Hashing: UniGen-style samplers pick a hash cell of expected small size and sample uniformly within it by enumeration, giving a distribution within a multiplicative tolerance of uniform with a guarantee that depends on the hash independence; approximately exchangeable with counting for self-reducible problems (Jerrum-Valiant-Vazirani)
Partial Rejection Sampling: for k-CNF in the extremal local lemma regime resample only the violated clauses and their neighbours, producing exactly uniform solutions (Guo-Jerrum-Liu 2019) in expected near-linear time when the clauses overlap in a restricted way
MCMC Approximate Counting for Bounded-Degree k-CNF: Glauber dynamics on solutions with the Moitra or Jain-Pham-Vuong path coupling yields an FPRAS when each variable occurs in at most d clauses and k is at least about a constant times log d; counting is hard to approximate (no FPRAS unless NP = RP) once d is above roughly 2**(k/2) (Bezakova-Galanis-Goldberg-Stefankovic)
Model Counting by Component Caching and Compilation: exact counters (sharpSAT, Cachet, D4, GPMC) split the residual formula into variable-disjoint components, cache the component counts by canonical key, and use CDCL-style learning; running time is exponential in the treewidth of the dynamically decomposed structure
Weighted Counting and Probabilistic Inference: weighted model counting reduces Bayesian network inference and probabilistic logic programs to CNF counting with chance variables, giving exact inference in time exponential in treewidth, or approximate with hashing or sampling with rigorous (eps, delta) guarantees
Random Sampling of Solutions by Local Search and Hashing: WalkSAT with noise samples biased solutions (not uniform); to estimate the number of solutions of a satisfiable instance combine SAT oracle sampling with a Markov chain (Jerrum-Sinclair-style) only when connectivity is guaranteed, which fails above the clustering density of random k-SAT

Proof-Size Control and Certification:
DRAT and LRAT Certificates: a DRAT proof lists learned clauses (each must have the reverse unit propagation property or be resolution asymmetric tautologies) and deletions; backward checking (drat-trim) first marks the core lemmas and verifies only those, trimming the proof; LRAT adds unit-propagation hints so that checking takes time linear in the proof, and verified checkers (cake_lpr) certify unsatisfiability with a formally proven kernel
Proof Size Versus Solving Time: proof size grows with the number of learned clauses times their average length, typically megabytes to hundreds of gigabytes for hard industrial instances; the Boolean Pythagorean triples proof was about 200 TB before compression and was reduced to about 68 GB for verification, and the Schur number five proof was roughly 2 petabytes (Heule)
Cube-Wise Proof Splitting: certify an unsatisfiable cube-and-conquer run by a proof per cube plus a proof that the cubes cover all assignments (a tautology check on the cube tree), so that proofs are checked in parallel and individually small
Reducing Proof Size: disable or limit preprocessing that creates many clauses (bounded variable addition produces definitions), turn off clause minimisation extensions that lengthen justification, delete clauses aggressively (deletions are cheap in DRAT), use binary proof format, and compress by pivot recycling and lower-unit promotion
SAT Model Certificates: a satisfying assignment is checked in time linear in the formula size, but only if preprocessing model reconstruction is applied correctly (BVE and BCE stacks); validate the final model against the original formula, never the preprocessed one
SMT Proof Production: proofs are emitted in Alethe, LFSC or CPC formats with theory lemmas justified by Farkas coefficients for linear arithmetic (checked in exact rationals), congruence chains for EUF, and bit-blasting proofs for bit-vectors; the checker only needs to verify each step locally
Farkas Lemma Certificates: an infeasible system A x <= b has a nonnegative combination y with y**T A = 0 and y**T b < 0, giving a linear-size certificate verified by one matrix-vector product in exact arithmetic
Interpolant Size Control: interpolants extracted from resolution proofs have size linear in the proof size (McMillan, Pudlak); smaller interpolants come from smaller proofs, from interpolation systems chosen by strength (strong, weak, or the symmetric system), and from post-processing by BDD or SAT-based minimisation
Unsatisfiable Core Minimisation: shrink a core by iterating the solver on the core (until fixpoint), by clause-set trimming through the proof, or by deletion-based MUS extraction with at most one solver call per clause (m calls) and recursive model rotation for speed; the result is minimal (no clause removable), not minimum
Independent Result Validation: run a second solver of different design, replay counterexamples through a simulator, fuzz the solver with a delta-debugging reducer (ddSMT, cnfdd), and compare answers across solvers on the same instances to detect soundness bugs before trusting a result

Failure Modes and Diagnostics:
Memory Blow-Up Diagnosis: for CDCL watch the learned clause database size, trail length and BVE occurrence growth; memory exhaustion usually comes from unbounded learned clauses (tune reduction by LBD tiers), from preprocessing resolvent growth (bounded elimination), or from enormous proofs (switch off logging or proof streaming)
Plateau and Thrashing Diagnosis: a solver that restarts rapidly with few propagations per conflict is on a hard combinatorial core; check conflicts per second (10**4 to 10**5 per core is typical on industrial instances, 10**3 or less on hard crafted), mean LBD of learned clauses (small is good), and decision level at conflicts
Encoding Pathology Diagnosis: poor propagation shows as many decisions per conflict (weak encodings of cardinality or arithmetic) or as exponentially many models in a symmetric search space; remedies are stronger encodings (sequential counter, totaliser), symmetry breaking, or channeling constraints between redundant encodings
Unexpected Satisfiability Statuses: if a solver returns unsat on a formula believed satisfiable, check clause generation with a model checker on small sizes, then the encoding of the property and the frame axioms, then the solver; if a model fails the original formula, suspect preprocessing reconstruction or an unsound extension, and replay with the simplest solver
Timeout Triage: classify timeouts by running a short local search (satisfiable-looking), a short lookahead (hard combinatorial), and a structural analysis (treewidth, XOR content); satisfiable-looking instances go to local search or CDCL with phase hints, combinatorial ones to cube-and-conquer, structured ones to compilation or algebraic methods
Incompleteness Awareness for Undecidable Theories: for nonlinear integer arithmetic, general quantifiers and strings with lengths, solvers answer unknown or time out; treat sat with a model and unsat with a proof as the only definitive answers and report unknown otherwise
Soundness Risks of Incomplete Preprocessing: aggressive inprocessing combined with assumptions or incremental solving requires freezing assumption variables from elimination and substitution; bugs here are the main source of wrong unsat answers in incremental interfaces
Numerical Pitfalls in Arithmetic Solvers: floating-point simplex implementations can be unsound; sound solvers use exact rational arithmetic (with fast paths in machine integers and overflow detection) and certify infeasibility by Farkas lemma; delta-decision procedures are exact only up to the declared delta
Scaling Laws for Back-of-the-Envelope Estimates: exhaustive truth table 2**n evaluations (n = 30 needs about 10**9, feasible; n = 60 infeasible), Schoning 1.3334**n (n = 100 gives about 3 * 10**12 expected flips), brute-force Presburger and CAD blow-ups are doubly exponential, and model counting by DP is 2**w for width w; use these to decide before launching
Choosing an Approximation Class: exact decision (SAT, SMT) when the structure allows, bounded verification (BMC, bounded domain) when only counterexamples matter, abstraction (CEGAR, over-approximation) when only proofs matter, sampling and hashing when counts matter, local search when only satisfying assignments of a satisfiable instance matter
