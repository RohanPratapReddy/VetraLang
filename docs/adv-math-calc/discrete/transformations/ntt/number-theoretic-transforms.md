Scope: Number-theoretic and finite-field transforms and their inverses: NTT/INTT over Z_p and Z_m (definition, principal roots of unity, existence conditions N | p - 1, convolution theorem and exactness ranges, cyclic/negacyclic/weighted variants), generated and verified tables of NTT primes k*2**n + 1 with primitive roots, two-adicity and maximum lengths, Fermat/Mersenne/Solinas/Goldilocks/BabyBear moduli and folding reductions, Montgomery/Barrett/Shoup/Harvey lazy reductions with exact bounds, Cooley-Tukey and Gentleman-Sande butterflies with twiddle layouts and merged negacyclic transforms, Schonhage-Strassen and the Furer/Harvey-van der Hoeven asymptotics, CRT multi-prime convolution with exact prime counts, Kronecker substitution, big-integer and polynomial multiplication thresholds, series inversion/division/multipoint evaluation/interpolation/Taylor shift, finite-field Fourier transforms over GF(q) and GF(p**m) with cyclotomic cosets, Reed-Solomon and BCH decoding by the transform (Blahut) and Berlekamp-Massey, character transforms on finite abelian groups, Gauss and Ramanujan sums, lattice cryptography (Kyber, Dilithium, NewHope, incomplete NTT), zk-SNARK scalar fields, hardware/four-step facts, worked test vectors, and a fallback part (Bluestein/Rader/Good-Thomas over Z_p, truncated and pruned NTT, floating-point FFT integer convolution with measured limb sizes, arbitrary-modulus and mod-2**64 convolution, overflow detection and certification). Every table value and identity marked machine-checked was verified by exact-integer pure-Python computation.

==================== DEFINITIONS, ROOTS OF UNITY AND EXISTENCE CONDITIONS ====================


Definition of the NTT and INTT over a commutative ring R:

NTT definition: A[k] = sum_(j=0..N-1) a[j]*w**(j*k) in R for k = 0..N-1, where w in R is a principal N-th root of unity (w**N = 1 and sum_(j=0..N-1) w**(j*k) = 0 for 0 < k < N); it is the DFT with e**(2*pi*i/N) replaced by w (sign convention of the exponent is a choice; this catalog uses +, the complex DFT catalog T01 uses e**(-2*pi*i*j*k/N))
INTT definition: a[j] = N**(-1) * sum_(k=0..N-1) A[k]*w**(-j*k) in R; requires N to be a unit in R (for R = Z_p: p does not divide N, automatic when N divides p - 1 and N < p)
Principal root of unity (Agarwal-Burrus): w in R is a principal N-th root iff w**N = 1 and sum_(j=0..N-1) w**(j*k) = 0 for every 0 < k < N; every principal root is primitive, and in an integral domain (a field) every primitive N-th root is principal (machine-checked in Z_m for odd m <= 89, N <= 12)
Principal-root criterion in Z_m: for N a unit mod m: w is a principal N-th root of unity in Z_m iff w**N = 1 (mod m) and gcd(w**(N/q) - 1, m) = 1 for every prime q dividing N (machine-checked against the sum definition for all odd m <= 89, N <= 12)
NTT is a ring isomorphism: if R = Z_p, N divides p - 1, w primitive: R[x]/(x**N - 1) ~ R**N by f(x) -> (f(w**k))_(k=0..N-1) (Chinese remainder theorem for x**N - 1 = prod_(k)(x - w**k)); the NTT is this evaluation map and pointwise product is multiplication of residues
NTT matrix: F_N = (w**(j*k))_(j,k=0..N-1) is a Vandermonde matrix on the nodes 1, w, ..., w**(N-1); F_N * conj-version F_N' with w -> w**(-1) equals N*I, so F_N**(-1) = N**(-1)*F_N'; F_N**2 = N * (index reversal j -> -j mod N)
Squared transform: applying the forward NTT twice gives NTT(NTT(a))[j] = N*a[(-j) mod N] (machine-checked for p = 998244353, N = 16)
Orthogonality of columns: sum_(k=0..N-1) w**(k*(j-l)) = N if j = l (mod N) else 0 in Z_p (N \| p - 1 and w primitive; checked for p in {17, 97, 257}, every divisor N <= 64 of p - 1)
Uniqueness of the transform pair: for fixed N and fixed primitive w the NTT is a bijection on Z_p**N; changing w to another primitive N-th root w**s (gcd(s,N) = 1) permutes the output by k -> s*k mod N
Inverse by reversal: INTT(A)[j] = N**(-1) * NTT(A)[(-j) mod N] with the same forward root w (the usual way to reuse one forward routine)

Existence of N-th roots of unity in Z_p:

Primitive N-th root exists in Z_p iff N divides p - 1: for p prime and gcd(N,p) = 1: Z_p* is cyclic of order p - 1, so an element of exact order N exists iff N \| p - 1; the number of such elements is phi(N) (machine-checked for all primes p < 120 and all N < p)
Construction from a primitive root: if g is a primitive root of p and N \| p - 1 then w = g**((p-1)/N) mod p is a primitive N-th root; all primitive N-th roots are w**s with gcd(s,N) = 1
Power-of-two lengths: N = 2**s is a valid length iff 2**s \| p - 1, i.e. s <= v2(p - 1) (two-adicity); then w_(2**s) = g**((p-1)/2**s) and w_(2**s)**(2**(s-1)) = -1
Square-root chain: if w is a primitive 2**s-th root then w**2 is a primitive 2**(s-1)-th root; one stored root of the maximal order gives every smaller power-of-two length by repeated squaring
Primes with a given length: for a given N the primes admitting a length-N NTT are exactly the primes p = 1 (mod N); by Dirichlet there are infinitely many, the smallest is p = k*N + 1 with the smallest k making it prime (Linnik: p <= N**L for an absolute L)
Form p = k*2**n + 1 (Proth form): for odd k < 2**n a number p = k*2**n + 1 is prime iff a**((p-1)/2) = -1 (mod p) for some a (Proth's theorem); every such prime supports power-of-two lengths up to 2**n
Existence of a non-prime modulus transform: Z_m with m composite supports an N-point NTT with N invertible iff N divides gcd(p_1 - 1, ..., p_r - 1) over the prime factors p_i of m (for N coprime to m; machine-checked: the maximum coprime N found by search never fell below that gcd rule for odd m < 200)
Sign convention of the exponent: using w or w**(-1) as the forward root gives the two conjugate transforms; the convolution theorem holds for both; fix w once and use w**(-1) for the inverse
Length N must be invertible: N must be nonzero in R: in Z_p N < p suffices; transform lengths N >= p never occur (N \| p - 1)
Roots of unity of Z_p under Frobenius: the Frobenius is the identity on Z_p so every N-th root of unity w in Z_p satisfies w**p = w; the multiplicative order of p modulo N is 1 exactly when N \| p - 1 (extension fields GF(p**m) are needed otherwise, see the finite-field part)

Convolution theorem and exactness range:

Cyclic convolution theorem over Z_p: NTT(a *cyc b) = NTT(a) .* NTT(b) mod p where (a *cyc b)[n] = sum_(j) a[j]*b[(n-j) mod N] mod p (machine-checked on random inputs, p = 998244353, N = 16)
Linear convolution via cyclic: for len(a) + len(b) - 1 <= N the cyclic convolution of the zero-padded sequences equals the linear convolution mod p; otherwise the tail wraps modulo N
Exactness range over the integers: if a and b have nonnegative integer entries and the true linear convolution coefficients are all < p then the NTT result mod p equals the integer convolution; sufficient: min(len(a),len(b)) * max(a) * max(b) < p
Signed entries: for entries in [-A, A] the true coefficients lie in [-L*A*B, L*A*B] (L = min length); use centered reduction to (-p/2, p/2) and require L*A*B < p/2
Product theorem with correlation: NTT(a star b)[k] = NTT(a)[k] * NTT(b)[(-k) mod N] for the cyclic cross-correlation (a star b)[n] = sum_j a[j+n]*b[j]; equivalently correlate by reversing b before the NTT
Shift theorem: NTT of the cyclic shift a[(j-s) mod N] is w**(s*k)*A[k] (machine-checked)
Reversal theorem: NTT of a[(-j) mod N] is A[(-k) mod N] (machine-checked)
Scalar and pointwise constants: NTT(c*a) = c*NTT(a); NTT(a)[0] = sum a[j] mod p; INTT(A)[0] = N**(-1)*sum A[k] mod p
No Parseval over a finite field: there is no positive-definite inner product on Z_p**N; the algebraic analogue is sum_k A[k]*B[(-k) mod N] = N * sum_j a[j]*b[j] (mod p), checked as a cyclic convolution evaluated at zero
No ordering or sampling meaning: the NTT outputs are values of a polynomial at elements of Z_p, not frequencies; there is no band-limited sampling interpretation and no Gibbs phenomenon, results are exact mod p

Cyclic, negacyclic and weighted (twisted) variants:

Negacyclic convolution: (a *neg b)[n] = sum_(i+j=n) a[i]*b[j] - sum_(i+j=n+N) a[i]*b[j], the product in R[x]/(x**N + 1)
Negacyclic NTT via twisting: with psi a primitive 2N-th root (psi**N = -1) and w = psi**2: A_neg[k] = sum_j a[j]*psi**j * w**(j*k) = sum_j a[j]*psi**(2*j*k + j) = a(psi**(2k+1)); product of negacyclic residues is pointwise at the odd powers of psi (machine-checked N = 8, p = 998244353)
Negacyclic inverse: a[j] = N**(-1)*psi**(-j) * sum_k A[k]*w**(-j*k); the pre-weights psi**j and post-weights psi**(-j) are the only extra work (2N multiplications) over the cyclic NTT
Weighted convolution x**N - t: for t = s**N a perfect N-th power with s invertible, R[x]/(x**N - t) ~ R[x]/(x**N - 1) by x -> s*x; the transform of a is the NTT of (a[j]*s**j); t = -1 gives the negacyclic case, N \| p - 1 not required (only 2N \| p - 1)
Existence for the negacyclic case: a power-of-two length-N negacyclic NTT over Z_p needs 2N \| p - 1; x**N + 1 splits completely into linear factors x - psi**(2k+1) iff 2N \| p - 1
Factorisation of x**N - 1 and x**N + 1: over Z_p x**N - 1 = prod_(k)(x - w**k) when N \| p - 1; x**N + 1 = prod_(k)(x - psi**(2k+1)) when 2N \| p - 1; if only N \| p - 1 (not 2N), x**N + 1 factors into quadratics (N a power of two, p = 1 mod N): x**N + 1 = prod_(k=0..N/2-1)(x**2 - w**(2k+1)) with w a primitive N-th root, the incomplete NTT
Cyclotomic factorisation x**N - 1 = prod_(d\|N) Phi_d(x): each Phi_d splits over Z_p into phi(d)/ord_d(p) irreducible factors of degree ord_d(p) (the multiplicative order of p mod d) when p does not divide d; NTT-friendliness is the case ord_d(p) = 1 for all d \| N
Truncated cyclic reduction: for polynomials of degrees da and db the product mod x**N - 1 is exact (no wrap) iff da + db < N; truncating the transform length to the product degree + 1 is the truncated NTT (see the fallback part)
Right-angle convolution (right-angle NTT): for the product mod x**N - 1 and mod x**N + 1 at once (together: mod x**(2N) - 1) the splitting a(x) = a0(x) + x**N a1(x) -> a0 + a1 (cyclic), a0 - a1 (negacyclic) costs N additions; used by Schonhage-Strassen and by truncated-FFT multiplication

==================== PRIME TABLES: NTT-FRIENDLY MODULI, PRIMITIVE ROOTS AND MAXIMUM LENGTHS (GENERATED AND VERIFIED BY COMPUTATION) ====================


Standard NTT primes (each p verified prime by deterministic Miller-Rabin, g verified by the order test against the factorisation of p - 1, the 2**v-th root verified to have order exactly 2**v):

| modulus p | factorisation, smallest primitive root, two-adicity and maximum length |
|---|---|
| **Named moduli in common use** | |
| 3 | p - 1 = 2; smallest primitive root 2; two-adicity 1; p = 1*2**1 + 1; max power-of-two length 2**1; 2 bits |
| 5 | p - 1 = 2**2; smallest primitive root 2; two-adicity 2; p = 1*2**2 + 1; max power-of-two length 2**2; 3 bits |
| 17 | p - 1 = 2**4; smallest primitive root 3; two-adicity 4; p = 1*2**4 + 1; max power-of-two length 2**4; 5 bits; Fermat prime F2 |
| 97 | p - 1 = 2**5*3; smallest primitive root 5; two-adicity 5; p = 3*2**5 + 1; max power-of-two length 2**5; 7 bits |
| 193 | p - 1 = 2**6*3; smallest primitive root 5; two-adicity 6; p = 3*2**6 + 1; max power-of-two length 2**6; 8 bits |
| 257 | p - 1 = 2**8; smallest primitive root 3; two-adicity 8; p = 1*2**8 + 1; max power-of-two length 2**8; 9 bits; Fermat prime F3 |
| 7681 | p - 1 = 2**9*3*5; smallest primitive root 17; two-adicity 9; p = 15*2**9 + 1; max power-of-two length 2**9; 13 bits |
| 12289 | p - 1 = 2**12*3; smallest primitive root 11; two-adicity 12; p = 3*2**12 + 1; max power-of-two length 2**12; 14 bits; NewHope modulus |
| 40961 | p - 1 = 2**13*5; smallest primitive root 3; two-adicity 13; p = 5*2**13 + 1; max power-of-two length 2**13; 16 bits |
| 65537 | p - 1 = 2**16; smallest primitive root 3; two-adicity 16; p = 1*2**16 + 1; max power-of-two length 2**16; 17 bits; Fermat prime F4 |
| 786433 | p - 1 = 2**18*3; smallest primitive root 10; two-adicity 18; p = 3*2**18 + 1; max power-of-two length 2**18; 20 bits |
| 5767169 | p - 1 = 2**19*11; smallest primitive root 3; two-adicity 19; p = 11*2**19 + 1; max power-of-two length 2**19; 23 bits |
| 7340033 | p - 1 = 2**20*7; smallest primitive root 3; two-adicity 20; p = 7*2**20 + 1; max power-of-two length 2**20; 23 bits; cp-algorithms example, which lists the 2**20-th root 5 |
| 23068673 | p - 1 = 2**21*11; smallest primitive root 3; two-adicity 21; p = 11*2**21 + 1; max power-of-two length 2**21; 25 bits |
| 104857601 | p - 1 = 2**22*5**2; smallest primitive root 3; two-adicity 22; p = 25*2**22 + 1; max power-of-two length 2**22; 27 bits |
| 167772161 | p - 1 = 2**25*5; smallest primitive root 3; two-adicity 25; p = 5*2**25 + 1; max power-of-two length 2**25; 28 bits |
| 469762049 | p - 1 = 2**26*7; smallest primitive root 3; two-adicity 26; p = 7*2**26 + 1; max power-of-two length 2**26; 29 bits |
| 754974721 | p - 1 = 2**24*3**2*5; smallest primitive root 11; two-adicity 24; p = 45*2**24 + 1; max power-of-two length 2**24; 30 bits |
| 998244353 | p - 1 = 2**23*7*17; smallest primitive root 3; two-adicity 23; p = 119*2**23 + 1; max power-of-two length 2**23; 30 bits; most common competitive NTT modulus |
| 1004535809 | p - 1 = 2**21*479; smallest primitive root 3; two-adicity 21; p = 479*2**21 + 1; max power-of-two length 2**21; 30 bits |
| 2013265921 | p - 1 = 2**27*3*5; smallest primitive root 31; two-adicity 27; p = 15*2**27 + 1; max power-of-two length 2**27; 31 bits; BabyBear (15*2**27+1) |
| 2130706433 | p - 1 = 2**24*127; smallest primitive root 3; two-adicity 24; p = 127*2**24 + 1; max power-of-two length 2**24; 31 bits; KoalaBear (127*2**24+1) |
| 2281701377 | p - 1 = 2**27*17; smallest primitive root 3; two-adicity 27; p = 17*2**27 + 1; max power-of-two length 2**27; 32 bits |
| 3221225473 | p - 1 = 2**30*3; smallest primitive root 5; two-adicity 30; p = 3*2**30 + 1; max power-of-two length 2**30; 32 bits; 3*2**30+1 |
| 3489660929 | p - 1 = 2**28*13; smallest primitive root 3; two-adicity 28; p = 13*2**28 + 1; max power-of-two length 2**28; 32 bits |
| 3892314113 | p - 1 = 2**27*29; smallest primitive root 3; two-adicity 27; p = 29*2**27 + 1; max power-of-two length 2**27; 32 bits |
| 4179340454199820289 | p - 1 = 2**57*29; smallest primitive root 3; two-adicity 57; p = 29*2**57 + 1; max power-of-two length 2**57; 62 bits; 29*2**57+1, 62-bit |
| 18446744069414584321 | p - 1 = 2**32*3*5*17*257*65537; smallest primitive root 7; two-adicity 32; p = 4294967295*2**32 + 1; max power-of-two length 2**32; 64 bits; Goldilocks 2**64 - 2**32 + 1 |


Smallest prime of the form k*2**n + 1 for each n (k odd, exhaustive search, n = 1..64):

| n | smallest Proth-form prime |
|---|---|
| **Smallest prime k*2**n + 1** | |
| n = 1 | smallest prime k*2**1 + 1 with k odd: k = 1, p = 3 |
| n = 2 | smallest prime k*2**2 + 1 with k odd: k = 1, p = 5 |
| n = 3 | smallest prime k*2**3 + 1 with k odd: k = 5, p = 41 |
| n = 4 | smallest prime k*2**4 + 1 with k odd: k = 1, p = 17 |
| n = 5 | smallest prime k*2**5 + 1 with k odd: k = 3, p = 97 |
| n = 6 | smallest prime k*2**6 + 1 with k odd: k = 3, p = 193 |
| n = 7 | smallest prime k*2**7 + 1 with k odd: k = 5, p = 641 |
| n = 8 | smallest prime k*2**8 + 1 with k odd: k = 1, p = 257 |
| n = 9 | smallest prime k*2**9 + 1 with k odd: k = 15, p = 7681 |
| n = 10 | smallest prime k*2**10 + 1 with k odd: k = 13, p = 13313 |
| n = 11 | smallest prime k*2**11 + 1 with k odd: k = 9, p = 18433 |
| n = 12 | smallest prime k*2**12 + 1 with k odd: k = 3, p = 12289 |
| n = 13 | smallest prime k*2**13 + 1 with k odd: k = 5, p = 40961 |
| n = 14 | smallest prime k*2**14 + 1 with k odd: k = 7, p = 114689 |
| n = 15 | smallest prime k*2**15 + 1 with k odd: k = 5, p = 163841 |
| n = 16 | smallest prime k*2**16 + 1 with k odd: k = 1, p = 65537 |
| n = 17 | smallest prime k*2**17 + 1 with k odd: k = 9, p = 1179649 |
| n = 18 | smallest prime k*2**18 + 1 with k odd: k = 3, p = 786433 |
| n = 19 | smallest prime k*2**19 + 1 with k odd: k = 11, p = 5767169 |
| n = 20 | smallest prime k*2**20 + 1 with k odd: k = 7, p = 7340033 |
| n = 21 | smallest prime k*2**21 + 1 with k odd: k = 11, p = 23068673 |
| n = 22 | smallest prime k*2**22 + 1 with k odd: k = 25, p = 104857601 |
| n = 23 | smallest prime k*2**23 + 1 with k odd: k = 45, p = 377487361 |
| n = 24 | smallest prime k*2**24 + 1 with k odd: k = 45, p = 754974721 |
| n = 25 | smallest prime k*2**25 + 1 with k odd: k = 5, p = 167772161 |
| n = 26 | smallest prime k*2**26 + 1 with k odd: k = 7, p = 469762049 |
| n = 27 | smallest prime k*2**27 + 1 with k odd: k = 15, p = 2013265921 |
| n = 28 | smallest prime k*2**28 + 1 with k odd: k = 13, p = 3489660929 |
| n = 29 | smallest prime k*2**29 + 1 with k odd: k = 23, p = 12348030977 |
| n = 30 | smallest prime k*2**30 + 1 with k odd: k = 3, p = 3221225473 |
| n = 31 | smallest prime k*2**31 + 1 with k odd: k = 35, p = 75161927681 |
| n = 32 | smallest prime k*2**32 + 1 with k odd: k = 43, p = 184683593729 |
| n = 33 | smallest prime k*2**33 + 1 with k odd: k = 9, p = 77309411329 |
| n = 34 | smallest prime k*2**34 + 1 with k odd: k = 75, p = 1288490188801 |
| n = 35 | smallest prime k*2**35 + 1 with k odd: k = 59, p = 2027224563713 |
| n = 36 | smallest prime k*2**36 + 1 with k odd: k = 3, p = 206158430209 |
| n = 37 | smallest prime k*2**37 + 1 with k odd: k = 15, p = 2061584302081 |
| n = 38 | smallest prime k*2**38 + 1 with k odd: k = 15, p = 4123168604161 |
| n = 39 | smallest prime k*2**39 + 1 with k odd: k = 5, p = 2748779069441 |
| n = 40 | smallest prime k*2**40 + 1 with k odd: k = 27, p = 29686813949953 |
| n = 41 | smallest prime k*2**41 + 1 with k odd: k = 3, p = 6597069766657 |
| n = 42 | smallest prime k*2**42 + 1 with k odd: k = 9, p = 39582418599937 |
| n = 43 | smallest prime k*2**43 + 1 with k odd: k = 9, p = 79164837199873 |
| n = 44 | smallest prime k*2**44 + 1 with k odd: k = 15, p = 263882790666241 |
| n = 45 | smallest prime k*2**45 + 1 with k odd: k = 35, p = 1231453023109121 |
| n = 46 | smallest prime k*2**46 + 1 with k odd: k = 19, p = 1337006139375617 |
| n = 47 | smallest prime k*2**47 + 1 with k odd: k = 27, p = 3799912185593857 |
| n = 48 | smallest prime k*2**48 + 1 with k odd: k = 15, p = 4222124650659841 |
| n = 49 | smallest prime k*2**49 + 1 with k odd: k = 23, p = 12947848928690177 |
| n = 50 | smallest prime k*2**50 + 1 with k odd: k = 7, p = 7881299347898369 |
| n = 51 | smallest prime k*2**51 + 1 with k odd: k = 17, p = 38280596832649217 |
| n = 52 | smallest prime k*2**52 + 1 with k odd: k = 7, p = 31525197391593473 |
| n = 53 | smallest prime k*2**53 + 1 with k odd: k = 51, p = 459367161991790593 |
| n = 54 | smallest prime k*2**54 + 1 with k odd: k = 49, p = 882705526964617217 |
| n = 55 | smallest prime k*2**55 + 1 with k odd: k = 5, p = 180143985094819841 |
| n = 56 | smallest prime k*2**56 + 1 with k odd: k = 27, p = 1945555039024054273 |
| n = 57 | smallest prime k*2**57 + 1 with k odd: k = 29, p = 4179340454199820289 |
| n = 58 | smallest prime k*2**58 + 1 with k odd: k = 99, p = 28534807239019462657 |
| n = 59 | smallest prime k*2**59 + 1 with k odd: k = 27, p = 15564440312192434177 |
| n = 60 | smallest prime k*2**60 + 1 with k odd: k = 31, p = 35740566642812256257 |
| n = 61 | smallest prime k*2**61 + 1 with k odd: k = 53, p = 122209679488325779457 |
| n = 62 | smallest prime k*2**62 + 1 with k odd: k = 105, p = 484227031934875729921 |
| n = 63 | smallest prime k*2**63 + 1 with k odd: k = 9, p = 83010348331692982273 |
| n = 64 | smallest prime k*2**64 + 1 with k odd: k = 25, p = 461168601842738790401 |


Largest primes of the form k*2**n + 1 below word-size limits (exhaustive descending search over odd k):

| n | largest prime of the form |
|---|---|
| **Below 2**31 (signed 32-bit)** | |
| n = 16 | largest prime k*2**16 + 1 below 2**31: k = 32745, p = 2145976321 |
| n = 17 | largest prime k*2**17 + 1 below 2**31: k = 16383, p = 2147352577 |
| n = 18 | largest prime k*2**18 + 1 below 2**31: k = 8173, p = 2142502913 |
| n = 19 | largest prime k*2**19 + 1 below 2**31: k = 4095, p = 2146959361 |
| n = 20 | largest prime k*2**20 + 1 below 2**31: k = 2017, p = 2114977793 |
| n = 21 | largest prime k*2**21 + 1 below 2**31: k = 1001, p = 2099249153 |
| n = 22 | largest prime k*2**22 + 1 below 2**31: k = 483, p = 2025848833 |
| n = 23 | largest prime k*2**23 + 1 below 2**31: k = 249, p = 2088763393 |
| n = 24 | largest prime k*2**24 + 1 below 2**31: k = 127, p = 2130706433 |
| n = 25 | largest prime k*2**25 + 1 below 2**31: k = 63, p = 2113929217 |
| n = 26 | largest prime k*2**26 + 1 below 2**31: k = 27, p = 1811939329 |
| n = 27 | largest prime k*2**27 + 1 below 2**31: k = 15, p = 2013265921 |
| **Below 2**32 (unsigned 32-bit)** | |
| n = 16 | largest prime k*2**16 + 1 below 2**32: k = 65503, p = 4292804609 |
| n = 17 | largest prime k*2**17 + 1 below 2**32: k = 32745, p = 4291952641 |
| n = 18 | largest prime k*2**18 + 1 below 2**32: k = 16363, p = 4289462273 |
| n = 19 | largest prime k*2**19 + 1 below 2**32: k = 8175, p = 4286054401 |
| n = 20 | largest prime k*2**20 + 1 below 2**32: k = 4095, p = 4293918721 |
| n = 21 | largest prime k*2**21 + 1 below 2**32: k = 2039, p = 4276092929 |
| n = 22 | largest prime k*2**22 + 1 below 2**32: k = 979, p = 4106223617 |
| n = 23 | largest prime k*2**23 + 1 below 2**32: k = 507, p = 4253024257 |
| n = 24 | largest prime k*2**24 + 1 below 2**32: k = 243, p = 4076863489 |
| n = 25 | largest prime k*2**25 + 1 below 2**32: k = 125, p = 4194304001 |
| n = 26 | largest prime k*2**26 + 1 below 2**32: k = 43, p = 2885681153 |
| n = 27 | largest prime k*2**27 + 1 below 2**32: k = 29, p = 3892314113 |
| n = 28 | largest prime k*2**28 + 1 below 2**32: k = 13, p = 3489660929 |
| n = 30 | largest prime k*2**30 + 1 below 2**32: k = 3, p = 3221225473 |
| **Below 2**63 (signed 64-bit; every fourth n)** | |
| n = 20 | largest prime k*2**20 + 1 below 2**63: k = 8796093022191, p = 9223372036836950017 |
| n = 24 | largest prime k*2**24 + 1 below 2**63: k = 549755813881, p = 9223372036737335297 |
| n = 28 | largest prime k*2**28 + 1 below 2**63: k = 34359738351, p = 9223372032291373057 |
| n = 32 | largest prime k*2**32 + 1 below 2**63: k = 2147483641, p = 9223372006790004737 |
| n = 36 | largest prime k*2**36 + 1 below 2**63: k = 134217717, p = 9223371280940531713 |
| n = 40 | largest prime k*2**40 + 1 below 2**63: k = 8388591, p = 9223353345157103617 |
| n = 44 | largest prime k*2**44 + 1 below 2**63: k = 524217, p = 9222122991645622273 |
| n = 48 | largest prime k*2**48 + 1 below 2**63: k = 32737, p = 9214646312576745473 |
| n = 52 | largest prime k*2**52 + 1 below 2**63: k = 2011, p = 9056738850642067457 |
| n = 56 | largest prime k*2**56 + 1 below 2**63: k = 87, p = 6269010681299730433 |
| **Below 2**64 (unsigned 64-bit; every fourth n)** | |
| n = 20 | largest prime k*2**20 + 1 below 2**64: k = 17592186044331, p = 18446744073620422657 |
| n = 24 | largest prime k*2**24 + 1 below 2**64: k = 1099511627775, p = 18446744073692774401 |
| n = 28 | largest prime k*2**28 + 1 below 2**64: k = 68719476727, p = 18446744071293632513 |
| n = 32 | largest prime k*2**32 + 1 below 2**64: k = 4294967295, p = 18446744069414584321 |
| n = 36 | largest prime k*2**36 + 1 below 2**64: k = 268435375, p = 18446738507431936001 |
| n = 40 | largest prime k*2**40 + 1 below 2**64: k = 16777215, p = 18446742974197923841 |
| n = 44 | largest prime k*2**44 + 1 below 2**64: k = 1048537, p = 18446057978453819393 |
| n = 48 | largest prime k*2**48 + 1 below 2**64: k = 65503, p = 18437455399478099969 |
| n = 52 | largest prime k*2**52 + 1 below 2**64: k = 4093, p = 18433233274827440129 |
| n = 56 | largest prime k*2**56 + 1 below 2**64: k = 247, p = 17798225727368200193 |


Counts of Proth-form primes below word size (exhaustive enumeration):

| n | counts of primes k*2**n + 1 with k odd |
|---|---|
| **Counts by two-adicity n** | |
| n = 16 | number of primes k*2**16 + 1 (k odd) below 2**31: 1580; below 2**32: 3060 |
| n = 17 | number of primes k*2**17 + 1 (k odd) below 2**31: 775; below 2**32: 1553 |
| n = 18 | number of primes k*2**18 + 1 (k odd) below 2**31: 401; below 2**32: 769 |
| n = 19 | number of primes k*2**19 + 1 (k odd) below 2**31: 208; below 2**32: 403 |
| n = 20 | number of primes k*2**20 + 1 (k odd) below 2**31: 103; below 2**32: 200 |
| n = 21 | number of primes k*2**21 + 1 (k odd) below 2**31: 59; below 2**32: 105 |
| n = 22 | number of primes k*2**22 + 1 (k odd) below 2**31: 21; below 2**32: 52 |
| n = 23 | number of primes k*2**23 + 1 (k odd) below 2**31: 9; below 2**32: 20 |
| n = 24 | number of primes k*2**24 + 1 (k odd) below 2**31: 3; below 2**32: 9 |
| n = 25 | number of primes k*2**25 + 1 (k odd) below 2**31: 4; below 2**32: 6 |
| n = 26 | number of primes k*2**26 + 1 (k odd) below 2**31: 2; below 2**32: 4 |
| n = 27 | number of primes k*2**27 + 1 (k odd) below 2**31: 1; below 2**32: 3 |
| n = 28 | number of primes k*2**28 + 1 (k odd) below 2**31: 0; below 2**32: 1 |
| n = 29 | number of primes k*2**29 + 1 (k odd) below 2**31: 0; below 2**32: 0 |
| n = 30 | number of primes k*2**30 + 1 (k odd) below 2**31: 0; below 2**32: 1 |
| n = 31 | number of primes k*2**31 + 1 (k odd) below 2**31: 0; below 2**32: 0 |


Powers-of-two roots of unity modulo 998244353 = 119*2**23 + 1 with primitive root 3 (each value has order exactly 2**s):

| N | primitive N-th root of unity |
|---|---|
| **w_N = 3**((p-1)/N) mod 998244353** | |
| 2**1 | 3**((p-1)/2**1) mod p = 998244352 |
| 2**2 | 3**((p-1)/2**2) mod p = 911660635 |
| 2**3 | 3**((p-1)/2**3) mod p = 372528824 |
| 2**4 | 3**((p-1)/2**4) mod p = 929031873 |
| 2**5 | 3**((p-1)/2**5) mod p = 452798380 |
| 2**6 | 3**((p-1)/2**6) mod p = 922799308 |
| 2**7 | 3**((p-1)/2**7) mod p = 781712469 |
| 2**8 | 3**((p-1)/2**8) mod p = 476477967 |
| 2**9 | 3**((p-1)/2**9) mod p = 166035806 |
| 2**10 | 3**((p-1)/2**10) mod p = 258648936 |
| 2**11 | 3**((p-1)/2**11) mod p = 584193783 |
| 2**12 | 3**((p-1)/2**12) mod p = 63912897 |
| 2**13 | 3**((p-1)/2**13) mod p = 350007156 |
| 2**14 | 3**((p-1)/2**14) mod p = 666702199 |
| 2**15 | 3**((p-1)/2**15) mod p = 968855178 |
| 2**16 | 3**((p-1)/2**16) mod p = 629671588 |
| 2**17 | 3**((p-1)/2**17) mod p = 24514907 |
| 2**18 | 3**((p-1)/2**18) mod p = 996173970 |
| 2**19 | 3**((p-1)/2**19) mod p = 363395222 |
| 2**20 | 3**((p-1)/2**20) mod p = 565042129 |
| 2**21 | 3**((p-1)/2**21) mod p = 733596141 |
| 2**22 | 3**((p-1)/2**22) mod p = 267099868 |
| 2**23 | 3**((p-1)/2**23) mod p = 15311432 |


Maximal-order roots of unity for other NTT primes:

| modulus p | roots and inverses |
|---|---|
| **Maximal power-of-two root data** | |
| 167772161 | primitive root 3; primitive 2**25-th root 243; its inverse 114609789; N**(-1) for N = 2**25 is 167772156 |
| 469762049 | primitive root 3; primitive 2**26-th root 2187; its inverse 410692747; N**(-1) for N = 2**26 is 469762042 |
| 754974721 | primitive root 11; primitive 2**24-th root 739831874; its inverse 337633511; N**(-1) for N = 2**24 is 754974676 |
| 1004535809 | primitive root 3; primitive 2**21-th root 702606812; its inverse 700146880; N**(-1) for N = 2**21 is 1004535330 |
| 2013265921 | primitive root 31; primitive 2**27-th root 440564289; its inverse 1713844692; N**(-1) for N = 2**27 is 2013265906 |
| 2281701377 | primitive root 3; primitive 2**27-th root 129140163; its inverse 2059821446; N**(-1) for N = 2**27 is 2281701360 |
| 7340033 | primitive root 3; primitive 2**20-th root 2187; its inverse 4665133; N**(-1) for N = 2**20 is 7340026 |
| 12289 | primitive root 11; primitive 2**12-th root 1331; its inverse 7968; N**(-1) for N = 2**12 is 12286 |
| 65537 | primitive root 3; primitive 2**16-th root 3; its inverse 21846; N**(-1) for N = 2**16 is 65536 |
| 257 | primitive root 3; primitive 2**8-th root 3; its inverse 86; N**(-1) for N = 2**8 is 256 |
| 17 | primitive root 3; primitive 2**4-th root 3; its inverse 6; N**(-1) for N = 2**4 is 16 |

998244353 structure: p = 998244353 = 119*2**23 + 1 = 7*17*2**23 + 1, p - 1 = 2**23*7*17, primitive root 3 (machine-checked); N must divide p - 1 so lengths 2**a*7**b*17**c with a <= 23, b, c <= 1 exist; power-of-two lengths up to 8388608
Multiplicative group decomposition: Z_p* ~ Z_(2**v) x Z_k (k odd part of p - 1); the power-of-two roots of unity are the 2-Sylow subgroup, the NTT lengths coprime to 2 use the odd part
Same prime, different root: every primitive root of p gives a valid chain; 998244353 has phi(p - 1) = phi(2**23)*phi(7)*phi(17) = 4194304*6*16 = 402653184 primitive roots (machine-checked arithmetic: 4194304*96)
Proth-form primes of Fermat type: for k = 1: 2**n + 1 is prime only if n is a power of two (Fermat numbers F0..F4 = 3, 5, 17, 257, 65537 are prime; F5..F32 are composite, no other Fermat prime is known)
Pocklington-Proth certificate: for p = k*2**n + 1 with odd k < 2**n: if a**((p-1)/2) = -1 (mod p) then p is prime (Proth); conversely if p is prime every quadratic non-residue a satisfies the congruence
Primitive root test for Proth primes: g is a primitive root of p = k*2**n + 1 iff g**((p-1)/2) = -1 and g**((p-1)/q) != 1 for each odd prime q dividing k (only the prime 2 factor of p - 1 needs the Euler criterion)
Largest 31-bit NTT prime of two-adicity 27: 2013265921 = 15*2**27 + 1 is the unique prime k*2**27 + 1 with odd k below 2**31 (machine-checked by exhaustive search over k < 16)

==================== FERMAT, MERSENNE AND PSEUDO NUMBER TRANSFORMS; SPECIAL PRIMES AND FOLDING REDUCTIONS ====================


Fermat number transform (FNT) over Z_(2**b+1):

FNT definition (Agarwal-Burrus 1974): the NTT over Z_m with m = F_t = 2**b + 1, b = 2**t, and root w = 2 of order 2b: A[k] = sum_(j=0..N-1) a[j]*2**(j*k) mod F_t, N = 2b; every butterfly multiplication by w**s is a cyclic shift with negation, no general multiplier is needed
FNT length of the root 2: 2**b = -1 mod 2**b + 1 so 2 has order exactly 2b and w**(b) = -1; for every n and N = 2**k \| 2n the element 2**(2n/N) is a principal N-th root of unity in Z_(2**n+1) (machine-checked by the sum definition for n <= 14, N <= 16)
FNT with sqrt(2): for b >= 4 (t >= 2) 2 is a square: sqrt(2) = 2**(3b/4) - 2**(b/4) (mod 2**b + 1), of order 4b, giving length 4b with shifts and one extra rotation (machine-checked for b = 8, 16)
FNT lengths and word size: with m = 2**b + 1 the transform length N = 2b only grows like b, so long transforms need large b (hence huge word size); this is why FNT is practical only for short blocks or as the base ring of Schonhage-Strassen
FNT convolution exactness: circular convolution of length 2b via the FNT is exact mod F_t; integer results are exact iff the true coefficients are < F_t (machine-checked on random inputs for F_3 = 257 and F_4 = 65537 with N = 2b)
Arithmetic mod 2**b + 1 (diminished-1 form): a value x in [0, 2**b] is often stored as x - 1 (diminished-1) so that 0 is not representable and the extra value 2**b needs no extra bit; negation and doubling are cyclic shifts
Fold reduction mod 2**b + 1: for x = hi*2**b + lo: x = lo - hi (mod 2**b + 1) since 2**b = -1; a double-width product needs one subtraction and one conditional add of the modulus (machine-checked b = 8, 16, 64)
Generalised Fermat primes and NTT length: a prime p = a**(2**n) + 1 (a even) has p - 1 divisible by 2**n so power-of-two lengths up to 2**n exist; for a = 2 these are Fermat primes, for a = 4, 6, 10, ... the generalised Fermat primes
| Fermat prime F_t | order data of the root 2 (all values verified by computing multiplicative orders) |
|---|---|
| **Prime Fermat numbers F0..F4** | |
| F0 = 3 | b = 2**0 = 1; 2 has order 2b = 2 (principal, multiplication-free butterflies); 4 has order b = 1; max shift-only length 2 |
| F1 = 5 | b = 2**1 = 2; 2 has order 2b = 4 (principal, multiplication-free butterflies); 4 has order b = 2; max shift-only length 4 |
| F2 = 17 | b = 2**2 = 4; 2 has order 2b = 8 (principal, multiplication-free butterflies); 4 has order b = 4; max shift-only length 8 |
| F3 = 257 | b = 2**3 = 8; 2 has order 2b = 16 (principal, multiplication-free butterflies); 4 has order b = 8; max shift-only length 16 |
| F4 = 65537 | b = 2**4 = 16; 2 has order 2b = 32 (principal, multiplication-free butterflies); 4 has order b = 16; max shift-only length 32 |


Mersenne number transform (MNT) and Rader's multiplication-free lengths:

MNT definition (Rader 1972): the NTT over Z_m with m = 2**p - 1 and root w = 2 of order p: A[k] = sum_(j=0..p-1) a[j]*2**(j*k) mod (2**p - 1); butterflies are cyclic bit rotations of a p-bit word
MNT principal-root condition: 2 is a principal n-th root of unity in Z_(2**n - 1) iff n is prime (machine-checked for 2 <= n <= 25): for composite n = q*r the element 2**(n/q) - 1 divides 2**n - 1 so it is a zero divisor
MNT length 2p: for p an odd prime the element -2 has order 2p in Z_(2**p - 1) ((-2)**p = -1) and gives length 2p with rotations and negation (machine-checked principal for p = 3, 5, 7, 13)
MNT lengths: the MNT length is the prime p (or 2p); lengths are therefore not powers of two and a long MNT requires large p (Mersenne exponents 2, 3, 5, 7, 13, 17, 19, 31, 61, 89, ...); in practice it is used with Rader or Winograd small-prime algorithms
Mersenne fold reduction: x mod (2**p - 1): write x = hi*2**p + lo then x = hi + lo (mod 2**p - 1); two folds reduce any 2p-bit value to [0, 2**p - 1] (machine-checked p = 31, 2000 random 62-bit values)
Mersenne prime field M31 = 2**31 - 1: p - 1 = 2*3**2*7*11*31*151*331 has two-adicity 1 so M31 has no power-of-two NTT; its extension fields have p**2 - 1 = 2**32*(2**30 - 1) with two-adicity 32 (machine-checked), which is what the complex or circle-group FFT uses
Circle group of a Mersenne prime: the set x**2 + y**2 = 1 over F_p has exactly p + 1 points (machine-checked for p = 3, 7, 11, 19, 23, 31, 127, 8191, all p = 3 mod 4); for p = 2**31 - 1 the order is 2**31 and the group is cyclic, giving power-of-two FFT domains up to 2**31 over F_p (circle FFT)
Gaussian-integer NTT: for p = 3 mod 4 the ring Z_p[i] is the field GF(p**2); its multiplicative group has order p**2 - 1 = (p - 1)(p + 1), so NTT lengths dividing p**2 - 1 exist where none divides p - 1 (two-adicity of p**2 - 1 for p = 7, 31, 127 is two-adicity(p + 1) + 1, machine-checked)

Special primes of Solinas / Crandall / generalised-Mersenne type:

Solinas prime (generalised Mersenne): p = f(2**k) with f a low-weight polynomial with small integer coefficients, e.g. 2**a +- 2**b +- 1; reduction of a double-width value uses only shifts and a few additions: examples NIST P-192 = 2**192 - 2**64 - 1, P-224 = 2**224 - 2**96 + 1, P-256 = 2**256 - 2**224 + 2**192 + 2**96 - 1, P-384 = 2**384 - 2**128 - 2**96 + 2**32 - 1, P-521 = 2**521 - 1
Pseudo-Mersenne prime (Crandall): p = 2**k - c with c small (c < 2**(k/2)); fold x = hi*2**k + lo -> lo + c*hi, repeated twice reduces a 2k-bit product to k + 1 bits, then one conditional subtraction; examples 2**255 - 19, 2**127 - 1, 2**61 - 1, 2**31 - 1
Goldilocks prime: p = 2**64 - 2**32 + 1 (prime, machine-checked): p - 1 = 2**32*3*5*17*257*65537, smallest primitive root 7, two-adicity 32; the NTT supports power-of-two lengths up to 2**32
Goldilocks reduction: for a 128-bit value x = lo + mid*2**64 + hi*2**96 (lo < 2**64, mid and hi < 2**32): x = lo - hi + mid*(2**32 - 1) (mod p), because 2**64 = 2**32 - 1 and 2**96 = -1 (machine-checked on 2000 random 128-bit values)
Goldilocks roots of unity that are powers of two: 2**96 = -1 and 2**192 = 1 so 2 has order exactly 192 and 8 has order 64 and 2**32 has order 6 modulo p (machine-checked); a 64-point NTT with root 8 and a 192-point NTT with root 2 need only shifts
BabyBear prime: p = 2013265921 = 15*2**27 + 1: smallest primitive root 31, two-adicity 27, 31 bits; KoalaBear p = 2130706433 = 127*2**24 + 1 has two-adicity 24 and smallest primitive root 3 (machine-checked)
Mersenne prime and Fermat prime comparison: modulus 2**p - 1: rotations are shifts but only prime lengths; modulus 2**b + 1: root 2 of order 2b gives power-of-two lengths but only up to 2b; generalised Mersenne (Goldilocks) combines both: 2**192 = 1 and two-adicity 32
Pseudo number transforms (Nussbaumer): pseudo Fermat and pseudo Mersenne number transforms lengthen the transform beyond 2b (resp. p) by working in a polynomial extension of Z_M in which a power of the indeterminate supplies the missing root of unity; standard literature statement (Nussbaumer 1976), not re-derived or machine-checked here; the polynomial-transform machinery is in the multidimensional sibling catalog

==================== MODULAR REDUCTION FOR NTT: MONTGOMERY, BARRETT, SHOUP AND HARVEY LAZY REDUCTION (EXACT BOUNDS, MACHINE-CHECKED) ====================


Montgomery reduction (unsigned, word size w, R = 2**w, p odd, p < R):

REDC definition: for 0 <= T < p*R: m = (T mod R) * p' mod R with p' = -p**(-1) mod R, t = (T + m*p)/R (exact division, a shift); then t = T*R**(-1) (mod p) and 0 <= t < 2p; the result is t, or t - p if t >= p (machine-checked: 3000 random plus extreme T for p = 998244353, 2013265921 (w = 32) and 4179340454199820289, 2**64 - 2**32 + 1 (w = 64); exhaustive T < p*R for p = 97, R = 256, with maximum 2p - 1 >= p)
REDC bound proof: T < p*R and m < R give T + m*p < 2*p*R so t < 2p; t is an integer because T + m*p = 0 (mod R) by choice of m
Montgomery form: x is stored as xR mod p; the product of two Montgomery forms is REDC(xR*yR) = xyR (mod p), addition and subtraction are ordinary modular operations; conversion in is REDC(x * (R**2 mod p)), conversion out is REDC(x) (machine-checked for p = 998244353, R = 2**32)
Computation of p' by Newton: p**(-1) mod 2**w by x <- x*(2 - p*x) (mod 2**w) starting from x = p (correct to 3 bits because p**2 = 1 mod 8 for odd p) doubles the number of correct bits: 4 iterations suffice for w = 32 and 5 for w = 64 (machine-checked on random odd p)
Operation count of a Montgomery product: with w-bit words: one full product a*b (mullo + mulhi), one mullo (T_lo * p'), one mulhi (m*p, only the high word is needed since the low word cancels), one add/compare: 2 mullo + 2 mulhi in total; with one operand precomputed as b*p' mod R (a Shoup-like variant) the count drops to 2 mullo + 1 mulhi

Signed Montgomery reduction (Kyber and Dilithium style):

Signed Montgomery reduction: for a with -2**(w-1)*p <= a < 2**(w-1)*p: t = (int_w)(a * p**(-1) mod 2**w) (signed, in [-2**(w-1), 2**(w-1) - 1]), r = (a - t*p)/2**w; then r = a * 2**(-w) (mod p) and \|r\| < p on the half-open range (\|r\| = p only at a = 2**(w-1)*p; machine-checked for the Kyber and Dilithium parameters)
Kyber parameters: q = 3329, R = 2**16: QINV = q**(-1) mod 2**16 = 62209, R mod q = 2285 (machine-checked); for -2**15*q <= a < 2**15*q the signed Montgomery result lies in (-q, q) (checked on a stride sample of the whole range and both ends; at the excluded endpoint a = 2**15*q the result is exactly q)
Kyber Barrett reduction: v = round(2**26/q) = 20159; r = a - ((v*a + 2**25) >> 26)*q reduces any 16-bit signed a to a value congruent to a mod q in a small centered window (machine-checked over all 65536 inputs; the window is the centered range stated in the reference implementation)
Dilithium parameters: q = 8380417, R = 2**32: QINV = q**(-1) mod 2**32 = 58728449, R mod q = 4193792 (machine-checked); for -2**31*q <= a < 2**31*q the signed Montgomery result satisfies \|r\| < q (machine-checked on 20000 random a; at a = 2**31*q the result would be exactly q)
Signed range after butterflies: starting from coefficients in (-q, q), a Gentleman-Sande or Cooley-Tukey butterfly without reduction grows the magnitude by at most the addition: one extra bit per layer; Kyber/Dilithium implementations track these bounds per layer to postpone Barrett reductions

Barrett reduction (division-free, precomputed reciprocal):

Barrett definition: for odd or arbitrary p with 2**(k-1) < p < 2**k and m = floor(2**(2k)/p): for 0 <= x < 2**(2k) put q_est = floor(x*m/2**(2k)) and r = x - q_est*p; then r = x (mod p) and 0 <= r < 3p (q_est >= floor(x/p) - 2); for x < p**2 the measured and proved bound is r < 2p
Barrett bound proof sketch: x/p - x*m/4**k = x*(4**k/p - m)/4**k < x/4**k < 1 and the floor of x*m/4**k loses less than 1 more, so floor(x/p) - q_est <= 2; if x < p**2 the measured behaviour is floor(x/p) - q_est <= 1 so r < 2p (not proved here; machine-checked exhaustively over every x < p**2 for p in {97, 193, 257, 3329, 12289} with the respective k; max r < 2p in each)
Barrett with a 3p worst case: the full range x < 2**(2k) gives r < 3p; the sampled maximum over 20000 points for each of the same primes stayed below 3p (bound is a theorem, the sample is only a sanity check)
Barrett cost: two multiplications (x*m high part, q_est*p low part), one subtraction and one or two conditional subtractions; no division, no precomputed per-operand data, so it suits arbitrary operands and one-off reductions where Shoup's precomputation is not available

Shoup's modular multiplication by a fixed operand:

Shoup precomputation: for a fixed multiplier w < p and word size beta = 2**wb: w' = floor(w*beta/p); for any 0 <= x < beta: q = floor(x*w'/beta), r = (x*w - q*p) mod beta satisfies r = x*w (mod p) and 0 <= r < 2p (machine-checked: 4000 random cases each for p = 998244353 (wb = 32), p = 4179340454199820289 (wb = 64); exhaustive for p = 97, wb = 8 over all w and all x < 256)
Shoup cost: 1 mulhi (x*w'), 2 mullo (x*w and q*p, both reduced mod beta, no carry handling), 1 subtract; the twiddle table stores pairs (w, w'), doubling the memory for twiddles; r is lazily left in [0, 2p)
Shoup correctness proof sketch: x*w/p - x*w'/beta = x*(w*beta/p - w')/beta in [0, x/beta) subset [0, 1); with the floor, q_est in {q_true - 1, q_true}, so x*w - q*p in [0, 2p)
Shoup versus Montgomery for NTT twiddles: Shoup needs w' (a second table entry) but works on ordinary integers and tolerates any x < beta; Montgomery keeps twiddles in Montgomery form and reduces a full 2-word product; both need about 1 mulhi + 2 mullo in the best twiddle-preconditioned form

