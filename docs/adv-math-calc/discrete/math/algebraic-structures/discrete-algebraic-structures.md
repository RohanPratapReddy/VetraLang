Scope: Discrete algebraic structures: magmas, semigroups, monoids, quasigroups and loops (small-order counts, Green relations, transformation monoids), finite group theory (Lagrange, Cauchy, Sylow, Hall, Schur-Zassenhaus, nilpotent and solvable groups, p-groups, group counts by order, presentations), a machine-computed table of all groups of order up to 31 with invariants, permutation groups (S_n, A_n, Landau, transitivity, Mathieu groups, Schreier-Sims), simple groups and classification statements with orders, matrix groups over finite fields, group actions and polyhedron colourings, representation theory and character tables of small groups, finite rings and Galois rings, finite fields GF(p**n) with counts, primitive and irreducible polynomial tables, polynomial factorisation, universal algebra and varieties, quaternions, octonions, Cayley-Dickson algebras, Gaussian and Eisenstein structure tables, Coxeter groups, and a final part of fallback and approximation methods (randomised group algorithms, fast polynomial factorisation, index calculus heuristics, character table computation).; finite field element tables (GF(4) to GF(32) antilog, Zech, minimal polynomial, trace, norm, normal basis data), primitive polynomials by degree, irreducible trinomials, subfield lattices, Conway polynomials, group counts and computed invariants of selected groups of orders 32 to 720, class equations, presentations, further character tables, cycle indices and Polya counts, Z/nZ and quotient ring tables, lattice, poset, topology and Boolean function counts, universal algebra varieties and clones, Weyl group data

==================== MAGMAS, SEMIGROUPS, MONOIDS, QUASIGROUPS AND LOOPS ====================

Hierarchy of Algebraic Structures With One Operation:
Magma: a set M with a binary operation M x M -> M and no axiom (also called groupoid in universal algebra); on n elements there are n**(n**2) labelled operation tables, 1, 16, 19683, 4294967296 for n = 1..4, and 1, 10, 3330, 178981952 isomorphism classes for n = 1..4 (n = 2 and 3 machine-checked)
Semigroup: an associative magma; the standard small-order counts up to isomorphism are 1, 5, 24, 188, 1915, 28634, 1627672, 3684030417, 105978177936292 for n = 1..9 (n <= 4 machine-checked by backtracking, larger terms OEIS A027851)
Semigroup Counts Up To Isomorphism and Anti-Isomorphism: 1, 4, 18, 126 for n = 1..4 (machine-checked); labelled associative tables number 1, 8, 113, 3492 for n = 1..4 (machine-checked)
Commutative Semigroup Counts: 1, 3, 12, 58 up to isomorphism for n = 1..4 (machine-checked)
Monoid: a semigroup with a two-sided identity e (unique); monoids up to isomorphism for n = 1..9 number 1, 2, 7, 35, 228, 2237, 31559, 1668997, 3685886630 (n <= 4 machine-checked, remaining terms OEIS A058129); labelled monoid tables 1, 4, 33, 624 for n = 1..4 (machine-checked)
Group: a monoid in which every element has a two-sided inverse; equivalently a semigroup with a left identity and left inverses, or a nonempty set with a*b**-1 closure (one-step subgroup test), or a quasigroup that is associative
Quasigroup: a magma in which a*x = b and y*a = b have unique solutions for all a, b (division operations); the multiplication table is a Latin square, so labelled quasigroups of order n number 1, 2, 12, 576, 161280, 812851200, 61479419904000 for n = 1..7 (n <= 5 machine-checked, terms OEIS A002860)
Quasigroup Isomorphism Counts: 1, 1, 5, 35, 1411, 1130531, 12198455835 isomorphism classes for n = 1..7 (n <= 4 machine-checked, OEIS A057991)
Loop: a quasigroup with an identity element; loops of order n up to isomorphism number 1, 1, 1, 2, 6, 109, 23746, 106228849 for n = 1..8 (n <= 5 machine-checked, OEIS A057771); the unique loops of order <= 3 are groups, order 4 has 2 (both groups), order 5 has 6 (one group, five non-associative)
Isotopy and Isomorphism: two quasigroups are isotopic when related by three bijections (alpha, beta, gamma) with gamma(x*y) = alpha(x) o beta(y); every quasigroup is isotopic to a loop (Albert), and an isotope of a group that is a group is isomorphic to it
Latin Square Reduced Counts: reduced Latin squares (first row and first column in natural order) of order n number 1, 1, 1, 4, 56, 9408, 16942080 for n = 1..7, and L(n) = n! * (n-1)! * R(n) gives the labelled count
Moufang Loop: a loop satisfying z*(x*(z*y)) = ((z*x)*z)*y; the smallest non-associative Moufang loop has order 12, Moufang loops are diassociative (Moufang theorem), and the unit octonions form a Moufang loop of infinite order
Latin Squares and Group Tables: the Cayley table of a group of order n is a Latin square; a Latin square is the table of a group iff it satisfies the quadrangle (Brandt) criterion
Semilattice and Band: a commutative idempotent semigroup is a semilattice (a partial order with meets); an idempotent semigroup is a band; a normal band satisfies axyb = ayxb; free bands are finite on finitely many generators (Green-Rees)
Cancellative Semigroup: a*c = b*c implies a = b and c*a = c*b implies a = b; every finite cancellative semigroup is a group, and every commutative cancellative semigroup embeds in a group (its quotient group)
Regular and Inverse Semigroups: S is regular if for every a there is x with a*x*a = a; inverse if x is unique (idempotents commute); the Vagner-Preston theorem says every inverse semigroup embeds in the symmetric inverse monoid I_n of partial injections
Cayley Theorem for Semigroups: every semigroup embeds in the full transformation monoid T_X on some set X (take X = S with an adjoined identity), and every finite monoid of order n embeds in T_n
Full Transformation Monoid: T_n has n**n elements, is generated by a transposition, an n-cycle and one idempotent of rank n-1 (three generators), and has |T_n| = n**n, rank classes counted by Stirling numbers: the number of maps of image size k is S(n,k)*n!/(n-k)!
Symmetric Inverse Monoid: I_n of partial bijections has sum_(k=0..n) C(n,k)**2 * k! elements, 1, 2, 7, 34, 209, 1546 for n = 0..5 (A002720), and is generated by the symmetric group and one partial identity
Green Relations: a L b iff S1*a = S1*b, a R b iff a*S1 = b*S1, H = L intersect R, D = L o R = R o L, J iff S1*a*S1 = S1*b*S1; in a finite semigroup D = J, and every H-class of a regular D-class that contains an idempotent is a group
Green Lemma: if a R b via b = a*s and a = b*t then right multiplication by s is a bijection from the L-class of a onto the L-class of b, and all H-classes in one D-class have the same size
Rees Matrix Semigroup: a completely simple semigroup is isomorphic to M[G; I, J; P] with product (i,g,j)*(k,h,l) = (i, g*p_(jk)*h, l) (Rees theorem); the Rees quotient S/I collapses an ideal I to a zero
Krohn-Rhodes Theorem: every finite semigroup divides an iterated wreath product of finite simple groups and the three-element flip-flop monoid U_2; the minimal number of group levels is the Krohn-Rhodes complexity, whose general computability is a known open problem
Free Monoid and Free Semigroup: the free monoid A* on an alphabet of size k has k**n words of length n, is cancellative, and every submonoid generated by words has a unique minimal generating set in the sense of the defect theorem; its homomorphic images are exactly the finitely generated monoids
Syntactic Monoid: the transition monoid of the minimal DFA of a regular language L; L is star-free iff its syntactic monoid is aperiodic (Schutzenberger), and L is regular iff the syntactic monoid is finite (see Automata catalog)
Free Band Sizes: the free band on k generators is finite (Green-Rees, Birkhoff-Fine), with 1, 6, 159, 332380, 2751884514766 elements for k = 1..5
Monoid of Matrices: n x n matrices over a finite field GF(q) form a monoid of order q**(n**2) whose group of units is GL(n,q) with q**(n(n-1)/2)*prod_(k=1..n)(q**k-1) elements


==================== GROUP THEORY FOUNDATIONS: SUBGROUPS, QUOTIENTS, ORDERS AND STRUCTURE THEOREMS ====================

