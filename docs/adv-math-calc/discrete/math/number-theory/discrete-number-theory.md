Scope: Discrete number theory (elementary, algorithmic and additive): divisibility, gcd/lcm and Euclid (Lame bound, Bezout, extended and binary/Lehmer/half-gcd variants, step counts), congruences and the Chinese remainder theorem (Garner, Hensel lifting), Euler/Fermat/Wilson, multiplicative orders, Carmichael function, primitive roots and structure of (Z/nZ)*, quadratic residues, Legendre/Jacobi/Kronecker symbols and reciprocity with square-root algorithms (Tonelli-Shanks, Cipolla), arithmetic functions with Dirichlet convolution tables and Mobius inversion, special numbers (perfect, amicable, Mersenne, Fermat, repunits, Fibonacci/Lucas divisibility), primes (sieves with complexity, counting and gap results, named prime families), primality testing (Fermat, Euler, Miller-Rabin with deterministic base sets, Baillie-PSW, Lucas, Pocklington, ECPP, AKS), factorisation algorithm complexities (trial, Fermat, rho, p-1, p+1, ECM, CFRAC, QS, NFS), Diophantine equations (linear, Pell with fundamental solutions, Pythagorean, sums of squares, Waring, Fermat-type cases), continued fractions, Farey and Stern-Brocot, Gaussian and Eisenstein integers, p-adic valuations and Hensel, discrete logarithm algorithms with complexities, lattice reduction (Gauss, LLL) basics, additive combinatorics (Cauchy-Davenport, Freiman, Roth, Szemeredi, van der Waerden, Green-Tao, sum-product, Sidon sets), generated verified tables, and a final fallback part for approximate, probabilistic and heuristic methods when exact computation is infeasible. Cross references: summatory and prime-counting asymptotics are in the discrete limits and asymptotics catalog, Gauss/Ramanujan/Dedekind sums and divisor-sum identities in the discrete summation catalog, public-key cryptography in the coding and cryptography catalog, finite fields and groups in the discrete algebraic structures catalog.

==================== DIVISIBILITY, GCD, LCM AND THE EUCLIDEAN ALGORITHM ====================

Divisibility and Integer Division:
Division With Remainder: for integers a and b > 0 there are unique integers q, r with a = q*b + r and 0 <= r < b (q = floor(a/b)); the same holds in the symmetric form with -b/2 < r <= b/2 (nearest-integer remainder)
Divisibility Relation: a \| b iff b = a*c for some integer c; it is reflexive and transitive, a \| b and b \| a iff a = +-b, and the divisibility poset on the positive integers is a distributive lattice with meet gcd and join lcm
Divisibility Closure Rules: if a \| b and a \| c then a \| (x*b + y*c) for all integers x, y; if a \| b and c \| d then a*c \| b*d; if a*c \| b*c with c != 0 then a \| b
Number of Multiples: the number of multiples of d in [1, n] is floor(n/d); the number of integers in [1, n] divisible by none of d_1, ..., d_k is given by inclusion-exclusion over subsets with floor(n/lcm) terms
Greatest Common Divisor: gcd(a, b) is the largest positive integer dividing both a and b (gcd(0, 0) = 0 by convention, gcd(a, 0) = abs(a)); it equals the smallest positive element of {x*a + y*b}
Least Common Multiple: lcm(a, b) = abs(a*b)/gcd(a, b) for a*b != 0 (lcm = 0 if a or b is 0); lcm is the generator of the intersection of the ideals (a) and (b) in Z
Gcd-Lcm Product Law: gcd(a, b)*lcm(a, b) = abs(a*b); for three or more numbers the product law fails (gcd(a,b,c)*lcm(a,b,c) != abs(abc) in general) and the correct form is the inclusion-exclusion identity lcm(a,b,c) = abc*gcd(a,b,c)/(gcd(a,b)*gcd(b,c)*gcd(a,c))
Prime-Exponent Form: with a = prod p**a_p and b = prod p**b_p, gcd(a, b) = prod p**min(a_p, b_p) and lcm(a, b) = prod p**max(a_p, b_p) (min-max duality over the exponent vectors)
Gcd Algebra: gcd(a, b) = gcd(b, a mod b), gcd(ka, kb) = k*gcd(a, b), gcd(a, b) = gcd(a, b + k*a), and gcd(a, bc) \| gcd(a, b)*gcd(a, c) with equality when gcd(b, c) = 1
Distributive Laws of gcd and lcm: gcd(a, lcm(b, c)) = lcm(gcd(a, b), gcd(a, c)) and lcm(a, gcd(b, c)) = gcd(lcm(a, b), lcm(a, c)) (the divisibility lattice is distributive)
Coprimality: a and b are coprime if gcd(a, b) = 1; if a \| bc and gcd(a, b) = 1 then a \| c; if a \| c, b \| c and gcd(a, b) = 1 then ab \| c; pairwise coprime numbers have lcm equal to their product
Bezout Identity: for integers a, b not both 0 there are integers x, y with a*x + b*y = gcd(a, b); all solutions are (x_0 + k*b/g, y_0 - k*a/g), k in Z; the set of values a*x + b*y is exactly the multiples of gcd(a, b)
Euclid Lemma: if a prime p divides a*b then p \| a or p \| b; equivalently gcd(a, b) = 1 and a \| b*c imply a \| c
Fundamental Theorem of Arithmetic: every integer n >= 2 is a product of primes, uniquely up to order; equivalently Z is a unique factorisation domain (the statement fails in Z[sqrt(-5)]: 6 = 2*3 = (1 + sqrt(-5))*(1 - sqrt(-5)))
Infinitude of Primes: Euclid argument (p_1 * ... * p_k + 1 has a new prime factor); Euler argument (sum of 1/p diverges); Furstenberg topological argument; Erdos argument (n integers up to N factor as square-free times square: 2**pi(N) * sqrt(N) >= N)
Coprime Pair Probability: the density of coprime pairs (a, b) with a, b <= N is 6/pi**2 = 0.6079271018540267 (limit N -> inf); the density of k-tuples with gcd 1 is 1/zeta(k)
Count of Coprime Pairs: the number of pairs (a, b) with 1 <= a, b <= n and gcd(a, b) = 1 equals 2*Phi(n) - 1 with Phi(n) = sum_(k=1..n) phi(k); the number with a < b <= n and gcd 1 is Phi(n) - 1
Gcd Sum Identity: sum_(k=1..n) gcd(k, n) = sum_(d \| n) d*phi(n/d) (Pillai arithmetical function P(n)); it is multiplicative with P(p**e) = (e + 1)*p**e - e*p**(e-1)
Lcm Sum Identity: sum_(k=1..n) lcm(k, n) = (n/2)*(1 + sum_(d \| n) d*phi(d)) for n >= 1
Gcd of Power Differences: gcd(a**m - 1, a**n - 1) = a**gcd(m, n) - 1 for a >= 2 and m, n >= 1; more generally gcd(a**m - b**m, a**n - b**n) = a**g - b**g for gcd(a, b) = 1, g = gcd(m, n)
Gcd of Fibonacci Numbers: gcd(F_m, F_n) = F_gcd(m, n) (strong divisibility sequence); consequently F_m \| F_n iff m \| n for m >= 3, and F_n prime with n >= 5 forces n prime (F_4 = 3 is the exception; the converse fails: F_19 = 4181 = 37*113)

Euclidean Algorithm and Step Counts:
Euclidean Algorithm: r_0 = a, r_1 = b, r_(i-1) = q_i*r_i + r_(i+1) with 0 <= r_(i+1) < r_i until r_(lambda+1) = 0; then gcd(a, b) = r_lambda; it uses lambda division steps and each step preserves the common divisors
Lame Theorem: if a > b > 0 and Euclid's algorithm on (a, b) uses k division steps then a >= F_(k+2) and b >= F_(k+1) (Fibonacci numbers F_1 = F_2 = 1); consecutive Fibonacci pairs (F_(k+2), F_(k+1)) are the worst case and use exactly k steps (machine-checked for all a > b up to 400)
Lame Step Bound: for b > 0 the number of division steps is at most log(b)/log(phi) + 1 with phi = (1 + sqrt(5))/2 (about 4.785*log10(b) + 1) and at most 5 times the number of decimal digits of b
Average Step Count: for 1 <= a <= n the average number of division steps of Euclid on (n, a) is (12*ln(2)/pi**2)*ln(n) + O(1) (Heilbronn-Dixon-Porter; 12 ln 2/pi**2 = 0.8428; the O(1) offset is about -0.4 when a ranges over 1..n and about +0.5 over a coprime to n, measured n = 1000 and 4000)
Gauss-Kuzmin Statistics: for almost every real x the proportion of continued fraction partial quotients equal to k tends to log2(1 + 1/(k*(k+2))): 0.4150 for k = 1, 0.1699 for k = 2, 0.0931 for k = 3; for a typical rational with a huge denominator its first quotients follow the same law (checked on one 40000-bit rational), while the end of the expansion of a/n is not typical
Quotient Sum and Cost: the cost of Euclid's algorithm in bit operations is O(len(a)*len(b)) because sum of len(q_i) <= len(a) (division by a number of length m of a number of length m + len(q) costs O(m*len(q)))
Nearest-Integer Euclid: using the symmetric remainder \|r_(i+1)\| <= r_i/2 gives at most log2(b) steps (machine-checked); it produces the nearest-integer continued fraction with partial quotients >= 2 in absolute value
Extended Euclidean Algorithm: maintain s_i, t_i with r_i = s_i*a + t_i*b via s_(i+1) = s_(i-1) - q_i*s_i, t_(i+1) = t_(i-1) - q_i*t_i (s_0 = 1, t_0 = 0, s_1 = 0, t_1 = 1); the final row gives Bezout coefficients for gcd(a, b) at cost O(len(a)*len(b))
Extended Euclid Coefficient Bounds: for a > b >= 1 with g = gcd(a, b) the final Bezout pair satisfies abs(x) <= b/(2g) and abs(y) <= a/(2g) (minimal pair; machine-checked for all a > b up to 300); the cofactor magnitudes alternate in sign and equal the continuants of the quotients
Modular Inverse: a has an inverse modulo n iff gcd(a, n) = 1 and then a**(-1) = x mod n where a*x + n*y = 1; computing it costs O(len(n)**2) bit operations; Fermat form a**(n-2) mod n works only for prime n and costs O(len(n)**3)
Binary GCD (Stein): gcd(2a, 2b) = 2*gcd(a, b); gcd(2a, b) = gcd(a, b) for odd b; gcd(a, b) = gcd(abs(a - b)/2, min(a, b)) for odd a, b; the number of iterations is at most log2(a) + log2(b) and each uses only shifts and subtractions, so total cost is O(len(a)*len(b)) (machine-checked)
Lehmer Gcd: simulate several Euclid quotients on the leading machine word of a and b, accumulate a 2x2 cofactor matrix, then apply it to the full numbers once; it reduces multiprecision divisions by a factor of about the word size at the same O(n**2) bit complexity
Subquadratic Gcd (Knuth-Schonhage Half-GCD): the gcd and extended gcd of two n-bit integers can be computed in O(M(n)*log n) bit operations with M(n) the multiplication cost (Schonhage 1971, Moenck 1973); Stehle-Zimmermann binary recursive gcd achieves the same order with simpler base cases
Gcd of Many Numbers: gcd(a_1, ..., a_k) is computed by folding pairwise gcds, whose total cost with early exit when the running gcd reaches 1 is O(k + log(max)) divisions, because each division step that changes the value at least halves it every two steps
Euclid in Polynomial Rings: the Euclidean algorithm works in F[x] over a field F with the degree as norm; for f, g of degrees m >= n it uses at most n + 1 division steps and O(m*n) field operations, and the continuants are the subresultants (see the discrete algebraic structures catalog)
Euclid and Continued Fractions: the quotients q_1, q_2, ... of Euclid's algorithm on (a, b) are exactly the partial quotients of the continued fraction a/b = [q_1; q_2, ..., q_lambda] with q_lambda >= 2 (or the form ending in 1); convergents are the successive approximations (see the continued fraction part)
Linear Congruence Solvability: a*x = b (mod n) has solutions iff g = gcd(a, n) divides b, and then it has exactly g solutions modulo n, namely x = (b/g)*(a/g)**(-1 mod n/g) + k*(n/g), k = 0..g-1

==================== CONGRUENCES, CHINESE REMAINDER THEOREM, FERMAT-EULER-WILSON ====================

Congruence Arithmetic and Polynomial Congruences:
Congruence Relation: a = b (mod n) iff n \| (a - b); it is an equivalence relation compatible with addition and multiplication, so Z/nZ is a commutative ring with n elements, and a = b (mod n) implies f(a) = f(b) (mod n) for every integer polynomial f
Cancellation Rule: if a*c = b*c (mod n) then a = b (mod n/gcd(c, n)); cancellation by c is valid exactly when gcd(c, n) = 1
Units and Zero Divisors of Z/nZ: a is a unit iff gcd(a, n) = 1 (phi(n) units); every non-unit is a zero divisor; Z/nZ is a field iff n is prime, and has nonzero nilpotents iff n is not squarefree
Lagrange Root Bound: a nonzero polynomial of degree d over the field Z/pZ has at most d roots; modulo a composite the bound fails: x**2 = 1 (mod 8) has the four roots 1, 3, 5, 7
Square Roots of Unity: the number of solutions of x**2 = 1 (mod n) is 2**omega(n) for odd n, and multiplies by 1, 2, 4 for the factor 2**e with e = 1, 2, e >= 3 (omega = number of distinct odd prime factors; machine-checked n <= 400)
Idempotents of Z/nZ: the number of solutions of e**2 = e (mod n) is 2**omega(n); they correspond to the factorisations n = m*k with gcd(m, k) = 1 via the Chinese remainder theorem
Roots of Unity Modulo a Prime: x**k = 1 (mod p) has exactly gcd(k, p-1) solutions; the number of k-th power residues among the nonzero classes is (p-1)/gcd(k, p-1); a is a k-th power residue iff a**((p-1)/gcd(k, p-1)) = 1 (mod p)
Complete and Reduced Residue Systems: n consecutive integers form a complete system modulo n; a reduced system has phi(n) members; the reduced residues in [1, n-1] sum to n*phi(n)/2 for n > 2 (they pair as a and n - a)
Power Sums Modulo p: sum_(a=1..p-1) a**k = -1 (mod p) if (p-1) \| k and 0 (mod p) otherwise (k >= 1); this is the congruence form of the orthogonality of the Dirichlet characters modulo p
Fermat Little Theorem: for a prime p and any integer a, a**p = a (mod p), and a**(p-1) = 1 (mod p) when p does not divide a; the converse fails for Carmichael numbers
Euler Theorem: a**phi(n) = 1 (mod n) for gcd(a, n) = 1; the sharper exponent is the Carmichael function lambda(n) (a**lambda(n) = 1 (mod n) and lambda(n) is the least such exponent valid for all a)
Wilson Theorem: for an integer n > 1, (n-1)! = -1 (mod n) iff n is prime; for composite n > 4, (n-1)! = 0 (mod n); for n = 4, 3! = 2 (mod 4)
Gauss Generalisation of Wilson: the product of the units modulo n is -1 if n = 4, p**k or 2*p**k (p an odd prime, k >= 1) and +1 otherwise (including n = 8, 12, 15, 21); machine-checked for n <= 500
Wilson Quotient and Wilson Primes: w_p = ((p-1)! + 1)/p; the primes with p \| w_p (so (p-1)! = -1 mod p**2) are 5, 13, 563 and no other below 2*10**13; Wieferich primes (2**(p-1) = 1 mod p**2) are 1093 and 3511 below 6.7*10**15
Wilson and Factorial Congruences: ((p-1)/2)!**2 = (-1)**((p+1)/2) (mod p) for an odd prime p; so ((p-1)/2)! is a square root of -1 for p = 1 (mod 4); (p-1-k)!*k! = (-1)**(k+1) (mod p)
Wolstenholme, Lucas, Kummer and Babbage Congruences: see the congruence entries of the discrete summation catalog for binomial coefficient congruences modulo prime powers
Fermat Quotient: q_p(a) = (a**(p-1) - 1)/p is an integer for p not dividing a with q_p(ab) = q_p(a) + q_p(b) (mod p) and q_p(a + p) = q_p(a) - 1/a (mod p), so it behaves like a logarithm; p is Wieferich iff q_p(2) = 0 (mod p)

Chinese Remainder Theorem and Hensel Lifting:
Chinese Remainder Theorem: for pairwise coprime moduli m_1, ..., m_k with M = prod m_i the system x = a_i (mod m_i) has a unique solution modulo M, namely x = sum_i a_i*M_i*(M_i**(-1) mod m_i) mod M with M_i = M/m_i
Generalised CRT: x = a (mod m) and x = b (mod n) are solvable iff a = b (mod gcd(m, n)), and then the solution is unique modulo lcm(m, n); a system of k congruences is solvable iff every pair is compatible (machine-checked)
Ring Isomorphism: Z/(mn)Z = Z/mZ x Z/nZ for coprime m, n as rings, hence (Z/mnZ)* = (Z/mZ)* x (Z/nZ)* as groups and phi(mn) = phi(m)*phi(n)
Multiplicativity of Root Counts: if N(n) denotes the number of solutions of f(x) = 0 (mod n) then N(mn) = N(m)*N(n) for coprime m, n, so only prime-power moduli need solving
Garner Mixed-Radix CRT: write x = v_1 + v_2*m_1 + v_3*m_1*m_2 + ...; the digits v_j follow from v_j = (a_j - (v_1 + v_2*m_1 + ...))*(m_1*...*m_(j-1))**(-1) mod m_j, costing O(k**2) modular operations and avoiding multiprecision products until the end
CRT Reconstruction Cost: for k moduli of word size the Garner method costs O(k**2) word operations; the divide-and-conquer product tree gives O(M(n)*log n) bit operations for n-bit output, used in modular determinant, gcd and resultant algorithms
Hensel Lemma for Simple Roots: if f(a) = 0 (mod p) and f'(a) != 0 (mod p) then for every k >= 1 there is a unique root a_k modulo p**k with a_k = a (mod p); a_(k+1) = a_k - f(a_k)*f'(a_k)**(-1) (mod p**(k+1)) (machine-checked for x**2 = 2 modulo 7**k)
Quadratic Newton Lifting: with a_k a root modulo p**m, the Newton step a_(k+1) = a_k - f(a_k)/f'(a_k) is a root modulo p**(2m), so p-adic roots are reached in log2(k) steps with k digits; the inverse of f' can itself be lifted by the same iteration
Hensel for Non-Simple Roots: if f(a) = 0 (mod p**(2e+1)) and p**e exactly divides f'(a) (e = v_p(f'(a))) then f has a p-adic root b with b = a (mod p**(e+1)) (Hensel with e = v_p(f'(a))); for p = 2 odd a is a square in Z_2 iff a = 1 (mod 8)
Lifting Square Roots Modulo Prime Powers: for odd p and a coprime to p, x**2 = a (mod p**k) is solvable iff a is a square modulo p, and then there are exactly 2 solutions; modulo 2**k (k >= 3) an odd a is a square iff a = 1 (mod 8) and then has exactly 4 solutions
Fast Modular Exponentiation: a**e mod n by square-and-multiply uses floor(log2 e) squarings and (popcount(e) - 1) multiplications; windows of width w reduce multiplications to about log2(e)/(w + 1) at the cost of 2**(w-1) precomputed odd powers
Montgomery Reduction: with R = 2**k > n coprime to n and n' = -n**(-1) mod R, REDC(T) = (T + ((T*n') mod R)*n)/R is congruent to T*R**(-1) (mod n) and lies in [0, 2n) for T < n*R, replacing division by n by shifts and masks

==================== EULER PHI, ORDERS, CARMICHAEL FUNCTION, PRIMITIVE ROOTS AND CHARACTERS ====================

Euler Totient Function:
Totient Product Formula: phi(n) = n*prod_(p \| n) (1 - 1/p) = prod p**(e-1)*(p - 1); phi is multiplicative, phi(p**e) = p**(e-1)*(p - 1), phi(1) = 1, phi(n) is even for n >= 3
Gauss Divisor Sum of phi: sum_(d \| n) phi(d) = n (so phi = mu * id in Dirichlet convolution); equivalently the n fractions k/n in [0, 1) split by reduced denominator d \| n into phi(d) classes
Moebius Form of phi: phi(n) = sum_(d \| n) mu(d)*n/d = n*sum_(d \| n) mu(d)/d
Totient Composite Formula: phi(m*n) = phi(m)*phi(n)*g/phi(g) with g = gcd(m, n); in particular phi(m*n) = phi(m)*phi(n) iff gcd(m, n) = 1 or g/phi(g) = 1 (g = 1 only), phi(n**k) = n**(k-1)*phi(n), phi(2n) = phi(n) for odd n
Totient Lower Bounds: phi(n) >= sqrt(n/2) for all n, phi(n) > sqrt(n) for n > 6, and phi(n) >= n/(e**gamma*ln ln n + 3/ln ln n) for n >= 3 (Rosser-Schoenfeld; the upper bound for n/phi(n) is in the asymptotics catalog)
Totient Characterisation of Primes: n >= 2 is prime iff phi(n) = n - 1; Lehmer totient problem: no composite n with phi(n) \| n - 1 is known, and any such n would be odd, squarefree, greater than 10**20 and have at least 14 distinct prime factors (Cohen-Hagis)
Totient Preimages: phi(x) = 2 has solutions 3, 4, 6; phi(x) = 4 has 5, 8, 10, 12; phi(x) = 6 has 7, 9, 14, 18; phi(x) = 8 has 15, 16, 20, 24, 30; phi(x) = 12 has 13, 21, 26, 28, 36, 42 (machine-checked); odd values > 1 never occur
Nontotients: the even numbers that are not values of phi begin 14, 26, 34, 38, 50, 62, 68, 74, 76, 86, 90, 94, 98 (machine-checked to 100); every odd number greater than 1 is a nontotient because phi(n) is even for n >= 3
Carmichael Totient Conjecture: every value of phi is taken at least twice (no m has exactly one solution of phi(x) = m); Ford showed any counterexample exceeds 10**(10**10), and Sierpinski conjecture (every k >= 2 occurs as an exact multiplicity) is a theorem of Ford (1999)
Totient Valence: phi(x) = m has finitely many solutions, all with x <= m*prod_(p: (p-1) \| m) p/(p-1) (because x = m*prod_(p \| x) p/(p-1) and each prime p dividing x has p - 1 dividing m); machine-checked m <= 200
Totient Summatory Exact Form: Phi(n) = sum_(k=1..n) phi(k) = (1 + sum_(d=1..n) mu(d)*floor(n/d)**2)/2, computable in O(n**(2/3)) time with Dirichlet hyperbola and a sieve for small values (asymptotics Phi(n) ~ 3n**2/pi**2 are in the asymptotics catalog)

Multiplicative Order and Carmichael Function:
Multiplicative Order: ord_n(a) is the least k >= 1 with a**k = 1 (mod n) for gcd(a, n) = 1; a**k = 1 iff ord_n(a) \| k; ord_n(a) \| lambda(n) \| phi(n)
Order of a Power: ord(a**k) = ord(a)/gcd(ord(a), k); if gcd(ord(a), ord(b)) = 1 then ord(a*b) = ord(a)*ord(b); in general ord(a*b) \| lcm(ord(a), ord(b)) and a group element of order lcm(ord a, ord b) exists
Order Modulo a Product: ord_(mn)(a) = lcm(ord_m(a), ord_n(a)) for coprime m, n; ord_(p**k)(a) for odd p and ord_p(a) = d is d*p**max(0, k - v_p(a**d - 1)) when v_p(a**d - 1) >= 1
Carmichael Function: lambda(1) = lambda(2) = 1, lambda(4) = 2, lambda(2**e) = 2**(e-2) for e >= 3, lambda(p**e) = p**(e-1)*(p - 1) for odd p, and lambda(prod q_i) = lcm(lambda(q_i)); lambda(n) is the exponent of the group (Z/nZ)* (machine-checked n <= 500)
Carmichael Versus Euler: lambda(n) \| phi(n) with equality iff n = 1, 2, 4, p**e or 2*p**e (iff (Z/nZ)* is cyclic), and lambda(n) is even for n >= 3; for squarefree odd n with k prime factors lambda(n) divides phi(n)/2**(k-1)
Order Statistics: the number of elements of order d in a cyclic group of order m is phi(d) for d \| m; the number of a with ord_p(a) = d is phi(d) for d \| p - 1 (and none otherwise)
Orders of 2 and Mersenne Numbers: ord_p(2) divides p - 1 and equals the period of 1/p in binary; a prime divisor q of 2**p - 1 (p prime) satisfies q = 1 (mod p) and q = +-1 (mod 8); ord_q(2) = p
Period of a Decimal Fraction: for gcd(n, 10) = 1 the decimal expansion of 1/n has pure period ord_n(10); for n = 2**a*5**b*m the pre-period is max(a, b) and the period is ord_m(10); the period of 1/p is at most p - 1 (full reptend primes: 7, 17, 19, 23, 29, 47, 59, 61, 97)
Zsigmondy Theorem: for coprime a > b > 0 and n >= 1, a**n - b**n has a prime divisor not dividing a**k - b**k for any k < n (primitive prime divisor) except (a, b, n) = (2, 1, 6) and n = 2 with a + b a power of 2; a**n + b**n has one except 2**3 + 1**3 = 9
Lifting the Exponent: for an odd prime p with p \| x - y and p not dividing xy: v_p(x**n - y**n) = v_p(x - y) + v_p(n); for odd n and p \| x + y: v_p(x**n + y**n) = v_p(x + y) + v_p(n); for p = 2 and even n: v_2(x**n - y**n) = v_2(x - y) + v_2(x + y) + v_2(n) - 1

Primitive Roots and the Group (Z/nZ)*:
Primitive Root: g is a primitive root modulo n if ord_n(g) = phi(n), i.e. g generates (Z/nZ)*; a primitive root exists iff n = 1, 2, 4, p**k or 2*p**k (p an odd prime, k >= 1) (Gauss)
Number of Primitive Roots: when n has a primitive root there are exactly phi(phi(n)) of them (machine-checked n <= 300); modulo a prime p this is phi(p - 1)
Primitive Root Test: g is a primitive root modulo a prime p iff g**((p-1)/q) != 1 (mod p) for every prime q dividing p - 1; the test costs omega(p-1) modular exponentiations once p - 1 is factored; modulo p**2 it suffices that g is a primitive root mod p and g**(p-1) != 1 (mod p**2)
Lifting Primitive Roots: if g is a primitive root modulo an odd prime p and g**(p-1) != 1 (mod p**2) then g is a primitive root modulo p**k for all k; either g or g + p works for p**2, and for 2*p**k use the odd one of g, g + p**k
Structure of the Unit Group: (Z/nZ)* = prod (Z/p_i**e_i)* with (Z/p**e)* cyclic of order p**(e-1)*(p-1) for odd p, (Z/2)* trivial, (Z/4)* = C_2, (Z/2**e)* = C_2 x C_(2**(e-2)) for e >= 3 with generators -1 and 5
Index and Discrete Logarithm Rules: with primitive root g, ind_g(a*b) = ind_g(a) + ind_g(b) (mod phi(n)), ind_g(a**k) = k*ind_g(a), a is a k-th power iff gcd(k, phi(n)) \| ind_g(a), and the congruence x**k = a has gcd(k, phi(n)) solutions when it is solvable (prime n)
Product and Sum of Primitive Roots: for a prime p the primitive roots modulo p sum to mu(p - 1) (mod p) and, for p > 3, multiply to 1 (mod p); machine-checked for p < 400
Least Primitive Root: g(p), the least positive primitive root modulo a prime p, is O(p**(1/4 + eps)) (Burgess), O((ln p)**6) up to log log factors under GRH (Shoup), and records occur at p = 3 (g = 2), 7 (3), 23 (5), 41 (6), 71 (7), 191 (19), 409 (21) among p < 2000 (machine-checked)
Artin Conjecture: for an integer a that is not -1, 0, 1 or a perfect square the set of primes p with a primitive root density A times a rational correction factor depending on a, where A = prod_p (1 - 1/(p*(p-1))) = 0.3739558136 is the density for a = 2 (squarefree a = 1 mod 4 free of corrections); Hooley proved it under GRH and Heath-Brown showed at most two primes q can fail (unconditional)
Primitive Roots of Unity of Order n: there are phi(n) of them, their sum is mu(n) and their product is 1 for n >= 3; x**n - 1 = prod_(d \| n) Phi_d(x) with Phi_n of degree phi(n) and integer coefficients

Dirichlet Characters and Primes in Progressions:
Dirichlet Character: chi: Z -> C with chi(1) = 1, chi(mn) = chi(m)*chi(n), period k and chi(n) = 0 for gcd(n, k) > 1 (DLMF 27.8); there are exactly phi(k) characters modulo k and they form a group isomorphic to (Z/kZ)*
Orthogonality of Characters: sum_(a mod k) chi(a) = phi(k) for the principal character and 0 otherwise; sum_(chi mod k) chi(a) = phi(k) if a = 1 (mod k) and 0 otherwise (machine-checked on the cyclic cases k = 7, 9, 10, 11, 13)
Real Characters and Quadratic Characters: a character is real iff chi**2 is principal; the number of real characters modulo k is 2**(number of cyclic factors of even order); the Legendre symbol (a/p) is the unique real nonprincipal character mod an odd prime p
Primitive Character and Conductor: chi mod k is primitive if it is not induced from a character of modulus d \| k with d < k; the conductor is the least such d; the number of primitive characters modulo k is sum_(d \| k) mu(k/d)*phi(d)
Dirichlet Theorem on Primes in Progressions: if gcd(a, q) = 1 then there are infinitely many primes p = a (mod q), with sum_(p = a mod q) 1/p divergent; elementary proofs exist for a = -1 mod q and for a = 1 mod q (cyclotomic polynomials)
Prime Number Theorem for Progressions: pi(x; q, a) ~ li(x)/phi(q) for gcd(a, q) = 1 and fixed q; Siegel-Walfisz makes it uniform for q <= (ln x)**A with ineffective constants
Brun-Titchmarsh Inequality: pi(x; q, a) <= 2x/(phi(q)*ln(x/q)) for 1 <= q < x (Montgomery-Vaughan); the factor 2 is conjectured removable only on average (Bombieri-Vinogradov replaces it for q up to x**(1/2)/(ln x)**B)
Linnik Theorem: the least prime p = a (mod q) is at most C*q**L for an absolute constant L (L = 5 by Xylouris 2011); under GRH it is O((q*ln q)**2) and the conjecture is O(q**(1+eps))

==================== QUADRATIC RESIDUES, SYMBOLS, RECIPROCITY AND SQUARE ROOTS ====================