Harvey's lazy-reduction butterflies (Faster arithmetic for number-theoretic transforms, J. Symbolic Comput. 2014; arXiv:1205.2926):

Harvey requirement: p < beta/4 with beta = 2**wb the word base (p < 2**62 for 64-bit words, p < 2**30 for 32-bit words); all intermediate values stay in [0, 4p) < beta so no overflow occurs (checked with p = 4179340454199820289 < 2**62)
Harvey Cooley-Tukey (DIT) butterfly: inputs X, Y in [0, 4p): X <- X - 2p if X >= 2p; T = Shoup(W*Y) in [0, 2p); outputs X + T and X - T + 2p, both in [0, 4p); congruent to X + W*Y and X - W*Y (machine-checked on 20000 random and extreme inputs for the 62-bit prime)
Harvey Gentleman-Sande (DIF) butterfly: inputs X, Y in [0, 2p): outputs X + Y (reduced by 2p if >= 2p, so in [0, 2p)) and Shoup(W*(X - Y + 2p)) in [0, 2p); T = X - Y + 2p lies in [0, 4p) < beta so Shoup applies (machine-checked)
Harvey operation count per butterfly: 1 mulhi + 2 mullo (Shoup), 3 additions/subtractions and 2 conditional subtractions of 2p, and no division; this replaces the 2 full reductions of a naive butterfly by 0.5 conditional corrections
Final normalisation: after the last layer values lie in [0, 4p) (DIT) or [0, 2p) (DIF) and are brought to [0, p) by one or two conditional subtractions per output (n per transform, not per butterfly)
Harvey NTT performance claim: the paper reports a significant speed-up over Shoup's NTL for word-sized primes by redundant representation, decreasing the number of modular reductions; exact timings are machine dependent and not reproduced here
Lazy-reduction invariants table logic: a value kept in [0, kp) is safe while k*p < beta; DIT keeps [0, 4p) after each layer needing 2p-correction on one input, DIF keeps [0, 2p); both avoid the 'full reduce after every add' cost
| quantity | measured maximum result (exact, machine-computed) |
|---|---|
| **Montgomery REDC maxima over the tested T range (all < 2p)** | |
| p = 998244353 | maximum REDC value observed 1955373169; 2p = 1996488706 |
| p = 2013265921 | maximum REDC value observed 3966697902; 2p = 4026531842 |
| p = 4179340454199820289 | maximum REDC value observed 8270749696092448389; 2p = 8358680908399640578 |
| p = 18446744069414584321 | maximum REDC value observed 36071597507072594604; 2p = 36893488138829168642 |


==================== BUTTERFLIES, TWIDDLE LAYOUTS AND NTT ALGORITHMS OVER Z_p ====================


Radix-2 Cooley-Tukey (DIT) and Gentleman-Sande (DIF) butterflies:

Cooley-Tukey (DIT) butterfly over Z_p: (u, v) -> (u + t*v, u - t*v) mod p with t = w_len**j a power of the stage root; input in bit-reversed order, output in natural order; 1 mulmod and 2 additions per butterfly (machine-checked against the direct NTT)
Gentleman-Sande (DIF) butterfly over Z_p: (u, v) -> (u + v, (u - v)*t) mod p; input in natural order, output in bit-reversed order (machine-checked: DIF output equals the direct NTT permuted by bit reversal for N = 16)
DIT with root w and DIF with root w give the same transform: both compute A[k] = sum_j a[j]*w**(j*k); the DIT consumes bit-reversed input and gives natural output, the DIF consumes natural input and gives bit-reversed output; the stage root at block length len is w**(N/len)
Operation counts of radix-2 NTT: N = 2**L: (N/2)*L butterflies, N*L additions/subtractions, (N/2)*L mulmods, of which N - 1 have the twiddle 1 (the j = 0 butterfly of each block), leaving (N/2)*L - (N - 1) non-trivial mulmods (machine-checked by instrumentation for L = 1..12)
Number of twiddle-1 butterflies: sum_(s=1..L) N/2**s = N - 1 (one per block per stage); a loop that special-cases j = 0 saves these multiplications
Twiddle storage: N - 1 entries per stage-major layout: stage s needs w_(2**s)**j for j = 0..2**(s-1) - 1, total sum_(s=1..L) 2**(s-1) = N - 1 entries, contiguous per stage; one table of N/2 entries w_N**j with stride N/len reproduces every stage but has strided reads (machine-checked count identity)
Radix-4 over Z_p does not reduce modular multiplications: a radix-4 butterfly needs 3 twiddle mulmods plus 1 mulmod by I = w**(N/4) (not free as in the complex FFT); over Z_p the number of non-trivial mulmods of the radix-4 and radix-2 recursions is identical (ratio exactly 1.0000 measured for N = 4, 16, 64, 256); the benefit of radix-4 is only half as many memory passes
Radix-4 butterfly equations over Z_p: with a_r = w**(r*k)*x_r: t0 = a0 + a2, t1 = a0 - a2, t2 = a1 + a3, t3 = I*(a1 - a3) with I = w_N**(N/4) = sqrt(-1); outputs (t0 + t2, t1 + t3, t0 - t2, t1 - t3) (machine-checked for N = 4, 16, 64 against the direct NTT; needs 4 \| p - 1)
Existence of sqrt(-1) in Z_p: I**2 = -1 has a solution iff p = 1 (mod 4); for every NTT prime of two-adicity >= 2 it exists and I = w_4
| N | instrumented counts (random input, p = 998244353) |
|---|---|
| **Radix-2 NTT counts** | |
| N = 2 | 1 butterflies, 2 additions/subtractions, 1 mulmods of which 0 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 4 | 4 butterflies, 8 additions/subtractions, 4 mulmods of which 1 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 8 | 12 butterflies, 24 additions/subtractions, 12 mulmods of which 5 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 16 | 32 butterflies, 64 additions/subtractions, 32 mulmods of which 17 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 32 | 80 butterflies, 160 additions/subtractions, 80 mulmods of which 49 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 64 | 192 butterflies, 384 additions/subtractions, 192 mulmods of which 129 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 128 | 448 butterflies, 896 additions/subtractions, 448 mulmods of which 321 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 256 | 1024 butterflies, 2048 additions/subtractions, 1024 mulmods of which 769 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 512 | 2304 butterflies, 4608 additions/subtractions, 2304 mulmods of which 1793 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 1024 | 5120 butterflies, 10240 additions/subtractions, 5120 mulmods of which 4097 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 2048 | 11264 butterflies, 22528 additions/subtractions, 11264 mulmods of which 9217 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |
| N = 4096 | 24576 butterflies, 49152 additions/subtractions, 24576 mulmods of which 20481 with twiddle != 1 (= N*log2(N)/2 - (N - 1)) |