Basic Constructions and Counting Theorems:
Lagrange Theorem: for a finite group G and subgroup H, abs(G) = abs(H)*[G:H]; hence the order of every element and of every subgroup divides abs(G); the converse fails (A4 of order 12 has no subgroup of order 6)
Element Order Facts: ord(g**k) = ord(g)/gcd(ord(g),k); ord(g*h) = ord(g)*ord(h) when g and h commute and gcd(ord(g),ord(h)) = 1; in an abelian group ord(g*h) divides lcm(ord(g),ord(h)); ord(g) = ord(x*g*x**-1)
Cauchy Theorem: if a prime p divides abs(G) then G has an element of order p; the number of solutions of x**p = 1 is a multiple of p (Frobenius, 1895) and the number of elements of order p is -1 mod p
Frobenius Theorem on Solutions of x**n = 1: if n divides abs(G) the number of solutions of x**n = 1 in G is a multiple of n (conjecture of Frobenius that exactly n solutions implies they form a subgroup was proved using the classification)
Index Two Subgroups: a subgroup of index 2 is normal; the smallest prime p dividing abs(G) has the property that every subgroup of index p is normal
Product Formula for Subgroups: abs(H*K) = abs(H)*abs(K)/abs(H intersect K) for subgroups H, K (H*K is a subgroup iff H*K = K*H); and [G : H intersect K] <= [G:H]*[G:K] (Poincare)
Class Equation: abs(G) = abs(Z(G)) + sum over noncentral class representatives of [G : C_G(g)] (each index > 1 divides abs(G)); p-groups with p**n elements have nontrivial center
Counting Conjugacy Classes: the number of conjugacy classes k(G) = (1/abs(G))*sum_(g) abs(C_G(g)) = number of commuting pairs divided by abs(G); the probability that two random elements commute is k(G)/abs(G) <= 5/8 for non-abelian G (attained by D4 and Q8)
Commuting Probability Bound: for G non-abelian cp(G) = k(G)/abs(G) <= 5/8 with equality exactly when G/Z(G) is Z2 x Z2
Number of Subgroups of Cyclic Group: Z_n has tau(n) subgroups, one for each divisor d of n, with phi(d) generators of the subgroup of order d; the number of elements of order d in Z_n is phi(d) for d dividing n
Sum of Totients: sum_(d divides n) phi(d) = n, the counting of elements of Z_n by order; a finite group of order n is cyclic iff it has at most d elements satisfying x**d = 1 for every d dividing n
Gauss Product of Orders: in a finite abelian group the number of elements of order dividing d is the product over primes p of p**(min over the invariant factors); the exponent equals the maximal element order and divides abs(G); abelian groups have elements of every order dividing the exponent
Exponent and Order: exp(G) = lcm of element orders; exp(G) divides abs(G) and abs(G) divides exp(G)**d(G) where d(G) is the minimal number of generators; for abelian G exp(G) = abs(G) iff G is cyclic
Homomorphism Theorems: first isomorphism theorem G/ker(f) = im(f); second (diamond) theorem H/(H intersect N) = HN/N for N normal; third theorem (G/N)/(M/N) = G/M; correspondence theorem gives a lattice isomorphism between subgroups of G containing N and subgroups of G/N
Zassenhaus Butterfly and Jordan-Holder: any two subnormal series of G have isomorphic refinements; any two composition series of a finite group have the same length and the same multiset of simple factors (Jordan-Holder), though the group is not determined by its factors
Composition Factors: abs(G) is the product of the orders of its composition factors; solvable groups have only cyclic prime-order factors (Hall, Feit-Thompson: every odd order group is solvable); A5 of order 60 is the smallest non-solvable group
Simple Groups Facts: the smallest non-abelian simple group is A5 of order 60; abelian simple groups are exactly Z_p for p prime; a simple group of order n > 1 with a subgroup of index k < n embeds in A_k (embedding into S_k with image in A_k)
Burnside p**a*q**b Theorem: every group of order p**a*q**b (p and q primes) is solvable; consequently a non-abelian simple group has order divisible by at least three distinct primes
Feit-Thompson Theorem: every finite group of odd order is solvable (255 pages, 1963); hence every non-abelian finite simple group has even order and contains an involution
Solvable Group Characterisations: finite G is solvable iff it has a subnormal series with cyclic factors of prime order, iff its derived series reaches 1, iff it has a Hall pi-subgroup for every set of primes pi (P. Hall), iff every chief factor is elementary abelian
Hall Theorem: a solvable group has Hall pi-subgroups for every set pi of primes, any two of which are conjugate, and every pi-subgroup lies in a Hall pi-subgroup; Hall's converse: if a group has a Sylow system it is solvable
Derived Series and Lower Central Series: G' = [G,G], G^(k+1) = (G^(k))'; gamma_1 = G, gamma_(k+1) = [gamma_k, G]; G is solvable iff G^(k) = 1 for some k and nilpotent iff gamma_k = 1 for some k; nilpotent implies solvable, S3 shows the converse fails
Nilpotent Group Characterisations: a finite group is nilpotent iff it is the direct product of its Sylow subgroups, iff every Sylow subgroup is normal, iff every maximal subgroup is normal, iff elements of coprime order commute, iff the upper central series reaches G
p-Group Facts: a group of order p**n has nontrivial center, has a normal subgroup of every order p**k (k <= n), is nilpotent, and has p**n >= p**(d(G)) with d(G) the minimal generator count; groups of order p**2 are abelian
Burnside Basis Theorem: for a p-group P, the Frattini quotient P/Phi(P) is an elementary abelian p-group of rank d(P), and a set generates P iff its image spans P/Phi(P); a p-group has d(P) generators precisely when d(P) is the rank of P/Phi(P)
Frattini Subgroup: Phi(G) is the intersection of the maximal subgroups, equals the set of non-generators, is nilpotent when G is finite, and G is nilpotent iff G' is contained in Phi(G)
Fitting Subgroup: Fit(G) is the largest normal nilpotent subgroup; for solvable G, C_G(Fit(G)) is contained in Fit(G); and the generalized Fitting subgroup F*(G) satisfies C_G(F*(G)) <= F*(G) for every finite group
Schur-Zassenhaus Theorem: if N is a normal Hall subgroup of G (gcd(abs(N),[G:N]) = 1) then G = N semidirect H for a complement H, and all complements are conjugate when N or G/N is solvable (always true by Feit-Thompson)
Extension Problem: extensions of N by Q with abelian kernel A correspond to H**2(Q,A) for the given action; split extensions correspond to the zero class; central extensions of Q by A are classified by H**2(Q,A) with trivial action
Schur Multiplier: M(G) = H_2(G,Z) is finite; M(Z_n) = 1, M(Z_m x Z_n) = Z_gcd(m,n), M(S_n) = Z_2 for n >= 4, M(A_n) = Z_2 for n >= 4 except M(A6) = M(A7) = Z_6, M(Q8) = 1, M(D_n) = Z_2 for n even and 1 for n odd
Holder Theorem on Orders: squarefree order n has only metacyclic groups, and there is a single group of order n iff gcd(n, phi(n)) = 1 (cyclic numbers n: 1, 2, 3, 5, 7, 11, 13, 15, 17, 19, 23, 29, 31, 33, 35, ...)
Groups of Order pq: for primes p < q there is one group (cyclic) unless p divides q-1, in which case there are exactly two, Z_pq and the non-abelian Z_q semidirect Z_p; for p = 2 this is the dihedral group D_q
Groups of Order p**2 and p**3: order p**2 gives Z_(p**2) and Z_p x Z_p; order p**3 gives 5 groups for p = 2 (Z8, Z4 x Z2, Z2**3, D4, Q8) and 5 groups for odd p (three abelian, the Heisenberg group of exponent p and the group of exponent p**2)
Groups of Order p**4: 14 groups for p = 2 (5 abelian, 9 non-abelian) and 15 groups for odd p (p >= 5; and for p = 3 also 15)
Number of Groups of Order p**n: p**((2/27)*n**3 + O(n**(8/3))) (Higman-Sims for the lower bound, Newman-Seress for the upper bound), so almost all groups of order <= N are 2-groups (the number of groups of order 2**n is 1, 1, 2, 5, 14, 51, 267, 2328, 56092, 10494213, 49487365422 for n = 0..10)
Groups of Order 1024 and 2048: 49487365422 groups of order 1024 (more than 99 percent of all groups of order <= 2000) and, after Conway-Dietrich-O'Brien, at least 1774274116992170 of order 2048 of exponent-2 class 2
Number of Groups of Order n: the sequence begins 1, 1, 1, 2, 1, 2, 1, 5, 2, 2, 1, 5, 1, 2, 1, 14, 1, 5, 1, 5, 2, 2, 1, 15, 2, 2, 5, 4, 1, 4, 1, 51 (OEIS A000001), with a(n) = 1 exactly for the cyclic numbers and a(60) = 13, a(64) = 267, a(96) = 231, a(128) = 2328, a(256) = 56092, a(1024) = 49487365422
Groups of Order 36, 48, 72, 96, 120, 144, 192: 14, 52, 50, 231, 47, 197, 1543 groups respectively (Hans-Ulrich Besche, Bettina Eick, Eamonn O'Brien small group library)
Isomorphism Invariants of Finite Groups: order, number and sizes of conjugacy classes, element order statistics, center size, derived subgroup size, subgroup lattice shape; non-isomorphic groups with identical character tables exist (D4 and Q8, and groups of order 3**3 = 27 with the Heisenberg pair)
Groups With Identical Element Orders: the two non-abelian groups of order p**3 have the same character degrees; two groups of order 16 can share all of order, class count and center size but differ in element orders
Complete Groups: a group with trivial center and only inner automorphisms; Sn is complete for n != 2, 6; Aut(S6) has order 1440 and Out(S6) = Z2 (the exotic outer automorphism swaps 3-cycles with products of three transpositions)
Holomorph and Automorphism Groups: Aut(Z_n) = (Z/nZ)* of order phi(n); Aut(Z_p**k) is cyclic of order p**(k-1)*(p-1) for odd p; Aut(Z_2**k) = Z_2 x Z_(2**(k-2)) for k >= 3; Aut(Z_p**n) = GL(n,p); Aut(S_n) = S_n for n != 2, 6; Aut(D_n) has order n*phi(n) for n >= 3
Inner Automorphisms and Center: Inn(G) = G/Z(G); a group G with G/Z(G) cyclic is abelian; if G/Z(G) is Z2 x Z2 then G is non-abelian with k(G)/abs(G) = 5/8 (D4, Q8, groups of order 16 with specific center)
Wreath Product: A wr B (regular action) has order abs(A)**abs(B)*abs(B); Z_p wr Z_p is the Sylow p-subgroup of S_(p**2) and iterated wreath products give Sylow p-subgroups of S_(p**n) of order p**((p**n-1)/(p-1))
Sylow Subgroups of Symmetric Groups: the Sylow p-subgroup of S_n has order p**e with e = (n - s_p(n))/(p-1), where s_p is the base-p digit sum (Legendre formula), and it is a direct product of iterated wreath products by the base-p digits of n
Direct Products and Semidirect Products: the order is the product; N x| H with homomorphism phi: H -> Aut(N) is the direct product iff phi is trivial; Dn = Z_n x| Z_2 (inversion), the holomorph Hol(N) = N x| Aut(N), the affine group AGL(1,q) = F_q x| F_q*
Group Presentations: G = <S | R> is the quotient of the free group F(S) by the normal closure of R; the word problem and isomorphism problem for finitely presented groups are undecidable (Novikov-Boone, Adian-Rabin) but decidable for finite groups given in permutation form
Todd-Coxeter Coset Enumeration: enumerates cosets of a subgroup H = <h_1,...,h_m> in G = <S | R> with finite index; terminates when [G:H] is finite but no recursive bound on the table size exists (proved by the undecidability of the word problem), and in practice HLT and Felsch strategies handle index up to about 10**7
Dihedral Group D_n: order 2n, presentation <r, s | r**n = s**2 = (s*r)**2 = 1>, n rotations and n reflections, centre of order 2 for n even and 1 for n odd, k(D_n) = (n+3)/2 for n odd and (n+6)/2 for n even; non-abelian for n >= 3 (machine-checked classes and centres for n <= 15)
Dicyclic Group Dic_n: order 4n, presentation <a, x | a**(2n) = 1, x**2 = a**n, x*a*x**-1 = a**-1>, Dic_2 = Q8, Dic_n has a unique involution a**n, k(Dic_n) = n+3, and Dic_n is the unique non-cyclic group of order 4n with a cyclic subgroup of index 2 and a unique involution when n is a power of 2 (generalised quaternion)
Quaternion Group Q8: {+-1, +-i, +-j, +-k} with i**2 = j**2 = k**2 = i*j*k = -1, order 8, centre {+-1}, all six non-central elements of order 4, all subgroups normal (Hamiltonian group), Aut(Q8) = S4 of order 24
Hamiltonian Groups: a non-abelian group in which every subgroup is normal; they are exactly Q8 x Z_2**n x A with A abelian of odd order (Dedekind-Baer)
Generalised Quaternion and Semidihedral and Modular Groups: the groups of order 2**n (n >= 4) with a cyclic subgroup of index 2 are Z_(2**n), D_(2**(n-1)), Q_(2**n), the semidihedral SD_(2**n) = <a,b | a**(2**(n-1)) = b**2 = 1, b*a*b = a**(2**(n-2)-1)> and the modular M_(2**n) with b*a*b = a**(2**(n-2)+1); n = 4 gives the 5 groups of order 16 with an element of order 8
Frobenius Group: a transitive permutation group in which no nonidentity element fixes more than one point and some nonidentity element fixes a point; G = K x| H with kernel K nilpotent (Thompson) and complement H; |H| divides |K|-1; examples AGL(1,q), A4, S3, D_n (n odd), the group Z7 x| Z3 of order 21
Frobenius Complements: finite groups acting freely and fixed-point-freely on a nonzero vector; Sylow subgroups are cyclic or generalised quaternion, and the abelian Frobenius complements are cyclic; SL(2,5) is the smallest non-solvable complement
Burnside Transfer Theorem: if a Sylow p-subgroup P lies in the centre of its normaliser then G has a normal p-complement; consequently if the Sylow 2-subgroup is cyclic G has a normal 2-complement, and groups of squarefree order are solvable
Frobenius Normal p-Complement Theorem: G has a normal p-complement iff N_G(Q)/C_G(Q) is a p-group for every nontrivial p-subgroup Q
Gaschutz Theorem: if A is an abelian normal p-subgroup of G contained in a Sylow subgroup P, then A has a complement in G iff A has a complement in P; Maschke theorem for the modular case
Maschke Theorem: the group algebra K[G] over a field K is semisimple iff the characteristic of K does not divide abs(G); hence complex representations of finite groups are completely reducible


==================== SMALL GROUPS: ORDERS 1 TO 31 WITH MACHINE-COMPUTED INVARIANTS ====================

Table of Small Groups by Order:


| group | invariants |
|---|---|
| **Order 1** | |
| C1 | abelian, classes 1, centre 1, derived 1, subgroups 1 (1 normal), exponent 1, elements by order {1:1}, abs(Aut) 1 |
| **Order 2** | |
| C2 | abelian, classes 2, centre 2, derived 1, subgroups 2 (2 normal), exponent 2, elements by order {1:1,2:1}, abs(Aut) 1 |
| **Order 3** | |
| C3 | abelian, classes 3, centre 3, derived 1, subgroups 2 (2 normal), exponent 3, elements by order {1:1,3:2}, abs(Aut) 2 |
| **Order 4** | |
| C4 | abelian, classes 4, centre 4, derived 1, subgroups 3 (3 normal), exponent 4, elements by order {1:1,2:1,4:2}, abs(Aut) 2 |
| C2xC2 | abelian, classes 4, centre 4, derived 1, subgroups 5 (5 normal), exponent 2, elements by order {1:1,2:3}, abs(Aut) 6 |
| **Order 5** | |
| C5 | abelian, classes 5, centre 5, derived 1, subgroups 2 (2 normal), exponent 5, elements by order {1:1,5:4}, abs(Aut) 4 |
| **Order 6** | |
| C6 | abelian, classes 6, centre 6, derived 1, subgroups 4 (4 normal), exponent 6, elements by order {1:1,2:1,3:2,6:2}, abs(Aut) 2 |
| S3 | non-abelian, classes 3, centre 1, derived 3, subgroups 6 (3 normal), exponent 6, elements by order {1:1,2:3,3:2}, abs(Aut) 6 |
| **Order 7** | |
| C7 | abelian, classes 7, centre 7, derived 1, subgroups 2 (2 normal), exponent 7, elements by order {1:1,7:6}, abs(Aut) 6 |
| **Order 8** | |
| C8 | abelian, classes 8, centre 8, derived 1, subgroups 4 (4 normal), exponent 8, elements by order {1:1,2:1,4:2,8:4}, abs(Aut) 4 |
| C4xC2 | abelian, classes 8, centre 8, derived 1, subgroups 8 (8 normal), exponent 4, elements by order {1:1,2:3,4:4}, abs(Aut) 8 |
| C2^3 | abelian, classes 8, centre 8, derived 1, subgroups 16 (16 normal), exponent 2, elements by order {1:1,2:7}, abs(Aut) 168 |
| D4 | non-abelian, classes 5, centre 2, derived 2, subgroups 10 (6 normal), exponent 4, elements by order {1:1,2:5,4:2}, abs(Aut) 8 |
| Q8 | non-abelian, classes 5, centre 2, derived 2, subgroups 6 (6 normal), exponent 4, elements by order {1:1,2:1,4:6}, abs(Aut) 24 |
| **Order 9** | |
| C9 | abelian, classes 9, centre 9, derived 1, subgroups 3 (3 normal), exponent 9, elements by order {1:1,3:2,9:6}, abs(Aut) 6 |
| C3^2 | abelian, classes 9, centre 9, derived 1, subgroups 6 (6 normal), exponent 3, elements by order {1:1,3:8}, abs(Aut) 48 |
| **Order 10** | |
| C10 | abelian, classes 10, centre 10, derived 1, subgroups 4 (4 normal), exponent 10, elements by order {1:1,2:1,5:4,10:4}, abs(Aut) 4 |
| D5 | non-abelian, classes 4, centre 1, derived 5, subgroups 8 (3 normal), exponent 10, elements by order {1:1,2:5,5:4}, abs(Aut) 20 |
| **Order 11** | |
| C11 | abelian, classes 11, centre 11, derived 1, subgroups 2 (2 normal), exponent 11, elements by order {1:1,11:10}, abs(Aut) 10 |
| **Order 12** | |
| C12 | abelian, classes 12, centre 12, derived 1, subgroups 6 (6 normal), exponent 12, elements by order {1:1,2:1,3:2,4:2,6:2,12:4}, abs(Aut) 4 |
| C6xC2 | abelian, classes 12, centre 12, derived 1, subgroups 10 (10 normal), exponent 6, elements by order {1:1,2:3,3:2,6:6}, abs(Aut) 12 |
| A4 | non-abelian, classes 4, centre 1, derived 4, subgroups 10 (3 normal), exponent 6, elements by order {1:1,2:3,3:8}, abs(Aut) 24 |
| D6 | non-abelian, classes 6, centre 2, derived 3, subgroups 16 (7 normal), exponent 6, elements by order {1:1,2:7,3:2,6:2}, abs(Aut) 12 |
| Dic3 | non-abelian, classes 6, centre 2, derived 3, subgroups 8 (5 normal), exponent 12, elements by order {1:1,2:1,3:2,4:6,6:2}, abs(Aut) 12 |
| **Order 13** | |
| C13 | abelian, classes 13, centre 13, derived 1, subgroups 2 (2 normal), exponent 13, elements by order {1:1,13:12}, abs(Aut) 12 |
| **Order 14** | |
| C14 | abelian, classes 14, centre 14, derived 1, subgroups 4 (4 normal), exponent 14, elements by order {1:1,2:1,7:6,14:6}, abs(Aut) 6 |
| D7 | non-abelian, classes 5, centre 1, derived 7, subgroups 10 (3 normal), exponent 14, elements by order {1:1,2:7,7:6}, abs(Aut) 42 |
| **Order 15** | |
| C15 | abelian, classes 15, centre 15, derived 1, subgroups 4 (4 normal), exponent 15, elements by order {1:1,3:2,5:4,15:8}, abs(Aut) 8 |
| **Order 16** | |
| C16 | abelian, classes 16, centre 16, derived 1, subgroups 5 (5 normal), exponent 16, elements by order {1:1,2:1,4:2,8:4,16:8}, abs(Aut) 8 |
| C8xC2 | abelian, classes 16, centre 16, derived 1, subgroups 11 (11 normal), exponent 8, elements by order {1:1,2:3,4:4,8:8}, abs(Aut) 16 |
| C4xC4 | abelian, classes 16, centre 16, derived 1, subgroups 15 (15 normal), exponent 4, elements by order {1:1,2:3,4:12}, abs(Aut) 96 |
| C4xC2^2 | abelian, classes 16, centre 16, derived 1, subgroups 27 (27 normal), exponent 4, elements by order {1:1,2:7,4:8}, abs(Aut) 192 |
| C2^4 | abelian, classes 16, centre 16, derived 1, subgroups 67 (67 normal), exponent 2, elements by order {1:1,2:15}, abs(Aut) 20160 |
| D8 | non-abelian, classes 7, centre 2, derived 4, subgroups 19 (7 normal), exponent 8, elements by order {1:1,2:9,4:2,8:4}, abs(Aut) 32 |
| Q16 | non-abelian, classes 7, centre 2, derived 4, subgroups 11 (7 normal), exponent 8, elements by order {1:1,2:1,4:10,8:4}, abs(Aut) 32 |
| SD16 | non-abelian, classes 7, centre 2, derived 4, subgroups 15 (7 normal), exponent 8, elements by order {1:1,2:5,4:6,8:4}, abs(Aut) 16 |
| M16 | non-abelian, classes 10, centre 4, derived 2, subgroups 11 (9 normal), exponent 8, elements by order {1:1,2:3,4:4,8:8}, abs(Aut) 16 |
| C4:C4 | non-abelian, classes 10, centre 4, derived 2, subgroups 15 (11 normal), exponent 4, elements by order {1:1,2:3,4:12}, abs(Aut) 32 |
| C2^2:C4 | non-abelian, classes 10, centre 4, derived 2, subgroups 23 (11 normal), exponent 4, elements by order {1:1,2:7,4:8}, abs(Aut) 32 |
| D4xC2 | non-abelian, classes 10, centre 4, derived 2, subgroups 35 (19 normal), exponent 4, elements by order {1:1,2:11,4:4}, abs(Aut) 64 |
| Q8xC2 | non-abelian, classes 10, centre 4, derived 2, subgroups 19 (19 normal), exponent 4, elements by order {1:1,2:3,4:12}, abs(Aut) 192 |
| C4oD4 | non-abelian, classes 10, centre 4, derived 2, subgroups 23 (17 normal), exponent 4, elements by order {1:1,2:7,4:8}, abs(Aut) 48 |
| **Order 17** | |
| C17 | abelian, classes 17, centre 17, derived 1, subgroups 2 (2 normal), exponent 17, elements by order {1:1,17:16}, abs(Aut) 16 |
| **Order 18** | |
| C18 | abelian, classes 18, centre 18, derived 1, subgroups 6 (6 normal), exponent 18, elements by order {1:1,2:1,3:2,6:2,9:6,18:6}, abs(Aut) 6 |
| C6xC3 | abelian, classes 18, centre 18, derived 1, subgroups 12 (12 normal), exponent 6, elements by order {1:1,2:1,3:8,6:8}, abs(Aut) 48 |
| D9 | non-abelian, classes 6, centre 1, derived 9, subgroups 16 (4 normal), exponent 18, elements by order {1:1,2:9,3:2,9:6}, abs(Aut) 54 |
| S3xC3 | non-abelian, classes 9, centre 3, derived 3, subgroups 14 (6 normal), exponent 6, elements by order {1:1,2:3,3:8,6:6}, abs(Aut) 12 |
| C3^2:C2 | non-abelian, classes 6, centre 1, derived 9, subgroups 28 (7 normal), exponent 6, elements by order {1:1,2:9,3:8}, abs(Aut) 432 |
| **Order 19** | |
| C19 | abelian, classes 19, centre 19, derived 1, subgroups 2 (2 normal), exponent 19, elements by order {1:1,19:18}, abs(Aut) 18 |
| **Order 20** | |
| C20 | abelian, classes 20, centre 20, derived 1, subgroups 6 (6 normal), exponent 20, elements by order {1:1,2:1,4:2,5:4,10:4,20:8}, abs(Aut) 8 |
| C10xC2 | abelian, classes 20, centre 20, derived 1, subgroups 10 (10 normal), exponent 10, elements by order {1:1,2:3,5:4,10:12}, abs(Aut) 24 |
| D10 | non-abelian, classes 8, centre 2, derived 5, subgroups 22 (7 normal), exponent 10, elements by order {1:1,2:11,5:4,10:4}, abs(Aut) 40 |
| Dic5 | non-abelian, classes 8, centre 2, derived 5, subgroups 10 (5 normal), exponent 20, elements by order {1:1,2:1,4:10,5:4,10:4}, abs(Aut) 40 |
| F20 | non-abelian, classes 5, centre 1, derived 5, subgroups 14 (4 normal), exponent 20, elements by order {1:1,2:5,4:10,5:4}, abs(Aut) 20 |
| **Order 21** | |
| C21 | abelian, classes 21, centre 21, derived 1, subgroups 4 (4 normal), exponent 21, elements by order {1:1,3:2,7:6,21:12}, abs(Aut) 12 |
| C7:C3 | non-abelian, classes 5, centre 1, derived 7, subgroups 10 (3 normal), exponent 21, elements by order {1:1,3:14,7:6}, abs(Aut) 42 |
| **Order 22** | |
| C22 | abelian, classes 22, centre 22, derived 1, subgroups 4 (4 normal), exponent 22, elements by order {1:1,2:1,11:10,22:10}, abs(Aut) 10 |
| D11 | non-abelian, classes 7, centre 1, derived 11, subgroups 14 (3 normal), exponent 22, elements by order {1:1,2:11,11:10}, abs(Aut) 110 |
| **Order 23** | |
| C23 | abelian, classes 23, centre 23, derived 1, subgroups 2 (2 normal), exponent 23, elements by order {1:1,23:22}, abs(Aut) 22 |
| **Order 24** | |
| C24 | abelian, classes 24, centre 24, derived 1, subgroups 8 (8 normal), exponent 24, elements by order {1:1,2:1,3:2,4:2,6:2,8:4,12:4,24:8}, abs(Aut) 8 |
| C12xC2 | abelian, classes 24, centre 24, derived 1, subgroups 16 (16 normal), exponent 12, elements by order {1:1,2:3,3:2,4:4,6:6,12:8}, abs(Aut) 16 |
| C6xC2^2 | abelian, classes 24, centre 24, derived 1, subgroups 32 (32 normal), exponent 6, elements by order {1:1,2:7,3:2,6:14}, abs(Aut) 336 |
| S4 | non-abelian, classes 5, centre 1, derived 12, subgroups 30 (4 normal), exponent 12, elements by order {1:1,2:9,3:8,4:6}, abs(Aut) 24 |
| SL(2,3) | non-abelian, classes 7, centre 2, derived 8, subgroups 15 (4 normal), exponent 12, elements by order {1:1,2:1,3:8,4:6,6:8}, abs(Aut) 24 |
| D12 | non-abelian, classes 9, centre 2, derived 6, subgroups 34 (9 normal), exponent 12, elements by order {1:1,2:13,3:2,4:2,6:2,12:4}, abs(Aut) 48 |
| Dic6 | non-abelian, classes 9, centre 2, derived 6, subgroups 18 (9 normal), exponent 12, elements by order {1:1,2:1,3:2,4:14,6:2,12:4}, abs(Aut) 48 |
| C3:C8 | non-abelian, classes 12, centre 4, derived 3, subgroups 10 (7 normal), exponent 24, elements by order {1:1,2:1,3:2,4:2,6:2,8:12,12:4}, abs(Aut) 24 |
| C3xD4 | non-abelian, classes 15, centre 6, derived 2, subgroups 20 (12 normal), exponent 12, elements by order {1:1,2:5,3:2,4:2,6:10,12:4}, abs(Aut) 16 |
| C3xQ8 | non-abelian, classes 15, centre 6, derived 2, subgroups 12 (12 normal), exponent 12, elements by order {1:1,2:1,3:2,4:6,6:2,12:12}, abs(Aut) 48 |
| C4xS3 | non-abelian, classes 12, centre 4, derived 3, subgroups 26 (11 normal), exponent 12, elements by order {1:1,2:7,3:2,4:8,6:2,12:4}, abs(Aut) 24 |
| C2xA4 | non-abelian, classes 8, centre 2, derived 4, subgroups 26 (6 normal), exponent 6, elements by order {1:1,2:7,3:8,6:8}, abs(Aut) 24 |
| C2xDic3 | non-abelian, classes 12, centre 4, derived 3, subgroups 22 (13 normal), exponent 12, elements by order {1:1,2:3,3:2,4:12,6:6}, abs(Aut) 48 |
| C3:D4 | non-abelian, classes 9, centre 2, derived 6, subgroups 30 (9 normal), exponent 12, elements by order {1:1,2:9,3:2,4:6,6:6}, abs(Aut) 24 |
| C2^2xS3 | non-abelian, classes 12, centre 4, derived 3, subgroups 54 (21 normal), exponent 6, elements by order {1:1,2:15,3:2,6:6}, abs(Aut) 144 |
| **Order 25** | |
| C25 | abelian, classes 25, centre 25, derived 1, subgroups 3 (3 normal), exponent 25, elements by order {1:1,5:4,25:20} |
| C5^2 | abelian, classes 25, centre 25, derived 1, subgroups 8 (8 normal), exponent 5, elements by order {1:1,5:24} |
| **Order 26** | |
| C26 | abelian, classes 26, centre 26, derived 1, subgroups 4 (4 normal), exponent 26, elements by order {1:1,2:1,13:12,26:12} |
| D13 | non-abelian, classes 8, centre 1, derived 13, subgroups 16 (3 normal), exponent 26, elements by order {1:1,2:13,13:12} |
| **Order 27** | |
| C27 | abelian, classes 27, centre 27, derived 1, subgroups 4 (4 normal), exponent 27, elements by order {1:1,3:2,9:6,27:18} |
| C9xC3 | abelian, classes 27, centre 27, derived 1, subgroups 10 (10 normal), exponent 9, elements by order {1:1,3:8,9:18} |
| C3^3 | abelian, classes 27, centre 27, derived 1, subgroups 28 (28 normal), exponent 3, elements by order {1:1,3:26} |
| 3^(1+2)_+ | non-abelian, classes 11, centre 3, derived 3, subgroups 19 (7 normal), exponent 3, elements by order {1:1,3:26} |
| C9:C3 | non-abelian, classes 11, centre 3, derived 3, subgroups 10 (7 normal), exponent 9, elements by order {1:1,3:8,9:18} |
| **Order 28** | |
| C28 | abelian, classes 28, centre 28, derived 1, subgroups 6 (6 normal), exponent 28, elements by order {1:1,2:1,4:2,7:6,14:6,28:12} |
| C14xC2 | abelian, classes 28, centre 28, derived 1, subgroups 10 (10 normal), exponent 14, elements by order {1:1,2:3,7:6,14:18} |
| D14 | non-abelian, classes 10, centre 2, derived 7, subgroups 28 (7 normal), exponent 14, elements by order {1:1,2:15,7:6,14:6} |
| Dic7 | non-abelian, classes 10, centre 2, derived 7, subgroups 12 (5 normal), exponent 28, elements by order {1:1,2:1,4:14,7:6,14:6} |
| **Order 29** | |
| C29 | abelian, classes 29, centre 29, derived 1, subgroups 2 (2 normal), exponent 29, elements by order {1:1,29:28} |
| **Order 30** | |
| C30 | abelian, classes 30, centre 30, derived 1, subgroups 8 (8 normal), exponent 30, elements by order {1:1,2:1,3:2,5:4,6:2,10:4,15:8,30:8} |
| D15 | non-abelian, classes 9, centre 1, derived 15, subgroups 28 (5 normal), exponent 30, elements by order {1:1,2:15,3:2,5:4,15:8} |
| C5xS3 | non-abelian, classes 15, centre 5, derived 3, subgroups 12 (6 normal), exponent 30, elements by order {1:1,2:3,3:2,5:4,10:12,15:8} |
| C3xD5 | non-abelian, classes 12, centre 3, derived 5, subgroups 16 (6 normal), exponent 30, elements by order {1:1,2:5,3:2,5:4,6:10,15:8} |
| **Order 31** | |
| C31 | abelian, classes 31, centre 31, derived 1, subgroups 2 (2 normal), exponent 31, elements by order {1:1,31:30} |


==================== FINITE FIELDS AND POLYNOMIALS: MACHINE-COMPUTED TABLES ====================

Number of Monic Irreducible Polynomials of Degree n over GF(q):

| n | counts N_q(n) = (1/n)*sum_(d divides n) mu(d)*q**(n/d) |
|---|---|
| 1 | q=2: 2, q=3: 3, q=4: 4, q=5: 5, q=7: 7, q=8: 8, q=9: 9 |
| 2 | q=2: 1, q=3: 3, q=4: 6, q=5: 10, q=7: 21, q=8: 28, q=9: 36 |
| 3 | q=2: 2, q=3: 8, q=4: 20, q=5: 40, q=7: 112, q=8: 168, q=9: 240 |
| 4 | q=2: 3, q=3: 18, q=4: 60, q=5: 150, q=7: 588, q=8: 1008, q=9: 1620 |
| 5 | q=2: 6, q=3: 48, q=4: 204, q=5: 624, q=7: 3360, q=8: 6552, q=9: 11808 |
| 6 | q=2: 9, q=3: 116, q=4: 670, q=5: 2580, q=7: 19544, q=8: 43596, q=9: 88440 |
| 7 | q=2: 18, q=3: 312, q=4: 2340, q=5: 11160, q=7: 117648, q=8: 299592, q=9: 683280 |
| 8 | q=2: 30, q=3: 810, q=4: 8160, q=5: 48750, q=7: 720300, q=8: 2096640, q=9: 5380020 |
| 9 | q=2: 56, q=3: 2184, q=4: 29120, q=5: 217000, q=7: 4483696, q=8: 14913024, q=9: 43046640 |
| 10 | q=2: 99, q=3: 5880, q=4: 104754, q=5: 976248, q=7: 28245840, q=8: 107370900, q=9: 348672528 |
| 11 | q=2: 186, q=3: 16104, q=4: 381300, q=5: 4438920, q=7: 179756976, q=8: 780903144, q=9: 2852823600 |
| 12 | q=2: 335, q=3: 44220, q=4: 1397740, q=5: 20343700, q=7: 1153430600, q=8: 5726600880, q=9: 23535749880 |

Primitive Polynomial Counts phi(q**n-1)/n over GF(2) and GF(3):

| n | counts |
|---|---|
| 1 | GF(2): 1, GF(3): 1 |
| 2 | GF(2): 1, GF(3): 2 |
| 3 | GF(2): 2, GF(3): 4 |
| 4 | GF(2): 2, GF(3): 8 |
| 5 | GF(2): 6, GF(3): 22 |
| 6 | GF(2): 6, GF(3): 48 |
| 7 | GF(2): 18, GF(3): 156 |
| 8 | GF(2): 16, GF(3): 320 |
| 9 | GF(2): 48, GF(3): 1008 |
| 10 | GF(2): 60, GF(3): 2640 |
| 11 | GF(2): 176, GF(3): 7700 |
| 12 | GF(2): 144, GF(3): 13824 |
| 13 | GF(2): 630, GF(3): 61320 |
| 14 | GF(2): 756, GF(3): 170352 |
| 15 | GF(2): 1800, GF(3): 401280 |
| 16 | GF(2): 2048, GF(3): 983040 |
| 17 | GF(2): 7710, GF(3): 3796100 |
| 18 | GF(2): 7776, GF(3): 7838208 |
| 19 | GF(2): 27594, GF(3): 30566592 |
| 20 | GF(2): 24000, GF(3): 62304000 |

Sparsest Primitive Polynomials over GF(2) (first found: trinomial with least k, else pentanomial with least exponents):

| degree n | primitive polynomial |
|---|---|
| 2 | x**2+x+1 |
| 3 | x**3+x+1 |
| 4 | x**4+x+1 |
| 5 | x**5+x**2+1 |
| 6 | x**6+x+1 |
| 7 | x**7+x+1 |
| 8 | x**8+x**7+x**2+x+1 |
| 9 | x**9+x**4+1 |
| 10 | x**10+x**3+1 |
| 11 | x**11+x**2+1 |
| 12 | x**12+x**8+x**2+x+1 |
| 13 | x**13+x**5+x**2+x+1 |
| 14 | x**14+x**12+x**2+x+1 |
| 15 | x**15+x+1 |
| 16 | x**16+x**12+x**3+x+1 |
| 17 | x**17+x**3+1 |
| 18 | x**18+x**7+1 |
| 19 | x**19+x**5+x**2+x+1 |
| 20 | x**20+x**3+1 |
| 21 | x**21+x**2+1 |
| 22 | x**22+x+1 |
| 23 | x**23+x**5+1 |
| 24 | x**24+x**7+x**2+x+1 |
| 25 | x**25+x**3+1 |
| 26 | x**26+x**6+x**2+x+1 |
| 27 | x**27+x**5+x**2+x+1 |
| 28 | x**28+x**3+1 |
| 29 | x**29+x**2+1 |
| 30 | x**30+x**23+x**2+x+1 |
| 31 | x**31+x**3+1 |
| 32 | x**32+x**22+x**2+x+1 |
| 33 | x**33+x**13+1 |
| 34 | x**34+x**27+x**2+x+1 |
| 35 | x**35+x**2+1 |
| 36 | x**36+x**11+1 |
| 37 | x**37+x**9+x**2+x+1 |
| 38 | x**38+x**13+x**3+x+1 |
| 39 | x**39+x**4+1 |
| 40 | x**40+x**35+x**2+x+1 |

Factorisation of x**n - 1 over GF(2), n odd (distinct-degree plus Cantor-Zassenhaus, product re-multiplied and checked):

| n | irreducible factors |
|---|---|
| 1 | (x+1) |
| 3 | (x+1) * (x**2+x+1) |
| 5 | (x+1) * (x**4+x**3+x**2+x+1) |
| 7 | (x+1) * (x**3+x+1) * (x**3+x**2+1) |
| 9 | (x+1) * (x**2+x+1) * (x**6+x**3+1) |
| 11 | (x+1) * (x**10+x**9+x**8+x**7+x**6+x**5+x**4+x**3+x**2+x+1) |
| 13 | (x+1) * (x**12+x**11+x**10+x**9+x**8+x**7+x**6+x**5+x**4+x**3+x**2+x+1) |
| 15 | (x+1) * (x**2+x+1) * (x**4+x+1) * (x**4+x**3+1) * (x**4+x**3+x**2+x+1) |
| 17 | (x+1) * (x**8+x**5+x**4+x**3+1) * (x**8+x**7+x**6+x**4+x**2+x+1) |
| 19 | (x+1) * (x**18+x**17+x**16+x**15+x**14+x**13+x**12+x**11+x**10+x**9+x**8+x**7+x**6+x**5+x**4+x**3+x**2+x+1) |
| 21 | (x+1) * (x**2+x+1) * (x**3+x+1) * (x**3+x**2+1) * (x**6+x**4+x**2+x+1) * (x**6+x**5+x**4+x**2+1) |
| 23 | (x+1) * (x**11+x**9+x**7+x**6+x**5+x+1) * (x**11+x**10+x**6+x**5+x**4+x**2+1) |
| 25 | (x+1) * (x**4+x**3+x**2+x+1) * (x**20+x**15+x**10+x**5+1) |
| 27 | (x+1) * (x**2+x+1) * (x**6+x**3+1) * (x**18+x**9+1) |
| 29 | (x+1) * (x**28+x**27+x**26+x**25+x**24+x**23+x**22+x**21+x**20+x**19+x**18+x**17+x**16+x**15+x**14+x**13+x**12+x**11+x**10+x**9+x**8+x**7+x**6+x**5+x**4+x**3+x**2+x+1) |
| 31 | (x+1) * (x**5+x**2+1) * (x**5+x**3+1) * (x**5+x**3+x**2+x+1) * (x**5+x**4+x**2+x+1) * (x**5+x**4+x**3+x+1) * (x**5+x**4+x**3+x**2+1) |

Cyclotomic Cosets: degrees of factors of x**n - 1 over GF(q) are ord_d(q) for each d dividing n (counted phi(d)/ord_d(q) times); order of 2 modulo odd n:

| n | ord_n(2) and number of degree-ord factors in Phi_n |
|---|---|
| 3 | ord 2, factors 1 |
| 5 | ord 4, factors 1 |
| 7 | ord 3, factors 2 |
| 9 | ord 6, factors 1 |
| 11 | ord 10, factors 1 |
| 13 | ord 12, factors 1 |
| 15 | ord 4, factors 2 |
| 17 | ord 8, factors 2 |
| 19 | ord 18, factors 1 |
| 21 | ord 6, factors 2 |
| 23 | ord 11, factors 2 |
| 25 | ord 20, factors 1 |
| 27 | ord 18, factors 1 |
| 29 | ord 28, factors 1 |
| 31 | ord 5, factors 6 |
| 33 | ord 10, factors 2 |
| 35 | ord 12, factors 2 |
| 37 | ord 36, factors 1 |
| 39 | ord 12, factors 2 |
| 41 | ord 20, factors 2 |
| 43 | ord 14, factors 3 |
| 45 | ord 12, factors 2 |
| 47 | ord 23, factors 2 |
| 49 | ord 21, factors 2 |
| 51 | ord 8, factors 4 |
| 53 | ord 52, factors 1 |
| 55 | ord 20, factors 2 |
| 57 | ord 18, factors 2 |
| 59 | ord 58, factors 1 |
| 61 | ord 60, factors 1 |
| 63 | ord 6, factors 6 |

GF(16) Logarithm Table (alpha root of x**4+x+1, element as bits b3b2b1b0):

| power | element |
|---|---|
| alpha**0 | 0001 |
| alpha**1 | 0010 |
| alpha**2 | 0100 |
| alpha**3 | 1000 |
| alpha**4 | 0011 |
| alpha**5 | 0110 |
| alpha**6 | 1100 |
| alpha**7 | 1011 |
| alpha**8 | 0101 |
| alpha**9 | 1010 |
| alpha**10 | 0111 |
| alpha**11 | 1110 |
| alpha**12 | 1111 |
| alpha**13 | 1101 |
| alpha**14 | 1001 |


==================== SYLOW THEORY, PERMUTATION GROUPS AND SIMPLE GROUPS ====================

Sylow Theorems and Applications:
Sylow Existence: if abs(G) = p**a*m with p not dividing m then G has a subgroup of order p**a (Sylow p-subgroup), and indeed subgroups of every order p**k with k <= a
Sylow Conjugacy: all Sylow p-subgroups are conjugate, and every p-subgroup lies in a Sylow p-subgroup
Sylow Counting: the number n_p of Sylow p-subgroups satisfies n_p = 1 mod p and n_p divides m = abs(G)/p**a; n_p = [G : N_G(P)]
Sylow Normality Test: n_p = 1 iff the Sylow p-subgroup is normal (then it is the unique one and characteristic)
Groups of Order 12: the five groups Z12, Z6 x Z2, A4, D6, Dic3; A4 has n_2 = 1 and n_3 = 4, D6 has n_3 = 1 and n_2 = 3 (machine-checked classes and counts)
No Simple Group of Order 12 or 56 or 200: orders 12, 30, 36, 56, 100, 200 admit a normal Sylow subgroup or a normal subgroup by counting; the orders of non-abelian simple groups below 1000 are 60, 168, 360, 504, 660
Simple Group Order Test: if n_p = 1 mod p has the only solution n_p = 1 dividing the index, or the action on Sylow subgroups embeds G in A_(n_p) with abs(G) not dividing n_p!/2, then G is not simple (the standard way to exclude orders such as 90, 150, 280)
Orders of Non-Abelian Simple Groups: 60, 168, 360, 504, 660, 1092, 2448, 2520, 3420, 4080, 5616, 6048, 6072, 7800, 7920, 9828, 12180, 14880, 20160 (OEIS A001034); 20160 is both PSL(3,4) and A8 order
Number of p-Sylow Subgroups Examples: S4 has n_2 = 3 and n_3 = 4; A5 has n_2 = 5, n_3 = 10, n_5 = 6; PSL(2,7) has n_2 = 21, n_3 = 28, n_7 = 8

Symmetric and Alternating Groups:
Symmetric Group: S_n has n! elements, k(S_n) = p(n) classes indexed by cycle type, the class of type 1**m1 2**m2 ... has n!/prod(j**mj*mj!) elements
Alternating Group: A_n has n!/2 elements; a class of S_n splits in A_n iff its cycle type has distinct odd parts; hence k(A5) = 5 with classes of sizes 1, 15, 20, 12, 12
Generators of S_n: (1 2), (1 2 ... n) generate S_n; S_n is generated by adjacent transpositions (n-1 of them) with Coxeter relations (s_i*s_(i+1))**3 = 1, (s_i*s_j)**2 = 1; and by two elements (1 2) and (1 2 ... n)
Simplicity of A_n: A_n is simple for n >= 5 (and n = 3), A4 has the normal Klein four-group, A_n has index 2 in S_n and is the only proper nontrivial normal subgroup of S_n for n >= 5
Landau Function: g(n) = max order of an element of S_n = max lcm of a partition of n; 1, 2, 3, 4, 6, 6, 12, 15, 20, 30, 30, 60, 60, 84, 105, 140, 210, 210, 420 for n = 2..20 (A000793), with ln g(n) ~ sqrt(n ln n)
Involution Counts: the number of solutions of x**2 = 1 in S_n is 1, 2, 4, 10, 26, 76, 232, 764 for n = 1..8 (telephone numbers), t(n) = t(n-1) + (n-1)*t(n-2)
Number of Elements of Order Dividing k in S_n: the exponential generating function is exp(sum_(d divides k) x**d/d)
Cycle Structure Counts: the number of permutations of n with exactly k cycles is the unsigned Stirling number of the first kind c(n,k); the mean number of cycles is H_n and the number of derangements is the nearest integer to n!/e
Sign and Parity: sign(sigma) = (-1)**(n - cycles(sigma)); an m-cycle has sign (-1)**(m-1); transposition count of any decomposition has the same parity
Order of Product of Disjoint Cycles: ord = lcm of cycle lengths; the order of S_n element of cycle type lambda is lcm(lambda), maximal for the Landau partition
Exceptional Outer Automorphism of S6: Out(S6) = Z2, the only symmetric group with an outer automorphism, realised by the synthemes-totals structure; S6 is isomorphic to Sp(4,2); A6 is isomorphic to PSL(2,9)
Isomorphisms Among Small Groups: A5 = PSL(2,4) = PSL(2,5) of order 60, PSL(2,7) = GL(3,2) of order 168, A6 = PSL(2,9) of order 360, A8 = PSL(4,2) of order 20160, PSL(2,5) is isomorphic to SL(2,4), S4 = PGL(2,3), A4 = PSL(2,3), S5 = PGL(2,5)

Transitivity, Primitivity and Classical Theorems:
k-Transitive Groups: G is k-transitive if it is transitive on ordered k-tuples of distinct points; S_n is n-transitive, A_n is (n-2)-transitive; for k >= 6 the only k-transitive groups are S_n and A_n (classification, Cameron)
Mathieu Groups: M11 (order 7920, 4-transitive on 11 points), M12 (95040, sharply 5-transitive on 12), M22 (443520, 3-transitive on 22), M23 (10200960, 4-transitive on 23), M24 (244823040, 5-transitive on 24); orders confirmed with Schreier-Sims from standard generators (M11, M12, M24 machine-checked)
Mathieu Group Orders Factorised: M11 = 2**4*3**2*5*11, M12 = 2**6*3**3*5*11, M22 = 2**7*3**2*5*7*11, M23 = 2**7*3**2*5*7*11*23, M24 = 2**10*3**3*5*7*11*23
Jordan Theorem: the only sharply k-transitive groups for k >= 4 are S_k, S_(k+1), A_(k+2), M11 (k = 4), M12 (k = 5); sharply 3-transitive groups are PGL(2,q) type (Zassenhaus) and sharply 2-transitive are AGL(1,F) for near-fields
Primitive Groups: a transitive group is primitive iff the point stabiliser is maximal; 2-transitive groups are primitive; a primitive group containing a transposition is S_n; containing a 3-cycle contains A_n (Jordan); primitive group of degree n with a p-cycle for prime p <= n-3 contains A_n
O'Nan-Scott Theorem: a finite primitive permutation group is of one of the types HA (affine), HS, HC, AS (almost simple), SD, CD, TW, PA; used to bound orders of primitive groups: abs(G) < 4**n unless G contains A_n or is a product-action group (Praeger-Saxl, Mortimer)
Bochert Bound: a primitive group of degree n not containing A_n has index in S_n at least [(n+1)/2]!; Babai gave abs(G) < 4**n for primitive G not containing A_n
Orbit-Stabiliser and Counting Formula: abs(Orb(x)) = abs(G)/abs(Stab(x)); the number of orbits is (1/abs(G))*sum fix(g) (Cauchy-Frobenius-Burnside); G is transitive iff the average number of fixed points is 1
Regular Action: Cayley theorem embeds G in S_abs(G) by left multiplication; the minimal degree of a faithful permutation representation of G is the minimal total index of subgroups with trivial core intersection
Minimal Faithful Degrees: Z_n needs sum of prime-power parts, D_n degree n, Q8 degree 8, S_n degree n, A5 degree 5, PSL(2,7) degree 7, M11 degree 11, Z2**n degree 2*n and Z_p1**a1 x ... degree sum p_i**a_i
Rubik Cube Group: order 43252003274489856000 = 2**27*3**14*5**3*7**2*11, a subgroup of index 12 in the product (Z3 wr S8) x (Z2 wr S12), with 18 quarter-and-half-turn moves and diameter 20 in the half-turn metric (God's number, Rokicki et al. 2010)
Order of Permutation Group Algorithms Known: the order of any permutation group of degree n and with a base of size b is the product of basic orbit lengths, at most n**b; the base size of S_n is n-1, of A_n n-2, of PSL(2,q) 3 on q+1 points

Classification of Finite Simple Groups:
Classification Theorem: every finite simple group is cyclic of prime order, alternating A_n (n >= 5), a group of Lie type (16 infinite families), or one of 26 sporadic groups (Gorenstein-Lyons-Solomon programme, announced 1983, revision by Aschbacher-Smith quasithin 2004)
Lie Type Families: PSL(n,q), PSp(2n,q), P Omega(n,q) in the three orthogonal types, PSU(n,q), the exceptional G2(q), F4(q), E6(q), 2E6(q), E7(q), E8(q), 3D4(q), and the twisted Suzuki 2B2(2**(2n+1)), Ree 2G2(3**(2n+1)), 2F4(2**(2n+1)) (the Tits group 2F4(2)' is sometimes counted as sporadic-like)
Sporadic Groups: the Mathieu groups M11, M12, M22, M23, M24; Janko J1, J2, J3, J4; Conway Co1, Co2, Co3; Fischer Fi22, Fi23, Fi24'; Higman-Sims HS; McLaughlin McL; Held He; Rudvalis Ru; Suzuki Suz; O'Nan O'N; Harada-Norton HN; Lyons Ly; Thompson Th; Baby Monster B; Monster M
Happy Family and Pariahs: 20 sporadic groups are subquotients of the Monster (the Happy Family) and 6 (J1, J3, J4, O'N, Ru, Ly) are the pariahs
Sporadic Orders: J1 175560, J2 604800, J3 50232960, HS 44352000, McL 898128000, He 4030387200, Ru 145926144000, Suz 448345497600, O'N 460815505920, Co3 495766656000, Co2 42305421312000, Fi22 64561751654400, HN 273030912000000, Ly 51765179004000000, Th 90745943887872000, Fi23 4089470473293004800, Co1 4157776806543360000, J4 86775571046077562880 (each checked against its prime factorisation, which is stated from memory)
Large Sporadic Orders: the Baby Monster has order 2**41*3**13*5**6*7**2*11*13*17*19*23*31*47 and the Monster 2**46*3**20*5**9*7**6*11**2*13**3*17*19*23*29*31*41*47*59*71 (about 8.08*10**53)
Smallest Non-Abelian Simple Groups: A5 (60), PSL(2,7) (168), A6 (360), PSL(2,8) (504), PSL(2,11) (660), PSL(2,13) (1092), PSL(2,17) (2448), A7 (2520), PSL(2,19) (3420), PSL(2,16) (4080)
Order of PSL(2,q): q*(q**2-1)/gcd(2,q-1) for prime powers q; PSL(2,q) is simple for q >= 4; the order of PSL(n,q) is q**(n(n-1)/2)*prod_(k=2..n)(q**k-1)/gcd(n,q-1)
Orders of Classical Simple Groups: PSp(2n,q) has q**(n**2)*prod_(k=1..n)(q**(2k)-1)/gcd(2,q-1); PSU(n,q) has q**(n(n-1)/2)*prod_(k=2..n)(q**k-(-1)**k)/gcd(n,q+1); Suzuki Sz(q) has q**2*(q**2+1)*(q-1) with q = 2**(2n+1)
Exceptional Orders: abs(G2(q)) = q**6*(q**6-1)*(q**2-1); |G2(2)| = 12096 and G2(2)' = PSU(3,3) of order 6048; Sz(8) has order 29120; the Tits group has order 17971200
Schreier Conjecture: the outer automorphism group of every finite simple group is solvable (true by the classification), and every finite simple group is generated by two elements, one of which can be chosen as an involution
Thompson Theorem on Minimal Simple Groups: a minimal simple group (all proper subgroups solvable) is one of PSL(2,2**p), PSL(2,3**p), PSL(2,p) for suitable primes p, Sz(2**p) with p an odd prime, or PSL(3,3)
Isomorphism Between Simple Groups of Equal Order: the exceptional non-isomorphic pair of equal order beyond the classical Sp/Omega pairs is PSL(3,4) and A8 (order 20160); also the infinite family PSp(2n,q) and Omega(2n+1,q) for q odd, n >= 3 of the same order


==================== MATRIX GROUPS OVER FINITE FIELDS, GROUP ACTIONS AND COUNTING ====================

Orders of Matrix Groups Over GF(q):
General Linear Group: abs(GL(n,q)) = prod_(k=0..n-1)(q**n - q**k) = q**(n(n-1)/2)*prod_(k=1..n)(q**k-1); GL(2,2) = S3 (6), GL(2,3) of order 48, GL(3,2) of order 168 (machine-checked by counting invertible matrices for n = 2, q = 2, 3)
Special and Projective Groups: abs(SL(n,q)) = abs(GL(n,q))/(q-1), abs(PGL(n,q)) = abs(GL(n,q))/(q-1), abs(PSL(n,q)) = abs(SL(n,q))/gcd(n,q-1)
Matrix Counts: the number of rank-r matrices in M_(m x n)(GF(q)) is prod_(i=0..r-1)(q**m-q**i)(q**n-q**i)/(q**r-q**i); the number of symmetric invertible n x n matrices over GF(q), q odd, is q**(n(n+1)/2)*prod_(i=1..ceil(n/2))(1 - q**(1-2i)) (see discrete linear algebra catalog)
Subspace Counts: the number of k-dimensional subspaces of GF(q)**n is the Gaussian binomial [n,k]_q; points of PG(n-1,q) number (q**n-1)/(q-1); GL(n,q) acts on them with PGL(n,q) as the faithful quotient
Conjugacy Classes of GL(n,q): k(GL(1,q)) = q-1, k(GL(2,q)) = q**2-1, k(GL(3,q)) = q**3-q, k(GL(n,q)) is a polynomial of degree n in q with generating function prod_(k >= 1)(1 - x**k)/(1 - q*x**k)
Orders of Classical Groups: abs(Sp(2n,q)) = q**(n**2)*prod_(k=1..n)(q**(2k)-1); abs(GU(n,q)) = q**(n(n-1)/2)*prod_(k=1..n)(q**k-(-1)**k); abs(SO(2n+1,q)) = q**(n**2)*prod_(k=1..n)(q**(2k)-1) for q odd
Affine Groups: AGL(n,q) = GF(q)**n x| GL(n,q) of order q**n*abs(GL(n,q)); AGL(1,q) has order q*(q-1) and is sharply 2-transitive on q points

Group Actions and Orbit Counting Beyond the Basics (Burnside counts and cycle indices are in the combinatorics catalog; this chapter adds action tables):
Class Equation as an Action: conjugation on G has orbits the conjugacy classes and fixed points Z(G); the number of orbits k(G) = average of abs(C_G(g)); conjugation on subgroups gives n_p = [G:N_G(P)]
Rotation Groups of the Platonic Solids: tetrahedron A4 (12), cube and octahedron S4 (24), dodecahedron and icosahedron A5 (60); full symmetry groups have orders 24, 48, 120
Cycle Index of Tetrahedron Vertex Rotations: Z(A4 on 4 vertices) = (p1**4 + 8*p1*p3)/12 + 3*p2**2/12; the number of k-colourings of tetrahedron vertices up to rotation is (k**4 + 11*k**2)/12 (k = 2: 5)
Colourings of Tetrahedron Edges and Faces Up To Rotation: faces behave like vertices (k**4 + 11*k**2)/12; edges give (k**6 + 3*k**4 + 8*k**2)/12 (k = 2: 12)
Colourings of Octahedron Faces: the 8 faces up to rotation number (k**8 + 17*k**4 + 6*k**2)/24, equal to the cube vertex count; octahedron vertices equal cube faces (k**6 + 3*k**4 + 12*k**3 + 8*k**2)/24
Colourings of Icosahedron Vertices: the 12 vertices up to rotation by A5 number (k**12 + 15*k**6 + 44*k**4)/60 (k = 2: 96)
Colourings of Dodecahedron Faces: same count as icosahedron vertices (duality), (k**12 + 15*k**6 + 44*k**4)/60
Burnside Count Check for Groups of Order 4 Acting on Colourings of 4 Points in a Cycle: necklaces of 4 beads in 2 colours number 6 and bracelets 6; with 3 colours necklaces 24 and bracelets 21
Fixed-Point Formula for Character: the permutation character pi(g) = fix(g) satisfies <pi,1> = number of orbits, and G is 2-transitive iff <pi,pi> = 2
Number of Orbits on Pairs: the rank of a transitive group (number of orbits of the stabiliser) is <pi,pi>; rank 2 means 2-transitive; the rank of S_n on 2-subsets is 3
Automorphism Group Orders: abs(Aut(G)) for G of order <= 24 is tabulated in the small group table; Aut(Z2**n) = GL(n,2) of order 2**(n(n-1)/2)*prod(2**k-1) (1, 6, 168, 20160 for n = 1..4)
Outer Automorphism Groups: Out(Z_n) = (Z/nZ)*, Out(S6) = Z2, Out(A6) = Z2 x Z2, Out(PSL(2,p)) = Z2 for odd prime p, Out(M12) = Z2, Out(M22) = Z2, Out(M11) = Out(M23) = Out(M24) = 1
Counting Subgroups: the number of subgroups of S3, S4, S5 is 6, 30, 156; of A4, A5 is 10, 59; of D4, Q8 is 10, 6; of Z_p**2, Z_p x Z_p is 3 and p+3 (machine-checked for S3, S4, A4, D4, Q8, A5)


==================== REPRESENTATION THEORY AND CHARACTER TABLES OF FINITE GROUPS ====================

Characters and Orthogonality:
Representation and Character: a representation is a homomorphism rho: G -> GL(V); its character chi(g) = trace rho(g) is a class function with chi(1) = dim V and chi(g**-1) = conjugate of chi(g)
Number of Irreducible Characters: over C the irreducible characters are as many as conjugacy classes k(G), and the sum of the squares of their degrees is abs(G)
Degree Divisibility: the degree of every complex irreducible character divides abs(G) (Frobenius) and divides [G : Z(G)] (Ito for abelian normal subgroups gives divisibility of the index of an abelian normal subgroup)
Row Orthogonality: (1/abs(G))*sum_(g) chi_i(g)*conj(chi_j(g)) = delta_ij
Column Orthogonality: sum_(i) chi_i(g)*conj(chi_i(h)) = abs(C_G(g)) if g and h are conjugate, else 0
Regular Representation: the regular character is sum_i chi_i(1)*chi_i, so the group algebra C[G] is isomorphic to the product of matrix algebras M_(d_i)(C) (Artin-Wedderburn)
Frobenius-Schur Indicator: nu(chi) = (1/abs(G))*sum_g chi(g**2) is 1, 0 or -1 for real, complex and quaternionic type; sum_chi nu(chi)*chi(1) is the number of solutions of x**2 = 1
Frobenius Reciprocity: <Ind_H^G psi, chi> = <psi, Res_H^G chi>; Mackey formula for restriction of an induced character
Burnside Character Bound: the number of linear characters equals abs(G/G'); a group is abelian iff all irreducible characters are linear iff abs(G) = sum of d_i**2 with all d_i = 1
Character Table of S3: classes 1, (12), (123) of sizes 1, 3, 2; trivial 1, 1, 1; sign 1, -1, 1; standard 2, 0, -1 (row and column orthogonality machine-checked)
Character Table of Z4 and Z2xZ2: Z_n has the n characters chi_j(g**k) = exp(2*pi*i*j*k/n); the Klein group has four real linear characters with values +-1
Character Table of D4: classes sizes 1, 1, 2, 2, 2; four linear characters and one degree-2 character with values 2, -2, 0, 0, 0 (same table as Q8 up to class labelling)
Character Table of Q8: classes {1}, {-1}, {+-i}, {+-j}, {+-k}; linear characters with values 1, 1, +-1; the degree-2 character has values 2, -2, 0, 0, 0 and Frobenius-Schur indicator -1 (D4 gives +1)
Character Table of A4: classes sizes 1, 3, 4, 4; linear characters 1, 1, 1, 1; 1, 1, w, w**2; 1, 1, w**2, w (w = exp(2*pi*i/3)); degree 3 with values 3, -1, 0, 0 (machine-checked)
Character Table of S4: degrees 1, 1, 2, 3, 3 on classes 1, (12), (12)(34), (123), (1234) of sizes 1, 6, 3, 8, 6: trivial 1,1,1,1,1; sign 1,-1,1,1,-1; degree 2: 2,0,2,-1,0; standard 3,1,-1,0,-1; standard times sign 3,-1,-1,0,1 (machine-checked)
Character Table of A5: degrees 1, 3, 3, 4, 5 on classes of sizes 1, 15, 20, 12, 12; 3-dimensional values on the 5-cycles are (1 +- sqrt(5))/2 (golden ratio and its conjugate), the 4-dimensional character has values 4, 0, 1, -1, -1 and the 5-dimensional 5, 1, -1, 0, 0 (machine-checked orthogonality)
Character Degrees of Small Groups: Z_n: 1**n; S3: 1,1,2; D_n odd: two of degree 1 and (n-1)/2 of degree 2; D_n even: four of degree 1 and (n-2)/2 of degree 2; A4: 1,1,1,3; S4: 1,1,2,3,3; A5: 1,3,3,4,5; S5: 1,1,4,4,5,5,6; PSL(2,7): 1,3,3,6,7,8
Irreducible Characters of S_n: indexed by partitions lambda of n, dimension f**lambda = n!/prod hooks (hook length formula), sum_lambda (f**lambda)**2 = n!, the number of standard Young tableaux equals the number of involutions in S_n
Murnaghan-Nakayama Rule: chi**lambda(rho) = sum over border strips removed (-1)**(height)*chi**(lambda minus strip)(rho minus part), computing S_n characters recursively
Frobenius Character Formula: chi**lambda(cycle type mu) is the coefficient of x**(lambda + delta) in the Vandermonde-weighted power sum product prod_j p_(mu_j)(x) times prod_(i<j)(x_i-x_j)
Modular Representations of Symmetric Groups: representations of S_n over fields of characteristic p are classified by p-regular partitions (James)
Sum of Degrees Counts: the sum of the degrees of the irreducible characters of S_n equals the number of involutions in S_n (all real), 1, 2, 4, 10, 26, 76 for n = 1..6
Brauer Characters: for a prime p dividing abs(G) the number of irreducible p-modular representations equals the number of p-regular classes (classes of elements of order prime to p)
McKay Correspondence: finite subgroups of SU(2) correspond to affine ADE Dynkin diagrams (cyclic A_n, binary dihedral D_n, binary tetrahedral E6 of order 24, binary octahedral E7 of order 48, binary icosahedral E8 of order 120)
Burnside and Brauer-Fowler Theorems: a group of order p**a*q**b is solvable (character-theoretic proof via Burnside); there are finitely many simple groups with a given centraliser of an involution (Brauer-Fowler)

Group Algebra, Representation Ring and Applications:
Group Algebra Decomposition: C[G] = product_(i=1..k) M_(d_i)(C) with sum d_i**2 = abs(G); centre of C[G] has dimension k(G)
Primitive Central Idempotents: e_chi = (chi(1)/abs(G))*sum_g conj(chi(g))*g
Class Function Fourier Transform on Finite Groups: for G = Z_n it reduces to the DFT; for non-abelian G the Fourier transform replaces e**(2*pi*i*k*x/N) by matrix coefficients with cost O(abs(G)*log abs(G)) for S_n by the Clausen fast transform (see the Fast Fourier Transform catalogs)
Character Products and Tensor Decomposition: the Clebsch-Gordan numbers c_ij**k = <chi_i*chi_j, chi_k>; S3: 2 x 2 = 1 + sign + 2; A5: 3 x 3 = 1 + 3 + 5
Class Multiplication Coefficients: a_ijk = abs(C_i)*abs(C_j)/abs(G)*sum_chi chi(g_i)*chi(g_j)*conj(chi(g_k))/chi(1) (Frobenius formula)
Burnside-Dixon-Schneider Algorithm: computes the character table by simultaneously diagonalising the class multiplication matrices modulo a prime then lifting; the Dixon-Schneider method is the standard in GAP and handles groups with thousands of classes


==================== RINGS, FINITE RINGS AND FINITE FIELDS ====================

Rings and Finite Rings:
Rings of Order p**2 With Identity: Z_(p**2), Z_p x Z_p, GF(p**2), Z_p[x]/(x**2), four for every prime p (machine-checked p = 2, 3)
Finite Local Rings: finite commutative rings are products of local rings; a finite local ring has nilpotent maximal ideal m, residue field GF(q) and abs(R) = q**(length of R); Galois rings GR(p**n, r) = Z_(p**n)[x]/(f), f a monic lift of an irreducible of degree r, have p**(nr) elements
Idempotents of Z/nZ: 2**omega(n) idempotents, omega the number of distinct prime divisors, forming a Boolean algebra
Ring Counts: rings with n elements for n = 1..16 number 1, 2, 2, 11, 2, 4, 2, 52, 11, 4, 2, 22, 2, 4, 4, 390 (OEIS A027623; orders 4, 6, 9 machine-checked by exhaustive enumeration giving 11, 4, 11)
Rings With Identity Counts: n = 1..16 give 1, 1, 1, 4, 1, 1, 1, 11, 4, 1, 1, 4, 1, 1, 1, 50 (A037291); the four rings with identity of order 4 are Z4, Z2 x Z2, GF(4) and Z2[x]/(x**2) (machine-checked)
Matrix Ring: M_n(GF(q)) has q**(n**2) elements, its units form GL(n,q), and it is simple; every finite simple ring is a matrix ring over a finite field (Wedderburn-Artin plus Wedderburn little theorem)
Wedderburn Little Theorem: every finite division ring is a field (Witt proof via cyclotomic polynomials and the class equation)
Ring Z/nZ: units phi(n), zero divisors n - phi(n) - 1 nonzero ones, ideals tau(n); Z/nZ is a field iff n is prime, local iff n is a prime power; Z/nZ is a product of Z/p**a by the Chinese remainder theorem
Unit Group of Z/nZ: (Z/p**k)* is cyclic of order p**(k-1)*(p-1) for odd p, (Z/2**k)* = Z2 x Z_(2**(k-2)) for k >= 3, and the unit group is the product over prime powers; cyclic exactly for n = 1, 2, 4, p**k, 2*p**k (Gauss)
Unit Group Structures Mod n: (Z/8)* = Z2 x Z2, (Z/12)* = Z2 x Z2, (Z/15)* = Z2 x Z4, (Z/16)* = Z2 x Z4, (Z/20)* = Z2 x Z4, (Z/21)* = Z2 x Z6, (Z/24)* = Z2**3, (Z/35)* = Z4 x Z6, (Z/60)* = Z2 x Z2 x Z4
Galois Ring: GR(p**n, r) is local with residue field GF(p**r) and unit group (GF(p**r))* x (1 + pR) of order (p**r - 1)*p**((n-1)*r); GR(p, r) = GF(p**r), GR(p**n, 1) = Z/p**n
Chain Rings and Ideal Counts: a finite chain ring with residue field of order q and nilpotency index s has q**s elements and exactly s+1 ideals; Z/p**k and GF(q)[x]/(x**k) are chain rings
Polynomial Quotient Rings: GF(q)[x]/(f) has q**deg f elements; it is a field iff f is irreducible; by CRT it is a product of GF(q)[x]/(p_i**e_i); the unit count is q**deg f * prod(1 - q**(-deg p_i)) over distinct irreducible factors p_i
Ideals of Finite Principal Ideal Rings: GF(q)[x]/(f) has one ideal for each monic divisor of f, so tau-type count prod(e_i + 1) for f = prod p_i**e_i
Finite Ring Characteristic: char of a finite ring divides its order; a finite domain is a field; every finite commutative ring is a finite product of finite local rings
Ring of Integers Examples: Z[i] and Z[w] are Euclidean; Z[sqrt(-5)] is not a UFD; see the Gaussian and Eisenstein chapter and the discrete number theory catalog
Polynomial Ring Over Finite Field: GF(q)[x] is a Euclidean domain; the number of monic polynomials of degree n is q**n, of which q**n - q**(n-1) are squarefree for n >= 2 (density 1 - 1/q)
Gauss Lemma and Eisenstein Criterion: a primitive polynomial over a UFD is irreducible over its fraction field iff irreducible over the ring; Eisenstein applies to Z[x] with prime p dividing all lower coefficients and p**2 not dividing the constant term
Permutation Polynomials: x**n permutes GF(q) iff gcd(n, q-1) = 1; Dickson polynomial D_n(x,a) permutes GF(q) iff gcd(n, q**2-1) = 1 (a != 0); linearised polynomials sum a_i*x**(p**i) permute iff the Dickson matrix is invertible
Number of Permutation Polynomials: every function GF(q) -> GF(q) is a unique polynomial of degree < q (Lagrange), so permutation polynomials of degree < q number q! and a reduced form has degree at most q-2 (Hermite criterion)

Finite Field Structure:
Existence and Uniqueness: a field of order q exists iff q = p**n for a prime p, and any two fields of order q are isomorphic (Moore 1893); GF(q) is the splitting field of x**q - x over GF(p)
Multiplicative Group: GF(q)* is cyclic of order q-1 with phi(q-1) generators (primitive elements); a primitive element exists for every finite field
Subfields: GF(p**m) is a subfield of GF(p**n) iff m divides n, uniquely; the lattice of subfields of GF(p**n) is the divisor lattice of n
Frobenius Automorphism: x -> x**p generates Gal(GF(p**n)/GF(p)) = Z_n; Gal(GF(q**n)/GF(q)) is cyclic of order n generated by x -> x**q; Frobenius is the only nontrivial automorphism structure (Aut GF(p**n) = Z_n)
Fixed Field and Conjugates: the conjugates of alpha over GF(q) are alpha**(q**i); the degree of alpha equals the size of its conjugacy orbit; minimal polynomial is the product of (x - alpha**(q**i))
Trace and Norm: Tr(a) = a + a**q + ... + a**(q**(n-1)) and N(a) = a**((q**n-1)/(q-1)) map GF(q**n) onto GF(q) and GF(q)*, are surjective, and Tr is GF(q)-linear; every linear functional is Tr(b*x)
Hilbert 90 for Finite Fields: N(a) = 1 iff a = b**(q-1) for some b in GF(q**n)*; Tr(a) = 0 iff a = b**q - b
Artin-Schreier: x**p - x - a is irreducible over GF(p**n) iff Tr(a) != 0, and then GF(p**(np)) is its splitting field
Normal Basis Theorem: GF(q**n) has a basis {alpha**(q**i)} over GF(q); a normal basis exists for every n and the count of normal elements is the number of units in GF(q)[x]/(x**n-1)
Primitive Element Counts: GF(p**n) has phi(p**n - 1) primitive elements and phi(p**n - 1)/n primitive polynomials of degree n over GF(p) (A011260 over GF(2): 1, 1, 2, 2, 6, 6, 18, 16, 48, 60, 176, 144, 630, 756, 1800, 2048, 7710, 7776, 27594, 24000)
Irreducible Polynomial Count: the number of monic irreducible polynomials of degree n over GF(q) is (1/n)*sum_(d divides n) mu(d)*q**(n/d) (Gauss), at least (q**n - q**(n/2+1))/n > 0, so irreducibles exist for every n
Product Formula: x**(q**n) - x is the product of all monic irreducible polynomials over GF(q) of degree dividing n
Order of a Polynomial: the order of an irreducible f of degree n with f(0) != 0 is the multiplicative order of a root, divides q**n - 1, and f is primitive iff the order equals q**n - 1; the period of the LFSR with feedback f is that order
Cyclotomic Polynomials Over GF(q): for gcd(n,q) = 1, Phi_n factors into phi(n)/d irreducibles of degree d = ord_n(q); x**n - 1 over GF(q) has the cyclotomic-coset structure used by cyclic codes (see coding catalog)
Conway Polynomials: C_(p,n) is the lexicographically least primitive polynomial of degree n over GF(p) compatible with C_(p,m) for all m dividing n (norm-compatible, Nickel proved existence); C_(2,2) = x**2+x+1, C_(2,3) = x**3+x+1, C_(2,4) = x**4+x+1, C_(2,5) = x**5+x**2+1, C_(3,2) = x**2+2x+2, C_(3,3) = x**3+2x+1, C_(5,2) = x**2+4x+2, C_(7,2) = x**2+6x+3
Zech Logarithms: Z(n) defined by alpha**Z(n) = 1 + alpha**n turn addition into table lookup in the power representation; storage q-1 entries, used in GF(2**m) with m up to about 20
Field Arithmetic Representations: polynomial basis, normal basis, power (log) representation with q-1 entries, composite tower GF((p**a)**b); multiplication costs O(n**2) bit operations classically and O(n log n loglog n) via FFT-based methods
Quadratic Residues in GF(q): for odd q exactly (q-1)/2 nonzero squares; -1 is a square iff q = 1 mod 4; 2 is a square in GF(p) iff p = +-1 mod 8; Euler criterion a**((q-1)/2) = +-1
Gauss and Jacobi Sums: |g(chi)|**2 = q for nontrivial chi and nontrivial additive character; J(chi,psi) has absolute value sqrt(q) when chi, psi, chi*psi are nontrivial; Gauss sums evaluate the number of solutions of diagonal equations over GF(q)
Hasse-Weil Bound: a smooth projective curve of genus g over GF(q) has N points with abs(N - (q+1)) <= 2*g*sqrt(q); elliptic curves satisfy abs(N - q - 1) <= 2*sqrt(q) (Hasse); Weil proved the Riemann hypothesis for curves
Chevalley-Warning Theorem: a system of polynomials over GF(q) in n variables with total degree sum < n and no constant terms has a nontrivial common zero, the number of zeros being divisible by p
Finite Geometry Link: PG(2,q) has q**2+q+1 points and lines and exists for every prime power q; AG(n,q) has q**n points; the Desarguesian plane is the only known plane of prime order (conjecturally the only one), non-Desarguesian planes exist for q = 9, 16, 25, 27, 32


==================== UNIVERSAL ALGEBRA, LATTICES OF ALGEBRAIC STRUCTURE AND VARIETIES ====================

Universal Algebra Basics (order-theoretic lattices and Boolean algebras are in the sets-relations-functions and boolean-algebra catalogs):
Algebra and Signature: an algebra is a set with operations of given arities; subalgebras, homomorphic images and direct products give the operators S, H, P
Birkhoff HSP Theorem: a class of algebras of one signature is a variety (defined by identities) iff it is closed under H, S and P; the variety generated by K is HSP(K)
Free Algebras: the free algebra F_V(X) of a variety V on X exists and is the term algebra modulo the identities; for the variety of lattices F(3) is infinite, for distributive lattices F(n) is finite with Dedekind number minus 2 elements (see Dedekind numbers)
Congruence Lattice: Con(A) is an algebraic lattice (every algebraic lattice is a congruence lattice, Gratzer-Schmidt); for groups congruences correspond to normal subgroups (the lattice is modular), for lattices Con(L) is distributive
Subdirect Representation: every algebra is a subdirect product of subdirectly irreducible algebras (Birkhoff); subdirectly irreducible Boolean algebras are the two-element algebra, subdirectly irreducible distributive lattices the 2-chain
Maltsev Condition: a variety is congruence permutable iff it has a ternary term p with p(x,y,y) = x = p(y,y,x); groups, rings, quasigroups and Boolean algebras are Maltsev; lattices and semilattices are not
Majority Term and Congruence Distributivity: a variety with a majority term m(x,x,y) = m(x,y,x) = m(y,x,x) = x is congruence distributive; lattices have majority term (x meet y) join (y meet z) join (x meet z); Jonsson terms characterise distributivity
Clones and Polymorphisms: a clone on a finite set A is a set of operations closed under composition and containing projections; the clones of Boolean functions form Post's lattice (countable, 8 infinite families) and the clone lattice on a 3-element set is uncountable (Janov-Mucnik)
Polymorphism Clone and CSP Dichotomy: CSP(Gamma) for finite structure Gamma is in P if Gamma has a Taylor (weak near-unanimity) polymorphism and NP-complete otherwise (Bulatov, Zhuk 2017 proofs of the Feder-Vardi conjecture)
Variety Lattice and Equational Theory: the lattice of subvarieties of the variety of groups is a complex lattice; the variety of abelian groups of exponent n has subvariety lattice isomorphic to the divisor lattice of n; the variety of Boolean algebras has no proper nontrivial subvariety
Finite Basis Problem: a finite group has a finite basis of identities (Oates-Powell); finite lattices (McKenzie) and finite rings (Lvov-Kruse) have finite bases; a finite semigroup may fail (Perkins six-element semigroup is not finitely based)
Term Rewriting and Knuth-Bendix: completion of equational axioms by orienting equations with a reduction order; group axioms complete to a rewrite system with confluent normal forms; word problem for semigroups is undecidable in general
Isomorphism Counts of Small Lattices: lattices with n elements number 1, 1, 1, 2, 5, 15, 53, 222, 1078, 5994, 37622 for n = 1..11; modular lattices (n = 1..10) 1, 1, 1, 2, 4, 8, 16, 34, 72, 157; distributive (n = 1..10) 1, 1, 1, 2, 3, 5, 8, 15, 26, 47
Lattice of Normal Subgroups: it is a modular sublattice of the subgroup lattice (Dedekind modular law holds for normal subgroups)
Boolean Algebras and Finite Rings: finite Boolean rings (x**2 = x) are GF(2)**n, so Boolean algebra of 2**n elements corresponds to the ring GF(2)**n, and the idempotents of Z/nZ form the Boolean algebra of subsets of prime divisors (Stone duality for finite case: finite Boolean algebras = power sets)

Lattice of Subgroups of Cyclic and Elementary Abelian Groups: Lat(Z_n) is the divisor lattice of n (distributive); Lat(Z_p x Z_p) is the modular lattice M_(p+1) with p+3 elements (diamond with p+1 atoms)
Ore Theorem: a finite group has a distributive subgroup lattice iff it is cyclic (Ore 1938)
Functional Completeness of Finite Algebras: the finite ring Z/nZ computes all functions only for n prime (GF(p)), while every finite field and the two-element Boolean algebra are functionally complete

==================== QUATERNIONS, OCTONIONS, CAYLEY-DICKSON ALGEBRAS, GAUSSIAN AND EISENSTEIN INTEGERS ====================

Quaternions and Integer Quaternion Orders:
Quaternion Product: (a0 + a1*i + a2*j + a3*k)*(b0 + b1*i + b2*j + b3*k) has real part a0*b0 - a1*b1 - a2*b2 - a3*b3 and i-part a0*b1 + a1*b0 + a2*b3 - a3*b2, j-part a0*b2 - a1*b3 + a2*b0 + a3*b1, k-part a0*b3 + a1*b2 - a2*b1 + a3*b0
Quaternion Norm Multiplicativity: N(p*q) = N(p)*N(q) with N = a0**2 + a1**2 + a2**2 + a3**2; this is Euler four-square identity (machine-checked on 200 random integer pairs)
Quaternion Inverse and Conjugate: q**-1 = conj(q)/N(q), conj(p*q) = conj(q)*conj(p); the quaternions form a division algebra over R, non-commutative, with centre R
Hurwitz Quaternions: coordinates all integers or all half-odd-integers; ring with 24 units (binary tetrahedral group 2T: +-1, +-i, +-j, +-k, (+-1 +-i +-j +-k)/2), Euclidean with respect to the norm (remainder norm <= 1/2 N(divisor))
Lagrange Four-Square Theorem: every non-negative integer is a sum of four squares; proved with Hurwitz quaternions or Euler identity plus the prime case
Jacobi Four-Square Theorem: r4(n) = 8*sum_(d divides n, 4 does not divide d) d, so r4(n) = 8*sigma(n) for n odd and 24*sigma(odd part of n) for n even (machine-checked n <= 39)
Sum of Four Squares Values: r4(1) = 8, r4(2) = 24, r4(3) = 32, r4(4) = 24, r4(5) = 48, r4(6) = 96, r4(7) = 64, r4(8) = 24 (machine-checked)
Quaternion Orders and Class Number: the Hurwitz order has class number 1 (maximal order in the algebra ramified at 2 and infinity), the algebra (-1,-1)_Q ramified exactly at 2 and infinity
Rotation by Unit Quaternion: v -> q*v*conj(q) for q of unit norm acts on pure quaternions by a rotation in SO(3); q and -q give the same rotation (2-to-1 cover SU(2) = unit quaternions -> SO(3))
Finite Subgroups of Unit Quaternions: cyclic of order n, binary dihedral Dic_n of order 4n, binary tetrahedral (24), binary octahedral (48), binary icosahedral (120) = SL(2,5)
Quaternion Algebra Over Finite Fields: M_2(GF(q)) is the only quaternion algebra since the Brauer group of a finite field is trivial

Cayley-Dickson Construction and Octonions:
Cayley-Dickson Doubling: from an algebra A with involution form pairs (a,b) with (a,b)*(c,d) = (a*c - conj(d)*b, d*a + b*conj(c)), producing dimension doubling R, C, H, O, S (sedenions), ...; commutativity is lost at H, associativity at O, alternativity at S, and the norm is multiplicative exactly for dimensions 1, 2, 4, 8
Hurwitz Theorem: the only normed division algebras over R are R, C, H, O; sums of squares identities exist only for 1, 2, 4, 8 squares (Hurwitz 1898; Euler 4, Degen 8)
Hurwitz-Radon Numbers: the maximal number of linearly independent vector fields on the sphere S**(n-1) is rho(n) - 1 with rho(2**(4a+b)*odd) = 8a + 2**b for 0 <= b <= 3; rho(n) = n only for n = 1, 2, 4, 8
Octonion Multiplication: basis e0 = 1, e1, ..., e7 with e_i**2 = -1 and the seven Fano-plane triples (1,2,3), (1,4,5), (1,7,6), (2,4,6), (2,5,7), (3,4,7), (3,6,5) giving e_i*e_j = e_k cyclically (Wikipedia convention); product is anticommutative on imaginary units
Octonion Norm Multiplicativity: N(x*y) = N(x)*N(y) with N the sum of eight squares (Degen eight-square identity); machine-checked on random integer octonions with the Fano table
Octonion Alternativity: x*(x*y) = (x*x)*y and (y*x)*x = y*(x*x); any two octonions generate an associative subalgebra (Artin theorem); octonions are not associative: (e1*e2)*e4 = -e1*(e2*e4)
Moufang Identities: (x*y)*(z*x) = x*((y*z)*x), x*(y*(x*z)) = (x*y*x)*z; satisfied by octonions, so the unit octonions of norm 1 form a Moufang loop (the 7-sphere is not a group)
Octonion Automorphism Group: G2, a 14-dimensional compact Lie group; the finite analogue G2(2) has order 12096; exactly 480 sign-and-labelling choices (30 Fano planes times 16 admissible orientations of 128) give norm-multiplicative tables (machine-checked)
Sedenions: dimension 16, have zero divisors, are power-associative and flexible but not alternative; the norm is not multiplicative
Split Octonions and Zorn Vector Matrices: a split form of O with signature (4,4) and zero divisors; the split composition algebras over a field are M_2(F) and the split octonions
Cayley Integers: the maximal orders in the octonions (Coxeter-Dickson), 240 units forming the roots of the E8 lattice, with the E8 lattice as the additive group scaled so that norm is the standard form; the unit loop is a Moufang loop of order 240
E8 Lattice Facts: minimal vectors 240, kissing number 240, determinant 1, even unimodular of dimension 8; theta series 1 + 240*sum_(n >= 1) sigma_3(n)*q**n (the number of norm-2n vectors is 240*sigma_3(n))

Gaussian and Eisenstein Integers Structure Tables (definitions and prime splitting are in the discrete number theory catalog):
Residue Rings Z[i]/(pi): size N(pi); for pi of norm p = 1 mod 4 the quotient is GF(p), for rational prime q = 3 mod 4 it is GF(q**2), for 1+i it is GF(2); unit group order N(pi) - 1 in each case
Unit Group of Z[i]/(n): order n**2*prod_(p divides n, p = 1 mod 4)(1 - 1/p)**2*prod_(p divides n, p = 3 mod 4)(1 - 1/p**2)*(1/2 if 2 divides n)
Number of Representations as a Sum of Two Squares: r2(n) = 4*(d1(n) - d3(n)) where d_k counts divisors congruent to k mod 4; r2(n) = 4*sum_(d divides n) chi_(-4)(d) (Jacobi)
Representations by x**2 + x*y + y**2: r(n) = 6*sum_(d divides n) chi_(-3)(d); the Eisenstein integers have 6 units and the hexagonal lattice has kissing number 6
Gaussian Prime Classification Table: 1 + i (norm 2), q = 3 mod 4 (norm q**2, associates q, qi), p = 1 mod 4 splits (norm p twice); examples 5 = (2+i)(2-i), 13 = (3+2i)(3-2i), 17 = (4+i)(4-i), 29 = (5+2i)(5-2i), 37 = (6+i)(6-i)
Hexagonal and Square Lattices: Z[i] and Z[w] are the 2-dimensional lattices of highest symmetry (rotation groups of orders 4 and 6, crystallographic restriction n in {1,2,3,4,6})
Discrete Gaussian Primes Counts: the number of Gaussian integers of norm <= x is pi*x + O(x**(1/3)); Gauss circle problem exponent theta = 1/3 improved to 131/416 (Huxley)

Lipschitz Quaternions: integer-coordinate quaternions with 8 units (the group Q8); not a Euclidean ring (1+i+j+k type remainders have norm up to 1 after rounding), which is why the Hurwitz order is used

==================== COXETER GROUPS AND REFLECTION GROUPS ====================

Coxeter Groups and Finite Reflection Groups:
Coxeter Group Definition: W = <s_1, ..., s_n | (s_i*s_j)**m_ij = 1> with m_ii = 1 and m_ij = m_ji >= 2 or infinity; each generator is an involution and (s_i*s_j) has order m_ij
Coxeter Matrix and Diagram: nodes are generators, an edge labelled m_ij >= 3 joins i and j (label 3 omitted), no edge when m_ij = 2; W is finite iff the bilinear form with entries -cos(pi/m_ij) is positive definite
Classification of Finite Irreducible Coxeter Groups: families A_n (n >= 1), B_n (n >= 2), D_n (n >= 4), I_2(m) (m >= 5) and exceptions E6, E7, E8, F4, H3, H4 (Coxeter 1935)
Orders of the Families: abs(A_n) = (n+1)! (symmetric group S_(n+1)); abs(B_n) = 2**n*n!; abs(D_n) = 2**(n-1)*n!; abs(I_2(m)) = 2*m
Orders of the Exceptional Groups: abs(E6) = 51840, abs(E7) = 2903040, abs(E8) = 696729600, abs(F4) = 1152, abs(H3) = 120, abs(H4) = 14400; each equals the product of its degrees (machine-checked)
Degrees of Fundamental Invariants: A_n: 2, 3, ..., n+1; B_n: 2, 4, ..., 2n; D_n: 2, 4, ..., 2n-2 and n; E6: 2, 5, 6, 8, 9, 12; E7: 2, 6, 8, 10, 12, 14, 18; E8: 2, 8, 12, 14, 18, 20, 24, 30; F4: 2, 6, 8, 12; H3: 2, 6, 10; H4: 2, 12, 20, 30; I_2(m): 2, m
Number of Reflections: N = sum(d_i - 1): A_n n(n+1)/2, B_n n**2, D_n n(n-1), E6 36, E7 63, E8 120, F4 24, H3 15, H4 60, I_2(m) m (machine-checked for the exceptional types)
Coxeter Number: h = largest degree (A_n n+1, B_n 2n, D_n 2n-2, E6 12, E7 18, E8 30, F4 12, H3 10, H4 30, I_2(m) m) and N = n*h/2; the order of a Coxeter element is h
Weyl Groups: crystallographic Coxeter groups (m_ij in {2,3,4,6}): A_n, B_n = C_n, D_n, E6, E7, E8, F4 and G2 = I_2(6); the non-crystallographic ones are H3, H4 and I_2(m) for m = 5 and m >= 7
Poincare Polynomial: sum_(w in W) t**l(w) = prod_i (1 + t + ... + t**(d_i - 1)), giving abs(W) at t = 1; S_n has prod_(k=1..n)(1 + t + ... + t**(k-1)) (the Mahonian distribution of inversions)
Length Function and Bruhat Order: l(w) is the minimal word length in the generators, the number of positive roots made negative; W has a unique longest element w0 of length N, an involution
Exchange and Deletion Conditions: a word that is not reduced has a letter that can be deleted; Matsumoto theorem says two reduced words are connected by braid moves
Parabolic Subgroups: W_J for J a subset of generators is a Coxeter group; cosets have unique minimal-length representatives, and abs(W) = abs(W_J) * (number of minimal coset reps)
Isomorphisms of Small Coxeter Groups: A_2 = S3 = D3, B_2 = D4 (order 8), I_2(6) = G2 of order 12 = D6, A_3 = D_3 = S4, B_3 = S4 x Z2 (order 48), D_2 = A_1 x A_1, I_2(3) = A_2, I_2(4) = B_2
Affine Coxeter Groups: affine A_n, B_n, C_n, D_n, E6, E7, E8, F4, G2 are infinite and equal Weyl group semidirect the coroot lattice; the (2,3,7) triangle group is hyperbolic and infinite
Reflection Group Facts: a finite group generated by reflections in Euclidean space is a Coxeter group (Coxeter), and its invariant ring is polynomial (Chevalley-Shephard-Todd); complex reflection groups include G(m,p,n) of order m**n*n!/p and 34 exceptional groups
Cartan Matrix of Simply-Laced Types: A_n, D_n, E_n have all off-diagonal entries 0 or -1; the Weyl group acts on the root system with abs(roots) = n*h (A_n n(n+1), D_n 2n(n-1), E6 72, E7 126, E8 240)
Hurwitz Surfaces and Triangle Groups: the Klein quartic has automorphism group PSL(2,7) of order 168 = 84*(g-1) with g = 3, attaining the Hurwitz bound 84*(g-1) on orientation-preserving automorphisms of a genus g >= 2 surface

Triangle Groups: the rotation group (p,q,r) = <a,b,c | a**p = b**q = c**r = abc = 1> is spherical, Euclidean or hyperbolic as 1/p+1/q+1/r is > 1, = 1 or < 1; the spherical cases (2,2,n), (2,3,3), (2,3,4), (2,3,5) are D_n, A4, S4, A5; the Coxeter groups (2,3,3), (2,3,4), (2,3,5) are A3, B3, H3

==================== FINITE FIELD ARITHMETIC TABLES AND POLYNOMIAL DATA ====================

GF(4) Element Tables, Zech Logarithms and Trace Data:
GF(4) Modulus and Representation: GF(4) = GF(2)[x]/(x**2 + x + 1) with alpha = class of x primitive of order 3; elements written as digit strings c_(1)...c_0 for c_0 + c_1*alpha + ... (the digits are bits)
GF(4) Antilog Table: alpha**i for i = 0..2 is 0:01, 1:10, 2:11
GF(4) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 0): Z(0)=inf, Z(1)=2, Z(2)=1
GF(4) Minimal Polynomials: over GF(2) the minimal polynomials of alpha**i by cyclotomic coset of i mod 3 are coset {0}: x + 1; coset {1,2}: x**2 + x + 1 (their product with x is x**4 - x; machine-checked that all coefficients lie in GF(2))
GF(4) Trace Table: Tr(alpha**i) in GF(2) for i = 0..2 is 0, 1, 1, Tr(0) = 0; each value of GF(2) is taken 2 times over GF(4)
GF(4) Norm Table: N(alpha**i) = alpha**(i*3) = (alpha**3)**i, which lies in GF(2)*, so the norm maps GF(4)* onto GF(2)* with each value taken 3 times
GF(4) Normal Basis: the smallest i with {alpha**(2**k*i)} linearly independent over GF(2), k = 0..1, is i = 1, so alpha**1 is a normal element; 2 of the 3 nonzero elements are normal (machine-checked by rank over GF(2))

GF(8) Element Tables, Zech Logarithms and Trace Data:
GF(8) Modulus and Representation: GF(8) = GF(2)[x]/(x**3 + x + 1) with alpha = class of x primitive of order 7; elements written as digit strings c_(2)...c_0 for c_0 + c_1*alpha + ... (the digits are bits)
GF(8) Antilog Table: alpha**i for i = 0..6 is 0:001, 1:010, 2:100, 3:011, 4:110, 5:111, 6:101
GF(8) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 0): Z(0)=inf, Z(1)=3, Z(2)=6, Z(3)=1, Z(4)=5, Z(5)=4, Z(6)=2
GF(8) Minimal Polynomials: over GF(2) the minimal polynomials of alpha**i by cyclotomic coset of i mod 7 are coset {0}: x + 1; coset {1,2,4}: x**3 + x + 1; coset {3,6,5}: x**3 + x**2 + 1 (their product with x is x**8 - x; machine-checked that all coefficients lie in GF(2))
GF(8) Trace Table: Tr(alpha**i) in GF(2) for i = 0..6 is 1, 0, 0, 1, 0, 1, 1, Tr(0) = 0; each value of GF(2) is taken 4 times over GF(8)
GF(8) Norm Table: N(alpha**i) = alpha**(i*7) = (alpha**7)**i, which lies in GF(2)*, so the norm maps GF(8)* onto GF(2)* with each value taken 7 times
GF(8) Normal Basis: the smallest i with {alpha**(2**k*i)} linearly independent over GF(2), k = 0..2, is i = 3, so alpha**3 is a normal element; 3 of the 7 nonzero elements are normal (machine-checked by rank over GF(2))

GF(9) Element Tables, Zech Logarithms and Trace Data:
GF(9) Modulus and Representation: GF(9) = GF(3)[x]/(x**2 + x + 2) with alpha = class of x primitive of order 8; elements written as digit strings c_(1)...c_0 for c_0 + c_1*alpha + ...
GF(9) Antilog Table: alpha**i for i = 0..7 is 0:01, 1:10, 2:21, 3:22, 4:02, 5:20, 6:12, 7:11
GF(9) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 4): Z(0)=4, Z(1)=7, Z(2)=3, Z(3)=5, Z(4)=inf, Z(5)=2, Z(6)=1, Z(7)=6
GF(9) Minimal Polynomials: over GF(3) the minimal polynomials of alpha**i by cyclotomic coset of i mod 8 are coset {0}: x + 2; coset {1,3}: x**2 + x + 2; coset {2,6}: x**2 + 1; coset {4}: x + 1; coset {5,7}: x**2 + 2*x + 2 (their product with x is x**9 - x; machine-checked that all coefficients lie in GF(3))
GF(9) Trace Table: Tr(alpha**i) in GF(3) for i = 0..7 is 2, 2, 0, 2, 1, 1, 0, 1, Tr(0) = 0; each value of GF(3) is taken 3 times over GF(9)
GF(9) Norm Table: N(alpha**i) = alpha**(i*4) = (alpha**4)**i, which lies in GF(3)*, so the norm maps GF(9)* onto GF(3)* with each value taken 4 times
GF(9) Normal Basis: the smallest i with {alpha**(3**k*i)} linearly independent over GF(3), k = 0..1, is i = 1, so alpha**1 is a normal element; 4 of the 8 nonzero elements are normal (machine-checked by rank over GF(3))

GF(16) Element Tables, Zech Logarithms and Trace Data:
GF(16) Modulus and Representation: GF(16) = GF(2)[x]/(x**4 + x + 1) with alpha = class of x primitive of order 15; elements written as digit strings c_(3)...c_0 for c_0 + c_1*alpha + ... (the digits are bits)
GF(16) Antilog Table: alpha**i for i = 0..14 is 0:0001, 1:0010, 2:0100, 3:1000, 4:0011, 5:0110, 6:1100, 7:1011, 8:0101, 9:1010, 10:0111, 11:1110, 12:1111, 13:1101, 14:1001
GF(16) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 0): Z(0)=inf, Z(1)=4, Z(2)=8, Z(3)=14, Z(4)=1, Z(5)=10, Z(6)=13, Z(7)=9, Z(8)=2, Z(9)=7, Z(10)=5, Z(11)=12, Z(12)=11, Z(13)=6, Z(14)=3
GF(16) Minimal Polynomials: over GF(2) the minimal polynomials of alpha**i by cyclotomic coset of i mod 15 are coset {0}: x + 1; coset {1,2,4,8}: x**4 + x + 1; coset {3,6,12,9}: x**4 + x**3 + x**2 + x + 1; coset {5,10}: x**2 + x + 1; coset {7,14,13,11}: x**4 + x**3 + 1 (their product with x is x**16 - x; machine-checked that all coefficients lie in GF(2))
GF(16) Trace Table: Tr(alpha**i) in GF(2) for i = 0..14 is 0, 0, 0, 1, 0, 0, 1, 1, 0, 1, 0, 1, 1, 1, 1, Tr(0) = 0; each value of GF(2) is taken 8 times over GF(16)
GF(16) Norm Table: N(alpha**i) = alpha**(i*15) = (alpha**15)**i, which lies in GF(2)*, so the norm maps GF(16)* onto GF(2)* with each value taken 15 times
GF(16) Normal Basis: the smallest i with {alpha**(2**k*i)} linearly independent over GF(2), k = 0..3, is i = 3, so alpha**3 is a normal element; 8 of the 15 nonzero elements are normal (machine-checked by rank over GF(2))

GF(25) Element Tables, Zech Logarithms and Trace Data:
GF(25) Modulus and Representation: GF(25) = GF(5)[x]/(x**2 + x + 2) with alpha = class of x primitive of order 24; elements written as digit strings c_(1)...c_0 for c_0 + c_1*alpha + ...
GF(25) Antilog Table: alpha**i for i = 0..23 is 0:01, 1:10, 2:43, 3:42, 4:32, 5:44, 6:02, 7:20, 8:31, 9:34, 10:14, 11:33, 12:04, 13:40, 14:12, 15:13, 16:23, 17:11, 18:03, 19:30, 20:24, 21:21, 22:41, 23:22
GF(25) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 12): Z(0)=6, Z(1)=17, Z(2)=5, Z(3)=2, Z(4)=11, Z(5)=13, Z(6)=18, Z(7)=21, Z(8)=4, Z(9)=19, Z(10)=1, Z(11)=9, Z(12)=inf, Z(13)=22, Z(14)=15, Z(15)=10, Z(16)=20, Z(17)=14, Z(18)=12, Z(19)=8, Z(20)=7, Z(21)=23, Z(22)=3, Z(23)=16
GF(25) Minimal Polynomials: over GF(5) the minimal polynomials of alpha**i by cyclotomic coset of i mod 24 are coset {0}: x + 4; coset {1,5}: x**2 + x + 2; coset {2,10}: x**2 + 3*x + 4; coset {3,15}: x**2 + 3; coset {4,20}: x**2 + 4*x + 1; coset {6}: x + 3; coset {7,11}: x**2 + 2*x + 3; coset {8,16}: x**2 + x + 1; coset {9,21}: x**2 + 2; coset {12}: x + 1; coset {13,17}: x**2 + 4*x + 2; coset {14,22}: x**2 + 2*x + 4; coset {18}: x + 2; coset {19,23}: x**2 + 3*x + 3 (their product with x is x**25 - x; machine-checked that all coefficients lie in GF(5))
GF(25) Trace Table: Tr(alpha**i) in GF(5) for i = 0..23 is 2, 4, 2, 0, 1, 4, 4, 3, 4, 0, 2, 3, 3, 1, 3, 0, 4, 1, 1, 2, 1, 0, 3, 2, Tr(0) = 0; each value of GF(5) is taken 5 times over GF(25)
GF(25) Norm Table: N(alpha**i) = alpha**(i*6) = (alpha**6)**i, which lies in GF(5)*, so the norm maps GF(25)* onto GF(5)* with each value taken 6 times
GF(25) Normal Basis: the smallest i with {alpha**(5**k*i)} linearly independent over GF(5), k = 0..1, is i = 1, so alpha**1 is a normal element; 16 of the 24 nonzero elements are normal (machine-checked by rank over GF(5))