Quadratic Residues and the Legendre Symbol:
Quadratic Residue: a is a quadratic residue modulo n if gcd(a, n) = 1 and x**2 = a (mod n) is solvable, otherwise a nonresidue; modulo an odd prime p exactly (p-1)/2 of the nonzero classes are residues and (p-1)/2 are nonresidues
Legendre Symbol: (a/p) = 1 if a is a nonzero square modulo the odd prime p, -1 if a is a nonsquare and 0 if p \| a; it is completely multiplicative in a, periodic with period p, and (a/p) = (b/p) when a = b (mod p)
Euler Criterion: (a/p) = a**((p-1)/2) (mod p) for an odd prime p; hence (-1/p) = (-1)**((p-1)/2), i.e. -1 is a residue iff p = 1 (mod 4), and the product of two nonresidues is a residue
Supplementary Law for 2: (2/p) = (-1)**((p**2 - 1)/8), i.e. 2 is a residue iff p = +-1 (mod 8); and (-2/p) = 1 iff p = 1 or 3 (mod 8)
Gauss Lemma: for an odd prime p and p not dividing a, (a/p) = (-1)**m where m is the number of k in {1, ..., (p-1)/2} with k*a mod p greater than p/2; the lemma gives the supplementary laws and one proof of reciprocity
Eisenstein Lemma: (a/p) = (-1)**S with S = sum_(k=1..(p-1)/2) floor(2*k*a/p) for odd a; with the lattice point count in a rectangle this gives Eisenstein's proof of quadratic reciprocity
Zolotarev Lemma: the Legendre symbol (a/p) equals the sign of the permutation x -> a*x of Z/pZ (a coprime to the odd prime p), connecting the symbol to permutation parity
Quadratic Reciprocity: for distinct odd primes p, q: (p/q)*(q/p) = (-1)**(((p-1)/2)*((q-1)/2)), so (p/q) = (q/p) unless p = q = 3 (mod 4), when (p/q) = -(q/p); proved over 200 ways, first completely by Gauss (1801)
Small Prime Residue Conditions: (3/p) = 1 iff p = +-1 (mod 12); (5/p) = 1 iff p = +-1 (mod 5); (7/p) = 1 iff p = +-1, +-3, +-9 (mod 28); (-3/p) = 1 iff p = 1 (mod 3); (6/p) = 1 iff p = +-1, +-5 (mod 24) (machine-checked p < 2000)
Residue Pair Counts: for an odd prime p and eps = (-1/p), among the p - 2 pairs (a, a+1) with a = 1..p-2 the number of sign patterns (residue, residue) is (p - 4 - eps)/4, (residue, nonresidue) is (p - eps)/4, (nonresidue, residue) is (p - 2 + eps)/4 and (nonresidue, nonresidue) is (p - 2 + eps)/4 (machine-checked p < 300)
Quadratic Character Sum: sum_(a=0..p-1) (a/p) = 0 and sum_(a=0..p-1) (a*(a+c)/p) = -1 for c not divisible by p; the number of solutions of y**2 = a*x**2 + b*x + c modulo p with discriminant D != 0 is p - (a/p)
Polynomial Quadratic Solvability: a*x**2 + b*x + c = 0 (mod p) with p odd, p not dividing a and discriminant D = b**2 - 4*a*c has 1 + (D/p) solutions (2 if D is a nonzero square, 1 if p \| D, 0 otherwise)
Circle and Hyperbola Counts: the number of solutions of x**2 + y**2 = 1 (mod p) is p - (-1/p), of x**2 - d*y**2 = 1 (mod p) is p - (d/p), and of x**2 + y**2 = 0 is 1 + (p-1)*(1 + (-1/p)) for odd p (machine-checked)
Least Quadratic Nonresidue: the least positive nonresidue n_p modulo p is a prime (machine-checked p < 3000); n_p <= 2*(ln p)**2 under GRH (Bach), n_p << p**(1/(4*sqrt(e)) + eps) unconditionally (Burgess), n_p >> ln p*ln ln ln p for infinitely many p (Graham-Ringrose); n_p = 2 whenever p = 3 or 5 (mod 8), since then 2 is a nonresidue
Polya-Vinogradov Inequality: for a primitive nonprincipal character chi modulo q, abs(sum_(n=M+1..M+N) chi(n)) << sqrt(q)*ln(q) for all M, N; for the Legendre symbol the sharp-constant form abs(sum) < sqrt(p)*ln(p) held for all intervals and all primes p < 300 (machine-checked), so residues are equidistributed in intervals longer than sqrt(p)*ln(p)
Count of Squares Modulo n: the number of squares (with 0) modulo p**e (odd p) is (p**(e+1) + p + 2)/(2*(p+1)) for even e and (p**(e+1) + 2*p + 1)/(2*(p+1)) for odd e; the count is multiplicative in n (machine-checked)
Squares Modulo 2**k: the squares modulo 8 are 0, 1, 4; an odd number is a square modulo 2**k (k >= 3) iff it is 1 mod 8, so squares mod 16 are 0, 1, 4, 9 and mod 32 are 0, 1, 4, 9, 16, 17, 25
Quadratic Residues Modulo a Composite: a (coprime to n) is a square modulo n iff it is a square modulo each prime power factor of n (including the mod 8 condition when 8 \| n); a with Jacobi symbol -1 is certainly a nonresidue
Small Residue Sets: the nonzero squares modulo 7 are {1, 2, 4}, modulo 11 are {1, 3, 4, 5, 9}, modulo 13 are {1, 3, 4, 9, 10, 12}, modulo 17 are {1, 2, 4, 8, 9, 13, 15, 16}, modulo 19 are {1, 4, 5, 6, 7, 9, 11, 16, 17}

Jacobi and Kronecker Symbols:
Jacobi Symbol: for odd positive n = prod p_i**e_i, (a/n) = prod (a/p_i)**e_i; it is multiplicative in a and in n, depends only on a mod n, and (a/n) = 0 iff gcd(a, n) > 1
Jacobi Reciprocity: for odd positive coprime m, n: (m/n)*(n/m) = (-1)**(((m-1)/2)*((n-1)/2)), (-1/n) = (-1)**((n-1)/2), (2/n) = (-1)**((n**2-1)/8) (machine-checked m, n < 120)
Jacobi Symbol Algorithm: reduce a mod n, remove factors of 2 using (2/n), then swap by reciprocity with a sign change when both are 3 mod 4; the loop is Euclid's algorithm and costs O(len(a)*len(n)) bit operations, the same as gcd (no factoring needed)
Jacobi Symbol Caveat: (a/n) = 1 does not imply a is a square modulo composite n (for n = 15, a = 2: (2/15) = (2/3)*(2/5) = 1 but 2 is not a square mod 15; (2/3) = (2/5) = -1); (a/n) = -1 does imply nonresidue
Euler-Jacobi Test: for odd n the condition a**((n-1)/2) = (a/n) (mod n) holds for all a coprime to n iff n is prime; for composite n it fails for at least half of a (the Solovay-Strassen error bound 1/2 per round)
Kronecker Symbol: (a/n) extends to all integers n by (a/-1) = sign(a), (a/2) = 0 for even a, 1 for a = +-1 (mod 8), -1 for a = +-3 (mod 8), (a/0) = 1 iff a = +-1, completely multiplicative in n; it is the character of the quadratic field of discriminant a when a is a fundamental discriminant
Fundamental Discriminant Character: for a fundamental discriminant D the Kronecker symbol chi_D(n) = (D/n) is a primitive real Dirichlet character of conductor abs(D), and the Dirichlet L-function L(s, chi_D) times zeta(s) is the Dedekind zeta function of Q(sqrt(D))
Prime Splitting in Quadratic Fields: for an odd prime p not dividing D, p splits in Q(sqrt(D)) iff (D/p) = 1, is inert iff (D/p) = -1, and ramifies iff p \| D; this is the arithmetic content of quadratic reciprocity
Quadratic Reciprocity Over Fields: Hilbert reciprocity prod_v (a, b)_v = 1 over all places v of Q for the Hilbert symbols of a, b in Q* generalises Gauss reciprocity and the supplementary laws
Quartic Reciprocity: for distinct primary Gaussian primes pi, lambda (pi = 1 mod (1+i)**3, norm odd), the quartic residue symbols satisfy [pi/lambda]_4 = [lambda/pi]_4*(-1)**(((N(pi)-1)/4)*((N(lambda)-1)/4)) (Gauss); 2 is a quartic residue modulo p = 1 (mod 8) iff p = x**2 + 64*y**2
Cubic Reciprocity: for primary primes pi, theta of Z[w] (w = e**(2*pi*i/3), primary means = 2 mod 3) with norms different from 3 and coprime, the cubic character satisfies (pi/theta)_3 = (theta/pi)_3 (Eisenstein, Jacobi); 2 is a cubic residue modulo p = 1 (mod 3) iff p = x**2 + 27*y**2
Primes of the Form x**2 + n*y**2: p = x**2 + y**2 iff p = 2 or p = 1 (mod 4); p = x**2 + 2*y**2 iff p = 2 or p = 1, 3 (mod 8); p = x**2 + 3*y**2 iff p = 3 or p = 1 (mod 3); p = x**2 + 5*y**2 iff p = 5 or p = 1, 9 (mod 20); p = x**2 + 7*y**2 iff p = 7 or p = 1, 9, 11, 15, 23, 25 (mod 28) (machine-checked p < 3000)
Primes of the Form x**2 - n*y**2: p = x**2 - 2*y**2 iff p = 2 or p = +-1 (mod 8); p = x**2 - 5*y**2 iff p = 5 or p = +-1 (mod 5) (machine-checked p < 1500)
Euler Prime Polynomial: n**2 + n + 41 is prime for n = 0, 1, ..., 39 and composite for n = 40; Rabinowitsch: n**2 + n + p is prime for n = 0..p-2 exactly for p = 2, 3, 5, 11, 17, 41 (iff the discriminant 1 - 4p has class number 1; machine-checked p < 60), and the imaginary quadratic fields of class number 1 are Q(sqrt(-d)) for d = 1, 2, 3, 7, 11, 19, 43, 67, 163 (Baker-Heegner-Stark)

Square Roots Modulo Primes:
Square Root for p = 3 (mod 4): a square root of a quadratic residue a modulo p is a**((p+1)/4) mod p (one modular exponentiation)
Atkin Square Root for p = 5 (mod 8): with b = (2*a)**((p-5)/8) mod p, i = 2*a*b**2 mod p, a square root of a is a*b*(i - 1) mod p (one modular exponentiation; machine-checked)
Tonelli-Shanks Algorithm: write p - 1 = q*2**s with q odd, pick a nonresidue z, set c = z**q, t = a**q, r = a**((q+1)/2), m = s, and while t != 1 find least i with t**(2**i) = 1, b = c**(2**(m-i-1)), r = r*b, c = b**2, t = t*c, m = i; it uses O(log p) modular multiplications plus an expected O(s**2) and finds a square root of a modulo p
Cipolla Algorithm: find t with (t**2 - a)/p = -1 (about two random trials), then in F_(p**2) = F_p[w]/(w**2 - (t**2 - a)) the element (t + w)**((p+1)/2) lies in F_p and is a square root of a; cost O(log p) multiplications in F_(p**2), independent of the 2-adic valuation s of p - 1
Square Roots Modulo Prime Powers and Composites: compute modulo p by one of the algorithms, Hensel lift to p**k (quadratic convergence), then combine by the Chinese remainder theorem; a number n with k distinct odd prime factors has 2**k square roots of a quadratic residue
Rabin Equivalence: given an oracle producing a square root of a random square modulo n = p*q, one obtains a nontrivial factor of n with probability 1/2 per query by gcd(x - y, n); extracting square roots modulo composite n is therefore as hard as factoring n
Deterministic Square Roots: finding a quadratic nonresidue deterministically is possible in O((ln p)**2) trials under GRH (Ankeny-Bach); Schoof gave a deterministic algorithm for square roots of fixed integers (like sqrt(-D)) in O(log**9 p) without GRH; random choice succeeds with probability 1/2 per trial

==================== ARITHMETIC FUNCTIONS, DIRICHLET CONVOLUTION AND MOEBIUS INVERSION ====================

Definitions and the Dirichlet Ring:
Arithmetic Function: a map f from the positive integers to C; multiplicative if f(1) = 1 and f(mn) = f(m)*f(n) for gcd(m, n) = 1, completely multiplicative if this holds for all m, n; additive if f(mn) = f(m) + f(n) for coprime m, n; a multiplicative function is determined by its values f(p**e) on prime powers
Dirichlet Convolution: (f * g)(n) = sum_(d \| n) f(d)*g(n/d) = sum_(ab = n) f(a)*g(b); it is commutative, associative, bilinear, with identity epsilon(n) = [n = 1] (epsilon(1) = 1, else 0)
Dirichlet Units: f has a convolution inverse iff f(1) != 0, given recursively by f**(-1)(1) = 1/f(1), f**(-1)(n) = -(1/f(1))*sum_(d \| n, d < n) f(n/d)*f**(-1)(d); the invertible functions form an abelian group, the multiplicative functions a subgroup
Product Theorem for Multiplicative Functions: if f and g are multiplicative then so are f * g and f**(-1); the pointwise product f.g is multiplicative; the convolution of completely multiplicative functions is generally not completely multiplicative
Inverse of Completely Multiplicative Function: if alpha is completely multiplicative then alpha**(-1)(n) = mu(n)*alpha(n); in particular 1**(-1) = mu and id**(-1)(n) = mu(n)*n
Bell Series: for multiplicative f and prime p the Bell series is f_p(x) = sum_(k>=0) f(p**k)*x**k and (f * g)_p = f_p*g_p; examples: (1)_p = 1/(1-x), (id)_p = 1/(1-p*x), (mu)_p = 1 - x, (phi)_p = (1 - x)/(1 - p*x), (tau)_p = 1/(1-x)**2
Dirichlet Series and Euler Product: F(s) = sum f(n)*n**(-s); (f * g) corresponds to F(s)*G(s); for multiplicative f with absolute convergence F(s) = prod_p sum_(k>=0) f(p**k)*p**(-k*s); the abscissa of absolute convergence is real
Dirichlet Series Dictionary: 1 -> zeta(s); id_k -> zeta(s-k); mu -> 1/zeta(s); phi -> zeta(s-1)/zeta(s); tau -> zeta(s)**2; sigma_k -> zeta(s)*zeta(s-k); Lambda -> -zeta'(s)/zeta(s); \|mu\| -> zeta(s)/zeta(2*s); lambda -> zeta(2*s)/zeta(s); 2**omega -> zeta(s)**2/zeta(2*s); d_k -> zeta(s)**k (partial sums of coefficients at s = 3 machine-checked)
Moebius Function: mu(n) = 1 if n = 1, (-1)**k if n is a product of k distinct primes, 0 if n has a square factor; sum_(d \| n) mu(d) = epsilon(n); mu is multiplicative and mu(n) = sum of the primitive n-th roots of unity
Moebius Inversion: g(n) = sum_(d \| n) f(d) for all n iff f(n) = sum_(d \| n) mu(d)*g(n/d) (f = mu * g); the dual form g(x) = sum_(n <= x) f(x/n) for all x >= 1 iff f(x) = sum_(n <= x) mu(n)*g(x/n)
Moebius Inversion Over Multiples: g(n) = sum_(n \| m <= N) f(m) iff f(n) = sum_(n \| m <= N) mu(m/n)*g(m) (finite poset version; generalises inclusion-exclusion to the divisibility poset)
Generalised Inversion With a Completely Multiplicative Weight: g(n) = sum_(d \| n) alpha(n/d)*f(d) iff f(n) = sum_(d \| n) mu(d)*alpha(d)*g(n/d)
Moebius Function of a Poset: for a locally finite poset mu(x, x) = 1 and mu(x, y) = -sum_(x <= z < y) mu(x, z); on divisibility mu(1, n) = mu(n), on Boolean lattice mu = (-1)**(rank), on set partitions mu(0, 1) = (-1)**(n-1)*(n-1)!, on subspaces of F_q**n mu = (-1)**n*q**(n*(n-1)/2)
Squarefree Counting: the number of squarefree integers up to x is Q(x) = sum_(d <= sqrt(x)) mu(d)*floor(x/d**2) = 6*x/pi**2 + O(sqrt(x)); the number of k-free integers is sum mu(d)*floor(x/d**k)
Coprime Counting: the number of integers in [1, n] coprime to m is sum_(d \| m) mu(d)*floor(n/d) = phi(m)*n/m + O(2**omega(m)); in particular the Legendre sieve count of n-rough numbers
Standard Convolution Identities: 1 * 1 = tau, 1 * id = sigma, 1 * id_k = sigma_k, 1 * phi = id, mu * id = phi, mu * id_k = J_k (Jordan), 1 * mu = epsilon, 1 * Lambda = ln, mu * ln = Lambda, 1 * lambda = [n is a square], 1 * \|mu\| = 2**omega (machine-checked n <= 2000)
Further Convolution Identities: sigma = phi * tau, tau * mu = 1, sigma * mu = id, sigma_k * mu = id_k, psi = id * mu**2, mu**2 * 1 = 2**omega, lambda * 1 = [n is a square], (id * lambda)(n) is multiplicative; all machine-checked for n <= 2000
Liouville Cube Identity: sum_(d \| n) tau(d)**3 = (sum_(d \| n) tau(d))**2 (Liouville); both sides are multiplicative with value ((e+1)*(e+2)/2)**2 at p**e (machine-checked n <= 3000)
Jordan Totient: J_k(n) = n**k*prod_(p \| n)(1 - p**(-k)) counts k-tuples modulo n with gcd 1 with n; J_1 = phi, sum_(d \| n) J_k(d) = n**k, J_2(p**e) = p**(2e) - p**(2e-2)
Dedekind Psi Function: psi(n) = n*prod_(p \| n)(1 + 1/p) = [SL_2(Z) : Gamma_0(n)] is the index of the Hecke congruence subgroup; psi(n) = id * mu**2 and psi(n) = J_2(n)/phi(n)
Euler Floor Sums: sum_(k=1..n) phi(k)*floor(n/k) = n*(n+1)/2; sum_(k=1..n) floor(n/k) = sum_(k=1..n) tau(k); sum_(k=1..n) k*floor(n/k) = sum_(k=1..n) sigma(k); sum_(d=1..n) mu(d)*floor(n/d) = 1 (machine-checked)
Smith Determinant: det[gcd(i, j)]_(1 <= i, j <= n) = phi(1)*phi(2)*...*phi(n); more generally det[f(gcd(i, j))] = prod_(k=1..n) (mu * f)(k) (Smith 1875)
Dirichlet Hyperbola Method: sum_(n <= x) (f * g)(n) = sum_(a <= y) f(a)*G(x/a) + sum_(b <= x/y) g(b)*F(x/b) - F(y)*G(x/y) with F, G the partial sums and any y in [1, x]; with y = sqrt(x) it turns an O(x) convolution sum into O(sqrt(x)) terms when F and G have O(1) evaluation
Multiplicative Function Sums in x**(2/3): sums such as sum_(n <= x) phi(n), sum_(n <= x) mu(n) are computed in O(x**(2/3)) time by combining a sieve up to x**(2/3) with the recurrences Phi(x) = x(x+1)/2 - sum_(d >= 2) Phi(x/d) and M(x) = 1 - sum_(d >= 2) M(x/d) using the O(sqrt(x)) distinct values of floor(x/d)
Divisor-Related Dirichlet Products: the number of ordered factorisations into k factors is d_k(n) = 1 * ... * 1 (k-fold), d_k(p**e) = C(e + k - 1, k - 1); the summatory asymptotics are in the asymptotics catalog

The Standard Arithmetic Functions:
Divisor Function tau: tau(n) = sum_(d \| n) 1 = prod (e_i + 1); tau(n) is odd iff n is a perfect square; tau(n) <= 2*sqrt(n); average and extreme orders are in the asymptotics catalog
Divisor Sum sigma: sigma_k(n) = sum_(d \| n) d**k = prod (p**(k(e+1)) - 1)/(p**k - 1); sigma(n) is odd iff n is a square or twice a square; sigma(p) = p + 1, sigma(p**e) = (p**(e+1) - 1)/(p - 1)
Perfect, Abundant and Deficient Numbers: n is perfect if sigma(n) = 2n, abundant if sigma(n) > 2n, deficient if sigma(n) < 2n; the first perfect numbers are 6, 28, 496, 8128, 33550336; the first abundant numbers are 12, 18, 20, 24, 30; every multiple of a perfect number (other than itself) is abundant and every proper divisor of a perfect or deficient number is deficient
Euclid-Euler Theorem: an even number is perfect iff it equals 2**(p-1)*(2**p - 1) with 2**p - 1 prime (Mersenne prime); it is unknown whether an odd perfect number exists, but one must exceed 10**1500, have at least 10 distinct prime factors and the form p**a*m**2 with p = a = 1 (mod 4) (Euler)
Abundancy Density: the set of abundant numbers has natural density between 0.2474 and 0.2480 (Deleglise 1998) and the perfect numbers have density 0; the smallest abundant number is 12, the smallest odd abundant number is 945, and the primitive abundant numbers (all proper divisors deficient) begin 20, 70, 88, 104, 272, 304, 368, 464, 550, 572 (machine-checked)
Amicable and Sociable Numbers: amicable pairs have sigma(m) - m = n and sigma(n) - n = m, the smallest are (220, 284), (1184, 1210), (2620, 2924), (5020, 5564), (6232, 6368); the smallest sociable cycle of length 5 starts at 12496 and the smallest of length 28 starts at 14316
Aliquot Sequence: s(n) = sigma(n) - n; the Catalan-Dickson conjecture that every aliquot sequence terminates or becomes periodic is open, and the Lehmer five 276, 552, 564, 660, 966 are the smallest starting values whose fate is unresolved
Weird and Practical Numbers: a weird number is abundant but not a sum of any subset of its proper divisors (70, 836, 4030, 5830, 7192, 7912); a practical number has every smaller integer as a sum of distinct divisors (1, 2, 4, 6, 8, 12, 16, 18, 20, 24, 28, 30, 32, 36, 40, 42, 48, 54, 56, 60) (machine-checked)
Highly Composite Numbers: n is highly composite if tau(m) < tau(n) for all m < n: 1, 2, 4, 6, 12, 24, 36, 48, 60, 120, 180, 240, 360, 720, 840, 1260, 1680, 2520, 5040 (machine-checked to 5040); their prime exponents are non-increasing in the prime
Robin Inequality: sigma(n) < e**gamma*n*ln ln n for all n > 5040 is equivalent to the Riemann hypothesis (Robin 1984); the unconditional bound sigma(n) < e**gamma*n*ln ln n + 0.6483*n/ln ln n holds for n >= 3, and Lagarias form sigma(n) <= H_n + e**(H_n)*ln(H_n) for n >= 1 is also equivalent to RH
Liouville Function: lambda(n) = (-1)**Omega(n) is completely multiplicative, sum_(d \| n) lambda(d) = 1 if n is a square and 0 otherwise, and its summatory function L(x) changes sign infinitely often (Polya conjecture L(x) <= 0 is false for x = 906150257)
Von Mangoldt Function: Lambda(n) = ln p if n = p**k (k >= 1) and 0 otherwise; sum_(d \| n) Lambda(d) = ln n and Lambda = mu * ln, i.e. Lambda(n) = -sum_(d \| n) mu(d)*ln(d); psi(x) = sum_(n <= x) Lambda(n) ~ x is the prime number theorem
Omega and omega: omega(n) counts distinct prime factors (additive), Omega(n) counts with multiplicity (completely additive); 2**omega(n) = number of unitary divisors = number of squarefree divisors; sum_(d \| n) mu(d)**2 = 2**omega(n)
Radical and abc: rad(n) = prod_(p \| n) p is multiplicative; the abc conjecture states that for coprime positive a + b = c, c < K_eps*rad(a*b*c)**(1 + eps) for every eps > 0
Unitary Divisors: d is a unitary divisor of n if d \| n and gcd(d, n/d) = 1; sigma*(n) = prod (1 + p**e) and the unitary perfect numbers are 6, 60, 90, 87360; the number of unitary divisors is 2**omega(n)
Gcd and Lcm Functions: gcd(n, k) as a function of n is periodic; sum_(k=1..n) gcd(k, n) = sum_(d \| n) d*phi(n/d) (multiplicative); the number of pairs (a, b) with lcm(a, b) = n is tau(n**2) = sum_(d \| n) 2**omega(d)
Ramanujan Sums and Gauss Sums: see the discrete summation catalog for c_q(n) = sum_(d \| gcd(q, n)) d*mu(q/d), Gauss quadratic sums and Dedekind sums
Totient and Divisor Parity: phi(n) is odd only for n = 1, 2; sigma(n) is odd iff n = m**2 or 2*m**2; tau(n) is odd iff n = m**2; mu(n) = 0 iff n is not squarefree (density 1 - 6/pi**2)

==================== PRIMES: SIEVES, COUNTING ALGORITHMS, FAMILIES AND GAPS ====================

Sieves and Prime Generation:
Sieve of Eratosthenes: mark multiples of each prime p <= sqrt(n) starting at p**2; time O(n ln ln n) additions, memory n bits (n/2 with odd-only), and the number of marking operations is n*sum_(p <= sqrt(n)) 1/p = n*ln ln n + O(n) (machine-checked counts)
Segmented Sieve: sieve blocks of length Delta (>= sqrt(n) for the simplest form, chosen to fit L1/L2 cache in practice) with the sieving primes up to sqrt(n) stored once; time stays O(n ln ln n) and space becomes O(sqrt(n) + Delta); a block above m needs only primes up to sqrt(m)
Wheel Factorisation: pre-sieving by the primorial M = 2*3*5*7 = 210 keeps only phi(M)/M = 48/210 = 22.9 percent of the residues (30 gives 8/30 = 26.7 percent, 2310 gives 480/2310 = 20.8 percent); it reduces the marking work by a constant factor but not the asymptotic order
Linear Sieve (Euler, Gries-Misra): each composite is marked exactly once by its least prime factor p times the cofactor, giving O(n) time and storing the least prime factor array; it computes multiplicative functions (phi, mu, tau, sigma) for all k <= n in O(n) total time
Sieve of Atkin: toggles candidates by the number of solutions of 4x**2 + y**2 = n (n = 1 mod 4), 3x**2 + y**2 = n (n = 1 mod 6) and 3x**2 - y**2 = n (n = 11 mod 12) then removes squarefree multiples; with a wheel it needs O(n/ln ln n) operations and O(n**(1/2 + o(1))) bits (Atkin-Bernstein), but Eratosthenes with a large wheel and segmentation is faster in practice
Sorenson Pseudosquares Sieve: a space-efficient prime sieve based on pseudosquares (Lucas-Williams) that finds primes in a range using far less memory than a segmented sieve, at a larger time constant; useful when the sieving primes up to sqrt(n) do not fit in memory
Smallest Prime Factor Table: an array spf[k] for k <= n built by the sieve lets one factor any k <= n in O(ln k) divisions, memory O(n) words (the standard preprocessing for offline number-theoretic function evaluation)
Trial Division: testing divisors up to sqrt(n) costs pi(sqrt(n)) ~ 2*sqrt(n)/ln n divisions (n >= 100) and is optimal as a primality test only below about 10**12; with a 2*3*5 wheel only 8/30 of candidates are tested
Prime Counting by the Legendre Formula: pi(x) - pi(sqrt(x)) + 1 = sum_(d \| P(sqrt(x))) mu(d)*floor(x/d) with P the primorial; as a recursion phi(x, a) = phi(x, a-1) - phi(x/p_a, a-1) counting integers <= x not divisible by the first a primes, with exponential cost without truncation
Meissel-Lehmer Method: pi(x) = phi(x, a) + a - 1 - P_2(x, a) for a = pi(x**(1/3)) (Meissel), and with the extra term - P_3(x, a) for a = pi(x**(1/4)) (Lehmer), where phi(x, a) counts integers <= x not divisible by the first a primes and P_k(x, a) counts integers <= x with exactly k prime factors all exceeding p_a; the Lagarias-Miller-Odlyzko refinement reaches time about x**(2/3) (identities machine-checked for x = 100, 500, 1200)
Lagarias-Miller-Odlyzko and Deleglise-Rivat: computing pi(x) in O(x**(2/3)) time and O(x**(1/3)) space (LMO), improved by Deleglise-Rivat to O(x**(2/3)/ln**2 x) time and O(x**(1/3)*ln**3 x) space with the "easy leaves" and "hard special leaves" decomposition of the Meissel-Lehmer recursion; Gourdon's variant lowers constants further
Lucy Hedgehog Algorithm: maintain S(v) = number of integers 2..v not removed so far for the O(sqrt(x)) values v = floor(x/k); for each prime p <= sqrt(x), update S(v) -= S(v/p) - S(p-1) for v >= p**2 in descending order; time O(x**(3/4)) and memory O(sqrt(x)) for pi(x) (verified for x = 10**10, 10**11, 10**12)
Analytic Prime Counting: Lagarias-Odlyzko evaluate pi(x) from the explicit formula for psi(x) over zeta zeros in O(x**(1/2 + eps)) time and O(x**(1/4 + eps)) space, but the constants make it uncompetitive with Deleglise-Rivat except at very large x
Prime Counting Table: pi(10**k) for k = 1..9 is 4, 25, 168, 1229, 9592, 78498, 664579, 5761455, 50847534 (machine-checked, with k = 10, 11, 12 by the Lucy algorithm); k = 10..18 give 455052511, 4118054813, 37607912018, 346065536839, 3204941750802, 29844570422669, 279238341033925, 2623557157654233, 24739954287740860
Prime Counting by Residue Class: pi(x; 4, 1) and pi(x; 4, 3) are counted together with pi(x), and the difference pi(x; 4, 3) - pi(x; 4, 1) is positive for most x (Chebyshev bias), but changes sign infinitely often (Littlewood, first at x = 26861)
Nth Prime Computation: p_n is found by inverting an approximation of pi (the inverse of li or of the Riemann function R) to land within a window of size O(sqrt(x)*ln x), computing pi at the window start and then sieving the window
Primorial and Product of Primes: the primorial p# = prod_(q <= p) q satisfies ln p# = theta(p) < 1.01624*p (Rosser-Schoenfeld) and p# > 2**p for p >= 31; n# values 2, 6, 30, 210, 2310, 30030, 510510, 9699690, 223092870 are the first nine

