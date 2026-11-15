Scope: Difference equations, the discrete analogue of ODEs (sequence equations x_(n+1) = F(n, x_n), recurrences and maps): first-order linear, Bernoulli-type, Moebius/Riccati, logistic and exactly solvable nonlinear equations; linear equations of order k with constant coefficients (characteristic roots in all cases, undetermined coefficients with resonance, variation of parameters, annihilators, Cauchy function, Casoratian and Abel identity, periodic coefficients and Floquet); variable-coefficient linear equations (reduction of order, operator factorisation, hypergeometric solutions, Petkovsek/Hyper, Poincare-Perron, Birkhoff-Adams); systems and matrix form (Jordan solutions, spectral radius, discrete Lyapunov equation); stability theory (Schur-Cohn and Jury tables for degrees 1-5, Lyapunov functions, linearisation, Hartman-Grobman, LaSalle); nonlinear maps and discrete dynamical systems (logistic, tent, Henon, Chirikov standard map, Ricker, Gauss, quadratic family, Sharkovskii, Feigenbaum, bifurcations with exact parameter values, Lyapunov exponents, invariant measures, Li-Yorke chaos, conjugacies); boundary value problems and discrete Green functions, Sturm-Liouville difference operators and discrete Sturm theory, Jacobi matrices and orthogonal polynomials; discrete Riccati (DARE), Lyapunov and Sylvester equations; delay and Volterra difference equations; fractional difference equations; linear recurrences over rings and finite fields (LFSR, Berlekamp-Massey, Pisano periods); difference equations from discretisation (Euler, Runge-Kutta, linear multistep with root condition, A-stability, Mickens exact schemes); discrete analogues of special functions and recurrence stability (Miller, Olver, Gautschi); and a closing part of fallback and approximation methods (numerical solution of recurrences, minimal solutions, binary splitting, WKB, validated orbits, Ulam, continuation, structured solvers). Notation: x_n sequences, E shift, Delta forward difference, rho spectral radius, ** powers.

==================== FIRST-ORDER DIFFERENCE EQUATIONS ====================

First-order linear equations (exact solutions):

| Equation | Solution and conditions |
|---|---|
| **Homogeneous** | |
| x_(n+1) = a_n*x_n | x_n = x_0*prod_(k=0..n-1) a_k (empty product 1); one free constant x_0 |
| x_(n+1) = a*x_n | x_n = a**n*x_0; tends to 0 iff abs(a) < 1, bounded iff abs(a) <= 1, alternates sign iff a < 0 |
| x_(n+1) = (n+1)*x_n | x_n = n!*x_0 |
| x_(n+1) = (n+a)/(n+b)*x_n | x_n = x_0*(a)_n/(b)_n with Pochhammer symbols (a)_n = a*(a+1)*...*(a+n-1); equals x_0*Gamma(n+a)*Gamma(b)/(Gamma(a)*Gamma(n+b)) when a,b are not nonpositive integers; requires b not in {0,-1,-2,...} |
| x_(n+1) = (-1)**n*x_n | x_n = x_0*(-1)**(n*(n-1)/2) |
| **Nonhomogeneous** | |
| x_(n+1) = a_n*x_n + b_n | x_n = x_0*prod_(k=0..n-1) a_k + sum_(k=0..n-1) b_k*prod_(j=k+1..n-1) a_j (variation of constants; empty product 1) |
| x_(n+1) = a*x_n + b, a != 1 | x_n = a**n*(x_0 - b/(1-a)) + b/(1-a); fixed point b/(1-a), globally stable iff abs(a) < 1 |
| x_(n+1) = x_n + b | x_n = x_0 + n*b (arithmetic progression, the case a = 1) |
| x_(n+1) = a*x_n + b_n | x_n = a**n*x_0 + sum_(k=0..n-1) a**(n-1-k)*b_k (discrete convolution of a**m with b) |
| x_(n+1) = a*x_n + c*n + d | particular solution p*n + q with p = c/(1-a), q = (d - p)/(1-a) (a != 1); for a = 1 the particular solution is c*n*(n-1)/2 + d*n |
| x_(n+1) = a*x_n + c*r**n, r != a | particular solution c*r**n/(r - a); for r = a it is c*n*a**(n-1) (resonance) |
| x_(n+1) = a*x_n + c*cos(n*phi) | particular solution Re(c*e**(i*n*phi)/(e**(i*phi) - a)) (a != e**(i*phi), real a) |
| x_(n+1) = a*x_n + n*r**n | particular solution r**n*(p*n + q) with p = 1/(r-a), q = -r/(r-a)**2 (r != a) |
| x_(n+1) = x_n + b_n | x_n = x_0 + sum_(k=0..n-1) b_k (indefinite summation; see the discrete summation catalog C02) |
| x_(n+1) = n*x_n + b_n | x_n = (n-1)!*x_1 + sum_(k=1..n-1) b_k*(n-1)!/k! for n >= 1, x_1 = 0*x_0 + b_0 |
| x_(n+1) = (n+1)*x_n + (n+1)! | x_n = n!*(x_0 + n) |

Summation-factor method: multiply x_(n+1) = a_n*x_n + b_n by s_(n+1) = 1/prod_(k=0..n) a_k (all a_k != 0) to get Delta(s_n*x_n) = s_(n+1)*b_n, so x_n = (1/s_n)*(s_0*x_0 + sum_(k=0..n-1) s_(k+1)*b_k)
Integrating-factor analogue: the product P_n = prod_(k<n) a_k plays the role of e**(integral a); the discrete analogue of the ODE general solution formula is x_n = P_n*(x_0 + sum_(k<n) b_k/P_(k+1))
Linear first-order uniqueness: for x_(n+1) = a_n*x_n + b_n the initial value x_0 determines the whole forward solution; backward solution exists uniquely iff all a_n != 0
Affine map composition: iterating x -> a*x + b n times gives x -> a**n*x + b*(a**n - 1)/(a - 1) (a != 1) and x -> x + n*b (a = 1)
Fixed-point shift: with y_n = x_n - x* (x* = b/(1-a)), x_(n+1) = a*x_n + b becomes y_(n+1) = a*y_n (homogeneous), the discrete analogue of translating an equilibrium to the origin
Convergence rate: for x_(n+1) = a*x_n + b with abs(a) < 1, abs(x_n - x*) = abs(a)**n*abs(x_0 - x*); the number of steps to reach tolerance eps is ceil(ln(abs(x_0 - x*)/eps)/ln(1/abs(a)))
Oscillation criterion: for real a < 0 the solution of x_(n+1) = a*x_n + b alternates around x*; for a > 0 it is monotone
Cobweb model (supply-demand): demand a_d - b_d*p_n = supply a_s + b_s*p_(n-1) (producers react to the previous price) gives p_n = (a_d - a_s)/b_d - (b_s/b_d)*p_(n-1) (b_d > 0, b_s > 0); converges to the equilibrium price iff b_s < b_d, is a 2-cycle iff b_s = b_d, diverges iff b_s > b_d
Compound interest with deposits: B_(n+1) = (1+r)*B_n + d -> B_n = (1+r)**n*B_0 + d*((1+r)**n - 1)/r (r != 0)
Loan amortisation: balance B_(n+1) = (1+r)*B_n - P with B_0 = L is repaid in N payments iff P = r*L/(1 - (1+r)**(-N)); balance B_n = L*(1+r)**n - P*((1+r)**n - 1)/r
Newton sequence for a root of f(x) = x**2 - A: x_(n+1) = (x_n + A/x_n)/2 has closed form (x_n - sqrt(A))/(x_n + sqrt(A)) = ((x_0 - sqrt(A))/(x_0 + sqrt(A)))**(2**n) (A > 0, x_0 != -sqrt(A)), so the error is quadratically convergent
Newton for the reciprocal: x_(n+1) = x_n*(2 - A*x_n) has 1 - A*x_n = (1 - A*x_0)**(2**n); converges to 1/A iff abs(1 - A*x_0) < 1
Heron cube-root analogue: Newton for x**3 = A is x_(n+1) = (2*x_n + A/x_n**2)/3, not Moebius (no closed form), but converges quadratically near cbrt(A)
Halley iteration for sqrt: x_(n+1) = x_n*(x_n**2 + 3*A)/(3*x_n**2 + A) has (x_n - sqrt(A))/(x_n + sqrt(A)) = ((x_0 - sqrt(A))/(x_0 + sqrt(A)))**(3**n)
Arithmetic-geometric mean: the pair a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) (a_0 >= b_0 > 0) is a nonlinear two-dimensional system with common limit M(a_0,b_0); exactly a_(n+1) - b_(n+1) = (a_n - b_n)**2/(2*(sqrt(a_n) + sqrt(b_n))**2), hence quadratic convergence

Moebius and Riccati-type first-order equations:

| Equation | Solution and conditions |
|---|---|
| **Moebius (linear fractional) recurrence** | |
| x_(n+1) = (a*x_n + b)/(c*x_n + d), a*d - b*c != 0 | with x_n = u_n/v_n and (u_(n+1), v_(n+1)) = M*(u_n, v_n), M = [[a,b],[c,d]], so x_n = (M**n applied to x_0) as a projective action; solution of a linear second-order system |
| fixed points p,q of the Moebius map (c != 0, discriminant (a-d)**2 + 4*b*c != 0) | p,q = ((a-d) +- sqrt((a-d)**2 + 4*b*c))/(2*c); (x_n - p)/(x_n - q) = k**n*(x_0 - p)/(x_0 - q) with multiplier k = (a - c*p)/(a - c*q) (= ratio of the eigenvalues of M) |
| double fixed point p ((a-d)**2 + 4*b*c = 0, c != 0) | 1/(x_n - p) = 1/(x_0 - p) + n*c/(a - c*p) (parabolic case, sublinear convergence like 1/n) |
| c = 0 (affine case) | x_(n+1) = (a*x_n + b)/d reduces to the first-order affine equation with multiplier a/d |
| x_(n+1) = 1/(1 + x_n) | for x_0 = 1, x_n = F_(n+1)/F_(n+2) (Fibonacci ratios); fixed points (sqrt(5) - 1)/2 (attracting, multiplier -phi**-2) and -phi (repelling, multiplier -phi**2); converges to 1/phi = 0.6180339887 for every x_0 >= 0 |
| x_(n+1) = 1 + 1/x_n | for x_0 = 1, x_n = F_(n+2)/F_(n+1); converges to phi = (1+sqrt(5))/2 for every x_0 > 0 (multiplier at phi is -phi**-2) |
| x_(n+1) = x_n/(1 + b*x_n) | 1/x_n = 1/x_0 + n*b, so x_n = x_0/(1 + n*b*x_0) (b != 0, x_0 != -1/(n*b) for all n; the discrete analogue of x' = -b*x**2) |
| Beverton-Holt: x_(n+1) = R*x_n/(1 + (R-1)*x_n/K) (R > 0, K > 0, x_0 > 0) | x_n = K*x_0*R**n/(K + (R**n - 1)*x_0); converges to K if R > 1 and to 0 if R < 1; monotone (discrete logistic with no oscillation) |
| Discrete Riccati x_(n+1) = (a_n*x_n + b_n)/(c_n*x_n + d_n) | substitute x_n = u_n/v_n: u_(n+1) = a_n*u_n + b_n*v_n, v_(n+1) = c_n*u_n + d_n*v_n (linear system, solution by products of 2x2 matrices) |
| General scalar Riccati x_(n+1)*x_n + a_n*x_(n+1) + b_n*x_n + c_n = 0 | solved for x_(n+1) = -(b_n*x_n + c_n)/(x_n + a_n): Moebius form with matrix [[-b_n,-c_n],[1,a_n]], hence reduces to the linear system above |
| **Bernoulli-type and power equations** | |
| x_(n+1) = a*x_n**k (a > 0, x_0 > 0, k != 1) | ln x_n = k**n*ln x_0 + ln(a)*(k**n - 1)/(k - 1); x_n = a**((k**n-1)/(k-1))*x_0**(k**n) |
| x_(n+1) = a_n*x_n**k | y_n = ln x_n satisfies the linear equation y_(n+1) = k*y_n + ln a_n (x_n > 0, a_n > 0) |
| x_(n+1) = a*x_n + b*x_n**k (k != 0,1) | no closed form in general (the discrete Bernoulli equation is not reducible as in the ODE case); only special parameter families (logistic r = 4, r = -2 type) are exactly solvable |
| x_(n+1) = x_n**2 | x_n = x_0**(2**n): to 0 if abs(x_0) < 1, to infinity if abs(x_0) > 1, fixed at 1 if abs(x_0) = 1 |
| x_(n+1) = x_n**2 + c, c = -2 | x_n = z**(2**n) + z**(-2**n) when x_0 = z + 1/z (z complex nonzero); for x_0 = 2*cos(t) gives x_n = 2*cos(2**n*t) |
| x_(n+1) = 2*x_n**2 - 1 | x_n = cos(2**n*arccos(x_0)) = T_(2**n)(x_0) for abs(x_0) <= 1, and cosh(2**n*arccosh(x_0)) for x_0 >= 1 (Chebyshev doubling) |
| x_(n+1) = 4*x_n*(1 - x_n) (logistic, r = 4) | x_n = sin(2**n*theta)**2 where x_0 = sin(theta)**2 (theta = arcsin(sqrt(x_0)) real for x_0 in [0,1]); also x_n = (1 - cos(2**n*arccos(1 - 2*x_0)))/2 |
| x_(n+1) = x_n**3 - 3*x_n | x_n = z**(3**n) + z**(-3**n) when x_0 = z + 1/z (Chebyshev-type tripling, D_3 = Dickson polynomial) |
| x_(n+1) = 2*T_k(x_n/2) (Dickson polynomial D_k(x,1) of degree k >= 2) | x_n = z**(k**n) + z**(-k**n) when x_0 = z + 1/z (generalises the cases k = 2, 3 above; D_k(z + 1/z, 1) = z**k + z**(-k)) |
| Lucas-Lehmer: s_(n+1) = s_n**2 - 2, s_0 = 4 | s_n = w**(2**n) + w**(-2**n) with w = 2 + sqrt(3); M_p = 2**p - 1 is prime iff s_(p-2) is divisible by M_p (p odd prime) |
| Logistic change of variable (Euler to logistic map) | x_(n+1) = x_n + r*x_n*(1 - x_n/K) becomes u_(n+1) = (1+r)*u_n*(1 - u_n) under u = r*x/((1+r)*K) (r > 0 fixed) |

Exactly solvable chaos and sequences with explicit orbits:

| Map | Explicit orbit and property |
|---|---|
| **Closed-form chaotic orbits** | |
| Tent map T(y) = 1 - abs(2*y - 1) on [0,1] | conjugate to the logistic map r = 4 through x = sin(pi*y/2)**2 (y -> T(y) corresponds to x -> 4*x*(1-x)); orbit y_n = (2/pi)*arcsin(abs(sin(2**n*theta))) with y_0 = 2*theta/pi, theta in [0,pi/2] |
| Doubling map x -> 2*x mod 1 | x_n = frac(2**n*x_0); the binary shift on digits; rational x_0 = p/q are eventually periodic, irrationals never |
| Gauss map x -> frac(1/x) | x_n = [0; a_(n+1), a_(n+2),...] continued-fraction shift; eventually periodic iff x_0 is a quadratic irrational (Lagrange) |
| Beta map x -> beta*x mod 1 (beta > 1) | x_n = frac(beta*x_(n-1)); invariant density is the Parry density; entropy ln(beta) |
| Mandelbrot c = -2 on [-2,2] | z -> z**2 - 2 conjugate to the doubling map via z = 2*cos(2*pi*t) |
| Arnold cat map (x,y) -> (2*x + y, x + y) mod 1 | all rational points are periodic; on the grid (Z_N)**2 the period is Pi(N)/2 for N > 2 where Pi(N) is the Pisano period (the matrix is the square of [[1,1],[1,0]]); eigenvalues phi**2 and phi**-2, topological entropy 2*ln(phi) |



==================== LINEAR EQUATIONS OF ORDER K WITH CONSTANT COEFFICIENTS ====================

Characteristic equation and general solution:

Setting: the equation x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n (c_0 != 0 so the recurrence runs both ways) has solution set an affine space over the k-dimensional space of solutions of the homogeneous equation; the characteristic polynomial is p(lambda) = lambda**k + c_(k-1)*lambda**(k-1) + ... + c_0
Existence and uniqueness: for given f_n and any initial values x_0,...,x_(k-1) there is exactly one sequence solving the equation for n >= 0 (and for all n in Z when c_0 != 0)
Distinct roots: if p has distinct roots lambda_1,...,lambda_k then the general homogeneous solution is x_n = sum_(j=1..k) C_j*lambda_j**n (C_j complex constants fixed by x_0..x_(k-1) through a Vandermonde system with determinant prod_(i<j)(lambda_j - lambda_i) != 0)
Repeated roots: a root lambda of multiplicity m != 0 contributes the m solutions n**j*lambda**n, j = 0..m-1 (equivalently binomial(n,j)*lambda**(n-j)), so x_n = sum over roots of lambda**n*(polynomial of degree m-1 in n)
Zero roots: if lambda = 0 is a root of multiplicity m (c_0 = ... = c_(m-1) = 0) its solutions are the m finitely supported sequences delta_(n,j) (j < m); every solution agrees for n >= m with a solution of the equation of order k - m obtained by dividing p by lambda**m
Complex conjugate roots: for real coefficients and roots r*e**(+-i*theta) (r > 0) the real solutions are r**n*cos(n*theta) and r**n*sin(n*theta); with multiplicity m they are n**j*r**n*cos(n*theta), n**j*r**n*sin(n*theta), j = 0..m-1
Amplitude-phase form: r**n*(A*cos(n*theta) + B*sin(n*theta)) = R*r**n*cos(n*theta - phi) with R = sqrt(A**2 + B**2), tan(phi) = B/A
Second-order real case x_(n+2) + a*x_(n+1) + b*x_n = 0 (b != 0): discriminant D = a**2 - 4*b; D > 0: C_1*l_1**n + C_2*l_2**n with l = (-a +- sqrt(D))/2; D = 0: (C_1 + C_2*n)*(-a/2)**n; D < 0: (sqrt(b))**n*(C_1*cos(n*theta) + C_2*sin(n*theta)) with cos(theta) = -a/(2*sqrt(b))
Second-order initial value solution: for distinct roots l_1,l_2, x_n = ((x_1 - l_2*x_0)*l_1**n + (l_1*x_0 - x_1)*l_2**n)/(l_1 - l_2); for a double root l, x_n = l**n*x_0 + n*l**(n-1)*(x_1 - l*x_0)
Impulse response: G_n = sum_(j=1..k) lambda_j**n/p'(lambda_j) (distinct roots) is the unique solution with G_0 = ... = G_(k-2) = 0, G_(k-1) = 1; in general G_n = h_(n-k+1)(lambda_1,...,lambda_k), the complete homogeneous symmetric polynomial of degree n-k+1 in the roots
Lagrange identity: sum_(j=1..k) lambda_j**m/p'(lambda_j) = 0 for m = 0..k-2 and = 1 for m = k-1 (distinct roots), which proves the impulse-response initial values
Complete symmetric functions: h_m(lambda_1..lambda_k) satisfies the homogeneous recurrence in m with h_0 = 1, h_(-1) = ... = h_(-k+1) = 0 and generating function sum_m h_m*z**m = 1/prod_j (1 - lambda_j*z) = 1/(1 + c_(k-1)*z + ... + c_0*z**k)
Power sums: p_n = sum_j lambda_j**n (roots with multiplicity) satisfies the same recurrence for n >= 0 with p_0 = k and p_1..p_(k-1) from the Newton-Girard identities; examples are the Lucas numbers for lambda**2 - lambda - 1
Newton-Girard identities: p_m + c_(k-1)*p_(m-1) + ... + c_(k-m+1)*p_1 + m*c_(k-m) = 0 for 1 <= m <= k (with c_k = 1)
Companion matrix: the state vector X_n = (x_n,...,x_(n+k-1)) obeys X_(n+1) = C*X_n with C the companion matrix of p, whose characteristic polynomial is p(lambda) and minimal polynomial is also p; hence x_n = e_1**T*C**n*X_0 and p(C) = 0 (Cayley-Hamilton)
Order of the minimal recurrence: a sequence satisfies some linear recurrence of order at most k iff the infinite Hankel matrix (x_(i+j)) has rank at most k (Kronecker); the minimal order equals the rank
Generating-function form: sum_(n>=0) x_n*z**n = N(z)/Q(z) with Q(z) = 1 + c_(k-1)*z + ... + c_0*z**k = z**k*p(1/z) and deg N < k (homogeneous case); the roots of Q are 1/lambda_j (solving by the Z-transform: see the Z-transform and inverse Z-transform catalogs)
Dominant-root asymptotics: if lambda_1 is a simple root of strictly largest modulus and its coefficient is nonzero then x_n ~ C_1*lambda_1**n and x_(n+1)/x_n -> lambda_1; for a root of multiplicity m and largest modulus x_n ~ C*n**(m-1)*lambda_1**n
Boundedness: all solutions of the homogeneous equation are bounded for n >= 0 iff every root satisfies abs(lambda) <= 1 and roots with abs(lambda) = 1 are simple; they all tend to 0 iff every root has abs(lambda) < 1
Periodic solutions: a nonzero solution is periodic with period N iff it is a combination of simple roots that are N-th roots of unity; the equation has a nonconstant periodic solution iff p has a root of unity as a simple root
Reflection symmetry: if p is self-reciprocal (palindromic up to sign) the equation is invariant under n -> -n, and its roots come in pairs lambda, 1/lambda (e.g. Chebyshev recurrence)
Skolem-Mahler-Lech theorem: for a linear recurrence sequence over a field of characteristic 0 the set of n with x_n = 0 is a finite union of arithmetic progressions together with a finite set
Skolem problem: deciding whether a given rational linear recurrence has a zero term is decidable for order at most 4 and open in general
Minimal polynomial identification: given 2k terms of a sequence, solving the k x k Hankel system with rank k gives the unique minimal recurrence (algorithmic form: Berlekamp-Massey, see the finite-field part)
Binomial basis for the case lambda = 1: the solutions of (E - 1)**k x = 0 are exactly the polynomial sequences of degree at most k-1, with x_n = sum_(j=0..k-1) binomial(n,j)*Delta**j x_0 (Newton forward formula)
Constant coefficient equation as polynomial in the shift: p(E)x = f with Ex_n = x_(n+1); p(E) = prod_j (E - lambda_j) and the factors commute, so ker p(E) is the direct sum of the kernels of the coprime factors (E - lambda_j)**m_j

Named linear recurrences with closed forms:

| Sequence and recurrence | Characteristic polynomial, closed form, constants |
|---|---|
| **Fibonacci and Lucas family** | |
| Fibonacci F_(n+2) = F_(n+1) + F_n, F_0 = 0, F_1 = 1 | lambda**2 - lambda - 1; F_n = (phi**n - psi**n)/sqrt(5), phi = (1+sqrt(5))/2 = 1.6180339887, psi = (1-sqrt(5))/2 = -0.6180339887; F_n = round(phi**n/sqrt(5)) for n >= 0 |
| Lucas L_(n+2) = L_(n+1) + L_n, L_0 = 2, L_1 = 1 | same polynomial; L_n = phi**n + psi**n = F_(n-1) + F_(n+1); L_n = round(phi**n) for n >= 2 |
| Pell P_(n+2) = 2*P_(n+1) + P_n, P_0 = 0, P_1 = 1 | lambda**2 - 2*lambda - 1; P_n = ((1+sqrt(2))**n - (1-sqrt(2))**n)/(2*sqrt(2)); dominant root 1 + sqrt(2) = 2.4142135624 |
| Pell-Lucas (companion Pell) Q_(n+2) = 2*Q_(n+1) + Q_n, Q_0 = 2, Q_1 = 2 | Q_n = (1+sqrt(2))**n + (1-sqrt(2))**n; satisfies Q_n**2 - 8*P_n**2 = 4*(-1)**n |
| Jacobsthal J_(n+2) = J_(n+1) + 2*J_n, J_0 = 0, J_1 = 1 | lambda**2 - lambda - 2 = (lambda-2)*(lambda+1); J_n = (2**n - (-1)**n)/3 |
| Mersenne-type M_(n+1) = 3*M_n - 2*M_(n-1), M_0 = 0, M_1 = 1 | lambda**2 - 3*lambda + 2; M_n = 2**n - 1 |
| **Order three and four** | |
| Padovan p_(n+3) = p_(n+1) + p_n, p_0 = p_1 = p_2 = 1 | lambda**3 - lambda - 1; dominant real root the plastic number 1.3247179572 and two complex roots of modulus 0.8688369 |
| Perrin a_(n+3) = a_(n+1) + a_n, a_0 = 3, a_1 = 0, a_2 = 2 | a_n = sum of the n-th powers of the three roots of lambda**3 - lambda - 1 (power sums); if n is prime then n divides a_n |
| Narayana cows c_(n+3) = c_(n+2) + c_n | lambda**3 - lambda**2 - 1; dominant root 1.4655712319 |
| Tribonacci T_(n+3) = T_(n+2) + T_(n+1) + T_n | lambda**3 - lambda**2 - lambda - 1; dominant root 1.8392867552 (the tribonacci constant) |
| Tetranacci t_(n+4) = t_(n+3) + t_(n+2) + t_(n+1) + t_n | lambda**4 - lambda**3 - lambda**2 - lambda - 1; dominant root 1.9275619755 |
| k-step Fibonacci | lambda**k - lambda**(k-1) - ... - 1 = 0; the dominant root is the unique positive root, lies in (2 - 2**(1-k), 2) and tends to 2 as k grows |
| **Chebyshev and Lucas sequences** | |
| Chebyshev first kind T_(n+1) = 2*x*T_n - T_(n-1), T_0 = 1, T_1 = x | lambda**2 - 2*x*lambda + 1; roots x +- sqrt(x**2 - 1); T_n(cos t) = cos(n*t) |
| Chebyshev second kind U_(n+1) = 2*x*U_n - U_(n-1), U_0 = 1, U_1 = 2*x | same polynomial; U_n(cos t) = sin((n+1)*t)/sin(t) |
| Lucas sequence U_n(P,Q): U_(n+2) = P*U_(n+1) - Q*U_n, U_0 = 0, U_1 = 1 | roots alpha,beta = (P +- sqrt(D))/2, D = P**2 - 4*Q; U_n = (alpha**n - beta**n)/(alpha - beta) for D != 0 and U_n = n*(P/2)**(n-1) for D = 0 |
| Lucas sequence V_n(P,Q): V_(n+2) = P*V_(n+1) - Q*V_n, V_0 = 2, V_1 = P | V_n = alpha**n + beta**n; identities V_n**2 - D*U_n**2 = 4*Q**n, U_(2n) = U_n*V_n, V_(2n) = V_n**2 - 2*Q**n |
| Lucas sequence divisibility | U_m divides U_n whenever m divides n; gcd(U_m,U_n) = U_(gcd(m,n)) when gcd(P,Q) = 1 |
| **Polynomial and periodic sequences** | |
| Polynomial sequences of degree <= k-1 | exactly the solutions of Delta**k x = 0, i.e. characteristic polynomial (lambda-1)**k |
| x_(n+2) = x_n | lambda**2 - 1; x_n = A + B*(-1)**n (period 2) |
| x_(n+3) = x_n | lambda**3 - 1; x_n = A + B*cos(2*pi*n/3) + C*sin(2*pi*n/3), period 3 |
| x_(n+N) = x_n | lambda**N - 1; solution space = N-periodic sequences, basis e**(2*pi*i*j*n/N), j = 0..N-1 (the DFT basis) |
| x_(n+2) = -x_n | lambda**2 + 1; x_n = A*cos(n*pi/2) + B*sin(n*pi/2), period 4 |
| x_(n+1) = x_n + x_(n-1) with x_(-1) arbitrary | the Fibonacci recurrence extended backwards: F_(-n) = (-1)**(n+1)*F_n |

Fibonacci and Lucas identities (solutions of the recurrence):

| Identity | Statement |
|---|---|
| **Fibonacci identities** | |
| Cassini | F_(n+1)*F_(n-1) - F_n**2 = (-1)**n |
| Catalan | F_n**2 - F_(n+r)*F_(n-r) = (-1)**(n-r)*F_r**2 |
| d'Ocagne | F_m*F_(n+1) - F_(m+1)*F_n = (-1)**n*F_(m-n) |
| Addition | F_(m+n) = F_m*F_(n+1) + F_(m-1)*F_n |
| Doubling | F_(2n) = F_n*L_n and F_(2n+1) = F_n**2 + F_(n+1)**2 |
| Sum of terms | sum_(i=0..n) F_i = F_(n+2) - 1; sum_(i=0..n) F_i**2 = F_n*F_(n+1) |
| Odd-index sum | sum_(i=1..n) F_(2i-1) = F_(2n); even-index sum sum_(i=1..n) F_(2i) = F_(2n+1) - 1 |
| Binet-Lucas link | L_n**2 - 5*F_n**2 = 4*(-1)**n and L_n = F_(n-1) + F_(n+1) |
| Binomial sum | F_n = sum_(k=0..floor((n-1)/2)) binomial(n-1-k,k) (shallow diagonals of Pascal's triangle) |
| Matrix form | [[1,1],[1,0]]**n = [[F_(n+1),F_n],[F_n,F_(n-1)]] (n >= 1), giving fast doubling F_(2n) = F_n*(2*F_(n+1) - F_n) |
| GCD property | gcd(F_m,F_n) = F_(gcd(m,n)) |
| Zeckendorf | every positive integer is uniquely a sum of non-consecutive Fibonacci numbers F_k, k >= 2 |
| Pythagorean | (F_n*F_(n+3))**2 + (2*F_(n+1)*F_(n+2))**2 = (F_(2n+3))**2 |

Particular solutions: undetermined coefficients, annihilators, variation of parameters:

| Right-hand side f_n | Trial particular solution of p(E)x = f |
|---|---|
| **Undetermined coefficients (m = multiplicity of the relevant characteristic root, 0 if it is not a root)** | |
| polynomial of degree d | n**m*(a_d*n**d + ... + a_0) with m the multiplicity of lambda = 1 |
| c*a**n | C*n**m*a**n with m the multiplicity of a (a != 0) |
| a**n*(polynomial of degree d) | n**m*a**n*(polynomial of degree d) with m the multiplicity of a |
| c*cos(n*phi) or c*sin(n*phi) (real coefficients) | n**m*(A*cos(n*phi) + B*sin(n*phi)) with m the multiplicity of e**(i*phi) as characteristic root |
| r**n*cos(n*phi), r**n*sin(n*phi) | n**m*r**n*(A*cos(n*phi) + B*sin(n*phi)) with m the multiplicity of r*e**(i*phi) |
| c*(-1)**n | C*n**m*(-1)**n with m the multiplicity of the root -1 |
| sum of the above types | the sum of the corresponding particular solutions (superposition) |
| f_n itself a homogeneous solution (resonance) | multiply the trial by n**m to raise the power of n by the multiplicity |
| **Worked examples (exact)** | |
| x_(n+2) - 3*x_(n+1) + 2*x_n = 1 | particular solution -n; general solution C_1 + C_2*2**n - n |
| x_(n+2) - 5*x_(n+1) + 6*x_n = 2**n | particular solution -n*2**(n-1); general solution C_1*2**n + C_2*3**n - n*2**(n-1) |
| x_(n+2) - 2*x_(n+1) + x_n = n**2 | particular solution n*(n-1)*(n-2)*(n-3)/12 + n*(n-1)*(n-2)/6 (via falling factorials) |
| x_(n+2) - 2*x_(n+1) + x_n = 2**n | particular solution 2**n (since p(2) = 1) |
| x_(n+2) + x_n = cos(n*pi/2) | resonance with the roots +-i: particular solution -(n/2)*cos(n*pi/2); general solution C_1*cos(n*pi/2) + C_2*sin(n*pi/2) - (n/2)*cos(n*pi/2) |
| x_(n+2) - x_(n+1) - x_n = 1 | particular solution -1; general solution C_1*phi**n + C_2*psi**n - 1 |
| x_(n+2) - x_(n+1) - x_n = n | particular solution -n - 1 |

Annihilator rule: (E - a)**(d+1) annihilates n**j*a**n for j <= d, and E**2 - 2*r*cos(phi)*E + r**2 annihilates r**n*cos(n*phi) and r**n*sin(n*phi); applying the annihilator of f_n to p(E)x = f_n gives a homogeneous equation whose characteristic roots determine the form of every solution
Annihilator for polynomials: (E - 1)**(d+1) = Delta**(d+1) annihilates every polynomial sequence of degree at most d, so a polynomial right-hand side of degree d is annihilated after d+1 differences
Annihilator composition: if A(E) annihilates f_n then every solution of p(E)x = f_n solves A(E)p(E)x = 0; the particular solution is found among the roots of A(E)p(E) that are not roots of p
Variation of parameters, order two: for x_(n+2) + p_n*x_(n+1) + q_n*x_n = f_n with fundamental solutions u,v and Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n, the solution with x_0 = x_1 = 0 is x_n = sum_(j=0..n-1) K(n,j)*f_j with Cauchy function K(n,j) = (u_(j+1)*v_n - v_(j+1)*u_n)/W_(j+1)
Variation of parameters (constants as sequences): x_n = c_1(n)*u_n + c_2(n)*v_n with Delta c_1(n) = -v_(n+1)*f_n/W_(n+1) and Delta c_2(n) = u_(n+1)*f_n/W_(n+1)
Constant-coefficient variation of parameters: the solution with zero initial values of x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n is x_n = sum_(j=0..n-k) G_(n-1-j)*f_j for n >= k (G the impulse response; discrete convolution of G with f)
General solution: x_n = (homogeneous solution fixed by the initial data) + (zero-initial solution of the forced equation), and the forced response is the convolution of the impulse response with the forcing
Forced response for geometric forcing: for f_n = a**n and a not a root of p the particular solution is a**n/p(a); if p(lambda) = (lambda - a)**m*q(lambda) with q(a) != 0 it is binomial(n,m)*a**(n-m)/q(a)

Casoratian, Abel identity and Liouville formula:

Casoratian definition: for k sequences x^1,...,x^k the Casoratian (discrete Wronskian) is C_n = det[x^i_(n+j-1)]_(i,j=1..k)
Abel-Liouville formula: if x^1..x^k solve x_(n+k) + p_1(n)*x_(n+k-1) + ... + p_k(n)*x_n = 0 then C_(n+1) = (-1)**k*p_k(n)*C_n, so C_n = C_0*prod_(j=0..n-1) (-1)**k*p_k(j)
Abel identity, order two: for x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 the Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n satisfies W_(n+1) = q_n*W_n
Independence criterion: k solutions are linearly independent iff C_n != 0 for one n; if p_k(n) != 0 for all n then C_n is either nonzero for all n or zero for all n
Matrix Liouville formula: for X_(n+1) = A_n*X_n the determinant of a fundamental matrix satisfies det Phi_(n+1) = det(A_n)*det Phi_n, so det Phi_n = prod_(j<n) det A_j * det Phi_0
Constant coefficients: for solutions lambda_j**n of the distinct-root equation C_n = (prod_j lambda_j)**n*prod_(i<j)(lambda_j - lambda_i) = ((-1)**k*c_0)**n*Vandermonde(lambda)
Reduction of order (order two): if u is a nonvanishing solution of x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 then a second solution is v_n = u_n*sum_(j=0..n-1) W_j/(u_j*u_(j+1)) with W_(j+1) = q_j*W_j, W_0 = 1 (sequence quotient v_n/u_n satisfies Delta(v_n/u_n) = W_n/(u_n*u_(n+1)))

Periodic coefficients and Floquet theory:

Periodic first-order equation: x_(n+1) = a_n*x_n with a_(n+N) = a_n has x_(n+N) = M*x_n, M = prod_(j=0..N-1) a_j (monodromy); x_n -> 0 iff abs(M) < 1
Monodromy matrix: for X_(n+1) = A_n*X_n with A_(n+N) = A_n the fundamental matrix satisfies Phi_(n+N) = Phi_n*M with M = A_(N-1)*...*A_1*A_0
Floquet multipliers: the eigenvalues of M; the periodic system is asymptotically stable iff all multipliers have modulus < 1, stable iff modulus <= 1 and multipliers on the unit circle are semisimple
Floquet decomposition: if M is invertible there is an N-periodic matrix P_n and a matrix B with M = B**N such that Phi_n = P_n*B**n (every solution is a periodic matrix times a constant-coefficient power)
Hill/Jacobi periodic equation: x_(n+1) + x_(n-1) = (E - V_n)*x_n with V_(n+N) = V_n has monodromy M of determinant 1; solutions are bounded iff abs(tr M(E)) <= 2 and the spectrum is a union of at most N bands
Discriminant of the periodic Jacobi operator: tr M(E) is a polynomial of degree N in E with leading coefficient 1 (for off-diagonal coefficients 1); the band edges are the solutions of tr M(E) = +-2
Product of Floquet multipliers: for a scalar equation of order k with N-periodic coefficients the product of all multipliers equals (-1)**(k*N)*prod_(j=0..N-1) p_k(j)


==================== VARIABLE-COEFFICIENT LINEAR EQUATIONS AND ASYMPTOTICS ====================

Operator factorisation, reduction of order and special classes:

Noncommutative shift algebra: with E x_n = x_(n+1) and multiplication operators a, the commutation rule is E*a(n) = a(n+1)*E; the ring of linear difference operators with polynomial coefficients is the Ore algebra Q[n]<E>
Factorisation of an order-two operator: (E - a_n)*(E - b_n) x_n = x_(n+2) - (a_n + b_(n+1))*x_(n+1) + a_n*b_n*x_n, so x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 factors iff there are sequences a_n, b_n with a_n*b_n = q_n and a_n + b_(n+1) = -p_n
Solving a factored equation: if the operator is (E - a_n)(E - b_n) then y_n = x_(n+1) - b_n*x_n solves the first-order equation y_(n+1) = a_n*y_n, after which x solves the first-order inhomogeneous equation x_(n+1) = b_n*x_n + y_n
Right factor means a solution: a first-order right factor (E - b_n) of L corresponds to a hypergeometric solution x_(n+1) = b_n*x_n of L x = 0; so factorisation and hypergeometric solutions are equivalent for the first-order right factors
Reduction of order: knowing one nonvanishing solution u of an order-k equation reduces it to an order k-1 equation for Delta(x_n/u_n) (discrete D'Alembert); in order two v_n = u_n*sum_(j<n) W_j/(u_j*u_(j+1)) with W_(j+1) = q_j*W_j
Adjoint operator: the formal adjoint of L = sum_i p_i(n)*E**i is L* = sum_i E**(-i)*p_i(n); L is self-adjoint iff L = L*; the Lagrange identity gives summation by parts for sums y_n*(L x)_n - x_n*(L* y)_n
Constant-coefficient limit: if a_i(n) = a_i + o(1) the equation is a perturbation of the constant-coefficient one and the Poincare-Perron theorems below describe the growth rates
Gamma-function solutions: x_(n+1) = a_n*x_n with a_n = z*prod_i (n - r_i)/prod_j (n - s_j) rational has the solution x_n = c*z**n*prod_i Gamma(n - r_i)/prod_j Gamma(n - s_j) (n large enough to avoid poles)
Bessel recurrence: x_(n+1) = (2*n/x)*x_n - x_(n-1) is satisfied by J_n(x) and Y_n(x) (sign changes for the modified Bessel functions I_n, K_n: see the special-function part)

Hypergeometric-type solutions, P-recursive sequences and decision procedures:

Hypergeometric term: a nonzero sequence t_n is hypergeometric if t_(n+1)/t_n is a rational function of n (for example n!, binomial(2n,n), c**n*Gamma(n+a))
P-recursive (holonomic) sequence: a sequence satisfying sum_(i=0..r) p_i(n)*x_(n+i) = 0 with polynomial coefficients p_i, p_0 and p_r nonzero; equivalent to its ordinary generating function being D-finite (satisfying a linear ODE with polynomial coefficients)
Closure of P-recursive sequences: sums (order <= r_1 + r_2), termwise products (order <= r_1*r_2), Cauchy products, Hadamard-type convolutions with binomial kernels, interlacing, and indefinite sums are P-recursive; algebraic generating functions give P-recursive coefficients; the reciprocal 1/x_n is in general not P-recursive
Petkovsek algorithm Hyper: finds all hypergeometric solutions of sum_(i=0..r) p_i(n)*x_(n+i) = 0 (polynomial p_i over Q or an algebraic extension): every such solution has x_(n+1)/x_n = z*(A(n)/B(n))*(C(n+1)/C(n)) with A dividing p_0(n), B dividing p_r(n-r+1), C a polynomial and z a constant; the finite search over (A,B,z) and a polynomial solution for C is complete (Petkovsek 1992)
Abramov algorithm: all rational-function solutions of a linear recurrence with polynomial coefficients are found by bounding the denominator with a universal denominator computed from the dispersion of the leading and trailing coefficients, then solving a linear system for the numerator (Abramov 1989)
Liouvillian solutions: Hendriks and Singer (1999) give an algorithm deciding whether an order-two recurrence has a Liouvillian solution (a sequence built from hypergeometric terms by interlacing, indefinite summation and algebraic operations) and computing it
van Hoeij improvement: finite-singularity (local) analysis at the roots of the leading coefficient produces hypergeometric solutions with fewer candidate computations than the original Petkovsek search (van Hoeij 1999)
Gosper's algorithm is the order-one special case: indefinite sum of a hypergeometric term is hypergeometric iff Gosper's equation has a polynomial solution; Zeilberger's algorithm produces a recurrence satisfied by a definite hypergeometric sum (see the discrete summation catalog C02)
Apery-like recurrences: the numbers satisfy (n+1)**3*u_(n+1) = (34*n**3 + 51*n**2 + 27*n + 5)*u_n - n**3*u_(n-1) (Apery numbers for zeta(3)) and (n+1)**2*v_(n+1) = (11*n**2 + 11*n + 3)*v_n + n**2*v_(n-1) (for zeta(2)); both are solved by the Apery numbers only with specific initial values

| Sequence | Linear recurrence with polynomial coefficients |
|---|---|
| **Combinatorial P-recursive sequences** | |
| Central binomial c_n = binomial(2n,n) | (n+1)*c_(n+1) = 2*(2*n+1)*c_n |
| Catalan C_n = binomial(2n,n)/(n+1) | (n+2)*C_(n+1) = 2*(2*n+1)*C_n |
| Motzkin M_n | (n+3)*M_(n+1) = (2*n+3)*M_n + 3*n*M_(n-1) |
| Central Delannoy D_n | n*D_n = 3*(2*n-1)*D_(n-1) - (n-1)*D_(n-2) |
| Large Schroeder S_n | (n+1)*S_n = 3*(2*n-1)*S_(n-1) - (n-2)*S_(n-2) |
| Involutions I_n | I_n = I_(n-1) + (n-1)*I_(n-2) |
| Derangements D_n | D_n = n*D_(n-1) + (-1)**n and D_n = (n-1)*(D_(n-1) + D_(n-2)) |
| Apery zeta(3) numbers b_n = sum_k binomial(n,k)**2*binomial(n+k,k)**2 | (n+1)**3*b_(n+1) = (34*n**3 + 51*n**2 + 27*n + 5)*b_n - n**3*b_(n-1) |
| Apery zeta(2) numbers a_n = sum_k binomial(n,k)**2*binomial(n+k,k) | (n+1)**2*a_(n+1) = (11*n**2 + 11*n + 3)*a_n + n**2*a_(n-1) |
| **Orthogonal polynomials (three-term recurrences in n)** | |
| Legendre P_n(x) | (n+1)*P_(n+1) = (2*n+1)*x*P_n - n*P_(n-1) |
| Hermite (physicists) H_n(x) | H_(n+1) = 2*x*H_n - 2*n*H_(n-1) |
| Laguerre L_n(x) | (n+1)*L_(n+1) = (2*n+1-x)*L_n - n*L_(n-1) |
| **Gamma-type products** | |
| n! | x_(n+1) = (n+1)*x_n |
| (a)_n Pochhammer | x_(n+1) = (n+a)*x_n |
| Double factorial (2n-1)!! | x_(n+1) = (2*n+1)*x_n |

Poincare-Perron theory (limit-periodic coefficients):

Poincare theorem: if x_(n+k) + a_1(n)*x_(n+k-1) + ... + a_k(n)*x_n = 0 with a_i(n) -> a_i and the characteristic roots of lambda**k + a_1*lambda**(k-1) + ... + a_k have distinct moduli, then every nonzero solution satisfies x_(n+1)/x_n -> lambda_j for one root lambda_j
Perron theorem: if in addition a_k(n) != 0 for all n (no restriction on the moduli of the roots), there is a fundamental system of k solutions with lim x_(n+1)/x_n = lambda_j for each of the characteristic roots lambda_j (a root repeated m times has m solutions with the same ratio limit)
Poincare corollary (growth rate): lim sup abs(x_n)**(1/n) equals the largest modulus of a characteristic root for a generic solution; a solution with the minimal modulus is called the minimal (subdominant) solution
Levinson-Benzaid-Lutz theorem: if x_(n+1) = (A + R_n)*x_n with A having distinct eigenvalues mu_j and sum_n norm(R_n) < infinity then there are solutions x_n ~ mu_j**n*v_j (v_j eigenvectors), the discrete analogue of Levinson's theorem for ODEs
Weighted limit: if a_(n+1)/a_n -> 1 slowly (a_n = n**s) the ratio is x_(n+1)/x_n = lambda*(1 + alpha/n + O(1/n**2)), the Birkhoff-Adams regime treated next

Birkhoff-Adams and Birkhoff-Trjitzinsky asymptotics:

Adams-Birkhoff theory (Adams 1928, Birkhoff 1930): for x_(n+k) + a_1(n)*x_(n+k-1) + ... + a_k(n)*x_n = 0 with a_i(n) ~ n**(d_i)*(a_(i,0) + a_(i,1)/n + ...) analytic at infinity and a distinct-root characteristic equation, there are k solutions x_n ~ lambda_j**n*n**(alpha_j)*(1 + c_1/n + c_2/n**2 + ...)
Exponent rule for order two: for x_(n+2) + (p + p'/n)*x_(n+1) + (q + q'/n)*x_n = 0 with distinct characteristic roots lambda_j (lambda**2 + p*lambda + q = 0) the solutions behave like lambda_j**n*n**(alpha_j) with alpha_j = -(p'*lambda_j + q')/(lambda_j*(2*lambda_j + p))
Birkhoff-Trjitzinsky theorem: in the general case (repeated characteristic roots, polynomial coefficients of different degrees) there is a formal fundamental system x_n ~ (n!)**r*mu**n*exp(sum_(j=1..p-1) gamma_j*n**(j/p))*n**alpha*(1 + c_1/n**(1/p) + ...) with p a positive integer and r rational (Birkhoff and Trjitzinsky 1933; the original proof is regarded as incomplete and was supplemented later, Wimp and Zeilberger 1985 give an algorithmic version)
Newton polygon: for sum_i p_i(n)*x_(n+i) = 0 with deg p_i = d_i, an edge of the upper convex hull of the points (i,d_i) from (i_1,d_(i_1)) to (i_2,d_(i_2)) with slope s gives i_2 - i_1 formal solutions growing like (n!)**(-s) times exponential and algebraic factors (slope zero edges give exponential-type behaviour; negative slopes give factorial growth)
Legendre recurrence asymptotics: for x > 1, P_n(x) ~ (x + sqrt(x**2 - 1))**(n+1/2)/(sqrt(2*pi*n)*(x**2 - 1)**(1/4)) as n -> infinity
Gamma ratio expansion: Gamma(n+a)/Gamma(n+b) ~ n**(a-b)*(1 + (a-b)*(a+b-1)/(2*n) + ...) is the Birkhoff-Adams exponent structure for x_(n+1) = ((n+a)/(n+b))*x_n
Apery growth: the numbers b_n of the zeta(3) recurrence grow like (1 + sqrt(2))**(4*n) = (17 + 12*sqrt(2))**n = 33.970562748**n since the characteristic polynomial is lambda**2 - 34*lambda + 1
Zeta(2) Apery growth: the numbers a_n grow like ((11 + 5*sqrt(5))/2)**n = phi**(5*n) = 11.0901699437**n
Wimp-Zeilberger resurrection: the formal Birkhoff-Trjitzinsky solutions of a linear recurrence with polynomial coefficients can be computed algorithmically to any order; the result gives asymptotic expansions of P-recursive sequences (for instance binomial sums) once the correct linear combination is fixed by initial values or a connection argument
Dominant solution identification: the coefficient of a dominant formal solution in a given actual solution is a connection problem, solved in closed form for hypergeometric cases (Gamma functions) and by numerical high-precision extrapolation in general
Fast asymptotic ratio test: for P-recursive x_n the ratio x_(n+1)/x_n tends to the largest-modulus characteristic root of the leading terms lambda**r*p_r + ... when that root is simple (Poincare), giving radius of convergence of the generating function as 1/abs(lambda)


==================== SYSTEMS OF DIFFERENCE EQUATIONS AND MATRIX FORM ====================

Linear systems x_(n+1) = A*x_n + b_n:

Solution formula: x_(n+1) = A_n*x_n + b_n has x_n = Phi_n*x_0 + sum_(k=0..n-1) Phi_n*Phi_(k+1)**(-1)*b_k with Phi_n = A_(n-1)*...*A_0 (invertible A_k); for constant A, x_n = A**n*x_0 + sum_(k=0..n-1) A**(n-1-k)*b_k
Equilibrium of the affine system: x_(n+1) = A*x_n + b has the fixed point x* = (I - A)**(-1)*b when 1 is not an eigenvalue of A; y_n = x_n - x* satisfies y_(n+1) = A*y_n
Order-k scalar equation as a system: X_n = (x_n,...,x_(n+k-1))**T, X_(n+1) = C*X_n with companion matrix C (last row -c_0,...,-c_(k-1)); det(lambda*I - C) = lambda**k + c_(k-1)*lambda**(k-1) + ... + c_0
Matrix power by Jordan form: A = P*J*P**(-1) gives A**n = P*J**n*P**(-1) with J**n block diagonal; a Jordan block J_m(lambda) = lambda*I + N has J_m(lambda)**n = sum_(j=0..m-1) binomial(n,j)*lambda**(n-j)*N**j
Entries of a Jordan block power: (J_m(lambda)**n)_(i,i+j) = binomial(n,j)*lambda**(n-j) for 0 <= j < m and 0 below the diagonal
Cayley-Hamilton method: A**n = sum_(j=0..k-1) r_j(n)*A**j where the sequences r_j solve the scalar recurrence with the characteristic polynomial of A and initial values r_j(i) = delta_(ij) for 0 <= i < k
Putzer algorithm (Elaydi): A**n = sum_(j=0..k-1) u_(j+1)(n)*M_j with M_0 = I, M_j = prod_(i=1..j)(A - lambda_i*I), u_1(n+1) = lambda_1*u_1(n), u_(j+1)(n+1) = lambda_(j+1)*u_(j+1)(n) + u_j(n), u_1(0) = 1, u_j(0) = 0 for j >= 2
Two by two powers: for A with trace t and determinant d, A**n = U_n(t,d)*A - d*U_(n-1)(t,d)*I where U_n(t,d) is the Lucas sequence U_(n+1) = t*U_n - d*U_(n-1), U_0 = 0, U_1 = 1
Two by two classification: eigenvalues lambda = (t +- sqrt(t**2 - 4*d))/2; t**2 > 4*d real distinct (node if d > 0, saddle if d < 0 and the eigenvalues have opposite signs), t**2 = 4*d repeated, t**2 < 4*d complex pair (spiral with radius sqrt(d), rotation angle arccos(t/(2*sqrt(d))))
Stability of the two by two system: x_(n+1) = A*x_n is asymptotically stable iff abs(d) < 1 and abs(t) < 1 + d (the interior of the triangle with vertices (t,d) = (-2,1), (2,1), (0,-1))
Triangle boundaries: d = 1 (Neimark-Sacker, complex pair on the unit circle, t**2 < 4), d = t - 1 (eigenvalue +1, fold or transcritical), d = -t - 1 (eigenvalue -1, flip); the corners (2,1), (-2,1) and (0,-1) are the double eigenvalue +1, double -1 and the pair +1,-1
Matrix geometric series: if rho(A) < 1 then sum_(k>=0) A**k = (I - A)**(-1) (Neumann series), with partial sums (I - A**n)*(I - A)**(-1)
Variation of constants for periodic forcing: for stable A and N-periodic b the unique periodic solution is x_0 = (I - A**N)**(-1)*sum_(k=0..N-1) A**(N-1-k)*b_k
Linear system with a nilpotent matrix: if A**m = 0 then every solution vanishes identically for n >= m (finite-time or deadbeat behaviour, all eigenvalues 0)
Commuting matrices: if A and B commute then (A + B)**n = sum_k binomial(n,k)*A**k*B**(n-k); for noncommuting matrices there is no closed form and one uses the Magnus-type or product formulas
Hermitian powers: for a normal matrix A, norm(A**n)_2 = rho(A)**n for all n; for nonnormal matrices norm(A**n) may grow transiently before decaying even if rho(A) < 1
Transient growth bound: sup_n norm(A**n) >= the Kreiss constant K(A) = sup_(abs(z) > 1) (abs(z) - 1)*norm((z*I - A)**(-1)), and sup_n norm(A**n) <= e*k*K(A) for A of size k (Kreiss matrix theorem)
Gelfand formula: rho(A) = lim_(n->inf) norm(A**n)**(1/n) for any matrix norm
Power-boundedness: sup_n norm(A**n) < infinity iff rho(A) <= 1 and every eigenvalue of modulus 1 is semisimple; A**n -> 0 iff rho(A) < 1; A**n converges iff rho(A) < 1, or rho(A) = 1 with the only unit-modulus eigenvalue equal to 1 and semisimple
Positive systems: if A has nonnegative entries and is irreducible and primitive then A**n/rho(A)**n -> r*l**T/(l**T*r) (Perron-Frobenius, r and l right and left Perron vectors); if A is column stochastic then rho = 1 and the limit is the stationary distribution
Leslie matrix population model: x_(n+1) = L*x_n with fertilities in the first row and survival probabilities on the subdiagonal; growth rate is the Perron root of L, the solution of the Euler-Lotka equation sum_k f_k*s_1...s_(k-1)*lambda**(-k) = 1
Markov chain as a linear system: row vector pi_(n+1) = pi_n*P with P row stochastic; the characteristic roots have modulus <= 1, the second largest modulus governs the convergence rate to the stationary distribution
Joint spectral radius: rho(Sigma) = lim_(k->inf) max over products of length k of norm(A_(i_k)*...*A_(i_1))**(1/k); the switched system x_(n+1) = A_(sigma_n)*x_n is stable under arbitrary switching iff rho(Sigma) < 1
Joint spectral radius complexity: deciding rho(Sigma) <= 1 for a finite set of matrices is undecidable in general (Blondel-Tsitsiklis), whereas it is computable for sets with extra structure (positive, commuting, or with an extremal norm known)
Controllability (Kalman): x_(n+1) = A*x_n + B*u_n on R**k is controllable (reachable from 0 in at most k steps) iff rank [B, A*B, ..., A**(k-1)*B] = k
Reachability Gramian: W_n = sum_(j=0..n-1) A**j*B*B**T*(A**T)**j satisfies W_(n+1) = A*W_n*A**T + B*B**T; for stable A the limit W solves the Stein equation A*W*A**T - W = -B*B**T
Observability: the pair (C,A) of y_n = C*x_n is observable iff rank [C; C*A; ...; C*A**(k-1)] = k; the observability Gramian solves A**T*Q*A - Q = -C**T*C
Pole placement (Ackermann): for a controllable single-input pair the feedback u_n = -K*x_n with K = e_k**T*[B,...,A**(k-1)*B]**(-1)*q(A) places the closed-loop eigenvalues at the roots of q; placing all at 0 gives deadbeat control (state reaches 0 in at most k steps)
Discrete Lyapunov equation: A**T*P*A - P = -Q has the unique solution P = sum_(n>=0) (A**T)**n*Q*A**n iff rho(A) < 1 (for any symmetric Q); then P > 0 for Q > 0 and conversely if some Q > 0 gives P > 0 then rho(A) < 1
Vectorised Lyapunov (Stein) equation: (I - A**T tensor A**T)*vec(P) = vec(Q); uniquely solvable iff lambda_i*lambda_j != 1 for all pairs of eigenvalues of A; the Kronecker form costs O(k**6) while Bartels-Stewart (Schur) form costs O(k**3)
Stein equation X - A*X*B = C: has a unique solution iff lambda_i(A)*mu_j(B) != 1 for all eigenvalues; for rho(A)*rho(B) < 1 the solution is X = sum_(n>=0) A**n*C*B**n
Discrete Sylvester equation A*X*B - X = C: unique solution iff lambda_i(A)*mu_j(B) != 1 for all eigenvalues of A and B
Lyapunov equation and spectral radius: with Q = I the solution P satisfies lambda_max(P) >= 1/(1 - rho(A)**2) and the decay bound norm(x_n)**2 <= cond(P)*rho_P**n*norm(x_0)**2 with rho_P = 1 - lambda_min(Q)/lambda_max(P)
Nonautonomous stability: a time-varying system x_(n+1) = A_n*x_n with sup norm(A_n) < 1 is uniformly asymptotically stable, while norm(A_n) < 1 for each n alone does not imply decay (the product may fail to tend to 0 when the norms approach 1 quickly)
Stability of a system of linear recurrences with all eigenvalues inside: if rho(A) < 1 then there is a norm in which norm(A) < rho(A) + eps (extremal norm), the basis of Lyapunov-function proofs for linearisation


==================== STABILITY THEORY: SCHUR-COHN, JURY, LYAPUNOV, LINEARISATION ====================

Schur stability of polynomials (all roots in the open unit disc):

Schur stable polynomial: p(z) = a_0*z**n + a_1*z**(n-1) + ... + a_n (real a_i, a_0 > 0) is Schur stable if all roots satisfy abs(z) < 1; equivalent to asymptotic stability of x_(n+k) + ... = 0 and of x_(n+1) = C*x_n for the companion matrix
Jury table rule: row 1 is a_0,...,a_n; row 2 the reverse a_n,...,a_0; row 3 is b_k = a_0*a_k - a_n*a_(n-k) (k = 0..n-1); row 4 is its reverse; row 5 is c_k = b_0*b_k - b_(n-1)*b_(n-1-k) (k = 0..n-2); row 7 is d_k = c_0*c_k - c_(n-2)*c_(n-2-k) (k = 0..n-3); and so on until three entries remain
Jury criterion (a_0 > 0): p is Schur stable iff p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0, abs(b_0) > abs(b_(n-1)), abs(c_0) > abs(c_(n-2)), abs(d_0) > abs(d_(n-3)), ... (n + 1 inequalities in all: three boundary conditions and n - 2 table conditions)
Jury necessary conditions (a_0 > 0): the first three inequalities p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0 are necessary; they are also sufficient for n = 1 and n = 2
Schur-Cohn step-down (reflection coefficients): with p_n = p and gamma_k = (last coefficient)/(first coefficient) of p_k, set p_(k-1)(z) = (p_k(z) - gamma_k*p_k**R(z))/(z*(1 - gamma_k**2)) where p_k**R is the coefficient-reversed polynomial; p is Schur stable iff abs(gamma_k) < 1 for k = n,...,1 (the Levinson-Durbin recursion in reverse; the same gamma_k are the lattice-filter reflection coefficients)
Schur-Cohn root count: when no gamma_k has modulus 1, the number N_k of roots of p_k inside the open unit disc satisfies N_k = N_(k-1) + 1 if abs(gamma_k) < 1 and N_k = (k - 1) - N_(k-1) if abs(gamma_k) > 1 (with N_0 = 0); p is Schur stable iff N_n = n
Hurwitz transform equivalence: p is Schur stable iff q(w) = (1 - w)**n*p((1 + w)/(1 - w)) is Hurwitz stable (all roots with Re(w) < 0); then the Routh-Hurwitz tests apply to q (w = (z - 1)/(z + 1) maps the unit disc onto the left half plane)
Sufficient condition (Rouche): if abs(a_0) > sum_(i=1..n) abs(a_i) then all roots of a_0*z**n + ... + a_n lie in abs(z) < 1; the converse fails
Cauchy and Fujiwara bounds: every root satisfies abs(z) <= 1 + max_i abs(a_i/a_0) (Cauchy) and abs(z) <= 2*max(abs(a_1/a_0), abs(a_2/a_0)**(1/2), ..., abs(a_n/(2*a_0))**(1/n)) (Fujiwara)
Enestroem-Kakeya theorem: for q(z) = sum_(k=0..n) c_k*z**k with all c_k > 0 every root satisfies min_k c_k/c_(k+1) <= abs(z) <= max_k c_k/c_(k+1); if c_0 <= c_1 <= ... <= c_n all roots lie in abs(z) <= 1
Edge theorem (Bartlett-Hollot-Lin): a polytope of polynomials (convex combinations of fixed polynomials of the same degree) is Schur stable iff every edge of the polytope is Schur stable
Schur stability of a matrix: rho(A) < 1 iff the characteristic polynomial passes the Jury test, iff the discrete Lyapunov equation A**T*P*A - P = -Q has a solution P > 0 for some (all) Q > 0
Stability radius: the distance in spectral norm from a Schur stable complex matrix A to the set of matrices with an eigenvalue on the unit circle is min over abs(z) = 1 of the smallest singular value of z*I - A, i.e. 1/max_(abs(z)=1) norm((z*I - A)**(-1))_2 (the real-perturbation radius is given by a different formula and is larger or equal)

Jury inequalities for low degrees (polynomial z**n + a_1*z**(n-1) + ... + a_n, monic):

| Degree and polynomial | Exact Schur stability conditions |
|---|---|
| **Degrees 1 to 3** | |
| n = 1: z + a_1 | abs(a_1) < 1 |
| n = 2: z**2 + a_1*z + a_2 | abs(a_2) < 1, 1 + a_1 + a_2 > 0, 1 - a_1 + a_2 > 0 (the open triangle with vertices (a_1,a_2) = (-2,1), (2,1), (0,-1)) |
| n = 3: z**3 + a_1*z**2 + a_2*z + a_3 | abs(a_3) < 1, 1 + a_1 + a_2 + a_3 > 0, 1 - a_1 + a_2 - a_3 > 0, abs(a_2 - a_1*a_3) < 1 - a_3**2 |
| n = 3 equivalent form | abs(a_3) < 1, p(1) > 0, p(-1) < 0, a_2 - a_1*a_3 < 1 - a_3**2 and a_1*a_3 - a_2 < 1 - a_3**2 |
| **Degrees 4 and 5 (in terms of the Jury rows)** | |
| n = 4: z**4 + a_1*z**3 + a_2*z**2 + a_3*z + a_4 | abs(a_4) < 1, p(1) > 0, p(-1) > 0, abs(b_0) > abs(b_3), abs(c_0) > abs(c_2) with b_k = a_k - a_4*a_(4-k) (a_0 = 1), c_0 = b_0**2 - b_3**2, c_2 = b_0*b_2 - b_3*b_1 |
| n = 4 explicit rows | b_0 = 1 - a_4**2, b_1 = a_1 - a_3*a_4, b_2 = a_2*(1 - a_4), b_3 = a_3 - a_1*a_4 |
| n = 5: z**5 + a_1*z**4 + ... + a_5 | abs(a_5) < 1, p(1) > 0, p(-1) < 0, abs(b_0) > abs(b_4), abs(c_0) > abs(c_3), abs(d_0) > abs(d_2) with b_k = a_k - a_5*a_(5-k), c_k = b_0*b_k - b_4*b_(4-k), d_k = c_0*c_k - c_3*c_(3-k) |
| n = 5 explicit rows | b_0 = 1 - a_5**2, b_1 = a_1 - a_4*a_5, b_2 = a_2 - a_3*a_5, b_3 = a_3 - a_2*a_5, b_4 = a_4 - a_1*a_5 |
| **Number of conditions** | |
| degree n general | n + 1 inequalities in all (p(1) > 0, (-1)**n*p(-1) > 0, abs(a_n) < a_0 and n - 2 table inequalities for n >= 2); for n = 1 the single condition abs(a_1) < a_0 suffices |

Stability regions of low-degree systems and conic sections:

| Characteristic polynomial | Stability region and boundary facts |
|---|---|
| **Quadratic and cubic regions** | |
| z**2 + a*z + b | triangle abs(b) < 1, abs(a) < 1 + b; boundary b = 1 (complex roots on the circle, a in (-2,2)), a = 1 + b (root -1), a = -(1 + b) (root +1) |
| z**2 - 2*r*cos(theta)*z + r**2 | roots r*e**(+-i*theta); stable iff 0 <= r < 1 |
| z**2 - s*z + p with s = lambda_1 + lambda_2, p = lambda_1*lambda_2 | stable iff abs(p) < 1 and abs(s) < 1 + p (the same triangle in the sum-product plane) |
| z**3 + a_1*z**2 + a_2*z + a_3 on the plane a_3 = 0 | reduces to z*(z**2 + a_1*z + a_2): the triangle of degree two (a zero root is always stable) |

Lyapunov functions, linearisation and invariance:

Lyapunov stability of a fixed point: x* of x_(n+1) = f(x_n) is stable if for every eps there is delta with norm(x_0 - x*) < delta implying norm(x_n - x*) < eps for all n; asymptotically stable if additionally x_n -> x*; exponentially stable if norm(x_n - x*) <= C*q**n*norm(x_0 - x*) with q < 1
Lyapunov theorem for maps: if V is continuous, V(x*) = 0, V > 0 on a punctured neighbourhood and Delta V(x) = V(f(x)) - V(x) <= 0 there then x* is stable; if Delta V < 0 on the punctured neighbourhood then x* is asymptotically stable
Quadratic Lyapunov function: V(x) = x**T*P*x with P solving A**T*P*A - P = -Q gives Delta V = -x**T*Q*x along x_(n+1) = A*x_n
Instability theorem (Chetaev type): if V has points arbitrarily close to x* with V > 0 and Delta V > 0 wherever V > 0 near x*, the fixed point is unstable
Converse Lyapunov theorem: if f is locally Lipschitz and the origin is exponentially stable then V(x) = sum_(k>=0) norm(f**k(x))**2 satisfies c_1*norm(x)**2 <= V <= c_2*norm(x)**2 and Delta V <= -norm(x)**2 near the origin
LaSalle invariance principle for maps: if G is compact and positively invariant for f and V is continuous with Delta V <= 0 on G then every orbit starting in G converges to the largest invariant set contained in {x in G: Delta V(x) = 0}
Linearisation principle (Perron-Lyapunov): if f is C**1 near a fixed point x* and rho(Df(x*)) < 1 the fixed point is exponentially stable; if rho(Df(x*)) > 1 it is unstable; if the spectral radius is 1 the linearisation is inconclusive
Inconclusive cases (one dimension): x -> x - x**3 has the stable fixed point 0 (multiplier 1), x -> x + x**3 is unstable at 0 (multiplier 1), x -> x + x**2 is semistable (attracting from the left, repelling from the right)
Hartman-Grobman theorem for maps: if f is a C**1 diffeomorphism and x* is a hyperbolic fixed point (no eigenvalue of Df(x*) on the unit circle) there is a homeomorphism h between neighbourhoods with h*f = Df(x*)*h; h is only Holder-continuous in general
Hartman smoothness: for C**2 diffeomorphisms in dimension one and two the linearising conjugacy can be taken C**1; in higher dimensions C**1 linearisation can fail without nonresonance conditions
Sternberg linearisation: if the eigenvalues lambda_i of the C**infinity contraction f satisfy no resonance lambda_i = prod_j lambda_j**(m_j) with nonnegative integers m_j, sum m_j >= 2, then f is C**infinity conjugate to its linear part near the fixed point
Stable manifold theorem for maps: at a hyperbolic fixed point there are local stable and unstable manifolds tangent to the generalised eigenspaces of the eigenvalues inside and outside the unit circle, with dimensions equal to the number of those eigenvalues (counted with multiplicity), and points on them converge to x* in forward or backward time at an exponential rate
Center manifold theorem and reduction principle: eigenvalues on the unit circle give a locally invariant C**r center manifold; the dynamics near x* is topologically that of the dynamics on the center manifold times a hyperbolic linear part
Banach contraction principle for iteration: if f maps a complete metric space into itself with Lipschitz constant L < 1 then x_n -> x*, d(x_n,x*) <= L**n/(1-L)*d(x_1,x_0) (a priori) and d(x_n,x*) <= L/(1-L)*d(x_n,x_(n-1)) (a posteriori)
Mean value contraction test: if f is C**1 on an interval I with f(I) contained in I and sup_I abs(f') = L < 1 then f is a contraction with unique fixed point attracting I
Global attraction criterion in one dimension: a continuous f on a compact interval with a unique fixed point and no period-2 orbit has every orbit converging to the fixed point (by the Sharkovskii order the absence of period 2 forbids all periods except 1)
Monotone maps in one dimension: if f is continuous and nondecreasing then every orbit is monotone and converges to a fixed point (no period 2); if f is nonincreasing every orbit converges to a fixed point or to a 2-cycle (f composed with itself is nondecreasing)
Schwarzian derivative: S f = f'''/f' - (3/2)*(f''/f')**2; S(g composed with f) = (S g composed with f)*(f')**2 + S f, so negative Schwarzian is preserved by composition and iteration
Singer theorem: if f is a C**3 interval map with S f < 0 then every attracting periodic orbit attracts a critical point of f or an endpoint of the interval, so f has at most (number of critical points) + 2 attracting cycles; for the logistic family there is at most one attracting cycle
Flip direction rule: at a fixed point with f' = -1 the 2-cycle born in the flip bifurcation is stable (supercritical) iff 2*f''' + 3*f''**2 > 0, i.e. iff S f < 0 at the fixed point
Fold, transcritical, pitchfork and flip normal forms: x -> mu + x - x**2 (fold, fixed points x = +-sqrt(mu) for mu > 0), x -> (1+mu)*x - x**2 (transcritical), x -> (1+mu)*x - x**3 (supercritical pitchfork), x -> -(1+mu)*x + c*x**3 (flip; supercritical, stable 2-cycle for mu > 0, iff c > 0)
Neimark-Sacker bifurcation: a pair of eigenvalues crossing the unit circle at e**(+-i*theta_0) with e**(i*k*theta_0) != 1 for k = 1,2,3,4 (no strong resonance) and a nonzero first Lyapunov coefficient creates an invariant closed curve, attracting when the coefficient is negative
Strong resonances: for the Neimark-Sacker case the resonances 1:1 (theta_0 = 0), 1:2 (theta_0 = pi), 1:3 (theta_0 = 2*pi/3) and 1:4 (theta_0 = pi/2) need separate unfoldings
Bifurcation codimension for maps: fold, flip and Neimark-Sacker are the three generic codimension-one bifurcations of fixed points; transcritical and pitchfork need a symmetry or an invariant point


==================== NONLINEAR MAPS AND DISCRETE DYNAMICAL SYSTEMS ====================

Orbits, fixed points, cycles and counting:

Orbit notation: x_(n+1) = f(x_n); f**n is the n-fold composition; a point is periodic of exact period n if f**n(x) = x and f**k(x) != x for 0 < k < n; its multiplier is (f**n)'(x) = prod_(k<n) f'(f**k(x))
Multiplier invariance: all points of one periodic orbit share the same multiplier, which is invariant under smooth conjugacy; the orbit is attracting if abs(multiplier) < 1, repelling if > 1, superstable if the multiplier is 0 (the orbit contains a critical point)
Cycle counting by Mobius inversion: if f**n(x) = x has N_n solutions (with multiplicity) then the number of points of exact period n is sum_(d divides n) mu(n/d)*N_d; for a polynomial map of degree D over C, N_n = D**n and the number of exact n-cycles is (1/n)*sum_(e divides n) mu(n/e)*D**e
Exact period-n points of the logistic map r = 4 (equivalently tent map slope 2 and z**2 - 2): sum_(d divides n) mu(n/d)*2**d = 2, 2, 6, 12, 30, 54, 126, 240 for n = 1..8, giving 2, 1, 2, 3, 6, 9, 18, 30 cycles (OEIS A001037 for the cycle counts)
Cycles of z**2 + c over C: 2**n points satisfy f**n(z) = z for each n; the number of exact n-cycles (counted with multiplicity as polynomial roots in z for fixed generic c) is the same sequence 2, 1, 2, 3, 6, 9, 18, 30
Hyperbolic components of the Mandelbrot set: the number of period-n components (parameters c for which 0 has exact period n) is (1/2)*sum_(d divides n) mu(n/d)*2**d = 1, 1, 3, 6, 15, 27, 63, 120, 252, 495 for n = 1..10 (degrees of the Gleason polynomials divided by lower periods)
Real superstable parameters of the quadratic family: the number of real c with 0 of exact period n is 1, 1, 1, 2, 3, 5, 9 for n = 1..7 (the real parameters at which the critical point is periodic: counted by Sturm sequences)
Sharkovskii order: 3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 4*3 > 4*5 > ... > 8 > 4 > 2 > 1 (all odd numbers greater than one, then 2 times the odds, then 4 times the odds, and so on, then powers of two decreasing)
Sharkovskii theorem: if f is a continuous map of an interval into itself with a periodic point of exact period m and m precedes n in the Sharkovskii order, then f has a periodic point of exact period n (Sharkovskii 1964)
Sharkovskii converse: for every m in the Sharkovskii order there is a continuous interval map whose set of periods is exactly {m} together with all n that follow m in the order; there is also a map whose set of periods is exactly {1,2,4,...} (all powers of two)
Li-Yorke theorem: a continuous interval map with a point of period 3 has periodic points of all periods and an uncountable scrambled set (x,y with lim sup abs(f**n(x) - f**n(y)) > 0 and lim inf = 0); "period three implies chaos" (Li and Yorke 1975)
Entropy and period: a continuous interval map has positive topological entropy iff it has a periodic point whose period is not a power of two (iff some power has a horseshoe); maps with only periods 2**k have zero entropy
Misiurewicz-Szlenk formula: for a piecewise monotone interval map the topological entropy is h(f) = lim_(n->inf) (1/n)*ln(number of laps of f**n)
Li-Yorke chaos definition: a map is chaotic in the sense of Li and Yorke if it has an uncountable scrambled set; positive topological entropy implies Li-Yorke chaos, the converse is false (there are zero-entropy Li-Yorke maps)
Devaney chaos: f on a metric space X is chaotic if it is topologically transitive and has dense periodic points (and then, for infinite X, sensitive dependence on initial conditions follows: Banks, Brooks, Cairns, Davis and Stacey 1992)
Topological transitivity on an interval: continuous interval map f is transitive iff f is either mixing or its square splits into two transitive maps on subintervals; transitive interval maps have dense periodic points and positive entropy at least ln(2)/2 (Blokh)

Logistic map f_r(x) = r*x*(1-x) and the quadratic family:

| Quantity | Exact value or statement |
|---|---|
| **Fixed points and first bifurcations** | |
| fixed points | x = 0 (multiplier r) and x = 1 - 1/r (multiplier 2 - r, exists in [0,1] for r >= 1) |
| stability intervals of fixed points | 0 attracting for abs(r) < 1; 1 - 1/r attracting for 1 < r < 3 (monotone approach for 1 < r < 2, oscillating for 2 < r < 3); transcritical bifurcation at r = 1; superstable at r = 2 |
| 2-cycle | x = (r + 1 +- sqrt((r-3)*(r+1)))/(2*r) (real for r > 3 or r < -1) with multiplier 4 + 2*r - r**2 |
| stability of the 2-cycle | attracting for 3 < r < 1 + sqrt(6) = 3.4494897428; superstable at r = 1 + sqrt(5) = 3.2360679775 |
| invariant interval | [0,1] is invariant for 0 <= r <= 4 and the map is full (onto) at r = 4 |
| **Period doubling bifurcation values** | |
| first flip | r_1 = 3 (period 1 to 2) |
| second flip | r_2 = 1 + sqrt(6) = 3.4494897428 (period 2 to 4) |
| third flip | r_3 = 3.5440903596 (period 4 to 8), the root of a polynomial of degree 12 |
| fourth flip | r_4 = 3.5644072661 (period 8 to 16) |
| accumulation point | r_infinity = 3.5699456718 (Feigenbaum point), corresponding to c = -1.4011551890 of z**2 + c |
| superstable parameters R_k of period 2**k | R_0 = 2, R_1 = 1 + sqrt(5) = 3.2360679775, R_2 = 3.4985616993, R_3 = 3.5546408628, R_4 = 3.5666673799, R_5 = 3.5692435316 |
| **Windows and chaos** | |
| period-3 window onset | tangent (saddle-node) bifurcation at r = 1 + sqrt(8) = 3.8284271247 |
| period-5 windows | saddle-node bifurcations at r = 3.73817, 3.90557 and 3.99026 (three period-5 windows) |
| full chaos | r = 4: invariant density 1/(pi*sqrt(x*(1-x))), Lyapunov exponent ln 2, topological entropy ln 2 |
| boundary escape | for r > 4 almost all orbits leave [0,1]; the surviving set is a Cantor set of Hausdorff dimension in (0,1) tending to 0 as r -> infinity |
| **Quadratic family z -> z squared plus c** | |
| fixed points | z = (1 +- sqrt(1 - 4*c))/2 with multipliers 1 +- sqrt(1 - 4*c) |
| 2-cycle | z = (-1 +- sqrt(-3 - 4*c))/2 with multiplier 4*(c+1); attracting for -5/4 < c < -3/4 |
| flip and fold values | fixed point flip at c = -3/4 (multiplier -1), fold (saddle-node) at c = 1/4 (multiplier +1), second flip at c = -5/4 |
| conjugacy with the logistic map | z = r*(1/2 - x) conjugates x -> r*x*(1-x) to z -> z**2 + c with c = r/2 - r**2/4 (so r = 1 + sqrt(1 - 4*c)); r = 3 <-> c = -3/4, r = 4 <-> c = -2 |
| real parameter range | the real interval of c for which the critical orbit is bounded is [-2, 1/4] (the Mandelbrot set meets R in [-2, 1/4]) |
| period-3 window | saddle-node at c = -7/4 (the real superstable period 3 parameter is c = -1.7548776662) |
| main cardioid and bulbs | main cardioid c = mu/2 - mu**2/4 with abs(mu) < 1 (attracting fixed point of multiplier mu); the p/q bulb (attracting cycle of period q) is attached to the cardioid at mu = e**(2*pi*i*p/q); the period-2 bulb is the disc abs(c + 1) < 1/4 |
| escape criterion | if abs(c) <= 2 and abs(z_n) > 2 for some n then the orbit escapes to infinity; the Mandelbrot set is contained in abs(c) <= 2 |
| Mandelbrot set facts | connected (Douady-Hubbard), boundary of Hausdorff dimension 2 (Shishikura), area approximately 1.50659 |
| Julia set dichotomy | the Julia set of z**2 + c is connected iff the critical orbit is bounded (c in the Mandelbrot set) and a Cantor set otherwise |

Feigenbaum universality, period doubling and renormalisation:

| Quantity | Value and statement |
|---|---|
| **Feigenbaum constants** | |
| first constant | delta = lim (r_k - r_(k-1))/(r_(k+1) - r_k) = 4.669201609102990671853203821578 (same for superstable and flip parameter sequences) |
| second constant | alpha = 2.502907875095892822283902873218 (ratio of successive widths of the cycle-element nearest the critical point, with sign alternating) |
| universality class | holds for unimodal maps with a nondegenerate quadratic maximum; the dissipative Henon map and many higher-dimensional dissipative systems share the same delta |
| order of the maximum | for a maximum of order z (f(x) ~ 1 - abs(x)**z) the constants change: delta = 4.6692 for z = 2 and 7.2847 for z = 4 (different universality classes) |
| area-preserving maps | the period-doubling cascade of area-preserving maps (Henon area-preserving) has delta = 8.7210972 |
| accumulation estimates | r_k approx r_infinity - C*delta**(-k) with C a family-dependent constant; delta can be estimated to 3-4 digits from the first four superstable parameters (4.709, 4.681, 4.663, 4.668 from R_0..R_5) |
| **Renormalisation group** | |
| Feigenbaum-Cvitanovic equation | g(x) = -alpha*g(g(-x/alpha)), g(0) = 1, g even with a quadratic maximum; alpha = -1/g(1) is determined by the solution |
| doubling operator | T f(x) = -alpha*f(f(-x/alpha)); g is its fixed point with a one-dimensional unstable manifold whose eigenvalue is delta |
| power series of g | g(x) = 1 - 1.5276330*x**2 + 0.1048152*x**4 + 0.0267057*x**6 - 0.0035274*x**8 + ... (even series, accurate coefficients from the fixed point equation) |

Lyapunov exponents, invariant measures and Frobenius-Perron operators:

Lyapunov exponent of an orbit: lambda(x) = lim_(n->inf) (1/n)*sum_(k<n) ln abs(f'(x_k)); for periodic orbits it equals ln abs(multiplier)/period
Oseledets and Birkhoff: for an invariant ergodic measure mu the exponent exists mu-almost everywhere and equals integral(ln abs(f') dmu); for the numerical estimate use a long orbit and the convergence rate O(n**(-1/2))
Pesin formula: for a C**2 map with an absolutely continuous invariant measure (SRB measure) the metric entropy equals the sum of the positive Lyapunov exponents; in general Ruelle inequality gives h_mu <= sum of positive exponents
Frobenius-Perron operator: (P rho)(x) = sum_(y: f(y) = x) rho(y)/abs(f'(y)); invariant densities are the solutions of P rho = rho; the operator is a Markov operator on L**1
Lasota-Yorke theorem: a piecewise C**2 interval map with inf abs(f') > 1 has an absolutely continuous invariant probability measure with density of bounded variation; the number of ergodic components is at most the number of monotone pieces
Ulam conjecture and method: the Ulam projection of P onto piecewise-constant functions on n intervals is the stochastic matrix P_ij = m(I_i intersect f**(-1)(I_j))/m(I_i); its stationary vectors converge to the invariant density for piecewise expanding maps (Li 1976)
Jakobson theorem: for a set of parameters of positive Lebesgue measure the logistic map has an absolutely continuous invariant measure with positive Lyapunov exponent (Jakobson 1981); Lyubich: almost every parameter is either regular (an attracting cycle) or stochastic (an acim)
Collet-Eckmann condition: lambda(f(c)) > 0 for the critical value c (exponential growth of the critical orbit derivative) implies an acim and exponential decay of correlations for quadratic maps
Birkhoff ergodic estimator: for r = 4 the time average of g along typical orbits converges to integral g(x)/(pi*sqrt(x*(1-x))) dx = (1/pi)*integral(0..pi) g(sin**2(t/2)) dt

| Map | Lyapunov exponent, invariant density, entropy |
|---|---|
| **Closed forms** | |
| logistic r = 4 | invariant density 1/(pi*sqrt(x*(1-x))) (arcsine law); lambda = h = ln 2; no other acim |
| tent map T(x) = mu*min(x,1-x), 1 < mu <= 2 | lambda = h = ln(mu) on the support of the acim; for mu = 2 the Lebesgue measure is invariant; for other mu the density is piecewise constant with jumps on the forward orbit of the critical value |
| doubling map x -> 2*x mod 1 | Lebesgue measure invariant and ergodic; lambda = h = ln 2; mixing; correlations decay as 2**(-n) |
| Gauss map x -> frac(1/x) | invariant density 1/(ln(2)*(1+x)); lambda = pi**2/(6*ln 2) = 2.3731384; entropy pi**2/(6*ln 2); Khinchin and Levy constants follow |
| beta map x -> beta*x mod 1 | Parry density, entropy ln(beta) |
| Chebyshev map T_k(x) = cos(k*arccos(x)), k >= 2 | invariant density 1/(pi*sqrt(1-x**2)) on [-1,1]; lambda = h = ln(k) |
| z -> z**2 on the unit circle | Lebesgue (arc length) measure invariant; lambda = ln 2 |
| Anosov cat map | Lebesgue measure; exponents +-ln((3+sqrt(5))/2) = +-0.9624236501; h = ln((3+sqrt(5))/2) = 2*ln(phi) |
| baker's map | Lebesgue measure; exponents +-ln 2; h = ln 2 |
| **Counting facts** | |
| number of fixed points of a hyperbolic toral automorphism A | abs(det(A - I)); for the cat map [[2,1],[1,1]]**n it is L_(2n) - 2 (Lucas numbers): 1, 5, 16, 45, 121 |
| golden mean shift (no two consecutive 1s) | number of points of period n is the Lucas number L_n = 1, 3, 4, 7, 11, 18, ...; entropy ln(phi) |
| subshift of finite type with transition matrix A | number of points with f**n(x) = x is trace(A**n); entropy ln(rho(A)) |
| full shift on N symbols | N**n points of period n; entropy ln N; Bernoulli measures are invariant |


Named maps of the plane and of the circle:

| Map and parameter | Exact facts |
|---|---|
| **Henon map** | |
| definition | x' = 1 - a*x**2 + y, y' = b*x with real parameters a, b |
| Jacobian and inverse | det J = -b, so area contracts by abs(b); for b != 0 it is a diffeomorphism with inverse (x,y) -> (y/b, x - 1 + a*(y/b)**2); b = 0 gives the logistic-type map x' = 1 - a*x**2 |
| fixed points | x = (-(1-b) +- sqrt((1-b)**2 + 4*a))/(2*a), y = b*x; exist iff a >= -(1-b)**2/4 (fold at a = -(1-b)**2/4) |
| multipliers at a fixed point | roots of lambda**2 + 2*a*x*lambda - b = 0, so lambda_1*lambda_2 = -b and lambda_1 + lambda_2 = -2*a*x |
| first flip | a = 3*(1-b)**2/4 (eigenvalue -1 at x = (1-b)/(2*a)); for b = 0.3 this is a = 0.3675 |
| classical parameters a = 1.4, b = 0.3 | fixed points (0.6314, 0.1894) saddle and (-1.1314, -0.3394) repeller; Lyapunov exponents about 0.42 and -1.62 (sum = ln 0.3 = -1.204); attractor of fractal (box-counting) dimension about 1.26 |
| strange attractor existence | Benedicks-Carleson (1991): for b small and a in a positive-measure set near a = 2 the Henon map has a strange attractor with a positive Lyapunov exponent |
| area-preserving form | b = -1 gives x' = 1 - a*x**2 + y, y' = -x with det J = 1; its period-doubling cascade has delta = 8.7210972 |
| **Lozi map x' = 1 - a*abs(x) + y, y' = b*x** | |
| definition and result | piecewise-linear analogue of Henon; for a = 1.7, b = 0.5 it has a robust strange attractor (Misiurewicz 1980); det J = -b |
| **Duffing map** | |
| definition and fixed points | x' = y, y' = -b*x + a*y - y**3; fixed points (0,0) and (x,x) with x**2 = a - b - 1 (exist iff a > b + 1); det J = b |
| **Delayed logistic map x_(n+1) = r*x_n*(1 - x_(n-1))** | |
| Neimark-Sacker at r = 2 | fixed point 1 - 1/r has characteristic equation lambda**2 - lambda + (r-1) = 0; stable for 1 < r < 2, crossing the unit circle at r = 2 with arg(lambda) = pi/3 (so the bifurcation is a 1:6 rotation) |
| **Standard (Chirikov) map p' = p + K*sin(theta), theta' = theta + p'** | |
| basic properties | area and orientation preserving (det J = 1), Jacobian [[1, K*cos(theta)],[1, 1 + K*cos(theta)]]; periodic in theta and p with period 2*pi, so it lives on the torus |
| fixed points | (p,theta) = (0,0) hyperbolic with trace 2 + K for K > 0; (0,pi) elliptic with trace 2 - K for 0 < K < 4 and flip at K = 4 |
| critical coupling | the last KAM curve (golden mean rotation number) breaks at K_c = 0.9716354 (Greene, MacKay); no invariant circle exists for K > 63/64 = 0.984375 (Mackay-Percival) and none for K > 4/3 (Mather's earlier bound) |
| resonance overlap | Chirikov's estimate for global chaos is K approx pi**2/4 = 2.47 (overlap of the half-widths 2*sqrt(K) of neighbouring resonances against the spacing 2*pi), refined numerically to K_c = 0.9716 |
| accelerator modes | period-one orbits with p = 2*pi*m exist for K >= 2*pi*abs(m) and are linearly stable for 2*pi*abs(m) < K < sqrt(16 + (2*pi*m)**2) (for m = 1: 6.2832 < K < 7.4484) |
| quasilinear diffusion | for K much larger than 1 the momentum variance grows as K**2*n/2 (random phase approximation), corrected by Bessel-function oscillations in K |
| **Circle map x' = x + Omega - (K/(2*pi))*sin(2*pi*x) mod 1** | |
| invertibility and rotation number | a homeomorphism iff abs(K) < 1 (K = 1 critical); rotation number rho(Omega) = lim (F**n(x) - x)/n exists, is continuous and nondecreasing in Omega, rational iff there are periodic orbits |
| Arnold tongues | for rho = p/q the mode-locking interval has positive width for K > 0 (the 0/1 tongue is abs(Omega) <= K/(2*pi)); at K = 1 the union of all tongues has full Lebesgue measure (devil's staircase) |
| Denjoy theorem | an orientation-preserving C**1 circle diffeomorphism with irrational rotation number and derivative of bounded variation is topologically conjugate to the rotation by that number; C**1 alone is not enough (Denjoy counterexample) |
| Herman-Yoccoz theorem | a smooth (C**infinity or analytic) circle diffeomorphism whose rotation number is Diophantine is smoothly (respectively analytically) conjugate to the rotation |
| **Ricker map** | |
| definition, fixed points and multiplier | x' = x*e**(r*(1 - x/K)); fixed points x = 0 (multiplier e**r) and x = K (multiplier 1 - r); stable for 0 < r < 2 |
| bifurcations | flip at r = 2, period-4 flip at r = 2.5265, accumulation (onset of chaos) at r approximately 2.692; the map is unimodal with maximum at x = K/r |
| **Gauss (exponential) map** | |
| definition and structure | x' = e**(-alpha*x**2) + beta, f'(x) = -2*alpha*x*e**(-alpha*x**2); the fixed point is stable iff abs(f') < 1 there; the standard bifurcation diagram is drawn for alpha = 6.2, beta in [-1,1] |
| **Ikeda map** | |
| optical-cavity map | z' = 1 + u*z*e**(i*(0.4 - 6/(1 + abs(z)**2))); for u = 0.9 a strange attractor appears; u < 0.6 gives a stable fixed point; the Jacobian determinant is u**2 (area contraction rate u**2) |
| **Newton maps and rational maps** | |
| Newton map N(z) = z - p(z)/p'(z) | simple roots are superattracting fixed points; for z**2 - 1 the Moebius change w = (z-1)/(z+1) conjugates N to w -> w**2 exactly; for z**3 - 1 the basin boundaries are fractal and equal for the three roots |
| Newton map with a stable cycle | for p(z) = z**3 - 2*z + 2 the points 0 and 1 form an attracting 2-cycle of Newton's method (N(0) = 1, N(1) = 0) with multiplier 0 (superattracting) |
| Moebius map classification | z -> (a*z+b)/(c*z+d) with trace t and determinant D: parabolic iff t**2 = 4*D, elliptic iff t**2/D in [0,4), hyperbolic iff t**2/D > 4, loxodromic otherwise; the classification by t**2/D is the conjugacy class in PSL(2,C) |

Conjugacies with exact examples and invariants:

| Conjugacy | Statement |
|---|---|
| **Exact conjugacies** | |
| logistic r = 4 to tent T(y) = 1 - abs(2*y - 1) | x = sin(pi*y/2)**2 conjugates y -> T(y) to x -> 4*x*(1-x) (homeomorphism of [0,1]) |
| logistic r = 4 to Chebyshev T_2 | x = (1 - y)/2 conjugates y -> 2*y**2 - 1 to x -> 4*x*(1-x) |
| z**2 - 2 to Chebyshev T_2 | z = 2*y conjugates y -> 2*y**2 - 1 to z -> z**2 - 2 on [-2,2] |
| tent map as a factor of the doubling map | with folding map pi(x) = 1 - abs(2*x - 1), pi(2*x mod 1) = T(pi(x)): the tent map T(y) = 1 - abs(2*y-1) is a 2-to-1 factor of x -> 2*x mod 1 (semiconjugacy, not a conjugacy) |
| doubling map to angle doubling | x -> 2*x on R/Z is conjugate to z -> z**2 on the unit circle through z = e**(2*pi*i*x) |
| affine maps | x -> a*x + b with a != 1 is conjugate to x -> a*x by a translation; x -> x + b with b != 0 is conjugate to x -> x + 1 by scaling |
| quadratic maps | every quadratic polynomial z -> alpha*z**2 + beta*z + gamma with alpha != 0 is affinely conjugate to a unique z -> z**2 + c |
| logistic family to z**2 + c | x -> r*x*(1-x) is conjugate by z = r*(1/2 - x) to z -> z**2 + (r/2 - r**2/4) |
| Newton z**2 - 1 to squaring | w = (z-1)/(z+1) conjugates Newton's iteration to w -> w**2, so convergence of Newton's method from z is decided by abs(w) |
| **Invariants and classification** | |
| smooth conjugacy invariants | periods of periodic orbits and their multipliers are invariants of C**1 conjugacy (Poincare); Lyapunov exponents of periodic orbits are invariants; of C**0 conjugacy the orbit structure, topological entropy and the periods are invariants but not the multipliers |
| hyperbolic linear maps (Kuiper-Robbin) | two hyperbolic linear automorphisms of R**n are topologically conjugate iff they have the same number of eigenvalues inside the unit circle and the same orientation behaviour on the stable and unstable subspaces |
| rotation number | the rotation number is a topological conjugacy invariant of circle homeomorphisms (up to sign for orientation reversing conjugacy); homeomorphisms with equal irrational rotation number and no wandering intervals are conjugate |
| symbolic dynamics | the logistic map at r = 4 is semiconjugate to the full 2-shift by the itinerary map (x -> sequence of left/right symbols), injective except on a countable set |
| topological entropy as an invariant | entropy is invariant under conjugacy and, for expansive maps, upper semicontinuous; two shifts of finite type with different entropy are not conjugate (entropy ln rho(A)) |
| Smale horseshoe | a transverse homoclinic point implies a horseshoe, a hyperbolic invariant Cantor set on which the map is conjugate to the full 2-shift (Birkhoff-Smale theorem); entropy at least ln 2 |
| shadowing lemma | near a hyperbolic set every pseudo-orbit with sufficiently small jumps is shadowed by a true orbit (Anosov, Bowen); pseudo-orbit error delta gives shadowing distance O(delta) |
| KAM and twist maps | area-preserving twist maps with Diophantine rotation number have invariant circles persisting under small smooth perturbation (Moser twist theorem); Poincare-Birkhoff gives at least two periodic orbits of each rational rotation number between persisting circles |


==================== BOUNDARY VALUE PROBLEMS, DISCRETE GREEN FUNCTIONS, STURM-LIOUVILLE AND JACOBI MATRICES ====================

General linear boundary value problems:

Linear BVP statement: x_(n+1) = A_n*x_n + f_n for 0 <= n < T with the boundary condition M*x_0 + N*x_T = gamma; with Phi_n the fundamental matrix, Phi_0 = I, the problem has a unique solution for every f and gamma iff det(M + N*Phi_T) != 0
BVP solution formula: x_n = Phi_n*(M + N*Phi_T)**(-1)*(gamma - N*sum_(m=0..T-1) Phi_T*Phi_(m+1)**(-1)*f_m) + sum_(m=0..n-1) Phi_n*Phi_(m+1)**(-1)*f_m (invertible A_m)
Green's matrix: G(n,m) = Phi_n*(M + N*Phi_T)**(-1)*(-N*Phi_T*Phi_(m+1)**(-1)) + (Phi_n*Phi_(m+1)**(-1) if m < n else 0), so that x_n = sum_(m=0..T-1) G(n,m)*f_m for gamma = 0
Fredholm alternative for BVPs: either the homogeneous problem has only the trivial solution (and then the inhomogeneous problem is uniquely solvable) or it has a nontrivial solution and the inhomogeneous problem is solvable iff f is orthogonal to all solutions of the adjoint homogeneous problem
Periodic problem: x_(n+1) = A_n*x_n + f_n, x_0 = x_T has a unique T-periodic solution iff 1 is not an eigenvalue of the monodromy matrix Phi_T (Floquet multiplier 1 is the resonance)
Scalar periodic problem: x_(n+1) = a*x_n + f_n with x_N = x_0 has the unique solution x_0 = (sum_(k=0..N-1) a**(N-1-k)*f_k)/(1 - a**N) when a**N != 1
Two-point second-order BVP: x_(n+1) - 2*c*x_n + x_(n-1) = 0, x_0 = A, x_N = B has a unique solution iff U_(N-1)(c) != 0 (c != cos(k*pi/N), k = 1..N-1); for c = cosh(kappa) it is x_j = (A*sinh(kappa*(N-j)) + B*sinh(kappa*j))/sinh(kappa*N)
Determinant of the tridiagonal Toeplitz matrix with diagonal 2*c and off-diagonals -1 of order n: D_n = U_n(c) (Chebyshev of the second kind), D_n = 2*c*D_(n-1) - D_(n-2), D_0 = 1, D_1 = 2*c; for c = 1 this equals n + 1

Constant-coefficient problems and exact Green functions:

| Problem (grid j = 0..N, step 1) | Exact formula |
|---|---|
| **Dirichlet problem -(u_(j+1) - 2*u_j + u_(j-1)) = f_j, u_0 = u_N = 0** | |
| Green function | u_j = sum_(k=1..N-1) G(j,k)*f_k with G(j,k) = min(j,k)*(N - max(j,k))/N (symmetric, positive) |
| matrix and inverse | the tridiagonal matrix tridiag(-1,2,-1) of order N-1 has determinant N and inverse G |
| eigenpairs | lambda_m = 2 - 2*cos(m*pi/N) = 4*sin(m*pi/(2*N))**2, eigenvectors phi_m(j) = sqrt(2/N)*sin(j*m*pi/N), m = 1..N-1 (orthonormal) |
| spectral expansion | G(j,k) = sum_(m=1..N-1) phi_m(j)*phi_m(k)/lambda_m = min(j,k)*(N - max(j,k))/N |
| **Dirichlet problem with mass term** | |
| Green function (cosh(kappa) = 1 + m**2/2, operator -Delta2 u + m**2*u) | G(j,k) = sinh(kappa*min(j,k))*sinh(kappa*(N - max(j,k)))/(sinh(kappa)*sinh(kappa*N)) |
| infinite line | G(j) = e**(-kappa*abs(j))/(2*sinh(kappa)) for -u_(j+1) + (2 + m**2)*u_j - u_(j-1) = delta_(j,0) |
| periodic ring of N sites | G(j) = cosh(kappa*(N/2 - j))/(2*sinh(kappa)*sinh(kappa*N/2)) for 0 <= j <= N, from summing the image charges over the infinite line |
| **Neumann problems** | |
| Neumann with ghost points u_(-1) = u_1, u_(N+1) = u_(N-1) | eigenvalues 2 - 2*cos(m*pi/N), m = 0..N, eigenvectors cos(m*j*pi/N) (the DCT-I basis); zero eigenvalue with constant eigenvector, so the problem is solvable iff the weighted sum of f vanishes |
| Neumann with half-sample symmetry u_(-1) = u_0, u_N = u_(N-1) on j = 0..N-1 | eigenvalues 2 - 2*cos(m*pi/N), m = 0..N-1, eigenvectors cos(m*(j + 1/2)*pi/N) (the DCT-II basis) |
| **Periodic and Robin problems** | |
| periodic ring Z_N | eigenvalues 2 - 2*cos(2*pi*m/N), eigenvectors e**(2*pi*i*j*m/N)/sqrt(N), m = 0..N-1 (DFT basis); singular (zero mode) so solvable iff sum_j f_j = 0, solution unique up to a constant |
| periodic with mass | resolvent (m**2 - Delta2)**(-1) has circulant symbol 1/(m**2 + 2 - 2*cos(2*pi*m'/N)) (use the DFT: u = IDFT(DFT(f)/symbol)) |
| Toeplitz tridiagonal general | the matrix tridiag(b, a, c) of order n has eigenvalues a + 2*sqrt(b*c)*cos(k*pi/(n+1)), k = 1..n, with eigenvectors ((b/c)**(j/2)*sin(j*k*pi/(n+1)))_j (bc > 0 for real spectrum) |

Sturm-Liouville difference operators and discrete Sturm theory:

Discrete Sturm-Liouville problem: Delta(p_(n-1)*Delta x_(n-1)) + q_n*x_n + lambda*w_n*x_n = 0 for n = 1..N-1 with p_n > 0, w_n > 0 and Dirichlet data x_0 = x_N = 0 (equivalent to a Jacobi matrix eigenproblem for a symmetric tridiagonal matrix)
Spectral theory: the eigenvalues are real and simple, lambda_1 < ... < lambda_(N-1), the eigenvectors are orthogonal in the weight w, and the eigenvector for lambda_m has exactly m-1 sign changes (generalised zeros) (discrete Sturm oscillation theorem)
Cauchy interlacing for Jacobi matrices: the eigenvalues of the leading principal submatrix J_(n-1) strictly interlace the eigenvalues of J_n when all off-diagonal entries are nonzero
Sturm sequence: for a Jacobi matrix with monic characteristic polynomials p_k(lambda) = det(lambda*I - J_k), p_0 = 1, p_(k+1) = (lambda - a_k)*p_k - b_k**2*p_(k-1), the number of eigenvalues of J_n greater than lambda equals the number of sign changes in p_0(lambda),...,p_n(lambda) (bisection counts eigenvalues in O(n) operations per lambda)
Sturm separation theorem: between two consecutive generalised zeros of a nontrivial solution of the second-order equation there is exactly one generalised zero of any linearly independent solution
Discrete Sturm comparison theorem: for (1) Delta(p_n*Delta x_n) + q_n*x_(n+1) = 0 and (2) Delta(P_n*Delta y_n) + Q_n*y_(n+1) = 0 with 0 < P_n <= p_n and Q_n >= q_n, between two generalised zeros of a nontrivial solution of (1) every solution of (2) has a generalised zero
Generalised zero: a sequence x has a generalised zero in the interval (n, n+1] if x_n*x_(n+1) < 0 or x_(n+1) = 0; sign changes between consecutive indices therefore count as zeros
Nonoscillation and quadratic forms: Delta(p_n*Delta x_n) + q_n*x_(n+1) = 0 with p_n > 0 is disconjugate on [N, infinity) iff the form sum_(n>=N) (p_n*(Delta y_n)**2 - q_n*y_(n+1)**2) is positive definite on finitely supported sequences with y_N = 0 (Jacobi condition); equivalently the Riccati equation for z_n = p_n*Delta x_n/x_n has a solution on [N, infinity)
Discrete Euler (Kneser-type) equation: x_(n+1) - 2*x_n + x_(n-1) + (gamma/n**2)*x_n = 0 is oscillatory for gamma > 1/4 and nonoscillatory for gamma < 1/4 (the discrete analogue of t**2*x'' + gamma*x = 0, whose solutions behave like n**(1/2)*cos(sqrt(gamma - 1/4)*ln n))
Leighton-type criterion: if q_n >= 0 and sum_n q_n = infinity then Delta**2 x_n + q_n*x_(n+1) = 0 is oscillatory (discrete analogue of the Leighton-Wintner theorem for x'' + q*x = 0)
Discrete Wirtinger-Poincare inequality: for u with u_0 = u_N = 0, sum_(j=0..N-1) (u_(j+1) - u_j)**2 >= 4*sin(pi/(2*N))**2*sum_(j=1..N-1) u_j**2, with equality for u_j = sin(pi*j/N); in particular the constant is at least 4/N**2
Discrete maximum principle: if -Delta2 u_j + q_j*u_j >= 0 with q_j >= 0 in the interior and u_0, u_N >= 0 then u_j >= 0 for all j (the matrix is an M-matrix with nonnegative inverse, the Green function is nonnegative)
Prufer transformation (discrete): writing x_n = r_n*sin(theta_n), p_n*Delta x_n = r_n*cos(theta_n) converts the Sturm-Liouville equation to a first-order system for the angle theta_n, whose total rotation counts the generalised zeros
Self-adjointness: the operator L x = -Delta(p_(n-1)*Delta x_(n-1)) + q_n*x_n with Dirichlet conditions is symmetric on l**2 with the Green (Lagrange) identity sum_n (y_n*(L x)_n - x_n*(L y)_n) = [p_n*(x_(n+1)*y_n - x_n*y_(n+1))] boundary terms
Limit-point criteria: the half-line Jacobi operator with bounded a_n, b_n is essentially self-adjoint (limit-point case); Carleman's condition sum_n 1/b_n = infinity also implies essential self-adjointness and determinacy of the moment problem

Jacobi matrices, orthogonal polynomials and the three-term recurrence:

Three-term recurrence: monic orthogonal polynomials satisfy P_(n+1)(x) = (x - a_n)*P_n(x) - b_n**2*P_(n-1)(x), P_(-1) = 0, P_0 = 1, with a_n real and b_n > 0; P_n(x) = det(x*I - J_n) for the Jacobi matrix J_n = tridiag(b, a, b) of order n
Favard theorem: any sequence defined by the recurrence with real a_n and b_n > 0 is a sequence of monic polynomials orthogonal with respect to some positive Borel measure on R (Favard 1935)
Zeros of orthogonal polynomials: all n zeros of P_n are real, simple, lie in the convex hull of the support, and the zeros of P_n and P_(n+1) interlace strictly (consequence of the Sturm and Cauchy interlacing)
Christoffel-Darboux formula: sum_(k=0..n) p_k(x)*p_k(y) = (b_(n+1)*(p_(n+1)(x)*p_n(y) - p_n(x)*p_(n+1)(y)))/(x - y) for orthonormal p_k with recurrence coefficients a_n, b_n
Golub-Welsch algorithm: the n-point Gauss quadrature rule for the measure mu has nodes equal to the eigenvalues of J_n and weights w_i = mu_0*(first component of the i-th normalised eigenvector)**2; cost O(n**2) with the implicit QL algorithm
Stieltjes procedure and Chebyshev algorithm: recurrence coefficients are computed from discrete inner products (Stieltjes, stable) or from moments (Chebyshev modified moments, ill-conditioned for ordinary moments with condition number growing exponentially in n)
Weyl function and continued fraction: m(z) = integral(d mu(x)/(x - z)) = 1/(a_0 - z - b_1**2/(a_1 - z - b_2**2/(a_2 - z - ...))) (Jacobi continued fraction, convergents are ratios of consecutive associated polynomials)
Free Jacobi operator: the doubly infinite matrix with a_n = 0, b_n = 1 has purely absolutely continuous spectrum [-2,2] and resolvent (H - z)**(-1)(n,m) = zeta**abs(n-m)/(zeta - 1/zeta) with z = zeta + 1/zeta, abs(zeta) < 1
Spectral measure of the free half-line operator: d mu(x) = sqrt(4 - x**2)/(2*pi) dx on [-2,2] (Wigner semicircle) for the unit-offdiagonal half-line matrix, whose orthogonal polynomials are U_n(x/2)
Path graph adjacency: the matrix tridiag(1,0,1) of order n has characteristic polynomial U_n(x/2) and eigenvalues 2*cos(k*pi/(n+1)), k = 1..n

| Family | Recurrence coefficients (monic: a_n, b_n**2) and weight |
|---|---|
| **Classical continuous families** | |
| Legendre on [-1,1], weight 1 | a_n = 0, b_n**2 = n**2/(4*n**2 - 1) |
| Chebyshev first kind, weight 1/sqrt(1-x**2) | a_n = 0, b_1**2 = 1/2, b_n**2 = 1/4 for n >= 2 |
| Chebyshev second kind, weight sqrt(1-x**2) | a_n = 0, b_n**2 = 1/4 |
| Hermite (probabilists), weight e**(-x**2/2) | a_n = 0, b_n**2 = n |
| Hermite (physicists), weight e**(-x**2) | a_n = 0, b_n**2 = n/2 |
| Laguerre generalised, weight x**alpha*e**(-x) on (0,inf) | a_n = 2*n + 1 + alpha, b_n**2 = n*(n + alpha) |
| Jacobi weight (1-x)**alpha*(1+x)**beta | a_n = (beta**2 - alpha**2)/((2*n + alpha + beta)*(2*n + alpha + beta + 2)), b_n**2 = 4*n*(n+alpha)*(n+beta)*(n+alpha+beta)/((2*n+alpha+beta)**2*(2*n+alpha+beta+1)*(2*n+alpha+beta-1)) |
| **Discrete orthogonal polynomials (difference equations in x)** | |
| Charlier C_n(x;a), weight a**x/x! on x = 0,1,2,..., a > 0 | recurrence -x*C_n = a*C_(n+1) - (n+a)*C_n + n*C_(n-1); difference equation in x: -n*C_n(x) = a*C_n(x+1) - (x+a)*C_n(x) + x*C_n(x-1); C_n(x;a) = 2F0(-n,-x;;-1/a) |
| Krawtchouk K_n(x;p,N), weight binomial(N,x)*p**x*(1-p)**(N-x), x = 0..N | recurrence -x*K_n = p*(N-n)*K_(n+1) - (p*(N-n) + n*(1-p))*K_n + n*(1-p)*K_(n-1); K_n(x;p,N) = 2F1(-n,-x;-N;1/p) |
| Meixner M_n(x;beta,c), weight (beta)_x*c**x/x! on x = 0,1,..., beta > 0, 0 < c < 1 | recurrence (c-1)*x*M_n = c*(n+beta)*M_(n+1) - (n + (n+beta)*c)*M_n + n*M_(n-1); M_n(x;beta,c) = 2F1(-n,-x;beta;1 - 1/c) |
| Hahn Q_n(x;alpha,beta,N) | weight binomial(alpha+x,x)*binomial(beta+N-x,N-x) on x = 0..N; the discrete analogue of the Jacobi polynomials |
| Askey scheme bispectrality | classical discrete orthogonal polynomials satisfy both a three-term recurrence in n and a second-order difference equation in the lattice variable x; Leonard (1982) classified the orthogonal polynomial systems with this dual property (the Askey-Wilson and q-Racah polynomials at the top of the scheme) |


==================== DISCRETE RICCATI, LYAPUNOV AND SYLVESTER EQUATIONS (CONTROL) ====================

Discrete algebraic Riccati equation (DARE) and LQR:

LQR problem: minimise J = sum_(k>=0) (x_k**T*Q*x_k + u_k**T*R*u_k) subject to x_(k+1) = A*x_k + B*u_k with Q >= 0 (symmetric), R > 0; the optimal control is the linear feedback u_k = -K*x_k and the optimal cost is x_0**T*P*x_0
DARE: P = A**T*P*A - A**T*P*B*(R + B**T*P*B)**(-1)*B**T*P*A + Q; equivalent form P = A**T*P*(I + B*R**(-1)*B**T*P)**(-1)*A + Q when A is invertible or P is nonsingular
Optimal gain: K = (R + B**T*P*B)**(-1)*B**T*P*A and the closed-loop matrix A - B*K is Schur stable for the stabilising solution
LQR existence and uniqueness: if (A,B) is stabilisable and (C,A) is detectable with Q = C**T*C, the DARE has a unique positive semidefinite solution P and it is the stabilising solution (spectral radius of A - B*K < 1); if (C,A) is observable then P > 0
Riccati difference equation: the finite-horizon solution is P_k = Q + A**T*P_(k+1)*A - A**T*P_(k+1)*B*(R + B**T*P_(k+1)*B)**(-1)*B**T*P_(k+1)*A with terminal value P_N = Q_f, run backward; the minimal cost is x_0**T*P_0*x_0
Monotone convergence: with P_N = 0 the backward iterates increase monotonically (in the Loewner order) to the minimal positive semidefinite solution of the DARE; under stabilisability and detectability they converge to the stabilising solution for any P_N >= 0
Scalar DARE closed form: for scalars a, b, q > 0, r > 0, b != 0 the stabilising solution is p = ((q*b**2 - r*(1 - a**2)) + sqrt((q*b**2 - r*(1 - a**2))**2 + 4*b**2*q*r))/(2*b**2), the positive root of b**2*p**2 + (r*(1 - a**2) - q*b**2)*p - q*r = 0
Scalar gain and closed loop: k = a*b*p/(r + b**2*p) and the closed-loop pole a - b*k = a*r/(r + b**2*p) has modulus < 1
Radon lemma: the Riccati difference equation is linearised by P_k = Y_k*X_k**(-1) where the pair (X_k,Y_k) obeys a linear recursion whose matrix is the symplectic matrix S below (the matrix analogue of the scalar Moebius case of the first-order part)
Symplectic matrix: for invertible A the matrix S = [[A + G*A**(-T)*Q, -G*A**(-T)],[-A**(-T)*Q, A**(-T)]] with G = B*R**(-1)*B**T satisfies S**T*J*S = J, has eigenvalues in pairs (lambda, 1/lambda), and S*[I;P] = [I;P]*(A + G*A**(-T)*(Q - P)) with the closed-loop eigenvalues inside the unit disc; the stabilising solution is P = Y*X**(-1) for a basis [X;Y] of the stable invariant subspace of S
Newton-Kleinman (Hewer) iteration: given a stabilising K_0, solve the Stein equation (A - B*K_j)**T*P_j*(A - B*K_j) - P_j + Q + K_j**T*R*K_j = 0 and set K_(j+1) = (R + B**T*P_j*B)**(-1)*B**T*P_j*A; converges quadratically to the stabilising solution with P_0 >= P_1 >= ... >= P and each iterate stabilising
Structure-preserving doubling algorithm (SDA): A_0 = A, G_0 = B*R**(-1)*B**T, H_0 = Q; A_(k+1) = A_k*(I + G_k*H_k)**(-1)*A_k, G_(k+1) = G_k + A_k*(I + G_k*H_k)**(-1)*G_k*A_k**T, H_(k+1) = H_k + A_k**T*H_k*(I + G_k*H_k)**(-1)*A_k; H_k -> P and A_k -> 0 quadratically when the stabilising solution exists and the spectral radius of the closed loop is less than 1
Kalman filter duality: the filter error covariance obeys P_(k+1) = A*P_k*A**T - A*P_k*C**T*(C*P_k*C**T + V)**(-1)*C*P_k*A**T + W, the DARE for the dual pair (A**T, C**T) with Q = W, R = V; the steady-state Kalman gain is L = A*P*C**T*(C*P*C**T + V)**(-1) and the filter A - L*C is Schur stable for the stabilising solution
LQG separation: optimal output-feedback regulation combines the LQR gain K and the Kalman gain L independently (separation principle); the closed-loop spectrum is spec(A - B*K) union spec(A - L*C)
Discrete bounded real lemma: for the stable system G(z) = C*(z*I - A)**(-1)*B + D, the H-infinity norm satisfies norm(G)_inf < 1 iff there is P > 0 with [[A**T*P*A - P, A**T*P*B, C**T],[B**T*P*A, B**T*P*B - I, D**T],[C, D, -I]] < 0
Discrete KYP lemma: for stable (A,B), the frequency-domain inequality [(e**(i*w)*I - A)**(-1)*B; I]**H*M*[(e**(i*w)*I - A)**(-1)*B; I] <= 0 for all w holds iff there exists a symmetric P with M + [[A**T*P*A - P, A**T*P*B],[B**T*P*A, B**T*P*B]] <= 0 (a linear matrix inequality)
H2 norm: for stable G(z) = C*(z*I - A)**(-1)*B, norm(G)_2**2 = trace(C*W*C**T) = trace(B**T*Q_o*B) where W and Q_o are the reachability and observability Gramians solving A*W*A**T - W + B*B**T = 0 and A**T*Q_o*A - Q_o + C**T*C = 0
Hankel singular values: the square roots of the eigenvalues of W*Q_o are input-output invariants; balanced truncation to order r satisfies norm(G - G_r)_inf <= 2*sum_(i>r) sigma_i (also valid in discrete time, Al-Saggaf and Franklin)
Discrete Lyapunov and Stein solution by doubling (Smith's method): X_(k+1) = X_k + A_k*X_k*A_k**T, A_(k+1) = A_k**2, X_0 = Q, converges quadratically to the solution of X - A*X*A**T = Q for rho(A) < 1, with X_k = sum_(j<2**k) A**j*Q*(A**T)**j
Bartels-Stewart (Schur) algorithm: for A*X*A**T - X = -Q reduce A to real Schur form A = U*T*U**T and solve the quasi-triangular Stein equation block by block in O(n**3) flops; the Hammarling variant solves directly for the Cholesky factor of X from a factor of Q
Lyapunov inequality (LMI): the matrix A is Schur stable iff there is P > 0 with A**T*P*A - P < 0; for robust stability of a polytope co{A_1,...,A_m} a common P is a sufficient (quadratic stability) condition that is not necessary


==================== DELAY, VOLTERRA AND FRACTIONAL DIFFERENCE EQUATIONS ====================

Delay difference equations:

Delay equation and lift: x_(n+1) = a_0*x_n + a_1*x_(n-1) + ... + a_k*x_(n-k) is a linear recurrence of order k+1 with characteristic polynomial lambda**(k+1) - a_0*lambda**k - ... - a_k; the lifted state (x_n,...,x_(n-k)) obeys a companion-matrix system
Delay-independent sufficient stability: if sum_j abs(a_j) < 1 then all roots of the characteristic polynomial satisfy abs(lambda) < 1 (Rouche), for every delay structure
Positive-coefficient case: for a_j >= 0 the characteristic polynomial has a unique positive root lambda_1 that dominates all roots in modulus (Perron-Frobenius) and lambda_1 < 1 iff sum_j a_j < 1, lambda_1 = 1 iff sum_j a_j = 1
Single-delay stability of the second-order case: x_(n+1) = a*x_n + b*x_(n-1) is asymptotically stable iff abs(b) < 1 and abs(a) < 1 - b (the triangle region of the degree-two Jury test)
Levin-May theorem: x_(n+1) = x_n - p*x_(n-k) (p > 0, integer k >= 1) is asymptotically stable iff 0 < p < 2*cos(k*pi/(2*k+1)); the bound is 1 for k = 1, 2*cos(2*pi/5) = 0.6180 for k = 2, 2*cos(3*pi/7) = 0.4450 for k = 3, and it decreases to 0 as k grows
Boundary of the Levin-May region: at p = 2*cos(k*pi/(2*k+1)) the equation lambda**(k+1) - lambda**k + p = 0 has the conjugate pair e**(+-i*pi/(2*k+1)) on the unit circle (a Neimark-Sacker type bifurcation of the delay equation) and all other roots inside
Delayed logistic family: x_(n+1) = r*x_n*(1 - x_(n-k)) linearises at x = 1 - 1/r to y_(n+1) = y_n - (r-1)*y_(n-k), so the fixed point is stable iff 1 < r < 1 + 2*cos(k*pi/(2*k+1)) (k = 1: r < 2)
Hutchinson-Wright discrete equation: x_(n+1) = x_n*e**(r*(1 - x_(n-k))) linearises to y_(n+1) = y_n - r*y_(n-k) at x = 1, so stability needs 0 < r < 2*cos(k*pi/(2*k+1)) (k = 0 gives r < 2, the Ricker flip)
Scalar equation with delay and a stabilising term: x_(n+1) = a*x_n + b*x_(n-k) has the delay-independent stability condition abs(a) + abs(b) < 1, and for abs(a) + abs(b) >= 1 the stability region depends on k (Kuruklis 1994 gives the exact region)

Volterra difference equations and resolvents:

Volterra equation of the second kind (convolution type): x_n = f_n + sum_(j=0..n-1) k_(n-j)*x_j (n >= 0); its unique solution is x_n = f_n + sum_(j=0..n-1) r_(n-j)*f_j with resolvent r_n = k_n + sum_(j=1..n-1) k_j*r_(n-j) (r_1 = k_1)
Resolvent generating function: if K(z) = sum_(n>=1) k_n*z**n and R(z) = sum_(n>=1) r_n*z**n then R(z) = K(z)/(1 - K(z)), equivalently 1 + R(z) = 1/(1 - K(z)) (solution by generating functions or the Z-transform: see the Z-transform catalogs)
Volterra equation of the first kind: sum_(j=0..n) k_(n-j)*x_j = f_n with k_0 != 0 has the unique solution x_n = (f_n - sum_(j=0..n-1) k_(n-j)*x_j)/k_0 (triangular), or in generating functions X(z) = F(z)/K(z); if k_0 = 0 the equation is ill-posed unless f_0 = 0 and the problem reduces to one of the equation with kernel shifted by one index
Volterra-type difference equation x_(n+1) = a*x_n + sum_(j=0..n) k_(n-j)*x_j + f_n: with unilateral Z-transform X(z)*(z - a - K(z)) = z*x_0 + F(z) where K(z) = sum_(m>=0) k_m*z**(-m), so the characteristic equation is z = a + K(z)
Paley-Wiener theorem (difference version): if sum_n abs(k_n) < infinity then the resolvent r belongs to l**1 iff 1 - K(z) != 0 for all abs(z) <= 1 (equivalently the solution map is bounded on l**1 and on l**infinity)
Perron-type l**1 stability for Volterra equations: x_(n+1) = a*x_n + sum_(j<=n) k_(n-j)*x_j with a + sum abs(k_j) < 1 gives x_n -> 0 for every initial value (a sufficient condition from the weighted sum)
Renewal equation: u_n = f_n + sum_(j=1..n) k_j*u_(n-j) with k_j >= 0, sum_j k_j = 1, mu = sum_j j*k_j < infinity and aperiodic kernel has u_n -> (sum_n f_n)/mu (Erdos-Feller-Pollard renewal theorem); for the delta-forcing f = delta_0 this is the renewal sequence of a recurrent event with mean recurrence time mu
Discrete Gronwall inequality: if u_n <= a_n + sum_(k<n) b_k*u_k with b_k >= 0 then u_n <= a_n + sum_(k<n) a_k*b_k*prod_(j=k+1..n-1) (1 + b_j); for nondecreasing a_n this gives u_n <= a_n*prod_(k<n)(1 + b_k) <= a_n*exp(sum_(k<n) b_k)
Discrete Bellman-Gronwall in convolution form: if u_n <= c + sum_(k<n) b*u_k then u_n <= c*(1 + b)**n, which is attained by the equation u_n = c*(1+b)**n (first-order linear equation u_(n+1) = (1+b)*u_n)
Exponential kernel reduction: x_(n+1) = a*x_n + sum_(j=0..n) b**(n-j)*x_j is equivalent to the order-two recurrence x_(n+2) = (a + b + 1)*x_(n+1) - a*b*x_n with x_1 = (a + 1)*x_0 (the kernel b**m is annihilated by E - b)
Rational kernels: if K(z) is a rational function then the Volterra equation is equivalent to a linear recurrence of finite order whose characteristic polynomial is the numerator of z - a - K(z); exponential kernels k_m = c*b**m are the simplest case

Fractional difference equations (definitions and identities):

Falling factorial of real order: t**(nu) (falling) = Gamma(t + 1)/Gamma(t + 1 - nu); it satisfies Delta t**(nu) = nu*t**(nu - 1) (Delta the forward difference in t)
Fractional sum (Miller-Ross, Atici-Eloe): for nu > 0, (Delta_a**(-nu) f)(t) = (1/Gamma(nu))*sum_(s=a..t-nu) (t - s - 1)**(nu - 1) (falling)*f(s), defined for t in {a + nu, a + nu + 1, ...}
Fractional difference (Riemann-Liouville type): for m - 1 < nu <= m, Delta_a**nu f(t) = Delta**m Delta_a**(-(m - nu)) f(t); the Caputo-type version applies Delta**m first to f and then the fractional sum
Fractional power rule: for mu > -1, nu > 0 and t in {a + mu + nu, a + mu + nu + 1, ...}, (1/Gamma(nu))*sum_(s=a+mu..t-nu) (t - s - 1)**(nu - 1) (falling)*(s - a)**(mu) (falling) = (Gamma(mu + 1)/Gamma(mu + nu + 1))*(t - a)**(mu + nu) (falling), the analogue of the Riemann-Liouville integral of a power (the sum starts at a + mu; for mu = 0, nu = 1 it gives t - a)
Index law: Delta**(-mu) Delta**(-nu) f = Delta**(-mu - nu) f for mu, nu > 0 (semigroup property of the fractional sum); fractional differences satisfy this law only with additional initial-condition terms
Gruenwald-Letnikov difference: (Delta_h**alpha f)(t) = h**(-alpha)*sum_(k=0..n) w_k**(alpha)*f(t - k*h) with w_k**(alpha) = (-1)**k*binomial(alpha,k), generating function sum_k w_k**(alpha)*z**k = (1 - z)**alpha
Gruenwald weights recursion: w_0 = 1, w_k = w_(k-1)*(1 - (alpha + 1)/k); for 0 < alpha < 1 all w_k (k >= 1) are negative and sum_(k>=0) w_k = 0; asymptotically w_k ~ k**(-alpha-1)/Gamma(-alpha) (algebraic memory)
Fractional summation weights: the coefficients of (1 - z)**(-nu) are Gamma(n + nu)/(Gamma(nu)*n!) = binomial(n + nu - 1, n), which behave like n**(nu-1)/Gamma(nu) and sum to the fractional integral of the constant
Composition of Gruenwald operators: (1 - z)**alpha*(1 - z)**beta = (1 - z)**(alpha + beta), so the weights satisfy sum_(k=0..n) w_k**(alpha)*w_(n-k)**(beta) = w_n**(alpha + beta) (Vandermonde-type convolution identity)
Fractional differencing in time series: the ARFIMA operator (1 - B)**d with backshift B uses the weights w_k**(d); the process is stationary iff d < 1/2 and invertible iff d > -1/2, with autocovariances decaying like n**(2*d - 1)
Fractional linear difference equation: sum_(k=0..n) w_k**(alpha)*y_(n-k) = lambda*y_(n-1) + g_n is a Volterra equation of the second kind in y, solved by generating functions Y(z) = G(z)/((1 - z)**alpha - lambda*z) (with y_(-1) = 0)


==================== LINEAR RECURRENCES OVER RINGS AND FINITE FIELDS ====================

Linear recurring sequences over a field and polynomial order:

Setting over GF(q): a sequence s with s_(n+L) = c_1*s_(n+L-1) + ... + c_L*s_n (c_L != 0) has characteristic polynomial f(x) = x**L - c_1*x**(L-1) - ... - c_L and connection (feedback) polynomial C(x) = 1 - c_1*x - ... - c_L*x**L = x**L*f(1/x); there are q**L such sequences (one per initial state) and they form a vector space isomorphic to GF(q)[x]/(f)
Shift and multiplication: identifying a sequence with an element of GF(q)[x]/(f), the shift operator is multiplication by x; hence the period of the sequence generated by a nonzero state is a divisor of the order ord(f), the least e >= 1 with f dividing x**e - 1 (f(0) != 0)
Minimal polynomial of a sequence: the monic polynomial g of least degree annihilating s (g(E)s = 0) divides every characteristic polynomial of s; the least period of s equals ord(g) (g(0) != 0)
Order of a polynomial (Lidl-Niederreiter): if f = f_1**(e_1)*...*f_r**(e_r) with distinct irreducible f_i and f(0) != 0, then ord(f) = p**t*lcm(ord(f_1),...,ord(f_r)) where p is the characteristic and t is the least integer with p**t >= max(e_i)
Order of an irreducible polynomial: for f irreducible of degree L over GF(q) with f(0) != 0, ord(f) divides q**L - 1 and equals the multiplicative order of any root in GF(q**L); f is primitive iff ord(f) = q**L - 1
Number of primitive polynomials: the number of monic primitive polynomials of degree L over GF(q) is phi(q**L - 1)/L; over GF(2) it is 1, 1, 2, 2, 6, 6, 18, 16, 48, 60 for L = 1..10
Number of monic irreducible polynomials: (1/L)*sum_(d divides L) mu(L/d)*q**d; over GF(2) 2, 1, 2, 3, 6, 9, 18, 30, 56, 99 for L = 1..10
Maximal-length sequence (m-sequence): a nonzero sequence from a primitive characteristic polynomial of degree L over GF(q) has the maximal period q**L - 1 and visits every nonzero state exactly once per period
Trace representation: if f is irreducible of degree L with a root alpha in GF(q**L), every sequence with characteristic polynomial f has the form s_n = Tr_(GF(q**L)/GF(q))(beta*alpha**n) for a unique beta in GF(q**L) (all q**L sequences correspond to beta)
Decimation: for an m-sequence s of period N = 2**L - 1 and gcd(d,N) = 1 the decimated sequence s_(d*n) is again an m-sequence (with the primitive polynomial whose roots are alpha**d); gcd(d,N) > 1 gives a shorter period N/gcd(d,N)
Golomb randomness postulates for binary m-sequences: in one period there are 2**(L-1) ones and 2**(L-1) - 1 zeros (balance); half of the runs have length 1, a quarter have length 2, and so on (run property); the autocorrelation of the sequence mapped to plus or minus one is N at shift 0 and -1 at all other shifts (two-level)
Shift-and-add property: the sum (over GF(2)) of an m-sequence and any nonzero cyclic shift of itself is another cyclic shift of the same sequence
State graph of an LFSR: the map on states (s_n,...,s_(n+L-1)) is a bijection, so the state graph is a disjoint union of cycles; the zero state is a fixed point and for primitive f all other states lie on one cycle of length q**L - 1
Galois versus Fibonacci configuration: the Galois LFSR (multiplication by x modulo f) and the Fibonacci LFSR (feedback from taps) generate the same set of output sequences with the same characteristic polynomial; the Galois form has shorter critical path in hardware
De Bruijn sequences: adding the all-zero state to a binary m-sequence (inserting one zero in the longest zero run) gives a cyclic sequence of length 2**L in which every L-bit word appears once; the number of binary de Bruijn sequences of order n is 2**(2**(n-1) - n) (BEST theorem)
Linear complexity of a periodic sequence: for period N and S(x) = s_0 + s_1*x + ... + s_(N-1)*x**(N-1), L(s) = N - deg gcd(x**N - 1, S(x)); for q = 2 and N = 2**n the Games-Chan algorithm computes L(s) in O(N) operations
Linear complexity profile: for a sequence s_0..s_(n-1) the linear complexity L_n is nondecreasing, and when L_(n+1) > L_n then L_(n+1) = n + 1 - L_n
Counting by linear complexity (binary): the number of binary sequences of length n with linear complexity L is 1 for L = 0, 2**(2*L - 1) for 1 <= L <= n/2 and 2**(2*(n - L)) for n/2 < L <= n (Gustavson); the expected linear complexity of a random length-n binary sequence is n/2 + (4 + r(n))/18 - (n/3 + 2/9)/2**n with r(n) = n mod 2 (Rueppel)
Berlekamp-Massey algorithm: given s_0..s_(n-1) over a field it computes the connection polynomial C(x) of the shortest LFSR generating the sequence in O(n**2) field operations; if 2*L <= n the shortest LFSR is unique, so 2*L terms of an order-L recurrence determine it; the same output as the extended Euclidean algorithm applied to x**(2L) and S(x)
Berlekamp-Massey invariants: maintain (C, B, L, m, b) with discrepancy d = s_n + sum_(i=1..L) c_i*s_(n-i); if d = 0 then m = m + 1; else if 2*L <= n then T = C, C = C - (d/b)*x**m*B, L = n + 1 - L, B = T, b = d, m = 1; else C = C - (d/b)*x**m*B, m = m + 1
Berlekamp-Massey equivalence: BM is equivalent to computing the continued fraction expansion of S(x)/x**n (Pade approximation) and to solving the Hankel system H*c = -h; over the rationals it recovers the recurrence of Fibonacci-type sequences from 2k terms exactly with Fractions
Reeds-Sloane algorithm: shortest linear recurrence over Z_m (rings) for sequences of length n in O(n**2) operations, generalising Berlekamp-Massey to ring coefficients; for prime-power moduli the recurrence need not be unique
Rational reconstruction link: a sequence satisfies a linear recurrence of order L iff the generating function is a rational function P(x)/C(x) with deg C <= L and deg P < L; the Hankel matrix (s_(i+j)) has rank equal to the minimal order
Wiedemann algorithm: solves a sparse linear system A*x = b over a finite field by computing the minimal polynomial of the Krylov sequence u**T*A**i*v with Berlekamp-Massey in O(n) matrix-vector products plus O(n**2) field operations

Periods modulo m (Pisano, linear congruential and matrix recurrences):

| Quantity | Value or theorem |
|---|---|
| **Pisano periods pi(m) of the Fibonacci numbers** | |
| first values | pi(2) = 3, pi(3) = 8, pi(4) = 6, pi(5) = 20, pi(6) = 24, pi(7) = 16, pi(8) = 12, pi(9) = 24, pi(10) = 60, pi(11) = 10, pi(12) = 24 |
| multiplicativity | pi(lcm(m,n)) = lcm(pi(m),pi(n)); in particular pi(m) = lcm over prime powers p**k dividing m of pi(p**k) |
| prime powers | pi(2**k) = 3*2**(k-1), pi(5**k) = 4*5**k, pi(p**k) divides p**(k-1)*pi(p) for every prime p (equality for all primes tested; the equality for all p is Wall's open conjecture) |
| decimal digits | pi(10**k) = 15*10**(k-1) for k >= 3 (pi(10) = 60, pi(100) = 300, pi(1000) = 1500) |
| primes p != 2, 5 | pi(p) divides p - 1 if p = 1 or 4 (mod 5) and divides 2*(p + 1) if p = 2 or 3 (mod 5); pi(p) is even for p > 2 |
| upper bound | pi(n) <= 6*n with equality iff n = 2*5**k with k >= 1 |
| rank of apparition | alpha(m) = least n >= 1 with m dividing F_n; pi(m) = alpha(m)*t with t in {1,2,4} (the order of F_(alpha+1) modulo m); for primes p != 2, 5 alpha(p) divides p - (5/p) with (5/p) the Legendre symbol |
| no Wall-Sun-Sun primes known | a prime p with p**2 dividing F_(p - (5/p)) would be a Wall-Sun-Sun prime; none is known |
| **Lucas sequences mod p** | |
| rank of apparition of U_n(P,Q) mod p | for a prime p not dividing 2*Q*D (D = P**2 - 4*Q) the least n >= 1 with p dividing U_n divides p - (D/p) with (D/p) the Legendre symbol; the period of the sequence mod p is this rank times the multiplicative order of U_(rank+1) modulo p |
| **Linear congruential generators x_(n+1) = a*x_n + c mod m** | |
| Hull-Dobell theorem | the period is m (for every seed) iff gcd(c,m) = 1, a - 1 is divisible by every prime factor of m, and a - 1 is divisible by 4 whenever 4 divides m |
| multiplicative generator c = 0, m = p prime | the period for seed != 0 is the multiplicative order of a modulo p, at most p - 1 with equality iff a is a primitive root |
| affine map mod a prime p | x_(n+1) = a*x_n + b with a != 1 has period ord_p(a) from every seed except the fixed point b/(1-a); for a = 1, b != 0 the period is p |
| matrix recurrences over Z_m | the sequence X_(n+1) = A*X_n has period dividing the order of A in GL_k(Z_m); the order of GL_k(GF(q)) is prod_(i=0..k-1) (q**k - q**i) bounds the order of A in GL_k(GF(q)) as a divisor of it |
| **Chinese remainder for sequences** | |
| composite modulus | for m = m_1*m_2 with gcd(m_1,m_2) = 1 the recurrence mod m is isomorphic to the pair of recurrences mod m_1 and mod m_2, and the period is the lcm of the two periods |
| pure periodicity | a linear recurrence mod m whose last coefficient c_0 is invertible mod m is purely periodic (the step map is a bijection on states); if c_0 is not invertible it is eventually periodic with a nonempty preperiod in general |


==================== DIFFERENCE EQUATIONS FROM DISCRETISATIONS OF ODES ====================

One-step methods on the Dahlquist test equation y' = lambda*y (z = h*lambda):

| Method | Stability function R(z) (y_(n+1) = R(z)*y_n) and properties |
|---|---|
| **Basic methods** | |
| forward Euler | R = 1 + z; order 1; absolute stability region the disc abs(1 + z) < 1; stable on the real axis for -2 < z < 0 |
| backward Euler | R = 1/(1 - z); order 1; A-stable and L-stable (R(infinity) = 0); stable outside the disc abs(1 - z) <= 1 |
| trapezoid rule and implicit midpoint | R = (1 + z/2)/(1 - z/2); order 2; A-stable, abs(R(i*y)) = 1 (exactly conservative on the imaginary axis), R(infinity) = -1 so not L-stable |
| theta method | R = (1 + (1 - theta)*z)/(1 - theta*z); order 2 iff theta = 1/2, else 1; A-stable iff theta >= 1/2; L-stable iff theta = 1 |
| **Explicit Runge-Kutta stability polynomials (s stages, order s for s <= 4)** | |
| order 2 (Heun, midpoint, Ralston) | R = 1 + z + z**2/2; real stability limit -2 (z in (-2,0)); no stability on the imaginary axis except the origin |
| order 3 (Kutta, Heun third order) | R = 1 + z + z**2/2 + z**3/6; real limit -2.5127; imaginary axis limit sqrt(3) = 1.7321 |
| order 4 (classical RK4) | R = 1 + z + z**2/2 + z**3/6 + z**4/24; real limit -2.7853; imaginary limit 2*sqrt(2) = 2.8284; e**z - R(z) = z**5/120 + O(z**6) |
| explicit RK with s > p stages | R(z) = sum_(k<=p) z**k/k! + sum_(p<k<=s) gamma_k*z**k with free gamma_k used to enlarge the stability region (e.g. Chebyshev and optimised stability polynomials) |
| **Implicit Runge-Kutta stability functions** | |
| Gauss-Legendre s = 1 (implicit midpoint) | R = (1 + z/2)/(1 - z/2), order 2 |
| Gauss-Legendre s = 2 | R = (1 + z/2 + z**2/12)/(1 - z/2 + z**2/12), order 4, A-stable and symmetric (abs(R(i*y)) = 1) |
| Gauss-Legendre general s | R is the diagonal (s,s) Pade approximant of e**z, order 2*s, A-stable, abs(R(i*y)) = 1, R(infinity) = (-1)**s |
| Radau IIA s = 1 (backward Euler) | R = 1/(1 - z), order 1 |
| Radau IIA s = 2 | R = (1 + z/3)/(1 - 2*z/3 + z**2/6), order 3, L-stable |
| Radau IIA general s | R is the (s-1,s) Pade approximant of e**z, order 2*s - 1, L-stable, algebraically stable |
| Lobatto IIIC | R is the (s-2,s) Pade approximant, order 2*s - 2, L-stable |

Pade approximants of the exponential and A-stability:

Pade approximant of e**z: R_(k,j)(z) = P_k(z)/Q_j(z) with P_k(z) = sum_(i=0..k) ((k+j-i)!*k!)/((k+j)!*i!*(k-i)!)*z**i and Q_j(z) = P_j(-z); order k + j with e**z - R_(k,j)(z) = (-1)**j*k!*j!/((k+j)!*(k+j+1)!)*z**(k+j+1) + O(z**(k+j+2))
A-stability of Pade approximants (Ehle's conjecture, proved by Wanner-Hairer-Norsett 1978): R_(k,j) is A-stable iff j - 2 <= k <= j; it is L-stable iff k = j - 1 or k = j - 2
Order stars (Wanner-Hairer-Norsett): the order star of a rational approximation R of e**z is the set where abs(R(z)) > abs(e**z); it has p + 1 sectors of angle pi/(p+1) at the origin and its geometry proves Ehle's conjecture and the Dahlquist second barrier
Order barriers for Runge-Kutta: an explicit RK method with s stages has order at most s, and order p <= s only for s <= 4; the minimal numbers of stages for orders 1,...,8 are 1, 2, 3, 4, 6, 7, 9, 11 (order 8 needs 11 stages)
Number of order conditions: the number of rooted trees with at most p vertices gives the number of RK order conditions, 1, 2, 4, 8, 17, 37, 85, 200, 486, 1205 for p = 1..10 (Butcher)
Butcher order conditions to order 4 (A = (a_ij), b, c with c_i = sum_j a_ij): sum_i b_i = 1; sum_i b_i*c_i = 1/2; sum_i b_i*c_i**2 = 1/3; sum_(i,j) b_i*a_ij*c_j = 1/6; sum_i b_i*c_i**3 = 1/4; sum_(i,j) b_i*c_i*a_ij*c_j = 1/8; sum_(i,j) b_i*a_ij*c_j**2 = 1/12; sum_(i,j,k) b_i*a_ij*a_jk*c_k = 1/24
Collocation methods: an s-stage collocation RK method with nodes c_i has order at least s; with Gauss nodes order 2*s; with Radau nodes (including c = 1) order 2*s - 1; with Lobatto nodes order 2*s - 2
Algebraic stability and B-stability: an RK method is B-stable (contractive for dissipative problems) if b_i >= 0 and the matrix M = B*A + A**T*B - b*b**T is positive semidefinite (B = diag(b)); Gauss, Radau IIA and Lobatto IIIC methods are algebraically stable
Classical RK4 tableau: c = (0, 1/2, 1/2, 1), b = (1/6, 1/3, 1/3, 1/6), a_21 = a_32 = 1/2, a_43 = 1; satisfies all eight conditions above (order exactly 4)
Gauss-Legendre two-stage tableau: c = (1/2 - sqrt(3)/6, 1/2 + sqrt(3)/6), b = (1/2, 1/2), A = [[1/4, 1/4 - sqrt(3)/6],[1/4 + sqrt(3)/6, 1/4]]; order 4
Global error: for a method of order p and f Lipschitz with constant L the global error satisfies abs(e_n) <= (e**(L*t_n) - 1)/L*C*h**p (the discrete Gronwall argument applied to the error recurrence e_(n+1) = e_n + h*(increment difference) + local error)

Linear multistep methods as difference equations:

Linear multistep method: sum_(j=0..k) alpha_j*y_(n+j) = h*sum_(j=0..k) beta_j*f_(n+j) with alpha_k = 1; characteristic polynomials rho(xi) = sum alpha_j*xi**j and sigma(xi) = sum beta_j*xi**j; for y' = lambda*y it is the linear recurrence with stability polynomial rho(xi) - z*sigma(xi)
Order conditions: the method has order p iff C_q = sum_j (alpha_j*j**q/q! - beta_j*j**(q-1)/(q-1)!) = 0 for q = 0,1,...,p (with the beta term absent for q = 0) and the error constant is C_(p+1); consistency means p >= 1, i.e. rho(1) = 0 and rho'(1) = sigma(1)
Zero-stability (root condition): all roots of rho have modulus <= 1 and those of modulus 1 are simple; the characteristic equation of the recurrence for h -> 0
Dahlquist equivalence theorem: a linear multistep method is convergent iff it is consistent and zero-stable; the global error is then O(h**p) for starting values of order p
Dahlquist first barrier: a zero-stable k-step method has order at most k + 1 if k is odd and k + 2 if k is even; order k + 2 for even k is attained only if all roots of rho lie on the unit circle (weakly stable methods such as Simpson's rule)
Dahlquist second barrier: an A-stable linear multistep method is implicit and has order at most 2; among A-stable second-order methods the trapezoid rule has the smallest error constant -1/12
Region of absolute stability: the set of z = h*lambda for which all roots of rho(xi) - z*sigma(xi) have modulus <= 1 (simple on the circle); its boundary is the root-locus curve z(theta) = rho(e**(i*theta))/sigma(e**(i*theta)), 0 <= theta < 2*pi
Weak stability and parasitic roots: a method with extra roots of rho of modulus 1 other than 1 (leapfrog, Simpson, Milne-Simpson) has parasitic solutions that are not damped and become unstable for hlambda < 0, giving oscillations that grow like (-1)**n*e**(c*n*h)

| Method | Coefficients, order, error constant and stability |
|---|---|
| **Adams-Bashforth (explicit, y_(n+1) = y_n + h*sum_i b_i*f_(n-i))** | |
| AB1 (forward Euler) | b = (1); order 1, C_2 = 1/2; real stability interval (-2,0) |
| AB2 | b = (3/2, -1/2); order 2, C_3 = 5/12; real interval (-1,0) |
| AB3 | b = (23/12, -16/12, 5/12); order 3, C_4 = 3/8; real interval (-6/11,0) = (-0.5455,0) |
| AB4 | b = (55/24, -59/24, 37/24, -9/24); order 4, C_5 = 251/720; real interval (-3/10,0) |
| AB5 | b = (1901, -2774, 2616, -1274, 251)/720; order 5, C_6 = 95/288 |
| **Adams-Moulton (implicit, y_(n+1) = y_n + h*sum_i b_i*f_(n+1-i))** | |
| AM1 (backward Euler) | b = (1); order 1, C_2 = -1/2; A-stable |
| AM2 (trapezoid) | b = (1/2, 1/2); order 2, C_3 = -1/12; A-stable |
| AM3 | b = (5/12, 8/12, -1/12); order 3, C_4 = -1/24; real interval (-6,0) |
| AM4 | b = (9/24, 19/24, -5/24, 1/24); order 4, C_5 = -19/720; real interval (-3,0) |
| AM5 | b = (251, 646, -264, 106, -19)/720; order 5, C_6 = -3/160 |
| **Backward differentiation formulas (sum_(j=0..k) alpha_j*y_(n+k-j) = h*f_(n+k))** | |
| BDF1 | alpha = (1, -1) (backward Euler); order 1, C_2 = -1/2; A-stable |
| BDF2 | alpha = (3/2, -2, 1/2); order 2, C_3 = -1/3; A-stable |
| BDF3 | alpha = (11/6, -3, 3/2, -1/3); order 3, C_4 = -1/4; A(alpha)-stable with alpha = 86.03 degrees |
| BDF4 | alpha = (25/12, -4, 3, -4/3, 1/4); order 4, C_5 = -1/5; A(alpha)-stable with alpha = 73.35 degrees |
| BDF5 | alpha = (137/60, -5, 5, -10/3, 5/4, -1/5); order 5, C_6 = -1/6; A(alpha)-stable with alpha = 51.84 degrees |
| BDF6 | alpha = (147/60, -6, 15/2, -20/3, 15/4, -6/5, 1/6); order 6, C_7 = -1/7; A(alpha)-stable with alpha = 17.84 degrees |
| BDF7 and higher | zero-unstable (a root of rho of modulus 1.0222 for k = 7), hence not convergent; BDF methods exist as convergent methods only for k <= 6 |
| **Two-step and symmetric methods** | |
| leapfrog (midpoint) y_(n+1) = y_(n-1) + 2*h*f_n | order 2; for y' = lambda*y the roots of xi**2 - 2*z*xi - 1 = 0; stable only on the open imaginary segment z = i*y, abs(y) < 1 (weakly stable, parasitic root near -1) |
| Simpson (Milne-Simpson) y_(n+2) - y_n = h*(f_(n+2) + 4*f_(n+1) + f_n)/3 | order 4 (the maximal k + 2 for k = 2), C_5 = -1/90; weakly stable, the parasitic root near -1 makes it unstable for lambda < 0 |
| Milne predictor y_(n+4) = y_n + 4*h*(2*f_(n+3) - f_(n+2) + 2*f_(n+1))/3 | explicit four-step method of order 4 with rho(xi) = xi**4 - 1 (roots +-1, +-i on the unit circle, weakly stable), error constant 14/45 |
| second-difference (Stoermer) y_(n+1) - 2*y_n + y_(n-1) = h**2*f(y_n) | order 2 for y'' = f(y); for y'' = -omega**2*y stable iff h*omega < 2, numerical phase theta with cos(theta) = 1 - (h*omega)**2/2 |
| Numerov y_(n+1) - 2*y_n + y_(n-1) = (h**2/12)*(f_(n+1) + 10*f_n + f_(n-1)) | order 4 for y'' = f(t,y); local error h**6*y**(6)/240 in magnitude |

Behaviour of discretisations of nonlinear ODEs and exact schemes:

Euler discretisation of the logistic ODE: forward Euler for y' = y*(1 - y) with step h is the logistic map u -> (1 + h)*u*(1 - u) after scaling, so the fixed point is stable for h < 2, period-doubles at h = 2, the 2-cycle is stable for 2 < h < sqrt(6) = 2.4495 and chaos appears for h > 2.5699 (spurious dynamics absent in the ODE)
Numerical chaos and spurious solutions: for stiff or nonlinear problems the discretisation can have fixed points, periodic orbits or chaos that are not present in the ODE; these appear above a step-size threshold related to the stability region of the method
Symmetric methods: a one-step method is symmetric if y_1 = Phi_h(y_0) implies y_0 = Phi_(-h)(y_1); symmetric methods have even order, and the trapezoid rule, implicit midpoint and Gauss methods are symmetric (their stability functions satisfy R(z)*R(-z) = 1)
Mickens nonstandard scheme rules: replace the step h by a denominator function phi(h) = h + O(h**2), use nonlocal approximations of nonlinear terms, preserve positivity, equilibria and stability of the ODE, and let the discrete equation have the same particular solutions (exact scheme if possible)
Exact scheme for y' = lambda*y: y_(n+1) = e**(lambda*h)*y_n; equivalent to (y_(n+1) - y_n)/phi = lambda*y_n with phi = (e**(lambda*h) - 1)/lambda
Exact scheme for the logistic ODE y' = y*(1 - y): y_(n+1) = e**h*y_n/(1 + (e**h - 1)*y_n), reproducing y(t) = y_0*e**t/(1 - y_0 + y_0*e**t) at t = n*h for every h
Exact scheme for the harmonic oscillator x'' = -omega**2*x: (x_(n+1) - 2*x_n + x_(n-1))/(4*sin(omega*h/2)**2/omega**2) = -omega**2*x_n, equivalently x_(n+1) = 2*cos(omega*h)*x_n - x_(n-1), exact on the grid for every step size
Exponential Euler (ETD1): for y' = lambda*y + N(y) the scheme y_(n+1) = e**(lambda*h)*y_n + ((e**(lambda*h) - 1)/lambda)*N(y_n) is exact when N is constant; the linear part is propagated exactly, so stiffness in lambda does not limit the step
Exact scheme for linear systems: y' = A*y has the exact discrete evolution y_(n+1) = e**(h*A)*y_n, a linear difference equation with matrix e**(h*A) whose eigenvalues e**(h*lambda_i) lie inside the unit disc iff Re(lambda_i) < 0
Energy and phase errors of Stoermer-Verlet on the oscillator: numerical frequency omega_h = (2/h)*arcsin(h*omega/2) (relative phase error approximately (h*omega)**2/24), and the quadratic form x_n**2 + x_(n+1)**2 - (2 - (h*omega)**2)*x_n*x_(n+1) is conserved exactly
Local versus global error: for a consistent zero-stable multistep method of order p the global error is O(h**p) provided the starting values have error O(h**p); round-off errors accumulate like O(u/h) with u the unit round-off


==================== DISCRETE ANALOGUES OF SPECIAL FUNCTIONS AND RECURRENCE STABILITY ====================

Discrete exponential, trigonometric and hyperbolic functions (forward difference):

Discrete exponential: the solution of Delta y_n = a*y_n, y_0 = 1 is e_a(n) = (1 + a)**n (a != -1); e_a(n)*e_b(n) = e_(a+b+a*b)(n) and 1/e_a(n) = e_(-a/(1+a))(n)
Discrete trigonometric functions: cos_a(n) = ((1 + i*a)**n + (1 - i*a)**n)/2 and sin_a(n) = ((1 + i*a)**n - (1 - i*a)**n)/(2*i) satisfy Delta cos_a = -a*sin_a, Delta sin_a = a*cos_a and cos_a(n)**2 + sin_a(n)**2 = (1 + a**2)**n
Discrete hyperbolic functions: cosh_a(n) = ((1 + a)**n + (1 - a)**n)/2 and sinh_a(n) = ((1 + a)**n - (1 - a)**n)/2 satisfy Delta cosh_a(n) = a*sinh_a(n) and Delta sinh_a(n) = a*cosh_a(n) exactly, and cosh_a(n)**2 - sinh_a(n)**2 = (1 - a**2)**n
Sampled exponentials: the exact sampling of e**(lambda*t) at t_n = n*h gives the geometric sequence (e**(lambda*h))**n, i.e. the solution of the first-order recurrence with multiplier e**(lambda*h), not (1 + lambda*h)**n (the Euler value)
Chebyshev as discrete trigonometric solutions: T_n(cos t) = cos(n*t) and U_(n-1)(cos t) = sin(n*t)/sin t solve x_(n+1) = 2*cos(t)*x_n - x_(n-1), the second-order recurrence with characteristic roots e**(+-i*t)

Three-term recurrences of special functions:

| Function | Recurrence in the order (or degree) n |
|---|---|
| **Bessel family** | |
| J_n(x), Y_n(x) (and Hankel H_n) | f_(n+1) = (2*n/x)*f_n - f_(n-1) |
| modified I_n(x) | I_(n+1) = I_(n-1) - (2*n/x)*I_n |
| modified K_n(x) | K_(n+1) = K_(n-1) + (2*n/x)*K_n |
| spherical Bessel j_n, y_n | f_(n+1) = ((2*n+1)/x)*f_n - f_(n-1) |
| Lommel polynomials R_(m,nu)(x) | R_(m+1,nu) = (2*(nu+m)/x)*R_(m,nu) - R_(m-1,nu), R_(-1,nu) = 0, R_(0,nu) = 1, with J_(nu+m)(x) = R_(m,nu)(x)*J_nu(x) - R_(m-1,nu+1)(x)*J_(nu-1)(x) |
| Bessel normalisations | J_0(x) + 2*sum_(m>=1) J_(2*m)(x) = 1; J_0(x)**2 + 2*sum_(n>=1) J_n(x)**2 = 1; I_0(x) + 2*sum_(m>=1) (-1)**m*I_(2*m)(x) = 1; I_0(x) + 2*sum_(n>=1) I_n(x) = e**x |
| Wronskian (Casoratian) | C_n = J_(n+1)(x)*Y_n(x) - J_n(x)*Y_(n+1)(x) = 2/(pi*x) for all n (DLMF 10.5.2); it is independent of n because the coefficient of f_(n-1) in the recurrence is 1 (Abel factor 1) |
| **Other functions** | |
| Legendre P_n(x), Q_n(x) | (n+1)*f_(n+1) = (2*n+1)*x*f_n - n*f_(n-1) |
| Chebyshev T_n, U_n | f_(n+1) = 2*x*f_n - f_(n-1) |
| Gamma function | Gamma(x+1) = x*Gamma(x); psi(x+1) = psi(x) + 1/x; ln Gamma(x+1) = ln x + ln Gamma(x) |
| incomplete gamma | Gamma(a+1,x) = a*Gamma(a,x) + x**a*e**(-x) and gamma(a+1,x) = a*gamma(a,x) - x**a*e**(-x) |
| Gauss contiguous relation for 2F1 | (c - a)*F(a-1,b;c;z) + (2*a - c + (b - a)*z)*F(a,b;c;z) + a*(z - 1)*F(a+1,b;c;z) = 0 |
| general contiguity (Gauss) | any three of the functions F(a+k,b+l;c+m;z) with integer shifts satisfy a linear relation with coefficients rational in a, b, c, z |

Minimal solutions, Miller's algorithm and the stability of forward and backward recurrence:

Dominant and minimal solutions: for y_(n+1) + a_n*y_n + b_n*y_(n-1) = 0 a solution f is minimal (recessive) if f_n/g_n -> 0 for every solution g independent of f; if it exists it is unique up to a constant and the other solutions are dominant (Gautschi 1967)
Pincherle theorem: a three-term recurrence has a minimal solution iff its associated continued fraction converges, and then the continued fraction equals the ratio of consecutive values of the minimal solution; for Bessel functions J_(nu+1)(x)/J_nu(x) = 1/(2*(nu+1)/x - 1/(2*(nu+2)/x - 1/(2*(nu+3)/x - ...)))
Forward recurrence instability: computing a minimal solution f_n by forward recurrence from accurate f_0, f_1 amplifies the rounding error by the ratio g_n/f_n of dominant to minimal solutions, so the relative error at step n is about u*g_n/f_n (u the unit round-off); for Bessel functions with n > x, Y_n/J_n ~ -n!*(n-1)!*(2/x)**(2*n)/pi
Observed forward-recurrence loss for J_n(1): starting from double-precision J_0(1), J_1(1) the relative error of the forward recurrence is 6e-11 at n = 5, 27 (no correct digit) at n = 10, 6e6 at n = 12 and 2e15 at n = 15
Stable directions (DLMF 3.6, 10.74): for x > 0 the sequences J_n(x), Y_n(x) can be generated by forward or backward recurrence in n while n < x, but for n > x the function J_n(x) must be generated by backward recurrence (Miller) and Y_n(x) by forward recurrence; K_n by forward and I_n by backward recurrence
Miller's backward recurrence (1952): set y_(N+1) = 0, y_N = 1 (any nonzero start), recur downward to y_0 and normalise with an identity such as J_0 + 2*sum J_(2m) = 1; the result converges to the minimal solution as N -> infinity
Exact error formula for the backward recurrence: if f is minimal and g independent, the downward solution with y_(N+1) = 0 is y_n = (f_n*g_(N+1) - g_n*f_(N+1))/(f_N*g_(N+1) - g_N*f_(N+1)), so after normalisation it differs from f_n by the relative factor (f_(N+1)/g_(N+1))*(g_n/f_n - g_0/f_0)
Starting-index rule (checked numerically): to compute J_0(x),...,J_m(x) with m = floor(x) + 5 to a relative accuracy 1e-15 Miller's algorithm needs an even start N of at least 14, 24, 34, 50, 90, 150 for x = 1, 5, 10, 20, 50, 100 respectively (N - m = 8, 14, 19, 25, 35, 45)
Starting-index estimate: the truncation factor of Miller's algorithm for Bessel J is f_(N+1)/g_(N+1) = J_(N+1)(x)/Y_(N+1)(x) ~ -pi*(x/2)**(2*N+2)/(N!*(N+1)!) as N -> infinity, which decays superexponentially once N exceeds x
Olver's algorithm (1967), idea: treat the recurrence truncated at an index N as a tridiagonal linear system and solve it by Gaussian elimination in which forward elimination and the choice of N proceed together and the truncation is increased adaptively until an a posteriori test is satisfied; it computes the recessive solution of a homogeneous equation or any solution of an inhomogeneous equation for which the stated conditions hold, needs no starting-index guess, and returns an error indicator for the result
Backward stability of the minimal-solution computation: the normalised backward recurrence is stable because errors at step k are multiplied by the ratio of the minimal to dominant solution between k and n, which is less than one
Legendre functions: for x > 1 the solution P_n(x) is dominant and Q_n(x) minimal, so P_n by forward recurrence and Q_n by backward (Miller) recurrence normalised through a known value such as Q_0(x) = (1/2)*ln((x+1)/(x-1)); on -1 < x < 1 both solutions are of the same order n**(-1/2) and the forward recurrence is stable in both
Incomplete gamma recurrences: the upward recurrence for Gamma(a,x) has only positive terms and is stable; the lower incomplete gamma gamma(a,x) obeys the downward-stable form gamma(a,x) = (gamma(a+1,x) + x**a*e**(-x))/a
Gamma function evaluation: shift an argument below a threshold up by the recurrence Gamma(x) = Gamma(x+N)/(x*(x+1)*...*(x+N-1)) (product accumulated in one pass, no cancellation) before applying Stirling's series; the digamma shift psi(x) = psi(x+N) - sum_(k<N) 1/(x+k)


==================== MATRIX POWERS, NONLINEAR AND FULL-HISTORY RECURRENCES, CONTINUED FRACTIONS ====================

Closed forms of matrix powers (solutions of X_(n+1) = A*X_n):

| Matrix A | Closed form of A**n (n >= 0) |
|---|---|
| **Triangular and Jordan-type** | |
| [[1,1],[0,1]] | [[1,n],[0,1]] |
| [[a,1],[0,a]] | [[a**n, n*a**(n-1)],[0, a**n]] (n >= 1) |
| [[a,b],[0,d]], a != d | [[a**n, b*(a**n - d**n)/(a - d)],[0, d**n]] |
| 3 x 3 Jordan block J_3(a) | [[a**n, n*a**(n-1), binomial(n,2)*a**(n-2)],[0, a**n, n*a**(n-1)],[0,0,a**n]] |
| shift matrix S (ones on the superdiagonal) of size k | S**n has ones on the n-th superdiagonal and S**n = 0 for n >= k |
| lower Pascal matrix P_(ij) = binomial(i,j) | P**n has entries n**(i-j)*binomial(i,j) (n any integer, so the inverse has entries (-1)**(i-j)*binomial(i,j)) |
| **Rotations, reflections and low-rank** | |
| rotation [[cos t, -sin t],[sin t, cos t]] | the rotation by n*t (periodic with period q iff t = 2*pi*p/q) |
| reflection [[cos t, sin t],[sin t, -cos t]] | the identity for even n and the reflection itself for odd n |
| all-ones matrix E = 1*1**T of size k | E**n = k**(n-1)*E (n >= 1) |
| a*I + b*E of size k | a**n*I + ((a + k*b)**n - a**n)/k*E (a != 0, k != 0) |
| rank-one update I + u*v**T with v**T*u = s != 0 | I + ((1 + s)**n - 1)/s*u*v**T |
| idempotent P (P**2 = P) | P**n = P for n >= 1 |
| involution R (R**2 = I) | R**n = I (n even), R (n odd) |
| **Fibonacci-type and Markov** | |
| [[2,1],[1,1]] | [[F_(2n+1), F_(2n)],[F_(2n), F_(2n-1)]] |
| [[0,1],[1,1]] | [[F_(n-1), F_n],[F_n, F_(n+1)]] |
| [[1,1],[1,0]]**n determinant | det = (-1)**n (Cassini identity) |
| two-state Markov [[1-a, a],[b, 1-b]] | (1/(a+b))*[[b, a],[b, a]] + ((1 - a - b)**n/(a+b))*[[a, -a],[-b, b]] for a + b != 0; stationary distribution (b, a)/(a+b) |
| symmetric two-state [[1-p, p],[p, 1-p]] | (1/2)*[[1 + (1-2p)**n, 1 - (1-2p)**n],[1 - (1-2p)**n, 1 + (1-2p)**n]] |
| Kronecker product | (A tensor B)**n = A**n tensor B**n; spectrum of A tensor B is the set of products lambda_i*mu_j |
| circulant with first row (c_0,...,c_(k-1)) | C**n is the circulant with symbol (c_0 + c_1*w + ...)**n modulo w**k = 1, diagonalised by the DFT: eigenvalues sum_j c_j*e**(2*pi*i*j*m/k) |
| Hadamard matrix H of order N (H*H**T = N*I, symmetric Sylvester) | H**2 = N*I so H**(2n) = N**n*I |

Nonlinear recurrences with closed forms, integrality and constants:

| Recurrence | Facts |
|---|---|
| **Double-exponential growth** | |
| Sylvester s_(n+1) = s_n**2 - s_n + 1, s_0 = 2 | 2, 3, 7, 43, 1807, 3263443; s_n - 1 = prod_(k<n) s_k, sum_(k>=0) 1/s_k = 1 and s_n = round(c**(2**(n+1)) + 1/2) with c = 1.2640847353 |
| Fermat numbers F_(n+1) = F_n**2 - 2*F_n + 2, F_0 = 3 | F_n = 2**(2**n) + 1; prod_(k<n) F_k = F_n - 2, so the F_n are pairwise coprime |
| **Somos sequences (Laurent phenomenon)** | |
| Somos-4: s_(n+4)*s_n = s_(n+3)*s_(n+1) + s_(n+2)**2, all initial values 1 | 1, 1, 1, 1, 2, 3, 7, 23, 59, 314, 1529, 8209: every term is an integer (Laurent phenomenon of Fomin and Zelevinsky) |
| Somos-5: s_(n+5)*s_n = s_(n+4)*s_(n+1) + s_(n+3)*s_(n+2), initial values 1 | 1, 1, 1, 1, 1, 2, 3, 5, 11, 37, 83, 274: integer terms |
| Somos-6 and Somos-7 with initial values 1 | all terms are integers; Somos-8 is the first Somos sequence that fails (s_17, counting from s_0, is not an integer) |
| **Self-referential recurrences** | |
| Hofstadter Q: Q(n) = Q(n - Q(n-1)) + Q(n - Q(n-2)), Q(1) = Q(2) = 1 | 1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9 (chaotic behaviour; whether Q(n) is defined for all n is open) |
| Golomb's sequence a(n) = 1 + a(n - a(a(n-1))), a(1) = 1 | 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6; a(n) is the nondecreasing sequence in which n occurs a(n) times |
| Conway's sequence a(n) = a(a(n-1)) + a(n - a(n-1)), a(1) = a(2) = 1 | a(n)/n -> 1/2 and a(2**k) = 2**(k-1) |
| Recaman: a(n) = a(n-1) - n if positive and new, else a(n-1) + n | 0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24 |
| Look-and-say length L_n | 1, 2, 2, 4, 6, 6, 8, 10, 14, 20; L_(n+1)/L_n -> Conway's constant 1.3035772690 (the unique positive root of a polynomial of degree 71) |
| **Full-history (convolution) recurrences** | |
| Catalan C_(n+1) = sum_(k=0..n) C_k*C_(n-k), C_0 = 1 | 1, 1, 2, 5, 14, 42, 132; C_n = binomial(2n,n)/(n+1) |
| Bell B_(n+1) = sum_(k=0..n) binomial(n,k)*B_k, B_0 = 1 | 1, 1, 2, 5, 15, 52, 203, 877, 4140 (not P-recursive) |
| Bernoulli sum_(k=0..m) binomial(m+1,k)*B_k = 0, m >= 1, B_0 = 1 | B_1 = -1/2, B_2 = 1/6, B_4 = -1/30, B_6 = 1/42, odd B_k = 0 for k >= 3 |
| Euler zigzag 2*E_(n+1) = sum_(k=0..n) binomial(n,k)*E_k*E_(n-k) for n >= 1, E_0 = E_1 = 1 | E_n = 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936 (secant-tangent numbers) |
| partition numbers (Euler pentagonal recurrence) | p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k*(3*k-1)/2) + p(n - k*(3*k+1)/2)), p(0) = 1: 1, 1, 2, 3, 5, 7, 11, 15, 22, 30 |

Continued fractions, Pell equations and algorithmic recurrences:

| Item | Statement |
|---|---|
| **Convergent recurrences** | |
| convergents of [a_0; a_1, a_2, ...] | p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2) with p_(-1) = 1, p_0 = a_0, q_(-1) = 0, q_0 = 1 |
| determinant identity | p_n*q_(n-1) - p_(n-1)*q_n = (-1)**(n-1); hence consecutive convergents are in lowest terms and p_n/q_n - p_(n-1)/q_(n-1) = (-1)**(n-1)/(q_n*q_(n-1)) |
| golden ratio [1;1,1,...] | p_n/q_n = F_(n+2)/F_(n+1) |
| sqrt(2) = [1;2,2,2,...] | convergents 1, 3/2, 7/5, 17/12, 41/29, 99/70 (Pell numbers p_n = 2*p_(n-1) + p_(n-2)) |
| e = [2;1,2,1,1,4,1,1,6,...] | convergents 2, 3, 8/3, 11/4, 19/7, 87/32, 106/39, 193/71 |
| pi = [3;7,15,1,292,1,1,1,2,...] | convergents 3, 22/7, 333/106, 355/113, 103993/33102 |
| Pell equation x**2 - d*y**2 = 1 | solutions (x_n + y_n*sqrt(d)) = (x_1 + y_1*sqrt(d))**n, so x_(n+1) = x_1*x_n + d*y_1*y_n and y_(n+1) = x_1*y_n + y_1*x_n; fundamental solutions (3,2) for d = 2, (2,1) for d = 3, (9,4) for d = 5, (5,2) for d = 6, (8,3) for d = 7 |
| **Algorithmic recurrences with closed forms** | |
| Tower of Hanoi T_n = 2*T_(n-1) + 1, T_0 = 0 | T_n = 2**n - 1 |
| Josephus J(2n) = 2*J(n) - 1, J(2n+1) = 2*J(n) + 1, J(1) = 1 | J(2**m + l) = 2*l + 1 for 0 <= l < 2**m (rotate the binary expansion of n left by one) |
| mergesort worst case M(n) = M(ceil(n/2)) + M(floor(n/2)) + n - 1 | M(n) = n*ceil(lg n) - 2**ceil(lg n) + 1 |
| Wallis recurrence I_n = integral(0..pi/2) sin(t)**n dt | I_n = ((n-1)/n)*I_(n-2), I_0 = pi/2, I_1 = 1; I_(2m) = (pi/2)*(2m-1)!!/(2m)!! |
| Euclid algorithm length | the number of division steps for (F_(n+1), F_n) is n - 1 (worst case, Lame) |
| Gambler's ruin (win probability p, q = 1 - p, absorbing at 0 and N) | ruin probability r_i = ((q/p)**i - (q/p)**N)/(1 - (q/p)**N) for p != q and 1 - i/N for p = q, the solution of r_i = p*r_(i+1) + q*r_(i-1), r_0 = 1, r_N = 0 |
| gambler's ruin duration | D_i = i/(q - p) - (N/(q - p))*(1 - (q/p)**i)/(1 - (q/p)**N) for p != q, and D_i = i*(N - i) for p = q (from D_i = 1 + p*D_(i+1) + q*D_(i-1)) |
| M/M/1 queue balance | stationary probabilities pi_(n+1) = rho*pi_n, so pi_n = (1 - rho)*rho**n for rho = lambda/mu < 1 |
| birth-death chain detailed balance | pi_(n+1) = pi_n*lambda_n/mu_(n+1) so pi_n = pi_0*prod_(k<n) lambda_k/mu_(k+1) |


==================== DISCRETE MODELS: POPULATION, ECONOMICS, SIGNALS AND ITERATION ERROR ====================

Population and ecological maps:

| Model | Equilibrium, multiplier and stability facts |
|---|---|
| **Single-species maps** | |
| Hassell x' = lambda*x/(1 + a*x)**b | positive fixed point x* = (lambda**(1/b) - 1)/a, multiplier 1 - b*(1 - lambda**(-1/b)); stable iff b*(1 - lambda**(-1/b)) < 2, flip at equality; b = 1 is the Beverton-Holt map (never oscillating) |
| Maynard Smith-Slatkin x' = lambda*x/(1 + (a*x)**b) | fixed point x* = (lambda - 1)**(1/b)/a, multiplier 1 - b*(lambda - 1)/lambda; stable iff b*(lambda - 1)/lambda < 2 |
| Ricker x' = x*e**(r*(1 - x/K)) | fixed point K with multiplier 1 - r (stable for 0 < r < 2); overcompensatory and chaotic for large r |
| logistic map with harvesting x' = r*x*(1 - x) - h | fixed points x = ((r - 1) +- sqrt((r - 1)**2 - 4*r*h))/(2*r), real iff h <= (r - 1)**2/(4*r) (fold at equality) |
| Leslie matrix (age-structured) | long-run growth factor is the Perron root of L, solution of the Euler-Lotka equation sum_k f_k*l_k*lambda**(-k) = 1 (l_k survival to age k) |
| **Host-parasitoid and two-species maps** | |
| Nicholson-Bailey N' = lambda*N*e**(-a*P), P' = c*N*(1 - e**(-a*P)) | equilibrium P* = ln(lambda)/a, N* = lambda*ln(lambda)/(a*c*(lambda - 1)); Jacobian trace 1 + ln(lambda)/(lambda - 1) and determinant lambda*ln(lambda)/(lambda - 1) > 1, eigenvalues complex with modulus sqrt(lambda*ln(lambda)/(lambda - 1)) > 1: the equilibrium is unstable for every lambda > 1 |
| Euler-discretised Lotka-Volterra | the interior equilibrium has multipliers 1 +- i*h*sqrt(a*c) of modulus sqrt(1 + h**2*a*c) > 1, so the neutral centre of the ODE becomes an unstable spiral for every step h > 0 |
| delayed logistic (Pielou) x_(n+1) = r*x_n*(1 - x_(n-1)) | stable for 1 < r < 2, Neimark-Sacker at r = 2 (see the maps part) |

Economic and financial models:

| Model | Exact statement |
|---|---|
| Samuelson multiplier-accelerator Y_(t+2) - alpha*(1 + beta)*Y_(t+1) + alpha*beta*Y_t = G | equilibrium Y* = G/(1 - alpha); stable iff alpha < 1 and alpha*beta < 1; oscillatory (complex roots) iff alpha < 4*beta/(1 + beta)**2; amplitude growth sqrt(alpha*beta) |
| Solow growth (discrete) k_(t+1) = (s*k_t**alpha + (1 - delta)*k_t)/(1 + n) | steady state k* = (s/(n + delta))**(1/(1 - alpha)), multiplier (alpha*(n + delta) + 1 - delta)/(1 + n) in (0,1): globally stable for k_0 > 0 |
| annuity present value | PV = P*(1 - (1 + r)**(-n))/r for n payments P, perpetuity P/r; future value P*((1 + r)**n - 1)/r; sinking-fund payment F*r/((1 + r)**n - 1) |
| AR(1) process x_t = phi*x_(t-1) + e_t | stationary iff abs(phi) < 1, autocorrelation rho_k = phi**k, variance sigma**2/(1 - phi**2) |
| AR(2) process x_t = phi_1*x_(t-1) + phi_2*x_(t-2) + e_t | stationary iff phi_2 + phi_1 < 1, phi_2 - phi_1 < 1, abs(phi_2) < 1 (the Jury triangle); Yule-Walker recursion rho_k = phi_1*rho_(k-1) + phi_2*rho_(k-2), rho_1 = phi_1/(1 - phi_2) |
| GARCH(1,1) sigma_t**2 = omega + alpha*e_(t-1)**2 + beta*sigma_(t-1)**2 | covariance stationary iff alpha + beta < 1, unconditional variance omega/(1 - alpha - beta) (a first-order linear recurrence for the expected variance) |
| exponential smoothing s_t = a*x_t + (1 - a)*s_(t-1) | stable for 0 < a < 2, equals a*sum_(k>=0) (1 - a)**k*x_(t-k); effective memory length about (2 - a)/a |
| digital resonator y_n = 2*r*cos(theta)*y_(n-1) - r**2*y_(n-2) + x_n | poles r*e**(+-i*theta), stable iff r < 1; impulse response r**n*sin((n+1)*theta)/sin(theta) |
| cobweb with adaptive expectations | p_(t+1)^e = p_t^e + w*(p_t - p_t^e) turns the cobweb into a second-order linear difference system whose stability is governed by the Jury conditions on the characteristic polynomial |

Error recurrences of iterative methods (difference equations on log-errors):

| Method | Error recurrence and order |
|---|---|
| Newton's method (simple root) | e_(n+1) approx (f''/(2*f'))*e_n**2; order 2 |
| Newton's method (root of multiplicity m) | e_(n+1) approx ((m-1)/m)*e_n; linear convergence ratio (m-1)/m; the modified step x - m*f/f' restores order 2 |
| secant method | e_(n+1) approx (f''/(2*f'))*e_n*e_(n-1); the log-errors satisfy the Fibonacci recurrence so the order is the golden ratio 1.6180 |
| Muller's method and inverse quadratic interpolation | e_(n+1) approx C*e_n*e_(n-1)*e_(n-2); the exponents satisfy the tribonacci recurrence, order 1.8393 (the tribonacci constant) |
| Halley's method | e_(n+1) approx C*e_n**3; order 3 |
| Householder method of order d + 1 | e_(n+1) approx C*e_n**(d+1) |
| Steffensen's method | order 2 without derivatives (two function evaluations per step) |
| regula falsi and Illinois | regula falsi has linear order 1 with one endpoint stagnating; the Illinois modification has order 3**(1/3) = 1.4422 |
| bisection | e_(n+1) = e_n/2 (linear, order 1, rate 1/2) |
| efficiency index | order**(1/cost): Newton 2**(1/2) = 1.4142, secant 1.6180, Halley 3**(1/3) = 1.4422 (with f, f', f'' evaluations counted) |
| Aitken delta-squared acceleration | for e_(n+1) = rho*e_n + O(e_n**2) the accelerated sequence x_n - (x_(n+1) - x_n)**2/(x_(n+2) - 2*x_(n+1) + x_n) has error o(e_n) (quadratic for fixed-point iteration when applied as Steffensen) |


==================== MORE MAPS, JULIA SETS, DIMENSIONS AND TRANSITION SCALINGS ====================

Further named maps and exact facts:

| Map | Exact statement |
|---|---|
| **One-dimensional families** | |
| skew tent map T_a(x) = x/a for x < a, (1 - x)/(1 - a) for x >= a | Lebesgue measure is invariant for every a in (0,1); Lyapunov exponent and entropy equal -a*ln(a) - (1 - a)*ln(1 - a) (maximal ln 2 at a = 1/2) |
| cubic map x' = r*x - x**3 | fixed points 0 and +-sqrt(r - 1), pitchfork at r = 1, flip of the nonzero fixed points at r = 2 (multiplier 3 - 2*r equals -1) |
| **Two-dimensional maps** | |
| Kaplan-Yorke map (x,y) -> (2*x mod 1, lambda*y + cos(4*pi*x)) | Lyapunov exponents ln 2 and ln(lambda); for 0 < lambda < 1/2 the Kaplan-Yorke dimension is 1 + ln 2/ln(1/lambda) |
| Gingerbreadman map x' = 1 - y + abs(x), y' = x | area preserving, piecewise linear; the fixed point (1,1) has linearisation [[1,-1],[1,0]] (trace 1, determinant 1, rotation by pi/3, A**6 = I), so every point whose six-step orbit stays in x > 0 (for example (1.5,1)) lies on an exact orbit of period six |
| Arnold cat map | area preserving Anosov automorphism of the torus with entropy ln((3 + sqrt(5))/2) (see the invariants chapter) |
| Baker's map (x,y) -> (2*x mod 1, (y + floor(2*x))/2) | area preserving, Lyapunov exponents +-ln 2, Bernoulli |
| Tinkerbell map x' = x**2 - y**2 + a*x + b*y, y' = 2*x*y + c*x + d*y | typical chaotic parameters a = 0.9, b = -0.6013, c = 2, d = 0.5 |
| Lozi and Henon maps | see the planar maps table; both have constant Jacobian determinant -b |
| **Dimensions of attractors** | |
| Lyapunov (Kaplan-Yorke) dimension | D_KY = j + (lambda_1 + ... + lambda_j)/abs(lambda_(j+1)) with j the largest index for which the partial sum is nonnegative; for the Henon map (0.419, -1.623) it gives 1.258 |
| Young's formula | for an ergodic measure with entropy h of a C**2 surface diffeomorphism with exponents lambda_1 > 0 > lambda_2 the dimension is h*(1/lambda_1 - 1/abs(lambda_2)); for an SRB measure (h = lambda_1) this equals the Kaplan-Yorke value 1 + lambda_1/abs(lambda_2) |
| Julia set dimension (Ruelle) | dim_H J(z**2 + c) = 1 + abs(c)**2/(4*ln 2) + O(abs(c)**3) as c -> 0 |

Transitions: intermittency, crises and universal scalings:

Type-I intermittency (Pomeau-Manneville): near a tangent bifurcation x' = x + epsilon + x**2 the mean laminar phase length scales like pi/sqrt(epsilon), i.e. epsilon**(-1/2), where epsilon is the distance from the bifurcation value; the logistic map just below r = 1 + sqrt(8) is the standard example
Type-II and type-III intermittency: the mean laminar length scales like epsilon**(-1) (type II: Neimark-Sacker, type III: subcritical flip with cubic nonlinearity)
Boundary crisis scaling: for the logistic map with r = 4 + delta the escape probability per iterate is about (2/pi)*sqrt(delta/4), so the mean transient length scales like delta**(-1/2) (critical exponent 1/2 for a quadratic critical point)
Interior crisis: a chaotic attractor suddenly widens when the attractor collides with an unstable periodic orbit; the logistic map has such crises at the ends of its periodic windows (period-three window at r = 3.8568)
Universal sequence (MSS): in the family of unimodal maps the order of appearance of the superstable cycles (kneading words) is the same for all families; the number of real parameters with exact period n of the critical point is 1, 1, 1, 2, 3, 5, 9 for n = 1..7
Period-adding and Farey ordering in the circle map: the Arnold tongues of rotation number p/q are ordered like the Farey fractions (the mediant of p/q and p'/q' lies between them) with widths of order K**q

Julia and Mandelbrot special parameters:

| Parameter c | Julia set and critical orbit |
|---|---|
| c = 0 | Julia set is the unit circle, dimension 1; the critical point 0 is a superattracting fixed point |
| c = -1 (basilica) | 0 -> -1 -> 0 superattracting cycle of period two; the Julia set is the basilica (locally connected) |
| c = -2 | Julia set is the interval [-2,2]; the critical orbit is 0, -2, 2, 2, ... (preperiod 2, a Misiurewicz point) |
| c = i | dendrite: the critical orbit i, -1+i, -i, -1+i, ... is eventually periodic with preperiod 2 and period 2 (Misiurewicz point) |
| c = -0.122561 + 0.744862i (Douady rabbit) | complex root of c**3 + 2*c**2 + c + 1 = 0: the critical point lies on a superattracting 3-cycle |
| c = -1.754878 (airplane) | the real root of c**3 + 2*c**2 + c + 1 = 0: superattracting 3-cycle on the real axis |
| c = -0.390541 - 0.586788i | the fixed point has multiplier e**(2*pi*i*g) with g = (sqrt(5) - 1)/2 (golden mean), Siegel disc; c = mu/2 - mu**2/4 with mu = e**(2*pi*i*g) |
| c = -3/4 | cusp of the period-2 bulb: fixed point of multiplier -1 at z = -1/2 |
| c = 1/4 | cusp of the cardioid: fixed point of multiplier 1 at z = 1/2 |
| c = 1/4 + epsilon real positive | no real fixed point, orbits of real z escape slowly (bottleneck of length pi/sqrt(epsilon), type-I intermittency) |


==================== ADDITIONAL BOUNDARY VALUE, GREEN FUNCTION AND ORTHOGONAL POLYNOMIAL FACTS ====================

Explicit inverses, boundary-condition spectra and Green functions:

| Item | Exact statement |
|---|---|
| **Inverses and conditioning** | |
| inverse of the tridiagonal Toeplitz matrix T = tridiag(-1,2*c,-1) of order n | (T**(-1))_(ij) = U_(i-1)(c)*U_(n-j)(c)/U_n(c) for i <= j (symmetric, with U the Chebyshev polynomials of the second kind); for c = 1 it equals i*(n+1-j)/(n+1) |
| Dirichlet Green function in Chebyshev form | for the interior points 1..N-1 the Green function of -u_(j+1) + 2*c*u_j - u_(j-1) is G(j,k) = U_(j-1)(c)*U_(N-1-k)(c)/U_(N-1)(c) for j <= k |
| condition number of the Dirichlet second-difference matrix of order N-1 | lambda_max/lambda_min = cot(pi/(2*N))**2 which is about 4*N**2/pi**2 |
| first-order periodic Green function | for x_(n+1) - a*x_n = f_n with x_(n+N) = x_n the solution is x_n = sum_(m=0..N-1) G(n,m)*f_m with G(n,m) = a**((n - m - 1) mod N)/(1 - a**N) (a**N != 1) |
| **Spectra of the second-difference matrix (tridiag(-1,2,-1) modified at the ends, size N)** | |
| Dirichlet-Dirichlet (u_0 = u_(N+1) = 0) | lambda_m = 2 - 2*cos(m*pi/(N+1)), m = 1..N, eigenvectors sin(j*m*pi/(N+1)) (DST-I) |
| Neumann-Neumann half-sample (u_0 = u_1, u_(N+1) = u_N) | lambda_m = 2 - 2*cos((m-1)*pi/N), m = 1..N, eigenvectors cos((m-1)*(j - 1/2)*pi/N) (DCT-II); lambda = 0 with constant eigenvector |
| Dirichlet at left (u_0 = 0), Neumann at right (u_(N+1) = u_N) | lambda_m = 2 - 2*cos((2*m-1)*pi/(2*N+1)), m = 1..N, eigenvectors sin((2*m-1)*j*pi/(2*N+1)) |
| periodic (u_(N+1) = u_1, u_0 = u_N) | lambda_m = 2 - 2*cos(2*pi*m/N), m = 0..N-1, eigenvectors e**(2*pi*i*j*m/N) |
| antiperiodic (u_(N+1) = -u_1, u_0 = -u_N) | lambda_m = 2 - 2*cos((2*m-1)*pi/N), m = 1..N, eigenvectors e**(i*(2*m-1)*pi*j/N) |
| infinite line Z | the operator -Delta2 has purely continuous spectrum [0,4] with generalised eigenfunctions e**(i*theta*j), eigenvalue 2 - 2*cos(theta); the Green function of -Delta2 (zero mass) is -abs(j)/2 up to an additive constant (recurrent lattice) |
| second-order operators with constant coefficients | the equation a*x_(j+1) + b*x_j + a*x_(j-1) = lambda*x_j has the dispersion relation lambda = b + 2*a*cos(theta) with Bloch waves e**(i*theta*j) |

Orthogonal polynomial extras and special Jacobi matrices:

| Item | Recurrence coefficients and consequences |
|---|---|
| **More three-term families (monic coefficients)** | |
| Gegenbauer (ultraspherical) C_n**(lambda) on [-1,1] with weight (1-x**2)**(lambda - 1/2) | a_n = 0, b_n**2 = n*(n + 2*lambda - 1)/(4*(n + lambda)*(n + lambda - 1)); recurrence (n+1)*C_(n+1) = 2*(n+lambda)*x*C_n - (n+2*lambda-1)*C_(n-1) |
| Chebyshev third kind V_n(x) = cos((n+1/2)*t)/cos(t/2), weight sqrt((1+x)/(1-x)) | f_(n+1) = 2*x*f_n - f_(n-1) with V_0 = 1, V_1 = 2*x - 1; monic a_0 = 1/2, a_n = 0 (n >= 1), b_n**2 = 1/4 |
| Chebyshev fourth kind W_n(x) = sin((n+1/2)*t)/sin(t/2), weight sqrt((1-x)/(1+x)) | same recurrence with W_1 = 2*x + 1; monic a_0 = -1/2, a_n = 0 (n >= 1), b_n**2 = 1/4 |
| Bessel polynomials y_n(x) | y_(n+1) = (2*n+1)*x*y_n + y_(n-1), y_0 = 1, y_1 = 1 + x (orthogonal on the unit circle, not on the real line) |
| discrete Chebyshev (Gram) polynomials on the N points 0..N-1 | a_n = (N-1)/2, b_n**2 = n**2*(N**2 - n**2)/(4*(4*n**2 - 1)) |
| **Special tridiagonal matrices with closed-form spectra** | |
| Sylvester-Kac matrix of order N+1 (superdiagonal entries N, N-1, ..., 1 and subdiagonal 1, 2, ..., N, zero diagonal) | eigenvalues -N, -N+2, ..., N-2, N (simple); the eigenvectors are the Krawtchouk polynomials at p = 1/2 |
| tridiag(1,0,1) of order n (path graph adjacency) | eigenvalues 2*cos(k*pi/(n+1)), k = 1..n |
| tridiag(-1,2,-1) of order n | eigenvalues 2 - 2*cos(k*pi/(n+1)) = 4*sin(k*pi/(2*(n+1)))**2 |
| Gauss-Legendre quadrature from the Jacobi matrix | n = 3: nodes 0, +-sqrt(3/5), weights 8/9, 5/9, 5/9 (eigenvalues of the matrix with b_1**2 = 1/3, b_2**2 = 4/15, total mass 2) |
| zeros of Hermite polynomials from the Jacobi matrix | He_3 has zeros 0, +-sqrt(3) (eigenvalues of the matrix with b_1**2 = 1, b_2**2 = 2) |
| associated polynomials | shifting the recurrence index n -> n + k gives polynomials with the coefficients (a_(n+k), b_(n+k)); their Weyl function is the tail of the Jacobi continued fraction |
| Christoffel and Geronimus transformations | multiplying the weight by (x - a) (Christoffel) or dividing by (x - a) (Geronimus) corresponds to an LU (respectively UL) step on the Jacobi matrix J - a*I followed by multiplication in reverse order |


==================== TABLES: FINITE-FIELD SEQUENCES, GENERATORS AND PERIODS ====================

| Item | Table or exact value |
|---|---|
| **Counting over GF(2) (degree L = 1..16)** | |
| irreducible polynomials | 2, 1, 2, 3, 6, 9, 18, 30, 56, 99, 186, 335, 630, 1161, 2182, 4080 (OEIS A001037) |
| primitive polynomials phi(2**L - 1)/L | 1, 1, 2, 2, 6, 6, 18, 16, 48, 60, 176, 144, 630, 756, 1800, 2048 |
| exponents with 2**L - 1 prime (every irreducible polynomial is primitive) | L = 2, 3, 5, 7, 13, 17, 19, 31 (Mersenne exponents up to 31) |
| **Primitive polynomials over GF(2) (one per degree, exponents of the nonleading terms)** | |
| degrees 2 to 8 | x**2 + x + 1; x**3 + x + 1; x**4 + x + 1; x**5 + x**2 + 1; x**6 + x + 1; x**7 + x + 1; x**8 + x**4 + x**3 + x**2 + 1 |
| degrees 9 to 12 | x**9 + x**4 + 1; x**10 + x**3 + 1; x**11 + x**2 + 1; x**12 + x**6 + x**4 + x + 1 |
| degrees 13 to 16 | x**13 + x**4 + x**3 + x + 1; x**14 + x**10 + x**6 + x + 1; x**15 + x + 1; x**16 + x**5 + x**3 + x**2 + 1 |
| degrees 16 and 32 (common maximal-length tap sets) | x**16 + x**15 + x**13 + x**4 + 1 and x**32 + x**22 + x**2 + x + 1 are primitive, giving periods 65535 and 4294967295 |
| primitive trinomials x**L + x**k + 1 (smallest k) | (L,k) = (2,1), (3,1), (4,1), (5,2), (6,1), (7,1), (9,4), (10,3), (11,2), (15,1), (17,3), (18,7), (20,3), (21,2), (22,1), (23,5), (25,3), (28,3), (29,2), (31,3) |
| no primitive trinomial | degrees 8, 12, 13, 14, 16, 19, 24, 26, 27 have no primitive trinomial over GF(2) (pentanomials are used) |
| **Field GF(256) as used in AES** | |
| AES reduction polynomial | x**8 + x**4 + x**3 + x + 1 is irreducible but not primitive: x has multiplicative order 51; the element 0x03 = x + 1 is a generator of order 255 |
| **Pisano periods and ranks of apparition** | |
| pi(m) for m = 13..30 | 28, 48, 40, 24, 36, 24, 18, 60, 16, 30, 48, 24, 100, 84, 72, 48, 14, 120 |
| alpha(m), the least n >= 1 with m dividing F_n, for m = 1..20 | 1, 3, 4, 6, 5, 12, 8, 6, 12, 15, 10, 12, 7, 24, 20, 12, 9, 12, 18, 30 |
| Fibonacci modulo 2 and 3 | modulo 2 the pattern 0, 1, 1 repeats (period 3); modulo 3 the pattern 0, 1, 1, 2, 0, 2, 2, 1 repeats (period 8) |
| **Linear congruential generators** | |
| Park-Miller MINSTD x' = 16807*x mod (2**31 - 1) | 16807 = 7**5 is a primitive root of the prime 2**31 - 1, so the period is 2**31 - 2 for every nonzero seed; the revised multiplier 48271 is also a primitive root |
| Knuth MMIX x' = 6364136223846793005*x + 1442695040888963407 mod 2**64 | satisfies the Hull-Dobell conditions (c odd, a - 1 divisible by 4), full period 2**64 |
| RANDU x' = 65539*x mod 2**31 | the multiplier satisfies a**2 = 6*a - 9 (mod 2**31), so x_(n+2) = 6*x_(n+1) - 9*x_n (mod 2**31): successive triples lie on 15 planes; the period for odd seeds is 2**29 |
| **Xorshift registers** | |
| Marsaglia xorshift32 (x ^= x << 13; x ^= x >> 17; x ^= x << 5) | the 32 by 32 matrix over GF(2) has multiplicative order 2**32 - 1, so every nonzero state lies on a single cycle of length 4294967295 |


==================== MORE EXACT SOLUTIONS: P-RECURSIVE SEQUENCES, LINEAR RECURRENCES AND WORKED EXAMPLES ====================

P-recursive sequences with sum formulas:

| Sequence | Recurrence and first terms |
|---|---|
| **Apery-like families with u_0 = 1 and u_1 = B** | |
| (A,B,lambda) = (7,2,-8) Franel numbers sum_k binomial(n,k)**3 | 1, 2, 10, 56, 346, 2252, 15184, 104960 |
| (A,B,lambda) = (9,3,27) | 1, 3, 9, 21, 9, -297, -2421, -12933 (integer valued, changes sign) |
| (A,B,lambda) = (10,3,9), u_n = sum_k binomial(n,k)**2*binomial(2*k,k) | 1, 3, 15, 93, 639, 4653, 35169, 272835 |
| (A,B,lambda) = (11,3,-1), u_n = sum_k binomial(n,k)**2*binomial(n+k,k) (Apery zeta(2) numbers) | 1, 3, 19, 147, 1251, 11253, 104959, 1004307 |
| (A,B,lambda) = (12,4,32) | 1, 4, 20, 112, 676, 4304, 28496, 194240 |
| (A,B,lambda) = (17,6,72) | 1, 6, 42, 312, 2394, 18756, 149136, 1199232 |
| Zagier's list | these six are the integer-valued sporadic solutions of this form of recurrence found by Zagier (together with the Apery numbers of the zeta(3) recurrence of order two with cubic coefficients) |
| **Other classical P-recursive sequences** | |
| Domb numbers d_n | (n+1)**3*d_(n+1) = 2*(2*n+1)*(5*n**2 + 5*n + 2)*d_n - 64*n**3*d_(n-1): 1, 4, 28, 256, 2716, 31504 |
| central trinomial coefficients T_n (coefficient of x**n in (1 + x + x**2)**n) | (n+1)*T_(n+1) = (2*n+1)*T_n + 3*n*T_(n-1): 1, 1, 3, 7, 19, 51, 141, 393 |
| Riordan numbers R_n | (n+1)*R_n = (n-1)*(2*R_(n-1) + 3*R_(n-2)): 1, 0, 1, 1, 3, 6, 15, 36, 91 |
| small Schroeder numbers | s_n = (1/2)*S_n for n >= 1 with S_n the large Schroeder numbers: 1, 1, 3, 11, 45, 197, 903 |

Linear recurrences: Horadam family, polynomial families and operations:

| Item | Statement |
|---|---|
| **Horadam and related sequences** | |
| Horadam W_n(a,b;p,q): W_(n+2) = p*W_(n+1) - q*W_n, W_0 = a, W_1 = b | W_n = (A*alpha**n + B*beta**n) with A = (b - a*beta)/(alpha - beta), B = (a*alpha - b)/(alpha - beta) (alpha != beta roots of x**2 - p*x + q) |
| Jacobsthal-Lucas j_(n+2) = j_(n+1) + 2*j_n, j_0 = 2, j_1 = 1 | j_n = 2**n + (-1)**n |
| Fibonacci polynomials F_(n+1)(x) = x*F_n(x) + F_(n-1)(x), F_0 = 0, F_1 = 1 | roots of the characteristic polynomial t**2 - x*t - 1; F_n(1) = Fibonacci, F_n(2) = Pell numbers |
| Lucas polynomials L_(n+1)(x) = x*L_n(x) + L_(n-1)(x), L_0 = 2, L_1 = x | L_n(1) = Lucas numbers, L_n(2) = Pell-Lucas numbers |
| Morgan-Voyce polynomials B_(n+1)(x) = (x + 2)*B_n(x) - B_(n-1)(x), B_0 = 1, B_1 = x + 2 | B_n(x) = U_n((x+2)/2) (Chebyshev second kind), the characteristic polynomials of the tridiagonal matrices tridiag(-1,2+x,-1) |
| tribonacci Binet form | T_n = round(3*b*c**n/(b**2 - 2*b + 4)) with T_0 = 0, T_1 = T_2 = 1, c = (1 + a_+ + a_-)/3 = 1.8392867552, a_+- = (19 +- 3*sqrt(33))**(1/3) and b = (586 + 102*sqrt(33))**(1/3) |
| **Operations on linear recurrences** | |
| sum of two LRS with minimal orders k_1, k_2 and no common root | a linear recurrence of order k_1 + k_2 whose characteristic polynomial is the product of the two |
| product of two LRS | a linear recurrence of order at most k_1*k_2 whose characteristic roots are the products lambda_i*mu_j |
| partial sums | the sequence of partial sums of an LRS of order k with characteristic polynomial p satisfies a recurrence of order k + 1 with characteristic polynomial (x - 1)*p(x) |
| interlacing and decimation | s_(2n) and s_(2n+1) of an LRS are LRS with roots lambda_i**2; s_(m*n) has roots lambda_i**m |
| reciprocal | 1/s_n is in general not a linear recurrence (for example 1/F_n); a rational function of n times an exponential is a recurrence only when the rational part is a polynomial |
| Kronecker-Hankel rank | the infinite Hankel matrix of an LRS of minimal order k has rank k, and the minimal polynomial is read from the kernel of the leading (k+1) x (k+1) Hankel block |
| shift to a negative index | an LRS with c_0 != 0 extends uniquely to all n in Z; the Fibonacci extension satisfies F_(-n) = (-1)**(n+1)*F_n |
| Chebyshev product rules | T_m*T_n = (T_(m+n) + T_(abs(m-n)))/2 and T_m(T_n(x)) = T_(m*n)(x); U_(m+n) = U_m*U_n - U_(m-1)*U_(n-1) |
| Chebyshev explicit forms | T_n(x) = ((x + sqrt(x**2 - 1))**n + (x - sqrt(x**2 - 1))**n)/2 and U_n(x) = ((x + sqrt(x**2 - 1))**(n+1) - (x - sqrt(x**2 - 1))**(n+1))/(2*sqrt(x**2 - 1)) |

Worked examples with exact solutions:

| Equation and data | Exact solution |
|---|---|
| **First order** | |
| x_(n+1) = 2*x_n + n, x_0 = 1 | x_n = 2**(n+1) - n - 1 |
| x_(n+1) = x_n + 2**n, x_0 = 0 | x_n = 2**n - 1 |
| x_(n+1) = 3*x_n + 2**n, x_0 = 1 | x_n = 2*3**n - 2**n |
| x_(n+1) = -x_n + n, x_0 = 0 | x_n = (2*n - 1 + (-1)**n)/4 |
| x_(n+1) = (n+2)*x_n/(n+1) + 1, x_0 = 1 | x_n = (n+1)*H_(n+1) with H_m the harmonic numbers (set y_n = x_n/(n+1), then y_(n+1) = y_n + 1/(n+2)) |
| **Second order** | |
| x_(n+2) = 5*x_(n+1) - 6*x_n, x_0 = 0, x_1 = 1 | x_n = 3**n - 2**n |
| x_(n+2) = 4*x_(n+1) - 4*x_n, x_0 = 1, x_1 = 0 | x_n = (1 - n)*2**n |
| x_(n+2) = 2*x_(n+1) - 2*x_n, x_0 = 0, x_1 = 1 | x_n = (sqrt(2))**n*sin(n*pi/4) |
| x_(n+2) = x_n, x_0 = 3, x_1 = 7 | x_n = 5 - 2*(-1)**n |
| x_(n+2) = -x_n, x_0 = 1, x_1 = 1 | x_n = sqrt(2)*cos(n*pi/2 - pi/4) = cos(n*pi/2) + sin(n*pi/2) |
| x_(n+2) - 4*x_(n+1) + 3*x_n = 2*n, x_0 = 0, x_1 = 0 | x_n = (3**n - 1)/4 - n**2/2 |
| x_(n+2) - 3*x_(n+1) + 2*x_n = n, x_0 = x_1 = 0 | x_n = 2**n - 1 - n*(n + 1)/2 |
| x_(n+2) - 2*x_(n+1) + x_n = 6, x_0 = x_1 = 0 | x_n = 3*n*(n - 1) |
| x_(n+2) - x_(n+1) - 2*x_n = 3*2**n | particular solution n*2**(n-1), general solution C_1*2**n + C_2*(-1)**n + n*2**(n-1) |
| **Third order** | |
| x_(n+3) = 6*x_(n+2) - 11*x_(n+1) + 6*x_n, x_0 = 0, x_1 = 1, x_2 = 5 | x_n = 3**n - 2**n |
| x_(n+3) = 3*x_(n+2) - 3*x_(n+1) + x_n, x_0 = 0, x_1 = 1, x_2 = 4 | x_n = n**2 |
| x_(n+3) = x_n, x_0 = 1, x_1 = 0, x_2 = 0 | x_n = (1 + 2*cos(2*pi*n/3))/3 (indicator of n divisible by 3) |


==================== COMPUTED DATA: LOGISTIC WINDOWS, PERIODIC POINTS, ITERATION MATRICES AND FURTHER METHOD CONSTANTS ====================

Logistic-map windows and explicit periodic orbits:

| Quantity | Value (verified numerically) |
|---|---|
| **Saddle-node (tangent) bifurcations creating windows** | |
| period 3 | r = 1 + sqrt(8) = 3.8284271247 (period-3 cycle at onset: points 0.15993, 0.51436, 0.95632) |
| period 4 | r = 3.9601018827 |
| period 5 | r = 3.7381723753, 3.9055718702 and 3.9902573074 |
| period 6 (first window) | r = 3.6265531617 |
| flip of the period-3 cycle | r = 3.8414990075 (multiplier -1), the start of the period-doubling cascade 3, 6, 12, ... inside the window |
| **Lyapunov exponents (long-orbit averages, accuracy about three digits)** | |
| r = 3.5 | -0.873 (attracting 4-cycle) |
| r = 3.7 | 0.355 |
| r = 3.8 | 0.432 |
| r = 3.9 | 0.495 |
| r = 3.99 | 0.639 |
| r = 4 | ln 2 = 0.6931 |
| sine map x' = r*sin(pi*x) | the nonzero fixed point loses stability (multiplier -1) at r = 0.71996 |
| **Explicit periodic points of the logistic map at r = 4** | |
| general formula | the points of period dividing n are x = sin(k*pi/(2**n - 1))**2 and x = sin(k*pi/(2**n + 1))**2 for integers k |
| 2-cycle | {(5 - sqrt(5))/8, (5 + sqrt(5))/8} = {sin(pi/5)**2, sin(2*pi/5)**2} = {0.3455, 0.9045} |
| 3-cycles | {sin(pi/7)**2, sin(2*pi/7)**2, sin(4*pi/7)**2} and {sin(pi/9)**2, sin(2*pi/9)**2, sin(4*pi/9)**2} (the two 3-cycles) |
| fixed points | 0 and 3/4 = sin(pi/3)**2 |
| Chebyshev T_k fixed points | cos(2*pi*j/(k - 1)) and cos(2*pi*j/(k + 1)) |
| doubling map | the points of period dividing n are k/(2**n - 1), k = 0..2**n - 2 |

Iteration matrices of linear solvers (difference systems x_(k+1) = M*x_k + c):

| Method | Exact spectral radius and facts |
|---|---|
| **One-dimensional Poisson matrix tridiag(-1,2,-1) of order N-1** | |
| Jacobi iteration | iteration matrix tridiag(1/2,0,1/2), eigenvalues cos(k*pi/N) (k = 1..N-1), spectral radius cos(pi/N) |
| Gauss-Seidel iteration | spectral radius cos(pi/N)**2 (twice as fast as Jacobi for consistently ordered matrices: rho_GS = rho_J**2) |
| SOR with optimal parameter | omega_opt = 2/(1 + sin(pi/N)) = 2/(1 + sqrt(1 - rho_J**2)) and rho_SOR = omega_opt - 1 (Young) |
| Richardson iteration x_(k+1) = x_k + omega*(b - A*x_k) | optimal omega = 2/(lambda_max + lambda_min), rate (kappa - 1)/(kappa + 1) with kappa the condition number of the symmetric positive definite A |
| Chebyshev semi-iteration | the three-term recurrence of the shifted Chebyshev polynomial gives the rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step |
| conjugate gradient | the residual polynomials satisfy a three-term recurrence (Lanczos) and the A-norm error obeys 2*((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k |
| PageRank power iteration | the Google matrix alpha*P + (1 - alpha)*(1/n)*E has second eigenvalue of modulus at most alpha, so the error contracts at rate alpha per step (alpha = 0.85 in practice) |
| power method | the error decays like (abs(lambda_2)/abs(lambda_1))**k |

Further method constants and amplification factors:

| Item | Statement |
|---|---|
| **Linear multistep and Runge-Kutta data** | |
| AB5 | b = (1901, -2774, 2616, -1274, 251)/720, C_6 = 95/288, real stability interval (-0.164, 0) |
| AB6 | b = (4277, -7923, 9982, -7298, 2877, -475)/1440, C_7 = 19087/60480, real interval about (-0.088, 0) |
| AM5 | b = (251, 646, -264, 106, -19)/720 (four-step), C_6 = -3/160, real interval about (-1.84, 0) |
| AM6 | b = (475, 1427, -798, 482, -173, 27)/1440 (five-step), C_7 = -863/60480, real interval about (-1.19, 0) |
| Dormand-Prince 5(4) | stability function R(z) = 1 + z + z**2/2 + z**3/6 + z**4/24 + z**5/120 + z**6/600, real stability limit 3.3066 |
| SDIRK2 with gamma = 1 - 1/sqrt(2) | R(z) = (1 + (1 - 2*gamma)*z)/(1 - gamma*z)**2, order 2, A-stable and L-stable (R(infinity) = 0) |
| Lobatto IIIC two-stage | R(z) = 1/(1 - z + z**2/2), order 2, L-stable |
| Lobatto IIIA and IIIB | stability function is the (s-1,s-1) Pade approximant (A-stable, not L-stable); the s = 3 methods have order 4 |
| **Newmark family for the undamped oscillator (h = step, omega = frequency)** | |
| average acceleration (beta = 1/4, gamma = 1/2) | unconditionally stable and non-dissipative: the two principal eigenvalues have modulus 1 for every h*omega |
| linear acceleration (beta = 1/6, gamma = 1/2) | conditionally stable: h*omega <= 2*sqrt(3) = 3.4641 |
| central difference (beta = 0, gamma = 1/2) | conditionally stable: h*omega <= 2 (the Stoermer-Verlet recurrence) |
| **von Neumann amplification factors (theta = wavenumber times grid spacing)** | |
| advection, Courant number c = a*dt/dx: upwind | G = 1 - c*(1 - e**(-i*theta)), stable iff 0 <= c <= 1 |
| advection: Lax-Friedrichs | G = cos(theta) - i*c*sin(theta), stable iff abs(c) <= 1 |
| advection: Lax-Wendroff | G = 1 - i*c*sin(theta) - c**2*(1 - cos(theta)), stable iff abs(c) <= 1 |
| advection: forward-time centred-space | G = 1 - i*c*sin(theta), abs(G) > 1 for every c != 0 (unconditionally unstable) |
| advection: leapfrog | G**2 - 2*i*c*sin(theta)*G - 1 = 0, abs(G) = 1 for abs(c) <= 1 (neutral) |
| diffusion, r = D*dt/dx**2: FTCS | G = 1 - 4*r*sin(theta/2)**2, stable iff r <= 1/2 |
| diffusion: backward time-centred space | G = 1/(1 + 4*r*sin(theta/2)**2), unconditionally stable and damping |
| diffusion: Crank-Nicolson | G = (1 - 2*r*sin(theta/2)**2)/(1 + 2*r*sin(theta/2)**2), unconditionally stable, G -> -1 as r -> infinity |

Difference equations that define special functions:

| Function | Defining difference equation |
|---|---|
| Gamma function | Gamma(x + 1) = x*Gamma(x), Gamma(1) = 1; the unique logarithmically convex solution on x > 0 (Bohr-Mollerup), and the unique solution bounded on the strip 1 <= Re(x) <= 2 (Wielandt); Gamma(n + 1/2) = (2*n)!*sqrt(pi)/(4**n*n!) |
| digamma function | psi(x + 1) - psi(x) = 1/x, so psi(n) = -gamma + H_(n-1) with the harmonic numbers H and gamma = 0.5772156649 |
| Hurwitz zeta function | zeta(s,x) - zeta(s,x + 1) = x**(-s) |
| Bernoulli polynomials | B_n(x + 1) - B_n(x) = n*x**(n-1) with the integral normalisation; hence sum_(k=0..m-1) k**p = (B_(p+1)(m) - B_(p+1)(0))/(p + 1) (Faulhaber) |
| Euler polynomials | E_n(x + 1) + E_n(x) = 2*x**n |
| Barnes G-function | G(x + 1) = Gamma(x)*G(x), G(1) = 1 |
| harmonic numbers | H_n - H_(n-1) = 1/n, H_0 = 0 |
| fractional-order check | Gruenwald weights of order 1/2 are 1, -1/2, -1/8, -1/16, -5/128, -7/256; of order 1: 1, -1, 0, ...; of order 2: 1, -2, 1, 0, ...; of order -1: all ones; of order -2: 1, 2, 3, 4, ... |
| Abel summation equation inverse | sum_(j=0..n) binomial(n - j + nu - 1, n - j)*x_j = f_n is solved by x_n = sum_(k=0..min(nu,n)) (-1)**k*binomial(nu,k)*f_(n-k) for integer nu >= 1 (the fractional sum is inverted by the fractional difference) |
| scalar Stein equation | p - a**2*p = q has the solution p = q/(1 - a**2) for abs(a) < 1, the scalar discrete Lyapunov equation |


==================== SLOW CONVERGENCE, UNSTABLE RECURRENCES, CHAINS, CYCLOTOMIC PERIODS AND WORKED STABILITY CASES ====================

Parabolic fixed points and slow asymptotics:

| Iteration | Asymptotics of the orbit (x_0 > 0 small) |
|---|---|
| general rule x_(n+1) = x_n - a*x_n**(p+1) + o(x_n**(p+1)), a > 0, p >= 1 | x_n ~ (a*p*n)**(-1/p) (the discrete analogue of the Leau-Fatou petal asymptotics) |
| x_(n+1) = x_n/(1 + x_n) | exactly x_n = x_0/(1 + n*x_0), so n*x_n -> 1 |
| x_(n+1) = x_n*e**(-x_n) | x_n ~ 1/n |
| x_(n+1) = ln(1 + x_n) | x_n ~ 2/n |
| x_(n+1) = sin(x_n) | x_n ~ sqrt(3/n) |
| x_(n+1) = x_n - x_n**3 | x_n ~ 1/sqrt(2*n) |
| x_(n+1) = x_n + c*x_n**(-k), c > 0, k > 0 | x_n ~ ((k+1)*c*n)**(1/(k+1)); for k = 1, c = 1 this is x_n ~ sqrt(2*n) |
| x_(n+1) = x_n + e**(-x_n) | x_n ~ ln(n) |

Unstable recurrences in floating point (forward direction fails):

| Recurrence | Behaviour in double precision |
|---|---|
| y_n = integral(0..1) x**n*e**(x - 1) dx via y_n = 1 - n*y_(n-1), y_0 = 1 - 1/e | the error is multiplied by n! (factor n at each step); the computed y_15 is 0.05903 against the true 0.05902, the computed y_18 is negative (-0.0295 instead of 0.0501) and y_20 = -30.2; the backward form y_(n-1) = (1 - y_n)/n is stable |
| x_n = 3**(-n) via x_(n+1) = (10/3)*x_n - x_(n-1) | roots 3 and 1/3: the relative error grows like 9**n (3e-8 at n = 10, 105 at n = 20) |
| x_n = phi**(-n) via x_(n+1) = x_(n-1) - x_n | roots 1/phi (wanted) and -phi: the relative error grows like phi**(2*n) (4e-13 at n = 10, 1e-4 at n = 30, 1.3 at n = 40) |
| general principle | a recurrence solution that is minimal (decaying faster than another solution) must be computed in the direction in which it is dominant: backward in n; forward computation amplifies rounding error by the ratio of the dominant to the minimal solution |

Markov chain and random walk recurrences:

| Chain | Exact facts |
|---|---|
| Ehrenfest urn with N balls | transition matrix on 0..N has eigenvalues 1 - 2*k/N, k = 0..N, with Krawtchouk eigenfunctions; relaxation rate 2/N per step |
| symmetric random walk on the cycle Z_N (probability 1/2 each way) | eigenvalues cos(2*pi*k/N), k = 0..N-1 (periodic for N even: eigenvalue -1) |
| symmetric walk on the path with reflecting ends | eigenvalues cos(k*pi/N), k = 0..N |
| coupon collector with N coupons | expected time E_k to finish from k missing satisfies E_k = 1 + (k/N)*E_k + ((N-k)/N)*E_(k-1), giving E = N*H_N (harmonic number) |
| transient chain with substochastic matrix Q | expected visits N = (I - Q)**(-1) = sum_(k>=0) Q**k, a Neumann-series solution of the first-order system |

Cyclotomic factorisation and periods:

| Fact | Statement |
|---|---|
| number of factors | for gcd(n,q) = 1, x**n - 1 factors over GF(q) into sum_(d divides n) phi(d)/ord_d(q) irreducible polynomials, those of the cyclotomic factor Phi_d having degree ord_d(q) |
| periods of linear recurrences | a sequence whose characteristic polynomial divides x**n - 1 has period dividing n (gcd(n,q) = 1) |
| GF(2), n = 7 | x**7 - 1 = (x + 1)*(x**3 + x + 1)*(x**3 + x**2 + 1) |
| GF(2), n = 9 | x**9 - 1 = (x + 1)*(x**2 + x + 1)*(x**6 + x**3 + 1) |
| GF(2), n = 15 | x**15 - 1 = (x + 1)*(x**2 + x + 1)*(x**4 + x + 1)*(x**4 + x**3 + 1)*(x**4 + x**3 + x**2 + x + 1) (degrees 1, 2, 4, 4, 4) |
| GF(2), n = 21 | six irreducible factors of degrees 1, 2, 3, 3, 6, 6 |
| GF(2), n = 31 | seven irreducible factors: x + 1 and six of degree 5 (all primitive, since 31 is a Mersenne prime) |
| GF(3), n = 8 | x**8 - 1 = (x - 1)*(x + 1)*(x**2 + 1)*(x**2 + x + 2)*(x**2 + 2*x + 2) |

Worked stability cases (monic polynomial, spectral radius computed from the roots):

| Polynomial | Schur stable? and spectral radius |
|---|---|
| z**2 - 1.5*z + 0.7 | stable, rho = sqrt(0.7) = 0.8367 (complex pair) |
| z**2 - z + 1 | marginal, rho = 1 (roots e**(+-i*pi/3), not asymptotically stable) |
| z**2 - 2.1*z + 1.1 | unstable, roots 1 and 1.1 |
| z**3 - 0.9*z**2 + 0.4*z - 0.1 | stable, rho = 0.5 (roots 0.5 and 0.2 +- 0.4i) |
| z**3 - 1.2*z**2 + 0.5*z - 0.1 | stable, rho = 0.6817 |
| z**4 + 0.5*z**3 + 0.5 | stable, rho = 0.9324 |
| z**4 - 1.8*z**3 + 1.2*z**2 - 0.3*z + 0.04 | stable, rho = 0.8207 |
| z**4 - 0.3 | stable, rho = 0.3**(1/4) = 0.7401 |
| z**4 - 2.5*z**3 + 2.4*z**2 - 0.9*z + 0.1 | unstable, rho = 1.0284 |

Further particular solutions with polynomial forcing:

| Equation | Particular solution |
|---|---|
| x_(n+1) = a*x_n + c*n**2, a != 1 | alpha*n**2 + beta*n + gamma with alpha = c/(1-a), beta = -2*alpha/(1-a), gamma = -(alpha + beta)/(1-a) |
| x_(n+1) = x_n + c*n**2 | c*(n-1)*n*(2*n-1)/6 |
| x_(n+2) + p*x_(n+1) + q*x_n = n**2 with s = 1 + p + q != 0 | alpha*n**2 + beta*n + gamma with alpha = 1/s, beta = -2*(2 + p)/s**2, gamma = -(4*alpha + 2*beta + p*(alpha + beta))/s |
| effective annual rate and doubling time | (1 + r/m)**m - 1 for nominal r compounded m times, tending to e**r - 1 as m -> infinity; doubling time ln 2/ln(1 + r), about 72 divided by the percentage rate near 8 percent |
| amortisation split | with payment P, balance B_(k-1) and rate r the interest in payment k is r*B_(k-1) and the principal repaid is (P - r*L)*(1 + r)**(k-1) |
| growing annuity | present value of n payments P, P*(1+g), ... at rate r != g is (P/(r - g))*(1 - ((1+g)/(1+r))**n); growing perpetuity P/(r - g) for g < r |


==================== EXACT ITERATIONS, Z-DOMAIN FORM, FIBONACCI IDENTITIES AND SEQUENCE TABLES ====================

Exactly solvable iterations and classical fixed-point iterations:

| Iteration | Exact solution or limit |
|---|---|
| x_(n+1) = 2*x_n/(1 - x_n**2) | x_n = tan(2**n*theta) when x_0 = tan(theta) (chaotic: conjugate to the doubling map) |
| x_(n+1) = (x_n**2 - 1)/(2*x_n) | x_n = cot(2**n*theta) when x_0 = cot(theta) (the Cauchy-type chaotic map) |
| x_(n+1) = (x_n**2 + 1)/(2*x_n) | x_n = coth(2**n*t) when x_0 = coth(t) > 1; converges to 1 quadratically (Newton for x**2 = 1) |
| x_(n+1) = x_n*(2 - x_n) | 1 - x_n = (1 - x_0)**(2**n) (Newton for the reciprocal of 1) |
| x_(n+1) = sqrt(2 + x_n), x_0 = 0 | x_n = 2*cos(pi/2**(n+1)) (Viete's nested radical), limit 2 |
| x_(n+1) = sqrt(a + x_n), a > 0 | converges for every x_0 >= 0 to (1 + sqrt(1 + 4*a))/2 |
| power tower x_(n+1) = a**(x_n) | converges iff e**(-e) <= a <= e**(1/e) = 1.4446678610; for a = sqrt(2) the limit is 2 and for a = e**(1/e) the limit is e |
| Dottie iteration x_(n+1) = cos(x_n) | converges for every real x_0 to 0.7390851332 with multiplier -sin(0.7390851332) = -0.6736 (alternating, linear convergence) |
| Lozi map fixed points (a = 1.7, b = 0.5) | x = 1/(1 + a - b) = 0.4545 (for x > 0) with multipliers 0.2557 and -1.9557 (saddle), and x = 1/(1 - a - b) = -0.8333 (for x < 0) with multipliers 1.9557 and -0.2557 (saddle) |
| beta map T(x) = phi*x mod 1 (phi = golden mean) | invariant density phi**3/(phi**2 + 1) = 1.1708 on [0, 1/phi) and phi**2/(phi**2 + 1) = 0.7236 on [1/phi, 1] (Parry density), entropy and Lyapunov exponent ln(phi) |
| Pomeau-Manneville map x -> x + x**(1+z) mod 1 | has a finite absolutely continuous invariant measure for z < 1 and an infinite one for z >= 1 (the neutral fixed point 0 attracts almost all time) |

Z-domain form of difference equations (pointers to the Z-transform catalogs):

| Statement | Formula |
|---|---|
| unilateral transform of a shifted sequence | Z_+{x_(n+k)}(z) = z**k*X(z) - sum_(m=0..k-1) x_m*z**(k-m) |
| transformed recurrence | for x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n: p(z)*X(z) = F(z) + sum_(j=1..k) c_j*sum_(m=0..j-1) x_m*z**(j-m) (c_k = 1), so the poles of X are the characteristic roots |
| Fibonacci example | X(z) = z/(z**2 - z - 1) for x_0 = 0, x_1 = 1, with Laurent expansion z**(-1) + z**(-2) + 2*z**(-3) + 3*z**(-4) + 5*z**(-5) + ... |
| transfer function | with zero initial values Y(z) = F(z)/p(z), so H(z) = 1/p(z) and the impulse response is G_(n-1) (the shifted impulse response of the first part); Z{G_n} = z/p(z) |
| final value theorem | if all poles of (z - 1)*X(z) lie inside the unit disc, lim_(n->inf) x_n = lim_(z->1) (z - 1)*X(z); example x_(n+1) = x_n/2 + 1 has limit 2 |
| initial value theorem | x_0 = lim_(z->inf) X(z) for the unilateral transform |
| DC gain | for a stable recurrence driven by a constant f the steady state is f/p(1) |
| frequency response | H(e**(i*omega)) = 1/p(e**(i*omega)); for the resonator z**2 - 2*r*cos(theta)*z + r**2 the peak magnitude near omega = theta is about 1/((1 - r)*sin(theta)*2) for r near 1 |
| generating-function form | sum_(n>=0) x_n*t**n = N(t)/q(t) with q(t) = t**k*p(1/t); the radius of convergence is 1/rho for the largest root modulus rho |

More Jury table rows (explicit definitions for degrees 4 and 5, a_0 = 1 monic):

| Item | Formula |
|---|---|
| degree 4: row c | c_0 = b_0**2 - b_3**2, c_1 = b_0*b_1 - b_3*b_2, c_2 = b_0*b_2 - b_3*b_1; the last condition is abs(c_0) > abs(c_2) |
| degree 5: row c | c_k = b_0*b_k - b_4*b_(4-k) for k = 0..3: c_0 = b_0**2 - b_4**2, c_1 = b_0*b_1 - b_4*b_3, c_2 = b_0*b_2 - b_4*b_2, c_3 = b_0*b_3 - b_4*b_1 |
| degree 5: row d | d_0 = c_0**2 - c_3**2, d_1 = c_0*c_1 - c_3*c_2, d_2 = c_0*c_2 - c_3*c_1; the last condition is abs(d_0) > abs(d_2) |
| size of the Jury table | 2*n - 3 rows for a polynomial of degree n >= 2 (n = 4: five rows, n = 5: seven rows) |

More Fibonacci and Lucas identities and sums:

| Identity | Statement |
|---|---|
| squares | F_(n+1)**2 - F_(n-1)**2 = F_(2n) |
| sum of two indices | F_(n+m) + (-1)**m*F_(n-m) = F_n*L_m |
| Lucas product | L_m*L_n = L_(m+n) + (-1)**n*L_(m-n) |
| Lucas Cassini | L_(n+1)*L_(n-1) - L_n**2 = 5*(-1)**(n+1) |
| Lucas doubling | L_(2n) = L_n**2 - 2*(-1)**n = 5*F_n**2 + 2*(-1)**n |
| tripling | F_(3n) = F_(n+1)**3 + F_n**3 - F_(n-1)**3 |
| weighted sum | sum_(k=1..n) k*F_k = n*F_(n+2) - F_(n+3) + 2 |
| binomial transform | sum_(k=0..n) binomial(n,k)*F_k = F_(2n) and sum_(k=0..n) binomial(n,k)*L_k = L_(2n) |
| products of consecutive terms | sum_(k=1..n) F_k*F_(k+1) = F_(n+1)**2 - (1 + (-1)**n)/2 |
| generating function | sum_(n>=0) F_n*x**n = x/(1 - x - x**2) for abs(x) < 1/phi = 0.618 |
| Millin series | sum_(k>=0) 1/F_(2**k) = (7 - sqrt(5))/2 (with F_1 = 1 counted once for k = 0 and F_2 = 1 for k = 1) |
| reciprocal Fibonacci constant | sum_(k>=1) 1/F_k = 3.3598856662 (irrational, Andre-Jeannin) |
| geometric sum | sum_(k>=1) F_k/2**k = 2 |
| telescoping | sum_(n>=1) 1/(F_n*F_(n+2)) = 1 |

First terms of named sequences (starting at index 0 unless noted):

| Sequence | Terms |
|---|---|
| Fibonacci F_n | 0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233 |
| Lucas L_n | 2, 1, 3, 4, 7, 11, 18, 29, 47, 76, 123, 199 |
| Pell P_n | 0, 1, 2, 5, 12, 29, 70, 169, 408, 985, 2378 |
| Jacobsthal J_n | 0, 1, 1, 3, 5, 11, 21, 43, 85, 171, 341 |
| Tribonacci T_n | 0, 0, 1, 1, 2, 4, 7, 13, 24, 44, 81, 149 |
| Padovan (p_0 = p_1 = p_2 = 1) | 1, 1, 1, 2, 2, 3, 4, 5, 7, 9, 12, 16, 21, 28 |
| Perrin | 3, 0, 2, 3, 2, 5, 5, 7, 10, 12, 17, 22, 29 |
| Narayana cows (c_0 = c_1 = c_2 = 1) | 1, 1, 1, 2, 3, 4, 6, 9, 13, 19, 28, 41 |
| Chebyshev T_n(x), n = 0..6 | 1; x; 2*x**2 - 1; 4*x**3 - 3*x; 8*x**4 - 8*x**2 + 1; 16*x**5 - 20*x**3 + 5*x; 32*x**6 - 48*x**4 + 18*x**2 - 1 |
| Chebyshev U_n(x), n = 0..5 | 1; 2*x; 4*x**2 - 1; 8*x**3 - 4*x; 16*x**4 - 12*x**2 + 1; 32*x**5 - 32*x**3 + 6*x |
| Fibonacci polynomials F_n(x), n = 1..6 | 1; x; x**2 + 1; x**3 + 2*x; x**4 + 3*x**2 + 1; x**5 + 4*x**3 + 3*x |


==================== FOUNDATIONS: EXISTENCE, CONTINUITY, EQUIVALENT FORMS, RATIO RECURRENCES AND VALUE TABLES ====================

Foundations of difference equations:

Existence and uniqueness of solutions: x_(n+1) = f(n,x_n) with x_0 given has exactly one solution for n >= 0 for any function f (no Lipschitz condition is needed, unlike ODEs); the solution exists for negative n iff f(n,.) is invertible (onto) at each step
Implicit difference equations: F(n,x_n,x_(n+1)) = 0 defines x_(n+1) locally as a function of x_n when the partial derivative with respect to x_(n+1) is nonzero (implicit function theorem); where it vanishes the equation can branch (several next values)
Continuous dependence: if f(n,.) is Lipschitz with constant L_n then abs(x_n - y_n) <= (prod_(k<n) L_k)*abs(x_0 - y_0) for two solutions, so the dependence on the initial value is continuous for every finite horizon but is exponentially sensitive when the product grows (chaos)
Order of an equation: the order is the difference between the largest and smallest shift appearing (x_(n+k) and x_n gives order k); a k-th order equation x_(n+k) = F(n,x_n,...,x_(n+k-1)) is equivalent to the first-order system for X_n = (x_n,...,x_(n+k-1)) in R**k
Superposition: the solutions of a linear homogeneous equation form a vector space of dimension k and the solutions of the inhomogeneous equation form an affine space; this fails for nonlinear equations
Cyclic vector reduction: a first-order system X_(n+1) = A*X_n in R**k with an observed scalar y_n = c**T*X_n satisfies the scalar recurrence given by the characteristic polynomial of A (Cayley-Hamilton), of order at most k (equal to k when (c,A) is observable)
Periodic orbits as fixed points: a point of exact period p of x_(n+1) = f(x_n) is a fixed point of the p-th iterate f**p and not of f**k for k < p; the orbit has p points sharing one multiplier
Intermediate value fixed point: a continuous f mapping a compact interval [a,b] into itself has a fixed point (apply the intermediate value theorem to f(x) - x); this is Brouwer's theorem in dimension one
Monotone iteration: if f is continuous and nondecreasing then every orbit is monotone, and bounded orbits converge to a fixed point; if f is nonincreasing then the odd and even subsequences are monotone and orbits converge to a fixed point or a 2-cycle
Cobweb diagram rules: for increasing f the staircase between the graph of f and the diagonal is monotone; for decreasing f it is a spiral; a fixed point is attracting iff the staircase moves toward it (abs(f') < 1)
Limit sets: the omega-limit set of a bounded orbit of a continuous map is nonempty, compact and invariant (f maps it onto itself), and the orbit approaches it
Equilibrium versus fixed point: for the autonomous equation x_(n+1) = f(x_n) equilibria are the fixed points of f; for a non-autonomous equation x_(n+1) = f(n,x_n) equilibria are the constant solutions with f(n,x*) = x* for every n
Spectral mapping for linear maps: the eigenvalues of A**k are lambda**k and those of p(A) are p(lambda); the matrix A**n -> 0 iff the spectral radius is less than one, whatever the transient growth
Nilpotent part: the Jordan blocks of the eigenvalue 0 make A**n vanish for n >= the size of the largest such block, so the recurrence has solutions that are zero after a finite time (deadbeat modes)
Invariant subspaces and decoupling: if A = P*diag(B_1,...,B_m)*P**(-1) the system splits into independent subsystems whose solutions are A**n = P*diag(B_1**n,...,B_m**n)*P**(-1)

Ratio recurrences (hypergeometric terms) of probability distributions:

| Distribution | Recurrence of the probability mass function |
|---|---|
| Poisson(mu) | p_(k+1) = mu/(k + 1)*p_k, p_0 = e**(-mu) |
| binomial(n,p) | p_(k+1) = ((n - k)*p)/((k + 1)*(1 - p))*p_k, p_0 = (1 - p)**n |
| geometric (success probability p) | p_(k+1) = (1 - p)*p_k, p_0 = p |
| negative binomial NB(r,p) (failures before r successes) | p_(k+1) = ((k + r)*(1 - p))/(k + 1)*p_k, p_0 = p**r |
| hypergeometric (N, K, n) | p_(k+1) = ((K - k)*(n - k))/((k + 1)*(N - K - n + k + 1))*p_k |
| logarithmic series (parameter q) | p_(k+1) = (k*q)/(k + 1)*p_k |
| Panjer class (a, b) | p_(k+1) = (a + b/(k+1))*p_k covers Poisson (a = 0), binomial (a < 0) and negative binomial (0 < a < 1) |

Values of classical polynomial families at special points:

| Polynomial | Value |
|---|---|
| Legendre | P_n(1) = 1 and P_n(-1) = (-1)**n |
| Chebyshev | T_n(1) = 1, T_n(-1) = (-1)**n, T_n(0) = cos(n*pi/2), U_n(1) = n + 1 |
| Hermite (physicists) | H_(2m)(0) = (-1)**m*(2m)!/m! and H_(2m+1)(0) = 0 |
| Laguerre | L_n**(alpha)(0) = binomial(n + alpha, n) |
| Gegenbauer | C_n**(lambda)(1) = (2*lambda)_n/n! (Pochhammer symbol) |

First terms of further sequences (index starting at 0 unless noted):

| Sequence | Terms |
|---|---|
| Catalan | 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862 |
| Motzkin | 1, 1, 2, 4, 9, 21, 51, 127, 323, 835 |
| central Delannoy | 1, 3, 13, 63, 321, 1683, 8989 |
| large Schroeder | 1, 2, 6, 22, 90, 394, 1806 |
| Bell | 1, 1, 2, 5, 15, 52, 203, 877, 4140 |
| derangements (subfactorials) | 1, 0, 1, 2, 9, 44, 265, 1854, 14833 |
| involutions | 1, 1, 2, 4, 10, 26, 76, 232, 764 |
| central binomial | 1, 2, 6, 20, 70, 252, 924, 3432 |


Special cases of the Lucas sequences U_n(P,Q) and V_n(P,Q):

| (P,Q) | U_n and V_n |
|---|---|
| (1,-1) | U_n = Fibonacci numbers 0, 1, 1, 2, 3, 5, 8; V_n = Lucas numbers 2, 1, 3, 4, 7, 11 |
| (2,-1) | U_n = Pell numbers 0, 1, 2, 5, 12, 29; V_n = Pell-Lucas numbers 2, 2, 6, 14, 34, 82 |
| (1,-2) | U_n = Jacobsthal numbers (2**n - (-1)**n)/3 = 0, 1, 1, 3, 5, 11; V_n = 2**n + (-1)**n = 2, 1, 5, 7, 17 |
| (3,2) | U_n = 2**n - 1 = 0, 1, 3, 7, 15, 31; V_n = 2**n + 1 = 2, 3, 5, 9, 17 |
| (4,3) | U_n = (3**n - 1)/2 = 0, 1, 4, 13, 40, 121; V_n = 3**n + 1 |
| (3,1) | U_n = F_(2n) = 0, 1, 3, 8, 21, 55; V_n = L_(2n) = 2, 3, 7, 18, 47 |
| (2,1) (D = 0) | U_n = n; V_n = 2 for all n |
| (1,1) (D = -3) | U_n = 0, 1, 1, 0, -1, -1, 0, ... periodic with period 6; V_n = 2, 1, -1, -2, -1, 1, ... |
| (2,2) (D = -4) | U_n = 0, 1, 2, 2, 0, -4, -8, -8, 0, 16 (imaginary part of (1 + i)**n); V_n = 2*Re((1 + i)**n) |
| (0,-1) | U_n = 0, 1, 0, 1, 0, ...; V_n = 2, 0, 2, 0, ... (roots +-1) |


==================== FALLBACK AND APPROXIMATION METHODS: DIFFERENCE EQUATIONS ====================

Diagnosis: choosing a method when no catalog formula applies:

Classification flow: constant coefficients (C-finite) go to characteristic roots or the Bostan-Mori coefficient extraction; polynomial coefficients (P-recursive) go to Petkovsek Hyper, Abramov rational solutions, then Poincare-Perron and Birkhoff-Trjitzinsky asymptotics or exact binary splitting; nonlinear maps go to fixed-point, bifurcation and invariant-measure analysis, with validated simulation as the last resort
Is the sequence C-finite: run Berlekamp-Massey over a large prime field (or over Q with Fractions) on 2*L + 10 terms; a recurrence of order L that persists for at least 10 extra terms is accepted as a certificate with failure probability about L/p for a random prime p, and is confirmed exactly by checking against further terms or by a proof (Cayley-Hamilton on the companion matrix)
Is the sequence P-recursive: guess a recurrence with unknown polynomial coefficients of order r and degree d, which is a linear system with (r+1)*(d+1) unknowns; for the Apery numbers (r = 2, d = 3, 12 unknowns) the nullspace has dimension 2 with 12 terms and dimension 1 (the true recurrence) from 14 terms on, orders 1 with degree 3 and order 2 with degree 2 have no solution; use at least (r+1)*(d+1) + r + 2 terms to avoid spurious solutions
Direction test for evaluation: if the wanted solution is minimal (decays relative to another solution of the same recurrence) compute it by the backward Miller or Olver method; the amplification factor of a forward sweep is the ratio of the dominant to the wanted solution, which can be estimated by running the recurrence from two different initial pairs and comparing the growth of their difference
Precision law for chaotic recurrences: an orbit of a map with Lyapunov exponent lambda needs about n*lambda/ln(2) extra bits to remain correct for n steps; for the logistic map at r = 4 (lambda = ln 2) double precision is correct for only about 43 steps (first digit lost) and a Decimal run with p digits agrees with a 300-digit reference for about p/log10(2) - 8 steps (158 steps for p = 50, 325 for p = 100)
0-1 test for chaos: from a time series phi_j form p_n = sum_(j<=n) phi_j*cos(j*c) and q_n = sum_(j<=n) phi_j*sin(j*c) for a random c, then the growth rate K of the mean-square displacement of (p,q) tends to 0 for regular dynamics and to 1 for chaotic dynamics (Gottwald-Melbourne), without reconstructing the phase space
Stiffness test for recurrences from ODE solvers: compare h*rho(J) (rho the spectral radius of the Jacobian) with the real stability limit of the method (about 2 for forward Euler and 2.7853 for RK4); if h*rho(J) exceeds it the explicit recurrence has a growing parasitic root and an implicit or exponential method is needed
Order selection for linear solvers of banded systems: use Thomas elimination (8n - 7 flops) for strictly diagonally dominant or symmetric positive definite tridiagonal systems, partial pivoting otherwise, and cyclic reduction only when parallel depth log2(n) matters
Residual test: after computing x_n by any method, substitute into the recurrence and report the relative residual max_n abs(residual_n)/(abs(x_(n+k)) + sum abs(c_j*x_(n+j)) + abs(f_n)); a small residual certifies only backward error, the forward error is the residual times the condition number given by the impulse response norm sum abs(G_n)

Minimal solutions, Miller, Olver and continued fractions:

Miller backward recurrence with start search: start at an index N0 above the largest wanted index, recur downward with y_(N+1) = 0, y_N = 1, normalise; repeat with N = 1.5*N0 and accept when the two results agree to the tolerance; for J_0(x)..J_m(x) with m = floor(x) + 5 and 1e-15 relative accuracy the verified minimal even start indices are 14, 24, 34, 50, 90, 150 for x = 1, 5, 10, 20, 50, 100, while the starts N - 2 give errors above 1e-15
Normalisation choice for Miller: use a sum of positive terms (I_0 + 2*sum I_n = e**x, or the Neumann series for J_0 + 2*sum J_(2m) = 1 which has no cancellation when x is small to moderate) or a single accurately known value (J_0 or Q_0 for Legendre functions) to avoid cancellation; for large x the alternating sums lose digits and a value-based normalisation is preferred
Olver algorithm in detail (DLMF 3.6(v)): for a_n*w_(n+1) - b_n*w_n + c_n*w_(n-1) = d_n with w_0 given, compute by forward recurrence the homogeneous solution p_n (p_0 = 0, p_1 = 1) together with e_n defined by a_n*e_n = c_n*e_(n-1) - d_n*p_n, e_0 = w_0 (this is forward elimination), stop at the first N >= M with abs(e_N/(p_N*p_(N+1))) <= eps*min over 1 <= n <= M of abs(e_n/(p_n*p_(n+1))), then recover w_n by the back substitution p_(n+1)*w_n = p_n*w_(n+1) + e_n starting from w_N = 0; cost O(N) and no start-index estimate is needed (Olver 1967, Olver and Sookne 1972); for J_n(1), M = 10 and eps = 1e-15 the test stops at N = 16 and the computed J_0..J_10 have maximum relative error 1.3e-16
Modified Lentz continued fraction evaluation: f_0 = b_0 (or a tiny number if zero), C_0 = f_0, D_0 = 0; for j >= 1: D_j = 1/(b_j + a_j*D_(j-1)), C_j = b_j + a_j/C_(j-1), delta_j = C_j*D_j, f_j = f_(j-1)*delta_j; stop when abs(delta_j - 1) < eps; for the Bessel ratio J_1(x)/J_0(x) = 1/(2/x - 1/(4/x - ...)) it needs 10, 26, 76, 133 iterations for x = 1, 10, 50, 100 at eps = 1e-15 (measured), consistent with about x + O(x**(1/3)) terms
Euler-Wallis forward evaluation of continued fractions: A_n = b_n*A_(n-1) + a_n*A_(n-2) and B_n likewise computes all convergents A_n/B_n but overflows or underflows and must be rescaled; the backward tail evaluation stops at a fixed depth chosen in advance, whereas Lentz or Steed evaluates forward with error control and without rescaling
Steed and Thompson-Barnett method: evaluates the pair of solutions J and Y (or Coulomb functions) by computing the minimal solution's ratio from a continued fraction (CF1, Lentz) and the dominant solution's ratio from a second continued fraction (CF2, complex, convergent for x larger than a threshold), fixing the normalisation by the Wronskian J_(n+1)*Y_n - J_n*Y_(n+1) = 2/(pi*x)
Gautschi minimal-solution computation for general three-term recurrences: the minimal solution exists iff Pincherle's continued fraction converges; the ratio f_n/f_(n-1) is the tail continued fraction and computing it by backward recursion with N terms has truncation error governed by f_(N+1)/g_(N+1) (exact formula y_n = (f_n*g_(N+1) - g_n*f_(N+1))/(f_N*g_(N+1) - g_N*f_(N+1)))
Clenshaw summation (Chebyshev series): sum_(k=0..n) c_k*T_k(x) is evaluated by the backward recurrence b_(n+1) = b_(n+2) = 0, b_k = c_k + 2*x*b_(k+1) - b_(k+2) and the result c_0 + x*b_1 - b_2, in O(n) operations; the same backward pattern sums any three-term family (Clenshaw 1955) and is backward stable for abs(x) <= 1 (Smith 1965); it agrees with direct cosine summation to 2e-14 for 60 random coefficients
Gauss quadrature nodes from Jacobi matrices: Golub-Welsch computes all n nodes and weights in O(n**2) from the eigenproblem of the n x n Jacobi matrix; the Glaser-Liu-Rokhlin and Bogaert asymptotic algorithms give Gauss-Legendre nodes and weights in O(n) operations independent of the other nodes
Sturm bisection for Jacobi matrix eigenvalues: the number of eigenvalues above lambda equals the number of sign changes of p_0(lambda),...,p_n(lambda); each count costs O(n), and k bisection steps give k correct bits of any chosen eigenvalue, with the ratio form q_k = p_k/p_(k-1) = lambda - a_k - b_k**2/q_(k-1) avoiding overflow
Reverse Clenshaw for Chebyshev coefficients: the coefficients of a function with a recurrence in the index (Bessel, Airy, exponential integrals) satisfy a three-term recurrence with a minimal solution; compute them by Miller backward recurrence (Clenshaw-Olver) rather than by quadrature


Fast evaluation of C-finite and P-recursive sequences:

Fast doubling for Fibonacci-type recurrences: F_(2n) = F_n*(2*F_(n+1) - F_n) and F_(2n+1) = F_n**2 + F_(n+1)**2 compute F_N with 3 big multiplications per bit of N (51 multiplications for N = 10**5, verified equal to the iterated sum), against the 2 x 2 matrix power which needs 8 multiplications per squaring
Companion matrix power: x_N from X_0 by squaring the k x k companion matrix costs O(k**3 log N) coefficient operations (k**3 per squaring); useful only for very small k
Kitamasa-Fiduccia method: compute x**N mod the characteristic polynomial p(x) by square-and-multiply with polynomial reduction; the coefficients of the residue give x_N as a linear combination of x_0..x_(k-1); O(k**2 log N) coefficient operations with schoolbook products and O(M(k) log N) with FFT (M(k) the cost of a degree-k product)
Bostan-Mori coefficient extraction: [x**N] P(x)/Q(x) is obtained by repeating (P, Q, N) -> (even or odd part of P(x)*Q(-x), even part of Q(x)*Q(-x), floor(N/2)) until N = 0 and returning P(0)/Q(0); O(M(k) log N) operations; for the tribonacci generating function (k = 3) the term N = 10**6 modulo 10**9 + 7 costs 556 schoolbook coefficient multiplications, verified against matrix powers for N = 10, 50, 1000 and 10**6
Modular C-finite evaluation: x_N modulo a word-size prime by Bostan-Mori in O(k**2 log N) word operations, and the exact value of x_N for huge N by the Chinese remainder theorem over many primes (the size of x_N is about N*log2(rho) bits, so about N*log2(rho)/63 primes are needed)
Binary splitting for hypergeometric-type sums: sum_(k<N) t_k with t_(k+1)/t_k = p(k)/q(k) is evaluated as a ratio T/Q of integers by recursive halving, P(a,b) = P(a,m)*P(m,b), Q(a,b) = Q(a,m)*Q(m,b), T(a,b) = T(a,m)*Q(m,b) + P(a,m)*T(m,b); the product tree has N - 1 internal nodes (3*(N - 1) big multiplications for e = sum 1/k!, verified for N = 2000) and total bit cost O(M(n)*log n) for n result digits
Chudnovsky series by binary splitting: 1/pi = 12*sum_(k>=0) (-1)**k*(6k)!*(13591409 + 545140134*k)/((3k)!*(k!)**3*640320**(3k + 3/2)) gains log10(151931373056000) = 14.18164746 digits per term; binary splitting with the recurrences P(a,b), Q(a,b), T(a,b) reproduces the first 200 known digits of pi from 72 terms for 1000 digits, with total cost O(M(n)*log**2 n)
Evaluation of the N-th term of a P-recursive sequence exactly: write (x_(N+r-1),...,x_N)**T = M(N-1)*...*M(0)*(x_(r-1),...,x_0)**T with M a polynomial companion matrix and multiply by a product tree; bit cost O(M(N*log N)*log N) when the coefficients have bounded degree (Chudnovsky and Chudnovsky 1988), against O(N**2) bit operations for the naive loop since the terms have O(N) bits
Sublinear evaluation modulo a prime (baby-step giant-step): the matrix product M(N-1)*...*M(0) modulo p is computed in O(sqrt(N)*log N) arithmetic operations by evaluating the polynomial matrix M_s(x) = M(x + s - 1)*...*M(x) (s = ceil(sqrt(N))) at the points 0, s, 2s, ... with fast multipoint evaluation (Chudnovsky 1988, Bostan-Gaudry-Schost 2007); for N! mod p this is the Pollard-Strassen algorithm with O(sqrt(N)*log N) operations, which gives integer factoring in O(n**(1/4)) time
Many terms versus one term: computing all x_0..x_N exactly costs O(N**2) bit operations and is optimal in output size (the output has O(N**2) bits); computing only x_N uses the product tree; computing x_N modulo p for many values of N uses the sublinear method
Series and generating-function operations: the first N coefficients of P(x)/Q(x) cost O(M(N)) by Newton inversion of Q, and algebraic generating functions (Catalan, Motzkin, Schroeder) cost O(M(N)) by Newton iteration on the defining equation; P-recursive coefficients from a D-finite differential equation cost O(N) operations by the recurrence itself
Rigorous numerical evaluation of D-finite and P-recursive tails: bound the tail of sum x_n*z**n by a majorant series built from the singularities of the leading coefficient (Mezzarobba's method) and evaluate the partial sum with ball arithmetic; the error bound is rigorous, and reaching an absolute error 2**(-P) needs a number of terms proportional to P/log2(R/abs(z)) with R the distance to the nearest singularity
Parallel prefix evaluation of linear recurrences: x_(n+1) = a_n*x_n + b_n is the prefix composition of the affine maps (a_n, b_n) with (a,b) o (a',b') = (a*a', a*b' + b); a Hillis-Steele scan computes all x_n in O(log n) parallel steps and O(n log n) work (Blelloch's work-efficient scan uses O(n) work), verified exactly with Fractions; for order k the elements are k x k companion matrices and the cost per combine is O(k**3)
Numerical caveat for scans: the prefix products of the a_n amplify rounding errors by the same factor as the sequential recurrence (prod abs(a_n) when abs(a_n) > 1), so a scan is as stable as the recurrence but not more; for abs(a_n) < 1 it is stable and the partial products underflow harmlessly

Asymptotic and extrapolation methods for recurrences:

Poincare ratio plus Richardson extrapolation: for an equation of Birkhoff-Adams type x_(n+1)/x_n = lambda*(1 + alpha/n + c_2/n**2 + ...), polynomial (Neville) extrapolation of the ratios in 1/n removes the algebraic corrections; for the Apery numbers b_n the raw ratio b_(n+1)/b_n at n = 159 is off by about 0.3 from the limit 17 + 12*sqrt(2) = 33.9705627485 (the 1/n correction), and Neville extrapolation with nodes n, n - 20, ..., of orders p = 1..6 gives errors 3.5e-3, 4.1e-5, 5.4e-7, 8.7e-9, 1.8e-10, 5.5e-12
Failure of Richardson on the wrong expansion basis: if the true expansion contains n**(-1/2) or log(n)/n terms (repeated roots, factorial-type growth, irregular singular points) polynomial extrapolation in 1/n stalls at the error of the first neglected term; use the Birkhoff-Trjitzinsky basis or Levin-type nonlinear transformations instead
Wynn epsilon and Levin transformations on recurrence ratios: the epsilon algorithm accelerates a sequence with geometric error structure (the ratio of consecutive terms of a minimal solution), exactly summing sequences that are linear combinations of k exponentials with 2k + 1 terms (the same Hankel structure as Berlekamp-Massey)
Discrete WKB (Liouville-Green) for y_(n+1) + y_(n-1) = 2*cos(theta_n)*y_n with slowly varying theta: y_n is approximately A*cos(sum_(k<n) theta_k + phi)/sqrt(sin(theta_n)), and the quantity (y_n**2 + y_(n-1)**2 - 2*cos(theta_n)*y_n*y_(n-1))/sin(theta_n) is an adiabatic invariant; for theta_n = 0.6 + 0.002*n over 400 steps this invariant stays between 0.5630 and 0.5661
Darboux-type asymptotics from the recurrence: Legendre polynomials satisfy P_n(cos t) = sqrt(2/(pi*n*sin t))*cos((n + 1/2)*t - pi/4) + O(n**(-3/2)); the measured relative error (normalised by the amplitude) is 5.1e-3, 6.7e-4, 1.5e-4 for n = 50, 200, 800 at t = 1, consistent with O(1/n)
Turning-point behaviour: where abs(2*cos(theta_n)) crosses 2 (the characteristic roots coalesce) the discrete WKB form fails and an Airy-type uniform expansion is needed; away from it the oscillatory and exponential WKB solutions are accurate to O(1/n)
Singularity analysis and saddle point for generating functions: when only the generating function is known, the dominant singularity gives x_n ~ C*rho**n*n**(alpha - 1) (see the discrete limits and asymptotics catalog C08); the recurrence gives the same data from the characteristic roots and the Birkhoff-Adams exponent
Connection constants: the coefficient of the dominant formal solution in an actual solution is computed by exact evaluation of x_N for N of order 10**3 to 10**4 by binary splitting followed by Richardson extrapolation of x_N/(rho**N*N**alpha), giving 10 or more digits; closed forms follow by integer-relation algorithms (PSLQ, LLL)
Exactness through congruences: before extrapolating, verify the recurrence modulo a few primes against the data; a mismatch means the guessed order or degree is too small, which Richardson would hide as a slowly decaying correction


Recurrence identification and parameter recovery:

Berlekamp-Massey and half-gcd: Berlekamp-Massey finds the shortest recurrence from 2L terms in O(L**2) operations; the equivalent extended-Euclid / half-gcd formulation of Brent-Gustavson-Yun runs in O(M(L) log L), which matters for L above about 10**4 (Wiedemann, block Wiedemann and sparse interpolation use it on Krylov sequences)
Prony recovery of exponentials: from x_n = sum_(j=1..k) C_j*lambda_j**n sampled at n = 0..2k-1 solve the Hankel system for the recurrence coefficients, take the roots lambda_j of the characteristic polynomial and then the C_j from a Vandermonde system; exact in exact arithmetic, but in floating point with k = 4 (roots 0.9, 0.8*e**(+-0.5i), 0.5) the root error is 3.5e-13 without noise and 8e-8, 9e-6, 1.3e-3 for noise of size 1e-10, 1e-8, 1e-6 (amplification about 1e3 to 1e4)
Conditioning of the Hankel step: the Hankel matrix of samples of exponentials with real nodes 0.95**j (j = 1..k) has condition number 6.6e3, 1.7e7, 1.6e10, 8.8e12, 3.0e15 for k = 2..6, growing roughly 1e3 per extra exponential; the instability is intrinsic to the exponential-fitting problem and not to the elimination
Matrix pencil and ESPRIT: form Hankel matrices H_0 = (x_(i+j)) and H_1 = (x_(i+j+1)) from more than 2k samples, truncate H_0 to rank k with the SVD, and take the eigenvalues of the pencil (H_1, H_0): the lambda_j; this is stable (error proportional to noise times the condition number of the Vandermonde matrix of the nodes) and uses the redundancy of oversampled data (Hua-Sarkar)
Cadzow denoising: alternate projection onto rank-k matrices (SVD truncation) and onto Hankel matrices (averaging antidiagonals) to denoise a sequence that is known to satisfy an order-k recurrence before applying Prony or the matrix pencil
Sparse polynomial interpolation as a recurrence problem: a t-sparse polynomial f = sum c_j*x**(e_j) evaluated at the geometric points omega**i gives the C-finite sequence f(omega**i) = sum c_j*(omega**(e_j))**i, so Berlekamp-Massey on 2t evaluations recovers the exponents (Ben-Or and Tiwari); the number of evaluations 2t is optimal
Exactness of guessing: a candidate recurrence found from N terms is proved by checking it against a further block of terms and, for P-recursive guesses, by deriving it with creative telescoping (Zeilberger) or by showing that both sides satisfy the same recurrence and agree on enough initial terms
Pade and rational reconstruction: the first 2L coefficients of a rational generating function P/Q with deg P < L, deg Q <= L determine P and Q by the Pade system, equivalent to Berlekamp-Massey; the continued-fraction (Euclid) form gives all convergents at once and the denominators' degrees give the linear complexity profile
Hankel determinant order test: the minimal order L of a C-finite sequence is the largest L with det(x_(i+j))_(i,j<L) != 0; over the rationals the determinants are computed fraction-free (Bareiss) or modulo primes, since floating point rank decisions are unreliable for L above about 6

Structured solvers for banded, Toeplitz and cyclic systems from difference equations:

Thomas algorithm in detail: forward sweep c'_1 = c_1/b_1, d'_1 = d_1/b_1, m_i = b_i - a_i*c'_(i-1), c'_i = c_i/m_i, d'_i = (d_i - a_i*d'_(i-1))/m_i, back substitution x_n = d'_n, x_i = d'_i - c'_i*x_(i+1); instrumented operation count 8n - 7 (33, 73, 793 for n = 5, 10, 100); stable without pivoting if the matrix is strictly diagonally dominant (then abs(c'_i) < 1, verified on random examples) or symmetric positive definite
Pivoted tridiagonal elimination: Gaussian elimination with partial pivoting on a tridiagonal matrix is backward stable with growth factor at most 2 (Higham) at the cost of one extra superdiagonal (bandwidth 2); LAPACK gtsv uses it; unpivoted elimination can fail even for nonsingular matrices (for [[eps,1],[1,1]] the growth is 1/eps and for [[0,1],[1,0]] it breaks down)
Cyclic reduction for tridiagonal systems: eliminate every second unknown, giving a tridiagonal system of half size, recurse until one unknown remains, then back-substitute; the depth is log2(n + 1) and each level is fully parallel; the instrumented count is about 16 operations per unknown (9.6, 13.6, 15.5, 15.9 for n = 7, 31, 255, 1023, residual 1e-11 at n = 1023), twice the Thomas count, so it pays only with at least two processors
Periodic (cyclic) tridiagonal systems: write the matrix as a tridiagonal matrix plus a rank-one correction u*v**T and use Sherman-Morrison with two Thomas solves, residual 8e-16 for n = 12 in the verified example; cost about 2*(8n) flops
Buneman stabilisation of block cyclic reduction: plain block cyclic reduction for the block-tridiagonal system of the 2D Poisson equation loses accuracy (the Schur-complement blocks become ill-conditioned) and Buneman's variant propagates differences of right-hand sides instead of the right-hand sides themselves, giving stability at the same O(N**2 log N) cost
Levinson-Durbin for Toeplitz systems: solves T*x = b for a symmetric positive definite Toeplitz matrix in O(n**2) operations through the reflection coefficients; the instrumented count is 2*n**2 + 3*n - 4 (1886 for n = 30, residual 3e-16); numerically stable for positive definite T (Cybenko), breaks down when a leading principal minor vanishes
Fast Toeplitz solvers: Schur-type superfast algorithms (Bitmead-Anderson, Ammar-Gragg, Brent-Gustavson-Yun) solve Toeplitz systems in O(n log**2 n); the Gohberg-Semencul formula expresses T**(-1) through its first and last columns so that products with T**(-1) cost O(n log n) with FFT
Circulant-preconditioned conjugate gradients: for Toeplitz matrices generated by a positive function in the Wiener class the Strang and T. Chan circulant preconditioners cluster the spectrum at 1 and give superlinear convergence in O(n log n) per iteration
Exact solution for constant tridiagonal Toeplitz: eigenpairs of tridiag(b,a,c) are explicit (a + 2*sqrt(b*c)*cos(k*pi/(n+1))), so T*x = f is solved exactly by a DST pair in O(n log n); for the boundary types listed earlier the corresponding DCT or DST of types I to IV applies
Banded Gaussian elimination: LU of a matrix with bandwidth b costs O(n*b**2) and stores O(n*b) numbers; partial pivoting widens the upper band to l + u, and the factors of an M-matrix (diagonally dominant with nonpositive off-diagonals) need no pivoting
Riccati and invariant imbedding sweeps: a two-point boundary value problem for a linear difference system is solved stably by a backward sweep for the Riccati (Moebius) variable followed by a forward sweep, avoiding the exponential growth of shooting; the cost is O(n*k**3) for k-dimensional states
Shooting versus multiple shooting: single shooting amplifies perturbations by the product of the one-step transition matrices (growth factor up to e**(lambda*T)); multiple shooting with m segments reduces the amplification to e**(lambda*T/m) per segment at the price of a block-cyclic Newton system, and is the standard remedy for unstable forward sweeps
Recursive doubling and partitioned solvers: Stone's recursive doubling solves a tridiagonal system in O(n log n) work and log n depth; Wang's partition method and SPIKE split the matrix into blocks solved independently with a small reduced system for the interfaces, with O(n) total work


Long-time simulation of maps with error control:

Floating-point orbits as pseudo-orbits: each computed iterate x_(n+1) = fl(f(x_n)) satisfies abs(x_(n+1) - f(x_n)) <= delta with delta of the order of the unit round-off, so the computed orbit is a delta-pseudo-orbit; on a uniformly hyperbolic set the shadowing lemma gives a true orbit within C*delta, which is why statistics (invariant measure, exponents) of floating-point orbits are reliable while individual orbits are not
Digits lost per step: the distance between a floating-point orbit and the true orbit grows like e**(lambda*n); for the logistic map at r = 4 the double-precision orbit from 0.1234567890123456789... first differs from the 300-digit reference in the first digit at step 43 and (with a Decimal precision p) agreement lasts about p/log10(2) - 8 steps (158 steps for p = 50, 325 for p = 100)
Finite-state degeneration: a floating-point orbit lives on a finite set and is eventually periodic; in an emulated single-precision logistic map at r = 4 ten random starts gave cycle lengths 4344 (eight times) and 836 with preperiods between 24 and 2000, far shorter than the infinite-precision orbit's behaviour, so long single-orbit simulations should use extended precision or a stochastic perturbation per step
Naive interval enclosure of orbits: evaluating 4*x*(1 - x) with interval arithmetic treats the two occurrences of x as independent (the dependency problem) and widens an interval by a factor about 4 per step instead of the true 2: an initial width 2e-16 exceeds 0.5 after 26 steps, against 51 steps when the exact image of the interval is used through the monotone branches of f
Remedies for the wrapping effect: Lohner QR enclosures for higher-dimensional maps, affine arithmetic, and Taylor models (Berz-Makino) with shrink wrapping; for expanding maps no method avoids the e**(lambda*n) growth of the true set, so validated orbit tracking needs about n*lambda/ln(2) + 53 bits of working precision
Validated periodic orbits (interval Newton, Krawczyk): given an approximate periodic point x* of f**p and an interval X around it, the Krawczyk operator K(X) = x* - Y*F(x*) + (I - Y*DF(X))*(X - x*) with Y approximating the inverse of DF(x*) satisfies K(X) inside X exactly when X contains a unique zero; the same test proves existence and hyperbolicity of periodic orbits of the Henon map
Computer-assisted proofs of chaos: covering relations (Zgliczynski) or horseshoe verification with interval arithmetic prove positive topological entropy for explicit maps, including the Henon map near the classical parameters, by checking finitely many images of boxes
Lyapunov exponents with Benettin's QR method: propagate an orthonormal frame with the Jacobians, re-orthonormalise (Gram-Schmidt or Householder QR) every step or every few steps, and average the logarithms of the diagonal of R; for the Henon map (a = 1.4, b = 0.3) 4e5 steps give 0.41993 and -1.62391, whose sum equals ln(0.3) = -1.20397 to 1e-8 (an exact identity of the method since the product of the diagonals is the determinant), while the individual values carry a statistical error of order 1e-3
Statistical error of exponents and averages: Birkhoff averages of a Holder observable over n steps of a map with exponential mixing have a Gaussian error of size sigma/sqrt(n) (central limit theorem), so 1e-3 accuracy needs about 1e6 steps; the finite-time Lyapunov exponent has the same rate, and at maps with a neutral fixed point (Pomeau-Manneville) convergence is slower than 1/sqrt(n)
Dimension estimates: box counting and Grassberger-Procaccia correlation integrals need exponentially many points in the dimension (about 10**(D/2) points for D dimensions); the Kaplan-Yorke formula from computed exponents (0.4199, -1.6239) gives 1.2586 for the Henon attractor with no extra data
Efficient bifurcation diagrams: sweep the parameter in small steps using the previous attracting orbit as the starting point (warm start), discard a transient of fixed length, and plot the next m iterates; near a flip bifurcation the transient needs about 1/abs(log abs(multiplier)) steps which diverges like 1/(r - r_c) (critical slowing down), so use fixed-point and cycle continuation near bifurcation values
All periodic points of polynomial maps by algebra: the points of exact period p of a quadratic map solve the Gleason-type polynomial of degree 2**p minus lower periods; for the parameter polynomials (0 of exact period n) the degrees are 1, 1, 3, 6, 15, 27, 63 and Sturm counts give the real roots, 1, 1, 1, 2, 3, 5, 9, so the parameter values of all superstable windows are isolated with certified intervals
Topological entropy from Markov partitions: for a piecewise monotone map with a finite Markov partition the entropy is ln of the spectral radius of the 0-1 transition matrix; for maps without a finite partition use the lap-number growth (the number of laps of f**n, Misiurewicz-Szlenk) computed exactly, for the full logistic map 2**n laps and entropy ln 2
Basin boundaries by straddling: bisect between two initial conditions that go to different attractors (saddle-straddle, Nusse-Yorke), keeping the pair straddling; the limiting points lie on the chaotic saddle of the basin boundary, and the method works without any knowledge of the boundary

Invariant measures, transfer operators and Ulam-type methods:

Ulam's method: partition the phase space into cells I_1..I_n and set P_ij = m(I_i intersect f**(-1)(I_j))/m(I_i); the stationary vector of the stochastic matrix P approximates the invariant density in cell masses; for piecewise C**2 expanding interval maps the approximations converge to the acim (Li 1976) with L**1 error O(log n/n) (Murray)
Ulam error for the logistic map at r = 4: the density 1/(pi*sqrt(x*(1 - x))) is unbounded and the L**1 error of the cell masses decays slowly (measured 0.174, 0.141, 0.100, 0.080 for n = 25, 50, 100, 200 cells), roughly n**(-1/2), so non-uniform cells (equal arcsine mass) or a change of variables to the tent map are advisable
Computing the Ulam matrix exactly: for a piecewise monotone map the entries are lengths of intervals obtained from the inverse branches (for the logistic map x = (1 -+ sqrt(1 - y))/2), so no sampling error arises; for general maps use many sample points per cell (Monte Carlo) with error O(1/sqrt(samples per cell))
Higher-order Galerkin and collocation for transfer operators: for analytic expanding maps the transfer operator is nuclear on analytic functions and Fourier or Chebyshev collocation converges exponentially in the number of basis functions (Baladi; Bandtlow-Jenkinson), with eigenvalue bounds that are rigorous when computed with interval arithmetic
Set-oriented methods (GAIO, Dellnitz-Junge): subdivision algorithms enclose attractors and invariant manifolds by boxes; the second eigenvector of the transition matrix identifies almost invariant sets; the discretisation is equivalent to adding noise of the cell size
Extended dynamic mode decomposition: fit the Koopman operator on a dictionary of observables by least squares from data pairs (x_k, f(x_k)); in the limit of infinite data and a complete dictionary the approximation converges to the Galerkin projection of the Koopman (adjoint of the transfer) operator (Korda-Mezic), and its eigenvalues estimate the Ruelle-Pollicott resonances
Spectral gap and mixing rate: the second eigenvalue of the (rigorously discretised) transfer operator gives the exponential decay rate of correlations; for the doubling map the nontrivial spectrum on bounded variation functions is 1/2**k, and the Ulam matrix of 2**m cells has eigenvalue 1 and 0 only (the Ulam discretisation destroys the decay-rate information), so compare with finer cells or higher-order methods
Keller-Liverani perturbation: if the transfer operator has a spectral gap on a Banach space of bounded variation or Lipschitz functions, small perturbations (Ulam discretisation, noise, rounding) change the invariant density by an amount controlled by the perturbation size measured in a weak norm; this justifies computed invariant densities and gives rigorous error bounds when the gap is quantified
Noise-regularised computation: replacing the map by a Markov chain x -> f(x) + epsilon*xi converts the deterministic transfer operator into a compact integral operator whose eigenvectors are smooth; discretising it (Nystrom or Galerkin) gives an invariant density whose error decomposes into the noise bias (order epsilon in weak norms) plus the discretisation error


Periodic orbits, continuation and bifurcation computation for maps:

Bifurcation points by augmented Newton: a flip of a p-cycle of a one-dimensional map is the solution (x,r) of f_r**p(x) - x = 0 and (f_r**p)'(x) + 1 = 0, solved by Newton in two variables (Jacobian by differentiation or central differences); for the logistic map the flips r = 1 + sqrt(6) = 3.4494897428, 3.5440903596, 3.5644072661 (periods 2, 4, 8) are obtained to 1e-12 from the starting guesses 3.4495, 3.5441, 3.5644, and the saddle-nodes use (f**p)' = 1 (r = 1 + sqrt(8), 3.9601018827, 3.7381723753)
Test functions for fixed points in n dimensions: fold when det(I - A) changes sign, flip when det(I + A) changes sign, Neimark-Sacker when the bialternate product prod_(i<j)(lambda_i*lambda_j - 1) changes sign with a complex pair on the unit circle; a sign change is localised by secant or bisection and the type is confirmed by the eigenvalues
Pseudo-arclength continuation of fixed points: follow F(x,mu) = f(x,mu) - x = 0 in the (x,mu) plane with a tangent predictor of length s and a Newton corrector constrained orthogonally to the tangent; the method passes through folds (where natural continuation in mu fails) at cost O(n**3) per step for dense Jacobians
Branch switching at a flip: start the continuation of the doubled cycle from f**2(x) = x with the initial guess x* + epsilon*v, v the eigenvector for the multiplier -1, then follow the new branch; the criticality is read from the sign of 2*f''' + 3*f''**2 at x* in one dimension (positive means a stable 2-cycle for r beyond the flip)
Feigenbaum extrapolation of the accumulation point: from superstable parameters R_k the estimate R_k + (R_k - R_(k-1))/(delta - 1) with delta = 4.6692016091 gives r_infinity = 3.5699456719 with errors 2.1e-5, 6.0e-7, 3.9e-8 for k = 3, 4, 5, i.e. about one digit gained per doubling; for a different order of the maximum use the corresponding delta
Superstable parameters by Newton: R_k solves f_R**(2**k)(c) = c at the critical point c = 1/2; with Decimal arithmetic the values 3.2360679775 (k = 1), 3.4985616993, 3.5546408628, 3.5666673799, 3.5692435316 are obtained and the ratios (R_k - R_(k-1))/(R_(k+1) - R_k) = 4.709, 4.681, 4.663, 4.668 converge to delta
Window detection with kneading order: the superstable parameters of periodic windows appear in the order of their kneading sequences (Metropolis-Stein-Stein universal sequence), so bisection on the sign of f_r**p(c) - c between two known superstable parameters isolates every window of period p; the real roots of the parameter polynomial of degree 2**(p-1) are counted by Sturm sequences
Stabilising transformations for unstable cycles: the iteration x -> x + beta*C*(f**p(x) - x) with a fixed orthogonal matrix C and a small step beta converges to a periodic point of f**p whatever the stability type (Schmelcher-Diakonos, Davidchack-Lai); this finds all low-period orbits of a chaotic map without Jacobians
Multiple shooting for long periods: treat all p points z_0..z_(p-1) as unknowns with the equations f(z_i) = z_(i+1) (cyclic), which gives a Newton matrix whose diagonal blocks are Df(z_i) and whose conditioning does not grow like the product of the multipliers; use it when abs((f**p)') is huge, where a single-shooting Newton step suffers cancellation of relative size u*abs((f**p)')
Invariant circles at Neimark-Sacker: parametrise the circle by Fourier series x(theta) with the rotation number as an unknown and solve f(x(theta)) = x(theta + rotation) by Newton in the Fourier coefficients (or by torus continuation); the method follows the circle through mode locking in the Arnold tongues, where it is replaced by the periodic orbit
Distance estimation for the Mandelbrot set: iterate z_(n+1) = z_n**2 + c with the derivative z_n' = 2*z_n*z_(n-1)' + 1 until abs(z_n) > 2 (escape radius for abs(c) <= 2), then the distance from c to the set is bracketed by abs(z_n)*ln(abs(z_n))/(2*abs(z_n')) and 2 times it (Koebe one-quarter theorem), which resolves thin filaments that pixel escape counts miss
Hyperbolic components by Newton: the centre of a period-n component is the root of the Gleason polynomial (z_n(c) = 0), found by Newton's method on c with the derivative recursion and the roots of lower period deflated; the number of centres is 1, 1, 3, 6, 15, 27, 63, 120, 252, 495 for n = 1..10

Stability-preserving discretisation and the recurrences of ODE solvers:

Strong-stability-preserving Runge-Kutta: SSPRK(3,3) of Shu and Osher is u1 = u + h*L(u), u2 = (3/4)*u + (1/4)*(u1 + h*L(u1)), u_new = (1/3)*u + (2/3)*(u2 + h*L(u2)); every stage is a convex combination of forward Euler steps, so any norm bounded by forward Euler under h <= h_FE is bounded under the same step (CFL coefficient 1); its stability function equals 1 + z + z**2/2 + z**3/6 (checked)
Optimal SSP coefficients: explicit methods with s stages of order 2 have SSP coefficient s - 1 (Heun for s = 2: 1), of order 3 with n**2 stages n**2 - n (Ketcheson), order 4 with 5 stages 1.508 (Spiteri-Ruuth) and with 10 stages 6; no explicit SSP Runge-Kutta method of order above 4 with positive coefficients exists (Ruuth-Spiteri)
Preservation of quadratic invariants: a Runge-Kutta method preserves all quadratic invariants of an ODE iff the matrix M = diag(b)*A + A**T*diag(b) - b*b**T vanishes (Cooper); the Gauss-Legendre methods satisfy M = 0 (checked for the two-stage method), the implicit midpoint and Stoermer-Verlet recurrences preserve x_n**2 + x_(n+1)**2 - (2 - (h*omega)**2)*x_n*x_(n+1) exactly
Algebraic stability and G-stability: algebraically stable Runge-Kutta methods (b_i >= 0, M positive semidefinite: Gauss, Radau IIA, Lobatto IIIC) give contractivity for dissipative problems for every step size; the multistep analogue is G-stability (Dahlquist), satisfied by BDF2, whose G matrix on (y_n, y_(n+1)) is [[1/4, -1/2],[-1/2, 5/4]] (the defect is exactly (y_(n+2) - 2*y_(n+1) + y_n)**2/4, a rank-one positive semidefinite form), and equivalent to A-stability for one-leg methods
Positivity preserving schemes: the modified Patankar-Runge-Kutta methods (Burchard-Deleersnijder-Meister, Kopecz-Meister) keep production-destruction systems positive and conservative for every step size, of order 2 and 3, at the price of solving a linear system per stage; explicit Euler preserves positivity only for h*L <= 1
Exponential integrators: for y' = lambda*y + N(y) the exponential Euler step y_(n+1) = e**(h*lambda)*y_n + h*phi_1(h*lambda)*N(y_n) is exact when N is constant and unconditionally stable for the linear part; the Cox-Matthews ETD-RK4 formulas suffer cancellation in phi_k(z) for small abs(z) and are stabilised by evaluating the phi functions by contour integrals (Kassam-Trefethen) or by Pade approximants with scaling and squaring
Nonstandard exact schemes: choose the denominator function phi(h) = (e**(lambda*h) - 1)/lambda for linear terms and nonlocal discretisations of nonlinear terms so that equilibria, their stability and positivity are preserved for every h (Mickens); the logistic ODE scheme y_(n+1) = e**h*y_n/(1 + (e**h - 1)*y_n) is exact at the grid points
Step-size restrictions as bifurcation thresholds: for forward Euler on y' = y*(1 - y) the thresholds h = 2 (flip), sqrt(6) = 2.4495 (second flip) and about 2.5699 (chaos onset) follow from the logistic-map values r - 1 = h; an adaptive step controller must keep h below the first flip even if the local error estimate is small, since a stable 2-cycle has tiny local error
Dahlquist barrier consequences in practice: an A-stable multistep method has order at most 2, so stiff high-order integration uses A(alpha)-stable BDF up to order 5 (alpha = 51.84 degrees), L-stable implicit Runge-Kutta (Radau IIA of order 2s - 1) or Rosenbrock/W methods; the step size is limited by the angle alpha when the Jacobian has eigenvalues near the imaginary axis
Symplectic and variational integrators: use the discrete variational catalog C07 for long-time Hamiltonian maps; their recurrences conserve a nearby Hamiltonian over times exponentially long in 1/h (backward error analysis), which no non-symplectic recurrence of the same order does

Certification, error control and software-independent routines:

Two-precision comparison: compute the recurrence with p and 2p bits (or digits) and report the number of agreeing digits; for the logistic map at r = 4 the agreement length is p/log10(2) - 8 steps, so a mismatch before this length indicates a bug and a match beyond it is impossible
Ball and interval arithmetic for recurrences: run the recurrence in ball arithmetic so that the radius growth reports instability automatically (for the forward recurrence of J_n(1) the radius exceeds the value by n = 10, matching the observed loss of all digits), and use it to certify a Miller or Olver computation
Modular spot checks for exact sequences: verify an exact value x_N computed by binary splitting by recomputing it modulo several 61-bit primes with Bostan-Mori or the sublinear method and comparing residues; probability of an undetected error about 2**(-61*number of primes)
Invariant checks: the Casoratian of a computed pair of solutions must follow the Abel formula (constant 2/(pi*x) for J and Y), normalisation sums such as J_0 + 2*sum J_(2m) = 1 must hold to the tolerance, and for linear recurrences with constant coefficients the power sums p_n and the Newton-Girard identities provide independent checks
Condition number of the solution map: the solution of a linear recurrence with forcing is x = G * f (convolution with the impulse response), so the absolute condition number in the maximum norm is sum_(n) abs(G_n) over the horizon; it equals 1/(1 - rho) for a stable scalar recurrence with root rho and grows like rho**N for an unstable one
Software-independent routines: tridiagonal elimination with partial pivoting (LAPACK gtsv), Levinson-Durbin recursions for Toeplitz systems, Miller or Olver backward recurrences for Bessel-type function tables (as in Cody's and Amos's packages), Clenshaw summation for orthogonal-polynomial series, Golub-Welsch for quadrature nodes and Bostan-Mori for huge C-finite indices are the standard kernels; every fast path is paired with a residual check of the original recurrence

Counterexamples and failure cases:

Forward recurrence of a minimal solution: J_n(1) from double-precision J_0(1), J_1(1) by J_(n+1) = 2*n*J_n - J_(n-1) has relative error 6e-11 at n = 5, 27 (no correct digit) at n = 10 and 6e6 at n = 12; the integral y_n = integral x**n*e**(x - 1) dx by y_n = 1 - n*y_(n-1) gives -0.0295 instead of 0.0501 at n = 18; 3**(-n) by x_(n+1) = (10/3)*x_n - x_(n-1) has relative error 105 at n = 20
Miller with a start index that is too small: N - 2 below the verified minimal starts (12, 22, 32, 48, 88, 148 for x = 1, 5, 10, 20, 50, 100) leaves errors above 1e-15
Prony with noise: the Hankel conditioning 1.6e10 at k = 4 (clustered real roots) and 3.0e15 at k = 6 means that double precision cannot separate more than about 5 clustered exponentials; use the matrix pencil with truncated SVD and oversampling, or exact arithmetic
Interval arithmetic on chaotic orbits: factor 4 per step growth of naive enclosures (width 1 after 26 steps for the logistic map), so naive interval tracking certifies only about 26 steps while the exact image certifies 51 and a double precision orbit is itself correct for only 43
Ulam's method outside its hypotheses: for maps with a neutral fixed point (Pomeau-Manneville with z >= 1) there is no finite invariant density and Ulam vectors concentrate at the fixed point as the mesh is refined; for the logistic map the unbounded density gives only slow convergence (about n**(-1/2))
Single-precision pseudo-periodicity: emulated float32 orbits of the logistic map at r = 4 are periodic with period 4344 or 836, a purely computational artefact (the true system has no periodic attractor), which corrupts long-time averages computed from a single orbit
Tridiagonal elimination without pivoting: breaks down for [[0,1],[1,0]] and loses 1/eps in growth for [[eps,1],[1,1]]; the Levinson recursion likewise breaks down at a singular leading minor of a non-positive-definite Toeplitz matrix (needs look-ahead)
Richardson extrapolation on a wrong basis: extrapolating ratios in powers of 1/n when the true correction contains n**(-1/2) terms stalls at the neglected term's size, the 5.5e-12 level obtained for Apery ratios would not be reached for a sequence with a half-integer exponent expansion
Berlekamp-Massey over floating point: rank decisions on Hankel matrices of floating point data are unreliable beyond order about 6 (condition numbers 1e15), so linear complexity must be computed exactly over Q or modulo a prime
Continuation at degenerate points: pseudo-arclength continuation follows a fold smoothly but fails at cusp, Bogdanov-Takens or strong-resonance points (1:1, 1:2, 1:3, 1:4 of Neimark-Sacker) where the test functions vanish simultaneously and the branching is not generic
Binary splitting memory blow-up: the product tree stores integers of total size O(n log n) bits and the top-level multiplications dominate; unbalanced splitting or non-reduced fractions (common factors of P and Q) increase the cost, and truncation to the working precision at the top levels (Brent-Zimmermann) is needed for sums that converge geometrically