| N | mulmod counts of radix-2 versus radix-4 recursive NTTs (twiddle 1 skipped, p = 998244353) |
|---|---|
| **Radix-2 versus radix-4 mulmod counts** | |
| N = 4 | radix-2 non-trivial mulmods 1; radix-4 (3 twiddles plus the mulmod by I per butterfly) 1; ratio 1.0000 |
| N = 16 | radix-2 non-trivial mulmods 17; radix-4 (3 twiddles plus the mulmod by I per butterfly) 17; ratio 1.0000 |
| N = 64 | radix-2 non-trivial mulmods 129; radix-4 (3 twiddles plus the mulmod by I per butterfly) 129; ratio 1.0000 |
| N = 256 | radix-2 non-trivial mulmods 769; radix-4 (3 twiddles plus the mulmod by I per butterfly) 769; ratio 1.0000 |


Bit-reversal avoidance, in-place pairing and merged negacyclic transforms:

DIF forward + DIT inverse without bit reversal: the pointwise product is permutation-invariant, so compute A = DIF(a), B = DIF(b) (bit-reversed order), C = A.*B, then apply the DIT network to the bit-reversed array with the inverse root and scale by N**(-1); no bit-reversal permutation is executed (machine-checked against the direct cyclic convolution for N = 8, 32 and against the full NTT pipeline for N = 256)
Bit-reversal fixed points: the bit reversal on L bits is an involution with 2**ceil(L/2) fixed points and (N - 2**ceil(L/2))/2 swapped pairs (sibling FFT catalog gives the table); the permutation is memory-bound and is the reason to avoid it
Merged negacyclic forward transform (Cooley-Tukey with bit-reversed psi powers): for m = 1, 2, 4, ..., N/2 with t = N/(2m): for i in 0..m-1, S = psi**brv(m + i), for j in 2*i*t..2*i*t + t - 1: (a[j], a[j+t]) = (a[j] + S*a[j+t], a[j] - S*a[j+t]); the output at index i is a(psi**(2*brv(i) + 1)), the negacyclic NTT without separate pre-weights (machine-checked against direct evaluation for N = 8, 64, 256)
Merged negacyclic inverse (Gentleman-Sande): the inverse runs the transposed network with psi**(-brv) and scales by N**(-1); inverse of the forward output is the input and the pointwise product of two outputs inverts to the negacyclic product in Z_p[x]/(x**N + 1) (machine-checked N = 8, 64, 256)
Merged negacyclic operation count: exactly (N/2)*log2(N) butterflies each with one mulmod (the twiddle of the first layer is psi**(N/2), not 1), versus (N/2)*log2(N) plus up to 2N extra weight multiplications for the separate pre-weight and post-weight form (machine-checked identity of the loop counts for N = 2..4096)
Zeta table of the merged transform: the table zeta[i] = psi**brv_L(i) for i in 0..N - 1 (L = log2 N, entries 1..N - 1 used for the forward transform, N inverse entries for the inverse); it is stored in bit-reversed order so each layer reads a contiguous run
Kyber zeta table: zeta = 17 is a primitive 256th root mod q = 3329 (17**128 = -1), zetas[i] = 17**brv_7(i) * 2**16 mod q (centered) starting -1044, -758, -359, -1517, 1493, 1422, 287, 202 (machine-checked, Montgomery factor 2**16 mod q = 2285); 17**64 = 1729

==================== SCHONHAGE-STRASSEN MULTIPLICATION AND THE ASYMPTOTICS OF INTEGER MULTIPLICATION ====================


Schonhage-Strassen algorithm (SSA): ring, root and recursion:

SSA ring and root: work in R = Z/(2**n + 1): 2 has order 2n and 2**n = -1, so w = 2**(2n/L) is a principal L-th root of unity for every L = 2**k dividing 2n (machine-checked); multiplication by a power of w is a rotation of an n-bit word with negation of the wrapped part, never a general multiplication
SSA split and sizes: to multiply N-bit numbers choose K = 2**k, split each factor into K pieces of M = ceil(N/K) bits, zero-pad to length L = 2K, and take n >= 2M + k (so that every convolution coefficient < K*2**(2M) < 2**n + 1; implementation uses n = 2M + k + 1 rounded up to a multiple of K so that L divides 2n); GMP uses 2M + k + 3 rounded up to a multiple of 2**k and of the limb size
SSA algorithm steps: (1) split and zero-pad, (2) forward transform of both operands over R with root w (cyclic length L), (3) L pointwise products in R, each an (n+1)-bit multiplication done by recursion or a base-case multiplication, (4) inverse transform with w**(-1) and scaling by L**(-1) = 2**(2n - k - 1) = -2**(n - k - 1) (a rotation), (5) carry-propagate the L coefficients at offsets M*i; verified against Python multiplication on random inputs of 200, 1000, 5000, 20000 bits
SSA exactness: the cyclic convolution of length L = 2K of the two zero-padded sequences equals the linear convolution (no wrap-around since 2K - 1 < L) and its coefficients are < K*2**(2M) < 2**n + 1, so the transform returns them exactly; asserted for every row of the parameter table
SSA negacyclic variant (GMP): GMP multiplies modulo 2**N + 1 by splitting into 2**k pieces of M = N/2**k bits and using the negacyclic convolution (w = 2**(2N'/2**k) with N' = 2M + k + 3 rounded up); a full product uses N >= bits(x) + bits(y), so padding is unavoidable (GMP 6.3.0 manual, FFT Multiplication)
GMP FFT-k exponent: for a product mod 2**N + 1, FFT-k is an O(N**(k/(k-1))) algorithm (2**k recursive multiplications each of size N/2**(k-1)); a k = 4 FFT at N**1.333 is expected first to beat Toom-3 at N**1.465; measured crossovers in GMP 6.3.0: MUL_FFT_MODF_THRESHOLD between 300 and 1000 limbs and full-product MUL_FFT_THRESHOLD in the k = 8 range, between 3000 and 10000 limbs, depending on the CPU
SSA complexity: bit complexity O(n*log n*log log n) for two n-bit numbers (Schonhage and Strassen, Computing 7, 1971); recursion with L ~ 2*sqrt(N) pieces gives T(N) = L*T(~2*sqrt(N)) + O(N log N) which unrolls to O(N log N log log N)
SSA square-root recursion size: with k = about log2(N)/2 the pieces have M ~ sqrt(N) bits and the pointwise products have n ~ 4*sqrt(N) bits (table below: n/N falls like 1/sqrt(N)); each level of recursion takes the square root of the operand size, so the depth is log2 log2 N
SSA pointwise recursion fold: a pointwise product u*v mod 2**n + 1 is a full 2n-bit product z followed by the fold z = (z mod 2**n) - floor(z/2**n) (mod 2**n + 1), no division is needed
SSA squaring: if x = y one forward transform suffices and the pointwise products are squares, saving about one third of the transform work
Dependence on the base ring (why not Z_p here): SSA needs a ring with cheap root-of-unity multiplication; Z_p needs a prime with two-adicity and a general modular multiplication per twiddle, giving the same O(N log N) arithmetic operations but a larger constant for huge N than rotations in Z/(2**n+1)
| operand size | SSA parameters by the rule k = floor(bit_length(N)/2) - 1, n = smallest multiple of K that is >= 2M + k + 1 (every row verified: w has order dividing 2n with w**(L/2) = -1 and K*(2**M - 1)**2 < 2**n + 1) |
|---|---|
| **SSA parameter table** | |
| N = 2**10 bits | k = 4, K = 2**k = 16 pieces of M = 64 bits, transform length L = 2K = 32, ring Z/(2**144+1) (n = 144, n/N = 0.1406), w = 2**9, 32 pointwise products of 144-bit numbers |
| N = 2**12 bits | k = 5, K = 2**k = 32 pieces of M = 128 bits, transform length L = 2K = 64, ring Z/(2**288+1) (n = 288, n/N = 0.0703), w = 2**9, 64 pointwise products of 288-bit numbers |
| N = 2**14 bits | k = 6, K = 2**k = 64 pieces of M = 256 bits, transform length L = 2K = 128, ring Z/(2**576+1) (n = 576, n/N = 0.0352), w = 2**9, 128 pointwise products of 576-bit numbers |
| N = 2**16 bits | k = 7, K = 2**k = 128 pieces of M = 512 bits, transform length L = 2K = 256, ring Z/(2**1152+1) (n = 1152, n/N = 0.0176), w = 2**9, 256 pointwise products of 1152-bit numbers |
| N = 2**18 bits | k = 8, K = 2**k = 256 pieces of M = 1024 bits, transform length L = 2K = 512, ring Z/(2**2304+1) (n = 2304, n/N = 0.0088), w = 2**9, 512 pointwise products of 2304-bit numbers |
| N = 2**20 bits | k = 9, K = 2**k = 512 pieces of M = 2048 bits, transform length L = 2K = 1024, ring Z/(2**4608+1) (n = 4608, n/N = 0.0044), w = 2**9, 1024 pointwise products of 4608-bit numbers |

| transform length L | operation count of one length-L transform over Z/(2**n+1) |
|---|---|
| **SSA transform operation counts** | |
| L = 4 | 4 butterflies = 8 additions/subtractions of n-bit numbers and 4 shifts (rotations by multiples of 2n/L bits) |
| L = 8 | 12 butterflies = 24 additions/subtractions of n-bit numbers and 12 shifts (rotations by multiples of 2n/L bits) |
| L = 16 | 32 butterflies = 64 additions/subtractions of n-bit numbers and 32 shifts (rotations by multiples of 2n/L bits) |
| L = 32 | 80 butterflies = 160 additions/subtractions of n-bit numbers and 80 shifts (rotations by multiples of 2n/L bits) |
| L = 64 | 192 butterflies = 384 additions/subtractions of n-bit numbers and 192 shifts (rotations by multiples of 2n/L bits) |
| L = 128 | 448 butterflies = 896 additions/subtractions of n-bit numbers and 448 shifts (rotations by multiples of 2n/L bits) |
| L = 256 | 1024 butterflies = 2048 additions/subtractions of n-bit numbers and 1024 shifts (rotations by multiples of 2n/L bits) |
| L = 512 | 2304 butterflies = 4608 additions/subtractions of n-bit numbers and 2304 shifts (rotations by multiples of 2n/L bits) |
| L = 1024 | 5120 butterflies = 10240 additions/subtractions of n-bit numbers and 5120 shifts (rotations by multiples of 2n/L bits) |


Exponents of the classical multiplication algorithms:

| algorithm | asymptotic exponent of the operand size n (n limbs) |
|---|---|
| **Toom-k exponents** | |
| Toom-2 | exponent log(2*2-1)/log(2) = 1.5850 |
| Toom-3 | exponent log(2*3-1)/log(3) = 1.4650 |
| Toom-4 | exponent log(2*4-1)/log(4) = 1.4037 |
| Toom-5 | exponent log(2*5-1)/log(5) = 1.3652 |
| Toom-6 | exponent log(2*6-1)/log(6) = 1.3383 |
| Toom-7 | exponent log(2*7-1)/log(7) = 1.3181 |
| Toom-8 | exponent log(2*8-1)/log(8) = 1.3023 |
| **GMP FFT-k exponents for a product mod 2**N + 1** | |
| FFT-3 | exponent k/(k-1) = 1.5000 |
| FFT-4 | exponent k/(k-1) = 1.3333 |
| FFT-5 | exponent k/(k-1) = 1.2500 |
| FFT-6 | exponent k/(k-1) = 1.2000 |
| FFT-7 | exponent k/(k-1) = 1.1667 |
| FFT-8 | exponent k/(k-1) = 1.1429 |
| FFT-9 | exponent k/(k-1) = 1.1250 |
| FFT-10 | exponent k/(k-1) = 1.1111 |
| **Karatsuba and schoolbook** | |
| schoolbook | exponent 2 |
| Karatsuba | exponent log2(3) = 1.5850 |


Furer, Harvey-van der Hoeven and the complexity landscape (statement level, from the literature):

Furer 2007: Furer (STOC 2007, 'Faster integer multiplication') obtained M(n) = O(n*log n*2**(O(log* n))) using Fourier transforms over a ring with many cheap power-of-two roots of unity and very short transforms at the bottom of the recursion; first improvement over SSA after more than 35 years (statement taken from the Wikipedia multiplication-algorithm page, read)
De-Kurur-Saha-Saptharishi 2008: the same bound O(n*log n*2**(O(log* n))) with a modular arithmetic variant (working in p-adic style rings, Z/(p**c) with p = 1 mod 2**t) instead of complex numbers (cited from memory, not re-read)
Harvey-van der Hoeven-Lecerf 2014: O(n*log n*2**(3*log* n)) with the constant in the iterated-logarithm exponent made explicit (Wikipedia multiplication-algorithm page, read)
Harvey-van der Hoeven 2018 and 2019: O(n*log n*2**(2*log* n)) (2018, Wikipedia page, read) and M(n) = O(n*log n) (2019, 'Integer multiplication in time O(n log n)', Annals of Mathematics 2021; HAL abstract page read): a multitape-Turing-machine algorithm using multidimensional DFTs over complex numbers with Gaussian resampling to reduce to short one-dimensional DFTs; a galactic algorithm, not practical
Lower bound status: an Omega(n*log n) lower bound for integer multiplication is not unconditionally known; conditional bounds exist under network-coding conjectures (Afshani, Freksen, Kamma, Larsen 2019, from memory)
Post-2025 claim: Wikipedia's multiplication-algorithm page (read) reports a September 2026 preprint claiming O(n*(log n)**alpha) with alpha < 1, contradicting the Schonhage-Strassen conjecture; the preprint was not read and the claim is recorded here only as a reported claim, not as a verified result
M(n) conventions: M(n) denotes the bit complexity of multiplying two n-bit integers; integer division, gcd (O(M(n) log n)) and polynomial arithmetic over word-size primes inherit the bound; polynomial multiplication over Z_p of degree d costs O(d*log d) ring operations

==================== CRT-BASED CONVOLUTION, KRONECKER SUBSTITUTION AND BIG-INTEGER AND POLYNOMIAL MULTIPLICATION ====================


Multi-prime convolution and the CRT: how many primes:

Coefficient bound of an integer convolution: for nonnegative integer sequences a, b with entries <= A, B and lengths n1, n2: every coefficient of the linear convolution lies in [0, min(n1,n2)*A*B]; for entries in [-A, A], [-B, B] the coefficients lie in [-min(n1,n2)*A*B, +min(n1,n2)*A*B]
Exact number of primes: with pairwise distinct NTT primes p_1..p_r and P = p_1*...*p_r: reconstruction is exact for nonnegative results iff C_max < P (C_max = min(n1,n2)*A*B), for signed results iff 2*C_max < P (centered CRT lift into (-P/2, P/2)); the least r is the smallest r with the product of the r largest available primes exceeding the bound
Sufficient prime count formula: if all primes exceed 2**(b-1) then r = ceil(log2(C_max + 1)/(b - 1)) primes suffice (nonnegative case), and r = ceil(log2(2*C_max + 1)/(b - 1)) for signed results; for b = 30-bit primes and 32-bit inputs of length 2**20 (C_max = 2**84) three primes suffice since 2**(3*29) = 2**87 > 2**84
Tightness of the bound (tested): with p1 = 998244353, p2 = 167772161 and inputs all equal to A = 2**27 - 1 (below both primes): length 4 gives C_max = 4*A**2 < p1*p2 and the two-prime CRT convolution is exact; length 64 gives C_max > p1*p2 and the two-prime result is wrong while the three-prime result with 469762049 is exact; at the smallest length L with L*A**2 >= p1*p2 the result is wrong, at L - 1 it is exact (all machine-checked)
Garner's algorithm: mixed-radix reconstruction x = d_0 + d_1*p_1 + d_2*p_1*p_2 + ... with d_i = ((r_i - (d_0 + d_1*p_1 + ... + d_(i-1)*p_1*...*p_(i-2))) * (p_1*...*p_(i-1))**(-1)) mod p_i computed with word arithmetic only; r*(r-1)/2 modular inverses of precomputable constants and no big-integer division until the final Horner evaluation (machine-checked against the direct CRT lift for the triple (998244353, 167772161, 469762049))
Standard three-prime set for 64-bit results: (998244353, 167772161, 469762049) all have primitive root 3 and two-adicities 23, 25, 26; P = 998244353*167772161*469762049 = 78674626319836206717730817 (about 2**86.02); every coefficient of a convolution of sequences with entries < 2**32 and length n is exact iff n*(2**32 - 1)**2 < P, i.e. n <= 4264960; the common length limit is 2**23 (machine-checked)
Why three primes for 64-bit results: two 30-bit primes give P < 2**60 which cannot even hold one 2**32 * 2**32 product; three give P near 2**85.7, so the result of length-n convolution of 32-bit entries is exact for n up to the table value; for n up to 2**20 and 31-bit entries (C_max < 2**82) three primes suffice
Convolution mod an arbitrary modulus m: for inputs reduced to [0, m) and length n: C_max = n*(m - 1)**2; with the three primes above (P about 2**85.7) the CRT value is exact for n*(m - 1)**2 < P, e.g. m < 2**30 and n < 2**25.7; then reduce the CRT value modulo m; larger m or n needs a fourth prime or splitting the inputs into 15-bit halves
CRT-lift cost: per output coefficient: r residues, r(r-1)/2 modular multiplications by precomputed inverses (Garner) and r - 1 multiply-adds into a multi-word accumulator; negligible compared with the r forward/inverse NTT triples for large lengths
| prime triple | product, common length limit and exact-length limits for b-bit pieces |
|---|---|
| **Three-prime sets and piece-count limits (every value verified: n*(2**b - 1)**2 < P <= (n + 1)*(2**b - 1)**2)** | |
| (998244353, 167772161, 469762049) | product P = 78674626319836206717730817 (about 2**86.02); common power-of-two length limit 2**23; max pieces of b bits with exact result: b=16: 18318422914912478, b=24: 279508454421, b=32: 4264960 |
| (998244353, 1004535809, 469762049) | product P = 471064322751194440790966273 (about 2**88.61); common power-of-two length limit 2**21; max pieces of b bits with exact result: b=16: 109681556658471753, b=24: 1673556862536, b=32: 25536448 |
| (2013265921, 469762049, 1004535809) | product P = 950045692463761655448207361 (about 2**89.62); common power-of-two length limit 2**21; max pieces of b bits with exact result: b=16: 221206500712087491, b=24: 3375240729461, b=32: 51502080 |


Kronecker substitution:

Kronecker substitution (univariate): pack f(x) = sum f_i x**i with 0 <= f_i < B into the integer f(2**s) with s >= bit_length(min(n1,n2)*(B - 1)**2); then f(2**s)*g(2**s) = h(2**s) where h = f*g and every coefficient of h is < 2**s so it is read off s-bit slots (machine-checked on 100 random pairs)
Kronecker for signed coefficients: use s >= bit_length(2*n*B**2) + 1 bits per slot and decode each slot as a signed digit: if the slot value is >= 2**(s-1) subtract 2**s and carry +1 into the next slot (machine-checked on 100 random pairs with entries in [-1000, 1000])
Kronecker for multivariate polynomials: a bivariate product in degrees (<dx, <dy) is computed by y -> x**(2*dx - 1) (the product has x-degree <= 2*dx - 2 so no wrap into the next y-slot), then packing as above; extends to any number of variables with strides prod(2*d_i - 1) (machine-checked for dx = 5, dy = 4)
Integer multiplication as polynomial multiplication: an integer in base 2**b is a polynomial at x = 2**b with digits in [0, 2**b); multiplication is the polynomial product followed by carries (the coefficients of the product are < n*2**(2b))
Polynomial multiplication over Z by integer multiplication: Kronecker substitution reduces degree-n polynomial products with b-bit coefficients to one integer multiplication of n*(2b + log2 n)-bit numbers; with SSA or GMP-style FFT this costs O(n*b*log(n*b)*loglog) bit operations
Kronecker versus NTT for big coefficients: Kronecker packs the whole problem into one big multiplication and hands scheduling and memory to the integer library; NTT with CRT uses word-size primes and needs a lift per coefficient; both have the same leading complexity and Kronecker wins when a tuned big-integer FFT is available
| coefficient range | Kronecker slot width |
|---|---|
| **Slot width s (smallest s with n*(B - 1)**2 < 2**s)** | |
| coefficients < 2, min length 16 | slot width s = bit_length(n*(B-1)**2) = 5 bits (nonnegative coefficients; every product coefficient < 2**s) |
| coefficients < 256, min length 64 | slot width s = bit_length(n*(B-1)**2) = 22 bits (nonnegative coefficients; every product coefficient < 2**s) |
| coefficients < 65536, min length 1024 | slot width s = bit_length(n*(B-1)**2) = 42 bits (nonnegative coefficients; every product coefficient < 2**s) |
| coefficients < 4294967296, min length 65536 | slot width s = bit_length(n*(B-1)**2) = 80 bits (nonnegative coefficients; every product coefficient < 2**s) |
| coefficients < 1073741824, min length 1048576 | slot width s = bit_length(n*(B-1)**2) = 80 bits (nonnegative coefficients; every product coefficient < 2**s) |
| coefficients < 998244353, min length 1048576 | slot width s = bit_length(n*(B-1)**2) = 80 bits (nonnegative coefficients; every product coefficient < 2**s) |


Polynomial and big-integer multiplication thresholds (count-model, mulmods only; machine-measured on the counts):

NTT polynomial product cost model: three NTTs of size M = 2**ceil(log2(n1 + n2 - 1)) cost 3*(M/2)*log2(M) mulmods plus M pointwise multiplications
Count-model crossovers: the NTT model (3*(M/2)*log2 M + M mulmods) first drops below the schoolbook n**2 multiplications at n = 26 coefficients per operand and below the Karatsuba multiplication count 3**ceil(log2 n) (full recursion down to length 1, additions ignored) at n = 257; real crossovers depend on additions, memory and lazy reduction and are much smaller for NTT in practice
Karatsuba count: K(n) = 3*K(ceil(n/2)), K(1) = 1 gives K(2**k) = 3**k multiplications (machine-checked for k = 10) with exponent log2(3) = 1.585
GMP multiplication ladder: GMP 6.3.0 uses seven algorithms as n grows: basecase, Karatsuba (MUL_TOOM22_THRESHOLD), Toom-3, Toom-4, Toom-6.5, Toom-8.5, and FFT (MUL_FFT_THRESHOLD); the thresholds are tuned per CPU (manual page read)
Unbalanced operands: for n1 << n2 the product of n2-length by n1-length is computed by cutting the long operand into blocks of size n1 and multiplying each pair by NTT of size 2*n1 (overlap-add), total O(n2*log n1); GMP uses Toom-inspired and FFT variants
Middle product and transposition principle: the middle product (the n central coefficients of the product of lengths n and 2n - 1, as needed in a Newton step) can be computed with cyclic transforms of size 2n instead of the 4n needed for the full product, because the wrapped coefficients do not overlap the wanted ones (Hanrot, Quercia and Zimmermann; standard statement, not machine-checked here)

Polynomial inversion, division and series algorithms by NTT:

Newton inversion of power series: g_(2m) = g_m*(2 - f*g_m) mod x**(2m) starting from g_1 = f_0**(-1) doubles the precision each step; each step needs two multiplications of the current size, so the total cost is a geometric sum bounded by a constant times M(n) (machine-checked: f*g = 1 mod x**n for n = 1, 2, 5, 16, 33 over Z_998244353)
Division with remainder by reversal: for a of degree n - 1 and b of degree m - 1 (leading coefficient invertible): q = reverse(reverse(a) * inverse(reverse(b)) mod x**(n - m + 1)), r = a - q*b; cost O(M(n)) (machine-checked on 20 random pairs)
Cost of series operations in units of M(n): inverse, division, logarithm, exponential and square root of a power series are all O(M(n)) ring operations by Newton iteration (constants depend on the variant and are not stated here); all inherit the NTT cost O(n log n) ring operations
Newton iteration for series logarithm and exponential: log f = integral(f'/f), exp f via g <- g*(1 + f - log g) mod x**(2m); both require inversion and multiplication on NTT sizes, giving O(n log n) for fixed word size p (statement from the standard computer-algebra literature, von zur Gathen and Gerhard, Modern Computer Algebra)
Modular composition and power-sum identities: power sums of the roots from the coefficients (Newton identities) are one series inversion/log: sum_k p_k x**k = x*f'(x)/f(x) for the reciprocal polynomial, O(M(n))

==================== FINITE-FIELD FOURIER TRANSFORMS OVER GF(q) AND GF(p**m): CYCLOTOMIC COSETS, REED-SOLOMON AND BCH DECODING (BLAHUT), BERLEKAMP-MASSEY ====================


Fourier transform over GF(q) and its extension fields:

Finite-field Fourier transform definition (Blahut): for a vector a in GF(q)**n with n coprime to the characteristic and alpha in GF(q**m) a primitive n-th root of unity (so n \| q**m - 1): A_k = sum_(j=0..n-1) a_j*alpha**(j*k), k = 0..n-1; inverse a_j = n**(-1)*sum_k A_k*alpha**(-j*k) (n is a unit; for n = q**m - 1 over characteristic p, n = -1 so n**(-1) = -1; for n = 2**m - 1 over GF(2) the factor is 1)
Smallest field containing the n-th roots of unity: GF(q**m) with m = ord_n(q), the multiplicative order of q mod n (machine-checked: the largest cyclotomic coset has exactly ord_n(q) elements); the transform lives in GF(q**m) while the time-domain vector may live in the subfield GF(q)
Conjugacy constraint (Frobenius): a_j in GF(q) for all j iff A_(q*k mod n) = A_k**q for all k; machine-checked for a over GF(2), n = 15, alpha primitive in GF(16): A_(2k mod 15) = A_k**2 for 30 random vectors, and for a over GF(3), n = 8, alpha = 1 + i in GF(9): A_(3k mod 8) = A_k**3 for 20 random vectors
Spectrum constraints from cosets: for a vector over GF(q), components in one cyclotomic coset mod n (under k -> q*k) are Frobenius conjugates, so the spectrum has one free GF(q**\|coset\|) value per coset: sum over cosets of \|coset\| = n degrees of freedom over GF(q)
Inverse transform in GF(2**m) with n = 2**m - 1: a_j = sum_k A_k*alpha**(-j*k) with no scaling since n is odd and 1/n = 1 in characteristic 2 (machine-checked, GF(16), n = 15, random a)
Mattson-Solomon polynomial: the polynomial A(z) = sum_k A_k*z**(n - k) (the spectrum read as a polynomial in the reversed variable) satisfies A(alpha**j) = n*a_j (so a_j = n**(-1)*A(alpha**j)); a cyclic code is the set of c whose Mattson-Solomon polynomial has the prescribed zero/support pattern
Cyclic structure and shifts: cyclic shift of a by s multiplies A_k by alpha**(s*k); a cyclic code is invariant under shifts and its spectrum support is a union of cosets for binary codes; GF(q)-linearity holds for q the field of definition only
Convolution theorem over GF(q**m): the cyclic convolution of vectors over GF(q) corresponds to componentwise product of spectra over GF(q**m); polynomial multiplication in GF(q)[x]/(x**n - 1) is therefore an n-point transform when n \| q**m - 1 and n coprime to the characteristic
Length restrictions: n coprime to the characteristic p (else x**n - 1 = (x**(n/p) - 1)**p has repeated roots and there is no DFT); for repeated-root lengths use the Hasse derivative / repeated-root cyclic codes, not a DFT
Number of primitive n-th roots: phi(n) elements alpha in GF(q**m) have order n; for n = q**m - 1 a primitive element is any of the phi(q**m - 1) generators
| field | primitive polynomial used to build GF(2**m) (all verified primitive) |
|---|---|
| **Primitive polynomials over GF(2), numerically smallest, m = 2..16** | |
| GF(2**2) | x**2 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b111; x has order 2**2 - 1 = 3, verified) |
| GF(2**3) | x**3 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b1011; x has order 2**3 - 1 = 7, verified) |
| GF(2**4) | x**4 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b10011; x has order 2**4 - 1 = 15, verified) |
| GF(2**5) | x**5 + x**2 + 1 (numerically smallest primitive polynomial, bit pattern 0b100101; x has order 2**5 - 1 = 31, verified) |
| GF(2**6) | x**6 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b1000011; x has order 2**6 - 1 = 63, verified) |
| GF(2**7) | x**7 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b10000011; x has order 2**7 - 1 = 127, verified) |
| GF(2**8) | x**8 + x**4 + x**3 + x**2 + 1 (numerically smallest primitive polynomial, bit pattern 0b100011101; x has order 2**8 - 1 = 255, verified) |
| GF(2**9) | x**9 + x**4 + 1 (numerically smallest primitive polynomial, bit pattern 0b1000010001; x has order 2**9 - 1 = 511, verified) |
| GF(2**10) | x**10 + x**3 + 1 (numerically smallest primitive polynomial, bit pattern 0b10000001001; x has order 2**10 - 1 = 1023, verified) |
| GF(2**11) | x**11 + x**2 + 1 (numerically smallest primitive polynomial, bit pattern 0b100000000101; x has order 2**11 - 1 = 2047, verified) |
| GF(2**12) | x**12 + x**6 + x**4 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b1000001010011; x has order 2**12 - 1 = 4095, verified) |
| GF(2**13) | x**13 + x**4 + x**3 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b10000000011011; x has order 2**13 - 1 = 8191, verified) |
| GF(2**14) | x**14 + x**5 + x**3 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b100000000101011; x has order 2**14 - 1 = 16383, verified) |
| GF(2**15) | x**15 + x + 1 (numerically smallest primitive polynomial, bit pattern 0b1000000000000011; x has order 2**15 - 1 = 32767, verified) |
| GF(2**16) | x**16 + x**5 + x**3 + x**2 + 1 (numerically smallest primitive polynomial, bit pattern 0b10000000000101101; x has order 2**16 - 1 = 65535, verified) |