Named Prime Families:
Mersenne Primes: 2**p - 1 prime forces p prime; the exponents with 2**p - 1 prime begin 2, 3, 5, 7, 13, 17, 19, 31, 61, 89, 107, 127, 521, 607, 1279, 2203, 2281, 3217, 4253, 4423, 9689, 9941, 11213, 19937, 21701, 23209, 44497, 86243 (OEIS A000043, 52 known; the largest known prime is 2**136279841 - 1 with 41024320 digits)
Lucas-Lehmer Test: for an odd prime p, M_p = 2**p - 1 is prime iff s_(p-2) = 0 (mod M_p) with s_0 = 4, s_(k+1) = s_k**2 - 2; cost p - 2 squarings modulo M_p, i.e. O(p**2) mod-multiplications in M(p) each (machine-checked for all p < 100)
Fermat Numbers: F_n = 2**(2**n) + 1 satisfy F_n = F_0*F_1*...*F_(n-1) + 2, so distinct Fermat numbers are coprime; F_0..F_4 = 3, 5, 17, 257, 65537 are prime, F_5 = 641*6700417 (Euler), and every prime factor of F_n (n >= 2) has the form k*2**(n+2) + 1 (Lucas)
Pepin Test: for n >= 1, F_n is prime iff 3**((F_n - 1)/2) = -1 (mod F_n); with Proth's theorem this is the standard test (F_n composite for 5 <= n <= 32 is known, complete factorisations are known for n <= 11)
Constructible Polygons: a regular n-gon is constructible by ruler and compass iff n = 2**k*p_1*...*p_m with distinct Fermat primes p_i (Gauss-Wantzel), e.g. n = 3, 4, 5, 6, 8, 10, 12, 15, 16, 17, 20 and not 7, 9, 11, 13, 14, 18, 19
Proth Primes and Proth Test: for N = k*2**m + 1 with odd k < 2**m, N is prime iff a**((N-1)/2) = -1 (mod N) for some a (a witness is found with probability 1/2 among nonresidues); Pepin is the case k = 1
Sophie Germain and Safe Primes: p is a Sophie Germain prime if 2p + 1 is also prime, and 2p + 1 is then a safe prime; the first are 2, 3, 5, 11, 23, 29, 41, 53, 83, 89, 113, 131; infinitely many are conjectured with Hardy-Littlewood count ~ 2*C_2*x/(ln x)**2; a safe prime q has q - 1 = 2p so p-1 attacks fail
Twin, Cousin and Sexy Primes: twin pairs (p, p+2): (3, 5), (5, 7), (11, 13), (17, 19), (29, 31), (41, 43); cousin pairs (p, p+4): (3, 7), (7, 11), (13, 17), (19, 23); sexy pairs (p, p+6): (5, 11), (7, 13), (11, 17), (13, 19); every prime > 3 is 1 or 5 mod 6 and twin primes beyond (3, 5) have the form 6k +- 1
Prime Triplets and Constellations: the admissible triples are (p, p+2, p+6) and (p, p+4, p+6) (the only pattern (p, p+2, p+4) has p = 3); first quadruplet (5, 7, 11, 13), (11, 13, 17, 19), (101, 103, 107, 109); a k-tuple pattern is admissible iff it misses a residue class modulo every prime
Hardy-Littlewood k-Tuple Conjecture: for an admissible pattern H the number of n <= x with all n + h prime (h in H) is ~ S(H)*integral(2..x) dt/(ln t)**k with S(H) = prod_p (1 - nu_H(p)/p)*(1 - 1/p)**(-k), nu_H(p) the number of residue classes occupied by H modulo p; the twin case has S = 2*C_2 = 1.3203
Chen Theorem: every sufficiently large even number is p + P_2 (prime plus a number with at most two prime factors), and there are infinitely many primes p with p + 2 prime or a product of two primes
Goldbach Conjectures: every even n > 2 is a sum of two primes (verified for all n <= 4*10**18 by Oliveira e Silva et al.); every odd n > 5 is a sum of three primes (ternary Goldbach, proved by Helfgott 2013 following Vinogradov); the number of representations r(n) ~ 2*C_2*prod_(p \| n, p odd) (p-1)/(p-2)*n/(ln n)**2 (Hardy-Littlewood)
Goldbach Partition Counts: the number of ways to write 2n as p + q with p <= q prime is 1 for 4, 6, 8 (2+2, 3+3, 3+5), 2 for 10 (3+7, 5+5) and 12 -> 1 (5+7); the count is positive for every even 4 <= 2n <= 10**6 (machine-checked), and the average order is ~ n/(ln n)**2 up to the singular series
Prime Gaps: g_n = p_(n+1) - p_n; the maximal gaps up to 10**8 are listed in the generated table; Bertrand gives g_n < p_n; Baker-Harman-Pintz gives g_n << p_n**0.525; Cramer conjectures g_n = O((ln p_n)**2) and the Cramer-Granville correction predicts limsup g_n/(ln p_n)**2 >= 2*e**(-gamma) = 1.1229
Prime Gap Lower Bounds: Rankin and successors give infinitely many gaps larger than c*ln p*ln ln p*ln ln ln ln p/(ln ln ln p)**2; Ford-Green-Konyagin-Maynard-Tao (2016) improved the denominator to ln ln ln p; the runs of consecutive composites n! + 2, ..., n! + n give arbitrarily large gaps
Bounded Gaps: Zhang (2013), Maynard and Tao (2013) and Polymath8b showed liminf (p_(n+1) - p_n) <= 246, and under the Elliott-Halberstam conjecture <= 6; Maynard proved any admissible k-tuple of size m has m prime members infinitely often for k large enough (H_m << m**3*exp(4m))
Prime Arithmetic Progressions: Green-Tao (2004) proves that primes contain arbitrarily long arithmetic progressions; the longest known has 27 terms (224584605939537911 + 81292139*23#*k, k = 0..26, found 2019); the first 10 terms are 199 + 210k, k = 0..9
Primes Represented by Polynomials: the only known general result is Dirichlet for linear polynomials; Bunyakovsky conjecture states an irreducible integer polynomial with no fixed prime divisor takes infinitely many prime values; unconditionally x**2 + y**4 and x**3 + 2y**3 (Friedlander-Iwaniec, Heath-Brown) give infinitely many primes
Mills Constant: there is a real A such that floor(A**(3**n)) is prime for every n >= 1 (Mills 1947, from the existence of a prime in every interval [n**3, (n+1)**3 - 1]); the least such A is 1.3063778838630806904686144926..., giving the primes 2, 11, 1361, 2521008887 (machine-checked)
Repunit and Palindromic Primes: decimal repunits R_n = (10**n - 1)/9 are prime for n = 2, 19, 23, 317, 1031, 49081, ...; R_n prime requires n prime; every palindrome with an even number of digits is divisible by 11, so palindromic primes of even length are only 11
Factorial and Primorial Primes: n! + 1 is prime for n = 0, 1, 2, 3, 11, 27, 37, 41, 73, 77, 116, 154; n! - 1 is prime for n = 3, 4, 6, 7, 12, 14, 30, 32, 33, 38, 94, 166; p# + 1 (Euclid primes) is prime for p = 2, 3, 5, 7, 11, 31, 379, 1019, 1021, 2657; p# - 1 is prime for p = 3, 5, 11, 13, 41, 89, 317, 337, 991, 1873, 2053, 2377
Fibonacci and Lucas Primes: F_n is prime for n = 3, 4, 5, 7, 11, 13, 17, 23, 29, 43, 47, 83, 131, 137, 359, 431, 433, 449, 509, 569, 571; F_n prime requires n prime or n = 4; Lucas numbers L_n are prime for n = 0, 2, 4, 5, 7, 8, 11, 13, 16, 17, 19, 31, 37, 41, 47, 53, 61, 71, 79
Cullen and Woodall Numbers: Cullen numbers C_n = n*2**n + 1 are prime for n = 1, 141, 4713, 5795, 6611, 18496, ...; Woodall numbers W_n = n*2**n - 1 are prime for n = 2, 3, 6, 30, 75, 81, 115, 123, 249, 362, 384, ... (machine-checked n < 400 for both lists up to their first terms)
Wagstaff, Wieferich and Wall-Sun-Sun Primes: Wagstaff primes (2**p + 1)/3 occur for p = 3, 5, 7, 11, 13, 17, 19, 23, 31, 43, 61, 79, 101, 127, 167, 191, 199, 313, 347, 701, 1709; Wieferich primes (2**(p-1) = 1 mod p**2) are 1093 and 3511 (no others below 6.7*10**15); no Wall-Sun-Sun prime (F_(p - (p/5)) = 0 mod p**2) is known
Wolstenholme Primes: p such that C(2p-1, p-1) = 1 (mod p**4) (equivalently p \| the numerator of the harmonic number H_(p-1) to the fourth power): only 16843 and 2124679 are known, and none other exists below 10**11 (McIntosh-Roettger)
Emirps, Palindromic and Other Digit-Defined Primes: emirps (prime reversal differs from the prime) begin 13, 17, 31, 37, 71, 73, 79, 97, 107, 113; the distribution of digit-defined primes follows the heuristic density 1/ln n, and their infinitude (except for trivial cases) is mostly open
Primes Between Squares: Legendre conjecture (a prime between n**2 and (n+1)**2) and the stronger Oppermann conjecture (a prime between n**2 - n and n**2 and between n**2 and n**2 + n) are open; machine-checked for n < 1400
Largest Known Primes: the ten largest known primes are Mersenne primes (GIMPS, since 1997 every new Mersenne prime was found by GIMPS); non-Mersenne records come from Proth-type k*2**n + 1 and generalised Fermat searches; digit count of 2**p - 1 is floor(p*log10(2)) + 1 (41024320 for p = 136279841)

==================== PRIMALITY TESTING AND PROVING ====================

Fermat, Euler and Strong Pseudoprimes:
Fermat Primality Test: n is a probable prime to base a if a**(n-1) = 1 (mod n); every prime passes for gcd(a, n) = 1, and a composite passing is a Fermat pseudoprime to base a; the first base-2 pseudoprimes (Poulet numbers) are 341, 561, 645, 1105, 1387, 1729, 1905, 2047, 2465, 2701, 2821, 3277, 4033, 4369, 4371, 4681, 5461, 6601, 7957, 8321 (machine-checked)
Fermat Liar Subgroup: for composite n the set of Fermat liars L_n = {a: a**(n-1) = 1 mod n} is a subgroup of (Z/nZ)*; if it is proper then \|L_n\| <= (n-1)/2 so one random base has error at most 1/2; if L_n is the whole group, n is a Carmichael number
Carmichael Numbers: composite n with a**(n-1) = 1 (mod n) for all a coprime to n; the first are 561, 1105, 1729, 2465, 2821, 6601, 8911, 10585, 15841, 29341, 41041, 46657, 52633, 62745, 63973, 75361 (machine-checked)
Korselt Criterion: n composite is a Carmichael number iff n is squarefree and p - 1 divides n - 1 for every prime p dividing n (equivalently lambda(n) \| n - 1); every Carmichael number is odd with at least three prime factors
Chernick Form: if 6k + 1, 12k + 1 and 18k + 1 are all prime then (6k+1)*(12k+1)*(18k+1) is a Carmichael number (k = 1 gives 7*13*19 = 1729); more generally prod(m*2**i*k + 1) for i = 1..n-1 type families give Carmichael numbers when all factors are prime
Counting Carmichael Numbers: Alford-Granville-Pomerance (1994) proved C(x) > x**(2/7) for large x, so infinitely many exist; Erdos gave the upper bound C(x) < x*exp(-c*ln x*ln ln ln x/ln ln x) and conjectured C(x) = x**(1 - o(1)); the counts below 10**3, 10**4, ..., 10**7 are 1, 7, 16, 43, 105 (machine-checked)
Euler Pseudoprimes and Euler-Jacobi Test: composite n with a**((n-1)/2) = (a/n) (mod n) for base a; the base-2 Euler-Jacobi pseudoprimes begin 561, 1105, 1729, 1905, 2047, 2465, 3277, 4033, 4681, 6601, 8321 (machine-checked); a strong pseudoprime to base a is an Euler pseudoprime to base a
Strong Probable Prime: with n - 1 = 2**s*d (d odd), n is a strong probable prime to base a if a**d = 1 (mod n) or a**(2**r*d) = -1 (mod n) for some 0 <= r < s; primes always pass and composites that pass are strong pseudoprimes; a base a = +-1 (mod n) passes trivially
Strong Pseudoprime Lists: the base-2 strong pseudoprimes begin 2047, 3277, 4033, 4681, 8321, 15841, 29341, 42799, 49141, 52633, 65281, 74665, 80581, 85489, 88357, 90751; base 3: 121, 703, 1891, 3281, 8401, 8911, 10585, 12403, 16531, 18721, 19345, 23521, 31621, 44287, 47197, 55969, 63139, 74593, 79003, 82513, 87913, 88573, 97567; base 5: 781, 1541, 5461, 5611, 7813, 13021, 14981, 15751, 24211, 25351, 29539, 38081, 40501, 44801, 53971, 79381 (machine-checked)
Rabin-Monier Bound: for odd composite n the number of strong liars (bases a in [1, n-1] for which the Miller-Rabin round passes) is at most (n-1)/4 (Shoup Theorem 10.3), and at most phi(n)/4 except for n = 9, so k independent random bases give error probability at most 4**(-k) (machine-checked n < 5000)
No Strong Carmichael Numbers: there is no composite that is a strong pseudoprime to every base, but for any finite base set infinitely many composites pass all; Arnault gave a 397-digit Carmichael number that is a strong pseudoprime to all primes below 307, so a fixed small prime-base Miller-Rabin must not be used for adversarial input
Miller-Rabin Error Bounds: 4**(-k) is worst case; for random k-bit odd inputs the average error probability of one base 2 round decays like k**2*4**(2 - sqrt(k)) (Damgard-Landrock-Pomerance), so a handful of rounds suffice when the input is random but all rounds are needed for adversarial input
Miller Deterministic Test Under GRH: if the generalised Riemann hypothesis holds for Dirichlet L-functions of quadratic characters, then n is prime iff it is a strong probable prime for all bases a <= 2*(ln n)**2 (Bach), giving a deterministic algorithm of cost O~((ln n)**4)
Alford-Granville-Pomerance Witness Bound: there are infinitely many composite n whose least Miller-Rabin witness exceeds (ln n)**(1/(3*ln ln ln n)); heuristically the least w such that every composite below n has a witness below w is of order ln n*ln ln n

Deterministic Base Sets for Miller-Rabin:
Bases 2 for n < 2047: if n < 2047 and n is a strong probable prime to base 2 then n is prime (2047 = 23*89 is the least strong pseudoprime to base 2; machine-checked)
Bases 2, 3 for n < 1373653: the least composite that is a strong pseudoprime to both 2 and 3 is 1373653 = 829*1657, so the pair suffices below it (machine-checked by exhaustive search)
Bases 31, 73 for n < 9080191: no composite below 9080191 is a strong pseudoprime to both (machine-checked by exhaustive search) while 9080191 = 2131*4261 is one
Bases 2, 3, 5 for n < 25326001: the least common strong pseudoprime is 25326001 = 2251*11251 (machine-checked by exhaustive search); only 13 numbers below 25*10**9 are strong pseudoprimes to bases 2, 3 and 5
Bases 2, 3, 5, 7 for n < 3215031751: the least strong pseudoprime to the first four prime bases is 3215031751 = 151*751*28351 (machine-checked as a strong pseudoprime to 2, 3, 5, 7; minimality is the literature value)
Bases 2, 7, 61 for n < 4759123141: sufficient for every 32-bit n (2**32 = 4294967296 < 4759123141), the least failing composite being 4759123141 = 48781*97561 (machine-checked as a strong pseudoprime to 2, 7, 61; exhaustive check of n < 10**6)
Bases 2, 13, 23, 1662803 for n < 1122004669633: sufficient (Jaeschke), with the composite 1122004669633 = 611557*1834669 a strong pseudoprime to all four bases (machine-checked)
First k Prime Bases: the least composite strong pseudoprime to the first k prime bases is, for k = 5..: 2152302898747 (bases 2..11), 3474749660383 (2..13), 341550071728321 (2..17, same for 2..19), 3825123056546413051 (2..23, same for 2..29, 2..31), 318665857834031151167461 (2..37), 3317044064679887385961981 (2..41) (OEIS A014233; machine-checked as strong pseudoprimes)
Deterministic 64-Bit Test: n < 2**64 is prime iff it is a strong probable prime to the twelve bases 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37 (the first 12 primes; 31 alone does not suffice with 2..31 because a(11) < 2**64), and also to the seven bases 2, 325, 9375, 28178, 450775, 9780504, 1795265022 (machine-checked on random primes and composites)
Two-Base Set Below 1050535501: bases 336781006125 and 9639812373923155 (reduced mod n) suffice for n < 1050535501; optimised 64-bit tests use hashed single-base tables over residue classes of n
Witness Counts Per Bit Length: for b-bit inputs there is a witness set of at most b bases (no finite set works for all n); the first 12 prime bases are proved sufficient for n < 3.1866*10**23 and the first 13 for n < 3.3170*10**24 (Sorenson-Webster)

Lucas Tests and Baillie-PSW:
Lucas Sequences: U_0 = 0, U_1 = 1, U_(k+1) = P*U_k - Q*U_(k-1) and V_0 = 2, V_1 = P with discriminant D = P**2 - 4Q; doubling formulas U_(2k) = U_k*V_k, V_(2k) = V_k**2 - 2*Q**k; (U_k, V_k) are computed in O(log k) operations; Fibonacci is (P, Q) = (1, -1) and Lucas numbers are V_k
Lucas Congruence: for a prime p not dividing 2*Q*D, U_(p - (D/p)) = 0 (mod p); a composite n with (D/n) = -1 and U_(n+1) = 0 (mod n) is a Lucas pseudoprime; the strong Lucas test uses n + 1 = 2**s*d and U_d = 0 or V_(2**r*d) = 0 for some r < s (machine-checked on prime n < 3000)
Selfridge Method A: choose D as the first of 5, -7, 9, -11, 13, ... with Jacobi symbol (D/n) = -1 (and n not a perfect square), then P = 1, Q = (1 - D)/4 and run the strong Lucas test with index n + 1
Baillie-PSW Test: combine a strong probable prime test to base 2 with a strong Lucas test (Selfridge parameters); it costs a small constant number of modular exponentiations, no composite counterexample is known (none below 2**64; a prize of 620 dollars was offered by Pomerance, Selfridge and Wagstaff), and heuristics of Pomerance predict infinitely many exist; it agrees with primality for all n < 10**6 (machine-checked)
Strong Lucas Pseudoprimes: with Selfridge parameters the least composites passing the strong Lucas test are 5459, 5777, 10877, 16109, 18971, 22499, 24569, 25199, 40309, 58519, 75077, 97439 (machine-checked); none of them is a strong pseudoprime to base 2, consistent with the Baillie-PSW combination
Lucas Primality Theorem (n - 1 Test): if a**(n-1) = 1 (mod n) and a**((n-1)/q) != 1 (mod n) for every prime q dividing n - 1 then n is prime (a is a primitive root); needs the full factorisation of n - 1
Pocklington Theorem: if n - 1 = F*R with F > sqrt(n) - 1 fully factored and for every prime q \| F there is a with a**(n-1) = 1 and gcd(a**((n-1)/q) - 1, n) = 1 then n is prime; only a factor F > sqrt(n) of n - 1 is needed (machine-checked on n < 3000)
Brillhart-Lehmer-Selfridge Combined Test: partial factorisations F_1 of n - 1 and F_2 of n + 1 with F_1*F_2 large (above n**(1/3) with conditions on the cofactors) together with suitable Pocklington and Lucas witnesses certify that n is prime (Brillhart-Lehmer-Selfridge 1975); standard statement, not machine-checked
Proth and Lucas-Lehmer-Riesel: Proth tests k*2**m + 1 (k < 2**m) with one quadratic nonresidue base; Riesel/LLR tests k*2**m - 1 by Lucas sequences with starting values from Jacobi-symbol tables; Lucas-Lehmer is the case k = 1
Pratt Certificate: a prime p has a certificate consisting of a primitive root a, the factorisation of p - 1 and recursive certificates for its prime factors; it has O(log**2 p) bits and shows that PRIMES is in NP (Pratt 1975), with verification in O(log**2 p) modular multiplications (machine-checked: the certificate for every 7th prime below 20000 has at most 4*log2(p) + 4 nodes)

Primality Proving:
Elliptic Curve Primality Proving: ECPP (Goldwasser-Kilian 1986, Atkin-Morain) uses a curve E over Z/n, a point P != O and a prime q > (n**(1/4) + 1)**2 with q*P = O to deduce that n is prime, recursing on q; the heuristic running time is O~((ln n)**4), it produces a verifiable certificate and is the standard proving method for general numbers above a few hundred digits
Hasse Bound in ECPP: for an elliptic curve over F_p, abs(#E(F_p) - (p + 1)) <= 2*sqrt(p); ECPP needs a curve whose order is 2 or a small cofactor times a probable prime, found by complex multiplication with class polynomials of discriminants D (small h(D))
Adleman-Pomerance-Rumely-Cohen-Lenstra: APR-CL proves primality deterministically using Jacobi sums over cyclotomic fields in time (ln n)**(O(ln ln ln n)), almost polynomial, and practical up to a few thousand digits; it gives no short certificate
AKS Algorithm: n is prime iff (X + a)**n = X**n + a in (Z/nZ)[X]/(X**r - 1) for a = 1..floor(sqrt(phi(r))*log2 n) with r the least integer with ord_r(n) > (log2 n)**2, after perfect-power and small-divisor checks; r = O((ln n)**5); unconditional, deterministic, polynomial (machine-checked for n < 400)
AKS Complexity: original bound O~((ln n)**12), improved to O~((ln n)**6) (Lenstra-Pomerance) and O~((ln n)**3) conditional on a conjecture of Agrawal that is probably false; AKS is a galactic algorithm and is not used in practice (BPSW below 2**64, ECPP above)
Polynomial Identity Form: n is prime iff (X + a)**n = X**n + a in (Z/nZ)[X] for some (equivalently every) a coprime to n; binomial coefficients C(n, k) are divisible by n for 0 < k < n iff n is prime
Prime Generation: draw random odd b-bit integers until a strong probable prime appears; the probability a random odd b-bit number is prime is about 2/(b*ln 2) so about b*ln(2)/2 = 0.35*b candidates are tested in expectation (177 for 512 bits)
Random Prime Certificates: Maurer and Shawe-Taylor constructions build provable primes by Pocklington from smaller primes, and strong primes (p - 1 and p + 1 with large prime factors) are no longer required for resistance to p - 1 and p + 1 factoring, since ECM and NFS dominate

==================== INTEGER FACTORISATION ALGORITHMS AND THEIR COMPLEXITIES ====================

Complexity Language and Elementary Methods:
L-Notation: L_n[alpha, c] = exp((c + o(1))*(ln n)**alpha*(ln ln n)**(1 - alpha)); alpha = 0 is polynomial and alpha = 1 exponential in ln n; L_n[alpha, c]*L_n[alpha, d] = L_n[alpha, c + d] and sub-exponential means alpha < 1
Factoring Decision Complexity: the decision problem "does n have a factor <= k" is in NP and in co-NP (a prime factorisation certified by primality tests refutes it), it is not known to be in P, and it is suspected to lie outside P, NP-complete and co-NP-complete (an NP-intermediate candidate)
Trial Division Factoring: tests primes up to the smallest prime factor p (or up to sqrt(n)) with cost about pi(p) divisions; it is a first-category algorithm whose cost depends on the least factor, used to strip factors below about 10**6 before other methods
Perfect Power Detection: n = a**b with b >= 2 is detected by checking integer b-th roots for b <= log2 n in Otilde(ln n) bit operations (Bernstein), a mandatory pre-step because most factoring algorithms fail on prime powers
Fermat Difference of Squares: n = a**2 - b**2 = (a-b)*(a+b) for odd n always has a representation from every factorisation n = p*q with a = (p+q)/2; searching a = ceil(sqrt(n)), ceil(sqrt(n)) + 1, ... needs (p+q)/2 - ceil(sqrt(n)) + 1 steps, so it is fast only when p and q are close (machine-checked)
Euler Sum-of-Two-Squares Factoring: if n = a**2 + b**2 = c**2 + d**2 with {a, b} != {c, d} then n divides (a*c - b*d)*(a*c + b*d), so gcd(a*c + b*d, n) is a nontrivial factor unless n divides a*c +- b*d (machine-checked)
Sophie Germain Identity: a**4 + 4*b**4 = (a**2 + 2*a*b + 2*b**2)*(a**2 - 2*a*b + 2*b**2), so a**4 + 4*b**4 is composite for b > 1 or a > 1 (a = b = 1 gives 5); the Aurifeuillian case 2**(4k+2) + 1 = (2**(2k+1) - 2**(k+1) + 1)*(2**(2k+1) + 2**(k+1) + 1)
Algebraic Factorisations: a**n - b**n = prod_(d \| n) Phi_d(a, b) (homogeneous cyclotomic factors) so a**6 - 1 = (a-1)(a+1)(a**2+a+1)(a**2-a+1); a**3 + b**3 = (a+b)*(a**2 - a*b + b**2); special numbers a**n +- 1 are factored by cyclotomic splitting then SNFS or ECM on the pieces
Lehman and Hart Variants: Lehman's method factors n in O(n**(1/3)) deterministic operations by searching x**2 - 4*k*n = y**2 with k <= n**(1/3), and Hart's one-line factoring (OLF) searches s = ceil(sqrt(k*n)) with s**2 mod n a square, also about O(n**(1/3)), both unconditional
SQUFOF: Shanks square forms factorisation runs a continued-fraction-like cycle on binary quadratic forms of discriminant k*n and takes O(n**(1/4)) iterations with word-size arithmetic, making it the fastest simple method for inputs up to about 62 bits
Pollard Strassen Deterministic Factoring: factors n in O(n**(1/4)*(ln n)**c) deterministic bit operations by evaluating the polynomial (x+1)*(x+2)*...*(x+k) at k = n**(1/4) points with fast multipoint evaluation and taking gcds with n; the best rigorous exponential bound

Pollard Rho, p-1, p+1 and ECM:
Pollard Rho Factoring: iterate x_(i+1) = x_i**2 + c (mod n) and detect a collision modulo an unknown prime factor p by gcd(x_i - x_(2i), n) > 1 (Floyd) or with Brent's power-of-two cycle detection; expected cost about sqrt(pi*p/2) = 1.2533*sqrt(p) iterations, hence O(n**(1/4)) for the least factor p <= sqrt(n) (heuristic, uses the random mapping model; simulated)
Pollard Rho Implementation: batching about 100 factors (x_i - x_j) into one product before each gcd reduces the gcd cost to a negligible share, and Brent's variant saves roughly 25 percent of the evaluations over Floyd; failure when gcd = n is cured by changing c (avoid c = 0 and -2)
Pollard p-1: pick a, B and compute a**M mod n with M = lcm(1..B) (all prime powers q**k <= B); then gcd(a**M - 1, n) is a factor when p - 1 is B-powersmooth for a prime p dividing n; cost O(B ln B) modular multiplications (about pi(B) powerings); failure gcd = n is cured by smaller B or other a
Pollard p-1 Stage 2: allow one prime q in (B1, B2] in p - 1: after stage 1 value g = a**M compute g**q for primes q in the range with differences between consecutive primes precomputed, cost about pi(B2) - pi(B1) multiplications, or O(sqrt(B2)*ln B2) with the FFT polynomial continuation (Montgomery, Pollard)
Williams p+1: use the Lucas sequence V_k(P, 1) mod n with V_(2k) = V_k**2 - 2, V_(2k+1) = V_k*V_(k+1) - P; it finds p when p + 1 (for (P**2 - 4 / p) = -1) is smooth, complementing p - 1 (which needs (P**2 - 4 / p) = +1); about half the starting P work for a given p
Safe Primes Against p-1: if p = 2*q + 1 with q prime (safe prime) then p - 1 has a large prime factor, but ECM and NFS ignore this property, so safe primes are no longer required for factoring resistance (they remain useful in discrete-log groups)
Lenstra ECM: choose a random curve E and point P over Z/n and compute [k]P with k = lcm(1..B1) using inversion-free projective formulas; a factor p is found when the group order #E(F_p) (in [p+1-2*sqrt(p), p+1+2*sqrt(p)]) is B1-smooth (a failed inversion modulo p reveals p); heuristic cost L_p[1/2, sqrt(2)] = exp((sqrt(2) + o(1))*sqrt(ln p*ln ln p))
ECM Dependence on the Least Factor: the running time depends on the size of the smallest prime factor p, not n, making ECM the method of choice for finding factors up to about 50 to 70 digits (e.g. before NFS) and the third-fastest general method after NFS and MPQS in terms of n alone
ECM Parameterisations: Suyama's family on Montgomery curves forces the group order divisible by 12 and Edwards curves with torsion Z/12 or Z/2 x Z/8 force divisibility by 12 or 16, raising the smoothness probability by a constant factor; Edwards arithmetic needs fewer multiplications per step than Weierstrass or Montgomery forms
ECM Stage 2: after stage 1 with bound B1 allow one larger prime up to B2 (often 50 to 100 times B1) via baby-step giant-step or FFT continuation; the success probability grows to that of a (B1, B2)-semismooth order, saving about a log factor in running time
ECM Typical Parameters: finding a factor of 25, 30, 35, 40, 45, 50 digits uses B1 about 5*10**4, 2.5*10**5, 10**6, 3*10**6, 1.1*10**7, 4.3*10**7 with roughly 200, 430, 900, 2400, 4500, 7500 curves (folklore GMP-ECM defaults)
Cyclotomic Methods and Others: Pollard rho, p-1, p+1, and ECM are Category 1 (cost depends on the least factor); class-group and hyperelliptic-curve variants (genus 2 Kummer surfaces) give constant-factor gains over elliptic curves

General-Purpose Methods:
Congruence of Squares: find x != +-y (mod n) with x**2 = y**2 (mod n); then gcd(x - y, n) is a nontrivial factor; for n with k distinct odd prime factors a random pair gives a nontrivial split with probability 1 - 2**(1-k) (at least 1/2; machine-checked)
Dixon Random Squares: pick x random, factor x**2 mod n over the factor base of the primes <= B, gather pi(B) + 1 smooth relations and solve the GF(2) exponent-parity system; with B = L_n[1/2, 1/2] the cost is L_n[1/2, 2] and the analysis is rigorous
CFRAC: Morrison-Brillhart (1975) uses the convergents of the continued fraction of sqrt(n) whose squares are about 2*sqrt(n) in size; heuristic cost L_n[1/2, sqrt(2)], the first sub-exponential method (factoring F_7 = 59649589127497217*5704689200685129054721)
Quadratic Sieve: sieve the values Q(x) = (x + floor(sqrt(n)))**2 - n for B-smooth values; heuristic L_n[1/2, 1] = exp((1 + o(1))*sqrt(ln n*ln ln n)); with multiple polynomials (MPQS, Silverman) or self-initializing polynomials (SIQS) and large prime variations it is the fastest general method below about 100 digits
Quadratic Sieve Details: factor base primes p with (n/p) = 1 (about half), roots of x**2 = n mod p give the sieve progressions, sieve array accumulates log p, threshold near log of the value minus a slack; partial relations with one or two large primes are merged into cycles, a speed-up of 2-3 times
Number Field Sieve: GNFS has heuristic complexity L_n[1/3, (64/9)**(1/3)] = exp(((64/9)**(1/3) + o(1))*(ln n)**(1/3)*(ln ln n)**(2/3)) with (64/9)**(1/3) = 1.9230; the special form SNFS (n = r**e +- s) has L_n[1/3, (32/9)**(1/3)] with (32/9)**(1/3) = 1.5263; it is the fastest classical method above about 100 digits
GNFS Pipeline: polynomial selection (two polynomials f, g with a common root m modulo n, quality by Murphy alpha and E-score), sieving over (a, b) pairs by line or lattice sieving in both number fields to find relations where both norms are smooth, filtering (singleton and clique removal), linear algebra over GF(2) by block Lanczos or block Wiedemann, and the square-root step
GNFS Records: RSA-768 (232 digits) was factored in 2009, RSA-240 (795 bits, 240 digits) in December 2019 using about 900 core-years, and RSA-250 (829 bits) in February 2020; factoring a 1024-bit modulus is estimated at about 500 times the RSA-240 effort
Dependence on Smoothness: the probability that a random integer <= x is x**(1/u)-smooth is about u**(-u) = rho(u) (Dickman); the sub-exponential methods balance the factor base size B = L[alpha, beta] against this probability, which is why L[1/2, 1] arises for QS and L[1/3, c] for NFS where norms shrink to L[2/3] size
Shor Algorithm: factors an integer of b bits in O(b**3) quantum gate operations with O(b) qubits (modular exponentiation dominates) by finding the order of a random base a modulo n via quantum Fourier transform and continued fraction post-processing; polynomial-time quantum, not known classically
Factoring From Auxiliary Information: knowing phi(n) for n = p*q gives p + q = n - phi(n) + 1 and the factors as roots of x**2 - (p+q)*x + n; knowing a multiple of lambda(n) (such as the RSA exponent pair e*d - 1) factors n with probability at least 1/2 per random base by finding a nontrivial square root of 1 (machine-checked)
Coppersmith Partial Information: given the top half of the bits of one prime factor p of n = p*q, the factorisation follows in polynomial time by lattice reduction (LLL) applied to a Coppersmith polynomial; the same method recovers small roots modulo divisors of n of size up to n**(beta**2/delta)
Rigorous Sub-Exponential Factoring: Dixon's random squares is rigorous with L_n[1/2, 2], the class-group relations method of Schnorr-Seysen-Lenstra has L_n[1/2, 1 + o(1)] rigorously under GRH, while the heuristic algorithms (QS, ECM, NFS) are not proved unconditionally
Method Selection by Factor Size: ECM is the cheapest for finding factors of up to about 50 to 70 digits in an input of any size, QS is the fastest general method below about 100 digits, and NFS wins above that; trial division and rho remove small factors first

==================== DIOPHANTINE EQUATIONS: LINEAR, PYTHAGOREAN, PELL AND SUMS OF POWERS ====================

Linear Diophantine Equations and the Frobenius Problem:
Linear Diophantine Equation: a*x + b*y = c has integer solutions iff gcd(a, b) \| c; if (x_0, y_0) is one solution then all are (x_0 + k*b/g, y_0 - k*a/g), k in Z, with g = gcd(a, b); a particular solution comes from the extended Euclidean algorithm
Linear System Over the Integers: A*x = b is solvable in integers iff the Smith normal form diagonal d_i of A divides the transformed right side entries (and the zero rows match); the Hermite normal form gives a basis of solutions with polynomial bit-size via Kannan-Bachem
Frobenius Coin Problem for Two Coins: for coprime a, b the largest integer not of the form a*x + b*y with x, y >= 0 is a*b - a - b and exactly (a-1)*(b-1)/2 positive integers are not representable (Sylvester); the McNugget numbers 6, 9, 20 have Frobenius number 43 (machine-checked)
Number of Nonnegative Solutions: for coprime a, b the number of solutions of a*x + b*y = n in nonnegative integers is n/(a*b) - {b**(-1)*n/a} - {a**(-1)*n/b} + 1 with {.} the fractional part and inverses modulo a, b respectively (Popoviciu), and floor(n/(a*b)) or floor(n/(a*b)) + 1 solutions exist (machine-checked)
Frobenius Number of Three or More Coins: no closed formula in terms of polynomials exists for k >= 3 (Curtis), but the Frobenius number is computed in polynomial time for fixed k (Kannan; Barvinok-Woods) and the Roberts formula gives arithmetic sequences a, a + d, ..., a + s*d as g = (floor((a - 2)/s) + 1)*a + (d - 1)*(a - 1) - 1
Chicken McNugget and Postage Stamp Problems: with stamp values a_1 < ... < a_k, g(a_1, ..., a_k) is the Frobenius number and the postage problem asks for the largest consecutive range obtainable with at most h stamps; Schur's bound g <= (a_1 - 1)*(a_k - 1) - 1
Sum of Consecutive Integers: the number of ways to write n as a sum of one or more consecutive positive integers equals the number of odd divisors of n (so powers of two have only the trivial representation; machine-checked n <= 500)
Egyptian Fractions: every positive rational has a finite representation as a sum of distinct unit fractions (Fibonacci-Sylvester greedy algorithm terminates, with denominators growing doubly exponentially); Erdos-Straus 4/n = 1/x + 1/y + 1/z is conjectured solvable for all n >= 2 and verified to 10**17 (machine-checked n < 5000)

Pythagorean Triples, Sums of Squares and Quadruples:
Primitive Pythagorean Triples: all solutions of a**2 + b**2 = c**2 with gcd(a, b) = 1, b even are a = m**2 - n**2, b = 2*m*n, c = m**2 + n**2 with m > n > 0 coprime of opposite parity; the first are (3, 4, 5), (5, 12, 13), (8, 15, 17), (7, 24, 25), (20, 21, 29) (machine-checked)
Count of Primitive Triples: the number of primitive triples with hypotenuse <= N is asymptotically N/(2*pi) (Lehmer 1900) and a number is the hypotenuse of a primitive triple iff all its prime factors are 1 mod 4; the number of triples (primitive or not) with hypotenuse n is (prod(2*e_i + 1) - 1)/2 over primes p_i = 1 mod 4 with exponent e_i (machine-checked)
Berggren Tree: every primitive Pythagorean triple occurs exactly once in the ternary tree rooted at (3, 4, 5) generated by the three integer matrices applied to the column (a, b, c)**T: [[1,-2,2],[2,-1,2],[2,-2,3]], [[1,2,2],[2,1,2],[2,2,3]], [[-1,2,2],[-2,1,2],[-2,2,3]] (machine-checked to depth 5)
Pythagorean Area and Fermat Right Triangle: the area a*b/2 of a Pythagorean triangle is never a perfect square (Fermat, equivalent to x**4 - y**4 = z**2 having no solution); the congruent number problem asks which n are areas of rational right triangles (5, 6, 7 are, 1, 2, 3 are not)
Rational Points on the Circle: x**2 + y**2 = 1 has the parametrisation ((1 - t**2)/(1 + t**2), 2*t/(1 + t**2)) with t = tan(theta/2) in Q and (m**2 - n**2, 2*m*n, m**2 + n**2) after clearing denominators; the same stereographic idea parametrises every conic with a rational point
Pythagorean Quadruples: a**2 + b**2 + c**2 = d**2 has a solution in positive integers iff d is neither 2**k nor 5*2**k (Carmichael), e.g. 1**2 + 2**2 + 2**2 = 3**2, 2**2 + 3**2 + 6**2 = 7**2, 1**2 + 4**2 + 8**2 = 9**2, 2**2 + 6**2 + 9**2 = 11**2 (machine-checked d <= 200)
Sum of Two Squares: n is a sum of two squares iff every prime p = 3 (mod 4) occurs to an even exponent in n (Fermat-Euler); r_2(n) = 4*(d_1(n) - d_3(n)) (Jacobi) with d_a counting divisors = a (mod 4); the number of such n up to x is ~ K*x/sqrt(ln x) with Landau-Ramanujan constant K = 0.7642236535892... (machine-checked r_2 and the criterion)
Sum of Three Squares: n is a sum of three squares of integers iff n is not of the form 4**a*(8*b + 7) (Legendre-Gauss); Gauss gave r_3 in terms of class numbers; the numbers not of this form have density 5/6 (machine-checked n < 2000)
Lagrange Four-Square Theorem: every nonnegative integer is a sum of four squares (Lagrange 1770); Jacobi: r_4(n) = 8*sigma(n) for odd n and 24*sigma(odd part of n) for even n; three squares are not enough for 7, 15, 23, 28, 31, 39 (machine-checked)
Brahmagupta-Fibonacci Identity: (a**2 + b**2)*(c**2 + d**2) = (a*c - b*d)**2 + (a*d + b*c)**2 = (a*c + b*d)**2 + (a*d - b*c)**2; the four-square analogue is Euler's identity and the eight-square one is Degen's identity, these hold for norms of complex, quaternion and octonion numbers
Sums of Two Cubes and Taxicab Numbers: the least number that is a sum of two positive cubes in two ways is 1729 = 1**3 + 12**3 = 9**3 + 10**3, then 4104, 13832, 20683, 32832; Ta(3) = 87539319 and Ta(4) = 6963472309248 are the least numbers with three and four such representations (machine-checked)
Waring Problem g(k): g(k) is the least s such that every positive integer is a sum of at most s k-th powers, g(2) = 4, g(3) = 9, g(4) = 19, g(5) = 37, g(6) = 73; Hilbert (1909) proved finiteness and the Dickson-Pillai formula g(k) = 2**k + floor((3/2)**k) - 2 holds for all k > 6 with at most finitely many exceptions (Mahler)
Waring Problem G(k): G(k) is the least s such that every sufficiently large integer is a sum of at most s k-th powers, G(2) = 4, G(4) = 16 (Davenport), 4 <= G(3) <= 7, and G(k) << k*ln k (Vinogradov, Wooley); numbers needing 9 cubes are 23 and 239, numbers needing 19 fourth powers include 79 (machine-checked)
Cubes and Higher Powers: every integer n < 10**5 is a sum of at most 9 cubes (23 and 239 need exactly 9), 8 cubes are needed for 15, 22, 50, 114, 167, 175, 186, 212, 231, 238, 303, 364, 420, 428, 454; the largest known integer needing 7 cubes is 8042 (machine-checked in range)
Sum of Cubes Equation: integers not congruent to 4 or 5 modulo 9 are conjectured to be sums of three integer cubes; 33 = 8866128975287528**3 + (-8778405442862239)**3 + (-2736111468807040)**3 (Booker 2019), 42 = (-80538738812075974)**3 + 80435758145817515**3 + 12602123297335631**3 (Booker-Sutherland 2019), and 3 = 1 + 1 + 1 = 4**3 + 4**3 + (-5)**3 (machine-checked identities)
Markov Equation: x**2 + y**2 + z**2 = 3*x*y*z has all positive solutions generated from (1, 1, 1) by the Vieta flips (x, y, z) -> (x, y, 3*x*y - z); the Markov numbers 1, 2, 5, 13, 29, 34, 89, 169, 194, 233 (machine-checked); the uniqueness conjecture states each Markov number appears in one triple
Fermat Last Theorem: x**n + y**n = z**n has no solutions in positive integers for n >= 3 (Wiles 1995 with Taylor); special cases n = 4 (Fermat, descent), n = 3 (Euler), regular primes (Kummer), and the exponent reduces to n = 4 or odd prime n; machine-checked small ranges show no solution for x, y < 80, n = 3..6
Catalan Equation: x**a - y**b = 1 with x, y, a, b > 1 has only the solution 3**2 - 2**3 = 1 (Preda Mihailescu 2002); Pillai's conjecture predicts finitely many perfect powers differing by a fixed k, and the Beal conjecture claims A**x + B**y = C**z with x, y, z > 2 forces gcd(A, B, C) > 1
Fermat-Catalan Solutions: the only known coprime solutions of a**m + b**n = c**k with 1/m + 1/n + 1/k < 1 are 1 + 2**3 = 3**2, 2**5 + 7**2 = 3**4, 7**3 + 13**2 = 2**9, 2**7 + 17**3 = 71**2, 3**5 + 11**4 = 122**2, 17**7 + 76271**3 = 21063928**2, 1414**3 + 2213459**2 = 65**7, 9262**3 + 15312283**2 = 113**7, 43**8 + 96222**3 = 30042907**2, 33**8 + 1549034**2 = 15613**3 (machine-checked)
Ramanujan-Nagell Equation: x**2 + 7 = 2**n has exactly the solutions (x, n) = (1, 3), (3, 4), (5, 5), (11, 7), (181, 15) (Nagell 1948); the Brocard equation n! + 1 = m**2 is solved only by n = 4, 5, 7 for n <= 10**9 (machine-checked n <= 200)
Triangular and Square Numbers: the triangular numbers that are squares are 0, 1, 36, 1225, 41616, 1413721 (T_n = m**2 is equivalent to (2n+1)**2 - 8*m**2 = 1, the Pell equation x**2 - 8*y**2 = 1 with x = 2n + 1, y = m); the squares in the Fibonacci sequence are only 0, 1, 144 (Cohn 1964; machine-checked F_n < 10**15)

Pell Equation and Quadratic Diophantine Equations:
Pell Equation: x**2 - n*y**2 = 1 with n a positive nonsquare integer has infinitely many positive integer solutions generated by the fundamental solution (x_1, y_1) via x_k + y_k*sqrt(n) = (x_1 + y_1*sqrt(n))**k (Lagrange); for square n only the trivial solutions exist
Fundamental Solution From Continued Fractions: with sqrt(n) = [a_0; a_1, ..., a_l repeated] of period l, the fundamental solution is the convergent p_(l-1)/q_(l-1) if l is even and p_(2l-1)/q_(2l-1) if l is odd (machine-checked n < 200)
Negative Pell Equation: x**2 - n*y**2 = -1 is solvable iff the continued fraction period of sqrt(n) is odd; it needs n without a prime factor 3 mod 4 and 4 not dividing n, but this condition is not sufficient (n = 34, 146, 178, 194 fail with periods 4, 2, 6, 4); then the solutions are the odd powers of the fundamental solution
Solution Recurrences: if (x_1, y_1) is fundamental then x_(k+1) = x_1*x_k + n*y_1*y_k and y_(k+1) = x_1*y_k + y_1*x_k, equivalently x_(k+1) = 2*x_1*x_k - x_(k-1) (same for y_k), and x_k = T_k(x_1), y_k = y_1*U_(k-1)(x_1) with Chebyshev polynomials (machine-checked)
Size of the Fundamental Solution: it can be exponentially large in sqrt(n): n = 61 gives (1766319049, 226153980), n = 109 gives (158070671986249, 15140424455100), n = 181 gives (2469645423824185801, 183567298683461940) and n = 991 gives x = 379516400906811930638014896080, y = 12055735790331359447442538767; in general ln(x_1 + y_1*sqrt(n)) = O(sqrt(n)*ln n) (machine-checked values)
Archimedes Cattle Problem: reduces to the Pell equation t**2 - 4729494*u**2 = 1 with additional divisibility conditions; the smallest herd has 206545 digits (Amthor 1880) (standard value, not machine-checked)
Brahmagupta Composition: (x_1**2 - n*y_1**2)*(x_2**2 - n*y_2**2) = (x_1*x_2 + n*y_1*y_2)**2 - n*(x_1*y_2 + x_2*y_1)**2; composing solutions of x**2 - n*y**2 = k_1 and k_2 gives one for k_1*k_2; Brahmagupta found 1151**2 - 92*120**2 = 1 this way
Chakravala Method: Bhaskara II cyclic method starts from (a, b, k) with a**2 - n*b**2 = k and composes with (m, 1, m**2 - n), where m is chosen with k dividing a + b*m so that \|m**2 - n\| is minimal, giving (a, b, k) -> ((a*m + n*b)/\|k\|, (a + b*m)/\|k\|, (m**2 - n)/k), repeated until k = 1; it terminates for every nonsquare n and yields the fundamental solution (machine-checked n < 150)
Generalised Pell Equation: x**2 - n*y**2 = N has solutions in finitely many classes under the unit group, each class having a fundamental solution with y bounded by sqrt(\|N\|*(x_1 + 1)/(2*n)) (Nagell) for N > 0; they are found by the Lagrange-Matthews-Mollin method with \|N\| < sqrt(n)
Cost of the Pell Equation: the continued fraction period of sqrt(n) is O(sqrt(n)*ln n) so the regulator ln(x_1 + y_1*sqrt(n)) is O(sqrt(n)*ln n) and the solution has O(sqrt(n)*ln n) digits; its compact (product) representation is computable in O(n**(1/4 + eps)) steps (Lenstra, Buchmann), and in polynomial time on a quantum computer (Hallgren)
Quadratic Form Representation: an integer N is represented by a primitive form of discriminant D iff the congruence x**2 = D (mod 4N) has a solution compatible with the form; the number of representation classes is controlled by the class group of discriminant D and for D < 0 equals the class number h(D) of reduced forms
Reduced Forms and Class Numbers: positive definite forms a*x**2 + b*x*y + c*y**2 of discriminant D = b**2 - 4*a*c < 0 are reduced if abs(b) <= a <= c (and b >= 0 when a = abs(b) or a = c); each class contains exactly one reduced form, and h(-23) = 3, h(-47) = 5, h(-71) = 7, h(-79) = 5 (machine-checked)
Mordell Equation and Siegel Theorem: y**2 = x**3 + k has finitely many integer solutions for each k != 0 (Mordell), and every curve of genus >= 1 has finitely many integer points (Siegel); Faltings (1983) proved finitely many rational points on curves of genus >= 2
Thue Equations: F(x, y) = m with F a homogeneous irreducible polynomial of degree >= 3 has finitely many integer solutions (Thue 1909), effectively bounded by Baker's method on linear forms in logarithms
Hilbert Tenth Problem: no algorithm decides whether an arbitrary Diophantine equation has integer solutions (Matiyasevich 1970, building on Davis, Putnam and Robinson); universal Diophantine equations exist with 9 unknowns, and the Hasse principle holds for quadratic forms (Hasse-Minkowski) but fails for 3*x**3 + 4*y**3 + 5*z**3 = 0 (Selmer)
Legendre Theorem on Ternary Forms: for squarefree pairwise coprime a, b, c not all of the same sign, a*x**2 + b*y**2 + c*z**2 = 0 has a nontrivial integer solution iff -b*c, -c*a and -a*b are squares modulo a, b and c respectively (machine-checked small cases)

==================== CONTINUED FRACTIONS, FAREY SEQUENCES AND DIOPHANTINE APPROXIMATION ====================

Continued Fraction Expansions and Convergents:
Simple Continued Fraction: x = a_0 + 1/(a_1 + 1/(a_2 + ...)) = [a_0; a_1, a_2, ...] with a_0 in Z and a_i >= 1 integers for i >= 1; a rational number has exactly two finite expansions ([..., a_n] = [..., a_n - 1, 1]) and an irrational has a unique infinite one; the expansion is x = floor(x) then x_(k+1) = 1/(x_k - a_k)
Convergent Recurrence: p_k = a_k*p_(k-1) + p_(k-2), q_k = a_k*q_(k-1) + q_(k-2) with p_(-1) = 1, p_(-2) = 0, q_(-1) = 0, q_(-2) = 1; the convergent is p_k/q_k = [a_0; ..., a_k] and gcd(p_k, q_k) = 1 (machine-checked)
Convergent Determinant: p_k*q_(k-1) - p_(k-1)*q_k = (-1)**(k-1), hence consecutive convergents are Farey-like neighbours and p_k*q_(k-2) - p_(k-2)*q_k = (-1)**k*a_k
Convergent Ordering and Error: the even-indexed convergents increase to x and the odd-indexed decrease to x; 1/(q_k*(q_(k+1) + q_k)) < abs(x - p_k/q_k) < 1/(q_k*q_(k+1)) < 1/q_k**2 (machine-checked for pi and sqrt(7))
Growth of Denominators: q_k >= F_(k+1) (Fibonacci), equality for all a_i = 1, so q_k grows at least like phi**k with phi = (1 + sqrt(5))/2 and the convergent errors decrease geometrically; q_k <= prod (a_i + 1)
Best Approximation Property: each convergent p_k/q_k is a best approximation of the second kind, i.e. abs(q*x - p) > abs(q_k*x - p_k) for all 0 < q < q_(k+1) and (p, q) != (p_k, q_k) (Lagrange), and every best approximation of the second kind is a convergent
Legendre Theorem: if abs(x - p/q) < 1/(2*q**2) then p/q is a convergent of x (in lowest terms); the constant 1/2 cannot be improved
Semiconvergents: the intermediate fractions (p_(k-1) + t*p_k)/(q_(k-1) + t*q_k) for 0 < t < a_(k+1) are the best one-sided approximations (best of the first kind candidates); the full list of best approximations with denominator <= N is read from the convergents and semiconvergents
Hurwitz Theorem: for every irrational x there are infinitely many p/q with abs(x - p/q) < 1/(sqrt(5)*q**2), and sqrt(5) cannot be replaced by a larger constant (the golden ratio [1; 1, 1, ...] shows this); excluding equivalents of the golden ratio the constant improves to sqrt(8), then sqrt(221)/5, then sqrt(1517)/13 (the Markov-Lagrange spectrum)
Periodic Continued Fractions (Euler-Lagrange): the expansion of x is eventually periodic iff x is a quadratic irrational; it is purely periodic iff x is reduced (x > 1 and -1 < conjugate < 0, Galois); the expansion of sqrt(n) for nonsquare n is [a_0; a_1, ..., a_(l-1), 2*a_0 repeated] with palindromic a_1..a_(l-1) (machine-checked n < 300)
Algebraic Number Expansions: the continued fraction of a cubic or higher algebraic irrational is not known to be bounded or unbounded (no example proved), though Roth's theorem forbids a_k >> q_k**eps for algebraic irrationals; the expansions of e and tan(1) etc. follow patterns while pi is conjectured typical
Standard Expansions: phi = [1; 1, 1, ...], sqrt(2) = [1; 2, 2, ...], sqrt(3) = [1; 1, 2, 1, 2, ...], sqrt(5) = [2; 4, 4, ...], sqrt(7) = [2; 1, 1, 1, 4 repeated], e = [2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...], pi = [3; 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, 14, 2, 1, 1, 2, 2, 2, 2, 1, 84, ...] (machine-checked to 60 digits)
Euler Expansion of e: e = [2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] (the blocks 1, 2k, 1 for k = 1, 2, 3, ...) and e**(1/n) = [1; n-1, 1, 1, 3n-1, 1, 1, 5n-1, 1, 1, ...] (machine-checked to 40 digits for n = 2, 3, 4)
Gauss and Brouncker Fractions: tan x = x/(1 - x**2/(3 - x**2/(5 - x**2/(7 - ...)))) and pi/4 = 1/(1 + 1**2/(2 + 3**2/(2 + 5**2/(2 + 7**2/(2 + ...))))) (Brouncker), both generalised continued fractions converging; the Rogers-Ramanujan and Gauss hypergeometric fractions follow the same pattern (partial sums machine-checked)
Rational Approximations of Famous Constants: the convergents of pi are 3, 22/7, 333/106, 355/113, 103993/33102, 104348/33215, 208341/66317, 312689/99532; of e: 2, 3, 8/3, 11/4, 19/7, 87/32, 106/39, 193/71; of sqrt(2): 1, 3/2, 7/5, 17/12, 41/29, 99/70 (machine-checked); 355/113 has error 2.7*10**(-7) because the next quotient is 292
Khinchin Constant: for almost every real x the geometric mean (a_1*...*a_n)**(1/n) tends to K = 2.6854520010653064...; the arithmetic mean of the partial quotients diverges (almost surely) because the Gauss measure has infinite mean for a_i
Levy Constant: for almost every x, q_n**(1/n) tends to exp(pi**2/(12*ln 2)) = 3.2758229187...; equivalently ln(q_n)/n -> pi**2/(12*ln 2) = 1.1865691104..., and the error \|x - p_n/q_n\| behaves like exp(-pi**2*n/(6*ln 2)) (Levy-Khinchin)
Lochs Theorem: for almost every real x the first m decimal digits determine about 6*ln(2)*ln(10)/pi**2 * m = 0.9703*m partial quotients (Lochs 1964); equivalently each partial quotient carries about pi**2/(6*ln(2)*ln(10)) = 1.0306 = 2*log10(3.2758...) decimal digits of accuracy (machine-checked on a random rational), so the continued fraction is slightly more digit-efficient per symbol than decimal expansion
Gauss Map and Measure: the Gauss map T(x) = {1/x} on (0, 1) preserves the measure dx/((1 + x)*ln 2), is ergodic and mixing, and the partial quotient a_k = floor(1/T**(k-1)(x)) has stationary distribution P(a = k) = log2(1 + 1/(k*(k+2))) (Gauss-Kuzmin; the convergence rate is 0.3036630029...**n, Wirsing)
Continued Fractions of Rationals and Cost: the expansion of a/b is the quotient sequence of Euclid on (a, b); it costs O(len(a)*len(b)) bit operations naively and O(M(n)*log n) with the half-gcd; the number of quotients averages (12*ln 2/pi**2)*ln(b)
Gosper Continued Fraction Arithmetic: sums, products and quotients of continued fractions are computed lazily by maintaining a Moebius transformation (a*x + b)/(c*x + d) or a bilinear form, emitting a quotient when both ends agree, which gives exact real arithmetic on streams of partial quotients
Hirzebruch-Jung Negative Fractions: the negative continued fraction x = a_0 - 1/(a_1 - 1/(a_2 - ...)) with a_i >= 2 (i >= 1) expands every rational uniquely, e.g. 7/3 = 3 - 1/(2 - 1/2) = [3, 2, 2]**-, and appears in the resolution of cyclic quotient surface singularities (machine-checked)
Engel and Sylvester Expansions: x = 1/a_1 + 1/(a_1*a_2) + 1/(a_1*a_2*a_3) + ... with a_(i+1) >= a_i is the Engel expansion, and Sylvester's sequence 2, 3, 7, 43, 1807, 3263443 (a_(n+1) = a_n**2 - a_n + 1) satisfies sum_(n=1..N) 1/a_n = 1 - 1/(a_(N+1) - 1), the doubly exponential greedy Egyptian fraction expansion of 1 (machine-checked)
Minkowski Question Mark Function: ?([a_0; a_1, a_2, ...]) = a_0 + 2*sum_(k >= 1) (-1)**(k+1)*2**(-(a_1 + ... + a_k)); it is continuous and strictly increasing, maps rationals to dyadic rationals and quadratic irrationals to rationals, and is singular (derivative 0 almost everywhere)
Dirichlet Approximation Theorem: for every real x and integer N >= 1 there are integers p, q with 1 <= q <= N and abs(q*x - p) < 1/N; hence infinitely many p/q with abs(x - p/q) < 1/q**2 for irrational x (machine-checked)
Three Gap Theorem (Steinhaus-Sos-Swierczkowski): the points {n*alpha} for 0 <= n < N cut the circle into gaps of at most three distinct lengths, the largest being the sum of the other two when three occur (machine-checked); the gap lengths are read from the continued fraction of alpha
Badly Approximable Numbers: x is badly approximable (abs(x - p/q) > c/q**2 for some c > 0) iff its partial quotients are bounded; the set has measure zero but Hausdorff dimension 1, contains all quadratic irrationals, and Zaremba conjecture asks whether denominators q exist with all quotients <= 5 for every q
Khinchin Theorem on Approximation: for monotone psi the inequality abs(x - p/q) < psi(q)/q has infinitely many solutions for almost all x iff sum psi(q) diverges, and for almost no x if it converges (Khinchin 1926; Duffin-Schaeffer extends to non-monotone psi)
Liouville and Roth Theorems: for an algebraic irrational alpha of degree d, abs(alpha - p/q) > c(alpha)/q**d (Liouville) and for every eps > 0 abs(alpha - p/q) > c(alpha, eps)/q**(2+eps) (Thue-Siegel-Roth 1955, Fields Medal); the Liouville constant sum 10**(-k!) is transcendental
Uniform Distribution of Multiples: for irrational alpha the sequence {n*alpha} is equidistributed in [0, 1) (Weyl, Kronecker, Bohl-Sierpinski), with discrepancy D_N = O(log N/N) iff alpha has bounded partial quotients
Irrationality Measure Facts: mu(pi) <= 7.1032 (Zeilberger-Zudilin 2020), mu(e) = 2, mu(ln 2) <= 3.5745, mu(zeta(3)) <= 5.513; every algebraic irrational and almost all reals have measure 2; the Apery proof gives the irrationality of zeta(3)

Farey Sequences, Stern-Brocot and Calkin-Wilf Trees:
Farey Sequence: F_n is the increasing list of reduced fractions a/b in [0, 1] with b <= n; F_1 = 0/1, 1/1, F_2 = 0/1, 1/2, 1/1, F_3 = 0/1, 1/3, 1/2, 2/3, 1/1, F_5 = 0/1, 1/5, 1/4, 1/3, 2/5, 1/2, 3/5, 2/3, 3/4, 4/5, 1/1
Farey Length: \|F_n\| = 1 + sum_(k=1..n) phi(k) = 1 + Phi(n) = (3 + sum_(d=1..n) mu(d)*floor(n/d)**2)/2 ~ 3*n**2/pi**2; \|F_n\| for n = 1..10 is 2, 3, 5, 7, 11, 13, 19, 23, 29, 33 (machine-checked)
Farey Neighbours: consecutive terms a/b < c/d of F_n satisfy b*c - a*d = 1 and b + d > n; conversely any a/b < c/d with b*c - a*d = 1 and b + d > n are consecutive in F_n; the mediant (a + c)/(b + d) is the unique fraction of least denominator strictly between them and enters F_(b+d)
Farey Next-Term Formula: given consecutive terms a/b, c/d of F_n the next term is (k*c - a)/(k*d - b) with k = floor((n + b)/d), which generates F_n in O(\|F_n\|) operations with O(1) memory (machine-checked)
Farey Insertion: F_n is obtained from F_(n-1) by inserting the mediants a/b and c/d with b + d = n for adjacent terms, which are exactly the fractions k/n with gcd(k, n) = 1 (phi(n) of them)
Ford Circles: for each reduced a/b take the circle of radius 1/(2*b**2) tangent to the real axis at a/b; Ford circles of distinct fractions never overlap and the circles of Farey neighbours are tangent to each other
Farey Sunburst and Pick: the visible lattice points of the square of side 2n centred at the origin form a star polygon whose area is 4*\|F_n\| - 4 by Pick theorem, relating \|F_n\| to counting primitive lattice points (n = 6 gives 96 boundary points and area 48 = 4*\|F_6\| - 4 with \|F_6\| = 13)
Franel-Landau Theorem: with F_n = {gamma_0 < gamma_1 < ... < gamma_m}, the Riemann hypothesis is equivalent to sum_i abs(gamma_i - i/m) = O(n**(1/2 + eps)) for every eps > 0 (Franel 1924, Landau); the equivalent form uses sum (delta_i)**2 and the Mertens function
Stern-Brocot Tree: starting from 0/1 and 1/0 repeatedly insert the mediant (a + c)/(b + d) between neighbours; every positive rational appears exactly once, in lowest terms, and the left/right path to a/b is the continued fraction [a_0; a_1, ...] read as runs R**a_0 L**a_1 ... (machine-checked); denominators are Farey neighbours
Calkin-Wilf Tree: the root 1/1 has children a/(a + b) (left) and (a + b)/b (right) of a/b; breadth-first order enumerates every positive rational once, and the n-th term is s(n)/s(n+1) with s the Stern diatomic sequence (machine-checked)
Stern Diatomic Sequence: s(0) = 0, s(1) = 1, s(2n) = s(n), s(2n+1) = s(n) + s(n+1), giving 0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, 1, 5, ...; s(n) counts hyperbinary representations of n - 1; gcd(s(n), s(n+1)) = 1 and the maximum of s on [2**k, 2**(k+1)] is F_(k+2) (machine-checked)
Rational Reconstruction: given u mod m with u = a/b, abs(a) <= A, 0 < b <= B and 2*A*B < m, a/b is recovered uniquely by running the extended Euclidean algorithm on (m, u) and stopping when the remainder drops below A (Wang), used in modular linear algebra and p-adic lifting (machine-checked)

==================== GAUSSIAN AND EISENSTEIN INTEGERS, QUADRATIC INTEGER RINGS AND P-ADIC VALUATIONS ====================

Gaussian Integers Z[i]:
Gaussian Integer Ring: Z[i] = {a + b*i} with norm N(a + b*i) = a**2 + b**2 multiplicative, units 1, -1, i, -i (norm 1); Z[i] is a Euclidean domain, hence a PID and UFD
Gaussian Division: for alpha, beta != 0 let q be the Gaussian integer nearest to alpha/beta (round both coordinates); the remainder alpha - q*beta has norm at most N(beta)/2, so Euclid's algorithm terminates in O(log N(beta)) steps (machine-checked)
Gaussian Primes: the primes of Z[i] up to units are 1 + i (norm 2), the rational primes p = 3 (mod 4) (inert, norm p**2), and the factors a +- b*i of p = a**2 + b**2 for p = 1 (mod 4) (split, norm p); a + b*i is prime iff N is prime, or one of a, b is 0 and the other is +-p with p = 3 (mod 4)
Splitting of Rational Primes in Z[i]: p = 2 ramifies as -i*(1 + i)**2, p = 1 (mod 4) splits as pi*conj(pi), and p = 3 (mod 4) stays prime; this is the Fermat two-square theorem in ring-theoretic form (machine-checked p < 500)
Number of Gaussian Primes: the number of Gaussian primes of norm <= x (counted up to associates) is ~ x/ln x (Hecke, prime ideal theorem for Q(i)); the Gaussian moat problem (can one walk to infinity on Gaussian primes with bounded steps) is open
Sum of Two Squares via Gaussian Integers: gcd(p, t + i) in Z[i] with t**2 = -1 (mod p) yields a + b*i of norm p; Hermite-Serret-Cornacchia: run Euclid on (p, t) and take the first two remainders below sqrt(p) as (a, b), with cost O(log**2 p) after finding t (machine-checked p < 2000)
Cornacchia Algorithm: to solve x**2 + d*y**2 = m (1 <= d < m, gcd(d, m) = 1) take r_0 with r_0**2 = -d (mod m), replaced by m - r_0 if it exceeds m/2, run Euclid on (m, r_0) until the first remainder r_k < sqrt(m), and then x = r_k if (m - r_k**2)/d is a perfect square y**2; it finds the primitive solutions in O(log**2 m) after one square root (example x**2 + 6y**2 = 103 gives (7, 3); machine-checked)
Factoring in Z[i]: factor the norm N(alpha) in Z, then for each rational prime p = 1 (mod 4) dividing N use gcd(alpha, a + b*i) with p = a**2 + b**2; factoring in Z[i] and factoring in Z are polynomial-time equivalent given the sum-of-two-squares decomposition
Residue Rings of Z[i]: Z[i]/(pi) = F_p for pi of norm p, F_(p**2) for p = 3 (mod 4), and F_2 for 1 + i; Z[i]/(n) has n**2 elements and its unit group has order n**2*prod(1 - 1/N(pi)) over prime ideals dividing n
Eisenstein Integers Z[w]: Z[w] = {a + b*w} with w = (-1 + sqrt(-3))/2, norm N = a**2 - a*b + b**2, six units +-1, +-w, +-w**2, Euclidean with nearest-lattice-point division giving remainder norm <= N(beta)/3
Eisenstein Primes: sqrt(-3) (norm 3) is ramified, rational primes p = 2 (mod 3) stay prime (norm p**2), and primes p = 1 (mod 3) split into two Eisenstein primes of norm p (p = a**2 - a*b + b**2)
Loschian Numbers: the integers a**2 - a*b + b**2 are those whose primes p = 2 (mod 3) have even exponent: 0, 1, 3, 4, 7, 9, 12, 13, 16, 19, 21, 25, 27, 28, 31, 36, 37, 39, 43, 48, 49; the number of representations is 6*sum_(d \| n) chi_(-3)(d) with chi_(-3)(d) = (d/3) (machine-checked)
Cubic Fermat Case via Eisenstein Integers: x**3 + y**3 = z**3 has no nontrivial integer solutions (Euler 1770, Fermat descent in Z[w] where x**3 + y**3 = (x+y)(x+w*y)(x+w**2*y)); the same descent in Z[i] proves x**4 + y**4 = z**2 impossible
Norm-Euclidean Imaginary Quadratic Rings: the ring of integers of Q(sqrt(-d)) is norm-Euclidean exactly for d = 1, 2, 3, 7, 11; it is a PID (class number 1) exactly for d = 1, 2, 3, 7, 11, 19, 43, 67, 163; the ring for d = 19 is Euclidean for a non-norm function (Motzkin)
Failure of Unique Factorisation: in Z[sqrt(-5)], 6 = 2*3 = (1 + sqrt(-5))*(1 - sqrt(-5)) with all four factors irreducible and non-associated, class number h(-20) = 2; Kummer ideal numbers (Dedekind ideals) restore unique factorisation of ideals
Real Quadratic Integer Rings: Z[sqrt(d)] (d = 2, 3 mod 4) or Z[(1+sqrt(d))/2] (d = 1 mod 4) has infinite unit group Z x {+-1} generated by the fundamental unit, the Pell solution; Gauss class number conjecture says infinitely many real quadratic fields have class number 1 (open)
Dirichlet Unit Theorem for Quadratic Fields: the unit group of an imaginary quadratic field is finite (order 2, 4, or 6) and of a real quadratic field is {+-1} x Z, with regulator R = ln(epsilon) and class number formula h*R = sqrt(D)*L(1, chi_D)/2 (machine-checked for D = 5, 8, 12, 13)
Ideal Norm and Splitting: the norm of an ideal is multiplicative, an ideal of norm p is prime, and a rational prime p splits, is inert or ramifies in Q(sqrt(D)) according to the Kronecker symbol (D/p) = 1, -1 or 0; the Dedekind zeta function factors as zeta(s)*L(s, chi_D)
Hurwitz Quaternions: the ring of integer quaternions with all integer or all half-integer coordinates has 24 units, is norm-Euclidean, and gives Lagrange four-square theorem and r_4(n) = 24*sigma(odd part of n) for even n (see the discrete algebraic structures catalog for quaternion arithmetic)

p-adic Valuations and Local Fields:
p-adic Valuation: v_p(n) is the exponent of the prime p in n (v_p(0) = infinity), v_p(a*b) = v_p(a) + v_p(b), v_p(a + b) >= min(v_p(a), v_p(b)) with equality when the valuations differ; extended to Q by v_p(a/b) = v_p(a) - v_p(b)
p-adic Absolute Value: \|x\|_p = p**(-v_p(x)) is an ultrametric absolute value, \|x + y\|_p <= max(\|x\|_p, \|y\|_p); every ball is closed and open, every point of a ball is a centre, and two balls are nested or disjoint
Ostrowski Theorem: every nontrivial absolute value on Q is equivalent to the ordinary absolute value or to \|.\|_p for a unique prime p; with the product formula prod_v \|x\|_v = 1 for x in Q* (all primes and the real place) (machine-checked)
p-adic Integers: Z_p = lim Z/p**n Z consists of series sum_(i >= 0) a_i*p**i with digits 0 <= a_i < p; it is compact, a DVR with uniformiser p, and Q_p = Z_p[1/p]; rational numbers have eventually periodic expansions, e.g. -1 = (p-1) + (p-1)*p + (p-1)*p**2 + ... and 1/(1 - p) = sum p**i
Squares in Q_p: a nonzero x = p**(2k)*u (odd p) is a square in Q_p iff its valuation is even and u is a quadratic residue modulo p; for p = 2 iff v_2(x) is even and u = 1 (mod 8); -1 is a square in Q_p iff p = 1 (mod 4) (machine-checked)
Kummer Theorem: v_p(C(n, k)) equals the number of carries when adding k and n - k in base p; hence C(n, k) is odd iff the binary digits of k are a subset of those of n (Lucas), and v_2(C(2n, n)) = s_2(n) the number of ones (machine-checked n < 300)
Newton Polygon: the p-adic valuations of the roots of f(x) = sum a_i*x**i are the negatives of the slopes of the lower convex hull of the points (i, v_p(a_i)), with multiplicity equal to the horizontal length of each segment; it gives irreducibility criteria (Eisenstein, Dumas)
Eisenstein Irreducibility Criterion: if a prime p divides a_0, ..., a_(n-1) of f = sum a_i*x**i but not a_n and p**2 does not divide a_0 then f is irreducible over Q (and over Q_p); example x**4 + 1 is irreducible over Q though it factors modulo every prime
Local-Global Principle: a quadratic form over Q represents zero iff it does over R and every Q_p (Hasse-Minkowski); the Hilbert symbols satisfy prod_v (a, b)_v = 1 and are computed from Legendre symbols and a mod 8 condition at p = 2
p-adic Logarithm and Exponential: log_p(1 + x) = sum (-1)**(k+1)*x**k/k converges for \|x\|_p < 1 and exp_p(x) = sum x**k/k! converges for \|x\|_p < p**(-1/(p-1)); the Teichmuller lift omega(a) = lim a**(p**n) splits Z_p* = mu_(p-1) x (1 + pZ_p)
p-adic Digits of Rationals: a/b with p not dividing b has a purely periodic p-adic expansion when -1 < a/b < 0 and an eventually periodic one otherwise, with period equal to the order of p modulo b (machine-checked)
Mahler and Kummer Congruences: the Kummer congruence B_m/m = B_n/n (mod p) for m = n (mod p-1) and p-1 not dividing m is the p-adic continuity of the zeta values, and the von Staudt-Clausen theorem B_2n + sum_(p-1 \| 2n) 1/p is an integer fixes the denominators of Bernoulli numbers
Local Densities and Hensel: if every root of f modulo p is simple then the number of roots of f modulo p**k equals the number modulo p for all k; the proportion of squares among the p-adic units of Z_p is 1/2 for odd p (so the measure of unit squares is (p-1)/(2p)) (machine-checked)

==================== DISCRETE LOGARITHM ALGORITHMS AND THEIR COMPLEXITIES ====================

Generic Group Algorithms:
Discrete Logarithm Problem: given a group G, g in G of order n and h in <g>, find x in [0, n) with g**x = h; computing g**x costs O(log x) group operations while the inverse is believed hard in suitable groups; (Z/nZ, +) is trivial by the extended Euclidean algorithm
Generic Lower Bound: any algorithm that uses only group operations and equality tests needs Omega(sqrt(p)) operations to solve the discrete logarithm in a group of prime order p (Shoup 1997, Nechaev), matched by baby-step giant-step and Pollard rho
Baby-Step Giant-Step: with m = ceil(sqrt(n)) store the m baby steps g**j in a hash table, then test h*(g**(-m))**i for i = 0..m-1 for a collision; time O(sqrt(n)) group operations and O(sqrt(n)) memory, or time O(n/m) with memory m for a smaller table (machine-checked)
Pollard Rho for Logarithms: iterate a pseudorandom map on triples x = g**a*h**b partitioned into three classes (multiply by h, square, multiply by g) and detect a collision g**a*h**b = g**a'*h**b' by Floyd or Brent; then (b' - b)*x = a - a' (mod n); expected sqrt(pi*n/2) steps with O(1) memory (machine-checked)
Parallel Collision Search: van Oorschot-Wiener distinguished-point walks let m processors find a logarithm in about sqrt(pi*n/2)/m wall-clock steps each, communicating only distinguished points; equivalence classes (negation map) shorten elliptic-curve searches by sqrt(2)
Pollard Kangaroo (Lambda) Method: if x is known to lie in an interval of width w, a tame and a wild kangaroo with jumps of mean size about sqrt(w)/2 collide after O(sqrt(w)) steps and O(log w) memory, so a bounded-exponent logarithm costs the square root of the range, not the group order
Pohlig-Hellman Algorithm: for group order n = prod p_i**e_i solve x modulo each p_i**e_i by lifting digit by digit with e_i logarithms in the subgroup of order p_i (each O(sqrt(p_i)) by BSGS or rho) and combine by CRT; total O(sum e_i*(ln n + sqrt(p_i))) group operations, so only the largest prime factor of n matters (machine-checked)
Smooth Group Orders: if n is B-smooth the logarithm costs about O(sqrt(B)*log n) group operations; Diffie-Hellman groups use a prime p with p - 1 = 2*q (safe prime) or a subgroup of large prime order q to force sqrt(q) cost
Silver-Pohlig-Hellman With Multiplicities: the cost for a prime power p**e in the group order is O(e*sqrt(p)) rather than O(sqrt(p**e)) (BSGS on the whole prime-power subgroup), which is why prime-power orders are no safer than prime orders for the same largest prime
Discrete Logarithm Modulo Prime Powers: in (Z/p**kZ)* the logarithm reduces to (Z/pZ)* by the p-adic logarithm in polynomial time (the group is cyclic of order p**(k-1)*(p-1), its Sylow p-part is cyclic and 1 + pZ is identified with pZ by log_p); modulo 2**k use the structure C_2 x C_(2**(k-2)) with generators -1 and 5
Index Calculus for Z/pZ: choose a factor base of the first r primes, collect relations g**k = prod q_i**e_i (mod p), solve the linear system modulo p - 1 for log q_i, then find s with h*g**s smooth; heuristic cost L_p[1/2, sqrt(2)] with a factor base of size L_p[1/2, 1/sqrt(2)] (machine-checked small p)
Number Field Sieve for Discrete Logarithms: for prime fields F_p the NFS-DL has heuristic cost L_p[1/3, (64/9)**(1/3)] = L_p[1/3, 1.9230], with an expensive precomputation (factor base logarithms) and cheap individual logarithms (descent); the special NFS has constant (32/9)**(1/3)
Function Field Sieve and Small Characteristic: for F_(p**n) with p small relative to n the FFS has cost L_q[1/3, (32/9)**(1/3)] = L_q[1/3, 1.5263] and Joux (2013) reduced it to L_q[1/4 + eps, c] and then quasi-polynomial time (Barbulescu-Gaudry-Joux-Thome), so small-characteristic fields and pairings over them are insecure
Discrete Logarithm Records: a 795-bit prime-field logarithm was computed in December 2019 (DLP-240, with the factoring of RSA-240) at a cost of about 3100 core-years, and the prime-field index-calculus cost parallels NFS factoring of an integer of the same size (standard record values, not machine-checked)
Elliptic Curve Discrete Logarithm: no subexponential algorithm is known for generic prime-field curves, so the best attacks are Pollard rho at about sqrt(pi*n/4) steps with the negation map; MOV and Frey-Ruck reduce the problem to F_(q**k)* when the embedding degree k is small, and the Smart-Satoh-Araki attack solves anomalous curves (#E(F_p) = p) in polynomial time
Quantum Discrete Logarithm: Shor's algorithm computes discrete logarithms in any cyclic group with efficiently computable group law in polynomial time (O(log**3 n) gates) with two quantum Fourier transforms over Z/n, breaking finite-field and elliptic-curve Diffie-Hellman on a quantum computer
Double Discrete Logarithm and Pairing Inversion: the Diffie-Hellman problems (CDH, DDH) are no harder than the discrete logarithm; in groups with a bilinear pairing DDH is easy, and the relation between CDH and DLP is established under smoothness conditions by Maurer-Wolf (see the coding and cryptography catalog)

Lattice Reduction:
Lattice and Determinant: a lattice L(B) = {sum x_i*b_i: x_i in Z} for linearly independent b_i in R**n has determinant det L = sqrt(det(B*B**T)) (the covolume, independent of the basis up to unimodular change); Hadamard inequality det L <= prod \|\|b_i\|\| with equality iff the basis is orthogonal
Successive Minima and Minkowski: lambda_1(L) <= sqrt(n)*det(L)**(1/n) (Minkowski's first theorem via the convex body theorem), lambda_1*...*lambda_n <= 2**n*det(L)/V_n (second theorem) with V_n the volume of the unit ball; the Hermite constant gamma_n satisfies lambda_1**2 <= gamma_n*det(L)**(2/n)
Hermite Constants: gamma_2 = 2/sqrt(3), gamma_3 = 2**(1/3), gamma_4 = sqrt(2), gamma_5 = 8**(1/5), gamma_6 = (64/3)**(1/6), gamma_7 = 64**(1/7), gamma_8 = 2, gamma_24 = 4 (Leech lattice) are the only known exact values (n = 1..8 and 24); the lattices attaining them are A_2, A_3 (fcc), D_4, D_5, E_6, E_7, E_8, Leech
Gaussian Heuristic: for a random lattice the shortest vector has length about sqrt(n/(2*pi*e))*det(L)**(1/n) (i.e. the radius of a ball of volume det L), which predicts the unique-SVP gap and the root-Hermite factors in cryptanalysis
Gram-Schmidt Orthogonalisation: b*_i = b_i - sum_(j < i) mu_ij*b*_j with mu_ij = <b_i, b*_j>/<b*_j, b*_j>; det L = prod \|\|b*_i\|\|, \|\|b*_i\|\| <= \|\|b_i\|\|, and the shortest vector satisfies lambda_1 >= min \|\|b*_i\|\|
Lagrange-Gauss Reduction: in dimension 2 repeatedly replace b_2 by b_2 - round(mu)*b_1 and swap while \|\|b_2\|\| < \|\|b_1\|\|; it terminates after O(log B) steps with a basis whose first vector is a shortest vector and the second achieves lambda_2 (machine-checked)
LLL-Reduced Basis: a basis is delta-LLL-reduced (1/4 < delta < 1) if it is size-reduced (abs(mu_ij) <= 1/2 for j < i) and satisfies the Lovasz condition delta*\|\|b*_(k-1)\|\|**2 <= \|\|b*_k\|\|**2 + mu_(k,k-1)**2*\|\|b*_(k-1)\|\|**2 (machine-checked on random bases)
LLL Quality Guarantees: with delta = 3/4 an LLL-reduced basis has \|\|b_1\|\| <= 2**((n-1)/2)*lambda_1(L), \|\|b_1\|\| <= 2**((n-1)/4)*det(L)**(1/n), and prod \|\|b_i\|\| <= 2**(n*(n-1)/4)*det(L); for general delta the factor is (2/sqrt(4*delta - 1))**(n-1) (machine-checked in dimension up to 5)
LLL Complexity: each swap decreases the potential D = prod_i \|\|b*_i\|\|**(2*(n-i)) by the factor delta, giving O(n**2*log B) swaps; for d vectors in Z**n of Euclidean length at most B the running time is O(d**5*n*log**3 B) bit operations, and floating-point variants (L2 of Nguyen-Stehle, fplll) reach O(d**4*(d + log B)*log B) with controlled precision
Block Korkine-Zolotarev: BKZ with block size beta calls an SVP oracle (enumeration or sieving) on projected sublattices of dimension beta; it achieves approximation factor about gamma_beta**((n-1)/(beta-1)) and root-Hermite factors about 1.0219 (LLL), 1.0128 (BKZ-20) and 1.0109 (BKZ-28) in practice (Gama-Nguyen), the best time-quality trade-off known
SVP and CVP Hardness: exact SVP is NP-hard under randomised reductions in the Euclidean norm (Ajtai 1998, Micciancio 2001), CVP is NP-hard; the best exact algorithms are enumeration (Kannan, n**(n/(2e)) up to polynomial factors) and sieving with 2**(0.292*n + o(1)) time and 2**(0.2075*n) space (Becker-Ducas-Gama-Laarhoven)
Babai Nearest Plane: after LLL reduction the nearest plane algorithm solves CVP within a factor 2**(n/2) in polynomial time, and rounding gives (1 + 2*n*(9/2)**(n/2)); both are the first step of most lattice attacks (embedding technique reduces LWE or knapsack to unique SVP)
Integer Relations by LLL: to find integers a_i with sum a_i*x_i = 0 for reals x_i, reduce the basis of rows (e_i, round(C*x_i)) with large C; the first reduced vector gives a relation (sqrt(2) + sqrt(3) has minimal polynomial x**4 - 10*x**2 + 1, recovered from the powers 1, ..., x**4; machine-checked); PSLQ is the alternative with explicit bounds
Subset-Sum and Knapsack Lattice Attacks: low-density subset sums (density d = n/log2(max a_i)) are solved by LLL for d < 0.6463 (Lagarias-Odlyzko) and for d < 0.9408 with the improved lattice (Coster-Joux-LaMacchia-Odlyzko-Schnorr-Stern), breaking Merkle-Hellman and most early knapsack cryptosystems
Coppersmith Small Roots: given monic f of degree d modulo N and an unknown root x_0 with abs(x_0) < N**(1/d - eps), LLL on a lattice of shifts x**i*f**j finds x_0 in time polynomial in log N and 1/eps; applications are stereotyped-message RSA, partial factoring (half the bits of p) and RSA with small public exponent
RSA Small Private Exponent Attacks: Wiener (1990) recovers d < N**(1/4)/3 from the continued fraction convergents of e/N, and Boneh-Durfee (1999) extends this to d < N**0.292 by Coppersmith's method; both are lattice or continued-fraction applications on RSA moduli
Factoring Polynomials Over Q: the Lenstra-Lenstra-Lovasz algorithm factors f in Z[x] in polynomial time by Hensel-lifting a factorisation modulo p to a precision p**k and finding the short vector in a lattice of candidate factors; practical van Hoeij variants use the knapsack-style lattice and avoid the exponential combinatorial recombination
Simultaneous Diophantine Approximation: for reals alpha_1..alpha_n and epsilon in (0, 1) LLL finds an integer q <= 2**(n(n+3)/4)*epsilon**(-n) with \|\|q*alpha_i\|\| <= epsilon for all i in polynomial time, versus the existence bound q <= epsilon**(-n) of Dirichlet
Hermite and Smith Normal Forms: every integer matrix has a unique row-style Hermite normal form (upper triangular with reduced columns) under unimodular left multiplication and a Smith normal form diag(d_1 \| d_2 \| ... \| d_r) under two-sided multiplication; both are computed in polynomial time with entry growth controlled by modular methods (Kannan-Bachem, Storjohann)

==================== ADDITIVE COMBINATORICS: SUMSETS, ARITHMETIC PROGRESSIONS, SIDON AND SUM-FREE SETS ====================

Sumsets and Small Doubling:
Sumset Lower Bound in Z: for finite nonempty A, B in Z, \|A + B\| >= \|A\| + \|B\| - 1 with equality iff A and B are arithmetic progressions with the same common difference (or one is a singleton); in particular \|A + A\| >= 2\|A\| - 1 (machine-checked for subsets of [0, 9])
Cauchy-Davenport Theorem: for a prime p and nonempty A, B in Z/pZ, \|A + B\| >= min(p, \|A\| + \|B\| - 1); the polynomial-method proof (Alon-Nathanson-Ruzsa) and Davenport's transform both give it; machine-checked for all subsets of Z/5 and Z/7 and random subsets of Z/11
Vosper Theorem: if A, B in Z/pZ with \|A\|, \|B\| >= 2 and \|A + B\| = \|A\| + \|B\| - 1 <= p - 2 then A and B are arithmetic progressions with the same difference; Vosper's theorem is the inverse theorem for equality in Cauchy-Davenport (machine-checked Z/7)
Kneser Theorem: for finite A, B in an abelian group G, with H = Stab(A + B) the stabiliser, \|A + B\| >= \|A + H\| + \|B + H\| - \|H\|; it generalises Cauchy-Davenport to all abelian groups and shows that small sumsets are unions of cosets (machine-checked on Z/12)
Chowla and Kemperman Variants: for A, B in Z/nZ with 0 in B and gcd(b, n) = 1 for every nonzero b in B, \|A + B\| >= min(n, \|A\| + \|B\| - 1) (Chowla 1935); Kemperman structure theory describes all critical pairs \|A + B\| = \|A\| + \|B\| - 1 in an arbitrary abelian group
Erdos-Heilbronn Conjecture: for a prime p and A in Z/pZ the restricted sumset A+^A = {a + a': a != a'} has size at least min(p, 2\|A\| - 3) (Dias da Silva-Hamidoune 1994 via exterior algebra; Alon-Nathanson-Ruzsa by the polynomial method) (machine-checked p = 11)
Freiman 3k-4 Theorem: if A in Z has \|A + A\| <= 3\|A\| - 4 then A is contained in an arithmetic progression (with common difference the gcd of the differences of A) of length at most \|A + A\| - \|A\| + 1; the bound 3k - 4 is sharp (A = {0, 1, ..., k-2} union {a large element}) (machine-checked on random sets)
Freiman Theorem: a finite set A in Z with \|A + A\| <= K\|A\| is contained in a generalised arithmetic progression of dimension at most d(K) and size at most f(K)*\|A\| (Freiman 1964, Ruzsa 1994; Chang polynomial in K for d, Sanders quasi-polynomial for the size); the converse \|P + P\| <= 2**d*\|P\| holds for a d-dimensional GAP
Ruzsa Triangle Inequality: \|A\|*\|B - C\| <= \|A - B\|*\|A - C\| for finite sets in an abelian group; consequently the doubling-type quantities sigma[A] and the Ruzsa distance d(A, B) = log(\|A - B\|/sqrt(\|A\|\|B\|)) satisfy the triangle inequality (machine-checked random sets)
Plunnecke-Ruzsa Inequality: if \|A + B\| <= K*\|A\| then \|hB - kB\| <= K**(h+k)*\|A\| for all h, k >= 0; the sumset of a set with small doubling has controlled iterated sumsets (graph-theoretic proof of Petridis)
Ruzsa Covering and Modeling Lemmas: if \|A + S\| <= K\|S\| there is T in A with \|T\| <= K and A in T + S - S (Ruzsa covering); a set A in Z with \|A + A\| small is Freiman-isomorphic to a dense subset of Z/N (Ruzsa modeling), the two tools used in Freiman's theorem
Balog-Szemeredi-Gowers Theorem: if A, B in an abelian group have additive energy E(A, B) >= \|A\|**(3/2)*\|B\|**(3/2)/K then there are A' in A and B' in B with \|A'\| >= \|A\|/K**C, \|B'\| >= \|B\|/K**C and \|A' + B'\| <= K**C*(\|A\|\|B\|)**(1/2); it converts large energy into small doubling with polynomial loss
Additive Energy: E(A) = #{(a, b, c, d) in A**4: a + b = c + d} = sum_x r(x)**2 >= \|A\|**4/\|A + A\| (Cauchy-Schwarz) with equality iff r is constant on A + A, and \|A\|**2 <= E(A) <= \|A\|**3 (machine-checked)
Polynomial Freiman-Ruzsa (Marton) Conjecture: if \|A + A\| <= K\|A\| in F_2**n then A is covered by at most 2K**C cosets of a subgroup of size at most \|A\|; proved by Gowers-Green-Manners-Tao (2023, arXiv 2311.05762) in characteristic 2 with C = 12 and extended to odd characteristic, the first polynomial bound in a family of groups

Arithmetic Progressions and Ramsey-Type Theorems:
Van der Waerden Theorem: for all r, k there is N = W(r, k) such that every r-colouring of {1, ..., N} contains a monochromatic k-term arithmetic progression (1927); the original proof gives Ackermann-type bounds, Shelah (1988) proved a primitive recursive bound, and Gowers (2001) W(r, k) <= 2**2**r**2**2**(k+9)
Van der Waerden Numbers: W(2, 3) = 9, W(2, 4) = 35, W(2, 5) = 178, W(2, 6) = 1132, W(3, 3) = 27, W(3, 4) = 293, W(4, 3) = 76 (SAT-based computations, W(2,3), W(2,4) and W(3,3) machine-checked); W(2, k) > 2**k/k**eps for large k (Berlekamp: W(2, p+1) > p*2**p for prime p)
Schur Theorem: every r-colouring of {1, ..., S(r)} contains a monochromatic solution of x + y = z, with S(1) = 2, S(2) = 5, S(3) = 14, S(4) = 45, S(5) = 160 (Heule 2017); S(1), S(2), S(3) are machine-checked, and the weak Schur numbers (x != y) are WS(1) = 2, WS(2) = 8, WS(3) = 23, WS(4) = 66, WS(5) = 196
Rado Theorem: a linear homogeneous system A*x = 0 is partition regular over the positive integers iff it satisfies the columns condition (Rado 1933); a single equation sum a_i*x_i = 0 is partition regular iff some nonempty subset of the a_i sums to 0; van der Waerden and Schur follow
Hales-Jewett Theorem: for every k, r there is n such that every r-colouring of [k]**n contains a monochromatic combinatorial line (Hales-Jewett 1963); it implies van der Waerden's theorem by x -> x_1 + ... + x_n (a combinatorial line with wildcard set S becomes a k-term progression of difference \|S\|), and the density version DHJ(k) is the Furstenberg-Katznelson theorem
Szemeredi Theorem: every subset of N with positive upper density contains arbitrarily long arithmetic progressions (Szemeredi 1975; Furstenberg ergodic proof 1977; Gowers 2001 Fourier-analytic quantitative proof); equivalently r_k(N) = o(N) with r_k(N) the largest k-AP-free subset size of [N]
Roth Theorem: r_3(N) = o(N), i.e. a positive density subset of N contains a 3-term AP (Roth 1953 by the circle method and density increment, giving O(N/log log N)); Heath-Brown and Szemeredi, Bourgain, Sanders gave stronger bounds
Bounds for r_3(N): O'Bryant gives r_3(N) >= N*2**(-sqrt(8*log2 N) + ...) (Behrend construction), and Bloom-Sisask (2020) r_3(N) << N/(log N)**(1 + c); Kelley-Meka (2023, arXiv 2302.05537) proved r_3(N) <= N*exp(-c*(log N)**(1/12)) and Bloom-Sisask improved the exponent to 1/9; Behrend lower bound N*exp(-c*sqrt(log N))
Values of r_3(N): the largest 3-AP-free subset of [N] has size 1, 2, 2, 3, 4, 4, 4, 4, 5, 5, 6, 6, 7, 8, 8, 8, 8, 8, 8, 9, 9 for N = 1..21 (machine-checked); the growth is slower than any N/(log N)**c would suggest for small N
Bounds for r_k(N): Gowers: r_k(N) <= N*(log log N)**(-c_k) with c_k = 2**(-2**(k+9)); Green-Tao: r_4(N) << N/(log N)**c; Leng-Sah-Sawhney (2024, arXiv 2402.17995): r_k(N) << N*exp(-(log log N)**c_k) for every k >= 5
Corners Theorem: every dense subset of [N]**2 contains a corner {(x, y), (x + d, y), (x, y + d)} with d != 0 (Ajtai-Szemeredi 1974), which implies Roth's theorem; the multidimensional Szemeredi theorem is Furstenberg-Katznelson (1978)
Polynomial Szemeredi and Sarkozy-Furstenberg: a positive density subset of N contains two elements differing by a perfect square (Sarkozy, Furstenberg 1977), and more generally x, x + P(d) for every integer polynomial P with P(0) = 0 (Bergelson-Leibman for polynomial progressions)
Erdos Conjecture on Arithmetic Progressions: if A in N has sum_(a in A) 1/a = infinity then A contains arbitrarily long arithmetic progressions; open for every length k >= 3 in full generality, the case k = 3 for sets with sum 1/a divergent is Bloom-Sisask (2020)
Green-Tao Theorem: the primes contain arbitrarily long arithmetic progressions (2004), via Szemeredi's theorem, a transference principle to pseudorandom majorants (Goldston-Yildirim sieve weights) and the dense model theorem; the longest known has 27 terms and the asymptotic number of k-APs of primes up to N is ~ C_k*N**2/(log N)**k
Gowers Uniformity Norms: for f: Z/N -> C the U**k norm is built from the multiplicative structure of k-dimensional cubes, \|\|f\|\|_(U**2) = (sum abs(f^(xi))**4)**(1/4), and the inverse theorem (Green-Tao-Ziegler) says a function with large U**(k+1) norm correlates with a degree-k nilsequence; k-AP counts are controlled by \|\|.\|\|_(U**(k-1))
Roth Theorem in Finite Fields: a subset of F_3**n with no solution of x + y + z = 0 (a cap set, no three collinear points) has size at most 2.756**n (Ellenberg-Gijswijt 2016 via the polynomial method); the best lower bound is 2.2202**n; the maximum cap set sizes are 2, 4, 9, 20, 45, 112 for n = 1..6 (n <= 3 machine-checked)
Zero-Sum Theorems: Erdos-Ginzburg-Ziv: among any 2n - 1 integers there are n whose sum is divisible by n (sharp: n - 1 zeros and n - 1 ones); Davenport constant D(Z/nZ) = n and D(Z/nZ x Z/nZ) = 2n - 1 (Olson); Chevalley-Warning: p-adic degree conditions force zero solutions mod p (machine-checked EGZ for n <= 5)

Sidon Sets, Bases and Sum-Free Sets:
Sidon Set: A is a Sidon set (B_2 set) if all sums a + b with a <= b are distinct, equivalently all nonzero differences are distinct; the largest Sidon subset of [N] has size N**(1/2) + O(N**(1/4)) (Erdos-Turan 1941, Lindstrom: at most N**(1/2) + N**(1/4) + 1)
Singer Perfect Difference Sets: for a prime power q the set of q + 1 residues modulo q**2 + q + 1 forming a perfect difference set (every nonzero residue is a difference exactly once), e.g. {0, 1, 3} modulo 7 and {0, 1, 3, 9} modulo 13; it gives Sidon sets of size about sqrt(N) in [N] (machine-checked q = 2, 3, 4, 5)
Bose-Chowla and Golomb Rulers: a Sidon set of size q in Z/(q**2 - 1)Z exists for every prime power q (Bose-Chowla); the optimal Golomb rulers (Sidon sets with minimal length) have lengths 0, 1, 3, 6, 11, 17, 25, 34, 44, 55, 72, 85, 106, 127 for n = 1..14 marks (n <= 9 machine-checked)
Additive Bases and Erdos-Turan: A in N is a basis of order h if h*A = N_0; the Erdos-Turan conjecture says that a basis of order 2 has unbounded representation function r(n) = #{(a, b): a + b = n}; Erdos-Fuchs proved that sum_(n <= N) r(n) = c*N + o(N**(1/4)) is impossible for any c > 0
Schnirelmann Density and Theorem: sigma(A) = inf_(n >= 1) A(n)/n with A(n) = #{a in A: 1 <= a <= n}; sigma(A + B) >= sigma(A) + sigma(B) - sigma(A)*sigma(B), and if sigma(A) + sigma(B) >= 1 then A + B contains all positive integers; consequently a set of positive Schnirelmann density is a basis of finite order (machine-checked)
Mann Theorem and Goldbach-Schnirelmann: sigma(A + B) >= min(1, sigma(A) + sigma(B)) for sets containing 0 (Mann 1942); Schnirelmann proved that every integer > 1 is a sum of a bounded number of primes, and the best constants are 6 primes for every even integer (Ramare 1995) and 3 primes for every odd n >= 7 (Helfgott)
Vinogradov and Helfgott Theorems: every sufficiently large odd integer is a sum of three primes (Vinogradov 1937), and every odd integer n >= 7 is a sum of three primes (Helfgott 2013, arXiv 1501.05438, combining major-arc estimates with a finite GRH verification and the minor arcs); binary Goldbach remains open
Sum-Free Sets: A is sum-free if x + y = z has no solution in A; the odd numbers (or the interval (n/2, n]) form a largest sum-free subset of [1, n] with ceil(n/2) elements, every set of n nonzero integers contains a sum-free subset of more than n/3 elements (Erdos 1965), and the constant 1/3 is sharp in abelian groups of order 3k + 2 (machine-checked)
Sum-Product Problem: Erdos-Szemeredi conjecture max(\|A + A\|, \|A*A\|) >> \|A\|**(2 - eps) for finite A in Z; the best known exponent exceeds 4/3 (Solymosi 2009 gives \|A\|**(4/3)/log**(1/3)\|A\|); the finite field analogue (Bourgain-Katz-Tao, Bourgain-Glibichuk-Konyagin) shows max(\|A+A\|, \|AA\|) >> \|A\|**(1+eps) for A in F_p with \|A\| < p**(1-delta)
Hilbert-Kamke and Waring-Goldbach: every sufficiently large integer is a sum of s k-th powers of primes for s >= s(k) (Hua), and the Hilbert-Kamke problem asks for simultaneous representations by systems of power sums; the circle method proves both with polynomial s(k)
Distinct Subset Sums Problem: if n positive integers have all 2**n subset sums distinct then the largest is at least c*2**n/sqrt(n) (Erdos-Moser) and at least binom(n, floor(n/2)) (Dubroff-Fox-Xu 2021), while the conjecture that it is at least 2**(n-1) (attained by the powers of two) is open (Conway-Guy sets give 0.22002*2**n)

==================== GENERATED VERIFIED TABLES: ARITHMETIC FUNCTIONS, PRIMES, PELL, PSEUDOPRIMES, FACTORISATIONS AND CLASS NUMBERS ====================

Generated Table: Arithmetic Function Values for n = 1 to 60 (all values machine-computed by exact factorisation):

| item | value |
|---|---|
| **Values for n = 1 to 20** | |
| n = 1 = 1 | phi = 1, sigma = 1, tau = 1, mu = 1, omega = 0, Omega = 0, lambda(Carmichael) = 1, rad = 1 |
| n = 2 = 2 | phi = 1, sigma = 3, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 1, rad = 2 |
| n = 3 = 3 | phi = 2, sigma = 4, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 2, rad = 3 |
| n = 4 = 2**2 | phi = 2, sigma = 7, tau = 3, mu = 0, omega = 1, Omega = 2, lambda(Carmichael) = 2, rad = 2 |
| n = 5 = 5 | phi = 4, sigma = 6, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 4, rad = 5 |
| n = 6 = 2*3 | phi = 2, sigma = 12, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 2, rad = 6 |
| n = 7 = 7 | phi = 6, sigma = 8, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 6, rad = 7 |
| n = 8 = 2**3 | phi = 4, sigma = 15, tau = 4, mu = 0, omega = 1, Omega = 3, lambda(Carmichael) = 2, rad = 2 |
| n = 9 = 3**2 | phi = 6, sigma = 13, tau = 3, mu = 0, omega = 1, Omega = 2, lambda(Carmichael) = 6, rad = 3 |
| n = 10 = 2*5 | phi = 4, sigma = 18, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 4, rad = 10 |
| n = 11 = 11 | phi = 10, sigma = 12, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 10, rad = 11 |
| n = 12 = 2**2*3 | phi = 4, sigma = 28, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 2, rad = 6 |
| n = 13 = 13 | phi = 12, sigma = 14, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 12, rad = 13 |
| n = 14 = 2*7 | phi = 6, sigma = 24, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 6, rad = 14 |
| n = 15 = 3*5 | phi = 8, sigma = 24, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 4, rad = 15 |
| n = 16 = 2**4 | phi = 8, sigma = 31, tau = 5, mu = 0, omega = 1, Omega = 4, lambda(Carmichael) = 4, rad = 2 |
| n = 17 = 17 | phi = 16, sigma = 18, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 16, rad = 17 |
| n = 18 = 2*3**2 | phi = 6, sigma = 39, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 6, rad = 6 |
| n = 19 = 19 | phi = 18, sigma = 20, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 18, rad = 19 |
| n = 20 = 2**2*5 | phi = 8, sigma = 42, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 4, rad = 10 |
| **Values for n = 21 to 40** | |
| n = 21 = 3*7 | phi = 12, sigma = 32, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 6, rad = 21 |
| n = 22 = 2*11 | phi = 10, sigma = 36, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 10, rad = 22 |
| n = 23 = 23 | phi = 22, sigma = 24, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 22, rad = 23 |
| n = 24 = 2**3*3 | phi = 8, sigma = 60, tau = 8, mu = 0, omega = 2, Omega = 4, lambda(Carmichael) = 2, rad = 6 |
| n = 25 = 5**2 | phi = 20, sigma = 31, tau = 3, mu = 0, omega = 1, Omega = 2, lambda(Carmichael) = 20, rad = 5 |
| n = 26 = 2*13 | phi = 12, sigma = 42, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 12, rad = 26 |
| n = 27 = 3**3 | phi = 18, sigma = 40, tau = 4, mu = 0, omega = 1, Omega = 3, lambda(Carmichael) = 18, rad = 3 |
| n = 28 = 2**2*7 | phi = 12, sigma = 56, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 6, rad = 14 |
| n = 29 = 29 | phi = 28, sigma = 30, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 28, rad = 29 |
| n = 30 = 2*3*5 | phi = 8, sigma = 72, tau = 8, mu = -1, omega = 3, Omega = 3, lambda(Carmichael) = 4, rad = 30 |
| n = 31 = 31 | phi = 30, sigma = 32, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 30, rad = 31 |
| n = 32 = 2**5 | phi = 16, sigma = 63, tau = 6, mu = 0, omega = 1, Omega = 5, lambda(Carmichael) = 8, rad = 2 |
| n = 33 = 3*11 | phi = 20, sigma = 48, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 10, rad = 33 |
| n = 34 = 2*17 | phi = 16, sigma = 54, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 16, rad = 34 |
| n = 35 = 5*7 | phi = 24, sigma = 48, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 12, rad = 35 |
| n = 36 = 2**2*3**2 | phi = 12, sigma = 91, tau = 9, mu = 0, omega = 2, Omega = 4, lambda(Carmichael) = 6, rad = 6 |
| n = 37 = 37 | phi = 36, sigma = 38, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 36, rad = 37 |
| n = 38 = 2*19 | phi = 18, sigma = 60, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 18, rad = 38 |
| n = 39 = 3*13 | phi = 24, sigma = 56, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 12, rad = 39 |
| n = 40 = 2**3*5 | phi = 16, sigma = 90, tau = 8, mu = 0, omega = 2, Omega = 4, lambda(Carmichael) = 4, rad = 10 |
| **Values for n = 41 to 60** | |
| n = 41 = 41 | phi = 40, sigma = 42, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 40, rad = 41 |
| n = 42 = 2*3*7 | phi = 12, sigma = 96, tau = 8, mu = -1, omega = 3, Omega = 3, lambda(Carmichael) = 6, rad = 42 |
| n = 43 = 43 | phi = 42, sigma = 44, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 42, rad = 43 |
| n = 44 = 2**2*11 | phi = 20, sigma = 84, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 10, rad = 22 |
| n = 45 = 3**2*5 | phi = 24, sigma = 78, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 12, rad = 15 |
| n = 46 = 2*23 | phi = 22, sigma = 72, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 22, rad = 46 |
| n = 47 = 47 | phi = 46, sigma = 48, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 46, rad = 47 |
| n = 48 = 2**4*3 | phi = 16, sigma = 124, tau = 10, mu = 0, omega = 2, Omega = 5, lambda(Carmichael) = 4, rad = 6 |
| n = 49 = 7**2 | phi = 42, sigma = 57, tau = 3, mu = 0, omega = 1, Omega = 2, lambda(Carmichael) = 42, rad = 7 |
| n = 50 = 2*5**2 | phi = 20, sigma = 93, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 20, rad = 10 |
| n = 51 = 3*17 | phi = 32, sigma = 72, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 16, rad = 51 |
| n = 52 = 2**2*13 | phi = 24, sigma = 98, tau = 6, mu = 0, omega = 2, Omega = 3, lambda(Carmichael) = 12, rad = 26 |
| n = 53 = 53 | phi = 52, sigma = 54, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 52, rad = 53 |
| n = 54 = 2*3**3 | phi = 18, sigma = 120, tau = 8, mu = 0, omega = 2, Omega = 4, lambda(Carmichael) = 18, rad = 6 |
| n = 55 = 5*11 | phi = 40, sigma = 72, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 20, rad = 55 |
| n = 56 = 2**3*7 | phi = 24, sigma = 120, tau = 8, mu = 0, omega = 2, Omega = 4, lambda(Carmichael) = 6, rad = 14 |
| n = 57 = 3*19 | phi = 36, sigma = 80, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 18, rad = 57 |
| n = 58 = 2*29 | phi = 28, sigma = 90, tau = 4, mu = 1, omega = 2, Omega = 2, lambda(Carmichael) = 28, rad = 58 |
| n = 59 = 59 | phi = 58, sigma = 60, tau = 2, mu = -1, omega = 1, Omega = 1, lambda(Carmichael) = 58, rad = 59 |
| n = 60 = 2**2*3*5 | phi = 16, sigma = 168, tau = 12, mu = 0, omega = 3, Omega = 4, lambda(Carmichael) = 4, rad = 30 |

Generated Table: Maximal Prime Gaps Below 10**8 (first occurrence of each record gap):

| item | value |
|---|---|
| **Record gaps g = p_(n+1) - p_n and the prime p_n that starts the first gap of that size** | |
| gap 2 | starts at p = 3, ends at 5 |
| gap 4 | starts at p = 7, ends at 11 |
| gap 6 | starts at p = 23, ends at 29 |
| gap 8 | starts at p = 89, ends at 97 |
| gap 14 | starts at p = 113, ends at 127 |
| gap 18 | starts at p = 523, ends at 541 |
| gap 20 | starts at p = 887, ends at 907 |
| gap 22 | starts at p = 1129, ends at 1151 |
| gap 34 | starts at p = 1327, ends at 1361 |
| gap 36 | starts at p = 9551, ends at 9587 |
| gap 44 | starts at p = 15683, ends at 15727 |
| gap 52 | starts at p = 19609, ends at 19661 |
| gap 72 | starts at p = 31397, ends at 31469 |
| gap 86 | starts at p = 155921, ends at 156007 |
| gap 96 | starts at p = 360653, ends at 360749 |
| gap 112 | starts at p = 370261, ends at 370373 |
| gap 114 | starts at p = 492113, ends at 492227 |
| gap 118 | starts at p = 1349533, ends at 1349651 |
| gap 132 | starts at p = 1357201, ends at 1357333 |
| gap 148 | starts at p = 2010733, ends at 2010881 |
| gap 154 | starts at p = 4652353, ends at 4652507 |
| gap 180 | starts at p = 17051707, ends at 17051887 |
| gap 210 | starts at p = 20831323, ends at 20831533 |
| gap 220 | starts at p = 47326693, ends at 47326913 |

Generated Table: Counting Tables for Primes Below 10**k (machine-computed with the sieve):

| item | value |
|---|---|
| **Twin prime pairs pi_2(10**k) (pairs (p, p+2) with p + 2 <= 10**k)** | |
| pi_2(10**1) | 2 |
| pi_2(10**2) | 8 |
| pi_2(10**3) | 35 |
| pi_2(10**4) | 205 |
| pi_2(10**5) | 1224 |
| pi_2(10**6) | 8169 |
| pi_2(10**7) | 58980 |
| pi_2(10**8) | 440312 |
| **Prime counting pi(10**k) for k = 1..8** | |
| pi(10**1) | 4 |
| pi(10**2) | 25 |
| pi(10**3) | 168 |
| pi(10**4) | 1229 |
| pi(10**5) | 9592 |
| pi(10**6) | 78498 |
| pi(10**7) | 664579 |
| pi(10**8) | 5761455 |
| **Primes up to 10**6 by residue class modulo q (class counts for gcd(a, q) = 1)** | |
| q = 3 | a=1: 39231, a=2: 39266 |
| q = 4 | a=1: 39175, a=3: 39322 |
| q = 5 | a=1: 19617, a=2: 19622, a=3: 19665, a=4: 19593 |
| q = 6 | a=1: 39231, a=5: 39265 |
| q = 7 | a=1: 13063, a=2: 13065, a=3: 13105, a=4: 13069, a=5: 13105, a=6: 13090 |
| q = 8 | a=1: 19552, a=3: 19653, a=5: 19623, a=7: 19669 |
| q = 10 | a=1: 19617, a=3: 19665, a=7: 19621, a=9: 19593 |
| q = 12 | a=1: 19564, a=5: 19611, a=7: 19667, a=11: 19654 |
| **Prime k-tuples below 10**6** | |
| twin pairs (p, p+2) | 8169 |
| cousin pairs (p, p+4) | 8144 |
| sexy pairs (p, p+6) | 16386 |
| triplets (p, p+2, p+6) | 1393 |
| triplets (p, p+4, p+6) | 1444 |
| quadruplets (p, p+2, p+6, p+8) | 166 |
| Sophie Germain primes (2p+1 prime) | 7746 |
| primes with 2 as primitive root | 29341 |

Generated Table: Summatory Values of Arithmetic Functions at 10**k (machine-computed):

| item | value |
|---|---|
| **Totient sums Phi(10**k), divisor counts D(10**k), Mertens M(10**k), squarefree counts Q(10**k)** | |
| x = 10**1 | Phi(x) = 32, D(x) = 27, M(x) = -1, squarefree count Q(x) = 7 |
| x = 10**2 | Phi(x) = 3044, D(x) = 482, M(x) = 1, squarefree count Q(x) = 61 |
| x = 10**3 | Phi(x) = 304192, D(x) = 7069, M(x) = 2, squarefree count Q(x) = 608 |
| x = 10**4 | Phi(x) = 30397486, D(x) = 93668, M(x) = -23, squarefree count Q(x) = 6083 |
| x = 10**5 | Phi(x) = 3039650754, D(x) = 1166750, M(x) = -48, squarefree count Q(x) = 60794 |
| x = 10**6 | Phi(x) = 303963552392, D(x) = 13970034, M(x) = 212, squarefree count Q(x) = 607926 |

Generated Table: Primitive Roots and Multiplicative Orders for Small Primes:

| item | value |
|---|---|
| **Least primitive root g(p) for primes 3 <= p < 200 (six primes per row)** | |
| p = 3, 5, 7, 11, 13, 17 | g(p) = 2, 2, 3, 2, 2, 3 |
| p = 19, 23, 29, 31, 37, 41 | g(p) = 2, 5, 2, 3, 2, 6 |
| p = 43, 47, 53, 59, 61, 67 | g(p) = 3, 5, 2, 2, 2, 2 |
| p = 71, 73, 79, 83, 89, 97 | g(p) = 7, 5, 3, 2, 3, 5 |
| p = 101, 103, 107, 109, 113, 127 | g(p) = 2, 5, 2, 6, 3, 3 |
| p = 131, 137, 139, 149, 151, 157 | g(p) = 2, 3, 2, 2, 6, 5 |
| p = 163, 167, 173, 179, 181, 191 | g(p) = 2, 5, 2, 2, 2, 19 |
| p = 193, 197, 199 | g(p) = 5, 2, 3 |
| **Order of 2 and of 10 modulo primes (decimal period of 1/p is ord_p(10))** | |
| p = 3 | ord_p(10) = 1, ord_p(2) = 2, p - 1 = 2 |
| p = 7 | ord_p(10) = 6, ord_p(2) = 3, p - 1 = 6 |
| p = 11 | ord_p(10) = 2, ord_p(2) = 10, p - 1 = 10 |
| p = 13 | ord_p(10) = 6, ord_p(2) = 12, p - 1 = 12 |
| p = 17 | ord_p(10) = 16, ord_p(2) = 8, p - 1 = 16 |
| p = 19 | ord_p(10) = 18, ord_p(2) = 18, p - 1 = 18 |
| p = 23 | ord_p(10) = 22, ord_p(2) = 11, p - 1 = 22 |
| p = 29 | ord_p(10) = 28, ord_p(2) = 28, p - 1 = 28 |
| p = 31 | ord_p(10) = 15, ord_p(2) = 5, p - 1 = 30 |
| p = 37 | ord_p(10) = 3, ord_p(2) = 36, p - 1 = 36 |
| p = 41 | ord_p(10) = 5, ord_p(2) = 20, p - 1 = 40 |
| p = 43 | ord_p(10) = 21, ord_p(2) = 14, p - 1 = 42 |
| p = 47 | ord_p(10) = 46, ord_p(2) = 23, p - 1 = 46 |
| p = 53 | ord_p(10) = 13, ord_p(2) = 52, p - 1 = 52 |
| p = 59 | ord_p(10) = 58, ord_p(2) = 58, p - 1 = 58 |
| p = 61 | ord_p(10) = 60, ord_p(2) = 60, p - 1 = 60 |
| p = 67 | ord_p(10) = 33, ord_p(2) = 66, p - 1 = 66 |
| p = 71 | ord_p(10) = 35, ord_p(2) = 35, p - 1 = 70 |
| p = 73 | ord_p(10) = 8, ord_p(2) = 9, p - 1 = 72 |
| p = 79 | ord_p(10) = 13, ord_p(2) = 39, p - 1 = 78 |
| p = 83 | ord_p(10) = 41, ord_p(2) = 82, p - 1 = 82 |
| p = 89 | ord_p(10) = 44, ord_p(2) = 11, p - 1 = 88 |
| p = 97 | ord_p(10) = 96, ord_p(2) = 48, p - 1 = 96 |
| **Smallest prime p with a given least primitive root g** | |
| g = 2 | p = 3 is the least prime whose least primitive root is 2 |
| g = 3 | p = 7 is the least prime whose least primitive root is 3 |
| g = 5 | p = 23 is the least prime whose least primitive root is 5 |
| g = 6 | p = 41 is the least prime whose least primitive root is 6 |
| g = 7 | p = 71 is the least prime whose least primitive root is 7 |
| g = 10 | p = 313 is the least prime whose least primitive root is 10 |
| g = 11 | p = 643 is the least prime whose least primitive root is 11 |
| g = 12 | p = 4111 is the least prime whose least primitive root is 12 |
| g = 13 | p = 457 is the least prime whose least primitive root is 13 |
| g = 14 | p = 1031 is the least prime whose least primitive root is 14 |
| g = 15 | p = 439 is the least prime whose least primitive root is 15 |
| g = 17 | p = 311 is the least prime whose least primitive root is 17 |

Generated Table: Fundamental Solutions of the Pell Equation x**2 - n*y**2 = 1 for Nonsquare n <= 100:

| item | value |
|---|---|
| **Fundamental solution (x_1, y_1) and continued fraction period l of sqrt(n)** | |
| n = 2 | (x, y) = (3, 2), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 3 | (x, y) = (2, 1), period l = 2 |
| n = 5 | (x, y) = (9, 4), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 6 | (x, y) = (5, 2), period l = 2 |
| n = 7 | (x, y) = (8, 3), period l = 4 |
| n = 8 | (x, y) = (3, 1), period l = 2 |
| n = 10 | (x, y) = (19, 6), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 11 | (x, y) = (10, 3), period l = 2 |
| n = 12 | (x, y) = (7, 2), period l = 2 |
| n = 13 | (x, y) = (649, 180), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 14 | (x, y) = (15, 4), period l = 4 |
| n = 15 | (x, y) = (4, 1), period l = 2 |
| n = 17 | (x, y) = (33, 8), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 18 | (x, y) = (17, 4), period l = 2 |
| n = 19 | (x, y) = (170, 39), period l = 6 |
| n = 20 | (x, y) = (9, 2), period l = 2 |
| n = 21 | (x, y) = (55, 12), period l = 6 |
| n = 22 | (x, y) = (197, 42), period l = 6 |
| n = 23 | (x, y) = (24, 5), period l = 4 |
| n = 24 | (x, y) = (5, 1), period l = 2 |
| n = 26 | (x, y) = (51, 10), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 27 | (x, y) = (26, 5), period l = 2 |
| n = 28 | (x, y) = (127, 24), period l = 4 |
| n = 29 | (x, y) = (9801, 1820), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 30 | (x, y) = (11, 2), period l = 2 |
| n = 31 | (x, y) = (1520, 273), period l = 8 |
| n = 32 | (x, y) = (17, 3), period l = 4 |
| n = 33 | (x, y) = (23, 4), period l = 4 |
| n = 34 | (x, y) = (35, 6), period l = 4 |
| n = 35 | (x, y) = (6, 1), period l = 2 |
| n = 37 | (x, y) = (73, 12), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 38 | (x, y) = (37, 6), period l = 2 |
| n = 39 | (x, y) = (25, 4), period l = 2 |
| n = 40 | (x, y) = (19, 3), period l = 2 |
| n = 41 | (x, y) = (2049, 320), period l = 3, x**2 - n*y**2 = -1 solvable |
| n = 42 | (x, y) = (13, 2), period l = 2 |
| n = 43 | (x, y) = (3482, 531), period l = 10 |
| n = 44 | (x, y) = (199, 30), period l = 8 |
| n = 45 | (x, y) = (161, 24), period l = 6 |
| n = 46 | (x, y) = (24335, 3588), period l = 12 |
| n = 47 | (x, y) = (48, 7), period l = 4 |
| n = 48 | (x, y) = (7, 1), period l = 2 |
| n = 50 | (x, y) = (99, 14), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 51 | (x, y) = (50, 7), period l = 2 |
| n = 52 | (x, y) = (649, 90), period l = 6 |
| n = 53 | (x, y) = (66249, 9100), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 54 | (x, y) = (485, 66), period l = 6 |
| n = 55 | (x, y) = (89, 12), period l = 4 |
| n = 56 | (x, y) = (15, 2), period l = 2 |
| n = 57 | (x, y) = (151, 20), period l = 6 |
| n = 58 | (x, y) = (19603, 2574), period l = 7, x**2 - n*y**2 = -1 solvable |
| n = 59 | (x, y) = (530, 69), period l = 6 |
| n = 60 | (x, y) = (31, 4), period l = 4 |
| n = 61 | (x, y) = (1766319049, 226153980), period l = 11, x**2 - n*y**2 = -1 solvable |
| n = 62 | (x, y) = (63, 8), period l = 4 |
| n = 63 | (x, y) = (8, 1), period l = 2 |
| n = 65 | (x, y) = (129, 16), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 66 | (x, y) = (65, 8), period l = 2 |
| n = 67 | (x, y) = (48842, 5967), period l = 10 |
| n = 68 | (x, y) = (33, 4), period l = 2 |
| n = 69 | (x, y) = (7775, 936), period l = 8 |
| n = 70 | (x, y) = (251, 30), period l = 6 |
| n = 71 | (x, y) = (3480, 413), period l = 8 |
| n = 72 | (x, y) = (17, 2), period l = 2 |
| n = 73 | (x, y) = (2281249, 267000), period l = 7, x**2 - n*y**2 = -1 solvable |
| n = 74 | (x, y) = (3699, 430), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 75 | (x, y) = (26, 3), period l = 4 |
| n = 76 | (x, y) = (57799, 6630), period l = 12 |
| n = 77 | (x, y) = (351, 40), period l = 6 |
| n = 78 | (x, y) = (53, 6), period l = 4 |
| n = 79 | (x, y) = (80, 9), period l = 4 |
| n = 80 | (x, y) = (9, 1), period l = 2 |
| n = 82 | (x, y) = (163, 18), period l = 1, x**2 - n*y**2 = -1 solvable |
| n = 83 | (x, y) = (82, 9), period l = 2 |
| n = 84 | (x, y) = (55, 6), period l = 2 |
| n = 85 | (x, y) = (285769, 30996), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 86 | (x, y) = (10405, 1122), period l = 10 |
| n = 87 | (x, y) = (28, 3), period l = 2 |
| n = 88 | (x, y) = (197, 21), period l = 6 |
| n = 89 | (x, y) = (500001, 53000), period l = 5, x**2 - n*y**2 = -1 solvable |
| n = 90 | (x, y) = (19, 2), period l = 2 |
| n = 91 | (x, y) = (1574, 165), period l = 8 |
| n = 92 | (x, y) = (1151, 120), period l = 8 |
| n = 93 | (x, y) = (12151, 1260), period l = 10 |
| n = 94 | (x, y) = (2143295, 221064), period l = 16 |
| n = 95 | (x, y) = (39, 4), period l = 4 |
| n = 96 | (x, y) = (49, 5), period l = 4 |
| n = 97 | (x, y) = (62809633, 6377352), period l = 11, x**2 - n*y**2 = -1 solvable |
| n = 98 | (x, y) = (99, 10), period l = 4 |
| n = 99 | (x, y) = (10, 1), period l = 2 |

Generated Table: Continued Fractions of Square Roots sqrt(n) for Nonsquare n <= 50:

| item | value |
|---|---|
| **sqrt(n) = [a_0; period] (the period ends in 2*a_0)** | |
| sqrt(2) | [1; 2], l = 1 |
| sqrt(3) | [1; 1, 2], l = 2 |
| sqrt(5) | [2; 4], l = 1 |
| sqrt(6) | [2; 2, 4], l = 2 |
| sqrt(7) | [2; 1, 1, 1, 4], l = 4 |
| sqrt(8) | [2; 1, 4], l = 2 |
| sqrt(10) | [3; 6], l = 1 |
| sqrt(11) | [3; 3, 6], l = 2 |
| sqrt(12) | [3; 2, 6], l = 2 |
| sqrt(13) | [3; 1, 1, 1, 1, 6], l = 5 |
| sqrt(14) | [3; 1, 2, 1, 6], l = 4 |
| sqrt(15) | [3; 1, 6], l = 2 |
| sqrt(17) | [4; 8], l = 1 |
| sqrt(18) | [4; 4, 8], l = 2 |
| sqrt(19) | [4; 2, 1, 3, 1, 2, 8], l = 6 |
| sqrt(20) | [4; 2, 8], l = 2 |
| sqrt(21) | [4; 1, 1, 2, 1, 1, 8], l = 6 |
| sqrt(22) | [4; 1, 2, 4, 2, 1, 8], l = 6 |
| sqrt(23) | [4; 1, 3, 1, 8], l = 4 |
| sqrt(24) | [4; 1, 8], l = 2 |
| sqrt(26) | [5; 10], l = 1 |
| sqrt(27) | [5; 5, 10], l = 2 |
| sqrt(28) | [5; 3, 2, 3, 10], l = 4 |
| sqrt(29) | [5; 2, 1, 1, 2, 10], l = 5 |
| sqrt(30) | [5; 2, 10], l = 2 |
| sqrt(31) | [5; 1, 1, 3, 5, 3, 1, 1, 10], l = 8 |
| sqrt(32) | [5; 1, 1, 1, 10], l = 4 |
| sqrt(33) | [5; 1, 2, 1, 10], l = 4 |
| sqrt(34) | [5; 1, 4, 1, 10], l = 4 |
| sqrt(35) | [5; 1, 10], l = 2 |
| sqrt(37) | [6; 12], l = 1 |
| sqrt(38) | [6; 6, 12], l = 2 |
| sqrt(39) | [6; 4, 12], l = 2 |
| sqrt(40) | [6; 3, 12], l = 2 |
| sqrt(41) | [6; 2, 2, 12], l = 3 |
| sqrt(42) | [6; 2, 12], l = 2 |
| sqrt(43) | [6; 1, 1, 3, 1, 5, 1, 3, 1, 1, 12], l = 10 |
| sqrt(44) | [6; 1, 1, 1, 2, 1, 1, 1, 12], l = 8 |
| sqrt(45) | [6; 1, 2, 2, 2, 1, 12], l = 6 |
| sqrt(46) | [6; 1, 3, 1, 1, 2, 6, 2, 1, 1, 3, 1, 12], l = 12 |
| sqrt(47) | [6; 1, 5, 1, 12], l = 4 |
| sqrt(48) | [6; 1, 12], l = 2 |
| sqrt(50) | [7; 14], l = 1 |

Generated Table: Primitive Pythagorean Triples With Hypotenuse Up To 130:

| item | value |
|---|---|
| **Triples (a, b, c) with a < b generated by coprime (m, n) of opposite parity with m > n** | |
| (3, 4, 5) | m = 2, n = 1, area = 6, perimeter = 12 |
| (5, 12, 13) | m = 3, n = 2, area = 30, perimeter = 30 |
| (8, 15, 17) | m = 4, n = 1, area = 60, perimeter = 40 |
| (7, 24, 25) | m = 4, n = 3, area = 84, perimeter = 56 |
| (20, 21, 29) | m = 5, n = 2, area = 210, perimeter = 70 |
| (12, 35, 37) | m = 6, n = 1, area = 210, perimeter = 84 |
| (9, 40, 41) | m = 5, n = 4, area = 180, perimeter = 90 |
| (28, 45, 53) | m = 7, n = 2, area = 630, perimeter = 126 |
| (11, 60, 61) | m = 6, n = 5, area = 330, perimeter = 132 |
| (16, 63, 65) | m = 8, n = 1, area = 504, perimeter = 144 |
| (33, 56, 65) | m = 7, n = 4, area = 924, perimeter = 154 |
| (48, 55, 73) | m = 8, n = 3, area = 1320, perimeter = 176 |
| (13, 84, 85) | m = 7, n = 6, area = 546, perimeter = 182 |
| (36, 77, 85) | m = 9, n = 2, area = 1386, perimeter = 198 |
| (39, 80, 89) | m = 8, n = 5, area = 1560, perimeter = 208 |
| (65, 72, 97) | m = 9, n = 4, area = 2340, perimeter = 234 |
| (20, 99, 101) | m = 10, n = 1, area = 990, perimeter = 220 |
| (60, 91, 109) | m = 10, n = 3, area = 2730, perimeter = 260 |
| (15, 112, 113) | m = 8, n = 7, area = 840, perimeter = 240 |
| (44, 117, 125) | m = 11, n = 2, area = 2574, perimeter = 286 |

Generated Table: Carmichael Numbers Below 10**6 With Factorisations (Korselt-verified):

| item | value |
|---|---|
| **Carmichael numbers n with the verification that p - 1 divides n - 1 for each prime p dividing n** | |
| 561 | 3*11*17; lambda(n) = 80 divides n - 1 = 560 |
| 1105 | 5*13*17; lambda(n) = 48 divides n - 1 = 1104 |
| 1729 | 7*13*19; lambda(n) = 36 divides n - 1 = 1728 |
| 2465 | 5*17*29; lambda(n) = 112 divides n - 1 = 2464 |
| 2821 | 7*13*31; lambda(n) = 60 divides n - 1 = 2820 |
| 6601 | 7*23*41; lambda(n) = 1320 divides n - 1 = 6600 |
| 8911 | 7*19*67; lambda(n) = 198 divides n - 1 = 8910 |
| 10585 | 5*29*73; lambda(n) = 504 divides n - 1 = 10584 |
| 15841 | 7*31*73; lambda(n) = 360 divides n - 1 = 15840 |
| 29341 | 13*37*61; lambda(n) = 180 divides n - 1 = 29340 |
| 41041 | 7*11*13*41; lambda(n) = 120 divides n - 1 = 41040 |
| 46657 | 13*37*97; lambda(n) = 288 divides n - 1 = 46656 |
| 52633 | 7*73*103; lambda(n) = 1224 divides n - 1 = 52632 |
| 62745 | 3*5*47*89; lambda(n) = 2024 divides n - 1 = 62744 |
| 63973 | 7*13*19*37; lambda(n) = 36 divides n - 1 = 63972 |
| 75361 | 11*13*17*31; lambda(n) = 240 divides n - 1 = 75360 |
| 101101 | 7*11*13*101; lambda(n) = 300 divides n - 1 = 101100 |
| 115921 | 13*37*241; lambda(n) = 720 divides n - 1 = 115920 |
| 126217 | 7*13*19*73; lambda(n) = 72 divides n - 1 = 126216 |
| 162401 | 17*41*233; lambda(n) = 2320 divides n - 1 = 162400 |
| 172081 | 7*13*31*61; lambda(n) = 60 divides n - 1 = 172080 |
| 188461 | 7*13*19*109; lambda(n) = 108 divides n - 1 = 188460 |
| 252601 | 41*61*101; lambda(n) = 600 divides n - 1 = 252600 |
| 278545 | 5*17*29*113; lambda(n) = 112 divides n - 1 = 278544 |
| 294409 | 37*73*109; lambda(n) = 216 divides n - 1 = 294408 |
| 314821 | 13*61*397; lambda(n) = 1980 divides n - 1 = 314820 |
| 334153 | 19*43*409; lambda(n) = 8568 divides n - 1 = 334152 |
| 340561 | 13*17*23*67; lambda(n) = 528 divides n - 1 = 340560 |
| 399001 | 31*61*211; lambda(n) = 420 divides n - 1 = 399000 |
| 410041 | 41*73*137; lambda(n) = 6120 divides n - 1 = 410040 |
| 449065 | 5*19*29*163; lambda(n) = 2268 divides n - 1 = 449064 |
| 488881 | 37*73*181; lambda(n) = 360 divides n - 1 = 488880 |
| 512461 | 31*61*271; lambda(n) = 540 divides n - 1 = 512460 |
| 530881 | 13*97*421; lambda(n) = 3360 divides n - 1 = 530880 |
| 552721 | 13*17*41*61; lambda(n) = 240 divides n - 1 = 552720 |
| 656601 | 3*11*101*197; lambda(n) = 4900 divides n - 1 = 656600 |
| 658801 | 11*13*17*271; lambda(n) = 2160 divides n - 1 = 658800 |
| 670033 | 7*13*37*199; lambda(n) = 396 divides n - 1 = 670032 |
| 748657 | 7*13*19*433; lambda(n) = 432 divides n - 1 = 748656 |
| 825265 | 5*7*17*19*73; lambda(n) = 144 divides n - 1 = 825264 |
| 838201 | 7*13*61*151; lambda(n) = 300 divides n - 1 = 838200 |
| 852841 | 11*31*41*61; lambda(n) = 120 divides n - 1 = 852840 |
| 997633 | 7*13*19*577; lambda(n) = 576 divides n - 1 = 997632 |

Generated Table: Least Strong Pseudoprime to Base a (a = 2 to 40):

| item | value |
|---|---|
| **Least odd composite n that is a strong probable prime to base a with a not congruent to 0, 1 or -1 modulo n (searched to 6*10**6)** | |
| a = 2 | 2047 = 23*89 |
| a = 3 | 121 = 11**2 |
| a = 4 | 341 = 11*31 |
| a = 5 | 781 = 11*71 |
| a = 6 | 217 = 7*31 |
| a = 7 | 25 = 5**2 |
| a = 8 | 65 = 5*13 |
| a = 9 | 91 = 7*13 |
| a = 10 | 91 = 7*13 |
| a = 11 | 133 = 7*19 |
| a = 12 | 91 = 7*13 |
| a = 13 | 85 = 5*17 |
| a = 14 | 841 = 29**2 |
| a = 15 | 1687 = 7*241 |
| a = 16 | 91 = 7*13 |
| a = 17 | 91 = 7*13 |
| a = 18 | 25 = 5**2 |
| a = 19 | 49 = 7**2 |
| a = 20 | 671 = 11*61 |
| a = 21 | 221 = 13*17 |
| a = 22 | 91 = 7*13 |
| a = 23 | 169 = 13**2 |
| a = 24 | 175 = 5**2*7 |
| a = 25 | 217 = 7*31 |
| a = 26 | 217 = 7*31 |
| a = 27 | 121 = 11**2 |
| a = 28 | 361 = 19**2 |
| a = 29 | 91 = 7*13 |
| a = 30 | 49 = 7**2 |
| a = 31 | 49 = 7**2 |
| a = 32 | 25 = 5**2 |
| a = 33 | 545 = 5*109 |
| a = 34 | 671 = 11*61 |
| a = 35 | 1261 = 13*97 |
| a = 36 | 217 = 7*31 |
| a = 37 | 451 = 11*41 |
| a = 38 | 85 = 5*17 |
| a = 39 | 133 = 7*19 |
| a = 40 | 121 = 11**2 |

Generated Table: Mersenne Primes, Perfect Numbers and Fermat Numbers (primality by Lucas-Lehmer and exact factoring):

| item | value |
|---|---|
| **Mersenne exponents p, digit counts, and the even perfect numbers 2**(p-1)*(2**p - 1)** | |
| M_2 = 2**2 - 1 (Mersenne prime number 1) | 1 digits; perfect number has 1 digits; value 6 |
| M_3 = 2**3 - 1 (Mersenne prime number 2) | 1 digits; perfect number has 2 digits; value 28 |
| M_5 = 2**5 - 1 (Mersenne prime number 3) | 2 digits; perfect number has 3 digits; value 496 |
| M_7 = 2**7 - 1 (Mersenne prime number 4) | 3 digits; perfect number has 4 digits; value 8128 |
| M_13 = 2**13 - 1 (Mersenne prime number 5) | 4 digits; perfect number has 8 digits; value 33550336 |
| M_17 = 2**17 - 1 (Mersenne prime number 6) | 6 digits; perfect number has 10 digits; value 8589869056 |
| M_19 = 2**19 - 1 (Mersenne prime number 7) | 6 digits; perfect number has 12 digits; value 137438691328 |
| M_31 = 2**31 - 1 (Mersenne prime number 8) | 10 digits; perfect number has 19 digits; value 2305843008139952128 |
| M_61 = 2**61 - 1 (Mersenne prime number 9) | 19 digits; perfect number has 37 digits |
| M_89 = 2**89 - 1 (Mersenne prime number 10) | 27 digits; perfect number has 54 digits |
| M_107 = 2**107 - 1 (Mersenne prime number 11) | 33 digits; perfect number has 65 digits |
| M_127 = 2**127 - 1 (Mersenne prime number 12) | 39 digits; perfect number has 77 digits |
| M_521 = 2**521 - 1 (Mersenne prime number 13) | 157 digits; perfect number has 314 digits |
| M_607 = 2**607 - 1 (Mersenne prime number 14) | 183 digits; perfect number has 366 digits |
| M_1279 = 2**1279 - 1 (Mersenne prime number 15) | 386 digits; perfect number has 770 digits |
| M_2203 = 2**2203 - 1 (Mersenne prime number 16) | 664 digits; perfect number has 1327 digits |
| M_2281 = 2**2281 - 1 (Mersenne prime number 17) | 687 digits; perfect number has 1373 digits |
| M_3217 = 2**3217 - 1 (Mersenne prime number 18) | 969 digits; perfect number has 1937 digits |
| M_4253 = 2**4253 - 1 (Mersenne prime number 19) | 1281 digits; perfect number has 2561 digits |
| M_4423 = 2**4423 - 1 (Mersenne prime number 20) | 1332 digits; perfect number has 2663 digits |
| **Fermat numbers F_n = 2**(2**n) + 1 and their known factorisations** | |
| F_0 = 3 | 3 (prime) |
| F_1 = 5 | 5 (prime) |
| F_2 = 17 | 17 (prime) |
| F_3 = 257 | 257 (prime) |
| F_4 = 65537 | 65537 (prime) |
| F_5 = 4294967297 | 641*6700417 |
| F_6 = 18446744073709551617 | 274177*67280421310721 |
| F_7 (39 digits) | 59649589127497217*5704689200685129054721 |

Generated Table: Factorisations of Fibonacci Numbers and of 2**n - 1 and Repunits:

| item | value |
|---|---|
| **Fibonacci numbers F_n for n = 3 to 40 with prime factorisation** | |
| F_3 = 2 | 2 |
| F_4 = 3 | 3 |
| F_5 = 5 | 5 |
| F_6 = 8 | 2**3 |
| F_7 = 13 | 13 |
| F_8 = 21 | 3*7 |
| F_9 = 34 | 2*17 |
| F_10 = 55 | 5*11 |
| F_11 = 89 | 89 |
| F_12 = 144 | 2**4*3**2 |
| F_13 = 233 | 233 |
| F_14 = 377 | 13*29 |
| F_15 = 610 | 2*5*61 |
| F_16 = 987 | 3*7*47 |
| F_17 = 1597 | 1597 |
| F_18 = 2584 | 2**3*17*19 |
| F_19 = 4181 | 37*113 |
| F_20 = 6765 | 3*5*11*41 |
| F_21 = 10946 | 2*13*421 |
| F_22 = 17711 | 89*199 |
| F_23 = 28657 | 28657 |
| F_24 = 46368 | 2**5*3**2*7*23 |
| F_25 = 75025 | 5**2*3001 |
| F_26 = 121393 | 233*521 |
| F_27 = 196418 | 2*17*53*109 |
| F_28 = 317811 | 3*13*29*281 |
| F_29 = 514229 | 514229 |
| F_30 = 832040 | 2**3*5*11*31*61 |
| F_31 = 1346269 | 557*2417 |
| F_32 = 2178309 | 3*7*47*2207 |
| F_33 = 3524578 | 2*89*19801 |
| F_34 = 5702887 | 1597*3571 |
| F_35 = 9227465 | 5*13*141961 |
| F_36 = 14930352 | 2**4*3**3*17*19*107 |
| F_37 = 24157817 | 73*149*2221 |
| F_38 = 39088169 | 37*113*9349 |
| F_39 = 63245986 | 2*233*135721 |
| F_40 = 102334155 | 3*5*7*11*41*2161 |
| **Mersenne numbers 2**n - 1 for n = 2 to 40 with prime factorisation** | |
| 2**2 - 1 = 3 | 3 |
| 2**3 - 1 = 7 | 7 |
| 2**4 - 1 = 15 | 3*5 |
| 2**5 - 1 = 31 | 31 |
| 2**6 - 1 = 63 | 3**2*7 |
| 2**7 - 1 = 127 | 127 |
| 2**8 - 1 = 255 | 3*5*17 |
| 2**9 - 1 = 511 | 7*73 |
| 2**10 - 1 = 1023 | 3*11*31 |
| 2**11 - 1 = 2047 | 23*89 |
| 2**12 - 1 = 4095 | 3**2*5*7*13 |
| 2**13 - 1 = 8191 | 8191 |
| 2**14 - 1 = 16383 | 3*43*127 |
| 2**15 - 1 = 32767 | 7*31*151 |
| 2**16 - 1 = 65535 | 3*5*17*257 |
| 2**17 - 1 = 131071 | 131071 |
| 2**18 - 1 = 262143 | 3**3*7*19*73 |
| 2**19 - 1 = 524287 | 524287 |
| 2**20 - 1 = 1048575 | 3*5**2*11*31*41 |
| 2**21 - 1 = 2097151 | 7**2*127*337 |
| 2**22 - 1 = 4194303 | 3*23*89*683 |
| 2**23 - 1 = 8388607 | 47*178481 |
| 2**24 - 1 = 16777215 | 3**2*5*7*13*17*241 |
| 2**25 - 1 = 33554431 | 31*601*1801 |
| 2**26 - 1 = 67108863 | 3*2731*8191 |
| 2**27 - 1 = 134217727 | 7*73*262657 |
| 2**28 - 1 = 268435455 | 3*5*29*43*113*127 |
| 2**29 - 1 = 536870911 | 233*1103*2089 |
| 2**30 - 1 = 1073741823 | 3**2*7*11*31*151*331 |
| 2**31 - 1 = 2147483647 | 2147483647 |
| 2**32 - 1 = 4294967295 | 3*5*17*257*65537 |
| 2**33 - 1 = 8589934591 | 7*23*89*599479 |
| 2**34 - 1 = 17179869183 | 3*43691*131071 |
| 2**35 - 1 = 34359738367 | 31*71*127*122921 |
| 2**36 - 1 = 68719476735 | 3**3*5*7*13*19*37*73*109 |
| 2**37 - 1 = 137438953471 | 223*616318177 |
| 2**38 - 1 = 274877906943 | 3*174763*524287 |
| 2**39 - 1 = 549755813887 | 7*79*8191*121369 |
| 2**40 - 1 = 1099511627775 | 3*5**2*11*17*31*41*61681 |
| **Decimal repunits R_n = (10**n - 1)/9 for n = 2 to 20 with prime factorisation** | |
| R_2 | 11 |
| R_3 | 3*37 |
| R_4 | 11*101 |
| R_5 | 41*271 |
| R_6 | 3*7*11*13*37 |
| R_7 | 239*4649 |
| R_8 | 11*73*101*137 |
| R_9 | 3**2*37*333667 |
| R_10 | 11*41*271*9091 |
| R_11 | 21649*513239 |
| R_12 | 3*7*11*13*37*101*9901 |
| R_13 | 53*79*265371653 |
| R_14 | 11*239*4649*909091 |
| R_15 | 3*31*37*41*271*2906161 |
| R_16 | 11*17*73*101*137*5882353 |
| R_17 | 2071723*5363222357 |
| R_18 | 3**2*7*11*13*19*37*52579*333667 |
| R_19 | 1111111111111111111 |
| R_20 | 11*41*101*271*3541*9091*27961 |

Generated Table: Gaussian Primes and Sums of Two Squares:

| item | value |
|---|---|
| **Gaussian primes (first quadrant representatives a + b*i, a > 0, b >= 0) by norm up to 120** | |
| norm 2 | 1+1i |
| norm 5 | 1+2i, 2+1i |
| norm 9 | 0+3i, 3 |
| norm 13 | 2+3i, 3+2i |
| norm 17 | 1+4i, 4+1i |
| norm 29 | 2+5i, 5+2i |
| norm 37 | 1+6i, 6+1i |
| norm 41 | 4+5i, 5+4i |
| norm 49 | 0+7i, 7 |
| norm 53 | 2+7i, 7+2i |
| norm 61 | 5+6i, 6+5i |
| norm 73 | 3+8i, 8+3i |
| norm 89 | 5+8i, 8+5i |
| norm 97 | 4+9i, 9+4i |
| norm 101 | 1+10i, 10+1i |
| norm 109 | 3+10i, 10+3i |
| norm 113 | 7+8i, 8+7i |
| **Representations r_2(n) = 4*(d_1(n) - d_3(n)) for 1 <= n <= 50 with some representation** | |
| n = 1 | r_2 = 4; 0**2 + 1**2 |
| n = 2 | r_2 = 4; 1**2 + 1**2 |
| n = 4 | r_2 = 4; 0**2 + 2**2 |
| n = 5 | r_2 = 8; 1**2 + 2**2 |
| n = 8 | r_2 = 4; 2**2 + 2**2 |
| n = 9 | r_2 = 4; 0**2 + 3**2 |
| n = 10 | r_2 = 8; 1**2 + 3**2 |
| n = 13 | r_2 = 8; 2**2 + 3**2 |
| n = 16 | r_2 = 4; 0**2 + 4**2 |
| n = 17 | r_2 = 8; 1**2 + 4**2 |
| n = 18 | r_2 = 4; 3**2 + 3**2 |
| n = 20 | r_2 = 8; 2**2 + 4**2 |
| n = 25 | r_2 = 12; 0**2 + 5**2; 3**2 + 4**2 |
| n = 26 | r_2 = 8; 1**2 + 5**2 |
| n = 29 | r_2 = 8; 2**2 + 5**2 |
| n = 32 | r_2 = 4; 4**2 + 4**2 |
| n = 34 | r_2 = 8; 3**2 + 5**2 |
| n = 36 | r_2 = 4; 0**2 + 6**2 |
| n = 37 | r_2 = 8; 1**2 + 6**2 |
| n = 40 | r_2 = 8; 2**2 + 6**2 |
| n = 41 | r_2 = 8; 4**2 + 5**2 |
| n = 45 | r_2 = 8; 3**2 + 6**2 |
| n = 49 | r_2 = 4; 0**2 + 7**2 |
| n = 50 | r_2 = 12; 1**2 + 7**2; 5**2 + 5**2 |

Generated Table: Class Numbers of Imaginary Quadratic Fields (reduced forms counted exactly):

| item | value |
|---|---|
| **Fundamental discriminants D = -3 .. -200 and class number h(D)** | |
| D = -3 | h(D) = 1 |
| D = -4 | h(D) = 1 |
| D = -7 | h(D) = 1 |
| D = -8 | h(D) = 1 |
| D = -11 | h(D) = 1 |
| D = -15 | h(D) = 2 |
| D = -19 | h(D) = 1 |
| D = -20 | h(D) = 2 |
| D = -23 | h(D) = 3 |
| D = -24 | h(D) = 2 |
| D = -31 | h(D) = 3 |
| D = -35 | h(D) = 2 |
| D = -39 | h(D) = 4 |
| D = -40 | h(D) = 2 |
| D = -43 | h(D) = 1 |
| D = -47 | h(D) = 5 |
| D = -51 | h(D) = 2 |
| D = -52 | h(D) = 2 |
| D = -55 | h(D) = 4 |
| D = -56 | h(D) = 4 |
| D = -59 | h(D) = 3 |
| D = -67 | h(D) = 1 |
| D = -68 | h(D) = 4 |
| D = -71 | h(D) = 7 |
| D = -79 | h(D) = 5 |
| D = -83 | h(D) = 3 |
| D = -84 | h(D) = 4 |
| D = -87 | h(D) = 6 |
| D = -88 | h(D) = 2 |
| D = -91 | h(D) = 2 |
| D = -95 | h(D) = 8 |
| D = -103 | h(D) = 5 |
| D = -104 | h(D) = 6 |
| D = -107 | h(D) = 3 |
| D = -111 | h(D) = 8 |
| D = -115 | h(D) = 2 |
| D = -116 | h(D) = 6 |
| D = -119 | h(D) = 10 |
| D = -120 | h(D) = 4 |
| D = -123 | h(D) = 2 |
| D = -127 | h(D) = 5 |
| D = -131 | h(D) = 5 |
| D = -132 | h(D) = 4 |
| D = -136 | h(D) = 4 |
| D = -139 | h(D) = 3 |
| D = -143 | h(D) = 10 |
| D = -148 | h(D) = 2 |
| D = -151 | h(D) = 7 |
| D = -152 | h(D) = 6 |
| D = -155 | h(D) = 4 |
| D = -159 | h(D) = 10 |
| D = -163 | h(D) = 1 |
| D = -164 | h(D) = 8 |
| D = -167 | h(D) = 11 |
| D = -168 | h(D) = 4 |
| D = -179 | h(D) = 5 |
| D = -183 | h(D) = 8 |
| D = -184 | h(D) = 4 |
| D = -187 | h(D) = 2 |
| D = -191 | h(D) = 13 |
| D = -195 | h(D) = 4 |
| D = -199 | h(D) = 9 |

Generated Table: Farey Sequences, Totient Sums and Stern Diatomic Values:

| item | value |
|---|---|
| **Farey sequence length \|F_n\| = 1 + Phi(n) for n = 1..20** | |
| n = 1 | \|F_n\| = 2, phi(n) = 1 |
| n = 2 | \|F_n\| = 3, phi(n) = 1 |
| n = 3 | \|F_n\| = 5, phi(n) = 2 |
| n = 4 | \|F_n\| = 7, phi(n) = 2 |
| n = 5 | \|F_n\| = 11, phi(n) = 4 |
| n = 6 | \|F_n\| = 13, phi(n) = 2 |
| n = 7 | \|F_n\| = 19, phi(n) = 6 |
| n = 8 | \|F_n\| = 23, phi(n) = 4 |
| n = 9 | \|F_n\| = 29, phi(n) = 6 |
| n = 10 | \|F_n\| = 33, phi(n) = 4 |
| n = 11 | \|F_n\| = 43, phi(n) = 10 |
| n = 12 | \|F_n\| = 47, phi(n) = 4 |
| n = 13 | \|F_n\| = 59, phi(n) = 12 |
| n = 14 | \|F_n\| = 65, phi(n) = 6 |
| n = 15 | \|F_n\| = 73, phi(n) = 8 |
| n = 16 | \|F_n\| = 81, phi(n) = 8 |
| n = 17 | \|F_n\| = 97, phi(n) = 16 |
| n = 18 | \|F_n\| = 103, phi(n) = 6 |
| n = 19 | \|F_n\| = 121, phi(n) = 18 |
| n = 20 | \|F_n\| = 129, phi(n) = 8 |
| **Stern diatomic sequence s(n) for n = 0..40** | |
| s(0..20) | 0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, 1, 5, 4, 7, 3 |
| s(21..40) | 8, 5, 7, 2, 7, 5, 8, 3, 7, 4, 5, 1, 6, 5, 9, 4, 11, 7, 10, 3 |

==================== FALLBACK AND APPROXIMATION METHODS: DISCRETE NUMBER THEORY ====================

Fallback Diagnosis: Choosing a Method When Exact Number-Theoretic Computation Is Infeasible:

| situation | method and cost law |
|---|---|
| **Decision Table for Infeasible Exact Number-Theoretic Computation** | |
| Primality of n below 2**64 | deterministic Miller-Rabin with the seven bases 2, 325, 9375, 28178, 450775, 9780504, 1795265022 or the first twelve primes, or BPSW; cost 7 or 12 modular exponentiations of 64-bit numbers, no probability involved |
| Primality of a large random n, certificate not needed | trial division by primes below B (about 10**3 to 10**4) then strong probable prime test to base 2 plus a strong Lucas test (BPSW) or t random Miller-Rabin bases with error at most 4**(-t); cost t*O(k*M(k)) for k-bit n |
| Primality with a proof required | ECPP (heuristic O~(k**4)) with a verifiable certificate, APR-CL for a few thousand digits without certificate, Pocklington or Proth or Lucas-Lehmer when n-1 or n+1 or the special form is partly factored; AKS only for theory |
| Smallest prime factor of unknown size | trial division to 10**6, Pollard rho to about 10**12-10**20 factors, p-1 and p+1 with B1 about 10**6-10**8 and stage 2, then ECM with growing B1 until the expected curves for the target digit size are spent, then QS below about 100 digits or NFS above |
| Number of special form a**n +- b**m | algebraic (cyclotomic, Aurifeuillian) splitting first, then SNFS with exponent (32/9)**(1/3) instead of (64/9)**(1/3), ECM on the cyclotomic cofactors |
| Discrete logarithm in a prime-order subgroup | Pollard rho with distinguished points in O(sqrt(q)) group operations and O(1) memory; kangaroo when the exponent lies in a short interval; BSGS when memory is cheap and time must be deterministic |
| Discrete logarithm with smooth group order | Pohlig-Hellman with the order factored: cost O(sum e_i*(ln n + sqrt(p_i))); index calculus or NFS-DL for the multiplicative group of a finite field of 512 bits and up (precomputation plus individual descents) |
| Prime counting pi(x) for large x | segmented sieve below about 10**12, Lucy or Meissel-Lehmer from there, Deleglise-Rivat or Gourdon in O(x**(2/3)) up to 10**25 and beyond, Riemann R(x) or li(x) as an estimate with a proved error bound only under RH |
| Sum of an arithmetic function up to x | Dirichlet hyperbola with a sieve up to x**(2/3) for convolutions of multiplicative functions, Min-25-type or Lucy-type prime-sum sieves in O(x**(3/4)/ln x) for additive functions of primes, Perron/Mellin asymptotics for estimates |
| Pell equation with huge solution | compute the continued fraction period and the regulator, keep the fundamental unit in compact (product) representation, or decide size by the class number formula h*R = sqrt(D)*L(1, chi_D)/2 and numerical L-values |
| Integer relation or minimal polynomial from a numerical value | LLL or PSLQ with at least n*log10(H) correct digits for n terms and coefficients up to H; verify the relation to more digits than used |
| Exact computation with rational data | modular method: compute modulo many word-size primes (or one p-adic lift) and rebuild by CRT and rational reconstruction with a Hadamard-type bound to know when to stop |

Probabilistic Primality: Error Bounds and Randomisation:
Miller-Rabin Worst-Case Bound: for any odd composite n at most (n-1)/4 of the bases in [1, n-1] are strong liars, so t independent uniform bases leave error probability below 4**(-t) (64 rounds give 2**(-128)); the bound is attained by n = 9 only at (n-1)/4 and is generally far from tight
Damgard-Landrock-Pomerance Average Bound: for a uniformly random odd k-bit integer n and t rounds of Miller-Rabin the probability that a composite is accepted is at most k**(3/2)*2**t*t**(-1/2)*4**(2 - sqrt(t*k)) for 3 <= t <= k/9 and k >= 100 (standard statement; k = 1024, t = 5 gives about 2**(-120), machine-checked arithmetic); this is the right bound for key generation, while 4**(-t) is the bound for adversarial n
Random Candidate Versus Adversarial Candidate: if the candidate is chosen by an adversary (Arnault's 397-digit composite is a strong pseudoprime to all primes below 307) bases must be random and independent per call; fixed small-prime bases are safe only below their proved limits (2**64 for twelve prime bases)
Rounds Versus Bit Length: 4**(-t) requires t = 40 for 2**(-80) and t = 64 for 2**(-128) in the worst case, while a random 1024-bit candidate needs 5 rounds at most for 2**(-80) under the average bound; the cost of trial division and a base-2 test dominates, so many libraries test base 2 first
Sieve Before Test: strip candidates divisible by primes below B using a precomputed wheel or incremental sieve; the survivors are a fraction about e**(-gamma)/ln B = 0.5615/ln B of all integers (Mertens), so B = 2000 removes about 92.6 percent of the integers before any exponentiation (machine-checked)
Incremental Search With Sieving: choose a random start n_0, sieve the window n_0 + 2*j (j < 2**16) with small primes and test survivors in increasing order; the number of base-2 tests per prime found is about ln(n)*0.5615/ln B = 0.3892*b/ln B for b-bit n (52 for b = 1024, B = 2000) and the prime found is biased toward primes that follow long gaps, which does not matter for RSA but matters for protocols requiring uniform primes (machine-checked at small sizes)
Baillie-PSW Reliability: no counterexample is known although heuristics say infinitely many exist; the numbers of strong pseudoprimes to base 2 and strong Lucas pseudoprimes are disjoint up to 2**64 (verified exhaustively, Feitsma-Galway lists), so BPSW is deterministic below 2**64 and a very strong probabilistic test above
Frobenius Quadratic Test: Grantham's test with a random quadratic polynomial has error below 1/7710 per round (an effective constant better than Miller-Rabin's 1/4 in the worst case, at about three times the cost per round), based on x**(n+1) = Q (mod n) conditions in Z/nZ[x]/(x**2 - P*x + Q)
Solovay-Strassen Versus Miller-Rabin: Euler-Jacobi rounds have error at most 1/2 and are dominated by Miller-Rabin (every strong liar is an Euler liar), so Miller-Rabin is preferred for the same cost; the Jacobi symbol is needed only for Lucas parameter selection
Primality Test Costs: one Miller-Rabin round on a k-bit number costs about k modular squarings, i.e. O(k*M(k)) bit operations with M(k) = O(k log k) schoolbook-free multiplication; the Lucas test costs about 2 to 3 times a Miller-Rabin round; ECPP O~(k**4); AKS O~(k**6) (the first quantities machine-checked as operation counts in square-and-multiply)
Zero-Knowledge of the Test Outcome: composite answers are always certain (a witness exists and can be exhibited), prime answers are certain only with a certificate; therefore a composite verdict never needs re-testing and a prime verdict needs either the quoted error bound or a certificate (Pratt, Pocklington, ECPP)

Sieving, Segmentation and Wheel Optimisations:
Cache-Aware Segmented Sieve: choose the segment to fit L1 (about 32 KiB of bytes or 256K candidates when one bit per candidate), keep for every sieving prime the next multiple offset between segments, and use buckets (lists of hits per future segment) for primes larger than the segment size so that every hit costs one cache-resident write; time O(n ln ln n), memory O(sqrt(n) + segment), practical throughput several 10**9 candidates per second per core
Bit-Packed Wheel Mod 30: the 8 residues 1, 7, 11, 13, 17, 19, 23, 29 mod 30 are stored one bit each in a byte, so each byte covers 30 integers (3.75 per bit), and a precomputed 8x8 table gives the byte index and bit mask of the next multiple of p for each residue class; it cuts memory by a factor of 3.75 versus one bit per integer and removes the multiples of 2, 3, 5 from the loop
Pre-Sieving With Repeating Patterns: the pattern of multiples of 7, 11, 13, 17, 19 repeats with period 7*11*13*17*19 = 323323, so a segment is initialised by copying the pattern once and sieving only primes >= 23; the primes 7..19 carry about 27 percent of the marking work that remains after the wheel mod 30 at n = 10**9 (machine-checked arithmetic)
Marking Count Law: the number of marks made by the primes up to B on an interval of length L is L*sum_(p <= B) 1/p = L*(ln ln B + M) with M = 0.2615 (Mertens), so removing the multiples of 2, 3, 5 by a wheel eliminates (1/2 + 1/3 + 1/5)/(ln ln sqrt(n) + M) = 1.0333/2.60 = 40 percent of all marks at n = 10**9 (machine-checked at n = 10**6)
Segment Alignment Rule: for a segment [lo, hi) and sieving prime p start at max(p**2, ceil(lo/p)*p); starting at p**2 inside a segment above p**2 or at lo itself is the standard off-by-one failure and marks primes (p itself) as composite when lo <= p (machine-checked)
Counting Without Storing: sieving prime counting (Legendre and later) needs only popcounts of segments, so counting pi(10**12) needs a few seconds per core with bit-packed segments and zero output storage; for primes in an interval [x, x + 10**9] sieve with the primes up to sqrt(x + 10**9)
Prime Counting Parameter Choice: in Deleglise-Rivat choose y about alpha*x**(1/3)*(ln x)**3 (alpha tuned experimentally, around 0.1-1), compute the leaves of the Meissel-Lehmer recursion by a segmented sieve over [1, x/y], and the special leaves by a Fenwick (binary indexed) tree for the partial sieve counts, which gives O(x**(2/3)/ln**2 x) time and O(x**(1/3)*ln**3 x) memory
Lucy Hedgehog in Practice: the O(x**(3/4)) recurrence needs about x**(3/4) = 5.6*10**9 elementary updates for pi(10**13) with O(sqrt(x)) integers of memory (vectorised loops make this practical); the same recurrence with another initial completely multiplicative function computes sums of primes and of p**k over primes, and with an extra pass sums of general multiplicative functions (Min_25 sieve) in O(x**(3/4)/ln x) after pruning
Segmented Factoring: to factor all integers in [x, x + N) sieve the primes up to sqrt(x + N), accumulating prime exponents and a running cofactor per slot; the cost is N*ln ln(x + N) additions plus N divisions for the exponents, used by Goldbach, Mertens and divisor-sum verifications over 10**9-length ranges
Linear Sieve for Multiplicative Tables: Euler's linear sieve computes phi, mu, sigma, tau for all k <= n in O(n) time and O(n) memory using the least prime factor and the multiplicativity update f(i*p) = f(i)*f(p) (p not dividing i) or f(i*p) = f(i)*p (phi, p dividing i)
Bernstein Batch Smoothness Detection: given many integers x_i and the product P of the primes up to B, compute P mod x_i by a remainder tree and then (P mod x_i)**(2**e) mod x_i with e = ceil(log2 of the largest exponent), whose gcd with x_i is the B-smooth part; the total cost is quasi-linear in the input size (about M(n)*ln**2 n for n total bits) and is the standard way to find smooth cofactors in the relation-collection phase of NFS (machine-checked small case)
Remainder and Product Trees: the product tree of m numbers costs O(M(n)*log m), the remainder tree for P mod x_i for all i also O(M(n)*log m) (Bernstein), and with fast multiplication these give batch gcd (Heninger et al.) and simultaneous modular reduction used in CRT reconstruction and batch factoring of RSA moduli sharing primes

Heuristics in Factoring and Discrete Logarithm:
Dickman Smoothness Probability: the proportion of integers up to x that are x**(1/u)-smooth is rho(u) + O(1/ln x) with rho(u) = 1 for 0 <= u <= 1 and u*rho'(u) = -rho(u - 1); rho(2) = 1 - ln 2 = 0.3069, rho(3) = 0.0486, rho(4) = 0.00491, rho(5) = 3.55*10**(-4), rho(6) = 1.96*10**(-5), and rho(u) = u**(-u*(1 + o(1))); at finite x the count is larger by an O(1/ln x) correction (Psi(10**6, 10**3)/10**6 = 0.344 against rho(2) = 0.307, machine-checked)
Optimal Factor Base Heuristic: for the quadratic sieve the relations needed are about pi(B) + 1 and the probability that a value of size about sqrt(n)*M is B-smooth is rho(u) with u = ln(sqrt(n)*M)/ln B; minimising total cost gives B = L_n[1/2, 1/2], M = B**(1+o(1)) and total cost L_n[1/2, 1]; the same optimisation for Dixon yields L_n[1/2, 2] and for CFRAC L_n[1/2, sqrt(2)] (machine-checked constants)
ECM Smoothness Model: the order of a random elliptic curve modulo p behaves like a random integer in the Hasse interval, so one curve succeeds with probability about rho(u) for u = ln p/ln B1 (stage 1 only), and the expected number of curves is about 1/rho(u), with stage 2 and extra torsion reducing it by a modest factor (simulated: for p = 10007 and B1 = 30 the fraction of powersmooth orders is 0.145 against rho(u) = 0.088 at u = 2.71, the same order of magnitude)
ECM Parameter Choice: for target factor of d digits choose B1 near exp(sqrt(ln p*ln ln p)/sqrt(2)), B2 about 50-100 times B1, and curves until the cumulative success probability exceeds 1 - 1/e per expected-curve unit; abort and move on to QS or NFS when the work exceeds the estimated NFS time (use the L-notation estimate to compare)
NFS Cost Estimate: with L_n[1/3, (64/9)**(1/3)] and the o(1) term ignored, a 795-bit n costs about 2**78 operations and a 1024-bit n about 2**87, a ratio near 600 consistent with the reported 500 times RSA-240; this is a trend line, true costs differ by constants and by the polynomial selection and filtering quality (machine-checked arithmetic)
NFS Parameter Heuristics: degree d of the polynomial about (3*ln n/ln ln n)**(1/3) (about 5 for 150 to 200 digits, 6 above), factor base bound B and sieve area A balanced so that the number of smooth pairs exceeds the number of primes in both factor bases; large primes up to 2**(30..40) with the double-large-prime variation multiply the relation yield by 2-3
Sparse Linear Algebra Stage: the GF(2) system for QS or NFS is N x N with about 100 nonzeros per row after filtering, solved by block Wiedemann or block Lanczos with 64-bit blocks in about N**2*w/64 word operations, which dominates the memory and communication needs; the matrix size N is reduced by singleton and clique removal and merging before the solver
Rho Walk Quality: the maps x**2 + c (factoring) and the three-way partition (logarithm) deviate from a random mapping; Teske's r-adding walks with r >= 16 to 20 partitions are within a few percent of the random-walk bound sqrt(pi*n/2) while the 3-way walk is slower (Floyd step counts in a subgroup of order about 2*10**4 were 1.18 and 0.90 times sqrt(pi*q/2) for the 3-way and the 20-adding walk, 150 trials each, machine-checked); always check the degeneracy b = b' (mod n) and restart with new constants
Distinguished-Point Memory Trade: store only points whose representation has about log2(sqrt(n)/m) leading zero bits; with m processors the expected wall-clock cost is sqrt(pi*n/2)/m plus the walks to the next distinguished point, and expected memory is about m*c points; collisions between a walk and itself (useless cycles) are detected by bounding walk length by 20/theta
Safe Parameter Equivalences: by the L-notation costs, 1024-bit factoring or finite-field logarithm is about 80-bit work, 2048 bits about 112, 3072 bits about 128, 7680 bits about 192 and 15360 bits about 256 (NIST SP 800-57), against elliptic curves of 160, 224, 256, 384, 521 bits for the same levels, because the ECDLP has only the square-root generic cost
Pohlig-Hellman Cost Estimate: for a group of order n with largest prime factor P the cost is about sqrt(pi*P/2) group operations for the top prime plus about ln n exponentiations per prime-power digit for the rest, so a 512-bit prime p with largest prime factor 2**64 of p - 1 costs about 2**32 group operations; ECM or p-1 on the group order identifies smoothness cheaply before the search starts

p-adic and Floating-Point Approximation:
Dixon p-adic Linear Solving: solve A*x = b over Q by computing A**(-1) mod p once, lifting x = sum x_i*p**i with x_i = (A**(-1)*r_i) mod p, r_(i+1) = (r_i - A*x_i)/p, until p**k exceeds twice the product of the Hadamard bounds of A and b, then rational reconstruction; cost O(n**3) once and O(n**2) per lifted digit, O(n**3*log \|\|A\|\|) word operations in total, against intermediate-expression swell for naive rational Gaussian elimination (machine-checked small case)
Precision Loss in p-adic Arithmetic: subtracting p-adic numbers of equal leading digits loses precision equal to the valuation of the difference, and division by p**v loses v digits; the relative precision (floating p-adic) and absolute precision (fixed-point) models differ, and Newton iteration doubles correct digits only if the derivative is a unit
Hensel Lifting of Factorisations: a factorisation of a polynomial modulo p lifts quadratically to p**(2**j) (Zassenhaus), the recombination step is exponential in the worst case and is replaced by the van Hoeij LLL-based knapsack lattice, giving polynomial-time factoring over Q in practice
Schoof, SEA and p-adic Point Counting: the group order of an elliptic curve over F_q is computed by Schoof in O(log**8 q) (O(log**5 q) with fast arithmetic), by the Elkies-Atkin refinement SEA in heuristic O(log**4 q), and for q = p**n with p fixed by the p-adic methods of Satoh (elliptic) and Kedlaya (hyperelliptic) in O~(n**2) time; these enable ECPP and the generation of cryptographic curves
Floating-Point Hazard of Square Roots: int(sqrt(n)) is wrong for n above about 2**52 because double precision has 53 bits (machine-checked: isqrt(10**30 + 1) differs from int(sqrt(10**30 + 1))), so use exact integer Newton isqrt for perfect-square, perfect-power and Fermat tests
Floating-Point Hazard of Digit Counts: floor(log10(n)) + 1 miscounts when n is near a power of 10 (log10(999999999999999999) rounds to 18.0 in double precision, giving 19 instead of 18 digits), so use exact len(str(n)) or compare against precomputed powers of ten (machine-checked)
Riemann R(x) Approximation of pi(x): R(x) = sum_(k >= 1) mu(k)/k*li(x**(1/k)) approximates pi(x) far better than li(x): at x = 10**6 the errors are R - pi = 29.3 against li - pi = 129.5 and at x = 10**9 they are -78.6 against 1701.0 (machine-checked with a 80-digit Ramanujan series for li); the error is of order sqrt(x)/ln x, and only an RH-conditional bound abs(pi(x) - li(x)) < sqrt(x)*ln(x)/(8*pi) for x >= 2657 is known, so R(x) is an estimate and not a certificate
Prime Zeta Function Acceleration: P(s) = sum_p p**(-s) = sum_(k >= 1) mu(k)/k*ln(zeta(k*s)) converges geometrically for s >= 2 (terms decay like 2**(-k*s)), giving P(2) = 0.45224742004106549850...; this evaluates Euler-product constants (Artin, twin prime, Mertens) to hundreds of digits after finitely many explicit prime factors (machine-checked)
Euler Product Constants With Tail Correction: the twin prime constant C_2 = prod_(p > 2) (1 - 1/(p-1)**2) = 0.6601618158468695739... is computed from the explicit product over p <= P and the tail ln(1 - 1/(p-1)**2) = -sum_(k >= 1) c_k*p**(-k) summed through the prime zeta function, which gains about 3 digits per factor of P versus the raw product (machine-checked to 12 digits)
Riemann-Siegel and Odlyzko-Schonhage: zeta on the critical line at height t is evaluated with about sqrt(t/(2*pi)) terms by the Riemann-Siegel formula, and batches of values near t are obtained in O(t**eps) amortised time each by Odlyzko-Schonhage fast multipoint evaluation; with interval arithmetic this verified the Riemann hypothesis up to height 3*10**12
Monte Carlo Estimates of Prime Density: the density of primes in a huge interval is estimated by testing N random members with BPSW; the standard error is sqrt(p*(1 - p)/N) with p = 1/ln n, so relative error 1/sqrt(N*p) (about 1 percent after 10**4 primes found); this estimates counts of structured families (Sophie Germain, k-tuples) with rigorous binomial confidence intervals
Exact Modular Arithmetic Versus Floating Point: integers beyond 2**53 lose exactness in double precision, and a*b mod m with a, b near 2**63 overflows 64-bit registers (wrap-around gives a wrong residue, machine-checked); use 128-bit products, Montgomery or Barrett reduction, or multiprecision integers rather than floating-point tricks for any proof-relevant number theory

Lattice-Based Heuristics and Integer Relations:
Geometric Series Assumption: after BKZ the Gram-Schmidt norms \|\|b*_i\|\| decrease geometrically, log\|\|b*_i\|\| = log\|\|b_1\|\| - (i-1)*log(alpha), with the quality summarised by the root Hermite factor delta_0 = (\|\|b_1\|\|/det L**(1/n))**(1/n); LLL gives about 1.0219, BKZ with blocksize beta about ((beta/(2*pi*e))*(pi*beta)**(1/beta))**(1/(2*(beta-1))) (Chen-Nguyen asymptotic)
Gaussian Heuristic Predictions: the expected shortest vector is sqrt(n/(2*pi*e))*det(L)**(1/n); a lattice vector much shorter than this (a planted unique shortest vector with gap lambda_2/lambda_1 > c*delta_0**n) is found by BKZ, which is the success criterion for the embedding technique in knapsack, NTRU and LWE-style problems
Extreme Pruning Enumeration: enumeration with a pruning bound on the partial sums at each level succeeds with a small probability p but costs far less than p times the full enumeration, and restarting on randomised reduced bases gives a net speedup of about 2**(n/4) over full enumeration (Gama-Nguyen-Regev); sieving at 2**(0.292*n) overtakes enumeration around n = 80 (implementation dependent)
Floating-Point LLL: LLL needs the Gram-Schmidt coefficients to precision about 1.6*d + log B bits (Nguyen-Stehle L2) instead of exact rationals, with a lazy size-reduction and Cholesky update; failure shows as an infinite loop or non-LLL-reduced output, diagnosed by recomputing the Gram-Schmidt coefficients exactly after termination
Integer Relation Digits Rule: to detect a relation sum a_i*x_i = 0 with \|a_i\| <= H among n real numbers by LLL or PSLQ one needs about n*log10(H) correct digits of the x_i, and a relation found to fewer digits than this is not evidence; verify with 2n*log10(H) digits, as the probability of an accidental relation is about H**(-n)*10**(digits)
Coppersmith Heuristic Parameters: the small-root bound N**(beta**2/d) is approached as the lattice dimension m grows like 1/eps, with LLL time polynomial in m (practically m up to 50-100); the lattice basis rows are x**i*f**j*N**(m-j) and the output polynomial is solved over Z by resultants or root finding; the method is heuristic (independence of the first two reduced vectors) in the multivariate case
Simultaneous Approximation Versus Continued Fractions: for one real number the continued fraction gives the best approximations with certainty in O(M(n)*log n); for several reals LLL gives denominators within 2**(n*(n+3)/4) of optimal in polynomial time and in practice within a small constant, which is the working tool when no Euclidean structure exists
Subset-Sum Density Law: LLL and BKZ solve random subset-sum instances of density d = n/log2(max a_i) below about 0.9408 in moderate dimension (the solution is a short vector in the embedding lattice); instances of density near 1 are the hardest and are attacked by exponential combinatorial algorithms with time 2**(0.337*n) (Howgrave-Graham-Joux), 2**(0.291*n) (Becker-Coron-Joux)

Certification and Error Control:
Certificate Types: prime (Pratt, Pocklington, ECPP certificates, all verifiable in polynomial time without trusting the prover), composite (a factor or a Miller-Rabin or Fermat witness), factorisation (product equals n plus certificates for every prime factor), discrete logarithm (exponentiate), Pell solution (substitute), gcd (Bezout identity), class number (not simple, needs the group structure)
Verification by Multiplication: any claimed factorisation is checked by multiplying the factors and testing the primality of each by a deterministic or certified test; for a claimed discrete logarithm check g**x = h; for a Pell solution check x**2 - n*y**2 = 1 exactly in integers (machine-checked for the table values)
Pocklington Certificate Verification: given n, a factorisation of F dividing n - 1 with F > sqrt(n), and witnesses a_q for each prime q dividing F, verify a_q**(n-1) = 1 and gcd(a_q**((n-1)/q) - 1, n) = 1 with O(omega(F)) modular exponentiations; the primality of the q is shown recursively, giving a tree of size O(log n)
Two-Method Agreement Check: compute pi(x) by Lucy and by Deleglise-Rivat, or a divisor sum by the hyperbola method and by direct summation on a smaller range, and accept only identical results; for a probabilistic claim (strong pseudoprime) a second independent base or the Lucas test is the independent check
Modular Verification of Identities: an integer identity f = g of degree d and bounded height is verified by evaluating modulo random primes p of 64 bits at random points; the error probability of a false identity passing is at most d/p per trial (Schwartz-Zippel) plus the probability of the prime dividing the difference, and k independent trials give error below (d/p)**k
Verified LLL Output: a claimed reduced basis is certified by providing the unimodular transformation U (det U = +-1, integer entries), checking B' = U*B and recomputing the exact Gram-Schmidt coefficients to confirm size-reduction and the Lovasz condition (machine-checked in the dimension 3 to 5 tests)
Interval Arithmetic for li and Zeta Sums: enclosing sum_(p <= x) 1/p, li(x) and truncated Euler products by rigorous bounds uses Euler-Maclaurin with explicit remainder and the Rosser-Schoenfeld or Dusart inequalities for the tail, giving certified two-sided bounds for constants like Mertens', Artin's and the twin prime constant
Checking Claims at the Boundary: when a claim is verified up to a bound (Goldbach below 4*10**18, Riemann hypothesis zeros below height 3*10**12, Miller-Rabin base sets below their limits) it must not be extrapolated; the bases 2, 3, 5, 7 certify primality only for n < 3215031751 and nothing is implied above it

Failure Cases and Counterexamples of Each Fallback Method:
Fixed-Base Miller-Rabin Failure: Arnault's 397-digit Carmichael number passes all prime bases up to 307 and was reported prime by a computer algebra system that used the bases 2, 3, 5, 7, 11, so fixed small bases must never be applied to adversarial or unbounded input
Fermat Test Failure: Carmichael numbers (561, 1105, 1729, ...) are pseudoprimes to every coprime base, so a Fermat test with bases coprime to n cannot detect them; only bases sharing a factor or the strong test detects them; the number of Carmichael numbers below x exceeds x**(2/7)
Pollard Rho Failures: rho returns gcd = n when the cycles modulo all prime factors close at the same step and must be restarted with another constant c (avoid c = 0 and c = -2); for n = p**2 it finds p at the usual cost but code expecting two distinct primes must run a perfect-power test first; trial division must precede it because tiny factors give a useless cycle
Pollard p-1 Failure: the method returns 1 when no prime factor has a powersmooth p - 1 within B and returns n when all factors are found at once (then reduce B or use the single prime-power steps); the bound must cover the largest prime power dividing p - 1, not only the largest prime
ECM Failure: the gcd equals n when two prime factors are found in the same step (retry with smaller B1 or another curve); stage-1 failure means B1 is too small for the target factor, which more curves at the same B1 only partly repair; the work to find a d-digit factor grows like L_p[1/2, sqrt(2)] regardless of the size of n
Quadratic Sieve Failure: QS needs n to be a nonsquare with no tiny factors (strip them by trial division) and fails for prime powers (perfect-power test) and for n with factors close to each other only by taking more relations; with fewer relations than the factor base size the linear algebra has no dependency
NFS Failure Modes: bad polynomial pair (small alpha, large coefficients) can multiply the sieving time by 10 or more; singleton removal can discard too many relations leaving no dependency, in which case sieving continues; the square root step may fail to give a square in both fields (use more dependencies)
Fermat Difference-of-Squares Failure: needs (p + q)/2 - ceil(sqrt(n)) + 1 steps, so it is exponentially slow when p is much smaller than q and fast only when p and q are close (RSA key generation requires \|p - q\| above 2**(b/2 - 100))
Discrete Log Rho Degeneracy: a collision with b = b' (mod n) gives no information (probability 1/n per collision); detect and restart; with n composite (non-prime order) the equation (b' - b)*x = a - a' has gcd(b' - b, n) solutions and must be solved by a short enumeration
BSGS Memory Failure: the table needs sqrt(n) entries (2**40 entries for a 80-bit group is infeasible), so for large n use rho with distinguished points; hash collisions only slow BSGS but never corrupt the answer because the candidate is verified by exponentiation
Index Calculus Failure: the relations determine the factor-base logarithms only modulo the part of the group order for which the linear system has full rank, so a system that is rank-deficient modulo a prime divisor of p - 1 leaves part of the answer undetermined, which the Pohlig-Hellman step must supply; the factor base must also be large enough that relations among the first primes exist
Pell Equation Failure of Naive Search: scanning y until n*y**2 + 1 is a square needs about 10**28 steps for n = 991 (y_1 = 12055735790331359447442538767); use the continued fraction or the chakravala method, and keep the output in compact representation when the digit count O(sqrt(n)*ln n) is too large to print
Lattice Reduction Failure: floating-point LLL with insufficient precision cycles or returns a basis violating the Lovasz condition; the output of LLL is not a shortest-vector solver, and BKZ with small block size may miss a unique shortest vector when the gap is below c*delta_0**n
Overflow Failure: 32-bit or 64-bit multiplication a*b mod m overflows for m above 2**32 (resp. 2**63), so Miller-Rabin silently gives wrong answers on large inputs (machine-checked wrap-around example); the remedy is wide (128-bit) multiplication, Montgomery or Barrett reduction, or arbitrary-precision integers
Heuristic Versus Proof: the running times L_n[1/2, 1] (QS), L_n[1/3, c] (NFS), L_p[1/2, sqrt(2)] (ECM and index calculus) are heuristic and the quoted constants ignore o(1) terms, so extrapolating to other sizes by the leading term only gives order-of-magnitude estimates, and unconditional bounds are weaker (Dixon L_n[1/2, 2])

Modular Arithmetic Kernels and Batch Techniques:
Montgomery Batch Inversion: to invert k residues a_1..a_k modulo n compute the prefix products P_i = a_1*...*a_i, invert P_k once, then recover a_i**(-1) = P_(i-1)*(P_k**(-1) * a_(k)*...*a_(i+1)) going backwards; cost 1 inversion and 3(k-1) multiplications instead of k inversions, the standard device in rho, ECM stage 2, affine elliptic-curve arithmetic and Pollard p-1 stage 2 (machine-checked)
Montgomery Ladder for x-Only Curve Arithmetic: on B*y**2 = x**3 + A*x**2 + x the x-coordinates of m*P, n*P and (m-n)*P give (m+n)*P by differential addition (4M + 2S) and 2*m*P by doubling (2M + 2S + 1 multiplication by the constant (A+2)/4), so each scalar bit costs 7M + 4S with no inversion and a regular, constant-time pattern; it underlies ECM stage 1 and X25519 (machine-checked against affine arithmetic)
Sliding-Window Exponentiation Cost: for an n-bit exponent with window w the cost is about n squarings plus n/(w + 1) multiplications plus 2**(w-1) - 1 precomputation multiplications; for n = 1024 the model minimum is at w = 6 (about 1201 multiplications), w = 5 gives about 1210, against 1536 for plain binary square-and-multiply (machine-checked model; implementations choose w = 5 to limit storage)
CRT Speedup for Exponentiation: computing a**d mod p*q as two exponentiations modulo p and q with exponents d mod (p-1) and d mod (q-1), recombined by Garner's formula, costs about one quarter of one full-size exponentiation (each half-size exponentiation costs 1/8 with schoolbook multiplication), a factor 4 that RSA implementations use (and a fault in one half leaks a factor by gcd)
Fast Multiplication Hierarchy: schoolbook O(n**2), Karatsuba O(n**1.585), Toom-Cook-3 O(n**1.465), Schonhage-Strassen O(n log n log log n) and Harvey-van der Hoeven O(n log n); in practice crossover thresholds are about 30 to 100 words for Karatsuba and several thousand words for FFT multiplication, and number-theoretic transforms give exact FFT convolution over word-size primes (see the NTT catalog)
Newton Division and Reduction: a reciprocal to n bits is found by Newton iteration x_(k+1) = x_k*(2 - a*x_k) with precision doubling at about 2M(n) total cost; division and modular reduction by a fixed modulus then cost about 2M(n) to 3M(n) with Barrett reduction, and Montgomery or Shoup precomputation removes the division entirely for repeated reductions
Fast Jacobi Symbol and Gcd Tower: the Jacobi symbol (a/n) of n-bit numbers costs O(M(n) log n) by the half-gcd recursion (Schonhage), the same cost as gcd and extended gcd, against O(n**2) for the classical Euclid-like loop; the speed matters in Lucas parameter search and Tonelli-Shanks
Square Roots Modulo Many Primes: batch square roots modulo the primes of a factor base (the sieve roots of x**2 = n in QS and NFS) use Tonelli-Shanks with the nonresidue and the 2-power part precomputed per prime, or Cipolla for primes with large 2-adic valuation; for p = 3 (mod 4) one exponentiation a**((p+1)/4) suffices
Brent-Suyama Extension for Stage 2: replace the stage-2 multiples of g by the values of a polynomial such as x**e or a Dickson polynomial D_e(x) at points x in the stage-2 range, so that more group orders with a second large prime factor are caught for the same number of group operations (e = 6, 12, 30, 210 are common); the gain in success probability is modest and costs nothing in stage 1
Pollard p-1 FFT Continuation: stage 2 as polynomial evaluation: g**(q_i) values for the primes q_i in (B1, B2] are obtained from a convolution of two sequences of length about sqrt(B2) computed by FFT, giving O(sqrt(B2)*log B2) group operations and allowing B2 near 10**14 and above, which explains why modern p-1, p+1 and ECM use B2 far larger than B1
Coppersmith Factoring Factory: when many integers of the same size are factored, the NFS relation collection for a common polynomial pair can be shared, lowering the cost per integer from L_n[1/3, 1.923] to L_n[1/3, 1.639] after a precomputation of L_n[1/3, 1.901]; it changes the economics of attacking many moduli of the same size and is a standard result (Coppersmith 1993)
Special-q Lattice Sieve: for each special-q (a prime ideal in the algebraic field) sieve only the pairs (a, b) whose norm is divisible by q, a two-dimensional lattice of index q, using a reduced basis of that lattice so that the sieve region is a rectangle and the norms are smaller; this is the sieve used in NFS records
Polynomial Selection for NFS: choose the base-m or Kleinjung degree-d polynomial f with a root m modulo n and small coefficients, optimise by translation and rotation and score by Murphy's E or alpha (the effect of small primes on smoothness); good selection can shorten sieving by factors of several and is typically a small share of the total time
Wiedemann and Lanczos Over GF(2): the nullspace of an N x N sparse matrix with w entries per row is found from the minimal polynomial of a Krylov sequence in about 2N matrix-vector products (Wiedemann), N**2*w word operations in total, parallelised by blocking (block Wiedemann with block size 64 or more), the final stage of QS and NFS
Smooth Part by Product Tree: the B-smooth part of n integers of b bits costs a quasi-linear number of operations with product and remainder trees, versus n*pi(B) trial divisions; it replaces ECM-based cofactor checks in the cofactorisation step of NFS and sieving relation collection (see Bernstein batch smoothness detection)
Counting Algorithms and Summation Kernels:
Voronoi and Vinogradov for the Divisor Sum: the divisor summatory function D(x) = sum_(n <= x) d(n) is computed exactly in O(x**(1/3)*log x) time by Voronoi-type summation with the Euler-Maclaurin treatment of the hyperbola, versus O(sqrt(x)) for the hyperbola method and O(x) for the direct sum, so D(10**18) needs about 10**6 operations (standard statement, not machine-checked)
Mertens Function in O(x**(2/3)): M(x) = sum_(n <= x) mu(n) is computed by the recurrence M(x) = 1 - sum_(d >= 2) M(x/d) over the O(sqrt(x)) distinct values of floor(x/d) with a linear sieve below x**(2/3); the Deleglise-Rivat variant reaches O(x**(2/3)*(ln ln x)**(1/3)) and M(10**16) is known (machine-checked recurrence at x <= 10**6)
Summatory Totient in O(x**(2/3)): Phi(x) = x(x+1)/2 - sum_(d >= 2) Phi(x/d) with memoisation on the distinct values of floor(x/d) and a sieve of phi below x**(2/3); Phi(10**10) takes about 5*10**6 operations (machine-checked recurrence at x <= 10**6)
Dirichlet Series Inversion for Sums: when the Dirichlet series F(s) of a multiplicative function factors as a product of known zeta powers and a rapidly convergent Euler tail, the summatory function is x*P(ln x) + error from the Perron integral, with the polynomial P read off the Laurent expansion of F(s)*x**s/s at s = 1 and the error controlled by the zero-free region (see the asymptotics catalog)
Goldbach and Gap Verification Kernels: verifying that every even n up to N is p + q needs for each n the least p with n - p prime, which averages O(ln n) trials with a prime bitmap, so the segmented-sieve verification to 4*10**18 is dominated by sieving, not by the search (machine-checked the average number of trials below 10**6)
Shanks Infrastructure: the regulator and fundamental unit of a real quadratic field are found by baby-step giant-step in the infrastructure of reduced principal ideals in O(D**(1/4 + eps)) steps (heuristic), a square-root speedup over the O(D**(1/2)) continued fraction period, and Buchmann's subexponential methods give class group and regulator in L_D[1/2, c] time
Sieving Polynomial Values: to find all n in a window with f(n) smooth for an integer polynomial f, compute the roots r of f modulo each prime p of the factor base once (Tonelli-Shanks or Hensel), sieve the progressions r + p*k with logarithms, and verify survivors; this is the quadratic sieve inner loop and the rational and algebraic sieves of NFS
Certified Prime Counting Bounds: certified lower and upper bounds for pi(x) without computing it exactly come from explicit-formula bounds on theta(x) and psi(x) with zero-free regions, giving pi(x) = li(x) + O(x*exp(-c*sqrt(ln x))) with explicit c (Platt-Trudgian, Buethe), adequate for proving inequalities like pi(x) < li(x) in the proven range
Sums Over Primes by Lucy and Min-25: the table of prime sums S_k(v) = sum_(p <= v) p**k for all v = floor(x/m) is built in O(x**(3/4)) by the Lucy recurrence and then sums of multiplicative functions follow in O(x**(3/4)/ln x) by the second Min-25 pass, replacing O(x) sieves for x beyond 10**11
Exact Large Integer Output and Verification: results like pi(10**25) or M(10**16) are checked by independent algorithms (Deleglise-Rivat versus Gourdon, or two sieve lengths), by modular consistency (the value modulo small primes computed independently), and by recomputation of small cases in the same code

Numerical Evaluation of Arithmetic Constants, Sums and Estimates:
Compensated Summation of Prime Sums: summing sum_(p <= x) 1/p or ln p in double precision with plain accumulation has error O(n*u) for n terms (u = 2**(-53)), while Kahan-Neumaier compensated summation has error O(u) + O(n*u**2); exact rational or Decimal accumulation is the check (machine-checked: the Kahan error is below the plain error for the 78498 primes below 10**6)
Euler Product Truncation Error: prod_(p <= P) (1 - p**(-2))**(-1) approximates zeta(2) with relative error about sum_(p > P) p**(-2) = 1/(P*ln P) (1 + o(1)), so 10**4 primes give only 5 digits; the prime zeta acceleration or the full Euler-Maclaurin zeta value should be used for constants, not the raw product (machine-checked)
de Bruijn Correction to Smooth Number Counts: Psi(x, y) = x*(rho(u) + (1 - gamma)*rho(u-1)/ln x + O(1/ln**2 x)) with u = ln x/ln y, which reduces the error of the Dickman estimate from O(1/ln x) to O(1/ln**2 x); at x = 10**6, y = 10**3 the corrected value 0.337 is within 0.007 of the exact proportion 0.344 while the plain rho(2) = 0.307 misses by 0.037 (machine-checked)
Birthday Collision Law: k independent uniform draws from n values collide with probability 1 - exp(-k*(k-1)/(2n)) (1 + o(1)), so the expected draws to first collision are sqrt(pi*n/2) = 1.2533*sqrt(n); the same law gives the sqrt(p) cost of rho for the smallest factor p and the sqrt(n) cost of generic discrete logarithm (machine-checked by simulation)
Euler-Maclaurin for Zeta Values: zeta(s) = sum_(k < N) k**(-s) + N**(1-s)/(s-1) + N**(-s)/2 + sum_(j=1..m) B_(2j)/(2j)!*s*(s+1)*...*(s+2j-2)*N**(-s-2j+1) + R_m with abs(R_m) bounded by the next term for real s > 1; N = 60 and m = 8 give zeta(2) to about 14 digits and zeta(2k) for k >= 2 to full double precision (machine-checked)
Explicit Formula for psi(x): psi(x) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) with the sum over nontrivial zeta zeros rho = 1/2 + i*gamma in conjugate pairs; truncating at height T gives an error O(x*ln**2(x*T)/T), and the first ten pairs (gamma = 14.1347, 21.0220, 25.0109, 30.4249, 32.9351, 37.5862, 40.9187, 43.3271, 48.0052, 49.7738) already resolve the jumps of psi(x) near x = 100 to a few units (machine-checked)
Mertens Constants With Error Control: the Meissel-Mertens constant M = gamma + sum_p (ln(1 - 1/p) + 1/p) = 0.2614972128476428 and the product constant e**(-gamma) are computed by summing the exact series over p <= P and a tail from the prime zeta function (the tail is O(1/(P*ln P)) without correction), so error control requires the P(s) acceleration for more than 6 digits
Unsegmented Sieve Memory Arithmetic: one bit per odd integer needs n/16 bytes, one bit per wheel residue mod 30 needs n/30 bytes, so sieving to 10**12 without segmentation needs 62.5 GB and 33.3 GB respectively; segmentation is mandatory beyond about 10**10 and bucket sieving beyond about 10**13
Pritchard Wheel Sieve: Pritchard's incremental wheel sieve generates the primes up to n with O(n/ln ln n) operations, asymptotically below Eratosthenes' O(n ln ln n); in practice the cache behaviour of segmented Eratosthenes with a mod-30 or mod-210 wheel is better than the theoretical improvement
GRH-Dependent Results: Miller's deterministic test with bases up to 2*(ln n)**2 (Bach), the least quadratic nonresidue n_p <= 2*(ln p)**2, the least primitive root O((ln p)**6), the deterministic search for a nonresidue in O((ln p)**2) trials, Linnik's least prime in a progression O((q*ln q)**2), and Artin's conjecture for primitive roots all hold under GRH only; a conditional algorithm must not be reported as a proof
Early-Termination CRT: reconstructing an integer result from residues modulo successive primes and stopping when the reconstruction is unchanged after r extra primes of size 2**63 has failure probability about 2**(-63*r) per stable step (probabilistic termination), while the Hadamard-type bound gives deterministic termination at the cost of a larger number of primes (about log2 of the bound/63)
Estimating Rare-Pattern Counts by Sampling: for k-tuples or Sophie Germain primes in a huge interval the count is estimated by testing N random candidates with BPSW: with success probability s the estimator is unbiased with relative standard error 1/sqrt(N*s), so 10**4 successes give 1 percent and the Hardy-Littlewood prediction can be compared against the confidence interval (machine-checked binomial scaling at small N)
Combinatorial Search Beyond Brute Force: for additive-combinatorics extremal values (Schur, van der Waerden, cap sets, Sidon sets, Golomb rulers) exact values come from SAT solving with symmetry breaking and cube-and-conquer (S(5) = 160 needed a 2 petabyte proof), while lower bounds come from algebraic constructions (Behrend, Singer, Bose-Chowla) and upper bounds from Fourier or polynomial methods; heuristics (simulated annealing, tabu) give good lower bounds with no certificate
Counting Representations by Convolution: the numbers of representations r_k(n) as sums of k squares or of primes up to N are computed for all n <= N at once by FFT or number-theoretic-transform convolution of the indicator sequence with itself in O(N log N) (see the convolution and NTT catalogs), versus O(N**2) for direct summation; exactness requires a modulus above the largest count or a CRT of two moduli
Verified Floating-Point Interval Bounds: enclosure of pi(x) - li(x) at a given x requires an interval evaluation of li(x) with directed rounding (about 100 bits for x up to 10**30) and the exact integer pi(x); the check can be done once per x and certified by a second algorithm (Deleglise-Rivat versus Gourdon)
Bateman-Horn Heuristic: for an irreducible integer polynomial f the number of n <= x with f(n) prime is ~ C(f)*integral(2..x) dt/ln f(t) with C(f) = prod_p (1 - omega_f(p)/p)/(1 - 1/p), omega_f(p) the number of roots of f modulo p; for f = n**2 + 1 the constant is C = 1.3725 and the count up to 3000 is 303 against a prediction of 303.0 (machine-checked), and the same recipe gives the k-tuple conjecture for several polynomials
Goldbach Representation Heuristic in Integral Form: the number of ordered representations n = p + q is predicted by 2*C_2*prod_(p \| n, p > 2) (p-1)/(p-2) * integral(2..n-2) dt/(ln t*ln(n-t)), which for n = 10**6 gives 10858 against the exact count 10804 and for n = 1000002 gives 16287 against 16400 (within 1 percent, machine-checked), far closer than the leading form n/(ln n)**2
Cramer-Granville Gap Merit: the merit g/(ln p)**2 of record gaps stays below 0.71 for 10**4 < p < 10**7 (largest 0.703 for the gap 148 after 2010733, machine-checked); Cramer's model predicts the limsup is 1 and Granville's refinement at least 2*exp(-gamma) = 1.1229, and the largest merit known is about 0.92 (gap 1132 after 1693182318746371)
Pomerance Heuristic for Carmichael Counts: C(x) = x**(1 - (1 + o(1))*ln ln ln x/ln ln x) heuristically (Erdos, Pomerance), hence C(x) = x**(1 - o(1)) is conjectured while the proved lower bounds are x**(2/7) (Alford-Granville-Pomerance) and x**(1/3) (Harman); the observed counts are 105 below 10**7 and 1401644 below 10**18 (the first checked, the second a literature value)