GF(27) Element Tables, Zech Logarithms and Trace Data:
GF(27) Modulus and Representation: GF(27) = GF(3)[x]/(x**3 + 2*x + 1) with alpha = class of x primitive of order 26; elements written as digit strings c_(2)...c_0 for c_0 + c_1*alpha + ...
GF(27) Antilog Table: alpha**i for i = 0..25 is 0:001, 1:010, 2:100, 3:012, 4:120, 5:212, 6:111, 7:122, 8:202, 9:011, 10:110, 11:112, 12:102, 13:002, 14:020, 15:200, 16:021, 17:210, 18:121, 19:222, 20:211, 21:101, 22:022, 23:220, 24:221, 25:201
GF(27) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 13): Z(0)=13, Z(1)=9, Z(2)=21, Z(3)=1, Z(4)=18, Z(5)=17, Z(6)=11, Z(7)=4, Z(8)=15, Z(9)=3, Z(10)=6, Z(11)=10, Z(12)=2, Z(13)=inf, Z(14)=16, Z(15)=25, Z(16)=22, Z(17)=20, Z(18)=7, Z(19)=23, Z(20)=5, Z(21)=12, Z(22)=14, Z(23)=24, Z(24)=19, Z(25)=8
GF(27) Minimal Polynomials: over GF(3) the minimal polynomials of alpha**i by cyclotomic coset of i mod 26 are coset {0}: x + 2; coset {1,3,9}: x**3 + 2*x + 1; coset {2,6,18}: x**3 + x**2 + x + 2; coset {4,12,10}: x**3 + x**2 + 2; coset {5,15,19}: x**3 + 2*x**2 + x + 1; coset {7,21,11}: x**3 + x**2 + 2*x + 1; coset {8,24,20}: x**3 + 2*x**2 + 2*x + 2; coset {13}: x + 1; coset {14,16,22}: x**3 + 2*x + 2; coset {17,25,23}: x**3 + 2*x**2 + 1 (their product with x is x**27 - x; machine-checked that all coefficients lie in GF(3))
GF(27) Trace Table: Tr(alpha**i) in GF(3) for i = 0..25 is 0, 0, 2, 0, 2, 1, 2, 2, 1, 0, 2, 2, 2, 0, 0, 1, 0, 1, 2, 1, 1, 2, 0, 1, 1, 1, Tr(0) = 0; each value of GF(3) is taken 9 times over GF(27)
GF(27) Norm Table: N(alpha**i) = alpha**(i*13) = (alpha**13)**i, which lies in GF(3)*, so the norm maps GF(27)* onto GF(3)* with each value taken 13 times
GF(27) Normal Basis: the smallest i with {alpha**(3**k*i)} linearly independent over GF(3), k = 0..2, is i = 2, so alpha**2 is a normal element; 18 of the 26 nonzero elements are normal (machine-checked by rank over GF(3))

