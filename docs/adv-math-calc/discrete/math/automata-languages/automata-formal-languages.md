Scope: Automata, formal languages and computability as a handbook of statements (discrete counterpart of the continuous catalogs): alphabets, words and language operations; DFA, NFA, epsilon-NFA, subset construction with exact state bounds and machine-counted state complexities, regular expressions (Kleene, Thompson, Glushkov, Brzozowski derivatives), closure properties, decision problems and their complexities, minimisation (Moore, Hopcroft, Brzozowski), Myhill-Nerode and syntactic monoids, pumping lemmas, two-way, alternating, probabilistic, weighted and unary automata, transducers; context-free grammars (normal forms, ambiguity), pushdown automata, closure and decision tables, pumping/Ogden/Parikh, Chomsky-Schutzenberger, parsing (CYK, Earley, LL, LR(k)/SLR/LALR, GLR, PEG); Chomsky hierarchy with context-sensitive, indexed and mildly context-sensitive classes; Turing machines and variants, Church-Turing thesis, recursive functions, Ackermann, busy beaver values (verified by simulation and brute force), halting, Rice, recursion theorem, PCP, undecidable problems for grammars and automata, degrees and arithmetical hierarchy; complexity classes (time, space, hierarchy theorems, Savitch, Immerman-Szelepcsenyi, Cook-Levin, Ladner, Baker-Gill-Solovay, polynomial hierarchy, counting, randomised, interactive), complete problems; Kolmogorov complexity (invariance, incompressibility, uncomputability, prefix complexity, Chaitin constant); cellular automata (Wolfram numbering, elementary rules computed exactly, Rule 30/90/110/184, Garden of Eden and Moore-Myhill, Curtis-Hedlund-Lyndon, reversibility, Life, undecidability); lambda calculus and combinatory logic (reduction, confluence, encodings, fixed points, SKI, Church-Rosser, Bohm); omega-automata (Buchi, Muller, Rabin, Streett, parity, complementation, determinisation), tree automata, MSO correspondence; and a final part of fallback and approximation methods when exact automata operations explode or the question is undecidable (symbolic automata, antichain and simulation inclusion checking, lazy determinisation, BDD-style state sets, bounded model checking, abstract interpretation widenings, learned automata L* and RPNI, backtracking-free regex engines, SAT-based minimisation, semi-decision procedures and certificates). Propositional/first-order logic, SAT/NP-completeness at logic level and simply typed lambda calculus are in the logic-and-proof catalog (M01); asymptotic notation and algorithm analysis are in M12; Boolean functions and circuits are in M06; the Vetra regex dialect and linear-FSA engine are described in docs/engines/regex-parser-engine.md and docs/others/regex-rules.md.

==================== FINITE AUTOMATA AND REGULAR LANGUAGES ====================

Alphabets, Words and Language Operations:

Alphabet and Word: an alphabet Sigma is a finite nonempty set of symbols; Sigma* is the set of finite words (free monoid under concatenation with identity epsilon, the empty word of length 0); \|Sigma**n\| = k**n for k = \|Sigma\|
Length and Count Functions: \|w\| is the length, \|w\|_a the number of occurrences of a; \|uv\| = \|u\| + \|v\| and \|w\|_a is a monoid homomorphism to (N, +) (Parikh map when taken for all a)
Language and Number of Languages: a language is a subset L of Sigma*; for k >= 1 the set of all languages has the cardinality of the continuum (2**aleph_0) while the set of regular, context-free or recursively enumerable languages is countable
Concatenation of Languages: L1 L2 = {uv : u in L1, v in L2}; associative, identity {epsilon}, zero empty set, distributes over union both sides but not over intersection
Kleene Star and Plus: L* = union_(n>=0) L**n with L**0 = {epsilon}; L+ = L L* ; (L*)* = L*; L* L* = L*; epsilon in L iff L+ = L*; empty set* = {epsilon}
Star Identities: (a*b)*a* = (a+b)* (writing + for union); (a+b)* = (a*b*)* = (a*+b*)*; a*(ba*)* = (a+b)* a*; (L1 union L2)* = (L1* L2*)*
Quotients: left quotient u^-1 L = {w : uw in L}, right quotient L v^-1 = {w : wv in L}; (u v)^-1 L = v^-1 (u^-1 L); the set of left quotients of a regular language is finite (Nerode)
Reversal: w^R reverses a word and L^R = {w^R : w in L}; (L1 L2)^R = L2^R L1^R; (L*)^R = (L^R)*; regular, context-free and r.e. languages are closed under reversal
Homomorphism and Inverse Homomorphism: h: Sigma* -> Gamma* determined on letters; h(L) and h^-1(L) = {w : h(w) in L}; epsilon-free (nonerasing) and letter-to-letter special cases; h(h^-1(L)) = L intersect h(Sigma*) and h^-1(h(L)) contains L
Shuffle Operation: u shuffle v is the set of all interleavings; for regular L1, L2 the shuffle is regular (product of the two automata); the shuffle of two context-free languages need not be context-free
Prefix, Suffix, Factor and Subword: Pref(L), Suff(L), Fact(L) preserve regularity and context-freeness; scattered subword order is a well-quasi-order (Higman lemma) so every language has a finite set of minimal elements and the upward closure of any language is regular
Cyclic Shift and Root: cyc(L) = {vu : uv in L} preserves regularity and context-freeness; sqrt(L) = {x : xx in L} preserves regularity but not context-freeness
Primitive Words and Conjugacy: a word is primitive if it is not a proper power u**k (k >= 2); uv = vu iff u and v are powers of a common word; two words are conjugate iff x z = z y for some z, equivalently same cyclic rotation class
Lyndon-Schutzenberger Theorem: if x**m = y**n z**p in Sigma* with m, n, p >= 2 then x, y, z are powers of a common word; the equation x y = y z has solutions x = u v, z = v u, y = (u v)**k u
Fine-Wilf Theorem: a word with periods p and q and length at least p + q - gcd(p,q) also has period gcd(p,q); the bound is sharp (Fibonacci-type words of length p + q - gcd - 1 exist)
Number of Words of a Regular Language: the counting sequence a_n = \|L intersect Sigma**n\| of a regular language satisfies a linear recurrence with constant coefficients, i.e. its generating function is rational; example: words over {a,b} avoiding aa number F(n+2) (checked n = 0..10)
Rational Generating Function from DFA: with transition matrix M (M_ij = number of letters from i to j), start row vector u and accepting column vector v, a_n = u M**n v and sum a_n z**n = u (I - z M)**-1 v
Pigeonhole Word Facts: every word of length >= n of an n-state run repeats a state (basis of the pumping lemma); words of length n over k letters number k**n and the number of words of length at most n is (k**(n+1)-1)/(k-1) for k >= 2
Primitive and Lyndon Word Counts: the number of primitive words of length n over a k-letter alphabet is sum_(d divides n) mu(d) k**(n/d); the number of Lyndon words of length n is (1/n) of that sum
Ordering of Words: lexicographic order is a total order on Sigma* when Sigma is ordered but is not a well-order unless the alphabet is unary; shortlex (length first) is a well-order of order type omega and gives the canonical enumeration of Sigma*
Density and Growth of Languages: a regular language has either polynomial growth (a_n = O(n**d)) or exponential growth (a_n >= c**n for some c > 1), with no intermediate growth (Szilard-Yu-Zhang-Shallit); context-free languages have the same dichotomy for the number of words (Incitti)

Deterministic, Nondeterministic and Epsilon Finite Automata:

DFA Definition: a DFA is (Q, Sigma, delta, q0, F) with delta: Q x Sigma -> Q total (complete) or partial; extended delta*(q, epsilon) = q and delta*(q, wa) = delta(delta*(q, w), a); L(A) = {w : delta*(q0, w) in F}
Complete versus Partial DFA: a partial DFA with n states becomes complete by adding a sink state (n+1 states); a complete minimal DFA has at most one sink (dead) state
NFA Definition: an NFA is (Q, Sigma, delta, I, F) with delta: Q x Sigma -> P(Q) (equivalently a relation); w is accepted iff some path from I reads w and ends in F; a single initial state is without loss of generality
Epsilon-NFA Definition: delta: Q x (Sigma union {epsilon}) -> P(Q); the epsilon-closure E(S) is the least superset closed under epsilon moves, computed in O(n + m) by graph search; delta'(q, a) = E(delta(E(q), a)) removes epsilon moves without adding states
Epsilon Removal Size: removing epsilon-transitions from an epsilon-NFA with n states and m transitions gives an equivalent NFA with the same states and at most n**2 \|Sigma\| transitions, in O(n m) time
Reverse Automaton: reversing all edges and swapping I with F gives an NFA for L^R with the same number of states; the reversal of a DFA is an NFA (and a DFA only if the original is a bijective permutation structure)
Product Construction: for DFAs A1, A2 the product automaton with states Q1 x Q2 recognises union, intersection or difference by choosing F as (F1 x Q2) union (Q1 x F2), F1 x F2, or F1 x (Q2 minus F2); size m n
Complement of a DFA: swapping F with Q minus F for a complete DFA gives the complement with equal state count; for NFAs complement requires determinisation (2**n states in the worst case)
Run and Acceptance Counting: the number of accepting runs of a word on an NFA is computed by matrix multiplication over the naturals; an NFA is unambiguous (UFA) if every word has at most one accepting run
Moore Machine and Mealy Machine: Moore outputs a symbol per state (output length equals input length + 1), Mealy outputs per transition (length equals input length); they are equivalent up to a one-symbol delay and conversion from Mealy to Moore may multiply states by at most the output alphabet size
Glushkov Position Automaton: for a regular expression with m letter occurrences the NFA has m + 1 states, no epsilon-transitions, and is homogeneous (all incoming transitions of a state carry the same letter); built from the first, last and follow sets in O(m**2) time
Thompson Automaton: for a regular expression with m symbols and operators the epsilon-NFA has at most 2 m states, at most two outgoing transitions per state and exactly one initial and one final state; it simulates an input of length n in O(m n) time
Follow Automaton and ZPC: the follow automaton (Ilie-Yu) and the partial derivative automaton (Antimirov) are quotients of the Glushkov automaton with at most m + 1 states; Antimirov partial derivatives give an NFA with at most m + 1 states for a regular expression with m letters
Number of DFAs and Languages: the number of complete DFAs with n labelled states over k letters with fixed start and any accepting set is n**(k n) 2**n (binary: n**(2n) 2**n); the number of non-isomorphic minimal complete binary DFAs with n = 1, 2, 3 states is 2, 24, 1028 (machine-counted by brute force)
Moore Machine Equivalence with DFA: a DFA is a Moore machine with a binary output; acceptors and transducers share the same partition-refinement minimisation

Subset Construction and State Bounds:

| Statement | Value, conditions and verification |
|---|---|
| **Subset construction (Rabin-Scott)** | |
| Construction | DFA states are subsets of Q; start = epsilon-closure of I; delta_D(S, a) = union over q in S of E(delta(q, a)); S accepting iff S meets F; only reachable subsets are built (lazy) |
| Worst-case bound | an n-state NFA gives an equivalent DFA of at most 2**n states (including the empty sink) and the bound is tight |
| Tightness witness | L_n = words over {a,b} whose n-th symbol from the end is a: NFA with n + 1 states, minimal DFA exactly 2**n states (machine-verified n = 1..8 with subset construction, Moore and Hopcroft minimisation) |
| Moore 1971 family | the NFA-to-DFA bound 2**n is tight already for a binary alphabet and with a single initial state (Moore 1971; unary alphabet is different, see below) |
| Epsilon-NFA to DFA | same 2**n bound; epsilon-closure adds no states |
| NFA with m initial states | the DFA start state is the set of initial states; bound remains 2**n |
| Unary NFA to DFA | for a unary NFA with n states the minimal DFA needs at most e**(sqrt(n ln n) (1 + o(1))) states: the Landau function g(n) = max lcm of a partition of n (Chrobak 1986) |
| Landau function values | g(1..14) = 1, 2, 3, 4, 6, 6, 12, 15, 20, 30, 30, 60, 60, 84 (computed by enumerating partitions) |
| Unary witness | disjoint cycles of coprime lengths 2, 3, 5 (10 NFA states) accepting residue 0 give a minimal DFA with 30 states; cycles 3, 4, 5, 7 give 420 (machine-checked) |
| Unary DFA shape | a unary DFA is a tail of length t followed by a cycle of length c; the minimal DFA for a unary regular language has t + c states |
| **Determinisation of other models** | |
| Alternating FA to DFA | an n-state alternating automaton gives a DFA of at most 2**(2**n) states and this is tight (Chandra-Kozen-Stockmeyer) |
| Reversal of DFA | the reverse of an n-state DFA language can need 2**n DFA states (reverse-then-determinise blowup) |
| NFA complement | complement of an n-state NFA language needs up to 2**n states in any NFA (Birget 1993 gives 2**n lower bound for NFA of complement) |
| NFA to UFA | determinisation gives an unambiguous automaton (a trimmed DFA is a UFA) with at most 2**n - 1 nonempty-subset states; an exponential blowup is necessary in general (Leung 1998) |
| Brzozowski reversal blowup | determinise the reversal of an n-state minimal DFA: at most 2**n states; Brzozowski double reversal ends with the exact minimal DFA (machine-checked on 300 random NFAs) |


Regular Expressions and Kleene Theorem:

Regular Expression Syntax and Semantics: expressions over Sigma built from empty set, epsilon, letters a, union (written + or a vertical bar), concatenation and star; L(R1+R2) = L(R1) union L(R2), L(R1 R2) = L(R1) L(R2), L(R*) = L(R)*
Kleene Theorem: a language is recognised by a DFA iff by an NFA iff by an epsilon-NFA iff it is denoted by a regular expression iff it is generated by a right-linear (regular) grammar iff it is MSO-definable over words
Regular Language Closure Basis: regular languages are the smallest class containing the finite languages and closed under union, concatenation and star; also closed under intersection, complement, difference, reversal, homomorphism, inverse homomorphism, quotient by any language and shuffle
Kleene Algebra Axioms: an idempotent semiring (+, ., 0, 1) with star satisfying 1 + a a* <= a*, 1 + a* a <= a*, b + a x <= x implies a* b <= x, b + x a <= x implies b a* <= x (Kozen 1994)
Completeness of Kleene Algebra: two regular expressions denote the same language iff equality is derivable from the Kleene algebra axioms (Kozen 1994; Krob 1991 for Conway's equational axiomatisation); there is no finite equational axiomatisation of the algebra of regular events (Redko 1964)
Arden Lemma: the equation X = A X + B has the least solution X = A* B; the solution is unique if epsilon is not in A; system of equations from a DFA solved by elimination gives a regular expression
Brzozowski Derivative: d_a(empty) = empty, d_a(epsilon) = empty, d_a(b) = epsilon if b = a else empty, d_a(R+S) = d_a R + d_a S, d_a(R S) = d_a(R) S + nu(R) d_a(S), d_a(R*) = d_a(R) R*, with nu(R) = epsilon if epsilon in L(R) else empty
Brzozowski Finiteness Theorem: modulo associativity, commutativity and idempotence of union only finitely many distinct iterated derivatives exist for any regular expression, and the derivative automaton is a DFA for L(R) with these as states
Derivative Automaton Example: (a+b)* a (a+b)**k has exactly 2**(k+1) distinct ACI-derivatives (machine-checked k = 1..6), matching the minimal DFA of the language "the (k+1)-th symbol from the end is a"
Antimirov Partial Derivatives: the set of partial derivatives of R has at most m + 1 elements (m = number of letter occurrences) and defines an NFA; it is a quotient of the Glushkov automaton
State Elimination Algorithm: remove states one at a time rewriting edges R_ij + R_ik R_kk* R_kj to produce a regular expression from an automaton; result size is exponential in the number of states in the worst case
Regular Expression Size Lower Bound: converting an n-state DFA to a regular expression requires size 2**Omega(n) over a binary alphabet (Gruber-Holzer 2008; Ehrenfeucht-Zeiger 1976 over an alphabet of size n**2)
Star Height: h(empty) = h(epsilon) = h(a) = 0, h(R+S) = h(RS) = max(h(R), h(S)), h(R*) = 1 + h(R); the star height of a regular language is the minimum over expressions denoting it; Eggan theorem equates it with the cycle rank (loop complexity) of automata
Hashiguchi Theorem: the star height of a regular language is computable (Hashiguchi 1988); Kirsten 2005 gave a double-exponential-space algorithm; for every h there are languages over a 2-letter alphabet of star height h (Dejean-Schutzenberger)
Generalised Star Height: allowing complement the generalised star height is at most 1 for all known examples; whether every regular language has generalised star height at most 1 is open
Extended Regular Expressions: adding intersection keeps expressions regular but with exponential succinctness gap, adding complement gives doubly exponential gap in size relative to ordinary expressions (Gelade-Neven 2012)
Star-Free Expressions: expressions using union, concatenation and complement but no star define exactly the star-free languages, equal to aperiodic and FO[<]-definable languages (Schutzenberger, McNaughton-Papert)
Regular Expression with Squaring: adding the squaring operator R**2 makes equivalence EXPSPACE-complete (Meyer-Stockmeyer 1972); the plain regular expression equivalence is PSPACE-complete
Backreference Expressions: regular expressions with backreferences (as in practical engines) recognise nonregular languages such as ww and have NP-complete matching (Aho 1990); lookahead alone keeps languages regular
Regular Expression Matching Complexity: matching a string of length n against an expression of size m takes O(m n) time with an NFA or lazy-DFA simulation and O(n) time after a possibly exponential DFA construction; backtracking engines can take 2**Omega(n) time (catastrophic backtracking)
Pattern Library Identities: a** = a*, (a*b)*a* = (a+b)*, (a+b)* = (a*b*)*, a(ba)* = (ab)*a, (ab)*a = a(ba)*, epsilon + a a* = a*, empty R = R empty = empty, empty* = epsilon
Linear-Time Matching Practice: Thompson simulation and Pike VM keep a set of NFA threads and take O(m n) time; the Vetra linear-FSA regex engine is described in docs/engines/regex-parser-engine.md by name only
Equivalence Testing by Derivatives: two expressions are equivalent iff the product of their derivative automata has no pair of states with different nullability, decidable by Hopcroft-Karp near-linear union-find equivalence

Closure Properties and State Complexity of Regular Operations:

| Operation (complete DFAs, m and n states) | State complexity and status |
|---|---|
| **Boolean operations** | |
| Complement | n states (swap accepting and rejecting) |
| Union, intersection, difference, symmetric difference | m n states, tight for a binary alphabet (machine-verified maximum 6 for m, n = 2, 3 over all minimal DFAs) |
| **Concatenation, star, reversal** | |
| Concatenation | m 2**n - 2**(n-1) states, tight for a binary alphabet (Maslov 1970, Yu-Zhuang-Salomaa 1994); machine-verified 6 for m = n = 2 and 12 for m = 2, n = 3 |
| Kleene star | 2**(n-1) + 2**(n-2) states for n >= 2, tight (machine-verified 3 for n = 2 and 6 for n = 3) |
| Kleene plus | at most 2**(n-1) + 2**(n-2) states, same order as star |
| Reversal | 2**n states, tight (machine-verified 4 and 8 for n = 2, 3) |
| **Quotients and prefix operations** | |
| Left quotient by a word | at most n states (move the start state) |
| Right quotient by any language | at most n states (change the accepting set) |
| Prefix closure | at most n states (trim, make every live state accepting) |
| Inverse homomorphism | at most n states (same state set, composed transitions) |
| **Homomorphism and unary** | |
| Homomorphism image | the image automaton is an NFA with the same number of states; the DFA can be exponentially larger |
| Unary union and intersection | at most m n states and lcm(m, n) for the cyclic parts; tight at m n for coprime cycle lengths of pure-cycle languages |
| Unary star | (n-1)**2 + 1 states, tight (Yu-Zhuang-Salomaa; Frobenius coin problem) |
| **NFA operations (state counts, tight)** | |
| NFA union | m + n states (multiple initial states) |
| NFA intersection | m n states |
| NFA concatenation | m + n states |
| NFA star | n + 1 states |
| NFA reversal | n states |
| NFA complement | at least 2**n states required in the worst case (Birget); upper bound 2**n |
| **Closure of the family** | |
| Closed | regular languages are closed under union, intersection, complement, difference, concatenation, star, reversal, homomorphism, inverse homomorphism, quotients, cyclic shift, shuffle, prefix, suffix, factor, sqrt, half, and under rational transductions |
| Not closed | infinite unions (every language is a union of singletons), infinite intersections, and arbitrary subsets of regular languages |

Decision Problems for Regular Languages:

| Problem | Complexity and algorithm |
|---|---|
| **Membership** | |
| Word w in L(DFA) | O(\|w\|) time, trivial |
| Word w in L(NFA with n states, m transitions) | O(m \|w\|) time by subset simulation; NL-complete as a decision problem |
| Word in L(regex of size m) | O(m \|w\|) time (Thompson/Glushkov simulation) |
| **Emptiness and finiteness** | |
| Emptiness of DFA or NFA | NL-complete, linear time O(n + m) by reachability |
| Finiteness of DFA or NFA | NL-complete, linear time: no cycle that is both reachable and co-reachable |
| **Universality, inclusion, equivalence** | |
| Universality of DFA | NL-complete (complement then emptiness) |
| Universality of NFA | PSPACE-complete (Meyer-Stockmeyer 1972) |
| Inclusion of NFAs | PSPACE-complete (equivalent to universality of the right-hand side) |
| Equivalence of DFAs | NL-complete; near-linear time O(k (m+n) alpha(m+n)) by Hopcroft-Karp union-find (checked against brute force on 3000 random pairs) |
| Equivalence of NFAs or regular expressions | PSPACE-complete |
| Equivalence of unambiguous NFAs | polynomial time (Stearns-Hunt 1985) |
| **Structural questions** | |
| Is an NFA unambiguous | polynomial time (Weber-Seidl 1991) |
| Minimal NFA size | PSPACE-complete even when the input is a DFA (Jiang-Ravikumar 1993) |
| Is a DFA language star-free | PSPACE-complete (Cho-Huynh 1991) |
| Is a DFA language piecewise testable, locally testable | decidable in polynomial time (Stern; Trahtman) |
| Star height of regular language | decidable (Hashiguchi 1988); Kirsten 2005 gave a double-exponential-space algorithm |
| Regular expression equivalence with squaring | EXPSPACE-complete |
| Star-free expression equivalence | non-elementary (Stockmeyer 1974) |
| **Language-theoretic queries** | |
| Is L(G) regular for a CFG G | undecidable |
| Is a given DPDA language regular | decidable (Stearns 1967, Valiant 1975) |
| Is L(M) regular for a Turing machine M | undecidable (Rice) |

Minimisation Algorithms:

Minimal DFA Uniqueness: every regular language has a unique (up to renaming) minimal complete DFA, whose states are the distinct left quotients u^-1 L; it has at most one dead (sink) state, present iff some word has no extension inside L
Removal of Useless States: unreachable states are found by search in O(n + m); dead states by reverse reachability from F; both precede merging and are required before Moore or Hopcroft refinement is correct on the reachable part
Moore Partition Refinement: start with partition {F, Q minus F} and refine by the signature (class of q, classes of delta(q,a) for each a) until stable; at most n - 2 refinement rounds and O(k n**2) time for k letters
Moore Worst Case: there are DFAs needing n - 2 rounds (unary counter automata with one accepting end), so Moore's algorithm is Theta(n**2) on them while Hopcroft's is O(n log n) for fixed k
Hopcroft Algorithm: maintain partition P and worklist W; for each splitter A in W and letter c split every block Y into Y intersect X and Y minus X where X = delta_c^-1(A); put only the smaller half on W unless Y was waiting; runs in O(k n log n) time
Hopcroft Smaller-Half Argument: each transition (state, letter) is examined only when its target lies in a splitter whose size at least halves each time, so each is charged O(log n) times, giving O(k n log n)
Hopcroft Tightness: the O(n log n) bound is tight for the Hopcroft algorithm on de Bruijn-word DFAs for some worklist processing orders (Berstel-Carton, Castiglione-Restivo-Sciortino)
Valmari-Lehtinen Refinement: partition refinement of states and transitions in O(m log n) time and O(n + m) memory, used in practice for DFAs and for LTS bisimulation reduction
Brzozowski Minimisation: for a trimmed automaton, determinise(reverse(determinise(reverse(A)))) is the minimal DFA; exponential in the worst case but often fast; works from an NFA input (machine-checked on 300 random NFAs against Moore minimisation)
Revuz Acyclic Minimisation: a DFA for a finite language is minimised in linear time O(n + m) by processing states in height order and hashing right-language signatures
Incremental Acyclic DFA Construction: a minimal acyclic DFA for a sorted word list is built in one pass with a register of states (Daciuk-Watson-Mihov-Watson 2000); the result is the DAWG / minimal acyclic DFA used for dictionaries
Equivalent State Test by Table Filling: mark pairs (p,q) with exactly one accepting state, propagate backwards through delta, unmarked pairs are equivalent; O(k n**2) time; the quotient is the minimal DFA
Hopcroft-Karp Equivalence: unify the start states in a union-find structure and propagate unifications over letters, failing on an accepting-versus-rejecting pair; O(k (m+n) alpha(m+n)); also decides DFA equivalence without building the minimal DFA
Counting of Minimal Machines: minimal complete binary DFAs with n labelled states (start fixed, all reachable, pairwise distinguishable) number 2, 24, 1028 up to isomorphism for n = 1, 2, 3 (machine-counted)
NFA Minimisation Hardness: finding a minimum-state NFA is PSPACE-complete (Jiang-Ravikumar 1993), and minimal NFAs are in general not unique
Bisimulation Quotient: coarsest forward bisimulation of an NFA is computed in O(m log n) time (Paige-Tarjan partition refinement); it preserves the language and is a cheap NFA state reduction
Simulation Quotient: the largest simulation preorder is computed in polynomial time (Henzinger-Henzinger-Kopke; Ranzato-Tapparo) and its quotient preserves language; language equivalence of NFAs is coarser than simulation equivalence
Residual Finite State Automata: an NFA is an RFSA if every state's right language is a left quotient of the language; every regular language has a unique minimal canonical RFSA (Denis-Lemay-Terlutte) that may be exponentially smaller than the minimal DFA
Distinguishing Sequences: the shortest word separating two inequivalent states of an n-state DFA has length at most n - 2 (Moore bound), tight; for NFAs the shortest word in the symmetric difference of two languages can be exponential

Myhill-Nerode Theory and Algebraic Characterisations:

Nerode Right Congruence: x ~_L y iff for every z (xz in L iff yz in L); L is regular iff ~_L has finite index, and the index equals the number of states of the minimal complete DFA (Myhill 1957, Nerode 1958)
Myhill Congruence: u ~ v iff for all x, y (xuy in L iff xvy in L); it is a two-sided congruence, Sigma*/~ is the syntactic monoid M(L), and L is regular iff M(L) is finite
Syntactic Monoid Equals Transition Monoid: M(L) is isomorphic to the transition monoid of the minimal complete DFA, hence \|M(L)\| <= n**n for an n-state minimal DFA and the bound is attained (full transformation monoid)
Syntactic Monoid of Cyclic Counter: the language {w : \|w\|_a = 0 mod p} has syntactic monoid the cyclic group Z_p; the language "ends with a" has a 2-element monoid with a zero (right-zero band)
Myhill-Nerode Nonregularity Test: if infinitely many words are pairwise distinguishable (for every pair some z separates them) the language is not regular; a^n b^n has the distinguishable prefixes a^k (k >= 0) so infinite index
Distinguishing Index Machine-Check: for a^n b^n the number of distinct residual signatures among prefixes of length <= 8 against suffixes <= 8 is 17 and keeps growing with the bounds; for mod-3 counting of a it is exactly 3; for "4th symbol from the end is a" it is 16 = 2**4
Fooling Sets for NFA Lower Bounds: a set {(x_i, y_i)} with x_i y_i in L and for i != j one of x_i y_j, x_j y_i not in L has size at most the number of NFA states (Birget; Glaister-Shallit extended fooling sets)
Schutzenberger Theorem: a regular language is star-free iff its syntactic monoid is aperiodic (finite, with x**n = x**(n+1) for some n and all x)
McNaughton-Papert Theorem: star-free = first-order definable with order over words (FO[<]) = counter-free automaton languages; Kamp theorem: equals LTL-definable languages
Straubing-Therien Hierarchy: the quantifier alternation hierarchy of FO[<] is strict and corresponds to the dot-depth hierarchy (Brzozowski-Knast); membership is decidable for low levels (up to level 3 by Place-Zeitoun) and open in general
Simon Theorem: a regular language is piecewise testable iff its syntactic monoid is J-trivial (Simon 1975); piecewise testable languages are Boolean combinations of languages Sigma* a1 Sigma* a2 ... ak Sigma*
Eilenberg Variety Theorem: bijection between varieties of regular languages (closed under Boolean operations, quotients, inverse morphisms) and pseudovarieties of finite monoids; examples: aperiodic monoids with star-free languages, J-trivial with piecewise testable, commutative monoids with commutative languages
Krohn-Rhodes Theorem: every finite automaton is covered by a cascade (wreath product) of flip-flops (reset automata) and simple group automata whose groups divide the transition monoid; the minimal number of group levels is the Krohn-Rhodes complexity
Group Languages and Mod Counting: a language recognised by a finite group is a Boolean combination of languages of the form {w : (phi(w) = g)}; MOD-counting languages are the abelian group case
Locally Testable and Strictly Local: strictly k-testable languages are determined by allowed prefixes, suffixes and factors of length k (a locally testable subclass), decidable and with a polynomial-time characterisation on the minimal DFA
Buchi-Elgot-Trakhtenbrot Theorem: a language of finite words is regular iff it is definable in monadic second-order logic over (positions, <, letter predicates); translation to automata is non-elementary in the formula length
Nonelementary Cost of MSO-to-Automata: translating a formula with k alternations of quantifiers needs a tower of exponentials of height k in the automaton size (Stockmeyer-Meyer); FO[<] satisfiability on words is non-elementary

Pumping Lemmas and Non-Regularity Proofs:

Regular Pumping Lemma: if L is regular there is p >= 1 (the number of states of any DFA works) such that every w in L with \|w\| >= p factors as w = xyz with \|xy\| <= p, \|y\| >= 1 and x y**i z in L for all i >= 0
Pumping Lemma Verification: for 300 random DFAs with n <= 5 states every accepted word of length >= n (checked for lengths n..n+3) factors with \|xy\| <= n and pumps for i = 0..3 (machine-checked)
Pumping Is Not Sufficient: the language {a**i b**j c**k : i = 1 or j = k} satisfies the pumping lemma but is not regular; the pumping lemma gives only a necessary condition
Jaffe Characterisation: L is regular iff there is k >= 1 such that every word w of length >= k factors as xyz with y nonempty and for all i >= 0 and all words v: x y**i z v in L iff x z v in L (Jaffe 1978)
Block Pumping Lemma: L is regular iff there is p such that every word w1 w2 ... wp (p nonempty blocks) has indices i < j with w1..wi (w(i+1)..wj)**k w(j+1)..wp in L iff w1..wp in L for all k >= 0 (Ehrenfeucht-Parikh-Rozenberg 1981; necessary and sufficient)
Pumping Proof Pattern: choose w in L with \|w\| >= p, consider any admissible split with \|xy\| <= p and y nonempty, exhibit i with x y**i z not in L; for a**p b**p all splits have y inside the a-block and i = 0 leaves fewer a's (machine-checked p = 1..10)
Nonregular Examples via Pumping or Nerode: a**n b**n, a**n b**m with n <= m, palindromes of unbounded length, ww, balanced parentheses, a**(n**2), a**(2**n), a**p for p prime, the set of words with equal numbers of a and b, a**n with n a Fibonacci number, {a**i b**j : gcd(i,j) = 1}
Nonregularity via Closure: if L were regular then L intersect a* b* (regular) would be regular; so {w : \|w\|_a = \|w\|_b} is not regular because its intersection with a* b* is a**n b**n
Unary Regular Languages: a unary language is regular iff it is ultimately periodic (Eilenberg-Schutzenberger) iff its set of lengths is a finite union of arithmetic progressions together with a finite set
Unary Context-Free Is Regular: every unary context-free language is regular (Ginsburg-Rice, via the Parikh theorem); hence a**p (p prime), a**(n**2) and a**(2**n) are not context-free

Variants of Finite Automata and Transducers:

Two-Way Automata: 2DFA and 2NFA recognise exactly the regular languages (Rabin-Scott, Shepherdson 1959); the question whether 2NFA to 2DFA conversion can be done with polynomial blowup (Sakoda-Sipser) is open and is the automata analogue of L versus NL
Crossing Sequences Method: the behaviour of a 2DFA on a word is described by the crossing sequence at each cell boundary; this gives the translation from two-way to one-way automata and bounds on state counts
Probabilistic Finite Automata: Rabin PFA with isolated cut-point recognise exactly regular languages with possibly exponentially fewer states than DFA; without isolation PFAs recognise nonregular languages (even uncountably many) and emptiness is undecidable (Paz, Rabin)
Quantum Finite Automata: measure-once 1QFA recognise a proper subclass of the regular languages; 2QFA can recognise some nonregular languages with bounded error (Kondacs-Watrous 1997; Ambainis-Watrous 2002 in expected polynomial time)
Weighted Automata and Rational Series: a weighted automaton over a semiring computes a rational (recognisable) series (Schutzenberger 1961); equivalence over a field is decidable in polynomial time (Schutzenberger, Tzeng), over the tropical semiring it is undecidable (Krob 1994)
Alternating Finite Automata: states are combined by Boolean formulas (existential and universal branching); recognise exactly the regular languages with up to 2**(2**n) size gap to DFA; emptiness is PSPACE-complete (Chandra-Kozen-Stockmeyer)
Boolean Automata and Complement: alternating automata are closed under complement in linear size by dualisation (swap conjunctions and disjunctions, accepting and non-accepting) when complete
One-Counter and Multi-Counter Automata: a one-counter DFA recognises a proper subclass of DCFL; two-counter machines are Turing complete (Minsky 1967) on suitably encoded input, so their halting problem is undecidable
Timed Automata: finite automata with real-valued clocks (Alur-Dill 1994); reachability is PSPACE-complete via the region automaton; universality and inclusion of nondeterministic timed automata are undecidable
Register Automata: finite automata with registers over an infinite alphabet (Kaminski-Francez); nonemptiness decidable (PSPACE-complete), inclusion undecidable for nondeterministic ones
Visibly Pushdown Automata: pushdown automata whose stack action is determined by the input symbol (call, return, internal) (Alur-Madhusudan 2004); determinisable, closed under all Boolean operations, inclusion EXPTIME-complete; they recognise exactly the words of nested structure like XML
Finite State Transducers: a rational transduction is computed by an NFA with outputs; closed under composition and inverse and union but not intersection; equivalence of rational relations is undecidable (Griffiths 1968) and of functional transducers is decidable (polynomial time)
Sequential and Subsequential Transducers: deterministic transducers with final outputs compute subsequential functions (Schutzenberger 1977); a minimal subsequential transducer exists and is computed by the Mohri algorithm; the onward form minimises output delays
Mealy and Moore Minimisation: minimisation of Mealy machines uses the same partition refinement with outputs in the initial partition signature, in O(k n log n) by Hopcroft
Automata Groups and Self-Similarity: Mealy automata generate automaton groups (Grigorchuk group of intermediate growth is generated by a 5-state Mealy automaton); decidability of finiteness of automaton groups is open in general (undecidable for semigroups, Gillibert 2014)


==================== CONTEXT-FREE LANGUAGES, PUSHDOWN AUTOMATA AND PARSING ====================

Context-Free Grammars and Derivations:

CFG Definition: a context-free grammar is G = (V, Sigma, P, S) with finite nonterminal set V, terminal alphabet Sigma disjoint from V, productions A -> alpha (A in V, alpha in (V union Sigma)*) and start symbol S; L(G) = {w in Sigma* : S derives w}
Derivation and Parse Tree: a derivation step replaces one nonterminal by a right-hand side; leftmost and rightmost derivations are in bijection with parse trees (each parse tree has exactly one leftmost and one rightmost derivation)
Right-Linear and Left-Linear Grammars: A -> a B and A -> a (right-linear) or A -> B a (left-linear) generate exactly the regular languages; mixing the two forms can produce nonregular languages such as a**n b**n (S -> a T, T -> S b, S -> epsilon)
Linear Grammars: every production has at most one nonterminal on the right; the linear languages properly contain the regular languages and are properly contained in the context-free languages ({a**n b**n} is linear; {a**n b**n c**m d**m} is context-free but not linear)
Useless Symbol Removal: first delete nonterminals generating no terminal string (fixpoint), then those unreachable from S; linear time O(\|G\|) and does not change the language
Epsilon and Unit Production Removal: the set of nullable nonterminals is a least fixpoint; every production with nullable symbols on the right gets all subset-deleted copies (exponential in the right-hand side length unless binarised first); unit chains A => B are closed transitively
Chomsky Normal Form: every production A -> BC (B, C nonterminals) or A -> a, plus S -> epsilon if epsilon is in the language and S does not occur on a right-hand side; every context-free language has a CNF grammar
CNF Conversion Size: with the order START, TERM, BIN, DEL, UNIT the CNF grammar has size O(\|G\|**2) (Lange-Leiss 2009) and no better general bound; performing DEL before BIN may cause an exponential blow-up
CNF Derivation Length: in CNF a word of length n >= 1 has a derivation of exactly 2 n - 1 steps (n - 1 binary and n terminal productions) and a parse tree with exactly n - 1 internal binary nodes
Greibach Normal Form: every production A -> a alpha with a terminal and alpha a (possibly empty) string of nonterminals; every epsilon-free context-free language has a GNF grammar; a word of length n has a derivation of exactly n steps; the form can be restricted to at most two nonterminals on the right (2-GNF)
Left Recursion Elimination: A -> A alpha1 \| ... \| beta1 \| ... becomes A -> beta_i A' and A' -> alpha_j A' \| epsilon; the language is unchanged, parse trees are rotated; required for LL and recursive-descent parsing
Left Factoring: A -> alpha beta1 \| alpha beta2 becomes A -> alpha A', A' -> beta1 \| beta2 to reduce lookahead needed by LL parsers
Operator Normal Form: operator grammars have no two adjacent nonterminals on any right-hand side (Floyd 1963); every context-free language without epsilon has an operator grammar
Ambiguity Definition: a grammar is ambiguous if some word has two distinct parse trees (equivalently two leftmost derivations); S -> S S \| a is ambiguous and the number of parse trees of a**n is the Catalan number C(n-1) (machine-checked n = 1..12)
Inherent Ambiguity: a context-free language is inherently ambiguous if every grammar for it is ambiguous; {a**i b**j c**k : i = j or j = k} is inherently ambiguous (Parikh 1961; Maurer 1969)
Ambiguity Undecidability: it is undecidable whether a context-free grammar is ambiguous and whether a context-free language is inherently ambiguous (reductions from PCP; Ginsburg-Ullian, Hopcroft-Ullman)
Unambiguous Subclasses: regular and deterministic context-free languages are unambiguous (every DCFL has an unambiguous grammar); unambiguous context-free languages are a proper subclass of context-free languages
Number of Words Generated: for an unambiguous context-free grammar the generating function of the language satisfies an algebraic (polynomial) system of equations, so it is algebraic (Chomsky-Schutzenberger enumeration theorem), with Catalan generating function for Dyck words
Dyck Language: D_k over k pairs of brackets is generated by S -> epsilon \| S S \| a_i S b_i; the number of words of length 2n of D_1 is the Catalan number C_n (machine-checked n = 0..8: 1, 1, 2, 5, 14, 42, 132, 429, 1430) and of D_k is k**n C_n
Chomsky-Schutzenberger Theorem: every context-free language is h(D_k intersect R) for a Dyck language D_k, a regular language R and a homomorphism h; the Dyck language is the canonical generator of the context-free languages
Even Palindromes and Palindrome Counts: the language of even palindromes ww**R is context-free but not deterministic context-free; over a binary alphabet the number of palindromes of length n is 2**ceil(n/2) (machine-checked n = 1..8)
Substitution Closure: context-free languages are closed under substitution by context-free languages, which implies closure under union, concatenation, star, homomorphism and reversal
Derivation Trees and Pumping Basis: in a CNF grammar with k nonterminals any parse tree with a root-leaf path of more than k nonterminal nodes repeats a nonterminal, giving the pumping decomposition

Pushdown Automata and Deterministic Context-Free Languages:

PDA Definition: a pushdown automaton is (Q, Sigma, Gamma, delta, q0, Z0, F) with transitions (q, a or epsilon, X) -> finite set of (q', gamma); acceptance by final state or by empty stack, the two modes being equivalent in power for nondeterministic PDAs
PDA-CFG Equivalence: a language is context-free iff accepted by a nondeterministic PDA (Chomsky 1962, Evey 1963, Schutzenberger 1963); the grammar from a PDA uses nonterminals [p X q] meaning "from p with X on top to q with X popped" and has O(\|Q\|**2 \|Gamma\|) nonterminals
Single-State PDA: a PDA with one state accepting by empty stack suffices for all context-free languages (it is a grammar in GNF read as an automaton)
Deterministic PDA: at most one applicable transition for every configuration (including epsilon moves); DPDAs accept by final state, DCFL is the class of languages accepted, and DCFL is a proper subclass of CFL
DCFL Complement: deterministic context-free languages are closed under complement (Schutzenberger 1963), after making the DPDA complete and removing infinite epsilon loops; they are not closed under union or intersection
Non-Deterministic Necessity: the language of even palindromes {w w**R} is context-free but not deterministic context-free, and L = {a**n b**n} union {a**n b**(2n)} is context-free but not deterministic
DCFL Equals LR(k): a language is deterministic context-free iff it has an LR(k) grammar for some k iff an LR(1) grammar (Knuth 1965); the LR(k) language hierarchy collapses at k = 1 while the grammar hierarchy does not
LL(k) Languages: LL(k) languages are a proper subclass of DCFL, the hierarchy over k is strict for languages (Kurki-Suonio, Rosenkrantz-Stearns), and LL(k) grammars are never left-recursive or ambiguous
DCFL Equivalence: equivalence of two DPDAs (hence of DCFLs) is decidable (Senizergues 1997, Godel Prize 2002); inclusion of DCFLs and DCFL = CFL are undecidable (Friedman 1976), regularity of a DPDA language is decidable (Stearns 1967, Valiant 1975)
DPDA Strict Subclasses: finite-turn PDAs, one-counter automata (a single stack symbol plus bottom marker) and visibly pushdown automata are strict subclasses of PDA and DPDA with better closure properties
Two-Stack PDA: a pushdown automaton with two stacks is as powerful as a Turing machine (two stacks simulate the tape left and right of the head); with a single stack plus unbounded queue likewise
Pushdown Systems Reachability: backward saturation computes the pre-star (and post-star) of a regular set of configurations of a pushdown system in polynomial time (Bouajjani-Esparza-Maler 1997; Finkel-Willems-Wolper); LTL model checking of pushdown systems is EXPTIME-complete
Stack-Height Bounded PDA: a PDA whose stack height is bounded by a constant accepts a regular language; the number of reachable configurations with stack height <= h is at most \|Q\| (\|Gamma\| + 1)**h
Nested Words and VPL: words with a matching relation between call and return positions (Alur-Madhusudan); visibly pushdown languages form a Boolean algebra containing the regular languages and are closed under concatenation, star and reversal-like operations

Closure and Decision Table for Context-Free Languages:

| Property | CFL status and conditions |
|---|---|
| **Closure under language operations** | |
| Union, concatenation, star, reversal, homomorphism, inverse homomorphism, substitution | closed |
| Intersection with a regular language | closed (product of PDA and DFA); the basis of many nonmembership proofs |
| Right and left quotient by a regular language | closed; quotient by a context-free language is not closed in general |
| Cyclic shift, prefix, suffix, factor | closed; sqrt and half are not preserved |
| Intersection of two CFLs | not closed: {a**n b**n c**m} intersect {a**m b**n c**n} = {a**n b**n c**n} |
| Complement | not closed (follows from union closed and intersection not closed by De Morgan) |
| Difference | not closed (Sigma* minus L would give complement) |
| Shuffle of two CFLs | not closed in general; shuffle with a regular language is CFL |
| **Closure for DCFL** | |
| Complement | closed |
| Intersection with a regular language, inverse homomorphism, right quotient by regular set | closed |
| Union, intersection, concatenation, star, reversal, homomorphism | not closed |
| **Decision problems (CFG or PDA input)** | |
| Membership | polynomial time: CYK O(\|G\| n**3), Valiant O(\|G\| M(n)) with M the matrix multiplication cost; DCFL linear time |
| Emptiness | P-complete (linear time algorithm via generating nonterminals) |
| Finiteness | decidable in polynomial time by pumping/cycle detection in the reduced grammar |
| Universality (L = Sigma*) | undecidable (reduction from PCP / valid computation histories) |
| Equivalence of two CFGs | undecidable |
| Inclusion L(G1) in L(G2) | undecidable; inclusion in a regular language is decidable |
| Regularity of L(G) | undecidable |
| Intersection of two CFLs empty | undecidable (PCP) |
| Is L(G) a DCFL | undecidable |
| Ambiguity of a CFG | undecidable |
| Is a grammar LL(k) or LR(k) | decidable for a fixed k (build the parse table); whether a grammar is LR(k) for some k is undecidable (Knuth 1965) |

Pumping Lemmas, Ogden, Parikh and Non-Context-Free Languages:

Context-Free Pumping Lemma (Bar-Hillel): if L is context-free there is p >= 1 such that every s in L with \|s\| >= p factors as s = u v w x y with \|v w x\| <= p, \|v x\| >= 1 and u v**i w x**i y in L for every i >= 0 (p can be taken as 2**k with k the number of nonterminals of a CNF grammar)
Pumping Proof by Search: a**n b**n c**n has no admissible factorisation of a**p b**p c**p for p = 1..6 (all splits with \|v w x\| <= p and v x nonempty fail for some i in 0..3; machine-checked); ww fails on a**p b**p a**p b**p for p = 1..4
Ogden Lemma: for every context-free L there is p such that if at least p positions of s in L are marked then s = u v w x y with v w x containing at most p marked positions, v x containing at least one marked position, and u v**i w x**i y in L for all i >= 0; stronger than pumping
Ogden Application: L = {a**i b**j c**k d**l : i = 0 or j = k = l} satisfies the context-free pumping lemma but is not context-free (provable with Ogden lemma); Ogden lemma also proves {a**i b**j c**k : i, j, k pairwise distinct} not context-free
Parikh Theorem: the Parikh image {(\|w\|_a1, ..., \|w\|_ak) : w in L} of a context-free language is a semilinear set; hence every context-free language is letter-equivalent to a regular language (Parikh 1966); a Presburger formula of linear size describes the image (Verma-Seidl-Schwentick 2005)
Semilinear Sets: a set of N**k is semilinear iff it is a finite union of linear sets b + N p1 + ... + N pm iff Presburger-definable (Ginsburg-Spanier); the unary semilinear sets are ultimately periodic sets
Non-Context-Free Examples: a**n b**n c**n, ww, a**(n**2), a**(2**n), a**p (primes), {a**i b**j c**k : i < j < k}, {w w w}, {a**n b**n c**n d**n}, the set of words with equal numbers of a, b and c, and {a**i b**j : j = i**2}
Non-Context-Free by Closure: if L were context-free then L intersect a* b* c* (regular) would be context-free; so {w : \|w\|_a = \|w\|_b = \|w\|_c} is not context-free because its intersection with a* b* c* is a**n b**n c**n
Context-Sensitive Contains Non-CFL: a**n b**n c**n, ww and a**(n**2) are context-sensitive and not context-free, showing the proper inclusion CFL in CSL

Parsing Algorithms: CYK, Earley, LL, LR and GLR:

CYK Algorithm: for a CNF grammar fills T[i][j] = {A : A derives w[i..j)} using T[i][k] and T[k][j]; O(\|G\| n**3) time and O(\|G\| n**2) space; for a single binary rule the number of split points examined is (n**3 - n)/6 (machine-checked n = 4, 8, 16: 10, 84, 680)
CYK Counting Trees: replacing sets by counts in the same recurrence counts parse trees; for S -> S S \| a it returns Catalan(n-1) for a**n (machine-checked); with weights it gives the inside algorithm for probabilistic CFGs
Valiant Parsing: context-free recognition reduces to Boolean matrix multiplication and runs in O(M(n)) time (Valiant 1975, about n**2.37); conversely a context-free parser with time O(\|G\| n**(3-eps)) gives Boolean matrix multiplication in O(n**(3-eps/3)) (Lee 2002)
Earley Algorithm: chart parser with items (A -> alpha . beta, i) and operations predict, scan, complete; O(n**3) time for any context-free grammar, O(n**2) for unambiguous grammars, O(n) for LR(k) grammars not right-recursive; Leo 1991 gives O(n) for all LR(k) grammars
Earley Item Counts: item sets over the chart: ambiguous S -> S S \| a has 90, 306, 1122 items for n = 8, 16, 32; unambiguous right-recursive S -> a S \| a has 62, 186, 626 items (machine counts, roughly quadratic in n)
Earley with Nullable Rules: the predictor must complete nullable nonterminals immediately (Aycock-Horspool 2002) to be correct; verified on S -> A A a, A -> epsilon accepting "a" and rejecting the empty word
Earley Expression Grammar Check: the left-recursive expression grammar E -> E + T \| T, T -> T * F \| F, F -> ( E ) \| x is recognised for x+x*(x+x) and rejected for x+*x and (x (machine-checked)
LL(1) Parsing: predictive table M[A, a] from FIRST and FOLLOW sets; grammar is LL(1) iff the FIRST sets of alternatives are disjoint and (for nullable alternatives) disjoint from FOLLOW; linear time O(n)
FIRST and FOLLOW Computation: least fixpoints over the grammar: FIRST(A) includes FIRST of each alternative until a non-nullable symbol, FOLLOW(S) contains the end marker, FOLLOW(B) contains FIRST of what follows B in any production and FOLLOW(A) when the rest is nullable
LL(k) and ALL(*): LL(k) uses k tokens of lookahead and is a strict hierarchy; adaptive LL(*) uses full-grammar lookahead decided at parse time with worst case O(n**4) and linear behaviour in practice
LR(0) Items and Automaton: an item is a production with a dot; closure adds items for nonterminals after the dot; goto moves the dot over a symbol; the canonical collection of sets is the LR(0) automaton (DFA over grammar symbols)
Shift-Reduce Parsing: the parse stack holds grammar symbols of the viable prefix; shift pushes the lookahead token and reduce pops the right-hand side and pushes the nonterminal; viable prefixes of a grammar form a regular language (Knuth)
Canonical LR(1): items carry a lookahead symbol; closure propagates FIRST(beta a); parsing runs in O(n) with a parse table whose size can be large (Knuth 1965)
SLR(1) and LALR(1): SLR uses FOLLOW sets for reduce lookaheads on the LR(0) automaton (DeRemer 1971); LALR(1) merges LR(1) states with identical cores (DeRemer 1969) and has the same number of states as LR(0), and can have reduce-reduce conflicts that canonical LR(1) avoids
LR State Counts Checked: the classical expression grammar E -> E + T \| T, T -> T * F \| F, F -> ( E ) \| id has 12 LR(0) states, 22 canonical LR(1) states and 12 LALR states; S -> C C, C -> c C \| d has 7, 10 and 7; the L = R grammar S -> L = R \| R, L -> * R \| id, R -> L has 10 LR(0), 14 LR(1) and 10 LALR states (machine-computed)
Non-SLR but LALR Grammar: S -> L = R \| R, L -> * R \| id, R -> L is not SLR(1) (shift-reduce conflict on = with FOLLOW(R) containing =) but is LALR(1) and LR(1)
LR Conflicts: shift-reduce conflicts (dangling else) and reduce-reduce conflicts are resolved by precedence or grammar rewriting; ambiguous grammars are never LR(k)
GLR Parsing: Tomita's algorithm explores all LR actions using a graph-structured stack with packed parse forest (SPPF); worst case O(n**(k+1)) for productions of length at most k and O(n**3) with right-nulled or binarised grammars, linear for deterministic grammars
PEG and Packrat Parsing: parsing expression grammars use ordered choice and no ambiguity; packrat parsing memoises results and runs in O(n) time and O(n) space per input; PEGs can recognise some non-context-free languages (a**n b**n c**n) and the relation to CFLs is not fully characterised
Recursive Descent Backtracking: naive backtracking can take exponential time; memoisation (packrat) makes it linear at the cost of space; left recursion needs special handling (Warth et al.)
Operator Precedence and Pratt Parsing: operator-precedence grammars (Floyd 1963) and Pratt top-down operator precedence parse expression languages in linear time with binding powers; they cover a proper subclass of DCFL
Boolean Grammar Extensions in Parsing: adding intersection (conjunctive, Okhotin) or intersection and negation (Boolean) to productions keeps O(n**3) parsing and defines languages like a**n b**n c**n; emptiness is undecidable
Tree-Adjoining and Mildly Context-Sensitive: TAG, combinatory categorial, linear indexed and head grammars generate the same mildly context-sensitive class with polynomial parsing O(n**6) for TAG (O(n**3) for CFG), Vijay-Shanker-Weir equivalence
Inside-Outside and PCFG: probabilistic CFGs assign probabilities to productions; the inside algorithm (CYK-like, O(\|G\| n**3)) computes string probability and the inside-outside algorithm (EM) estimates rule probabilities
Hardest Context-Free Language: Greibach 1973 constructed a context-free language such that every context-free language is an inverse-homomorphic image (modulo end marker); parsing it is as hard as parsing any CFL


==================== CHOMSKY HIERARCHY AND GRAMMAR CLASSES ====================

Chomsky Hierarchy Table:

| Class | Grammar form, machine model and canonical language |
|---|---|
| **The four Chomsky types** | |
| Type 3 regular | productions A -> a B or A -> a (right-linear) with optional S -> epsilon; recognised by DFA/NFA; example {a**n : n >= 1}; membership O(n) |
| Type 2 context-free | A -> alpha with alpha any string; recognised by nondeterministic pushdown automata; example {a**n b**n : n >= 1}; membership O(n**3) (CYK) or O(M(n)) |
| Type 1 context-sensitive | alpha A beta -> alpha gamma beta with gamma nonempty (equivalently monotone productions \|alpha\| <= \|beta\|) with S -> epsilon only if S is not on a right-hand side; recognised by linear bounded automata; example {a**n b**n c**n : n >= 1}; membership PSPACE-complete |
| Type 0 unrestricted | alpha -> beta with alpha nonempty; recognised by Turing machines; generates exactly the recursively enumerable languages; example the halting set; membership undecidable |
| **Inclusions and separating examples** | |
| REG strict in CFL | a**n b**n is context-free and not regular (pumping lemma or Myhill-Nerode) |
| CFL strict in CSL | a**n b**n c**n, ww and a**(n**2) are context-sensitive and not context-free |
| CSL strict in recursive | diagonalisation over an effective enumeration of linear bounded automata gives a decidable language outside CSL |
| Recursive strict in r.e. | the halting set is recursively enumerable and not recursive |
| Complement of halting | not recursively enumerable, so the r.e. languages are not closed under complement |
| DCFL strict between | REG < DCFL < CFL (even palindromes are CFL not DCFL); DCFL is incomparable with linear languages |
| **Acceptor determinism** | |
| Finite automata | deterministic and nondeterministic coincide (subset construction) |
| Pushdown automata | deterministic strictly weaker than nondeterministic |
| Linear bounded automata | whether deterministic LBA equal nondeterministic LBA is open (first LBA problem); closure under complement of CSL is true (second LBA problem solved by Immerman and Szelepcsenyi 1987) |
| Turing machines | deterministic and nondeterministic recognise the same languages (with exponential time cost) |

Context-Sensitive Languages and Linear Bounded Automata:

Monotone Grammar Equivalence: grammars with productions alpha -> beta, \|alpha\| <= \|beta\|, generate exactly the context-sensitive languages (Chomsky 1959; Kuroda 1964), so the noncontracting and context-sensitive forms agree for epsilon-free languages
Kuroda Normal Form: every context-sensitive language without epsilon has a grammar with productions A -> a, A -> B C and A B -> C D only
Linear Bounded Automaton: a nondeterministic Turing machine whose head never leaves the cells holding the input (with end markers); L is context-sensitive iff accepted by an LBA, i.e. CSL = NSPACE(n) (Kuroda 1964)
First LBA Problem: is DSPACE(n) = NSPACE(n) (DLBA = NLBA); open since 1964 and a special case of the question whether deterministic and nondeterministic space coincide on linear space
Second LBA Problem: are context-sensitive languages closed under complement; yes, by Immerman-Szelepcsenyi (1987) because NSPACE(s) = coNSPACE(s) for s(n) >= log n
CSL Membership: deciding whether w is in L(G) for a context-sensitive grammar is PSPACE-complete (Kuroda), solvable in O(n) space by a nondeterministic search and O(n**2) space deterministically by Savitch
CSL Emptiness: emptiness, finiteness, equivalence and universality are undecidable for context-sensitive grammars (reduction from the halting problem via valid computation histories, which are CSL)
CSL Closure: context-sensitive languages are closed under union, intersection, complement, concatenation, Kleene star, reversal, epsilon-free homomorphism, inverse homomorphism, intersection with regular languages; not closed under arbitrary (erasing) homomorphism since every r.e. language is a homomorphic image of a CSL
Decidability of CSL: every context-sensitive language is recursive (decidable) since the configuration graph of an LBA on input of length n has at most \|Q\| n \|Gamma\|**n vertices; the construction gives a decider in exponential time
Time and Space Bounds of CSL: CSL = NSPACE(n) is contained in DSPACE(n**2) (Savitch) and in DTIME(2**O(n)); and DTIME(n) is contained in CSL
Context-Sensitive versus Space Hierarchy: CSL = NSPACE(n) is a proper subclass of NSPACE(n**2) by the space hierarchy theorem

Closure Table for the Language Classes:

| Operation | Status across REG, DCFL, CFL, CSL, recursive, r.e. |
|---|---|
| **Boolean operations** | |
| Union | closed in REG, CFL, CSL, recursive, r.e.; not closed in DCFL |
| Intersection | closed in REG, CSL, recursive, r.e.; not closed in DCFL and CFL; intersection of a CFL with a regular language is CFL |
| Complement | closed in REG, DCFL, CSL, recursive; not closed in CFL and r.e. |
| **Rational operations** | |
| Concatenation | closed in REG, CFL, CSL, recursive, r.e.; not closed in DCFL |
| Kleene star | closed in REG, CFL, CSL, recursive, r.e.; not closed in DCFL |
| Reversal | closed in REG, CFL, CSL, recursive, r.e.; not closed in DCFL |
| **Homomorphisms** | |
| Homomorphism (erasing allowed) | closed in REG, CFL, r.e.; not closed in DCFL, CSL, recursive |
| Epsilon-free homomorphism | closed in REG, CFL, CSL, r.e.; not closed in DCFL and recursive |
| Inverse homomorphism | closed in all six classes |
| Intersection with regular language | closed in all six classes |
| **Quotients** | |
| Quotient by regular language | closed in REG, DCFL, CFL, r.e.; not closed in CSL and recursive (an infinite regular divisor needs unbounded search) |

Indexed, Mildly Context-Sensitive and Other Grammar Classes:

Indexed Grammars: Aho 1968 grammars whose nonterminals carry stacks of index symbols; languages strictly between context-free and context-sensitive; recognised by nested stack automata; membership NP-complete; emptiness decidable; {a**(2**n)} and {a**n b**n c**n} are indexed languages
Mildly Context-Sensitive Languages: tree-adjoining, head, linear indexed and combinatory categorial grammars (Joshi; Vijay-Shanker-Weir) generate the same class, properly containing CFL, with polynomial-time parsing, constant growth (semilinearity) and bounded crossing dependencies
Multiple Context-Free Grammars: MCFG and LCFRS (Seki-Matsumura-Fujii-Kasami 1991) of fan-out f and rank r parse in O(n**(f (r+1))) type time; they define a strict hierarchy by fan-out inside the class of context-sensitive languages
Copy Language: {ww : w in Sigma*} and {a**n b**n c**n d**n} are mildly context-sensitive but not context-free; {a**(2**n)} is not mildly context-sensitive (the class has constant growth, i.e. semilinear length sets)
Lindenmayer Systems: L-systems rewrite all symbols in parallel (D0L deterministic, context-free); D0L, EDT0L and ET0L languages are not comparable with the context-free languages in general, and ET0L is contained in the indexed languages
Petri Net Languages: languages of labelled Petri nets are incomparable with the context-free languages in general, strictly inside context-sensitive; reachability is decidable (Mayr 1981, Kosaraju 1982) and EXPSPACE-hard (Lipton 1976), Ackermann-complete (Czerwinski-Orlikowski, Leroux 2021)
Conjunctive and Boolean Grammars: conjunctive grammars extend CFG with intersection and Boolean grammars with negation; they contain CFL, parse in O(n**3), and generate non-context-free languages like a**n b**n c**n, still inside CSL
Regulated Rewriting: matrix grammars with appearance checking, programmed grammars and ordered grammars extend context-free rewriting; with appearance checking they generate all recursively enumerable languages
Semi-Thue and Thue Systems: string rewriting systems u -> v; the word problem is undecidable (Post 1947, Markov 1947) and remains so for systems with a fixed small number of rules; termination of a single rule is open in general
Grammar Types for Natural Language: natural languages show cross-serial dependencies (Swiss German, Shieber 1985), which shows context-free grammars are insufficient and motivates mild context sensitivity


==================== TURING MACHINES, RECURSIVE FUNCTIONS AND BUSY BEAVERS ====================

Turing Machine Definitions and Variants:

Turing Machine Definition: M = (Q, Sigma, Gamma, delta, q0, q_acc, q_rej) with tape alphabet Gamma containing a blank and Sigma, transition delta: Q x Gamma -> Q x Gamma x {L, R}; a configuration is (tape content, head position, state); the language L(M) is the set of inputs reaching q_acc
Decider and Recogniser: a decider halts on every input (decides a recursive language); a recogniser may loop on non-members and recognises a recursively enumerable language; L is recursive iff both L and its complement are recursively enumerable (Post)
Recursive and Recursively Enumerable: L is r.e. iff it is the domain of a partial computable function iff the range of a total computable function (or empty) iff generated by an enumerator iff generated by an unrestricted grammar iff Sigma_1 in the arithmetical hierarchy
Multi-Tape Simulation: a k-tape TM running in time t(n) is simulated by a single-tape TM in O(t(n)**2) time and by a two-tape TM in O(t(n) log t(n)) time (Hennie-Stearns 1966)
Single-Tape Lower Bound: a single-tape TM needs Omega(n**2) time to recognise palindromes (crossing-sequence argument), whereas a two-tape TM does it in O(n)
Nondeterministic TM Simulation: a nondeterministic TM running in time t(n) is simulated deterministically in time 2**O(t(n)) by breadth-first search of the computation tree, so NTIME(t) is in DTIME(2**O(t)); the same machine class decides the same languages
Tape and Alphabet Variants: semi-infinite versus doubly infinite tape, stay-put moves, binary tape alphabet (log-factor slowdown), multiple heads and two-dimensional tapes are all equivalent in power with at most polynomial slowdown
Two-Stack and Counter Machines: two stacks simulate a tape (left and right of the head) so a deterministic two-stack automaton is Turing complete; a machine with two counters is Turing complete (Minsky 1961, 1967) although one counter or a single stack is not
Register Machine and RAM: unbounded register machines with increment, decrement and zero-test (Shepherdson-Sturgis 1963) compute exactly the partial recursive functions; a RAM with logarithmic-cost model is polynomially equivalent to a TM
Universal Turing Machine: there is a machine U with U(<M, x>) = M(x) for every machine M and input x (Turing 1936); smallest known universal machines include Minsky's 7-state 4-symbol machine (1962) and Rogozhin's 4-state 6-symbol machine (1996)
Church-Turing Thesis: every effectively calculable function is Turing computable; the lambda-definable (Church), mu-recursive (Godel-Kleene), Turing-computable, Post-system and register-machine functions coincide (Kleene 1936, Turing 1937); the thesis is not a theorem
Extended and Physical Church-Turing Thesis: the extended thesis says any reasonable model is polynomially equivalent to a probabilistic TM (challenged by quantum computing: factoring in BQP); the physical thesis asserts physically realisable computation is Turing computable
Post Canonical Systems and Tag Systems: Post production systems, Markov algorithms and tag systems are Turing complete; 2-tag systems (Cocke-Minsky) simulate Turing machines and cyclic tag systems (used in Rule 110 universality) are universal
Reversible Turing Machines: reversible TMs (every configuration has at most one predecessor) are universal (Lecerf 1963, Bennett 1973 with time and space overhead)
Time and Space Notation: DTIME(t), NTIME(t), DSPACE(s), NSPACE(s) denote languages decidable within the given bound on multitape machines; linear speed-up gives DTIME(c t) = DTIME(t) for t(n) >= (1 + eps) n, and tape compression gives DSPACE(c s) = DSPACE(s)

Recursive Functions and the Ackermann Function:

Primitive Recursive Functions: the smallest class containing zero, successor and projections and closed under composition and primitive recursion f(x, 0) = g(x), f(x, y+1) = h(x, y, f(x, y)); closed under bounded sums, bounded products, bounded minimisation, definition by cases
mu-Recursive Functions: adding the unbounded minimisation operator mu y [f(x, y) = 0] to the primitive recursive functions gives exactly the partial recursive (Turing computable) functions (Kleene 1936)
Kleene Normal Form Theorem: there are a primitive recursive predicate T and function U with phi_e(x) = U(mu y T(e, x, y)) for all e and x; T(e, x, y) encodes "y is a halting computation of program e on x"
Ackermann Function: A(0, n) = n + 1, A(m+1, 0) = A(m, 1), A(m+1, n+1) = A(m, A(m+1, n)); total computable and not primitive recursive (it eventually dominates every primitive recursive function)
Ackermann Closed Forms: A(1, n) = n + 2, A(2, n) = 2 n + 3, A(3, n) = 2**(n+3) - 3 (verified n = 0..7 or more), A(4, 0) = 13, A(4, 1) = 65533 = 2**16 - 3, A(4, 2) = 2**65536 - 3
Ackermann Table: for m = 0..3 and n = 0..4 the values are m=0: 1, 2, 3, 4, 5; m=1: 2, 3, 4, 5, 6; m=2: 3, 5, 7, 9, 11; m=3: 5, 13, 29, 61, 125 (computed by recursion with memoisation)
Inverse Ackermann: alpha(n) = min {k : A(k, k) >= n}; since A(1,1) = 3, A(2,2) = 7, A(3,3) = 61 and A(4,4) exceeds 2**65536, alpha(n) <= 4 for every n arising in practice; it governs the union-find amortised bound O(alpha(n)) per operation (Tarjan 1975)
Grzegorczyk Hierarchy: E^0 inside E^1 inside ... with union equal to the primitive recursive functions; each level is closed under bounded recursion with a growth bound; E^3 contains the elementary functions
Fast-Growing Hierarchy: F_0(n) = n + 1, F_(a+1)(n) = F_a iterated n times at n, F_omega(n) = F_n(n) (Ackermann level), F_(epsilon_0) dominates all functions provably total in Peano arithmetic (Wainer); Goodstein sequences terminate but this is not provable in PA (Kirby-Paris)
Total Computable but Not Primitive Recursive: besides Ackermann the Sudan function, the Hydra game length and Goodstein length are total computable and eventually dominate every primitive recursive function
Smn Theorem: there is a total computable s with phi_(s(e, x))(y) = phi_e(x, y); basis for currying, parameterisation and reductions between indices
Kleene Second Recursion Theorem: for every total computable f there is n with phi_n = phi_(f(n)); yields quines (programs printing their own text) and Rice-type undecidability proofs
Rogers Isomorphism and Acceptable Numberings: every acceptable numbering of the partial computable functions is computably isomorphic to the standard one (Rogers 1958), so index-set results do not depend on the model
Church Lambda-Definability: a function is lambda-definable iff it is partial recursive (Kleene 1936); see the lambda calculus part
Ordinal Notation and Provable Totality: the provably total computable functions of PA are exactly those below epsilon_0 in the fast-growing hierarchy; of I-Sigma_1 exactly the primitive recursive functions (Parsons)

Busy Beaver Values and Small Machines:

Busy Beaver Definitions: S(n) is the maximum number of steps (counting the halting transition) before halting of an n-state 2-symbol Turing machine started on a blank tape; Sigma(n) the maximum number of 1s left on the tape by a halting n-state machine; both are uncomputable (Rado 1962) and eventually dominate every computable function
Busy Beaver Table: S(1..5) = 1, 6, 21, 107, 47,176,870 and Sigma(1..5) = 1, 4, 6, 13, 4098; S(5) and Sigma(5) are known only since 2024 (collaboration at bbchallenge.org, formalised in Coq) and equal the Marxen-Buntrock 1989 machine values
Busy Beaver Total Machines: the number of n-state 2-symbol machines (each transition writes 0 or 1, moves L or R, goes to one of n states or halts) is (4 (n+1))**(2n): 20736 for n = 2 (all enumerated here), 16,777,216 for n = 3, 25.6 billion for n = 4 and 6.3e13 for n = 5; the 2024-2025 proof of S(5) enumerates 181,385,789 five-state machines (arXiv 2509.12337)
Verified Champion Machines: simulation reproduces (steps, ones) = (1, 1) for 1RH, (6, 4) for 1RB1LB_1LA1RH, (14, 6) for the 3-state Sigma machine 1RB1RH_0RC1RB_1LC1LA, (107, 13) for 1RB1LB_1LA0LC_1RH1LD_1RD0RA and (47,176,870, 4098) for 1RB1LC_1RC1RB_1RD0LE_1LA1LD_1RH0LA
Brute-Force Verification of BB(2): over all 20736 two-state 2-symbol machines (12 transitions options each for four transitions) with a 30-step cap the maximum halting runtime is 6 steps and the maximum number of ones is 4 (9784 machines halt within 30 steps)
Brute-Force Verification of BB(3): over all 1,048,576 three-state machines with the first transition normalised to 1RB and a 40-step cap the maximum halting runtime is 21 steps and the maximum number of 1s is 6 (471,236 halt within 40 steps); S(3) = 21 and Sigma(3) = 6 match the Lin-Rado values
Rado Notation 1RB: a transition entry is write symbol, move direction (L or R) and next state; machine strings like 1RB1LC_1RC1RB list state A symbols 0 and 1, then state B, and so on; H is the halting state
Beyond Five States: S(6) > 2 up-arrow up-arrow up-arrow 5 and Sigma(6) > 2 up-arrow up-arrow up-arrow 5 (pentation) are the best known lower bounds, and the 6-state values are out of reach because of Collatz-like machines such as Antihydra
Multi-Symbol Values: S(2, 3) = 38 and Sigma(2, 3) = 9 are proved for 2-state 3-symbol machines; lower bounds are known for (2, 4), (3, 3) and (4, 3) etc. but not proved optimal
Busy Beaver Growth: Sigma(n) grows faster than every computable function; S(n) < Sigma(3n + 6) relates the two; no algorithm computes S(n) or Sigma(n) for all n, and any proof system settles only finitely many values
Independence from ZFC: Yedidia-Aaronson 2016 built a 7910-state machine whose halting is independent of ZFC (under consistency hypotheses); O'Rear reduced this to 748 states, so ZFC cannot determine S(748) if it is consistent
Conjecture-Encoding Machines: small machines encode open problems: Goldbach (27 states), Riemann hypothesis (about 120 states in recent constructions), Erdos base-3 power-of-2 conjecture (15 states) and a 6-state Collatz-like machine (Antihydra) whose halting is unknown
Rado Shift versus Sigma Bound: Sigma(n) <= S(n) because writing k ones requires at least k steps; any bound on S gives an algorithm to decide halting for n-state machines by running S(n)+1 steps

Halting Problem and Undecidable Problems:

Halting Problem: HALT = {<M, x> : M halts on x} is recursively enumerable and not recursive (Turing 1936, Church 1936); proof by diagonalisation: a decider H would give D(<M>) = loop if H(<M>, <M>) = halts else halt, and D(<D>) contradicts H
Complement of Halting: the complement of HALT is not recursively enumerable; K = {e : phi_e(e) defined} and HALT are many-one equivalent and both are Sigma_1-complete
Blank-Tape Halting: halting on the empty input, halting on all inputs (totality, Pi_2-complete), halting on some input, uniform halting and mortality are all undecidable; the first is already undecidable for fixed universal machines
Bounded Halting: deciding whether a machine halts within t steps (t in unary) is in P; with t in binary it is EXPTIME-complete; for a fixed number of states n the halting problem on blank tape is decidable (but the decider is not computable in n)
Halting for Restricted Models: halting is decidable for finite automata, pushdown automata, linear bounded automata (finite configuration space) and one-counter machines, and undecidable for two-counter machines and tag systems
Reductions: A <=_m B (many-one) if a total computable f has x in A iff f(x) in B; A <=_T B (Turing) if A is decidable with an oracle for B; K is m-complete for r.e. sets and creative sets coincide with m-complete r.e. sets (Myhill 1955)
Rice Theorem: if P is a set of partial computable functions that is nontrivial (neither all nor none) then {e : phi_e in P} is undecidable; every nontrivial semantic property of programs is undecidable, while syntactic properties may be decidable
Rice-Shapiro Theorem: if {e : phi_e in F} is r.e. then phi in F iff some finite subfunction theta of phi lies in F; so r.e. index sets are determined by finite information, which shows that totality and divergence are not r.e.
Rice Application Table: undecidable for programs: halts on input 0, computes the constant 0 function, has finite domain, is total, computes a given function, computes the same function as another given program (all nontrivial extensional properties)
Index Set Complexity: Empty = {e : W_e = empty} Pi_1-complete; Fin (W_e finite) Sigma_2-complete; Tot (phi_e total) Pi_2-complete; Cof (W_e cofinite) Sigma_3-complete; Rec (W_e recursive) Sigma_3-complete; Inf Pi_2-complete
Arithmetical Hierarchy: Sigma_0 = Pi_0 = decidable predicates; Sigma_(n+1) = exists quantifier over Pi_n; Pi_(n+1) = forall over Sigma_n; the hierarchy is proper (Post 1948) and the n-th Turing jump of the empty set is Sigma_n-complete
Turing Jump and Degrees: the halting set K = 0' has strictly higher Turing degree than the empty set and every computable set; relativised halting problems give the jump hierarchy 0 < 0' < 0'' < ..., and the degrees are not linearly ordered (Kleene-Post 1954)
Post Problem and Friedberg-Muchnik: there exist r.e. sets that are neither decidable nor Turing complete (Friedberg 1957, Muchnik 1956, priority method), answering Post's problem negatively
Hilbert Tenth Problem: there is no algorithm deciding whether a polynomial Diophantine equation has an integer solution (Davis-Putnam-Robinson-Matiyasevich 1970); undecidable already for 9 unknowns (Matiyasevich, Jones 1982); over the rationals the question is open
Word Problem for Groups: there is a finitely presented group with undecidable word problem (Novikov 1955, Boone 1959); the problem is undecidable for semigroups (Post-Markov 1947) and equivalent to Thue system word problems
Wang Tiling Problem: deciding whether a finite set of Wang tiles tiles the plane is undecidable (Berger 1966, via aperiodic tile sets simulating Turing machines); the origin-constrained variant (a fixed tile at the origin) is undecidable already by Wang 1961
Matrix Mortality: whether some product of matrices from a given finite set of 3x3 integer matrices equals the zero matrix is undecidable (Paterson 1970)
Generalised Collatz and FRACTRAN: Conway (1972) showed generalised Collatz (3x+1 type) maps and FRACTRAN programs are Turing complete, so their halting is undecidable; Kurtz-Simon (2007) showed that deciding whether all trajectories of a generalised Collatz function reach 1 is undecidable
Decidable Theories Contrast: Presburger arithmetic (integers with addition) is decidable (Presburger 1929) with a nondeterministic time lower bound 2**(2**(c n)) (Fischer-Rabin) and a triple-exponential upper bound (Oppen); real closed field theory is decidable (Tarski); Peano arithmetic and first-order validity are undecidable (see logic-and-proof)
Mortality of Turing Machines: deciding whether a machine halts from every configuration (not only from the blank tape) is undecidable (Hooper 1966)
Chaitin Omega Statement: the halting probability of a prefix-free universal machine is a random, left-computably-enumerable real; knowing its first n bits decides the halting problem for programs of length up to n (see Kolmogorov part)

Post Correspondence Problem and Related Undecidable Problems:

Post Correspondence Problem: given tiles (u_i, v_i) over a finite alphabet decide whether some sequence i_1 ... i_k (k >= 1) has u_(i_1) ... u_(i_k) = v_(i_1) ... v_(i_k); undecidable (Post 1946) by encoding computations of a Turing machine
PCP Restricted Variants: PCP is decidable for a unary alphabet; PCP(n) with n tiles is decidable for n <= 2 (Ehrenfeucht-Karhumaki-Rozenberg 1982) and undecidable for n >= 5 (Neary 2015); the cases n = 3 and n = 4 are open
Bounded and Circular PCP: PCP with at most k tiles used is NP-complete; the circular PCP (words equal up to conjugacy) is undecidable
Classic PCP Instance: tiles (a, baa), (ab, aa), (bba, bb) have the shortest solution of four tiles bba, ab, bba, a (top and bottom both read bbaabbbaa); machine-checked by breadth-first search
Unsolvable PCP Instance: tiles (a, ab), (b, ba) have no solution because in every sequence the bottom string is strictly longer than the top string; confirmed by exhaustive search to 12 tiles
Modified PCP: MPCP forces the first tile; MPCP reduces to PCP by adding marker symbols and is the intermediate step in the proof of undecidability from halting
Valid Computation Histories: the set of encodings of accepting computations of a Turing machine is the intersection of two context-free languages and is context-sensitive; this is the source of undecidability for CFG universality, intersection emptiness and ambiguity
Undecidable Problems for Context-Free Grammars: universality, equivalence, inclusion, regularity, ambiguity, intersection emptiness for two grammars, whether L(G1) intersect L(G2) is context-free, and whether L(G) is deterministic are all undecidable
Decidable Problems for Context-Free Grammars: emptiness, finiteness, membership, whether L(G) is a subset of a regular language, whether L(G) intersect R is empty for regular R, and equivalence for DPDAs are decidable
Undecidable Problems for Type-0 and Type-1 Grammars: membership is decidable for type 1 and undecidable for type 0; emptiness, finiteness, equivalence and universality are undecidable for type 1 (valid-computation-history encodings)
Lossy Channel and Queue Systems: reachability for FIFO channel systems is undecidable (Brand-Zafiropulo 1983) but becomes decidable (non-primitive-recursive, Schnoebelen 2002) when channels may lose messages
Vector Addition Systems: reachability for VAS and Petri nets is decidable (Mayr, Kosaraju) and Ackermann-complete (Czerwinski-Orlikowski; Leroux 2021), while coverability is EXPSPACE-complete (Lipton; Rackoff)


==================== COMPLEXITY CLASSES, HIERARCHIES AND COMPLETENESS ====================

Complexity Class Definitions:

| Class | Definition and basic facts |
|---|---|
| **Deterministic and nondeterministic time and space** | |
| L, NL | languages decidable in O(log n) space on deterministic and nondeterministic machines (input read-only); NL = coNL (Immerman-Szelepcsenyi) and L = SL (Reingold 2005) |
| P | union over k of DTIME(n**k); the class of efficiently decidable problems; closed under complement, union, intersection, concatenation, star |
| NP, coNP | NP is polynomial-time verifiable languages (certificate of polynomial length) = NTIME(n**k) union; coNP the complements; P is in NP intersect coNP |
| PSPACE, NPSPACE | polynomial space; PSPACE = NPSPACE (Savitch) and PSPACE = coPSPACE |
| EXPTIME, NEXPTIME | union of DTIME(2**(n**k)) and of NTIME(2**(n**k)); EXPTIME = APSPACE (alternating polynomial space) |
| EXPSPACE | union of DSPACE(2**(n**k)); equals NEXPSPACE (Savitch) |
| ELEMENTARY | union of the k-fold exponential time classes (tower of fixed height); star-free expression equivalence and WS1S satisfiability lie outside it |
| R (decidable), RE, coRE | recursive, recursively enumerable and complements of r.e.; R = RE intersect coRE |
| **Randomised and counting classes** | |
| RP, coRP, ZPP | RP: one-sided error probability <= 1/2 on yes-instances; ZPP = RP intersect coRP (zero error with expected polynomial time) |
| BPP | two-sided error <= 1/3, amplifiable to 2**(-poly) error; BPP is in Sigma_2 intersect Pi_2 (Sipser-Gacs-Lautemann) and in P/poly (Adleman) |
| PP | acceptance probability > 1/2; closed under complement and intersection (Beigel-Reingold-Spielman); NP and BQP are inside PP |
| BQP | bounded-error quantum polynomial time; BPP is in BQP is in PP is in PSPACE |
| #P | functions counting accepting paths of an NP machine; P^(#P) contains the polynomial hierarchy (Toda 1991) |
| PH | union of Sigma_k^p / Pi_k^p, levels defined by k alternating quantifiers; PH is in P^(#P) and in PSPACE; collapse to a finite level if two adjacent levels coincide |
| **Interactive and probabilistic proofs** | |
| IP | interactive proof systems with a probabilistic polynomial verifier; IP = PSPACE (Shamir 1992) |
| MIP | multiple provers; MIP = NEXP (Babai-Fortnow-Lund 1991) |
| PCP(r, q) | probabilistically checkable proofs with r random bits and q queries; NP = PCP(O(log n), O(1)) (Arora-Lund-Motwani-Sudan-Szegedy 1998) |
| **Circuit and parallel classes** | |
| AC0, TC0, NC1, NC | constant-depth unbounded fan-in circuits; with threshold gates; log-depth bounded fan-in; polylog-depth polynomial-size; AC0 in TC0 in NC1 in L in NL in AC1 in NC in P (Boolean circuits are detailed in the boolean-algebra catalog) |
| P/poly | languages with polynomial-size circuit families (nonuniform); contains BPP (Adleman) |

Inclusions, Separations and Theorems:

Standard Inclusion Chain: L in NL in P in NP in PSPACE in EXPTIME in NEXPTIME in EXPSPACE in ELEMENTARY in R; coNP, PH, BPP, BQP fit as P in BPP in BQP in PP in PSPACE and NP in PH in PSPACE
Proper Inclusions Known: NL is properly inside PSPACE, P is properly inside EXPTIME, NP is properly inside NEXPTIME, PSPACE is properly inside EXPSPACE, and L is properly inside PSPACE, by the hierarchy theorems; none of the individual steps L < NL < P < NP < PSPACE is known to be proper
P versus NP: the question whether P = NP is open (Cook 1971, Karp 1972, Levin 1973); known evidence: relativisation (Baker-Gill-Solovay), natural proofs (Razborov-Rudich 1997) and algebrization (Aaronson-Wigderson 2009) barriers rule out standard proof techniques
Time Hierarchy Theorem: if f is time-constructible then DTIME(o(f(n))) is properly contained in DTIME(f(n) log f(n)) (Hartmanis-Stearns 1965; Hennie-Stearns 1966); consequently P is properly inside EXPTIME
Nondeterministic Time Hierarchy: if f(n+1) = o(g(n)) with g time-constructible then NTIME(f(n)) is properly contained in NTIME(g(n)) (Cook 1973; Seiferas-Fischer-Meyer 1978); consequently NP is properly inside NEXP
Space Hierarchy Theorem: if s is space-constructible then DSPACE(o(s(n))) is properly contained in DSPACE(s(n)) (Stearns-Hartmanis-Lewis 1965); the nondeterministic version holds without the log factor (Immerman-Szelepcsenyi technique)
Savitch Theorem: NSPACE(s(n)) is in DSPACE(s(n)**2) for s(n) >= log n (Savitch 1970), by recursively testing reachability in the configuration graph with O(log n) levels of O(s) space each; hence PSPACE = NPSPACE
Immerman-Szelepcsenyi Theorem: NSPACE(s(n)) = coNSPACE(s(n)) for s(n) >= log n (1987), by inductive counting; hence NL = coNL and CSL is closed under complement, while NP = coNP is open
Ladner Theorem: if P is not equal to NP then there are languages in NP that are neither in P nor NP-complete (NP-intermediate); candidate natural intermediate problems are factoring, discrete logarithm and graph isomorphism
Baker-Gill-Solovay Theorem: there are oracles A and B with P^A = NP^A and P^B not equal to NP^B (1975), so relativising proofs cannot settle P versus NP; there are oracles separating other class pairs (e.g. NP and coNP)
Karp-Lipton Theorem: if NP is in P/poly then PH collapses to its second level (Sigma_2 = Pi_2); if NP is in BPP then PH is in BPP
Toda Theorem: PH is in P^(#P), and more precisely PH is in BP . parity-P (Toda 1991); counting is at least as hard as every level of PH
Sipser-Gacs-Lautemann: BPP is contained in Sigma_2^p intersect Pi_2^p; in particular P = NP implies P = BPP
Adleman Theorem: BPP is contained in P/poly (random advice by amplification and union bound over inputs of a given length)
Valiant-Vazirani Theorem: there is a randomised polynomial reduction from SAT to unique SAT (at most one satisfying assignment) with success probability 1/poly(n); so SAT is no harder than its unique-solution promise version under randomised reductions
Mahaney Theorem: if a sparse language is NP-complete under many-one reductions then P = NP (1982); Berman-Hartmanis conjecture says all NP-complete sets are polynomial-time isomorphic
Time-Space Tradeoffs for SAT: no deterministic algorithm solves SAT in time n**c and space n**o(1) for any c < 2 cos(pi/7) = 1.801... (Fortnow-van Melkebeek 2000; Williams 2008)
Gap and Speedup Theorems: Borodin gap theorem: for any computable g there is a computable t with DTIME(t) = DTIME(g(t)); Blum speedup theorem: there are computable functions with no best program in a complexity-theoretic sense
Padding Arguments: padding inputs with polynomially many blanks shows that P = NP implies EXPTIME = NEXPTIME and that NP = coNP implies NEXP = coNEXP (collapses transfer upwards)
AC0 and Parity: parity is not in AC0 (Furst-Saxe-Sipser 1984; Ajtai 1983) and depth-d circuits for parity need size exp(Omega(n**(1/(d-1)))) (Hastad 1986); parity is not in AC0[p] for odd prime p (Razborov-Smolensky)
Cook-Reckhow Theorem Link: NP = coNP iff there is a polynomially bounded propositional proof system; proof complexity facts are in the logic-and-proof catalog

Reductions and Complete Problems:

| Problem or concept | Class, completeness and conditions |
|---|---|
| **Reduction notions** | |
| Many-one polynomial (Karp) | f in FP with x in A iff f(x) in B; composition preserves membership in P and NP; NP-completeness is defined with it |
| Turing polynomial (Cook) | polynomial-time machine with oracle for B; Cook reduction suffices for NP-hardness in the weak sense and defines #P-completeness (Valiant) |
| Logspace reduction | many-one reduction computable in O(log n) space; the right notion for P-completeness and NL-completeness |
| Levin reduction | many-one reduction between search problems that also maps witnesses; used in Levin's universal search theorem |
| **NP-complete problems (Cook-Levin and Karp)** | |
| SAT and 3-SAT | NP-complete (Cook 1971, Levin 1973; Karp 1972 for 3-SAT); 2-SAT is in NL (NL-complete) and Horn-SAT is P-complete |
| Clique, independent set, vertex cover | NP-complete (Karp 1972); vertex cover is fixed-parameter tractable in the cover size |
| Hamiltonian cycle and path, TSP decision | NP-complete (Karp 1972, Garey-Johnson); Hamiltonian cycle remains NP-complete in planar cubic graphs |
| 3-colourability | NP-complete (Stockmeyer 1973) even for planar graphs of maximum degree 4; 2-colourability is in P (bipartite test) |
| Subset sum, partition, knapsack decision | NP-complete (weakly: pseudopolynomial time O(n W)); strongly NP-complete problems include 3-partition and bin packing |
| 3-dimensional matching, exact cover, set cover | NP-complete (Karp 1972) |
| Graph isomorphism | in NP and in coAM; not known to be NP-complete (quasipolynomial time, Babai 2015) |
| Integer programming feasibility | NP-complete (Karp 1972); linear programming is in P (Khachiyan 1979, Karmarkar 1984) |
| Primality and factoring | PRIMES is in P (Agrawal-Kayal-Saxena 2002); factoring is in NP intersect coNP and not known in P |
| **Log-space and P-complete problems** | |
| st-connectivity in directed graphs | NL-complete (Savitch-Immerman-Szelepcsenyi); undirected connectivity is in L (Reingold 2005) |
| 2-SAT | NL-complete |
| Circuit value problem | P-complete under logspace reductions (Ladner 1975); monotone CVP and Horn-SAT likewise |
| Linear programming and max-flow | P-complete under logspace reductions |
| Context-free grammar emptiness | P-complete; membership for a fixed context-free grammar is in LOGCFL (Ruzzo 1980) |
| **PSPACE-complete problems** | |
| TQBF (QBF) | PSPACE-complete (Stockmeyer-Meyer 1973); k alternations gives Sigma_k-complete versions of the polynomial hierarchy |
| NFA and regex universality, inclusion, equivalence | PSPACE-complete (Meyer-Stockmeyer 1972) |
| Generalised geography, Hex, Othello, many two-player games on bounded boards | PSPACE-complete (Schaefer 1978, Even-Tarjan 1976, Iwata-Kasai 1994) |
| Linear bounded automaton acceptance, CSL membership | PSPACE-complete |
| Sokoban and motion-planning puzzles | PSPACE-complete (Culberson 1999; Hearn-Demaine) |
| **Exponential-time and beyond** | |
| Generalised chess, checkers and Go with Japanese ko rule | EXPTIME-complete (Fraenkel-Lichtenstein 1981 for chess; Robson 1983 for Go and 1984 for checkers) |
| Succinct circuit value, Boolean formulas over succinct graphs | EXPTIME-complete (succinct versions of P-complete problems); succinct versions of NP-complete problems are NEXP-complete (Papadimitriou-Yannakakis) |
| 2^n by 2^n tiling | NEXP-complete (n by n square tiling with given first row is NP-complete) |
| Presburger arithmetic | complete for the alternating class with doubly exponential time and linear alternations (Berman 1980) |
| Regular expressions with squaring or intersection | EXPSPACE-complete for equivalence with squaring |
| Reachability in Petri nets | decidable, EXPSPACE-hard, Ackermann-complete (see PCP part) |
| **Counting complexity** | |
| Permanent of 0-1 matrices | #P-complete (Valiant 1979) although the determinant is in NC2 (GapL); counting perfect matchings is #P-complete |
| #SAT and counting satisfying assignments | #P-complete under parsimonious reductions; #2-SAT is #P-complete although 2-SAT decision is in P |

Cook-Levin Theorem and Tableau Reduction:

Cook-Levin Theorem: SAT is NP-complete (Cook 1971; Levin 1973); the proof builds, for a nondeterministic machine M with time bound p(n), a CNF formula over variables x(i, j, s) (cell i, time j, symbol s) and state/head variables that is satisfiable iff M accepts
Tableau Size: the computation tableau has p(n) rows and p(n) columns of cells, giving O(p(n)**2) variables and O(p(n)**2) clauses of constant length (each clause involves a 2x3 window of cells); with an oblivious two-tape machine the formula size is O(p(n) log p(n)) (Pippenger-Fischer)
Cook-Levin Clause Families: starting-configuration clauses (cells of row 0 hold the input and the start state), consistency clauses (exactly one symbol per cell), transition-window clauses (every 2x3 window obeys delta) and acceptance clauses (some cell in the last row carries the accepting state)
3-SAT Reduction Step: a clause (l1 or ... or lk) is replaced by (l1 or l2 or y1), (not y1 or l3 or y2), ..., giving k - 2 clauses and k - 3 new variables, preserving satisfiability (Karp 1972)
Levin Universal Search: there is an algorithm that for every NP search problem finds a witness in time at most c_p 2**(l(p)) t_p(n) where p is a fastest known witness-checker of length l(p); optimal up to a multiplicative constant independent of the instance
Time-Bounded Halting is NP-Complete: given (M, x, 1**t) decide whether nondeterministic M accepts x within t steps; NP-complete and the generic complete problem that underlies Cook-Levin
Complexity of Succinct Representations: succinct representation of an input (circuit or Boolean formula defining the adjacency matrix) raises the complexity of a problem by one exponential step (Papadimitriou-Yannakakis 1986)

Interactive Proofs, PCP and Quantum Classes:

IP Equals PSPACE: Shamir 1992 proved IP = PSPACE using arithmetisation of QBF (sum-check protocol of Lund-Fortnow-Karloff-Nisan); a verifier with randomness checks a PSPACE statement via low-degree polynomial identities over a finite field
PCP Theorem: every language in NP has a probabilistically checkable proof that a verifier checks with O(log n) random bits and a constant number of queries; consequently approximating MAX-3SAT within some constant factor is NP-hard (Arora-Safra; Arora-Lund-Motwani-Sudan-Szegedy)
Hastad Three-Bit PCP: for every eps > 0 it is NP-hard to distinguish satisfiable MAX-E3-SAT from at most 7/8 + eps satisfiable, which is optimal because a random assignment satisfies 7/8 of the clauses
Dinur Gap Amplification: an elementary proof of the PCP theorem by repeatedly amplifying the gap of constraint-satisfaction instances through expander walks (Dinur 2007)
Unique Games Conjecture: the conjecture (Khot 2002) that unique-label-cover has no efficient gap-distinguishing algorithm implies optimal inapproximability results for vertex cover (2 - eps), MAX-CUT (0.878...) and others; it is open
Arthur-Merlin Games: AM and MA are public-coin classes; AM is contained in Pi_2^p, graph non-isomorphism is in AM (Goldreich-Micali-Wigderson), and if graph isomorphism were NP-complete then PH would collapse to its second level (Boppana-Hastad-Zachos)
Quantum Complexity: BQP contains factoring and discrete logarithm (Shor 1994) and is contained in PP and in PSPACE; the relation of BQP to NP is open; Grover search needs Theta(sqrt(N)) quantum queries versus Theta(N) classical
Space Bounded Randomised: RL is contained in NL and BPL in DSPACE(log**(3/2) n) (Saks-Zhou 1999; Nisan 1992 gave log**2 n); RL = L is open while undirected connectivity is in L (Reingold 2005)
Parallel Complexity: NC is the class of problems solvable in polylog time on polynomially many processors; NC1 in L in NL in NC2; P-complete problems are not believed to be in NC; matrix multiplication and determinant are in NC2


==================== KOLMOGOROV COMPLEXITY AND ALGORITHMIC INFORMATION ====================

Plain and Prefix Complexity:

Plain Kolmogorov Complexity: C_U(x) = min {\|p\| : U(p) = x} for a universal machine U, the length of a shortest program producing the string x (Kolmogorov 1965, Solomonoff 1964, Chaitin 1966)
Invariance Theorem: for universal machines U and V there is a constant c_(UV) with \|C_U(x) - C_V(x)\| <= c_(UV) for all x; the constant is the length of an interpreter for one machine on the other, so C(x) is defined up to O(1)
Trivial Upper Bound: C(x) <= \|x\| + c for all x (the print-literally program) and C(0**n) <= log2 n + 2 log2 log2 n + c (a program describing n)
Counting Argument: there are 2**k - 1 binary programs of length < k, so at most 2**(n-c) - 1 of the 2**n strings of length n have C(x) < n - c, i.e. a fraction below 2**(-c); incompressible strings with C(x) >= n exist for every n (machine-checked fractions for n = 10, 20)
Incompressibility Heuristic Check: zlib compresses (01)**2048 (4096 bytes) to 27 bytes but 4096 pseudo-random bytes to 4107 bytes, consistent with an upper bound on C for regular data and no compression of random data
C Is Not Computable: no algorithm computes C(x) (Berry-paradox argument: otherwise "the first string with complexity above n" would have a program of length O(log n)); C is upper semicomputable (approximable from above by dovetailing) and has no unbounded computable lower bound
Non-Computability Proof: if C were computable, the program "output the first string x with C(x) >= 2 L" has length O(log L), contradicting the definition once 2 L exceeds that length
Subadditivity: C(x y) <= C(x) + C(y) + 2 log2 C(x) + O(1) for plain complexity (self-delimiting pair coding), and C(x, y) <= C(x) + C(y) + O(log) in general
Conditional Complexity: C(x \| y) is the shortest program producing x from y as input; C(x \| y) <= C(x) + c; C(x \| x) = O(1); and C(x) <= C(y) + C(x \| y) + O(log)
Prefix Kolmogorov Complexity: K(x) = min {\|p\| : U(p) = x} for a prefix-free universal machine U (Levin, Gacs, Chaitin 1974); programs form a prefix-free set so Kraft's inequality gives sum_x 2**(-K(x)) <= 1
Prefix Complexity Bounds: K(x) <= \|x\| + K(\|x\|) + O(1) <= \|x\| + 2 log2 \|x\| + O(1); C(x) <= K(x) <= C(x) + 2 log2 C(x) + O(1)
Kraft Inequality Check: for the Elias gamma prefix code with length 2 floor(log2 n) + 1, sum_(n=1..2**16-1) 2**(-length) = 0.999985 < 1 (machine-computed), as required for a prefix-free code
Levin Coding Theorem: K(x) = -log2 m(x) + O(1) where m is the universal discrete semimeasure (algorithmic probability) m(x) = sum over programs p with U(p) = x of 2**(-\|p\|); Solomonoff universal prediction uses m
Symmetry of Information: K(x, y) = K(x) + K(y \| x*) + O(1) where x* is a shortest program for x (Gacs, Levin); for plain complexity the equality holds up to O(log(\|x\| + \|y\|))
Chain Rule and Mutual Information: I(x : y) = K(x) - K(x \| y*) = K(y) - K(y \| x*) + O(1); algorithmic mutual information is symmetric up to constants and bounded by min(K(x), K(y))

Randomness, Incompressibility and Uncomputability:

Chaitin Constant Omega: Omega_U = sum over halting programs p of 2**(-\|p\|) is a real in (0, 1) that is left-computably-enumerable, Martin-Lof random and not computable; its first n bits decide the halting problem for all programs of length up to n
Martin-Lof Randomness: an infinite binary sequence is random iff it avoids every effective null set (Martin-Lof 1966); equivalent to K(x_1..x_n) >= n - O(1) for all n (Levin-Schnorr theorem) and to unpredictability by lower semicomputable martingales
Plain Complexity Fails Randomness: no infinite sequence satisfies C(x_1..x_n) >= n - O(1) for all n (Martin-Lof 1971), which is why prefix complexity K is used in the Levin-Schnorr characterisation
Chaitin Incompleteness Theorem: for every consistent sound formal system T there is a constant L_T such that T cannot prove C(x) > L_T for any specific x, although almost all strings have such complexity; the Godel first incompleteness theorem has this algorithmic form
Kolmogorov Structure Function: h_x(k) = min {log \|S\| : x in S, K(S) <= k} describes the model-versus-noise split of a string; a string is typical in a set S if K(x \| S) is about log \|S\|
Sophistication and Logical Depth: Bennett's logical depth is the minimal running time of a near-shortest program; sophistication measures the model part of the structure function; both separate randomness from organised complexity
Time-Bounded Complexity: C**t(x) restricts programs to running time t; Levin Kt(x) = min over programs p of (\|p\| + log t) is computable and underlies universal search
Normalised Information Distance: NID(x, y) = (max(K(x \| y*), K(y \| x*))) / max(K(x), K(y)) is a universal metric up to additive terms but uncomputable (Li-Vitanyi); normalised compression distance NCD(x, y) = (Z(xy) - min(Z(x), Z(y))) / max(Z(x), Z(y)) approximates it with a real compressor Z
Applications of Incompressibility Method: the incompressibility method proves lower bounds such as Omega(n**2) time for palindromes on one-tape Turing machines, average-case bounds for sorting, and the pumping-lemma-type statements for languages
Kolmogorov Complexity of Languages: a language is regular iff for some constant c, C(chi_n \| n) <= c for all n, where chi_n is the characteristic sequence of L on the first n words in lexicographic order (Li-Vitanyi)
Solomonoff Induction: predicting the next symbol of a sequence by the universal mixture M(x) = sum over semimeasures mu with weights 2**(-K(mu)) converges for every computable sequence with total expected squared error bounded by K(mu) ln 2 / 2
Minimum Description Length: choosing a model minimising model code length plus data code length given the model approximates K and underlies MDL model selection; two-part code length K(model) + K(data \| model)
Coding Theorems and Entropy: for a computable ergodic source the per-symbol expected Kolmogorov complexity converges to the Shannon entropy rate; K(x_1..x_n) / n tends to the entropy almost surely (Brudno 1983 for ergodic sources)


==================== CELLULAR AUTOMATA ====================

Definitions, Numbering and Rule Counts:

Cellular Automaton Definition: a cellular automaton is (S, Z**d, N, f) with finite state set S, lattice Z**d, finite neighbourhood N and local rule f: S**N -> S; the global map F applies f at every cell simultaneously to a configuration in S**(Z**d)
Configuration Space Topology: S**(Z**d) with the product (Cantor) topology is compact and metrisable (metric 2**(-n) for first disagreement at distance n); the shift sigma_v acts by translation and F commutes with all shifts
Curtis-Hedlund-Lyndon Theorem: a map F: S**Z -> S**Z is the global map of a one-dimensional cellular automaton iff F is continuous in the Cantor topology and commutes with the shift (Hedlund 1969, from work of Curtis, Hedlund and Lyndon); the same holds on Z**d and on any discrete group lattice
Rule Counts: a one-dimensional rule with k states and neighbourhood size n = 2 r + 1 has k**(k**n) rules: 256 for k = 2, r = 1; 2**32 = 4,294,967,296 for k = 2, r = 2; 3**27 = 7,625,597,484,987 for k = 3, r = 1; 2**128 for k = 2, r = 3; totalistic k = 3, r = 1 rules number 3**7 = 2187
Wolfram Code: for elementary rules the code is sum over (a, b, c) of f(a, b, c) 2**(4a + 2b + c), i.e. the output bits for neighbourhoods 111, 110, ..., 000 read as a binary number; rule 30 = 00011110, rule 90 = 01011010, rule 110 = 01101110
Elementary Cellular Automaton: k = 2 states, radius r = 1 on Z, rules 0..255; the global map on a ring of N cells is a map from {0,1}**N to itself
Rule Equivalence Under Symmetry: reflection (swap left and right) and complement (swap 0 and 1) generate a group of order at most 4 acting on the 256 rules with exactly 88 orbits (machine-counted); Rule 30 has mirror 86, complement 135, mirror-complement 149; Rule 110 has mirror 124, complement 137, mirror-complement 193
Legal Rules: a rule is legal in Wolfram's sense if f(000) = 0 and f is mirror-symmetric (f(001) = f(100), f(011) = f(110)); there are exactly 32 legal elementary rules (machine-counted)
Totalistic and Outer-Totalistic Rules: a totalistic rule depends only on the sum of the neighbourhood states; outer-totalistic rules depend on the cell state and the sum of the others (Life is outer totalistic B3/S23)
Boundary Conditions: periodic (ring of N cells), null (fixed zero boundary) and reflecting boundaries give different finite-length maps; a configuration on a ring is a cyclic word and evolution uses indices modulo N
Neighbourhoods: von Neumann (4 neighbours in Z**2), Moore (8 neighbours), radius-r hexagonal; the Margolus neighbourhood updates 2x2 blocks with alternating offset and makes reversible dynamics easy

Elementary Rules Computed Exactly:

Rule 30 Formula: new cell = p xor (q or r) for left, centre, right cells (p, q, r); Rule 30 is a class III (chaotic) rule introduced by Wolfram in 1983 (machine-checked against the table)
Rule 30 Centre Column: from a single 1 the centre column reads 1,1,0,1,1,1,0,0,1,1,0,0,0,1,0,1,1,0,0,1,0,0,1,1,1,0,1,0,1,1,1,0,0,1,1,1,0,1,0,1,0 (first 41 steps computed); it was used as a pseudo-random source; whether the centre column is never periodic and whether it has equal density of 1s are open problems
Rule 30 Ones per Row: from a single 1 the number of 1s in rows 0..15 is 1, 3, 3, 6, 4, 9, 5, 12, 7, 12, 11, 14, 12, 19, 13, 22 (machine-computed on an infinite line)
Rule 90 Formula: new cell = p xor r (left xor right); additive over GF(2) (F(x xor y) = F(x) xor F(y), machine-checked on 200 random rings); from a single 1 it produces the Sierpinski triangle (Pascal's triangle modulo 2)
Rule 90 Row Counts: the number of 1s in row n from a single seed is 2**popcount(n), the number of odd entries C(n, k) of row n of Pascal's triangle (Lucas theorem); machine-checked for n = 0..64
Rule 150 Formula: new cell = p xor q xor r; additive over GF(2) (machine-checked) and, like Rule 90, a linear cellular automaton described by a polynomial x**-1 + 1 + x acting on configurations
Rule 90 Ring Image Sizes: on a ring of N cells the image of Rule 90 has 2**(N-1) elements for N odd and 2**(N-2) for N even (machine-computed for N = 3..12: 4, 4, 16, 16, 64, 64, 256, 256, 1024, 1024)
Rule 110 Formula: new cell = (q or r) and not (p and q and r); mirror 124, complement 137, mirror-complement 193; class IV (complex) rule on the boundary between order and chaos
Rule 110 Ether: the background pattern 00010011011111 (14 cells) is a spatial period-14 temporal period-7 pattern that returns exactly to itself after 7 steps with no shift (machine-checked); gliders and spaceships live on this ether
Rule 110 Ones per Row: from a single 1 the number of 1s in rows 0..15 is 1, 2, 3, 3, 5, 3, 5, 6, 8, 5, 6, 8, 8, 8, 11, 11 (machine-computed on an infinite line)
Rule 110 Universality: Rule 110 is Turing complete (Cook, published 2004, conjectured by Wolfram 1985) by simulating cyclic tag systems on the ether background; Neary and Woods (2006) gave a construction with polynomial time overhead, so predicting Rule 110 is P-complete
Rule 184 Traffic: new cell = (p and not q) or (q and r); particles (1s) move right when the next cell is empty; the number of 1s is conserved (machine-checked) and the model reproduces traffic flow with a jam phase transition at density 1/2
Rules 15, 51, 85, 170, 204, 240: not p, not q, not r, r (left shift), q (identity) and p (right shift); these six are exactly the elementary rules with no Garden of Eden on every ring N = 3..12 (machine-computed)
Rule 30 Ring Image Sizes: the number of distinct images of Rule 30 on rings of N = 3..12 cells is 5, 11, 26, 52, 106, 223, 455, 923, 1882, 3816, so 3, 5, 6, 12, 22, 33, 57, 101, 166, 280 configurations are Gardens of Eden (machine-computed)
Rule 110 Ring Image Sizes: images of Rule 110 on rings of N = 3..12 cells: 5, 10, 22, 41, 79, 154, 302, 582, 1113, 2125, with 3, 6, 10, 23, 49, 102, 210, 442, 935, 1971 Gardens of Eden (machine-computed)
Rule 184 Ring Image Sizes: images of Rule 184 on rings of N = 3..12 cells: 8, 12, 22, 40, 72, 132, 242, 444, 816, 1500 (machine-computed)

Garden of Eden, Reversibility and Surjectivity:

Garden of Eden Definition: a configuration with no preimage under the global map F is a Garden of Eden (orphan); a finite pattern with no preimage pattern is an orphan pattern; F is surjective iff no Garden of Eden exists
Moore-Myhill Garden of Eden Theorem: a cellular automaton on Z**d (indeed on any amenable group) is surjective iff it is pre-injective (two configurations that differ in finitely many cells never have the same image) (Moore 1962, Myhill 1963; amenable groups: Ceccherini-Silberstein, Machi, Scarabotti 1999)
Non-Amenable Failure: on the free group of rank 2 there are surjective cellular automata that are not pre-injective, so the Garden of Eden theorem fails beyond amenable groups
Injective Implies Surjective: every injective cellular automaton on a full shift is surjective, bijective, reversible (its inverse is again a cellular automaton, Hedlund 1969) and has an inverse of radius at most (n - 1) r for n states (Czeizler-Kari)
Hedlund Balance Criterion: a one-dimensional cellular automaton with k states and radius r is surjective iff every word of length m has exactly k**(2r) preimages of length m + 2 r for every m (balancedness); the check stops at a finite bound by the de Bruijn graph argument
Surjective Elementary Rules: exactly 30 of the 256 elementary rules are surjective on Z: 15, 30, 45, 51, 60, 75, 85, 86, 89, 90, 101, 102, 105, 106, 120, 135, 149, 150, 153, 154, 165, 166, 169, 170, 180, 195, 204, 210, 225, 240 (machine-computed by universality of the pair-state NFA; Rule 30 and Rule 90 included, Rule 110 excluded)
Reversible Elementary Rules: only the six trivial rules 15, 51, 85 (complements and complement-shifts) and 170, 204, 240 (shift left, identity, shift right) are reversible; machine evidence: they are the only rules with no Garden of Eden on every ring N = 3..12
Surjective on Z but Not on Rings: Rules such as 30 and 90 are surjective on Z yet have Gardens of Eden on finite rings (Rule 30: 3, 5, 6, 12, 22 for N = 3..7); surjectivity on Z does not transfer to periodic configurations
Amoroso-Patt Decision Procedure: injectivity and surjectivity of one-dimensional cellular automata are decidable (Amoroso-Patt 1972) via the de Bruijn graph and its pair graph, in time polynomial in the size of the de Bruijn graph (Sutner 1991)
Kari Undecidability: injectivity and surjectivity are undecidable for cellular automata in dimension d >= 2 (Kari 1990, 1994), by reduction from tiling problems (Wang tiles); reversibility of two-dimensional automata is undecidable
Nilpotency Undecidable: whether all configurations of a one-dimensional cellular automaton converge to a single fixed configuration is undecidable (Kari 1992); equivalent statements about limit sets are undecidable for d = 1
Sutner Predecessor Problem: deciding whether a finite pattern has a predecessor under a given cellular automaton rule is NP-complete in general (e.g. for Life on a finite grid); orphan search in Life uses SAT solvers and backtracking
Life Gardens of Eden: Gardens of Eden exist in Conway's Game of Life (Moore-Myhill; first explicit orphan found by Roger Banks in 1971); the smallest known orphan by bounding area has 57 live cells in an 8x12 rectangle (Eker 2016), and narrowest known Gardens of Eden are 6 cells wide (Hardouin-Duparc)
Reversible Cellular Automata Constructions: Toffoli (1977) embeds any d-dimensional cellular automaton in a (d + 1)-dimensional reversible one; Margolus block rules and second-order (Fredkin) rules give reversible dynamics; reversible CA are universal (Morita, Toffoli)

Dynamics, Classification and Universality:

Wolfram Classes: class I evolves to a homogeneous configuration, class II to simple periodic structures, class III to chaos (aperiodic), class IV to complex localised structures with long transients (Wolfram 1984); the classification is phenomenological
Undecidable Classification: determining the Wolfram class (equivalently nilpotency or periodicity-like behaviour) of a cellular automaton is undecidable (Culik-Yu 1988; Kari 1992), so no algorithm sorts rules into classes
Kurka Topological Classes: by sensitivity and equicontinuity points: equicontinuous (all points), with equicontinuity points but not equicontinuous, sensitive but not expansive, and expansive (Kurka 1997); expansive cellular automata exist only in dimension one (Shereshevsky 1993)
Langton Lambda Parameter: lambda is the fraction of neighbourhoods mapped to a non-quiescent state; Langton (1990) observed complex behaviour near a critical lambda ("edge of chaos"), a heuristic contested as a general law
Computation Universality in Life: Conway's Game of Life (B3/S23) is Turing complete (Berlekamp-Conway-Guy 1982, Rendell 2002 universal Turing machine); consequently its halting, reachability and pattern-stability problems are undecidable
Life Facts Checked: a glider returns to itself shifted by (1, 1) after 4 generations (machine-checked), a blinker has period 2, and the R-pentomino stabilises after 1103 generations at 116 cells (machine-computed: population 116 from generation 1103 through 1110)
Von Neumann Constructor: von Neumann (1950s) built a 29-state two-dimensional cellular automaton with a universal constructor and self-reproduction; Codd (1968) gave an 8-state version and Langton (1984) 8-state self-replicating loops; Wireworld simulates digital circuits
Density Classification Problem: no one-dimensional cellular automaton of any radius classifies initial configurations by majority density to a uniform fixed point (Land-Belew 1995); stochastic and non-uniform solutions exist
Firing Squad Synchronisation: the minimal synchronisation time for a line of n identical finite automata is 2 n - 2 steps (Goto 1962; Waksman 1966, Balzer 1967 with 16- and 8-state solutions); the 3n-time solution is by Minsky-McCarthy
Hashlife and Fast Simulation: Gosper's Hashlife memoises quadtree blocks to advance a pattern by 2**k generations at cost sublinear in 2**k for regular patterns; bit-parallel simulation updates 64 cells per word operation
Topological Entropy: the topological entropy of a one-dimensional cellular automaton is not computable, and computing it exactly is undecidable (Hurd-Kari-Culik 1992)
Sandpile and Lattice-Gas Models: the abelian sandpile (Bak-Tang-Wiesenfeld, Dhar) and lattice-gas automata (HPP 1973; FHP hexagonal lattice 1986, recovering Navier-Stokes hydrodynamics in the continuum limit) are cellular-automaton models of physics
Cycle Structure of Additive Rules on Rings: for the ring of N cells the global map is a functional graph on {0,1}**N; for additive rules (90, 150) cycle lengths are governed by the multiplicative order of x in a polynomial quotient ring over GF(2)


==================== LAMBDA CALCULUS AND COMBINATORY LOGIC ====================

Untyped Lambda Calculus Basics:

Lambda Term Syntax: terms are variables x, abstractions (lambda x. M) and applications (M N); application associates to the left and the body of an abstraction extends as far right as possible; FV(M) is the set of free variables and closed terms (combinators) have none
Alpha Conversion and Substitution: terms differing only in names of bound variables are identified; M[x := N] is capture-avoiding substitution, renaming bound variables when needed; de Bruijn indices give a name-free representation (lambda. lambda. 1 is the K combinator written with indices)
Beta and Eta Rules: (lambda x. M) N reduces to M[x := N] (beta); lambda x. M x reduces to M when x is not free in M (eta, extensionality); beta-equality is the congruence generated by beta reduction
Church-Rosser Theorem: beta reduction is confluent: if M reduces to N1 and to N2 then there is a term P to which both reduce (Church-Rosser 1936); hence normal forms are unique up to alpha and equality is consistent
Standardisation and Normal Order: if a term has a beta-normal form then leftmost-outermost (normal order) reduction finds it (Curry-Feys standardisation theorem); applicative order may diverge on terms that have normal forms
Normal Forms: a term is in normal form if it has no beta-redex; head normal form lambda x1..xn. y M1..Mk; weak head normal form is an abstraction or a variable-headed application; a term is solvable iff it has a head normal form (Wadsworth)
Divergent Term Omega: Omega = (lambda x. x x)(lambda x. x x) reduces only to itself and has no normal form; K I Omega reduces to I in one normal-order step (machine-checked in SKI form) but diverges under applicative order
Strong Versus Weak Normalisation: strongly normalising terms have no infinite reduction; (lambda x. y) Omega has a normal form y but is not strongly normalising; typed systems (see Simply Typed Lambda Calculus in logic-and-proof) enforce strong normalisation
Reduction Strategies: call-by-name, call-by-value, call-by-need (lazy with sharing), normal order and applicative order differ in termination and cost; call-by-value does not reach all normal forms but matches strict languages
Church Numerals: n = lambda f x. f**n x; succ = lambda n f x. f (n f x); plus = lambda m n f x. m f (n f x); times = lambda m n f. m (n f); exp = lambda m n. n m (m**n); pred (Kleene) uses pairs; machine-checked 3 + 4 = 7, 3 * 4 = 12, 3**4 = 81, pred 5 = 4
Church Booleans and Pairs: true = lambda a b. a, false = lambda a b. b, if = lambda p a b. p a b; pair = lambda a b f. f a b with fst = lambda p. p true and snd = lambda p. p false; lists by Church (cons h t = lambda c n. c h (t c n)) or Scott encoding
Fixed Point Theorem: for every term F there is X with F X =_beta X; Curry Y = lambda f. (lambda x. f (x x)) (lambda x. f (x x)) satisfies Y f =_beta f (Y f); Turing Theta = (lambda x y. y (x x y)) (lambda x y. y (x x y)) satisfies Theta f reduces to f (Theta f)
Strict Fixed Point Z: Z = lambda f. (lambda x. f (lambda v. x x v)) (lambda x. f (lambda v. x x v)) works under call-by-value; machine-checked by computing factorial 10 = 3,628,800 with it in Python closures
Lambda Definability: a numeric function is lambda-definable (on Church numerals) iff it is partial recursive (Kleene 1936; Church-Turing); equivalently Turing computable
Undecidability of Beta-Equality: it is undecidable whether two lambda terms are beta-convertible, and whether a term has a normal form (Church 1936, the first undecidability result for a natural problem); Scott theorem: no nontrivial set of terms closed under beta-equality is decidable
Bohm Theorem: two distinct beta-eta-normal forms are separable: there is a context sending one to true and the other to false (Bohm 1968), so adding an equation between them makes the theory inconsistent
Bohm Trees and Solvability: the Bohm tree of a term is its infinite normal form with unsolvable subterms replaced by bottom; Bohm-tree equality gives a consistent sensible theory B (Barendregt)
Barendregt Variable Convention: bound variables are assumed distinct from free variables in a given context so that substitution never captures; used in all standard proofs
Lambda Calculus Models: Scott's D_infinity (1969) gives a model of untyped lambda calculus as a reflexive domain (D isomorphic to D -> D); graph models and filter models give models of the lambda theory
Cost of Reduction: the number of leftmost-outermost beta steps is a reasonable cost measure: a Turing machine simulates it with polynomial overhead and conversely (Accattoli-Dal Lago 2014), despite possible exponential growth of intermediate term size without sharing
Size Explosion: a single beta step can duplicate an arbitrarily large argument, so term size can grow exponentially in the number of steps (Church-numeral exponentiation m**n normalises to a numeral of size about m**n); sharing graphs (Lamping, Levy optimal reduction) avoid duplicated work
Binary Lambda Calculus: Tromp's binary lambda calculus encodes terms in bits with de Bruijn indices; its shortest universal self-interpreter has 210 bits and defines a program-size measure of Kolmogorov type
Simple Typing Pointers: simply typed lambda calculus, System F, Curry-Howard and strong normalisation theorems are in the type-theory part of logic-and-proof; here only untyped facts are listed
Typed Equality Cost: deciding beta-eta equality of simply typed lambda terms is not elementary recursive (Statman 1979)

Combinatory Logic and Bracket Abstraction:

SKI Combinators: S x y z = x z (y z), K x y = x, I x = x; I = S K K (machine-checked: S K K x reduces to x in 2 steps); the terms are applicative combinations with no variables or binding
Combinatory Completeness: every lambda term has a combinator equivalent over S and K by bracket abstraction [x] x = I, [x] M = K M when x is not free in M, [x] (M N) = S ([x] M) ([x] N) (Schonfinkel 1924, Curry 1930)
Bracket Abstraction Size: the naive translation can produce a term of size quadratic in the lambda term; optimising rules (Turner's B, C, S' combinators, eta rules) cut it to linear in practice and give strictly smaller output
Standard Combinator Names: B = S (K S) K (B x y z = x (y z)), C = S (S (K S) (S (K K) S)) (K K) (C x y z = x z y), W = S S (K I) (W x y = x y y), M = S I I (M x = x x); all four identities machine-checked by reduction in the SKI reducer
Weak Reduction and Equality: weak combinatory reduction (S, K rules only) is confluent but not extensional: S K and K I act the same on all arguments after eta but are different normal forms; adding extensionality axioms gives lambda-beta-eta-equivalence
Divergence in SKI: M M = S I I (S I I) has no normal form (machine-checked: no normal form within 500 normal-order steps); Y = S (K (S I I)) (S (S (K S) K) (K (S I I))) satisfies: Y f reduces (machine-checked, 9 normal-order steps) to a term headed by f applied to a term equal to Y f
Single-Combinator Bases: the iota combinator iota = lambda x. x S K generates all combinators (Barker); I = iota iota, K = iota (iota (iota iota)), S = iota (iota (iota (iota iota))); Iota and Jot are minimal Turing-complete languages
Church-Rosser for Combinators: weak reduction in combinatory logic is confluent (Church-Rosser theorem for CL), so every combinator has at most one normal form and consistency follows
Linear and Affine Combinators: combinators that use each argument exactly once (B, C, I) form a linear fragment; K discards and W duplicates arguments; the BCKW basis corresponds to lambda terms with different structural restrictions
Combinator Reduction Machines: Turner's SK reduction machine and graph reduction (Wadsworth, Peyton Jones) evaluate lazily with sharing; supercombinators and lambda lifting convert programs to combinator form for compilers
Relationship to Turing Machines: lambda terms and combinators simulate Turing machines with polynomially many beta steps, and Turing machines simulate leftmost-outermost reduction with polynomial overhead (Accattoli-Dal Lago)
Combinator Counting: the number of applicative SK terms with n leaves is C(n-1) 2**n (Catalan number of binary trees times two atom choices per leaf)
Rewriting System Links: confluence, termination and critical pairs for term rewriting generalise the lambda-calculus Church-Rosser theorem; Newman lemma: terminating and locally confluent implies confluent (see Church-Rosser and Confluence in logic-and-proof)


==================== OMEGA-AUTOMATA, TREE AUTOMATA AND MONADIC SECOND-ORDER LOGIC ====================

Omega-Regular Languages and Buchi Automata:

Buchi Automaton: a nondeterministic automaton (Q, Sigma, delta, I, F) on infinite words that accepts w in Sigma**omega iff some run visits F infinitely often (Buchi 1962); deterministic Buchi automata (DBA) are strictly weaker than nondeterministic ones (NBA)
Omega-Regular Language: a subset of Sigma**omega of the form U1 V1**omega union ... union Un Vn**omega with U_i, V_i regular and epsilon not in V_i; equal to the class accepted by NBA, Muller, Rabin, Streett and parity automata and to MSO(S1S) definable languages
Ultimately Periodic Words: every nonempty omega-regular language contains an ultimately periodic word u v**omega, and two omega-regular languages are equal iff they contain the same ultimately periodic words (Buchi); acceptance of u v**omega by an NBA is decidable in polynomial time (lasso check)
Lasso Acceptance Check: u v**omega is accepted iff from the states reached after u there is a reachable cycle through an accepting state in the product of the automaton with the loop of v; machine-checked: "infinitely many a" (2-state DBA) accepts (bb)(ab)**omega and rejects aaa b**omega
Finitely Many a Is Not DBA-Recognisable: the language of words with finitely many a is omega-regular (a 2-state NBA that guesses the last a) but no deterministic Buchi automaton recognises it (Landweber); a language is DBA-recognisable iff it is the limit language of a regular language
Buchi Closure Properties: omega-regular languages are closed under union (sum of automata), intersection (product with a 2-copy counter, at most 2 m n states), complement (Buchi 1962), projection and inverse homomorphism
Buchi Intersection Construction: states (p, q, i) with i in {1, 2} switching when the first component sees F1 (i = 1) or the second sees F2 (i = 2); accept when i flips infinitely often; accepting states F1 x Q2 x {1}; size 2 m n
Buchi Complementation Bounds: complement of an n-state NBA needs up to (0.76 n)**n states (Yan 2006 lower bound; Schewe 2009 matching upper bound), improved from Safra's 2**O(n log n) and Michel's n! lower bound; no 2**O(n) construction exists
Generalised Buchi Automata: acceptance by k sets F_1, ..., F_k each visited infinitely often; degeneralisation to an ordinary Buchi automaton multiplies the state count by k (a counter pointing at the next set)
Emptiness of Buchi Automata: nonemptiness holds iff some accepting state is reachable from the initial states and lies on a cycle (nontrivial strongly connected component); decidable in linear time (nested depth-first search, Tarjan SCC) and NL-complete
Buchi Decision Problems: universality, inclusion and equivalence of NBA are PSPACE-complete (Sistla-Vardi-Wolper 1985); for DBA universality is NL-complete and inclusion polynomial
Muller Automata: acceptance by a family F of subsets of Q: a run is accepting iff the set of states visited infinitely often is in F; deterministic Muller automata recognise exactly the omega-regular languages (McNaughton 1966)
Rabin and Streett Acceptance: Rabin condition has pairs (E_i, F_i) accepting runs with some i visiting E_i finitely often and F_i infinitely often; Streett is the dual (for all i, F_i infinitely often implies E_i infinitely often); deterministic Rabin and Streett automata recognise all omega-regular languages
Parity Acceptance: priorities p: Q -> {0, ..., d}; a run accepts iff the minimum priority seen infinitely often is even; deterministic parity automata recognise all omega-regular languages and parity games are positionally determined
Safra Determinisation: an n-state NBA is converted to a deterministic Rabin automaton with 2**O(n log n) states and O(n) pairs (Safra 1988); Piterman 2006 gave deterministic parity automata with 2**O(n log n) states and 2 n priorities
Wagner Hierarchy and Borel Level: omega-regular languages are Borel (in the Delta_3 level of the Borel hierarchy); DBA languages are exactly the omega-regular G_delta (Pi_2 Borel) languages; Wagner's hierarchy refines the Boolean combinations of F_sigma
Safety and Liveness: a property is safety if every violation has a finite bad prefix (closed sets, recognised by Buchi automata with all states accepting) and liveness if every finite word extends to a satisfying infinite word (dense sets); every property is an intersection of a safety and a liveness property (Alpern-Schneider)
LTL and Star-Free Omega Languages: linear temporal logic LTL defines exactly the star-free (aperiodic) omega-regular languages (Kamp theorem; first-order logic FO[<] over omega-words, Thomas); LTL formulas translate to generalised Buchi automata with 2**O(\|phi\|) states (Vardi-Wolper 1986)
LTL Decision Complexity: LTL satisfiability and model checking are PSPACE-complete (Sistla-Clarke 1985); LTL with past operators has the same complexity (see temporal logics in logic-and-proof)
Omega-Regular Languages and S1S: monadic second-order logic over (N, <) defines exactly the omega-regular languages (Buchi 1962); S1S satisfiability is decidable but has non-elementary complexity
Omega-Power and Omega-Context-Free Languages: for a regular language V (epsilon not in V) the set V**omega is omega-regular; omega-context-free languages (pushdown Buchi automata) are strictly larger, emptiness is decidable in polynomial time and universality is undecidable
Alternating and Weak Buchi Automata: alternating Buchi automata translate to NBA with 3**n states (Miyano-Hayashi 1984) (weak automata cheaper); weak alternating automata have only trivial accepting cycles and are used for CTL and LTL model checking
Games on Graphs: parity, Rabin, Streett and Muller games on finite graphs are determined; parity and Rabin games have positional strategies for the player who wins (Emerson-Jutla 1991; Mostowski), while Streett and Muller games need finite memory
Parity Game Complexity: solving a parity game with n vertices and d priorities is in NP intersect coNP and UP intersect coUP (Jurdzinski 1998); quasipolynomial time n**O(log d) (Calude-Jain-Khoussainov-Li-Stephan 2017); whether it is in P is open
Reactive Synthesis: the Church synthesis problem for omega-regular specifications is solved by determinising the specification and solving a game (Buchi-Landweber 1969); for LTL it is 2EXPTIME-complete (Pnueli-Rosner 1989)

Tree Automata and Regular Tree Languages:

Ranked Tree and Tree Automaton: a ranked alphabet assigns an arity to each symbol; a bottom-up finite tree automaton has rules f(q1, ..., qn) -> q; a tree is accepted iff the root is evaluated to a final state; regular tree languages are the accepted classes
Bottom-Up versus Top-Down: nondeterministic bottom-up and nondeterministic top-down tree automata are equivalent; deterministic bottom-up tree automata (DFTA) are equivalent to nondeterministic ones by subset construction, whereas deterministic top-down automata are strictly weaker
Top-Down Determinism Failure: the finite tree language {f(a, b), f(b, a)} is regular but not recognised by any deterministic top-down tree automaton because the two children cannot be read independently
Tree Automata Determinisation Cost: determinising a bottom-up tree automaton with n states needs up to 2**n states, tight as for word automata
Closure of Regular Tree Languages: closed under union, intersection (product), complement (after determinisation and completion), projection (relabelling), cylindrification and inverse relabelling; the class is a Boolean algebra
Tree Automata Decision Problems: emptiness in linear time, membership in polynomial time for nondeterministic automata, and universality, inclusion and equivalence EXPTIME-complete for nondeterministic bottom-up automata (Comon et al., TATA); non-emptiness of the intersection of many automata is EXPTIME-complete (Seidl 1994)
Pumping Lemma for Trees: a regular tree language has a pumping constant such that every tree of height above it has a subtree-context decomposition that can be repeated; nonregularity of the set of complete binary trees is shown this way
Myhill-Nerode for Trees: the congruence on trees given by contexts has finite index iff the language is regular, and the minimal deterministic bottom-up automaton is unique (Brainerd 1968)
Thatcher-Wright and Doner Theorem: a set of finite trees is regular iff it is definable in weak monadic second-order logic over the tree (Thatcher-Wright 1968, Doner 1970); decidable with non-elementary complexity
Context-Free Yields: the yield (frontier) of a regular tree language is context-free and every context-free language is the yield of a regular tree language (derivation trees of a grammar); recognisable tree languages are exactly the sets of derivation trees of context-free grammars up to relabelling
Unranked Trees and Hedge Automata: XML documents are unranked ordered trees; hedge automata recognise regular unranked tree languages; DTD, XML Schema and RELAX NG correspond to subclasses (local, single-type and regular tree languages)
Tree-Walking Automata: walking automata on trees are strictly weaker than regular tree automata in the deterministic and nondeterministic cases (Bojanczyk-Colcombet 2006), unlike on words
Tree Transducers: top-down, bottom-up and macro tree transducers translate trees; inverse type checking of top-down transducers preserves regular tree languages and type checking is decidable
Tree Languages from Rewriting: for a ground term rewriting system the set of descendants of a regular tree language is regular (Brainerd 1969; Dauchet-Tison); used for reachability analysis
Alternating Tree Automata and Mu-Calculus: alternating tree automata with parity acceptance give the satisfiability of the modal mu-calculus (EXPTIME-complete, Emerson-Jutla 1988) and of CTL (EXPTIME-complete, Fischer-Ladner) and of CTL* (2EXPTIME-complete, Vardi-Stockmeyer)

Infinite Trees and Rabin Automata:

Rabin Tree Automata: automata on infinite labelled binary trees with Rabin acceptance on every branch; the class of Rabin-recognisable tree languages equals the class definable in monadic second-order logic over the infinite binary tree (S2S) (Rabin 1969)
Rabin Theorem: the monadic second-order theory of the infinite binary tree S2S is decidable (Rabin 1969), by complementing Rabin tree automata; the complexity is non-elementary and S2S interprets S1S, WS2S and the MSO theory of the countable linear orders
Complementation of Tree Automata: complementation of Rabin tree automata uses positional determinacy of parity games (Gurevich-Harrington 1982; Emerson-Jutla 1991); the construction is exponential in the number of states and pairs
MSO over Words and Trees Summary: MSO over finite words is regular (Buchi-Elgot-Trakhtenbrot), over omega-words omega-regular (Buchi), over finite trees regular tree languages (Thatcher-Wright, Doner), over infinite binary trees Rabin recognisable (Rabin); satisfiability is decidable in each case and non-elementary
Quantifier Alternation Normal Form: over words and over trees every MSO formula is equivalent to one with a single block of existential set quantifiers followed by a first-order formula (EMSO normal form), but the set-quantifier alternation hierarchy over graphs is strict
Index Hierarchy of Parity Automata: the Mostowski-Rabin index hierarchy of nondeterministic tree automata by priority range is strict (Niwinski 1986, Bradfield for the mu-calculus alternation hierarchy)
Mu-Calculus Alternation: the modal mu-calculus alternation hierarchy is strict (Bradfield 1998), and model checking the mu-calculus is in NP intersect coNP (reducible to parity games), quasipolynomial after 2017
Pushdown Trees and Prefix-Recognisable Graphs: the unfoldings of pushdown systems have decidable monadic second-order theory (Muller-Schupp 1985; Caucal) and reachability sets of pushdown systems are regular sets of configurations


==================== NAMED LANGUAGES, AUTOMATIC SEQUENCES AND COMBINATORICS ON WORDS ====================

Named Regular Languages and Minimal DFA Sizes:

| Language (complete minimal DFA state counts, machine-computed) | Number of states and conditions |
|---|---|
| **Pattern languages** | |
| Words containing the factor w, any alphabet | \|w\| + 1 states (KMP automaton states are prefix lengths; verified on 200 random binary w) |
| Words ending with w | \|w\| + 1 states (verified on 200 random binary w) |
| Words starting with w | \|w\| + 2 states including the dead state (verified on 100 random binary w) |
| Words of length exactly n | n + 2 states (n + 1 counting states plus the dead state), verified n = 1..6 |
| Words with at least k letters a | k + 1 states; with exactly k letters a: k + 2 states (verified k <= 6) |
| Words with an even number of a and an even number of b | 4 states (group Z2 x Z2) |
| Words with no two consecutive a | 3 states including the dead state |
| Words whose k-th symbol from the end is a | 2**k states (NFA with k + 1 states; Moore witness) |
| **Arithmetic languages** | |
| Binary numerals (MSB first) divisible by n | n = 1..30: 1, 2, 3, 3, 5, 4, 7, 4, 9, 6, 11, 5, 13, 8, 15, 5, 17, 10, 19, 7, 21, 12, 23, 6, 25, 14, 27, 9, 29, 16; equals m + v for n = 2**v m with m odd (machine-checked pattern for n <= 30) |
| Decimal numerals (MSB first) divisible by n | n = 1..20: 1, 2, 3, 3, 2, 4, 7, 5, 9, 2, 11, 7, 13, 8, 4, 9, 17, 10, 19, 3 |
| **Dictionary languages** | |
| Words containing a pattern from {ab, ba, aab} | trie has 7 prefix nodes, the Aho-Corasick DFA 7 states, minimal DFA 5 states (the trie-based automaton need not be minimal) |
| Words containing a pattern from {aa, bb, abab} | trie 8 nodes, Aho-Corasick DFA 8 states, minimal DFA 8 states |
| Aho-Corasick automaton bound | the pattern-matching DFA over a dictionary has at most 1 + (total pattern length) states and is built in O(total length x alphabet size) time |
| **Suffix structures** | |
| Suffix automaton of w, \|w\| = n >= 3 | at most 2 n - 1 states and 3 n - 4 transitions (minimal partial DFA of the suffixes; machine-checked states <= 2 n - 1 on 300 random binary words) |
| Suffix automaton extremes | a b**(n-1) has 2 n - 1 states for n = 3..8 (5, 7, 9, 11, 13, 15), attaining the bound, while a**n has n + 1 states |
| **Counts of languages** | |
| Minimal complete DFAs, unary alphabet, n = 1..6 states | 2, 4, 12, 30, 78, 180 non-isomorphic automata (machine-counted) |
| Minimal complete DFAs, ternary alphabet, n = 1..2 states | 2, 112 non-isomorphic automata (machine-counted); binary gives 2, 24, 1028 |

Automatic Sequences and Thue-Morse Facts:

Automatic Sequence: a sequence (a_n) is k-automatic if a_n is the output of a finite automaton with output reading the base-k digits of n (most significant first); equivalently the k-kernel {(a_(k**e n + r))_n} is finite (Cobham 1972)
Thue-Morse Sequence: t_n = (number of 1s in the binary expansion of n) mod 2: 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0, 1, 1, 0, ... (prefix 01101001100101101001011001101001 machine-computed); fixed point of 0 -> 01, 1 -> 10; 2-automatic with a 2-state automaton
Thue Overlap-Freeness: the Thue-Morse word contains no overlap x y x y x (x a letter), hence is cube-free (Thue 1906, 1912); verified for the first 512 symbols, while squares such as 11 occur
Thue-Morse Factor Complexity: the number of distinct factors of length n for n = 1..12 is 2, 4, 6, 10, 12, 16, 20, 22, 24, 28, 32, 36 (machine-computed on a prefix of 4096)
Fibonacci Word: fixed point of a -> ab, b -> a: abaababaabaababaababa...; Sturmian with factor complexity n + 1 (verified n = 1..12), density of b equal to 1/phi**2 = 0.381966 and slope given by the golden ratio
Sturmian Words: infinite words of factor complexity exactly n + 1 are exactly the aperiodic balanced words, with irrational slope (Morse-Hedlund 1940); any aperiodic word has complexity at least n + 1 and eventually periodic words have bounded complexity (Morse-Hedlund)
Rudin-Shapiro Sequence: r_n = (-1)**(number of blocks 11 in the binary expansion of n); 4-state 2-automatic; prefix 1, 1, 1, -1, 1, 1, -1, 1, 1, 1, 1, -1, -1, -1, 1, -1 and the partial sums satisfy abs(sum) <= sqrt(6 n) for n < 64 (machine-checked; true in general up to a constant)
Period-Doubling Sequence: the 2-adic valuation of n mod 2: 0, 1, 0, 0, 0, 1, 0, 1, 0, 1, 0, 0, 0, 1, 0, 0 (n = 1..16), fixed point of a -> ab, b -> aa
Cobham Theorem: a sequence that is both k-automatic and l-automatic with k and l multiplicatively independent is eventually periodic (Cobham 1969, 1972); automaticity depends on the base up to multiplicative dependence
Christol Theorem: a power series over a finite field F_q is algebraic over F_q(x) iff its coefficient sequence is q-automatic (Christol 1979); connects automata with algebraic functions
Automatic Sequences and Logic: the first-order theory of (N, +, V_k) with the base-k valuation predicate is decidable (Buchi-Bruyere); properties of automatic sequences (squarefree, palindromes, periodicity) are decided by automata (Walnut software)
Morphic Words and Hierarchy: a word obtained by a morphism fixed point followed by a coding is morphic; the k-automatic sequences are the k-uniform morphic words; the Thue-Morse, Fibonacci and period-doubling words are morphic
Automatic Real Numbers: the Thue-Morse constant sum t_n 2**(-n-1) = 0.4124540336... is transcendental (Mahler); every irrational real whose base-k expansion is automatic is transcendental (Adamczewski-Bugeaud 2007)

Combinatorics on Words: Counts and Constructions:

De Bruijn Sequence Count: the number of cyclic de Bruijn sequences B(k, n) over a k-letter alphabet with every word of length n exactly once is (k!)**(k**(n-1)) / k**n (BEST theorem on the de Bruijn graph); B(2, n) for n = 1..6 is 1, 1, 2, 16, 2048, 67,108,864 and B(3, 2) = 24, B(3, 3) = 373,248 (brute-force confirmation for k = 2, n <= 4)
Lyndon Words: the number of binary Lyndon words (aperiodic and strictly smaller than all rotations) of length n = 1..12 is 2, 1, 2, 3, 6, 9, 18, 30, 56, 99, 186, 335, equal to the Mobius sum (1/n) sum_(d divides n) mu(d) 2**(n/d) (machine-checked by brute force); ternary n = 1..6: 3, 3, 8, 18, 48, 116
Necklaces: the number of binary necklaces (rotation classes) of length n = 1..12 is 2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352 = (1/n) sum_(i=0..n-1) 2**gcd(i, n) (Burnside count)
Chen-Fox-Lyndon Factorisation: every word factors uniquely as a nonincreasing product of Lyndon words, computed in linear time by Duval's algorithm; concatenating Lyndon words in lexicographic order of length dividing n gives a de Bruijn sequence (Fredricksen-Maiorana)
Squares and Square-Free Words: there are infinite square-free words over 3 letters (Thue) and none over 2 letters (every binary word of length 4 or more contains a square); infinite overlap-free binary words exist (Thue-Morse)
Abelian Squares and Powers: abelian squares are avoidable over 4 letters but not over 3 (Keranen 1992); Dejean's conjecture on repetition thresholds RT(2) = 2, RT(3) = 7/4, RT(4) = 7/5 and RT(k) = k/(k-1) for k >= 5 is proved for all alphabet sizes
Entropy of Subshifts and Regular Languages: the growth rate of a regular language is the Perron eigenvalue of its automaton adjacency matrix; example: words avoiding aa have growth rate the golden ratio (F(n+2) counted exactly)
Parikh Vectors of Regular Languages: the Parikh image of a regular language is a semilinear set computed from the automaton by Parikh's theorem; the Parikh image of a CFL is likewise semilinear
Higman Lemma and Kruskal Theorem: the scattered-subword order on Sigma* is a well-quasi-order (Higman 1952); the homeomorphic embedding order on finite trees is a well-quasi-order (Kruskal 1960); both underlie termination of well-structured systems and the decidability of upward-closed set questions
Graph Minor Analogue: Robertson-Seymour theorem says finite graphs are well-quasi-ordered by the minor relation; the theorem is not provable in ATR0 (Friedman-Robertson-Seymour) while Higman lemma is provable in weak systems
Rational and Recognisable Subsets of Monoids: in a finitely generated monoid every recognisable set (finite syntactic image) is rational (McKnight); in a free monoid the two classes coincide (Kleene); in Sigma* x Gamma* the rational sets form the rational relations and the recognisable ones are the finite unions of products of regular sets (Mezei theorem)
Trace Monoids: the free partially commutative monoid (Mazurkiewicz traces) models concurrency; Zielonka theorem: recognisable trace languages are exactly those accepted by asynchronous (Zielonka) automata
Burrows-Wheeler Transform: the BWT permutes a word by sorting its rotations and reading last characters; it is invertible with an end marker and is the basis of compressed full-text indexes; the number of runs r is the compressibility measure
Fine-Wilf and Periodicity Lemma: if a word has periods p and q and length at least p + q - gcd(p, q) it has period gcd(p, q); bound sharp for words built from Fibonacci-like extremal words (central words)


==================== CELLULAR AUTOMATA ON RINGS: CYCLE AND TRANSIENT STRUCTURE (MACHINE-COMPUTED) ====================

Cycle Structure of Elementary Rules on Rings:

| Rule and quantity (rings of N = 3..12 cells, cyclic boundary) | Computed values |
|---|---|
| **Rule 90 (additive)** | |
| Number of cycles N = 3..12 | 4, 1, 6, 10, 10, 1, 40, 46, 34, 70 |
| Longest cycle length N = 3..12 | 1, 1, 3, 2, 7, 1, 7, 6, 31, 4 |
| Fixed points | 4 for N divisible by 3 and 1 otherwise within N = 3..12 (N = 3, 6, 9, 12: 4; else 1) |
| **Rule 150 (additive)** | |
| Number of cycles N = 3..12 | 2, 10, 12, 4, 20, 70, 20, 184, 68, 10 |
| Longest cycle length N = 3..12 | 1, 2, 3, 1, 7, 4, 7, 6, 31, 2 |
| Fixed points | 4 for N divisible by 2 and 2 otherwise within N = 3..12 |
| **Rule 30** | |
| Number of cycles N = 3..12 | 1, 4, 2, 3, 9, 5, 3, 6, 13, 12 |
| Longest cycle length N = 3..12 | 1, 8, 5, 1, 63, 40, 171, 15, 154, 102 |
| Longest transient N = 3..12 | 3, 1, 5, 10, 2, 16, 13, 46, 55, 126 |
| **Rule 110** | |
| Number of cycles N = 3..12 | 1, 3, 1, 3, 2, 6, 13, 15, 13, 11 |
| Longest cycle length N = 3..12 | 1, 2, 1, 9, 14, 16, 7, 25, 110, 18 |
| Longest transient N = 3..12 | 3, 2, 5, 3, 7, 7, 12, 9, 20, 35 |
| Fixed points | exactly 1 for every N = 3..12 |
| **Rule 184 (traffic)** | |
| Number of cycles N = 3..12 | 4, 5, 6, 9, 10, 15, 20, 29, 38, 61 |
| Longest cycle length N = 3..12 | N (cycle length equals the ring size for the maximal cycle) |
| Fixed points | exactly 2 (all 0 and all 1) |

Cycle Structure Observations:

Rule 90 Odd Ring Maximum Cycle: on odd N the longest cycle of Rule 90 is 3, 7, 7, 31 for N = 5, 7, 9, 11 (computed)
Rule 90 Power-of-Two Rings: for N = 4 and N = 8 Rule 90 has a single fixed point and a single cycle, i.e. every configuration eventually reaches the zero configuration (nilpotent additive map on rings of size a power of 2)
Rule 184 Density Conservation on Cycles: since the number of 1s is conserved, the functional graph of Rule 184 on a ring splits into components by density
Rule 110 Transient Growth: the longest transient on rings of 3..12 cells is 3, 2, 5, 3, 7, 7, 12, 9, 20, 35 (irregular growth)
Rule 30 Longest Transient: the longest transient on rings of 3..12 cells reaches 126 steps, evidence of rapid growth of the preperiod; the cycle length 171 at N = 9 shows long cycles on small rings
Functional Graph Facts: the global map on a ring is a function on 2**N points; the number of configurations on cycles, the number of cycles and the transient lengths are exact invariants; all numbers in this part come from complete enumeration of all 2**N configurations


==================== MACHINE-COMPUTED COUNTS FOR GRAMMARS AND TERMS ====================

Computed Tables for Grammars and Lambda Terms:

| Item | Machine-computed values and definition |
|---|---|
| **Closed lambda terms (de Bruijn indices, exact recursion)** | |
| Size convention: index i has size i + 1, abstraction adds 1, application adds 1 (Grygiel-Lescanne) | number of closed terms of size n = 1..14: 0, 0, 1, 1, 2, 3, 7, 15, 32, 67, 150, 336, 761, 1736 |
| Size convention: index i has size i + 1, abstraction adds 1, application adds 2 | number of closed terms of size n = 1..14: 0, 0, 1, 1, 2, 2, 4, 7, 16, 30, 58, 106, 208, 411 |
| **Classical expression grammar** | |
| FIRST sets | FIRST(E) = FIRST(T) = FIRST(F) = {(, id}; none nullable |
| FOLLOW sets | FOLLOW(E) = {+, ), $}; FOLLOW(T) = FOLLOW(F) = {+, *, ), $} |
| LL(1) form | after eliminating left recursion E -> T E', E' -> + T E' \| epsilon, T -> F T', T' -> * F T' \| epsilon, F -> ( E ) \| id the grammar is LL(1) with FIRST(E') = {+, epsilon}, FIRST(T') = {*, epsilon} |
| **Ambiguous and unambiguous derivations** | |
| Parse trees of a**n for S -> S S \| a | Catalan numbers C(n-1) for n = 1..12 (1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786) |
| CYK split points for a single binary rule | (n**3 - n)/6 for n = 4, 8, 16: 10, 84, 680 |
| Earley chart items, ambiguous versus right-recursive grammar | n = 8: 90 versus 62; n = 16: 306 versus 186; n = 32: 1122 versus 626 |
| LR(0), LR(1), LALR state counts | expression grammar 12, 22, 12; S -> C C 7, 10, 7; S -> L = R \| R with L -> * R \| id and R -> L: 10, 14, 10 |


==================== STATE COMPLEXITY AND ELEMENTARY CELLULAR AUTOMATA: EXHAUSTIVE COMPUTED TABLES ====================

Unary and Binary State Complexity Computed by Exhaustive Search:

| Operation or count (complete minimal DFAs, all automata enumerated) | Computed value |
|---|---|
| **Unary alphabet** | |
| Minimal unary DFAs with n = 1..5 states (labelled, start fixed) | 2, 4, 24, 180, 1872 (tail-plus-cycle automata) |
| Union, maximal state count for (m, n) = (1,2), (1,3), (2,2), (2,3), (2,4), (3,3), (3,4), (4,4) | 2, 3, 3, 6, 7, 7, 12, 13; equals m n when gcd(m, n) = 1 |
| Concatenation, maximal state count for (2,3), (3,4), (2,2), (3,3), (4,4) | 6, 12, 3, 7, 13; the same as union in the range computed, m n for coprime m, n |
| Kleene star, maximal state count for n = 2, 3, 4, 5 | 2, 5, 10, 17 = (n-1)**2 + 1 for n >= 2 (the unary bound of Yu-Zhuang-Salomaa; n = 1 gives 2 for the empty language) |
| **Binary alphabet, maxima over all minimal 2-state and 3-state DFAs** | |
| Reversal | 4 for n = 2 and 8 for n = 3 (2**n) |
| Prefix closure | 2 for n = 2 and 3 for n = 3 (at most n) |
| Suffix closure (all reachable states initial) | 3 for n = 2 and 7 for n = 3 (2**n - 1) |
| Union of L with its reversal | 5 for n = 2 and 19 for n = 3 |
| Square L L | 5 for n = 2 and 20 for n = 3 |
| Cyclic shift {vu : uv in L} | 5 for n = 2 and 108 for n = 3 (language checked against brute force on all words up to length 8 for 60 random 3-state DFAs) |
| Counting of minimal complete binary DFAs | n = 1, 2, 3: 2, 24, 1028 up to isomorphism; labelled with fixed start 2, 24 and 2056 |

Elementary Cellular Automaton Property Counts (All 256 Rules Enumerated):

| Property | Rules and counts |
|---|---|
| **Algebraic classes** | |
| Linear over GF(2) (f = alpha p xor beta q xor gamma r) | 8 rules: 0, 60, 90, 102, 150, 170, 204, 240 |
| Affine over GF(2) | 16 rules (the linear rules and their complements) |
| Totalistic (depends on p + q + r only) | 16 rules |
| Mirror-symmetric (reflection fixes the rule) | 64 rules |
| Self-complementary (complement fixes the rule) | 16 rules; both mirror-symmetric and self-complementary: 8 rules |
| Quiescent (f(000) = 0) | 128 rules; quiescent with f(111) = 1: 64 rules |
| **Dynamical classes (rings and the infinite line)** | |
| Surjective on Z | 30 rules (listed in the Garden of Eden chapter) |
| Reversible (injective) | 6 rules: 15, 51, 85, 170, 204, 240 |
| Number-conserving (sum of cells preserved on rings N = 3..10) | 5 rules: 170, 184, 204, 226, 240 |
| Nilpotent to the zero configuration (all rings N = 10 reach 0 within 22 steps) | 3 rules: 0, 8, 64 |
| Idempotent on the ring N = 8 (F(F(x)) = F(x)) | 13 rules: 0, 4, 12, 68, 76, 200, 204, 205, 207, 221, 223, 236, 255 |
| Involutions on the ring N = 8 (F(F(x)) = x) | 2 rules: 51 (complement) and 204 (identity) |
| Equivalence classes under reflection and complement | 88 |

==================== WEIGHTED AUTOMATA, RATIONAL SERIES, PETRI NETS AND REGULAR LANGUAGE ALGEBRA ====================

Weighted Automata and Formal Power Series:

Formal Power Series: a formal power series over a semiring K in noncommuting variables Sigma is a map S: Sigma* -> K written sum S(w) w; a weighted automaton with n states computes S(w) = lambda mu(w) gamma with a row vector lambda, a monoid morphism mu: Sigma* -> K**(n x n) and a column vector gamma
Schutzenberger Rational Series Theorem: the recognisable (matrix-representable) series over a semiring K coincide with the rational series (closed under sum, Cauchy product and star of series with zero constant term) (Schutzenberger 1961)
Hankel Rank Characterisation: over a field a series is recognisable iff its Hankel matrix H(u, v) = S(uv) has finite rank, and the minimal weighted automaton has exactly rank(H) states (Fliess 1974)
Rational Series in One Variable: a series sum a_n x**n over a field is rational (recognised by a one-letter weighted automaton) iff it satisfies a linear recurrence with constant coefficients iff its generating function is a quotient of polynomials
Counting Words as Series: the characteristic series of a regular language over the natural numbers (each word counted once) has a transfer-matrix representation; the number of words of length n accepted by an unambiguous automaton is lambda M**n gamma (machine-checked for the language of words avoiding aa: F(n+2))
Equivalence over Fields: equivalence of two weighted automata over a field is decidable in polynomial time (Schutzenberger, Tzeng 1992) by the linear-independence basis of the reachable vectors; the cost is O(k n**3)
Tropical Semiring Undecidability: equivalence of automata over the tropical (min, +) semiring is undecidable (Krob 1994)
Probabilistic Automata as Weighted Automata: a probabilistic automaton is a weighted automaton over the reals with stochastic matrices; its cut-point language {w : S(w) > lambda} may be non-regular, and the emptiness problem for cut-point languages is undecidable (Paz)
Hadamard Product and Closure: rational series are closed under Hadamard (pointwise) product for commutative semirings by the tensor product of automata (size m n), and under shuffle and star; not closed under inverse in general
Probabilistic Automata Isolation: if the cut-point lambda is isolated (all values at distance at least delta from lambda) the cut-point language is regular (Rabin 1963)
Rational Transductions as Series: a rational relation is a rational subset of the monoid Sigma* x Gamma* and is a rational series over the Boolean semiring
Nivat Theorem: a relation is rational iff it equals {(g(w), h(w)) : w in R} for a regular language R and morphisms g, h (Nivat 1968), the transducer version of the Chomsky-Schutzenberger theorem
Sequential Functions: functions computed by deterministic transducers (sequential) and with final outputs (subsequential) are characterised by a Myhill-Nerode style theorem (Choffrut 1977): bounded variation and finitely many residual functions
Rational Functions and Equivalence: equivalence of rational functions (functional transducers) is decidable (Schutzenberger 1975, Culik-Karhumaki 1986); the class of rational relations is not closed under intersection or complement and has undecidable equivalence (Griffiths)

Petri Nets and Vector Addition Systems:

Petri Net Definition: a Petri net is (P, T, F, M0) with places, transitions, flow relation and initial marking M0 in N**P; a transition fires if every input place has enough tokens and moves tokens along its arcs; reachability asks whether a target marking is reachable
VASS Equivalence: vector addition systems with states (VASS) of dimension d are equivalent to Petri nets with d places up to a constant change of control states
Reachability Decidability: reachability for Petri nets is decidable (Mayr 1981, Kosaraju 1982, simplified by Lambert and Leroux) and Ackermann-complete (Czerwinski-Orlikowski 2021; Leroux 2021), with the EXPSPACE lower bound of Lipton 1976 as the early bound
Coverability and Boundedness: coverability and boundedness of Petri nets are EXPSPACE-complete (Lipton lower bound, Rackoff 1978 upper bound); the Karp-Miller tree is a finite coverability tree whose size can be Ackermannian in the worst case
Karp-Miller Construction: explore markings and replace strictly growing coordinates by omega when a dominated ancestor is found (Karp-Miller 1969); terminates by Dickson lemma and decides boundedness, coverability, and place-boundedness
Dickson Lemma: every infinite sequence of vectors in N**d contains an infinite nondecreasing subsequence (well-quasi-order of the componentwise order); basis of termination of coverability algorithms
Petri Net Language Classes: the languages of labelled Petri nets with final-marking acceptance form a class incomparable with context-free languages; the emptiness problem is equivalent to reachability, hence decidable; equality of languages is undecidable (Hack 1976)
Petri Net Liveness and Persistence: liveness is decidable and as hard as reachability (Hack); persistence and semi-linearity of the reachability set are decidable (Landweber-Robertson, Hauschildt)
Lossy and Reset Nets: lossy counter machines have decidable reachability (non-primitive-recursive); reset nets have decidable coverability but undecidable reachability (Araki-Kasami) and boundedness is undecidable for reset nets (Dufourd-Jancar-Schnoebelen)
Counter Machines with Zero Tests: two-counter machines with zero tests are Turing complete (Minsky 1967); Petri nets with one zero-test arc keep decidable reachability while two zero-test arcs make it undecidable (Reinhardt 2008)
Semilinear Reachability Sets: reachability sets of two-dimensional VASS are semilinear (Hopcroft-Pansiot 1979) while for dimension 3 or more they need not be (nonsemilinear example of Hopcroft-Pansiot); the reachability problem for dimension 2 is PSPACE-complete (Blondin et al.)
One-Counter Automata Facts: reachability in one-counter automata is NL-complete with unary updates and NP-complete with binary-encoded updates (Haase-Kreutzer-Ouaknine-Worrell 2009)
Free Choice Nets and Workflow Nets: soundness of free-choice workflow nets is decidable in polynomial time; for general workflow nets soundness is decidable and EXPSPACE-hard (van der Aalst); marked graphs and state machines have polynomial reachability tests
Parikh Images and Petri Net Languages: the Parikh image of a Petri net language is not always semilinear but is for communication-free nets (commutative context-free grammars); the Parikh image of a CFL is semilinear in linear time (Verma-Seidl-Schwentick)

Regular Language Operations Beyond the Basics:

Min and Max Languages: min(L) = {w in L : no proper prefix of w is in L} and max(L) = {w in L : w is not a proper prefix of a word of L} preserve regularity
Init and Prefix-Free Reduction: the prefix-free part of a regular language is regular; a regular language is prefix-free iff its minimal DFA has no transition out of an accepting state to a live state
Root and Primitive Words: the root sqrt(L) = {x : x x in L} is regular for regular L; the set of primitive words is not regular, and whether it is context-free is a well-known open problem
Quotient by a Language: the right quotient L / M = {u : exists v in M, uv in L} of a regular language by any language M is regular and is computed by changing the accepting set to the states from which some word of M leads to an accepting state; M need not be regular
Half of a Regular Language: half(L) = {x : exists y with \|y\| = \|x\| and xy in L} is regular when L is regular (Stearns-Hartmanis); the construction pairs the forward DFA with sets of states from which an accepting state is reachable in exactly the same number of steps
Left and Right Derivatives of Languages: the left derivative u^-1 L is the quotient used in Brzozowski construction, and the set of derivatives of a regular language is finite with cardinality the number of states of the minimal DFA (Myhill-Nerode)
Reverse Closure and Palindromes: regular languages are closed under reversal; the language of palindromes is not regular, and the language of all words equal to their reverse is context-free and non-deterministic context-free
Quotient Chains and Residual Languages: the residual of L by a word u equals u^-1 L; two states of a DFA are equivalent iff their residuals coincide, and the minimal DFA has one state per distinct residual (verified through the counts of Myhill-Nerode classes in the machine-checked tables)
Hierarchy by Quantifier Depth for Words: the number of regular languages definable by first-order sentences of quantifier depth k over words with order is finite (each has a bounded syntactic monoid); Ehrenfeucht-Fraisse games prove that a**n b**n and parity are not FO-definable
Parity and Counting Not First-Order: the language of words of even length (or with an even number of a) is regular but not first-order definable over words with order (aperiodicity fails: its syntactic monoid contains Z2); with modular counting quantifiers FO + MOD it is definable
FO with Successor and Locally Testable: first-order logic with successor only defines the locally threshold testable languages (Thomas 1982); first-order logic with order defines the star-free languages
Regular Languages with Few Words: a regular language is sparse (polynomial growth) iff it is a finite union of products u0 v1* u1 v2* ... vk* uk and the degree of the polynomial growth is k - 1 for a chain of k star blocks
Rank and Growth Dichotomy Checks: for the language of words avoiding aa the exact count F(n+2) (golden-ratio growth) shows exponential growth; for a* b* the count is n + 1, polynomial of degree 1 (a bounded language)
Regular Closure under Rational Transductions: images and inverse images of regular languages under rational transductions are regular; this closure is the Nivat theorem corollary and gives closure under all the standard operations above
Context-Free Closure under Rational Transductions: the family of context-free languages is a full trio (closed under rational transductions), so closure under rational transduction subsumes intersection with regular languages, homomorphisms and inverse homomorphisms
Full Trios and Full AFLs: a full trio is a family closed under homomorphism, inverse homomorphism and intersection with regular languages; a full AFL adds union, concatenation and Kleene star; regular, context-free and r.e. languages are full AFLs, and the Chomsky-Schutzenberger theorem shows context-free languages are the principal full AFL generated by the Dyck language

==================== FURTHER COMPLEXITY, COMPUTABILITY, PARSING THEORY AND LAMBDA FACTS ====================

Further Complexity Classes and Unconditional Results:

Unique and Few Solutions: UP is the class of NP languages decided by machines with at most one accepting path, and P is contained in UP which is contained in NP; one-way permutations exist iff P differs from UP intersect coUP (Grollmann-Selman)
Function Classes TFNP: TFNP is the class of total NP search problems; PPAD (Papadimitriou 1994) contains finding a Nash equilibrium of a bimatrix game, which is PPAD-complete (Daskalakis-Goldberg-Papadimitriou, Chen-Deng 2006); PLS contains local search problems (Johnson-Papadimitriou-Yannakakis 1988)
Interactive Class Variants: IP[k] with a constant number k of rounds is contained in AM (Babai-Moran) and AM[k] = AM; coNP is not in AM unless PH collapses to its second level (Boppana-Hastad-Zachos)
Quantum Proof Classes: QMA (quantum Merlin-Arthur) contains NP and is contained in PP; the local Hamiltonian problem is QMA-complete (Kitaev 2002); QIP = PSPACE (Jain-Ji-Upadhyay-Watrous 2010)
MIP* Equals RE: the class of languages with multiple entangled provers equals the recursively enumerable languages (Ji-Natarajan-Vidick-Wright-Yuen 2020), resolving Tsirelson's problem negatively and Connes embedding
Statistical Zero Knowledge: SZK is contained in AM intersect coAM; graph isomorphism and quadratic residuosity are in SZK; if an NP-complete problem is in SZK then PH collapses
Fine-Grained Hypotheses: ETH asserts 3-SAT needs 2**(delta n) time for some delta > 0; SETH asserts k-SAT needs time approaching 2**n as k grows; both imply conditional lower bounds such as no 2**o(n) algorithm for 3-colourability and no n**(2-eps) algorithm for orthogonal vectors under SETH
Williams Circuit Lower Bound: NEXP is not contained in ACC0 (Williams 2011) by the algorithmic method: a slightly faster than 2**n algorithm for ACC0-SAT implies the lower bound; the best-known superpolynomial circuit lower bounds for explicit functions are of this kind
Buhrman-Fortnow-Thierauf: MA-EXP (exponential-time Merlin-Arthur) is not contained in P/poly (1998); no superpolynomial circuit lower bound for NEXP is known against general circuits
Impagliazzo-Wigderson Derandomisation: if some language in E = DTIME(2**O(n)) requires circuits of size 2**(eps n) then P = BPP (1997); Kabanets-Impagliazzo: derandomising polynomial identity testing implies circuit lower bounds
Reingold SL Theorem: undirected st-connectivity is in L (Reingold 2005, zig-zag product); hence SL = L and symmetric logspace collapses
Immerman-Vardi Characterisation: on ordered finite structures FO with least fixed point captures P (Immerman 1986, Vardi 1982), SO captures PH, existential SO captures NP (Fagin 1974), and transitive-closure logic captures NL; whether a logic captures P without order is open
Fagin Theorem: a property of finite structures is in NP iff it is expressible in existential second-order logic (Fagin 1974); the first characterisation of a complexity class by logic
Cobham Thesis and Cobham-Edmonds: P is the formalisation of feasible computation; Cobham 1964 characterised P by bounded recursion on notation; Edmonds 1965 introduced polynomial time as efficiency criterion for matching
Alternation: alternating Turing machines (Chandra-Kozen-Stockmeyer 1981) give AP = PSPACE, AL = P, APSPACE = EXPTIME and constant-alternation polynomial time defines the levels of PH
Space and Time Relations: DTIME(t) is contained in DSPACE(t) and DSPACE(s) is contained in DTIME(2**O(s)) for s >= log n; NTIME(t) in DSPACE(t); Hopcroft-Paul-Valiant: DTIME(t) is contained in DSPACE(t / log t)
Natural Proofs Barrier: a natural combinatorial proof of a circuit lower bound against P/poly would break strong pseudorandom generators (Razborov-Rudich 1997); this explains the failure of known lower-bound techniques for general circuits
Algebraic and Arithmetic Complexity: VP and VNP are the algebraic analogues (Valiant 1979); the permanent is VNP-complete and the determinant is in VP; VP = VNP is the algebraic analogue of P versus NP
Randomised Communication and Query Complexity: relations between deterministic, randomised and quantum query complexities are polynomial for total Boolean functions (D(f) = O(R(f)**3), D(f) = O(Q(f)**6)); unconditional separations exist for partial functions
Descriptive Hierarchy Summary: AC0 = FO with arithmetic predicates, NL = FO with transitive closure, P = FO(LFP) on ordered structures, PSPACE = FO(PFP), NP = existential SO, PH = SO, ELEMENTARY = HO^k (higher-order logic of all levels)
Complexity of Succinct Problems: succinctly represented graphs (by circuits) make reachability PSPACE-complete, Hamiltonicity NEXP-complete and 3-colourability NEXP-complete (Galperin-Wigderson, Papadimitriou-Yannakakis)

Further Computability and Computable Analysis:

Computable Real Numbers: a real is computable if a program outputs approximations within 2**-n; the computable reals form a real closed field, countable, and equality of computable reals is undecidable (Turing); the set of programs computing a given real is not decidable
Specker Sequence: there is a computable increasing sequence of rationals bounded above by 1 whose limit is not a computable real (Specker 1949); so monotone bounded computable sequences need not converge computably
Richardson Theorem: the problem of deciding whether an expression built from rationals, pi, ln 2, the variable x, sin, exp and absolute value is identically zero (and whether it has a zero) is undecidable (Richardson 1968)
Computable Functions on Reals: a computable real function is necessarily continuous (Ceitin, Moschovakis); the sign function and equality are not computable, so exact real arithmetic needs lazy or interval representations
Oracle and Relativisation of Halting: relativised halting problems A' have strictly higher degree than A for every oracle A; the Turing jump is monotone with respect to degrees and gives the arithmetical hierarchy over A
Hyperarithmetical Hierarchy: Kleene's O and the hyperarithmetical sets (Delta_1^1) extend the arithmetical hierarchy along recursive ordinals; Pi_1^1-complete sets include the set of indices of well-founded computable trees
Computable Model Theory: a theory has a decidable model iff its Henkin construction can be made effective; every consistent decidable theory has a decidable model (Lowenheim-Skolem effective: Hasenjaeger); Tennenbaum theorem: no nonstandard model of Peano arithmetic is computable
Kleene Tree: there is an infinite recursive binary tree with no recursive infinite path (Kleene), showing that the compactness of Cantor space is non-effective; the weak Konig lemma has no computable witness in general
Low Basis Theorem: every infinite computable binary tree has an infinite path of low Turing degree (Jockusch-Soare 1972), so the path has jump equivalent to the halting set
Post's Theorem on Arithmetical Hierarchy: a set is Sigma_(n+1) iff it is recursively enumerable in the n-th jump of the empty set (Post 1948); Pi_n and Sigma_n are dual, Delta_(n+1) equals the sets recursive in the n-th jump
Church's Theorem and Provability: the set of theorems of first-order logic with a binary relation symbol is r.e. and undecidable (Church-Turing 1936); Robinson arithmetic Q is essentially undecidable (Tarski-Mostowski-Robinson), so all consistent extensions are undecidable
Creative and Productive Sets: a set A is productive if a computable function p witnesses for every r.e. W_e subset A an element p(e) in A minus W_e; the complement of the halting set is productive; Myhill's isomorphism: all creative sets are recursively isomorphic
Immune and Simple Sets: a simple set is r.e. with an infinite immune complement (Post 1944): neither recursive nor m-complete; hypersimple and hyperhypersimple sets refine this and show that r.e. degrees include non-complete ones
Fixed Points and Quines: by the recursion theorem there is a program that prints its own source (quine) and programs that compute with their own code; Rogers fixed-point theorem and Kleene second recursion theorem are the same device
Effective Enumerations of Languages: the r.e. sets have the effective enumeration W_e, the recursive sets have no effective enumeration (diagonalisation), and the set of total indices is Pi_2-complete
Oracle Machine and Reducibility: a many-one reduction is a special truth-table reduction, itself a special Turing reduction; the strict implications m-reducible implies tt-reducible implies T-reducible are proper (Post, Jockusch)
Turing Degree Structure: the Turing degrees form an upper semilattice without maximum, every countable partial order embeds into the degrees (Kleene-Post), the degrees are dense in the r.e. degrees (Sacks) and there are minimal degrees (Spector)
Complexity of Index Sets Table: the index sets of finite domain, cofinite domain, recursive domain and totality are Sigma_2-, Sigma_3-, Sigma_3- and Pi_2-complete, computed by counting quantifiers in the normal form
Rice Theorem for Languages: every nontrivial property of the recursively enumerable language L(M) of a Turing machine M is undecidable (Rice 1953); emptiness is semidecidable in the complement, finiteness is Sigma_2, regularity and context-freeness are undecidable
Halting for Normalising Strategies: the set of lambda terms with a normal form is r.e. and not recursive; the set of strongly normalising terms is r.e.; both are Sigma_1-complete
Kolmogorov Randomness and Undecidability Link: the set of strings with C(x) >= \|x\| / 2 is immune (contains no infinite r.e. subset) and its complement is r.e.; no algorithm can certify the complexity of infinitely many strings
Provable Totality and Machines: a Turing machine total in the standard model need not be provably total in a given theory; the proof-theoretic ordinal of the theory gives the fastest-growing provably total function (epsilon_0 for PA)

Further Kolmogorov and Information Facts:

Prefix Complexity of Integers: K(n) <= log2 n + 2 log2 log2 n + O(1) for all n, K(n) <= log2 n + log2 log2 n + 2 log2 log2 log2 n + O(1) for refined codes, and K(n) >= log2 n for infinitely many n (incompressible numbers)
Incompressible Numbers Density: for every c at least a fraction 1 - 2**(-c) of n-bit strings satisfies C(x) >= n - c (counting machine-checked: n = 20, c = 5 leaves at most 32767 of 1,048,576 strings below the threshold)
Kolmogorov Complexity and Entropy: for a stationary ergodic computable source the expected K(x_1..x_n)/n tends to the entropy rate (Brudno); for Bernoulli(p) strings K(x) is about n H(p) up to O(log n)
Martin-Lof Test: a Martin-Lof test is a uniformly r.e. sequence of open sets U_n with measure at most 2**-n; a sequence is random iff it passes every such test; there is a universal test (Martin-Lof 1966)
Solovay and Schnorr Randomness: Solovay randomness (avoiding all but finitely many sets of a sequence of open sets with finite total measure) coincides with Martin-Lof randomness; Schnorr randomness (tests with computable measure bounds) is strictly weaker
Chaitin Constant Digits: the first n bits of Omega for a fixed universal machine determine the halting of every program of length at most n; a formal system with a description of complexity c cannot determine more than c + O(1) bits of Omega (Chaitin)
Randomness and Computability: Omega is random and left-r.e.; every left-r.e. random real is an Omega number (Calude-Hertling-Khoussainov-Wang, Kucera-Slaman 2001); a random real cannot be computable, and Turing degrees of randoms include the halting degree (Kucera-Gacs)
Kucera-Gacs Theorem: every set is Turing reducible to some Martin-Lof random set (Kucera 1985, Gacs 1986); randomness does not imply computational independence
Algorithmic Probability Applications: the universal semimeasure m dominates every lower semicomputable semimeasure up to a constant factor and gives a prior for inductive inference (Solomonoff); the approximations cannot be computed exactly but converge from below
Minimum Description Length and Kolmogorov: two-part code length K(model) + K(data given model) bounds the Kolmogorov complexity from above; the best model for data is the one minimising this sum up to O(log) terms
Logical Depth and Sophistication: Bennett's logical depth of x at significance s is the minimal running time of a program of length at most K(x) + s producing x; deep objects (like the busy beaver tape) are shallow in Kolmogorov complexity but require long computation
Conditional and Mutual Algorithmic Information: I(x : y) = K(y) - K(y \| x*) up to O(1); information is non-increasing under computable transformations up to O(K(f)); algorithmic mutual information of independent random strings is O(log n)
Kolmogorov Complexity of Graphs and Structures: random graphs on n vertices have K(G) >= n(n-1)/2 - O(n) bits and are incompressible; this proves average-case lower bounds (for example Omega(n**2) edge probes) by the incompressibility method

Parsing and Grammar Theory: LL, LR and Operator Classes in Detail:

LR(k) Grammar Definition: G is LR(k) if S derives alpha A w by a rightmost derivation and alpha A w is the unique handle choice determined by the first k lookahead symbols for all rightmost derivations (Knuth 1965); LR(0), SLR(1), LALR(1), LR(1) form a strict hierarchy of grammar classes with equal language class for LR(1) and LR(k)
Grammar Class Hierarchy: every LL(k) grammar is LR(k) (Rosenkrantz-Stearns) and LR(0) is contained in SLR(1) which is contained in LALR(1) which is contained in LR(1); LL(k) languages are contained in the LR(1) languages = DCFL
LALR Lookahead Propagation: DeRemer-Pennello compute LALR(1) lookaheads in linear time in the size of the LR(0) automaton by solving Read, Includes and Lookback relations with digraph traversals; this is the algorithm in most generators
Canonical LR Minimisation: Pager's practical algorithm merges compatible LR(1) states to reach LALR size while keeping LR(1) power; IELR(1) (Denny-Malloy) avoids LALR merge-induced conflicts
Dangling Else Conflict: the grammar stmt -> if e then stmt \| if e then stmt else stmt \| other is ambiguous and not LR(k) for any k; the shift preference resolves it in favour of the innermost if
Left Recursion in LR and LL: LR parsers handle left recursion directly (constant stack for left-recursive lists) whereas LL parsers need transformation; right recursion uses stack proportional to input in LR parsers
Precedence Parsing: Floyd operator precedence, simple precedence and weak precedence grammars are subclasses of LR(1) grammars with simple tables; Pratt parsers implement operator precedence by binding powers in recursive descent
Shift-Reduce and Reduce-Reduce Conflict Counts: for the L = R grammar the SLR(1) table has a shift-reduce conflict in state containing R -> L . and S -> L . = R, which LALR(1) lookahead sets remove (machine-checked state counts 10 LR(0), 14 LR(1), 10 LALR)
Chomsky Normal Form Conversion Check: for a CNF grammar a word of length 2n has a derivation of exactly 2 (2n) - 1 = 4n - 1 steps (for example for a**n b**n after conversion of S -> a S b)
Earley versus CYK Tradeoffs: CYK requires Chomsky normal form (a size increase of at most O(\|G\|**2)) and is always cubic in the input length; Earley works on the original grammar and adapts to O(n**2) for unambiguous and O(n) for LR(k) grammars
Ambiguity and Parse Forest Size: an ambiguous grammar can have exponentially many parse trees for a word; shared packed parse forests represent all in O(n**3) space (O(n**(k+1)) for rule length k)
Syntax Error Recovery in LR: panic-mode, phrase-level and error productions; Burke-Fisher repair searches single-token edits and uses the LR automaton to check
Attribute Grammars: synthesised and inherited attributes on parse trees with circularity test (Knuth 1968) decidable in exponential time (Jazayeri et al.: circularity is EXPTIME-complete)
Regular Expressions in Lexers: a lexer is a DFA for the union of token regular expressions with maximal-munch and priority tie-break; the DFA size can be exponential but typical lexers stay under 10**3 to 10**4 states after minimisation

Lambda Calculus Additional Facts:

Head Reduction and Head Normal Forms: head reduction contracts the leftmost redex at the head; a term has a head normal form iff head reduction terminates; terms without head normal form are the unsolvable ones (Wadsworth)
Fixed-Point Combinators: Y (Curry), Theta (Turing), Z (strict) and the Klop combinator are fixed-point combinators; there are infinitely many, and the set of fixed-point combinators is recursively enumerable (beta-equality is r.e.)
Church Encoding Arithmetic Cost: normalising m + n of Church numerals takes O(m + n) beta steps, m n takes O(m n), and exponentiation m**n needs at least m**n steps because its normal form has size m**n; predecessor takes O(n) steps with pairs
Scott and Parigot Encodings: Scott encodings represent data by their case analysis (n = lambda s z. s (n-1)); constant-time predecessor; Parigot encodings add recursion; both avoid the linear predecessor of Church numerals at the cost of typing difficulty
Eta Rule and Extensionality: with eta, beta-eta equality is extensional for functions; Barendregt theory lambda-beta-eta is consistent and its models include D_infinity-style reflexive domains
Church-Rosser for Eta: beta-eta reduction is also confluent
Combinatory Logic versus Lambda Calculus: translations preserve normalisation and weak equality but weak combinatory equality is strictly weaker than beta-equality unless extensionality is added; lambda-beta corresponds to CL with extensionality axioms (Curry's axioms A_beta)
Lambda Calculus with Constants: PCF (Plotkin) adds numbers, conditionals and a fixed-point operator; its call-by-name operational semantics matches the continuous-function model, but full abstraction needed sequential domains (Hyland-Ong, Abramsky-Jagadeesan-Malacaria games)
Optimal Reduction: Levy's optimal reduction shares redexes of the same label family; Lamping's graph reduction implements it, though bookkeeping overhead is not elementary-bounded in the worst case (Asperti-Mairson: not cost-effective in general)
Abstract Reduction Systems: confluence, local confluence, normalisation and termination relations: terminating plus locally confluent implies confluent (Newman); the diamond property implies confluence; Church-Rosser follows from parallel reduction (Tait-Martin-Lof)
Parallel Reduction Proof: Tait-Martin-Lof prove the Church-Rosser theorem by showing parallel beta reduction has the diamond property; the maximal parallel step (complete development) of a term is a common reduct

==================== FALLBACK AND APPROXIMATION METHODS: AUTOMATA, LANGUAGES AND COMPUTABILITY ====================

Diagnosis and Method Selection:

Fallback Decision Ladder: first test whether a catalogue result applies (named language, closure rule, minimal DFA size table); then whether the question is decidable in the model at hand (regular, deterministic context-free, omega-regular, tree); then run an exact algorithm with on-the-fly or symbolic state representation; only then bounded search, abstraction or learning with a certificate; for undecidable questions (Rice-type properties, CFL universality, PCP, halting) use semi-decision, bounded and abstract methods whose answer is one-sided
Which Operation Explodes: determinisation 2**n, complement of NFA 2**n, alternation removal 2**(2**n), concatenation m 2**n, reversal 2**n, regex to DFA 2**m, Buchi complement (0.76 n)**n, MSO to automata non-elementary; identify the single exploding operation before choosing the fallback and avoid composing explosive operations (complement of a product of determinised automata)
Size Probes Before Building: estimate reachable subset counts by random simulation of the subset construction on sampled words; if the explored subsets stay near n or n**2 the lazy construction is fine, if they double with each new letter position (as for L_k, the k-th symbol from the end, 2**k states) switch to antichain, symbolic or on-the-fly checking
Decision Table by Question: emptiness and membership are linear or near-linear in every classical model; inclusion and equivalence of DFAs are near-linear; of NFA PSPACE-complete (antichains, simulation); of CFG undecidable (bounded approximation); of DPDA decidable (Senizergues, impractical); of Buchi automata PSPACE-complete (rank-based or Ramsey-based, simulation-pruned)
Alphabet Size Diagnostic: with 10**5 to 1.1 million Unicode code points per transition table explicit alphabet DFAs are infeasible; switch to character classes (minterms) or symbolic automata, and test the number of distinct minterms of the predicates in the machine before determinising
Nonregular Fragment Diagnostic: if backreferences, counters or unbounded nesting are present the language is outside the regular class; split into a regular skeleton plus a bounded counter or a pushdown component, or use bounded-depth Dyck approximations
Undecidability Check by Rice and Reduction: before attempting an exact algorithm for a semantic question about programs, grammars with intersection or machines with two counters apply Rice or a PCP reduction; if undecidable, state the guarantee class (sound over-approximation, complete under-approximation, bounded completeness) instead of exactness
Constant Factors and Memory Wall: a subset-construction state is a bit vector of n bits; 10**7 states of n = 64 take 80 MB; hash-consing and bit-parallel transition tables (word-sized masks per letter) reduce a step to one table lookup and one OR per set bit; memory rather than time is typically the first limit
Order Laws Summary: Hopcroft O(k n log n), Hopcroft-Karp equivalence O(k n alpha(n)), CYK O(\|G\| n**3), Valiant O(M(n)), Earley O(n**3), O(n**2) unambiguous, O(n) LR(k), LR parsing O(n), Thompson simulation O(m n), antichain inclusion exponential worst case but typically orders below the full product, L* uses at most n equivalence queries and O(k m n**2) membership queries for a minimal DFA with n states, k letters and longest counterexample length m (Rivest-Schapire: O(k n**2 + n log m))
Failure Modes Catalogue: explosion of determinised state sets, symbolic predicate blow-up in the algebra (unsatisfiable predicates not pruned), simulation preorders that are too weak on nondeterministic automata, learned automata that are consistent with samples but wrong on rare inputs, abstraction widenings that lose the property, backtracking regex engines with 2**n behaviour and bounded searches whose bound is too small
Diagnostics to Run Always: compare the result of two independent methods (lazy product versus antichain; learned DFA versus random testing and bounded equivalence), check closure identities such as L inside L union M on samples, and keep a counterexample or proof object for every negative answer
When to Stop and Report Partial Answers: report the best certified bound (for example a lower bound on the minimal DFA by a fooling set, an upper bound by a constructed automaton, and the gap), never an exact claim from an unverified heuristic

Symbolic and Predicate-Labelled Automata:

Symbolic Finite Automata: transitions are labelled by predicates over an effective Boolean algebra (intervals of code points, bit-vector formulas, SMT predicates) rather than letters (Veanes-Hooimeijer-Livshits-Molnar-Bjorner); closure under Boolean operations and determinisation hold when the algebra is closed and satisfiability is decidable
Minterm Construction: the minterms of predicates p_1, ..., p_k are the satisfiable conjunctions of each p_i or its negation; there are at most 2**k but for interval predicates at most 2 k + 1; machine-checked: [0,9], [5,20], [15,30] give 6 minterms (including the outside region) and k disjoint intervals give k + 1
Minterm Cost for Intervals: sorting 2 k interval endpoints gives the minterms in O(k log k); minterm-based determinisation then works over a finite alphabet of at most 2 k + 1 classes and has the same state complexity as the classical case with that alphabet
Symbolic Determinisation: on-the-fly determinisation explores subsets of states labelled by Boolean combinations of guards, pruning unsatisfiable branches with a solver; practical cost is satisfiability checks per explored transition, avoiding the explicit alphabet
Symbolic Minimisation: partition refinement works with predicates (Moore-style, D'Antoni-Veanes) and is exponentially better than expansion over the alphabet; Hopcroft-style variants exist but cost depends on the predicate algebra
Predicate Algebra Choice: interval algebras give O(1) operations on sorted endpoints and are used for Unicode classes; BDD algebras (bit-vectors up to 32 bits) give canonical predicates and O(1) equivalence; SMT algebras are the most expressive and the slowest and need caching
Symbolic Transducers: symbolic finite transducers and symbolic register automata handle outputs and data values; equivalence of single-valued symbolic transducers is decidable and uses product construction with solver calls
Learning Symbolic Automata: L* over infinite alphabets learns guards by exploring representative letters per minterm (Maler-Mens, Argyros-D'Antoni); the number of queries grows with the number of distinct guard partitions
Unicode and Case-Folding Pitfalls: case-insensitive matching changes the minterm structure (several code points per class); grapheme-cluster and normalisation semantics are not regular over code points in the naive form, so byte-level automata (UTF-8 automata with 4 byte patterns) are used for linear-time matching

Antichains, Simulations and Inclusion Checking:

Antichain Inclusion Algorithm: to test L(N1) inside L(N2) explore pairs (q, S) with q a state of N1 and S the subset of N2 reached by the same word, and prune any pair whose subset is a superset of a stored pair with the same q (a larger subset accepts more), keeping only the minimal subsets (De Wulf-Doyen-Henzinger-Raskin 2006); machine-checked: agrees with brute force on 300 random NFA pairs and explored 892 pairs versus a product bound of 4998
Antichain Correctness Argument: if S inside S' and S' reaches a rejecting configuration with q accepting then S also fails; the algorithm explores a downward-closed subset of the product and is complete because every counterexample word extends along a minimal pair
Antichain Complexity: worst case remains exponential (inclusion is PSPACE-complete) but the explored set is at most the number of antichains, which for random and structured instances is orders of magnitude smaller; the lower bound examples are the k-th-from-end automata
Simulation Preorder Pruning: if state p of N2 simulates state p' (every move of p' is matched by p) then keeping p and discarding p' preserves language; using the simulation preorder in the antichain order (subsumption upto simulation) prunes further (Abdulla-Chen-Holik-Mayr-Vojnar 2010)
Simulation Computation: the maximal simulation is computed in O(m n) time and the fair or delayed simulation for Buchi automata in similar polynomial time with the Henzinger-Henzinger-Kopke algorithm; simulation quotients reduce automata sizes by factors of 2 to 10 on model-checking benchmarks
Bisimulation Quotient as Preprocessing: a bisimulation quotient by Paige-Tarjan partition refinement costs O(m log n), always sound for language, and is applied before any exponential operation
Universality as Inclusion Special Case: NFA universality is inclusion of Sigma* in the language; the antichain algorithm explores subsets of the complement search and stops at a subset disjoint from F
Antichain Algorithm for Buchi Automata: for inclusion and universality of Buchi automata antichains over rank-based complementation states avoid building the complement; implemented in the Mata and Ranker tools; the successful applications reach automata with hundreds of states
Rank-Based Complementation: complement of a Buchi automaton by assigning ranks 0..2n to states with decreasing ranks along runs and a breakpoint set (Kupferman-Vardi 2001) gives about (6n)**n states; Schewe's refinement gives (0.76 n)**n and is optimal up to the constant in the base
Ramsey-Based Buchi Inclusion: Buchi's original complementation uses Ramsey theory on transition profiles with 2**O(n**2) states; modern tools use the Ramsey-based approach with antichains (Doyen-Raskin) and subsumption
Hopcroft-Karp as Fallback for DFA Equivalence: union-find equivalence needs no minimisation, O(k n alpha(n)), works on-the-fly while exploring and gives a shortest distinguishing word by BFS order
Universality of Tree Automata by Antichains: tree-automata inclusion with antichains (Bouajjani-Habermehl-Holik-Touili-Vojnar) and simulation-based reduction reach thousands of states in verification of heap-manipulating programs
Antichain Failure Mode: for instances where subsets grow incomparable (random NFAs of density around 2 per state and per letter) the antichain collapses little and the method degenerates to subset exploration; diagnose by the ratio of stored to explored pairs

Lazy and On-the-Fly Determinisation and Exploration:

Lazy Subset Construction: build only the subsets reachable from the initial subset by the words actually explored by a product or query, instead of the full DFA; reachable subsets of random NFAs are far fewer than 2**n for typical densities and memoisation caches them
On-the-Fly Product Emptiness: to test emptiness of the intersection of automata explore the product state space depth-first and stop at the first accepting pair; the expected exploration is a small fraction of the product when a witness exists, but all of it when the intersection is empty
Mixed Determinisation Strategy: determinise only the right operand of an inclusion test and keep the left nondeterministic (the left is explored existentially, the right universally), giving exactly the pair space (q, S) used by antichains
Subset Hashing and Bit-Parallel Steps: represent subsets as machine words or bitsets and precompute for each letter and each byte of the state set the OR of successor masks (table of 256 masks per byte block per letter) so a step costs ceil(n/8) lookups and ORs
Early Termination and Partial Results: when the subset construction is stopped at a budget report the explored fraction, the number of unexplored frontier subsets and a sound result: any accepting subset found is a witness, an exhausted frontier is a proof
Determinisation of Buchi Automata Avoidance: avoid Safra determinisation (2**O(n log n)) where possible by using nondeterministic or alternating Buchi automata directly for LTL model checking with emptiness of the product (on-the-fly nested DFS, linear in the product)
Nested Depth-First Search: emptiness of a Buchi automaton by two interleaved DFS (Courcoubetis-Vardi-Wolper-Yannakakis) in linear time and memory proportional to the number of visited states; combined with partial-order reduction it explores only a fraction of the state space
SCC-Based Emptiness: Tarjan SCC finds accepting cycles in O(n + m) and can be made on-the-fly (Geldenhuys-Valmari); generalised Buchi acceptance with k sets needs no degeneralisation when SCC-based
Lazy DFA for Regular Expressions: build DFA states on demand from NFA state sets with a cache of bounded size, flushing when the cache exceeds a limit (RE2, Rust regex); per-byte cost is a table lookup in the steady state and cache misses cost O(m)
Reverse Searching and Bidirectional Exploration: run the NFA forward and the reversed NFA backward from candidate end positions to locate match start positions in linear time without capturing groups
Memory-Bounded Determinisation Trade-off: when the DFA state cache budget is exceeded fall back to NFA simulation with threads (Pike VM) at O(m) per input byte; guaranteed linear time in n for fixed m

Implicit State Sets, SAT and Bounded Model Checking:

BDD Encoded Automata: encode states by bit vectors and the transition relation by a BDD; image computation by relational product gives breadth-first reachability on 2**100-state systems when the BDD stays small (McMillan symbolic model checking); variable ordering controls size and a bad order costs exponential nodes (the multiplier function has no small BDD in any order)
SAT-Based DFA Identification: finding a minimum DFA consistent with a sample (NP-hard, Gold 1978) is encoded as SAT with variables for transitions and state labels and symmetry breaking by a BFS ordering of the prefix tree (Heule-Verwer 2010); solves instances with 10 to 20 states and thousands of sample words
Bounded Model Checking: unroll a transition system k steps into a propositional or SMT formula and search for a counterexample of length k (Biere-Cimatti-Clarke-Zhu 1999); complete only up to the bound, but completeness thresholds (diameter, k-induction, interpolation) turn it into a proof procedure
K-Induction: prove an invariant by a base case up to k steps and an induction step that assumes the property for k consecutive states; strengthen with simple-path constraints or auxiliary invariants; succeeds when the property is k-inductive
IC3 and PDR: incremental construction of inductive invariants as clause sets over frames F_0, ..., F_k with relative induction queries; state of the art for hardware model checking and handles systems of 10**4 to 10**6 latches
Interpolation-Based Model Checking: McMillan's method derives an over-approximation of reachable states from the Craig interpolant of an unsatisfiable BMC query and iterates to fixpoint; terminates with a safety proof or a real counterexample
Bounded Language Equivalence: check equivalence of two machines up to length k with SAT or by exhaustive comparison of words up to k (machine-checked up to length 8 for 3000 random DFA pairs against Hopcroft-Karp); a bound k = n1 + n2 - 2 suffices for DFAs of n1 and n2 states (Moore distinguishing-word bound)
Complete Test Suites: the W-method (Chow 1978, Vasilevskii) gives a test suite that detects every faulty implementation with at most n states for a specification of m states; its size grows exponentially in n - m
SAT-Based Regular Expression Synthesis: infer a regular expression or DFA from examples by SAT/SMT or enumeration with pruning (Lee-So-Oh REGEL style, Neider, Heule); expect sizes up to 20 to 30 DFA states
Symbolic Reachability for Pushdown Systems: saturation computes pre-star in polynomial time; symbolic representation by BDDs of the stack alphabet handles programs with large data domains (Moped)
Constraint-Based Counting and Language Size: counting words of length n accepted by an NFA is #P-hard but an FPRAS exists (Arenas-Croquevielle-Jayaram-Riveros 2019); unambiguous automata count exactly by matrix powers in O(n m)
Parametrised and Regular Model Checking: unbounded families of finite state processes are checked by representing configurations as regular languages and acceleration of transitions (Abdulla et al.); widening by learning an invariant from a finite set of examples
Failure Modes of Bounded Methods: a counterexample longer than the bound is missed and BMC proves nothing without a completeness threshold; SAT encodings may be too large for long unrollings (size O(k times system size)) and need incremental solving with assumptions

Regular Expression Engines Without Catastrophic Backtracking:

Backtracking Blow-Up: the expression (a*)*b on the input a**n without b takes exactly 2**n recursive calls in the standard backtracking matcher (machine-computed n = 4..16: 16, 64, 256, 1024, 4096, 16384, 65536); other classical trigger shapes are (a+)+ , (a\|a)* and (a\|aa)+ followed by a failing suffix
Thompson Simulation Fix: maintain the set of active NFA states and advance them together over each input byte: O(m n) time and O(m) space with no exponential behaviour (Thompson 1968; Cox); the Vetra linear-FSA engine follows this principle and is documented in docs/engines/regex-parser-engine.md
Pike VM: a Thompson simulation extended with thread priorities and capture slots gives leftmost-first (Perl) semantics and capture groups in O(m n) time; each state keeps only the highest-priority thread
Lazy DFA Cache: determinise on demand and cache states; a worst-case input that touches 2**m states forces cache flushes but time stays O(m n) because the NFA simulation fallback bounds the cost per byte (RE2 design)
One-Pass and Bounded Backtracker: for one-pass expressions a simple deterministic walk with captures suffices; the bit-state backtracker visits each (state, position) pair at most once using an m n bit visited set, giving O(m n) time with O(m n) bits memory for small inputs
Memoisation of Backtracking: record failed (node, position) pairs so each is explored once; makes backtracking O(m n) for regular expressions without backreferences or lookaround and is how packrat-style matching and memoising regex engines in recent Java versions work
Static ReDoS Detection: an expression is vulnerable to exponential time iff its NFA has a state with two distinct cycles reading the same word (exponential degree of ambiguity, EDA) and polynomial (degree d) iff it has a chain of d cycles connected by transitions with overlapping labels (IDA); detectable in polynomial time by product construction of the NFA with itself and its triple product (Weideman-Berglund-Watson)
Ambiguity Degree: the degree of ambiguity of an NFA is bounded polynomial (unambiguous = degree 0, finite, polynomial of degree d, or exponential) and decidable in polynomial time (Weber-Seidl); a regex engine is exponential on an input family iff the NFA has exponential ambiguity along it
Leftmost-Longest versus Leftmost-First Semantics: POSIX leftmost-longest submatch semantics require tracking tag lists (Laurikari TNFA, Kuklewicz) at O(m n) extra cost; Perl semantics use priority only; do not mix the two when comparing engines
Backreferences and Lookaround: expressions with backreferences have NP-complete matching and engines must backtrack; limit by a step budget or reject; lookahead and lookbehind of regular patterns can be compiled to automata (intersection with a regular language) while keeping linear matching
Counted Repetition Blowup: a{1000} makes an NFA of 1000 states (or DFA of 10**3 states per counted block); nested counters (a{100}){100} multiply to 10**4 states; counting-set automata (Turonova et al. 2020) avoid unfolding when ambiguity permits
Hybrid Strategies: use prefilters (memchr, Teddy, Aho-Corasick of required literals) to skip to candidate positions before running the automaton, and use bit-parallel Shift-And for patterns of at most 64 states (O(n) per word of states) as a fast path
Multi-Pattern Matching Limits: Aho-Corasick has at most 1 + total length states and O(n + occurrences) matching; dictionaries with 10**6 patterns need compressed (double-array) or bit-sliced layouts to fit cache
Regular Expression Derivatives as Engine: Brzozowski-derivative matching builds the DFA lazily with ACI-normalised expressions and gives linear-time matching with complement and intersection support (Owens-Reppy-Turon); size explosion for derivatives is controlled by smart constructors and measured (a+b)*a(a+b)**k with 2**(k+1) derivative states (machine-checked k = 1..6)

Automata Learning: L-Star, TTT and State Merging:

Angluin L-Star Algorithm: learn the minimal DFA of a regular language using membership queries and equivalence queries with an observation table (S, E, T); closes the table, makes it consistent, conjectures a DFA and refines with counterexample suffixes (Angluin 1987); needs at most n equivalence queries and polynomially many membership queries in n, the alphabet size and the length of the longest counterexample
L-Star Query Counts Checked: in a counterexample-suffix implementation with brute-force equivalence up to length 10 the languages 'k-th from the end is a' for k = 1..4 are learned with states 2, 4, 8, 16, membership queries 5, 19, 44, 101 and equivalence queries 1, 2, 2, 2; a-count modulo 5 is learned with 5 states, 41 membership queries and 2 equivalence queries (machine-computed; counts depend on the implementation)
Rivest-Schapire Counterexample Handling: binary search on the counterexample to find a single distinguishing suffix to add to E, reducing membership queries per counterexample from O(m) to O(log m) and avoiding the consistency check
Kearns-Vazirani and Discrimination Trees: replace the observation table with a classification tree of distinguishing suffixes: O(n) membership queries per state sift and less redundancy than L-Star; the basis of TTT
TTT Algorithm: a discrimination tree with a spanning tree of access sequences and a discriminator trie finalising discriminators (Isberner-Howar-Steffen 2014) gives the best known query and symbol complexity in practice: space O(n) and about O(k n**2 + n log m) membership queries
Equivalence Oracle Approximations: real systems lack a perfect equivalence oracle; use conformance testing (W-method, Wp-method, HSI, random words) with bounded extra states; a PAC guarantee follows from sampling O((1/eps) (ln(1/delta) + ln(number of hypotheses))) random words (Angluin 1988)
Mealy Machine and Register Learning: learn Mealy machines by treating output vectors as the row entries; extensions for symbolic and register automata (Cassel, Howar, Jonsson, Steffen) and for visibly pushdown languages (Isberner)
RPNI Passive Learning: build the prefix tree acceptor from positive and negative examples and merge states in canonical order, keeping the merge when the quotient (determinised by folding) rejects every negative word (Oncina-Garcia 1992); identifies every regular language in the limit from a characteristic sample of size polynomial in the minimal DFA; machine-checked: from all words of length at most 6 labelled by even number of a and even number of b it learns a 4-state DFA consistent with the sample and correct on all words up to length 10
EDSM State Merging: evidence-driven state merging chooses merges by the number of matching labelled states (Lang-Pearlmutter-Price 1998 Abbadingo winner); handles sparse noisy data heuristically and has no identification guarantee
Gold Theorem on Identification: the class of all regular languages cannot be identified in the limit from positive examples alone (Gold 1967); finding the smallest DFA consistent with a sample is NP-hard (Gold 1978; Pitt-Warmuth) and not approximable within polynomial factor
Learning NFAs and Residual Automata: NFAs are not exactly learnable with polynomially many membership and equivalence queries in general but canonical RFSAs can be learned (Denis-Lemay-Terlutte 2004, NL-star); weighted automata learning via Hankel matrix rank (Bergadano-Varricchio, Balle-Mohri) uses the spectral method
Spectral Learning of Weighted Automata: compute the rank-n SVD of the Hankel matrix of word weights and read off operator matrices; consistency with sample complexity polynomial in 1/singular value; used for HMM and PFA (Hsu-Kakade-Zhang 2009)
Learning-Based Testing and Model Inference: learn a model of a black-box system with L-Star variants and model check it (LearnLib, AALpy); report learned model size, queries used and the conformance bound
Recurrent Network Extraction: extract automata from trained recurrent networks by clustering hidden states or by L-Star with the network as teacher (Weiss-Goldberg-Yahav 2018); fidelity is measured on held-out words and the extraction is approximate
Failure Modes of Learning: counterexamples may be insufficiently long or rare so equivalence oracles accept wrong hypotheses; nondeterministic systems break determinism assumptions; large alphabets multiply table size; passive learning overfits sparse samples or merges incorrectly without a characteristic set

Undecidable Questions: Semi-Decision, Bounded and Abstract Methods:

Semi-Decision for r.e. Questions: halting, PCP solvability, CFG non-universality and Diophantine solvability are r.e.: dovetail all candidate witnesses (computations, tile sequences, words, integer tuples) and stop when one is verified; the procedure never terminates on negative instances
Bounded Halting Search: run the machine for a step bound t and report halted, or inconclusive; for small instances this decides busy-beaver-scale questions (the 2024 five-state determination runs 47,176,870 steps for the champion and decides 181,385,789 machines with deciders instead of waiting)
Busy Beaver Decider Pipeline: classify machines by deciders in order of cost: halting within a step bound, cyclers, translated cyclers, bouncers, counters, backward reasoning, finite-automata reduction and halting-segment arguments; the deciders are verified in the proof assistant (Coq proof of S(5) = 47,176,870)
Cycle Detection in Finite Systems: for deterministic finite dynamics (cellular automata on rings, machines with bounded tape) Brent or Floyd cycle detection finds cycle and preperiod with O(1) memory and O(mu + lambda) steps; the cycle structures of Rules 30, 90, 110, 150 and 184 on rings were computed by complete enumeration instead
Translated Cyclers and Tape Pattern Detection: a Turing machine is non-halting if after t steps the same state and tape segment pattern reappear at a shifted head position with the shifted region not yet visited; checkable in O(t) and proves non-halting for most small machines
Proof Certificates for Non-Termination: provide an invariant (a regular set of configurations closed under the step relation and avoiding halting) checkable by an automaton: regular model checking style invariants (finite-automata abstraction of the tape) are checkable in polynomial time
Abstraction by Finite Automata: over-approximate an undecidable language by a regular one (Mohri-Nederhof regular approximation of a CFG, Parikh image, n-gram abstraction) for a sound but incomplete decision; if the approximation excludes the bad language the property holds
Mohri-Nederhof Approximation: a CFG is transformed into a strongly regular grammar by replacing self-embedding recursion with iteration; the result accepts a superset and the automaton size is linear in the grammar size
Parikh Image Abstraction: replace a language by its Parikh image (semilinear, exactly computable for CFL in linear-size Presburger formulas) to decide counting questions on context-free languages exactly while losing order
Bounded Context-Free Inclusion: test L(G1) subset of L(G2) up to length n by exhaustive generation with CYK; a counterexample is certain, success proves only the bound; use random generation by Boltzmann samplers for large n
Intersection Emptiness of CFLs: undecidable; the under-approximation by bounded-context or bounded-phase pushdown systems (visibly pushdown or k-context multi-stack systems) is decidable and finds counterexamples; context-bounded analysis of multi-stack programs is NP-complete in the number of contexts
Well-Structured Systems: for models with a well-quasi-order (Petri nets, lossy channel systems) coverability and termination are decidable by backward reachability (Abdulla et al., Finkel-Schnoebelen) although complexity can be Ackermannian
Petri Net Reachability Fallbacks: reachability is Ackermann-complete; practical tools use the state equation (a necessary condition from linear programming), traps, siphons, partial-order reduction and bounded search before an exact KLMST-style algorithm
Termination Provers for Rewriting and Machines: use ranking functions, polynomial interpretations, dependency pairs and matrix interpretations for automated termination proofs (AProVE, TTT2); proofs exist for most small instances though termination is undecidable in general
Rice Theorem Workarounds: restrict to syntactic subclasses with decidable semantic properties (regular, one-counter, bounded-depth), use sound static analysis with false alarms (abstract interpretation), or dynamic analysis with test generation; each gives a one-sided guarantee
Test Generation for Undecidable Equivalence: for programs and grammars compare outputs on all words up to a bound plus random words; a divergence proves inequivalence and agreement only supports equivalence with a stated bound and confidence

Abstract Interpretation, Widening and Approximation Schemes:

Widening Operator Definition: an operator nabla on an abstract domain with x, y below x nabla y and every ascending chain stabilised by nabla in finitely many steps; guarantees termination of Kleene iteration on infinite-height domains (Cousot-Cousot 1977)
Interval Widening Example: for x := 0; while x < 100: x := x + 1 the ascending iteration gives [0,1], [0,2] and widening after two steps gives [0, inf) in the third iteration (machine-traced), then narrowing with the guard recovers [0, 100]
Narrowing and Threshold Widening: narrowing iterates the abstract function downward from the widened post-fixpoint to regain precision; widening with thresholds (loop bounds, constants from the program) lands on the threshold instead of infinity and often avoids narrowing
Delayed Widening and Unrolling: delay widening for a number of iterations per loop head (and unroll the first iterations) to keep precision on loops with small iteration counts; cost grows linearly in the delay
Octagon and Polyhedra Domains: octagons track constraints x +- y <= c in O(n**3) closure time and O(n**2) memory; convex polyhedra are exponential in the worst case and used with widening for linear relations; choose by variable count (Mine; Cousot-Halbwachs)
Automata Abstraction for Strings and Words: abstract string sets by finite automata with widening operators that merge states by k-bounded suffix or bisimulation equivalences (Bartzis-Bultan, Mohri-Nederhof); widening by state merging on equal k-histories gives termination
Regular Abstraction for Unbounded Data: an infinite set of configurations is abstracted by a regular language; widening by acceleration of transducer iterations or by quotient under k-bounded history (Bouajjani-Habermehl-Vojnar abstract regular model checking)
Cellular Automaton Abstraction: bounding spatiotemporal diagrams by regular languages gives sound over-approximations of reachable configurations for one-dimensional CA and decides finite-horizon questions exactly; for two or more dimensions surjectivity and injectivity remain undecidable (Kari)
Counterexample-Guided Abstraction Refinement: abstract, check, and refine the abstraction by splitting states (predicate abstraction) when a spurious counterexample is found (Clarke-Grumberg-Jha-Lu-Veith 2000); termination not guaranteed because the property may be undecidable
Interpolant-Based Refinement: refine predicate abstraction by Craig interpolants of an infeasible counterexample path (Henzinger-Jhala-Majumdar-McMillan); each refinement eliminates the spurious path and may need an unbounded number of rounds

Context-Free and Parsing Fallbacks:

Valiant and Matrix Multiplication Parsing: cubic CYK is replaced by Boolean matrix multiplication for very long inputs (O(n**2.37) theoretical; practical only above about 10**4 symbols and with Four Russians O(n**3 / log n) speed-up)
Four Russians Speedup: CYK with the method of four Russians reduces the Boolean matrix product cost by a logarithmic factor (Graham-Harrison-Ruzzo bit-vector CYK) at O(n**3 / log n)
GLR with Shared Packed Forest: Tomita's graph-structured stack and Scott-Johnstone RNGLR parse any context-free grammar in O(n**3) worst case with an SPPF of cubic size and near-linear behaviour on grammars close to LR
Earley with Leo's Optimisation: eliminate right-recursion cost by deterministic reduction paths (Leo 1991) to O(n) for LR(k) grammars and O(n**2) for unambiguous ones; the Marpa implementation follows this
Unambiguity Detection: whether a CFG is unambiguous is undecidable, but bounded ambiguity checks by generating all words up to length n (CYK counting of derivations, exact counts for S -> S S \| a give Catalan numbers) and sampling find most ambiguities in practice
Error Recovery and Approximate Parsing: minimum edit distance parsing finds the nearest string in a context-free language in O(\|G\| n**3) time (Aho-Peterson 1972) by adding error productions; for regular languages it is a shortest path in the product automaton in O(n m)
Approximate String Matching with Automata: Levenshtein automata of distance at most d for a pattern of length m have O(m d) states in the NFA and a DFA of size O(m) for fixed d (Schulz-Mihov); intersect with a dictionary automaton to enumerate matches
Probabilistic Parsing Approximations: Viterbi CYK finds the most likely tree in O(\|G\| n**3); beam search and coarse-to-fine pruning reduce practical cost by one to two orders of magnitude with a controlled loss of the exact optimum
Grammar Compression Approximations: the smallest grammar for a string is NP-hard to approximate within 8569/8568; practical algorithms (Sequitur, Re-Pair, LZ78) are within O(log n) of optimal in the worst case (Rytter, Charikar et al. O(log(n / g)))
Pushdown System Over-Approximation: replace a stack by a bounded abstraction of its top k symbols for sound analysis of recursive programs (k-CFA style); precision loss grows with recursion depth

Computability and Complexity Fallbacks:

SAT-Based Search for Small Machines: encode small Turing machine or automaton synthesis problems into SAT with symmetry breaking and bounded runs (busy-beaver-style enumeration with SAT, Heule-Verwer for DFAs); complete only within the stated number of states and steps
Exhaustive Enumeration with Normal Forms: busy beaver searches use tree normal form (generate the transition table lazily, branching only on the first undefined transition reached) which cuts the 6.3e13 five-state machines to hundreds of millions of cases (181,385,789 in the 2024 enumeration)
Approximate Counting and Sampling: counting words accepted by an NFA admits an FPRAS (Arenas et al. 2019); counting parse trees of an ambiguous CFG is #P-hard in general; sampling by Boltzmann or recursive method gives uniform random words in O(n**2) preprocessing for unambiguous grammars
Hashlife and Memoised Simulation: simulate cellular automata of enormous extent by memoising quadtree macrocells so 2**k generations of a regular pattern cost O(k) hash lookups plus sub-block unions; fails on chaotic patterns where the memo has no hits
Bit-Parallel Cellular Automaton Update: pack 64 cells per word and compute a step with shifts and Boolean operations (rule 90 is left shift xor right shift; rule 110 needs only a few word operations); throughput of 10**10 to 10**11 cells per second on a CPU core
Linear Cellular Automata by Polynomial Arithmetic: additive rules advance 2**k steps by squaring the polynomial (1 + x**2) over GF(2) in O(k) multiplications of cyclic polynomials; for Rule 90 on a ring, F**(2**k)(x) = x**(-2**k) + x**(2**k) so 2**k steps is a pair of shifts (machine-consistent with cycle data N = 8: nilpotent)
Cycle and Transient Estimation by Sampling: when the 2**N configuration space is too large estimate period and transient length distributions by random starts with Brent cycle detection and report quantiles; exact structure needs enumeration (N up to about 30)
Randomised Equivalence Testing: test equality of two deterministic automata or weighted automata by random words (Schwartz-Zippel style identity testing of the weight functions over a field) in polynomial time per word
Approximating Kolmogorov Complexity: use real compressors as upper bounds (machine-checked: zlib reduces (01)**2048 to 27 bytes but 4096 pseudo-random bytes to 4107 bytes) and normalised compression distance as a proxy metric; there is no computable lower bound for any specific long string
Complexity Class Heuristics: for NP-hard automata problems (NFA minimisation, shortest synchronising word, DFA consistency) use SAT or ILP encodings and approximation (synchronising word: Eppstein greedy gives O(n**3) length, Cerny conjecture (n-1)**2 is open, best known bound about 7 n**3 / 48 by Shitov)
Cerny Conjecture Status: every n-state synchronising DFA has a reset word of length at most (n-1)**2 (conjecture, tight by Cerny automata); known upper bounds are 0.1654 n**3 (Szykula 2018) and 7 n**3 / 48 (Shitov 2019); finding a shortest reset word is NP-hard and deciding existence is polynomial O(n**2 k)
Hierarchy and Oracle Reasoning: when a problem is hard for one class (PSPACE, EXPTIME) prove membership by a nondeterministic or alternating algorithm and give the matching reduction; mark known conditional lower bounds (ETH, SETH) before spending effort on exact algorithms

Certification, Diagnostics and Failure Modes:

Certificates for Language Inclusion: a counterexample word proves non-inclusion and is checked in linear time; for inclusion a simulation relation (checkable in polynomial time) or an inductive invariant in the pair space is a proof certificate
Certificates for Equivalence: Hopcroft-Karp produces a bisimulation (equivalence relation closed under transitions) that proves equivalence and can be verified independently in near-linear time
Certified Minimality: the minimal DFA is certified by exhibiting pairwise distinguishing words (a distinguishing tree or table) for all state pairs, checkable in O(n**2 k)
Proof Objects for Machine Behaviour: for halting give the run and its length, for non-halting an invariant (regular set or cycle witness); the bbchallenge Coq proof lists the 181,385,789 deciders with certificates
Cross-Checking Methods: run two algorithms with independent code paths (Hopcroft versus Moore versus Brzozowski for minimisation: 0 mismatches on 300 random NFAs; Hopcroft-Karp versus brute force: 3000 of 3000 agree) and compare state counts, language samples and closure identities
Randomised Differential Testing: generate random automata or regular expressions and compare the engine against a reference implementation on all words up to a length bound; for regex engines compare matching results across backtracking, Thompson and derivative-based engines
Interval and Counterexample Validation: validate abstract-interpretation results by concrete execution of the program on sampled inputs inside the claimed abstract values; a concrete value outside the interval falsifies the analysis
Precision Reporting: for approximate analyses state soundness (over or under approximation), the widening and refinement budget, and the false-positive measure on a benchmark
Resource Diagnostics: log explored states, cache hits, frontier size, peak memory and the ratio of antichain size to explored size; a sudden jump in subset sizes signals a determinisation explosion
Failure Mode Table for Exact Operations: complement of an NFA (explosion 2**n), determinisation of reversed automata (Brzozowski blowup), concatenation with large right operand (m 2**n), intersection of many automata (product m1 m2 ... mk), regular expression to DFA (2**m), minimisation of an NFA (PSPACE-complete), CFG equivalence (undecidable)
Failure Mode Table for Heuristics: simulation too coarse (antichains degenerate), SAT encodings too large (cubic in states and sample length), learning with missing counterexamples (wrong but consistent hypothesis), widening without thresholds (overshoots to infinity), BMC bound too small (no counterexample but no proof), packrat memory growth (O(n) per input position and nonterminal)
Stopping Rules and Guarantees: for bounded searches stop at a declared bound and report a one-sided result; for learning stop after the equivalence oracle passes a declared number of random tests with the PAC bound; for approximate counting stop when the confidence interval width meets the target
Reporting Standard: every approximate answer is accompanied by the method, its guarantee class (exact, sound over-approximation, complete under-approximation, bounded, probabilistic), the parameters (bound, number of samples, widening delay) and a counterexample or certificate when one exists
