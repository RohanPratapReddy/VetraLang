Scope: Coding theory and cryptography mathematics (discrete): block and linear codes (parameters, Hamming/Singleton/Plotkin/Elias/GV/LP bounds, weight enumerators, MacWilliams), Hamming, Golay, Reed-Muller, cyclic, BCH, Reed-Solomon, Goppa, algebraic-geometry, LDPC, turbo, polar, convolutional and spatially coupled codes at parameter level, decoding complexity and capacity facts, lattices and sphere packings, cryptographic mathematics at definition and parameter level (RSA/DH/ElGamal/DSA group-parameter statements, elliptic-curve group orders and named curves with standard parameters, pairing parameters, lattice and code-based problems with NIST PQC parameter sets, hash/MAC/block-cipher/stream-cipher mathematical structure, Boolean function cryptographic criteria, secret sharing, information-theoretic security), numerical tables generated and machine-checked in pure Python, and a final part of fallback and approximation methods (list decoding, belief-propagation approximations, successive-cancellation list, ordered-statistics decoding, lattice-reduction heuristics, statistical tests of generators). No keys or secrets, no attack tooling; RSA/primality/factoring/discrete-log algorithms are in M05 (discrete number theory), finite-field arithmetic and primitive-polynomial tables in M10/M06.

==================== PART I: CODING THEORY FOUNDATIONS ====================

Block Code Basics:

Code Definition: A q-ary block code C of length n is a subset of F_q**n (alphabet size q >= 2); size M = \|C\|, rate R = log_q(M)/n, relative distance delta = d/n
Hamming Distance: d_H(x,y) -> number of coordinates where x_i != y_i; a metric (nonnegativity, symmetry, triangle inequality)
Minimum Distance: d(C) -> min over distinct x,y in C of d_H(x,y); notation (n,M,d)_q, and [n,k,d]_q when C is linear with M = q**k
Error Detection Capacity: a code with minimum distance d detects up to d-1 errors
Error Correction Capacity: nearest-neighbour decoding corrects t = floor((d-1)/2) errors (unique decoding radius)
Erasure Correction: a code with minimum distance d corrects up to d-1 erasures; errors and erasures: 2*e + s <= d-1
Hamming Weight: wt(x) = d_H(x,0); for linear C, d(C) = minimum nonzero weight
Sphere Volume: V_q(n,r) = sum_(i=0..r) C(n,i)*(q-1)**i (size of Hamming ball of radius r)
Equivalence of Codes: two codes are equivalent if related by coordinate permutation and per-coordinate symbol permutations (monomial equivalence for linear codes); parameters (n,M,d) invariant
Maximum Code Size: A_q(n,d) = max M of an (n,M,d)_q code; A_q(n,d) <= q*A_q(n-1,d); A_2(n,2k-1) = A_2(n+1,2k) (puncture/extend by parity)
Linear Code Definition: a k-dimensional subspace C of F_q**n; generator matrix G (k x n) with C = rowspace(G); systematic form G = [I_k \| P]
Parity Check Matrix: H ((n-k) x n) with C = kernel(H); systematic form H = [-P**T \| I_(n-k)]
Syndrome: s = H*y**T; s = 0 iff y in C; coset leaders and standard array decode in q**(n-k) syndromes
Dual Code: C_perp = {y : <x,y> = 0 for all x in C}, dimension n-k, (C_perp)_perp = C, generator of C_perp = parity check of C
Self-Orthogonal and Self-Dual: C subset C_perp (self-orthogonal); C = C_perp (self-dual, n even, k = n/2); binary self-dual codes have all weights even
Distance via Parity Check: d(C) = smallest number of linearly dependent columns of H
Puncturing: delete a coordinate: [n,k,d] -> [n-1,k,d-1] (d > 1)
Shortening: keep codewords with 0 at a coordinate and delete it: [n,k,d] -> [n-1,k-1,>=d]
Extending: add overall parity check to binary code with odd d: [n,k,d] -> [n+1,k,d+1]
Lengthening and Direct Sum: C1 (+) C2 -> [n1+n2, k1+k2, min(d1,d2)]
u\|u+v Construction: [n,k1,d1] and [n,k2,d2] -> [2n, k1+k2, min(2*d1, d2)] (Plotkin construction)
Concatenation: outer [N,K,D]_(q**k) with inner [n,k,d]_q -> [N*n, K*k, >= D*d]_q
Product Code: C1 tensor C2 -> [n1*n2, k1*k2, d1*d2]
Weight Distribution: A_i = number of codewords of weight i; A_0 = 1; sum A_i = q**k

Bounds on Codes:

Singleton Bound: M <= q**(n-d+1); linear [n,k,d]_q: k + d <= n+1 (codes with equality are MDS)
Hamming Bound: M * V_q(n,t) <= q**n with t = floor((d-1)/2) (sphere packing); codes with equality are perfect
Perfect Codes Classification: nontrivial perfect codes over alphabets of prime-power size are Hamming-parameter codes, the binary Golay [23,12,7], the ternary Golay [11,6,5] (trivial: repetition odd length, whole space, single word)
Gilbert-Varshamov Bound: A_q(n,d) >= q**n / V_q(n,d-1); linear version exists [n,k,d]_q whenever V_q(n-1,d-2) < q**(n-k)
Asymptotic GV Bound: R >= 1 - H_q(delta) with H_q(x) = x*log_q(q-1) - x*log_q(x) - (1-x)*log_q(1-x), 0 <= delta <= 1 - 1/q
Plotkin Bound: if d > (1-1/q)*n then M <= d / (d - (1-1/q)*n); binary d even, n < 2d: A_2(n,d) <= 2*floor(d/(2*d-n)); A_2(2d,d) <= 4d
Asymptotic Plotkin: R(delta) = 0 for delta >= 1 - 1/q; R(delta) <= 1 - (q/(q-1))*delta for 0 <= delta <= 1 - 1/q
Elias-Bassalygo Bound: R(delta) <= 1 - H_q(J_q(delta)) with J_q(delta) = (1-1/q)*(1 - sqrt(1 - q*delta/(q-1)))
Johnson Radius: J_q(delta) = (1-1/q)(1 - sqrt(1 - q*delta/(q-1))); binary J_2(delta) = (1 - sqrt(1-2*delta))/2; list decoding of any code at radius < J_q(delta)*n has polynomial list size
MRRW First Bound: binary R(delta) <= H_2(1/2 - sqrt(delta*(1-delta))) (McEliece-Rodemich-Rumsey-Welch, Delsarte LP)
Delsarte LP Bound: A_2(n,d) <= max sum A_i subject to A_0 = 1, A_i = 0 for 0 < i < d, A_i >= 0, sum_i A_i*K_j(i) >= 0 for all j (Krawtchouk polynomials K_j)
Krawtchouk Polynomial: K_j(x) = sum_(s=0..j) (-1)**s*(q-1)**(j-s)*C(x,s)*C(n-x,j-s) (degree j in x; binary q=2: (-1)**s*C(x,s)*C(n-x,j-s))
Griesmer Bound: linear [n,k,d]_q: n >= sum_(i=0..k-1) ceil(d / q**i)
Asymptotic Gap: GV lower and MRRW upper bounds are the best known general bounds; exact binary R(delta) for 0 < delta < 1/2 is unknown
Tsfasman-Vladut-Zink Bound: for q = p**(2m) >= 49 algebraic-geometry codes beat GV: R >= 1 - delta - 1/(sqrt(q) - 1)
Singleton Asymptotic: R <= 1 - delta; Reed-Solomon codes meet it over large alphabets (q >= n)
Block Length Linear MDS Limit: MDS conjecture: nontrivial linear MDS [n,k]_q has n <= q+1 (n <= q+2 for q even, k = 3 or q-1); proven for prime q (Ball)
Known Exact A(n,d) Values: A_2(8,4) = 16, A_2(9,4) = 20, A_2(10,4) = 40, A_2(11,4) = 72, A_2(12,4) = 144, A_2(16,6) = 256 (Nordstrom-Robinson), A_2(23,7) = 4096, A_2(24,8) = 4096
Table Best Known Linear Codes: Grassl's codetables.de lists best known [n,k,d]_q bounds for q <= 9, n <= 256; entries are bounds not always tight

Weight Enumerators and MacWilliams:

Weight Enumerator: W_C(x,y) = sum_(c in C) x**(n-wt(c))*y**wt(c) = sum_i A_i*x**(n-i)*y**i
MacWilliams Identity: W_(C_perp)(x,y) = (1/\|C\|)*W_C(x+(q-1)*y, x-y)
MacWilliams Krawtchouk Form: B_j = (1/\|C\|)*sum_i A_i*K_j(i) (dual weight distribution)
Pless Power Moments First Relations: for a binary linear code with dual distance >= 3: sum_j j*A_j = n*2**(k-1) and sum_j j**2*A_j = (n*(n+1)/4)*2**k; moments up to order d_perp-1 equal those of the binomial distribution scaled by \|C\|
Self-Dual Binary Enumerator: W_C(x,y) = W_C((x+y)/sqrt(2),(x-y)/sqrt(2)); Gleason: W_C is a polynomial in x**2+y**2 and x**2*y**2*(x**2-y**2)**2
Gleason Theorem Doubly-Even: binary self-dual doubly-even code weight enumerator is a polynomial in the extended Hamming enumerator (x**8+14*x**4*y**4+y**8) and x**4*y**4*(x**4-y**4)**4; n divisible by 8
Extremal Self-Dual Bound: doubly-even self-dual [n,n/2,d]: d <= 4*floor(n/24)+4; extremal codes exist for n = 8 (d=4), 24 (d=8, Golay); n = 48 (d=12) exists; n = 72 (d=16) unknown
Mass Formula: number of binary self-dual codes of length n (even) = prod_(i=1..n/2-1) (2**i + 1)
Complete Weight Enumerator and Split Enumerators: generalised MacWilliams identities hold for complete, symmetrised, Lee and Hamming enumerators over Z_4 and F_q
Assmus-Mattson Theorem: if C has minimum distance d and C_perp has at most d-t nonzero weights <= n-t, then the codewords of each fixed weight in C (and C_perp) form t-designs
Weight Divisibility: Gleason-Pierce: a divisible code over F_q with q = 2,3,4 has divisor 2,3,2 for self-dual; divisor > 1 for other q forces q in {2,3,4}; Ward divisibility bound for others
Dual Distance and Orthogonal Arrays: C has dual distance d_perp iff C is an orthogonal array of strength d_perp - 1 (Delsarte)
Covering Radius: rho(C) = max over x of min distance to C; sphere covering bound rho >= smallest r with V_q(n,r) >= q**(n-k); rho(C) <= number of distinct nonzero dual weights s (Delsarte)

Capacity and Shannon Theory:

Shannon Channel Coding Theorem: for a discrete memoryless channel of capacity C and rate R < C, codes exist with vanishing error probability as n -> infinity; for R > C the error probability tends to 1 (strong converse)
BSC Capacity: C = 1 - H_2(p) bits per use (crossover p); BEC capacity C = 1 - eps; AWGN capacity C = (1/2)*log2(1 + SNR) bits per real use
Shannon Hartley: C = B*log2(1 + S/N) bits/s for bandlimited AWGN; Shannon limit Eb/N0 > ln 2 = -1.59 dB as rate -> 0
Eb/N0 Rate Relation: spectral efficiency r at capacity needs Eb/N0 >= (2**r - 1)/r; BPSK-input AWGN threshold for rate 1/2 is about 0.19 dB
Random Coding Exponent: P_e <= 2**(-n*E_r(R)) with E_r(R) = max_(0<=rho<=1) [E_0(rho) - rho*R] (Gallager); positive iff R < C; sphere-packing exponent is an upper bound for R above critical rate
Finite Blocklength Normal Approximation: log2 M*(n,eps) = n*C - sqrt(n*V)*Qinv(eps) + O(log n) (Polyanskiy-Poor-Verdu), V = channel dispersion; BSC V = p*(1-p)*(log2((1-p)/p))**2
Hamming Bound Asymptotic: R <= 1 - H_q(delta/2) (sphere packing, delta = d/n)
Capacity Achieving Families: polar codes (BEC, BMS channels), spatially coupled LDPC (BEC, BMS under BP), Reed-Muller codes on BEC and BSMS channels (recent results), random linear codes
Error Probability Union Bound: P_e <= sum_(d>=dmin) A_d*Q(sqrt(2*d*R*Eb/N0)) for BPSK over AWGN; dominated by the lowest weights at high SNR (asymptotic coding gain 10*log10(R*dmin) dB)
Coding Gain: asymptotic coding gain of soft-decision decoding of BPSK over AWGN is 10*log10(R*d_min) dB; hard-decision decoding loses up to about 2 dB (factor 2/pi in the exponent) relative to soft

==================== PART II: NAMED CODE FAMILIES ====================

Hamming and Simplex Codes:

Hamming Code Construction: parity-check matrix columns are all nonzero vectors of F_q**r up to scalar; [ (q**r-1)/(q-1), n-r, 3 ]_q, perfect
Binary Hamming Decoding: syndrome read as the binary index of the flipped position (columns ordered by binary value); one syndrome lookup, O(n) per word
Hamming Weight Enumerator: W(x,y) = ((x+y)**n + n*(x+y)**((n-1)/2)*(x-y)**((n+1)/2)) / (n+1), n = 2**r - 1
Hamming 7 4 Weight Distribution: [7,4,3]: A_0 = 1, A_3 = 7, A_4 = 7, A_7 = 1 (machine-checked)
Simplex Code: dual of the Hamming code, [2**r-1, r, 2**(r-1)], constant-weight (all nonzero words weight 2**(r-1)), equidistant; meets Plotkin and Griesmer
Extended Hamming Code: [2**r, 2**r-r-1, 4]; extended Hamming [8,4,4] is self-dual and doubly-even, weights 0,4,8 with A_4 = 14
First-Order Reed-Muller Equals Dual of Extended Hamming: RM(1,m) = [2**m, m+1, 2**(m-1)] with weights 0, 2**(m-1), 2**m (A_(2**(m-1)) = 2**(m+1)-2)
Hadamard Code: rows of Sylvester Hadamard matrix and complements: (2**m, 2**(m+1), 2**(m-1)) binary, equals RM(1,m); Plotkin-optimal
Hamming Code Over Larger Fields: q = 3, r = 2: [4,2,3]_3 tetracode (perfect, self-dual); q = 4, r = 2: [5,3,3]_4
Shortened Hamming Codes: delete columns of H to get [2**r-1-s, 2**r-1-s-r, >=3]; used in CRC-style detection
Cyclic Redundancy Check: CRC of width w is the remainder of x**w*m(x) mod g(x) over GF(2); detects every burst of length <= w and every odd number of errors if (x+1) divides g; g = (x+1)*p(x) with p primitive of degree w-1 gives minimum distance 4 up to length 2**(w-1)-1
CRC Generators Table: CRC-8 0x07, CRC-16-CCITT 0x1021, CRC-16-IBM 0x8005, CRC-32 (IEEE 802.3) 0x04C11DB7, CRC-32C (Castagnoli) 0x1EDC6F41 (normal representation, x**w term implicit)

Golay Codes:

Binary Golay Code G23: perfect cyclic [23,12,7] code with generator g(x) = x**11+x**10+x**6+x**5+x**4+x**2+1 (one of two reciprocal polynomial factors of x**23-1 = (x+1)*g1*g2)
Binary Golay Weight Distribution: G23: A_0=1, A_7=253, A_8=506, A_11=1288, A_12=1288, A_15=506, A_16=253, A_23=1 (machine-checked for weights 7,8)
Extended Golay Code G24: [24,12,8] self-dual doubly-even, weights 0,8,12,16,24 with A_8 = 759, A_12 = 2576, A_16 = 759 (machine-checked, MacWilliams invariant)
Golay Automorphisms: Aut(G24) = M24 (order 244823040), Aut(G23) = M23 (order 10200960); octads form the Steiner system S(5,8,24); M24 is 5-transitive
Golay Steiner Systems: G24 octads -> S(5,8,24) with 759 blocks; G23 weight-7 words -> S(4,7,23) with 253 blocks; S(3,6,22) 77 blocks, S(2,5,21) projective plane of order 4
Ternary Golay Code: perfect [11,6,5]_3 code (quadratic-residue code), extended [12,6,6]_3 self-dual, automorphism group 2.M12 (M11 for the punctured)
Golay Decoding: syndrome table of 2048 cosets with leaders of weight <= 3 for G23; Kasami-style and Elia algebraic decoders correct 3 errors
Golay Perfectness Check: 2**23 = 2**12*(1+23+253+1771) with V(23,3) = 2048 (machine-checked)
Leech Lattice Construction A: from G24 via Construction A/B; min norm 4 after scaling, kissing number 196560, automorphism group Co0 (order 8315553613086720000)

Reed-Muller Codes:

