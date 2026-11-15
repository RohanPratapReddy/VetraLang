Scope: Discrete Walsh-Hadamard family and its inverses: Hadamard matrices (Sylvester, Paley I and II with the Jacobsthal quadratic-character matrix, Williamson, Goethals-Seidel, Turyn-type and T-sequence constructions, Kronecker products, conference and weighing matrices, the Hadamard conjecture with the exact status of known and open orders, equivalence and counts of inequivalent matrices, maximal determinants); Rademacher and Walsh functions in natural (Hadamard), sequency (Walsh) and Paley (dyadic) orderings with the exact Gray-code and bit-reversal permutations; the WHT and its inverse, fast WHT (butterflies, in-place and split-rule variants, exact operation counts, pruned and structured-input variants, rounding and overflow), dyadic shift, convolution, correlation, Parseval, Poisson summation, Krawtchouk reduction, eigenstructure; dyadic (Gibbs) derivative; Haar functions and transform, Haar wavelet packets, integer Haar, Slant transform, hybrid and shift-invariant (Rapid) transforms, Vilenkin-Chrestenson characters on Z_p**n; Reed-Muller and Hadamard codes with WHT decoding and weight enumerators, Golay complementary and Barker sequences, Walsh/OVSF codes in CDMA; Boolean-function spectra (Walsh spectrum, Parseval, nonlinearity, bent, plateaued, correlation-immune and resilient functions, Moebius/ANF transform, autocorrelation and Wiener-Khinchin, counts verified by brute force, S-boxes); Fourier analysis on the Boolean cube (expansion, influences, noise stability, hypercontractivity, KKL, junta and FKN theorems, sensitivity theorem); applications (Hadamard spectroscopy and multiplexing, experimental design, compressed sensing and SRHT, quantum Hadamard gate and Deutsch-Jozsa, Bernstein-Vazirani, Simon, Grover); bit-level and SIMD computation; and a final part of advanced fallback methods (sparse WHT by hashing and peeling, Kushilevitz-Mansour and Goldreich-Levin, sampling-based sparse approximation, kernel-Kronecker transforms of non-power-of-two size, searches for Hadamard matrices of unknown order, spectrum-guided heuristic search, certification).

==================== PART 1 HADAMARD MATRICES: DEFINITIONS, CONSTRUCTIONS, ORDERS AND COUNTS ====================

Definition and Basic Properties:

Hadamard matrix: a square matrix H of order n with entries in {+1,-1} and H*H**T = n*I (rows mutually orthogonal over the reals)
Column orthogonality: H*H**T = n*I implies H**T*H = n*I, so H**(-1) = H**T/n and H/sqrt(n) is an orthogonal matrix
Determinant of a Hadamard matrix: det(H) = +-n**(n/2) (every row has Euclidean norm sqrt(n))
Hadamard determinant bound: for a complex matrix M with all \|M_ij\| <= 1, \|det(M)\| <= n**(n/2); for real matrices with entries in [-1,1] equality holds iff M is a Hadamard matrix
Hadamard's maximal determinant problem: among all n x n matrices with entries +-1 the maximum of \|det\| is n**(n/2) iff a Hadamard matrix of order n exists; otherwise the maximum is strictly smaller
Possible orders: a Hadamard matrix of order n > 2 exists only if n is a multiple of 4; orders 1 and 2 are the only others
Order parity proof: two rows of a Hadamard matrix of order n > 1 have inner product 0, a sum of n terms +-1, which is odd for odd n, so n is even
Order mod 4 proof: negate columns so row 0 is all ones; rows 1 and 2 are then balanced; counting the four sign patterns of the two rows gives alpha = beta and n/2 = alpha + beta, so n/2 is even when n >= 3
Three-row property: after normalising so that row 0 is all +1, any two further rows i, j >= 1 are both +1 in exactly n/4 columns (n >= 4)
Normalised (dephased) Hadamard matrix: first row and first column all +1; every other row then has exactly n/2 entries +1 and n/2 entries -1
Hadamard equivalence: H' ~ H if H' = P*H*Q with P, Q signed permutation matrices (permute and negate rows and columns); equivalence preserves the Hadamard property
Equivalence with transposition: a coarser notion also allows H -> H**T; it merges classes without splitting any
Labelled counts: the total number of Hadamard matrices of order n equals 2**(2n-1) times the number of normalised ones (negate rows by the first column, then columns by the first row, and a global sign); verified by brute force for n = 2, 4, 8
Normalised matrix counts (brute force): order 2 -> 1, order 4 -> 6, order 8 -> 151200
Total labelled matrix counts: order 2 -> 8, order 4 -> 768, order 8 -> 4954521600 (= 151200 * 2**15)
Trace of H_2**m: the Sylvester matrix of order 2**m has trace 0 for m >= 1 and 1 for m = 0
Symmetric Sylvester matrices: H_(2**m) is symmetric, its first row and column are all +1 and every other row or column has equally many +1 and -1

Sylvester Construction and Kronecker Products:

Sylvester doubling: if H is Hadamard of order n then [[H, H], [H, -H]] = H_2 kron H is Hadamard of order 2n (Sylvester 1867)
Sylvester family: H_1 = [1], H_(2**m) = H_2 kron H_(2**(m-1)) = H_2**(kron m), entry (i,j) = (-1)**popcount(i AND j)
Sylvester H_4: rows (1,1,1,1), (1,-1,1,-1), (1,1,-1,-1), (1,-1,-1,1)
Kronecker product theorem: if H_n and H_m are Hadamard of orders n and m then H_n kron H_m is Hadamard of order n*m
Kronecker identity: (A kron B)(C kron D) = (A*C) kron (B*D), so (H_n kron H_m)(H_n kron H_m)**T = (n*I) kron (m*I) = n*m*I
Determinant of Sylvester matrices: det(H_2) = -2, and det(H_(2**m)) = +n**(n/2) = 2**(m*2**(m-1)) for m >= 2 (4 -> 16, 8 -> 4096, 16 -> 2**32, 32 -> 2**80, all verified exactly)
Sylvester over GF(2): the image of H_(2**m) under the homomorphism ({+1,-1},*) -> (GF(2),+) is F_m**T * F_m with F_m the m x 2**m matrix whose columns are all m-bit numbers in counting order
Sylvester rows as a code: the rows are the codewords of the linear Walsh code of length 2**m, rank m, minimum distance 2**(m-1), generator matrix F_m
Sylvester orders: 1, 2, 4, 8, 16, 32, 64, ... (powers of 2 only)
Kronecker powers of a small kernel: H_12 kron H_(2**k) has order 12*2**k and gives Hadamard matrices at all orders 12*2**k, 20*2**k, 28*2**k, ... from any known base order

Paley Constructions:

Quadratic character: for odd prime power q and a in GF(q), chi(a) = 0 if a = 0, +1 if a is a nonzero square, -1 otherwise (the Legendre symbol when q is prime)
Quadratic residues in GF(7): the nonzero squares are 1, 2, 4, so chi(0..6) = (0, 1, 1, -1, 1, -1, -1)
Jacobsthal matrix: Q is the q x q matrix with rows and columns indexed by GF(q) and entry chi(a - b)
Jacobsthal character sum: sum_(z in GF(q)) chi(z - x)*chi(z - y) = q - 1 if x = y and -1 if x != y
Jacobsthal relations: Q*Q**T = q*I - J and Q*J = J*Q = 0 (J the all-ones matrix); verified for q = 3, 7, 11, 19, 23, 31
Jacobsthal symmetry: Q**T = chi(-1)*Q = (-1)**((q-1)/2) * Q, so Q is symmetric for q = 1 (mod 4) and skew-symmetric for q = 3 (mod 4)
Jacobsthal circulant property: when q is prime and rows and columns are indexed 0,1,2,... Q is a circulant matrix (each row is a cyclic shift of the one above)
Conference matrix: a matrix C of order n with zero diagonal, +-1 off the diagonal and C*C**T = (n-1)*I
Paley conference matrices: bordering Q gives C_- = [[0, j**T], [-j, Q]] (skew-symmetric, q = 3 mod 4) and C_+ = [[0, j**T], [j, Q]] (symmetric, q = 1 mod 4), both of order q+1 with C*C**T = q*I
Symmetric conference matrix square: for q = 1 (mod 4), C_+**2 = q*I
Paley construction I: for q = 3 (mod 4) a prime power, H = I + C_- is a skew Hadamard matrix of order q+1 (H + H**T = 2I, H*H**T = (q+1)*I)
Paley construction II: for q = 1 (mod 4) a prime power, replace each 0 of C_+ by [[1,-1],[-1,-1]] and each +-1 by +-[[1,1],[1,-1]]; the result is a symmetric Hadamard matrix of order 2(q+1)
Paley I orders up to 100 (q + 1, q = 3 mod 4 prime power): 4, 8, 12, 20, 24, 28, 32, 44, 48, 60, 68, 72, 80, 84
Paley II orders up to 100 (2(q + 1), q = 1 mod 4 prime power): 12, 20, 28, 36, 52, 60, 76, 84, 100, 108, 124, 148, 164, 180, 196
Paley verification: Paley I for q = 3, 7, 11, 19, 23, 31 and Paley II for q = 5, 9, 13, 17, 25, 29 (GF(9) and GF(25) built as quadratic extensions) all give Hadamard matrices of orders 4, 8, 12, 20, 24, 32 and 12, 20, 28, 36, 52, 60 by exact multiplication
Paley I and the doubly regular tournament: the skew Hadamard matrix of order q+1 corresponds to the quadratic-residue tournament on GF(q); a doubly regular tournament of order n exists iff a skew Hadamard matrix of order n+1 exists (Reid and Brown 1972)
Paley difference set: for q = 3 (mod 4) the nonzero squares form a (q, (q-1)/2, (q-3)/4) difference set in GF(q)+; for q = 7 this is the Fano plane (7, 3, 1)
Paley I GF(7) matrix: the order-8 matrix I + C_- built on GF(7) has first row all +1 and is skew (verified)

