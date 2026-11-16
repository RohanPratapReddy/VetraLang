Scope: Exhaustive catalog of Hankel (Fourier-Bessel) transforms for cylindrical and radially symmetric problems: order-nu definition, symmetric and asymmetric normalizations, inversion and Plancherel theorems, relation to 2D/3D/nD radial Fourier transforms (Fourier-Hankel decomposition, Bochner, Abel-Fourier-Hankel cycle), the cases nu = 0, 1/2, 3/2, 1 and half-integer reductions to sine/cosine transforms, operational rules (linearity, scaling, order shift and Bessel operator, Parseval, convolution/Hankel product, generalized translation, moments, large-k asymptotics, Riemann-Lebesgue, Mellin multiplier), a numerically checked pair table for orders 0, 1 and nu (disks and rings, Gaussians, exponentials, Yukawa, Laguerre-Gauss, Bessel-Gauss, Sonine and Weber-Schafheitlin integrals, jinc/Airy, Matern, power functions), discrete and fast algorithms (DHT, QDHT, Siegman/Talman/FFTLog, Ogata and Longman quadrature, Fourier-Bessel and Dini series, finite Hankel transform), related index transforms (Hankel-Clifford, Kontorovich-Lebedev, Mehler-Fock, Weber, Meijer, modified and generalized Hankel transforms, Hankel transform of distributions), applications (axisymmetric Laplace/heat/wave/Helmholtz PDEs, Sommerfeld/Weyl identities, Fresnel and Fraunhofer diffraction, optical transfer function, Bessel and Gaussian beams, acoustics, seismology, electrostatics, radial kernels and rotation-invariant ML layers), and disambiguation of Hankel functions, Hankel matrices and Hankel contours.

Forward & Inverse Hankel Transform (Symmetric, nu >= -1/2): H_nu{f}(k) = F_nu(k) = int_(0..inf) f(r) * J_nu(k*r) * r dr; inverse is identical H_nu^(-1) = H_nu (self-reciprocal involution)
Asymmetric Convention Variant: some texts define H_nu_asym{f}(k) = int_(0..inf) f(r)*J_nu(k*r)*sqrt(k*r) dr (symmetric unitary in L**2(0,inf) with dr)
2D Radial Fourier Equivalence (nu = 0): for f(x, y) = f(r), 2D Fourier F_2{f}(k) = 2*pi * H_0{f}(k); inverse = (1/(2*pi)) * H_0{F_2}
nD Radial Fourier Equivalence: for f(r) in R**n, F_n{f}(k) = (2*pi)**(n/2) * k**(1 - n/2) * H_(n/2 - 1){r**(n/2 - 1) * f(r)}(k)
Linearity: H_nu{a*f + b*g}(k) = a*F_nu(k) + b*G_nu(k)
Scaling Property (a > 0): H_nu{f(a*r)}(k) = (1 / a**2) * F_nu(k / a)
Bessel Differential Operator Rule: H_nu{(1/r)*d/dr(r*df/dr) - (nu**2/r**2)*f}(k) = -k**2 * F_nu(k)
Derivative-Shift Recurrences: H_nu{r**(nu-1)*d/dr(r**(1-nu)*f)} = -k*H_(nu-1){f}; H_nu{r**(-nu-1)*d/dr(r**(nu+1)*f)} = k*H_(nu+1){f}
Parseval-Hankel Theorem: int_(0..inf) f(r)*conj(g(r))*r dr = int_(0..inf) F_nu(k)*conj(G_nu(k))*k dk
Hankel Convolution (Generalized Translation): H_0{f *_H g}(k) = 2*pi * F_0(k) * G_0(k) via radial averaging operator T_r


Hankel Transform Pairs Table:

| radial function f(r) (r >= 0, order nu) | Hankel transform H_nu{f}(k) |
|---|---|
| **Impulses, Algebraic & Power Laws** | |
| Radial delta delta(r - r_0) / r (r_0 > 0) | J_nu(k * r_0) (for r_0 -> 0+, nu=0 gives 1) |
| Step disk H(a - r) (nu = 0) | (a / k) * J_1(a * k) (Airy diffraction amplitude) |
| Truncated power r**nu * H(a - r) | a**(nu + 1) * J_(nu + 1)(a * k) / k |
| Parabolic disk (a**2 - r**2)**mu * H(a - r) (Re(mu) > -1, nu=0) | 2**mu * Gamma(mu + 1) * a**(mu + 1) * J_(mu + 1)(a*k) / k**(mu + 1) |
| Reciprocal 1 / r (nu = 0) | 1 / k (self-reciprocal!) |
| Power r**(mu - 1) (-nu - 1 < Re(mu) < 1/2) | 2**mu * Gamma((nu + mu + 1)/2) / (k**(mu + 1) * Gamma((nu - mu + 1)/2)) |
| **Exponentials, Gaussians & Yukawa/Poisson Kernels** | |
| Gaussian e**(-a * r**2) (nu = 0, Re(a) > 0) | (1 / (2*a)) * e**(-k**2 / (4*a)) |
| Weighted Gaussian r**nu * e**(-a * r**2) (Re(a) > 0) | (k**nu / (2*a)**(nu + 1)) * e**(-k**2 / (4*a)) |
| Exponential e**(-a * r) (nu = 0, a > 0) | a / (k**2 + a**2)**(3/2) |
| Screened Coulomb / Yukawa e**(-a * r) / r (nu = 0, a > 0) | 1 / sqrt(k**2 + a**2) |
| Inverse-square-root kernel (r**2 + a**2)**(-1/2) (nu = 0, a > 0, conditionally convergent) | e**(-a * k) / k |
| (r**2 + a**2)**(-1) (nu = 0, a > 0) | K_0(a * k) (modified Bessel of 2nd kind) |
| **Trigonometric & Bessel Pairs** | |
| sin(a * r) / r (nu = 0, a > 0) | H(a - k) / sqrt(a**2 - k**2) |
| cos(a * r) / r (nu = 0, a > 0) | H(k - a) / sqrt(k**2 - a**2) |
| J_0(a * r) (nu = 0, a > 0) | delta(k - a) / k |

==================== CYLINDRICAL BVPS, OPTICS/DIFFRACTION, SOMMERFELD IDENTITIES & FINITE/DISCRETE HANKEL ====================

Advanced Hankel & BVP Theorems:

Cylindrical Axisymmetric PDE Reduction: H_0 converts (d^2/dr^2 + (1/r)*d/dr + d^2/dz^2)u = 0 into ODE U_zz - k**2 * U = 0
Sommerfeld Identity (Layered Media Green's Function): e**(i*k_0*R)/R = int_(0..inf) (k / sqrt(k**2 - k_0**2)) * J_0(k*rho) * e**(-sqrt(k**2 - k_0**2)*abs(z)) dk (R = sqrt(rho**2+z**2))
Finite Hankel Transform on [0, R]: H_(nu,fin){f}(j_(nu,m)) = int_(0..R) f(r)*J_nu(j_(nu,m)*r/R)*r dr (Dirichlet zeros J_nu(j_(nu,m)) = 0)
Quasi-Discrete Hankel Transform (QDHT): symmetric transform matrix, exactly orthogonal only for nu = +-1/2 and approximately orthogonal otherwise T_(mn) = (2/(j_(nu,N+1)*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n))))) * J_nu(...)

Advanced Hankel Table:

| BVP / optics / discrete Hankel structure | formula / transform / condition |
|---|---|
| Axisymmetric Laplace in half-space z > 0, u(r,0)=g(r) | u(r, z) = int_(0..inf) G_0(k) * e**(-k*z) * J_0(k*r) * k dk |
| Axisymmetric Heat u_t = alpha*(u_rr + (1/r)*u_r) | U(k, t) = U_0(k) * e**(-alpha * k**2 * t) |
| Fraunhofer diffraction by circular aperture radius a | intensity I(theta) ~ (2*J_1(k*a*sin theta) / (k*a*sin theta))**2 (Airy disk) |
| Finite Hankel inversion (Dirichlet u(R) = 0) | f(r) = (2 / R**2) * sum_(m=1..inf) F_m * J_nu(j_(nu,m)*r/R) / (J_(nu+1)(j_(nu,m)))**2 |
| Finite Hankel Neumann/Robin boundary condition | eigenvalues k_m satisfy k_m*R*J'_nu(k_m*R) + h*R*J_nu(k_m*R) = 0 (Dini series) |

==================== CONVENTIONS, INVERSION THEOREMS AND THE FOURIER-HANKEL-ABEL CYCLE ====================