GF(32) Element Tables, Zech Logarithms and Trace Data:
GF(32) Modulus and Representation: GF(32) = GF(2)[x]/(x**5 + x**2 + 1) with alpha = class of x primitive of order 31; elements written as digit strings c_(4)...c_0 for c_0 + c_1*alpha + ... (the digits are bits)
GF(32) Antilog Table: alpha**i for i = 0..30 is 0:00001, 1:00010, 2:00100, 3:01000, 4:10000, 5:00101, 6:01010, 7:10100, 8:01101, 9:11010, 10:10001, 11:00111, 12:01110, 13:11100, 14:11101, 15:11111, 16:11011, 17:10011, 18:00011, 19:00110, 20:01100, 21:11000, 22:10101, 23:01111, 24:11110, 25:11001, 26:10111, 27:01011, 28:10110, 29:01001, 30:10010
GF(32) Zech Logarithm Table: Z(i) defined by 1 + alpha**i = alpha**Z(i) (written inf where the sum is 0, which happens only for i = 0): Z(0)=inf, Z(1)=18, Z(2)=5, Z(3)=29, Z(4)=10, Z(5)=2, Z(6)=27, Z(7)=22, Z(8)=20, Z(9)=16, Z(10)=4, Z(11)=19, Z(12)=23, Z(13)=14, Z(14)=13, Z(15)=24, Z(16)=9, Z(17)=30, Z(18)=1, Z(19)=11, Z(20)=8, Z(21)=25, Z(22)=7, Z(23)=12, Z(24)=15, Z(25)=21, Z(26)=28, Z(27)=6, Z(28)=26, Z(29)=3, Z(30)=17
GF(32) Minimal Polynomials: over GF(2) the minimal polynomials of alpha**i by cyclotomic coset of i mod 31 are coset {0}: x + 1; coset {1,2,4,8,16}: x**5 + x**2 + 1; coset {3,6,12,24,17}: x**5 + x**4 + x**3 + x**2 + 1; coset {5,10,20,9,18}: x**5 + x**4 + x**2 + x + 1; coset {7,14,28,25,19}: x**5 + x**3 + x**2 + x + 1; coset {11,22,13,26,21}: x**5 + x**4 + x**3 + x + 1; coset {15,30,29,27,23}: x**5 + x**3 + 1 (their product with x is x**32 - x; machine-checked that all coefficients lie in GF(2))
GF(32) Trace Table: Tr(alpha**i) in GF(2) for i = 0..30 is 1, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1, 0, 1, 1, 1, 0, 1, 0, 1, 0, 0, 0, 0, Tr(0) = 0; each value of GF(2) is taken 16 times over GF(32)
GF(32) Norm Table: N(alpha**i) = alpha**(i*31) = (alpha**31)**i, which lies in GF(2)*, so the norm maps GF(32)* onto GF(2)* with each value taken 31 times
GF(32) Normal Basis: the smallest i with {alpha**(2**k*i)} linearly independent over GF(2), k = 0..4, is i = 3, so alpha**3 is a normal element; 15 of the 31 nonzero elements are normal (machine-checked by rank over GF(2))

