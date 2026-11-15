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
| x_(n+2) + x_n = cos(n*pi/2) | resonance with roots +-i: particular solution (n/2)*sin(n*pi/2) up to a homogeneous term... (verified form n*(A*cos(n*pi/2) + B*sin(n*pi/2))) with A = 0, B = 1/2 |
| x_(n+2) - x_(n+1) - x_n = 1 | particular solution -1; general solution C_1*phi**n + C_2*psi**n - 1 |
| x_(n+2) - x_(n+1) - x_n = n | particular solution -n - 3 |

Annihilator rule: (E - a)**(d+1) annihilates n**j*a**n for j <= d, and E**2 - 2*r*cos(phi)*E + r**2 annihilates r**n*cos(n*phi) and r**n*sin(n*phi); applying the annihilator of f_n to p(E)x = f_n gives a homogeneous equation whose characteristic roots determine the form of every solution
Annihilator for polynomials: (E - 1)**(d+1) = Delta**(d+1) annihilates every polynomial sequence of degree at most d, so a polynomial right-hand side of degree d is annihilated after d+1 differences
Annihilator composition: if A(E) annihilates f_n then every solution of p(E)x = f_n solves A(E)p(E)x = 0; the particular solution is found among the roots of A(E)p(E) that are not roots of p
Variation of parameters, order two: for x_(n+2) + p_n*x_(n+1) + q_n*x_n = f_n with fundamental solutions u,v and Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n, the solution with x_0 = x_1 = 0 is x_n = sum_(j=0..n-1) K(n,j)*f_j with Cauchy function K(n,j) = (u_(j+1)*v_n - v_(j+1)*u_n)/W_(j+1)
Variation of parameters (constants as sequences): x_n = c_1(n)*u_n + c_2(n)*v_n with Delta c_1(n) = -v_(n+1)*f_n/W_(n+1) and Delta c_2(n) = u_(n+1)*f_n/W_(n+1)
Constant-coefficient variation of parameters: the solution with zero initial values of x_(n+k) + c_(k-1)*x_(n+k-1) + ... + c_0*x_n = f_n is x_n = sum_(j=0..n-k) G_(n-1-j)*f_j for n >= k (G the impulse response; discrete convolution of G with f)
General solution: x_n = (homogeneous solution fixed by the initial data) + (zero-initial solution of the forced equation), and the forced response is the convolution of the impulse response with the forcing
Forced response for geometric forcing: for f_n = a**n with a not a root, the particular solution a**n/p(a); for a a root of multiplicity m it is n**m/m!-type: C*n**m*a**(n-m) with C = 1/p**(m)(a)*m!... as p(lambda) = (lambda-a)**m*q(lambda) gives x_n = binomial(n,m)*a**(n-m)/q(a)

Casoratian, Abel identity and Liouville formula:

Casoratian definition: for k sequences x^1,...,x^k the Casoratian (discrete Wronskian) is C_n = det[x^i_(n+j-1)]_(i,j=1..k)
Abel-Liouville formula: if x^1..x^k solve x_(n+k) + p_1(n)*x_(n+k-1) + ... + p_k(n)*x_n = 0 then C_(n+1) = (-1)**k*p_k(n)*C_n, so C_n = C_0*prod_(j=0..n-1) (-1)**k*p_k(j)
Abel identity, order two: for x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 the Casoratian W_n = u_n*v_(n+1) - u_(n+1)*v_n satisfies W_(n+1) = q_n*W_n
Independence criterion: k solutions are linearly independent iff C_n != 0 for one n; if p_k(n) != 0 for all n then C_n is either nonzero for all n or zero for all n
Matrix Liouville formula: for X_(n+1) = A_n*X_n the determinant of a fundamental matrix satisfies det Phi_(n+1) = det(A_n)*det Phi_n, so det Phi_n = prod_(j<n) det A_j * det Phi_0
Constant coefficients: for solutions lambda_j**n of the distinct-root equation C_n = (prod_j lambda_j)**n*prod_(i<j)(lambda_j - lambda_i) = ((-1)**k*c_0)**n*Vandermonde(lambda)
Casoratian and the Cauchy function: K(n,j) for order k is the ratio of the Casoratian with the last row evaluated at n to the Casoratian at j+1, recovering the order-two formula above
Reduction of order (order two): if u is a nonvanishing solution of x_(n+2) + p_n*x_(n+1) + q_n*x_n = 0 then a second solution is v_n = u_n*sum_(j=0..n-1) W_j/(u_j*u_(j+1)) with W_(j+1) = q_j*W_j, W_0 = 1 (sequence quotient v_n/u_n satisfies Delta(v_n/u_n) = W_n/(u_n*u_(n+1)))
Wronskian-Casoratian relation (continuous limit): sampling a continuous solution at the nodes t_n = n*h makes the Casoratian approach h**(k(k-1)/2) times the Wronskian as h -> 0

Periodic coefficients and Floquet theory:

Periodic first-order equation: x_(n+1) = a_n*x_n with a_(n+N) = a_n has x_(n+N) = M*x_n, M = prod_(j=0..N-1) a_j (monodromy); x_n -> 0 iff abs(M) < 1
Monodromy matrix: for X_(n+1) = A_n*X_n with A_(n+N) = A_n the fundamental matrix satisfies Phi_(n+N) = Phi_n*M with M = A_(N-1)*...*A_1*A_0
Floquet multipliers: the eigenvalues of M; the periodic system is asymptotically stable iff all multipliers have modulus < 1, stable iff modulus <= 1 and multipliers on the unit circle are semisimple
Floquet decomposition: if M is invertible there is an N-periodic matrix P_n and a matrix B with M = B**N such that Phi_n = P_n*B**n (every solution is a periodic matrix times a constant-coefficient power)
Hill/Jacobi periodic equation: x_(n+1) + x_(n-1) = (E - V_n)*x_n with V_(n+N) = V_n has monodromy M of determinant 1; solutions are bounded iff abs(tr M(E)) <= 2 and the spectrum is a union of at most N bands
Discriminant of the periodic Jacobi operator: tr M(E) is a polynomial of degree N in E with leading coefficient 1 (for off-diagonal coefficients 1); the band edges are the solutions of tr M(E) = +-2
Kronecker-type multiplier criterion for a scalar equation of order k with N-periodic coefficients: the product of all multipliers equals (-1)**(kN)*prod_(j=0..N-1) p_k(j)