Reed-Muller Definition: RM(r,m) = evaluations of all Boolean polynomials of degree <= r in m variables over GF(2) on all 2**m points; length 2**m, dimension sum_(i=0..r) C(m,i), distance 2**(m-r)
Reed-Muller Duality: RM(r,m)_perp = RM(m-r-1,m); RM(r,m) subset RM(r+1,m); RM(1,m) and RM(m-2,m) are extended Hamming duals
Reed-Muller Plotkin Construction: RM(r,m) = {(u, u+v) : u in RM(r,m-1), v in RM(r-1,m-1)}
Reed-Muller Self-Duality Condition: RM(r,m) is self-orthogonal iff 2*r < m; self-dual only for m = 2r+1 (e.g. RM(1,3) = [8,4,4])
Reed-Muller Minimum Weight Words: minimum-weight codewords of RM(r,m) are indicator functions of (m-r)-flats in AG(m,2); their number = 2**r * prod_(i=0..m-r-1) (2**(m-i)-1)/(2**(m-r-i)-1)
Reed-Muller Majority-Logic Decoding: Reed algorithm uses r+1 steps of majority voting over 2**(m-r) checks per coefficient, corrects floor((2**(m-r)-1)/2) errors
Reed-Muller Fast Decoding: RM(1,m) soft decode by fast Hadamard transform in m*2**m additions (Green machine)
Reed-Muller Recursive Decoding: Dumer recursive list decoding with u\|u+v structure; complexity O(n*log n) per path for small lists
Reed-Muller Capacity Results: RM codes achieve capacity on BEC (Kudekar et al. 2017) and BMS channels at constant rate (Abbe-Sandon 2023)
Generalised Reed-Muller: GRM_q(r,m) over F_q: length q**m, polynomial degree <= r, distance (q-s)*q**(m-t-1) with r = t*(q-1)+s, 0 <= s < q-1
Nordstrom-Robinson Code: nonlinear (16,256,6) binary code, the image of the octacode (Z_4 Kerdock/Preparata) under the Gray map; beats every linear [16,8] code (d <= 5)
Kerdock and Preparata Codes: for even m >= 4: Kerdock K(m) is a nonlinear (2**m, 2**(2*m), 2**(m-1) - 2**((m-2)/2)) binary code, Preparata P(m) a nonlinear (2**m, 2**(2**m-2*m), 6) code; their weight enumerators are MacWilliams transforms of each other (formal duality); m=4 both give Nordstrom-Robinson-type parameters (16,256,6)

Cyclic Codes:

Cyclic Code Definition: a linear code closed under cyclic shift; ideals of F_q[x]/(x**n - 1); unique monic generator polynomial g(x) dividing x**n-1, dimension k = n - deg g
Check Polynomial: h(x) = (x**n - 1)/g(x); dual code generated by reciprocal of h(x); codeword c(x) iff c(x)*h(x) = 0 mod x**n-1
Cyclic Code Count: for gcd(n,q) = 1, x**n - 1 factors into as many irreducible factors over F_q as there are q-cyclotomic cosets mod n, and cyclic codes correspond to subsets of factors, giving 2**(number of cosets) codes (table below)
Cyclotomic Cosets: C_s = {s*q**j mod n}; the minimal polynomial of alpha**s has degree |C_s| = multiplicative order of q mod n/gcd(n,s)
Idempotent Generator: a cyclic code has a unique idempotent theta(x) with theta**2 = theta mod x**n-1 generating it; theta(alpha**j) in {0,1} (Mattson-Solomon)
Mattson-Solomon Polynomial: the DFT of a codeword over GF(q**m): A(z) = sum_j c(alpha**j)*z**(n-j); binary cyclic codes are inverse DFTs of vectors with zeros on cosets of the defining set
BCH Bound: a cyclic code whose defining set contains delta-1 consecutive powers (b, b+1, ..., b+delta-2) of alpha has minimum distance >= delta
Hartmann-Tzeng Bound: defining set containing {b + i*c1 + j*c2 : 0<=i<=delta-2, 0<=j<=s} with gcd(n,c1) = 1, gcd(n,c2) < delta gives d >= delta + s
Roos Bound: generalisation of BCH/HT using two sets of exponents N and M, d >= \|N\| + \|M\| - 1 under a consecutive-ness condition on M
Quadratic Residue Codes: prime n = +-1 mod 8 over GF(2): [n,(n+1)/2] with d**2 >= n (d**2 - d + 1 >= n if n = -1 mod 4); extended QR codes include Golay [24,12,8] and [48,24,12]
Burst Error Correction: a [n,k] cyclic code detects every burst of length <= n-k; Reiger bound: burst-correcting length b needs n-k >= 2*b
Fire Codes: generator g(x) = (x**(2b-1)+1)*p(x), p irreducible of degree m >= b and period e: length n = lcm(2b-1,e), redundancy 2b-1+m, corrects bursts of length <= b
Abramson Bound: a binary code of length n and redundancy r correcting single bursts of length <= b needs n <= 2**(r-b+1) + b - 1
Quasi-Cyclic and Constacyclic Codes: x**n - a ideals (constacyclic, a in F_q*, a != 0), index-l quasi-cyclic codes closed under shift by l positions; many best-known codes are QC; negacyclic = constacyclic with a = -1
Repeated-Root Cyclic Codes: gcd(n,q) > 1 gives x**n - 1 = (x**n' - 1)**(p**s); distance of these codes follows Castagnoli-Massey-Schoeller-von Seemann formulas, typically poor
Z4 Linear Codes: codes over the ring Z_4 with Lee weight and Gray map phi: Z_4 -> F_2**2 (0->00, 1->01, 2->11, 3->10), an isometry from Lee weight to Hamming weight

BCH and Reed-Solomon Codes:

BCH Code Definition: BCH(n,q,delta,b) is the cyclic code over F_q of length n with generator g(x) = lcm of minimal polynomials of alpha**b ... alpha**(b+delta-2); narrow-sense when b = 1, primitive when n = q**m-1
BCH Parameters Bound: dimension k >= n - m*ceil((delta-1)*(1-1/q)) with m = ord_n(q); for binary narrow-sense delta = 2t+1: k >= n - m*t
BCH Even Distance Trick: binary narrow-sense BCH with delta even has the same g(x) as delta+1 (conjugate roots), so designed distances effectively odd
BCH Decoding Chain: syndromes S_j = r(alpha**j) -> error locator via Berlekamp-Massey or Peterson (O(t**2)) -> Chien search (O(n*t)) -> Forney magnitudes (nonbinary); binary BCH needs no magnitudes
Peterson-Gorenstein-Zierler Decoder: solves the Hankel system M_nu*Lambda = -S for locator polynomial degree nu <= t; O(t**3) by Gaussian elimination, decreasing nu on singular determinant
Berlekamp-Massey Algorithm: synthesises the shortest LFSR generating syndrome sequence S_1..S_2t in O(t**2) field operations; nu = L = LFSR length equals number of errors if <= t
Euclidean Decoder (Sugiyama): extended Euclid on x**(2t) and syndrome polynomial S(x) until deg remainder < t gives locator and evaluator; O(t**2)
Key Equation: Lambda(x)*S(x) = Omega(x) mod x**(2t) with deg Omega < nu; error values by Forney: e_k = -X_k**(1-b)*Omega(X_k**(-1))/Lambda'(X_k**(-1))
Chien Search: evaluate Lambda(alpha**-i) for all i by constant-multiplier registers, n*t constant multiplications; roots give error positions
Reed-Solomon Code Definition: RS_q[n,k] = {(f(a_1),...,f(a_n)) : deg f < k} for distinct a_i in F_q, n <= q; MDS [n,k,n-k+1]; the primitive cyclic form has n = q-1 and generator prod_(i=1..n-k)(x - alpha**(b+i-1))
Generalised Reed-Solomon: GRS_k(a,v) with column multipliers v_i != 0: {(v_1 f(a_1),...,v_n f(a_n))}; dual of a GRS code is a GRS code with the same evaluation points
RS Extended and Doubly Extended: appending the evaluation at infinity (leading coefficient) gives n = q+1 MDS [q+1,k,q-k+2]
RS Erasure and Error Capability: corrects e errors and s erasures when 2*e+s <= n-k; erasure-only decode is Lagrange interpolation, O(k*n) or O(n*log**2 n) fast
RS Dual Basis and Bit Level: RS over GF(2**m) mapped to bits via a basis; a burst of b bits touches at most ceil((b-1)/m)+1 symbols
Shortened and Punctured RS: shortening keeps MDS [n-s,k-s]; puncturing gives [n-1,k,d-1]; used in CD (CIRC), DVB (204,188) and CCSDS (255,223) t=16
Standard RS Codes: CCSDS RS(255,223) t=16 over GF(2**8); DVB RS(204,188) t=8 (shortened from (255,239)); CD CIRC uses RS(32,28) and RS(28,24) over GF(2**8)
RS List Decoding Radius: Guruswami-Sudan corrects up to n - sqrt(n*(k-1)) errors in polynomial time (Johnson radius); Sudan algorithm n - sqrt(2*k*n); unique decoding radius (n-k)/2
Guruswami-Sudan Parameters: interpolate a nonzero Q(x,y) with multiplicity m at all points (a_i,r_i) and (1,k-1)-weighted degree about m*sqrt(n*(k-1)), then factor Q for roots y = f(x), deg f < k; list size about m*sqrt(n/(k-1)); naive interpolation O(n**2*m**4), faster methods (Koetter, Lee-O'Sullivan, Alekhnovich) lower
Parvaresh-Vardy and Folded RS: folded RS (Guruswami-Rudra) achieves list decoding up to 1 - R - eps fraction errors at rate R (capacity) over alphabet of size growing with 1/eps
Algebraic Geometry Codes: Goppa C(D,G) = {(f(P_1),...,f(P_n)) : f in L(G)}, parameters [n, k >= deg G - g + 1, d >= n - deg G] on a curve of genus g with n rational points; Hermitian codes q**2 curve y**q + y = x**(q+1) with n = q**3 points
Goppa Codes: binary Goppa code Gamma(L,g) with L subset GF(2**m), g irreducible degree t: [n <= 2**m, >= n - m*t, >= 2*t+1] (separable binary: d >= 2t+1); used in McEliece
Alternant Codes: sub-field subcodes of GRS codes; BCH, Goppa and Srivastava codes are alternant; parameters [n, >= n - m*r, >= r+1]
Justesen Codes: explicit asymptotically good binary concatenated family (rate and relative distance both bounded away from zero) from an RS outer code and a different inner codeword per position (Wozencraft ensemble)

==================== PART III: MODERN, CONVOLUTIONAL AND LATTICE CODES ====================

LDPC Codes:

LDPC Definition: low-density parity-check code = nullspace of a sparse H; Tanner graph bipartite between variable nodes (columns) and check nodes (rows); regular (dv,dc): column weight dv, row weight dc
LDPC Design Rate: R >= 1 - dv/dc for (dv,dc)-regular (equality for full-rank H); irregular with edge-perspective polynomials lambda(x), rho(x): R = 1 - integral(0..1) rho(x) dx / integral(0..1) lambda(x) dx
LDPC Girth: shortest cycle in the Tanner graph; girth >= 6 means no two columns share two rows; cycles of length 4 degrade belief propagation
Gallager Bound: regular LDPC with dv >= 3 has minimum distance growing linearly in n with high probability; dv = 2 gives d = O(log n)
Belief Propagation Decoding: sum-product messages on the Tanner graph, check update tanh(L_c/2) = prod tanh(L_v/2); exact on cycle-free graphs, iterations I with cost O(E) per iteration (E = number of edges)
Min-Sum Approximation: check update L_c = (prod sign(L_v))*min\|L_v\|; overestimates magnitude, loses about 0.2 to 0.5 dB, repaired by normalisation (scale ~0.75) or offset (beta ~0.15) min-sum
Density Evolution: tracks message distributions under BP for the cycle-free ensemble; threshold (3,6) regular: BEC eps* = 0.4294, BSC p* = 0.084, AWGN sigma* = 0.88 (Eb/N0 = 1.11 dB)
BEC Density Evolution: x_(l+1) = eps*lambda(1 - rho(1 - x_l)); threshold eps* = inf{eps : eps*lambda(1-rho(1-x)) < x for all x in (0,1]}
Stopping Sets: on the BEC, BP fails exactly when erased set contains a nonempty stopping set (set of variable nodes whose neighbouring checks each touch it at least twice)
Trapping and Absorbing Sets: (a,b) trapping set a variable nodes with b odd-degree checks; dominate the error floor on AWGN and BSC
Irregular LDPC Optimisation: degree distributions optimised by differential evolution reach thresholds within 0.0045 dB of the BI-AWGN capacity (Chung-Forney-Richardson-Urbanke) at long block length
Capacity Achieving on BEC: Luby-Mitzenmacher-Shokrollahi-Spielman ensembles with lambda(x) ~ sum x**(i-1)/(i-1) approach capacity with constant average degree growing like log(1/eps)
Quasi-Cyclic LDPC: H built from Z x Z circulant permutation blocks via base matrix (protograph lifting), encode by shift registers; storage = base matrix + shifts
Protograph Lifting: copy-and-permute a small base graph Z times; preserves degrees and local structure; girth increases with lift choices
Spatially Coupled LDPC: coupling L copies of a regular ensemble in a chain with termination gives threshold saturation: BP threshold equals MAP threshold (Kudekar-Richardson-Urbanke), rate loss O(w/L)
Encoding Complexity: Richardson-Urbanke approximate lower-triangular form gives encoding O(n + g**2) with gap g; quasi-cyclic and repeat-accumulate give O(n)
Standard LDPC Codes: 5G NR base graph 1 (46 x 68, rates 1/3..8/9, Z up to 384), base graph 2 (42 x 52, rates 1/5..2/3); DVB-S2 n = 64800 and 16200, rates 1/4..9/10 (IRA); IEEE 802.11n n = 648, 1296, 1944; CCSDS C2 (8160,7136) and AR4JA protographs
Repeat-Accumulate Codes: repeat q times, interleave, accumulate by 1/(1+D): rate 1/q, thresholds near capacity for irregular IRA; linear time encode

Turbo and Convolutional Codes:

Convolutional Code Definition: rate k/n encoder with memory m (constraint length K = m+1) is a linear time-invariant map over F_2[D]: generator matrix G(D) of k x n polynomials; free distance d_free is the minimum output weight of a nonzero finite path
Viterbi Algorithm: maximum-likelihood sequence decoding on a trellis with 2**(K-1) states; per input bit 2**K branch metric additions for rate 1/n binary; memory 2**(K-1) survivors of depth about 5K
Standard Rate 1/2 Optimal Codes: (K, generators octal, d_free): (3, 7 5, 5), (4, 17 15, 6), (5, 35 23, 7), (6, 75 53, 8), (7, 171 133, 10), (8, 371 247, 10), (9, 753 561, 12)
Standard Rate 1/3 Code K=7: generators (171,165,133) octal, d_free = 15 (NASA/CCSDS and Voyager-era Viterbi rate 1/2 uses (171,133))
Catastrophic Encoders: encoder with gcd of k x k minors of G(D) not a power of D can map infinite-weight inputs to finite-weight outputs; avoided by gcd = D**s (Massey-Sain)
Convolutional Puncturing: delete periodic output bits to raise rate (2/3, 3/4, 5/6, 7/8) from a rate 1/2 mother code using the same trellis; higher rate costs d_free
Tail-Biting and Termination: zero tail adds m info-free bits per block (rate loss m/L); tail-biting starts and ends in the same state (wrap-around Viterbi), 2**(K-1) times more complex
Sequential Decoding: Fano and stack algorithms: cutoff rate R_0 = 1 - log2(1+2*sqrt(p*(1-p))) for BSC limits computationally bounded decoding; complexity Pareto-distributed
BCJR Algorithm: forward-backward MAP symbol-by-symbol decoding on a trellis, O(2**(K-1)) per symbol, log-MAP exact, max-log-MAP drops the Jacobian log(1+e**-\|x\|) correction (about 0.3 to 0.5 dB loss for turbo)
Jacobian Logarithm: max*(a,b) = log(e**a + e**b) = max(a,b) + log(1 + e**(-\|a-b\|)), correction table with 8 entries suffices
Turbo Code: two parallel recursive systematic convolutional (RSC) encoders linked by an interleaver of length K, rate 1/3 with systematic plus two parity streams; iterative extrinsic information exchange with BCJR
3GPP Turbo Constituent: RSC with feedback 1+D**2+D**3 (octal 13) and feedforward 1+D+D**3 (octal 15), 8 states, rate 1/3; LTE uses QPP interleaver pi(i) = f1*i + f2*i**2 mod K
Turbo Interleaver Gain: with a uniform interleaver of length K, parallel concatenation of RSC codes has error floor BER ~ 1/K (weight-2 inputs dominate); the floor is set by free distance of the composite code
EXIT Chart: extrinsic information transfer functions I_E = T(I_A) of the two decoders; the open tunnel predicts convergence; threshold from the first intersection
Serially Concatenated and Product Codes: serial concatenation with outer free distance d_o has interleaver gain K**(-floor((d_o+1)/2)); turbo product codes of extended Hamming [8,4,4] rows and columns have d = 16
Tail-Biting Convolutional in LTE: rate 1/3 K=7 tail-biting convolutional code for control channels (generators 133, 171, 165 octal)

Polar Codes:

Polar Kernel: F = [[1,0],[1,1]]; G_N = B_N * F**(tensor n), N = 2**n, B_N bit-reversal; encoder x = u*G_N costs N/2*log2(N) XOR operations
Channel Polarization: synthetic channels W_N**(i) become almost perfect or useless as N grows: fraction I(W) good, 1 - I(W) bad (Arikan 2009)
Polarization Rate: block error probability of SC decoding <= 2**(-N**beta) for any beta < 1/2 (Arikan-Telatar); this exponent 1/2 is tight for the 2x2 kernel
BEC Polar Recursion: Bhattacharyya parameters Z(W-) = 2*Z - Z**2 and Z(W+) = Z**2; erasure probabilities evolve identically; exact construction of polar codes for the BEC
Frozen Set Selection: information set = indices with the K smallest Z (or largest mutual information); Gaussian approximation, Tal-Vardy degrading/upgrading, and RM-polar (Hamming-weight of row index) construction
Polar Successive Cancellation: decode u_i sequentially using LLR recursions f(a,b) = sign(a)*sign(b)*min(\|a\|,\|b\|) (min-sum) and g(a,b,u) = (-1)**u*a + b; O(N*log N) time, O(N) memory
Polar SC List Decoding: L parallel SC paths, path metric update by penalising the unlikely bit; O(L*N*log N); CRC-aided (CA-SCL) selects the path passing CRC and approaches ML at L = 8 to 32
Polar Code in 5G NR: control channel polar with N up to 512 (downlink) and 1024 (uplink), CRC-aided, rate matching by puncturing/shortening/repetition; data channel uses LDPC
Polar Minimum Distance: for K information bits with RM-style rows min distance = min over info rows of 2**(wt(row index)); polar codes with large N have low d_min unless CRC or dynamic frozen bits added
Polar Kernel Generalisations: l x l kernels with scaling exponent mu (finite-length gap to capacity ~ N**(-1/mu)); the Arikan 2x2 kernel has mu = 3.627 on the BEC, larger kernels reduce mu toward the random-code value 2 (Fazeli-Hassani-Mondelli-Vardy)

Lattices in Coding and Packing:

Lattice Definition: Lambda = {sum_i z_i*b_i : z in Z**n} for linearly independent b_i in R**n; determinant det Lambda = \|det B\| = covolume; minimum norm d_min**2; Gram matrix B*B**T
Dual Lattice: Lambda* = {y : <x,y> in Z for all x in Lambda}, det Lambda* = 1/det Lambda; self-dual (unimodular) lattices need integral Gram: even unimodular exist only for n = 0 mod 8
Theta Series: Theta_Lambda(z) = sum_(x in Lambda) q**(\|\|x\|\|**2) = number of lattice vectors of each norm; E8 theta = 1 + 240*q**2 + 2160*q**4 + ...; Leech theta = 1 + 196560*q**4 + 16773120*q**6 + ...
Hermite Constant: gamma_n = sup over lattices of d_min**2/det(Lambda)**(2/n); proved exactly for n <= 8 and n = 24 (table below); Blichfeldt upper bound gamma_n <= (2/pi)*Gamma(2+n/2)**(2/n); asymptotically n/(2*pi*e) <= gamma_n <= 1.744*n/(2*pi*e)
Minkowski-Hlawka Theorem: lattices exist with packing density >= 2*zeta(n)/2**n, so density >= 2**(-n) asymptotically (Rogers improves by a linear factor in n)
Kissing Number: maximum number of unit spheres touching a central unit sphere; 2, 6, 12 (n=1,2,3), 24 (n=4), 40 (n=5 lattice D5, upper 44), 72 (n=6), 126 (n=7), 240 (n=8, E8), 196560 (n=24, Leech) exact for 1,2,3,4,8,24
Sphere Packing Density: packing density = vol(unit ball)*r**n/det Lambda; E8 optimal among all packings in R**8 with density pi**4/384 (Viazovska 2016), Leech in R**24 with density pi**12/12! (Cohn-Kumar-Miller-Radchenko-Viazovska 2017)
E8 Lattice: the even unimodular lattice of rank 8, roots = 240 vectors (112 of shape (+-1,+-1,0^6) and 128 of shape (+-1/2)**8 with even minus signs); Weyl group order 696729600; construction A from extended Hamming [8,4,4]
Leech Lattice: unique even unimodular lattice of rank 24 with no roots (min norm 4), kissing 196560, automorphism group Co0, built from the extended Golay code via Construction A with scaling by 1/sqrt(8)
Barnes-Wall Lattices: BW_(2**m) of rank 2**m built from Reed-Muller codes via Construction D, automorphism groups of Clifford type; BW_8 = E8, BW_16 has kissing number 4320, BW_32 kissing number 146880
Root Lattices: A_n (kissing n*(n+1)), D_n (2*n*(n-1)), E6 (72), E7 (126), E8 (240); sphere packing densities D4 = pi**2/16, A2 = pi/(2*sqrt(3)), A3 = pi/(3*sqrt(2))
Construction A: Lambda = C + 2*Z**n for a binary code C subset {0,1}**n; det = 2**(n-k), d_min**2 = min(4, d(C)); Constructions B,C,D use nested codes and give E8 and Leech
Nominal Coding Gain: gamma_c(Lambda) = d_min**2/det(Lambda)**(2/n) (dB: 10*log10); E8 gives 2 (3.01 dB), Leech 4 (6.02 dB), Z**n 1 (0 dB), A2 about 1.1547 (0.62 dB)
Shaping Gain: spherical shaping region gains up to pi*e/6 = 1.53 dB (the ultimate shaping gain) over the cubic constellation
Voronoi Cells: Voronoi region V(0) = {x : \|\|x\|\| <= \|\|x-v\|\| for all v in Lambda}; Voronoi theorem: at most 2*(2**n - 1) lattice vectors are relevant (define facets), attained by generic lattices
Closest Vector Problem (CVP) Complexity: exact CVP/SVP deterministic Voronoi-cell algorithm 2**(2n+o(n)) time, Micciancio-Voulgaris; sieving 2**(0.292n+o(n)) heuristic (BDGL, quantum 2**(0.265n)); enumeration with pruning n**(n/(2e)+o(n))
Sphere Decoder: Fincke-Pohst/Schnorr-Euchner enumeration for CVP in MIMO channels, complexity exponential in n for fixed SNR, polynomial average at high SNR
Lattice Reduction Basics: LLL (delta = 3/4) gives \|\|b_1\|\| <= (4/3)**((n-1)/4)*det(Lambda)**(1/n) after O(n**2*log B) swaps (arithmetic cost O(n**4*log B) with exact rationals, B = max input norm); BKZ-beta improves the approximation factor to about beta**(n/(2*beta))
Hermite Factor: root-Hermite factor delta_0 = (\|\|b_1\|\|/det**(1/n))**(1/n); LLL gives about 1.0219, BKZ-20 about 1.0128, BKZ-beta heuristic delta_0 ~ ((pi*beta)**(1/beta)*beta/(2*pi*e))**(1/(2*(beta-1)))
Gaussian Heuristic: expected shortest vector length lambda_1 ~ sqrt(n/(2*pi*e))*det(Lambda)**(1/n); number of lattice points in a ball of volume V is about V/det
Babai Rounding and Nearest Plane: CVP approximation within factor 2**(n/2) (nearest plane after LLL) in polynomial time; rounding off error bounded by half the sum of GS norms

==================== PART IV: CRYPTOGRAPHIC MATHEMATICS ====================

Public-Key Group-Based Schemes (definitions and parameters only):

RSA Key Structure: modulus n = p*q (p, q distinct large primes), public exponent e with gcd(e, lambda(n)) = 1, private d = e**(-1) mod lambda(n), lambda = lcm(p-1,q-1); correctness m**(e*d) = m mod n by CRT and Fermat (algorithms and number theory in M05)
RSA Parameter Conventions: modulus sizes 2048, 3072, 4096 bits; e = 65537 = 2**16+1 (Fermat prime F4) standard; CRT private form uses dp = d mod (p-1), dq = d mod (q-1), qinv = q**(-1) mod p, about 4 times faster than direct modexp
RSA Security Equivalence: strength estimates (NIST SP 800-57): 112-bit security ~ 2048-bit modulus, 128-bit ~ 3072, 192-bit ~ 7680, 256-bit ~ 15360 (general number field sieve cost)
Padding Schemes: OAEP (encryption) and PSS (signatures) from PKCS#1 v2.2 with a hash and mask generation function MGF1; textbook RSA is deterministic and malleable (multiplicative homomorphism E(m1)*E(m2) = E(m1*m2))
Diffie-Hellman Key Exchange: public group G = <g> of prime order q; A sends g**a, B sends g**b, shared key g**(a*b); security rests on CDH/DDH in G; for subgroup of Z_p* choose p = 2q+1 (safe prime) or p-1 divisible by a prime q of >= 224 bits
Standard Finite-Field DH Groups: RFC 3526 MODP groups 14 (2048-bit), 15 (3072), 16 (4096), generator 2, safe primes p = 2**N - 2**(N-64) - 1 + 2**64*(floor(2**(N-130)*pi) + c); RFC 7919 ffdhe2048, ffdhe3072, ffdhe4096, ffdhe6144, ffdhe8192 (safe primes from digits of e)
ElGamal Encryption: public y = g**x; ciphertext (c1,c2) = (g**k, m*y**k) with fresh k; decrypt m = c2/c1**x; ciphertext expansion factor 2; semantic security iff DDH holds in G; multiplicatively homomorphic
ElGamal Signature and DSA: DSA parameters (p,q,g) with q \| p-1; FIPS 186 sizes (L,N) = (2048,224), (2048,256), (3072,256) (1024/160 retired); signature (r,s) with r = (g**k mod p) mod q, s = k**(-1)*(H(m)+x*r) mod q
Schnorr Signature and Identification: commit R = g**k, challenge e = H(R\|\|m), response s = k + x*e mod q; verification g**s = R*y**e; Fiat-Shamir transform of a sigma protocol with special soundness and honest-verifier zero knowledge
Pedersen Commitment: C = g**m*h**r in prime-order group with log_g(h) unknown; perfectly hiding (r uniform), computationally binding (DL), additively homomorphic
Paillier Cryptosystem: n = p*q, E(m) = (1+n)**m*r**n mod n**2, additively homomorphic E(m1)*E(m2) = E(m1+m2), decryption via L(c**lambda mod n**2) with L(u) = (u-1)/n; semantic security under decisional composite residuosity
Rabin Cryptosystem: c = m**2 mod n, four square roots, decryption ambiguity resolved by redundancy; recovering m is as hard as factoring n
Goldwasser-Micali: encryption of a bit by a quadratic residue / pseudo-residue modulo n = p*q; semantically secure under quadratic residuosity, ciphertext expansion log2 n per bit
Generic Group Lower Bound: any generic algorithm solving discrete log in a group of prime order q needs Omega(sqrt(q)) operations (Shoup); Pollard rho achieves sqrt(pi*q/4) expected group operations
Baby-Step Giant-Step Cost: time and memory O(sqrt(q)) in a group of order q; Pohlig-Hellman reduces to the largest prime factor of the order, so prime-order (or near-prime-order) groups are required
Index Calculus Security: in Z_p* subexponential L_p[1/3, (64/9)**(1/3)] (number field sieve); in elliptic curve groups of large prime order no known subexponential attack, so the same security needs much shorter keys
Security Level and Key Size: bits of security = log2 of work factor; ECC key size 2*s bits for s-bit security (e.g. 256-bit curve ~ 128-bit security), RSA/DH ~ s**3-ish growth: 3072-bit for 128-bit security
Zero-Knowledge Definitions: completeness, soundness (special/knowledge), zero-knowledge (perfect, statistical, computational) via a simulator indistinguishable from real transcripts

Elliptic Curve Mathematics:

Weierstrass Form: y**2 = x**3 + a*x + b over F_p (p > 3), nonsingular iff 4*a**3 + 27*b**2 != 0 mod p; discriminant Delta = -16*(4*a**3+27*b**2); j-invariant j = 1728*4*a**3/(4*a**3+27*b**2)
Group Law Chord-Tangent: P+Q: lambda = (y2-y1)/(x2-x1) (P != Q), (3*x1**2+a)/(2*y1) (P = Q); x3 = lambda**2 - x1 - x2, y3 = lambda*(x1-x3) - y1; identity point at infinity; inverse of (x,y) is (x,-y)
Hasse Bound: \|#E(F_q) - (q+1)\| <= 2*sqrt(q); #E = q + 1 - t with trace of Frobenius t; every integer in the Hasse interval is attained by some curve for prime q (Deuring)
Zeta Function: Z(E/F_q, T) = (1 - t*T + q*T**2)/((1-T)*(1-q*T)); #E(F_(q**n)) = q**n + 1 - alpha**n - beta**n with alpha + beta = t, alpha*beta = q
Group Structure: E(F_q) is isomorphic to Z/n1 x Z/n2 with n1 \| n2 and n1 \| q-1; cyclic when n1 = 1; cofactor h = #E/r for subgroup of prime order r
Schoof Algorithm: counts points via the Frobenius action on l-torsion for small primes l; naive cost O~(log**8 q), SEA (Elkies and Atkin primes) about O~(log**4 q) with fast arithmetic; used to generate random curves of prime order
Supersingular Curves: p \| t (for p > 3: t = 0), #E = p+1; for p = 2 mod 3, y**2 = x**3 + b is supersingular; for p = 3 mod 4, y**2 = x**3 + a*x is supersingular (machine-checked #E = p+1 for y**2=x**3+1 at p = 5, 11, 17, 23, 29, 41)
Anomalous Curves: #E(F_p) = p gives a polynomial-time discrete log (Smart-Araki-Satoh-Semaev); exclude when generating curves
MOV Attack Condition: embedding degree k = ord_r(q) smallest with r \| q**k - 1; the Menezes-Okamoto-Vanstone and Frey-Ruck reductions map ECDLP to DLP in F_(q**k), harmless for k > 20 or so
Curve Orders for Small p: machine-generated tables of #E(F_p) for four fixed curves are in the numerical tables part
Montgomery Curve: B*y**2 = x**3 + A*x**2 + x, A != +-2, B != 0; x-only ladder step costs 5M + 4S + 1 multiplication by (A+2)/4; birationally equivalent to twisted Edwards
Twisted Edwards Curve: a*x**2 + y**2 = 1 + d*x**2*y**2, a != d, both nonzero; addition law is complete (no exceptional points) when a is a square and d is a non-square, about 9M per addition
Edwards Equivalence: Montgomery (A,B) <-> twisted Edwards a = (A+2)/B, d = (A-2)/B; birational map u = (1+y)/(1-y), v = u/x
Curve25519: Montgomery y**2 = x**3 + 486662*x**2 + x over p = 2**255 - 19, base point u = 9, order 8*l with l = 2**252 + 27742317777372353535851937790883648493 (prime, machine-checked), cofactor 8; (A-2)/4 = 121665; twist cofactor 4
Ed25519: twisted Edwards -x**2 + y**2 = 1 + d*x**2*y**2 with d = -121665/121666 over the same field, cofactor 8, subgroup order l, birationally equivalent to Curve25519; signatures EdDSA with SHA-512
Curve448 and Ed448: p = 2**448 - 2**224 - 1 (Goldilocks prime, machine-checked), Curve448 Montgomery A = 156326, cofactor 4, subgroup order l = 2**446 - 13818066809895115352007386748515426880336692474882178609894547503885 (prime, checked); Ed448 untwisted Edwards d = -39081
secp256k1: y**2 = x**3 + 7 over p = 2**256 - 2**32 - 977 (a = 0), cofactor 1, order n = FFFFFFFF FFFFFFFF FFFFFFFF FFFFFFFE BAAEDCE6 AF48A03B BFD25E8C D0364141 (prime, checked); has j = 0 with GLV endomorphism (x,y) -> (beta*x, y), lambda eigenvalue speedup about 1.3
NIST P-256: y**2 = x**3 - 3*x + b over p = 2**256 - 2**224 + 2**192 + 2**96 - 1, cofactor 1, order n = FFFFFFFF 00000000 FFFFFFFF FFFFFFFF BCE6FAAD A7179E84 F3B9CAC2 FC632551 (prime, checked); also secp256r1/prime256v1
NIST P-384 and P-521: P-384 p = 2**384 - 2**128 - 2**96 + 2**32 - 1, P-521 p = 2**521 - 1 (Mersenne prime M521), both y**2 = x**3 - 3*x + b, cofactor 1, a = -3 for fast Jacobian doubling (both p checked prime)
Brainpool Curves: RFC 5639 brainpoolP160r1 ... P512r1 (and twisted t1): verifiably pseudo-random a, b from SHA-1 with seeds from digits of pi, prime order, cofactor 1, a != -3, p = 3 mod 4
Koblitz and Binary Curves: NIST K-163/233/283/409/571 (y**2 + x*y = x**3 + a*x**2 + 1, a in {0,1}) with Frobenius tau-NAF speedup; cofactor 2 for K-163 and 4 for the others; random binary curves B-163 ... B-571
Cofactor Handling: clearing cofactor by multiplying scalars by h (clamping in X25519 sets the three low bits to zero and bit 254 to one); small-subgroup and invalid-curve checks required for Weierstrass ECDH
Isogeny Graph Facts: ordinary isogeny class of a curve has endomorphism ring order in an imaginary quadratic field; supersingular isogeny graphs over F_(p**2) are Ramanujan graphs with about p/12 vertices (CSIDH uses supersingular over F_p; SIDH/SIKE broken classically by Castryck-Decru 2022)
Pairing Definition: bilinear nondegenerate e: G1 x G2 -> GT (order r), e(aP,bQ) = e(P,Q)**(a*b); Weil and Tate pairings via Miller's algorithm in O(log r) steps; GT in F_(q**k)
Pairing-Friendly Curve BN: Barreto-Naehrig curves y**2 = x**3 + b with p(x) = 36*x**4+36*x**3+24*x**2+6*x+1, r(x) = 36*x**4+36*x**3+18*x**2+6*x+1, t = 6*x**2+1, embedding degree 12; BN254 uses x = 4965661367192848881 (p and r prime, k = 12, machine-checked)
Pairing-Friendly Curve BLS12: p = (x-1)**2*(x**4-x**2+1)/3 + x, r = x**4 - x**2 + 1, t = x + 1, embedding degree 12; BLS12-381 uses x = -0xd201000000010000 (p 381 bits, r 255 bits, prime, k = 12, machine-checked); two-power adicity 32 of r allows NTT
Pairing Security After exTNFS: after Kim-Barbulescu BN254 provides roughly 100-bit security and BLS12-381 about 120-bit security (estimates vary with cost model)
Hash to Curve: RFC 9380 maps field elements to curve points (Elligator 2, Simplified SWU, Shallue-van de Woestijne) with expand_message_xmd/xof; constant time and indifferentiable from a random oracle
Elligator: injective map from about half of field elements to curve points of Montgomery/Edwards curves making points look uniform; Elligator Squared works for any curve
Point Representation: affine, projective, Jacobian (X/Z**2, Y/Z**3), Chudnovsky, extended twisted Edwards (X,Y,Z,T) with T = XY/Z; compressed form stores x and one parity bit
Scalar Multiplication Costs: double-and-add average 1.5*log2(k) group operations; w-NAF window w average log2(k)/(w+1) additions; Montgomery ladder 1 double + 1 add per bit (constant time); fixed-base comb with tables; multi-scalar Straus/Pippenger O(n*log k/log n)
Weil Restriction and GHS: curves over extension fields F_(2**n) with composite n have weak ECDLP via GHS descent; pick prime degree extension

Lattice, Code and Isogeny Problems (parameters at standard level):

Shortest Vector Problem: SVP_gamma: find nonzero lattice vector of length <= gamma*lambda_1; NP-hard (randomised reductions) for gamma = O(1) (Ajtai, Micciancio); GapSVP in NP intersect coNP for gamma = sqrt(n)
Short Integer Solution: SIS_(n,m,q,beta): find nonzero z in Z**m with A*z = 0 mod q and ||z|| <= beta; a solution exists when m > n*log2(q) and beta >= sqrt(m)*q**(n/m) (pigeonhole); worst-case to average-case reduction from SIVP (Ajtai)
Learning With Errors: LWE_(n,q,chi): distinguish (A, A*s + e mod q) from uniform, s uniform in Z_q**n, error e from discrete Gaussian of width alpha*q; Regev reduction from GapSVP/SIVP with gamma = O~(n/alpha); search and decision equivalent for poly q
Ring and Module LWE: replace Z_q by R_q = Z_q[x]/(x**n + 1) (n a power of two, cyclotomic Phi_(2n)); Module-LWE with rank k interpolates, key and ciphertext size shrink by a factor n over plain LWE; hardness via ideal/module lattices
NTT Friendly Moduli: q = 1 mod 2*n for negacyclic NTT of length n; ML-KEM q = 3329 (3328 = 2**8*13, so only a 256th root of unity, incomplete NTT), ML-DSA q = 8380417 = 2**23 - 2**13 + 1, Falcon q = 12289 = 3*2**12 + 1, Dilithium (machine-checked primality and divisibility)
ML-KEM (FIPS 203): module-LWE KEM, n = 256, q = 3329, k = 2, 3, 4 for ML-KEM-512, 768, 1024; eta1 = 3, 2, 2; eta2 = 2; (du,dv) = (10,4), (10,4), (11,5); pk 800, 1184, 1568 bytes; ciphertext 768, 1088, 1568 bytes; shared secret 32 bytes (sizes machine-checked from 384*k+32 and 32*(du*k+dv))
ML-DSA (FIPS 204): module-LWE and SIS signature (Fiat-Shamir with aborts), n = 256, q = 8380417, d = 13, (k,l) = (4,4), (6,5), (8,7) for ML-DSA-44, 65, 87; pk = 32 + 320*k bytes: 1312, 1952, 2592; signatures 2420, 3309, 4627 bytes
SLH-DSA (FIPS 205): stateless hash-based signatures (SPHINCS+): hypertree of d layers of XMSS-style trees each of height h/d with WOTS+ and FORS; parameter sets 128s/f, 192s/f, 256s/f with SHA2 or SHAKE; 128s signature 7856 bytes, 128f 17088 bytes
Falcon (FN-DSA): NTRU lattice signature, GPV framework with fast Fourier sampling, n = 512 or 1024, q = 12289; signature about 666 and 1280 bytes, floating-point Gaussian sampler a known implementation hazard
NTRU Lattice: ring Z[x]/(x**n - 1) or cyclotomic; f, g small ternary polynomials, h = g/f mod q; private key is a short basis vector of the 2n-dim NTRU lattice; overstretched when q is much larger than n**2.5
Learning With Rounding and Binary LWE: LWR replaces Gaussian noise by deterministic rounding Z_q -> Z_p; used in Saber; binary-secret LWE reduces dimension by log factors
Code-Based Problems: Syndrome Decoding SD_(n,k,w): given H and s, find e with weight w and H*e = s; NP-complete (Berlekamp-McEliece-van Tilborg 1978); average-case hardness assumed for random linear codes in the relevant weight regime
McEliece Cryptosystem: public generator matrix G' = S*G*P of a binary Goppa code Gamma(L,g) with scrambler S and permutation P, ciphertext c = m*G' + e with wt(e) = t; Niederreiter dual uses parity check H' and syndrome; Classic McEliece parameters (m,n,t) = (12,3488,64), (13,6688,128), (13,8192,128), (13,6960,119), (13,4608,96)
Rank Metric Codes: Gabidulin codes [n,k,n-k+1] in rank metric analogue of RS; used in rank-syndrome-decoding (LRPC, ROLLO) systems; Gabidulin q-analogue of Singleton bound d_R <= n-k+1
Quasi-Cyclic Moderate Density Codes: BIKE and HQC replace Goppa by QC-MDPC and concatenated RS-RM/duplicated RM with quasi-cyclic structure, giving smaller keys at the cost of a decryption failure rate
Information Set Decoding Cost Model: Prange's algorithm cost about 1/P(random information set error-free) = C(n,w)/C(n-k,w) times Gaussian elimination; Stern/Dumer/MMT/BJMM reduce exponent by time-memory tradeoffs; used only for parameter selection
Isogeny Problems: given supersingular E and E', find an isogeny phi: E -> E' of smooth degree; endomorphism ring problem equivalent to isogeny finding (Kohel-Lauter-Petit-Tignol); SQIsign signs via quaternion ideals, CSIDH uses class group action of an imaginary quadratic order
Multivariate Systems: MQ problem: solve m quadratic equations in n variables over F_q, NP-complete; Rainbow and UOV signatures; Beullens broke Rainbow level I in 2022 (laptop in a weekend); UOV remains a NIST on-ramp candidate
Hash-Based One-Time Signatures: Lamport (2*256 secret values, sign by revealing 256), Winternitz WOTS+ with parameter w (chain length w-1), tradeoff signature size vs hash calls; Merkle tree gives many-time XMSS and LMS (stateful, SP 800-208)
NIST PQC Standards Timeline: FIPS 203, 204, 205 published August 2024 (ML-KEM, ML-DSA, SLH-DSA); Falcon (FN-DSA) in draft standardisation; HQC selected March 2025 as a second KEM

Hash Functions, Ciphers and Information-Theoretic Security:

Hash Function Properties: preimage resistance (2**n), second-preimage (2**n), collision resistance (2**(n/2) birthday) for an n-bit ideal hash
Birthday Bound: first collision after about sqrt(pi*N/2) = 1.2533*sqrt(N) samples on average; 50 percent probability at sqrt(2*ln 2*N) = 1.1774*sqrt(N); P(collision) ~ 1 - exp(-k*(k-1)/(2*N))
Merkle-Damgard Construction: compression function f(h, m_i) iterated with length padding (MD strengthening); collision-resistant f gives collision-resistant H; length extension weakness H(m\|\|pad\|\|m') computable from H(m)
SHA-2 Parameters: SHA-256: 512-bit blocks, 64 rounds, 256-bit state, 32-bit words; SHA-512: 1024-bit blocks, 80 rounds, 64-bit words; SHA-384, SHA-512/256 truncated variants resist length extension
Sponge Construction: state b = r + c bits, absorb r bits per permutation call, squeeze r bits; generic security min(2**(c/2), 2**(n/2)) for collisions, 2**(c/2) for others (indifferentiability bound)
Keccak and SHA-3: Keccak-f[1600] 24 rounds of theta, rho, pi, chi, iota on a 5 x 5 x 64 state; SHA3-256 r = 1088, c = 512; SHA3-512 r = 576, c = 1024; SHAKE128 r = 1344, c = 256; SHAKE256 r = 1088, c = 512 (machine-checked 1600 - 2*n)
HMAC: HMAC(K,m) = H((K' xor opad) \|\| H((K' xor ipad) \|\| m)), ipad = 0x36 repeated, opad = 0x5C repeated, block size B; a PRF if f is a PRF
Universal Hashing and MACs: Carter-Wegman: h_k from an epsilon-almost universal family, MAC tag = h_k(m) xor F_s(nonce); forgery probability <= epsilon; Poly1305 uses evaluation of a polynomial mod 2**130 - 5; GHASH evaluates a polynomial over GF(2**128) with x**128 + x**7 + x**2 + x + 1
Leftover Hash Lemma: extracting m bits with a 2-universal hash from a source of min-entropy k gives statistical distance from uniform (jointly with the seed) at most (1/2)*sqrt(2**(m-k))
Shannon Perfect Secrecy: ciphertext independent of plaintext iff P(C=c\|M=m) = P(C=c); requires \|K\| >= \|M\| and uniform key, achieved by the one-time pad c = m xor k
One-Time Pad Facts: key length equals message length, key used once; two-time use leaks m1 xor m2; Shannon proved optimality
Unicity Distance: n_0 = H(K)/D where D is language redundancy per symbol (English about 3.2 bits of 4.7 per letter): ciphertext length after which only one meaningful decryption remains, about 28 letters for simple substitution
Shamir Secret Sharing: secret s = f(0) of a random polynomial of degree t-1 over F_p, p > n prime, shares (i, f(i)); any t shares reconstruct by Lagrange interpolation, t-1 shares reveal nothing (perfect); share size equals secret size (machine-checked 2-of-3 over GF(257))
Blakley and Ramp Schemes: Blakley uses hyperplanes intersecting in a point; ramp schemes trade privacy threshold for shorter shares (share size = secret/(t-r)); verifiable secret sharing (Feldman, Pedersen) adds commitments
Secret Sharing Share Size Lower Bound: in any perfect scheme each share has at least as many bits as the secret (Karnin-Greene-Hellman); matched by threshold schemes over a field
Wiretap and Secret Key Capacity: secrecy capacity C_s = max (I(X;Y) - I(X;Z)); wiretap coding by nested/coset codes (Wyner); BSC main channel p_1, eavesdropper p_2 > p_1: C_s = H(p_2) - H(p_1)
Quantum Key Distribution Statements: BB84 error threshold 11 percent for secure key with one-way post-processing, secret key rate 1 - 2*H_2(Q) in the asymptotic limit
Block Cipher Structure: Feistel network L_(i+1) = R_i, R_(i+1) = L_i xor F(R_i, k_i) invertible for any F; Luby-Rackoff: 3 rounds give PRP, 4 rounds strong PRP; substitution-permutation networks need S-box nonlinearity and diffusion
DES Parameters: 64-bit block, 56-bit key, 16 Feistel rounds, eight 6-to-4 bit S-boxes, expansion 32 -> 48 bits; 2-key and 3-key triple DES effective security 80 and 112 bits
AES Mathematical Definition: state 4 x 4 bytes over GF(2**8) = F_2[x]/(x**8+x**4+x**3+x+1); S-box = affine map applied to the multiplicative inverse (0 -> 0); MixColumns multiplication by circulant (2,3,1,1) over GF(2**8) (an MDS matrix, branch number 5); rounds 10, 12, 14 for 128, 192, 256-bit keys
AES S-box Properties: differential uniformity 4, nonlinearity 112, algebraic degree 7, no fixed points or opposite fixed points; inversion on GF(2**8) is not APN because n = 8 is even
Linear and Differential Cryptanalysis Statistics: linear probability bias eps per round combined by piling-up lemma eps_total = 2**(n-1)*prod eps_i, needing about eps**(-2) known plaintexts; differential characteristic probability prod p_i needing about 1/p chosen pairs
Wide Trail Strategy: bound on active S-boxes: for SPN with MDS diffusion branch number B, any 4 rounds contain at least B**2 active S-boxes (AES: 25)
Stream Cipher Linear Complexity: an LFSR sequence of linear complexity L is determined by 2*L consecutive bits via Berlekamp-Massey in O(L**2) time, so keystream generators need linear complexity of order half the period
Siegenthaler Combiner Bound: m-th order correlation immune combining function of n inputs has algebraic degree d <= n - m; balanced: d <= n - m - 1 (for m >= 1)
Algebraic Immunity: AI(f) = minimum degree of a nonzero g with f*g = 0 or (f+1)*g = 0; AI <= ceil(n/2); Courtois-Meier algebraic attack needs about C(n,AI)**3 operations
LFSR m-Sequence Properties: maximal period 2**m - 1 with a primitive connection polynomial; balance (2**(m-1) ones), two-level autocorrelation -1 off peak (machine-checked for m = 4), run-length distribution 2**(-i) of runs of length i; primitive polynomial tables are in M06/M10
Gold Sequences: preferred pair of m-sequences with cross-correlation in {-1, -t(m), t(m)-2}, t(m) = 1 + 2**floor((m+2)/2), family size 2**m + 1; used in GPS C/A (m = 10, length 1023)
Kasami Sequences: small set of 2**(m/2) sequences (even m) with correlation values {-1, -(2**(m/2)+1), 2**(m/2)-1} meeting the Welch bound
Welch Bound: for M binary sequences of length N the maximum cross-correlation magnitude satisfies theta_max >= N*sqrt((M-1)/(N*M-1))
Nonlinear Feedback Shift Registers: de Bruijn sequences of order n have period 2**n, number of binary de Bruijn sequences 2**(2**(n-1)-n); Grain, Trivium combine NFSRs with Boolean output functions

Boolean Function Criteria:

Walsh Transform: W_f(a) = sum_(x in F_2**n) (-1)**(f(x) + a.x); Parseval: sum_a W_f(a)**2 = 2**(2*n); nonlinearity nl(f) = 2**(n-1) - (1/2)*max_a \|W_f(a)\|
Bent Functions: nl = 2**(n-1) - 2**(n/2-1) for even n, all \|W_f(a)\| = 2**(n/2), never balanced; n = 4 has 896 bent functions (machine-checked), n = 2: 8, n = 6: 5425430528
Maiorana-McFarland and Dillon: f(x,y) = x.pi(y) + g(y) with pi a permutation of F_2**(n/2) is bent; Dillon partial-spread functions; algebraic degree of bent functions <= n/2
Walsh Spectrum and Balancedness: f balanced iff W_f(0) = 0; correlation immune of order m iff W_f(a) = 0 for 1 <= wt(a) <= m; resilient = balanced and CI
APN and AB Functions: F: F_2**n -> F_2**n is APN if differential uniformity is 2; AB (almost bent, n odd) functions achieve maximum nonlinearity 2**(n-1) - 2**((n-1)/2) and are APN; known power families: Gold x**(2**i+1), Kasami x**(2**(2i)-2**i+1), inverse x**(2**n-2) (n odd), Welch, Niho
Differential Uniformity Of Inverse Function: delta = 2 for odd n and 4 for even n (machine-checked n = 3, 4, 5)
Algebraic Normal Form: unique f(x) = sum over u of a_u*x**u, Moebius transform in n*2**(n-1) XORs; algebraic degree = max wt(u) with a_u = 1; balanced implies degree <= n-1
Strict Avalanche Criterion: f(x) xor f(x xor e_i) balanced for each i; satisfied by bent functions; propagation criterion PC(l)
Boolean Function Count: 2**(2**n) functions of n variables; balanced ones C(2**n, 2**(n-1)); affine functions 2**(n+1); degree <= r functions 2**(sum_(i<=r) C(n,i)) (Reed-Muller code size)
Covering Radius of RM(1,m): rho = 2**(m-1) - 2**(m/2-1) for even m (bent functions), the max nonlinearity; for odd m known only bounds, m = 5: 12, m = 7: 56

==================== PART V: DECODING COMPLEXITY, STANDARDS AND REFERENCE FACTS ====================

Decoding Problem Complexity:

Maximum Likelihood Decoding Hardness: ML decoding of general linear codes is NP-hard (Berlekamp-McEliece-van Tilborg), also hard to approximate within any constant and hard for fixed-rate codes with preprocessing (Bruck-Naor)
Minimum Distance Computation Hardness: deciding d(C) <= w is NP-complete (Vardy 1997), and hard to approximate within any constant factor under randomised reductions (Dumer-Micciancio-Sudan)
Syndrome Decoding Exponent: generic decoding of random binary [n,k] codes with weight-w errors costs 2**(c*n) with c depending on rate and relative weight; Prange (information-set) is the baseline and Stern, Dumer, MMT and BJMM lower the exponent with time-memory tradeoffs (used for parameter selection only)
Brute Force Syndrome Table: standard array decoding stores 2**(n-k) coset leaders; feasible only when n-k <= about 32
Bounded Distance Decoding Cost: algebraic BDD for BCH/RS costs O(n*t) to O(n*log**2 n) (fast Euclid, FFT-based syndrome/Chien); decoding radius t = floor((d-1)/2)
Trellis Complexity (Wolf Bound): linear block code [n,k] has a trellis with at most q**min(k,n-k) states; Viterbi decoding of block codes costs O(n*q**min(k,n-k))
Golay Trellis: extended Golay [24,12,8] minimal trellis has 256 states at peak, enabling soft ML decoding in about 1000 operations per word
Decoding Error Probability Hard-Decision: for t-error-correcting binary [n,k] code over BSC(p): P_word <= sum_(i=t+1..n) C(n,i)*p**i*(1-p)**(n-i), dominated by the i = t+1 term for small p
Undetected Error Probability: for BSC P_ue(p) = sum_(i=d..n) A_i*p**i*(1-p)**(n-i) = 2**(-(n-k))*W_(C_perp)(1,1-2p) - (1-p)**n by MacWilliams
Soft Decision Gain: soft-decision ML decoding beats hard decision by about 2 dB asymptotically at high SNR for BPSK on AWGN and up to 3 dB at low rate
Normalised Cost Model: operation counts are per codeword in field operations; BP costs I*E message updates, SC polar costs N*log2 N/2 per frame, Viterbi 2**K per input bit, RS BM O(t**2) plus Chien O(n*t)

Standards Parameter Reference:

Error-Correcting Code Standards: Wi-Fi 802.11n/ac/ax LDPC (648, 1296, 1944; ax up to 1944 with rates 1/2, 2/3, 3/4, 5/6), LTE data turbo (rate 1/3, K 40 to 6144), LTE control tail-biting convolutional and Reed-Muller (32,O), 5G NR data LDPC and control polar, DVB-S2/S2X LDPC with BCH outer, DVB-T2 LDPC 16200/64800 with BCH, ATSC 3.0 LDPC, CCSDS 131.0 turbo (rates 1/2,1/3,1/4,1/6) and LDPC, QR Code RS over GF(256) with versions 1-40, DVD/CD RS product codes, flash/SSD BCH and LDPC
QR Code Error Correction Levels: L, M, Q, H recover about 7, 15, 25, 30 percent of codewords; RS over GF(256) with primitive polynomial x**8+x**4+x**3+x**2+1 (0x11D)
CD Audio CIRC: cross-interleaved RS: C2 = RS(28,24), C1 = RS(32,28) over GF(256), d = 5 each, corrects burst of about 4000 bits (2.5 mm)
Hamming and SECDED in Memory: ECC DRAM uses extended Hamming (72,64) with d = 4 (single-error-correct double-error-detect); (39,32) for 32-bit words; chipkill uses RS over symbol groups
Reed-Muller RM(1,5) Mariner: Mariner 9 used the first-order Reed-Muller [32,6,16] code with 7 error correction by soft Hadamard transform decoding, coding gain about 2.2 dB
Voyager Coding: Voyager 1 and 2 imaging data used the extended Golay [24,12,8] code; later missions used rate 1/2 K = 7 convolutional (171,133) concatenated with RS(255,223), the CCSDS standard
DNA and Storage Codes: constrained codes, GC-content and homopolymer constraints plus RS outer codes; capacity of constrained systems by the Perron eigenvalue of the adjacency matrix log2(lambda_max)
Run-Length Limited Codes: (d,k)-RLL capacity C(d,k) = log2(lambda), lambda largest root of x**(k+2) - x**(k+1) - x**(k-d+1) + 1 = 0 for k finite; (2,7) rate 1/2 and (1,7) rate 2/3 used in disk drives, EFM (2,10) in CD
Rank-Metric and Network Codes: random linear network coding achieves multicast capacity with field size q > number of receivers (Li-Yeung-Cai, Ho et al.)
Locally Recoverable Codes: LRC with locality r satisfies d <= n - k - ceil(k/r) + 2 (Gopalan-Huang-Simitci-Yekhanin), achieved by Tamo-Barg codes; Pyramid and Azure LRC used in cloud storage
Fountain and Erasure Codes: LT codes (robust soliton distribution) decode with overhead 1+eps in O(n*log(n)) average, Raptor codes (precode + LT) give O(1) per symbol (RFC 6330 RaptorQ over GF(256)); MDS Cauchy and Vandermonde RS erasure matrices for storage
Locally Decodable Codes Facts: q-query LDC length for q = 2: exp(Omega(k)) (Kerenidis-de Wolf), q = 3: sub-exponential (Efremenko, Yekhanin); Hadamard code is the 2-query LDC of length 2**k
Group Testing Codes: a matrix whose columns form a d-disjunct family detects up to d defectives; Kautz-Singleton construction from RS codes gives d-disjunct matrices with O(d**2*log n) tests
Compressed Sensing and Codes: sparse recovery over R and syndrome decoding over F_q are analogous problems; deterministic RIP-type measurement matrices derive from BCH and Reed-Muller codes (Calderbank-Howard-Jafarpour)
Entropy and Source Coding Bridges: Huffman codes average length within 1 bit of entropy; Kraft inequality sum 2**(-l_i) <= 1; arithmetic coding within 2 bits; Lempel-Ziv universal; these belong to information theory, listed only for the code-length facts
Kraft McMillan Inequality: uniquely decodable code with lengths l_i over alphabet q requires sum_i q**(-l_i) <= 1 and conversely a prefix code exists
Entropy Definitions: H(X) = -sum p*log2(p), I(X;Y) = H(X) - H(X\|Y), D(p\|\|q) = sum p*log2(p/q), min-entropy H_inf = -log2(max p), collision (Renyi-2) entropy H_2 = -log2(sum p**2); H_inf <= H_2 <= H

==================== PART VI: MACHINE-GENERATED PARAMETER TABLES ====================

Hamming Code Parameters Table:

| Item | Value |
|---|---|
| **Binary Hamming codes by redundancy r (n = 2**r - 1, k = n - r, d = 3, perfect)** | |
| Hamming r=2 | [3,1,3] binary, rate 0.3333, corrects 1 error, sphere-packing equality |
| Hamming r=3 | [7,4,3] binary, rate 0.5714, corrects 1 error, sphere-packing equality |
| Hamming r=4 | [15,11,3] binary, rate 0.7333, corrects 1 error, sphere-packing equality |
| Hamming r=5 | [31,26,3] binary, rate 0.8387, corrects 1 error, sphere-packing equality |
| Hamming r=6 | [63,57,3] binary, rate 0.9048, corrects 1 error, sphere-packing equality |
| Hamming r=7 | [127,120,3] binary, rate 0.9449, corrects 1 error, sphere-packing equality |
| Hamming r=8 | [255,247,3] binary, rate 0.9686, corrects 1 error, sphere-packing equality |
| Hamming r=9 | [511,502,3] binary, rate 0.9824, corrects 1 error, sphere-packing equality |
| Hamming r=10 | [1023,1013,3] binary, rate 0.9902, corrects 1 error, sphere-packing equality |
| Hamming r=11 | [2047,2036,3] binary, rate 0.9946, corrects 1 error, sphere-packing equality |
| Hamming r=12 | [4095,4083,3] binary, rate 0.9971, corrects 1 error, sphere-packing equality |
| **Extended Hamming codes (n = 2**r, k = 2**r - r - 1, d = 4)** | |
| Extended Hamming r=2 | [4,1,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=3 | [8,4,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=4 | [16,11,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=5 | [32,26,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=6 | [64,57,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=7 | [128,120,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=8 | [256,247,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=9 | [512,502,4] binary, SECDED, self-dual only at r=3 |
| Extended Hamming r=10 | [1024,1013,4] binary, SECDED, self-dual only at r=3 |

Reed-Muller Parameter Table:

| Item | Value |
|---|---|
| **RM(r,m) for m=1** | |
| RM(0,1) | [2,1,2] binary, dual RM(0,1) |
| RM(1,1) | [2,2,1] whole space |
| **RM(r,m) for m=2** | |
| RM(0,2) | [4,1,4] binary, dual RM(1,2) |
| RM(1,2) | [4,3,2] binary, dual RM(0,2) |
| RM(2,2) | [4,4,1] whole space |
| **RM(r,m) for m=3** | |
| RM(0,3) | [8,1,8] binary, dual RM(2,3) |
| RM(1,3) | [8,4,4] binary, dual RM(1,3) |
| RM(2,3) | [8,7,2] binary, dual RM(0,3) |
| RM(3,3) | [8,8,1] whole space |
| **RM(r,m) for m=4** | |
| RM(0,4) | [16,1,16] binary, dual RM(3,4) |
| RM(1,4) | [16,5,8] binary, dual RM(2,4) |
| RM(2,4) | [16,11,4] binary, dual RM(1,4) |
| RM(3,4) | [16,15,2] binary, dual RM(0,4) |
| RM(4,4) | [16,16,1] whole space |
| **RM(r,m) for m=5** | |
| RM(0,5) | [32,1,32] binary, dual RM(4,5) |
| RM(1,5) | [32,6,16] binary, dual RM(3,5) |
| RM(2,5) | [32,16,8] binary, dual RM(2,5) |
| RM(3,5) | [32,26,4] binary, dual RM(1,5) |
| RM(4,5) | [32,31,2] binary, dual RM(0,5) |
| RM(5,5) | [32,32,1] whole space |
| **RM(r,m) for m=6** | |
| RM(0,6) | [64,1,64] binary, dual RM(5,6) |
| RM(1,6) | [64,7,32] binary, dual RM(4,6) |
| RM(2,6) | [64,22,16] binary, dual RM(3,6) |
| RM(3,6) | [64,42,8] binary, dual RM(2,6) |
| RM(4,6) | [64,57,4] binary, dual RM(1,6) |
| RM(5,6) | [64,63,2] binary, dual RM(0,6) |
| RM(6,6) | [64,64,1] whole space |

Binary BCH Parameter Tables (narrow-sense, primitive length):

| Item | Value |
|---|---|
| **Primitive binary BCH n=15 (designed distance, k, redundancy)** | |
| BCH n=15 delta=3 | [15,11,>=3], redundancy 4 |
| BCH n=15 delta=5 | [15,7,>=5], redundancy 8 |
| BCH n=15 delta=7 | [15,5,>=7], redundancy 10 |
| BCH n=15 delta=9 | [15,1,>=9], redundancy 14 |
| **Primitive binary BCH n=31 (designed distance, k, redundancy)** | |
| BCH n=31 delta=3 | [31,26,>=3], redundancy 5 |
| BCH n=31 delta=5 | [31,21,>=5], redundancy 10 |
| BCH n=31 delta=7 | [31,16,>=7], redundancy 15 |
| BCH n=31 delta=9 | [31,11,>=9], redundancy 20 |
| BCH n=31 delta=13 | [31,6,>=13], redundancy 25 |
| BCH n=31 delta=17 | [31,1,>=17], redundancy 30 |
| **Primitive binary BCH n=63 (designed distance, k, redundancy)** | |
| BCH n=63 delta=3 | [63,57,>=3], redundancy 6 |
| BCH n=63 delta=5 | [63,51,>=5], redundancy 12 |
| BCH n=63 delta=7 | [63,45,>=7], redundancy 18 |
| BCH n=63 delta=9 | [63,39,>=9], redundancy 24 |
| BCH n=63 delta=11 | [63,36,>=11], redundancy 27 |
| BCH n=63 delta=13 | [63,30,>=13], redundancy 33 |
| BCH n=63 delta=15 | [63,24,>=15], redundancy 39 |
| BCH n=63 delta=17 | [63,18,>=17], redundancy 45 |
| BCH n=63 delta=23 | [63,16,>=23], redundancy 47 |
| BCH n=63 delta=25 | [63,10,>=25], redundancy 53 |
| BCH n=63 delta=29 | [63,7,>=29], redundancy 56 |
| BCH n=63 delta=33 | [63,1,>=33], redundancy 62 |
| **Primitive binary BCH n=127 (designed distance, k, redundancy)** | |
| BCH n=127 delta=3 | [127,120,>=3], redundancy 7 |
| BCH n=127 delta=5 | [127,113,>=5], redundancy 14 |
| BCH n=127 delta=7 | [127,106,>=7], redundancy 21 |
| BCH n=127 delta=9 | [127,99,>=9], redundancy 28 |
| BCH n=127 delta=11 | [127,92,>=11], redundancy 35 |
| BCH n=127 delta=13 | [127,85,>=13], redundancy 42 |
| BCH n=127 delta=15 | [127,78,>=15], redundancy 49 |
| BCH n=127 delta=17 | [127,71,>=17], redundancy 56 |
| BCH n=127 delta=21 | [127,64,>=21], redundancy 63 |
| BCH n=127 delta=23 | [127,57,>=23], redundancy 70 |
| BCH n=127 delta=25 | [127,50,>=25], redundancy 77 |
| BCH n=127 delta=29 | [127,43,>=29], redundancy 84 |
| BCH n=127 delta=31 | [127,36,>=31], redundancy 91 |
| BCH n=127 delta=33 | [127,29,>=33], redundancy 98 |
| BCH n=127 delta=45 | [127,22,>=45], redundancy 105 |
| BCH n=127 delta=49 | [127,15,>=49], redundancy 112 |
| BCH n=127 delta=57 | [127,8,>=57], redundancy 119 |
| BCH n=127 delta=65 | [127,1,>=65], redundancy 126 |
| **Primitive binary BCH n=255 (designed distance, k, redundancy)** | |
| BCH n=255 delta=3 | [255,247,>=3], redundancy 8 |
| BCH n=255 delta=5 | [255,239,>=5], redundancy 16 |
| BCH n=255 delta=7 | [255,231,>=7], redundancy 24 |
| BCH n=255 delta=9 | [255,223,>=9], redundancy 32 |
| BCH n=255 delta=11 | [255,215,>=11], redundancy 40 |
| BCH n=255 delta=13 | [255,207,>=13], redundancy 48 |
| BCH n=255 delta=15 | [255,199,>=15], redundancy 56 |
| BCH n=255 delta=17 | [255,191,>=17], redundancy 64 |
| BCH n=255 delta=19 | [255,187,>=19], redundancy 68 |
| BCH n=255 delta=21 | [255,179,>=21], redundancy 76 |
| BCH n=255 delta=23 | [255,171,>=23], redundancy 84 |
| BCH n=255 delta=25 | [255,163,>=25], redundancy 92 |
| BCH n=255 delta=27 | [255,155,>=27], redundancy 100 |
| BCH n=255 delta=29 | [255,147,>=29], redundancy 108 |
| BCH n=255 delta=31 | [255,139,>=31], redundancy 116 |
| BCH n=255 delta=33 | [255,131,>=33], redundancy 124 |
| BCH n=255 delta=39 | [255,123,>=39], redundancy 132 |
| BCH n=255 delta=41 | [255,115,>=41], redundancy 140 |
| BCH n=255 delta=45 | [255,107,>=45], redundancy 148 |
| BCH n=255 delta=47 | [255,99,>=47], redundancy 156 |
| BCH n=255 delta=49 | [255,91,>=49], redundancy 164 |
| BCH n=255 delta=53 | [255,87,>=53], redundancy 168 |
| BCH n=255 delta=55 | [255,79,>=55], redundancy 176 |
| BCH n=255 delta=57 | [255,71,>=57], redundancy 184 |
| BCH n=255 delta=61 | [255,63,>=61], redundancy 192 |
| BCH n=255 delta=63 | [255,55,>=63], redundancy 200 |
| BCH n=255 delta=65 | [255,47,>=65], redundancy 208 |
| BCH n=255 delta=87 | [255,45,>=87], redundancy 210 |
| BCH n=255 delta=89 | [255,37,>=89], redundancy 218 |
| BCH n=255 delta=93 | [255,29,>=93], redundancy 226 |
| BCH n=255 delta=97 | [255,21,>=97], redundancy 234 |
| BCH n=255 delta=113 | [255,13,>=113], redundancy 242 |
| BCH n=255 delta=121 | [255,9,>=121], redundancy 246 |
| BCH n=255 delta=129 | [255,1,>=129], redundancy 254 |

Reed-Solomon Parameter Table:

| Item | Value |
|---|---|
| **RS codes over GF(q), n = q - 1, MDS d = n - k + 1** | |
| RS q=4 | n=3; t=1 -> [3,1,3]; t=2 -> [3,-1,5]; t=8 -> [3,-13,17] when n>=17; symbols of 2 bits |
| RS q=8 | n=7; t=1 -> [7,5,3]; t=2 -> [7,3,5]; t=8 -> [7,-9,17] when n>=17; symbols of 3 bits |
| RS q=16 | n=15; t=1 -> [15,13,3]; t=2 -> [15,11,5]; t=8 -> [15,-1,17] when n>=17; symbols of 4 bits |
| RS q=32 | n=31; t=1 -> [31,29,3]; t=2 -> [31,27,5]; t=8 -> [31,15,17] when n>=17; symbols of 5 bits |
| RS q=64 | n=63; t=1 -> [63,61,3]; t=2 -> [63,59,5]; t=8 -> [63,47,17] when n>=17; symbols of 6 bits |
| RS q=128 | n=127; t=1 -> [127,125,3]; t=2 -> [127,123,5]; t=8 -> [127,111,17] when n>=17; symbols of 7 bits |
| RS q=256 | n=255; t=1 -> [255,253,3]; t=2 -> [255,251,5]; t=8 -> [255,239,17] when n>=17; symbols of 8 bits |

Cyclic Code Counts:

| Item | Value |
|---|---|
| **Binary cyclic codes of odd length n: number = 2**(number of cyclotomic cosets of 2 mod n)** | |
| n=1 | 1 cosets (sizes 1), 2 binary cyclic codes |
| n=3 | 2 cosets (sizes 1,2), 4 binary cyclic codes |
| n=5 | 2 cosets (sizes 1,4), 4 binary cyclic codes |
| n=7 | 3 cosets (sizes 1,3), 8 binary cyclic codes |
| n=9 | 3 cosets (sizes 1,2,6), 8 binary cyclic codes |
| n=11 | 2 cosets (sizes 1,10), 4 binary cyclic codes |
| n=13 | 2 cosets (sizes 1,12), 4 binary cyclic codes |
| n=15 | 5 cosets (sizes 1,2,4), 32 binary cyclic codes |
| n=17 | 3 cosets (sizes 1,8), 8 binary cyclic codes |
| n=19 | 2 cosets (sizes 1,18), 4 binary cyclic codes |
| n=21 | 6 cosets (sizes 1,2,3,6), 64 binary cyclic codes |
| n=23 | 3 cosets (sizes 1,11), 8 binary cyclic codes |
| n=25 | 3 cosets (sizes 1,4,20), 8 binary cyclic codes |
| n=27 | 4 cosets (sizes 1,2,6,18), 16 binary cyclic codes |
| n=29 | 2 cosets (sizes 1,28), 4 binary cyclic codes |
| n=31 | 7 cosets (sizes 1,5), 128 binary cyclic codes |
| n=33 | 5 cosets (sizes 1,2,10), 32 binary cyclic codes |
| n=35 | 6 cosets (sizes 1,3,4,12), 64 binary cyclic codes |
| n=37 | 2 cosets (sizes 1,36), 4 binary cyclic codes |
| n=39 | 5 cosets (sizes 1,2,12), 32 binary cyclic codes |
| n=41 | 3 cosets (sizes 1,20), 8 binary cyclic codes |
| n=43 | 4 cosets (sizes 1,14), 16 binary cyclic codes |
| n=45 | 8 cosets (sizes 1,2,4,6,12), 256 binary cyclic codes |
| n=47 | 3 cosets (sizes 1,23), 8 binary cyclic codes |
| n=49 | 5 cosets (sizes 1,3,21), 32 binary cyclic codes |
| n=51 | 8 cosets (sizes 1,2,8), 256 binary cyclic codes |
| n=53 | 2 cosets (sizes 1,52), 4 binary cyclic codes |
| n=55 | 5 cosets (sizes 1,4,10,20), 32 binary cyclic codes |
| n=57 | 5 cosets (sizes 1,2,18), 32 binary cyclic codes |
| n=59 | 2 cosets (sizes 1,58), 4 binary cyclic codes |
| n=61 | 2 cosets (sizes 1,60), 4 binary cyclic codes |
| n=63 | 13 cosets (sizes 1,2,3,6), 8192 binary cyclic codes |

Sphere Packing and Gilbert-Varshamov Bound Table:

| Item | Value |
|---|---|
| **Binary codes d=3: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| n=4, d=3 | Hamming bound 3, GV lower bound 2 |
| n=5, d=3 | Hamming bound 5, GV lower bound 2 |
| n=6, d=3 | Hamming bound 9, GV lower bound 3 |
| n=7, d=3 | Hamming bound 16, GV lower bound 5 |
| n=8, d=3 | Hamming bound 28, GV lower bound 7 |
| n=9, d=3 | Hamming bound 51, GV lower bound 12 |
| n=10, d=3 | Hamming bound 93, GV lower bound 19 |
| n=11, d=3 | Hamming bound 170, GV lower bound 31 |
| n=12, d=3 | Hamming bound 315, GV lower bound 52 |
| n=13, d=3 | Hamming bound 585, GV lower bound 90 |
| n=14, d=3 | Hamming bound 1092, GV lower bound 155 |
| n=15, d=3 | Hamming bound 2048, GV lower bound 271 |
| n=16, d=3 | Hamming bound 3855, GV lower bound 479 |
| n=17, d=3 | Hamming bound 7281, GV lower bound 852 |
| n=18, d=3 | Hamming bound 13797, GV lower bound 1525 |
| n=19, d=3 | Hamming bound 26214, GV lower bound 2745 |
| n=20, d=3 | Hamming bound 49932, GV lower bound 4970 |
| n=21, d=3 | Hamming bound 95325, GV lower bound 9040 |
| n=22, d=3 | Hamming bound 182361, GV lower bound 16514 |
| n=23, d=3 | Hamming bound 349525, GV lower bound 30284 |
| n=24, d=3 | Hamming bound 671088, GV lower bound 55739 |
| **Binary codes d=5: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| n=6, d=5 | Hamming bound 2, GV lower bound 2 |
| n=7, d=5 | Hamming bound 4, GV lower bound 2 |
| n=8, d=5 | Hamming bound 6, GV lower bound 2 |
| n=9, d=5 | Hamming bound 11, GV lower bound 2 |
| n=10, d=5 | Hamming bound 18, GV lower bound 3 |
| n=11, d=5 | Hamming bound 30, GV lower bound 4 |
| n=12, d=5 | Hamming bound 51, GV lower bound 6 |
| n=13, d=5 | Hamming bound 89, GV lower bound 8 |
| n=14, d=5 | Hamming bound 154, GV lower bound 12 |
| n=15, d=5 | Hamming bound 270, GV lower bound 17 |
| n=16, d=5 | Hamming bound 478, GV lower bound 27 |
| n=17, d=5 | Hamming bound 851, GV lower bound 41 |
| n=18, d=5 | Hamming bound 1524, GV lower bound 65 |
| n=19, d=5 | Hamming bound 2744, GV lower bound 105 |
| n=20, d=5 | Hamming bound 4969, GV lower bound 170 |
| n=21, d=5 | Hamming bound 9039, GV lower bound 278 |
| n=22, d=5 | Hamming bound 16513, GV lower bound 461 |
| n=23, d=5 | Hamming bound 30283, GV lower bound 770 |
| n=24, d=5 | Hamming bound 55738, GV lower bound 1296 |
| **Binary codes d=7: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| n=8, d=7 | Hamming bound 2, GV lower bound 2 |
| n=9, d=7 | Hamming bound 3, GV lower bound 2 |
| n=10, d=7 | Hamming bound 5, GV lower bound 2 |
| n=11, d=7 | Hamming bound 8, GV lower bound 2 |
| n=12, d=7 | Hamming bound 13, GV lower bound 2 |
| n=13, d=7 | Hamming bound 21, GV lower bound 2 |
| n=14, d=7 | Hamming bound 34, GV lower bound 3 |
| n=15, d=7 | Hamming bound 56, GV lower bound 4 |
| n=16, d=7 | Hamming bound 94, GV lower bound 5 |
| n=17, d=7 | Hamming bound 157, GV lower bound 7 |
| n=18, d=7 | Hamming bound 265, GV lower bound 9 |
| n=19, d=7 | Hamming bound 451, GV lower bound 12 |
| n=20, d=7 | Hamming bound 776, GV lower bound 18 |
| n=21, d=7 | Hamming bound 1342, GV lower bound 26 |
| n=22, d=7 | Hamming bound 2337, GV lower bound 39 |
| n=23, d=7 | Hamming bound 4096, GV lower bound 58 |
| n=24, d=7 | Hamming bound 7216, GV lower bound 89 |

Primitive LFSR m-Sequence Table:

| Item | Value |
|---|---|
| **Period 2**m - 1 and run/correlation statistics (primitive polynomial of degree m; tables of polynomials in M06 and M10)** | |
| m=2 | period 3 (Mersenne prime), ones 2 zeros 1, number of primitive polys 1 |
| m=3 | period 7 (Mersenne prime), ones 4 zeros 3, number of primitive polys 2 |
| m=4 | period 15 (composite), ones 8 zeros 7, number of primitive polys 2 |
| m=5 | period 31 (Mersenne prime), ones 16 zeros 15, number of primitive polys 6 |
| m=6 | period 63 (composite), ones 32 zeros 31, number of primitive polys 6 |
| m=7 | period 127 (Mersenne prime), ones 64 zeros 63, number of primitive polys 18 |
| m=8 | period 255 (composite), ones 128 zeros 127, number of primitive polys 16 |
| m=9 | period 511 (composite), ones 256 zeros 255, number of primitive polys 48 |
| m=10 | period 1023 (composite), ones 512 zeros 511, number of primitive polys 60 |
| m=11 | period 2047 (composite), ones 1024 zeros 1023, number of primitive polys 176 |
| m=12 | period 4095 (composite), ones 2048 zeros 2047, number of primitive polys 144 |
| m=13 | period 8191 (Mersenne prime), ones 4096 zeros 4095, number of primitive polys 630 |
| m=14 | period 16383 (composite), ones 8192 zeros 8191, number of primitive polys 756 |
| m=15 | period 32767 (composite), ones 16384 zeros 16383, number of primitive polys 1800 |
| m=16 | period 65535 (composite), ones 32768 zeros 32767, number of primitive polys 2048 |
| m=17 | period 131071 (Mersenne prime), ones 65536 zeros 65535, number of primitive polys 7710 |
| m=18 | period 262143 (composite), ones 131072 zeros 131071, number of primitive polys 7776 |
| m=19 | period 524287 (Mersenne prime), ones 262144 zeros 262143, number of primitive polys 27594 |
| m=20 | period 1048575 (composite), ones 524288 zeros 524287, number of primitive polys 24000 |
| m=21 | period 2097151 (composite), ones 1048576 zeros 1048575, number of primitive polys 84672 |
| m=22 | period 4194303 (composite), ones 2097152 zeros 2097151, number of primitive polys 120032 |
| m=23 | period 8388607 (composite), ones 4194304 zeros 4194303, number of primitive polys 356960 |
| m=24 | period 16777215 (composite), ones 8388608 zeros 8388607, number of primitive polys 276480 |

Toy Elliptic Curve Orders:

| Item | Value |
|---|---|
| **Curve y**2 = x**3 + 1*x + 1 over GF(p)** | |
| p=5 | #E = 9, trace t = -3, Hasse \|t\| <= 4, supersingular for p>3 iff t=0 |
| p=7 | #E = 5, trace t = 3, Hasse \|t\| <= 5, supersingular for p>3 iff t=0 |
| p=11 | #E = 14, trace t = -2, Hasse \|t\| <= 6, supersingular for p>3 iff t=0 |
| p=13 | #E = 18, trace t = -4, Hasse \|t\| <= 7, supersingular for p>3 iff t=0 |
| p=17 | #E = 18, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=19 | #E = 21, trace t = -1, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=23 | #E = 28, trace t = -4, Hasse \|t\| <= 9, supersingular for p>3 iff t=0 |
| p=29 | #E = 36, trace t = -6, Hasse \|t\| <= 10, supersingular for p>3 iff t=0 |
| p=37 | #E = 48, trace t = -10, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=41 | #E = 35, trace t = 7, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=43 | #E = 34, trace t = 10, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=47 | #E = 60, trace t = -12, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=53 | #E = 58, trace t = -4, Hasse \|t\| <= 14, supersingular for p>3 iff t=0 |
| p=59 | #E = 63, trace t = -3, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=61 | #E = 50, trace t = 12, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=67 | #E = 56, trace t = 12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=71 | #E = 59, trace t = 13, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=73 | #E = 72, trace t = 2, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=79 | #E = 86, trace t = -6, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=83 | #E = 90, trace t = -6, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=89 | #E = 100, trace t = -10, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=97 | #E = 97, trace t = 1, Hasse \|t\| <= 19, supersingular for p>3 iff t=0 |
| p=101 | #E = 105, trace t = -3, Hasse \|t\| <= 20, supersingular for p>3 iff t=0 |
| **Curve y**2 = x**3 + 2*x + 3 over GF(p)** | |
| p=7 | #E = 6, trace t = 2, Hasse \|t\| <= 5, supersingular for p>3 iff t=0 |
| p=13 | #E = 18, trace t = -4, Hasse \|t\| <= 7, supersingular for p>3 iff t=0 |
| p=17 | #E = 22, trace t = -4, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=19 | #E = 20, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=23 | #E = 24, trace t = 0, Hasse \|t\| <= 9, supersingular for p>3 iff t=0 |
| p=29 | #E = 36, trace t = -6, Hasse \|t\| <= 10, supersingular for p>3 iff t=0 |
| p=31 | #E = 32, trace t = 0, Hasse \|t\| <= 11, supersingular for p>3 iff t=0 |
| p=37 | #E = 40, trace t = -2, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=41 | #E = 36, trace t = 6, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=43 | #E = 46, trace t = -2, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=47 | #E = 48, trace t = 0, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=53 | #E = 64, trace t = -10, Hasse \|t\| <= 14, supersingular for p>3 iff t=0 |
| p=59 | #E = 72, trace t = -12, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=61 | #E = 68, trace t = -6, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=67 | #E = 56, trace t = 12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=71 | #E = 88, trace t = -16, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=73 | #E = 70, trace t = 4, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=79 | #E = 76, trace t = 4, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=83 | #E = 86, trace t = -2, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=89 | #E = 84, trace t = 6, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=97 | #E = 100, trace t = -2, Hasse \|t\| <= 19, supersingular for p>3 iff t=0 |
| p=101 | #E = 96, trace t = 6, Hasse \|t\| <= 20, supersingular for p>3 iff t=0 |
| **Curve y**2 = x**3 + 1*x + 6 over GF(p)** | |
| p=5 | #E = 9, trace t = -3, Hasse \|t\| <= 4, supersingular for p>3 iff t=0 |
| p=7 | #E = 11, trace t = -3, Hasse \|t\| <= 5, supersingular for p>3 iff t=0 |
| p=11 | #E = 13, trace t = -1, Hasse \|t\| <= 6, supersingular for p>3 iff t=0 |
| p=13 | #E = 13, trace t = 1, Hasse \|t\| <= 7, supersingular for p>3 iff t=0 |
| p=17 | #E = 20, trace t = -2, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=19 | #E = 18, trace t = 2, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=23 | #E = 21, trace t = 3, Hasse \|t\| <= 9, supersingular for p>3 iff t=0 |
| p=29 | #E = 38, trace t = -8, Hasse \|t\| <= 10, supersingular for p>3 iff t=0 |
| p=31 | #E = 32, trace t = 0, Hasse \|t\| <= 11, supersingular for p>3 iff t=0 |
| p=37 | #E = 40, trace t = -2, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=41 | #E = 45, trace t = -3, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=43 | #E = 36, trace t = 8, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=47 | #E = 52, trace t = -4, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=53 | #E = 64, trace t = -10, Hasse \|t\| <= 14, supersingular for p>3 iff t=0 |
| p=59 | #E = 51, trace t = 9, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=67 | #E = 55, trace t = 13, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=71 | #E = 84, trace t = -12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=73 | #E = 69, trace t = 5, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=79 | #E = 97, trace t = -17, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=83 | #E = 72, trace t = 12, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=89 | #E = 98, trace t = -8, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=97 | #E = 116, trace t = -18, Hasse \|t\| <= 19, supersingular for p>3 iff t=0 |
| p=101 | #E = 112, trace t = -10, Hasse \|t\| <= 20, supersingular for p>3 iff t=0 |
| **Curve y**2 = x**3 + 0*x + 7 over GF(p)** | |
| p=5 | #E = 6, trace t = 0, Hasse \|t\| <= 4, supersingular for p>3 iff t=0 |
| p=11 | #E = 12, trace t = 0, Hasse \|t\| <= 6, supersingular for p>3 iff t=0 |
| p=13 | #E = 7, trace t = 7, Hasse \|t\| <= 7, supersingular for p>3 iff t=0 |
| p=17 | #E = 18, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=19 | #E = 12, trace t = 8, Hasse \|t\| <= 8, supersingular for p>3 iff t=0 |
| p=23 | #E = 24, trace t = 0, Hasse \|t\| <= 9, supersingular for p>3 iff t=0 |
| p=29 | #E = 30, trace t = 0, Hasse \|t\| <= 10, supersingular for p>3 iff t=0 |
| p=31 | #E = 21, trace t = 11, Hasse \|t\| <= 11, supersingular for p>3 iff t=0 |
| p=37 | #E = 39, trace t = -1, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=41 | #E = 42, trace t = 0, Hasse \|t\| <= 12, supersingular for p>3 iff t=0 |
| p=43 | #E = 31, trace t = 13, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=47 | #E = 48, trace t = 0, Hasse \|t\| <= 13, supersingular for p>3 iff t=0 |
| p=53 | #E = 54, trace t = 0, Hasse \|t\| <= 14, supersingular for p>3 iff t=0 |
| p=59 | #E = 60, trace t = 0, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=61 | #E = 61, trace t = 1, Hasse \|t\| <= 15, supersingular for p>3 iff t=0 |
| p=67 | #E = 79, trace t = -11, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=71 | #E = 72, trace t = 0, Hasse \|t\| <= 16, supersingular for p>3 iff t=0 |
| p=73 | #E = 64, trace t = 10, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=79 | #E = 67, trace t = 13, Hasse \|t\| <= 17, supersingular for p>3 iff t=0 |
| p=83 | #E = 84, trace t = 0, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=89 | #E = 90, trace t = 0, Hasse \|t\| <= 18, supersingular for p>3 iff t=0 |
| p=97 | #E = 79, trace t = 19, Hasse \|t\| <= 19, supersingular for p>3 iff t=0 |
| p=101 | #E = 102, trace t = 0, Hasse \|t\| <= 20, supersingular for p>3 iff t=0 |

Binary Entropy and BSC Capacity Table:

| Item | Value |
|---|---|
| **H2(p) = -p*log2(p) - (1-p)*log2(1-p); C_BSC = 1 - H2(p); C_BEC = 1 - eps** | |
| p=0.01 | H2 = 0.08079, C_BSC = 0.91921, GV rate 1-H2(delta) at delta=p -> 0.91921 |
| p=0.02 | H2 = 0.14144, C_BSC = 0.85856, GV rate 1-H2(delta) at delta=p -> 0.85856 |
| p=0.05 | H2 = 0.28640, C_BSC = 0.71360, GV rate 1-H2(delta) at delta=p -> 0.71360 |
| p=0.1 | H2 = 0.46900, C_BSC = 0.53100, GV rate 1-H2(delta) at delta=p -> 0.53100 |
| p=0.11 | H2 = 0.49992, C_BSC = 0.50008, GV rate 1-H2(delta) at delta=p -> 0.50008 |
| p=0.15 | H2 = 0.60984, C_BSC = 0.39016, GV rate 1-H2(delta) at delta=p -> 0.39016 |
| p=0.2 | H2 = 0.72193, C_BSC = 0.27807, GV rate 1-H2(delta) at delta=p -> 0.27807 |
| p=0.25 | H2 = 0.81128, C_BSC = 0.18872, GV rate 1-H2(delta) at delta=p -> 0.18872 |
| p=0.3 | H2 = 0.88129, C_BSC = 0.11871, GV rate 1-H2(delta) at delta=p -> 0.11871 |
| p=0.4 | H2 = 0.97095, C_BSC = 0.02905, GV rate 1-H2(delta) at delta=p -> 0.02905 |
| p=0.5 | H2 = 1.00000, C_BSC = 0.00000, GV rate 1-H2(delta) at delta=p -> 0.00000 |

Boolean Function Cryptographic Counts:

| Item | Value |
|---|---|
| **Nonlinearity and bent functions by number of variables n** | |
| n=1 | nonlinearity upper bound (covering radius) 0 (floor bound; exact max may be smaller); truth table length 2; number of Boolean functions 2**2 |
| n=2 | nonlinearity upper bound (covering radius) 1 (attained by bent functions); truth table length 4; number of Boolean functions 2**4 |
| n=3 | nonlinearity upper bound (covering radius) 2 (floor bound; exact max may be smaller); truth table length 8; number of Boolean functions 2**8 |
| n=4 | nonlinearity upper bound (covering radius) 6 (attained by bent functions); truth table length 16; number of Boolean functions 2**16 |
| n=5 | nonlinearity upper bound (covering radius) 13 (floor bound; exact max may be smaller); truth table length 32; number of Boolean functions 2**32 |
| n=6 | nonlinearity upper bound (covering radius) 28 (attained by bent functions); truth table length 64; number of Boolean functions 2**64 |
| n=7 | nonlinearity upper bound (covering radius) 58 (floor bound; exact max may be smaller); truth table length 128; number of Boolean functions 2**128 |
| n=8 | nonlinearity upper bound (covering radius) 120 (attained by bent functions); truth table length 256; number of Boolean functions 2**256 |
| n=9 | nonlinearity upper bound (covering radius) 244 (floor bound; exact max may be smaller); truth table length 512; number of Boolean functions 2**512 |
| n=10 | nonlinearity upper bound (covering radius) 496 (attained by bent functions); truth table length 1024; number of Boolean functions 2**1024 |
| n=11 | nonlinearity upper bound (covering radius) 1001 (floor bound; exact max may be smaller); truth table length 2048; number of Boolean functions 2**2048 |
| n=12 | nonlinearity upper bound (covering radius) 2016 (attained by bent functions); truth table length 4096; number of Boolean functions 2**4096 |
| n=13 | nonlinearity upper bound (covering radius) 4050 (floor bound; exact max may be smaller); truth table length 8192; number of Boolean functions 2**8192 |
| n=14 | nonlinearity upper bound (covering radius) 8128 (attained by bent functions); truth table length 16384; number of Boolean functions 2**16384 |
| n=15 | nonlinearity upper bound (covering radius) 16293 (floor bound; exact max may be smaller); truth table length 32768; number of Boolean functions 2**32768 |
| n=16 | nonlinearity upper bound (covering radius) 32640 (attained by bent functions); truth table length 65536; number of Boolean functions 2**65536 |
| **Number of bent functions (known exact counts)** | |
| n=2 | 8 bent functions out of 2**(2**2) |
| n=4 | 896 bent functions out of 2**(2**4) |
| n=6 | 5425430528 bent functions out of 2**(2**6) |
| **Differential uniformity of inversion x -> x**(2**n-2) on GF(2**n)** | |
| n=3 | delta = 2 (APN, odd n) |
| n=4 | delta = 4 (even n) |
| n=5 | delta = 2 (APN, odd n) |
| n=6 | delta = 4 (even n) |
| n=7 | delta = 2 (APN, odd n) |
| n=8 | delta = 4 (even n) |

Lattice Constants Table:

| Item | Value |
|---|---|
| **Hermite constant gamma_n and kissing number (densest lattice, known exactly)** | |
| n=1 | gamma_n = 1, kissing number of densest lattice 2 |
| n=2 | gamma_n = 2/sqrt(3), kissing number of densest lattice 6 |
| n=3 | gamma_n = 2**(1/3), kissing number of densest lattice 12 |
| n=4 | gamma_n = sqrt(2), kissing number of densest lattice 24 |
| n=5 | gamma_n = 8**(1/5), kissing number of densest lattice 40 |
| n=6 | gamma_n = (64/3)**(1/6), kissing number of densest lattice 72 |
| n=7 | gamma_n = 64**(1/7), kissing number of densest lattice 126 |
| n=8 | gamma_n = 2, kissing number of densest lattice 240 |
| n=24 | gamma_n = 4, kissing number of densest lattice 196560 |

Weight Enumerator Table:

| Item | Value |
|---|---|
| **Weight distributions (machine-computed, MacWilliams-verified)** | |
| Simplex [7,3,4] | A_0=1, A_4=7 |
| Hamming [7,4,3] | A_0=1, A_3=7, A_4=7, A_7=1 |
| Simplex [15,4,8] | A_0=1, A_8=15 |
| Hamming [15,11,3] | A_0=1, A_3=35, A_4=105, A_5=168, A_6=280, A_7=435, A_8=435, A_9=280, A_10=168, A_11=105, A_12=35, A_15=1 |
| Simplex [31,5,16] | A_0=1, A_16=31 |
| Hamming [31,26,3] | A_0=1, A_3=155, A_4=1085, A_5=5208, A_6=22568, A_7=82615, A_8=247845, A_9=628680, A_10=1383096, A_11=2648919, A_12=4414865, A_13=6440560, A_14=8280720, A_15=9398115, A_16=9398115, A_17=8280720, A_18=6440560, A_19=4414865, A_20=2648919, A_21=1383096, A_22=628680, A_23=247845, A_24=82615, A_25=22568, A_26=5208, A_27=1085, A_28=155, A_31=1 |
| RM(1,4) [16,5,8] | A_0=1, A_8=30, A_16=1 |
| RM(1,5) [32,6,16] | A_0=1, A_16=62, A_32=1 |
| RM(2,5) [32,16,8] | A_0=1, A_8=620, A_12=13888, A_16=36518, A_20=13888, A_24=620, A_32=1 |
| RM(2,4) [16,11,4] | A_0=1, A_4=140, A_6=448, A_8=870, A_10=448, A_12=140, A_16=1 |
| Golay [23,12,7] | A_0=1, A_7=253, A_8=506, A_11=1288, A_12=1288, A_15=506, A_16=253, A_23=1 |
| Extended Golay [24,12,8] | A_0=1, A_8=759, A_12=2576, A_16=759, A_24=1 |

Convolutional Free Distance Verification:

| Item | Value |
|---|---|
| **Rate 1/2 binary convolutional codes: computed free distance (shortest nonzero-weight detour in state graph)** | |
| K=3 generators (7,5) octal | d_free = 5, 4 states, rate 1/2 |
| K=4 generators (17,15) octal | d_free = 6, 8 states, rate 1/2 |
| K=5 generators (35,23) octal | d_free = 7, 16 states, rate 1/2 |
| K=6 generators (75,53) octal | d_free = 8, 32 states, rate 1/2 |
| K=7 generators (171,133) octal | d_free = 10, 64 states, rate 1/2 |
| K=8 generators (371,247) octal | d_free = 10, 128 states, rate 1/2 |
| K=9 generators (753,561) octal | d_free = 12, 256 states, rate 1/2 |

Griesmer Bound and Self-Dual Count Tables:

| Item | Value |
|---|---|
| **Binary Griesmer minimum length n >= sum_(i=0..k-1) ceil(d/2**i)** | |
| k=2 | d=4: n >= 6; d=8: n >= 12; d=16: n >= 24; d=32: n >= 48 |
| k=3 | d=4: n >= 7; d=8: n >= 14; d=16: n >= 28; d=32: n >= 56 |
| k=4 | d=4: n >= 8; d=8: n >= 15; d=16: n >= 30; d=32: n >= 60 |
| k=5 | d=4: n >= 9; d=8: n >= 16; d=16: n >= 31; d=32: n >= 62 |
| k=6 | d=4: n >= 10; d=8: n >= 17; d=16: n >= 32; d=32: n >= 63 |
| k=7 | d=4: n >= 11; d=8: n >= 18; d=16: n >= 33; d=32: n >= 64 |
| k=8 | d=4: n >= 12; d=8: n >= 19; d=16: n >= 34; d=32: n >= 65 |
| **Number of binary self-dual codes of even length n: prod_(i=1..n/2-1)(2**i+1) (labelled, not up to equivalence)** | |
| n=2 | 1 |
| n=4 | 3 |
| n=6 | 15 |
| n=8 | 135 |
| n=10 | 2295 |
| n=12 | 75735 |
| n=14 | 4922775 |
| n=16 | 635037975 |
| n=18 | 163204759575 |
| n=20 | 83724041661975 |
| n=22 | 85817142703524375 |
| n=24 | 175839325399521444375 |

Hash Output Size Security Table:

| Item | Value |
|---|---|
| **Generic security of an n-bit hash: collision 2**(n/2), preimage 2**n** | |
| n=64 | collision work about 2**32, birthday 50 percent at 5.057e+09 inputs, preimage 2**64 |
| n=96 | collision work about 2**48, birthday 50 percent at 3.314e+14 inputs, preimage 2**96 |
| n=128 | collision work about 2**64, birthday 50 percent at 2.172e+19 inputs, preimage 2**128 |
| n=160 | collision work about 2**80, birthday 50 percent at 1.423e+24 inputs, preimage 2**160 |
| n=192 | collision work about 2**96, birthday 50 percent at 9.328e+28 inputs, preimage 2**192 |
| n=224 | collision work about 2**112, birthday 50 percent at 6.113e+33 inputs, preimage 2**224 |
| n=256 | collision work about 2**128, birthday 50 percent at 4.006e+38 inputs, preimage 2**256 |
| n=384 | collision work about 2**192, birthday 50 percent at 7.391e+57 inputs, preimage 2**384 |
| n=512 | collision work about 2**256, birthday 50 percent at 1.363e+77 inputs, preimage 2**512 |

Number Theoretic Transform Roots For PQC Moduli:

| Item | Value |
|---|---|
| **Primitive roots of unity used by NTT-based schemes** | |
| ML-KEM q = 3329 | zeta = 17 is a primitive 256th root of unity (17**128 = -1 mod 3329), incomplete NTT with 128 degree-2 factors |
| ML-DSA q = 8380417 | zeta = 1753 is a primitive 512th root of unity (1753**256 = -1 mod q), full negacyclic NTT of length 256 |
| Falcon q = 12289 | 11 is a primitive root mod 12289 (order 12288 = 3*2**12); 11**6 has order 2048 (its 1024th power is -1), supporting negacyclic NTT of length up to 1024 |

==================== FALLBACK AND APPROXIMATION METHODS: CODING THEORY AND CRYPTOGRAPHY MATH ====================

Diagnosis and Method Selection:

Fallback Decision Table Decoding: algebraic code (BCH, RS, Goppa) with t small: bounded-distance decoder; algebraic code with soft information or t beyond (d-1)/2: Guruswami-Sudan or Koetter-Vardy list/soft decoding; sparse-graph code (LDPC, turbo): iterative message passing; polar: SC then CRC-aided SCL; short block (n <= 256) near-ML needed: OSD or trellis; convolutional K <= 9: Viterbi, K > 12: sequential or list
Fallback Decision Table Parameters: if exact A(n,d) unknown use Delsarte LP upper bound (or Schrijver SDP) with the GV or best-known code as the lower bound; if the weight enumerator of a code is too large to enumerate use the ensemble average or sampled low-weight estimate
Fallback Decision Table Lattices: dimension <= 60: LLL then BKZ with pruned enumeration gives exact or near-exact SVP; 60 to 150: sieving or progressive BKZ with beta up to about 80 to 100; above that only estimates through the geometric series assumption and core-SVP exponent
Diagnosis Of Code Structure: check cyclicity (g(x) divides x**n - 1), quasi-cyclicity (shift by l positions), self-duality, automorphism group via Leon/nauty-style canonical forms (weight enumerator invariants), before choosing a specialised decoder
Diagnosis Of Channel Mismatch: if the channel is not memoryless (burst), interleave to length >= burst*depth or switch to burst codes (Fire, RS); if fading, use bit-interleaved coded modulation with soft demapping
Complexity Versus Gap Triage: unique decoding t = (d-1)/2 costs O(n*t); list decoding radius n - sqrt(n*(k-1)) at cost polynomial O(n**2*m**4) naive; ML costs 2**min(k,n-k) naive; accept a 0.1 to 1 dB loss for 10**2 to 10**4 times cost reduction

List and Algebraic Decoding Extensions:

Sudan List Decoding Radius: RS[n,k] decoded up to n - sqrt(2*(k-1)*n) errors with bivariate interpolation of (1,k-1)-degree <= sqrt(2*n*(k-1)), list size <= sqrt(2*n/(k-1)); useful only for rates R < 1/3
Guruswami-Sudan Radius Constants: radius tau = n - sqrt(n*(k-1)) - 1 as multiplicity m grows; for rate 1/2 the radius is 1 - sqrt(R) = 29.3 percent versus 25 percent unique, rate 1/4 gives 50 percent versus 37.5 percent; improvement over BM vanishes as R -> 1
Koetter-Vardy Soft-Decision RS: reliability matrix converted into multiplicity matrix M by a greedy cost-proportional allocation with total cost sum m_ij*(m_ij+1)/2 = C; performance about 1 dB over hard-decision BM for RS(255,239), cost grows as C**3 factorisation and interpolation
Chase Decoding: test patterns on the t least reliable positions (Chase-2 uses t = floor(d/2), 2**t trials of a bounded-distance decoder), pick the closest candidate; achieves near ML for short codes at cost 2**t decoder runs; Chase-Pyndiah for turbo product codes
Generalised Minimum Distance Decoding: Forney GMD erases the 0, 2, ..., d-1 least reliable symbols and runs an error-and-erasure decoder ceil(d/2) times, finding any codeword whose generalised distance to the received word is below d
Ordered Statistics Decoding: sort positions by reliability, take the k most reliable independent positions as information set (Gaussian elimination O(n*k**2)), re-encode from test error patterns of weight <= i on that set; candidates sum_(j<=i) C(k,j); order i = ceil(d_min/4 - 1) is asymptotically ML (Fossorier-Lin), practical order 2 or 3 for k <= 128
Ordered Statistics Decoding Variants: soft-decision stopping rules via the Hamming-distance criterion, probabilistic necessary conditions on the discrepancy (Fossorier), box-and-match algorithm lowering cost, segmented OSD; failure mode: dependent columns near the information-set boundary
List Viterbi and Reduced-State Decoding: list Viterbi returns the L best paths in O(L*2**K) time; M-algorithm and T-algorithm keep a fixed number of survivors with complexity O(M*2**k) and loss that vanishes as M exceeds 2**(K-1)
Sphere Decoding Cost: expected complexity of the Schnorr-Euchner sphere decoder is polynomial (about cubic) in dimension at high SNR and exponential at low SNR; initial radius via Babai point; failure mode: empty sphere (enlarge radius)
Algebraic Decoding Of Goppa Codes: Patterson algorithm for binary Goppa codes corrects t errors with 2*t+1 distance in O(n*t) after root finding; failure mode: g(x) not square-free (use separable Goppa codes)
Bivariate Interpolation Fast Methods: Koetter interpolation, Lee-O'Sullivan Groebner-basis method, and Alekhnovich and Nielsen quasi-linear lattice-basis reduction; root finding of the interpolated polynomial by Roth-Ruckenstein

Belief Propagation and Message-Passing Approximations:

Normalised Min-Sum: L_c = alpha*prod sign(L_v)*min\|L_v\| with scaling alpha in (0.7, 0.9), typical 0.75 for (3,6) and 0.8 for irregular; recovers about 0.3 to 0.4 dB of the 0.5 dB loss of plain min-sum; derived by matching E[L_c] of sum-product on a Gaussian mixture
Offset Min-Sum: L_c = prod sign * max(min\|L_v\| - beta, 0), beta about 0.15 for L normalised to unit-variance LLR; hardware friendly (a subtraction), within 0.1 dB of BP for 5G LDPC at rate 1/2
Layered Schedule: process check rows in layers updating posterior LLRs immediately; halves iterations needed (about 2 times faster convergence) with identical per-iteration cost; memory O(E) check-to-variable messages
Self-Corrected And Adaptive Min-Sum: erase variable-to-check messages that flip sign between iterations (self-correction), approximates BP-quality error floor at lower quantisation (4 bits); failure mode: erasure propagation at low SNR
Message Quantisation: 4 to 6 bit messages with 2 bit fractional part lose under 0.1 dB on 5G LDPC; saturation of channel LLR at +-31 or +-7.5 sigma; clipping instead of wrap-around prevents sign errors
Gallager-B And Bit Flipping: hard-decision decoders: Gallager-B sends the majority value when at least b of the other dv-1 check messages agree, bit flipping flips variables with more unsatisfied than satisfied checks; O(E) per iteration; BSC thresholds of (3,6) Gallager A and B are of order 0.04 to 0.05
Linear Programming Decoding: LP relaxation over the fundamental polytope of H (Feldman-Wainwright-Karger); has the ML-certificate property (integer solution = ML codeword); fractional pseudo-codewords cause failures with pseudo-weight w_p = (sum x_i)**2/sum x_i**2 on AWGN
ADMM LP Decoding: alternating direction method of multipliers with projection onto the parity polytope in O(dc*log dc); each iteration O(E*log dc); converges at rate O(1/T) in objective; compares to BP at error floor
Damped Belief Propagation: replace message m by (1-gamma)*m_new + gamma*m_old with gamma about 0.2 to 0.5 to break oscillations on loopy graphs; extra memory O(E); failure mode: slow convergence near threshold
Neural Belief Propagation: unroll T iterations with trainable edge weights (Nachmani) giving 0.3 to 0.7 dB gain on short BCH codes with 5 to 20 iterations; parameter count T*E; failure mode: weights overfit to SNR, train on a mixture of SNR points
Post-Processing Of BP: after BP failure run OSD of order 1 or 2 on BP posterior LLR (BP-OSD) or perform trapping-set backtracking; recovers the ML gap on short LDPC; also used for quantum LDPC decoding
Density Evolution Approximations: Gaussian approximation tracks only the mean m (variance 2*m by consistency): m_v = m_ch + (dv-1)*m_c and m_c = phi**-1(1 - (1 - phi(m_v))**(dc-1)) with phi(x) = 1 - E[tanh(u/2)], u ~ N(x,2x); thresholds within about 0.02 dB of exact density evolution for regular codes
EXIT Chart Approximation: replace densities by mutual information I_A and I_E with J-function J(sigma) = 1 - integral exp(-(y-sigma**2/2)**2/(2*sigma**2))*log2(1+e**-y)/(sqrt(2*pi)*sigma) dy, closed-form approx J(sigma) ~ (1 - 2**(-0.3073*sigma**(2*0.8935)))**1.1064 (ten Brink)
Finite Length LDPC Error Floor Estimation: importance sampling in noise space (Richardson, Cole-Wesel), biased noise toward trapping sets gives floors down to 1e-12 with 1e4 to 1e6 samples; instanton search by iterative gradient on noise (Stepanov-Chertkov)
Bit Error Rate Monte Carlo Rule: to estimate BER with relative standard error 10 percent need about 100 observed bit errors (N = 100/BER samples); for a frame error 1e-9 use importance sampling or splitting
Union Bound Tightening: replace the union bound by the tangential sphere bound (Poltyrev) or Gallager 1963 bound for rates above the cutoff rate where the union bound diverges; Shulman-Feder bound for ensemble spectrum shape

Polar And Turbo Decoding Approximations:

Polar SC Min-Sum Accuracy: f(a,b) = sign(a)*sign(b)*min(\|a\|,\|b\|) loses about 0.1 dB against exact tanh-form; with g(a,b,u) = (-1)**u*a + b exact; operations integer-friendly, 5 to 6 bit LLRs suffice
Polar SC List Cost Law: time O(L*N*log N), memory O(L*N) with lazy copy trees, path metric PM_l = sum_i log(1 + exp(-(1-2*u_i)*LLR_i)) approximated by threshold on sign; list size L = 8 gives under 0.2 dB from ML at N = 1024, rate 1/2
CRC Aided List Decoding: CRC length c adds c bits of overhead but lets the list pick the correct path; c = 11 to 24 in NR; undetected list-error probability about L*2**(-c)
Fast Simplified SC: rate-0, rate-1, repetition and SPC node shortcuts (Sarkis) cut SC latency by 6 to 10 times without loss; hardware latency scales with number of distinct subtree types
SC Flip And SC Stack: SC flip retries up to T times flipping the least reliable decision (SC-flip, T about 10), average complexity near SC at high SNR; SC stack uses a priority queue on path metrics, complexity near SC and performance of SCL for L large
Polar BP Decoding: belief propagation on the factor graph of G_N with N*log2(N)/2 compute nodes and I iterations (about 20 to 100); lower latency than SC but 0.3 to 1 dB worse than SCL
Polar Construction By Gaussian Approximation: track mean of LLR m_(2i) = phi**-1(1 - (1-phi(m_i))**2), m_(2i+1) = 2*m_i; ranks synthetic channels in O(N); mismatch with true Z ordering is about 0.1 dB
Partial Order Polar Construction: synthetic channel i is better than j if binary expansion of i dominates that of j (bitwise); a universal partial order reduces the reliability sort to comparing O(N) pairs; polarization weight w(i) = sum_k b_k*2**(k/4) is a universal approximation
Turbo Max-Log-MAP Scaling: scale extrinsic LLR by 0.7 to 0.75 per half iteration to remove the max-log-MAP over-optimism, recovering about 0.3 dB of the 0.5 dB loss; stopping when sign of extrinsic LLR changes in fewer than 1 percent of bits
Sliding Window BCJR: windows of length W = 5 to 6 times K with warm-up (dummy backward recursion), memory O(W*2**(K-1)) instead of O(N*2**(K-1)); loss under 0.1 dB at W = 6*K
Turbo Early Stopping: CRC check on hard decisions, or hard-decision-aided (HDA) criterion; average iterations drop from 8 to about 3 at BER 1e-5 with no loss; failure mode: false CRC pass at rate 2**-c

Lattice Reduction Heuristics:

Geometric Series Assumption: after BKZ-beta reduction the Gram-Schmidt norms satisfy \|\|b_i*\|\| ~ \|\|b_1\|\|*alpha**(i-1) with alpha = delta_0**(-2*n/(n-1)) roughly; accurate for q-ary lattices up to a tail, simulators (Chen-Nguyen, BKZ simulator) refine it; failure mode: the last ~ beta indices deviate (HKZ shape)
BKZ Cost Model: SVP calls in dimension beta per tour with a number of tours of order (n**2/beta**2)*log n; extreme-pruned enumeration core cost 2**(c*beta*log2(beta)) with c about 1/(2*e) = 0.184 asymptotically, sieving core-SVP 2**(0.292*beta) classical and 2**(0.265*beta) quantum
Root Hermite Factor Law: BKZ-beta reaches delta_0 ~ ((pi*beta)**(1/beta)*beta/(2*pi*e))**(1/(2*(beta-1))) (asymptotic heuristic, beta > 50); beta = 100 gives about 1.0093, beta = 200 about 1.0063 (machine-evaluated)
LLL Practical Behaviour: Hermite factor about 1.0219**n in practice (versus 1.1547**n worst case), runtime far below O(n**4*log B) on random bases; floating-point LLL (L2, Nguyen-Stehle) O(n**5*(n+log B)*log B) bit operations with guaranteed termination
Deep Insertion And Progressive BKZ: deep-insertion LLL (Schnorr-Euchner) and progressive BKZ (increase beta over tours) give 2 to 100 times faster approach to target quality than fixed-beta BKZ; failure mode: stagnation when beta below the secure hardness floor
Sieving Heuristics: Gauss sieve, NV sieve, BDGL with locality sensitive filtering: time and memory 2**(0.292*n+o(n)) and 2**(0.2075*n+o(n)); G6K practical sieve solves SVP dimension about 150 and SVP challenge records dimension 180
Enumeration With Pruning: extreme pruning with radius bounds R_i = sqrt(i/n)-type linear or optimised functions reduces cost by 2**(n/4) at success probability p, rerandomise basis 1/p times; pruning gain trades with success probability
uSVP Success Condition: primal attack on LWE (n,q,sigma, m samples) embedded lattice dimension d = n+m+1 succeeds when sqrt(beta/d)*\|\|e\|\| <= delta_0**(2*beta-d-1)*det**(1/d) with det = q**m (Alkim-Ducas-Poeppelmann-Schwabe form)
LWE Estimator Strategy: security level of a parameter set is estimated as the minimum over primal, dual, hybrid and BDD attacks of the core-SVP bit cost 0.292*beta (classical); NIST categories correspond to AES-128/192/256 key search (levels 1,3,5) and SHA collision (2,4)
Dual Lattice Attack Distinguisher: a short dual vector w gives distinguishing advantage about exp(-2*pi**2*tau**2) with tau = sigma*\|\|w\|\|/q and needs about 1/advantage**2 samples; improved by FFT over part of the secret (Guo-Johansson, MATZOV 2022)
Voronoi Cell And CVP Preprocessing: after preprocessing with exponential time and memory CVP can be solved in 2**(O(n)) polynomial per query, only theoretical for n > 100
LLL Output Diagnostics: check orthogonality defect prod \|\|b_i\|\|/det, Gram-Schmidt profile log \|\|b_i*\|\| versus i (slope = -2*log delta_0 nearly linear), size-reduction (\|mu_ij\| <= 1/2), Lovasz condition delta*\|\|b_(i-1)*\|\|**2 <= \|\|b_i*\|\|**2 + mu**2*\|\|b_(i-1)*\|\|**2

Statistical Tests Of Generators And Sequences:

NIST SP 800-22 Battery: 15 tests (frequency, block frequency, runs, longest run of ones, binary matrix rank, DFT spectral, non-overlapping and overlapping template, Maurer universal, linear complexity, serial, approximate entropy, cumulative sums, random excursions, random excursions variant); significance level alpha = 0.01, a sample of m sequences passes if the proportion lies within p +- 3*sqrt(p*(1-p)/m) with p = 1 - alpha, and the P-values are uniform by a chi-square test with 10 bins
Frequency Test Statistics: monobit S_n/sqrt(n) with S_n = sum (2*b_i - 1), P-value erfc(\|S_n\|/sqrt(2*n)); needs n >= 100 bits; failure of balanced-but-correlated sources is invisible
Runs Test: number of runs V_n has expectation about 2*n*pi*(1-pi) with pi the ones fraction; requires a prior frequency pass \|pi - 1/2\| < 2/sqrt(n); P-value erfc(\|V_n - 2*n*pi*(1-pi)\|/(2*sqrt(2*n)*pi*(1-pi)))
Binary Matrix Rank Test: 32 x 32 binary matrices have rank 32 with probability 0.2888, rank 31 with 0.5776, rank <= 30 with 0.1336 (machine-checked from the rank-distribution formula); chi-square with 2 degrees of freedom; fails linear-feedback generators of small state (for example Mersenne Twister variants, GFSR)
Spectral DFT Test: peaks of the DFT of the +-1 sequence exceeding T = sqrt(ln(1/0.05)*n) should number 0.95*n/2 +- sqrt(n*0.95*0.05/4); detects periodic features; threshold T = 39.16 for n = 512 (machine-checked)
Linear Complexity Test: Berlekamp-Massey on blocks of length M (500 to 5000) with expected linear complexity M/2 + (9 + (-1)**(M+1))/36 - (M/3 + 2/9)/2**M; LFSR and Mersenne Twister fail while passing most other tests
Maurer Universal Test: average log2 of distances between repeated L-bit blocks, expected value tabulated (L = 6: 5.2177052, L = 7: 6.1962507), relates to entropy and compressibility
Serial And Approximate Entropy Tests: psi**2_m statistic over overlapping m-bit patterns with chi-square on 2**m - 1 and 2**(m-1) degrees; choose m < floor(log2(n)) - 2
TestU01 Batteries: SmallCrush (10 tests, 15 statistics), Crush (96 tests, 144 statistics), BigCrush (106 tests, 160 statistics); P-values outside [1e-10, 1 - 1e-10] are clear failures and below 1e-4 suspicious; xoshiro256**, PCG64 and ChaCha20 pass BigCrush, Mersenne Twister fails linear-complexity and matrix-rank tests
Dieharder And PractRand: dieharder 100+ tests (including the Diehard birthday spacings, parking lot, 3D spheres, craps) with weak at 0.005 and fail at 1e-6; PractRand doubles the sample size and reports at exponentially growing sizes up to terabytes, detecting weak generators by small-state structure
Entropy Estimation NIST SP 800-90B: min-entropy per sample estimators (most common value, collision, Markov, compression, t-tuple, longest repeated substring, LZ78Y, multi-MCW, lag, multi-MMC, LZ78Y predictors) take the minimum; IID track vs non-IID track; health tests repetition-count cutoff 1 + ceil(20/H) and adaptive proportion
Birthday Spacings And Collision Tests: expected collisions n**2/(2*k) for n points in k cells; spacings of sorted points have exponential law; detects linear generators with lattice structure (LCG) and lagged Fibonacci
Spectral Test For LCG: successive tuples of an LCG lie on at most (m*d!)**(1/d) hyperplanes in dimension d; the spectral test measures the distance between hyperplanes nu_d, computed by lattice reduction; good multipliers have nu_d near theoretical bound for d = 2..8 (Knuth); RANDU fails (15 planes in 3D)
Multiple Testing Correction: with T tests at level alpha the family-wise error is 1 - (1-alpha)**T; use Bonferroni alpha/T or Holm, or a second-level uniformity test on P-values (KS or chi-square), and rerun suspicious P-values on fresh data rather than adjusting
Test Power Limits: no finite battery proves randomness; a cryptographic PRG that fails no efficient test is by definition secure; statistical tests detect only deviations of a magnitude detectable at the sample size n (effect eps needs n about 1/eps**2)
Min-Entropy Lower Bound From Samples: for a source with N samples and most common value frequency p_hat, upper confidence bound p_u = p_hat + 2.576*sqrt(p_hat*(1-p_hat)/(N-1)), H_min >= -log2(p_u)

Certification, Error Control And Parameter Validation:

Code Parameter Certification: min distance of a linear code verified by enumerating codewords of weight < d via the Brouwer-Zimmermann algorithm in O(sum_(w<d) C(n,w)) information-set sweeps, or by proving a lower bound with BCH, HT, Roos or the Griesmer bound; upper bounds by exhibiting a low weight word
Weight Enumerator Certification: verify that computed enumerator satisfies the MacWilliams identity with an independently computed dual enumerator, A_0 = 1, sum A_i = q**k, integrality and nonnegativity of B_j (used in the machine checks of this catalog)
Bound Table Cross Check: compare Hamming, Plotkin, Johnson, Elias, Delsarte LP, and Schrijver SDP bounds against Brouwer and Grassl tables; tables of best known codes carry upper and lower bounds that may differ by up to a few units
Elliptic Curve Parameter Validation: check p prime, curve nonsingular, #E = h*r with r prime and cofactor small, embedding degree k large (r does not divide q**i - 1 for i <= 20), not anomalous (#E != p), twist order also near-prime, generator order r, rigidity (verifiable randomness or clear derivation); SafeCurves criteria
Point Validation: check y**2 = x**3 + a*x + b, 0 < x,y < p, and r*P = infinity (or cofactor clearing) before scalar multiplication; failure mode: invalid-curve and small-subgroup attacks
Constant-Time And Side-Channel Cost Law: constant-time ladder makes cost independent of the secret: 2 log2(k) (double and add) operations; randomised projective coordinates and scalar blinding add under 5 percent
Primality And Safe Prime Certificates: prime moduli of cryptographic size are certified with Miller-Rabin rounds for probable primality and ECPP/Pocklington for proofs (algorithms in M05); safe prime test requires both p and (p-1)/2 prime
Parameter Security Margin Rule: select parameters with security estimate at least the claimed level plus margin of 10 to 20 bits against future algorithmic improvements, since lattice and code estimates drop by about 2 to 8 bits per paper cycle
Randomness Source Health Checks: continuous tests (repetition count, adaptive proportion) and startup test on a noise source; DRBGs (CTR_DRBG, HMAC_DRBG, Hash_DRBG per SP 800-90A) reseed after at most 2**48 requests; entropy input at least the security strength
Error Control For Simulation Studies: report Wilson or Clopper-Pearson interval for observed frame error counts (zero errors in N frames gives 95 percent upper bound 3/N), fix SNR grid, seed, and decoder parameters; compare codes at equal complexity
Pointer To Sibling Catalogs: finite-field arithmetic and field tables in discrete algebraic structures (M10), number-theoretic algorithms behind RSA, DH and ECC point counting in discrete number theory (M05), LFSR polynomial tables in Boolean algebra (M06) and M10, graph-based decoding structure (Tanner graphs, expanders) in graph theory, trellis automata in automata catalogs, weight enumerator combinatorics in combinatorics

Fallback Numerical Tables:

| Item | Value |
|---|---|
| **Decoding radius as fraction of n: unique (1-R)/2 versus Guruswami-Sudan 1 - sqrt(R) for Reed-Solomon rate R** | |
| R=0.05 | unique 0.4750, list (GS) 0.7764, Sudan 1-sqrt(2R) 0.6838 |
| R=0.10 | unique 0.4500, list (GS) 0.6838, Sudan 1-sqrt(2R) 0.5528 |
| R=0.20 | unique 0.4000, list (GS) 0.5528, Sudan 1-sqrt(2R) 0.3675 |
| R=0.30 | unique 0.3500, list (GS) 0.4523, Sudan 1-sqrt(2R) 0.2254 |
| R=0.40 | unique 0.3000, list (GS) 0.3675, Sudan 1-sqrt(2R) 0.1056 |
| R=0.50 | unique 0.2500, list (GS) 0.2929, Sudan 1-sqrt(2R) below unique |
| R=0.60 | unique 0.2000, list (GS) 0.2254, Sudan 1-sqrt(2R) below unique |
| R=0.70 | unique 0.1500, list (GS) 0.1633, Sudan 1-sqrt(2R) below unique |
| R=0.80 | unique 0.1000, list (GS) 0.1056, Sudan 1-sqrt(2R) below unique |
| R=0.90 | unique 0.0500, list (GS) 0.0513, Sudan 1-sqrt(2R) below unique |
| R=0.95 | unique 0.0250, list (GS) 0.0253, Sudan 1-sqrt(2R) below unique |
| **Ordered statistics decoding: number of test patterns sum_(j=0..i) C(k,j)** | |
| k=64, order 1 | 65 |
| k=64, order 2 | 2081 |
| k=64, order 3 | 43745 |
| k=64, order 4 | 679121 |
| k=128, order 1 | 129 |
| k=128, order 2 | 8257 |
| k=128, order 3 | 349633 |
| k=128, order 4 | 11017633 |
| **Polar SC encoder and decoder operation count N*log2(N)/2 per frame** | |
| N=64 | 192 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 1536 |
| N=128 | 448 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 3584 |
| N=256 | 1024 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 8192 |
| N=512 | 2304 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 18432 |
| N=1024 | 5120 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 40960 |
| N=2048 | 11264 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 90112 |
| N=4096 | 24576 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 196608 |
| N=8192 | 53248 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 425984 |
| N=16384 | 114688 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 917504 |
| **BKZ block size versus classical and quantum core-SVP bit cost 0.292*beta and 0.265*beta** | |
| beta=300 | classical 87.6 bits, quantum 79.5 bits |
| beta=350 | classical 102.2 bits, quantum 92.8 bits |
| beta=400 | classical 116.8 bits, quantum 106.0 bits |
| beta=450 | classical 131.4 bits, quantum 119.2 bits |
| beta=500 | classical 146.0 bits, quantum 132.5 bits |
| beta=550 | classical 160.6 bits, quantum 145.8 bits |
| beta=600 | classical 175.2 bits, quantum 159.0 bits |
| beta=650 | classical 189.8 bits, quantum 172.2 bits |
| **Root Hermite factor delta_0 as function of beta (asymptotic heuristic)** | |
| beta=50 | delta_0 = 1.01206 |
| beta=60 | delta_0 = 1.01145 |
| beta=80 | delta_0 = 1.01026 |
| beta=100 | delta_0 = 1.00926 |
| beta=150 | delta_0 = 1.00746 |
| beta=200 | delta_0 = 1.00628 |
| beta=300 | delta_0 = 1.00484 |
| beta=400 | delta_0 = 1.00398 |
| **Binary Hamming ball volume V(23,t) (Golay sphere packing)** | |
| t=0 | 1 |
| t=1 | 24 |
| t=2 | 277 |
| t=3 | 2048 |
| t=4 | 10903 |
| t=5 | 44552 |
| **Frames needed to observe 100 frame errors (BER Monte Carlo rule)** | |
| FER=1e-2 | about 10000 frames for 10 percent relative standard error |
| FER=1e-3 | about 100000 frames for 10 percent relative standard error |
| FER=1e-4 | about 1000000 frames for 10 percent relative standard error |
| FER=1e-5 | about 10000000 frames for 10 percent relative standard error |
| FER=1e-6 | about 100000000 frames for 10 percent relative standard error |
| FER=1e-7 | about 1000000000 frames for 10 percent relative standard error |
| FER=1e-8 | about 10000000000 frames for 10 percent relative standard error |
| FER=1e-9 | about 100000000000 frames for 10 percent relative standard error |