Smallest Primitive Polynomials Over Small Prime Fields by Degree:
| name | data |
|---|---|
| **Smallest Primitive Polynomial Over GF(2) by Degree** | |
| GF(2) Primitive Degree 2 | x**2 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 3 | x**3 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 4 | x**4 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 5 | x**5 + x**2 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 6 | x**6 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 7 | x**7 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 8 | x**8 + x**4 + x**3 + x**2 + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 9 | x**9 + x**4 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 10 | x**10 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 11 | x**11 + x**2 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 12 | x**12 + x**6 + x**4 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 13 | x**13 + x**4 + x**3 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 14 | x**14 + x**5 + x**3 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 15 | x**15 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 16 | x**16 + x**5 + x**3 + x**2 + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 17 | x**17 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 18 | x**18 + x**5 + x**2 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 19 | x**19 + x**5 + x**2 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 20 | x**20 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 21 | x**21 + x**2 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 22 | x**22 + x + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 23 | x**23 + x**5 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 24 | x**24 + x**4 + x**3 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 25 | x**25 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 26 | x**26 + x**6 + x**2 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 27 | x**27 + x**5 + x**2 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 28 | x**28 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 29 | x**29 + x**2 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 30 | x**30 + x**6 + x**4 + x + 1 (smallest low-order bit pattern; 5 terms) |
| GF(2) Primitive Degree 31 | x**31 + x**3 + 1 (smallest low-order bit pattern; 3 terms) |
| GF(2) Primitive Degree 32 | x**32 + x**7 + x**5 + x**3 + x**2 + x + 1 (smallest low-order bit pattern; 7 terms) |
| **Smallest Primitive Polynomial Over GF(3) by Degree** | |
| GF(3) Primitive Degree 2 | x**2 + x + 2 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 3 | x**3 + 2*x + 1 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 4 | x**4 + x + 2 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 5 | x**5 + 2*x + 1 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 6 | x**6 + x + 2 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 7 | x**7 + x**2 + 2*x + 1 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 8 | x**8 + x**3 + 2 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 9 | x**9 + 2*x**3 + x**2 + 1 (smallest base-3 low-order pattern) |
| GF(3) Primitive Degree 10 | x**10 + x**3 + x + 2 (smallest base-3 low-order pattern) |
| **Smallest Primitive Polynomial Over GF(5) by Degree** | |
| GF(5) Primitive Degree 2 | x**2 + x + 2 |
| GF(5) Primitive Degree 3 | x**3 + 3*x + 2 |
| GF(5) Primitive Degree 4 | x**4 + x**2 + 2*x + 2 |
| GF(5) Primitive Degree 5 | x**5 + 4*x + 2 |
| GF(5) Primitive Degree 6 | x**6 + x + 2 |
| **Smallest Primitive Polynomial Over GF(7) by Degree** | |
| GF(7) Primitive Degree 2 | x**2 + x + 3 |
| GF(7) Primitive Degree 3 | x**3 + 3*x + 2 |
| GF(7) Primitive Degree 4 | x**4 + x**2 + 3*x + 5 |

Irreducible Trinomials Over GF(2) Up To Degree 40:
| name | data |
|---|---|
| **Irreducible Trinomials x**n + x**k + 1 Over GF(2)** | |
| Trinomial Degree 2 | k = 1 (k and 2-k give reciprocal pairs) |
| Trinomial Degree 3 | k = 1 (k and 3-k give reciprocal pairs) |
| Trinomial Degree 4 | k = 1 (k and 4-k give reciprocal pairs) |
| Trinomial Degree 5 | k = 2 (k and 5-k give reciprocal pairs) |
| Trinomial Degree 6 | k = 1, 3 (k and 6-k give reciprocal pairs) |
| Trinomial Degree 7 | k = 1, 3 (k and 7-k give reciprocal pairs) |
| Trinomial Degree 8 | none |
| Trinomial Degree 9 | k = 1, 4 (k and 9-k give reciprocal pairs) |
| Trinomial Degree 10 | k = 3 (k and 10-k give reciprocal pairs) |
| Trinomial Degree 11 | k = 2 (k and 11-k give reciprocal pairs) |
| Trinomial Degree 12 | k = 3, 5 (k and 12-k give reciprocal pairs) |
| Trinomial Degree 13 | none |
| Trinomial Degree 14 | k = 5 (k and 14-k give reciprocal pairs) |
| Trinomial Degree 15 | k = 1, 4, 7 (k and 15-k give reciprocal pairs) |
| Trinomial Degree 16 | none |
| Trinomial Degree 17 | k = 3, 5, 6 (k and 17-k give reciprocal pairs) |
| Trinomial Degree 18 | k = 3, 7, 9 (k and 18-k give reciprocal pairs) |
| Trinomial Degree 19 | none |
| Trinomial Degree 20 | k = 3, 5 (k and 20-k give reciprocal pairs) |
| Trinomial Degree 21 | k = 2, 7 (k and 21-k give reciprocal pairs) |
| Trinomial Degree 22 | k = 1 (k and 22-k give reciprocal pairs) |
| Trinomial Degree 23 | k = 5, 9 (k and 23-k give reciprocal pairs) |
| Trinomial Degree 24 | none |
| Trinomial Degree 25 | k = 3, 7 (k and 25-k give reciprocal pairs) |
| Trinomial Degree 26 | none |
| Trinomial Degree 27 | none |
| Trinomial Degree 28 | k = 1, 3, 9, 13 (k and 28-k give reciprocal pairs) |
| Trinomial Degree 29 | k = 2 (k and 29-k give reciprocal pairs) |
| Trinomial Degree 30 | k = 1, 9 (k and 30-k give reciprocal pairs) |
| Trinomial Degree 31 | k = 3, 6, 7, 13 (k and 31-k give reciprocal pairs) |
| Trinomial Degree 32 | none |
| Trinomial Degree 33 | k = 10, 13 (k and 33-k give reciprocal pairs) |
| Trinomial Degree 34 | k = 7 (k and 34-k give reciprocal pairs) |
| Trinomial Degree 35 | k = 2 (k and 35-k give reciprocal pairs) |
| Trinomial Degree 36 | k = 9, 11, 15 (k and 36-k give reciprocal pairs) |
| Trinomial Degree 37 | none |
| Trinomial Degree 38 | none |
| Trinomial Degree 39 | k = 4, 8, 14 (k and 39-k give reciprocal pairs) |
| Trinomial Degree 40 | none |

Primitive Element and Polynomial Counts for Small Fields:
| name | data |
|---|---|
| **Primitive Elements of Small Fields** | |
| Primitive Elements of GF(4) | 2 primitive elements (phi(3)), 1 primitive polynomials of degree 2 over GF(2) (phi(3)/2) |
| Primitive Elements of GF(5) | 2 primitive roots modulo 5 (phi(4)), generators of the cyclic group of order 4 |
| Primitive Elements of GF(7) | 2 primitive roots modulo 7 (phi(6)), generators of the cyclic group of order 6 |
| Primitive Elements of GF(8) | 6 primitive elements (phi(7)), 2 primitive polynomials of degree 3 over GF(2) (phi(7)/3) |
| Primitive Elements of GF(9) | 4 primitive elements (phi(8)), 2 primitive polynomials of degree 2 over GF(3) (phi(8)/2) |
| Primitive Elements of GF(16) | 8 primitive elements (phi(15)), 2 primitive polynomials of degree 4 over GF(2) (phi(15)/4) |
| Primitive Elements of GF(25) | 8 primitive elements (phi(24)), 4 primitive polynomials of degree 2 over GF(5) (phi(24)/2) |
| Primitive Elements of GF(27) | 12 primitive elements (phi(26)), 4 primitive polynomials of degree 3 over GF(3) (phi(26)/3) |
| Primitive Elements of GF(32) | 30 primitive elements (phi(31)), 6 primitive polynomials of degree 5 over GF(2) (phi(31)/5) |
| **Primitive Polynomial Counts** | |
| Primitive Polynomials Over GF(4) | degree n = 1..6: 2, 4, 12, 32, 120, 288 (phi(4**n - 1)/n) |
| Primitive Polynomials Over GF(5) | degree n = 1..6: 2, 4, 20, 48, 280, 720 (phi(5**n - 1)/n) |
| Primitive Polynomials Over GF(7) | degree n = 1..6: 2, 8, 36, 160, 1120, 6048 (phi(7**n - 1)/n) |
| Primitive Polynomials Over GF(8) | degree n = 1..6: 6, 18, 144, 432, 5400, 23328 (phi(8**n - 1)/n) |
| Primitive Polynomials Over GF(9) | degree n = 1..6: 4, 16, 96, 640, 5280, 27648 (phi(9**n - 1)/n) |