| degree m | count of primitive polynomials over GF(2) (brute force) |
|---|---|
| **Counts of primitive polynomials over GF(2)** | |
| m = 2 | 1 primitive polynomials of degree 2 over GF(2) = phi(3)/2 = 2/2 |
| m = 3 | 2 primitive polynomials of degree 3 over GF(2) = phi(7)/3 = 6/3 |
| m = 4 | 2 primitive polynomials of degree 4 over GF(2) = phi(15)/4 = 8/4 |
| m = 5 | 6 primitive polynomials of degree 5 over GF(2) = phi(31)/5 = 30/5 |
| m = 6 | 6 primitive polynomials of degree 6 over GF(2) = phi(63)/6 = 36/6 |
| m = 7 | 18 primitive polynomials of degree 7 over GF(2) = phi(127)/7 = 126/7 |
| m = 8 | 16 primitive polynomials of degree 8 over GF(2) = phi(255)/8 = 128/8 |

| parameters | count of monic irreducible polynomials of degree m over GF(q) (Gauss formula, brute-force enumerated) |
|---|---|
| **Irreducible polynomial counts** | |
| q = 2, m = 2 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 1 (enumerated and counted) |
| q = 2, m = 3 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 2 (enumerated and counted) |
| q = 2, m = 4 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 3 (enumerated and counted) |
| q = 2, m = 5 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 6 (enumerated and counted) |
| q = 2, m = 6 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 9 (enumerated and counted) |
| q = 3, m = 2 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 3 (enumerated and counted) |
| q = 3, m = 3 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 8 (enumerated and counted) |
| q = 3, m = 4 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 18 (enumerated and counted) |
| q = 5, m = 2 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 10 (enumerated and counted) |
| q = 5, m = 3 | number of monic irreducible polynomials = (1/m)*sum_(d\|m) mu(d)*q**(m/d) = 40 (enumerated and counted) |

| q and n | cyclotomic coset structure (computed) |
|---|---|
| **Cyclotomic cosets for sample (q, n)** | |
| q = 2, n = 3 | 2 cyclotomic cosets mod 3; ord_3(2) = 2 so the splitting field is GF(2**2); coset size counts {1: 1, 2: 1} |
| q = 2, n = 5 | 2 cyclotomic cosets mod 5; ord_5(2) = 4 so the splitting field is GF(2**4); coset size counts {1: 1, 4: 1} |
| q = 2, n = 7 | 3 cyclotomic cosets mod 7; ord_7(2) = 3 so the splitting field is GF(2**3); coset size counts {1: 1, 3: 2} |
| q = 2, n = 9 | 3 cyclotomic cosets mod 9; ord_9(2) = 6 so the splitting field is GF(2**6); coset size counts {1: 1, 2: 1, 6: 1} |
| q = 2, n = 15 | 5 cyclotomic cosets mod 15; ord_15(2) = 4 so the splitting field is GF(2**4); coset size counts {1: 1, 2: 1, 4: 3} |
| q = 2, n = 17 | 3 cyclotomic cosets mod 17; ord_17(2) = 8 so the splitting field is GF(2**8); coset size counts {1: 1, 8: 2} |
| q = 2, n = 21 | 6 cyclotomic cosets mod 21; ord_21(2) = 6 so the splitting field is GF(2**6); coset size counts {1: 1, 2: 1, 3: 2, 6: 2} |
| q = 2, n = 31 | 7 cyclotomic cosets mod 31; ord_31(2) = 5 so the splitting field is GF(2**5); coset size counts {1: 1, 5: 6} |
| q = 2, n = 63 | 13 cyclotomic cosets mod 63; ord_63(2) = 6 so the splitting field is GF(2**6); coset size counts {1: 1, 2: 1, 3: 2, 6: 9} |
| q = 2, n = 73 | 9 cyclotomic cosets mod 73; ord_73(2) = 9 so the splitting field is GF(2**9); coset size counts {1: 1, 9: 8} |
| q = 2, n = 127 | 19 cyclotomic cosets mod 127; ord_127(2) = 7 so the splitting field is GF(2**7); coset size counts {1: 1, 7: 18} |
| q = 2, n = 255 | 35 cyclotomic cosets mod 255; ord_255(2) = 8 so the splitting field is GF(2**8); coset size counts {1: 1, 2: 1, 4: 3, 8: 30} |
| q = 3, n = 4 | 3 cyclotomic cosets mod 4; ord_4(3) = 2 so the splitting field is GF(3**2); coset size counts {1: 2, 2: 1} |
| q = 3, n = 8 | 5 cyclotomic cosets mod 8; ord_8(3) = 2 so the splitting field is GF(3**2); coset size counts {1: 2, 2: 3} |
| q = 3, n = 13 | 5 cyclotomic cosets mod 13; ord_13(3) = 3 so the splitting field is GF(3**3); coset size counts {1: 1, 3: 4} |
| q = 3, n = 26 | 10 cyclotomic cosets mod 26; ord_26(3) = 3 so the splitting field is GF(3**3); coset size counts {1: 2, 3: 8} |
| q = 4, n = 15 | 9 cyclotomic cosets mod 15; ord_15(4) = 2 so the splitting field is GF(4**2); coset size counts {1: 3, 2: 6} |
| q = 4, n = 5 | 3 cyclotomic cosets mod 5; ord_5(4) = 2 so the splitting field is GF(4**2); coset size counts {1: 1, 2: 2} |
| q = 5, n = 24 | 14 cyclotomic cosets mod 24; ord_24(5) = 2 so the splitting field is GF(5**2); coset size counts {1: 4, 2: 10} |
| q = 5, n = 6 | 4 cyclotomic cosets mod 6; ord_6(5) = 2 so the splitting field is GF(5**2); coset size counts {1: 2, 2: 2} |
| q = 2, n = 23 | 3 cyclotomic cosets mod 23; ord_23(2) = 11 so the splitting field is GF(2**11); coset size counts {1: 1, 11: 2} |


Reed-Solomon codes by the transform (Blahut):