Orders Reachable by Sylvester, Paley and Kronecker Products:

Closure of Sylvester, Paley and Kronecker: the set generated from {1, 2, q+1 (q = 3 mod 4), 2(q+1) (q = 1 mod 4)} by multiplication contains every multiple of 4 below 92
First multiples of 4 not in that closure (computed): 92, 116, 156, 172, 184, 188, 232, 236, 260, 268, 292, 324, 356, 372, 376, 404, 412, 428, 436, 452, 472, 476, 508, 520, 532, 536, 584, 596, 604, 612, 652, 668
Order 92: the smallest order not reachable by Sylvester, Paley and Kronecker products; found by computer by Baumert, Golomb and Hall in 1962
Order 116: constructed by Baumert in 1966
Order 268: the smallest open order in 1977; settled by Sawade in 1985, leaving 428 as the smallest unsettled order
Order 428: constructed by Kharaghani and Tayfeh-Rezaie in 2005 (J. Combin. Designs 13), the smallest unsettled order after Sawade's 268
Order 764: two Hadamard matrices of Goethals-Seidel type constructed by Djokovic in 2007 (arXiv math/0703312)
Orders 1004 and 2524: Hadamard matrices of orders 4*251 and 4*631 constructed by Djokovic, Golubitsky and Kotsireas (2013) with Goethals-Seidel arrays, supplementary difference sets on cyclic groups and a hashing-based matching algorithm (arXiv 1301.3671)
Twelve multiples of 4 below 2000 with no known matrix as of 2014: 668, 716, 892, 1132, 1244, 1388, 1436, 1676, 1772, 1916, 1948, 1964
Order 668 and the eleven others: on 12 August 2026 Alpoge, Voinov and Reynolds-Haertle announced explicit Hadamard matrices at all twelve of those orders (stated in Wikipedia, OEIS A007299 and arXiv 2610.27175)
Structure of the 2026 matrices: each of the twelve is a Goethals-Seidel array over an abelian group, nine over cyclic groups (four with a border of width 4) and three over non-cyclic groups (arXiv 2610.27175)
Status below 2000: a Hadamard matrix is known at every order below 2000 divisible by 4 (arXiv 2610.27175, verified there by exact computation of H*H**T)
Smallest open order after the 2026 results: 2396 = 4*599 (arXiv 2610.27175)
Open orders up to 10000: the PDF of arXiv 2610.27175 lists 95 orders n <= 10000 with no known Hadamard matrix (the abstract page of version 2 states 85; the counts differ between versions)
Form of the open orders: of the 95 open orders 69 are 4p, 7 are 4*3p, 6 are 4*5p, 3 are 4*7p, 1 is 4*9p, 1 is 4*11p, 2 are 4*13p and 6 are 8p with p prime, p = 3 (mod 4) in every case (arXiv 2610.27175, Table 5)
First open orders of the form 4p: 4*599, 4*643, 4*719, 4*739, 4*751, 4*839, 4*859, 4*863, 4*907, 4*947 (arXiv 2610.27175, Table 5)
Hadamard conjecture: a Hadamard matrix of order 4k exists for every positive integer k; OEIS A007299 credits Hadamard 1893, Wikipedia notes it has also been attributed to Paley; open in general
Hadamard constructions by Hadamard: orders 12 and 20 were given by Hadamard in 1893

Williamson, Goethals-Seidel and Turyn-Type Constructions:

Williamson matrices: four symmetric circulant n x n matrices A, B, C, D with entries +-1 and A**2 + B**2 + C**2 + D**2 = 4n*I
Williamson array: [[A, B, C, D], [-B, A, -D, C], [-C, D, A, -B], [-D, -C, B, A]] built from Williamson matrices is a Hadamard matrix of order 4n
Williamson counts by brute force: the number of ordered Williamson quadruples is 16, 64, 192, 960, 2112 for n = 1, 3, 5, 7, 9 and every example gives H*H**T = 4n*I by exact multiplication
Williamson PSD identity: for circulants the condition is equivalent to PSD_A(k) + PSD_B(k) + PSD_C(k) + PSD_D(k) = 4n for all k in Z_n, with PSD_A(k) = \|sum_j a_j*exp(2*pi*i*j*k/n)\|**2; verified for the n = 5 solution (all five sums equal 20)
Williamson conjecture: Williamson matrices exist for every n; false: Djokovic showed in 1993 by exhaustive search that none exist for n = 35, and 47, 53, 59 were added in 2008
Williamson-type matrices: dropping symmetry and circulance while keeping the Williamson array form (Williamson-type); a 2019 result gives such a block form of order 4*35 (Wikipedia, Kline)
Williamson-type orders (arXiv 2610.27175 Table 3): known for (q+1)/2 with q = 1 (mod 4) prime power, for every odd w <= 69 and for 73, 79, 91, 93, 95, 97, 103, 109, 127, 133, 181, 111; smallest open w = 71
Near-Williamson matrices: A circulant and B, C, D symmetric circulant with A*A**T + B*B**T + C*C**T + D*D**T = 4n*I; all inequivalent ones were enumerated for odd n <= 35 (arXiv 2605.08661, abstract)
Propus construction: a variant of the Williamson array that produces symmetric Hadamard matrices (arXiv 1512.01732, abstract)
Goethals-Seidel array: for circulant A, B, C, D and the back-diagonal matrix R, the array [[A, B*R, C*R, D*R], [-B*R, A, D**T*R, -C**T*R], [-C*R, -D**T*R, A, B**T*R], [-D*R, C**T*R, -B**T*R, A]] is Hadamard iff A*A**T + B*B**T + C*C**T + D*D**T = 4n*I
Goethals-Seidel counts by brute force: the numbers of ordered quadruples of +-1 circulant sequences with that property are 1728, 120000, 5378240 for n = 3, 5, 7 and the arrays are Hadamard of orders 12, 20, 28
Periodic autocorrelation formulation: the Goethals-Seidel condition is that the periodic autocorrelations of the four sequences sum to 0 at every nonzero shift (supplementary difference sets); search by matching the autocorrelation vectors of pairs (A,B) against the negatives of those of (C,D)
Turyn-type sequences TT(n) (arXiv 2610.27175 Table 3): known for every even n <= 46; smallest open n = 48
Base sequences BS(n+1,n) (arXiv 2610.27175 Table 3): known for n <= 43 and n = 2**a*10**b*26**c; smallest open n = 44
T-sequences of length t (Cooper-Wallis input): known for g, 2g+1 and g+g' with Golay lengths g, g', for 2n+1 from BS(n+1,n) and 3n-1 from TT(n); all t <= 100 except possibly t = 97 (arXiv 2610.27175)
T-matrices and Cooper-Wallis: T-matrices of order t combined with Williamson-type matrices give Hadamard matrices of order 4*t*w; examples of orders built this way include 5436, 6644, 7852 (t = 151) and 7172 (t = 163)
Golay pair lengths in recursions: Golay pairs exist for lengths g = 2**a*10**b*26**c and for no other g <= 105; the smallest open g is 106 (arXiv 2610.27175)
Symmetric conference matrices (arXiv 2610.27175 Table 3): exist for q+1 with q = 1 (mod 4) prime power and for 66 and 86; smallest open order 118 (a matrix was communicated privately; the next open order is 146)
Skew Hadamard matrices (arXiv 2610.27175 Table 3): known for q+1 (q = 3 mod 4), by doubling, for 4n with odd n < 250, and for 276 and 292; smallest open order 356
Cocyclic Hadamard matrices: matrices H = (f(g,h))_(g,h in G) with a cocycle f; classified for order at most 36; classification of order 4p in arXiv 1904.11460 (abstract)

Special Classes and Generalisations:

Regular Hadamard matrix: a Hadamard matrix with all row sums and column sums equal; a necessary condition is that the order is a perfect square, and then the common sum is +-sqrt(n)
Regular order 4: J - 2I (J all ones) is a regular Hadamard matrix of order 4 with every row sum 2, since (J-2I)**2 = 4*I
Kronecker products of regular Hadamard matrices are regular, so orders 4**k are regular orders (4, 16, 64, ...)
Circulant Hadamard matrix: a Hadamard matrix that is circulant; Ryser's conjecture says none exist beyond orders 1 and 4
Circulant Hadamard necessary form: an n x n circulant Hadamard matrix with n > 1 has n = 4u**2 with u odd (Turyn 1965 and 1969)
Circulant Hadamard search: no circulant Hadamard matrix of order 8, 12, 16 or 20 exists (exhaustive search over all 2**(n-1) normalised first rows); order 4 has exactly 4 normalised rows (verified); Schmidt 1999 verified u < 10000 except 26 values
Weighing matrix W(n,w): a square matrix with entries 0, +-1 and W*W**T = w*I; W(n,n) is a Hadamard matrix
Complex Hadamard matrix: entries of unit modulus with H*H^* = n*I; the Fourier matrix F_n is one for every n
Butson-type BH(n,q): complex Hadamard matrices whose entries are q-th roots of unity; F_n is BH(n,n); the character table of Z_4**m is BH(4**m, 4)
Hadamard-type matrices over GF(p): n x n matrices over GF(p) with H*H**T = n*I (mod p); for odd prime p they exist for every even n not divisible by p (Kodama and Kojima, Wikipedia)
Hadamard recovery from deleted entries: if O(n**2/log n) entries of a Hadamard matrix of order n are deleted at random, the matrix can be recovered with overwhelming probability at the cost of a matrix inversion (Kline 2019)
Hadamard designs: normalising and deleting the first row and column of a Hadamard matrix of order 4t and mapping -1 to 1 gives a symmetric 2-(4t-1, 2t, t) design; its complement is a 2-(4t-1, 2t-1, t-1) design
Hadamard 3-design: a Hadamard matrix of order 4t gives a 3-(4t, 2t, t-1) design from the rows and their complements
Plotkin bound and Hadamard matrices: a Hadamard matrix of order 4t yields a binary code of 8t words of length 4t and minimum distance 2t (rows and complements); for H_12 this gives 24 words with distance 6 (verified)
Number of doubly regular tournaments (OEIS A001121 data): 1, 1, 2, 2, 37, 722 for orders 4n-1 in the listed range
Conference matrix orders (OEIS A000952): the orders k = 2 (mod 4) of known symmetric conference matrices are 2, 6, 10, 14, 18, 26, 30, 38, 42, 46, 50, 54, 62, 66, 74, 82 up to 82
Belevitch condition: a symmetric conference matrix of order n = 2 (mod 4) requires n-1 to be a sum of two squares, which excludes 22, 34, 58, 70, 78

Equivalence Classes of Hadamard Matrices:

Inequivalent Hadamard matrices by order (OEIS A007299, equivalence by row/column permutations and negations): orders 1, 2, 4, 8, 12 -> 1; 16 -> 5; 20 -> 3; 24 -> 60; 28 -> 487; 32 -> 13710027
OEIS A007299 data: 1, 1, 1, 1, 5, 3, 60, 487, 13710027 for orders 0, 4, 8, 12, 16, 20, 24, 28, 32
Uniqueness: the Hadamard matrix is unique up to equivalence at orders 1, 2, 4, 8 and 12
Equivalence classes with transposition allowed (Wikipedia): 4 classes at order 16, 3 at order 20, 36 at order 24 and 294 at order 28
Millions of classes: for orders 32, 36 and 40 millions of inequivalent matrices are known (Wikipedia)
Class at order 12: Paley I (q = 11) and Paley II (q = 5) both give Hadamard matrices of order 12 and these are equivalent, since the class is unique
Skew-equivalence: for skew Hadamard matrices equivalence is restricted to simultaneous row and column negation and a common permutation, so skew counts differ from ordinary equivalence counts

Maximal Determinant Problem:

Maximal determinant of +-1 matrices (OEIS A003433): 1, 2, 4, 16, 48, 160, 576, 4096, 14336, 73728, 327680, 2985984, 14929920 for n = 1, ..., 13
Maximal determinant by brute force: exhaustive search over all +-1 matrices gives 1, 2, 4, 16 for n = 1, 2, 3, 4
Maximal determinant relation to (0,1) matrices: the maximal +-1 determinant of order n equals 2**(n-1) times the maximal (0,1) determinant of order n-1
Hadamard orders attain n**(n/2): n = 4 -> 16, n = 8 -> 4096, n = 12 -> 2985984 = 12**6
Barba bound: for n = 1 (mod 4) the maximal determinant is at most sqrt(2n-1)*(n-1)**((n-1)/2); equality needs 2n-1 to be a perfect square and holds for n = 5 -> 48 and n = 13 -> 14929920 (checked against A003433)
Ehlich-Wojtas bound: for n = 2 (mod 4) the maximal determinant is at most (2n-2)*(n-2)**((n-2)/2); equality needs 2n-2 to be a sum of two squares and holds for n = 6 -> 160 and n = 10 -> 73728 (checked against A003433)
Maximal determinant at orders 3 (mod 4): the OEIS A003433 values are 576 at n = 7 and 327680 at n = 11

==================== PART 2 RADEMACHER AND WALSH FUNCTIONS, ORDERINGS AND GRAY-CODE PERMUTATIONS ====================

Rademacher Functions:

Rademacher functions: r_j(x) = (-1)**(x_(j+1)) = sign(sin(2**(j+1)*pi*x)) for x in [0,1) with binary digits x = sum_(j>=0) x_(j+1)*2**(-(j+1)); r_j has 2**j sign changes
Rademacher r_0: +1 on [0, 1/2) and -1 on [1/2, 1); r_1 is +1, -1, +1, -1 on the four quarters
Rademacher independence: under Lebesgue measure on [0,1) the r_j are independent symmetric +-1 random variables, E[r_j] = 0, E[r_i*r_j] = delta_ij
Rademacher incompleteness: the Rademacher system is orthonormal in L2[0,1) but not complete (r_0*r_1 is orthogonal to every r_j and to the constants)
Rademacher system inside Walsh: the Rademacher functions are the Walsh functions of Paley index 2**j (W_(2**j) = r_j)
Khinchin inequality: for 0 < p < inf there are constants A_p, B_p with A_p*(sum a_j**2)**(1/2) <= \|sum a_j r_j\|_p <= B_p*(sum a_j**2)**(1/2); for p = 1 the best A_1 is 1/sqrt(2) (Szarek)
Rademacher fourth moment: E[(sum_j a_j r_j)**4] = 3*(sum a_j**2)**2 - 2*sum a_j**4 <= 3*(sum a_j**2)**2, the degree-1 case of Bonami hypercontractivity
Rademacher central limit: sum_(j<n) r_j/sqrt(n) converges in distribution to N(0,1) (de Moivre-Laplace)
Discrete Rademacher rows: on N = 2**m grid points t = 0..N-1 the function r_j is the sign (-1)**((t >> (m-1-j)) AND 1) (most significant bit gives r_0)

Walsh Functions on [0,1):

Walsh functions (Paley numbering): W_k(x) = (-1)**(sum_(j>=0) k_j*x_(j+1)) = prod_(j>=0) r_j(x)**(k_j), k = sum k_j*2**j, k_0 least significant
Walsh function W_0: equals 1 everywhere; W_1 = r_0 has one sign change
Walsh group law: W_j(x)*W_k(x) = W_(j XOR k)(x) (bitwise exclusive or of indices); the Walsh system is a multiplicative group isomorphic to the direct sum of countably many copies of Z/2
Walsh dual group: the Walsh functions are exactly the characters of the Cantor dyadic group (Z/2Z)**N, the Pontryagin dual of the discrete group of finite binary strings
Walsh orthonormality: the integral over [0,1) of W_k(x)*W_l(x) dx equals delta_kl
Walsh completeness: the Walsh system is an orthonormal basis of L2[0,1); the partial sums of the Walsh series of f in L2 converge to f in L2 and almost everywhere
Walsh as Schauder basis: the Walsh-Paley system is a Schauder basis of L**p[0,1) for 1 < p < inf, but not unconditional and not a basis in L1 (unlike the Haar system)
Walsh-Ferleger systems: for a strongly continuous bounded action R_t of the Cantor group on a Banach space X, the spectral subspaces generalise the Walsh system; Ferleger and Sukochev proved basis properties for UMD spaces
Fermion Walsh system: the non-commutative analogue consisting of operators on the hyperfinite type II factor, an orthonormal basis of the corresponding Hilbert space
Walsh function sign changes: W_k (Paley index k) has exactly igray(k) = k XOR (k >> 1) XOR (k >> 2) XOR ... sign changes on [0,1); this is the sequency of W_k
Sequency: the number of sign changes of a Walsh function per unit interval, the analogue of frequency; sequency/2 plays the role of zero crossings per cycle
Walsh functions as products: W_k = prod_j r_j**(k_j) so the Paley index k is the binary mask of the Rademacher functions multiplied together (verified for N = 16)
Walsh functions and the piecewise-constant approximation: the first 2**m Walsh functions span exactly the step functions constant on the dyadic intervals [t/2**m, (t+1)/2**m)

Discrete Walsh and Hadamard Matrices:

Natural (Hadamard) order: H_N[i][j] = (-1)**popcount(i AND j) for N = 2**m, equal to the m-fold Kronecker power of H_2 (verified m <= 8)
Sequency (Walsh) order: W_N[s][j] = H_N[brev_m(gray(s))][j]; row s has exactly s sign changes
Paley (dyadic) order: P_N[k][j] = H_N[brev_m(k)][j] = (-1)**popcount(brev_m(k) AND j), the sampled Walsh-Paley functions
Relation of the three orderings: sequency row s equals Paley row gray(s), and Paley row k equals natural row brev(k); verified for m = 1..8
Sequency of natural row i: sc(i) = igray(brev_m(i)); for N = 16 the sequence is 0, 15, 7, 8, 3, 12, 4, 11, 1, 14, 6, 9, 2, 13, 5, 10 (OEIS A240909)
Natural-row sequency for N = 8: 0, 7, 3, 4, 1, 6, 2, 5 (OEIS A240908); for N = 32 the sequence begins 0, 31, 15, 16, 7, 24, 8, 23, 3, 28, 12, 19 (OEIS A240910)
Natural index of sequency s: nat(s) = brev_m(gray(s)); inverse map sc(i) = igray(brev_m(i)), verified to be mutually inverse for m = 5
Sequency of Paley row k: igray(k); Paley index of sequency s: gray(s)
Paley matrix symmetry: P_N is symmetric, because H_N[brev(i)][j] = H_N[i][brev(j)]; verified m <= 8
Sequency matrix symmetry: the sequency-ordered matrix W_N is also symmetric for m <= 8 (checked directly)
Paley matrix involution: P_N*P_N = N*I, since P_N = B*H_N with B the bit-reversal permutation and B*H_N = H_N*B
Trace of the Paley matrix: tr(P_N) = N for m even and 0 for m odd, since P_N[i][i] = (-1)**(popcount(brev(i) AND i)) equals +1 for all i when m is even and (-1)**(middle bit of i) when m is odd
Eigenvalues of P_N/sqrt(N): +1 and -1 only; multiplicity of +1 is (N + 2**(m/2))/2 for m even and N/2 for m odd (from the trace)
Eigenvalues of the natural matrix H_N/sqrt(N): +1 and -1, each with multiplicity N/2 for m >= 1 (trace 0)
Trace of the sequency matrix: tr(W_N) = 0 for m <= 8 (checked)
Walsh matrix named after Walsh 1923: sources use the names Walsh matrix and Hadamard matrix for either ordering; rows are the Walsh functions evaluated at the N midpoints
LDU of the Hadamard matrix: its triangular factors carry Sierpinski triangles and the diagonal holds Gould-sequence values with Thue-Morse signs (Wikipedia, Walsh matrix)

Gray Code and Bit Reversal:

Binary reflected Gray code: gray(i) = i XOR (i >> 1); consecutive codes differ in exactly one bit (verified for i < 4096)
Inverse Gray code: igray(g) = g XOR (g >> 1) XOR (g >> 2) XOR ...; computed in log2(w) steps of g ^= g >> 2**s for a w-bit word (verified for 14 bits)
Bit reversal brev_m(i): reverses the m-bit binary representation of i; an involution
Gray code bit formula: bit j of gray(i) equals i_j XOR i_(j+1)
Gray code of powers of two: gray(2**j) = 2**j + 2**(j-1) for j >= 1 and gray(1) = 1
Sequency to Paley index examples: sequency 1, 2, 3, 4 have Paley index 1, 3, 2, 6 (gray(1..4))
Fixed points and cycles of the sequency-natural permutation s -> brev(gray(s)): 2 fixed points and 2 cycles at m = 1, 1 and 2 at m = 2, 1 and 2 at m = 3, 2 and 4 at m = 4, 1 and 2 at m = 5, 1 and 2 at m = 6, 2 and 12 at m = 7, 1 and 20 at m = 8 (verified)
OEIS A239303 and A239304: tabulate compressed square roots of the permutation Gray code times bit reversal, the same composite permutation as the sequency-natural map above

Other Walsh Numerations and Related Systems:

Kaczmarz order: the Walsh-Kaczmarz system indexes the Walsh functions so that the n-th function has n sign changes (the sequency order above, with the Paley index obtained by the Gray code, verified on sampled matrices); the Kaczmarz system proper also reads the argument bits in a rearranged order (from memory of Schipp, Wade and Simon, not machine-checked)
Dyadic order: the Paley numbering is also called dyadic or Paley order; Walsh-Paley functions satisfy the product rule W_(2**j + k) = r_j*W_k for 0 <= k < 2**j
Walsh-Paley recursion: P_(2N)[2k][t] = P_N[k][t mod N], P_(2N)[2k+1][t] = (-1)**(t >= N)*P_N[k][t mod N] (rows interleaved), the OVSF tree recursion
OVSF code tree: the orthogonal variable spreading factor tree with c_(2N,2k) = (c_(N,k), c_(N,k)) and c_(2N,2k+1) = (c_(N,k), -c_(N,k)) has its depth-m leaves equal to the Paley-ordered Walsh matrix (built and compared for m <= 5)
Sequency and zero crossings: a sampled sine of k half-periods has about k sign changes; sequency-ordered Walsh analysis mimics a spectrogram with frequency ~ sequency/2
Generalised Walsh functions of Vilenkin: for a radix sequence alpha_k >= 2 the Vilenkin system is the dual group of prod Z/alpha_k with generalised Rademacher functions rho_k(x) = exp(2*pi*i*x_k/alpha_k); alpha_k = 2 gives the real Walsh-Paley system

Walsh Matrices of Order 8 in the Three Orderings:

| row index and ordering | signs of the row (+ = +1, - = -1) |
|---|---|
| **Natural (Hadamard) order H_8** | |
| natural row 0 (sequency 0) | + + + + + + + + |
| natural row 1 (sequency 7) | + - + - + - + - |
| natural row 2 (sequency 3) | + + - - + + - - |
| natural row 3 (sequency 4) | + - - + + - - + |
| natural row 4 (sequency 1) | + + + + - - - - |
| natural row 5 (sequency 6) | + - + - - + - + |
| natural row 6 (sequency 2) | + + - - - - + + |
| natural row 7 (sequency 5) | + - - + - + + - |
| **Sequency (Walsh) order: row s = natural row brev(gray(s))** | |
| sequency row 0 = natural row 0 | + + + + + + + + |
| sequency row 1 = natural row 4 | + + + + - - - - |
| sequency row 2 = natural row 6 | + + - - - - + + |
| sequency row 3 = natural row 2 | + + - - + + - - |
| sequency row 4 = natural row 3 | + - - + + - - + |
| sequency row 5 = natural row 7 | + - - + - + + - |
| sequency row 6 = natural row 5 | + - + - - + - + |
| sequency row 7 = natural row 1 | + - + - + - + - |
| **Paley (dyadic) order: row k = natural row brev(k)** | |
| Paley row 0 = natural row 0 (sequency 0) | + + + + + + + + |
| Paley row 1 = natural row 4 (sequency 1) | + + + + - - - - |
| Paley row 2 = natural row 2 (sequency 3) | + + - - + + - - |
| Paley row 3 = natural row 6 (sequency 2) | + + - - - - + + |
| Paley row 4 = natural row 1 (sequency 7) | + - + - + - + - |
| Paley row 5 = natural row 5 (sequency 6) | + - + - - + - + |
| Paley row 6 = natural row 3 (sequency 4) | + - - + + - - + |
| Paley row 7 = natural row 7 (sequency 5) | + - - + - + + - |

Index Permutations for N = 16:

| index i | gray(i), inverse Gray, bit-reversal and sequency maps |
|---|---|
| i = 0 (binary 0000) | gray(i) = 0, igray(i) = 0, brev(i) = 0, sequency of natural row i = 0, natural row of sequency i = 0, Paley index of sequency i = 0 |
| i = 1 (binary 0001) | gray(i) = 1, igray(i) = 1, brev(i) = 8, sequency of natural row i = 15, natural row of sequency i = 8, Paley index of sequency i = 1 |
| i = 2 (binary 0010) | gray(i) = 3, igray(i) = 3, brev(i) = 4, sequency of natural row i = 7, natural row of sequency i = 12, Paley index of sequency i = 3 |
| i = 3 (binary 0011) | gray(i) = 2, igray(i) = 2, brev(i) = 12, sequency of natural row i = 8, natural row of sequency i = 4, Paley index of sequency i = 2 |
| i = 4 (binary 0100) | gray(i) = 6, igray(i) = 7, brev(i) = 2, sequency of natural row i = 3, natural row of sequency i = 6, Paley index of sequency i = 6 |
| i = 5 (binary 0101) | gray(i) = 7, igray(i) = 6, brev(i) = 10, sequency of natural row i = 12, natural row of sequency i = 14, Paley index of sequency i = 7 |
| i = 6 (binary 0110) | gray(i) = 5, igray(i) = 4, brev(i) = 6, sequency of natural row i = 4, natural row of sequency i = 10, Paley index of sequency i = 5 |
| i = 7 (binary 0111) | gray(i) = 4, igray(i) = 5, brev(i) = 14, sequency of natural row i = 11, natural row of sequency i = 2, Paley index of sequency i = 4 |
| i = 8 (binary 1000) | gray(i) = 12, igray(i) = 15, brev(i) = 1, sequency of natural row i = 1, natural row of sequency i = 3, Paley index of sequency i = 12 |
| i = 9 (binary 1001) | gray(i) = 13, igray(i) = 14, brev(i) = 9, sequency of natural row i = 14, natural row of sequency i = 11, Paley index of sequency i = 13 |
| i = 10 (binary 1010) | gray(i) = 15, igray(i) = 12, brev(i) = 5, sequency of natural row i = 6, natural row of sequency i = 15, Paley index of sequency i = 15 |
| i = 11 (binary 1011) | gray(i) = 14, igray(i) = 13, brev(i) = 13, sequency of natural row i = 9, natural row of sequency i = 7, Paley index of sequency i = 14 |
| i = 12 (binary 1100) | gray(i) = 10, igray(i) = 8, brev(i) = 3, sequency of natural row i = 2, natural row of sequency i = 5, Paley index of sequency i = 10 |
| i = 13 (binary 1101) | gray(i) = 11, igray(i) = 9, brev(i) = 11, sequency of natural row i = 13, natural row of sequency i = 13, Paley index of sequency i = 11 |
| i = 14 (binary 1110) | gray(i) = 9, igray(i) = 11, brev(i) = 7, sequency of natural row i = 5, natural row of sequency i = 9, Paley index of sequency i = 9 |
| i = 15 (binary 1111) | gray(i) = 8, igray(i) = 10, brev(i) = 15, sequency of natural row i = 10, natural row of sequency i = 1, Paley index of sequency i = 8 |