Hankel Transform of Order nu (Standard Kernel): H_nu{f}(k) = F_nu(k) = int_(0..inf) f(r)*J_nu(k*r)*r dr (weight r dr, J_nu Bessel function of the first kind, order nu > -1); the inverse transform has the identical form f(r) = int_(0..inf) F_nu(k)*J_nu(k*r)*k dk
Inversion Theorem (Hankel's Repeated Integral): nu >= -1/2, f piecewise smooth on (0, inf) with int_(0..inf) abs(f(r))*sqrt(r) dr < inf => (f(r+) + f(r-))/2 = int_(0..inf) k*J_nu(k*r) dk int_(0..inf) f(s)*J_nu(k*s)*s ds (equals f(r) at continuity points)
Plancherel Theorem: H_nu is a unitary involution on L**2((0, inf), r dr) (nu > -1): int abs(f)**2 r dr = int abs(F_nu)**2 k dk and H_nu**2 = I; the spectrum is {+1, -1}
Hankel Transform Existence: f in L**1((0, inf), r dr) and nu >= 0 => F_nu is bounded, continuous, F_nu(k) tends to 0 as k tends to inf (Riemann-Lebesgue for Hankel), and F_nu(0) = int f r dr for nu = 0 and 0 for nu > 0
Asymmetric (Unitary on L**2(dr)) Convention: tilde H_nu{g}(k) = int_(0..inf) g(r)*J_nu(k*r)*sqrt(k*r) dr, related to the standard one by g(r) = sqrt(r)*f(r), G(k) = sqrt(k)*F_nu(k); self-inverse on L**2((0, inf), dr)
Frequency Convention (Cycles, Order 0): F(rho) = 2*pi * int_(0..inf) f(r)*J_0(2*pi*rho*r)*r dr is the 2D Fourier transform in ordinary frequency rho = k/(2*pi); its inverse has the same form (self-reciprocal)
Radial Fourier Convention (2D Angular Frequency): F_2{f}(k) = int_(R**2) f(abs(x))*e**(-i*k.x) dx = 2*pi * H_0{f}(k) and the inverse is f(r) = (1/(2*pi)) * H_0{F_2}(r) (since the 2D inverse has measure dk/(2*pi)**2)
Jacobi-Anger Expansion: e**(i*k*r*cos(theta)) = sum_(n in Z) i**n*J_n(k*r)*e**(i*n*theta); source of the Hankel kernels in the 2D Fourier transform
Fourier-Hankel Decomposition in 2D: F_2{f(r)*e**(i*n*theta)}(k, phi) = 2*pi*(-i)**n * e**(i*n*phi) * H_n{f}(k); orders are the angular harmonics n
Fourier-Hankel Decomposition in R**d (Bochner): F_d{f(r)*Y_l(omega)}(k, hat k) = (2*pi)**(d/2) * (-i)**l * k**(1 - d/2) * H_(l + d/2 - 1){r**(d/2 - 1) * f}(k) * Y_l(hat k) (Y_l spherical harmonic of degree l)
Radial Fourier Transform in R**d: F_d{f}(k) = (2*pi)**(d/2) * k**(1 - d/2) * H_(d/2 - 1){r**(d/2 - 1) * f}(k) (d = 2: order 0; d = 3: order 1/2; d = 1: order -1/2)
Dimension Shifting Identity: F_(d+2){f}(k) = -(2*pi/k) * d/dk F_d{f}(k) for radial f (raising the dimension by 2 acts by -(2*pi/k) d/dk on the radial Fourier transform)
Abel Transform: (A f)(x) = 2 * int_(x..inf) f(r)*r dr/sqrt(r**2 - x**2) = int_(-inf..inf) f(sqrt(x**2 + y**2)) dy (line integral of a radial function); inverse f(r) = -(1/pi) * int_(r..inf) (Af)'(x) dx/sqrt(x**2 - r**2)
Abel-Fourier-Hankel Cycle (Projection-Slice): F_1{A f}(k) = F_2{f}(k) = 2*pi * H_0{f}(k), i.e. H_0 = (1/(2*pi)) * F_1 o A (Abel transform, then 1D Fourier transform) and A = 2*pi * F_1**(-1) o H_0; the three transforms A, F_1, H_0 close a cycle
Abel Transform Pairs: A{e**(-a*r**2)}(x) = sqrt(pi/a)*e**(-a*x**2); A{H(1 - r)}(x) = 2*sqrt(1 - x**2)*H(1 - abs(x)); A{(1 - r**2)**mu * H(1 - r)}(x) = sqrt(pi)*Gamma(mu + 1)/Gamma(mu + 3/2) * (1 - x**2)**(mu + 1/2) * H(1 - abs(x))
Hankel Transform via Abel and FFT (Candel): compute A f by a single integral per x (or by quadrature in x = sqrt(r**2 - s**2)), then a 1D FFT; H_0 f(k) = (1/2pi) * (FFT of A f)(k), cost O(N log N) after the Abel step
Order Shift by Bessel Recurrences: H_nu{f/r}(k) = (k/(2*nu)) * (H_(nu-1){f}(k) + H_(nu+1){f}(k)) for nu != 0, and H_nu{f'}(k) = (k/(2*nu)) * ((nu - 1)*H_(nu+1){f}(k) - (nu + 1)*H_(nu-1){f}(k)) (boundary terms vanish)
Differentiation in k (Raise and Lower Order): H_(nu+1){r*f}(k) = -k**nu * d/dk (k**(-nu) * F_nu(k)) and H_(nu-1){r*f}(k) = k**(-nu) * d/dk (k**nu * F_nu(k))
Multiplication by r**2: H_nu{r**2*f}(k) = -(F_nu'' + F_nu'/k - nu**2*F_nu/k**2) = -(Bessel operator in k) applied to F_nu (dual to the differentiation rule)
Self-Reciprocal Functions: eigenfunctions of H_nu are r**nu*e**(-r**2/2)*L_n^(nu)(r**2) with eigenvalue (-1)**n (n = 0, 1, 2, ...); they form an orthogonal basis of L**2((0, inf), r dr) for nu > -1
Hankel Transform as a Mellin Multiplier: int_0^inf F_nu(k)*k**(s-1) dk = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * int_0^inf f(r)*r**(1-s) dr, i.e. M[F_nu](s) = M[J_nu](s) * M[f](2 - s) in a common strip
Mellin-Barnes Representation of the Hankel Transform: F_nu(k) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M[f](2 - s) * k**(-s) ds (Mellin inversion; closing left or right gives the series of F_nu at small and large k)
Small-k Expansion (Moments): F_nu(k) = sum_(m>=0) (-1)**m*(k/2)**(2*m + nu)/(m!*Gamma(m + nu + 1)) * int_0^inf f(r)*r**(2*m + nu + 1) dr (when all moments exist); the leading coefficient is the (nu + 1)-st moment
Large-k Asymptotics from Small-r Behavior: if f(r) ~ sum_n c_n*r**n as r -> 0+ (smooth elsewhere, decaying) then F_nu(k) ~ sum_n c_n * 2**(n+1)*Gamma((nu + n + 2)/2)/(Gamma((nu - n)/2)*k**(n+2)) (terms with (nu - n)/2 in {0, -1, -2, ...} vanish)
Large-k Decay of Smooth Radial Functions: for nu = 0, only odd powers c_n r**n (n odd) of f near r = 0 contribute, so f smooth and even at 0 (Schwartz as a 2D function) gives F_0 decaying faster than any power of k
Scaling Property: H_nu{f(a*r)}(k) = (1/a**2) * F_nu(k/a) (a > 0); equivalently H_nu{f(r/a)}(k) = a**2 * F_nu(a*k) (area scaling in 2D)
Parseval-Hankel Identity (Same Order): int_0^inf f(r)*conj(g(r))*r dr = int_0^inf F_nu(k)*conj(G_nu(k))*k dk (f, g in L**2(r dr))
Power Weight Parseval Variant: int_0^inf F_nu(k)*g(k)*k dk = int_0^inf f(r)*G_nu(r)*r dr (the transform can be moved from one side of a product to the other, valid when both sides converge)
Hankel Transform of Radial Derivative Operator: H_nu{(1/r) d/dr (r df/dr) - (nu**2/r**2) f}(k) = -k**2*F_nu(k) provided r*f*J_nu'(k*r) - r*f'*J_nu(k*r) -> 0 at r = 0 and r = inf; iterated: H_nu{Delta_nu**m f} = (-k**2)**m*F_nu
Radial Laplacian in R**d: Delta_d f = f'' + ((d - 1)/r) f' has radial Fourier symbol -k**2; in Hankel form with nu = d/2 - 1 and g = r**(d/2 - 1)*f: H_nu{g'' + g'/r - nu**2*g/r**2} = -k**2*G_nu
Fractional Laplacian by Hankel Multiplier: (-Delta)**s f has radial Hankel transform k**(2*s)*F_nu(k) (nu = d/2 - 1 after the r**(d/2-1) weighting); Riesz potentials I_alpha: k**(-alpha)
Generalized Translation (Delsarte) Operator: (T_y f)(x) = (Gamma(nu + 1)/(sqrt(pi)*Gamma(nu + 1/2))) * int_0^pi f(sqrt(x**2 + y**2 - 2*x*y*cos(t))) * sin(t)**(2*nu) dt (ordinary J_nu-normalized kernel j_nu(k*x)*j_nu(k*y)-product formula)
Bessel Product Formula (Gegenbauer Addition): j_nu(k*x)*j_nu(k*y) = (Gamma(nu + 1)/(sqrt(pi)*Gamma(nu + 1/2))) * int_0^pi j_nu(k*sqrt(x**2 + y**2 - 2*x*y*cos(t))) * sin(t)**(2*nu) dt with j_nu(z) = 2**nu*Gamma(nu + 1)*J_nu(z)/z**nu
Hankel Convolution (Hirschman, Cholewinski): with the normalized transform F~(k) = int f(r)*j_nu(k*r)*r**(2*nu + 1) dr the Hankel convolution (f # g)(x) = int_0^inf (T_x f)(y) g(y) y**(2*nu + 1) dy satisfies (f # g)~ = F~ * G~ (product theorem)
Radial 2D Convolution Theorem: for radial f, g on R**2, (f ** g)(x) = int f(abs(x - y)) g(abs(y)) dy is radial and H_0{f ** g}(k) = 2*pi * F_0(k)*G_0(k)
Radial 2D Product Theorem: H_0{f*g}(k) = (1/(2*pi)) * (F ** G)(k) (2D convolution of the radial transforms); example: H_0{(2*J_1(a*r)/(a*r))**2} = (1/(2*pi))*(2/a**2)**2 * (overlap area of two disks of radius a at center distance k)
Hankel Transform of Radial Delta at Origin: H_0{delta(r)/r}(k) = 1 (2D delta delta**2(x) = delta(r)/(2*pi*r)); H_nu{delta(r - a)/r}(k) = J_nu(a*k)
Hankel Transform of Distributions (Zemanian): H_nu extends to an isomorphism of the dual of the Zemanian test space H_nu (nu >= -1/2) by duality (H_nu f, phi) = (f, H_nu phi); tempered radial distributions in R**d correspond
Closure and Orthogonality Relations: int_0^inf J_nu(k*r)*J_nu(k'*r)*r dr = delta(k - k')/k and int_0^inf J_nu(k*r)*J_nu(k*r')*k dk = delta(r - r')/r (nu > -1)
Weber-Schafheitlin Discontinuous Integrals: int_0^inf J_(nu+1)(a*r)*J_nu(k*r) dr = k**nu/a**(nu+1) for k < a, 0 for k > a (nu > -1); int_0^inf J_(nu-1)(a*r)*J_nu(k*r) dr = a**(nu-1)/k**nu for k > a, 0 for k < a (nu > 0)
Weber's Discontinuous Integral: int_0^inf J_0(k*r)*sin(k*a)/k dk = pi/2 for r < a and arcsin(a/r) for r > a; int_0^inf J_0(k*r)*J_1(k*a) dk = 1/a for r < a, 1/(2*a) at r = a, 0 for r > a
Lipschitz-Hankel Integrals: int_0^inf e**(-k*z)*J_0(k*r) dk = 1/sqrt(r**2 + z**2) and int_0^inf e**(-k*z)*J_0(k*r)*k dk = z/(r**2 + z**2)**(3/2) (z > 0)
Sonine Integrals: int_0^a x**(nu+1)*(a**2 - x**2)**mu*J_nu(b*x) dx = 2**mu*Gamma(mu + 1)*a**(nu+mu+1)*J_(nu+mu+1)(a*b)/b**(mu+1) (nu > -1, mu > -1); int_0^inf x**(nu+1)*J_nu(b*x)/(x**2 + a**2)**(mu+1) dx = a**(nu-mu)*b**mu*K_(nu-mu)(a*b)/(2**mu*Gamma(mu + 1)) (-1 < nu < 2*mu + 3/2)
Weber's Second Exponential Integral: int_0^inf e**(-a*r**2)*J_nu(b*r)*J_nu(k*r)*r dr = (1/(2*a)) * e**(-(b**2 + k**2)/(4*a)) * I_nu(b*k/(2*a)) (a > 0, nu > -1)
Bochner-Schoenberg Characterization: a radial function phi(abs(x)) is positive definite on R**d iff phi(r) = int_0^inf Omega_d(r*t) dmu(t) with a finite nonnegative measure mu, where Omega_d(z) = Gamma(d/2)*(2/z)**(d/2 - 1)*J_(d/2-1)(z); equivalently its Hankel (radial Fourier) transform is a nonnegative measure
Matern Covariance and its Hankel Transform: C(r) = (2**(1-nu)/Gamma(nu))*(sqrt(2*nu)*r/ell)**nu*K_nu(sqrt(2*nu)*r/ell) has d-dimensional spectral density proportional to (2*nu/ell**2 + k**2)**(-(nu + d/2)) (Hankel/Sonine pair)

Extended Hankel Transform Pairs Table:

| radial function f(r) or transform identity | Hankel transform / result (conditions) |
|---|---|
| **Order-nu Gaussian, exponential and Laguerre-Gauss pairs** | |
| r**nu * e**(-a*r**2) (nu > -1, Re(a) > 0) | k**nu/(2*a)**(nu+1) * e**(-k**2/(4*a)) |
| r**2 * e**(-a*r**2) (nu = 2) | k**2/(2*a)**3 * e**(-k**2/(4*a)) |
| e**(-a*r**2) (nu = 0) | (1/(2*a)) * e**(-k**2/(4*a)) |
| e**(-a*r**2) (nu = 1) | (sqrt(pi)*k/(8*a**(3/2))) * e**(-k**2/(8*a)) * (I_0(k**2/(8*a)) - I_1(k**2/(8*a))) |
| r**nu * e**(-b*r**2) * L_n^(nu)(2*b*r**2) (Laguerre-Gauss, b > 0) | (-1)**n * k**nu * e**(-k**2/(4*b)) * L_n^(nu)(k**2/(2*b)) / (2*b)**(nu+1) |
| r**nu * e**(-r**2/2) * L_n^(nu)(r**2) (self-reciprocal eigenfunctions) | (-1)**n * k**nu * e**(-k**2/2) * L_n^(nu)(k**2) (eigenvalue (-1)**n of H_nu) |
| e**(-a*r) (nu = 0) | a/(k**2 + a**2)**(3/2) |
| e**(-a*r) (nu = 1) | k/(k**2 + a**2)**(3/2) |
| e**(-a*r) (order nu > -1) | k**(-nu)*(sqrt(k**2 + a**2) - a)**nu*(a + nu*sqrt(k**2 + a**2))/(k**2 + a**2)**(3/2) |
| e**(-a*r)/r (order nu > -1) | k**(-nu)*(sqrt(k**2 + a**2) - a)**nu/sqrt(k**2 + a**2) (nu = 0: Yukawa 1/sqrt(k**2 + a**2)) |
| r**nu * e**(-a*r) (nu > -1/2) | 2*a*(2*k)**nu*Gamma(nu + 3/2)/(sqrt(pi)*(k**2 + a**2)**(nu + 3/2)) |
| e**(-a*r**2)*J_nu(b*r) (Bessel-Gauss, a > 0) | (1/(2*a)) * e**(-(k**2 + b**2)/(4*a)) * I_nu(b*k/(2*a)) (nu = 0 and general nu > -1) |
| e**(-a*r**2)*J_1(b*r) (order nu = 1) | (1/(2*a)) * e**(-(k**2 + b**2)/(4*a)) * I_1(b*k/(2*a)) |
| **Truncated powers, disks, rings and Sonine integrals** | |
| H(a - r) (nu = 0, disk of radius a) | a*J_1(a*k)/k (Airy amplitude) |
| r**nu * H(a - r) | a**(nu+1)*J_(nu+1)(a*k)/k |
| (a**2 - r**2)**mu * H(a - r) (nu = 0, mu > -1) | 2**mu*Gamma(mu + 1)*a**(mu+1)*J_(mu+1)(a*k)/k**(mu+1) (Sonine second integral) |
| (a**2 - r**2)**2 * H(a - r) (nu = 0) | 8*a**3*J_3(a*k)/k**3 |
| r**nu*(a**2 - r**2)**mu * H(a - r) (general Sonine) | 2**mu*Gamma(mu + 1)*a**(nu+mu+1)*J_(nu+mu+1)(a*k)/k**(mu+1) (nu > -1, mu > -1) |
| H(b - r) - H(a - r) (annulus a < r < b, nu = 0) | (b*J_1(b*k) - a*J_1(a*k))/k |
| delta(r - a)/r (circular ring, a > 0) | J_nu(a*k) (all nu) |
| delta(r - a)/(2*pi*a) (unit-mass ring in the plane) | J_0(a*k)/(2*pi) (nu = 0, symmetric H_0) |
| H(a - r)/sqrt(a**2 - r**2) (nu = 0) | sin(a*k)/k |
| r**nu * H(a - r)/sqrt(a**2 - r**2) | sqrt(pi*a/(2*k))*a**nu*J_(nu+1/2)(a*k) (Sonine, nu > -1) |
| (1 - r**2)**(nu...) Zernike radial pieces: r**nu*(1 - r**2)**n*H(1 - r) | 2**n*n!*J_(nu+n+1)(k)/k**(n+1) (Sonine with a = 1, mu = n) |
| **Algebraic kernels, Matern and Yukawa families** | |
| r**nu*(r**2 + a**2)**(-mu-1) (Sonine first integral, -1 < nu < 2*mu + 3/2) | a**(nu-mu)*k**mu*K_(nu-mu)(a*k)/(2**mu*Gamma(mu + 1)) |
| (r**2 + a**2)**(-mu-1) (nu = 0, mu > -3/4) | (k/a)**mu*K_mu(a*k)/(2**mu*Gamma(mu + 1)) |
| (r**2 + a**2)**(-3/2) (nu = 0) | e**(-a*k)/a |
| (r**2 + a**2)**(-1/2) (nu = 0, conditionally convergent) | e**(-a*k)/k |
| 1/(r**2 + a**2) (nu = 0) | K_0(a*k) |
| r**mu * K_mu(a*r) (nu = 0, mu > -1) | 2**mu*a**mu*Gamma(mu + 1)/(k**2 + a**2)**(mu+1) (Matern-Whittle pair) |
| K_0(a*r) (nu = 0) | 1/(k**2 + a**2) |
| e**(-a*r)/r (nu = 0, Yukawa) | 1/sqrt(k**2 + a**2) |
| r**mu * K_(nu-mu)(a*r) (order nu, nu > -1, mu > -1) | 2**mu*Gamma(mu + 1)*a**(mu-nu)*k**nu/(k**2 + a**2)**(mu+1) (generalized Matern-Whittle pair; mu = nu gives r**nu*K_0(a*r)) |
| **Bessel functions (Weber-Schafheitlin discontinuous integrals) and jinc** | |
| J_nu(a*r) (nu > -1) | delta(k - a)/k (orthogonality; closure: int J_nu(a*r) J_nu(k*r) r dr = delta(k - a)/k) |
| J_1(a*r)/r (jinc, nu = 0) | H(a - k)/a |
| J_(nu+1)(a*r)/r (nu > -1) | k**nu*a**(-nu-1)*H(a - k) |
| J_(nu-1)(a*r)/r (nu > 0) | a**(nu-1)*k**(-nu)*H(k - a) |
| J_nu(a*r)/r**2 (nu > 0) | (1/(2*nu))*(min(k, a)/max(k, a))**nu |
| (2*J_1(a*r)/(a*r))**2 (Airy intensity, nu = 0) | (4/(pi*a**2))*(arccos(k/(2*a)) - (k/(2*a))*sqrt(1 - (k/(2*a))**2)) for k < 2*a, 0 otherwise (diffraction-limited OTF up to normalization) |
| 2*J_1(a*r)/(a*r) (jinc, nu = 0) | (2/a**2)*H(a - k) |
| J_0(a*r)/(r**2 + b**2) (nu = 0) | I_0(b*min(a, k))*K_0(b*max(a, k)) (Hankel-Weber addition) |
| **Half-integer orders (sine and cosine reductions)** | |
| r**(-1/2)*e**(-a*r) (nu = 1/2) | sqrt(2*k/pi)/(k**2 + a**2) |
| r**(-1/2)*e**(-a*r) (nu = -1/2) | sqrt(2/(pi*k))*a/(k**2 + a**2) |
| H_(1/2){f}(k) in terms of the sine transform | sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*sin(k*r) dr |
| H_(-1/2){f}(k) in terms of the cosine transform | sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*cos(k*r) dr |
| H_(3/2){f}(k) | sqrt(2/(pi*k)) * int_0^inf sqrt(r)*f(r)*(sin(k*r)/(k*r) - cos(k*r)) dr |
| r**(-1/2) (nu = 1/2) | sqrt(2/pi)*k**(-3/2) (conditionally convergent, Abel sense) |
| r**(1/2)*e**(-a*r**2) (nu = 1/2) | k**(1/2)/(2*a)**(3/2) * e**(-k**2/(4*a)) |
| r**(3/2)*H(a - r) (nu = 3/2) | a**(5/2)*J_(5/2)(a*k)/k |
| **Radial Fourier transforms in R**2 and R**3 (F_2 = 2*pi*H_0, F_3 = (2*pi)**(3/2)*k**(-1/2)*H_(1/2){r**(1/2)*f})** | |
| 2D: e**(-a*r**2) | (pi/a)*e**(-k**2/(4*a)) |
| 2D: e**(-a*r) | 2*pi*a/(k**2 + a**2)**(3/2) |
| 2D: e**(-a*r)/r | 2*pi/sqrt(k**2 + a**2) |
| 2D: H(a - r) | 2*pi*a*J_1(a*k)/k |
| 2D: 1/r**alpha (0 < alpha < 2) | 2*pi*2**(1-alpha)*Gamma(1 - alpha/2)/(Gamma(alpha/2)*k**(2-alpha)); alpha = 1: 2*pi/k |
| 3D: e**(-a*r**2) | (pi/a)**(3/2)*e**(-k**2/(4*a)) |
| 3D: e**(-a*r)/r (Yukawa) | 4*pi/(k**2 + a**2) |
| 3D: 1/r (Coulomb) | 4*pi/k**2 |
| 3D: 1/r**2 | 2*pi**2/k |
| 3D: e**(-a*r) | 8*pi*a/(k**2 + a**2)**2 |
| 3D: H(a - r) (ball) | 4*pi*(sin(a*k) - a*k*cos(a*k))/k**3 |
| 3D: 1/(r**2 + a**2)**2 | pi**2*e**(-a*k)/a |
| 3D: sin(a*r)/r | 2*pi**2*delta(k - a)/k**2 (shell) |
| nD: 1/r**alpha (0 < alpha < n) | pi**(n/2)*2**(n-alpha)*Gamma((n - alpha)/2)/(Gamma(alpha/2)*k**(n-alpha)) (Riesz kernel) |
| nD: e**(-a*r**2) | (pi/a)**(n/2)*e**(-k**2/(4*a)) |
| nD: H(a - r) (ball in R**n) | (2*pi*a/k)**(n/2)*J_(n/2)(a*k) |

Exponential and Algebraic Family Pairs and Bessel Integral Constants Table:

| radial function f(r) or transform identity | Hankel transform / result (conditions) |
|---|---|
| **Additional order-0 and order-1 pairs (exponential and algebraic families)** | |
| r*e**(-a*r) (nu = 0) | (2*a**2 - k**2)/(k**2 + a**2)**(5/2) |
| r**2*e**(-a*r) (nu = 0) | 3*a*(2*a**2 - 3*k**2)/(k**2 + a**2)**(7/2) |
| (r**2 + a**2)**(-5/2) (nu = 0) | (1 + a*k)*e**(-a*k)/(3*a**3) |
| r*(r**2 + a**2)**(-5/2) (nu = 1) | k*e**(-a*k)/(3*a) |
| r*e**(-a*r**2) (nu = 1) | k/(4*a**2) * e**(-k**2/(4*a)) |
| r**(mu-2)*e**(-a*r**2) (order nu), via 1F1 | k**nu*Gamma((nu + mu)/2)/(2**(nu+1)*a**((nu+mu)/2)*Gamma(nu + 1)) * 1F1((nu + mu)/2; nu + 1; -k**2/(4*a)) (Re(nu + mu) > 0) |
| r**mu*e**(-a*r) (order nu), via 2F1 | (k/2)**nu*Gamma(nu + mu + 2)/(a**(nu+mu+2)*Gamma(nu + 1)) * 2F1((nu + mu + 2)/2, (nu + mu + 3)/2; nu + 1; -k**2/a**2) (Re(nu + mu) > -2) |
| **Integral constants and Laplace-type Bessel integrals (kernel evaluations)** | |
| int_0^inf J_0(x) dx | 1 |
| int_0^inf J_nu(x) dx (nu > -1) | 1 |
| int_0^inf J_nu(x)/x dx (nu > 0) | 1/nu |
| int_0^inf J_nu(x)**2 dx/x (nu > 0) | 1/(2*nu) |
| int_0^inf J_mu(x)*J_nu(x) dx/x (mu + nu > 0) | (2/pi)*sin((mu - nu)*pi/2)/(mu**2 - nu**2) (limit 1/(2*nu) for mu = nu) |
| int_0^inf x**mu*J_nu(x) dx (-nu - 1 < mu < 1/2) | 2**mu*Gamma((1 + nu + mu)/2)/Gamma((1 + nu - mu)/2) (Mellin transform of J_nu, Abel sense) |
| int_0^inf e**(-a*x)*J_0(x) dx (a > 0) | 1/sqrt(a**2 + 1) |
| int_0^inf e**(-a*x)*J_nu(x) dx (a > 0, nu > -1) | (sqrt(a**2 + 1) - a)**nu/sqrt(a**2 + 1) |
| int_0^inf e**(-a**2*x**2)*J_0(b*x)*x dx (a > 0) | e**(-b**2/(4*a**2))/(2*a**2) |
| int_0^inf J_0(x)*cos(b*x) dx | 1/sqrt(1 - b**2) for 0 <= b < 1, 0 for b > 1 |
| int_0^inf J_0(x)*sin(b*x) dx | 0 for 0 <= b < 1, 1/sqrt(b**2 - 1) for b > 1 |
| int_0^inf J_nu(a*x)*e**(-p*x)*x**(nu+1) dx (p > 0) | 2*p*(2*a)**nu*Gamma(nu + 3/2)/(sqrt(pi)*(p**2 + a**2)**(nu+3/2)) |
| int_0^inf J_0(a*x)*J_1(b*x) dx | 1/b for a < b, 0 for a > b, 1/(2*b) for a = b (Weber-Schafheitlin) |
| int_0^inf J_1(a*x)*J_0(b*x) dx | 1/a for b < a, 0 for b > a, 1/(2*a) for a = b |
| int_0^inf J_0(a*x)*J_0(b*x)*x dx | delta(a - b)/a (closure) |
| int_0^inf J_0(a*x)*J_0(b*x)*e**(-p*x) dx (elliptic-integral type) | (2/(pi*sqrt((a+b)**2 + p**2)))*K(m) with m = 4*a*b/((a + b)**2 + p**2) (complete elliptic integral of the first kind, parameter m) |

Kernel, Order and Worked Identity Table:

| radial function f(r) or transform identity | Hankel transform / result (conditions) |
|---|---|
| **Bessel kernels for the common orders** | |
| J_0(x) | sum_(k>=0) (-1)**k*(x/2)**(2*k)/(k!)**2 = (1/pi) int_0^pi cos(x*sin(t)) dt; J_0' = -J_1 |
| J_1(x) | sum_(k>=0) (-1)**k*(x/2)**(2*k+1)/(k!*(k+1)!) = (1/pi) int_0^pi cos(t - x*sin(t)) dt; (x*J_1)' = x*J_0 |
| J_(1/2)(x) | sqrt(2/(pi*x))*sin(x) |
| J_(-1/2)(x) | sqrt(2/(pi*x))*cos(x) |
| J_(3/2)(x) | sqrt(2/(pi*x))*(sin(x)/x - cos(x)) |
| J_(5/2)(x) | sqrt(2/(pi*x))*((3/x**2 - 1)*sin(x) - 3*cos(x)/x) |
| J_(n+1/2)(x) | sqrt(2*x/pi)*j_n(x) with spherical Bessel function j_n; elementary (sine and cosine times polynomials in 1/x) |
| **Order-specific Hankel transform identities** | |
| H_0{f}(k) | (1/(2*pi))*F_2{f}(k) (2D radial Fourier transform) and F_1{A f}(k)/(2*pi) (Abel-Fourier route) |
| H_1{f'}(k) | -k*H_0{f}(k) (boundary term r*f*J_1(k*r) -> 0) |
| H_0{f' + f/r}(k) | k*H_1{f}(k) (radial divergence of f(r)*r_hat equals f' + f/r) |
| H_1{f'}(k) for f = e**(-a*r**2) | -(k/(2*a))*e**(-k**2/(4*a)) |
| H_(1/2){f}(k) | sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*sin(k*r) dr (Fourier sine transform of sqrt(r)*f) |
| H_(-1/2){f}(k) | sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*cos(k*r) dr (Fourier cosine transform of sqrt(r)*f) |
| H_(3/2){f}(k) | sqrt(2/(pi*k))*int_0^inf sqrt(r)*f(r)*(sin(k*r)/(k*r) - cos(k*r)) dr |
| H_(n+1/2){f}(k) | sqrt(2*k/pi)*int_0^inf r**(3/2)*f(r)*j_n(k*r) dr (spherical Bessel transform of order n) |
| F_3{f}(k) (radial f in R**3) | (4*pi/k)*int_0^inf r*f(r)*sin(k*r) dr = (2*pi)**(3/2)*k**(-1/2)*H_(1/2){r**(1/2)*f}(k) |
| F_1{f}(k) (even f on R) | 2*int_0^inf f(r)*cos(k*r) dr = (2*pi)**(1/2)*k**(1/2)*H_(-1/2){r**(-1/2)*f}(k) |
| **Worked identity checks (Gaussian and disk test functions)** | |
| Parseval with f = e**(-a*r**2) (nu = 0) | int_0^inf e**(-2*a*r**2)*r dr = 1/(4*a) = int_0^inf (e**(-k**2/(4*a))/(2*a))**2*k dk (both sides 1/(4*a)) |
| Parseval with f = H(a - r) (nu = 0) | int_0^a r dr = a**2/2 = int_0^inf (a*J_1(a*k)/k)**2*k dk = a**2*int_0^inf J_1(x)**2/x dx (since int_0^inf J_1(x)**2/x dx = 1/2) |
| Zeroth moment F_0(0) = int f*r dr for f = e**(-a*r) | 1/a**2 (equals a/(0 + a**2)**(3/2)) |
| Zeroth moment for f = H(a - r) | a**2/2 (limit of a*J_1(a*k)/k as k -> 0) |
| Small-k expansion of H_0{e**(-a*r**2)} | (1/(2*a))*(1 - k**2/(4*a) + k**4/(32*a**2) - ...) with second moment int e**(-a*r**2) r**3 dr = 1/(2*a**2) |
| Order raising H_1{r*f} = -d/dk F_0 for f = e**(-a*r**2) | k/(4*a**2)*e**(-k**2/(4*a)) |
| Order lowering H_0{r*f}(k) = (1/k) d/dk (k*F_1(k)) with f = r*e**(-a*r**2) | (1/(2*a**2) - k**2/(8*a**3))*e**(-k**2/(4*a)) (equals H_0{r**2*e**(-a*r**2)}) |
| Bessel operator on f = e**(-a*r**2) (nu = 0) | f'' + f'/r = (4*a**2*r**2 - 4*a)*e**(-a*r**2) has H_0 transform -(k**2/(2*a))*e**(-k**2/(4*a)) = -k**2*F_0(k) |
| H_0{r**2*e**(-a*r**2)} | (1/(2*a**2) - k**2/(8*a**3))*e**(-k**2/(4*a)) |
| Scaling example: H_0{e**(-a*(b*r)**2)} | (1/b**2)*(1/(2*a))*e**(-k**2/(4*a*b**2)) |
| Self-reciprocity of the Gaussian: f = e**(-r**2/2) (nu = 0, a = 1/2) | F_0 = e**(-k**2/2) = f(k) (eigenvalue +1, Laguerre index n = 0) |
| Self-reciprocity of 1/r | H_nu{1/r} = 1/k for every nu > -1 (the power r**(-1) is the Hankel analogue of a fixed point) |
| Self-reciprocity pair: disk and jinc | H_0{H(a - r)} = a*J_1(a*k)/k and H_0{a*J_1(a*r)/r} = H(a - k) (the two statements are equivalent through H_0**2 = I) |
| Asymptotics at large k for f = e**(-a*r) | a/k**3 + O(k**(-5)) (from c_1 = -a in the small-r expansion) |
| Asymptotics at large k for f = (1 - r**2)*H(1 - r) | H_0 transform 2*J_2(k)/k**2 = O(k**(-5/2)) (oscillatory decay produced by the edge at r = 1) |

==================== DISCRETE AND FAST ALGORITHMS, FOURIER-BESSEL AND DINI SERIES, RELATED INDEX TRANSFORMS ====================

Fourier-Bessel Series (Dirichlet): f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) on (0, R), c_m = (2/(R**2*J_(nu+1)(j_(nu,m))**2)) * int_0^R f(r)*J_nu(j_(nu,m)*r/R)*r dr, nu > -1, j_(nu,m) = m-th positive zero of J_nu
Orthogonality on a Finite Interval: int_0^R J_nu(j_(nu,m)*r/R)*J_nu(j_(nu,n)*r/R)*r dr = (R**2/2)*J_(nu+1)(j_(nu,m))**2*delta_(mn)
Dini Series (Robin Boundary Condition): eigenvalues kappa_m of kappa*J_nu'(kappa*R) + h*J_nu(kappa*R) = 0 (h + nu >= 0); norm int_0^R J_nu(kappa*r)**2*r dr = (R**2/2)*[J_nu'(kappa*R)**2 + (1 - nu**2/(kappa*R)**2)*J_nu(kappa*R)**2]
Dini Series (Neumann Case): J_nu'(kappa*R) = 0: norm (R**2/2)*(1 - nu**2/(kappa*R)**2)*J_nu(kappa*R)**2; for nu = 0 the root kappa = 0 must be added with norm R**2/2 and coefficient (2/R**2) int f r dr
Fourier-Bessel Convergence: for f piecewise smooth on [0, R] with int abs(f)*sqrt(r) dr < inf the series converges to (f(r+) + f(r-))/2 on (0, R) (Hankel's expansion theorem, nu >= -1/2); behavior at r = R depends on f(R)
Finite Hankel Transform: H_(nu,fin){f}(m) = F_m = int_0^R f(r)*J_nu(j_(nu,m)*r/R)*r dr, inverse f(r) = (2/R**2)*sum_m F_m*J_nu(j_(nu,m)*r/R)/J_(nu+1)(j_(nu,m))**2
Finite Hankel Transform of Bessel Operator: H_(nu,fin){f'' + f'/r - nu**2*f/r**2}(m) = -(j_(nu,m)/R)**2*F_m + j_(nu,m)*J_(nu+1)(j_(nu,m))*f(R) (the boundary term carries the Dirichlet data f(R); the transform of the Neumann data enters with J_nu'(j) = -J_(nu+1)(j) at a zero)
Quasi-Discrete Hankel Transform (QDHT, Guizar-Sicairos and Gutierrez-Vega 2004): S = j_(nu,N+1); r_m = j_(nu,m)*R/S, k_m = j_(nu,m)/R; implemented by the symmetric matrix T_(mn) = 2*J_nu(j_(nu,m)*j_(nu,n)/S)/(S*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n)))), approximately orthogonal and involutory (T**2 ~ I)
QDHT Properties: spatial grid r_m = j_(nu,m)*R/S and spectral grid k_m = j_(nu,m)/R are nonuniform (zeros of J_nu), with spectral bandlimit V = S/(2*pi*R); accuracy requires f negligible at r = R and F negligible at k = V
Direct Quadrature Hankel Transform: F_nu(k_j) ~ sum_i w_i f(r_i) J_nu(k_j*r_i)*r_i with composite Gauss-Legendre weights; cost O(N**2), accurate for compactly supported smooth f, requires dense sampling for large k*R
Siegman Quasi-Fast Hankel Transform (1977): substitute r = r_0*e**(alpha*x), k = k_0*e**(alpha*y) so that F(k)*k = int g(x) J_nu(r_0*k_0*e**(alpha*(x+y))) e**(alpha*(x+y)) dx is a correlation integral evaluated by FFT (O(N log N)) on logarithmic grids
Talman's Logarithmic Variables Method (1978): same log-grid idea with the exact Mellin-space kernel M[J_nu](s) = 2**(s-1)*Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) evaluated on the Fourier-conjugate imaginary line
FFTLog (Hamilton 2000): Hankel transform of the biased function a(r)*r**q via FFT on a log grid with the kernel u(t) = 2**(q + i*t)*Gamma((nu + 1 + q + i*t)/2)/Gamma((nu + 1 - q - i*t)/2); low-ringing condition chooses the offset k_0*r_0 to suppress aliasing; exact for power laws
FFTLog Bias and Ringing: the bias q must satisfy -nu - 1 < q < 1/2 (convergence of the Mellin kernel); the periodic wraparound of the log-grid requires f to decay at both ends of the grid (or zero padding)
Ogata's Quadrature for Hankel Integrals (2005): int_0^inf g(x)*J_nu(x) dx ~ pi * sum_(k=1..N) w_k*g(pi*psi(h*xi_k)/h)*J_nu(pi*psi(h*xi_k)/h)*psi'(h*xi_k) with psi(t) = t*tanh((pi/2)*sinh(t)), xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k); double-exponential convergence in N
Longman's Method: split int_0^inf f(r)*J_nu(k*r)*r dr at consecutive zeros of J_nu(k*r) into an alternating series of integrals and accelerate with Euler's transform (or Shanks, epsilon-algorithm); for slowly decaying kernels
Levin and Filon-Type Quadrature for Bessel Oscillators: integrate f(r)*J_nu(k*r) by Levin's collocation or Filon rules using the asymptotic forms of J_nu (Hankel's expansion); error independent of the frequency k
Contour Rotation for Hankel Integrals: write J_nu = (H_nu^(1) + H_nu^(2))/2 and rotate the two parts to the positive and negative imaginary axes (e**(i*k*r) decays upward), producing K_nu-type integrals that are non-oscillatory (Sommerfeld-type paths)
Baddour-Chouinard Discrete Hankel Transform: matrix form with Y_(mn) = (2/(j_(nu,N)))*J_nu(j_(nu,m)*j_(nu,n)/j_(nu,N))/J_(nu+1)(j_(nu,n))**2 (discrete orthogonality of Bessel functions on the zero grid); inverse is the transpose with weights
Johnson's Hankel via FFT (1987) and Sidi: reduce the Hankel transform to Fourier-type integrals via asymptotic expansion of J_nu and exponential substitution; modern variants (Cree-Bones) compare accuracy
Fast Hankel Transform via Chebyshev and Fast Multipole: nonuniform FFT and fast multipole algorithms (Hale-Townsend, Slevinsky FastTransforms) give O(N log N) Hankel and Fourier-Bessel series transforms
Hankel-Clifford Transform: F(y) = int_0^inf f(x)*(x*y)**(-nu/2)*J_nu(2*sqrt(x*y)) dx (nu > -1); with x = s**2, y = k**2/4 it equals 2**(nu+1)*k**(-nu)*H_nu{s**(-nu)*f(s**2)}(k); self-reciprocal with respect to the measure x**nu dx
Hankel-Clifford Pair: f(x) = x**nu*e**(-x) gives F(y) = e**(-y) (nu > -1)
Kontorovich-Lebedev Transform: g(tau) = int_0^inf f(x)*K_(i*tau)(x) dx, inverse f(x) = (2/(pi**2*x)) * int_0^inf tau*sinh(pi*tau)*K_(i*tau)(x)*g(tau) dtau; Parseval relation int_0^inf x*abs(f(x))**2 dx = (2/pi**2) * int_0^inf tau*sinh(pi*tau)*abs(g(tau))**2 dtau (check with f = e**(-x): both sides equal 1/4)
Kontorovich-Lebedev Pair: f(x) = e**(-x) gives g(tau) = pi*tau/sinh(pi*tau) (from int_0^inf e**(-x)*K_nu(x) dx = pi*nu/sin(pi*nu) at nu = i*tau)
Kontorovich-Lebedev and Wedge Problems: separation in cylindrical wedge coordinates with the Macdonald function K_(i*tau)(k*r) in the radial variable (Laplace/Helmholtz in an infinite wedge, Sommerfeld half-plane problem)
Mehler-Fock Transform: F(tau) = int_1^inf f(x)*P_(-1/2 + i*tau)(x) dx, f(x) = int_0^inf tau*tanh(pi*tau)*P_(-1/2 + i*tau)(x)*F(tau) dtau (conical Legendre functions; problems in toroidal or conical coordinates)
Weber Transform (Annular Domain): F(k) = int_a^inf f(r)*[J_nu(k*r)*Y_nu(k*a) - Y_nu(k*r)*J_nu(k*a)] r dr, f(r) = int_0^inf F(k)*[J_nu(k*r)*Y_nu(k*a) - Y_nu(k*r)*J_nu(k*a)]*k dk/(J_nu(k*a)**2 + Y_nu(k*a)**2) (exterior of a cylinder of radius a, Dirichlet condition)
Meijer Transform: F(s) = int_0^inf sqrt(s*x)*K_nu(s*x)*f(x) dx, a Laplace-type transform with Bessel-K kernel (inversion by Meijer's formula)
Bessel-Type Transform Family Relations: Hankel, Kontorovich-Lebedev, Mehler-Fock, Weber and Meijer transforms are the spectral transforms of the Bessel operator on different domains and boundary conditions (singular Sturm-Liouville theory, Weyl-Titchmarsh-Kodaira)
Hankel-Type Generalization (Meijer G and Fox H Kernels): kernels G_(p,q)^(m,n)(x) or H_(p,q)^(m,n)(x) in place of J_nu(x) give Mellin-multiplier transforms (Bessel is a special Meijer G), including the Struve, Lommel and Whittaker transforms
Modified Hankel Transform (Index Transform in the Kernel I_nu or K_nu): int_0^inf f(r)*I_nu(k*r)*r dr, int_0^inf f(r)*K_nu(k*r)*r dr arise for exponentially growing or decaying kernels (Laplace-type, imaginary k)
Hankel Transform of Power times Exponential (2F1 Form): Hankel transform of r**mu*e**(-a*r) with general mu gives Legendre functions; int_0^inf e**(-a*r)*r**mu*J_nu(k*r) dr = (k/2)**nu*Gamma(nu + mu + 1)/(a**(nu+mu+1)*Gamma(nu + 1)) * 2F1((nu + mu + 1)/2, (nu + mu + 2)/2; nu + 1; -k**2/a**2) (Re(mu + nu) > -1)
Hankel Transform of Power times Gaussian (1F1 Form): int_0^inf r**(mu-1)*e**(-a*r**2)*J_nu(k*r) dr = (k**nu*Gamma((nu + mu)/2)/(2**(nu+1)*a**((nu+mu)/2)*Gamma(nu + 1))) * 1F1((nu + mu)/2; nu + 1; -k**2/(4*a)) (Re(nu + mu) > 0)
Laguerre-Gauss Expansion: any radial f in L**2(r dr) expands as sum_n a_n*r**nu*e**(-r**2/2)*L_n^(nu)(r**2) with Hankel transform sum_n (-1)**n*a_n*k**nu*e**(-k**2/2)*L_n^(nu)(k**2) (exact for the Gauss-Laguerre basis)
Zernike Radial Polynomial Hankel Pairs: R_n^m(r)*H(1 - r) has H_m-transform (-1)**((n-m)/2)*J_(n+1)(k)/k (n - m even, nonnegative), basis for wavefront aberration analysis
Fourier-Bessel Basis in Neural Operators and Signal Processing: expansions in J_nu(j_(nu,m)*r/R) give rotation-equivariant radial bases on disks (steerable filters), Fourier-Bessel coefficients as features, DHT-based spectral layers in axisymmetric neural operators
Spectral Convergence: Fourier-Bessel coefficients of a function smooth on [0, R] with f(R) = 0 decay like m**(-5/2) (and faster with higher boundary compatibility), compared with the algebraic rate m**(-1/2) when f(R) != 0

Fourier-Bessel and Hankel Series Table:

| function on (0, R) or radial function | series / transform / identity |
|---|---|
| **Fourier-Bessel expansions (R = 1, Dirichlet, nu = 0)** | |
| 1 - r**2 | sum_(m>=1) 8*J_0(j_(0,m)*r)/(j_(0,m)**3*J_1(j_(0,m))) |
| 1 (0 < r < 1) | sum_(m>=1) 2*J_0(j_(0,m)*r)/(j_(0,m)*J_1(j_(0,m))) (converges slowly, conditionally) |
| r**nu (0 < r < 1, nu > -1) | sum_(m>=1) 2*J_nu(j_(nu,m)*r)/(j_(nu,m)*J_(nu+1)(j_(nu,m))) |
| r**nu*(1 - r**2) (0 < r < 1, nu > -1) | sum_(m>=1) 8*(nu + 1)*J_nu(j_(nu,m)*r)/(j_(nu,m)**3*J_(nu+1)(j_(nu,m))) |
| **Hankel inversion and norms** | |
| int_0^1 r*J_nu(j_(nu,m)*r)**2 dr | J_(nu+1)(j_(nu,m))**2/2 |
| int_0^1 r**(nu+1)*J_nu(j_(nu,m)*r) dr | J_(nu+1)(j_(nu,m))/j_(nu,m) |
| int_0^1 r**(nu+3)*J_nu(j_(nu,m)*r) dr | (J_(nu+1)(j_(nu,m))/j_(nu,m))*(1 - 4*(nu + 1)/j_(nu,m)**2) |

==================== PDES, OPTICS, ACOUSTICS, SEISMOLOGY, ELECTROSTATICS AND MACHINE LEARNING APPLICATIONS ====================

Axisymmetric Laplace Equation (Half-Space): u_rr + u_r/r + u_zz = 0 for z > 0, u(r, 0) = g(r), bounded: U_0(k, z) = G_0(k)*e**(-k*z), u(r, z) = int_0^inf G_0(k)*e**(-k*z)*J_0(k*r)*k dk
Axisymmetric Laplace in a Layer: 0 < z < h with u(r, 0) = g(r), u(r, h) = 0: U(k, z) = G_0(k)*sinh(k*(h - z))/sinh(k*h)
Poisson Kernel for the Half-Space (3D): u(r, z) = int_0^inf e**(-k*z)*J_0(k*r)*k dk = z/(r**2 + z**2)**(3/2) for unit Hankel data G_0 = 1 (point source on the boundary: u = z/(2*pi*(r**2 + z**2)**(3/2)) for unit total flux)
Axisymmetric Poisson Equation: Delta u = -rho(r, z): U_zz - k**2*U = -R(k, z), solved by U(k, z) = (1/(2*k)) int e**(-k*abs(z - z'))*R(k, z') dz' (Green's function in Hankel space)
Axisymmetric Helmholtz Equation: Delta u + kappa**2*u = 0: U_zz + (kappa**2 - k**2)*U = 0 with solutions e**(+-i*sqrt(kappa**2 - k**2)*z); radiation condition selects e**(i*sqrt(kappa**2 - k**2)*z) with Im >= 0 (propagating for k < kappa, evanescent for k > kappa)
Axisymmetric Heat Equation (Infinite Plane): u_t = alpha*(u_rr + u_r/r): U(k, t) = F_0(k)*e**(-alpha*k**2*t), u(r, t) = (1/(4*alpha*t)) int_0^inf f(s)*e**(-(r**2 + s**2)/(4*alpha*t))*I_0(r*s/(2*alpha*t))*s ds
Heat Kernel of a Gaussian Initial Datum: f(r) = e**(-a*r**2) => u(r, t) = e**(-a*r**2/(1 + 4*a*alpha*t))/(1 + 4*a*alpha*t) (2D heat flow; widths add in quadrature)
Axisymmetric Heat on a Disk (Dirichlet): u_t = alpha*(u_rr + u_r/r) on (0, R), u(R, t) = 0: u(r, t) = sum_m c_m*J_0(j_(0,m)*r/R)*e**(-alpha*(j_(0,m)/R)**2*t), c_m from Fourier-Bessel coefficients
Axisymmetric Wave Equation (2D, Infinite Plane): u_tt = c**2*(u_rr + u_r/r): U(k, t) = F_0(k)*cos(c*k*t) + (V_0(k)/(c*k))*sin(c*k*t), u = int U*J_0(k*r)*k dk
Vibrating Circular Membrane: u_tt = c**2*Delta u on (0, R), u(R) = 0: eigenfrequencies omega_(n,m) = c*j_(n,m)/R, modes J_n(j_(n,m)*r/R)*cos(n*theta); the first mode (n = 0) has omega = 2.4048*c/R
Schrodinger Equation for a Free Particle in Cylindrical Symmetry: radial eigenfunctions J_m(k*r) with energy hbar**2*k**2/(2*m_e); Hankel transform of order m diagonalizes the free radial Hamiltonian (transform to momentum space)
Kirchhoff-Love Plate and Elastic Axisymmetric Problems: biharmonic Delta**2 w = q: W(k) = Q(k)/(D*k**4) (infinite plate), w(r) = (1/D) int Q(k) J_0(k*r) dk/k**3 (Hankel solution)
Winkler Foundation (Plate on Elastic Support): D*Delta**2 w + K*w = q: W(k) = Q(k)/(D*k**4 + K) (Kelvin-Bessel-type kernels after inversion, ker and kei functions)
Boussinesq Problem (Elastic Half-Space): axisymmetric normal load p(r) on the surface: Hankel transform in r with exponential decay e**(-k*z) times polynomial in k*z (Sneddon, Love potentials)
Dual Integral Equations (Sneddon, Titchmarsh): int_0^inf A(k)*J_0(k*r) dk = f(r) for r < a and int_0^inf k*A(k)*J_0(k*r) dk = 0 for r > a (mixed boundary value problem on a disk), reduced by Abel-type substitutions to a Fredholm equation; for f = V (constant) A(k) = (2*V/pi)*sin(k*a)/k
Circular Disk at Potential V (Electrostatics): phi(r, z) = (2*V/pi) int_0^inf (sin(k*a)/k)*J_0(k*r)*e**(-k*abs(z)) dk; surface charge from the dual integral equation; capacitance C = 8*epsilon_0*a for a thin conducting disk of radius a
Point Charge Above a Dielectric Half-Space (Sommerfeld Integral): charge q at height h in medium 1 (permittivity epsilon_1) above medium 2: phi = (q/(4*pi*epsilon_1))*(1/R_1 + ((epsilon_1 - epsilon_2)/(epsilon_1 + epsilon_2))/R_2) with 1/R = int_0^inf e**(-k*abs(z - z'))*J_0(k*rho) dk (R_2 distance to the image charge)
Sommerfeld Identity: e**(i*kappa*R)/R = int_0^inf (k/sqrt(k**2 - kappa**2))*J_0(k*rho)*e**(-sqrt(k**2 - kappa**2)*abs(z)) dk with R = sqrt(rho**2 + z**2) and sqrt(k**2 - kappa**2) = -i*sqrt(kappa**2 - k**2) for k < kappa (decaying branch), basis of layered-media Green's functions
Weyl Identity: e**(i*kappa*R)/R = (i/(2*pi)) int_(R**2) e**(i*(k_x*x + k_y*y + k_z*abs(z)))/k_z dk_x dk_y with k_z = sqrt(kappa**2 - k_x**2 - k_y**2); its radial reduction is the Sommerfeld identity
Fresnel Diffraction (Radially Symmetric Field): U(rho, z) = (k/(i*z))*e**(i*k*z)*e**(i*k*rho**2/(2*z)) * int_0^inf U_0(r)*e**(i*k*r**2/(2*z))*J_0(k*r*rho/z)*r dr (k = 2*pi/lambda); a Hankel transform of the chirp-modulated aperture field
Fraunhofer Diffraction by a Circular Aperture: U(theta) proportional to 2*J_1(k*a*sin(theta))/(k*a*sin(theta)) (Hankel transform of H(a - r) with spatial frequency k*sin(theta)); intensity (2*J_1(x)/x)**2, x = k*a*sin(theta)
Airy Disk First Zero: 2*J_1(x)/x = 0 at x = j_(1,1) = 3.8317, so sin(theta) = 0.6098*lambda/a = 1.2197*lambda/D (D = 2*a); the Rayleigh criterion resolves two points separated by that angle
Encircled Energy of the Airy Pattern: E(x) = 1 - J_0(x)**2 - J_1(x)**2 with x = k*a*sin(theta); 83.8 % of the power lies inside the first dark ring
Annular and Obscured Apertures: amplitude (2*J_1(x) - 2*epsilon*J_1(epsilon*x))/(x*(1 - epsilon**2)) for obscuration ratio epsilon (annulus eps*a < r < a), narrower central lobe and stronger rings
Optical Transfer Function of a Diffraction-Limited Circular Pupil: OTF(nu) = (2/pi)*(arccos(nu/nu_c) - (nu/nu_c)*sqrt(1 - (nu/nu_c)**2)) for 0 <= nu <= nu_c = D/(lambda*f) (incoherent cutoff; Hankel transform of the Airy intensity)
Angular Spectrum of a Radial Field: U(r, z) = int_0^inf U~_0(kappa)*e**(i*z*sqrt(k**2 - kappa**2))*J_0(kappa*r)*kappa dkappa, U~_0 = H_0{U_0}; Hankel transform of the input field with propagation phase per Bessel mode
Bessel Beams: J_0(kappa_r*r)*e**(i*k_z*z) with k_z = sqrt(k**2 - kappa_r**2) is a nondiffracting solution of the Helmholtz equation (Hankel spectrum delta(kappa - kappa_r)/kappa, a ring in k-space)
Bessel-Gauss Beams: J_0(beta*r)*e**(-r**2/w**2) has Hankel transform (w**2/2)*e**(-(k**2 + beta**2)*w**2/4)*I_0(beta*k*w**2/2); finite-energy approximation to Bessel beams
Gaussian Beam: field e**(-r**2/w_0**2) has Hankel transform (w_0**2/2)*e**(-k**2*w_0**2/4); propagation multiplies by e**(-i*k**2*z/(2*k_0)) in the paraxial limit giving w(z) = w_0*sqrt(1 + (z/z_R)**2), z_R = pi*w_0**2/lambda
Laguerre-Gauss Modes: r**l*e**(-r**2/w**2)*L_p^(l)(2*r**2/w**2) are self-reciprocal (up to the factor (-1)**p) under H_l, so they propagate as a family with Gouy phase (2*p + l + 1)*arctan(z/z_R)
Fourier-Bessel Description of Circularly Symmetric Lenses: the paraxial lens and propagation operators are chirp multiplications and Hankel transforms; the Fresnel number N_F = a**2/(lambda*z) controls the number of Fresnel zones
Acoustic Piston Radiator: pressure p(r, z) = -i*rho_0*c*k*u_0*a*int_0^inf J_1(k_r*a)*J_0(k_r*r)*e**(i*sqrt(k**2 - k_r**2)*z)/sqrt(k**2 - k_r**2) dk_r (baffled circular piston of radius a, normal velocity u_0)
Piston Far-Field Directivity: p(theta) proportional to 2*J_1(k*a*sin(theta))/(k*a*sin(theta)); 3 dB half-angle sin(theta) = 1.616/(k*a), first null at sin(theta) = 3.832/(k*a)
Acoustic Radiation Impedance of a Circular Piston: Z = rho_0*c*pi*a**2*(1 - 2*J_1(2*k*a)/(2*k*a) + i*2*H_1(2*k*a)/(2*k*a)) with Struve H_1 (low frequency limit mass loading)
Cylindrical Waveguide Modes: pressure modes J_m(k_(m,n)*r)*e**(i*m*theta)*e**(i*k_z*z) with k_(m,n) = j'_(m,n)/R (hard wall) or j_(m,n)/R (soft wall); cutoff frequencies c*k_(m,n)/(2*pi)
Seismic Wavenumber Integration (Reflectivity, Fuchs-Muller): displacement of a point source in a layered half-space u(r, z, omega) = int_0^inf (reflection/transmission kernel)*J_m(k*r)*k dk with Hankel order m = 0 (explosion, vertical), 1 (radial and vertical force), 2 (shear dislocations)
Discrete Wavenumber Method (Bouchon): replace the k-integral by a sum over k_n = n*2*pi/L (periodic source array of spacing L); aliasing avoided by adding a small imaginary frequency omega - i*gamma
Slowness Domain and Radon Transform: p = k/omega; seismic velocity analysis via slant-stack (tau-p transform) and Hankel transform equivalence for cylindrically symmetric wavefields (Chapman, Hankel-Radon)
Fourier-Bessel Analysis of Axisymmetric Flows: pipe flow (Poiseuille and Womersley) velocity u(r, t) = sum_m a_m*J_0(j_(0,m)*r/R)*e**(-nu*(j_(0,m)/R)**2*t) (transient start-up of viscous flow)
Radial Basis Function Kernels and Hankel Transform: an isotropic kernel kappa(abs(x - y)) in R**d is positive definite iff its radial Fourier transform (Hankel transform of order d/2 - 1 of r**(d/2-1)*kappa) is nonnegative (Bochner); Gaussian: Gaussian, Matern: Student-t type, Laplacian e**(-r): (k**2 + 1)**(-(d+1)/2)
Radially Symmetric (Isotropic) Convolution Layers: a rotation-invariant 2D filter h(r) acts in the Fourier domain as multiplication by 2*pi*H_0{h}(k); parametrizing H_0{h} (or h) in a Fourier-Bessel or radial basis reduces parameters by O(N) and enforces SO(2) invariance
Steerable and Circular Harmonic CNNs: filters of the form R(r)*e**(i*m*theta) (angular momentum m) with radial profiles expanded in J_m(j_(m,n)*r/R); the Fourier transform of such a filter is 2*pi*(-i)**m*H_m{R}(k)*e**(i*m*phi) (Fourier-Hankel decomposition)
Hankel Spectral Layers in Neural Operators: for axisymmetric PDE solution operators the Fourier layer is replaced by a discrete Hankel (QDHT) layer, preserving the radial structure and boundary conditions at r = R
Rotation-Invariant Image Descriptors: Zernike moments A_nm = ((n + 1)/pi) int int f(r, theta)*R_n^m(r)*e**(-i*m*theta) r dr dtheta pick up the factor e**(-i*m*alpha) under a rotation by alpha, so abs(A_nm) is rotation invariant (Fourier-Bessel moments use J_m in place of the radial polynomial R_n^m)
Fourier-Bessel Coefficients as Features: coefficients c_m of a radial profile on (0, R) form a compact descriptor (cryo-EM class averaging, steerable PCA, Fourier-Bessel expansions of 2D images on disks)
Tomography and Radial Profiles: radial functions have Radon transform equal to the Abel transform (any projection), and by the projection-slice theorem 2*pi*H_0 f is the 1D Fourier transform of the Abel projection (inverse Abel by filtered back-projection for axisymmetric objects)
Plasma and Combustion Diagnostics: Abel inversion of line-integrated emission measurements gives radial emissivity f(r) = -(1/pi) int_r^R (dI/dx) dx/sqrt(x**2 - r**2); numerically equivalent to a Hankel-Fourier pipeline

Axisymmetric PDE Table:

| problem / transform step | formula and conditions |
|---|---|
| **Hankel-space solutions** | |
| Laplace u_rr + u_r/r + u_zz = 0, z > 0, u(r, 0) = e**(-a*r**2) | u(r, z) = int_0^inf (1/(2*a))*e**(-k**2/(4*a))*e**(-k*z)*J_0(k*r)*k dk |
| Laplace in a half-space with u(r, 0) = 1/sqrt(r**2 + b**2) | u(r, z) = 1/sqrt(r**2 + (z + b)**2) (U_0 = e**(-b*k)/k, shift z -> z + b) |
| Laplace in a half-space with u(r, 0) = H(a - r) | u(r, z) = a*int_0^inf J_1(a*k)*J_0(k*r)*e**(-k*z) dk (potential of a uniformly loaded disk) |
| Heat u_t = alpha*(u_rr + u_r/r), u(r, 0) = e**(-a*r**2) | u(r, t) = e**(-a*r**2/(1 + 4*a*alpha*t))/(1 + 4*a*alpha*t) |
| Heat with point source (2D heat kernel) | u(r, t) = e**(-r**2/(4*alpha*t))/(4*pi*alpha*t) (H_0 transform e**(-alpha*k**2*t)/(2*pi)) |
| Wave u_tt = c**2*(u_rr + u_r/r), u(r, 0) = f, u_t(r, 0) = 0 | u(r, t) = int_0^inf F_0(k)*cos(c*k*t)*J_0(k*r)*k dk |
| Helmholtz source (3D axisymmetric) Delta u + kappa**2*u = -delta(x) | u = e**(i*kappa*R)/(4*pi*R) = (1/(4*pi)) int_0^inf (k/sqrt(k**2 - kappa**2))*J_0(k*rho)*e**(-sqrt(k**2 - kappa**2)*abs(z)) dk |
| Biharmonic plate under radial load q(r) | w(r) = (1/D) int_0^inf Q_0(k)*J_0(k*r) k dk/k**4 (Q_0 = H_0{q}) |
| **Fourier-Hankel angular decomposition** | |
| radial operator for angular harmonic n: u = f(r)*e**(i*n*theta) | H_n{f'' + f'/r - n**2*f/r**2}(k) = -k**2*F_n(k) (reduces 2D Laplace, Poisson, heat and wave equations mode by mode) |
| 2D Laplacian eigenproblem on the plane, mode (n, k) | eigenfunction J_n(k*r)*e**(i*n*theta), eigenvalue -k**2, continuous spectrum k >= 0 |
| 2D Laplacian eigenproblem on a disk (Dirichlet) | eigenfunction J_n(j_(n,m)*r/R)*e**(i*n*theta), eigenvalue -(j_(n,m)/R)**2 |

==================== DISAMBIGUATION: HANKEL FUNCTIONS, HANKEL MATRICES AND HANKEL CONTOURS ====================

Disambiguation Note: the Hankel transform (this catalog) is the Fourier-Bessel integral transform with kernel J_nu(k*r)*r; it is distinct from the Hankel functions H_nu^(1), H_nu^(2) (Bessel functions of the third kind), from Hankel matrices (constant anti-diagonals) and from Hankel contours (loop integrals)
Hankel Functions Definition: H_nu^(1)(z) = J_nu(z) + i*Y_nu(z), H_nu^(2)(z) = J_nu(z) - i*Y_nu(z) (linearly independent solutions of Bessel's equation z**2*w'' + z*w' + (z**2 - nu**2)*w = 0)
Hankel Functions Inverse Relations: J_nu = (H_nu^(1) + H_nu^(2))/2, Y_nu = (H_nu^(1) - H_nu^(2))/(2*i); H_(-nu)^(1)(z) = e**(i*nu*pi)*H_nu^(1)(z), H_(-nu)^(2)(z) = e**(-i*nu*pi)*H_nu^(2)(z)
Hankel Functions Asymptotics: H_nu^(1)(z) ~ sqrt(2/(pi*z))*e**(i*(z - nu*pi/2 - pi/4)), H_nu^(2)(z) ~ sqrt(2/(pi*z))*e**(-i*(z - nu*pi/2 - pi/4)) as abs(z) -> inf in -pi < arg z < 2*pi (first kind) and -2*pi < arg z < pi (second kind)
Hankel Functions Wronskian: W{H_nu^(1), H_nu^(2)}(z) = -4*i/(pi*z)
Hankel Functions of Half-Integer Order: H_(1/2)^(1)(z) = -i*sqrt(2/(pi*z))*e**(i*z), H_(1/2)^(2)(z) = i*sqrt(2/(pi*z))*e**(-i*z), H_(3/2)^(1)(z) = -sqrt(2/(pi*z))*e**(i*z)*(1 + i/z)
Hankel Functions in Physics: H_0^(1)(k*r) is the outgoing (e**(-i*omega*t) time convention) cylindrical wave; the 2D free Green's function of Delta + k**2 is (i/4)*H_0^(1)(k*abs(x - x')) and the radiation condition selects H^(1)
Hankel Functions Integral Representation: H_nu^(1)(z) = (1/(pi*i)) int_(-inf)^(inf + i*pi) e**(z*sinh(t) - nu*t) dt (Sommerfeld path), H_nu^(1)(x) for x > 0 via K_nu: H_nu^(1)(x) = (2/(pi*i))*e**(-i*nu*pi/2)*K_nu(-i*x)
Hankel Functions and Modified Bessel Functions: K_nu(z) = (pi*i/2)*e**(i*nu*pi/2)*H_nu^(1)(i*z) for -pi < arg z <= pi/2
Hankel Functions Zeros and Branch Structure: H_nu^(1)(z) has a logarithmic branch point at z = 0 (Y_nu term), principal branch cut along the negative real axis; no real zeros; H_0^(1)(x) ~ (2*i/pi)*(ln(x/2) + gamma_E) + 1 as x -> 0+
Spherical Hankel Functions: h_n^(1)(z) = sqrt(pi/(2*z))*H_(n+1/2)^(1)(z) = j_n(z) + i*y_n(z); h_0^(1)(z) = -i*e**(i*z)/z, h_1^(1)(z) = -e**(i*z)*(z + i)/z**2
Hankel Transform vs Hankel Function Kernel: the kernel of the Hankel transform is J_nu (real, standing waves, both incoming and outgoing); replacing J_nu by H_nu^(1) gives the outgoing-wave (Sommerfeld-Hankel) representation used in radiation problems (Green's function, scattering by cylinders)
Hankel Matrix Definition: H = (a_(i+j))_(i,j>=0) (entries depend only on i + j; constant along anti-diagonals); finite n x n Hankel matrix determined by 2*n - 1 numbers
Hankel Matrix and Moments (Hamburger): a sequence (m_k) is the moment sequence of a positive measure on R iff all Hankel matrices (m_(i+j))_(0<=i,j<=n) are positive semidefinite; for [0, inf) additionally the shifted matrices (m_(i+j+1))
Kronecker's Theorem: the infinite Hankel matrix (a_(i+j)) has finite rank r iff the generating function sum a_k*z**k is a rational function of degree r (poles number counted with multiplicity), basis of Prony and realization theory
Hankel Operator on Hardy Space: Gamma_phi f = P_-(phi*f) from H**2 to its complement; bounded iff phi in BMO (Nehari-Fefferman), norm = dist(phi, H**infinity) (Nehari), compact iff phi in VMOA (Hartman)
Hilbert Matrix: H_n = (1/(i + j - 1))_(i,j=1..n) is a Hankel matrix; the infinite matrix is bounded on l**2 with norm pi (Hilbert's inequality), spectrum [0, pi], determinant given by a Cauchy determinant formula
Hankel Determinants and Orthogonal Polynomials: D_n = det(m_(i+j))_(i,j=0..n-1) = prod_(k<n) h_k where h_k are norms of monic orthogonal polynomials; Hankel determinants of Catalan numbers equal 1
Hankel Determinant Evaluations: det(C_(i+j))_(i,j=0..n-1) = 1 for the Catalan numbers C_k; det(binom(2*(i+j), i+j))_(i,j=0..n-1) = 2**(n-1) for the central binomial coefficients
Hankel Matrix in Signal Processing: the Hankel matrix of a signal (a_(i+j)) has rank equal to the number of exponentials in a sum of damped exponentials (singular spectrum analysis, Prony, ESPRIT, matrix pencil), SVD-based denoising by Cadzow iteration
Hankel Norm Model Reduction (AAK): best approximation of a linear system by a lower McMillan degree system in the Hankel norm (largest Hankel singular value) has error equal to the next Hankel singular value (Adamjan-Arov-Krein)
Hankel Contour (Loop Integral): a contour from -inf below the negative real axis, around the origin counterclockwise, back to -inf above the axis; Hankel's formula 1/Gamma(z) = (1/(2*pi*i)) int_H e**t*t**(-z) dt (see the residues catalog)
Riemann's Contour Representation of Zeta: zeta(s) = -(Gamma(1 - s)/(2*pi*i)) int_(+inf)^((0+)) (-t)**(s-1)/(e**t - 1) dt (Whittaker-Watson loop around the positive real axis, s not in {1, 2, 3, ...}), continuing zeta to C minus {1}
Hankel Contour for Coefficient Asymptotics: [z**n] f(z) = (1/(2*pi*i)) int_H f(z)*z**(-n-1) dz around the dominant singularity; Flajolet-Odlyzko transfer theorem (see the residues catalog)
Schlaefli-Hankel Loop for Bessel Functions: J_nu(z) = ((z/2)**nu/(2*pi*i)) int_(-inf)^((0+)) e**(t - z**2/(4*t)) * t**(-nu-1) dt (loop around the negative real axis, valid for all z)
Hankel's Expansion (Asymptotic): J_nu(x) = sqrt(2/(pi*x))*(P(nu, x)*cos(chi) - Q(nu, x)*sin(chi)), chi = x - (nu/2 + 1/4)*pi, P and Q asymptotic series in 1/x with coefficients a_k(nu) = product_(j=1..k) (4*nu**2 - (2*j - 1)**2)/(k!*8**k) (also called Hankel's asymptotic expansion; used in numerical evaluation of J_nu)
Hankel Transform of Sequences (Combinatorics): the Hankel transform of an integer sequence (a_n) is the sequence of determinants det(a_(i+j))_(0<=i,j<=n), an invariant of the binomial transform (not related to the integral transform)

==================== FALLBACK AND APPROXIMATION METHODS: HANKEL ====================

Hankel Fallback Diagnosis - Choosing a Method When No Catalog Row Applies:
Hankel diagnosis table first: try the Gaussian, exponential, Lipschitz-Hankel, Weber, Weber-Schafheitlin and Sonine rows, the scaling, derivative (Bessel operator) and Parseval rules, and the reduction of half-integer orders to sine or cosine transforms; only when no row matches use the fallbacks below. Discrete Hankel material (QDHT matrices, Ogata, FFTLog tables, Fourier-Bessel and Dini series, Bessel zeros) is already in the discrete Hankel-Mellin-KL catalog and is cited, not repeated, here.
Hankel diagnosis by order: nu = -1/2 is the cosine transform and nu = 1/2 the sine transform of r**(1/2)*f, so use the Fourier fallbacks; nu = l + 1/2 is a spherical Bessel transform; nu = 0 and 1 are the 2D radial Fourier transform and its gradient partner; large nu (above 20) needs the turning-point rule below; non-integer nu needs general Bessel evaluators.
Hankel diagnosis by decay of f: f decaying faster than any power with smooth r**nu-parity at 0 means plain quadrature of r*f*J_nu is spectral in the right variables; f ~ r**(-p) with p <= 2 gives conditionally convergent or oscillatory tails (Longman, Ogata, contour); f with a jump at r0 > 0 gives F(k) = O(k**(-3/2)) so any k-sampled method needs sampling density tied to that decay.
Hankel diagnosis by what is wanted: one value F(k) use Ogata or adaptive quadrature; F on a log-spaced k grid use FFTLog (O(N log N)); F on Bessel zeros of a finite disk use QDHT (see the discrete catalog) or Fourier-Bessel series; F of noisy projections use Abel inversion families; asymptotics of F for large k use endpoint and singularity rules.
Hankel diagnosis cost ladder: closed form O(1); Ogata double-exponential about 50 to 200 Bessel evaluations per k; Gauss-Legendre per half-period panels 200 to 2000 per k; FFTLog O(N log N) for the whole k grid with N = 256 to 8192; QDHT matrix-vector O(N**2) (O(N log N) with the fast variants); Hankel via 2D NUFFT of radial data O(M**2 log M).
Hankel diagnosis failure signs: F(k) oscillating with period 2*pi/(L) in log-space after FFTLog is ringing from wrap-around; a QDHT round trip that does not reproduce f to 1e-12 for nu not equal to plus or minus 1/2 is the expected non-orthogonality; a Bessel quadrature that changes in the 3rd digit when r_max doubles is a slowly decaying tail.
Hankel diagnosis normalization: confirm which convention is used (symmetric H_nu with kernel J_nu(k*r)*r, or 2*pi times it for the 2D Fourier transform, or 1/(2*pi) in inverse); test the pipeline with exp(-r**2/2) which maps to exp(-k**2/2) for nu = 0 in the symmetric normalization before touching real data.
Hankel diagnosis round-trip rule: transform and invert; the symmetric H_nu is an involution so H_nu(H_nu f) = f exactly in the continuous case; the discrete round-trip error measures band-limit and truncation, not the arithmetic.

Direct Quadrature Of The Hankel Integral And Its Euler-Maclaurin Pitfall:
Plain trapezoid on the half line: for f smooth and rapidly decaying the integrand r*f(r)*J_0(k*r) is odd in r, so the trapezoid sum on [0, R] has Euler-Maclaurin corrections at r = 0 of order h**2; measured for exp(-r**2/2) at k = 2.3: error 2.2e-2, 5.3e-3, 1.3e-3 for h = 0.5, 0.25, 0.125 (ratio 4, order 2, not spectral). Do not use the trapezoid rule on [0, inf) for Hankel integrals.
Endpoint-corrected rules: use Gauss-Legendre panels on [0, R] (error spectral per panel, 16 to 32 nodes per panel with panel length below the half-period pi/k), or the trapezoid with Gregory or Euler-Maclaurin endpoint corrections (error O(h**(2m)) with m correction terms), or substitute r = sinh(t) / the exp-sinh map; Gauss-Legendre with 2*(k*R/pi) panels gives 12 to 15 digits.
Bessel factor by the integral representation: J_n(x) = (1/pi) int_0^pi cos(n*t - x*sin t) dt is a periodic integral so the trapezoid with M points converges geometrically once M exceeds x + 30 (error close to the magnitude of J_M(x)); cost O(M) per evaluation, convenient and exactly stable for 0 <= x <= 200 (used in the checks of this part; not the fast route).
Panel selection with the number of zeros: the number of oscillations in [0, R] is k*R/pi; allocate one Gauss-Legendre panel per half-period and sum the panels as an alternating series; the sum is then accelerated (Longman/Euler transformation) instead of being extended to large R.
Longman method: integrate between consecutive zeros of J_nu(k*r) to obtain terms u_j of an alternating series, then apply Euler transformation or the epsilon algorithm; convergence is geometric when f is smooth and monotone beyond a point and a poor choice when f has its own oscillations that beat with the Bessel zeros (Lucas-Stone fix below).
Lucas-Stone method: Gauss-Legendre between zeros of the Bessel function with a Wynn epsilon algorithm or Levin u transformation on the partial sums, and a switch to the Bessel asymptotic form J_nu(x) ~ sqrt(2/(pi*x))*cos(x - nu*pi/2 - pi/4) at large x; limitations when f varies on the scale of the half-period.
Ogata double-exponential formula for the Hankel integral: I = int_0^inf f(x)*J_nu(x) dx is approximated by pi * sum_(k>=1) w_k * f(x_k)*J_nu(x_k)*psi'(h*xi_k) with x_k = pi*psi(h*xi_k)/h, psi(t) = t*tanh((pi/2)*sinh t), xi_k = j_(nu,k)/pi and w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k); the nodes approach the Bessel zeros double-exponentially so the sum converges like exp(-c/h) with N = O(1/h) nodes (about 50 to 200 for 12 digits; the double-exponential convergence statement is from Ogata 2005 and not machine-checked in this part).
Ogata scaling rule: for the transform F(k) = int f(r)*J_nu(k*r)*r dr write x = k*r and integrand g(x) = f(x/k)*x/k**2; the same nodes then serve all k after rescaling, and the cost per k is the node count N (about 100) multiplied by one J_nu evaluation; precompute J_nu and w_k tables for fixed h, nu.
Ogata failure modes: f not analytic in the right half plane (singularity at small x) makes the double-exponential convergence algebraic; f with an oscillation not like the Bessel kernel breaks the zero-matching; for f(x)*x**(nu+1) growing at infinity no convergence; use h = 1/(2**m) halving until two successive values agree.
Levin-type collocation for Bessel integrals: write int f(x)*J_nu(k*x) dx by solving the ODE system for the anti-derivative vector with the Bessel pair (J_nu, J_(nu+1)) via the Levin collocation with Chebyshev nodes; cost independent of k (O(m**3) for m nodes) and accurate when f is smooth and not oscillatory, spectral for analytic f; fails near the origin where the kernel is not oscillatory (switch to Gauss-Legendre for kx < 1).
Filon-Bessel and Filon-Clenshaw-Curtis rules: expand f by Chebyshev polynomials on a panel and integrate each T_j(x)*J_nu(k*x) exactly with modified moments from three-term recurrences (backward recurrence for stability); cost O(m) per panel, error equals the Chebyshev truncation of f and is independent of k for k*h >> 1.
Evans-Webster method: Filon-type with Bessel kernel using a Gauss-Legendre expansion of f and moments by solving the inhomogeneous Bessel differential equation; same order as Filon-Bessel with simpler implementation but less stable moments for k*h >> 1.
Adaptive Gauss-Kronrod with oscillatory weight: QUADPACK-type QAWF idea for sin and cos Fourier integrals does not cover the Bessel weight; for Bessel use per-zero panels plus extrapolation; failure when the panel count is 1e4 and loss of digits through cancellation of the alternating series at relative 1e-16*(sum of absolute terms)/abs(sum).
Cancellation rule: the alternating series has terms of size about 1/k**(3/2)*sqrt(2/(pi*r))*r*f(r)/(k) and sum much smaller; the loss of digits equals log10(sum of absolute terms / abs(sum)); a loss above 12 means switch to a contour method or a smooth cutoff regularization.
Bessel order and turning point: J_nu(k*r) is below 1e-16 relative for k*r < nu - 3*nu**(1/3) (turning point at k*r = nu, Airy width nu**(1/3)); start quadrature at r_min = (nu - 3*nu**(1/3))/k for nu >= 10 (saves evaluation and prevents underflow), and compute J_nu there by uniform asymptotics, not by the ascending series.

Fast Hankel Transform Algorithms On Logarithmic Grids (FFTLog And Relatives):
Siegman and Talman log-grid method: with r = r0*exp(a*x) and k = k0*exp(a*y) the Hankel integral F(k)*k becomes an additive (cross-)correlation of f(r)*r**2 and the kernel J_nu(k0*r0*exp(a*(x+y)))*exp(a*(x+y)), evaluated by FFT in O(N log N) (Siegman 1977 quasi fast Hankel transform; Talman 1978); the kernel is sampled with bandwidth growing like exp(a*(x+y)), so the log grid must cover the full range of k*r.
FFTLog (Hamilton 2000) (fallback): the biased function f(r) times a power of r set by q is transformed by an FFT in ln r, multiplied by the analytic kernel U_nu(q + i*omega) = 2**(x-1)*Gamma((nu+1+x)/2)/Gamma((nu+1-x)/2) with x = q + i*omega (the exact Mellin transform of the Bessel kernel, so no quadrature of J_nu is needed), and inverse-FFT'd; the bias q must lie in the convergence range -nu - 1 < q < 1/2; cost O(N log N), about 10*N*log2(N) flops.
FFTLog bias selection: with q = 0 the unbiased transform requires f*r**(1/2) to decay at both ends of the grid; choose q so that f(r)*r**(1/2+q) is flat or decaying at both ends; the kernel is singular at nu + 1 + q = 0, -2, -4 etc., so avoid these values; for a function with f ~ r**a at 0 and r**(-b) at infinity use q between -a - 3/2 and b - 3/2 mid-range.
FFTLog low-ringing condition: the product k0*r0 is chosen so that the phase of the kernel U_nu(q + i*pi/a) at the Nyquist frequency vanishes (or is a multiple of 2*pi), found by a one-dimensional root search; this removes the ringing at the grid ends; with a bad choice the ringing has amplitude comparable to the edge values of the biased integrand and decays slowly into the grid.
FFTLog wrap-around: the FFT assumes periodicity in ln r with period L = N*a, so a function not negligible at both ends contaminates the opposite end of k with relative error equal to the edge value of the biased integrand; pad with zeros or power-law extension and discard the padded range (use 2 to 4 extra decades).
FFTLog resolution: the log step is a = ln(r_max/r_min)/N and the transform is limited by Nyquist in the log variable; N_d = 10 points per decade gives about 6 to 8 digits for smooth f and 30 points per decade about 12 digits when f is analytic in the strip abs(Im ln r) < pi/2.
FFTLog error law: for f analytic in a strip of half-width d in ln r the sampling error is exp(-2*pi*d/a) (same law as log-trapezoid for Mellin); for the Gaussian f = exp(-r**2/2) with d = pi/4 (decay along the diagonal) the formula gives about exp(-pi**2/(2*a)) for the unbiased transform.
FFTLog failure with f(0) nonzero for nu = 0: the 2D radial Fourier transform of f decays only like 1/k**2 times the mean value, so the high-k tail wraps around; remove the tail analytically (subtract c*exp(-r**2/s**2) and add its exact transform) before FFTLog.
Hamilton continuation: FFTLog works with complex mu; for fractional orders or non-integer q the kernel is evaluated by the log-Gamma function (Stirling series 12 terms) on the imaginary line; the cost of the kernel (one Gamma ratio per frequency) is O(N) and negligible compared with the FFT.
Cree-Bones and Candel algorithm families: Cree and Bones 1993 reviewed Hankel numerical methods (direct quadrature, projection-slice with Abel and Fourier, Fourier-Bessel series, log-grid FFT), and Candel 1981 gave an early FFT based Hankel algorithm; the practical lesson is that log-grid FFT methods give 3 to 6 digits for ordinary N and that Fourier-Hankel-Abel gives O(N log N) with interpolation error; use these for historical comparison and for validating new codes.
Hansen fast Hankel algorithm: Hansen 1985 (IEEE Trans. ASSP) uses a recursive formulation based on exponentially weighted linear sums producing the Abel transform and Fourier transform of an array with O(N) cost per stage; accuracy about 1e-3 to 1e-4 for 100 points; used as a fast stage in Hansen-Law inversion (see the noisy-data chapter).
Fast Hankel by Chebyshev or Jacobi expansions: expand f on [0, R] in Chebyshev (or Gauss-Jacobi with weight r**nu) polynomials, precompute the coefficient integrals of T_j(r)*J_nu(k*r)*r by recurrences, and compute F(k) by a matrix-vector product with N terms; Townsend 2015 (SIAM J. Numer. Anal.) uses Bessel asymptotics and FFT to reach O(N (log N)**2 / log log N) for the discrete Hankel transform of order nu with N points (stated from the abstract; not machine-checked here).
Quasi-fast Hankel transform accuracy versus QDHT: the log-grid methods have a spectral error in the sampling step and a leak error through the grid ends; the QDHT has a truncation-and-band-limit error and a loss of orthogonality for nu not equal to plus or minus 1/2; choose by data: log-spaced data use FFTLog, equispaced data use QDHT or the Fourier-Hankel-Abel cycle.
Interpolation from a uniform to a log grid: use cubic spline on ln r (error O(a**4)) or the exact moment-preserving sinc interpolation in ln r; linear interpolation gives O(a**2) and destroys the spectral accuracy of FFTLog.
Hankel transform from 2D NUFFT: write the 2D Fourier transform of a radial function sampled on a polar grid as a type-1 NUFFT with M points per direction and cost O(M**2 log M + M**2*log(1/eps)**2); suitable when the data are not radial (full 2D) and wasteful for radial symmetric data, which should use the 1D Hankel.
Gauss-Hankel (Bessel-weight) quadrature: use the Gauss-type rule with weight J_nu(k*r) r**(nu+1) from Chebyshev moments (Lanczos on modified moments) for fixed k; its cost is O(n**2) to build and then O(n) per f, with polynomial exactness degree 2n - 1 for the f-factor; ill-conditioned moments for k*R large (use Filon-type there).

Quasi-Discrete And Discrete Hankel Matrices - Accuracy Laws And The Order Caveat:
QDHT orthogonality caveat: the symmetric matrix T_(mn) = 2*J_nu(j_m*j_n/S)/(S*abs(J_(nu+1)(j_m))*abs(J_(nu+1)(j_n))) (S = j_(nu,N+1)) satisfies T**2 = I exactly only for nu = +1/2 and nu = -1/2 (where it reduces to a discrete sine or cosine matrix); for other orders T is only approximately orthogonal; measured max abs(T**2 - I) for nu = 0 is 1.1e-7 (N = 16) and 1.5e-8 (N = 32) while for nu = 1/2 it is 2.4e-15 and 5.8e-15, rounding level.
QDHT consequence: a round trip with T is accurate only to the T**2-I defect plus band-limit error; the defect for nu = 0 decreases about 7 times when N doubles from 16 to 32 in the measured case; do not claim machine-precision self-inverse behavior for integer orders and do not use T as an exact orthogonal transform in an adjoint-consistency test unless nu = +-1/2.
QDHT quadrature interpretation: T is a Fourier-Bessel series evaluated at the zeros under the band-limit assumption F(V) = 0 at V = S/R, so the discretization errors are the truncation of f at R (error about int_R^inf abs(f)) and the aliasing of F above V; the choice N = V*R/pi balances the two for a Gaussian with width a (R = 6*a, V = 6/a gives N about 11.5).
QDHT versus Baddour-Chouinard DHT: the Baddour-Chouinard matrix Y_(mn) = (2/j_(nu,N))*J_nu(j_m*j_n/j_N)/J_(nu+1)(j_n)**2 is derived from the Fourier-Bessel series of a band-limited function and is stated to have discrete orthogonality in their weighted form; it is the discrete variant to prefer when exact discrete Parseval is needed (check numerically for the weighted form before use; not machine-checked here).
QDHT cost and structure: O(N**2) memory and flops for the dense matrix (about 2*N**2 flops per transform); N = 1000 costs 2e6 flops per apply and 8 MB; precompute T once per (nu, N) using Bessel zeros (McMahon start plus Newton) in O(N) and J_nu in O(N**2).
Zero computation for QDHT: McMahon asymptotic j_(nu,m) ~ beta - (mu - 1)/(8*beta) with beta = (m + nu/2 - 1/4)*pi and mu = 4*nu**2, then 3 to 5 Newton steps x -> x + J_nu(x)/J_(nu+1)(x) (the derivative of J_nu equals nu*J_nu/x - J_(nu+1)); for small m and large nu use Olver uniform expansions or Airy-zero starts to avoid missing zeros.
Bessel zero spacing: j_(nu,m+1) - j_(nu,m) tends to pi from above for abs(nu) > 1/2 and from below for abs(nu) < 1/2 (equal to pi for nu = 1/2); this controls the log-sampling needed by Ogata and the radial resolution of QDHT near the origin.
Fourier-Bessel series on a disk: f(r) = sum_m c_m*J_nu(j_m*r/R), c_m = 2/(R**2*J_(nu+1)(j_m)**2) * int_0^R f*J_nu(j_m*r/R)*r dr; coefficient decay is O(m**(-3/2)) if f(R) is not zero, O(m**(-5/2)) with f(R) = 0 and f'(R) nonzero, and spectral only for f = r**nu*g(r**2) with all boundary derivatives vanishing at R; the Gibbs phenomenon appears at r = R when f(R) is nonzero.
Dini and Neumann series: for Robin or Neumann conditions at r = R use the roots of k*J_nu'(k*R) + h*J_nu(k*R) = 0 instead of the Bessel zeros; these functions are orthogonal with their own normalization (see the Dini rows of the catalog and the discrete catalog); compute the roots by Newton from Bessel-zero starts.
Series for functions on [0, R] with f(R) not zero: subtract a smooth lift g(r) (e.g. f(R)*(r/R)**nu) so f - g vanishes at R, series for f - g converges like O(m**(-5/2)), and add the analytically transformed g; reduces the error by factor m.
Spherical Bessel transform: the l-th order transform with kernel j_l(k*r)*r**2 is the Hankel transform of order l + 1/2 of f(r)*r**(1/2) (j_l(x) = sqrt(pi/(2*x))*J_(l+1/2)(x)); use FFTLog with mu = l + 1/2 or the Ogata rule; for l = 0 it equals the sine transform with weight, handled by FFT of r*f(r).
Radial transforms in d dimensions: F(k) = (2*pi)**(d/2)*k**(1 - d/2) int f(r)*J_(d/2-1)(k*r)*r**(d/2) dr; d = 2 uses nu = 0, d = 3 uses nu = 1/2 (sine transform of r*f), d = 4 uses nu = 1; the Hankel route replaces a d-dimensional FFT (N**d log N) by an O(N log N) transform, the speed-up factor N**(d-1).
Zernike and Bessel-Fourier mode transforms: the angular mode m of a planar function transforms with order nu = abs(m) so the 2D FFT of a non-radial function is a sum of Hankel transforms of orders m = 0 to M (Fourier-Hankel decomposition); cost O(M*N log N) for M modes, accurate when the angular spectrum is concentrated below M.

Accurate Evaluation Of Bessel Functions In The Kernel:
Ascending series: J_nu(x) = (x/2)**nu * sum_k (-x**2/4)**k/(k!*Gamma(nu+k+1)); terms grow to about exp(x)/sqrt(2*pi*x) before cancelling, so loss of digits is about x/ln(10) and the series is used only for x < 8 in double precision.
Hankel asymptotic expansion for large argument: J_nu(x) = sqrt(2/(pi*x))*(P*cos(chi) - Q*sin(chi)), chi = x - (nu/2 + 1/4)*pi, with P, Q asymptotic series in 1/x; each term has smaller size until the term index about 2*x; truncation error is bounded by the first omitted term when index > nu/2 - 1/4; usable for x > max(25, nu**2/2).
Miller backward recurrence: J_(n-1)(x) = (2*n/x)*J_n(x) - J_(n+1)(x) is stable backward for n > x and unstable forward; start at N = n_max + 20 + sqrt(40*n_max) with J_(N+1) = 0, J_N = 1 and normalize by the identity 1 = J_0 + 2*sum_(k>=1) J_(2k) (or J_0 and the Neumann sum), which gives all orders at the cost O(N) and relative accuracy 1e-15.
Forward recurrence for Y: Y_(n+1)(x) = (2*n/x)*Y_n(x) - Y_(n-1)(x) is stable in the forward direction because Y_n grows with n; compute Y_0 and Y_1 by Temme series (x < 2) or asymptotics (x > 25), and use the Wronskian J_(n+1)*Y_n - J_n*Y_(n+1) = 2/(pi*x) as a one-line check of the pair.
Temme method for small x and fractional order: series with Gamma ratio functions for nu in [-1/2, 1/2] and Steed continued fraction CF1 and CF2 for x > 2, then recurrence up to the required order (Numerical Recipes bessjy algorithm); accuracy about 1e-15 for 0 <= nu <= 100 and x <= 1e3.
Uniform asymptotic expansions (Debye and Olver): for nu large and x = nu*z fixed ratio J_nu(nu*z) ~ exp(nu*eta(z))/(sqrt(2*pi*nu)*(1+z**2)**(1/4)) with a series in 1/nu, valid away from the turning point z = 1, and Airy-type uniform expansion of Olver valid at z = 1 with the Airy function Ai(nu**(2/3)*zeta); error O(nu**(-N)) for N terms with 3 to 5 terms giving about 1e-12 at nu = 50.
Amos algorithm: Amos Fortran package selects among series, Miller, Wronskian-normalized recurrence and uniform asymptotics by the region of (abs(z), nu), with complex z and fractional order, error about 1e-14; failure only at extreme arguments (abs(z) > 1e5 with loss of argument-reduction digits); the safe path for complex wave numbers in Hankel transforms with lossy media.
Argument reduction in the phase: the phase x - (nu/2 + 1/4)*pi loses digits when x is large (1e8) by the representation of x mod 2*pi; use extended precision for the phase or Cody-Waite style split of pi; error 1e-16*x in the phase.
Bessel derivative and ratio: J_nu'(x) = (J_(nu-1) - J_(nu+1))/2 and ratio J_(nu+1)/J_nu by the continued fraction (Lentz) converge in about x + 10 steps; the ratio avoids overflow for Dini and zero finding.
Accuracy test of the kernel: check J_0 and J_1 against the Wronskian-type identity J_0**2 + 2*sum_(k>=1) J_k**2 = 1 and the addition formula; a failed identity at 1e-14 flags a bad region switch in the implementation.
Cost of kernel evaluations: the Hankel integral with N nodes and M frequencies needs N*M kernel values; use the product-form J_nu(k*r) at nodes r_i and k_j by recurrence in r_i (angle-addition recurrence of the asymptotic phase) or in order, and cache tables when k and r grids are fixed; typical speed 1e7 to 1e8 evaluations/s.

Singular And Slowly Decaying Integrands: Tails, Regularization, Contours:
Algebraic tail with the kernel: f(r) ~ c*r**(-p) with 0 < p <= 2 makes r*f*J_nu(k*r) conditionally convergent when p > 3/2 and divergent otherwise; handle by Abel or Gauss summation: F(k) = lim_(eps->0) int f(r)*exp(-eps*r**2 or eps*r)*J_nu(k*r)*r dr, evaluated for eps = 2**(-j)*eps0 and Richardson extrapolated (error O(eps) for exp(-eps*r) and O(eps) again for Gaussian damping).
Subtract-and-add tails: subtract c*r**(-p) (or a function with a known Hankel pair such as exp(-a*r)/r with transform 1/sqrt(k**2 + a**2) for nu = 0) so the remainder is integrable absolutely, transform the remainder numerically and add the exact transform; accuracy limited by the next term c2*r**(-p-1).
Non-decaying constant part: f = 1 has the distributional Hankel transform delta(k)/k for nu = 0 and no numerical quadrature is meaningful; subtract the constant (or a Gaussian-tapered constant with exact transform) and add the delta term analytically.
Hankel contour deformation: write J_nu = (H1 + H2)/2 with H1 and H2 the Hankel functions of first and second kind, rotate the r contour into the upper half plane for the H1 part (and lower for H2), where H1(k*r) decays like exp(-k*Im r); for f analytic and decaying in the sector the integral becomes non-oscillatory and spectral with Gauss-Laguerre-type nodes; the relation K_nu(z) = (pi/2)*i**(nu+1)*H1_nu(i*z) then reduces the integrals to K_nu kernels.
Contour deformation failure: f with a pole or branch cut inside the sector contributes residues or a branch integral; add the residue by Cauchy and account for the branch-cut discontinuity; Sommerfeld-type integrals have exactly these (surface wave and branch-cut terms) and a rotation angle limited by the nearest singularity angle.
Branch point at the origin: kernel r**(nu+1) near 0 with f ~ r**(-a) converges when nu + 2 - a > 0; the substitution r = u**m with m = 1/(nu + 2 - a) or Gauss-Jacobi with weight r**(nu+1-a) removes the singularity; the plain Gauss-Legendre rule has an error O(n**(-2*(nu+2-a))).
Weber-Schafheitlin integrals as test and building block: int_0^inf J_mu(a*t)*J_nu(b*t)*t**(-lambda) dt is a hypergeometric function of (a/b)**2 for a < b with explicit gamma ratios (catalog row); discontinuous at a = b so any quadrature near a = b has an error O(1/(1 + abs(a - b)*R)) from the truncation at R.
Lipschitz-Hankel as a reference pair: int_0^inf exp(-a*r)*J_0(k*r) dr = 1/sqrt(a**2 + k**2) is a test with exponential decay; its truncated integral at R is exact within exp(-a*R)/a so R = 37/a gives 16 digits, and the integrand has no oscillation issue when a >> k.
Truncation with smooth window: multiply f by a smooth cutoff w(r/R) (C-infinity bump) to remove the endpoint truncation singularity, the error is the transform of f*(1 - w) which decays like the smoothness of w; use a raised cosine or the error-function window with transition width at least 10 half-periods.
Slowly decaying oscillatory tails by Levin u transformation on the half-period sums: gives 8 to 10 digits from 30 terms when the tail behaves like r**(-p)*cos(k*r + phase); the transformation fails if two different frequencies (beating) occur, then use the Ogata-type rule with the beating frequency treated by Levin collocation.
Distributional transforms: the Hankel transform of r**a with Re(a) in a bad range is defined by analytic continuation, 2**(a+1)*k**(-a-2)*Gamma((nu+a+2)/2)/Gamma((nu-a)/2), as a distribution; use it as the exact tail and never integrate numerically (the integral diverges); a numerically computed value for such f is an artifact of the cutoff.
Endpoint cancellation near the origin: for nu large the product r**(nu+1) is tiny and f must be sampled on a mesh that resolves r**nu behavior; transform the variable t = r**(nu+2) for large nu or use Gauss-Jacobi nodes.
Large-argument cancellation: for kernel k*r > 1e6 plain evaluation of J_nu loses 6 digits in the phase; use the asymptotic form with extended precision phase, or restrict the integral by Levin or contour methods to k*r below 1e4.

Higher Order, Half-Integer Cases And Reductions To Fourier Transforms:
Half-integer order reduction: H_(1/2){f}(k) = sqrt(2/(pi*k))*int f(r)*r**(1/2)*sin(k*r) dr and H_(-1/2){f}(k) = sqrt(2/(pi*k))*int f(r)*r**(1/2)*cos(k*r) dr, so the Hankel transform of order 1/2 or -1/2 is a Fourier sine or cosine transform computed by FFT (O(N log N), see the Fourier fallback chapters); the QDHT with these orders is exactly orthogonal (discrete sine/cosine matrices), as measured above.
Order l + 1/2 as finite sums: J_(l+1/2)(x) is a finite sum of sin, cos and powers of x, so the transform of order l + 1/2 reduces to l + 1 sine or cosine transforms of r**j*f(r) with j up to l; the conditioning is poor for large l at small k*r (cancellation); use recurrence on moments instead.
Order recurrence in the transform domain: the identity J_(nu-1)(x) + J_(nu+1)(x) = (2*nu/x)*J_nu(x) gives F_(nu-1)(k) + F_(nu+1)(k) = (2*nu/k)*int f(r)*J_nu(k*r) dr, so neighboring orders of a transform follow from one unweighted integral; use it to generate F_1 from F_0 and an unweighted transform, with care for the cancellation at small k.
Derivative identities: J_nu'(x) = (J_(nu-1)(x) - J_(nu+1)(x))/2 and d/dx[x**nu*J_nu(x)] = x**nu*J_(nu-1)(x), so the derivative of F_nu in k is a combination of transforms of r*f with orders nu-1 and nu+1; use these identities for exact differentiation of F and not finite differences.
Hankel order mismatch from angular modes: for an angular dependence exp(i*m*theta) in 2D the radial transform has order abs(m); applying order 0 to a vortex-like field gives wrong (shifted) results; always match nu = abs(m).
Hankel transform and Fourier-Bessel in disk: for nu = integer and f supported in the disk, the 2D Fourier transform of f*exp(i*m*theta) equals 2*pi*(-i)**m*exp(i*m*phi)*H_m{f}(k) (catalog row), and zero-padding the 2D FFT gives F on a Cartesian grid; the cost O(N**2 log N) and the aliasing error of the periodic extension, exactly like the Fourier fallbacks.
Mellin route to the Hankel transform: M_k[F](s) = 2**(s-1)*Gamma((nu+s)/2)/Gamma((nu-s)/2+1)*M_r[f](2-s), so a Hankel transform is a Mellin multiplier; this gives (a) exact transforms of power laws, (b) FFTLog derivation, (c) a way to compute F from f known as a sum of Mellin-Barnes poles (see the Mellin catalog), and (d) asymptotics of F for large k from the poles of M_r[f].
Parseval and Hankel for inner products: int f*g*r dr = int F*G*k dk in the symmetric normalization; the identity is used to compute an integral in whichever domain is cheaper, and as the error indicator of a numerical transform: the computed norm of F must match the norm of f to within the quadrature error.
Convolution theorem: the 2D convolution of radial functions has Hankel transform equal to the product (with 2*pi) in the 2D Fourier normalization, and the 1D Hankel does not diagonalize the 1D radial convolution; compute the product in k space then invert; cost O(N log N) with FFTLog.
Hankel transform of functions with logs: f(r) = r**a*ln(r) is obtained by differentiating the power-law Hankel pair with respect to a, which gives psi (digamma) terms: d/da [2**(a+1)*Gamma((nu+a+2)/2)/Gamma((nu-a)/2)] = (that product)*(ln 2 + (1/2)*psi((nu+a+2)/2) + (1/2)*psi((nu-a)/2)); use exact differentiation, not finite differences.

Asymptotics For Large k And Singularity-Based Approximations:
Large-k rule at the origin: if f(r) ~ c*r**a as r -> 0 (not an r**(nu+2j) term) then F(k) ~ c*2**(a+1)*Gamma((nu+a+2)/2)/Gamma((nu-a)/2)*k**(-a-2), because the Mellin pair has this pole of M_r[f]; terms with a = nu + 2j vanish (smooth even case) and the leading term comes from the first non-vanishing a, giving spectral decay for f = r**nu*g(r**2) analytic.
Large-k rule at an interior discontinuity: a jump Delta of f at r0 > 0 gives F(k) ~ -Delta*sqrt(2*r0/pi)*k**(-3/2)*sin(k*r0 - nu*pi/2 - pi/4) (from the boundary term of the integral of the Bessel asymptotics); a kink gives order k**(-5/2), so the sampling in k must resolve oscillations of period 2*pi/r0.
Stationary phase for oscillating f: for f = A(r)*exp(i*phi(r)) the Bessel kernel contains exp(+-i*k*r), and a point r* with phi'(r*) = -+k gives the contribution A(r*)*sqrt(r*/(k*abs(phi''(r*))))*exp(i*(phi(r*) -+ k*r* + sign*pi/4 - phase)), of order k**(-1/2); requires phi'' nonzero and r* away from 0 (for chirped beams and zone plates).
Hankel asymptotics by Mellin poles: the full expansion in k of F(k) = sum of residues of M_r[f](2-s)*kernel(s)*k**(-s) at poles of M_r[f] to the right; poles of the kernel Gamma((nu+s)/2) at s = -nu - 2j give the small-k expansion (moments of f); a combination yields the whole-range matching.
Small-k expansion: F(k) = sum_j (-1)**j*(k/2)**(2j+nu)/(j!*Gamma(nu+j+1))*m_(2j+nu+1) with m_p = int f(r)*r**p dr (moments), valid when all moments converge; ill-conditioned for k*R above 5 due to cancellation (digits lost about 0.87*k*R); use only k*R < 3.
Large-argument expansion by integration by parts: for f smooth and k large, repeated integration by parts with the recurrence d/dr(r**(nu+1)*J_(nu+1)) = r**(nu+1)*J_nu gives F(k) = sum of boundary terms at r = 0 and R and decays like the first non-vanishing boundary derivative; a numerical test: compute F by quadrature and compare with the leading term at k = 50, 100, 200 and check the scaling exponent.
Uniform asymptotics near the turning point: when f(r) has a peak near r = nu/k the Airy-type transition changes the power from k**(-1/2) to k**(-1/3); the large-nu Hankel transform needs the Airy-scale uniform expansion, with the main contribution from a window of width nu**(1/3)/k around the turning point.
Method of steepest descent for Hankel integrals with a large parameter: write J_nu = (H1 + H2)/2 and deform each with saddle points of the phase; the saddle expansions and the boundary-term expansion are combined by the Bleistein uniform method when the saddle approaches an endpoint; error O(k**(-N)) for N terms; cross-check numerically at three k.
Normalization of Fourier-Bessel coefficients: J_(nu+1)(j_m)**2 ~ 2/(pi*j_m) with j_m ~ pi*m, so the factor 1/J_(nu+1)(j_m)**2 in c_m grows like pi**2*m/2; raw coefficient integrals must therefore decay faster than 1/m for the series to converge, which is the origin of the O(m**(-3/2)) decay statement when f(R) is not zero.
Dimension-lifting check: radial f(r) in dimension d has transform F(k) with decay set by the lowest singular exponent in r; for f = exp(-r) (a cone point at r = 0) in d = 3 the transform decays like k**(-4) (the singular term r**1 gives k**(-d-1)); verify numerically with the closed form 8*pi/(1 + k**2)**2 as a regression test.

Noisy Data, Abel Inversion And Fourier-Hankel-Abel Cycle:
Abel-Fourier-Hankel cycle: for radial f the Abel transform A(x) = 2*int_x^inf f(r)*r/sqrt(r**2 - x**2) dr, the 1D Fourier transform of A and the 2D radial Fourier transform of f coincide: FT_1D[A f](k) = 2*pi*H_0{f}(k) in the 2*pi normalization; checked numerically for f = exp(-r**2): A(x) = sqrt(pi)*exp(-x**2), FT = pi*exp(-k**2/4); at k = 1.3 the trapezoid computation agreed to below 1e-15 (h = 0.1 in x, 0.05 in the Abel integral).
Abel transform numerics: with the substitution r = sqrt(x**2 + u**2), A(x) = 2*int_0^inf f(sqrt(x**2 + u**2)) du removes the endpoint inverse-square-root singularity and is smooth, so the trapezoid (exponentially convergent for analytic decaying f) works; the direct form in r has an O(h**(1/2)) error.
Abel inversion ill-posedness: the Abel transform is a half-order integration, so the inverse f(r) = -(1/pi)*int_r^inf A'(x)/sqrt(x**2 - r**2) dx is a half-order differentiation: noise amplification is of the order sqrt of the resolution and worst near the center r = 0; no inversion is stable without regularization.
Tikhonov-regularized Abel inversion: minimize ||A f - y||**2 + alpha*||L f||**2 with L the second difference; the regularized solution has bias O(alpha) and variance O(sigma**2/alpha**(1/2)) type trade-off; choose alpha by the discrepancy principle or L-curve corner; cost O(N**3) dense or O(N**2) with the triangular structure.
Onion peeling (Abel inversion by successive layers): treat f as constant on N concentric shells; the projection is an upper triangular system solved by back substitution in O(N**2); simple and exactly consistent but noise at the center grows like sqrt(N) times sigma; error O(h) for smooth f.
Three-point and Dasch-type methods: the three-point Abel (Dasch 1992) uses a piecewise-linear model for A' and gives O(h**2) accuracy and lower noise than onion peeling; Dasch compared onion peeling, three-point, Hansen-Law, Fourier-expansion and BASEX style methods and concluded that the basis-function methods (BASEX) and Hansen-Law have the best noise behavior for experimental data (qualitative statement from that comparison).
Hansen-Law recursion: the inversion is replaced by a state-space (recursive exponential) filter for each radial position computed with cost O(N) per radius (O(N**2) total) and with a built-in smoothing from the exponential basis; accuracy about 1e-3 relative on a Gaussian with 100 points and low noise gain.
BASEX: expand f in Gaussian-like basis functions whose Abel transforms are known analytically (Dribinski 2002), so the inversion is a precomputed matrix multiplication with a regularization parameter; cost O(N**2) per image row, noise suppressed by the smoothness of the basis (no differentiation of data), accuracy limited by the basis resolution (about 1 percent at the central line for narrow peaks).
pBASEX: extension of BASEX to polar basis (radial Gaussians times Legendre polynomials) for angular distributions in photoelectron imaging (Garcia 2004); requires cylindrical symmetry of the 3D distribution about the image axis; the fit is a linear least squares of size (number of radial functions times number of Legendre orders) against the full image, cost O(N_pixels*N_basis).
Fourier-Hankel-Abel method for inversion: take the 1D FFT of the projection, filter in k (Hamming or Gaussian low-pass), and apply the inverse Hankel transform of order 0 with kernel k*J_0(k*r) (2*pi normalization) to get f; the noise is controlled by the low-pass; cost O(N**2) for naive Hankel or O(N log N) with FFTLog on log-spaced data.
Projection-slice (central slice) theorem: the 1D Fourier transform of the Abel projection of a radial function is a radial slice of the 2D Fourier transform; the approach extends to tomography (Radon transform) where the filtered back projection filter is |k| (a ramp, one half-derivative in each variable) and requires apodization (Shepp-Logan, Hann) for stability.
Noise propagation law for the regularized inversion: variance of the estimate at radius r is sigma**2 * sum_k abs(G(k))**2 * (weights) with G the filter; Hamming-window low-pass with cut-off k_c gives resolution 1/k_c and noise variance proportional to k_c**3 for 2D-type inverse (weight k**2 in 2D plus half-derivative); choose k_c so that resolution times SNR is balanced (unchecked here).
Selection of regularization parameter: generalized cross-validation or the L-curve on the Abel inversion; check by the residual ||A f_alpha - y|| about sigma*sqrt(N) (discrepancy principle); too small alpha produces rings at the center, too large flattens the peak and shifts the peak position by about the smoothing length.
Center-line artifact: noise in the Abel inversion accumulates at r = 0; common remedy is to fit f(r) near the center with an even polynomial in r, or to use the pBASEX or Hansen-Law with radial regularization, or to drop the first 3 points; validate on Gaussian, flat-top and ring phantoms with known projections.
Abel inversion by polynomial or spline model: represent f(r) = sum a_j*B_j(r) (even B-splines in r**2) whose Abel transforms are tabulated analytically, then solve the linear least squares problem; the error of the fit is the spline error O(h**4) for smooth f and the condition number of the system grows like N**(1/2).
Hankel transform of noisy data: the 2D radial noise in samples adds a term sigma**2*(2*pi)**2*sum r_i**2*w_i**2 to the variance of F(k) so high-radius samples dominate the variance; weight the samples with a Gauss window in r or use Wiener filtering with the signal power from a model.
Deconvolution with radial blur: f_blurred = h*f (2D convolution with radial h) becomes F_blurred = 2*pi*H_h*F in Hankel space; the division by H_h is ill-posed where H_h is small; apply the Wiener filter H*/(abs(H)**2 + noise/signal) and the Hankel transform pair computed by FFTLog.
Moment methods for radial reconstruction: estimating the radial profile from a small number of measured Hankel values by Prony-type sum of Gaussians (each term has an exact Hankel transform, a Gaussian), cost O(m**3) for m terms, ill-conditioned beyond m about 8 (condition 1e10); use as a low-order fallback.

Non-Uniform Radial Grids, Interpolation And Quadrature Design:
Radial grids and Hankel quadrature: for data on a non-uniform grid r_i use the weighted sum F(k) = sum w_i*f(r_i)*J_nu(k*r_i)*r_i with w_i from the local piecewise-polynomial integration (error O(max step**(p+1)) for degree p), but the oscillation of the kernel demands steps below pi/(2*k_max) so that the product is resolved; with fewer points the output is aliased (a Nyquist rule in r).
Nyquist rule for Hankel data: for F nonzero up to k_max the radial sampling needs dr <= pi/k_max, and for f supported on r < R the k sampling needs dk <= pi/R (the QDHT grid has exactly these spacings: dr about pi*R/S, dk = pi/R with S/R = V = k_max); do not sample at higher k than the Nyquist limit without padding.
Interpolation of F(k) between nodes: F is entire of exponential type R when f is supported in r < R, so it can be reconstructed from samples at k_m = j_m/R by a Kramer-type (Hankel sampling) series whose kernel contains k*J_nu(k*R)/(k**2 - k_m**2) (standard form, constants not machine-checked here); the error equals the aliasing above the Nyquist limit.
Zero-padding in r to refine k: extending the grid to a larger R' makes dk = pi/R' smaller (finer k) and does not add information but removes interpolation error; the QDHT with a larger R changes the sample nodes and requires a new matrix.
Quadrature on Gauss-Jacobi nodes with weight r**(nu+1): the Gauss-Jacobi (Gauss-Radau for the end R) rule on [0, R] integrates polynomials in r**2 of degree 2n-1 times the weight exactly for the integer-order f = r**nu*g(r**2); error exponential for analytic g, the nodes cluster near both ends and the Hankel integral per k costs n kernel evaluations; failure when k*R > about 2*n (not resolving the oscillation).
Adaptive panel strategy: split [0, R] into panels of length pi/k (one half-period) with 12 point Gauss-Legendre and double the panel count until the sum changes below the tolerance; for k*R about 1e3 this uses about 1e3 panels; use the Ogata rule beyond that.
Radial interpolation of data to log grid for FFTLog: use cubic splines in ln r or a rational interpolant; interpolation error O(a**4*f'''') must be below the target; for data sparse at small radii extend with a fitted power law r**a to the origin (a found from the slope) to avoid edge effects.
Hankel transform with logarithmic-polar data (r, theta) from images: the angular Fourier series gives modes m and each mode needs a Hankel transform of order abs(m); the number of modes M must exceed the angular band-limit pi*R*k_max and the radial FFTLog applies to each mode independently.
Cost law for N points: dense Hankel O(N**2), QDHT O(N**2), FFTLog O(N log N), Ogata per k O(N_nodes), Abel-Fourier-Hankel O(N log N) with interpolation; for N = 4096 the dense matrix costs 1.7e7 flops and FFTLog 3e5, so the break-even N for FFTLog against dense QDHT is about 100.
Resampling error budget: the total error of the transform of sampled data is the sum of the truncation error (tail of f beyond r_max), the sampling error (aliasing of F above k_max), the interpolation error and the roundoff of order 1e-16*N*max abs(f)*J; a budget table of these four terms with their formulas is the diagnostic to find the dominant term before refining.

Inversion, Round-Trip Consistency And Certification:
Round-trip check: apply H_nu twice (symmetric normalization H_nu**2 = I); for QDHT the residual is the defect T**2 - I (1e-7 for nu = 0, N = 16; 1e-15 for nu = 1/2) plus the band-limit and truncation errors; for FFTLog the residual is of the order of the edge values of the biased integrand and the wrap-around; plot the residual against r to see which mechanism dominates.
Parseval check: compare int abs(f)**2*r dr with int abs(F)**2*k dk using quadrature weights from the same rule; a mismatch larger than 1e-6 flags a normalization error or truncation; for QDHT the discrete Parseval identity holds for the weighted vectors only to the orthogonality defect.
Closed-form anchors: use exp(-r**2/2) to exp(-k**2/2) (nu = 0), r**nu*exp(-r**2/2) to k**nu*exp(-k**2/2) (all nu > -1), and exp(-a*r)/r to 1/sqrt(a**2 + k**2) (nu = 0) as regression tests across all methods; each anchor tests a different region (Gaussian bulk, power law at the origin, algebraic tail).
Two-method comparison: compute F(k) with Gauss-Legendre half-period panels and with Ogata at 10 values of k; agreement to 1e-10 certifies both implementations on that function class; disagreements in the large-k tail typically point to Bessel evaluation errors.
Interval-arithmetic bound for Hankel truncation: abs(int_R^inf f*J_nu(k*r)*r dr) <= int_R^inf abs(f)*r*sqrt(2/(pi*k*r))*(1 + c/(k*r)) dr for k*r > nu**2 and c about 1/2 (Bessel bound abs(J_nu(x)) <= sqrt(2/(pi*x))*(1 + O(1/x))); an explicit envelope of f then gives a rigorous truncation radius R(k) = (value) requiring only monotone decay of the envelope.
Bessel bounds for certification: abs(J_nu(x)) <= 1 for nu >= 0 real x, abs(J_nu(x)) <= (x/2)**nu/Gamma(nu+1) for x >= 0 and nu >= -1/2, and abs(J_nu(x)) <= sqrt(2/(pi*x)) for nu >= 1/2 (Landau-type bound has coefficient 0.7857 times nu**(-1/3) uniformly); use them to bound tails and the small-argument region.
Error estimator for FFTLog: compare results with N and 2N points (or two values of the bias q): the difference is the sum of the sampling error and the wrap-around; if the difference exceeds the target, extend the grid or increase q until the edges decay.
Adjoint test for discrete operators: check that <T u, v> equals <u, T v> to 1e-15 (symmetry of T for QDHT is exact; its inverse equals itself only for nu = +-1/2); use this to catch indexing and normalization mistakes before judging accuracy.
Condition numbers: an orthogonal discrete Hankel transform has condition number 1; the raw-sample QDHT introduces diagonal scalings of size sqrt(2/(pi*j_m)) so its condition number is of the order of N (ratio of extreme scalings squared, not machine-checked); for FFTLog the bias multiplies edge values by exp(q*L) with L the log range, so keep abs(q)*L below ln(1/eps) minus 3.
Failure counterexample for Hankel: f = r**(-2) at nu = 0 has divergent H_0 (non-integrable at the origin in the r dr measure only logarithmically); any quadrature returns a number depending on the lower cutoff r_min like ln(r_min), and a stable-looking value is a cutoff artifact.
Failure counterexample FFTLog: a pure power law f = r**(-1.5) (no decay at both ends) transformed by plain FFTLog with q = 0 gives ringing of amplitude 1 at the grid ends; with the bias q chosen at the center of the convergence strip the ringing disappears, and with the exact power-law Hankel pair as comparison the relative error is 1e-10.
Standard algorithm descriptions for Hankel numerics: (1) Gauss-Legendre half-period panels with epsilon extrapolation, (2) Ogata double-exponential rule with precomputed Bessel zeros and weights, (3) FFTLog with bias and low-ringing, (4) QDHT with Bessel-zero grids (exactly orthogonal only for nu = +-1/2), (5) Abel inversion by BASEX or Hansen-Law with regularization; each is described in the preceding chapters with conditions, cost and checks.
Hankel quick selection summary: single k and smooth f use Ogata (cost about 100 kernel evaluations); many k on a log grid use FFTLog (cost N log N); a disk with Bessel-zero sampling use QDHT or Fourier-Bessel series and keep the order caveat; algebraic tails use Abel regularization or contour rotation; half-integer orders use FFT sine/cosine; noisy projections use regularized Abel inversion; always check with the Gaussian anchor.

Additional Methods: Special Models, Structured Transforms And Practical Rules:
Gaussian-sum approximation: approximate f(r) by sum a_j*exp(-b_j*r**2) (10 to 40 terms by variable projection or by Beylkin-Monzon fits on a log scale) and use the exact pair for nu = 0, a_j*exp(-k**2/(4*b_j))/(2*b_j), in the 2D Fourier normalization; error equals the sum-fit error uniformly in k up to the sum of abs(a_j)/(2*b_j) conditioning; fails for f with cusps or heavy tails (needs very many terms).
Laguerre-Gauss expansion: f(r) = sum c_n*r**nu*exp(-r**2/2)*L_n^(nu)(r**2) has transform with the same coefficients times (-1)**n (eigenfunctions of H_nu with eigenvalue (-1)**n, see the catalog); the coefficients are computed by Gauss-Laguerre quadrature in t = r**2 and the transform is exact term by term, so the error is that of the truncated Laguerre expansion (spectral for analytic f, algebraic for f with algebraic decay).
Laguerre expansion stability: coefficient computation by the three-term recurrence is stable up to n about 100 in double precision; for larger n use scaled functions exp(-t/2)*L_n and Gauss-Laguerre nodes of matching size; the Hankel transform of a band-limited f needs about (R*K)/2 terms.
Bessel-zero sampling theorem for band-limited radial functions: when F vanishes beyond k = V the function f is determined by its values at r_m = j_m*R/S in the QDHT sense; this is a sampling statement with exact Parseval only in the weighted sense; sampling at other points requires re-computation of the matrix.
Hankel transform on the half-plane with exponential kernel: the Laplace-Hankel integral int_0^inf exp(-a*z)*J_nu(k*r) type integrals (Sommerfeld) are evaluated by Gauss-Laguerre in z with weight exp(-a*z) or by direct residues; error exponential; failure near the Sommerfeld pole (surface wave) where a contour deformation around the pole is needed with the residue added analytically.
Variable transformation for singular Bessel-zero grids: for integrands with strong variation at small r use r = r_max*(exp(t) - 1)/(exp(T) - 1) mappings (a graded mesh) so the first panels resolve r**nu behavior; the number of panels grows like log(r_max/r_min) for the geometric grading.
Convergence acceleration for Fourier-Bessel series: apply Cesaro or Lanczos sigma factors on the partial sums to suppress Gibbs oscillations at r = R, or Richardson on the number of terms; the Lanczos factor sinc(m/M) restores uniform convergence at the cost of O(1/M) smoothing in r.
Interface with Fourier methods for nu = 0 data: use the 2D FFT of a 2D array of the radial function with zero padding to size P and read the radial profile along an axis; the cost O(P**2 log P) is O(P) times the 1D Hankel cost, so use it only if the data are not radially symmetric; the interpolation error on the Cartesian grid is O(h**2) for bilinear and O(h**4) for cubic.
Hankel transform of products and powers: f(r)*g(r) corresponds to the 2D convolution of transforms (2D normalization), so the transform of a power f**p is a p-fold 2D convolution; compute with repeated FFTLog-based convolutions or by Gaussian-sum fits of f if f is a sum of Gaussians (exact closed form for every power as a sum of Gaussians).
Hankel transform and Zernike moments: for a unit disk with radial Zernike polynomials R_n^m(r) the Hankel transform is exact: int_0^1 R_n^m(r)*J_m(k*r)*r dr = (-1)**((n-m)/2)*J_(n+1)(k)/k, so a function expanded in Zernike polynomials has the transform sum c_nm*(-1)**((n-m)/2)*J_(n+1)(k)/k (Noll/Born-Wolf formula), exact and cost O(number of terms) per k; failure only when the Zernike expansion itself is truncated.
Hankel transform of a circularly symmetric beam in optics: propagation of a radial field by the angular spectrum is a Hankel transform, multiplication by exp(i*z*sqrt(k0**2 - k**2)) and an inverse Hankel transform; the evanescent part (k > k0) decays exponentially and aliasing is controlled by the Nyquist rule; cost 2 transforms per propagation step.
Sign and branch rules for the propagator: for k > k0 take sqrt(k0**2 - k**2) = i*sqrt(k**2 - k0**2) (decay); sampling k at the Bessel-zero nodes leaves the propagator smooth except at k = k0 where the derivative of the square root is infinite, so a resolution dk smaller than 0.1*k0 is needed near the singular point to keep errors below 1e-4.
Diagnostics list for any radial transform: (1) Gaussian anchor error, (2) round-trip error, (3) Parseval defect, (4) tail mass beyond r_max and k_max, (5) doubling of N to see the observed order, (6) comparison against a second algorithm; accept a result only when all six are below the target and the observed order agrees with the stated law.
Order of accuracy summary: Gauss-Legendre panels spectral in the panel degree; Ogata double exponential about exp(-c/h) with N about 1/h; FFTLog about exp(-2*pi*d/a); QDHT limited by truncation, band-limit and the order defect (1e-7 at nu = 0, N = 16); Abel inversion by onion peeling O(h) and three-point O(h**2); Fourier-Bessel series algebraic by boundary regularity; trapezoid on the half line O(h**2) as measured.