Element Degrees, Subfield Lattices and Conway Polynomials:
Element Degree Distribution of GF(2**6): the 64 elements have degree d over GF(2) for d dividing 6 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 3: 6, degree 6: 54; they sum to 64
Element Degree Distribution of GF(2**8): the 256 elements have degree d over GF(2) for d dividing 8 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 4: 12, degree 8: 240; they sum to 256
Element Degree Distribution of GF(2**9): the 512 elements have degree d over GF(2) for d dividing 9 with counts (Moebius inversion) degree 1: 2, degree 3: 6, degree 9: 504; they sum to 512
Element Degree Distribution of GF(2**10): the 1024 elements have degree d over GF(2) for d dividing 10 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 5: 30, degree 10: 990; they sum to 1024
Element Degree Distribution of GF(2**12): the 4096 elements have degree d over GF(2) for d dividing 12 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 3: 6, degree 4: 12, degree 6: 54, degree 12: 4020; they sum to 4096
Element Degree Distribution of GF(2**16): the 65536 elements have degree d over GF(2) for d dividing 16 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 4: 12, degree 8: 240, degree 16: 65280; they sum to 65536
Element Degree Distribution of GF(3**4): the 81 elements have degree d over GF(3) for d dividing 4 with counts (Moebius inversion) degree 1: 3, degree 2: 6, degree 4: 72; they sum to 81
Element Degree Distribution of GF(3**6): the 729 elements have degree d over GF(3) for d dividing 6 with counts (Moebius inversion) degree 1: 3, degree 2: 6, degree 3: 24, degree 6: 696; they sum to 729
Element Degree Distribution of GF(5**4): the 625 elements have degree d over GF(5) for d dividing 4 with counts (Moebius inversion) degree 1: 5, degree 2: 20, degree 4: 600; they sum to 625
Element Degree Distribution of GF(7**4): the 2401 elements have degree d over GF(7) for d dividing 4 with counts (Moebius inversion) degree 1: 7, degree 2: 42, degree 4: 2352; they sum to 2401
Element Degree Distribution of GF(2**24): the 16777216 elements have degree d over GF(2) for d dividing 24 with counts (Moebius inversion) degree 1: 2, degree 2: 2, degree 3: 6, degree 4: 12, degree 6: 54, degree 8: 240, degree 12: 4020, degree 24: 16772880; they sum to 16777216
Element Degree Distribution of GF(3**12): the 531441 elements have degree d over GF(3) for d dividing 12 with counts (Moebius inversion) degree 1: 3, degree 2: 6, degree 3: 24, degree 4: 72, degree 6: 696, degree 12: 530640; they sum to 531441
| name | data |
|---|---|
| **Subfield Lattice Sizes** | |
| Subfields of GF(2**12) | 6 subfields GF(2**d) for d = 1, 2, 3, 4, 6, 12, lattice isomorphic to the divisor lattice of 12 (inclusion iff d divides d') |
| Subfields of GF(2**24) | 8 subfields GF(2**d) for d = 1, 2, 3, 4, 6, 8, 12, 24, lattice isomorphic to the divisor lattice of 24 (inclusion iff d divides d') |
| Subfields of GF(2**30) | 8 subfields GF(2**d) for d = 1, 2, 3, 5, 6, 10, 15, 30, lattice isomorphic to the divisor lattice of 30 (inclusion iff d divides d') |
| Subfields of GF(2**36) | 9 subfields GF(2**d) for d = 1, 2, 3, 4, 6, 9, 12, 18, 36, lattice isomorphic to the divisor lattice of 36 (inclusion iff d divides d') |
| Subfields of GF(2**60) | 12 subfields GF(2**d) for d = 1, 2, 3, 4, 5, 6, 10, 12, 15, 20, 30, 60, lattice isomorphic to the divisor lattice of 60 (inclusion iff d divides d') |
| Subfields of GF(3**12) | 6 subfields GF(3**d) for d = 1, 2, 3, 4, 6, 12, lattice isomorphic to the divisor lattice of 12 (inclusion iff d divides d') |
| Subfields of GF(2**64) | 7 subfields GF(2**d) for d = 1, 2, 4, 8, 16, 32, 64, lattice isomorphic to the divisor lattice of 64 (inclusion iff d divides d') |
| Subfields of GF(5**18) | 6 subfields GF(5**d) for d = 1, 2, 3, 6, 9, 18, lattice isomorphic to the divisor lattice of 18 (inclusion iff d divides d') |
Conway Polynomials Small Cases: Conway polynomial C(p,n) is the lexicographically least primitive polynomial of degree n over GF(p) whose roots map to roots of C(p,m) for m dividing n; the table of Luebeck gives GF(2**2): x**2 + x + 1; GF(2**3): x**3 + x + 1; GF(2**4): x**4 + x + 1; GF(2**5): x**5 + x**2 + 1; GF(2**6): x**6 + x**4 + x**3 + x + 1; GF(2**7): x**7 + x + 1; GF(2**8): x**8 + x**4 + x**3 + x**2 + 1; GF(3**2): x**2 + 2*x + 2; GF(3**3): x**3 + 2*x + 1; GF(3**4): x**4 + 2*x**3 + 2; GF(3**5): x**5 + 2*x + 1; GF(5**2): x**2 + 4*x + 2; GF(5**3): x**3 + 3*x + 3; GF(7**2): x**2 + 6*x + 3; GF(7**3): x**3 + 6*x**2 + 4; GF(11**2): x**2 + 7*x + 2 (the primitivity of every listed polynomial is machine-checked, the compatibility and minimality conditions are not rechecked)

Finite Field Computation Identities and Structure Facts:
Zech Logarithm Addition Rule: with alpha primitive and Z(i) defined by 1 + alpha**i = alpha**Z(i), alpha**i + alpha**j = alpha**(i + Z(j-i)) (exponents mod q-1), so one addition costs one table lookup and two integer additions; the sum is 0 exactly when j - i = (q-1)/2 (q odd) or i = j (q even)
Zech Logarithm Symmetries: Z(-i) = Z(i) - i, Z(p*i) = p*Z(i) mod q-1 (Frobenius), and in characteristic 2 Z(Z(i)) = i (an involution on the nonzero exponents), so only about q/(2*n) values need storing
Frobenius Automorphism Group: Gal(GF(p**n)/GF(p)) is cyclic of order n generated by x -> x**p; the fixed field of x -> x**(p**d) inside GF(p**n) is GF(p**gcd(d,n))
Subfield Criterion: GF(p**m) is contained in GF(p**n) iff m divides n, and then the subfield is unique and equals the set of roots of x**(p**m) - x; GF(p**n) has exactly tau(n) subfields
Sum of Powers Over a Finite Field: for k >= 1 the sum over x in GF(q) of x**k equals -1 if (q-1) divides k and 0 otherwise; the sum of all elements is 0 for q > 2 and the product of all nonzero elements is -1 (Wilson)
Trace Map Properties: Tr(x) = x + x**p + ... + x**(p**(n-1)) is GF(p)-linear and onto, Tr(x**p) = Tr(x), each value is taken q/p times, and every GF(p)-linear functional on GF(q) is x -> Tr(a*x) for a unique a
Additive Hilbert 90: for x in GF(p**n), Tr(x) = 0 iff x = y**p - y for some y in GF(p**n); consequently x**p - x - a is irreducible over GF(q) iff Tr(a) != 0 (Artin-Schreier polynomial), for a in GF(q) with q = p**n
Norm Map Properties: N(x) = x**((q-1)/(p-1)) is multiplicative and maps GF(q)* onto GF(p)* with kernel of order (q-1)/(p-1); multiplicative Hilbert 90 says N(x) = 1 iff x = y**(p-1) for some y
Dual Basis: for a basis {b_i} of GF(q**n) over GF(q) the dual basis {c_j} with Tr(b_i*c_j) = delta_ij is unique; for the polynomial basis {1, alpha, ..., alpha**(n-1)} with f(x)/(x-alpha) = beta_0 + beta_1*x + ... + beta_(n-1)*x**(n-1), the dual basis is {beta_j / f'(alpha)} (Euler)
Normal Basis Count: GF(q**n) has a normal basis over GF(q) (normal basis theorem); the number of normal elements is the number of units of GF(q)[x]/(x**n-1), i.e. Phi_q(x**n-1) = q**n * prod over irreducible factors g of x**n - 1 of (1 - q**(-deg g))
Primitive Normal Basis Theorem: every extension of finite fields GF(q**n)/GF(q) contains a primitive normal element (Lenstra-Schoof 1987 with the remaining cases settled by Cohen-Huczynska 2003)
Power Equation Solutions: x**d = a with a != 0 in GF(q) has gcd(d,q-1) solutions if a**((q-1)/gcd(d,q-1)) = 1 and none otherwise; so the number of nonzero d-th powers is (q-1)/gcd(d,q-1)
Quadratic Elements: GF(q), q odd, has (q-1)/2 nonzero squares; -1 is a square iff q = 1 mod 4; 2 is a square in GF(p) iff p = +-1 mod 8
Gauss Sum Magnitude: for a nontrivial multiplicative character chi and nontrivial additive character psi of GF(q), abs(sum_x chi(x)*psi(x)) = sqrt(q); for the quadratic character over GF(p) the sum is sqrt(p) (p = 1 mod 4) or i*sqrt(p) (p = 3 mod 4)
Permutation Monomials and Dickson Polynomials: x**d permutes GF(q) iff gcd(d, q-1) = 1; the Dickson polynomial D_d(x,a), a != 0, permutes GF(q) iff gcd(d, q**2-1) = 1; there are q! permutation polynomials of degree < q
Linearized Polynomials: L(x) = sum_(i=0..m) a_i*x**(q**i) is GF(q)-linear on any extension, its roots in GF(q**n) form a GF(q)-subspace of dimension at most m, and composition corresponds to the symbolic product of the associated conventional polynomials modulo x**n - 1
Self-Reciprocal Irreducible Polynomials: the number of monic irreducible self-reciprocal polynomials of degree 2n over GF(2) is (1/(2n)) * sum over odd d dividing n of mu(d)*2**(n/d), giving 1, 1, 1 for n = 1, 2, 3 (x**2+x+1, x**4+x**3+x**2+x+1, x**6+x**3+1)
Irreducibility of Trinomials by Swan: Stickelberger-Swan parity criterion decides the number of irreducible factors of x**n + x**k + 1 over GF(2) by the discriminant; for n = 0 mod 8 no trinomial is irreducible, so the trinomial table is empty at degrees 8, 16, 24, 32, 40 (machine-checked), and also at 13, 19, 26, 27, 37, 38 up to degree 40


==================== SMALL GROUP DATA, CLASS EQUATIONS, PRESENTATIONS AND CHARACTER TABLES ====================

Group Counts by Order 33 to 100 With Abelian and Nilpotent Counts:
| name | data |
|---|---|
| **Groups of Order 33 to 100: Total, Abelian, Nilpotent** | |
| Count at Order 33 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 34 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 35 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 36 | 14 groups, 4 abelian, 4 nilpotent, 10 nonabelian |
| Count at Order 37 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 38 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 39 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 40 | 14 groups, 3 abelian, 5 nilpotent, 11 nonabelian |
| Count at Order 41 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 42 | 6 groups, 1 abelian, 1 nilpotent, 5 nonabelian |
| Count at Order 43 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 44 | 4 groups, 2 abelian, 2 nilpotent, 2 nonabelian |
| Count at Order 45 | 2 groups, 2 abelian, 2 nilpotent, 0 nonabelian |
| Count at Order 46 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 47 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 48 | 52 groups, 5 abelian, 14 nilpotent, 47 nonabelian |
| Count at Order 49 | 2 groups, 2 abelian, 2 nilpotent, 0 nonabelian |
| Count at Order 50 | 5 groups, 2 abelian, 2 nilpotent, 3 nonabelian |
| Count at Order 51 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 52 | 5 groups, 2 abelian, 2 nilpotent, 3 nonabelian |
| Count at Order 53 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 54 | 15 groups, 3 abelian, 5 nilpotent, 12 nonabelian |
| Count at Order 55 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 56 | 13 groups, 3 abelian, 5 nilpotent, 10 nonabelian |
| Count at Order 57 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 58 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 59 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 60 | 13 groups, 2 abelian, 2 nilpotent, 11 nonabelian |
| Count at Order 61 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 62 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 63 | 4 groups, 2 abelian, 2 nilpotent, 2 nonabelian |
| Count at Order 64 | 267 groups, 11 abelian, 267 nilpotent, 256 nonabelian |
| Count at Order 65 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 66 | 4 groups, 1 abelian, 1 nilpotent, 3 nonabelian |
| Count at Order 67 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 68 | 5 groups, 2 abelian, 2 nilpotent, 3 nonabelian |
| Count at Order 69 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 70 | 4 groups, 1 abelian, 1 nilpotent, 3 nonabelian |
| Count at Order 71 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 72 | 50 groups, 6 abelian, 10 nilpotent, 44 nonabelian |
| Count at Order 73 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 74 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 75 | 3 groups, 2 abelian, 2 nilpotent, 1 nonabelian |
| Count at Order 76 | 4 groups, 2 abelian, 2 nilpotent, 2 nonabelian |
| Count at Order 77 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 78 | 6 groups, 1 abelian, 1 nilpotent, 5 nonabelian |
| Count at Order 79 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 80 | 52 groups, 5 abelian, 14 nilpotent, 47 nonabelian |
| Count at Order 81 | 15 groups, 5 abelian, 15 nilpotent, 10 nonabelian |
| Count at Order 82 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 83 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 84 | 15 groups, 2 abelian, 2 nilpotent, 13 nonabelian |
| Count at Order 85 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 86 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 87 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 88 | 12 groups, 3 abelian, 5 nilpotent, 9 nonabelian |
| Count at Order 89 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 90 | 10 groups, 2 abelian, 2 nilpotent, 8 nonabelian |
| Count at Order 91 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 92 | 4 groups, 2 abelian, 2 nilpotent, 2 nonabelian |
| Count at Order 93 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 94 | 2 groups, 1 abelian, 1 nilpotent, 1 nonabelian |
| Count at Order 95 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 96 | 231 groups, 7 abelian, 51 nilpotent, 224 nonabelian |
| Count at Order 97 | 1 groups, 1 abelian, 1 nilpotent, cyclic only |
| Count at Order 98 | 5 groups, 2 abelian, 2 nilpotent, 3 nonabelian |
| Count at Order 99 | 2 groups, 2 abelian, 2 nilpotent, 0 nonabelian |
| Count at Order 100 | 16 groups, 4 abelian, 4 nilpotent, 12 nonabelian |

Computed Invariants of Selected Groups of Order 32 to 720:
| name | data |
|---|---|
| **Order 32** | |
| D16 | nonabelian, classes 11, centre 2, derived 8, exponent 16, elements by order {1:1,2:17,4:2,8:4,16:8}, Sylow counts n_2 = 1, abs(Aut) 128 |
| Q32 | nonabelian, classes 11, centre 2, derived 8, exponent 16, elements by order {1:1,2:1,4:18,8:4,16:8}, Sylow counts n_2 = 1, abs(Aut) 128 |
| SD32 | nonabelian, classes 11, centre 2, derived 8, exponent 16, elements by order {1:1,2:9,4:10,8:4,16:8}, Sylow counts n_2 = 1, abs(Aut) 64 |
| M32 | nonabelian, classes 20, centre 8, derived 2, exponent 16, elements by order {1:1,2:3,4:4,8:8,16:16}, Sylow counts n_2 = 1, abs(Aut) 32 |
| C2xD8 | nonabelian, classes 14, centre 4, derived 4, exponent 8, elements by order {1:1,2:19,4:4,8:8}, Sylow counts n_2 = 1, abs(Aut) 256 |
| C2xQ16 | nonabelian, classes 14, centre 4, derived 4, exponent 8, elements by order {1:1,2:3,4:20,8:8}, Sylow counts n_2 = 1, abs(Aut) 256 |
| C4xD4 | nonabelian, classes 20, centre 8, derived 2, exponent 4, elements by order {1:1,2:11,4:20}, Sylow counts n_2 = 1, abs(Aut) 128 |
| C4xQ8 | nonabelian, classes 20, centre 8, derived 2, exponent 4, elements by order {1:1,2:3,4:28}, Sylow counts n_2 = 1, abs(Aut) 384 |
| C2^2xD4 | nonabelian, classes 20, centre 8, derived 2, exponent 4, elements by order {1:1,2:23,4:8}, Sylow counts n_2 = 1 |
| C8:C4 (x**8 = 1, y**4 = 1, y*x*y**-1 = x**5) | nonabelian, classes 20, centre 8, derived 2, exponent 8, elements by order {1:1,2:3,4:12,8:16}, Sylow counts n_2 = 1 |
| **Order 36** | |
| D18 | nonabelian, classes 12, centre 2, derived 9, exponent 18, elements by order {1:1,2:19,3:2,6:2,9:6,18:6}, Sylow counts n_2 = 9, n_3 = 1, abs(Aut) 108 |
| Dic9 | nonabelian, classes 12, centre 2, derived 9, exponent 36, elements by order {1:1,2:1,3:2,4:18,6:2,9:6,18:6}, Sylow counts n_2 = 9, n_3 = 1, abs(Aut) 108 |
| S3xS3 | nonabelian, classes 9, centre 1, derived 9, exponent 6, elements by order {1:1,2:15,3:8,6:12}, Sylow counts n_2 = 9, n_3 = 1, abs(Aut) 72 |
| C3xA4 | nonabelian, classes 12, centre 3, derived 4, exponent 6, elements by order {1:1,2:3,3:26,6:6}, Sylow counts n_2 = 1, n_3 = 4, abs(Aut) 144 |
| C3xDic3 | nonabelian, classes 18, centre 6, derived 3, exponent 12, elements by order {1:1,2:1,3:8,4:6,6:8,12:12}, Sylow counts n_2 = 3, n_3 = 1, abs(Aut) 24 |
| C6xS3 | nonabelian, classes 18, centre 6, derived 3, exponent 6, elements by order {1:1,2:7,3:8,6:20}, Sylow counts n_2 = 3, n_3 = 1, abs(Aut) 24 |
| **Order 39** | |
| C13:C3 | nonabelian, classes 7, centre 1, derived 13, exponent 39, elements by order {1:1,3:26,13:12}, Sylow counts n_3 = 13, n_13 = 1, abs(Aut) 156 |
| **Order 40** | |
| D20 | nonabelian, classes 13, centre 2, derived 10, exponent 20, elements by order {1:1,2:21,4:2,5:4,10:4,20:8}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 160 |
| Dic10 | nonabelian, classes 13, centre 2, derived 10, exponent 20, elements by order {1:1,2:1,4:22,5:4,10:4,20:8}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 160 |
| C5:C8 (y acts on C5 by inversion) | nonabelian, classes 16, centre 4, derived 5, exponent 40, elements by order {1:1,2:1,4:2,5:4,8:20,10:4,20:8}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 80 |
| C5xD4 | nonabelian, classes 25, centre 10, derived 2, exponent 20, elements by order {1:1,2:5,4:2,5:4,10:20,20:8}, Sylow counts n_2 = 1, n_5 = 1, abs(Aut) 32 |
| C5xQ8 | nonabelian, classes 25, centre 10, derived 2, exponent 20, elements by order {1:1,2:1,4:6,5:4,10:4,20:24}, Sylow counts n_2 = 1, n_5 = 1, abs(Aut) 96 |
| C2xF20 | nonabelian, classes 10, centre 2, derived 5, exponent 20, elements by order {1:1,2:11,4:20,5:4,10:4}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 40 |
| C4xD5 | nonabelian, classes 16, centre 4, derived 5, exponent 20, elements by order {1:1,2:11,4:12,5:4,10:4,20:8}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 80 |
| **Order 42** | |
| D21 | nonabelian, classes 12, centre 1, derived 21, exponent 42, elements by order {1:1,2:21,3:2,7:6,21:12}, Sylow counts n_2 = 21, n_3 = 1, n_7 = 1, abs(Aut) 252 |
| F42 = C7:C6 = AGL(1,7) | nonabelian, classes 7, centre 1, derived 7, exponent 42, elements by order {1:1,2:7,3:14,6:14,7:6}, Sylow counts n_2 = 7, n_3 = 7, n_7 = 1, abs(Aut) 42 |
| C3xD7 | nonabelian, classes 15, centre 3, derived 7, exponent 42, elements by order {1:1,2:7,3:2,6:14,7:6,21:12}, Sylow counts n_2 = 7, n_3 = 1, n_7 = 1, abs(Aut) 84 |
| C7xS3 | nonabelian, classes 21, centre 7, derived 3, exponent 42, elements by order {1:1,2:3,3:2,7:6,14:18,21:12}, Sylow counts n_2 = 3, n_3 = 1, n_7 = 1, abs(Aut) 36 |
| C2xF21 | nonabelian, classes 10, centre 2, derived 7, exponent 42, elements by order {1:1,2:1,3:14,6:14,7:6,14:6}, Sylow counts n_2 = 1, n_3 = 7, n_7 = 1, abs(Aut) 42 |
| **Order 48** | |
| D24 | nonabelian, classes 15, centre 2, derived 12, exponent 24, elements by order {1:1,2:25,3:2,4:2,6:2,8:4,12:4,24:8}, Sylow counts n_2 = 3, n_3 = 1, abs(Aut) 192 |
| Dic12 | nonabelian, classes 15, centre 2, derived 12, exponent 24, elements by order {1:1,2:1,3:2,4:26,6:2,8:4,12:4,24:8}, Sylow counts n_2 = 3, n_3 = 1, abs(Aut) 192 |
| C2xS4 | nonabelian, classes 10, centre 2, derived 12, exponent 12, elements by order {1:1,2:19,3:8,4:12,6:8}, Sylow counts n_2 = 3, n_3 = 4 |
| C4xA4 | nonabelian, classes 16, centre 4, derived 4, exponent 12, elements by order {1:1,2:7,3:8,4:8,6:8,12:16}, Sylow counts n_2 = 1, n_3 = 4 |
| GL(2,3) | nonabelian, classes 8, centre 2, derived 24, exponent 24, elements by order {1:1,2:13,3:8,4:6,6:8,8:12}, Sylow counts n_2 = 3, n_3 = 4 |
| C2xSL(2,3) | nonabelian, classes 14, centre 4, derived 8, exponent 12, elements by order {1:1,2:3,3:8,4:12,6:24}, Sylow counts n_2 = 1, n_3 = 4 |
| **Order 50** | |
| D25 | nonabelian, classes 14, centre 1, derived 25, exponent 50, elements by order {1:1,2:25,5:4,25:20}, Sylow counts n_2 = 25, n_5 = 1, abs(Aut) 500 |
| C5xD5 | nonabelian, classes 20, centre 5, derived 5, exponent 10, elements by order {1:1,2:5,5:24,10:20}, Sylow counts n_2 = 5, n_5 = 1, abs(Aut) 80 |
| **Order 52** | |
| F52 = C13:C4 | nonabelian, classes 7, centre 1, derived 13, exponent 52, elements by order {1:1,2:13,4:26,13:12}, Sylow counts n_2 = 13, n_13 = 1, abs(Aut) 156 |
| D26 | nonabelian, classes 16, centre 2, derived 13, exponent 26, elements by order {1:1,2:27,13:12,26:12}, Sylow counts n_2 = 13, n_13 = 1, abs(Aut) 312 |
| Dic13 | nonabelian, classes 16, centre 2, derived 13, exponent 52, elements by order {1:1,2:1,4:26,13:12,26:12}, Sylow counts n_2 = 13, n_13 = 1, abs(Aut) 312 |
| **Order 54** | |
| D27 | nonabelian, classes 15, centre 1, derived 27, exponent 54, elements by order {1:1,2:27,3:2,9:6,27:18}, Sylow counts n_2 = 27, n_3 = 1, abs(Aut) 486 |
| C3xD9 | nonabelian, classes 18, centre 3, derived 9, exponent 18, elements by order {1:1,2:9,3:8,6:18,9:18}, Sylow counts n_2 = 9, n_3 = 1, abs(Aut) 108 |
| **Order 55** | |
| C11:C5 | nonabelian, classes 7, centre 1, derived 11, exponent 55, elements by order {1:1,5:44,11:10}, Sylow counts n_5 = 11, n_11 = 1, abs(Aut) 110 |
| **Order 56** | |
| D28 | nonabelian, classes 17, centre 2, derived 14, exponent 28, elements by order {1:1,2:29,4:2,7:6,14:6,28:12}, Sylow counts n_2 = 7, n_7 = 1, abs(Aut) 336 |
| Dic14 | nonabelian, classes 17, centre 2, derived 14, exponent 28, elements by order {1:1,2:1,4:30,7:6,14:6,28:12}, Sylow counts n_2 = 7, n_7 = 1, abs(Aut) 336 |
| AGL(1,8) = C2^3:C7 | nonabelian, classes 8, centre 1, derived 8, exponent 14, elements by order {1:1,2:7,7:48}, Sylow counts n_2 = 1, n_7 = 8 |
| **Order 57** | |
| C19:C3 | nonabelian, classes 9, centre 1, derived 19, exponent 57, elements by order {1:1,3:38,19:18}, Sylow counts n_3 = 19, n_19 = 1, abs(Aut) 342 |
| **Order 60** | |
| A5 | nonabelian, classes 5, centre 1, derived 60, exponent 30, elements by order {1:1,2:15,3:20,5:24}, Sylow counts n_2 = 5, n_3 = 10, n_5 = 6 |
| D30 | nonabelian, classes 18, centre 2, derived 15, exponent 30, elements by order {1:1,2:31,3:2,5:4,6:2,10:4,15:8,30:8}, Sylow counts n_2 = 15, n_3 = 1, n_5 = 1, abs(Aut) 240 |
| Dic15 | nonabelian, classes 18, centre 2, derived 15, exponent 60, elements by order {1:1,2:1,3:2,4:30,5:4,6:2,10:4,15:8,30:8}, Sylow counts n_2 = 15, n_3 = 1, n_5 = 1, abs(Aut) 240 |
| C5xA4 | nonabelian, classes 20, centre 5, derived 4, exponent 30, elements by order {1:1,2:3,3:8,5:4,10:12,15:32}, Sylow counts n_2 = 1, n_3 = 4, n_5 = 1 |
| S3xD5 | nonabelian, classes 12, centre 1, derived 15, exponent 30, elements by order {1:1,2:23,3:2,5:4,6:10,10:12,15:8}, Sylow counts n_2 = 15, n_3 = 1, n_5 = 1, abs(Aut) 120 |
| C5xDic3 | nonabelian, classes 30, centre 10, derived 3, exponent 60, elements by order {1:1,2:1,3:2,4:6,5:4,6:2,10:4,15:8,20:24,30:8}, Sylow counts n_2 = 3, n_3 = 1, n_5 = 1, abs(Aut) 48 |
| **Order 64** | |
| D32 | nonabelian, classes 19, centre 2, derived 16, exponent 32, elements by order {1:1,2:33,4:2,8:4,16:8,32:16}, Sylow counts n_2 = 1 |
| Q64 | nonabelian, classes 19, centre 2, derived 16, exponent 32, elements by order {1:1,2:1,4:34,8:4,16:8,32:16}, Sylow counts n_2 = 1 |
| SD64 | nonabelian, classes 19, centre 2, derived 16, exponent 32, elements by order {1:1,2:17,4:18,8:4,16:8,32:16}, Sylow counts n_2 = 1 |
| M64 | nonabelian, classes 40, centre 16, derived 2, exponent 32, elements by order {1:1,2:3,4:4,8:8,16:16,32:32}, Sylow counts n_2 = 1 |
| D4xD4 | nonabelian, classes 25, centre 4, derived 4, exponent 4, elements by order {1:1,2:35,4:28}, Sylow counts n_2 = 1 |
| Q8xQ8 | nonabelian, classes 25, centre 4, derived 4, exponent 4, elements by order {1:1,2:3,4:60}, Sylow counts n_2 = 1 |
| D4xQ8 | nonabelian, classes 25, centre 4, derived 4, exponent 4, elements by order {1:1,2:11,4:52}, Sylow counts n_2 = 1 |
| **Order 72** | |
| AGL(1,9) = C3^2:C8 | nonabelian, classes 9, centre 1, derived 9, exponent 24, elements by order {1:1,2:9,3:8,4:18,8:36}, Sylow counts n_2 = 9, n_3 = 1 |
| A4xS3 | nonabelian, classes 12, centre 1, derived 12, exponent 6, elements by order {1:1,2:15,3:26,6:30}, Sylow counts n_2 = 3, n_3 = 4 |
| S3 wr C2 = (S3xS3):C2 | nonabelian, classes 9, centre 1, derived 18, exponent 12, elements by order {1:1,2:21,3:8,4:18,6:24}, Sylow counts n_2 = 9, n_3 = 1 |
| **Order 120** | |
| S5 | nonabelian, classes 7, centre 1, derived 60, exponent 60, elements by order {1:1,2:25,3:20,4:30,5:24,6:20}, Sylow counts n_2 = 15, n_3 = 10, n_5 = 6 |
| SL(2,5) | nonabelian, classes 9, centre 2, derived 120, exponent 60, elements by order {1:1,2:1,3:20,4:30,5:24,6:20,10:24}, Sylow counts n_2 = 5, n_3 = 10, n_5 = 6 |
| **Order 125** | |
| Heisenberg group mod 5 = 5^(1+2)_+ | nonabelian, classes 29, centre 5, derived 5, exponent 5, elements by order {1:1,5:124}, Sylow counts n_5 = 1 |
| **Order 168** | |
| PSL(2,7) = GL(3,2) | nonabelian, classes 6, centre 1, derived 168, exponent 84, elements by order {1:1,2:21,3:56,4:42,7:48}, Sylow counts n_2 = 21, n_3 = 28, n_7 = 8 |
| **Order 240** | |
| AGL(1,16) = C2^4:C15 | nonabelian, classes 16, centre 1, derived 16, exponent 30, elements by order {1:1,2:15,3:32,5:64,15:128}, Sylow counts n_2 = 1, n_3 = 16, n_5 = 16 |
| **Order 343** | |
| Heisenberg group mod 7 = 7^(1+2)_+ | nonabelian, classes 55, centre 7, derived 7, exponent 7, elements by order {1:1,7:342}, Sylow counts n_7 = 1 |
| **Order 360** | |
| A6 | nonabelian, classes 7, centre 1, derived 360, exponent 60, elements by order {1:1,2:45,3:80,4:90,5:144}, Sylow counts n_2 = 45, n_3 = 10, n_5 = 36 |
| **Order 600** | |
| AGL(1,25) = C5^2:C24 | nonabelian, classes 25, centre 1, derived 25, exponent 120, elements by order {1:1,2:25,3:50,4:50,5:24,6:50,8:100,12:100,24:200}, Sylow counts n_2 = 25, n_3 = 25, n_5 = 1 |
| **Order 720** | |
| S6 | nonabelian, classes 11, centre 1, derived 360, exponent 60, elements by order {1:1,2:75,3:80,4:180,5:144,6:240}, Sylow counts n_2 = 45, n_3 = 10, n_5 = 36 |

Class Equations of Selected Groups:
Class Equation of S4: abs(G) = 24 = 1 + 3 + 2*6 + 8 (5 classes, machine-checked by enumeration)
Class Equation of S5: abs(G) = 120 = 1 + 10 + 15 + 2*20 + 24 + 30 (7 classes, machine-checked by enumeration)
Class Equation of A5: abs(G) = 60 = 1 + 2*12 + 15 + 20 (5 classes, machine-checked by enumeration)
Class Equation of A6: abs(G) = 360 = 1 + 2*40 + 45 + 2*72 + 90 (7 classes, machine-checked by enumeration)
Class Equation of S6: abs(G) = 720 = 1 + 2*15 + 2*40 + 45 + 2*90 + 2*120 + 144 (11 classes, machine-checked by enumeration)
Class Equation of SL(2,3): abs(G) = 24 = 2*1 + 4*4 + 6 (7 classes, machine-checked by enumeration)
Class Equation of GL(2,3): abs(G) = 48 = 2*1 + 3*6 + 2*8 + 12 (8 classes, machine-checked by enumeration)
Class Equation of PSL(2,7): abs(G) = 168 = 1 + 21 + 2*24 + 42 + 56 (6 classes, machine-checked by enumeration)
Class Equation of SL(2,5): abs(G) = 120 = 2*1 + 4*12 + 2*20 + 30 (9 classes, machine-checked by enumeration)
Class Equation of Heisenberg group mod 3: abs(G) = 27 = 3*1 + 8*3 (11 classes, machine-checked by enumeration)
Class Equation of Heisenberg group mod 5: abs(G) = 125 = 5*1 + 24*5 (29 classes, machine-checked by enumeration)
Class Equation of Dic5: abs(G) = 20 = 2*1 + 4*2 + 2*5 (8 classes, machine-checked by enumeration)
Class Equation of D8: abs(G) = 16 = 2*1 + 3*2 + 2*4 (7 classes, machine-checked by enumeration)
Class Equation of SD16: abs(G) = 16 = 2*1 + 3*2 + 2*4 (7 classes, machine-checked by enumeration)
Class Equation of Q16: abs(G) = 16 = 2*1 + 3*2 + 2*4 (7 classes, machine-checked by enumeration)

Presentations of Standard Group Families:
Dihedral Presentation: D_n of order 2n is <r, s | r**n = s**2 = (s*r)**2 = 1>, the symmetry group of the regular n-gon; it is the Coxeter group I_2(n) and has centre of order 2 for even n >= 4 and trivial centre for odd n
Dicyclic Presentation: Dic_n of order 4n is <a, x | a**(2*n) = 1, x**2 = a**n, x**-1*a*x = a**-1>; Dic_1 = C4, Dic_2 = Q8 and Dic_(2**k) is the generalised quaternion group Q_(2**(k+2)); Dic_n has a unique involution a**n and is the binary dihedral group
Semidihedral and Modular Presentations: for k >= 4, SD_(2**k) = <r, s | r**(2**(k-1)) = s**2 = 1, s*r*s = r**(2**(k-2)-1)> and M_(2**k) = <r, s | r**(2**(k-1)) = s**2 = 1, s*r*s = r**(2**(k-2)+1)>; machine-checked to have abs(Aut) 64 for SD32 and 32 for M32 together with 20 classes for M32 and 11 for SD32
Metacyclic Presentation: <a, b | a**m = 1, b**k = a**s, b*a*b**-1 = a**r> has order m*k iff r**k = 1 mod m and (r-1)*s = 0 mod m; it covers cyclic, dihedral, dicyclic, semidihedral, modular and Frobenius groups C_p:C_q
Groups of Order pq Nonabelian Existence: for primes p > q there is exactly one group (cyclic) if q does not divide p-1 and exactly two (cyclic and C_p:C_q with b*a*b**-1 = a**r, r of multiplicative order q mod p) if q divides p-1; examples 6, 10, 14, 21, 22, 26, 39, 55, 57 have two groups
Frobenius Groups F(p,q): C_p:C_q for q dividing p-1 acts with trivial point stabilisers on C_p minus the identity; F20 = C5:C4 = AGL(1,5), F21 = C7:C3, F42 = C7:C6 = AGL(1,7), F52 = C13:C4, F55 = C11:C5, F57 = C19:C3; F(p,q) has q + (p-1)/q conjugacy classes, giving 5, 5, 7, 7, 7, 7, 9 for F20, F21, F39, F42, F52, F55, F57 (machine-checked for F39, F42, F52, F55)
Holomorph of a Cyclic Group: Hol(C_n) = C_n:Aut(C_n) = AGL(1,Z/n) has order n*phi(n); Hol(C_5) = F20, Hol(C_7) = F42, Hol(C_8) of order 32 and Hol(C_9) of order 54
Affine Group AGL(1,q): GF(q):GF(q)* of order q*(q-1) acting sharply 2-transitively on GF(q), with exactly q conjugacy classes (the identity, one class of nontrivial translations and q-2 classes of dilations; machine-checked for q = 7, 8, 9, 16, 25)
Heisenberg Group Mod p: H(p) of 3x3 unitriangular matrices over GF(p) has order p**3, centre of order p, derived subgroup equal to the centre, exponent p for odd p and p**2 + p - 1 classes (machine-checked for p = 3, 5, 7: 11, 29, 55 classes); presentation <x, y, z | x**p = y**p = z**p = 1, [x,y] = z, z central>
Binary Polyhedral Presentations: <l,m,n> = <r, s, t | r**l = s**m = t**n = r*s*t> is finite iff 1/l+1/m+1/n > 1; <2,2,n> = Dic_n of order 4n, <2,3,3> = binary tetrahedral 2T = SL(2,3) of order 24, <2,3,4> = binary octahedral 2O of order 48, <2,3,5> = binary icosahedral 2I = SL(2,5) of order 120
Binary Octahedral Versus GL(2,3): the binary octahedral group 2O and GL(2,3) are non-isomorphic groups of order 48 with the same centre order 2 and quotient S4 by the centre; GL(2,3) has 8 classes and 13 involutions (machine-checked) while 2O has a unique involution
Modular Group Presentations: PSL(2,Z) = C2 * C3 = <a, b | a**2 = b**3 = 1> and SL(2,Z) = C4 *_(C2) C6 = <a, b | a**4 = 1, a**2 = b**3>; the braid group B3 is the central extension <a, b | a*b*a = b*a*b>
Coxeter Presentation of Symmetric Groups: S_n = <s_1, ..., s_(n-1) | s_i**2 = (s_i*s_(i+1))**3 = (s_i*s_j)**2 = 1 for abs(i-j) >= 2>; replacing the quadratic relations by the braid relations gives the braid group B_n, an infinite group mapping onto S_n

Additional Character Tables of Small Groups:
Character Table of S5: classes 1, (12), (12)(34), (123), (123)(45), (1234), (12345) of sizes 1, 10, 15, 20, 20, 30, 24; trivial = 1, 1, 1, 1, 1, 1, 1; sign = 1, -1, 1, 1, -1, -1, 1; standard (4) = 4, 2, 0, 1, -1, 0, -1; standard x sign (4) = 4, -2, 0, 1, 1, 0, -1; chi5 = 5, 1, 1, -1, 1, -1, 0; chi5 x sign = 5, -1, 1, -1, -1, 1, 0; chi6 = wedge**2 of standard = 6, 0, -2, 0, 0, 0, 1; row and column orthogonality machine-checked numerically
Character Table of PSL(2,7): classes 1A, 2A, 3A, 4A, 7A, 7B of sizes 1, 21, 56, 42, 24, 24; trivial = 1, 1, 1, 1, 1, 1; chi3 = 3, -1, 0, 1, (-0.5+1.322876i), (-0.5-1.322876i); chi3 bar = 3, -1, 0, 1, (-0.5-1.322876i), (-0.5+1.322876i); chi6 = 6, 2, 0, 0, -1, -1; chi7 = 7, -1, 1, -1, 0, 0; chi8 = 8, 0, -1, 0, 1, 1; row and column orthogonality machine-checked numerically; the printed complex entry -0.5+1.3229i is (-1+i*sqrt(7))/2
Character Table of SL(2,3) = binary tetrahedral group 2T: classes 1, -1, order 4 (6 elements), order 6 class a (4), order 6 class b (4), order 3 class a (4), order 3 class b (4) of sizes 1, 1, 6, 4, 4, 4, 4; trivial = 1, 1, 1, 1, 1, 1, 1; omega = 1, 1, 1, (-0.5+0.866025i), (-0.5-0.866025i), (-0.5+0.866025i), (-0.5-0.866025i); omega bar = 1, 1, 1, (-0.5-0.866025i), (-0.5+0.866025i), (-0.5-0.866025i), (-0.5+0.866025i); 3-dim (A4 standard) = 3, 3, -1, 0, 0, 0, 0; 2-dim quaternionic = 2, -2, 0, 1, 1, -1, -1; 2-dim twisted by omega = 2, -2, 0, (-0.5+0.866025i), (-0.5-0.866025i), (0.5-0.866025i), (0.5+0.866025i); 2-dim twisted by omega bar = 2, -2, 0, (-0.5-0.866025i), (-0.5+0.866025i), (0.5+0.866025i), (0.5-0.866025i); row and column orthogonality machine-checked numerically
Character Table of F20 = C5:C4 = AGL(1,5): classes 1, order 5 (4), order 4 a (5), order 2 (5), order 4 b (5) of sizes 1, 4, 5, 5, 5; trivial = 1, 1, 1, 1, 1; sign (order 2) = 1, 1, -1, 1, -1; linear i = 1, 1, (0+1i), -1, (0-1i); linear -i = 1, 1, (0-1i), -1, (0+1i); 4-dim = 4, -1, 0, 0, 0; row and column orthogonality machine-checked numerically
Character Table of D5 (order 10): classes 1, r**1 (and inverse), r**2 (and inverse), reflections of sizes 1, 2, 2, 5; trivial = 1, 1, 1, 1; sign = 1, 1, 1, -1; rho_1 = 2, 0.618034, -1.618034, 0; rho_2 = 2, -1.618034, 0.618034, 0; row and column orthogonality machine-checked numerically; rho_j(r**k) = 2*cos(2*pi*j*k/5)
Character Table of D6 (order 12): classes 1, r**1 (and inverse), r**2 (and inverse), r**3, reflections s r**even, reflections s r**odd of sizes 1, 2, 2, 1, 3, 3; trivial = 1, 1, 1, 1, 1, 1; sign (reflections -1) = 1, 1, 1, 1, -1, -1; chi_a = 1, -1, 1, -1, 1, -1; chi_b = 1, -1, 1, -1, -1, 1; rho_1 = 2, 1, -1, -2, 0, 0; rho_2 = 2, -1, -1, 2, 0, 0; row and column orthogonality machine-checked numerically; rho_j(r**k) = 2*cos(2*pi*j*k/6)
Character Table of D7 (order 14): classes 1, r**1 (and inverse), r**2 (and inverse), r**3 (and inverse), reflections of sizes 1, 2, 2, 2, 7; trivial = 1, 1, 1, 1, 1; sign = 1, 1, 1, 1, -1; rho_1 = 2, 1.24698, -0.445042, -1.801938, 0; rho_2 = 2, -0.445042, -1.801938, 1.24698, 0; rho_3 = 2, -1.801938, 1.24698, -0.445042, 0; row and column orthogonality machine-checked numerically; rho_j(r**k) = 2*cos(2*pi*j*k/7)
Character Table of Dic3 = C3:C4 (order 12): classes 1, z = y**2, x (and x**2), x*z (and x**2*z), y (3 elements, with y*x**k), y**-1 class of sizes 1, 1, 2, 2, 3, 3; trivial = 1, 1, 1, 1, 1, 1; chi_a = 1, 1, 1, 1, -1, -1; chi_i = 1, -1, 1, -1, (0+1i), (0-1i); chi_-i = 1, -1, 1, -1, (0-1i), (0+1i); 2-dim from S3 (z = 1) = 2, 2, -1, -1, 0, 0; 2-dim faithful (z = -2 scalar) = 2, -2, -1, 1, 0, 0; row and column orthogonality machine-checked numerically

Character Table Derived Data:
Frobenius-Schur Indicators of Tabulated Groups: all irreducible characters of S5, A5, F20, D5, D7 and S4 are real with indicator +1; Q8 and the quaternionic 2-dimensional character of SL(2,3) have indicator -1; the complex pairs (3, 3 bar of PSL(2,7), the two twisted 2-dimensional characters of SL(2,3), chi_i of Dic3) have indicator 0 (standard, indicators not recomputed)
Degree Sum and Involution Count: when every indicator is +1 the sum of the character degrees equals 1 + the number of involutions; checked for S4 (10 = 1 + 9), D5 (6 = 1 + 5), A5 (16 = 1 + 15) and S5 (26 = 1 + 25), while PSL(2,7) has degree sum 28 > 22 = 1 + 21 because of its complex pair
Linear Characters From the Table: the number of degree-1 characters equals abs(G/G'), giving 2 for S5, 3 for SL(2,3), 4 for F20 and for Dic3 and 1 for PSL(2,7) and A5; the derived subgroup is the intersection of their kernels
Centre From the Character Table: Z(G) = the set of g with abs(chi(g)) = chi(1) for every irreducible chi; in SL(2,3) the faithful 2-dimensional characters take value -2 on the central involution, so Z has order 2 (machine-checked orthogonality of the table)
Restriction S5 to A5: chi4 and chi4' restrict to the 4-dimensional character of A5, chi5 and chi5' to the 5-dimensional one, and chi6 splits as 3 + 3' (the two Galois-conjugate 3-dimensional characters), so the 7 characters of S5 restrict onto the 5 characters of A5, with the sign restricting to the trivial character
Characters of Dihedral Groups Summary: D_n of order 2n has 4 linear and (n-2)/2 two-dimensional characters for n even, 2 linear and (n-1)/2 two-dimensional for n odd, each two-dimensional rho_j with rho_j(r**k) = 2*cos(2*pi*j*k/n) and zero on reflections (machine-checked orthogonality for n = 5, 6, 7)
Characters of Frobenius Groups: C_p:C_q (q divides p-1) has q linear characters inflated from C_q and (p-1)/q characters of degree q induced from nontrivial characters of C_p; sum of squares q + q**2*(p-1)/q = p*q; F20 has 4 linear and one 4-dimensional character
Characters of Extraspecial Group p**(1+2): the Heisenberg group mod p has p**2 linear characters and p-1 characters of degree p, the latter determined by the central character, so p**2 + p - 1 characters and p**2*1 + (p-1)*p**2 = p**3 total square degree


==================== BURNSIDE AND POLYA ENUMERATION TABLES ====================

Cycle Indices of Permutation Groups With Verified Orbit Counts:
Cycle Index of Symmetric Group S2: Z(S2) = (p1**2 + p2)/2 over the 2 permutation cycle types (machine-checked by enumeration); it counts multisets of size 2: orbits on colourings of 2 points with k colours = binomial(k+1,2)
Cycle Index of Symmetric Group S3: Z(S3) = (p1**3 + 3*p1*p2 + 2*p3)/6 over the 3 permutation cycle types (machine-checked by enumeration); it counts multisets of size 3: orbits on colourings of 3 points with k colours = binomial(k+2,3)
Cycle Index of Symmetric Group S4: Z(S4) = (p1**4 + 6*p1**2*p2 + 8*p1*p3 + 3*p2**2 + 6*p4)/24 over the 5 permutation cycle types (machine-checked by enumeration); it counts multisets of size 4: orbits on colourings of 4 points with k colours = binomial(k+3,4)
Cycle Index of Symmetric Group S5: Z(S5) = (p1**5 + 10*p1**3*p2 + 20*p1**2*p3 + 15*p1*p2**2 + 30*p1*p4 + 20*p2*p3 + 24*p5)/120 over the 7 permutation cycle types (machine-checked by enumeration); it counts multisets of size 5: orbits on colourings of 5 points with k colours = binomial(k+4,5)
Cycle Index of Symmetric Group S6: Z(S6) = (p1**6 + 15*p1**4*p2 + 40*p1**3*p3 + 45*p1**2*p2**2 + 90*p1**2*p4 + 120*p1*p2*p3 + 144*p1*p5 + 15*p2**3 + 90*p2*p4 + 40*p3**2 + 120*p6)/720 over the 11 permutation cycle types (machine-checked by enumeration); it counts multisets of size 6: orbits on colourings of 6 points with k colours = binomial(k+5,6)
Cycle Index of Alternating Group A3: Z(A3) = (p1**3 + 2*p3)/3 (machine-checked by enumeration of even permutations)
Cycle Index of Alternating Group A4: Z(A4) = (p1**4 + 8*p1*p3 + 3*p2**2)/12 (machine-checked by enumeration of even permutations)
Cycle Index of Alternating Group A5: Z(A5) = (p1**5 + 20*p1**2*p3 + 15*p1*p2**2 + 24*p5)/60 (machine-checked by enumeration of even permutations)
Cycle Index of Alternating Group A6: Z(A6) = (p1**6 + 40*p1**3*p3 + 45*p1**2*p2**2 + 144*p1*p5 + 90*p2*p4 + 40*p3**2)/360 (machine-checked by enumeration of even permutations)
Cycle Index of Dihedral Group D3 on the 3-gon Vertices: Z = (p1**3 + 3*p1*p2 + 2*p3)/6; orbits with k colours are the bracelets, e.g. k = 2 gives 4
Cycle Index of Dihedral Group D4 on the 4-gon Vertices: Z = (p1**4 + 2*p1**2*p2 + 3*p2**2 + 2*p4)/8; orbits with k colours are the bracelets, e.g. k = 2 gives 6
Cycle Index of Dihedral Group D5 on the 5-gon Vertices: Z = (p1**5 + 5*p1*p2**2 + 4*p5)/10; orbits with k colours are the bracelets, e.g. k = 2 gives 8
Cycle Index of Dihedral Group D6 on the 6-gon Vertices: Z = (p1**6 + 3*p1**2*p2**2 + 4*p2**3 + 2*p3**2 + 2*p6)/12; orbits with k colours are the bracelets, e.g. k = 2 gives 13
Cycle Index of Dihedral Group D7 on the 7-gon Vertices: Z = (p1**7 + 7*p1*p2**3 + 6*p7)/14; orbits with k colours are the bracelets, e.g. k = 2 gives 18
Cycle Index of Dihedral Group D8 on the 8-gon Vertices: Z = (p1**8 + 4*p1**2*p2**3 + 5*p2**4 + 2*p4**2 + 4*p8)/16; orbits with k colours are the bracelets, e.g. k = 2 gives 30
Cycle Index of Cube Rotation Group on vertices: Z = (p1**8 + 8*p1**2*p3**2 + 9*p2**4 + 6*p4**2)/24 (the 24 rotations acting on the 8 vertices; machine-checked); number of orbits of k-colourings for k = 2, 3, 4 is 23, 333, 2916
Cycle Index of Cube Rotation Group on edges: Z = (p1**12 + 6*p1**2*p2**5 + 3*p2**6 + 8*p3**4 + 6*p4**3)/24 (the 24 rotations acting on the 12 edges; machine-checked); number of orbits of k-colourings for k = 2, 3, 4 is 218, 22815, 703760
Cycle Index of Cube Rotation Group on faces: Z = (p1**6 + 3*p1**2*p2**2 + 6*p1**2*p4 + 6*p2**3 + 8*p3**2)/24 (the 24 rotations acting on the 6 faces; machine-checked); number of orbits of k-colourings for k = 2, 3, 4 is 10, 57, 240
Cycle Index of Cube Rotation Group on body diagonals: Z = (p1**4 + 6*p1**2*p2 + 8*p1*p3 + 3*p2**2 + 6*p4)/24 (the 24 rotations acting on the 4 body diagonals; machine-checked); number of orbits of k-colourings for k = 2, 3, 4 is 5, 15, 35
Cycle Index of Full Octahedral Group on Cube Vertices: Z = (p1**8 + 6*p1**4*p2**2 + 8*p1**2*p3**2 + 13*p2**4 + 8*p2*p6 + 12*p4**2)/48 (all 48 symmetries including reflections, machine-checked); orbits of 2-colourings of the cube vertices 22
Cycle Index of Full Octahedral Group on Cube Faces: Z = (p1**6 + 3*p1**4*p2 + 9*p1**2*p2**2 + 6*p1**2*p4 + 7*p2**3 + 6*p2*p4 + 8*p3**2 + 8*p6)/48 (48 symmetries, machine-checked); orbits of 2-colourings 10, 3-colourings 56
Cycle Index of Icosahedral Rotation Group A5 on vertices: Z = (p1**12 + 24*p1**2*p5**2 + 15*p2**6 + 20*p3**4)/60 (60 rotations on the 12 vertices of the icosahedron, built from rotation matrices and machine-checked); orbits of k-colourings for k = 2, 3 are 96, 9099
Cycle Index of Icosahedral Rotation Group A5 on edges: Z = (p1**30 + 15*p1**2*p2**14 + 20*p3**10 + 24*p5**6)/60 (60 rotations on the 30 edges of the icosahedron, built from rotation matrices and machine-checked); orbits of k-colourings for k = 2, 3 are 17912448, 3431529649899
Cycle Index of Icosahedral Rotation Group A5 on faces: Z = (p1**20 + 20*p1**2*p3**6 + 15*p2**10 + 24*p5**4)/60 (60 rotations on the 20 faces of the icosahedron, built from rotation matrices and machine-checked); orbits of k-colourings for k = 2, 3 are 17824, 58130055

Necklace and Bracelet Count Tables:
| name | data |
|---|---|
| Necklaces With 2 Colours | n = 1..12: 2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352 |
| Necklaces With 3 Colours | n = 1..12: 3, 6, 11, 24, 51, 130, 315, 834, 2195, 5934, 16107, 44368 |
| Necklaces With 4 Colours | n = 1..12: 4, 10, 24, 70, 208, 700, 2344, 8230, 29144, 104968, 381304, 1398500 |
| Necklaces With 5 Colours | n = 1..12: 5, 15, 45, 165, 629, 2635, 11165, 48915, 217045, 976887, 4438925, 20346485 |
| **Bracelets** | |
| Bracelets With 2 Colours | n = 1..12: 2, 3, 4, 6, 8, 13, 18, 30, 46, 78, 126, 224 |
| Bracelets With 3 Colours | n = 1..12: 3, 6, 10, 21, 39, 92, 198, 498, 1219, 3210, 8418, 22913 |
| Bracelets With 4 Colours | n = 1..12: 4, 10, 20, 55, 136, 430, 1300, 4435, 15084, 53764, 192700, 704370 |

Orbit Counts of Grids and Boolean Functions:
Binary Grid Colourings Up To Rotation and Reflection: the n x n black-white grids up to rotation (group C4) number 6, 140, 16456 and up to rotation and reflection (group D4) number 6, 102, 8548 for n = 2, 3, 4 (machine-checked by Burnside enumeration)
Rotation Orbit Formula for Square Grids: the number of 2-colourings of an n x n grid up to rotation is (2**(n**2) + 2**(ceil(n**2/2)) + 2*2**(ceil(n**2/4)))/4 by Burnside over C4 (the half-turn has ceil(n**2/2) cycles and a quarter turn ceil(n**2/4) cycles); it gives 6, 140, 16456 for n = 2, 3, 4
Boolean Functions Up To Input Permutation: the number of orbits of the 2**(2**n) functions of n variables under S_n for n = 1..4 is 4, 12, 80, 3984 (machine-checked by union-find)
Boolean Functions Up To Input Permutation and Negation (NP Classes): the orbits under S_n x Z2**n for n = 1..4 number 3, 6, 22, 402 (machine-checked)
Boolean Functions NPN Classes: the orbits under S_n x Z2**n x Z2 (output negation) for n = 1..4 number 2, 4, 14, 222 (machine-checked); the group has order 2**(n+1)*n!

Polya Enumeration Identities and Counting Facts:
Necklace Lyndon Word Relation: N(n,k) = sum over d dividing n of L(d,k) with L(d,k) = (1/d)*sum over e dividing d of mu(d/e)*k**e the number of aperiodic necklaces (Lyndon words), so N(4,2) = 6 = L(1)+L(2)+L(4) = 2+1+3
Bracelet Formula: B(n,k) = (N(n,k) + R)/2 with R = k**((n+1)/2) for odd n and R = (k+1)*k**(n/2)/2 for even n (reflections fixing 0 or 2 beads), machine-checked against brute-force orbit counts for n <= 8 and k = 2, 3
De Bruijn Sequence Count: the number of cyclic binary De Bruijn sequences of order n is 2**(2**(n-1) - n), equal to 1, 1, 2, 16, 2048, 67108864 for n = 1..6; for alphabet size k the count is (k!)**(k**(n-1)) / k**n (BEST theorem on the De Bruijn graph)
Cube Face Colourings: the number of colourings of the 6 cube faces with k colours up to rotation is (k**6 + 3*k**4 + 12*k**3 + 8*k**2)/24, giving 10, 57, 240 for k = 2, 3, 4 (machine-checked through the cycle-index entry)
Cube Vertex Colourings: the number of colourings of the 8 vertices up to the 24 rotations is (k**8 + 17*k**4 + 6*k**2)/24, giving 23, 333, 2916 for k = 2, 3, 4 (k = 2 machine-checked by brute-force orbit count)
Cube Edge Colourings: the number of colourings of the 12 edges up to rotation is (k**12 + 6*k**7 + 3*k**6 + 8*k**4 + 6*k**3)/24 (from the cycle index p1**12 + 6*p1**2*p2**5 + 3*p2**6 + 8*p3**4 + 6*p4**3 over 24), giving 218, 22815 for k = 2, 3
Burnside Counting With Weights: the pattern inventory sum_orbits w(orbit) = Z(G; p_i -> x_1**i + ... + x_k**i) (Polya), so the coefficient of x_1**a_1 ... x_k**a_k counts orbits of colourings using colour j exactly a_j times
Counting Orbits of a Group Acting on Itself: the number of orbits of G acting on G by conjugation is the number of conjugacy classes k(G) = (1/abs(G))*sum_g abs(C_G(g)), and by left translation is 1
Orbits of Pairs and Commuting Probability: the number of commuting pairs (x,y) in G equals abs(G)*k(G); for S3 it is 18, A4 it is 48, A5 it is 300, S4 it is 120 (from the class numbers 3, 4, 5, 5 as abs(G)*k(G))
Orbit-Stabiliser Counting for Classes: the class of g has abs(G)/abs(C_G(g)) elements; the class sizes of S5 are 1, 10, 15, 20, 20, 30, 24 with centralisers 120, 12, 8, 6, 6, 4, 5


==================== FINITE RINGS, IDEALS AND QUOTIENT RING TABLES ====================

Rings Z/nZ With Unit Group Structure and Ideal Counts:
Ring Z/18Z Invariants: 18 elements, 6 units forming Z6, 11 nonzero zero divisors, 3 nilpotent elements (radical 6Z/18Z), 4 idempotents, 6 ideals, product of 2 local rings by CRT
Ring Z/28Z Invariants: 28 elements, 12 units forming Z2 x Z6, 15 nonzero zero divisors, 2 nilpotent elements (radical 14Z/28Z), 4 idempotents, 6 ideals, product of 2 local rings by CRT
Ring Z/30Z Invariants: 30 elements, 8 units forming Z2 x Z4, 21 nonzero zero divisors, 1 nilpotent elements (radical 30Z/30Z), 8 idempotents, 8 ideals, product of 3 local rings by CRT
Ring Z/32Z Invariants: 32 elements, 16 units forming Z2 x Z8, 15 nonzero zero divisors, 16 nilpotent elements (radical 2Z/32Z), 2 idempotents, 6 ideals, local
Ring Z/36Z Invariants: 36 elements, 12 units forming Z2 x Z6, 23 nonzero zero divisors, 6 nilpotent elements (radical 6Z/36Z), 4 idempotents, 9 ideals, product of 2 local rings by CRT
Ring Z/40Z Invariants: 40 elements, 16 units forming Z2 x Z2 x Z4, 23 nonzero zero divisors, 4 nilpotent elements (radical 10Z/40Z), 4 idempotents, 8 ideals, product of 2 local rings by CRT
Ring Z/42Z Invariants: 42 elements, 12 units forming Z2 x Z6, 29 nonzero zero divisors, 1 nilpotent elements (radical 42Z/42Z), 8 idempotents, 8 ideals, product of 3 local rings by CRT
Ring Z/45Z Invariants: 45 elements, 24 units forming Z2 x Z12, 20 nonzero zero divisors, 3 nilpotent elements (radical 15Z/45Z), 4 idempotents, 6 ideals, product of 2 local rings by CRT
Ring Z/48Z Invariants: 48 elements, 16 units forming Z2 x Z2 x Z4, 31 nonzero zero divisors, 8 nilpotent elements (radical 6Z/48Z), 4 idempotents, 10 ideals, product of 2 local rings by CRT
Ring Z/50Z Invariants: 50 elements, 20 units forming Z20, 29 nonzero zero divisors, 5 nilpotent elements (radical 10Z/50Z), 4 idempotents, 6 ideals, product of 2 local rings by CRT
Ring Z/54Z Invariants: 54 elements, 18 units forming Z18, 35 nonzero zero divisors, 9 nilpotent elements (radical 6Z/54Z), 4 idempotents, 8 ideals, product of 2 local rings by CRT
Ring Z/56Z Invariants: 56 elements, 24 units forming Z2 x Z2 x Z6, 31 nonzero zero divisors, 4 nilpotent elements (radical 14Z/56Z), 4 idempotents, 8 ideals, product of 2 local rings by CRT
Ring Z/63Z Invariants: 63 elements, 36 units forming Z6 x Z6, 26 nonzero zero divisors, 3 nilpotent elements (radical 21Z/63Z), 4 idempotents, 6 ideals, product of 2 local rings by CRT
Ring Z/64Z Invariants: 64 elements, 32 units forming Z2 x Z16, 31 nonzero zero divisors, 32 nilpotent elements (radical 2Z/64Z), 2 idempotents, 7 ideals, local
Ring Z/72Z Invariants: 72 elements, 24 units forming Z2 x Z2 x Z6, 47 nonzero zero divisors, 12 nilpotent elements (radical 6Z/72Z), 4 idempotents, 12 ideals, product of 2 local rings by CRT
Ring Z/80Z Invariants: 80 elements, 32 units forming Z2 x Z4 x Z4, 47 nonzero zero divisors, 8 nilpotent elements (radical 10Z/80Z), 4 idempotents, 10 ideals, product of 2 local rings by CRT
Ring Z/81Z Invariants: 81 elements, 54 units forming Z54, 26 nonzero zero divisors, 27 nilpotent elements (radical 3Z/81Z), 2 idempotents, 5 ideals, local
Ring Z/84Z Invariants: 84 elements, 24 units forming Z2 x Z2 x Z6, 59 nonzero zero divisors, 2 nilpotent elements (radical 42Z/84Z), 8 idempotents, 12 ideals, product of 3 local rings by CRT
Ring Z/90Z Invariants: 90 elements, 24 units forming Z2 x Z12, 65 nonzero zero divisors, 3 nilpotent elements (radical 30Z/90Z), 8 idempotents, 12 ideals, product of 3 local rings by CRT
Ring Z/96Z Invariants: 96 elements, 32 units forming Z2 x Z2 x Z8, 63 nonzero zero divisors, 16 nilpotent elements (radical 6Z/96Z), 4 idempotents, 12 ideals, product of 2 local rings by CRT
Ring Z/100Z Invariants: 100 elements, 40 units forming Z2 x Z20, 59 nonzero zero divisors, 10 nilpotent elements (radical 10Z/100Z), 4 idempotents, 9 ideals, product of 2 local rings by CRT
Ring Z/120Z Invariants: 120 elements, 32 units forming Z2 x Z2 x Z2 x Z4, 87 nonzero zero divisors, 4 nilpotent elements (radical 30Z/120Z), 8 idempotents, 16 ideals, product of 3 local rings by CRT

Polynomial Quotient Rings and Matrix Rings Over Small Fields:
Quotient Ring GF(2)[x]/(x**2): 4 elements, 2 units, 2 idempotents, 2 nilpotents, 3 ideals (monic divisors), chain ring, local with residue field GF(2)
Quotient Ring GF(2)[x]/(x**2 + 1): 4 elements, 2 units, 2 idempotents, 2 nilpotents, 3 ideals (monic divisors), same ring as GF(2)[x]/(x**2) after x -> x+1
Quotient Ring GF(2)[x]/(x**2 + x): 4 elements, 1 units, 4 idempotents, 1 nilpotents, 4 ideals (monic divisors), GF(2) x GF(2) by CRT
Quotient Ring GF(2)[x]/(x**3): 8 elements, 4 units, 2 idempotents, 4 nilpotents, 4 ideals (monic divisors), chain ring of length 3
Quotient Ring GF(2)[x]/(x**3 + 1): 8 elements, 3 units, 4 idempotents, 1 nilpotents, 4 ideals (monic divisors), GF(2) x GF(4) by CRT with x**2+x+1
Quotient Ring GF(2)[x]/(x**3 + x): 8 elements, 2 units, 4 idempotents, 2 nilpotents, 6 ideals (monic divisors), x*(x+1)**2: GF(2) x GF(2)[y]/(y**2)
Quotient Ring GF(2)[x]/(x**3 + x + 1): 8 elements, 7 units, 2 idempotents, 1 nilpotents, 2 ideals (monic divisors), field GF(8)
Quotient Ring GF(2)[x]/(x**4): 16 elements, 8 units, 2 idempotents, 8 nilpotents, 5 ideals (monic divisors), chain ring of length 4
Quotient Ring GF(2)[x]/(x**4 + 1): 16 elements, 8 units, 2 idempotents, 8 nilpotents, 5 ideals (monic divisors), (x+1)**4: chain ring of length 4
Quotient Ring GF(2)[x]/(x**4 + x + 1): 16 elements, 15 units, 2 idempotents, 1 nilpotents, 2 ideals (monic divisors), field GF(16)
Quotient Ring GF(2)[x]/(x**4 + x**2 + 1): 16 elements, 12 units, 2 idempotents, 4 nilpotents, 3 ideals (monic divisors), (x**2+x+1)**2: chain ring of length 2 with residue field GF(4)
Quotient Ring GF(2)[x]/(x**4 + x**3 + x**2 + x + 1): 16 elements, 15 units, 2 idempotents, 1 nilpotents, 2 ideals (monic divisors), field GF(16), irreducible but not primitive (x has order 5)
Quotient Ring GF(3)[x]/(x**2): 9 elements, 6 units, 2 idempotents, 3 nilpotents, 3 ideals (monic divisors), chain ring over GF(3)
Quotient Ring GF(3)[x]/(x**2 + 2): 9 elements, 4 units, 4 idempotents, 1 nilpotents, 4 ideals (monic divisors), GF(3) x GF(3) by CRT
Quotient Ring GF(3)[x]/(x**2 + 1): 9 elements, 8 units, 2 idempotents, 1 nilpotents, 2 ideals (monic divisors), field GF(9)
Quotient Ring GF(3)[x]/(x**3): 27 elements, 18 units, 2 idempotents, 9 nilpotents, 4 ideals (monic divisors), chain ring of length 3 over GF(3)
Quotient Ring GF(3)[x]/(x**3 + 2): 27 elements, 18 units, 2 idempotents, 9 nilpotents, 4 ideals (monic divisors), x**3 - 1 = (x-1)**3 over GF(3): chain ring of length 3
Matrix Ring M_2(GF(2)): 16 elements, 6 units (GL(2,2)), 8 idempotents, 4 nilpotent matrices (q**(n**2-n) by Fine-Herstein), 10 zero divisors counting zero; simple with 3 minimal left ideals (machine-checked counts by enumeration, minimal left ideal count by the formula)
Matrix Ring M_2(GF(3)): 81 elements, 48 units (GL(2,3)), 14 idempotents, 9 nilpotent matrices (q**(n**2-n) by Fine-Herstein), 33 zero divisors counting zero; simple with 4 minimal left ideals (machine-checked counts by enumeration, minimal left ideal count by the formula)


==================== LATTICE, BOOLEAN ALGEBRA AND UNIVERSAL ALGEBRA COUNTS ====================

Counts of Lattices, Posets, Boolean Functions and Topologies:
Dedekind Numbers: the number of monotone Boolean functions of n variables, equivalently antichains of subsets of an n-set, is 2, 3, 6, 20, 168, 7581, 7828354, 2414682040998, 56130437228687557907788 for n = 0..8 (n <= 4 machine-checked by enumeration; larger values standard, Wiedemann 1991 for n = 8)
Free Distributive Lattice: FD(n) on n generators without bounds has M(n) - 2 elements with M the Dedekind number: 1, 4, 18, 166, 7579 for n = 1..5; with both bounds adjoined it has M(n) elements
Topologies on n Points: the number of labelled topologies is 1, 4, 29, 355 for n = 1..4 and 6942, 209527, 9535241 for n = 5..7; unlabelled (homeomorphism classes, equal to the number of finite preorders) 1, 3, 9, 33 for n = 1..4 and 139, 718, 4535 for n = 5..7 (n <= 4 machine-checked by enumeration)
Labelled and Unlabelled Posets as T0 Topologies: finite T0 topologies correspond to partial orders, giving 1, 3, 19, 219 labelled and 1, 2, 5, 16 unlabelled posets for n = 1..4 (machine-checked); continuing 4231, 130023, 6129859 labelled (n = 5..7) and 63, 318, 2045, 16999, 183231 unlabelled (n = 5..9, OEIS A001035 and A000112, not recomputed)
Number of Lattices on n Elements: 1, 1, 1, 2, 5, 15, 53, 222, 1078, 5994, 37622, 262776 for n = 1..12 (OEIS A006966, Heitzig-Reinhold and Jipsen-Lawless enumerations; recalled, not recomputed)
Number of Posets on n Elements: 1, 2, 5, 16, 63, 318, 2045, 16999, 183231, 2567284 for n = 1..10 (OEIS A000112; n <= 4 machine-checked through T0 topologies)
Number of Modular and Distributive Lattices: distributive lattices on n elements number 1, 1, 1, 2, 3, 5, 8, 15, 26, 47, 82, 151, 269 for n = 1..13 (OEIS A006982) and each is J(P) for a unique finite poset P; modular lattices number 1, 1, 1, 2, 4, 8, 16, 34, 72, 157 for n = 1..10 (recalled, not recomputed)
Boolean Algebras as Counted Structures: every finite Boolean algebra has 2**n elements and is isomorphic to the power set of its n atoms, so there is exactly one Boolean algebra of each order 2**n and none of other orders; the automorphism group is S_n
Free Boolean Algebra: the free Boolean algebra on n generators has 2**(2**n) elements (the Boolean functions of n variables) and 2**n atoms (the minterms); for n = 0, 1, 2, 3, 4 the orders are 2, 4, 16, 256, 65536
Free Lattices and Free Semilattices: the free lattice on 1 generator is trivial, on 2 generators has 4 elements, on 3 generators is infinite (Whitman); the free semilattice on n generators has 2**n - 1 elements; the free modular lattice FM(3) has 28 elements and FM(n) is infinite for n >= 4 (Dedekind, Birkhoff)
Free Bands: the free band on n generators is finite with 1, 6, 159, 332380, 2751884514765 elements for n = 1..5 (Green-Rees and Gerhard-Petrich counts; recalled, not recomputed)
Free Abelian Group of Exponent m: Z_m**n of order m**n on n generators; the free abelian group of rank n is Z**n and the free commutative monoid on n generators is N**n
Dedekind Number Growth: M(n) is about 2**C(n, floor(n/2)) up to a factor exp(O(log n * C(n, floor(n/2)))) (Kleitman), and the number of antichains in the Boolean lattice B_n equals the number of elements of the free distributive lattice with 0 and 1 on n generators
Birkhoff Representation Counts: finite distributive lattices correspond to finite posets via L = J(P) with abs(L) = number of down-sets of P; an n-element antichain gives the Boolean lattice 2**n, an n-element chain gives the chain with n+1 elements
Pentagon and Diamond: a lattice is modular iff it has no sublattice isomorphic to N5, and distributive iff it has neither N5 nor M3 as a sublattice (Dedekind and Birkhoff); N5 and M3 are the two 5-element non-distributive lattices

Universal Algebra Varieties, Terms and Clones:
Tarski HSP Operators: HSP(K) is the variety generated by a class K, with H homomorphic images, S subalgebras and P products and the order H S P being sufficient (Tarski); the quasivariety generated by K is S P P_u(K) (Malcev), P_u the ultraproduct operator
Jonsson Lemma: if the variety generated by K is congruence distributive, every subdirectly irreducible algebra in it lies in H S P_u(K); for a finite set K of finite algebras the subdirectly irreducibles are in H S(K)
Congruence Distributivity by Jonsson Terms: a variety is congruence distributive iff for some n it has terms d_0, ..., d_n with d_0(x,y,z) = x, d_n(x,y,z) = z, d_i(x,y,x) = x, and the alternating equations d_i(x,x,z) = d_(i+1)(x,x,z) for i even and d_i(x,z,z) = d_(i+1)(x,z,z) for i odd
Pixley Term and Arithmetical Varieties: a variety is arithmetical (congruence permutable and congruence distributive) iff it has a ternary term p with p(x,y,y) = x, p(x,y,x) = x and p(x,x,y) = y (Pixley); Boolean algebras, Heyting algebras and rings with x**n = x are arithmetical
Day Terms: a variety is congruence modular iff there are 4-ary terms m_0, ..., m_n with m_0(x,y,z,u) = x, m_n(x,y,z,u) = u, m_i(x,y,y,x) = x, m_i(x,x,u,u) = m_(i+1)(x,x,u,u) for i even and m_i(x,y,y,u) = m_(i+1)(x,y,y,u) for i odd; Gumm terms give an equivalent ternary-chain form
Hagemann-Mitschke Terms: a variety is n-permutable (alpha o beta o ... n times equals beta o alpha o ... ) iff it has terms p_1, ..., p_(n-1) with x = p_1(x,y,y), p_i(x,x,y) = p_(i+1)(x,y,y) and p_(n-1)(x,x,y) = y; n = 2 is the Malcev term, and groups, rings, quasigroups and loops are 2-permutable
Taylor Terms and Idempotent Malcev Conditions: an idempotent variety omits the unary type 1 iff it has a Taylor term, equivalently a 4-ary Siggers term s with s(a,r,e,a) = s(r,a,r,e) (Siggers 2010) and a weak near-unanimity term (Maroti-McKenzie); by the Bulatov-Zhuk theorem (2017) CSP(A) is in P if A has a Taylor polymorphism and NP-complete otherwise
Tame Congruence Theory Types: Hobby-McKenzie classify prime quotients of finite algebras into five types: 1 unary (affine-free, sets), 2 affine (vector space), 3 Boolean, 4 lattice, 5 semilattice; types and omitting-type conditions encode all Malcev-type conditions for locally finite varieties
Commutator in Modular Varieties: in a congruence modular variety [alpha, beta] is the least congruence delta such that alpha centralises beta modulo delta; abelian algebras are affine modules over a ring and solvable and nilpotent algebras are defined by iterating the commutator
Quasivarieties and Free Algebras: a class closed under S, P, P_u (equivalently defined by quasi-identities x_1 = y_1 and ... and x_n = y_n implies x = y) is a quasivariety; it has free algebras and the lattice of quasivarieties of a finite type is algebraic; torsion-free abelian groups form a quasivariety that is not a variety
Equational Logic Completeness: an equation holds in a variety V iff it is derivable from the defining identities by reflexivity, symmetry, transitivity, replacement and substitution (Birkhoff 1935); the set of consequences of a finite equational theory is recursively enumerable but in general not decidable
Word Problem for Finitely Presented Algebras: the word problem is undecidable for finitely presented groups (Novikov-Boone), finitely presented semigroups (Markov-Post) and solvable for finitely presented abelian groups, finitely presented commutative semigroups (Malcev) and finitely presented residually finite groups (McKinsey-Mal'cev)
Post's Lattice on {0,1}: the clones of Boolean functions form a countably infinite lattice (Post 1941) with exactly 5 maximal clones (T_0, T_1, monotone M, self-dual D, affine L) and every clone has a finite basis
Rosenberg Classification of Maximal Clones: every maximal clone on a finite set of size k >= 2 is the polymorphism clone of a relation of one of 6 types (bounded partial orders, prime-permutations, affine relations, central relations, h-regular relations, and the non-trivial equivalence relations), and there are 5 maximal clones for k = 2 and 18 for k = 3
Continuum of Clones: for every k >= 3 the clone lattice on a k-element set has cardinality continuum (Janov-Mucnik 1959), while for k = 2 it is countable, so no finite classification like Post exists for k >= 3
Number of Binary Operations: a set of n elements has n**(n**2) binary operations, of which commutative ones number n**(n*(n+1)/2) and idempotent ones n**(n*(n-1)); n = 2 gives 16, 8 and 4
Congruence Lattice of Z/nZ: as a ring or additive group Con(Z/nZ) is isomorphic to the divisor lattice of n, so it is Boolean exactly when n is squarefree and a chain exactly when n is a prime power
Finite Lattice Representation Problem: whether every finite lattice is the congruence lattice of a finite algebra is open; Palfy and Pudlak showed it is equivalent to every finite lattice being an interval in the subgroup lattice of a finite group, and Gratzer-Schmidt proved every algebraic lattice is Con(A) for some (infinite) algebra
Simple and Subdirectly Irreducible Algebras: the subdirectly irreducible Boolean algebra is the 2-element algebra, the only subdirectly irreducible distributive lattice is the 2-element chain, the subdirectly irreducible groups are those with a unique minimal normal subgroup, and an abelian group is subdirectly irreducible iff it is cyclic of prime-power order or a Prufer group
Subvarieties of Abelian Groups: the proper subvarieties of the variety of abelian groups are the varieties A_n of abelian groups of exponent dividing n, n >= 1, and they form a lattice isomorphic to the divisor lattice of the positive integers
Burnside Groups: the free Burnside group B(m,n) of rank m and exponent n is finite for n = 2 (order 2**m), n = 3 (order 3**(m + C(m,2) + C(m,3))), n = 4 and n = 6, infinite for m >= 2 and n odd and large (Novikov-Adian for n >= 665); B(2,3) has order 27, B(2,4) order 4096 and B(2,5) is open


==================== COXETER AND WEYL GROUP DATA TABLES ====================

Root System and Weyl Group Data by Type:
Root Counts of Irreducible Root Systems: A_n has n*(n+1) roots, B_n and C_n have 2*n**2, D_n has 2*n*(n-1), E6 72, E7 126, E8 240, F4 48, G2 12; the number of positive roots is half, equal to the number of reflections of the Weyl group
Exponents of Weyl and Coxeter Groups: A_n 1, 2, ..., n; B_n and C_n 1, 3, ..., 2n-1; D_n 1, 3, ..., 2n-3 and n-1; E6 1, 4, 5, 7, 8, 11; E7 1, 5, 7, 9, 11, 13, 17; E8 1, 7, 11, 13, 17, 19, 23, 29; F4 1, 5, 7, 11; G2 1, 5; H3 1, 5, 9; H4 1, 11, 19, 29; I_2(m) 1 and m-1; exponents equal degrees minus 1 (machine-checked: product of degrees = order and sum of exponents = reflection count for E6, E7, E8, F4, H3, H4, G2)
Coxeter Element Eigenvalues: a Coxeter element has order h and eigenvalues exp(2*pi*i*m_j/h) over the exponents m_j (Steinberg, Kostant), so its characteristic polynomial is prod (x - exp(2*pi*i*m_j/h)); for A_n it is an (n+1)-cycle with eigenvalues the nontrivial (n+1)-th roots of unity
Cartan Matrix Determinants: det A_n = n+1, B_n = C_n = 2, D_n = 4, E6 = 3, E7 = 2, E8 = F4 = G2 = 1; this is the order of the fundamental group of the root lattice quotient (centre of the simply connected group)
Dual Coxeter Numbers: A_n n+1, B_n 2n-1, C_n n+1, D_n 2n-2, E6 12, E7 18, E8 30, F4 9, G2 4; the Coxeter number equals the dual Coxeter number exactly in the simply laced types
Dimensions of Simple Lie Algebras: dim = rank + number of roots: A_n n*(n+2), B_n and C_n n*(2n+1), D_n n*(2n-1), E6 78, E7 133, E8 248, F4 52, G2 14
Weyl Group Isomorphisms: W(A_n) = S_(n+1), W(B_n) = W(C_n) = C2 wr S_n of order 2**n*n!, W(D_n) = C2**(n-1):S_n of order 2**(n-1)*n!, W(B2) = D4, W(G2) = D6 of order 12, W(D3) = W(A3) = S4, W(H3) = A5 x C2, W(F4) of order 1152, W(E6) of order 51840 = SO5(3) = PSp4(3):2, W(E7) = C2 x Sp6(2) of order 2903040, W(E8) = 2.O8+(2).2 of order 696729600
Conjugacy Classes of Coxeter Groups: W(A_n) has p(n+1) classes, W(B_n) has as many classes as bipartitions of n (5, 10, 20 for n = 2, 3, 4, machine-checked), W(D4) 13 and W(D5) 18 (machine-checked), and W(E6) 25, W(E7) 60, W(E8) 112, W(F4) 25, W(H3) 10, W(H4) 34, W(G2) 6 (standard values, not recomputed)
Centre of Finite Coxeter Groups: the centre is {1, w_0} of order 2 when w_0 = -1 (B_n, D_n for n even, E7, E8, F4, G2, H3, H4, I_2(m) for m even), and is trivial otherwise (A_n for n >= 2, D_n for n odd, E6, I_2(m) for m odd); for A_1 the centre is C2
Longest Element: w_0 has length equal to the number of reflections N, w_0**2 = 1, and w_0 = -1 iff -1 is in W; otherwise w_0 acts as minus a nontrivial diagram automorphism (A_n for n >= 2, D_n for n odd, E6, I_2(m) for m odd)
Palindromic Poincare Polynomial: W(t) = prod over degrees d_i of (t**d_i - 1)/(t - 1) has degree N and is palindromic, with W(1) = abs(W); for A_2 it is 1 + 2t + 2t**2 + t**3 and for B_2 it is (1+t)*(1+t+t**2+t**3)
Compact Hyperbolic Coxeter Simplex Groups: there are no compact hyperbolic Coxeter simplex groups in rank >= 6; Lanner's diagrams give 9 in rank 4 and 5 in rank 5, and infinitely many in rank 3 (all triangle groups (p,q,r) with 1/p+1/q+1/r < 1)
Simply Laced Types: the Coxeter diagrams with all labels 3 and a finite group are A_n, D_n, E6, E7, E8 (ADE); the extended (affine) diagrams are A_n tilde, D_n tilde, E6 tilde, E7 tilde, E8 tilde with 1 + rank nodes, and their finite subgroup counterparts are the McKay quivers of the binary polyhedral groups
Borel-de Siebenthal Reflection Subgroups: the maximal-rank closed reflection subsystems arise from subdiagrams of the extended Dynkin diagram; examples are D_k x D_(n-k) in D_n, D_n in B_n, and A_8, D_8, A_1 x E7, A_2 x E6 in E8

==================== FALLBACK AND APPROXIMATION METHODS: DISCRETE ALGEBRAIC STRUCTURES ====================

Fallback Diagnosis: Choosing a Method When Exact Algebraic Computation Is Infeasible:
Representation Decision Table: permutation group of degree n up to 10**6 and order up to 10**1000: Schreier-Sims family; matrix group over GF(q): reduce to permutation action on vectors if q**d is small, else black-box or matrix-group recognition (Leedham-Green-O'Brien); polycyclic or solvable: PC presentations and collection; abstract presentation: Todd-Coxeter or Knuth-Bendix; each ranked by memory first
Exact Versus Randomised: deterministic Schreier-Sims costs O(n**2*log**3 abs(G) + t*n*log abs(G)) time or O(n**3*log**3 abs(G) + t*n**2*log abs(G)) with less memory, randomised versions O(n*log n*log**4 abs(G) + t*n*log abs(G)), with one-sided error that can be turned into a Las Vegas algorithm when abs(G) is known
Diagnostic Order Check: compare the product of basic orbit lengths of a Monte Carlo base and strong generating set with a known bound (for example abs(S_n) = n! or a theoretical order); a strictly smaller computed order proves failure of correctness, a match is evidence not proof
Black-Box Group Model: elements as bit strings of length N with oracle for product, inverse and identity test (Babai-Szemeredi 1984), so abs(G) <= 2**N; algorithms must use only random elements and order oracles
Finite Field Method Choice: use Rabin test for irreducibility, Ben-Or for small degree, Cantor-Zassenhaus for equal-degree splitting, Kaltofen-Shoup or von zur Gathen-Shoup baby-step giant-step for large degree, and Berlekamp only for small q (loop over field elements) or when the Berlekamp subalgebra dimension is needed

Randomised Group Algorithms:
Product Replacement Algorithm: maintain a tuple of k >= max(10, 2*d(G)+1) group elements; step: pick i != j, replace x_i by x_i*x_j or x_j*x_i (random choice, optionally with inverse) and output x_i; the elements become near-uniform after about 100 to a few hundred warm-up steps in practice; the proven mixing time is polynomial in log abs(G) for k large (Pak 2000)
Babai Random Subproducts: a Monte Carlo method producing nearly uniform random elements as products g_1**e_1 ... g_t**e_t with e_i in {0,1} chosen at random from a generating set; the product of O(log abs(G)) subproducts generates a normal series quickly (Babai-Cooperman-Finkelstein-Luks-Seress)
Monte Carlo Schreier-Sims: sift random elements through the current partial stabiliser chain; the chain is complete when a prescribed number of consecutive random elements sift to the identity; each failure to add a generator costs one base extension and the probability of undetected incompleteness is at most 2**(-k) after k consecutive successes if the missing subgroup has index at least 2 at each level
Randomised Schreier-Sims Error Bound: if the current chain gives a subgroup H of index m >= 2 in G, a uniformly random element of G sifts to identity with probability exactly 1/m <= 1/2; so t independent successes bound the error by 2**(-t)
Verification of a BSGS: deterministic verification (Schreier generator check) multiplies the cost by roughly n for the Sims version; probabilistic verification using the known order of G (Las Vegas) or Seress-Neumann nearly linear tests when the group is a known family
Base Change and Stabiliser Chains: swapping two adjacent base points costs O(n**2) per swap with Schreier vectors (Sims-Holt), so changing to an arbitrary base needs O(b*n**2) operations for base size b
Nearly Linear-Time Algorithms for Large Permutation Groups: for groups with no large alternating or classical composition factors (small base and cyclic or bounded factors), BSGS can be built in O(n*log**c abs(G)); Seress book gives O(n*log**c n) for primitive groups not containing A_n
Orbit and Stabiliser Heuristics: orbit enumeration by union-find or spanning tree costs O(t*n) for t generators; Schreier vectors need O(n) memory per level versus O(n**2) for explicit transversals, with element reconstruction costing O(depth)
Matrix Group Recognition: computing composition series of matrix groups over GF(q) uses the Aschbacher classification into classes C1 to C9 and S; constructive recognition assigns a standard generator word set; complexity polynomial in d and log q for classical groups (Neumann-Praeger, Holt)
Discrete Logarithm in Groups: baby-step giant-step costs O(sqrt(N)) time and memory, Pollard rho O(sqrt(N)) time and O(1) memory (expected sqrt(pi*N/2) steps), Pohlig-Hellman reduces to prime-order subgroups with cost O(sum e_i*(log N + sqrt(p_i))) (see discrete number theory)

Polynomial Factorisation Over Finite Fields:
Equal-Degree Factorisation Expected Cost: Cantor-Zassenhaus with random h and g = h**((q**d-1)/2) - 1 splits a given factor pair with probability >= 1/2 per round; expected number of rounds is below 2.5*log2 r for r factors; cost O(n**2*log r*log q) operations in F_q classically (as stated in the read source)
Cantor-Zassenhaus Characteristic Two: replace the Euler criterion by the trace polynomial T(h) = h + h**2 + h**4 + ... + h**(2**(m*d-1)) over GF(2**m); T(h) has component in {0,1} per irreducible factor, each outcome with probability 1/2 (machine-checked on x**n+1 for odd n <= 31 with correct product)
Berlekamp Cost and Role: Berlekamp matrix Q has entries from x**(i*q) mod f; computing it costs O(n**2*log q + n**3), the kernel of Q - I has dimension equal to the number of distinct irreducible factors; practical for q small, loop cost q per factor split
Shoup Deterministic Algorithm: equal-degree factoring over prime fields GF(p) in time O(sqrt(p)*polylog) worst case (not polynomial), polynomial on average; open whether deterministic polynomial worst-case exists
Rabin and Ben-Or Irreducibility Tests: Rabin test needs gcd(f, x**(q**(n/r)) - x) = 1 for each prime r dividing n and f dividing x**(q**n) - x; cost O(n**2*log q*log n) classically; Ben-Or tests gcd with x**(q**i) - x for i <= n/2 and exits early on reducible polynomials (expected linear number of steps for random f)
Square-Free and Yun Factorisation: in characteristic zero Yun's algorithm computes a square-free decomposition with O(M(n) log n) operations; in characteristic p the derivative can vanish, requiring p-th roots of the polynomial (cost O(n) rearrangement)

Approximation and Certification:
Probabilistic Primality of Group Orders: orders of the form 2**n - 1 are certified by Lucas-Lehmer; general orders N need ECPP or Pocklington certificates (see primality testing in discrete number theory)
Representation Approximation: a complex representation can be approximated over a number field or finite field by reduction modulo a prime splitting in the character field; Dixon-Schneider computes character tables modulo a prime p > 2*sqrt(abs(G)) congruent to 1 mod exponent then lifts
Character Table Computation Cost: Dixon-Schneider diagonalises class matrices modulo p with O(k**3) work for k classes; groups with up to about 10**4 classes are feasible; larger groups need Unger's induction-based algorithm or symmetric-group Murnaghan-Nakayama with O(n**2) per entry for S_n
Orbit Counting Approximation: for large group actions where Burnside enumeration over all g is infeasible, sample g uniformly and estimate the average fixed-point count; relative variance equals Var(fix)/E(fix)**2 and for S_n acting on words it can grow exponentially so importance sampling by cycle type is used
Failure Cases of Randomised Methods: Monte Carlo Schreier-Sims can stop early when the group is a direct product of a huge group with a tiny factor (random elements sift only through the large factor); remedy: include generators in the sift set and use product replacement with extra warm-up
Floating-Point Hazards in Exact Algebra: character values over Q(zeta_n) must be stored exactly or as integer vectors in a cyclotomic basis; floating-point orthogonality checks require tolerance 1e-9 and catch most but not all table errors (machine-checked orthogonality used 1e-9)
Parallel and Memory Considerations: Schreier-Sims transversals for degree 10**5 and base 50 take hundreds of megabytes if stored as permutations; store Schreier vectors (n integers per orbit) and use sifting with shallow trees

Distinct-Degree Factorisation Cost: computing x**(q**i) mod f for i = 1..n/2 costs O(n/2) modular q-th powers, O(n**3 log q) classically with schoolbook multiplication; Kaltofen-Shoup baby-step giant-step with modular composition reduces the exponent of n to about 1.815 (using fast matrix multiplication), output-sensitive in the degrees found
Kaltofen-Shoup Fast Factorisation: distinct-degree stage by baby-step giant-step using modular composition costs O(n**1.815*(log q)**0.407) field operations (1998), practical implementations (NTL, FLINT) are faster than Cantor-Zassenhaus for n above a few thousand
Kedlaya-Umans Modular Composition: f(g) mod h in n**(1+o(1))*(log q)**(1+o(1)) bit operations (2008) giving near-linear factorisation theoretically; the constants make Brent-Kung O(n**((omega+1)/2)) modular composition the practical choice
Primitive Polynomial Search Cost: the density of primitive polynomials among monic degree-n polynomials over GF(p) is phi(p**n - 1)/(n*p**n) which is Omega(1/(n*log log p**n)), so random search needs O(n log log p**n) candidates, each costing an irreducibility test plus order test needing the prime factors of p**n - 1
Index Calculus Quasi-Polynomial Algorithm: Barbulescu-Gaudry-Joux-Thome (2014) computes discrete logarithms in GF(q**n) with q about n in time q**O(log q), quasi-polynomial in the field size, using descent over a tower of subfields; relies on heuristic relation counting
Stickelberger-Swan Parity: for a squarefree polynomial f of degree n over GF(q), q odd, the number r of irreducible factors satisfies r = n mod 2 iff the discriminant of f is a nonzero square in GF(q); this parity test prunes trinomial and primitive-polynomial searches without factoring