Cycle Structure of the Sequency-to-Natural Permutation:

| m (N = 2**m) | fixed points and cycle count of s -> brev(gray(s)) |
|---|---|
| m = 1 (N = 2) | 2 fixed points, 2 cycles |
| m = 2 (N = 4) | 1 fixed points, 2 cycles |
| m = 3 (N = 8) | 1 fixed points, 2 cycles |
| m = 4 (N = 16) | 2 fixed points, 4 cycles |
| m = 5 (N = 32) | 1 fixed points, 2 cycles |
| m = 6 (N = 64) | 1 fixed points, 2 cycles |
| m = 7 (N = 128) | 2 fixed points, 12 cycles |
| m = 8 (N = 256) | 1 fixed points, 20 cycles |


==================== PART 3 THE WALSH-HADAMARD TRANSFORM, ITS INVERSE AND THE FAST ALGORITHM ====================

Definition and Inverse:

WHT (natural order): for x in R**N, N = 2**m, X[k] = sum_(n=0..N-1) x[n]*(-1)**popcount(k AND n), i.e. X = H_N*x with the Sylvester matrix H_N
Normalised WHT: X_o = H_N*x/sqrt(N), an orthogonal and symmetric involution (X_o)_o = x
Inverse WHT: x[n] = (1/N)*sum_k X[k]*(-1)**popcount(k AND n), i.e. H_N*H_N = N*I and H_N**(-1) = H_N/N (self-inverse up to the factor 1/N)
Unitary form: with the 1/sqrt(N) factor the forward and inverse transforms are the same operator, a symmetric orthogonal involution with eigenvalues +-1
WHT as a group Fourier transform: X[k] = sum_(n in Z_2**m) x[n]*chi_k(n) with characters chi_k(n) = (-1)**<k,n>, k and n read as m-bit vectors over GF(2)
WHT as a multidimensional DFT: the WHT is the m-dimensional DFT of size 2 x 2 x ... x 2 and the 2 x 2 DFT matrix is H_2
WHT as a Kronecker power: H_N = H_2 kron ... kron H_2 (m factors); equivalently H_N = prod_(i=0..m-1) (I_(2**(m-1-i)) kron H_2 kron I_(2**i)), a product of m commuting sparse factors
WHT sign exponent: the exponent popcount(k AND n) mod 2 is the GF(2) inner product <k,n>, a bilinear form on Z_2**m
Inner-product symmetry: <k,n> = <n,k>, so H_N is symmetric and X[k] counts x on the hyperplane parities of k
WHT of a delta: x = delta_(n0) has X[k] = (-1)**<k,n0>, so the unit impulse at 0 transforms to the all-ones vector
WHT of a constant: x = 1 has X = N*delta_0 (all energy at k = 0)
WHT of a character: x[n] = (-1)**<k0,n> transforms to N*delta_(k,k0)
WHT of a coset indicator: for a subspace U the indicator 1_U transforms to \|U\|*1_(U-perp) (U-perp the annihilator)
Example: the input (1, 0, 1, 0, 0, 1, 1, 0) has natural-order WHT (4, 2, 0, -2, 0, 2, 0, 2) (Wikipedia example, verified)
Example N = 2: X[0] = x[0] + x[1], X[1] = x[0] - x[1], the 2-point DFT
Example N = 4: X = (x0+x1+x2+x3, x0-x1+x2-x3, x0+x1-x2-x3, x0-x1-x2+x3)
Sum and DC value: X[0] = sum_n x[n] and sum_k X[k] = N*x[0]
Integer data: every X[k] has the same parity as X[0] = sum x (X[k] = X[0] - 2*(sum over the odd set)); also all X[k] are integers
Real and complex data: a complex input is transformed as two real WHTs (real and imaginary parts), no complex arithmetic is needed
Dyadically symmetric input: if x[n] = x[n XOR a] for all n then X[k] = (-1)**<k,a>*X[k], so X is supported on {k : <k,a> = 0} (follows from the shift rule)
Walsh-Fourier series on [0,1): f_hat(k) = integral of f(x)*W_k(x) dx and f = sum_k f_hat(k)*W_k; for the step function with value x[t] on [t/N, (t+1)/N) the Paley-ordered WHT of x equals N*f_hat(k), k = 0..N-1
Sequency-ordered WHT: Y = W_N*x with W_N = P_seq*H_N and P_seq the sequency permutation; equivalent to the natural WHT followed by the index map s -> brev(gray(s))
Paley-ordered WHT: Y = B*H_N*x with B the bit-reversal permutation applied to the outputs
Walsh-Hadamard power spectrum: S[k] = X[k]**2; dyadic shifts of x leave S unchanged, ordinary cyclic shifts do not

Fast Algorithm and Operation Counts:

Butterfly: the basic operation maps (a, b) -> (a + b, a - b) using 2 additions and no multiplications
FWHT stage: stage b (b = 0..m-1) applies the butterfly to every index pair (i, i + 2**b) with bit b of i equal to 0; N/2 butterflies per stage
FWHT count: m stages of N/2 butterflies with 2 additions each give exactly N*log2(N) additions or subtractions and no multiplications (instrumented for m = 1..10)
Naive count: a direct WHT needs N*(N-1) additions; the ratio naive/fast is (N-1)/log2(N), e.g. 102.30 at N = 1024
Stage order independence: the m stage matrices commute, so the FWHT is correct for every ordering of the stages; verified for random permutations and their reversals
In-place algorithm: with stage index h = 1, 2, 4, ..., N/2 and nested loops over i = 0, 2h, 4h, ... and j = i..i+h-1 replace (a[j], a[j+h]) by (a[j]+a[j+h], a[j]-a[j+h]); the output is in natural order with no bit-reversal permutation
No bit reversal: unlike the FFT, the fast WHT takes natural-order input and gives natural-order output in place, because every stage has the same twiddle-free butterfly
Recursive form: WHT_N(x) = [WHT_(N/2)(x_lo + x_hi); WHT_(N/2)(x_lo - x_hi)] where x_lo and x_hi are the two halves (decimation in frequency of the high index bit)
Decimation in time form: with x_e[n'] = x[2n'], x_o[n'] = x[2n'+1] and k = 2k' + k_0, X[2k'+k_0] = X_e[k'] + (-1)**k_0*X_o[k']; both recursions give natural-order output
Normalisation: the factors 1/sqrt(2) per stage may be grouped into one 1/sqrt(N) scaling or omitted; for m even this is the shift m/2, for m odd a factor sqrt(2) is needed
Split rule (Johnson and Puschel): for any partition n = n_1 + ... + n_t, W_(2**n) = prod_(i=1..t) (I_(2**(n_1+...+n_(i-1))) kron W_(2**(n_i)) kron I_(2**(n_(i+1)+...+n_t))); verified numerically for partition (2,3,1) of m = 6
Radix-2**r kernels: grouping r stages into one dense H_(2**r) kernel costs r*2**r additions per block if the kernel is itself factorised, giving the same total N*log2(N) additions but fewer passes over memory (m/r instead of m)
Dense small kernels: applying H_4 as a dense 4 x 4 kernel costs 12 additions per 4 outputs against 8 for two radix-2 stages
Operation-count optimality: two butterfly stages on 4 points use 8 additions, so N*log2(N) is the best known addition count for the WHT; an Omega(N log N) lower bound holds for linear algorithms with bounded coefficients (Morgenstern 1973, from memory) and Ailon proved Omega(N log N) for the normalised Fourier transform in a well-conditioned model (arXiv 1403.1307, abstract read)
Bit growth: with integer input of magnitude at most M the output magnitude is at most N*M, attained for the constant input (N = 1024, M = 255 gives 261120, 18 bits), so m extra bits are needed
Sequency-ordered fast transform: compute the natural-order FWHT and permute the outputs with s -> brev(gray(s)) (an N-element index permutation, no arithmetic)
Yates algorithm: the classical 2**k factorial-design analysis (sums and differences of adjacent pairs in k passes) is the FWHT with output in natural (Yates standard) order
Two-dimensional WHT: apply the 1D transform to all rows and then all columns (H_R kron H_C), costing N_r*N_c*(log2(N_r) + log2(N_c)) additions
Cost of dense Kronecker kernel: for N = 2**a*h the transform with a Sylvester factor and a dense h x h kernel costs N*(a + h - 1) additions (verified for N = 96, a = 3, h = 12: 1344 against 9120 naive)
Block-wise partial transform: applying only the first b of m stages transforms every block of 2**b consecutive entries independently at cost N*b additions (a block-diagonal orthogonal matrix)

Pruned and Structured-Input Variants:

Pruned output (first 2**j coefficients): fold the high index part first with N - 2**j additions and then transform the folded vector of length 2**j, for a total of N - 2**j + j*2**j additions; verified for N = 1024, j = 4 (1072 additions)
Input supported on the first 2**j entries: only the 2**j-point transform is needed (cost j*2**j) and the full spectrum is that transform tiled N/2**j times; verified
Zero padding: appending N zeros to x of length N gives a transform of length 2N whose entries are the length-N transform repeated twice (the 2N-point WHT of (x,0) equals (X, X) in natural order)
Subsampling in index: the half-length WHT of the even-indexed samples y[n'] = x[2n'] is Y[k'] = (X[2k'] + X[2k'+1])/2, the dyadic analogue of aliasing
Single coefficient: X[k] costs N-1 additions by direct summation; computing a handful of coefficients is cheaper than the full FWHT only when their number is below log2(N)

Numerical Behaviour:

Exactness: integer inputs give exact integer outputs for N*M < 2**53 in double precision or 2**24 in single precision; no rounding occurs
Rounding error bound: in floating point with unit roundoff u the computed FWHT satisfies \|X_hat[k] - X[k]\| <= gamma_m*sum_n \|x[n]\| with gamma_m = m*u/(1 - m*u); checked at N = 256 (measured 4.9e-15 against the bound 1.1e-13)
Backward-error view: each output is a sum of N terms formed by m additions, so the error of the fast transform grows like m*u (versus N*u for naive summation)
Condition number: H_N/sqrt(N) is orthogonal, so the transform is perfectly conditioned in the 2-norm and relative errors do not amplify
Fault-tolerance checks: the identities X[0] = sum x, sum_k X[k] = N*x[0] and the parity X[k] = X[0] mod 2 for integer data detect single-error faults at cost O(N)
Parseval check for validation: sum X[k]**2 = N*sum x[n]**2 and a second application returns N*x exactly

Properties (Dyadic Group Structure):

Linearity: WHT(a*x + b*y) = a*X + b*Y
Dyadic shift theorem: if y[n] = x[n XOR a] then Y[k] = (-1)**<k,a>*X[k]; the shift is in the group Z_2**m, not the cyclic shift (verified for N = 32)
Modulation theorem: if y[n] = (-1)**<b,n>*x[n] then Y[k] = X[k XOR b] (verified)
Dyadic convolution: (x * y)[n] = sum_j x[j]*y[n XOR j]; WHT(x * y)[k] = X[k]*Y[k] (verified for N = 32)
Dyadic correlation: r_xy[n] = sum_j x[j]*y[j XOR n] equals the dyadic convolution (since XOR is its own inverse and symmetric), so WHT(r_xy) = X[k]*Y[k] and no conjugation arises
Dyadic autocorrelation theorem (Wiener-Khinchin): r_xx[n] = sum_j x[j]*x[j XOR n] has WHT X[k]**2 (the Walsh power spectrum)
Multiplication theorem: WHT(x.y)[k] = (1/N)*sum_j X[j]*Y[k XOR j] (verified for N = 32)
Parseval and Plancherel: sum_n x[n]*y[n] = (1/N)*sum_k X[k]*Y[k] and sum x**2 = (1/N)*sum X**2 (verified for N up to 1024)
Convolution cost: a dyadic convolution of two length-N sequences costs 3*N*log2(N) + N operations by the WHT against N**2 directly
Ring isomorphism: the group algebra R[Z_2**m] with dyadic convolution is isomorphic to R**N with pointwise product via the WHT
Ordinary cyclic shift is not diagonalised: for a cyclic shift of x the magnitudes \|X[k]\| change in general (verified at N = 32), so the Walsh power spectrum is invariant under dyadic but not cyclic shifts
Poisson summation on Z_2**m: for a subspace U with annihilator U-perp, sum_(u in U) x[u] = (1/\|U-perp\|)*sum_(a in U-perp) X[a]; verified for \|U\| = 4, \|U-perp\| = 16 at N = 64
Index scaling by an invertible GF(2) matrix A: if y[n] = x[A*n] then Y[k] = X[A**(-T)*k]; the WHT is covariant with the general linear group GL(m,2)
Product structure: for x = u kron v of lengths 2**a and 2**b, X = U kron V (the transform of a tensor product is the tensor product of the transforms)
Direct sum rule: for f(x,y) = g(x) + h(y) over disjoint variables the Boolean spectrum factorises, W_f(a,b) = W_g(a)*W_h(b) (verified, see Boolean-function part)
Dyadic block-constant input: if x[n] depends only on the high m-b bits of n then X[k] = 0 unless the low b bits of k vanish, so X has at most N/2**b nonzeros
Symmetric functions and Krawtchouk polynomials: if x[n] = g(popcount(n)) then X[k] = sum_(w=0..m) g(w)*K_w(popcount(k)) with K_w(t) = sum_i (-1)**i*C(t,i)*C(m-t,w-i)
Krawtchouk orthogonality: sum_w C(m,w)*K_i(w)*K_j(w) = 2**m*C(m,i)*delta_ij and C(m,j)*K_i(j) = C(m,i)*K_j(i) (verified for m = 6)
Eigenstructure of the Sylvester matrix: H_N has the two eigenvalues +sqrt(N) and -sqrt(N), each of multiplicity N/2 for N >= 2 (trace 0 and H_N**2 = N*I)
Eigenvectors of H_2: (1+sqrt(2), 1) for +sqrt(2) and (1-sqrt(2), 1) for -sqrt(2); Kronecker products of these are eigenvectors of H_N with eigenvalue (+-sqrt(2))**m given by the product of the chosen signs
Spectrum of dyadic convolution operators: the matrix C_x = (x[n XOR j]) is symmetric with eigenvalues X[k] and eigenvectors the Walsh functions, so C_x = (1/N)*H_N*diag(X)*H_N
Dyadic circulant matrices: matrices indexed by Z_2**m of the form (x[i XOR j]) form a commutative algebra diagonalised by H_N, the XOR analogue of circulants
Hadamard transform of a probability distribution: for a distribution p on Z_2**m the WHT p_hat[k] = E[(-1)**<k,X>] is the vector of parity biases; the bits are t-wise independent and unbiased iff p_hat[k] = 0 for 1 <= popcount(k) <= t

Walsh and DFT Relations:

WHT equals the DFT of size 2: the 1D DFT of size 2 is H_2; the WHT is not the DFT of length N, they agree only at N = 2
Walsh functions versus sinusoids: both systems are complete orthonormal in L2[0,1); Walsh functions take only values +-1 and are the characters of Z_2**infty

Operation Count Table:

| N = 2**m | additions: fast WHT N*m, naive N*(N-1), Haar 2*(N-1) and bits of growth m |
|---|---|
| N = 2 (m = 1) | fast WHT 2, naive 2, Haar 2, ratio naive/fast 1.00, output needs 1 extra bits |
| N = 4 (m = 2) | fast WHT 8, naive 12, Haar 6, ratio naive/fast 1.50, output needs 2 extra bits |
| N = 8 (m = 3) | fast WHT 24, naive 56, Haar 14, ratio naive/fast 2.33, output needs 3 extra bits |
| N = 16 (m = 4) | fast WHT 64, naive 240, Haar 30, ratio naive/fast 3.75, output needs 4 extra bits |
| N = 32 (m = 5) | fast WHT 160, naive 992, Haar 62, ratio naive/fast 6.20, output needs 5 extra bits |
| N = 64 (m = 6) | fast WHT 384, naive 4032, Haar 126, ratio naive/fast 10.50, output needs 6 extra bits |
| N = 128 (m = 7) | fast WHT 896, naive 16256, Haar 254, ratio naive/fast 18.14, output needs 7 extra bits |
| N = 256 (m = 8) | fast WHT 2048, naive 65280, Haar 510, ratio naive/fast 31.88, output needs 8 extra bits |
| N = 512 (m = 9) | fast WHT 4608, naive 261632, Haar 1022, ratio naive/fast 56.78, output needs 9 extra bits |
| N = 1024 (m = 10) | fast WHT 10240, naive 1047552, Haar 2046, ratio naive/fast 102.30, output needs 10 extra bits |
| N = 2048 (m = 11) | fast WHT 22528, naive 4192256, Haar 4094, ratio naive/fast 186.09, output needs 11 extra bits |
| N = 4096 (m = 12) | fast WHT 49152, naive 16773120, Haar 8190, ratio naive/fast 341.25, output needs 12 extra bits |


==================== PART 4 DYADIC ANALYSIS: DYADIC AND GIBBS DERIVATIVES, DYADIC GROUP, SOBOLEV SPACES ====================

Dyadic Group and Dyadic Addition:

Dyadic addition: for x = sum x_j*2**(-j-1) and y = sum y_j*2**(-j-1) in [0,1), x XOR y = sum ((x_j + y_j) mod 2)*2**(-j-1); the group ([0,1), XOR) is isomorphic to the Cantor group
Dyadic group on indices: the discrete analogue is Z_2**m with bitwise XOR; the group elements are m-bit strings and each element is its own inverse
Dyadic norm: for x in the Cantor group the Vilenkin-type norm is \|x\| = sum_(k>=1) x_k*2**(-k) in [0,1], which maps the Cantor group to the unit interval
Dyadic translation: tau_a f(x) = f(x XOR a); translations commute with the dyadic derivative and are diagonalised by the Walsh functions with multipliers W_k(a)
Dyadic continuity: f is dyadically continuous when f(x XOR a) -> f(x) as \|a\| -> 0; the space C_XOR[0,1] is the closure of dyadic step functions in the sup norm
Dyadic modulus of continuity: omega(f, 2**(-n))_p = sup over \|a\| < 2**(-n) of \|tau_a f - f\|_p

Dyadic (Gibbs) Derivative:

Pointwise dyadic derivative: f**[1](x) = lim_(m->inf) sum_(j=0..m-1) 2**(j-1)*(f(x) - f(x XOR 2**(-j-1))) when the limit exists (Butzer and Wagner)
Higher dyadic derivatives: f**[r] = (f**[r-1])**[1]
Strong dyadic derivative: the limit taken in the norm of L**p, 1 <= p <= inf, or of the dyadically continuous functions
Dyadic derivative on a grid: on N = 2**m points with t = grid index the discretised operator is (Df)[t] = sum_(j=0..m-1) 2**(j-1)*(f[t] - f[t XOR 2**(m-1-j)])
Eigenfunctions of the dyadic derivative: D W_k = k*W_k for the Paley-numbered Walsh functions, and D**r W_k = k**r*W_k; verified exactly for N = 2**m, m <= 7, all k
Eigenvalues in sequency order: the sequency-s Walsh function is an eigenvector of D with eigenvalue gray(s) = s XOR (s >> 1); verified for N = 32
Dyadic derivative annihilates exactly the constants: D f = 0 iff f is constant (the eigenvalue is 0 only for k = 0)
Walsh-Fourier multiplier: the Walsh-Fourier transform of D f is k*f_hat(k), i.e. D multiplies the k-th coefficient by the character norm k (Wikipedia, dyadic derivative)
Dyadic differentiation as dyadic convolution: D f = d * f with kernel d[0] = (N-1)/2 and d[2**(m-1-j)] = -2**(j-1) for j = 0..m-1, zero elsewhere (verified: for N = 8, d = (7/2, -2, -1, 0, -1/2, 0, 0, 0))
Dyadic differentiation matrix: D = (1/N)*P*diag(0,1,...,N-1)*P with P the Paley-ordered Walsh matrix; it is symmetric, positive semidefinite and depends only on the XOR of its indices (D[a][b] = d[a XOR b])
Dyadic derivative matrix N = 4: D = [[3/2, -1, -1/2, 0], [-1, 3/2, 0, -1/2], [-1/2, 0, 3/2, -1], [0, -1/2, -1, 3/2]]
Dyadic derivative matrix N = 8 first row: (7/2, -2, -1, 0, -1/2, 0, 0, 0)
Dyadic derivative of a step: for g = 3 on [0,1/4) and -1 on [1/4,1), g**[1] = 6 on [0,1/4), -4 on [1/4,1/2), -2 on [1/2,3/4), 0 on [3/4,1) (Wikipedia example, reproduced on the N = 8 grid)
Dyadic derivative of the half indicator on N = 8: for f = 1 on the first four points and 0 elsewhere, Df = 1/2 on the first four points and -1/2 on the others
Dyadic derivative of the delta on N = 8: for the unit impulse at 0, Df = d, the kernel (7/2, -2, -1, 0, -1/2, 0, 0, 0)
Dyadic derivative of a ramp on N = 8: for f[t] = t, Df = (-6, -2, -2, 2, -2, 2, 2, 6)
Commutation with translation: D(tau_a f) = tau_a(D f) for every dyadic translation a (verified for N = 32)
Skvorcov-Wade theorem: if f is continuous on [0,1) and f**[1] exists at all but countably many points then f is constant
Characterisation of dyadically differentiable bounded functions: a bounded function with countably many jump discontinuities having finitely many cluster points is pointwise dyadically differentiable off a countable set iff it is piecewise constant
Dyadic integration: there is a dyadic integral operator inverse to D on mean-zero functions, the analogue of the fundamental theorem of calculus; on the grid it is I = (1/N)*P*diag(0,1,1/2,...,1/(N-1))*P
Gibbs derivative and Walsh-Fourier series: f**[1] has Walsh coefficients k*f_hat(k); finiteness in L2 holds iff sum k**2*\|f_hat(k)\|**2 < inf (dyadic Sobolev space H**1)
Dyadic Laplacian: D**2 has eigenvalues k**2; the dyadic heat equation u_t = -D u has solution u = sum f_hat(k)*exp(-k*t)*W_k
Hypercube adjacency operator: the nearest-neighbour adjacency operator on Z_2**m has eigenvalue m - 2*popcount(k) on W_k (verified for m = 5), a different operator from the dyadic derivative which weights bit j by 2**j

==================== PART 5 HAAR, SLANT, HYBRID AND SHIFT-INVARIANT TRANSFORMS, VILENKIN-CHRESTENSON CHARACTERS ====================

Haar Functions and the Haar System:

Haar mother wavelet: psi(t) = 1 on [0,1/2), -1 on [1/2,1), 0 elsewhere; scaling function phi(t) = 1 on [0,1), 0 elsewhere (Haar 1909)
Haar functions: psi_(n,k)(t) = 2**(n/2)*psi(2**n*t - k), supported on I_(n,k) = [k*2**(-n), (k+1)*2**(-n)), with integral 0 and L2 norm 1
Haar orthogonality: the inner product of psi_(n1,k1) and psi_(n2,k2) is delta_(n1 n2)*delta_(k1 k2), because two dyadic supports are disjoint or nested and the smaller sits in a constant part of the larger
Haar basis: the Haar functions psi_(n,k) with n, k in Z form an orthonormal basis of L2(R); on [0,1) the constant 1 together with psi_(n,k), n >= 0, 0 <= k < 2**n is an orthonormal basis of L2[0,1)
Haar two-scale relations: phi(t) = phi(2t) + phi(2t-1) and psi(t) = phi(2t) - phi(2t-1); the scaling filter is h = (1/sqrt(2), 1/sqrt(2)) and the wavelet filter g = (1/sqrt(2), -1/sqrt(2))
Haar multiresolution: V_j = piecewise constant functions on dyadic intervals of length 2**(-j); the Haar functions of level j span V_(j+1) minus V_j
Haar and martingales: E[f \| F_(j+1)] - E[f \| F_j] = sum_k <f, psi_(j,k)>*psi_(j,k) for the dyadic filtration F_j, so Haar coefficients are the martingale differences of f
Haar and Walsh: Haar functions are localised in time and not shift-structured; Walsh functions of Paley index 2**j .. 2**(j+1)-1 span exactly the same space as the level-j Haar functions (verified for N = 16 and N = 64)
Haar as Daubechies db1: the Haar wavelet is the Daubechies orthogonal wavelet with one vanishing moment and filter length 2; it is the only compactly supported symmetric orthogonal wavelet (Daubechies); see the DWT catalog T08 for general wavelet filters
Haar vanishing moments: psi has exactly one vanishing moment (integral of psi = 0, integral of t*psi nonzero), so Haar approximation of a Lipschitz function converges with order 1
Haar coefficient decay: for f Holder alpha with constant L (0 < alpha <= 1), \|<f, psi_(j,k)>\| <= L*2**(-j*(alpha + 1/2))
Haar as Schauder basis: the Haar system is a Schauder basis of L**p[0,1) for 1 <= p < inf and of C[0,1] (with suitable ordering); it is unconditional in L**p for 1 < p < inf, unlike the Walsh system
Haar system is not shift-invariant: translating a signal by one sample changes the Haar coefficients non-trivially, which motivates the undecimated (stationary) Haar transform

Haar Matrix and Fast Haar Transform:

Haar matrix of order N = 2**m: the first row is all ones, followed by the rows of level j = 0..m-1 with entries +1 on the first half and -1 on the second half of each of the 2**j dyadic blocks of length N/2**j
Haar row norms: unnormalised level-j rows have squared norm N/2**j and the mean row has squared norm N; normalising multiplies level j by 2**(j/2)/sqrt(N)
Orthonormal Haar entries: row (j,k) has entries +-2**(j/2)/sqrt(N) on its support; for N = 8 the entries are 1/sqrt(8) (mean and level 0), 1/2 (level 1) and 1/sqrt(2) (level 2)
Haar recursion: H_(2N) = [[H_N kron (1,1)], [sqrt(N)*I_N kron (1,-1)]] for the orthonormal matrices (the first block gives the coarse rows, the second the finest-level rows)
Haar sparsity: the Haar matrix of order N has exactly N*(m+1) nonzero entries (verified at N = 64: 448), against N**2 for a dense matrix
Fast Haar transform (pyramid algorithm): repeatedly replace the current vector a of length L by sums a[2i] + a[2i+1] (kept) and differences a[2i] - a[2i+1] (stored as details), halving L until 1; the output order is mean, level 0, level 1, ... , level m-1
Fast Haar count: the pyramid uses N/2 + N/4 + ... + 1 = N - 1 butterflies, i.e. exactly 2*(N-1) additions, O(N) (verified for m = 1..11), against N*log2(N) for the WHT
Fast Haar normalisation: orthonormal scaling costs N multiplications (one constant per output, since the scale depends only on the level), so the Haar transform is O(N) overall
Inverse fast Haar: reverse the pyramid, a[2i] = (s_i + d_i)/2 and a[2i+1] = (s_i - d_i)/2 in the unnormalised convention (2*(N-1) additions plus shifts)
Haar transform of a block-constant signal: a signal constant on dyadic blocks of length 2**b has zero Haar coefficients at all levels j >= m - b (only the m - b coarsest detail levels and the mean can be nonzero)
Haar approximation: keeping the K largest Haar coefficients gives the best K-term approximation in the orthonormal basis, with error equal to the energy of the discarded coefficients (Parseval)
Integer Haar (S-transform): d = a - b, s = b + floor(d/2) (so s = floor((a+b)/2)) is a bijection on pairs of integers with inverse b = s - floor(d/2), a = b + d; verified for \|a\|, \|b\| <= 20; used for lossless integer wavelet coding
Undecimated Haar transform: skipping the downsampling keeps N coefficients per level, cost 2*N*m additions, and restores translation invariance at the price of redundancy m+1

Haar Wavelet Packets and Walsh:

Haar packet tree: splitting every node, not only the low-pass branch, with (sum, difference) of adjacent pairs gives a binary tree whose depth-m leaves are N single coefficients
Haar packets reach the Walsh basis: the full depth-m Haar wavelet packet tree (sum branch first) produces exactly the Paley-ordered Walsh matrix, packet leaf i = natural row brev(i); verified for N = 16
Best-basis search: the Coifman-Wickerhauser algorithm picks the cheapest basis among all admissible subtrees (Haar, Walsh and all hybrids between) in O(N log N) operations by bottom-up comparison of an additive cost such as the l1 norm or entropy
Number of packet bases: a full binary packet tree of depth d has B_d admissible bases with B_(d+1) = 1 + B_d**2 and B_0 = 1 (1, 2, 5, 26, 677 for d = 0..4), double-exponential in d, while best-basis dynamic programming is linear in the tree size
Hybrid Haar-Hadamard transform: apply r levels of the Haar pyramid and then a WHT of size N/2**r on the approximation block while keeping the detail blocks; this is an orthogonal transform interpolating between Haar (r = m) and the WHT (r = 0)
Hybrid cost: the r-level Haar-then-WHT transform uses 2*(N - N/2**r) + (N/2**r)*(m - r) additions (verified for N = 8, 32, 64 and all r)
Hybrid orthogonality: the rows of the Haar-then-WHT hybrid are mutually orthogonal for every r (verified exactly), with the same row norms as the Haar and Walsh rows combined
Hybrid naming caution: the literature uses the names Walsh-Haar and Hadamard-Haar for several related hybrid transforms; the definition above fixes the one used here and is not claimed to be the unique literature definition

Shift-Invariant Variants:

Rapid transform: apply to the vector a of length N = 2**m, m times, the stage b[2i] = \|a[i] + a[i + N/2]\| and b[2i+1] = \|a[i] - a[i + N/2]\| (butterfly on halves, outputs interleaved); the result is invariant under every cyclic shift of the input; verified for N = 2..128 on random integer vectors (Reitboeck and Brody)
Rapid transform versus WHT power spectrum: the rapid transform is cyclic-shift invariant while the Walsh power spectrum is only dyadic-shift invariant, at the price of the absolute values making the transform nonlinear and non-invertible
Walsh power spectrum invariance: \|X[k]\|**2 is unchanged under x[n] -> x[n XOR a] and under sign flip of x, but not under the cyclic shift (verified)

Slant Transform:

Slant transform: an orthonormal transform whose first basis vector is constant, whose second basis vector is a linear ramp (a slant), and whose remaining vectors are sign-structured to follow image brightness ramps (Enomoto-Shibata and Pratt-Chen-Welch)
Slant matrix S_2: (1/sqrt(2))*[[1, 1], [1, -1]]
Slant matrix S_4: rows (1, 1, 1, 1)/2, (3, 1, -1, -3)/(2*sqrt(5)), (1, -1, -1, 1)/2, (1, -3, 3, -1)/(2*sqrt(5)); orthonormal (verified)
Slant recursion: S_(2N) = (1/sqrt(2))*M_(2N)*diag(S_N, S_N) where M_(2N) has rows (1, 0 \| 1, 0), (a, b, 0 \| -a, b, 0), (0, I_(N-2) \| 0, I_(N-2)), (0, 1, 0 \| 0, -1, 0), (-b, a, 0 \| b, a, 0), (0, I_(N-2) \| 0, -I_(N-2)) in blocks of width N, and a_(2N) = sqrt(3*N**2/(4*N**2-1)), b_(2N) = sqrt((N**2-1)/(4*N**2-1)), a**2 + b**2 = 1
Slant orthonormality: the recursion yields an orthonormal matrix for every N = 2**m (maximum entry deviation below 1.3e-15 for N up to 64)
Slant property: the second row of S_N has equally spaced entries for every N = 2**m up to 64 (verified), and the first row is constant
Slant sequency structure: the rows of S_8 and S_16 produced by the recursion have distinct numbers of sign changes covering 0..N-1 (for N = 8 in the order 0, 1, 4, 7, 2, 3, 5, 6); a row permutation gives sequency order
Slant constants: a_4 = 2/sqrt(5), b_4 = 1/sqrt(5); a_(2N) -> sqrt(3)/2 and b_(2N) -> 1/2 as N -> inf
Slant fast algorithm: each recursion level is a sparse matrix with a bounded number of nonzeros per row, so the transform costs O(N log N)
Slant versus Walsh: both are fast sign-structured orthogonal transforms; the slant adds the ramp vector that Walsh functions lack, improving energy compaction for ramp-like blocks

Vilenkin-Chrestenson and Generalised Walsh Characters:

Characters of Z_p**m: chi_k(x) = exp(2*pi*i*(k_0*x_0 + ... + k_(m-1)*x_(m-1))/p) for k, x with p-ary digits; p = 2 gives (-1)**<k,x>
Vilenkin-Chrestenson (Chrestenson) matrix: C_(p**m) = F_p kron ... kron F_p (m factors) with F_p[a][b] = exp(2*pi*i*a*b/p), unitary after division by sqrt(p**m); verified for p = 3, 4, 5 and m = 2
Ternary case: for p = 3 let w = exp(2*pi*i/3); F_3 = [[1, 1, 1], [1, w, w**2], [1, w**2, w]]
Chrestenson transform: X[k] = sum_(n in Z_p**m) x[n]*exp(-2*pi*i*<k,n>/p) with the DFT sign convention; the inverse is the same sum with the conjugate kernel divided by p**m
Vilenkin radix systems: for radices alpha_1, alpha_2, ... >= 2 the characters of prod_k Z/alpha_k Z are finite products of the generalised Rademacher functions rho_k(x) = exp(2*pi*i*x_k/alpha_k); mixed-radix transform matrices are Kronecker products of DFT matrices of the radices
Fast Chrestenson algorithm: m stages, each applying N/p dense p x p DFT kernels, so m*N*p complex multiply-adds with dense kernels (against N**2); for p = 2 it reduces to the multiplication-free FWHT
Z_4 versus Z_2**2: the matrix F_4 kron F_4 (characters of Z_4**2, entries 1, i, -1, -i) is a complex Hadamard matrix BH(16,4), different from the real Sylvester matrix H_16 (characters of Z_2**4)
Chrestenson entries: every entry of C_(p**m) is a p-th root of unity; all entry moduli equal 1 (verified)
Group algebra view: the Chrestenson transform diagonalises convolution over the abelian group Z_p**m (the generalised dyadic convolution x * y [n] = sum_j x[j]*y[n - j] digitwise mod p)
Multidimensional DFT relation: the Chrestenson transform is the m-dimensional DFT of size p x p x ... x p, not the DFT of length p**m (see the DFT and N-dimensional DFT catalogs)

Haar Matrix of Order 8 (Unnormalised Rows):

| row | entries (rows are mutually orthogonal, squared norm 8 / 2**level) |
|---|---|
| mean | +1 +1 +1 +1 +1 +1 +1 +1 | 
| level 0, shift 0 | +1 +1 +1 +1 -1 -1 -1 -1 | 
| level 1, shift 0 | +1 +1 -1 -1  0  0  0  0 | 
| level 1, shift 1 |  0  0  0  0 +1 +1 -1 -1 | 
| level 2, shift 0 | +1 -1  0  0  0  0  0  0 | 
| level 2, shift 1 |  0  0 +1 -1  0  0  0  0 | 
| level 2, shift 2 |  0  0  0  0 +1 -1  0  0 | 
| level 2, shift 3 |  0  0  0  0  0  0 +1 -1 | 

Slant Transform Recursion Constants:

| size 2N of the new matrix | a_(2N) = sqrt(3*N**2/(4*N**2-1)) and b_(2N) = sqrt((N**2-1)/(4*N**2-1)) |
|---|---|
| 2N = 4 (N = 2) | a = 0.8944271910, b = 0.4472135955, a**2 + b**2 = 1.0000000000, a**2 = 12/15 |
| 2N = 8 (N = 4) | a = 0.8728715609, b = 0.4879500365, a**2 + b**2 = 1.0000000000, a**2 = 48/63 |
| 2N = 16 (N = 8) | a = 0.8677218313, b = 0.4970501217, a**2 + b**2 = 1.0000000000, a**2 = 192/255 |
| 2N = 32 (N = 16) | a = 0.8664485777, b = 0.4992663239, a**2 + b**2 = 1.0000000000, a**2 = 768/1023 |
| 2N = 64 (N = 32) | a = 0.8661311391, b = 0.4998168163, a**2 + b**2 = 1.0000000000, a**2 = 3072/4095 |