Reed-Solomon code over GF(q): length n = q - 1 (cyclic), dimension k, redundancy n - k = 2t: c = inverse transform of a spectrum C with C_j = 0 for 2t consecutive indices (here j = 1..2t) and k free components; minimum distance d = n - k + 1 (MDS, Singleton bound met); RS(7,3) over GF(8): d = 5, brute force over all 511 nonzero codewords
RS encoding in the transform domain: place k message symbols at the non-zero positions of the spectrum, zero at j = 1..2t, then c = IDFT(C); the syndromes S_i = c(alpha**i) = C_i vanish for i = 1..2t (machine-checked for RS(15,9) over GF(16): 300 random messages)
RS syndrome equals error spectrum: for r = c + e: S_i = r(alpha**i) = e(alpha**i) = E_i for i = 1..2t, because C_i = 0 on the check frequencies; the decoder sees 2t consecutive components of the error spectrum
Error locator and spectrum extension: with L <= t errors at positions x_1..x_L (locators X_l = alpha**(x_l)): E_j = sum_l e_l*X_l**j satisfies the linear recurrence with connection polynomial Lambda(z) = prod_l (1 - X_l*z); Lambda from Berlekamp-Massey on E_1..E_2t, then E_j = sum_(i=1..L) Lambda_i*E_(j-i) (char 2: no sign) extends the spectrum to all n components (Blahut transform decoder); e = IDFT(E) and c = r - e (machine-checked: 300 random patterns of 0..3 errors, RS(15,9), every word decoded exactly)
Blahut's theorem (weight = linear complexity): for a in GF(q)**n with n coprime to p, the Hamming weight of a equals the linear complexity of the periodic sequence A_0, A_1, ... of its spectrum (period n) (machine-checked for 100 random vectors over GF(16), n = 15, via Berlekamp-Massey on 2n terms)
BCH bound from consecutive zeros: if the spectrum has d - 1 consecutive zeros C_(b..b+d-2) (b arbitrary, gcd(step, n) = 1 for the generalised form) then every nonzero a has weight >= d: by Blahut's theorem the weight is the linear complexity L of the spectrum sequence, and L <= d - 2 would make d - 1 consecutive zeros force the whole sequence to vanish (Blahut's proof of the BCH bound)
Number of correctable errors and erasures: RS with 2t = n - k redundancy corrects any s erasures and e errors with s + 2e <= 2t; erasures are known positions whose locator polynomial is multiplied into the syndrome (Forney syndromes), standard result not re-derived here
Forney's formula: error value at locator X_l with evaluator Omega(z) = S(z)*Lambda(z) mod z**(2t): e_l = -X_l**(1 - b)*Omega(X_l**(-1))/Lambda'(X_l**(-1)) for first consecutive root alpha**b (standard, not machine-checked here); the transform-domain extension above avoids it
RS(255,223) over GF(2**8): n = 255, k = 223, 2t = 32, corrects t = 16 symbol errors, d = 33; with the CCSDS convention the field polynomial is x**8 + x**7 + x**2 + x + 1 and the generator roots alpha**(11*(112..143)) (recalled from the CCSDS standard, not re-checked; the dimension and t follow from n - k)
Primitive BCH codes (narrow sense): length n = q**m - 1, zeros alpha**1..alpha**(2t): generator g(x) = lcm of the minimal polynomials of alpha**i for i = 1..2t; dimension k = n - \|union of cosets C_i, i = 1..2t\| and designed distance 2t + 1 (dimensions computed from cosets: n = 15 gives k = 11, 7, 5 for t = 1, 2, 3, verified)
BCH decoding by the transform: for binary BCH the syndromes S_1..S_2t over GF(2**m) are E_1..E_2t of the binary error vector; Berlekamp-Massey gives Lambda; the error locations are the inverse roots of Lambda (Chien search) with no error values needed (value is 1); binary BCH syndromes satisfy S_(2i) = S_i**2 so only odd syndromes need computing (verified through the conjugacy constraint above)
Berlekamp-Massey algorithm: given s_0..s_(N-1) over a field it returns the shortest LFSR (connection polynomial Lambda, length L) generating the sequence; O(N**2) field operations; the iteration is: discrepancy d_n = s_n + sum_(i=1..L) Lambda_i*s_(n-i); if d_n = 0 continue; if 2L <= n set L = n + 1 - L and replace Lambda by Lambda - d_n*b**(-1)*z**m*B(z) with B the last length-changing Lambda; correctness machine-checked on 30 random LFSR sequences (recurrence satisfied) and used in the decoders above
Berlekamp-Massey and Euclid: the extended Euclidean algorithm on (z**(2t), S(z)) produces the same Lambda and Omega (Sugiyama); BM is preferred in software for L <= t because of sequential access and O(t**2) cost, with 2t discrepancy computations (bounded by 2t*t multiplications, measured counts below)
Berlekamp-Massey linear-complexity profile: for a sequence of length N the linear complexity profile L_n is nondecreasing with jumps; over GF(q) a random sequence has L_n about n/2; a sequence with L_(2L) = L is determined by 2L terms (the unique extension used in transform decoding)
| syndrome count | measured Berlekamp-Massey cost on GF(2**8) with exactly t random errors |
|---|---|
| **Measured Berlekamp-Massey multiplication counts** | |
| t = 1 errors, 2t = 2 syndromes over GF(2**8) | locator degree 1 found; field multiplications (nonzero operands, this implementation) min 3, max 5 over 20 random error patterns; bound O(t**2) |
| t = 2 errors, 2t = 4 syndromes over GF(2**8) | locator degree 2 found; field multiplications (nonzero operands, this implementation) min 13, max 13 over 20 random error patterns; bound O(t**2) |
| t = 3 errors, 2t = 6 syndromes over GF(2**8) | locator degree 3 found; field multiplications (nonzero operands, this implementation) min 22, max 25 over 20 random error patterns; bound O(t**2) |
| t = 4 errors, 2t = 8 syndromes over GF(2**8) | locator degree 4 found; field multiplications (nonzero operands, this implementation) min 38, max 41 over 20 random error patterns; bound O(t**2) |
| t = 5 errors, 2t = 10 syndromes over GF(2**8) | locator degree 5 found; field multiplications (nonzero operands, this implementation) min 55, max 61 over 20 random error patterns; bound O(t**2) |
| t = 6 errors, 2t = 12 syndromes over GF(2**8) | locator degree 6 found; field multiplications (nonzero operands, this implementation) min 78, max 85 over 20 random error patterns; bound O(t**2) |
| t = 7 errors, 2t = 14 syndromes over GF(2**8) | locator degree 7 found; field multiplications (nonzero operands, this implementation) min 109, max 113 over 20 random error patterns; bound O(t**2) |
| t = 8 errors, 2t = 16 syndromes over GF(2**8) | locator degree 8 found; field multiplications (nonzero operands, this implementation) min 136, max 145 over 20 random error patterns; bound O(t**2) |

| narrow-sense BCH | dimensions k by designed error-correction capability t (computed from cyclotomic cosets) |
|---|---|
| **Binary BCH dimension table** | |
| n = 15 | narrow-sense binary BCH (zeros alpha**1..alpha**(2t)) dimensions k = n - \|union of the cosets of 1..2t\|: t=1:k=11, t=2:k=7, t=3:k=5, t=4:k=1, t=5:k=1, t=6:k=1, t=7:k=1, t=8:k=1, t=9:k=1, t=10:k=1 |
| n = 31 | narrow-sense binary BCH (zeros alpha**1..alpha**(2t)) dimensions k = n - \|union of the cosets of 1..2t\|: t=1:k=26, t=2:k=21, t=3:k=16, t=4:k=11, t=5:k=11, t=6:k=6, t=7:k=6, t=8:k=1, t=9:k=1, t=10:k=1 |
| n = 63 | narrow-sense binary BCH (zeros alpha**1..alpha**(2t)) dimensions k = n - \|union of the cosets of 1..2t\|: t=1:k=57, t=2:k=51, t=3:k=45, t=4:k=39, t=5:k=36, t=6:k=30, t=7:k=24, t=8:k=18, t=9:k=18, t=10:k=18 |
| n = 127 | narrow-sense binary BCH (zeros alpha**1..alpha**(2t)) dimensions k = n - \|union of the cosets of 1..2t\|: t=1:k=120, t=2:k=113, t=3:k=106, t=4:k=99, t=5:k=92, t=6:k=85, t=7:k=78, t=8:k=71, t=9:k=71, t=10:k=64 |


==================== CHARACTER TRANSFORMS ON FINITE ABELIAN GROUPS, GAUSS SUMS AND RAMANUJAN SUMS ====================


Fourier transform on a finite abelian group over Z_p:

Group transform with values in Z_p: for G = Z_(n1) x ... x Z_(nr) and a prime p with exp(G) = lcm(n_i) dividing p - 1: with w_i primitive n_i-th roots in Z_p, F(s) = sum_(g in G) f(g)*prod_i w_i**(g_i*s_i); inverse f(g) = \|G\|**(-1)*sum_s F(s)*prod_i w_i**(-g_i*s_i); the group convolution maps to the pointwise product (machine-checked for G = Z_4 x Z_4, p = 17: inverse and convolution theorem on random data)
Characters of G valued in Z_p exist iff exp(G) divides p - 1: the group Hom(G, Z_p*) has \|G\| elements exactly when exp(G) \| p - 1 (Z_p* is cyclic of order p - 1); otherwise a character field GF(p**m) with exp(G) \| p**m - 1 is needed
Orthogonality over a finite abelian group: sum_(g in G) chi(g) = \|G\| if chi is trivial and 0 otherwise; the characters form a group isomorphic to G (noncanonically); the dual transform is the same construction with the dual group
Walsh-Hadamard as the group Z_2**n transform: characters (-1)**(s.g) over Z_2**n; over Z_p all p**n-point group NTTs with n coordinates are n-dimensional length-p NTTs; the Walsh and Vilenkin-Chrestenson details are in the sibling catalog on the Walsh-Hadamard transform (T07)
Multidimensional NTT as a group transform: the d-dimensional NTT of a tensor of shape N1 x ... x Nd over Z_p is the group transform of Z_N1 x ... x Z_Nd and is computed by row-column application of the 1-D NTTs (cost sum over axes), valid whenever each N_i divides p - 1
Cyclic group Z_N with N coprime factors (Good-Thomas): Z_N = Z_N1 x Z_N2 for gcd(N1, N2) = 1 so a length-N NTT with N \| p - 1 becomes a 2-D NTT of size N1 x N2 with no twiddles (CRT index map); verified mod p in the fallback part
Dirichlet characters and Rader: for a prime modulus N the multiplicative group Z_N* is cyclic of order N - 1; its characters give the Rader decomposition of the length-N transform into a cyclic convolution of length N - 1 (algorithm in the sibling FFT catalog T02, fallback part here for Z_p)
Uncertainty principle on Z_N (Donoho-Stark): for nonzero complex x on Z_N: \|supp x\|*\|supp X\| >= N (machine-checked on 150 random sparse vectors for N = 6, 8, 12); for N prime \|supp x\| + \|supp X\| >= N + 1 (Tao 2005, from Chebotarev's theorem that every square submatrix of the DFT matrix of prime size is nonsingular)
Chebotarev analogue modulo p: over Z_p the minors of the prime-size NTT matrix need not stay nonzero in general; for the four tested pairs (p, N) = (11, 5), (31, 5), (29, 7), (41, 5) every square submatrix was nonsingular (table below), while for the composite length N = 4 modulo p = 5 singular 2 x 2 submatrices exist (machine-checked); no theorem is claimed beyond these checks
BCH bound as the finite-field uncertainty principle: a nonzero vector whose spectrum has d - 1 consecutive zero components has Hamming weight >= d (see Blahut's theorem in the finite-field part); it plays the role of the support product bound over GF(q)
| (p, N) | minor check over Z_p (all square submatrices enumerated) |
|---|---|
| **Prime-length NTT matrix minors** | |
| p = 11, N = 5 | 251 square submatrices of the 5x5 NTT matrix, 0 singular modulo p |
| p = 31, N = 5 | 251 square submatrices of the 5x5 NTT matrix, 0 singular modulo p |
| p = 29, N = 7 | 3431 square submatrices of the 7x7 NTT matrix, 0 singular modulo p |
| p = 41, N = 5 | 251 square submatrices of the 5x5 NTT matrix, 0 singular modulo p |


Gauss sums:

Quadratic Gauss sum over Z_N: g(N) = sum_(n=0..N-1) e**(2*pi*i*n**2/N) = (1 + i)*sqrt(N) if N = 0 mod 4, sqrt(N) if N = 1 mod 4, 0 if N = 2 mod 4, i*sqrt(N) if N = 3 mod 4 (machine-checked for N = 1..59 to 1e-8)
Legendre-twisted Gauss sum: for an odd prime p and p not dividing a: sum_n e**(2*pi*i*a*n**2/p) = (a/p)*g(p) with (a/p) the Legendre symbol (machine-checked for p = 7, 13 and all a)
Gauss sum of a character pair: G(chi, psi) = sum_(x in F_p*) chi(x)*psi(x) with chi a multiplicative and psi an additive character, both nontrivial: \|G\|**2 = p (machine-checked for p = 7, 11, 13 and every nontrivial multiplicative character of the cyclic group)
Gauss sum and the DFT matrix trace: the trace of the unnormalised DFT matrix F_N = (e**(-2*pi*i*j*k/N)) equals the quadratic Gauss sum conj(g(N)) up to the conjugation convention; the eigenvalue multiplicities of F_N follow from it (details in the sibling DFT catalog)
Gauss sums over finite fields with the NTT: for a field GF(q) the additive characters psi_a(x) = zeta_p**Tr(a*x) are the transform kernel of the finite-field Fourier transform on the additive group; their sums over multiplicative characters are the Gauss sums, used in Stickelberger's theorem and to count solutions of x**n = a
| p | quadratic Gauss sum G(1;p) (numeric value and closed form, each compared to the direct sum) |
|---|---|
| **Values of the quadratic Gauss sum** | |
| p = 3 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 1.732051i (p = 3 mod 4) |
| p = 5 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 2.236068 (p = 1 mod 4) |
| p = 7 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 2.645751i (p = 3 mod 4) |
| p = 11 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 3.316625i (p = 3 mod 4) |
| p = 13 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 3.605551 (p = 1 mod 4) |
| p = 17 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 4.123106 (p = 1 mod 4) |
| p = 19 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 4.358899i (p = 3 mod 4) |
| p = 23 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 4.795832i (p = 3 mod 4) |
| p = 29 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 5.385165 (p = 1 mod 4) |
| p = 31 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 5.567764i (p = 3 mod 4) |
| p = 37 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 6.082763 (p = 1 mod 4) |
| p = 41 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = sqrt(p) = 6.403124 (p = 1 mod 4) |
| p = 43 | G(1;p) = sum_(n=0..p-1) e**(2*pi*i*n**2/p) = i*sqrt(p) = 6.557439i (p = 3 mod 4) |


Ramanujan sums and their transforms:

Ramanujan sum: c_q(n) = sum_(a mod q, gcd(a,q) = 1) e**(2*pi*i*a*n/q); closed form c_q(n) = mu(q/gcd(q,n))*phi(q)/phi(q/gcd(q,n)) (von Sterneck/Holder), always an integer (machine-checked for q < 40, n < 40)
Ramanujan sum as a DFT: c_N(k) is the DFT (kernel e**(+2*pi*i*j*k/N)) of the indicator of the units {j mod N: gcd(j,N) = 1}; in particular its transform is real and integer (machine-checked N = 30, k = 7)
Multiplicativity in q: c_(q1*q2)(n) = c_(q1)(n)*c_(q2)(n) for gcd(q1, q2) = 1 (machine-checked on four coprime pairs for n < 20)
Divisor-sum identity: sum_(d\|q) c_d(n) = q if q divides n and 0 otherwise (machine-checked q, n < 30); special values c_q(0) = phi(q), c_q(1) = mu(q)
Orthogonality of Ramanujan sums: sum_(n=1..N) c_q(n)*c_r(n) = N*phi(q) if q = r is a divisor of N and 0 for distinct divisors q, r of N, so the Ramanujan-Fourier expansion of N-periodic arithmetic functions f(n) = sum_(q\|N) a_q*c_q(n) (statement from the literature on Ramanujan expansions, not machine-checked here beyond the divisor-sum identity)
DFT of gcd-class functions: a function on Z_N depending only on gcd(n,N) has a DFT depending only on gcd(k,N) (it is a combination of Ramanujan sums); this is the Ramanujan-subspace structure used in period detection

==================== LATTICE-BASED CRYPTOGRAPHY: NEGACYCLIC AND INCOMPLETE NTT WITH EXACT PARAMETERS ====================


Ring-LWE ring and the negacyclic NTT:

Ring R_q = Z_q[x]/(x**n + 1): n a power of two; the product in R_q is the negacyclic convolution; for q = 1 mod 2n the polynomial x**n + 1 splits into n linear factors over Z_q and a full negacyclic NTT of n evaluations at psi**(2k+1) exists (psi a primitive 2n-th root)
Condition q = 1 mod 2n: a prime q supports a full length-n negacyclic NTT iff 2n \| q - 1; for q = 1 mod n but not mod 2n the factorisation x**n + 1 = prod (x**2 - zeta_i) gives an incomplete NTT (below)
RNS modulus chains for homomorphic encryption: BFV/BGV/CKKS use q = product of word-size primes q_i = 1 mod 2n so each residue ring has its own negacyclic NTT; ring dimensions n = 2**10 .. 2**17 need 2n \| q_i - 1 (tables below give the smallest and largest such primes)
Cost of a negacyclic NTT: (n/2)*log2(n) butterflies for the merged transform (see algorithm part); a product of two ring elements takes 2 forward NTTs, n pointwise mulmods, 1 inverse NTT; Kyber and Dilithium inline-optimise these with Montgomery arithmetic (reduction part)

Kyber / ML-KEM (q = 3329, n = 256) and the incomplete NTT:

ML-KEM / Kyber ring parameters: n = 256, q = 3329 = 13*2**8 + 1 (prime, machine-checked), zeta = 17 a primitive 256th root of unity (17**128 = -1), so only 2n = 512 does not divide q - 1 = 3328: no 512th root exists and the NTT is incomplete (FIPS 203 final page and CRYSTALS-Kyber site read for the use of q = 3329 and 17)
Incomplete NTT factorisation: x**256 + 1 = prod_(m=0..127) (x**2 - 17**(2*brv_7(m) + 1)) over Z_3329 and every quadratic factor is irreducible because 17**(odd) is a quadratic non-residue (17**1664 = -1; machine-checked for all odd exponents below 256); the NTT output is 128 residues a_m(x) = a mod (x**2 - zeta_m) of degree 1 (machine-checked against direct reduction for four m)
Incomplete NTT layers: 7 layers of 128 butterflies each (896 butterflies in total) from length 256 down to degree-1 residues; the zeta used in layer-block k is 17**brv_7(k) (k = 1..127); the inverse butterfly is (x, y) -> (x + y, (y - x)*zeta') with zeta' = 17**brv_7(k') for k' running from 127 down to 1 (note 17**128 = -1 gives 17**(128 - e) = -17**(-e), i.e. zeta' = -zeta**(-1) of the matching forward block) followed by the scale 128**(-1) = 3303 (machine-checked: recovers the product below)
Basemul in Z_q[x]/(x**2 - zeta): (a0 + a1*x)*(b0 + b1*x) = (a0*b0 + a1*b1*zeta) + (a0*b1 + a1*b0)*x: 5 mulmods (4 products plus the zeta multiplication; 4 if a1*zeta is precomputed); 128 basemuls per ring product (machine-checked: inverse NTT of the basemul output equals the direct negacyclic product for three random pairs)
ML-KEM parameter sets: ML-KEM-512, -768, -1024 use module rank k = 2, 3, 4 over the same ring R_3329 (n = 256); only the rank changes the NTT count (k forward NTTs of the secret, k of the noise, k inverse NTTs; counts in the ML-KEM specification, recalled not re-derived)
Why no full NTT in Kyber: the designers chose q = 3329 so that q is small (12 bits, coefficients fit in int16) and q = 1 mod 256 only; adding q = 1 mod 512 would force a larger prime; one layer is lost, costing 128 basemuls instead of 256 pointwise products

Dilithium / ML-DSA (q = 8380417, n = 256):

ML-DSA / Dilithium ring parameters: n = 256, q = 8380417 = 2**23 - 2**13 + 1 (prime), q - 1 = 2**13*1023, zeta = 1753 is a primitive 512th root (order 512 and 1753**256 = -1; machine-checked), so x**256 + 1 splits completely: a full negacyclic NTT with 8 layers of 128 butterflies = 1024 butterflies
Dilithium zeta table: zetas[i] = 1753**brv_8(i) * 2**32 mod q (Montgomery factor R = 2**32, R mod q = 4193792) with centered representatives; the table values at i = 1, 2, 3 computed here are 25847, -2608894, -518909 (the first nonzero entries of the reference table; entry 0 is the Montgomery form of 1)
Dilithium reduction ranges: coefficients are kept centered in (-q, q) with signed 32-bit Montgomery reduction (reduction part); q < 2**23 leaves 8 bits of headroom in int32 so several butterfly layers run without reduction

NewHope and Falcon (q = 12289):

NewHope parameters: NewHope (Alkim, Ducas, Poppelmann, Schwabe 2015, ePrint 2015/1092; abstract read) uses q = 12289 = 3*2**12 + 1 (prime) with n = 1024 (and 512): q - 1 = 2**12*3 so 2n = 2048 divides q - 1; gamma = 7 has order 2048 and omega = gamma**2 = 49 has order 1024 (machine-checked)
Falcon ring: Falcon uses the same q = 12289 with n = 512 or 1024 and the negacyclic NTT for the public-key arithmetic (statement from the Falcon specification, from memory)
Pre-twist form used by NewHope: a(x) is multiplied by gamma**i (the psi pre-weights), transformed with omega and the pointwise product inverted with omega**(-1) and post-weights gamma**(-i)*n**(-1) (equivalent to the merged form in the algorithm part)
Power-of-two modulus alternatives: Saber and NTRU-type schemes with q = 2**k have no NTT; products use Toom-Cook/Karatsuba or an NTT over a larger auxiliary prime with CRT and exactness bound n*q**2 (the exactness rule of the CRT part), statement-level
| n | smallest prime q = 1 mod 2n (computed, verified prime) |
|---|---|
| **Smallest NTT primes for negacyclic length n** | |
| n = 256 | smallest prime q = 1 mod 2n = 512: q = 7681 (k = 15) |
| n = 512 | smallest prime q = 1 mod 2n = 1024: q = 12289 (k = 12) |
| n = 1024 | smallest prime q = 1 mod 2n = 2048: q = 12289 (k = 6) |
| n = 2048 | smallest prime q = 1 mod 2n = 4096: q = 12289 (k = 3) |
| n = 4096 | smallest prime q = 1 mod 2n = 8192: q = 40961 (k = 5) |
| n = 8192 | smallest prime q = 1 mod 2n = 16384: q = 65537 (k = 4) |
| n = 16384 | smallest prime q = 1 mod 2n = 32768: q = 65537 (k = 2) |
| n = 32768 | smallest prime q = 1 mod 2n = 65536: q = 65537 (k = 1) |

| n and bound | largest prime q = 1 mod 2n below the bound (computed, verified prime) |
|---|---|
| **Largest NTT primes below 2**30 and 2**60** | |
| n = 256, below 2**30 | largest prime q = 1 mod 2n: q = 1073738753 |
| n = 256, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606844417 |
| n = 512, below 2**30 | largest prime q = 1 mod 2n: q = 1073738753 |
| n = 512, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606830593 |
| n = 1024, below 2**30 | largest prime q = 1 mod 2n: q = 1073707009 |
| n = 1024, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606830593 |
| n = 2048, below 2**30 | largest prime q = 1 mod 2n: q = 1073692673 |
| n = 2048, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606830593 |
| n = 4096, below 2**30 | largest prime q = 1 mod 2n: q = 1073692673 |
| n = 4096, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606830593 |
| n = 8192, below 2**30 | largest prime q = 1 mod 2n: q = 1073692673 |
| n = 8192, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606830593 |
| n = 16384, below 2**30 | largest prime q = 1 mod 2n: q = 1073643521 |
| n = 16384, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606748673 |
| n = 32768, below 2**30 | largest prime q = 1 mod 2n: q = 1073479681 |
| n = 32768, below 2**60 | largest prime q = 1 mod 2n: q = 1152921504606584833 |


==================== ZERO-KNOWLEDGE PROOF SYSTEMS, HARDWARE AND PARALLEL NTT FACTS ====================


Scalar fields of pairing curves and the FFT domain:

| field | parameters (all verified: primality, factorisation of r - 1, root order) |
|---|---|
| **Scalar fields r of common pairing curves** | |
| BN254 scalar field r | r = 21888242871839275222246405745257275088548364400416034343698204186575808495617 (hex 0x30644e72e131a029b85045b68181585d2833e84879b9709143e1f593f0000001); 254 bits; r - 1 = 2**28*3**2*13*29*983*11003*237073*405928799*1670836401704629*13818364434197438864469338081; two-adicity 28; smallest primitive root 5; maximal power-of-two NTT length 2**28 |
| BLS12-381 scalar field r | r = 52435875175126190479447740508185965837690552500527637822603658699938581184513 (hex 0x73eda753299d7d483339d80809a1d80553bda402fffe5bfeffffffff00000001); 255 bits; r - 1 = 2**32*3*11*19*10177*125527*859267*906349**2*2508409*2529403*52437899*254760293**2; two-adicity 32; smallest primitive root 7; maximal power-of-two NTT length 2**32 |

BN254 (alt_bn128) scalar field two-adicity: r - 1 = 2**28*3**2*13*29*983*11003*237073*405928799*1670836401704629*13818364434197438864469338081 (verified by multiplication; the last factor is only a probable prime by 12-base Miller-Rabin); two-adicity 28, so power-of-two evaluation domains up to 2**28; smallest primitive root 5 (machine-checked); w_(2**28) = 5**((r-1)/2**28)
BLS12-381 scalar field two-adicity: r = 0x73eda753...00000001 (255 bits), r - 1 = 2**32*3*11*19*10177*125527*859267*906349**2*2508409*2529403*52437899*254760293**2 (verified by multiplication and primality of each factor); two-adicity 32; smallest primitive root 7; w = 7**((r-1)/2**32) = 0x16a2a19edfe81f20d09b681922c813b4b63683508c2280b93829971f439f0d2b (machine-checked, order exactly 2**32)
Domain size rule in SNARKs: a circuit with m constraints/gates uses a multiplicative subgroup H of size n = 2**ceil(log2 m) (so m <= 2**28 for BN254 and 2**32 for BLS12-381 without extra tricks); the vanishing polynomial of H is Z_H(x) = x**n - 1, evaluated at a coset g*H by the shifted-NTT (pre-weights g**i)
Coset NTT (low-degree extension): evaluating a degree-<n polynomial on g*H (g not in H) is a pre-multiplication a_i -> a_i*g**i followed by the length-n NTT; a blow-up factor 2**b needs 2**b cosets or one NTT of length n*2**b with zero padding; used in STARK/FRI and PLONK quotient computation
Groth16 / PLONK prover transforms: the prover performs a constant number (a handful to a few dozen, scheme dependent) of size-n NTT/INTT pairs over the scalar field plus the multi-scalar multiplications; the FFTs are not the bottleneck at scale but are significant on GPUs (statement level)
Small-field STARK primes: BabyBear 2013265921 = 15*2**27 + 1, KoalaBear 2130706433 = 127*2**24 + 1, Goldilocks 2**64 - 2**32 + 1 and Mersenne-31 (circle FFT) are chosen for 32/64-bit native arithmetic; two-adicities 27, 24, 32 and 31 (circle group order 2**31); extension fields of degree 4 or 5 supply the security-level challenge space (see the special-primes part for verified values)
cp-algorithms NTT example modulus: 7340033 = 7*2**20 + 1: the listed constant 5 is a primitive 2**20-th root of unity (order exactly 2**20, not a primitive root of p, whose smallest primitive root is 3), 4404020 = 5**(-1) mod p, maximal length 2**20, as in the competitive programming reference (read); machine-checked here

Hardware, SIMD, GPU and cache-aware NTT:

Four-step NTT: for N = N1*N2 with index n = N2*n1 + n2 and k = k1 + N1*k2: (1) N2 column NTTs of length N1, (2) multiply element (n2, k1) by w**(n2*k1), (3) N1 row NTTs of length N2, (4) read out transposed; machine-checked against the direct NTT for (N1, N2) = (4, 8), (8, 8), (16, 4), (2, 32) with p = 998244353; the twiddle step is the only non-NTT multiplication
Six-step NTT: four-step with explicit transposes before and after each batch of short NTTs so that every short NTT works on contiguous memory; 3 transposes, 2 batches of short NTTs, 1 twiddle pass
Memory traffic of the radix-2 NTT: each of the log2(N) layers reads and writes N words; fusing r layers (radix-2**r kernels) divides the passes by r; the working set of a GPU thread block or L2-resident block of size B performs log2(B) layers per pass, the remaining log2(N/B) layers use strided access (bandwidth-bound regime)
Twiddle storage for hardware: N/2 twiddles per transform size, or N - 1 for stage-major layout; with Shoup pairs twice that; on-the-fly generation costs one mulmod per butterfly and is only used when memory is the limit
SIMD lanes and the 32-bit Montgomery multiply: a 32-bit modular multiplication on SIMD needs the 32x32 -> 64 multiplication of even and odd lanes separately; word primes below 2**31 and signed Montgomery (reduction part) let 8 lanes of 32 bits process a butterfly per instruction group with lazy reduction
Butterfly count as the unit of hardware cost: an NTT of length N has (N/2)*log2(N) butterflies and the pipelined single-path-delay-feedback hardware design performs one butterfly per cycle per stage; counts given by the algorithm part are exact, cycle numbers depend on the design and are not stated
Batching: for many independent NTTs the structure-of-arrays layout (one lane per transform) removes all shuffles; this is the standard layout in lattice-crypto vector code (Kyber/Dilithium AVX2 implementations process multiple coefficients per register after the first layers)

==================== EXACT VECTORS, ALGEBRAIC ALGORITHMS ON NTT-FRIENDLY POINTS AND SMOOTH LENGTHS ====================


Worked NTT test vectors (every value computed by the direct O(N**2) definition and cross-checked by the fast algorithm or the inverse):

| input | result |
|---|---|
| **NTT and convolution test vectors** | |
| p = 17, N = 8, w = 2, a = [1,2,3,4,0,0,0,0] | NTT = [10, 15, 7, 13, 15, 11, 6, 16]; INTT recovers a |
| p = 5, N = 4, w = 2, a = [1,0,0,0] | NTT = [1, 1, 1, 1] (all ones); matches the 4 x 4 matrix over Z_5 with rows (1,1,1,1), (1,2,4,3), (1,4,1,4), (1,3,4,2) |
| p = 5, N = 4, w = 2, a = [1,2,3,4] | NTT = [0, 4, 3, 2] |
| p = 998244353, N = 8, w = 372528824, a = [1..8] | NTT = [36, 894301004, 346334868, 201631260, 998244349, 796613085, 651909477, 103943341] |
| p = 17, N = 16, w = 3 (primitive root), a = [1..16] | NTT = [0, 8, 2, 15, 7, 4, 6, 5, 9, 13, 12, 14, 11, 3, 16, 10] |
| p = 97, N = 8, w = 64, a = [1,0,0,0,0,0,0,0] shifted by 3 | NTT = [1, 50, 75, 64, 96, 47, 22, 33] (= powers w**(3k)) |
| p = 998244353 cyclic convolution of [1,2,3] and [4,5,6] with N = 8 | result [4, 13, 28, 27, 18] = [4, 13, 28, 27, 18], zeros afterwards |
| 123456789*11111 in base 10 digits by a length-16 NTT mod 998244353 | coefficients [9, 17, 24, 30, 35, 30, 25, 20, 15, 10, 6, 3, 1] evaluate at 10 to 1371728382579 |

| p and N | primitive N-th roots of unity modulo p (all orders verified) |
|---|---|
| **Primitive roots of unity modulo small primes** | |
| p = 17, N = 4 | primitive N-th roots of unity: [4, 13] (2 = phi(4)) |
| p = 17, N = 8 | primitive N-th roots of unity: [2, 8, 9, 15] (4 = phi(8)) |
| p = 17, N = 16 | primitive N-th roots of unity: [3, 5, 6, 7, 10, 11, 12, 14] (8 = phi(16)) |
| p = 97, N = 4 | primitive N-th roots of unity: [22, 75] (2 = phi(4)) |
| p = 97, N = 8 | primitive N-th roots of unity: [33, 47, 50, 64] (4 = phi(8)) |
| p = 97, N = 16 | primitive N-th roots of unity: [8, 12, 18, 27, 70, 79, 85, 89] (8 = phi(16)) |
| p = 193, N = 4 | primitive N-th roots of unity: [81, 112] (2 = phi(4)) |
| p = 193, N = 8 | primitive N-th roots of unity: [9, 43, 150, 184] (4 = phi(8)) |
| p = 193, N = 16 | primitive N-th roots of unity: [3, 27, 50, 64, 129, 143, 166, 190] (8 = phi(16)) |
| p = 257, N = 4 | primitive N-th roots of unity: [16, 241] (2 = phi(4)) |
| p = 257, N = 8 | primitive N-th roots of unity: [4, 64, 193, 253] (4 = phi(8)) |
| p = 257, N = 16 | primitive N-th roots of unity: [2, 8, 32, 128, 129, 225, 249, 255] (8 = phi(16)) |


Mixed-radix lengths and smooth transform sizes over Z_p:

Radix-3 and mixed-radix NTT: if r \| p - 1 the recursive Cooley-Tukey step splits a length-N NTT (r \| N, N \| p - 1) into r NTTs of length N/r, twiddles w**(i*k) and an r-point NTT with root w**(N/r); machine-checked for N = 96 = 2**5*3 modulo 7681 = 15*2**9 + 1 against the direct NTT
Available radices: the usable radices are exactly the prime factors of p - 1 (with multiplicity limits from its factorisation); a prime with p - 1 divisible by 3 supports 2**a*3**b lengths, which reduces padding waste from up to 2x to about 1.33x (table below)
Prime factors of p - 1 for common NTT primes: 998244353: {2, 7, 17}; 7681: {2, 3, 5}; 12289: {2, 3}; 40961: {2, 5}; 65537: {2}; 786433 = 3*2**18 + 1: {2, 3}; 469762049 = 7*2**26 + 1: {2, 7}; 167772161 = 5*2**25 + 1: {2, 5} (each computed by factoring p - 1)
| prime p | smooth-length structure (computed) |
|---|---|
| **Radices available for sample primes** | |
| 7681 | p - 1 = 2**9*3*5; radices available: [2, 3, 5]; largest length of the form 2**a*3**b: 1536 |
| 12289 | p - 1 = 2**12*3; radices available: [2, 3]; largest length of the form 2**a*3**b: 12288 |
| 40961 | p - 1 = 2**13*5; radices available: [2, 5]; largest length of the form 2**a*3**b: 8192 |
| 65537 | p - 1 = 2**16; radices available: [2]; largest length of the form 2**a*3**b: 65536 |
| 786433 | p - 1 = 2**18*3; radices available: [2, 3]; largest length of the form 2**a*3**b: 786432 |
| 3221225473 | p - 1 = 2**30*3; radices available: [2, 3]; largest length of the form 2**a*3**b: 3221225472 |
| 998244353 | p - 1 = 2**23*7*17; radices available: [2, 7, 17]; largest length of the form 2**a*3**b: 8388608 |
| 469762049 | p - 1 = 2**26*7; radices available: [2, 7]; largest length of the form 2**a*3**b: 67108864 |
| 167772161 | p - 1 = 2**25*5; radices available: [2, 5]; largest length of the form 2**a*3**b: 33554432 |


Evaluation, interpolation and shifts on NTT-friendly points:

NTT = evaluation at roots of unity: the NTT of the coefficient vector of f (degree < N) is (f(w**k))_(k=0..N-1); the INTT is interpolation from these values (machine-checked N = 16)
Evaluation on a geometric progression (chirp z over Z_p): f(q**k) for k = 0..m-1 with any q (a root of unity not required): use j*k = C(j+k,2) - C(j,2) - C(k,2), so f(q**k) = q**(-C(k,2))*sum_j (f_j*q**(-C(j,2)))*q**(C(j+k,2)), one linear convolution of lengths n and n + m (machine-checked for n = 9, m = 13); the identity holds in any ring where q is a unit
Taylor shift by one convolution: f(x + c) = sum_k g_k*x**k with g_k = (1/k!)*sum_(j>=k) (j!*f_j)*c**(j-k)/(j-k)!: a correlation of (j!*f_j) with (c**i/i!), needs n! invertible, i.e. n < p (machine-checked against binomial expansion, n = 12)
Multipoint evaluation by subproduct tree: build the tree of products prod (x - x_i) over the points (bottom-up with NTT products) then reduce f modulo the node polynomials top-down; O(M(n)*log n) ring operations with fast division (machine-checked with a naive-division implementation for 16 random points)
Interpolation by subproduct tree: with m(x) = prod (x - x_i): f = sum_i (v_i/m'(x_i))*m(x)/(x - x_i), computed bottom-up as combine(L, R) = L*m_right + R*m_left with weights v_i/m'(x_i) (m'(x_i) from one multipoint evaluation of m'); O(M(n)*log n) (machine-checked: recovered polynomial reproduces 16 random values)
Interpolation on a coset or on roots of unity: if the points are g*w**k the interpolation is an INTT followed by the post-weights g**(-i); general points need the subproduct tree, hence the preference of NTT-friendly evaluation sets in SNARK systems
Remaindering and CRT for polynomials: the same tree gives simultaneous remainders f mod m_i for pairwise coprime moduli, and the inverse (Chinese remaindering) by the interpolation formula with m_i' replaced by the modular inverses of M/m_i mod m_i; cost O(M(n)*log n)
Random-point verification of a product (Freivalds / Schwartz-Zippel): to check c = a*b over Z_p evaluate at a random r: a(r)*b(r) = c(r) mod p; a wrong c of degree d passes with probability at most d/p; machine-checked: a single coefficient error was detected in 200 of 200 random points, p = 998244353; cost O(n) per check versus O(n log n) for the product

==================== FALLBACK AND APPROXIMATION METHODS: NUMBER-THEORETIC TRANSFORMS ====================


Diagnosis: which fallback applies when no plain NTT fits:

| situation | decision and method (conditions) |
|---|---|
| **Diagnosis of the modulus and length** | |
| length N not dividing p - 1 for the wanted modulus | (a) pick another word prime p = 1 mod N (Dirichlet: exists; scan k*N + 1); (b) if N = N1*N2 coprime use Good-Thomas over Z_p only with N1, N2 \| p - 1; (c) if N is a prime factor outside p - 1, use Rader/Bluestein through a larger power-of-two cyclic convolution; (d) pad to the next smooth length when it is cheaper (smooth-length table above) |
| length is a power of two but p lacks two-adicity | use CRT with several primes of large two-adicity (table of primes), or the Schonhage-Strassen ring Z/(2**n + 1) with power-of-two roots built in, or the complex FFT with limb splitting |
| coefficient bound exceeds p | raise the prime count by the CRT formula (exact: product of primes greater than the true coefficient bound) or split the inputs into limbs; detect overflow with the top mixed-radix digit (below) |
| modulus is arbitrary (not NTT friendly, e.g. 10**9 + 7 or 2**64) | convolve exactly over Z with three or more NTT primes then reduce, or use double-precision FFT with 15-bit splitting (four-FFT or three-FFT variants, exact up to the stated lengths) |
| no integer exactness needed (approximate real convolution) | use the complex FFT of the sibling catalog T02; the NTT gives nothing over the floating-point FFT for rounded outputs |
| operand size beyond a few thousand limbs | switch to the Schonhage-Strassen scheme with Fermat-ring butterflies (rotations) or to nested 2-D (four-step) NTT for cache efficiency |


Exact-method extensions over Z_p (all machine-checked against the direct NTT):

Good-Thomas (prime-factor) NTT over Z_p: for N = N1*N2 with gcd(N1, N2) = 1 and N \| p - 1: input map n = N2*n1 + N1*n2 (mod N), output map k = N2*i1*k1 + N1*i2*k2 (mod N) with i1 = N2**(-1) mod N1, i2 = N1**(-1) mod N2; the N1 x N2 grid is transformed by independent NTTs with roots w**(N2**2*i1) and w**(N1**2*i2) of orders N1 and N2, no twiddle multiplications (machine-checked for (N1, N2) = (3, 5), (5, 16), (15, 16), (3, 32), p = 7681)
Rader's algorithm over Z_p: for a prime length N with N \| p - 1 and g a primitive root modulo N: A[g**(-q)] = a[0] + sum_(r=0..N-2) a[g**r]*w**(g**(r - q)), a cyclic convolution of length N - 1 (computable by a power-of-two NTT after padding to M >= 2N - 3), A[0] = sum a; (machine-checked for (p, N) = (7681, 5), (29, 7), (7681, 3), (61, 5) against the direct NTT)
Bluestein over Z_p without square roots: with C(t,2) = t*(t-1)/2 and j*k = C(j+k,2) - C(j,2) - C(k,2): A[k] = w**(-C(k,2))*sum_j (a_j*w**(-C(j,2)))*w**(C(j+k,2)), a linear convolution of lengths N and 2N - 1; needs only w (not a 2N-th root), valid for any N \| p - 1 including odd and prime N (machine-checked N = 17, p = 103); the convolution uses a power-of-two NTT modulo another prime or CRT because 2N - 1 need not divide p - 1
Mixed-radix recursion with small odd radices: radices r \| p - 1 give recursive NTT splits (verified for N = 96 modulo 7681); the cost is that of the radix-r butterfly (about r*r mulmods) times N/r per level
Pruned NTT for zero-padded inputs: if only the first nz of N inputs are nonzero the first DIF layer needs no additions on the upper half (it copies u and multiplies by the twiddle) saving N/2 additions; the full pruned algorithm of Markel/Skinner skips the zero subtrees at every layer (measured first-layer counts below, results equal the full DIF)
Truncated NTT (van der Hoeven): computes the first n of N outputs (or inverse from the first n) of a power-of-two transform with O(n*log n) operations instead of O(N*log N) for N/2 < n <= N, restoring a smooth cost curve between powers of two and saving up to a factor 2 for polynomial products of unlucky degrees; statement from the literature (van der Hoeven 2004, Harvey 2009), not re-implemented here
Odd-length via the Schonhage 'split in two moduli' trick: a product of degree below N = 3*2**k can be computed mod (x**(2**k) - 1) and mod (x**(2**k) + 1) separately with a second CRT in the polynomial ring (right-angle convolution, definition above) at the price of two transforms of size 2**k; (the reductions mod x**M - 1 and x**M + 1 are the sum and the difference of the two halves, checked in the definitions part)
Nussbaumer polynomial transform: for a ring without roots of unity (or of the wrong order) work in a polynomial ring in which a power of the indeterminate y (with y**(2**r) = -1) plays the root of unity, so transforms need only additions and shifts of coefficient vectors; ring-level statement from the literature (Nussbaumer), implemented in the sibling multidimensional catalog T03
Z_p versus Z_(2**n+1) base ring: Z_p needs a general mulmod per twiddle but small word size; Z/(2**n + 1) needs only rotations but huge n; the break-even is the SSA recursion (Schonhage-Strassen part), where pointwise products recurse into the same scheme
| input | pruned first-layer DIF counts (checked equal to the full DIF) |
|---|---|
| **Pruned DIF, N = 64, p = 998244353** | |
| N = 64, nonzero inputs 8 | mulmods 192, additions 320 (unpruned: 192 mulmods, 384 additions; only the first layer is pruned); result equals the full DIF |
| N = 64, nonzero inputs 16 | mulmods 192, additions 320 (unpruned: 192 mulmods, 384 additions; only the first layer is pruned); result equals the full DIF |
| N = 64, nonzero inputs 32 | mulmods 192, additions 320 (unpruned: 192 mulmods, 384 additions; only the first layer is pruned); result equals the full DIF |
| N = 64, nonzero inputs 64 | mulmods 192, additions 384 (unpruned: 192 mulmods, 384 additions; only the first layer is pruned); result equals the full DIF |


Multi-modular methods, reconstruction error and certification:

Reconstruction error of a short CRT: if the true coefficient c satisfies c >= P = p_1*...*p_r the CRT lift returns c mod P (a wrap by a multiple of P), never a small error: the result is exactly wrong by a multiple of P, so a single wrong residue pattern cannot be detected from the lift alone (machine-checked on random worst-case inputs in the CRT part)
Redundant-residue overflow detector: compute one extra residue modulo p_(r+1); in the mixed-radix (Garner) representation of the r + 1 residues the top digit d_r equals 0 iff the value is below p_1*...*p_r (true coefficient < P_r); machine-checked on 300 random convolutions with three primes (998244353, 167772161, 469762049): the top digit was 0 whenever the true maximum was below p_1*p_2 and nonzero in each overflowing case
Choosing the number of primes: r = smallest count whose product of the available primes exceeds the true bound plus one (nonnegative) or twice the bound (signed); for results mod 2**64 (inputs below 2**64, length n <= 2**20) the bound n*(2**64 - 1)**2 < 2**148 needs 5 primes of about 30 bits with 2**21 \| p - 1 (machine-checked: product of the first 5 largest such primes exceeds the bound and the reduction mod 2**64 of the lifted convolution matched the exact product, n = 32)
Random-point certification of a product: accept c = a*b if a(r)*b(r) = c(r) mod p for a random r (Schwartz-Zippel: error probability <= deg(c)/p per round; checked on 200 corrupted outputs, all detected); a second independent prime or round reduces the error exponentially
ABFT checksum of the NTT: the transform preserves sum_k A_k = N*a_0 and A_0 = sum_j a_j (mod p), and a convolution preserves sum(a*b) = sum(a)*sum(b); these O(N) checks detect a single arithmetic fault in an NTT butterfly with probability near 1 (machine-checked identities, N = 32)
Lazy-reduction strategy selection: keep values in [0, 4p) with Harvey butterflies when p < beta/4; use signed Montgomery with centered values for p < 2**23 (lattice) where several layers run without reduction; fall back to full reduction after each layer when p is close to beta (no headroom)

Floating-point FFT integer convolution: limb sizes and error control:

Error model of the double-precision FFT convolution: computed coefficients satisfy \|c~ - c\| <= C*eps*log2(N)*\|\|a\|\|_2*\|\|b\|\|_2 with eps = 2**-53 and a modest constant C (the componentwise bound has this form for a radix-2 FFT with accurate twiddles); measured ratio \|error\|/(eps*\|\|a\|\|*\|\|b\|\|*log2 N) over balanced 14-bit limbs, N = 64, 256, 1024: maximum 0.162 (a heuristic constant, not a proved bound)
Rounding criterion: round each computed coefficient to the nearest integer; the result is exact when the maximum absolute error is below 0.5 (use 0.25 as a safety margin); the criterion is checked a posteriori by measuring max \|c~ - round(c~)\| over all outputs (a value near 0.5 signals possible failure)
Limb size for exact double-precision products: with b-bit limbs the result coefficients reach n*2**(2b) and the absolute error grows roughly like 2**(2b)*sqrt(n)*log N*eps (model, see the error model above): the table gives the largest tested b for each length; balanced signed limbs (centered digits in [-2**(b-1), 2**(b-1))) gain about two bits over unsigned limbs because the error depends on the L2 norm and the cancellation of random signs
Balanced digit representation: replace digit d in [0, 2**b) by d - 2**b and carry 1 to the next limb when d >= 2**(b-1); keeps \|\|a\|\|_2 smaller by roughly a factor 2 per operand and is the standard trick of floating-point big-integer multiplication (Percival; Crandall-Fagin)
Real-input packing: for real a, b: one complex forward FFT of z = a + i*b, square pointwise and invert: Im(IFFT(Z**2))/2 = a*b (machine-checked, length 16); saves one forward transform, at a modest cost in accuracy because a and b share the dynamic range
Arbitrary-modulus convolution by 15-bit splitting: for a modulus M < 2**30 write a = a0 + 2**15*a1, b = b0 + 2**15*b1, compute a0*b0, a0*b1 + a1*b0, a1*b1 with double FFTs (4 forward, 3 inverse, or 2 + 2 with complex packing) and recombine mod M; machine-checked for M = 10**9 + 7 and lengths 16, 128, 512 against the exact integer convolution
Limits of double precision: 53-bit mantissa: for N = 2**20 outputs the limb size must drop to about 12-14 bits (extrapolation from the measured table using the log N and sqrt N growth, not measured at that size here); beyond that long double, double-double or NTT (exact, 31-62 bit primes) is used
Why exact NTT instead of floating FFT: the NTT has no rounding error, its limit is the coefficient bound (CRT part), and with 64-bit primes and Harvey butterflies a 64-bit-word NTT multiplies 3x more bits per butterfly than a double FFT of the same length; the floating FFT remains faster on hardware with vector FMA units and for moderate N
Floating-point modular multiplication (Montgomery-free): for p < 2**50: q = floor(float(x)*float(y)/float(p)) differs from the exact quotient by at most 1; the remainder x*y - q*p (computed exactly with integer or FMA arithmetic) lies in (-p, 2p) and one correction step normalises it (machine-checked deviations below); used on vector units without 64-bit integer multipliers
| size | largest limb size with max error < 0.25 (measured, random inputs, own double-precision FFT) |
|---|---|
| **Measured double-precision limb sizes** | |
| N = 2**4 (operand length 8 limbs) | largest tested limb size with max \|error\| < 0.25: balanced signed limbs b = 26 (error 1.25e-01); unsigned limbs b = 25 (error 1.25e-01); random-limb measurement, double precision, own radix-2 FFT with directly evaluated twiddles |
| N = 2**6 (operand length 32 limbs) | largest tested limb size with max \|error\| < 0.25: balanced signed limbs b = 24 (error 6.25e-02); unsigned limbs b = 23 (error 1.25e-01); random-limb measurement, double precision, own radix-2 FFT with directly evaluated twiddles |
| N = 2**8 (operand length 128 limbs) | largest tested limb size with max \|error\| < 0.25: balanced signed limbs b = 24 (error 2.19e-01); unsigned limbs b = 22 (error 1.88e-01); random-limb measurement, double precision, own radix-2 FFT with directly evaluated twiddles |
| N = 2**10 (operand length 512 limbs) | largest tested limb size with max \|error\| < 0.25: balanced signed limbs b = 23 (error 1.33e-01); unsigned limbs b = 21 (error 1.88e-01); random-limb measurement, double precision, own radix-2 FFT with directly evaluated twiddles |
| N = 2**12 (operand length 2048 limbs) | largest tested limb size with max \|error\| < 0.25: balanced signed limbs b = 22 (error 8.01e-02); unsigned limbs b = 19 (error 6.25e-02); random-limb measurement, double precision, own radix-2 FFT with directly evaluated twiddles |

| modulus | deviation of the float quotient from the exact quotient (20000 random pairs) |
|---|---|
| **Floating-point mulmod quotient deviations** | |
| p of 30 bits | q_float - q_true took values [0] over 20000 random pairs (so one correction step on the remainder x*y - q_float*p in exact integer or FMA arithmetic suffices) |
| p of 45 bits | q_float - q_true took values [0, 1] over 20000 random pairs (so one correction step on the remainder x*y - q_float*p in exact integer or FMA arithmetic suffices) |
| p of 50 bits | q_float - q_true took values [-1, 0, 1] over 20000 random pairs (so one correction step on the remainder x*y - q_float*p in exact integer or FMA arithmetic suffices) |
| p of 52 bits | q_float - q_true took values [0, 1] over 20000 random pairs (so one correction step on the remainder x*y - q_float*p in exact integer or FMA arithmetic suffices) |


Fast approximate and online polynomial arithmetic (statement level):

Relaxed (online) multiplication: power series product with the n-th coefficient available only after the n-th input coefficients: cost O(M(n)*log n) (van der Hoeven, relaxed multiplication), the standard tool for solving series equations by fixed-point iteration; semi-relaxed multiplication (one operand known in advance) costs O(M(n)*log n) as well; statement from the literature
Newton iteration precision doubling: each Newton step at precision 2m uses operands truncated to 2m coefficients, so the total cost is geometric around the last step; the NTT sizes follow the powers of two (verified for series inversion in the polynomial part)
Approximate multipoint evaluation (fast multipole): evaluation of a polynomial of degree n at n arbitrary complex points to relative accuracy 2**(-b) in O(n*(log n)**2 + n*b*log n) operations using Greengard-Rokhlin / Pan-style multipole expansions instead of exact subproduct trees; statement from the literature
Modular-composition shortcuts: composing f(g(x)) mod x**n is much more expensive than a product for general g (Brent-Kung and successors; no O(M(n)) algorithm is known) but O(M(n)) for special g such as g = x + c (the Taylor shift above uses one convolution) or g = a*x; statement from the literature
Hensel/p-adic lifting alternative to CRT: when the answer is known to be an integer polynomial with bounded coefficients one multiplies once modulo a word prime and lifts quadratically (Newton-Hensel) instead of using many primes; the modulus doubles each step and the cost is dominated by the last lifting step (statement from the computer-algebra literature)

Exact fallbacks when roots of unity or word primes are missing:

Toom-3 as the root-free evaluation scheme: when no root of unity is available evaluate at the five points 0, 1, -1, 2 and infinity (exact integers, only additions and exact divisions by 2 and 6 in the interpolation): c0 = r(0), c4 = r(inf), c2 = (r(1) + r(-1))/2 - c0 - c4, c1 + c3 = (r(1) - r(-1))/2, c3 = (r(2) - c0 - 4*c2 - 16*c4 - 2*(c1 + c3))/6, c1 = (c1 + c3) - c3; five multiplications of one-third size, exponent log_3(5) = 1.465 (machine-checked on 200 random pairs of 3b-bit integers, b = 8..39)
Why not Toom-k for all k: each Toom-k uses 2k - 1 points 0, +-1, +-2, ..., infinity and interpolation constants that grow like the factorials of the point set; exact interpolation costs O(k**2) additions of growing size, so k beyond 8.5 (GMP's top ladder) is replaced by the FFT/NTT whose evaluation points are roots of unity
Overlap-add convolution with a fixed filter: cut the long signal into blocks of B samples, convolve each block with the filter h (length m) by NTT size N >= B + m - 1 using the precomputed NTT of h, and add the overlapping tails; machine-checked against the direct convolution (300 samples, m = 20, B = 13, 45, 109); the optimal block uses N about 4*m to 16*m
Block-size model: per output sample the cost is (N*log2(N) + N)/(N - m + 1) mulmods for one forward, one inverse NTT and the pointwise product; for m = 1000 the model minimum over N = 2**11..2**19 is at N = 2**13 (cost 15.94 mulmods per output, count-model)
Prime for a given length N (non-power-of-two): scan k = 1, 2, ... for a prime p = k*N + 1 (by Dirichlet the primes 1 mod N have density 1/phi(N) among integers coprime to N, so the expected scan length is about phi(N)*ln(p)/N); a primitive N-th root is g**((p-1)/N) for any primitive root g of p; computed rows below
Two-adicity shortfall (length 2**24): 998244353 cannot transform 2**24 points (two-adicity 23); use a prime of two-adicity >= 24 (table) or the CRT of such primes; 167772161 (25), 469762049 (26), 754974721 (24), 2013265921 (27) all work
Even modulus (no Montgomery, no roots): a modulus m even (e.g. 2**k) has no odd-order structure for the NTT and no Montgomery inverse; reduce to the exact integer convolution with CRT primes and reduce the result mod m
Pseudo-Mersenne folding bit counts: for p = 2**k - c the product x < p**2 folds as x -> (x mod 2**k) + c*floor(x/2**k): two folds reduce a 2k-bit value to k + 1 bits or fewer for small c, then at most one subtraction (table below, each p machine-checked on 2000 random products)
| N | smallest prime p = 1 mod N (computed, verified prime and root order) |
|---|---|
| **Primes for non-power-of-two lengths** | |
| N = 1000 | smallest prime p = k*N + 1: k = 3, p = 3001 (12 bits); a primitive N-th root is 2744 |
| N = 1000000 | smallest prime p = k*N + 1: k = 22, p = 22000001 (25 bits); a primitive N-th root is 9058183 |
| N = 3145728 | smallest prime p = k*N + 1: k = 9, p = 28311553 (25 bits); a primitive N-th root is 1953125 |
| N = 20971520 | smallest prime p = k*N + 1: k = 5, p = 104857601 (27 bits); a primitive N-th root is 243 |
| N = 117440512 | smallest prime p = k*N + 1: k = 4, p = 469762049 (29 bits); a primitive N-th root is 81 |
| N = 9437184 | smallest prime p = k*N + 1: k = 3, p = 28311553 (25 bits); a primitive N-th root is 125 |
| N = 15728640 | smallest prime p = k*N + 1: k = 9, p = 141557761 (28 bits); a primitive N-th root is 55755821 |
| N = 1594323 | smallest prime p = k*N + 1: k = 12, p = 19131877 (25 bits); a primitive N-th root is 14558101 |
| N = 47185920 | smallest prime p = k*N + 1: k = 3, p = 141557761 (28 bits); a primitive N-th root is 17576 |

| p | power-of-two length 2**24 support |
|---|---|
| **Two-adicity capability for length 2**24** | |
| 998244353 | two-adicity 23: supports 2**24 = 16777216 points: no |
| 167772161 | two-adicity 25: supports 2**24 = 16777216 points: yes |
| 469762049 | two-adicity 26: supports 2**24 = 16777216 points: yes |
| 754974721 | two-adicity 24: supports 2**24 = 16777216 points: yes |
| 1004535809 | two-adicity 21: supports 2**24 = 16777216 points: no |
| 2013265921 | two-adicity 27: supports 2**24 = 16777216 points: yes |
| 2281701377 | two-adicity 27: supports 2**24 = 16777216 points: yes |

| modulus | fold behaviour of the worst-case product |
|---|---|
| **Pseudo-Mersenne fold bit counts** | |
| p = 2**255 - 19 | worst product (p-1)**2 has 510 bits; after fold 1: 260 bits; after fold 2: 255 bits; then at most one subtraction (2000 random products reduced correctly) |
| p = 2**127 - 1 | worst product (p-1)**2 has 254 bits; after fold 1: 128 bits; after fold 2: 1 bits; then at most one subtraction (2000 random products reduced correctly) |
| p = 2**61 - 1 | worst product (p-1)**2 has 122 bits; after fold 1: 62 bits; after fold 2: 1 bits; then at most one subtraction (2000 random products reduced correctly) |
| p = 2**31 - 1 | worst product (p-1)**2 has 62 bits; after fold 1: 32 bits; after fold 2: 1 bits; then at most one subtraction (2000 random products reduced correctly) |

