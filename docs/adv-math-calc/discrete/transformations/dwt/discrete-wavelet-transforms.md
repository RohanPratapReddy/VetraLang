Scope: Discrete wavelet transforms and their inverses as finite-signal algorithms and filter-bank mathematics: two-channel and M-channel perfect-reconstruction filter banks (time, z and polyphase conditions, QMF, CQF, biorthogonal pairs, Smith-Barnwell and Mintzer conditions), the Mallat pyramid DWT/IDWT with exact operation counts, matrix forms and boundary extensions (zero, constant, symmetric half/whole-sample, antisymmetric, periodic, smooth, periodization) and which of them keep orthogonality or PR, orthogonal and biorthogonal families with machine-verified filter coefficients (Haar, db1-db10, sym2-sym10, coif1-coif3, spline bior, CDF 5/3 and 9/7), vanishing moments, regularity and symmetry statements, stationary/undecimated SWT and MODWT, wavelet packets and best-basis search, the lifting scheme and integer wavelets (JPEG 2000 5/3 and 9/7), 2D separable and non-separable and nD transforms, multiwavelets, complex and dual-tree wavelets, M-band wavelets, wavelet frames, discrete curvelets/contourlets/shearlets/ridgelets/bandelets, thresholding and denoising with risk bounds (VisuShrink, SureShrink with the exact SURE formula, BayesShrink, cycle spinning), compression facts (EZW, SPIHT, EBCOT, JPEG 2000 quantisation and component transforms), coefficient statistics and Besov-type decay statements, wavelet-Galerkin and connection coefficients, compressed-sensing links, operator compression (Beylkin-Coifman-Rokhlin), conditioning and software-independent algorithm descriptions, plus a final part of advanced fallback methods (lattice-parametrised and learned filter banks, adaptive and nonlinear lifting, wavelet-prox sparse inversion, second-generation wavelets, boundary-adapted wavelets, certified and fast approximate transforms).

==================== TWO-CHANNEL FILTER BANKS AND MULTIRESOLUTION ANALYSIS (DISCRETE) ====================

Two-Channel Filter Bank Reconstruction Conditions:

Two-Channel Output Equation: analysis filters H0 (lowpass), H1 (highpass), synthesis filters G0, G1, all FIR in z**(-1); downsample v[n] -> v[2n], upsample inserts zeros; model output Y(z) = (1/2)*[G0(z)*H0(z) + G1(z)*H1(z)]*X(z) + (1/2)*[G0(z)*H0(-z) + G1(z)*H1(-z)]*X(-z)
Alias Cancellation Condition: G0(z)*H0(-z) + G1(z)*H1(-z) = 0 (the X(-z) term of Y vanishes for every input)
Distortion-Free Condition: (1/2)*[G0(z)*H0(z) + G1(z)*H1(z)] = c*z**(-d) (the output is a scaled delay of the input)
Standard Alias-Free Choice: G0(z) = H1(-z), G1(z) = -H0(-z) satisfies alias cancellation for any H0, H1 (verified symbolically: H1(-z)*H0(-z) - H0(-z)*H1(-z) = 0)
Reduced PR Condition With Standard Choice: H0(z)*H1(-z) - H0(-z)*H1(z) = 2*c*z**(-d) with d odd, i.e. the determinant of the modulation matrix [[H0(z), H0(-z)], [H1(z), H1(-z)]] is a constant times a pure odd delay
Modulation Matrix Form: [Y(z); Y(-z)] = (1/2) * [G0(z) G1(z); G0(-z) G1(-z)] * [H0(z) H0(-z); H1(z) H1(-z)] * [X(z); X(-z)], PR iff the product is [c*z**(-d), 0; 0, c*(-z)**(-d)]
Product Filter Form: with P(z) = G0(z)*H0(z) and the standard alias-free choice the PR condition is P(z) - P(-z) = 2*c*z**(-d), so P(z) has a single odd-indexed nonzero coefficient (all other odd-offset taps zero): P is a half-band filter delayed by an odd d
Half-Band Filter Definition: p[n] is half-band when p[2*n] = delta[n] (up to the zero-phase centre), i.e. all even-offset taps from the centre vanish except the centre; its frequency response satisfies P(w) + P(w + pi) = const
Odd Delay Of Two-Channel PR: for FIR PR banks with the standard choice the total delay d of H0*G0 is odd (the centre of a half-band filter sits at an odd position of the causal product); machine-checked on db4, sym6, coif2, db10 with total delay N - 1 for N taps (both in the CQF convention with time-reversed synthesis)
QMF Mirror Condition (Esteban-Galand 1977): H1(z) = H0(-z) with G0(z) = H0(z), G1(z) = -H0(-z) removes aliasing; distortion-free requires H0(z)**2 - H0(-z)**2 = 2*c*z**(-d)
QMF Impossibility For FIR: the only two-channel FIR QMF banks (H1(z) = H0(-z)) with exact PR are two-tap type (Haar-like) combinations; longer QMF banks give near-PR only (Johnston designs, amplitude distortion below 0.02 dB)
Johnston QMF Designs: symmetric linear-phase FIR lowpass H0 (even length N) with H1(z) = H0(-z) minimising stopband energy plus the reconstruction ripple |H0(w)|**2 + |H0(w + pi)|**2 - 1 gives near-PR 8 to 64 tap banks (named 8A, 16B, 32D, 64D)
Conjugate Quadrature Filter (Smith-Barnwell 1984) Definition: H1(z) = (-1)**(N-1) * z**(-(N-1)) * H0(-z**(-1)) for even length N (time domain h1[n] = (-1)**n * h0[N-1-n]), synthesis G0(z) = z**(-(N-1))*H0(z**(-1)), G1(z) = z**(-(N-1))*H1(z**(-1)) (time reversal)
Smith-Barnwell Condition: |H0(e**(i*w))|**2 + |H0(e**(i*(w + pi)))|**2 = 2 (equivalently sum_n h0[n]*h0[n + 2*k] = delta[k]), the necessary and sufficient condition for a CQF bank to be PR (paraunitary)
Smith-Barnwell Spectral Factorisation: the CQF lowpass is the spectral factor of a half-band nonnegative polynomial P(z) = H0(z)*H0(z**(-1)); P(e**(i*w)) >= 0 needed (Fejer-Riesz), real coefficients and N = even length
Lossless (Paraunitary) Polyphase Matrix: E(z) with E~(z)*E(z) = I where E~(z) = E(1/z*)^H; det E is a unimodular constant times a pure delay; a two-channel FIR paraunitary bank with N = 2*K taps has McMillan degree K - 1
Orthogonality Of Shifts Of Filters: for a paraunitary two-channel bank the sequences {h0[n - 2k]}_k U {h1[n - 2k]}_k form an orthonormal basis of l2(Z) (the discrete wavelet basis of one level)
Analysis-Synthesis Relation In Orthogonal Case: synthesis filters are time reversals of analysis filters: g_i[n] = h_i[N-1-n]; the transform matrix is orthogonal: T**(-1) = T**T
Orthogonal Bank: Power Complementarity: |H0(w)|**2 + |H1(w)|**2 = 2 (with sum = sqrt(2) lowpass) and H0(w)*conj(H1(w)) + H0(w + pi)*conj(H1(w + pi)) = 0
Alternating Flip Theorem: for a CQF lowpass h0 satisfying Smith-Barnwell, h1[n] = (-1)**n * h0[N-1-n] is the unique (up to sign and even shift) highpass completing a PR orthogonal bank with length N
Biorthogonal Filter Bank Condition: with the standard alias-free choice the bank is PR iff P(z) = H0(z)*G0(z) satisfies P(z) - P(-z) = 2*c*z**(-d) with d odd, i.e. P is half-band (all odd-index taps vanish except the one at d)
Biorthogonal Time-Domain Relation: for zero-phase (centred) symmetric filters with sum h0 = 1 and sum g0 = 2: (h0 * g0)[2k] = delta[k] (half-band product with centre 1), and biorthogonality sum_n h_i[2k - n]*g_j[n - 2l] = delta_(ij)*delta_(kl) up to the common normalisation
Biorthogonal Highpass Rule: h1[n] = (-1)**n * g0[n], g1[n] = (-1)**(n+1) * h0[n] (up to the common delay) gives alias cancellation; the pair (h0,g0) only needs the half-band product condition
Shared Half-Band Product Of db And CDF: db_A and every CDF pair with total zero count 2*A at z = -1 share the product ((1 + z)*(1 + 1/z)/4)**A * sum_(k=0..A-1) binomial(A-1+k, k)*((2 - z - 1/z)/4)**k; db_A takes its spectral factor (|H0|**2 = product), CDF splits the roots between analysis and synthesis
Spline Biorthogonal Product: choosing H0 = ((1 + u)/2)**N (synthesis B-spline) and G0 = ((1 + u)/2)**Nd * sum_(k=0..L-1) binomial(L-1+k, k)*((2 - u - 1/u)/4)**k with L = (N + Nd)/2 (N and Nd of equal parity) gives an exactly PR half-band product (machine-checked in exact rationals for twelve pairs)
Spline Biorthogonal Lengths: synthesis lowpass has N + 1 taps and analysis lowpass has Nd + 2*(L - 1) + 1 = 2*L + Nd - 1 taps with L = (N + Nd)/2, hence 2.2 -> 3 and 5 taps, 3.3 -> 4 and 8 taps, 1.5 -> 2 and 10 taps (verified)
Biorthogonal Linear Phase: all spline pairs have symmetric lowpass filters; for N odd both filters have even length (half-sample symmetry), for N even odd length (whole-sample symmetry), so the PR bank is exactly linear phase
Distortion And Gain Normalisation: DC gain of analysis lowpass 1 and of synthesis lowpass 2 in the JPEG 2000 convention, Nyquist gain of the analysis highpass 2 in magnitude; the sqrt(2)-scaled orthonormal-like convention multiplies analysis and synthesis by sqrt(2)
Aliasing Spectral Picture: after decimation the lowpass band component X(w/2) and the image X(w/2 + pi) overlap; the alias term of Y is (1/2)*[G0(z)*H0(-z) + G1(z)*H1(-z)]*X(-z) which cancels only if the four filters satisfy the alias condition exactly
Amplitude And Phase Distortion Measures: |T(e**(i*w))| deviation from constant is amplitude distortion, deviation of arg T from linear is phase distortion, and the alias gain |A(e**(i*w))| the aliasing error; PR means all three vanish
Nonexistence Of Linear-Phase Orthogonal Two-Channel FIR (Vaidyanathan): linear-phase and paraunitary FIR two-channel banks exist only for the trivial cases N = 2 (Haar) and with unequal-length (lattice) relaxations; symmetric orthogonal two-channel FIR banks of length > 2 do not exist
Vaidyanathan-Hoang Lattice (Two-Channel Paraunitary): E(z) = R_(K-1)*Lambda(z)*...*R_1*Lambda(z)*R_0, R_k rotation by theta_k, Lambda(z) = diag(1, z**(-1)); every two-channel FIR paraunitary bank of length 2K arises, with the K angles theta_k, and sum of angles condition sum theta_k = pi/4 (mod pi) forcing H0(1) = sqrt(2)
Polyphase Representation Definition: H(z) = H_e(z**2) + z**(-1)*H_o(z**2) with H_e[n] = h[2n], H_o[n] = h[2n+1]; analysis polyphase matrix E(z) = [[H0e, H0o],[H1e, H1o]] and synthesis R(z) with R(z)*E(z) = z**(-m)*I iff PR
Polyphase PR Condition: with analysis polyphase matrix E(z) and synthesis polyphase matrix R(z) (synthesis filters in the transposed polyphase convention) the bank is PR iff R(z)*E(z) = c*z**(-m)*I; FIR PR iff det E(z) = c*z**(-m) (a monomial)
Polyphase Matrix Determinant Condition: det E(z) = alpha*z**(-m) with alpha != 0 is necessary and sufficient for the existence of an FIR synthesis polyphase matrix R = E**(-1) (R(z) = adj(E(z))/det E(z))
Noble Identities (Decimation/Interpolation): (downsample by 2) after filtering with H(z**2) equals filtering with H(z) after downsampling; filtering with H(z**2) after upsampling by 2 equals upsampling after filtering with H(z); basis of polyphase efficient implementation
Polyphase Cost Saving: computing a decimated FIR of length N via polyphase components needs N/2 multiplications per output sample of the decimated output (instead of N), i.e. half the cost of filter-then-downsample
Paraunitary Condition In Polyphase Form: E~(z)*E(z) = I with E~(z) = E(z**(-1))**T for real coefficients; for the lattice factorisation E(z) = R_K*D(z)*...*D(z)*R_0, D(z) = diag(1, z**(-1)), R_k rotation matrices (Vaidyanathan-Hoang 1988)
Lifting-Style Polyphase Factorisation Preview: det E(z) = 1 matrices factor into elementary [[1,S(z)],[0,1]] and [[1,0],[T(z),1]] matrices (Euclidean algorithm on Laurent polynomials); see the Lifting Scheme part for the theorem with step counts
Perfect Reconstruction In The Time Domain (Matrix Form): the analysis matrix A (rows are the shifted impulse responses of H0 and H1 subsampled by 2, interleaved) and synthesis matrix S satisfy S*A = I; for orthogonal banks A is orthogonal (S = A**T)
Discrete-Time Time-Frequency Tiling: after J analysis levels the lowpass branch covers [0, pi/2**J] and the detail of level j covers [pi/2**j, pi/2**(j-1)] (ideal case), giving the dyadic constant-Q tiling with time resolution 2**j samples
Ideal (Brickwall) Filters Are Not FIR: ideal half-band lowpass h0[n] = sqrt(2)*sin(pi*n/2)/(pi*n) satisfies Smith-Barnwell but is IIR with 1/n decay; Meyer-type smooth versions give faster decay
Discrete Meyer Filters Definition: scaling filter obtained from the Meyer scaling spectrum sampled on a DFT grid and truncated (dmey in PyWavelets has 62 taps), only approximately orthogonal because of the truncation, essentially band-limited with fast decay
Wavelet Filters Are Not Unique: any h0 satisfying Smith-Barnwell has an infinite family of highpass partners h1[n] = +-(-1)**n * h0[N - 1 - n + 2*m] (shift by even offsets 2*m), differing by delay and sign only

Discrete Multiresolution Analysis Statements:

Discrete MRA (Mallat 1989, sequence form): nested subspaces V_(j+1) subset V_j of l2(Z) generated by two-scale relations; V_j = span of the lowpass analysis basis {phi_(j,k)[n]} with phi_(j+1,k)[n] = sum_m h[m - 2*k]*phi_(j,m)[n], W_(j+1) = detail space from g, V_j = V_(j+1) (+) W_(j+1) orthogonal for CQF banks
Discrete MRA Direct Sum Decomposition: l2(Z) = V_J (+) W_J (+) W_(J-1) (+) ... (+) W_1 for a J-level orthogonal DWT of sequences supported on Z; for length-N periodic sequences with N = 2**J0*m the decomposition has J <= J0 levels
Coefficient Count Of Orthogonal DWT: a J-level periodised DWT of a length-N signal with N divisible by 2**J produces exactly N coefficients: N/2**J approximation plus N/2 + N/4 + ... + N/2**J detail coefficients
Iterated Lowpass Filter: the equivalent level-J lowpass analysis filter is h^(J)(z) = prod_(j=0..J-1) H0(z**(2**j)) with length (2**J - 1)*(N - 1) + 1; level-j wavelet filter g^(j)(z) = H1(z**(2**(j-1))) * prod_(i=0..j-2) H0(z**(2**i)) with length (2**j - 1)*(N - 1) + 1 (verified: N = 6 gives 16, 36, 76 for levels 3, 4, 5 wavelet filters)
Iterated Filters Converge To Scaling Function: with the sqrt(2)-normalisation 2**(J/2)*h^(J)[n] sampled on the grid n/2**J converges (cascade algorithm) to phi(t) when the transition operator has the required spectral gap (Lawton), for db_p p >= 2 and all symlets/coiflets in the catalog
Vanishing Moments In Discrete Terms: sum_n n**l * g[n] = 0 for l = 0..p-1 iff the highpass annihilates sampled polynomials of degree < p (discrete detail of a degree p-1 polynomial is exactly zero away from boundaries)
Polynomial Annihilation Of Detail Coefficients: if x[n] = P(n) with deg P < p and g has p vanishing moments then d1[k] = sum_m g[m]*x[2k + m] = 0 for every k whose filter support lies inside the signal
Zeros At pi Of The Lowpass: H0(z) = ((1 + z**(-1))/2)**p * Q(z), p = number of vanishing moments of the highpass; Q(1) = 1 for sum h = sqrt(2) normalisation (the factor is sqrt(2)*((1 + z**(-1))/2)**p * Q(z))
Strang-Fix Link (Discrete): reproduction of polynomials up to degree p - 1 by the iterated scaling shifts is equivalent to p zeros of the lowpass at pi
Discrete Orthonormal Basis Of l2(Z) By Iterated Banks: {h^(J)[n - 2**J*k]} U {g^(j)[n - 2**j*k], j = 1..J} is an orthonormal basis of l2(Z) when the bank is paraunitary (Mallat pyramid)
Mallat Algorithm As Change Of Basis: the J-level DWT matrix is the product W = W_J * ... * W_1 of block-diagonal matrices W_j = diag(T_(N_j), I_(N - N_j)) with T_(N_j) the one-level analysis matrix of size N_j = N/2**(j-1) (the pyramid algorithm)
Energy Conservation (Parseval, Discrete): for orthogonal periodised DWT sum_n |x[n]|**2 = sum |a_J|**2 + sum_(j=1..J) sum |d_j|**2 (machine-checked on db5, J = 4, N = 64, error below 1e-10)
Biorthogonal Energy Bounds: for a biorthogonal DWT with Riesz bounds A, B: A*||x||**2 <= ||Wx||**2 <= B*||x||**2 and 1/B*||c||**2 <= ||W**(-1)c||**2 <= 1/A*||c||**2; the condition number cond(W) = sqrt(B/A)
Condition Number Of Orthogonal DWT: cond_2(W) = 1 for every orthogonal periodised DWT matrix (all singular values 1)

Polynomial Reproduction Of Approximation: if the lowpass satisfies sum_k (-1)**k*k**l*h[k] = 0 for l < p then for x[n] = P(n) with deg P = l < p the approximation a[k] = sum_m h[m]*x[2k + m] is a polynomial in k of the same degree l whose leading coefficient is multiplied by sqrt(2)*2**l (sum h = sqrt(2))

==================== MALLAT PYRAMID DWT/IDWT, MATRIX FORMS AND SIGNAL EXTENSION ====================

Mallat Pyramid Algorithms And Operation Counts:

Analysis Step (One Level, Periodised): a[k] = sum_(m=0..L-1) h[m]*x[(2*k + m) mod n], d[k] = sum_(m=0..L-1) g[m]*x[(2*k + m) mod n], k = 0..n/2-1 (correlation form, equal to filtering with time-reversed filters then downsampling)
Synthesis Step (One Level, Periodised): x[(2*k + m) mod n] += h[m]*a[k] + g[m]*d[k] for all k, m (upsample then filter with the time-reversed analysis filters; exact inverse for orthogonal banks)
J-Level Pyramid Recursion: a_0 = x, (a_j, d_j) = analysis(a_(j-1)) for j = 1..J; output (a_J, d_J, d_(J-1), ..., d_1); inverse runs j = J..1 with a_(j-1) = synthesis(a_j, d_j)
Exact Multiplication Count Of One Analysis Level: signal length n and filter length L give L*n multiplications and (L-1)*n additions (n/2 outputs per channel, two channels, L products each)
Exact Multiplication Count Of J-Level DWT: sum_(j=1..J) L*n/2**(j-1) = 2*L*n*(1 - 2**(-J)) multiplications and 2*(L-1)*n*(1 - 2**(-J)) additions (instrumented count equals the formula for (n, J, L) = (64, 3, 4), (256, 5, 8), (128, 7, 20))
DWT Cost Bound Linear In N: total cost of the full pyramid is below 2*L*n multiplications and 2*(L-1)*n additions, O(n) with constant 2*L (FFT-based filtering costs O(n log n))
Operation Count Per Output Coefficient: each of the n coefficients of the J-level orthogonal DWT costs on average 2*L*(1 - 2**(-J)) multiplications, tending to 2*L
Symmetric Filter Saving: for symmetric biorthogonal filters of length L the products h[m]*(x[i - m] + x[i + m]) halve the multiplications of that filter to about (L + 1)/2 per output
IDWT Operation Count: the J-level inverse costs the same 2*L*n*(1 - 2**(-J)) multiplications as the forward transform (same number of filter taps applied to the same number of nonzero samples)
Polyphase Implementation Count: with the noble identities each analysis level needs L/2 multiplications per approximation output and L/2 per detail output, i.e. L*n multiplications per level, identical to the direct count with downsampling folded in
Lazy Wavelet Transform As Identity Bank: the identity bank (split into even and odd samples, H0 = 1, H1 = z**(-1) with delay) is PR with zero arithmetic cost and is the starting point of lifting constructions
Critical Sampling: the number of output coefficients equals the number of input samples for the periodised orthogonal and biorthogonal DWT (critically sampled, non-redundant), unlike SWT and frames
Coefficient Lengths With Extension: for extension modes the one-level output length of an n-sample signal is floor((n + L - 1)/2) per channel, so the two channels carry 2*floor((n + L - 1)/2) >= n + L - 2 samples (slightly redundant)
Coefficient Length With Periodization: ceil(n/2) per channel (odd n first extended by repeating the last sample)
Haar Pyramid Count: for L = 2 the one-level transform is n/2 sums and n/2 differences times 1/sqrt(2): n additions and n multiplications; the unnormalised Haar needs n additions and no multiplications
Mallat Pyramid Versus Direct Matrix Multiplication: forming W as an n x n matrix and applying costs n**2 multiplications; the pyramid costs 2*L*n, a ratio n/(2*L)

Matrix Forms Of The DWT:

Orthogonal Matrix One Level (Periodised): W_1 of size n x n has rows alternating (or stacked) the cyclic shifts by 2 of h and g; W_1*W_1**T = I (machine-checked for db3, n = 16 with max deviation 2e-16)
Row Layout Of The One-Level Matrix: W_1 = [A; D] with A (n/2 x n) row k = h placed starting at column 2*k (mod n) and D likewise with g; the interleaved ordering [a0 d0 a1 d1 ...] is the same up to a permutation
Block Structure Of J-Level Matrix: W = diag(W_J, I) * ... * diag(W_2, I) * W_1 where W_j acts on the first n/2**(j-1) entries (for the stacked layout of approximation first)
Orthogonality Of The Full Matrix: W**T*W = I for every J whenever the filters are CQF; all singular values equal 1, det W = +-1
Circulant Structure: A and D are the circulant matrices C(h), C(g) with every second row kept: A = S_2*C(h), D = S_2*C(g) where S_2 is the 2-downsampler (selection of even rows)
Alias Form: W_1**T*W_1 = C(h)**T*S_2**T*S_2*C(h) + C(g)**T*S_2**T*S_2*C(g) = I where S_2**T*S_2 = (I + diag((-1)**k))/2 (the projector onto even samples)
Non-Periodised Rectangular Matrix: for finite signals without wrap the one-level analysis map R^(n+L-2) -> R^n has an n x (n + L - 2) matrix with orthonormal rows (W*W**T = I verified for db3, n = 16: 16 x 20); only a pseudo-orthogonality, not a square orthogonal matrix
Boundary Wavelets And Square Matrices: to obtain a square orthogonal non-periodic transform the rows near the borders must be replaced by boundary-adapted filters (Cohen-Daubechies-Vial 1993, Anderson et al.), preserving orthonormality and vanishing moments
Inverse Matrix For Biorthogonal Case: S = A**(-1) with A built from analysis filters (periodised); S's columns are shifts by 2 of the synthesis filters; S*A = I verified in the PR tests, S != A**T in general
Matrix Of The 2D Separable Transform: W_2D = W (x) W (Kronecker product) acting on vec(X); (W (x) W)**T*(W (x) W) = I iff W orthogonal; cost applying W (x) W as two 1D transforms is O(n**2) instead of O(n**4)
Matrix Product Form Of The IDWT: x = W**T*c for orthogonal W (matrix multiply with the transpose, same sparsity: W has 2*L nonzeros per pair of rows)
Sparsity Of The DWT Matrix: W_1 has L nonzeros per row hence n*L nonzeros; the J-level W has at most n*L*sum 2**(-(j-1)) = 2*n*L*(1 - 2**(-J)) nonzeros (exact for non-overlapping rows) matching the operation count
Haar Matrix Example: for n = 4 W_1 = (1/sqrt(2))*[[1,1,0,0],[0,0,1,1],[1,-1,0,0],[0,0,1,-1]] (stacked approximation first), orthogonal
Walsh-Hadamard Versus Haar: both have +-1 valued rows but Walsh functions are global (each row has full support) whereas Haar rows have dyadically localised support, giving different sparsity of the matrix (n log n nonzeros for the fast Walsh path, 2*n for Haar)

Signal Extension Modes And Boundary Behaviour:

Zero Extension (zero): x[-k] = 0 = x[n-1+k] for k >= 1; introduces a jump at the boundaries so detail coefficients near borders are large; PR preserved with the redundant (n + L - 1)-length convolution output
Constant Extension (constant): x[-k] = x[0], x[n-1+k] = x[n-1] for k >= 1; continuous but kinked, annihilates only degree 0 (a constant signal) near the boundary
Symmetric Half-Sample Extension (symmetric, pywt): x[-k] = x[k-1], x[n-1+k] = x[n-k]; period 2*n, even about the points -1/2 and n - 1/2; continuity of the signal but a slope discontinuity
Symmetric Whole-Sample Extension (reflect): x[-k] = x[k], x[n-1+k] = x[n-1-k]; period 2*(n - 1), even about the sample points 0 and n - 1
Periodic Extension (periodic): x[-k] = x[n - k], x[n-1+k] = x[k-1]; introduces a jump unless x[0] = x[n-1]
Periodization (periodization): periodic extension with output length ceil(n/2) per channel (odd n first padded by repeating the last sample); gives the orthogonal square transform for CQF filters
Smooth Extension (smooth): first-order (linear) extrapolation using the first derivative estimated at the edge, x[-k] = x[0] + k*(x[0] - x[1]); reproduces degree-1 polynomials at the boundary
Antisymmetric Half-Sample Extension (antisymmetric): x[-k] = -x[k-1], x[n-1+k] = -x[n-k]; odd about the half-points, creates a jump from x[0] to -x[0]
Antisymmetric Whole-Sample Extension (antireflect): x[-k] = 2*x[0] - x[k], x[n-1+k] = 2*x[n-1] - x[n-1-k]; odd about the end samples, C1-continuous reflection, reproduces linear trends
Mode Count In PyWavelets: nine modes zero, constant, symmetric, reflect, periodic, smooth, antisymmetric, antireflect, periodization (documentation lists exactly these names)
Extension Modes And Perfect Reconstruction: every extension mode yields PR provided the inverse is the matching IDWT with the same mode (the output length n + L - 1 samples include the extended region and are cropped); PyWavelets documents this slightly redundant behaviour
Symmetric Extension For Symmetric Biorthogonal Filters: if analysis filters are symmetric (whole-sample for odd length, half-sample for even length) then symmetric extension of matching type preserves symmetry of the subbands, gives non-expansive critically sampled transform (n coefficients) and PR (Brislawn 1996, JPEG 2000 Part 1 uses whole-sample extension for 5/3 and 9/7)
Brislawn Rule (Whole-Sample Symmetric): for odd-length symmetric lowpass and odd-length symmetric highpass with centres aligned, a whole-sample symmetric periodic extension of the signal gives symmetric subbands and a non-expansive transform of any length n (lowpass count ceil(n/2), highpass floor(n/2))
Symmetric Extension For Orthogonal Filters: orthogonal filters with N > 2 cannot be symmetric, so symmetric extension of the signal does not produce symmetric subbands; the transform of the extended signal is redundant and not orthogonal (Haar is the exception)
Subband Lengths In Whole-Sample Symmetric Transform: for signal length n with first sample at an even index the lowpass has ceil(n/2) samples and the highpass floor(n/2) samples, total n (non-expansive)
Boundary Polynomial Reproduction By Mode: with extension of type m the detail coefficients near the boundary vanish for polynomials of degree below p only if the extension reproduces such polynomials: antireflect reproduces degree <= 1 at the boundary, smooth degree <= 1, constant degree 0, symmetric and reflect degree 0 (even, kink for degree >= 1), zero none
Edge Artifact Size: detail coefficients influenced by the extension are those whose filter support crosses the boundary: about (L - 2)/2 coefficients per side per level (the first floor((L-2)/2) detail samples)
Periodization And Circular Shift: the periodised DWT of a circularly shifted signal equals the DWT of the original only for shifts by multiples of 2**J (shift variance of the critically sampled DWT under general shifts)
Matching Extension At Inverse: IDWT must be called with the same extension mode as DWT because the crop positions and the redundant tail depend on it (pywt documentation requirement)

==================== ORTHOGONAL AND BIORTHOGONAL WAVELET FAMILIES WITH VERIFIED FILTERS ====================

Exact And Structural Statements For Orthogonal Families:

Haar Filter Exact: h = (1/sqrt(2), 1/sqrt(2)), g = (1/sqrt(2), -1/sqrt(2)); the unique orthogonal two-tap CQF (up to sign and swap); 1 vanishing moment, support [0, 1], discontinuous scaling function (indicator of [0,1))
Haar Properties Discrete: the Haar DWT of a length-2**J signal equals normalised pairwise sums and differences recursively; every Haar detail coefficient d1[k] = (x[2k] - x[2k+1])/sqrt(2) in the correlation convention with g = (1, -1)/sqrt(2) up to sign
Daubechies Closed Form D4: h = ((1 + sqrt(3)), (3 + sqrt(3)), (3 - sqrt(3)), (1 - sqrt(3)))/(4*sqrt(2)) (checked to 1e-15 against the numerically spectral-factorised db2)
Daubechies D6 Closed Form: h_0 = (1 + sqrt(10) + sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = 0.332670552943, h_1 = (5 + sqrt(10) + 3*sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = 0.806891509312, h_2 = (10 - 2*sqrt(10) + 2*sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = 0.459877502123, h_3 = (10 - 2*sqrt(10) - 2*sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = -0.135011020007, h_4 = (5 + sqrt(10) - 3*sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = -0.0854412738823, h_5 = (1 + sqrt(10) - sqrt(5 + 2*sqrt(10)))/(16*sqrt(2)) = 0.035226291885
Coiflet coif1 Closed Form: h = ((1 - sqrt(7)), (5 + sqrt(7)), (14 + 2*sqrt(7)), (14 - 2*sqrt(7)), (1 - sqrt(7)), (sqrt(7) - 3))/(16*sqrt(2)) in the centre-2 orientation of the table (numerically -0.0727326195, 0.3378976625, 0.8525720202, 0.3848648469, -0.0727326195, -0.0156557281)
Number Of Real Spectral Factors Of db_p: P_p(sin(w/2)**2) has p - 1 reciprocal root pairs in z, grouped into floor(p/2) classes (real pairs or conjugate quartets); the real-coefficient factors of the half-band polynomial number 2**floor(p/2) including mirror images (machine count p = 1..10: 1, 2, 2, 4, 4, 8, 8, 16, 16, 32)
Fejer-Riesz Existence: every nonnegative trigonometric polynomial of degree m has a spectral factor of degree m with real coefficients if the polynomial is real; used to get h from the half-band polynomial |m0(w)|**2 = cos(w/2)**(2*p)*P_p(sin(w/2)**2)
Extremal Phase Selection: the db_p filter is the factor with all roots of the polynomial L(z) inside the unit disc (in the variable where roots in the disc give minimum phase), equivalently the one whose partial energy sum_(k<=m) h_k**2 is maximal for every m (checked by maximising the sum of partial energies)
Minimum Phase Energy Concentration: among all orthogonal filters with the same |m0| the extremal-phase filter has the largest partial energies sum_(k<=m) h_k**2 for every m (Robinson energy delay property), making db_p asymmetric with energy at the beginning
Symlet Selection Rule Used Here: among the 2**floor(p/2) real spectral factors choose the one minimising the |m0|**2-weighted standard deviation of the group delay on (0, pi) (reproduces the published sym4 coefficients up to reversal); other published criteria (sup-norm of the phase nonlinearity) can pick a different root set for p >= 6
Symlet Existence For p = 2, 3: sym2 = db2 and sym3 = db3 up to reversal (the weighted group-delay criterion selects the same spectral factor; unique up to mirror image)
Coiflet Condition Count: coif_L has 6L taps; unknowns 6L; equations: sum h = sqrt(2) (1), orthogonality (3L), wavelet moments l = 1..2L-1 and scaling moments l = 1..2L-1 centred at 2L: solved here by Gauss-Newton with residual below 1e-15 for L = 1, 2, 3
Coiflet Nonuniqueness: the Coiflet equations have several real solutions (Daubechies 1992 Section 8.2); the one reproduced here is the standard near-symmetric one with centre 2L and unimodal tap profile
Daubechies Family Index Conventions: db_p has N = 2*p taps and p vanishing moments; coif_L has 6*L taps and 2*L vanishing moments; sym_p has 2*p taps and p vanishing moments; the PyWavelets index names equal p and L
Power Complementarity At pi/2: |m0(pi/2)|**2 = 1/2 exactly for every real orthogonal filter (|m0(w)|**2 + |m0(w + pi)|**2 = 1 with |m0(-w)| = |m0(w)|); equivalently sum_(k=0..p-1) binomial(p - 1 + k, k)*2**(-k) = 2**(p-1) (checked p = 1..10 in exact rationals)



Support Of Scaling Function And Wavelet: for an orthogonal filter with N taps both phi and psi have support of length N - 1 (phi on [0, N - 1], psi on the same interval in the causal alternating-flip convention); db_p and sym_p have support length 2*p - 1 and coif_L has 6*L - 1
Battle-Lemarie Filter Structure: the orthonormalised B-spline scaling filter has m0(w) = sqrt(Sigma_n(w)/Sigma_n(2*w))-type form with Sigma_n(w) = sum_k (sin((w + 2*pi*k)/2)/((w + 2*pi*k)/2))**n (n = 2*m + 2), is IIR with exponentially decaying symmetric taps and satisfies the half-band identity exactly (m = 0 is Haar, m = 1 the Franklin system)
Discrete Meyer Filter In PyWavelets: dmey is a 62-tap FIR approximation of the Meyer scaling filter, orthogonal only approximately because of the truncation and listed as a discrete wavelet of the library
Beylkin Filters Reference: Beylkin (1992) designed an 18-tap orthogonal scaling filter for the fast application of integral operators; it is distinct from the Daubechies solutions and is used in operator compression (see Beylkin-Coifman-Rokhlin forms)

Verified Filter Coefficient Tables:

| name | statement |
|---|---|
| **Daubechies extremal-phase orthonormal scaling filters (computed by spectral factorisation of P_p and polished; sum h = sqrt(2), h_0 first)** | |
| db1 filter (N = 2 taps, 1 vanishing moments) | h = (0.707106781187, 0.707106781187); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db2 filter (N = 4 taps, 2 vanishing moments) | h = (0.482962913145, 0.836516303738, 0.224143868042, -0.129409522551); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db3 filter (N = 6 taps, 3 vanishing moments) | h = (0.33267055295, 0.806891509311, 0.459877502118, -0.13501102001, -0.085441273882, 0.0352262918857); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db4 filter (N = 8 taps, 4 vanishing moments) | h = (0.230377813309, 0.714846570553, 0.63088076793, -0.0279837694169, -0.187034811719, 0.0308413818356, 0.0328830116669, -0.0105974017851); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db5 filter (N = 10 taps, 5 vanishing moments) | h = (0.160102397974, 0.603829269797, 0.724308528438, 0.138428145901, -0.242294887066, -0.0322448695846, 0.07757149384, -0.0062414902128, -0.0125807519991, 0.00333572528547); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db6 filter (N = 12 taps, 6 vanishing moments) | h = (0.11154074335, 0.494623890398, 0.751133908021, 0.315250351709, -0.226264693965, -0.129766867567, 0.0975016055873, 0.0275228655303, -0.0315820393175, 0.000553842201161, 0.00477725751095, -0.00107730108531); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db7 filter (N = 14 taps, 7 vanishing moments) | h = (0.077852054085, 0.396539319482, 0.729132090846, 0.469782287405, -0.143906003929, -0.224036184994, 0.0713092192668, 0.0806126091511, -0.038029936935, -0.0165745416307, 0.0125509985561, 0.000429577972921, -0.00180164070405, 0.000353713799975); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db8 filter (N = 16 taps, 8 vanishing moments) | h = (0.0544158422431, 0.312871590914, 0.675630736297, 0.585354683654, -0.0158291052563, -0.284015542962, 0.000472484573913, 0.12874742662, -0.0173693010018, -0.0440882539308, 0.0139810279174, 0.00874609404741, -0.00487035299345, -0.000391740373377, 0.000675449406451, -0.000117476784125); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db9 filter (N = 18 taps, 9 vanishing moments) | h = (0.0380779473639, 0.243834674613, 0.60482312369, 0.657288078051, 0.133197385825, -0.293273783279, -0.096840783223, 0.148540749338, 0.0307256814793, -0.0676328290613, 0.000250947114831, 0.0223616621237, -0.00472320475775, -0.00428150368246, 0.00184764688306, 0.000230385763523, -0.000251963188943, 3.934732e-05); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| db10 filter (N = 20 taps, 10 vanishing moments) | h = (0.0266700579006, 0.188176800078, 0.527201188932, 0.688459039454, 0.281172343661, -0.249846424327, -0.195946274377, 0.127369340336, 0.0930573646036, -0.0713941471664, -0.0294575368219, 0.0332126740593, 0.00360655356696, -0.0107331754833, 0.00139535174705, 0.00199240529519, -0.00068585669496, -0.000116466855129, 9.358867e-05, -1.326420e-05); residual of the sum, orthogonality and moment equations below 1e-29 (60-digit Newton polish); the highpass is g_k = (-1)**k*h_(N-1-k) |
| **Symlets (least asymmetric choice: spectral factor minimising the m0-power-weighted standard deviation of the group delay on (0,pi))** | |
| sym2 filter (N = 4 taps, 2 vanishing moments) | h = (0.482962913145, 0.836516303738, 0.224143868042, -0.129409522551); residual below 1e-29; weighted group-delay deviation 0.1632 samples (db2 reversed: 0.1632); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym3 filter (N = 6 taps, 3 vanishing moments) | h = (0.0352262918857, -0.085441273882, -0.13501102001, 0.459877502118, 0.806891509311, 0.33267055295); residual below 1e-29; weighted group-delay deviation 0.3056 samples (db3 reversed: 0.3056); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym4 filter (N = 8 taps, 4 vanishing moments) | h = (0.0322231006041, -0.012603967262, -0.0992195435766, 0.297857795605, 0.803738751805, 0.497618667633, -0.029635527646, -0.0757657147895); residual below 1e-29; weighted group-delay deviation 0.1137 samples (db4 reversed: 0.4360); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym5 filter (N = 10 taps, 5 vanishing moments) | h = (0.027333068345, 0.0295194909257, -0.0391342493023, 0.199397533977, 0.723407690404, 0.633978963457, 0.0166021057645, -0.175328089908, -0.0211018340247, 0.0195388827352); residual below 1e-29; weighted group-delay deviation 0.3160 samples (db5 reversed: 0.5584); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym6 filter (N = 12 taps, 6 vanishing moments) | h = (0.015404109327, 0.00349071208422, -0.117990111149, -0.0483117425857, 0.491055941928, 0.787641141029, 0.337929421728, -0.0726375227864, -0.0210602925124, 0.0447249017708, 0.00176771186425, -0.00780070832503); residual below 1e-29; weighted group-delay deviation 0.1725 samples (db6 reversed: 0.6753); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym7 filter (N = 14 taps, 7 vanishing moments) | h = (0.0120154192835, 0.0172133763008, -0.0649080035472, -0.0641312898074, 0.360218460906, 0.781921593292, 0.483610915682, -0.0568044768897, -0.101010920868, 0.0447423494684, 0.0204642075775, -0.0181266051313, -0.00328329784747, 0.00229183395405); residual below 1e-29; weighted group-delay deviation 0.1676 samples (db7 reversed: 0.7878); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym8 filter (N = 16 taps, 8 vanishing moments) | h = (0.00188995033277, -0.000302920514724, -0.0149522583371, 0.00380875201389, 0.0491371796737, -0.0272190299171, -0.0519458381079, 0.364441894836, 0.7771857517, 0.481359651259, -0.0612733590678, -0.143294238351, 0.00760748732498, 0.0316950878115, -0.0005421323318, -0.00338241595101); residual below 1e-29; weighted group-delay deviation 0.2317 samples (db8 reversed: 0.8969); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym9 filter (N = 18 taps, 9 vanishing moments) | h = (0.00106949003291, -0.00047315449868, -0.0102640640276, 0.0088592674934, 0.0620777893029, -0.0182337707794, -0.191550831297, 0.0352724880353, 0.617338449141, 0.717897082764, 0.238760914607, -0.0545689584308, 0.000583462746125, 0.0302248788583, -0.0115282102077, -0.0132719677818, 0.000619780888986, 0.00140091552591); residual below 1e-29; weighted group-delay deviation 0.3270 samples (db9 reversed: 1.0033); orientation fixed by this criterion, reversal is an equally valid symlet |
| sym10 filter (N = 20 taps, 10 vanishing moments) | h = (-0.000410115915804, 0.000340149266315, 0.00507164919853, -0.00114042979522, -0.0230054613535, -0.000868752109689, 0.0338423546636, -0.0670899078084, -0.087878711512, 0.340216013023, 0.766954836561, 0.513709873348, -0.0150192388391, -0.121552105549, 0.0262403650584, 0.0496861266469, 0.000595682783743, -0.00705676406259, 0.000715420542054, 0.000862578226226); residual below 1e-29; weighted group-delay deviation 0.1569 samples (db10 reversed: 1.1075); orientation fixed by this criterion, reversal is an equally valid symlet |
| **Coiflets (solved by Gauss-Newton on the sum, orthogonality, 2L wavelet-moment and 2L-1 centred scaling-moment equations; solution nearest to a windowed half-band sinc start)** | |
| coif1 filter (N = 6 taps, 2 vanishing moments, centre 2) | h = (-0.0727326195125, 0.337897662457, 0.852572020212, 0.384864846865, -0.0727326195125, -0.0156557281358); residual below 1e-29; centred scaling moments sum (k-2)**l*h_k, l = 1..1 vanish (float check 1e-17) |
| coif2 filter (N = 12 taps, 4 vanishing moments, centre 4) | h = (0.0163873364632, -0.0414649367869, -0.0673725547237, 0.386110066823, 0.812723635449, 0.417005184423, -0.0764885990783, -0.0594344186464, 0.0236801719468, 0.00561143481937, -0.00182320887091, -0.00072054944552); residual below 1e-29; centred scaling moments sum (k-4)**l*h_k, l = 1..3 vanish (float check 9e-17) |
| coif3 filter (N = 18 taps, 6 vanishing moments, centre 6) | h = (-0.00379351286438, 0.00778259642567, 0.0234526961421, -0.0657719112815, -0.061123390003, 0.405176902409, 0.793777222626, 0.428483476377, -0.0717998216192, -0.0823019271063, 0.0345550275733, 0.0158805448637, -0.00900797613673, -0.00257451768814, 0.00111751877083, 0.00046621695982, -7.098330e-05, -3.459977e-05); residual below 1e-29; centred scaling moments sum (k-6)**l*h_k, l = 1..5 vanish (float check 2e-16) |
| **Biorthogonal spline family bior_Nr.Nd (exact rationals; synthesis lowpass = B-spline mask, sum 1; analysis lowpass sum 1; PR verified exactly by Fraction arithmetic: product is half-band with centre 1/2)** | |
| bior1.1 (synthesis 2 taps, analysis 2 taps) | synthesis lowpass (1/2**1)*(binomial row) = (1/2, 1/2); analysis lowpass = (1/2, 1/2); synthesis lowpass has 1 zeros and analysis lowpass 1 zeros at z = -1; named Haar |
| bior1.3 (synthesis 2 taps, analysis 6 taps) | synthesis lowpass (1/2**1)*(binomial row) = (1/2, 1/2); analysis lowpass = (-1/16, 1/16, 1/2, 1/2, 1/16, -1/16); synthesis lowpass has 1 zeros and analysis lowpass 3 zeros at z = -1; symmetric, linear phase |
| bior1.5 (synthesis 2 taps, analysis 10 taps) | synthesis lowpass (1/2**1)*(binomial row) = (1/2, 1/2); analysis lowpass = (3/256, -3/256, -11/128, 11/128, 1/2, 1/2, 11/128, -11/128, -3/256, 3/256); synthesis lowpass has 1 zeros and analysis lowpass 5 zeros at z = -1; symmetric, linear phase |
| bior2.2 (synthesis 3 taps, analysis 5 taps) | synthesis lowpass (1/2**2)*(binomial row) = (1/4, 1/2, 1/4); analysis lowpass = (-1/8, 1/4, 3/4, 1/4, -1/8); synthesis lowpass has 2 zeros and analysis lowpass 2 zeros at z = -1; named LeGall 5/3 (JPEG 2000 reversible) |
| bior2.4 (synthesis 3 taps, analysis 9 taps) | synthesis lowpass (1/2**2)*(binomial row) = (1/4, 1/2, 1/4); analysis lowpass = (3/128, -3/64, -1/8, 19/64, 45/64, 19/64, -1/8, -3/64, 3/128); synthesis lowpass has 2 zeros and analysis lowpass 4 zeros at z = -1; symmetric, linear phase |
| bior2.6 (synthesis 3 taps, analysis 13 taps) | synthesis lowpass (1/2**2)*(binomial row) = (1/4, 1/2, 1/4); analysis lowpass = (-5/1024, 5/512, 17/512, -39/512, -123/1024, 81/256, 175/256, 81/256, -123/1024, -39/512, 17/512, 5/512, -5/1024); synthesis lowpass has 2 zeros and analysis lowpass 6 zeros at z = -1; symmetric, linear phase |
| bior2.8 (synthesis 3 taps, analysis 17 taps) | synthesis lowpass (1/2**2)*(binomial row) = (1/4, 1/2, 1/4); analysis lowpass = (35/32768, -35/16384, -75/8192, 335/16384, 307/8192, -1563/16384, -949/8192, 5359/16384, 11025/16384, 5359/16384, -949/8192, -1563/16384, 307/8192, 335/16384, -75/8192, -35/16384, 35/32768); synthesis lowpass has 2 zeros and analysis lowpass 8 zeros at z = -1; symmetric, linear phase |
| bior3.1 (synthesis 4 taps, analysis 4 taps) | synthesis lowpass (1/2**3)*(binomial row) = (1/8, 3/8, 3/8, 1/8); analysis lowpass = (-1/4, 3/4, 3/4, -1/4); synthesis lowpass has 3 zeros and analysis lowpass 1 zeros at z = -1; symmetric, linear phase |
| bior3.3 (synthesis 4 taps, analysis 8 taps) | synthesis lowpass (1/2**3)*(binomial row) = (1/8, 3/8, 3/8, 1/8); analysis lowpass = (3/64, -9/64, -7/64, 45/64, 45/64, -7/64, -9/64, 3/64); synthesis lowpass has 3 zeros and analysis lowpass 3 zeros at z = -1; symmetric, linear phase |
| bior3.5 (synthesis 4 taps, analysis 12 taps) | synthesis lowpass (1/2**3)*(binomial row) = (1/8, 3/8, 3/8, 1/8); analysis lowpass = (-5/512, 15/512, 19/512, -97/512, -13/256, 175/256, 175/256, -13/256, -97/512, 19/512, 15/512, -5/512); synthesis lowpass has 3 zeros and analysis lowpass 5 zeros at z = -1; symmetric, linear phase |
| bior3.7 (synthesis 4 taps, analysis 16 taps) | synthesis lowpass (1/2**3)*(binomial row) = (1/8, 3/8, 3/8, 1/8); analysis lowpass = (35/16384, -105/16384, -195/16384, 865/16384, 363/16384, -3489/16384, -307/16384, 11025/16384, 11025/16384, -307/16384, -3489/16384, 363/16384, 865/16384, -195/16384, -105/16384, 35/16384); synthesis lowpass has 3 zeros and analysis lowpass 7 zeros at z = -1; symmetric, linear phase |
| bior3.9 (synthesis 4 taps, analysis 20 taps) | synthesis lowpass (1/2**3)*(binomial row) = (1/8, 3/8, 3/8, 1/8); analysis lowpass = (-63/131072, 189/131072, 469/131072, -1911/131072, -327/32768, 2297/32768, 285/32768, -7419/32768, 95/65536, 43659/65536, 43659/65536, 95/65536, -7419/32768, 285/32768, 2297/32768, -327/32768, -1911/131072, 469/131072, 189/131072, -63/131072); synthesis lowpass has 3 zeros and analysis lowpass 9 zeros at z = -1; symmetric, linear phase |
| **CDF 9/7 (non-spline factorisation of Q_4, JPEG 2000 irreversible; computed from the real root of Q_4)** | |
| CDF 9/7 analysis lowpass (sum 1, 9 taps) | (0.026748757411, -0.016864118443, -0.078223266529, 0.266864118443, 0.602949018236); half-band product with the synthesis lowpass verified (centre 1, even-offset taps below 1e-16) |
| CDF 9/7 synthesis lowpass (sum 2, 7 taps) | (-0.091271763114, -0.057543526229, 0.591271763114, 1.115087052457) |
| Q_4 root constant | c = 1/root of Q_4(X) = 1 + 2*X + 5/2*X**2 + 5/2*X**3 equals -1.4603482098 |

Moments And Responses Of The Orthogonal Filters (Computed, Cross-Checked By Cascade Iteration):

| name | statement |
|---|---|
| **Scaling function means** | |
| db1 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 0.500000000 (support [0, 1], centre of the support 0.5) |
| db2 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 0.633974596 (support [0, 3], centre of the support 1.5) |
| db3 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 0.817401168 (support [0, 5], centre of the support 2.5) |
| db4 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.005393213 (support [0, 7], centre of the support 3.5) |
| db5 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.193908018 (support [0, 9], centre of the support 4.5) |
| db6 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.382160319 (support [0, 11], centre of the support 5.5) |
| db7 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.569983930 (support [0, 13], centre of the support 6.5) |
| db8 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.757369494 (support [0, 15], centre of the support 7.5) |
| db9 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 1.944350187 (support [0, 17], centre of the support 8.5) |
| db10 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 2.130968266 (support [0, 19], centre of the support 9.5) |
| sym2 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 0.633974596 (support [0, 3], centre of the support 1.5) |
| sym3 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 4.182598832 (support [0, 5], centre of the support 2.5) |
| sym4 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 4.014531935 (support [0, 7], centre of the support 3.5) |
| sym5 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 3.883657035 (support [0, 9], centre of the support 4.5) |
| sym6 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 5.098260900 (support [0, 11], centre of the support 5.5) |
| sym7 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 5.048570542 (support [0, 13], centre of the support 6.5) |
| sym8 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 7.839581997 (support [0, 15], centre of the support 7.5) |
| sym9 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 8.853426458 (support [0, 17], centre of the support 8.5) |
| sym10 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 10.319851524 (support [0, 19], centre of the support 9.5) |
| coif1 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 2.000000000 (support [0, 5], centre of the support 2.5) |
| coif2 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 4.000000000 (support [0, 11], centre of the support 5.5) |
| coif3 scaling mean | mean of the scaling function mu_1 = sum_k k*h_k/sqrt(2) = 6.000000000 (support [0, 17], centre of the support 8.5) |
| **Scaling function variances** | |
| db1 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.083333333 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db2 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db3 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db4 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db5 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db6 scaling variance | variance of the scaling function mu_2 - mu_1**2 = -0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db7 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db8 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db9 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| db10 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym2 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym3 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym4 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym5 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym6 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym7 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym8 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym9 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| sym10 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| coif1 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| coif2 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| coif3 scaling variance | variance of the scaling function mu_2 - mu_1**2 = 0.000000000 via (2**n - 1)*mu_n = sum_(k<n) binomial(n,k)*M_(n-k)*mu_k |
| **Wavelet means** | |
| db1 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.250000000 |
| db2 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| db3 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| db4 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| db5 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| db6 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| db7 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| db8 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| db9 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| db10 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| sym2 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| sym3 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| sym4 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| sym5 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| sym6 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| sym7 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| sym8 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| sym9 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| sym10 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| coif1 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| coif2 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = -0.000000000 |
| coif3 wavelet mean | mean of the wavelet integral t*psi(t) dt = (sqrt(2)/4)*sum_k k*g_k = 0.000000000 |
| **Magnitude responses off the half-band point** | |
| db1 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.853553391, at w = 3*pi/4: 0.146446609 (power complementarity: sum of w and w + pi values is 1) |
| db2 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.941941738, at w = 3*pi/4: 0.058058262 (power complementarity: sum of w and w + pi values is 1) |
| db3 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.975087369, at w = 3*pi/4: 0.024912631 (power complementarity: sum of w and w + pi values is 1) |
| db4 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.988898048, at w = 3*pi/4: 0.011101952 (power complementarity: sum of w and w + pi values is 1) |
| db5 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.994940220, at w = 3*pi/4: 0.005059780 (power complementarity: sum of w and w + pi values is 1) |
| db6 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.997659198, at w = 3*pi/4: 0.002340802 (power complementarity: sum of w and w + pi values is 1) |
| db7 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.998905396, at w = 3*pi/4: 0.001094604 (power complementarity: sum of w and w + pi values is 1) |
| db8 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999483988, at w = 3*pi/4: 0.000516012 (power complementarity: sum of w and w + pi values is 1) |
| db9 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999755203, at w = 3*pi/4: 0.000244797 (power complementarity: sum of w and w + pi values is 1) |
| db10 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999883276, at w = 3*pi/4: 0.000116724 (power complementarity: sum of w and w + pi values is 1) |
| sym2 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.941941738, at w = 3*pi/4: 0.058058262 (power complementarity: sum of w and w + pi values is 1) |
| sym3 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.975087369, at w = 3*pi/4: 0.024912631 (power complementarity: sum of w and w + pi values is 1) |
| sym4 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.988898048, at w = 3*pi/4: 0.011101952 (power complementarity: sum of w and w + pi values is 1) |
| sym5 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.994940220, at w = 3*pi/4: 0.005059780 (power complementarity: sum of w and w + pi values is 1) |
| sym6 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.997659198, at w = 3*pi/4: 0.002340802 (power complementarity: sum of w and w + pi values is 1) |
| sym7 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.998905396, at w = 3*pi/4: 0.001094604 (power complementarity: sum of w and w + pi values is 1) |
| sym8 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999483988, at w = 3*pi/4: 0.000516012 (power complementarity: sum of w and w + pi values is 1) |
| sym9 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999755203, at w = 3*pi/4: 0.000244797 (power complementarity: sum of w and w + pi values is 1) |
| sym10 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.999883276, at w = 3*pi/4: 0.000116724 (power complementarity: sum of w and w + pi values is 1) |
| coif1 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.945162418, at w = 3*pi/4: 0.054837582 (power complementarity: sum of w and w + pi values is 1) |
| coif2 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.990407814, at w = 3*pi/4: 0.009592186 (power complementarity: sum of w and w + pi values is 1) |
| coif3 power response | squared magnitude response \|m0(w)\|**2 at w = pi/4: 0.998123304, at w = 3*pi/4: 0.001876696 (power complementarity: sum of w and w + pi values is 1) |


Highpass Moments, Energy Distribution And Group Delay Of The Orthogonal Filters:

| name | statement |
|---|---|
| **Highpass vanishing and first nonvanishing moments** | |
| db1 highpass moments | highpass moments: sum g_k = 0.0e+00 (zero), first nonvanishing discrete moment sum_k k**1*g_k = -0.707106781 (moments l < 1 vanish to 1e-9 relative) |
| db2 highpass moments | highpass moments: sum g_k = 1.4e-16 (zero), first nonvanishing discrete moment sum_k k**2*g_k = -1.22474487 (moments l < 2 vanish to 1e-9 relative) |
| db3 highpass moments | highpass moments: sum g_k = 1.8e-15 (zero), first nonvanishing discrete moment sum_k k**3*g_k = -3.35410197 (moments l < 3 vanish to 1e-9 relative) |
| db4 highpass moments | highpass moments: sum g_k = 2.4e-16 (zero), first nonvanishing discrete moment sum_k k**4*g_k = -12.5499004 (moments l < 4 vanish to 1e-9 relative) |
| db5 highpass moments | highpass moments: sum g_k = 1.6e-17 (zero), first nonvanishing discrete moment sum_k k**5*g_k = -59.5294045 (moments l < 5 vanish to 1e-9 relative) |
| db6 highpass moments | highpass moments: sum g_k = 4.7e-16 (zero), first nonvanishing discrete moment sum_k k**6*g_k = -341.970393 (moments l < 6 vanish to 1e-9 relative) |
| db7 highpass moments | highpass moments: sum g_k = 3.1e-16 (zero), first nonvanishing discrete moment sum_k k**7*g_k = -2306.71642 (moments l < 7 vanish to 1e-9 relative) |
| db8 highpass moments | highpass moments: sum g_k = 6.1e-17 (zero), first nonvanishing discrete moment sum_k k**8*g_k = -17867.7485 (moments l < 8 vanish to 1e-9 relative) |
| db9 highpass moments | highpass moments: sum g_k = 2.7e-16 (zero), first nonvanishing discrete moment sum_k k**9*g_k = -156278.973 (moments l < 9 vanish to 1e-9 relative) |
| db10 highpass moments | highpass moments: sum g_k = 3.4e-16 (zero), first nonvanishing discrete moment sum_k k**10*g_k = -1523219.01 (moments l < 10 vanish to 1e-9 relative) |
| sym2 highpass moments | highpass moments: sum g_k = 1.4e-16 (zero), first nonvanishing discrete moment sum_k k**2*g_k = -1.22474487 (moments l < 2 vanish to 1e-9 relative) |
| sym3 highpass moments | highpass moments: sum g_k = 6.9e-16 (zero), first nonvanishing discrete moment sum_k k**3*g_k = -3.35410197 (moments l < 3 vanish to 1e-9 relative) |
| sym4 highpass moments | highpass moments: sum g_k = 1.4e-16 (zero), first nonvanishing discrete moment sum_k k**4*g_k = -12.5499004 (moments l < 4 vanish to 1e-9 relative) |
| sym5 highpass moments | highpass moments: sum g_k = 2.0e-16 (zero), first nonvanishing discrete moment sum_k k**5*g_k = -59.5294045 (moments l < 5 vanish to 1e-9 relative) |
| sym6 highpass moments | highpass moments: sum g_k = 9.6e-17 (zero), first nonvanishing discrete moment sum_k k**6*g_k = -341.970393 (moments l < 6 vanish to 1e-9 relative) |
| sym7 highpass moments | highpass moments: sum g_k = 1.2e-16 (zero), first nonvanishing discrete moment sum_k k**7*g_k = -2306.71642 (moments l < 7 vanish to 1e-9 relative) |
| sym8 highpass moments | highpass moments: sum g_k = 6.0e-17 (zero), first nonvanishing discrete moment sum_k k**8*g_k = -17867.7485 (moments l < 8 vanish to 1e-9 relative) |
| sym9 highpass moments | highpass moments: sum g_k = 2.5e-17 (zero), first nonvanishing discrete moment sum_k k**9*g_k = -156278.973 (moments l < 9 vanish to 1e-9 relative) |
| sym10 highpass moments | highpass moments: sum g_k = 1.1e-17 (zero), first nonvanishing discrete moment sum_k k**10*g_k = 1523219.01 (moments l < 10 vanish to 1e-9 relative) |
| coif1 highpass moments | highpass moments: sum g_k = 3.5e-18 (zero), first nonvanishing discrete moment sum_k k**2*g_k = 1.16372191 (moments l < 2 vanish to 1e-9 relative) |
| coif2 highpass moments | highpass moments: sum g_k = 4.4e-17 (zero), first nonvanishing discrete moment sum_k k**4*g_k = -11.18525 (moments l < 4 vanish to 1e-9 relative) |
| coif3 highpass moments | highpass moments: sum g_k = 1.0e-17 (zero), first nonvanishing discrete moment sum_k k**6*g_k = 292.412364 (moments l < 6 vanish to 1e-9 relative) |
| **Energy distribution over the taps** | |
| db1 tap energy | fraction of filter energy in the first half of the taps: 0.500000; largest tap 0.707106781 at index 0 |
| db2 tap energy | fraction of filter energy in the first half of the taps: 0.933013; largest tap 0.836516304 at index 1 |
| db3 tap energy | fraction of filter energy in the first half of the taps: 0.973231; largest tap 0.806891509 at index 1 |
| db4 tap energy | fraction of filter energy in the first half of the taps: 0.962873; largest tap 0.714846571 at index 1 |
| db5 tap energy | fraction of filter energy in the first half of the taps: 0.992735; largest tap 0.724308528 at index 2 |
| db6 tap energy | fraction of filter energy in the first half of the taps: 0.988714; largest tap 0.751133908 at index 2 |
| db7 tap energy | fraction of filter energy in the first half of the taps: 0.991620; largest tap 0.729132091 at index 2 |
| db8 tap energy | fraction of filter energy in the first half of the taps: 0.997458; largest tap 0.675630736 at index 2 |
| db9 tap energy | fraction of filter energy in the first half of the taps: 0.994882; largest tap 0.657288078 at index 3 |
| db10 tap energy | fraction of filter energy in the first half of the taps: 0.997895; largest tap 0.688459039 at index 3 |
| sym2 tap energy | fraction of filter energy in the first half of the taps: 0.933013; largest tap 0.836516304 at index 1 |
| sym3 tap energy | fraction of filter energy in the first half of the taps: 0.026769; largest tap 0.806891509 at index 4 |
| sym4 tap energy | fraction of filter energy in the first half of the taps: 0.099761; largest tap 0.803738752 at index 4 |
| sym5 tap energy | fraction of filter energy in the first half of the taps: 0.566228; largest tap 0.723407690 at index 4 |
| sym6 tap energy | fraction of filter energy in the first half of the taps: 0.878020; largest tap 0.787641141 at index 5 |
| sym7 tap energy | fraction of filter energy in the first half of the taps: 0.983805; largest tap 0.781921593 at index 5 |
| sym8 tap energy | fraction of filter energy in the first half of the taps: 0.138913; largest tap 0.777185752 at index 8 |
| sym9 tap energy | fraction of filter energy in the first half of the taps: 0.423414; largest tap 0.717897083 at index 9 |
| sym10 tap energy | fraction of filter energy in the first half of the taps: 0.129673; largest tap 0.766954837 at index 10 |
| coif1 tap energy | fraction of filter energy in the first half of the taps: 0.846344; largest tap 0.852572020 at index 2 |
| coif2 tap energy | fraction of filter energy in the first half of the taps: 0.990021; largest tap 0.812723635 at index 4 |
| coif3 tap energy | fraction of filter energy in the first half of the taps: 0.991691; largest tap 0.793777223 at index 6 |
| **Group delay** | |
| db1 group delay | group delay at w = 0: 0.500000000 samples, at w = pi/2: 0.500000 samples (centre of a symmetric filter would be 0.5) |
| db2 group delay | group delay at w = 0: 0.633974596 samples, at w = pi/2: 1.066987 samples (centre of a symmetric filter would be 1.5) |
| db3 group delay | group delay at w = 0: 0.817401168 samples, at w = pi/2: 1.624570 samples (centre of a symmetric filter would be 2.5) |
| db4 group delay | group delay at w = 0: 1.005393213 samples, at w = pi/2: 2.174983 samples (centre of a symmetric filter would be 3.5) |
| db5 group delay | group delay at w = 0: 1.193908018 samples, at w = pi/2: 2.720229 samples (centre of a symmetric filter would be 4.5) |
| db6 group delay | group delay at w = 0: 1.382160319 samples, at w = pi/2: 3.261584 samples (centre of a symmetric filter would be 5.5) |
| db7 group delay | group delay at w = 0: 1.569983930 samples, at w = pi/2: 3.799888 samples (centre of a symmetric filter would be 6.5) |
| db8 group delay | group delay at w = 0: 1.757369494 samples, at w = pi/2: 4.335723 samples (centre of a symmetric filter would be 7.5) |
| db9 group delay | group delay at w = 0: 1.944350187 samples, at w = pi/2: 4.869507 samples (centre of a symmetric filter would be 8.5) |
| db10 group delay | group delay at w = 0: 2.130968266 samples, at w = pi/2: 5.401554 samples (centre of a symmetric filter would be 9.5) |
| sym2 group delay | group delay at w = 0: 0.633974596 samples, at w = pi/2: 1.066987 samples (centre of a symmetric filter would be 1.5) |
| sym3 group delay | group delay at w = 0: 4.182598832 samples, at w = pi/2: 3.375430 samples (centre of a symmetric filter would be 2.5) |
| sym4 group delay | group delay at w = 0: 4.014531935 samples, at w = pi/2: 4.020223 samples (centre of a symmetric filter would be 3.5) |
| sym5 group delay | group delay at w = 0: 3.883657035 samples, at w = pi/2: 4.672224 samples (centre of a symmetric filter would be 4.5) |
| sym6 group delay | group delay at w = 0: 5.098260900 samples, at w = pi/2: 4.899939 samples (centre of a symmetric filter would be 5.5) |
| sym7 group delay | group delay at w = 0: 5.048570542 samples, at w = pi/2: 5.480728 samples (centre of a symmetric filter would be 6.5) |
| sym8 group delay | group delay at w = 0: 7.839581997 samples, at w = pi/2: 8.171738 samples (centre of a symmetric filter would be 7.5) |
| sym9 group delay | group delay at w = 0: 8.853426458 samples, at w = pi/2: 8.239027 samples (centre of a symmetric filter would be 8.5) |
| sym10 group delay | group delay at w = 0: 10.319851524 samples, at w = pi/2: 10.151676 samples (centre of a symmetric filter would be 9.5) |
| coif1 group delay | group delay at w = 0: 2.000000000 samples, at w = pi/2: 2.048203 samples (centre of a symmetric filter would be 2.5) |
| coif2 group delay | group delay at w = 0: 4.000000000 samples, at w = pi/2: 4.121118 samples (centre of a symmetric filter would be 5.5) |
| coif3 group delay | group delay at w = 0: 6.000000000 samples, at w = pi/2: 6.178933 samples (centre of a symmetric filter would be 8.5) |


Exact Highpass Filters And Reconstruction Tests Of The Spline Biorthogonal Banks:

| name | statement |
|---|---|
| **Analysis highpass filters** | |
| bior1.1 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1, -1); sum = 0 |
| bior1.3 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1, -1); sum = 0 |
| bior1.5 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1, -1); sum = 0 |
| bior2.2 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/2, -1, 1/2); sum = 0 |
| bior2.4 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/2, -1, 1/2); sum = 0 |
| bior2.6 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/2, -1, 1/2); sum = 0 |
| bior2.8 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/2, -1, 1/2); sum = 0 |
| bior3.1 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/4, -3/4, 3/4, -1/4); sum = 0 |
| bior3.3 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/4, -3/4, 3/4, -1/4); sum = 0 |
| bior3.5 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/4, -3/4, 3/4, -1/4); sum = 0 |
| bior3.7 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/4, -3/4, 3/4, -1/4); sum = 0 |
| bior3.9 analysis highpass (exact, h1[n] = (-1)**n*g0[n]) | (1/4, -3/4, 3/4, -1/4); sum = 0 |
| **Synthesis highpass filters** | |
| bior1.1 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-1/2, 1/2); sum = 0 |
| bior1.3 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (1/16, 1/16, -1/2, 1/2, -1/16, -1/16); sum = 0 |
| bior1.5 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-3/256, -3/256, 11/128, 11/128, -1/2, 1/2, -11/128, -11/128, 3/256, 3/256); sum = 0 |
| bior2.2 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (1/8, 1/4, -3/4, 1/4, 1/8); sum = 0 |
| bior2.4 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-3/128, -3/64, 1/8, 19/64, -45/64, 19/64, 1/8, -3/64, -3/128); sum = 0 |
| bior2.6 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (5/1024, 5/512, -17/512, -39/512, 123/1024, 81/256, -175/256, 81/256, 123/1024, -39/512, -17/512, 5/512, 5/1024); sum = 0 |
| bior2.8 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-35/32768, -35/16384, 75/8192, 335/16384, -307/8192, -1563/16384, 949/8192, 5359/16384, -11025/16384, 5359/16384, 949/8192, -1563/16384, -307/8192, 335/16384, 75/8192, -35/16384, -35/32768); sum = 0 |
| bior3.1 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (1/4, 3/4, -3/4, -1/4); sum = 0 |
| bior3.3 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-3/64, -9/64, 7/64, 45/64, -45/64, -7/64, 9/64, 3/64); sum = 0 |
| bior3.5 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (5/512, 15/512, -19/512, -97/512, 13/256, 175/256, -175/256, -13/256, 97/512, 19/512, -15/512, -5/512); sum = 0 |
| bior3.7 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (-35/16384, -105/16384, 195/16384, 865/16384, -363/16384, -3489/16384, 307/16384, 11025/16384, -11025/16384, -307/16384, 3489/16384, 363/16384, -865/16384, -195/16384, 105/16384, 35/16384); sum = 0 |
| bior3.9 synthesis highpass (exact, g1[n] = -(-1)**n*h0[n]) | (63/131072, 189/131072, -469/131072, -1911/131072, 327/32768, 2297/32768, -285/32768, -7419/32768, -95/65536, 43659/65536, -43659/65536, 95/65536, 7419/32768, 285/32768, -2297/32768, -327/32768, 1911/131072, 469/131072, -189/131072, -63/131072); sum = 0 |
| **Exact perfect-reconstruction tests** | |
| bior1.1 PR test | exact PR on a random integer signal with total delay 1 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 1/2 = 0.500000, of synthesis lowpass (sum 2) 2 = 2.000000 |
| bior1.3 PR test | exact PR on a random integer signal with total delay 3 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 33/64 = 0.515625, of synthesis lowpass (sum 2) 2 = 2.000000 |
| bior1.5 PR test | exact PR on a random integer signal with total delay 5 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 8685/16384 = 0.530090, of synthesis lowpass (sum 2) 2 = 2.000000 |
| bior2.2 PR test | exact PR on a random integer signal with total delay 3 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 23/32 = 0.718750, of synthesis lowpass (sum 2) 3/2 = 1.500000 |
| bior2.4 PR test | exact PR on a random integer signal with total delay 5 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 5795/8192 = 0.707397, of synthesis lowpass (sum 2) 3/2 = 1.500000 |
| bior2.6 PR test | exact PR on a random integer signal with total delay 7 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 186235/262144 = 0.710430, of synthesis lowpass (sum 2) 3/2 = 1.500000 |
| bior2.8 PR test | exact PR on a random integer signal with total delay 9 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 384211275/536870912 = 0.715649, of synthesis lowpass (sum 2) 3/2 = 1.500000 |
| bior3.1 PR test | exact PR on a random integer signal with total delay 3 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 5/4 = 1.250000, of synthesis lowpass (sum 2) 5/4 = 1.250000 |
| bior3.3 PR test | exact PR on a random integer signal with total delay 5 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 541/512 = 1.056641, of synthesis lowpass (sum 2) 5/4 = 1.250000 |
| bior3.5 PR test | exact PR on a random integer signal with total delay 7 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 33299/32768 = 1.016205, of synthesis lowpass (sum 2) 5/4 = 1.250000 |
| bior3.7 PR test | exact PR on a random integer signal with total delay 9 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 16843533/16777216 = 1.003953, of synthesis lowpass (sum 2) 5/4 = 1.250000 |
| bior3.9 PR test | exact PR on a random integer signal with total delay 11 and gain 1 (zero-extended signal, all 40 samples); energy of analysis lowpass 2149118895/2147483648 = 1.000761, of synthesis lowpass (sum 2) 5/4 = 1.250000 |


One-Level Orthonormal DWT Of Named Signals And Measured Lifting Counts:

| name | statement |
|---|---|
| **db2 periodised transforms** | |
| db2 one-level periodised DWT of impulse at 0, x = (1, 0, 0, 0, 0, 0, 0, 0) | approximation (0.482963, 0.000000, 0.000000, 0.224144), detail (-0.129410, 0.000000, 0.000000, 0.836516) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of impulse at 3, x = (0, 0, 0, 1, 0, 0, 0, 0) | approximation (-0.129410, 0.836516, 0.000000, 0.000000), detail (-0.482963, -0.224144, 0.000000, 0.000000) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of constant 1, x = (1, 1, 1, 1, 1, 1, 1, 1) | approximation (1.414214, 1.414214, 1.414214, 1.414214), detail (0.000000, 0.000000, 0.000000, 0.000000) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of ramp 0..7, x = (0, 1, 2, 3, 4, 5, 6, 7) | approximation (0.896575, 3.725003, 6.553430, 8.623982), detail (0.000000, 0.000000, 0.000000, -2.828427) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of alternating +1,-1, x = (1, -1, 1, -1, 1, -1, 1, -1) | approximation (0.000000, 0.000000, 0.000000, 0.000000), detail (1.414214, 1.414214, 1.414214, 1.414214) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of step from 4, x = (0, 0, 0, 0, 1, 1, 1, 1) | approximation (0.000000, 0.094734, 1.414214, 1.319479), detail (0.000000, 0.353553, 0.000000, -0.353553) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of squares 0..49, x = (0, 1, 4, 9, 16, 25, 36, 49) | approximation (0.568406, 9.811562, 30.368427, 58.246554), detail (-1.224745, -1.224745, -1.224745, -16.124755) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| db2 one-level periodised DWT of sawtooth 0,1,2,3,0,1,2,3, x = (0, 1, 2, 3, 0, 1, 2, 3) | approximation (0.896575, 3.346065, 0.896575, 3.346065), detail (0.000000, -1.414214, 0.000000, -1.414214) with correlation convention a[k] = sum_m h[m]*x[(2k + m) mod 8], g = (-1)**m*h[3 - m] |
| **Operation counts per pair of samples** | |
| CDF 9/7 lifting, one pair of samples | 8 additions and 6 multiplications (4 steps of 2 additions and 1 multiplication, plus 2 scalings) |
| CDF 5/3 lifting, one pair of samples | 4 additions and 2 shifts (2 additions plus shift for each of the two steps), no multiplications |
| CDF 9/7 plain convolution, one pair of samples | 16 multiplications and 14 additions (9 + 7 taps), 9 multiplications with symmetry folding and still 14 additions |
| CDF 5/3 plain convolution, one pair of samples | 8 multiplications and 6 additions (5 + 3 taps), 5 multiplications with symmetry folding |


Half-Band Autocorrelations And Scaling Function Values:

| name | statement |
|---|---|
| **Autocorrelation of the lowpass filters** | |
| db2 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_3 = (0.562500000, -0.062500000) |
| db3 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_5 = (0.585937500, -0.097656250, 0.011718750) |
| db4 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_7 = (0.598144531, -0.119628906, 0.023925781, -0.002441406) |
| db5 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_9 = (0.605621338, -0.134582520, 0.034606934, -0.006179810, 0.000534058) |
| db6 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_11 = (0.610668182, -0.145397186, 0.043619156, -0.010385513, 0.001615524, -0.000120163) |
| db7 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_13 = (0.614303112, -0.153575778, 0.051191926, -0.014626265, 0.003102541, -0.000423074, 0.000027537) |
| db8 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_15 = (0.617045537, -0.159974769, 0.057590917, -0.018698350, 0.004847720, -0.000915304, 0.000110641, -0.000006393) |
| db9 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_17 = (0.619188056, -0.165116815, 0.063044602, -0.022515929, 0.006735534, -0.001574541, 0.000266461, -0.000028867, 0.000001498) |
| db10 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_19 = (0.620908023, -0.169338552, 0.067735421, -0.026052085, 0.008684028, -0.002368371, 0.000501002, -0.000076624, 0.000007512, -0.000000354) |
| sym4 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_7 = (0.598144531, -0.119628906, 0.023925781, -0.002441406) |
| sym5 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_9 = (0.605621338, -0.134582520, 0.034606934, -0.006179810, 0.000534058) |
| sym6 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_11 = (0.610668182, -0.145397186, 0.043619156, -0.010385513, 0.001615524, -0.000120163) |
| sym7 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_13 = (0.614303112, -0.153575778, 0.051191926, -0.014626265, 0.003102541, -0.000423074, 0.000027537) |
| sym8 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_15 = (0.617045537, -0.159974769, 0.057590917, -0.018698350, 0.004847720, -0.000915304, 0.000110641, -0.000006393) |
| sym9 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_17 = (0.619188056, -0.165116815, 0.063044602, -0.022515929, 0.006735534, -0.001574541, 0.000266461, -0.000028867, 0.000001498) |
| sym10 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_19 = (0.620908023, -0.169338552, 0.067735421, -0.026052085, 0.008684028, -0.002368371, 0.000501002, -0.000076624, 0.000007512, -0.000000354) |
| coif1 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_5 = (0.564777364, -0.065916046, 0.001138682) |
| coif2 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_11 = (0.600178082, -0.123766856, 0.027007973, -0.003623492, 0.000216101, -0.000011808) |
| coif3 autocorrelation | half-band autocorrelation a_l = sum_n h_n*h_(n+l): a_0 = 1, a_(2m) = 0 (m >= 1, to 1e-12), odd lags a_1..a_17 = (0.612332294, -0.149211193, 0.047297596, -0.012601279, 0.002498352, -0.000348951, 0.000036181, -0.000003132, 0.000000131) |
| **Scaling function at integers and half-integers** | |
| db2 scaling values | phi(k) for k = 1..2: (1.366025404, -0.366025404), sum = 1, residual 3e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.933013, 0.000000, 0.066987 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| db3 scaling values | phi(k) for k = 1..4: (1.286335069, -0.385836961, 0.095267546, 0.004234346), sum = 1, residual 1e-15; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.605178, 0.441122, -0.014971 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| db4 scaling values | phi(k) for k = 1..6: (1.007169978, -0.033836954, 0.039610463, -0.011764358, -0.001197958, 0.000018829), sum = 1, residual 1e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.328139, 0.877295, -0.242008 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| db5 scaling values | phi(k) for k = 1..8: (0.696136055, 0.449057605, -0.182254005, 0.037231823, 0.001517575, -0.001726796, 0.000037569, 0.000000174), sum = 1, residual 4e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.157618, 1.055275, -0.305175 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| sym4 scaling values | phi(k) for k = 1..6: (0.002305174, 0.051486628, -0.183040682, 1.195458222, -0.073798715, 0.007589373), sum = 1, residual 4e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.000105, -0.009582, 0.025320 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| coif1 scaling values | phi(k) for k = 1..4: (-0.327296156, 1.661437828, -0.340987187, 0.006845515), sum = 1, residual 4e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.033666, 0.434380, 0.530091 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |
| coif2 scaling values | phi(k) for k = 1..10: (0.000750387, 0.034277588, -0.147015492, 1.230313627, -0.162912365, 0.047085787, -0.002527238, 0.000025178, 0.000002530, -0.000000003), sum = 1, residual 8e-16; half-integers phi(1/2), phi(3/2), phi(5/2) = 0.000017, -0.005489, -0.042334 from phi(x/2) = sqrt(2)*sum_j h_j*phi(x - j) |


Biorthogonal Families, CDF 5/3 And 9/7 Facts:

CDF 5/3 Analysis And Synthesis Filters: analysis lowpass (-1/8, 1/4, 3/4, 1/4, -1/8) (DC gain 1), analysis highpass (-1/2, 1, -1/2), synthesis lowpass (1/2, 1, 1/2) (DC gain 2), synthesis highpass (-1/8, -1/4, 3/4, -1/4, -1/8); product of the lowpass pair is half-band with centre 1 (checked in exact rationals)
CDF 5/3 Equals bior2.2 And LeGall: the 5-tap/3-tap pair of Le Gall and Tabatabai (1988) is the spline biorthogonal pair with Nr = Nd = 2 in sqrt(2)-normalised form: dec_lo = sqrt(2)*(-1/8, 1/4, 3/4, 1/4, -1/8), rec_lo = sqrt(2)*(1/4, 1/2, 1/4)
CDF 5/3 Vanishing Moments: analysis highpass has 2 vanishing moments (zeros of the synthesis lowpass at z = -1 of order 2) and synthesis highpass has 2 (zeros of the analysis lowpass of order 2)
CDF 9/7 Construction: Q_4(X) = 1 + 2*X + (5/2)*X**2 + (5/2)*X**3 has one real root with c = 1/root = -1.4603482098; q_prim = 1 - c*X (7-tap synthesis lowpass), q_dual = 1 + (c + 2)*X + (c**2 + 2*c + 5/2)*X**2 (9-tap analysis lowpass), computed and verified half-band to 1e-16
CDF 9/7 Analysis Lowpass Taps: (0.026748757411, -0.016864118443, -0.078223266529, 0.266864118443, 0.602949018236, 0.266864118443, -0.078223266529, -0.016864118443, 0.026748757411) with DC gain 1 and 4 zeros at pi
CDF 9/7 Synthesis Lowpass Taps (Sum 2): (-0.091271763114, -0.057543526229, 0.591271763114, 1.115087052457, 0.591271763114, -0.057543526229, -0.091271763114) with 4 zeros at pi
CDF 9/7 Analysis Highpass (Sum 0): (0.091271763114, -0.057543526229, -0.591271763114, 1.115087052457, -0.591271763114, -0.057543526229, 0.091271763114) (from the lifting impulse response, Nyquist gain -2 with this sign convention) and zero DC gain
CDF 9/7 Lifting Constants: alpha = -1.586134342059924, beta = -0.052980118572961, gamma = 0.882911075530934, delta = 0.443506852043971, K = 1.230174104914001 (lifting steps reproduce the 9-tap analysis lowpass to 3e-15 and invert to 7e-16)
CDF 9/7 Lifting Algorithm: odd[i] += alpha*(even[i] + even[i+1]); even[i] += beta*(odd[i-1] + odd[i]); odd[i] += gamma*(even[i] + even[i+1]); even[i] += delta*(odd[i-1] + odd[i]); then low = even/K, high = odd*K (periodic or symmetric neighbours)
CDF 9/7 Inverse Lifting: even *= K, odd /= K; even[i] -= delta*(odd[i-1] + odd[i]); odd[i] -= gamma*(even[i] + even[i+1]); even[i] -= beta*(odd[i-1] + odd[i]); odd[i] -= alpha*(even[i] + even[i+1])
CDF 9/7 Vanishing Moments: 4 for the analysis wavelet and 4 for the synthesis wavelet (zeros at pi of the two lowpass filters), the same lengths 9 and 7 with 6 and 2 moments for the trivial factorisation q_prim = 1
Reverse Biorthogonal (rbio): rbioNr.Nd swaps the roles of analysis and synthesis of biorNr.Nd: decomposition filters of rbio are the reconstruction filters of bior and vice versa
Spline Biorthogonal Numbering: in biorNr.Nd the analysis wavelet has Nr vanishing moments (the analysis highpass is the modulation of the synthesis lowpass, which has Nr zeros at pi) and the synthesis wavelet has Nd (verified in exact arithmetic for twelve pairs); lowpass lengths are Nr + 1 (reconstruction) and Nd + 2*(L - 1) + 1 (decomposition) with L = (Nr + Nd)/2
Spline Bior Existence Condition: Nr and Nd must have the same parity (so that L = (Nr + Nd)/2 is an integer); bior1.1 = Haar, bior1.3, bior1.5, bior2.2, bior2.4, bior2.6, bior2.8, bior3.1, bior3.3, bior3.5, bior3.7, bior3.9, and the non-spline bior4.4, bior5.5, bior6.8 are the PyWavelets members
Non-Spline Members bior4.4, bior5.5, bior6.8: factorisations of the Daubechies half-band polynomial that split the roots between analysis and synthesis to obtain nearly equal lengths (bior4.4 = CDF 9/7 with 9 and 7 taps); not obtained from the pure B-spline rule above
Biorthogonal Wavelet Dual Smoothness Trade: for fixed total zero count 2*L the smoothness of analysis and synthesis scaling functions trade off; spline pairs put all roots into one side (smooth synthesis spline, less regular analysis function), CDF 9/7 balances the two


CDF 5/3 Zero-Phase Responses: analysis lowpass H0(w) = 3/4 + (1/2)*cos(w) - (1/4)*cos(2*w), analysis highpass H1(w) = 1 - cos(w) (up to sign), synthesis lowpass G0(w) = 1 + cos(w) = 2*cos(w/2)**2 (verified numerically), gains H0(0) = 1, H1(pi) = 2, G0(0) = 2

Vanishing Moments, Regularity, Symmetry And Phase:

Vanishing Moment Equivalences (Discrete): for a lowpass h with sum h = sqrt(2) the following are equivalent: (i) sum_k (-1)**k*k**l*h_k = 0 for l = 0..p-1; (ii) H(w) has a zero of order p at w = pi; (iii) H(z) is divisible by (1 + z**(-1))**p; (iv) the highpass annihilates sampled polynomials of degree < p
Maximal Vanishing Moments For Length N: an orthogonal FIR filter with N = 2*p taps has at most p vanishing moments, attained uniquely (up to the spectral factor choice) by the Daubechies family; N = 2*p is also the minimal length for p moments
Orthogonality Plus Vanishing Moments Count: for N = 2*p taps there are 1 (sum) + p (orthogonality) + (p - 1) (moments l = 1..p-1) = 2*p equations in 2*p unknowns, solved by 2**floor(p/2) real isolated solutions up to the mirror (Daubechies uniqueness count)
Daubechies Theorem On Symmetry: the only real compactly supported orthonormal wavelet with symmetric or antisymmetric psi is the Haar wavelet; complex-valued symmetric orthogonal compactly supported wavelets exist (Lawton, Lina-Mayrand), and real symmetric compactly supported ones exist for biorthogonal systems and for multiwavelets
Linear Phase And Symmetry Equivalence: a real FIR filter has exactly linear phase iff h[n] = +-h[N-1-n] (symmetric or antisymmetric), four types by parity of N and sign
Linear Phase Types: Type I symmetric odd length (whole-sample), Type II symmetric even length (half-sample, forced zero at pi), Type III antisymmetric odd length (zeros at 0 and pi), Type IV antisymmetric even length (zero at 0); the biorthogonal 5/3 and 9/7 lowpass filters are Type I
Regularity Statement For db2: the scaling function of db2 is Holder continuous with exponent 2 - log2(1 + sqrt(3)) = 0.5500157 (exactly: alpha = 2 - log2(1 + sqrt(3))) and not differentiable at dyadic points; db2 psi has the same exponent
Regularity Of Biorthogonal Spline Synthesis Function: the synthesis scaling function of biorNr.Nd is the cardinal B-spline of order Nr (degree Nr - 1) with Sobolev regularity Nr - 1/2 and Holder exponent Nr - 1
Cascade Convergence Statement: the cascade algorithm phi_(n+1) = sqrt(2)*sum_k h_k*phi_n(2t - k) starting from the box function converges uniformly to phi (Hoelder) iff the transition operator satisfies the Cohen-Daubechies-Feauveau-Lawton spectral conditions; verified numerically for db2, sym4, coif1 by iterating 40 times on a dyadic grid
Values Of Scaling Function On Integers: (phi(k))_k is the eigenvector of the matrix (sqrt(2)*h_(2i - j))_(i,j) for eigenvalue 1 normalised by sum phi(k) = 1; for db2 phi(1) = (1 + sqrt(3))/2 and phi(2) = (1 - sqrt(3))/2 with phi(0) = phi(3) = 0
Dyadic Values Of Scaling Function: phi(k/2**j) obtained exactly by repeated application of phi(x/2) = sqrt(2)*sum_k h_k*phi(x - k) and recursion from the integer values (no numerical integration required)
Fixed Moment Recursion: moments mu_n = integral t**n*phi(t) dt obey (2**n - 1)*mu_n = sum_(k=0..n-1) binomial(n, k)*M_(n-k)*mu_k with M_j = sum_l l**j*h_l/sqrt(2), mu_0 = 1 (cross-checked by the cascade algorithm for db2, sym4, coif1 to 1e-5)
Orthogonal Filter Moments: for coif_L the centred moments sum_k (k - 2L)**l*h_k vanish for l = 1..2L-1, so the mean of phi equals 2L (coif1 mean 2, coif2 mean 4 in this orientation)
Approximation Order And Vanishing Moments: p vanishing moments give L2 approximation order p: ||f - P_j f|| <= C*2**(-j*p)*||f**(p)|| for f in the Sobolev space of order p (needs phi to reproduce polynomials of degree p - 1)
Sparse Representation Of Smooth Functions: for f in C**p the detail coefficients at scale j are O(2**(-j*(p + 1/2))) (normalised) away from singularities, with p vanishing moments

Regularity Growth Of Daubechies Family: Holder regularity of db_p grows linearly with p (Daubechies-Lagarias asymptotic slope 1 - log2(3)/2 = 0.2075 for the extremal-phase family) so db_p is C**k for k below about 0.2*p
Haar Regularity: the Haar scaling function is discontinuous, in L2 and in the Sobolev space H**s only for s < 1/2
Autocorrelation Of The Scaling Function: A(k) = integral phi(x)*phi(x + k) dx satisfies A(k) = sum_l a_l*A(2*k + l) with a_l = sum_n h_n*h_(n+l) (sqrt(2)-normalised filter), and A(k) = delta[k] iff the integer shifts of phi are orthonormal
Tap Counting Of Phi Support: for N filter taps the scaling function equals zero outside [0, N - 1]; evaluating phi at the integers uses the (N - 2) interior integers, db2 gives phi(1) = (1 + sqrt(3))/2, phi(2) = (1 - sqrt(3))/2

==================== STATIONARY (UNDECIMATED) WAVELET TRANSFORM, MODWT AND A TROUS ALGORITHM ====================

SWT, MODWT And A Trous Definitions And Facts:

Stationary Wavelet Transform Definition: replace the downsampling in the Mallat pyramid by dilating the filters: level j uses h_j[k] = h[k/2**(j-1)] for k divisible by 2**(j-1) and zero otherwise (2**(j-1) - 1 zeros between taps), output length n at every level (no decimation)
A Trous Algorithm (Holschneider et al. 1989): a_j[t] = sum_k h[k]*a_(j-1)[t - 2**(j-1)*k], d_j[t] = sum_k g[k]*a_(j-1)[t - 2**(j-1)*k] (French for with holes), cost 2*L*n multiplications per level
SWT Redundancy Factor: J levels produce (J + 1)*n coefficients for an n-sample signal (J detail levels plus one approximation), redundancy J + 1 in 1D; in 2D with three detail bands per level the factor is 3*J + 1
SWT Cost: a J-level SWT costs 2*L*n*J multiplications, versus 2*L*n*(1 - 2**(-J)) for the decimated DWT (J times more for large J)
SWT Level-j Filter Length: the dilated filter has (L - 1)*2**(j-1) + 1 taps (with zeros), only L nonzero taps; computing only the nonzero taps costs L per output
Equivalent Cascade Length (SWT): the equivalent single filter from the input to the level-j wavelet band has (2**j - 1)*(L - 1) + 1 taps (machine-checked for L = 6: levels 1, 2, 3, 4, 5 give 6, 16, 36, 76, 156 taps)
Shift Invariance Of SWT: for any integer shift s, SWT(x shifted by s) = SWT(x) shifted by s at every level (circular boundary), because no downsampling occurs; the DWT is invariant only to shifts by multiples of 2**J
MODWT Definition (Percival-Walden): the maximal overlap DWT uses h~[k] = h[k]/sqrt(2), g~[k] = g[k]/sqrt(2) and no downsampling; V_j, W_j have length n at every level, circular filtering with dilated filters of length L_j = (2**j - 1)*(L - 1) + 1
MODWT Energy Preservation: ||x||**2 = sum_(j=1..J) ||W_j||**2 + ||V_J||**2 exactly for any n (no divisibility requirement); machine-checked on db3, n = 48, J = 3 to 1e-10
MODWT Shift Equivariance: circular shift of the input shifts every MODWT band by the same amount (machine-checked on db3, n = 48, shift 5)
MODWT Any Sample Size: defined for every length n (unlike the DWT requiring divisibility by 2**J), at the price of redundancy J + 1
MODWT Zero-Phase Alignment: shifting W_j and V_j by the filter delay (circularly) aligns features of the series with the original time axis for LA and coiflet filters; shifts depend on the filter and level
MODWT Versus SWT Normalisation: SWT filters keep the DWT normalisation (sum h = sqrt(2)) while MODWT divides by sqrt(2) per level so that the transform is an energy-preserving decomposition
Unbiased Wavelet Variance Estimator: nu_j^2 = (1/M_j)*sum_(t = L_j - 1..n-1) W_j[t]**2 with M_j = n - L_j + 1 (Percival), requires n >= L_j
Redundancy Of SWT As Union Of DWTs: the level-j SWT is the union of the 2**j critically sampled DWTs obtained from the 2**j circular shifts of x (SWT coefficients = union of all shifted decimated DWT coefficients)
SWT Filters For Haar Per Level (MODWT Normalisation): scaling filter level j is the moving average (1/2**j)*(1, ..., 1) of length 2**j and wavelet filter level j is (1/2**j)*(+1 repeated 2**(j-1), -1 repeated 2**(j-1)) (verified)
Haar MODWT Level-1 Filters: h~ = (1/2, 1/2), g~ = (1/2, -1/2)
Haar MODWT Level-2 Filters: h~_2 = (1/4, 1/4, 1/4, 1/4), g~_2 = (1/4, 1/4, -1/4, -1/4)
Haar MODWT Level-3 Filters: h~_3 = (1/8)*(1,1,1,1,1,1,1,1), g~_3 = (1/8)*(1,1,1,1,-1,-1,-1,-1)
Cycle Spinning (Coifman-Donoho): denoise all n circular shifts with a DWT based denoiser T and average the unshifted results: x^ = (1/n)*sum_s S_(-s)*T(S_s*x); equivalent to SWT denoising (thresholding and averaging) when T is DWT thresholding with the same threshold
Cycle Spinning Reduces Pseudo-Gibbs Artefacts: the undecimated denoiser has no preferred alignment of the wavelet grid with the singularities, which removes the shift-dependent oscillations near discontinuities of the single-DWT estimate
Dyadic Translation Invariance: the transform that uses only translations by 2**j at level j (the DWT) is exactly invariant to translations by 2**J, giving the cycle length 2**J of shifts in cycle spinning
Wavelet Transform Frame Property Of SWT: the SWT (with MODWT normalisation) of an orthogonal wavelet is a Parseval frame of n*(J + 1) vectors in R**n with redundancy J + 1
Undecimated Wavelet Packet Transform: apply the a trous filtering recursively to both approximation and detail with level-dependent dilations; redundancy equals the number of leaves times 1, i.e. 2**J for the full tree
Dual Of SWT: reconstruct from the redundant coefficients by the pseudo-inverse or by averaging; any left inverse works since the transform is injective, the canonical one is S**(-1)*W**T

SWT Length Requirement In Implementations: a J-level SWT as implemented in PyWavelets requires the signal length to be a multiple of 2**J (documented; pad otherwise), maximum level = number of times the length is evenly divisible by 2
MODWT Variance Decomposition: ||x||**2/n = sum_(j=1..J) ||W_j||**2/n + ||V_J||**2/n, so the sample variance (1/n)*sum (x - mean)**2 equals sum_j ||W_j||**2/n + ||V_J||**2/n - mean**2
SWT Left Inverse By Averaging: any left inverse of the injective SWT reconstructs x exactly; the canonical choice averages the 2**j shifted decimated inverse DWTs at level j
Cycle Spinning Cost Count: only 2**J distinct shifts matter for a J-level DWT (shifts differing by 2**J give the same decimated transform), so cycle spinning costs 2**J single DWTs, while the SWT organises the same computation in O(L*n*J)
SWT Image Cost Statement: each level of a 2D SWT of an N x N image performs rows and columns filtering on full-size arrays without decimation, i.e. 3 detail bands plus one approximation per level, all of size N x N

Signal Extension Examples And Coefficient Counts:

| name | statement |
|---|---|
| **Extension of the sequence (1, 2, 4, 7)** | |
| extension mode zero applied to x = (1, 2, 4, 7) with 3 extra samples per side | 0 0 0 \| 1 2 4 7 \| 0 0 0 |
| extension mode constant applied to x = (1, 2, 4, 7) with 3 extra samples per side | 1 1 1 \| 1 2 4 7 \| 7 7 7 |
| extension mode symmetric applied to x = (1, 2, 4, 7) with 3 extra samples per side | 4 2 1 \| 1 2 4 7 \| 7 4 2 |
| extension mode reflect applied to x = (1, 2, 4, 7) with 3 extra samples per side | 7 4 2 \| 1 2 4 7 \| 4 2 1 |
| extension mode periodic applied to x = (1, 2, 4, 7) with 3 extra samples per side | 2 4 7 \| 1 2 4 7 \| 1 2 4 |
| extension mode smooth applied to x = (1, 2, 4, 7) with 3 extra samples per side | -2 -1 0 \| 1 2 4 7 \| 10 13 16 |
| extension mode antisymmetric applied to x = (1, 2, 4, 7) with 3 extra samples per side | -4 -2 -1 \| 1 2 4 7 \| -7 -4 -2 |
| extension mode antireflect applied to x = (1, 2, 4, 7) with 3 extra samples per side | -5 -2 0 \| 1 2 4 7 \| 10 12 13 |
| **Per-level channel lengths** | |
| Haar (L = 2), n = 1000, extension mode, levels 1..5 | per-channel lengths floor((n_prev + L - 1)/2): 500, 250, 125, 63, 32 |
| Haar (L = 2), n = 1024, periodization, levels 1..5 | per-channel lengths: 512, 256, 128, 64, 32 |
| db2 (L = 4), n = 1000, extension mode, levels 1..5 | per-channel lengths floor((n_prev + L - 1)/2): 501, 252, 127, 65, 34 |
| db2 (L = 4), n = 1024, periodization, levels 1..5 | per-channel lengths: 512, 256, 128, 64, 32 |
| db4 (L = 8), n = 1000, extension mode, levels 1..5 | per-channel lengths floor((n_prev + L - 1)/2): 503, 255, 131, 69, 38 |
| db4 (L = 8), n = 1024, periodization, levels 1..5 | per-channel lengths: 512, 256, 128, 64, 32 |
| db10 (L = 20), n = 1000, extension mode, levels 1..5 | per-channel lengths floor((n_prev + L - 1)/2): 509, 264, 141, 80, 49 |
| db10 (L = 20), n = 1024, periodization, levels 1..5 | per-channel lengths: 512, 256, 128, 64, 32 |


==================== WAVELET PACKETS, BEST BASIS AND LOCAL DISCRIMINANT BASES ====================

Wavelet Packet Tree Structure And Counts:

Wavelet Packet Tree Recursion: node (j, n) holds the coefficient vector c_(j,n) of length N/2**j; children c_(j+1, 2n) = downsample(h * c_(j,n)) and c_(j+1, 2n+1) = downsample(g * c_(j,n)), root c_(0,0) = x; unlike the DWT both lowpass and highpass outputs are split
Number Of Nodes In Full Packet Tree: depth J gives 2**(J+1) - 1 nodes, 2**j nodes at level j, every level holding exactly N coefficients in total
Packet Storage And Cost: the full tree of depth J stores N*(J + 1) coefficients and costs 2*L*N*J multiplications, O(N log N) for J = log2(N)
Orthonormality Of Packet Bases: for a CQF pair every admissible subtree (each internal node split into its two children, leaves covering the root exactly once) yields an orthonormal basis of the N-dimensional signal space
Number Of Admissible Bases Recursion: A_0 = 1, A_(J+1) = A_J**2 + 1 (either keep the root or split into two independent subtrees): 1, 2, 5, 26, 677, 458330 for J = 0..5 (verified by recursion and by explicit counting)
Growth Of Number Of Packet Bases: A_J ~ c**(2**J) with c = 1.5028368010497564 (limit of A_J**(1/2**J)), so a depth-J tree contains about 1.503**(2**J) bases
Number Of Packet Bases Of A Length-N Signal: with J = log2(N) the full dyadic tree has A_J bases, doubly exponential in J (A_5 = 458330 for N = 32)
Packet Node Frequency Band: node (j, n) in natural (filter path) order covers a band of width pi/2**j; because each highpass step reverses the spectrum the band position is given by the inverse Gray code of n
Packet Time Localisation: a coefficient at node (j, n) represents about 2**j input samples (support of the iterated filter (2**j - 1)*(L - 1) + 1), so time resolution is 2**j and frequency resolution pi/2**j (uncertainty trade-off)
Packet Nodes As Filter Banks: the equivalent filter from the input to node (j, n) is the product over the path of H0 or H1 at the dilated arguments H_(b_k)(z**(2**(k-1))), i.e. a 2**j-band uniform filter bank with downsampling 2**j
Uniform Filter Bank At Depth j: the 2**j leaves at depth j form a 2**j-channel critically sampled filter bank, an orthogonal M-channel bank with M = 2**j when the two-channel bank is paraunitary
Best-Level Basis: restricting to a complete level j (all 2**j nodes) gives a uniform-resolution orthonormal basis; best level is chosen by minimising the cost over j = 0..J, cost O(N*J)
Dyadic Subtree Basis (Coifman-Wickerhauser): the best basis is the admissible subtree minimising a given cost over all A_J trees, found by dynamic programming in O(N*J) cost evaluations
Best-Basis Pruning Rule: for each node from the leaves upward set best(n) = node itself if cost(c_n) <= cost(best(left)) + cost(best(right)), else the union of the children's best bases; the root's best set is the optimal basis (exact for additive costs)
Additive Cost Function Definition: M(x) = sum_i f(x_i) with f(0) = 0, so that cost of a union of orthogonal blocks is the sum; required for the dynamic programming recursion to be exact
Shannon Entropy Cost (Coifman-Wickerhauser): M(x) = -sum_i |x_i|**2*log(|x_i|**2) (with 0*log 0 = 0); related to the normalised entropy H = -sum p_i log p_i, p_i = |x_i|**2/||x||**2, by H = M/||x||**2 + log||x||**2, so minimising M over orthonormal bases of the same signal minimises H
Lp Cost Functions: M_p(x) = sum_i |x_i|**p, 0 < p < 2 (p = 1 is the l1 sparsity cost), smaller values mean sparser coefficient vectors; for orthonormal bases p < 2 is minimised by sparse representations
Threshold Count Cost: M_eps(x) = #{i : |x_i| > eps}, the number of coefficients above eps (additive, counts significant coefficients, used for compression with a target distortion)
Log-Energy Cost: M(x) = sum_i log(|x_i|**2) over coefficients above a floor (logarithm of energy, diversity measure); minimising it favours sparse supports and corresponds to Gaussian coding rate
Theoretical Dimension: the exponential of the entropy, exp(H(p)), is the effective number of significant coefficients (entropy dimension); it equals N for a flat spectrum and 1 for a single spike
Entropy Extremes: for x in R**N the normalised entropy H(p) lies between 0 (a single nonzero coefficient) and log(N) (all |x_i| equal)
Best-Basis Time Complexity: evaluating the full tree O(N*L*J), cost evaluation O(N*J), comparisons O(2**J) = O(N); total O(N*J*L) = O(N*log N) for fixed L
Joint Best Basis (Wickerhauser): for an ensemble {x_i} choose one basis minimising the sum over the ensemble of the additive cost (or the cost of the energy map), O(M*N*log N) for M signals; used for common compression of similar signals
Local Discriminant Basis (Saito-Coifman 1995): given labelled classes, compute class time-frequency energy maps Gamma_c(j, n, k) = sum_(x in class c) |c_(j,n,k)(x)|**2 / sum ||x||**2 and select the basis maximising a discriminant measure D (additive over nodes) such as relative entropy sum_i p_i log(p_i/q_i) between the class maps
LDB Discriminant Measures: relative entropy (Kullback-Leibler), symmetrised J-divergence, l2 distance of the class maps and the empirical correlation measure; LDB dimension reduction keeps the k most discriminant coordinates of the best basis
LDB Algorithm Steps: (1) build the packet tables for all training signals, (2) compute class energy maps, (3) prune the tree with the additive discriminant measure D (maximisation), (4) rank basis coordinates by discriminant power, (5) feed top k to a classifier (linear discriminant analysis or tree classifier)
Wavelet Packet Dictionary Size: the set of all packets over the full tree has N*(J + 1) distinct vectors (each level contributes N), far fewer than the number of bases
Packet Ordering Natural Vs Frequency: natural order lists nodes by (filter path) n = 0, 1, ..., 2**j - 1 left to right; frequency order permutes by the Gray code, needed for plotting spectrograms of packets
Packet Wavelet Orthogonality Of Shifts: the translates {w_n(t - k)} of a fixed packet function are orthonormal for every n when phi is orthonormal (Coifman-Meyer-Wickerhauser); different n at the same level are orthogonal for all shifts
Packet Frequency Selectivity Limit: finite-length filters give packet bands that overlap by transition regions so energy leaks between adjacent nodes, worsening with depth for short filters (Haar leaks most)
Spectrogram From Packets: the energy |c_(J,n,k)|**2 for n in frequency order at fixed depth J forms a uniform time-frequency map with 2**J bands and N/2**J time steps (critically sampled)
Haar Packet Basis Equals Walsh In Natural Order: the full-depth (J = log2 N) Haar packet basis is the Walsh-Hadamard basis in Paley (natural filter-path) order; hence Walsh-Hadamard transform is the deepest Haar packet decomposition
Dyadic CART Relation: best basis search as a tree pruning problem is the CART optimal pruning (bottom-up dynamic programming) restricted to dyadic partitions of the frequency axis; the time-axis counterpart is the dyadic (Haar-Walsh) segmentation

Gray Code Frequency Ordering: with path bits b_1..b_j (0 = lowpass, 1 = highpass) the frequency-order index has bits f_k = b_1 XOR ... XOR b_k, i.e. f is the inverse Gray code of n (f = n XOR (n >> 1) XOR (n >> 2) XOR ...); for Haar packets this is the sequency (number of sign changes) of node n: 0, 1, 3, 2, 7, 6, 4, 5 for n = 0..7 (verified by explicit construction)
Wavelet Basis As Special Packet Basis: the DWT basis is the admissible subtree that splits only the lowpass (leftmost) leaf at every level, the constant-Q partition
Dictionary Size Factor For Oracle Bounds: oracle inequalities for thresholding in a dictionary of M = N*(J + 1) distinct orthonormal packet vectors use the threshold sigma*sqrt(2*log(M)) in place of sigma*sqrt(2*log N), a logarithmic enlargement only

Wavelet Packet Basis Counts:

| name | statement |
|---|---|
| **Admissible 1D packet bases by depth** | |
| J = 0 | A_J = 1 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 1 nodes and 1 leaves at the deepest level |
| J = 1 | A_J = 2 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 3 nodes and 2 leaves at the deepest level |
| J = 2 | A_J = 5 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 7 nodes and 4 leaves at the deepest level |
| J = 3 | A_J = 26 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 15 nodes and 8 leaves at the deepest level |
| J = 4 | A_J = 677 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 31 nodes and 16 leaves at the deepest level |
| J = 5 | A_J = 458330 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 63 nodes and 32 leaves at the deepest level |
| J = 6 | A_J = 210066388901 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 127 nodes and 64 leaves at the deepest level |
| J = 7 | A_J = 44127887745906175987802 admissible 1D packet bases (A_(J+1) = A_J**2 + 1); full tree has 255 nodes and 128 leaves at the deepest level |


==================== LIFTING SCHEME, INTEGER WAVELETS AND IN-PLACE COMPUTATION ====================

Lifting Steps And Factorisation:

Lazy Wavelet Transform: split x into even e[n] = x[2n] and odd o[n] = x[2n+1] samples; the polyphase matrix is the identity, no arithmetic
Predict Step: d[n] = o[n] - P(e)[n] with P a FIR operator on the even samples; the highpass d has the vanishing moments of the predictor (exact on polynomials the predictor reproduces)
Update Step: s[n] = e[n] + U(d)[n] with U a FIR operator on the details; chosen to preserve moments of the lowpass s (for example the mean)
Lifting Step Inverse: undo in reverse order with opposite signs: e[n] = s[n] - U(d)[n], o[n] = d[n] + P(e)[n]; exact in exact arithmetic for any P and U, and bit-exact with integer rounding applied identically in forward and inverse
Elementary Lifting Matrices: predict step [[1, 0], [-P(z), 1]] and update step [[1, U(z)], [0, 1]] act on the polyphase vector (e, o) (conventions of ordering vary); each has determinant 1 and inverse obtained by negating P or U
Daubechies-Sweldens Factorisation Theorem (1998): every FIR perfect-reconstruction filter pair (h, g) with det P(z) = 1 factors as P(z) = prod_(i=1..m) [[1, s_i(z)], [0, 1]] * [[1, 0], [t_i(z), 1]] * diag(K, 1/K) with Laurent polynomials s_i, t_i and a constant K != 0 (Euclidean algorithm for Laurent polynomials)
Non-Uniqueness Of Lifting Factorisation: at each Euclidean division the quotient can be chosen in several ways (shifts of the remainder), so different factorisations with different numbers of steps and lengths exist for the same filter bank
Factorisation Of Biorthogonal Filters With det P = c*z**k: normalise by a diagonal scaling and a delay; any FIR PR filter bank reduces to the det = 1 case by scaling and shifting
Haar By Lifting: d = o - e, s = e + d/2 (unnormalised, s is the pairwise mean, d the pairwise difference); with scaling s' = sqrt(2)*s, d' = d/sqrt(2) the orthonormal Haar transform; two lifting steps and one scaling
Integer S-Transform (Haar): d = o - e, s = e + floor(d/2) (equals floor((e + o)/2)); exactly invertible on integers; machine-checked on 2000 random pairs in [-1000, 1000] and on 22 named signals in the transform table
Daubechies D4 Lifting (Daubechies-Sweldens): s1[n] = e[n] + sqrt(3)*o[n]; d1[n] = o[n] - (sqrt(3)/4)*s1[n] - ((sqrt(3) - 2)/4)*s1[n-1]; s2[n] = s1[n] - d1[n+1]; s[n] = ((sqrt(3) - 1)/sqrt(2))*s2[n], d[n] = ((sqrt(3) + 1)/sqrt(2))*d1[n] (three lifting steps and two scalings; machine-checked to reproduce db2 low and high bands, periodic, error 4e-13)
CDF 5/3 Lifting: d[n] = o[n] - (e[n] + e[n+1])/2, s[n] = e[n] + (d[n-1] + d[n])/4; two lifting steps, no scaling needed in the JPEG 2000 normalisation (DC gain 1 for s, Nyquist gain 2 for d)
CDF 9/7 Lifting Step Count: four lifting steps (alpha, beta, gamma, delta) and one scaling by K per band; per pair of samples 8 additions and 6 multiplications against 16 multiplications for the plain convolution (9 + 7 taps) and 9 with symmetry folding
Lifting Operation Count Versus Convolution: for long symmetric filters the asymptotic speedup of lifting over the standard convolution implementation is up to a factor of 2 (Daubechies-Sweldens 1998); for the 9/7 pair 6 versus 9 (folded) or 16 (plain) multiplications per pair
In-Place Lifting: each step overwrites the even or odd array using only the other array; the whole transform needs no auxiliary storage beyond the signal itself (plus the boundary samples), and the interleaved result must be de-interleaved if separated subbands are required
Parallelism In Lifting: all updates inside one lifting step are independent (each depends on the other parity only), so a step is data-parallel over n; the four steps of 9/7 form a sequential dependency chain of depth 4
Lifting On Finite Signals: every lifting step is a triangular map, so any boundary rule for the neighbours (symmetric, periodic, constant) gives an exactly invertible transform of the n samples (non-expansive, no redundancy), the key advantage over convolution with extension
Whole-Sample Symmetric Lifting Boundaries: for odd-length symmetric biorthogonal filters, using e[-1] = e[1]-type mirror about the sample positions at each lifting step reproduces the transform of the whole-sample symmetric extension (JPEG 2000 Part 1)
Scaling Constant K: the diagonal scaling diag(K, 1/K) fixes the normalisation of the low and high bands and is the only step with irrational constants in the 9/7 factorisation of JPEG 2000 (K = 1.230174104914001)
Lifting With Rounding (Integer-To-Integer): rounding the output of each lifting filter to an integer, d = o - round(P(e)), s = e + round(U(d)), maps integers to integers bijectively (Calderbank-Daubechies-Sweldens-Yeo 1998); the nonlinearity is exactly undone in the inverse
Rounding Function Choices: floor, round-half-up (floor(x + 1/2)), round-half-even or truncation toward zero; any deterministic function works but the same one must be applied in analysis and synthesis
Integer 5/3 Formulas (JPEG 2000 Reversible): d[n] = x[2n+1] - floor((x[2n] + x[2n+2])/2), s[n] = x[2n] + floor((d[n-1] + d[n] + 2)/4); machine-checked on 1560 random integer signals of length 2..39 with whole-sample symmetric extension (zero failures)
Integer 5/3 Inverse: x[2n] = s[n] - floor((d[n-1] + d[n] + 2)/4), x[2n+1] = d[n] + floor((x[2n] + x[2n+2])/2)
CDS Interpolating Pair (4, 2) Taps: predictor weights (-1/16, 9/16, 9/16, -1/16), update weights (1/4, 1/4); analysis lowpass (1/64, 0, -1/8, 1/4, 23/32, 1/4, -1/8, 0, 1/64) and analysis highpass (1/16, 0, -9/16, 1, -9/16, 0, 1/16) (exact rationals, verified), 4 vanishing moments of the highpass
CDS Interpolating Pair (4, 4) Taps: predictor weights (-1/16, 9/16, 9/16, -1/16), update weights (-1/32, 9/32, 9/32, -1/32); analysis lowpass (-1/512, 0, 9/256, -1/32, -63/512, 9/32, 87/128, 9/32, -63/512, -1/32, 9/256, 0, -1/512) (exact), highpass equal to the (4, 2) highpass, lowpass zero of order 4 at pi
CDS Interpolating Pair (2, 4) Taps: predictor weights (1/2, 1/2), update weights (-1/32, 9/32, 9/32, -1/32); analysis lowpass (1/64, -1/32, -1/8, 9/32, 23/32, 9/32, -1/8, -1/32, 1/64) (exact rationals, verified), highpass (-1/2, 1, -1/2)
Lagrange Predict Weights (Deslauriers-Dubuc) N = 2, 4, 6, 8: (1/2, 1/2); (-1/16, 9/16, 9/16, -1/16); (3/256, -25/256, 75/128, 75/128, -25/256, 3/256); (-5/2048, 49/2048, -245/2048, 1225/2048, 1225/2048, -245/2048, 49/2048, -5/2048), exact rational weights verified to interpolate polynomials of degree < N at the midpoint
Predictor Order And Detail Annihilation: with the N-point Lagrange predictor the detail d = o - P(e) is exactly zero on every sampled polynomial of degree < N (checked exactly for N = 2, 4, 6, 8)
Update Step Design: the update weights are chosen so that s = e + U(d) preserves the first Nt moments of the signal; for Nt = 2 the weights (1/4, 1/4) preserve the mean (sum s = (sum x)/2)
Interpolating Wavelet Transform: lifting with update U = 0 is the hierarchical (interpolating) wavelet transform whose scaling function is the Deslauriers-Dubuc interpolating function (no moment preservation); the low band is pure subsampling
Second-Generation Wavelets (Sweldens): the lifting construction generalises to irregular samples, intervals, curves and surfaces where translation and dilation are not available; predict and update operators are derived from local interpolation (see the fallback part for the construction)
Lifting Roundoff Behaviour: because each step is x += f(y), the floating-point inverse reproduces the input to rounding error (about 6.7e-16 for the 9/7 on signals of unit amplitude, machine-checked), and integer rounding makes it exact
Lifting Of Orthogonal Filters: any paraunitary two-channel FIR bank is a product of rotations and delays, each rotation factors into three shears (lifting steps) [[1, a], [0, 1]]*[[1, 0], [b, 1]]*[[1, c], [0, 1]], giving a lifting implementation of every orthogonal wavelet (D4 above has 3 shears plus scaling)
Rotation As Three Shears: [[cos t, -sin t], [sin t, cos t]] = [[1, -tan(t/2)], [0, 1]]*[[1, 0], [sin t, 1]]*[[1, -tan(t/2)], [0, 1]], exact identity (used for integer-reversible rotations)

D4 Lifting Operation Count: per pair of samples 5 multiplications and 4 additions (sqrt(3)*o: 1 mult; predict: 2 mults, 2 adds; last update: 1 add; 2 scalings) against 8 multiplications and 6 additions for the direct 4-tap convolution of both bands
CDF 5/3 Lifting Operation Count: per pair of samples 4 additions and 2 shifts (multiplications by 1/2 and 1/4) against 8 multiplications for the plain 5-tap plus 3-tap convolution (5 with symmetry folding)
JPEG 2000 Lifting Specification: ISO/IEC 15444-1 defines the reversible 5/3 and the irreversible 9/7 transforms through lifting steps (alpha, beta, gamma, delta, K for 9/7), with symmetric extension at the tile borders
Lifting Factorisation By Euclid Algorithm: apply Euclid to the polyphase pair (h_e, h_o) with Laurent polynomial division (remainder of strictly smaller Laurent degree); the quotients are the lifting filters, termination is guaranteed because the degree strictly decreases, the final gcd is a monomial iff det P is a monomial

Exact Integer Transform Pairs (Haar S-Transform And JPEG 2000 Reversible 5/3):

| name | statement |
|---|---|
| **Integer transform pairs (machine-checked inverse)** | |
| S-transform (integer Haar) of constant 5, x = (5, 5, 5, 5, 5, 5, 5, 5) | s = (5, 5, 5, 5), d = (0, 0, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of ramp 0..7, x = (0, 1, 2, 3, 4, 5, 6, 7) | s = (0, 2, 4, 6), d = (1, 1, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of ramp 1..8, x = (1, 2, 3, 4, 5, 6, 7, 8) | s = (1, 3, 5, 7), d = (1, 1, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of squares 0,1,4,...,49, x = (0, 1, 4, 9, 16, 25, 36, 49) | s = (0, 6, 20, 42), d = (1, 5, 9, 13) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of alternating +1,-1, x = (1, -1, 1, -1, 1, -1, 1, -1) | s = (0, 0, 0, 0), d = (-2, -2, -2, -2) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of impulse at 0, x = (1, 0, 0, 0, 0, 0, 0, 0) | s = (0, 0, 0, 0), d = (-1, 0, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of impulse at 3, x = (0, 0, 0, 1, 0, 0, 0, 0) | s = (0, 0, 0, 0), d = (0, 1, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of impulse at 4, x = (0, 0, 0, 0, 1, 0, 0, 0) | s = (0, 0, 0, 0), d = (0, 0, -1, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of unit step from 4, x = (0, 0, 0, 0, 1, 1, 1, 1) | s = (0, 0, 1, 1), d = (0, 0, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of step -1 then +1, x = (-1, -1, -1, -1, 1, 1, 1, 1) | s = (-1, -1, 1, 1), d = (0, 0, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of powers of two 1..128, x = (1, 2, 4, 8, 16, 32, 64, 128) | s = (1, 6, 24, 96), d = (1, 4, 16, 64) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of Fibonacci 1,1,2,...,21, x = (1, 1, 2, 3, 5, 8, 13, 21) | s = (1, 2, 6, 17), d = (0, 1, 3, 8) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of sawtooth 0,1,2,3,0,1,2,3, x = (0, 1, 2, 3, 0, 1, 2, 3) | s = (0, 2, 0, 2), d = (1, 1, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of pairs (3,3,7,7,...), x = (3, 3, 7, 7, 1, 1, 9, 9) | s = (3, 7, 1, 9), d = (0, 0, 0, 0) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of decreasing 8..1, x = (8, 7, 6, 5, 4, 3, 2, 1) | s = (7, 5, 3, 1), d = (-1, -1, -1, -1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of triangle 0,1,2,3,3,2,1,0, x = (0, 1, 2, 3, 3, 2, 1, 0) | s = (0, 2, 2, 0), d = (1, 1, -1, -1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of odd samples only (0,1,0,1,...), x = (0, 1, 0, 1, 0, 1, 0, 1) | s = (0, 0, 0, 0), d = (1, 1, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of even samples only (1,0,1,0,...), x = (1, 0, 1, 0, 1, 0, 1, 0) | s = (0, 0, 0, 0), d = (-1, -1, -1, -1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of mod 3 pattern 0,1,2,0,1,2,0,1, x = (0, 1, 2, 0, 1, 2, 0, 1) | s = (0, 1, 1, 0), d = (1, -2, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of signed ramp -4..3, x = (-4, -3, -2, -1, 0, 1, 2, 3) | s = (-4, -2, 0, 2), d = (1, 1, 1, 1) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of range extremes -128,127,..., x = (-128, 127, -128, 127, -128, 127, -128, 127) | s = (-1, -1, -1, -1), d = (255, 255, 255, 255) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| S-transform (integer Haar) of alternating 0,255, x = (0, 255, 0, 255, 0, 255, 0, 255) | s = (127, 127, 127, 127), d = (255, 255, 255, 255) (s_k = x_(2k) + floor(d_k/2), d_k = x_(2k+1) - x_(2k)); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of constant 7 (n = 9), x = (7, 7, 7, 7, 7, 7, 7, 7, 7) | lowpass s = (7, 7, 7, 7, 7), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of ramp 0..8, x = (0, 1, 2, 3, 4, 5, 6, 7, 8) | lowpass s = (0, 2, 4, 6, 8), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of squares 0..64, x = (0, 1, 4, 9, 16, 25, 36, 49, 64) | lowpass s = (0, 4, 16, 36, 64), highpass d = (-1, -1, -1, -1); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of impulse at 0 (n = 9), x = (1, 0, 0, 0, 0, 0, 0, 0, 0) | lowpass s = (1, 0, 0, 0, 0), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of impulse at 4 (n = 9), x = (0, 0, 0, 0, 1, 0, 0, 0, 0) | lowpass s = (0, 0, 1, 0, 0), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of impulse at 5 (n = 9), x = (0, 0, 0, 0, 0, 1, 0, 0, 0) | lowpass s = (0, 0, 0, 0, 0), highpass d = (0, 0, 1, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of alternating +1,-1 (n = 9), x = (1, -1, 1, -1, 1, -1, 1, -1, 1) | lowpass s = (0, 0, 0, 0, 0), highpass d = (-2, -2, -2, -2); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of step from 4 (n = 9), x = (0, 0, 0, 0, 1, 1, 1, 1, 1) | lowpass s = (0, 0, 1, 1, 1), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of Fibonacci 1..34, x = (1, 1, 2, 3, 5, 8, 13, 21, 34) | lowpass s = (1, 2, 5, 12, 33), highpass d = (0, 0, -1, -2); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of ramp 0..7 (n = 8), x = (0, 1, 2, 3, 4, 5, 6, 7) | lowpass s = (0, 2, 4, 6), highpass d = (0, 0, 0, 1); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of squares (n = 8), x = (0, 1, 4, 9, 16, 25, 36, 49) | lowpass s = (0, 4, 16, 39), highpass d = (-1, -1, -1, 13); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of impulse at 3 (n = 8), x = (0, 0, 0, 1, 0, 0, 0, 0) | lowpass s = (0, 0, 0, 0), highpass d = (0, 1, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of step from 4 (n = 8), x = (0, 0, 0, 0, 1, 1, 1, 1) | lowpass s = (0, 0, 1, 1), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of alternating 0,255 (n = 8), x = (0, 255, 0, 255, 0, 255, 0, 255) | lowpass s = (128, 128, 128, 128), highpass d = (255, 255, 255, 255); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of cubes 0..343 (n = 8), x = (0, 1, 8, 27, 64, 125, 216, 343) | lowpass s = (-1, 5, 58, 244), highpass d = (-3, -9, -15, 127); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of triangle (n = 9), x = (0, 1, 2, 3, 4, 3, 2, 1, 0) | lowpass s = (0, 2, 4, 2, 0), highpass d = (0, 0, 0, 0); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of powers of two (n = 8), x = (1, 2, 4, 8, 16, 32, 64, 128) | lowpass s = (1, 4, 14, 78), highpass d = (0, -2, -8, 64); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of constant 0 except last (n = 9), x = (0, 0, 0, 0, 0, 0, 0, 0, 10) | lowpass s = (0, 0, 0, -1, 8), highpass d = (0, 0, 0, -5); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of saw 0,3,0,3 (n = 8), x = (0, 3, 0, 3, 0, 3, 0, 3) | lowpass s = (2, 2, 2, 2), highpass d = (3, 3, 3, 3); inverse exact |
| JPEG 2000 reversible 5/3 (whole-sample symmetric extension) of decreasing 9..1, x = (9, 8, 7, 6, 5, 4, 3, 2, 1) | lowpass s = (9, 7, 5, 3, 1), highpass d = (0, 0, 0, 0); inverse exact |

==================== HAAR TRANSFORM, INITIALISATION AND PRACTICAL DWT FACTS ====================

Haar Discrete Transform Facts:

Unnormalised Haar Pyramid: a_j[k] = (a_(j-1)[2k] + a_(j-1)[2k+1])/2 and d_j[k] = (a_(j-1)[2k] - a_(j-1)[2k+1])/2 (or the difference with the opposite sign); the final a_J is the mean of the signal
Unnormalised Haar Operation Count: for n = 2**J samples the full pyramid performs n - 1 sums and n - 1 differences, 2*(n - 1) additions in total (instrumented count 126 for n = 64), plus the halvings
Haar Basis Vectors (Orthonormal, n = 2**J): the constant 1/sqrt(n) and, for level j = 1..J and block index k, the vector with value 2**(-j/2) on the first half of a dyadic block of length 2**j and -2**(-j/2) on the second half, zero elsewhere
Number Of Haar Basis Vectors Per Level: 2**(J - j) vectors at level j supported on blocks of length 2**j, total 1 + sum_(j=1..J) 2**(J-j) = n
Haar Coefficients As Local Averages: the level-j approximation coefficient of an orthonormal Haar transform equals 2**(j/2) times the mean of the signal over the dyadic block of length 2**j
Haar Detail As Mean Difference: the level-j detail equals 2**(j/2)/2 times the difference of the means of the two halves of the block of length 2**j
Haar Reconstruction: x[2k] = a[k] + d[k], x[2k+1] = a[k] - d[k] in the unnormalised convention above; orthonormal: x[2k] = (a[k] + d[k])/sqrt(2), x[2k+1] = (a[k] - d[k])/sqrt(2)
Haar Of Constant Signal: all details are zero and a_J = c (unnormalised) or c*sqrt(n) (orthonormal)
Haar Of A Single Impulse: an impulse at position m yields exactly one nonzero detail coefficient per level (J of them, with magnitudes 2**(-j/2) in the orthonormal convention) plus the approximation (1/sqrt(n)), i.e. J + 1 nonzero coefficients
Haar Of A Step: a unit step at an interior position with respect to dyadic blocks produces nonzero detail coefficients only in blocks containing the jump: at most one per level
Haar Sparsity Of Piecewise Constant Signals: a piecewise constant signal with S jumps has at most S*J + 1 nonzero orthonormal Haar coefficients
Haar And Ramp: a linear ramp gives detail coefficients that are constant per level (-1/sqrt(2) per pair for unit slope in the orthonormal convention at level 1) since Haar has one vanishing moment
Haar Wavelet Packet: the full-depth Haar packet basis equals the Walsh-Hadamard basis in natural (Paley) order and the sign-change counts of node n are given by the inverse Gray code of n (verified for n = 8)
Haar Lifting Cost: one subtraction and one addition (plus a halving) per pair of samples; the integer S-transform one subtraction, one addition and one shift
Haar 2D Integral Image Relation: sums over dyadic rectangles of a Haar LL band equal sums of the original image; the LL coefficient of level j at block (u, v) is 2**j times the mean of the 2**j x 2**j block in the orthonormal 2D convention

Initialisation Of The Pyramid And Prefiltering:

Coiflet Initialisation: for coif_L the samples approximate the scaling coefficients to order 2*L (the moments of phi vanish), so no prefilter is needed to this order
Prefilter For Orthogonal Wavelets: a_0 = Q * f_samples with a short FIR Q chosen so that the iterated pyramid matches the continuous coefficients to order p (Wickerhauser, Strang-Nguyen); needed for accurate derivative estimates
Interpolating Wavelet Initialisation: with Deslauriers-Dubuc interpolating scaling functions the samples are exactly the scaling coefficients (phi(k) = delta_k), no prefilter
Sampling Interpretation Of The DWT Output: the detail coefficient at level j and position k is (up to normalisation) the response of the signal to the filter g^(j) sampled at 2**j*k, a band-pass sample at that resolution
Number Of Levels Choice: J is chosen so that the coarsest approximation has about 2L samples or fewer (PyWavelets max level) or by the lowest frequency of interest (n/2**J samples span the lowest scale)
Zero Padding To Dyadic Length: a length-n signal is padded to the next power of two (or multiple of 2**J) to use the periodised transform; the pad value affects the boundary details only; symmetric padding keeps continuity
Mean Removal Before DWT: subtracting the sample mean removes the constant from the approximation but does not change any detail coefficient (every highpass annihilates constants) and so does not alter the details
DWT Of Linear Combination: the DWT is linear; detail coefficients of a sum are sums of details; thresholding is not linear so denoised sums are not sums of denoised parts
DWT Of Polynomials: for a lowpass with p zeros at pi the highpass annihilates every sampled polynomial of degree below p in the interior (machine-checked for db2, db3, sym5, coif2 with degrees below 2, 3, 5, 4) while the first higher degree gives nonzero interior details (for example 1.22 for n**2 under db2)
DWT And Convolution Theorem: the full-rate filtered signal h * x followed by downsampling by two is the one-level approximation, so the approximation band equals a lowpass-filtered, decimated copy and aliasing is controlled by the filter's stopband
DWT And Sampling Rate Of Subbands: if x was sampled at rate F_s the level-j detail band represents frequencies in [F_s/2**(j+1), F_s/2**j] and is sampled at F_s/2**j (Nyquist-critical)
Dyadic Time Support Of Level-j Coefficient: the coefficient depends on (2**j - 1)*(L - 1) + 1 input samples for the iterated filter, giving its time localisation
Wavelet Transform Of White Noise: for an orthogonal W the coefficients of iid N(0, sigma**2) noise are iid N(0, sigma**2) (rotation invariance); for biorthogonal W the coefficients are correlated with covariance W*W**T*sigma**2
Wavelet Transform Of Coloured Noise: stationary noise with power law spectrum f**(-gamma) has level-j detail variance proportional to 2**(j*gamma) and almost uncorrelated coefficients (decorrelation property of wavelets for gamma in a range set by the vanishing moments)
Wavelet Transform Of Linear Chirp: the energy of a linear chirp spreads along a line in the time-scale plane (scale proportional to 1/frequency), poorly localised by dyadic scales compared with packets or Gabor atoms
Energy Per Level Of White Noise: for orthogonal DWT each detail level j has n/2**j coefficients of variance sigma**2 so the level energy is proportional to n/2**j (halves per level)
Relative Wavelet Energy: p_j = E_j/E_total with E_j the detail energy of level j; sum_j p_j (including the approximation) = 1 (Parseval); wavelet entropy -sum p_j log p_j summarises the energy distribution over scales

Further Orthogonal-Filter Identities Used In Design:

Autocorrelation Of Orthogonal Lowpass Is Half-Band: a_l = sum_n h_n*h_(n+l) satisfies a_0 = 1 and a_(2m) = 0 for m >= 1, so A(z) = 1 + sum_(l odd) a_l*(z**l + z**(-l)) (checked for 19 filters in the autocorrelation table)
Daubechies D4 Autocorrelation: a_1 = 9/16, a_3 = -1/16 (the halfband filter with taps (-1/16, 0, 9/16, 1, 9/16, 0, -1/16) which is the Deslauriers-Dubuc four-point interpolation mask)
Daubechies Product Filter And Interpolation Mask: the half-band polynomial of db_p, in its normalised form with centre 1, is the 2p-point Deslauriers-Dubuc interpolation mask (Dubuc 1986); for p = 2 it is (-1/16, 0, 9/16, 1, 9/16, 0, -1/16)
Product Filter Positivity: the half-band product P(z) = H(z)*H(1/z) of an orthogonal lowpass is nonnegative on the unit circle, being |H(e**(i*w))|**2
Scaling Function Integer Values Sum To One: sum_k phi(k) = 1 (partition of unity from sum h = sqrt(2)); machine-checked for db2..db5, sym4, coif1, coif2 (residuals below 1e-15)
Daubechies D4 Scaling Function At Dyadics: phi(1) = (1 + sqrt(3))/2 = 1.3660254, phi(2) = (1 - sqrt(3))/2 = -0.3660254, phi(1/2) = 0.9330127, phi(3/2) = 0, phi(5/2) = 0.0669873 (computed and checked against the eigenvector relation)
Orthogonal Lowpass Gain At Nyquist: |H(pi)| = 0 for every orthogonal lowpass (m0(pi) = 0 from the half-band identity and m0(0) = 1), the first zero at pi
Time Reversal Symmetry Of Orthogonal Bank: time-reversed analysis filters are the synthesis filters; so any analysis of an orthonormal bank can be read as synthesis of its transpose
Alternating Flip Preserves Orthogonality: if h satisfies sum_n h_n*h_(n+2m) = delta_m then g_n = (-1)**n*h_(N-1-n) satisfies it too and sum_n h_n*g_(n+2m) = 0 (cross-orthogonality) for all m
Energy Of Filter: sum h_k**2 = 1 for sum h = sqrt(2) orthogonal filters; the filter's l2 norm is exactly 1, the l1 norm exceeds sqrt(2)

Wavelet Crime (Strang-Nguyen): feeding sampled values f(n) as the scaling coefficients <f, phi_(0,n)> is an approximation; it is accurate to higher order only when the scaling function is (nearly) interpolating, as for coiflets and Deslauriers-Dubuc interpolating wavelets
Filter l1 Norm And Fixed-Point Range: the l1 norm of db2 is 1.673033 (|0.4830| + |0.8365| + |0.2241| + |-0.1294|), the worst-case growth factor of the lowpass output per level for dynamic-range planning of fixed-point implementations
Haar Support Property: a Haar coefficient at level j depends on exactly 2**j input samples; Haar has the shortest filters (L = 2) and the lowest frequency selectivity among the orthogonal families
Detail Band Frequencies: with ideal filters the level-j detail covers [pi/2**j, pi/2**(j-1)] radians per sample and the approximation after J levels covers [0, pi/2**J]; real filters overlap in transition regions

==================== TWO-DIMENSIONAL, NON-SEPARABLE AND N-DIMENSIONAL DISCRETE WAVELET TRANSFORMS ====================

Separable 2D DWT:

Separable 2D Analysis Step: filter and downsample the rows then the columns: LL = (h (x) h), LH = (h (x) g) (lowpass along one axis and highpass along the other), HL = (g (x) h), HH = (g (x) g); axis and band-label conventions differ between libraries (PyWavelets names cA, cH, cV, cD)
JPEG 2000 Subband Naming: HL is horizontally highpass and vertically lowpass (vertical edges), LH horizontally lowpass and vertically highpass (horizontal edges), HH highpass in both directions
Number Of Subbands: a J-level 2D transform has 3*J + 1 subbands (one LL plus three detail bands per level); a J-level 3D separable transform has 7*J + 1; a d-dimensional one (2**d - 1)*J + 1
Coefficient Count: each level quarters the LL size (N x M -> N/2 x M/2) and the three detail bands each hold NM/4 coefficients, so the total stays NM (critically sampled)
Kronecker Form: W_2D = W (x) W acting on the row-stacked image; W_2D is orthogonal iff W is orthogonal, and W (x) W applied by two 1D passes costs O(NM) instead of O(N**2*M**2)
2D Mallat Cost Formula: a J-level 2D DWT of an N x N image with L-tap filters costs 2*L*N**2*(1 + 1/4 + ... + 4**(1-J)) = (8/3)*L*N**2*(1 - 4**(-J)) multiplications (machine-counted: (N, L, J) = (64, 4, 3) gives 43008 and (128, 8, 5) gives 349184)
2D Cost Per Pixel: about (8/3)*L multiplications per pixel for deep decompositions, e.g. 10.7 for L = 4 and 21.3 for L = 8
2D Haar Block Transform: on a 2 x 2 block [[a, b], [c, d]] the orthonormal separable Haar gives LL = (a + b + c + d)/2, horizontal difference (a - b + c - d)/2, vertical difference (a + b - c - d)/2, diagonal (a - b - c + d)/2 (order of band names convention dependent)
Standard Versus Nonstandard 2D Decomposition: the standard (rectangular, tensor-product) decomposition applies the complete multilevel 1D transform to all rows and then to all columns, giving rectangular subbands; the nonstandard (square, Mallat) decomposition alternates one row step and one column step per level and recurses only on LL
Anisotropic Basis Dictionaries: tensor products of 1D wavelet packet bases with independent depth per axis give anisotropic (rectangular) bases; best-basis search over the product tree has A_J**2 bases for equal depth separately (separable best basis)
2D Quadtree Packet Bases: splitting each node into four children gives A_(J+1) = A_J**4 + 1 bases: 1, 2, 17, 83522, 48663522406470666257 for J = 0..4 (checked by recursion)
Isotropic Wavelet Packet Count: the full 2D packet tree of depth J has (4**(J+1) - 1)/3 nodes and 4**j nodes at level j, each level storing exactly NM coefficients
2D Separable Wavelet Functions: psi^1(x, y) = phi(x)*psi(y), psi^2(x, y) = psi(x)*phi(y), psi^3(x, y) = psi(x)*psi(y) and scaling phi(x)*phi(y); three oriented wavelets (horizontal, vertical, diagonal) at each scale
2D Perfect Reconstruction: separable biorthogonal banks inherit PR from the 1D bank; synthesis applies the 1D synthesis step along columns then rows (any order, the operations commute)
2D Boundary Extension: extension is applied independently along rows and columns; symmetric extension keeps the non-expansive property of symmetric biorthogonal filters in 2D (JPEG 2000)
2D Parseval For Orthogonal Separable DWT: sum |X|**2 = sum over all subbands of squared coefficients; for biorthogonal 9/7 only approximately with subband weights from the synthesis norms

Non-Separable And Directional Transforms:

Quincunx Dilation Matrix: D = [[1, 1], [1, -1]] with |det D| = 2 and D**2 = 2*I (rotation by 45 degrees with scaling sqrt(2)); one wavelet function per cell (|det D| - 1 = 1), critically sampled on the quincunx lattice (index 2 sublattice)
Quincunx Sampling: the lattice {(m, n) : m + n even} has index 2 in Z**2; downsampling an N x N image by the quincunx lattice keeps N**2/2 samples (a checkerboard)
Non-Separable Wavelet Count: for dilation matrix A with |det A| = m the number of wavelet functions per cell is m - 1 (quincunx m = 2: 1; separable dyadic m = 4: 3)
Non-Separable Orthogonal Filter Bank (Kovacevic-Vetterli 1992): 2D paraunitary banks for the quincunx lattice exist with linear phase and a two-channel structure, in contrast to the 1D case where orthogonality and symmetry are incompatible (except Haar)
McClellan Transformation Design: a 1D zero-phase filter H(w) = sum_k a_k*cos(k*w) is mapped to a 2D filter H(w1, w2) = sum_k a_k*T_k(F(w1, w2)) with Chebyshev T_k and a fixed 2D kernel F (for quincunx F = (cos w1 + cos w2)/2), preserving PR when the 1D filter pair is PR
Directional Filter Bank (Bamberger-Smith 1992): a binary tree of l levels of quincunx-sampled fan filters with resampling splits the 2D spectrum into 2**l wedge-shaped directional subbands, critically sampled and PR
Wedgelet Dictionary (Donoho 1999): dyadic squares split by line segments with piecewise constant values on the two sides, near-optimal M-term approximation of cartoon images with C**2 edges (rate M**(-2) up to log factors)
Anisotropic Basis Versus Isotropic Wavelets: for cartoon images (C**2 away from C**2 edges) isotropic wavelets give M-term L2 error of order M**(-1), curvelet-type systems M**(-2) up to logarithms (statements in the curvelet part)
Mallat Layout Versus Packet Layout: in the Mallat (pyramid) layout the LL band of level j is replaced by the four level-(j+1) bands in the top-left quadrant; the packet layout may split any band (quadtree)

Three-Dimensional And N-Dimensional DWT:

3D Separable DWT: apply the 1D step along the three axes at each level, giving 8 subbands LLL, LLH, ..., HHH of one eighth the volume; recursion on LLL; 7*J + 1 subbands, total coefficient count equal to the voxel count
nD Redundancy Of Undecimated Transform: (2**d - 1)*J + 1 for the J-level nD SWT, i.e. 3J + 1 in 2D and 7J + 1 in 3D, relative to the critical sampling of the decimated DWT
Vector-Valued And Colour Images: apply the DWT per channel after a decorrelating colour transform (RCT or ICT in JPEG 2000); multi-component transforms of Part 2 allow arbitrary linear transforms across components

3D Level Cost: each of the three 1D passes of a level processes all current samples (the two outputs of a pass together hold as many samples as its input), so level one of an N**3 volume costs 3*L*N**3 multiplications and J levels cost 3*L*N**3*(8/7)*(1 - 8**(-J)); in 2D the same argument gives 2*L*N**2 per first level
Standard Form Cost: the complete J-level 1D transforms of all N rows then all N columns cost 2*N*(2*L*N*(1 - 2**(-J))) = 4*L*N**2*(1 - 2**(-J)) multiplications, 1.5 times the nonstandard (8/3)*L*N**2 for large J
Tetrolet Transform (Krommweiler 2009): Haar-type adaptive transform on 4 x 4 blocks choosing among the 117 admissible tetromino tilings the one minimising the l1 norm of the detail coefficients; the chosen tiling is side information per block
Steerable Pyramid (Simoncelli-Freeman): overcomplete oriented decomposition with K orientation bands per scale; the angular interpolation property says K + 1 basis filters steer a directional derivative of order K; a tight frame, not critically sampled

==================== MULTIWAVELETS, COMPLEX AND DUAL-TREE WAVELETS, M-BAND WAVELETS AND WAVELET FRAMES ====================

Multiwavelets:

Multifilter Bank: r scaling functions and r wavelets with matrix filters H_k, G_k in R**(r x r): Phi(x) = sqrt(2)*sum_k H_k*Phi(2x - k), Psi(x) = sqrt(2)*sum_k G_k*Phi(2x - k); the discrete transform acts on vector-valued sequences with r channels per sample
Multiwavelet Orthonormality Conditions: sum_k H_k*H_(k+2n)**T = delta_(n,0)*I_r, sum_k G_k*G_(k+2n)**T = delta_(n,0)*I_r, sum_k H_k*G_(k+2n)**T = 0 (matrix Smith-Barnwell)
Multiwavelet Polyphase: the 2r x 2r polyphase matrix must be paraunitary for orthogonality; lowpass condition: sum_k H_k has the eigenvalue sqrt(2) (with right eigenvector the moment vector of Phi)
Geronimo-Hardin-Massopust (GHM) Multifilter: r = 2, four matrix taps H_0 = [[3/(5*sqrt(2)), 4/5], [-1/20, -3/(10*sqrt(2))]], H_1 = [[3/(5*sqrt(2)), 0], [9/20, 1/sqrt(2)]], H_2 = [[0, 0], [9/20, -3/(10*sqrt(2))]], H_3 = [[0, 0], [-1/20, 0]]; machine-checked: sum_k H_k*H_k**T = I and sum_k H_k*H_(k+2)**T = 0
GHM Lowpass Eigenvalues: the matrix sum_k H_k = [[0.8485, 0.8], [0.8, 0.2828]] has eigenvalues sqrt(2) and -sqrt(2)/5 (trace 1.1314, determinant -0.4), the eigenvalue sqrt(2) being the required refinement eigenvalue (checked)
Multiwavelet Prefiltering: scalar signals must be mapped to the r-channel vector sequence before the multi-filter bank (repeated-row, critically sampled, approximation-based or interpolation prefilters); a bad prefilter destroys the vanishing moments seen by the data
Multiwavelet Orthogonality And Symmetry: unlike scalar wavelets multiwavelets can be simultaneously orthogonal, compactly supported, symmetric and have approximation order above 1 (GHM, CL)

Complex And Dual-Tree Wavelets:

Complex Wavelet Idea: psi_c = psi_h + i*psi_g with psi_g the Hilbert transform of psi_h gives an analytic wavelet with Fourier transform supported on w > 0, magnitude-phase decomposition, approximate shift invariance and no negative-frequency aliasing
Dual-Tree Complex Wavelet Transform (Kingsbury 1998-2001): two critically sampled real DWT trees (trees a and b) run in parallel on the same data; tree b filters are designed so that the tree b wavelet is approximately the Hilbert transform of the tree a wavelet; complex coefficients z = a + i*b
Dual-Tree Redundancy: 1D redundancy 2 (two real DWTs), 2D redundancy 4, nD redundancy 2**d (independent of the number of levels, in contrast to the SWT)
Phase Information In Complex Coefficients: the phase of a complex coefficient changes linearly with the sub-sample position of a feature, encoding its precise location (used in motion estimation and image registration)

M-Band Wavelets And Cosine-Modulated Banks:

M-Band Wavelet Definition: dilation factor M >= 2 with one scaling function and M - 1 wavelets, filters h_i (i = 0..M-1) with sum_k h_0[k] = sqrt(M) and M-fold shift orthogonality sum_n h_i[n]*h_j[n + M*k] = delta_(ij)*delta_(k)
M-Channel Paraunitary Condition: the M x M polyphase matrix E(z) satisfies E~(z)*E(z) = I; the M-band orthogonal DWT is the iterated lowpass tree of such a bank and is an orthogonal matrix for periodised data of length divisible by M**J

Wavelet Frames And Tight Frames:

Frame Definition: A*||x||**2 <= sum_i |<x, f_i>|**2 <= B*||x||**2 for all x with 0 < A <= B < inf; tight if A = B, Parseval if A = B = 1; the frame operator S = sum f_i*f_i**T satisfies A*I <= S <= B*I
Canonical Dual Frame: f~_i = S**(-1)*f_i, reconstruction x = sum <x, f_i>*f~_i, and among all coefficient sequences c with x = sum c_i f_i the sequence <x, f~_i> has minimal l2 norm
Frame Redundancy Ratio: number of frame vectors divided by dimension (n(J + 1) vectors for the J-level SWT of length n gives redundancy J + 1; dual-tree 2**d)
Frame Algorithm: x = (2/(A + B))*sum_(k >= 0) (I - 2*S/(A + B))**k * S x, error after K terms at most ((B - A)/(B + A))**K * ||x||; for a tight frame one term suffices
Unitary Extension Principle (Ron-Shen 1997): refinable phi with mask a_0 (a_0(0) = 1) and masks a_1..a_n generate a tight wavelet frame (Parseval) if sum_(nu = 0..n) |a_nu(w)|**2 = 1 and sum_(nu = 0..n) a_nu(w)*conj(a_nu(w + pi)) = 0 (checked on the linear B-spline masks below)
Linear B-Spline Tight Framelet: masks a_0 = (1/4, 1/2, 1/4), a_1 = (sqrt(2)/4, 0, -sqrt(2)/4), a_2 = (-1/4, 1/2, -1/4); verified: |a_0|**2 + |a_1|**2 + |a_2|**2 = 1 identically (cos(w/2)**4 + sin(w)**2/2 + sin(w/2)**4) and the alias term vanishes to 2.5e-16
Oblique Extension Principle (Daubechies-Han-Ron-Shen 2003): with a trigonometric polynomial Theta (Theta(0) = 1, nonnegative) the conditions Theta(2w)*|a_0(w)|**2 + sum_nu |a_nu(w)|**2 = Theta(w) and the shifted alias version give a tight frame with more vanishing moments (up to the order of the zero of 1 - Theta(2w)*|a_0|**2 at 0)

GHM Support And Order: GHM scaling functions are supported on [0, 2], the pair is orthogonal and symmetric/antisymmetric with approximation order 2; machine-verified here are the matrix orthogonality relations and the eigenvalue sqrt(2) of sum_k H_k
Chui-Lian Multiwavelet: compactly supported symmetric/antisymmetric orthonormal r = 2 multiwavelet with approximation order 2 (Chui and Lian 1996), complementing GHM with smoother scaling functions
Alpert Multiwavelets Definition: orthonormal piecewise polynomial multiwavelets of degree below k on dyadic intervals with k vanishing moments and r = k, discontinuous, used for integral equations (Alpert 1993)
Balanced Multiwavelets: Lebrun-Vetterli (1998) introduced multiwavelets whose lowpass channels all preserve polynomial data to the same order, so that no prefilter is needed; the data samples can be fed directly as vector entries
Dual-Tree Half-Sample Condition: Selesnick (2002) showed the two scaling functions form an (approximate) Hilbert pair when the two lowpass filters differ by a half-sample delay, H_b(w) = e**(-i*w/2)*H_a(w) up to the filter approximation; exact equality is impossible for FIR filters
Dual-Tree Filter Roles: the first level uses two filter sets offset by one sample (near-symmetric biorthogonal filters, named near_sym_a and near_sym_b in the common libraries), and levels >= 2 use Q-shift filters, even-length filters of quarter-sample group delay with tree b the time reverse of tree a (Kingsbury 2000)
Dual-Tree Orientation Count: the 2D dual-tree transform has six oriented complex subbands per level near +15, +45, +75, -15, -45, -75 degrees, compared with three bands (horizontal, vertical, checkerboard diagonal) for the real DWT
Dual-Tree Cost Statement: each of the 2**d real trees costs one real DWT, so the dual-tree transform costs about 2**d times a real DWT and has redundancy 2**d for every number of levels
Dual-Tree Parseval Property: with orthogonal tree filters (Q-shift levels) the complex transform divided by sqrt(2) in 1D is a Parseval frame, and the inverse averages two real inverse DWTs
Cosine-Modulated Bank Impulse Response: h_k[n] = 2*p[n]*cos(pi*(k + 1/2)*(n - (N - 1)/2)/M + (-1)**k*pi/4), n = 0..N - 1, k = 0..M - 1 (Koilpillai-Vaidyanathan), prototype lowpass p symmetric of length N = 2*m*M
M-Band Coefficient Count: a J-level M-band transform of a length-N signal with N divisible by M**J has N/M**J approximation coefficients and (M - 1)*N/M**j detail coefficients at level j, N in total
Framelet Redundancy Count: a J-level undecimated framelet decomposition with n high-pass masks has 1 + n*J times as many coefficients as samples; the decimated (downsample by 2 per band) J-level version has n*(1 - 2**(-J)) + 2**(-J) times as many, tending to n

==================== DISCRETE CURVELETS, CONTOURLETS, SHEARLETS, RIDGELETS, BANDELETS AND GEOMETRIC MULTISCALE SYSTEMS ====================

Geometric Multiscale Transforms (Definitions, Redundancy, Complexity, Orthogonality Status):

Cartoon Image Model: functions of two variables that are C**2 away from a C**2 curve (jump discontinuity along an edge of bounded curvature); the standard model in which wavelet and geometric transforms are compared
Wavelet M-Term Rate For Cartoon Images: best M-term approximation in an orthonormal wavelet basis gives ||f - f_M||_2**2 of order M**(-1) (the rate is not improved by smoother wavelets because of the edge)
Optimal M-Term Rate For Cartoon Images: no dictionary with polynomial-depth search can beat ||f - f_M||_2**2 of order M**(-2) (Donoho 2001); curvelets and shearlets attain M**(-2)*(log M)**3
Parabolic Scaling: the support of an element at scale 2**(-j) is a rectangle of width 2**(-j) and length 2**(-j/2) (width proportional to length squared), with 2**(j/2) orientations at scale j
Curvelet Orthogonality Status: a tight frame (with frame bounds 1 in the normalised continuous definition), not an orthonormal basis, redundant by a constant factor
Contourlet Transform (Do-Vetterli 2005): Laplacian pyramid for multiscale decomposition followed by a directional filter bank on each bandpass image giving 2**l directions at a level; redundancy 4/3 from the Laplacian pyramid (1 + 1/4 + 1/16 + ... = 4/3 in 2D)
Contourlet Redundancy Derivation: the Laplacian pyramid keeps a bandpass image of full size plus a lowpass of quarter size at each level, so a J-level pyramid has N**2*(1 + 1/4 + ... + 4**(1-J)) + N**2/4**J < (4/3)*N**2 coefficients
Contourlet Frame Property: with orthogonal filters the contourlet system is a tight frame with frame bounds 1 (Do-Vetterli 2005); the oversampling by 4/3 comes from the pyramid, the DFB is critically sampled
Shearlet Systems (Guo-Kutyniok-Labate): SH(psi) = {a**(-3/4)*psi(S_s*A_a**(-1)*(x - t))} with parabolic dilation A_a = diag(a, sqrt(a)) and shear S_s = [[1, s], [0, 1]]; discrete: a = 2**(-j), s = k*2**(-j/2)
Cone-Adapted Shearlets: the frequency plane is split into horizontal and vertical cones plus a low-frequency square, avoiding the directional bias of a single shear parameter range |s| <= 1 per cone
Shearlet Optimal Sparsity: compactly supported shearlet frames achieve ||f - f_M||_2**2 of order M**(-2)*(log M)**3 for cartoon images, the same near-optimal rate as curvelets (Kutyniok-Lim 2011)
Shearlet Versus Curvelet: shearlets are generated by one function under dilation, shear and translation (affine-like group structure and a direct digital implementation), curvelets use rotations (not group-preserving on the integer grid)
Ridgelet Transform (Candes 1998): R f(a, u, b) = integral f(x)*a**(-1/2)*psi((u.x - b)/a) dx, a 1D wavelet transform of the Radon transform along direction u; optimal for functions with ridge-type singularities
Finite Radon Transform (Matus-Flusser, Do-Vetterli): on the p x p grid (p prime) the projection onto direction k is r_k[l] = sum_(i + k*j = l mod p) f[i, j] for k = 0..p - 1 plus the vertical direction: p + 1 directions each of length p, exactly invertible
Finite Ridgelet Transform (FRIT): apply the finite Radon transform then a 1D orthogonal wavelet transform along each projection; for prime p the FRIT is an orthonormal basis of the p x p images (Do-Vetterli 2003) with O(p**2 log p) complexity
Bandelets (Le Pennec-Mallat 2005): orthogonal (second generation) bases adapted to the geometric flow of the image: wavelet coefficients on dyadic squares containing an edge are decorrelated along the flow by a warped 1D wavelet transform, with a quadtree and per-square geometry parameters selected by best-basis search
Morphological Component Analysis (MCA): decompose y = x_1 + x_2 with x_1 sparse in one dictionary (wavelets for points) and x_2 sparse in another (curvelets for edges or DCT for texture) by alternating thresholding with a decreasing threshold schedule (Starck-Elad-Donoho 2005); recovery guarantees depend on the mutual coherence of the dictionaries
Cartoon And Texture Separation Bound: with dictionaries of mutual coherence mu the l1 minimisation recovers a two-component decomposition when the total number of active atoms is below (1 + 1/mu)/2 (Donoho-Elad 2003 exact recovery bound)

Curvelet Frame Definition (Candes-Donoho): tight frame of L2(R**2) of elements at scale 2**(-j), about 2**(floor(j/2)) orientations per scale and positions along a ridge lattice, with M-term rate M**(-2)*(log M)**3 for cartoon images
Fast Discrete Curvelet Transform: Candes, Demanet, Donoho and Ying (2006) give two implementations (unequally spaced FFT and frequency wrapping) of complexity O(N**2 log N) for an N x N image, with a redundancy factor that is a constant independent of N
Redundancy Constants Per Pixel: undecimated 2D DWT 3J + 1, dual-tree 4, contourlet less than 4/3, curvelet and shearlet a constant (depends on directions and implementation), bandelet and wedgelet bases 1 (but with side information)
Contourlet Complexity: the pyramid and directional filter banks use fixed-length filters with decimation, so an N x N image costs O(N**2) operations
Non-Subsampled Contourlet Transform: Cunha, Zhou and Do (2006) replace the pyramid and the directional filter banks by non-subsampled versions, making the transform shift invariant at the price of a redundancy proportional to the number of directions and scales
Digital Shearlet Transform Complexity: band-limited and compactly supported digital implementations of the shearlet transform cost O(N**2 log N) for an N x N image with redundancy equal to a constant times the number of shears and scales
Directionlets: Velisavljevic and coauthors (2006) built anisotropic critically sampled transforms on integer lattices with filtering along two integer directions, compatible with the cartesian grid
Morphological Component Analysis Applications: inpainting, separation of point-like and curve-like structure, texture-cartoon separation, with curvelets, DCT and wavelets as the dictionaries (Starck-Elad-Donoho 2005)

==================== NONLINEAR APPROXIMATION, THRESHOLDING AND WAVELET DENOISING ====================

Thresholding Rules And Nonlinear Approximation:

Denoising Model In The Wavelet Domain: y = theta + sigma*z with z standard normal white noise; an orthogonal DWT W maps to coefficients w = W*y = W*theta + sigma*W*z with W*z again iid N(0, 1) (rotation invariance), so independent scalar estimation applies to every coefficient
Hard Thresholding Rule: eta_H(x; t) = x*1{|x| > t} (keep or kill); discontinuous at |x| = t, unbiased for large coefficients, high variance; proximal operator of the penalty (t**2/2)*1{x != 0}
Soft Thresholding Rule: eta_S(x; t) = sign(x)*max(|x| - t, 0); continuous, shrinks all survivors by t (bias t for large coefficients); proximal operator of t*|x| (verified: the closed-form W**T*soft(W*y) minimises (1/2)*||x - y||**2 + t*||W*x||_1 against 2000 random perturbations for an orthogonal W)
Nonnegative Garrote (Breiman, Gao): eta_G(x; t) = (x - t**2/x)*1{|x| > t}; between hard and soft (continuous at t, tends to the identity as |x| -> inf with bias t**2/|x|); example from the PyWavelets documentation reproduced: x = 2.5, t = 2 gives 0.9 and x = 3.5 gives 2.357142857
SCAD Thresholding (Fan-Li, a > 2, typical a = 3.7): eta(x; t) = sign(x)*max(|x| - t, 0) for |x| <= 2*t; ((a - 1)*x - sign(x)*a*t)/(a - 2) for 2*t < |x| <= a*t; x for |x| > a*t; continuous (checked at 2t and at a*t: 2.0 and 7.4 for t = 2, a = 3.7), unbiased for large coefficients
Firm Thresholding (Gao-Bruce): eta_F(x; t1, t2) = 0 for |x| <= t1; sign(x)*t2*(|x| - t1)/(t2 - t1) for t1 < |x| <= t2; x for |x| > t2; continuous, tends to hard thresholding as t2 -> t1 and to soft thresholding as t2 -> inf
Thresholding Function Comparison Facts: hard is discontinuous with zero bias at large |x|, soft continuous with constant bias t, garrote bias t**2/|x|, SCAD and firm unbiased beyond a*t and t2 respectively; all are odd, monotone (except hard) and map |x| <= t to 0
Greater And Less Thresholding (PyWavelets): replace values below (greater mode) or above (less mode) a threshold by a substitute value and keep the others: one-sided variants used for non-negative coefficients
Complex-Valued Thresholding: for complex coefficients soft thresholding acts on the modulus, w -> w*max(1 - t/|w|, 0) (used on dual-tree complex coefficients)
Nonlinear Approximation (Best M-Term): f_M = sum of the M largest-magnitude terms of an orthonormal expansion; error ||f - f_M||**2 = sum of the squares of the discarded coefficients; for a weak-l_tau coefficient sequence |c|_(m) <= C*m**(-1/tau) the error is O(M**(1/2 - 1/tau))
Linear Versus Nonlinear Approximation: the linear approximation keeps the first M coefficients in a fixed order (low frequency or coarse scales), the nonlinear keeps the largest M; nonlinear wins for functions with isolated singularities (piecewise smooth)
DeVore-Jawerth-Popov Theorem: for f in the Besov space B**s_(tau,tau) with 1/tau = s/d + 1/2 in dimension d (wavelets with enough regularity and vanishing moments) the best M-term wavelet error in L2 is O(M**(-s/d)), and the converse direction characterises the approximation space by the same Besov scale
Ideal Risk (Oracle Projection): R_ideal(theta) = sum_i min(theta_i**2, sigma**2), the risk of the oracle that keeps exactly the coefficients with |theta_i| > sigma; unattainable but the benchmark for thresholding
Donoho-Johnstone Oracle Inequality (Soft, Universal Threshold): with t = sigma*sqrt(2*log n) and soft thresholding E||theta_hat - theta||**2 <= (2*log n + 1)*(sigma**2 + sum_i min(theta_i**2, sigma**2)); the factor 2 log n cannot be improved by more than 1 + o(1) over all diagonal estimators (Donoho-Johnstone 1994)
Universal Threshold (VisuShrink): t_n = sigma*sqrt(2*log n) (natural log), values sqrt(2 ln n) = 3.330 (n = 256), 4.079 (n = 4096), 4.710 (n = 65536) (computed); asymptotically removes all noise-only coefficients with probability tending to one
Universal Threshold Survival Probability: P(max_(i <= n) |z_i| > sqrt(2*log n)) is bounded by about 1/sqrt(pi*log n) for large n (union bound) which tends to zero very slowly: exact values 0.214, 0.162, 0.137 for n = 10**2, 10**4, 10**6 (computed) versus the asymptotic bound 0.263, 0.186, 0.152
VisuShrink Properties: smooth (no noise spikes) but oversmooths because the threshold grows with n; risk within the factor (2*log n + 1) of the ideal risk
Median Absolute Deviation Noise Estimate: sigma_hat = median(|d_(1,k)|)/0.6745 using the finest-scale detail coefficients, where 0.6745 = Phi**(-1)(3/4) = 0.67449 (computed) so that 1/0.6745 = 1.4826; robust to the few signal coefficients at fine scale
SURE Formula (Stein): for x ~ N(mu, sigma**2*I_d) and h(x) = x + g(x) with g weakly differentiable, SURE(h) = d*sigma**2 + ||g(x)||**2 + 2*sigma**2*sum_i dg_i/dx_i, and E[SURE(h)] = E||h(x) - mu||**2 (unbiased)
SURE For Soft Thresholding: with sigma = 1 and coefficients x_i, SURE(t; x) = d - 2*#{i : |x_i| <= t} + sum_i min(|x_i|, t)**2 (machine-checked unbiased: mean of SURE minus loss is 0.14 +- 0.14 over 6000 draws for d = 50 and t = 1.3)
SureShrink (Donoho-Johnstone 1995): per level (resolution j) choose t_j = argmin over 0 <= t <= sqrt(2*log d_j) of SURE(t; w_j/sigma); the minimisation costs O(d log d) by sorting |x_(1)| <= ... <= |x_(d)| and scanning the d + 1 candidate thresholds t = |x_(k)| (SURE is piecewise quadratic in t)
SureShrink Hybrid Rule: if s_d**2 = (1/d)*sum(x_i**2 - 1) <= gamma_d = (log2 d)**(3/2)/sqrt(d) (sparse signal at that level, noise dominates) use the universal threshold sqrt(2*log d); otherwise use the SURE minimiser (guards the high variance of SURE for sparse vectors)
BayesShrink (Chang-Yu-Vetterli 2000): per subband threshold t_B = sigma**2/sigma_X with sigma_X = sqrt(max(sigma_Y**2 - sigma**2, 0)), sigma_Y**2 = mean of the squared subband coefficients; if sigma_X = 0 the subband is set to zero (t_B = max|Y|); soft thresholding with a generalised Gaussian prior approximation
Wavelet Wiener Shrinkage: per-coefficient linear shrinkage factor sigma_X**2/(sigma_X**2 + sigma**2) with local variance estimate (neighbouring coefficients, parents), the linear-in-coefficient counterpart of thresholding
Haar-Fisz And Variance Stabilisation: for Poisson data the Anscombe transform 2*sqrt(X + 3/8) has variance close to 1 (computed variance of 2*sqrt(X + 3/8): 0.717 for mean 1, 0.9988 for mean 4, 1.0009 for mean 10, 1.0000 for mean 100); denoising is applied after the transform and inverted afterwards (with bias correction at low counts)
Haar-Fisz Transform (Fryzlewicz-Nason 2004): divide the Haar detail coefficients by the corresponding smooth coefficients (Fisz variance stabilisation) before ordinary thresholding, giving approximately Gaussian unit-variance noise for Poisson intensities including very low counts
Wavelet Shrinkage Bias: soft thresholding biases large coefficients by t, the main motivation for garrote, SCAD and firm rules, and for relaxed least-squares refits (re-estimate unthresholded coefficients by least squares)
Wavelet Thresholding As Sparse Regression: the lasso with orthonormal design has the soft-threshold solution coefficient by coefficient (so wavelet soft thresholding is lasso on the DWT coefficients with lambda = t); the hard-thresholding rule is the l0-penalised (best subset) estimate with penalty t**2/2 per coefficient

Piecewise Smooth Functions In 1D: for a piecewise C**p function with finitely many jumps the M-term wavelet error ||f - f_M||_2 decays like M**(-p) (the jumps produce a bounded number of significant coefficients per scale), whereas the Fourier M-term error decays only like M**(-1/2)
SURE Of Hard Thresholding: hard thresholding is not weakly differentiable (jump at |x| = t), so the formula for SURE with weak derivatives does not apply; a delta-function term at the threshold must be added, which is why SureShrink is stated for soft thresholding
SURE Minimisation Candidates: SURE(t) for soft thresholding is continuous and piecewise quadratic in t with breakpoints at the |x_i|, so a minimiser over t in [0, T] exists at t = 0, at one of the |x_i| or at T (checked by the sorting scan)
NeighBlock Threshold (Cai-Silverman 2001): block length L0 = floor(log n/2), extended block length L1 = max(1, floor(L0/2)) on each side, shrink the central block by (1 - 2*log n*sigma**2/B**2)_+ with B**2 the energy of the extended block
Translation-Invariant Denoising: Coifman and Donoho (1995) average the denoised results over all circular shifts; for a J-level DWT only 2**J shifts are distinct (4**J in 2D) and the result equals SWT thresholding followed by the SWT left inverse
Heavy-Tailed Noise: the universal threshold derivation uses Gaussian tails; for iid Laplace noise of scale b the maximum of n variables grows like b*log n (not b*sqrt(2*log n)), so thresholds must be scaled accordingly
Level-Dependent Thresholds For Correlated Noise: Johnstone and Silverman (1997) use t_j = sigma_j*sqrt(2*log n) with sigma_j estimated by the MAD of the detail coefficients at level j, since stationary correlated noise has approximately level-dependent but uncorrelated DWT variances
Besov Adaptivity Of Thresholding: universal-threshold wavelet shrinkage attains the minimax rate n**(-2*s/(2*s + 1)) up to a logarithmic factor simultaneously over the Besov classes (p, q arbitrary, s large enough), while linear estimators cannot do so when p < 2 (Donoho-Johnstone-Kerkyacharian-Picard 1995)
Block James-Stein Thresholding: partition coefficients into blocks of length L = log n and shrink each block by (1 - lambda*L*sigma**2/S**2)_+ with S**2 the block energy and lambda = 4.50524 the root of lambda - log(lambda) = 3 (checked: 4.50524 - 1.50524 = 2.99999); removes the logarithmic loss of term-by-term thresholding (Cai 1999)

Threshold Functions And Universal Thresholds Evaluated:

| name | statement |
|---|---|
| **Threshold function values** | |
| soft thresholding, t = 2 | x = (0.5, 1, 1.5, 2, 2.5, 3, 4, 5, 8, 10) -> (0, 0, 0, 0, 0.5, 1, 2, 3, 6, 8) |
| hard thresholding, t = 2 (strict inequality \|x\| > t) | x = (0.5, 1, 1.5, 2, 2.5, 3, 4, 5, 8, 10) -> (0, 0, 0, 0, 2.5, 3, 4, 5, 8, 10) |
| nonnegative garrote, t = 2 | x = (0.5, 1, 1.5, 2, 2.5, 3, 4, 5, 8, 10) -> (0, 0, 0, 0, 0.9, 1.66667, 3, 4.2, 7.5, 9.6) |
| SCAD, t = 2, a = 3.7 | x = (0.5, 1, 1.5, 2, 2.5, 3, 4, 5, 8, 10) -> (0, 0, 0, 0, 0.5, 1, 2, 3.58824, 8, 10) |
| firm thresholding, t1 = 2, t2 = 6 | x = (0.5, 1, 1.5, 2, 2.5, 3, 4, 5, 8, 10) -> (0, 0, 0, 0, 0.75, 1.5, 3, 4.5, 8, 10) |
| **Universal threshold values** | |
| n = 256 | universal threshold sqrt(2*ln n) = 3.3302 (times sigma); log2 n = 8 levels maximum |
| n = 1024 | universal threshold sqrt(2*ln n) = 3.7233 (times sigma); log2 n = 10 levels maximum |
| n = 4096 | universal threshold sqrt(2*ln n) = 4.0787 (times sigma); log2 n = 12 levels maximum |
| n = 16384 | universal threshold sqrt(2*ln n) = 4.4055 (times sigma); log2 n = 14 levels maximum |
| n = 65536 | universal threshold sqrt(2*ln n) = 4.7096 (times sigma); log2 n = 16 levels maximum |
| n = 1048576 | universal threshold sqrt(2*ln n) = 5.2655 (times sigma); log2 n = 20 levels maximum |


==================== WAVELET COMPRESSION: EZW, SPIHT, EBCOT AND JPEG 2000 PART 1 ====================

Embedded Zerotree And Set-Partitioning Coders:

Zerotree Hypothesis: if a wavelet coefficient at a coarse scale is insignificant with respect to a threshold T then all its descendants (the spatially corresponding coefficients at finer scales of the same orientation) are insignificant with high probability
EZW Alphabet (Shapiro 1993): four symbols in the dominant pass: POS (significant positive), NEG (significant negative), ZTR (zerotree root: insignificant with insignificant descendants), IZ (isolated zero: insignificant with some significant descendant)
EZW Thresholds: T_0 = 2**floor(log2(max|c|)) and T_(k+1) = T_k/2; each dominant pass identifies the coefficients with |c| in [T_k, 2*T_k) not yet significant, each subordinate pass appends the next bit of the magnitudes already significant
EZW Parent-Child Structure: in a 2D transform each coefficient (except in the LL band and the finest level) has four children at the next finer level of the same orientation (a 2 x 2 block), forming quadtrees rooted in the coarsest bands
EZW Embedded Property: the bit stream can be truncated at any point to obtain the best approximation available at that rate (successive approximation quantisation), enabling exact rate control
SPIHT Lists (Said-Pearlman 1996): list of insignificant pixels (LIP), list of insignificant sets (LIS, with type A and B entries marking descendant sets) and list of significant pixels (LSP); sorting pass along lists and refinement pass per bit-plane
SPIHT Set Partitioning: a set of descendants is tested for significance with respect to the current threshold 2**n; if significant it is split into the four offspring and the grand-descendant set, otherwise a single zero bit codes the whole set
Quantisation Of Uniform Dead-Zone Type: q = sign(w)*floor(|w|/Delta) yields a central dead zone of width 2*Delta (twice as wide as the other cells); the reconstruction point of bin q != 0 is (|q| + r)*Delta with r in [0, 1) usually 0.5, giving a shift toward zero reflecting the Laplacian density of subband coefficients

JPEG 2000 Part 1 (ISO/IEC 15444-1) Core Coding System:

JPEG 2000 Pipeline: component transform (optional), tiling, level shift, 2D DWT (5/3 reversible or 9/7 irreversible), quantisation (irreversible only), EBCOT tier-1 bit-plane coding per code-block with the MQ coder, tier-2 packet assembly with layers and rate-distortion optimisation (PCRD)
DC Level Shift: for unsigned samples of bit-depth B subtract 2**(B-1) before the transform to centre the data around zero (signed components are not shifted); added back after decoding
Reversible Component Transform (RCT): Y = floor((R + 2*G + B)/4), Cb = B - G, Cr = R - G; inverse G = Y - floor((Cb + Cr)/4), R = Cr + G, B = Cb + G; exact in integer arithmetic (machine-checked on a 52 x 37 x 24 grid of 8-bit triples, zero failures); the chroma components need one extra bit
Irreversible Component Transform (ICT, ITU-R BT.601 YCbCr): Y = 0.299*R + 0.587*G + 0.114*B, Cb = -0.16875*R - 0.33126*G + 0.5*B, Cr = 0.5*R - 0.41869*G - 0.08131*B; inverse R = Y + 1.402*Cr, G = Y - 0.34413*Cb - 0.71414*Cr, B = Y + 1.772*Cb (the product of the two matrices deviates from the identity by 2.5e-5)
Component Transform Pairing: RCT is used only with the reversible 5/3 transform, ICT only with the irreversible 9/7 transform (ISO/IEC 15444-1 Annex G)
Reversible 5/3 In JPEG 2000: lifting steps y(2n+1) = x(2n+1) - floor((x(2n) + x(2n+2))/2) and y(2n) = x(2n) + floor((y(2n-1) + y(2n+1) + 2)/4) with whole-sample symmetric extension; machine-checked invertible on 1560 random signals
Irreversible 9/7 In JPEG 2000: lifting with alpha = -1.586134342059924, beta = -0.052980118572961, gamma = 0.882911075530934, delta = 0.443506852043971 and scaling K = 1.230174104914001 (low-pass by 1/K, high-pass by K); analysis lowpass DC gain 1, highpass Nyquist gain 2
Subband Index Of JPEG 2000: decomposition levels 1..N_L with subbands LL_(N_L), then HL_r, LH_r, HH_r for r = N_L..1; the number of resolution levels is N_L + 1; Part 1 allows up to 32 decomposition levels, five being a common default
Quantisation Step Size (Irreversible Path): for subband b, Delta_b = 2**(R_b - eps_b)*(1 + mu_b/2**11) with exponent eps_b in 0..31 (5 bits), mantissa mu_b in 0..2047 (11 bits) and R_b = R_I + log2(gain_b), where R_I is the bit-depth of the component after transform and log2(gain_b) = 0, 1, 1, 2 for LL, HL, LH, HH
Quantisation Rule: q_b(u, v) = sign(y_b(u, v))*floor(|y_b(u, v)|/Delta_b) (dead-zone scalar quantiser); reconstruction y^ = sign(q)*(|q| + r)*Delta_b with r in [0, 1) (decoder choice, commonly 0.5) for q != 0
Derived Quantisation (QCD Style): only (eps_0, mu_0) of the LL band is signalled and eps_b = eps_0 - N_L + n_b, mu_b = mu_0 for all other bands, with n_b the decomposition level of band b; the reversible mode signals only the exponents eps_b (Delta_b = 1)
Number Of Magnitude Bit-Planes: M_b = G + eps_b - 1 with G the number of guard bits (typically 1 or 2), the number of bit-planes of subband b entering the tier-1 coder
Code-Blocks: rectangular blocks of a subband, width and height powers of two between 4 and 1024 with width times height at most 4096 (common sizes 64 x 64 and 32 x 32), coded independently (parallelism and error resilience)
EBCOT Coding Passes: per bit-plane, three passes: significance propagation, magnitude refinement, cleanup (the most significant bit-plane has the cleanup pass only); each pass is a truncation point for the rate-distortion optimiser
MQ Arithmetic Coder Contexts: 19 contexts (9 zero-coding, 5 sign-coding, 3 magnitude-refinement, 1 run-length, 1 uniform), driven by the 47-state probability estimation table of the MQ coder
Tier-1 Context Formation: the significance state of the 8 neighbours (horizontal, vertical, diagonal counts) selects the zero-coding context depending on the subband orientation (LL/LH, HL, HH use different context mapping tables)
PCRD-Opt (Post-Compression Rate-Distortion Optimisation): for each code-block candidate truncation points with rate R_i and distortion D_i; select the points on the convex hull with slopes -Delta D/Delta R and a global Lagrange slope lambda chosen to meet the target rate; encoder-side, the decoder is unaffected
JPEG 2000 Layers And Packets: quality layers add increments of bit-plane passes of each code-block; packets collect one layer of one precinct of one resolution level and one component, with headers coded by tag trees
Progression Orders: five orders LRCP (layer-resolution-component-position), RLCP, RPCL, PCRL, CPRL select the packet sequence in the codestream
Precincts And Tiles: tiles (independent rectangular image parts, any size) bound memory and allow random access; precincts group code-blocks across subbands of a resolution for spatial access in the wavelet domain
Region Of Interest MaxShift Method: scale up the wavelet coefficients of the region of interest by 2**s with s large enough that the smallest ROI coefficient exceeds the largest background coefficient so ROI bit-planes are decoded first; the decoder needs only s (no mask)
JPEG 2000 Lossless Mode: RCT (or no transform), 5/3 reversible DWT, no quantisation (Delta = 1) and all coding passes retained gives bit-exact reconstruction
Bit-Depth Growth In The Reversible Path: the 5/3 lowpass keeps the dynamic range and the highpass adds up to 1 bit, RCT chroma adds 1 bit; the guard bits G protect against overflow
Distortion Model: at high rate the mean squared error added by quantising subband b with step Delta_b is about G_b*Delta_b**2/12 per coefficient, where G_b is the squared L2 norm of the synthesis basis function of the band (the energy gain)
Synthesis Basis L2 Norms 5/3 (Levels 1..5, Unnormalised Synthesis Lowpass Sum 2): wavelet 0.8478, 0.9601, 1.2593, 1.7444, 2.4539; lowpass 1.2247, 1.6583, 2.3184, 3.2692, 4.6199 (computed from the iterated synthesis filters)
Synthesis Basis L2 Norms 9/7 (Levels 1..5, Unnormalised Synthesis Lowpass Sum 2): wavelet 0.7213, 0.9835, 1.4420, 2.0738, 2.9473; lowpass 1.4021, 2.0304, 2.9012, 4.1153, 5.8245 (computed; the level-1 lowpass squared norm 1.9657 is the energy gain of the 7-tap synthesis filter)
2D Energy Gain From 1D Norms: the squared 2D synthesis norm of a band is the product of the squared 1D norms of its row and column filters (e.g. level-1 LL gain for 9/7 is 1.4021**4 = 3.864 in this unnormalised convention)
Weighting By Energy Gain: choosing Delta_b proportional to 1/sqrt(G_b) equalises the pixel-domain distortion per subband (MSE-optimal), whereas visual weighting multiplies Delta_b by contrast sensitivity factors (Part 1 visual frequency weighting tables)
PSNR For Reconstruction: PSNR = 10*log10((2**B - 1)**2/MSE) dB; an orthonormal transform preserves the MSE between coefficient and pixel domains (Parseval), the 9/7 transform only approximately
Wavelet Compression Gain: for a Gaussian autoregressive model the coding gain of the transform is the ratio of the arithmetic to the geometric mean of the subband variances (weighted by sample counts); a wavelet pyramid approaches the theoretical limit with few levels for smooth images
Coefficient Entropy Estimate: with a Laplacian density of scale b and uniform dead-zone quantiser step Delta the entropy per sample is approximately h(b) - log2(Delta) bits at high rate, h(b) = log2(2*e*b) bits (differential entropy of the Laplace density)
Differential Entropy Of Laplace: h = log2(2*e*b) bits for density (1/(2*b))*exp(-|x|/b), which equals 1 + log2(b) + log2(e) bits (verified algebraically)

SPIHT Entropy Coding Option: the sorting-pass bits of SPIHT can be sent raw (embedded stream, no arithmetic coder needed) or passed through an adaptive arithmetic coder for additional compression (Said-Pearlman 1996)

Component Transform And Quantiser Examples, Half-Band Response Checks:

| name | statement |
|---|---|
| **RCT colour examples** | |
| RCT of black (R, G, B) = (0, 0, 0) | (Y, Cb, Cr) = (0, 0, 0); inverse exact |
| RCT of white (R, G, B) = (255, 255, 255) | (Y, Cb, Cr) = (255, 0, 0); inverse exact |
| RCT of red (R, G, B) = (255, 0, 0) | (Y, Cb, Cr) = (63, 0, 255); inverse exact |
| RCT of green (R, G, B) = (0, 255, 0) | (Y, Cb, Cr) = (127, -255, -255); inverse exact |
| RCT of blue (R, G, B) = (0, 0, 255) | (Y, Cb, Cr) = (63, 255, 0); inverse exact |
| RCT of cyan (R, G, B) = (0, 255, 255) | (Y, Cb, Cr) = (191, 0, -255); inverse exact |
| RCT of magenta (R, G, B) = (255, 0, 255) | (Y, Cb, Cr) = (127, 255, 255); inverse exact |
| RCT of yellow (R, G, B) = (255, 255, 0) | (Y, Cb, Cr) = (191, -255, 0); inverse exact |
| RCT of mid gray (R, G, B) = (128, 128, 128) | (Y, Cb, Cr) = (128, 0, 0); inverse exact |
| RCT of orange (R, G, B) = (255, 128, 0) | (Y, Cb, Cr) = (127, -128, 127); inverse exact |
| RCT of purple (R, G, B) = (128, 0, 128) | (Y, Cb, Cr) = (64, 128, 128); inverse exact |
| RCT of olive (R, G, B) = (128, 128, 0) | (Y, Cb, Cr) = (96, -128, 0); inverse exact |
| **ICT colour examples** | |
| ICT of black (R, G, B) = (0, 0, 0) | (Y, Cb, Cr) = (0.0000, 0.0000, 0.0000) |
| ICT of white (R, G, B) = (255, 255, 255) | (Y, Cb, Cr) = (255.0000, -0.0025, -0.0000) |
| ICT of red (R, G, B) = (255, 0, 0) | (Y, Cb, Cr) = (76.2450, -43.0312, 127.5000) |
| ICT of green (R, G, B) = (0, 255, 0) | (Y, Cb, Cr) = (149.6850, -84.4713, -106.7660) |
| ICT of blue (R, G, B) = (0, 0, 255) | (Y, Cb, Cr) = (29.0700, 127.5000, -20.7340) |
| ICT of cyan (R, G, B) = (0, 255, 255) | (Y, Cb, Cr) = (178.7550, 43.0287, -127.5000) |
| ICT of magenta (R, G, B) = (255, 0, 255) | (Y, Cb, Cr) = (105.3150, 84.4688, 106.7660) |
| ICT of yellow (R, G, B) = (255, 255, 0) | (Y, Cb, Cr) = (225.9300, -127.5025, 20.7340) |
| ICT of mid gray (R, G, B) = (128, 128, 128) | (Y, Cb, Cr) = (128.0000, -0.0013, 0.0000) |
| ICT of orange (R, G, B) = (255, 128, 0) | (Y, Cb, Cr) = (151.3810, -85.4325, 73.9077) |
| ICT of purple (R, G, B) = (128, 0, 128) | (Y, Cb, Cr) = (52.8640, 42.4000, 53.5923) |
| ICT of olive (R, G, B) = (128, 128, 0) | (Y, Cb, Cr) = (113.4080, -64.0013, 10.4077) |
| **Dead-zone quantiser examples** | |
| dead-zone quantiser, step 1.5, reconstruction offset r = 0.5 | y = (-3.7, -1.5, -1.49, -0.2, 0.0, 0.2, 1.49, 1.5, 2.9, 7.4) -> q = (-2, -1, 0, 0, 0, 0, 0, 1, 1, 4) -> y_hat = (-3.75, -2.25, 0.0, 0.0, 0.0, 0.0, 0.0, 2.25, 2.25, 6.75) |
| dead-zone quantiser, step 1.5, reconstruction offset r = 0.0 | y = (-3.7, -1.5, -1.49, -0.2, 0.0, 0.2, 1.49, 1.5, 2.9, 7.4) -> q = (-2, -1, 0, 0, 0, 0, 0, 1, 1, 4) -> y_hat = (-3.0, -1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 6.0) |
| dead-zone quantiser, step 2.0, reconstruction offset r = 0.375 | y = (-3.7, -1.5, -1.49, -0.2, 0.0, 0.2, 1.49, 1.5, 2.9, 7.4) -> q = (-1, 0, 0, 0, 0, 0, 0, 0, 1, 3) -> y_hat = (-2.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.75, 6.75) |
| **Spline biorthogonal responses at the half-band point** | |
| bior1.1 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 0.707106781, synthesis lowpass (sum 2) 1.414213562, product 1.000000000 (= 1) |
| bior1.3 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 0.707106781, synthesis lowpass (sum 2) 1.414213562, product 1.000000000 (= 1) |
| bior1.5 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 0.707106781, synthesis lowpass (sum 2) 1.414213562, product 1.000000000 (= 1) |
| bior2.2 response at pi/2 | zero-phase responses at w = pi/2: analysis lowpass H0 = 1, synthesis lowpass (sum 2) G0 = 1, product H0*G0 = 1 (= 1 from the half-band condition P(w) + P(w + pi) = 2) |
| bior2.4 response at pi/2 | zero-phase responses at w = pi/2: analysis lowpass H0 = 1, synthesis lowpass (sum 2) G0 = 1, product H0*G0 = 1 (= 1 from the half-band condition P(w) + P(w + pi) = 2) |
| bior2.6 response at pi/2 | zero-phase responses at w = pi/2: analysis lowpass H0 = 1, synthesis lowpass (sum 2) G0 = 1, product H0*G0 = 1 (= 1 from the half-band condition P(w) + P(w + pi) = 2) |
| bior2.8 response at pi/2 | zero-phase responses at w = pi/2: analysis lowpass H0 = 1, synthesis lowpass (sum 2) G0 = 1, product H0*G0 = 1 (= 1 from the half-band condition P(w) + P(w + pi) = 2) |
| bior3.1 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 1.414213562, synthesis lowpass (sum 2) 0.707106781, product 1.000000000 (= 1) |
| bior3.3 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 1.414213562, synthesis lowpass (sum 2) 0.707106781, product 1.000000000 (= 1) |
| bior3.5 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 1.414213562, synthesis lowpass (sum 2) 0.707106781, product 1.000000000 (= 1) |
| bior3.7 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 1.414213562, synthesis lowpass (sum 2) 0.707106781, product 1.000000000 (= 1) |
| bior3.9 response at pi/2 | magnitude responses at w = pi/2 (half-sample symmetric filters): analysis lowpass 1.414213562, synthesis lowpass (sum 2) 0.707106781, product 1.000000000 (= 1) |


==================== COEFFICIENT STATISTICS, BESOV CHARACTERISATION, SPARSITY, COMPRESSED SENSING, WAVELET-GALERKIN AND OPERATOR COMPRESSION ====================

Coefficient Statistics And Function-Space Characterisation:

Generalised Gaussian Model Of Subband Coefficients: p(x) = beta/(2*alpha*Gamma(1/beta))*exp(-(|x|/alpha)**beta) with shape beta in about 0.5..1 for detail subbands of natural images (Laplacian beta = 1, Gaussian beta = 2), strongly peaked at zero with heavy tails (Mallat 1989)
Generalised Gaussian Variance And Kurtosis: variance alpha**2*Gamma(3/beta)/Gamma(1/beta) and kurtosis Gamma(5/beta)*Gamma(1/beta)/Gamma(3/beta)**2 (for beta = 1: variance 2*alpha**2 and kurtosis 6)
Interscale Dependence: magnitudes of a coefficient and its parent are positively correlated even when the coefficients themselves are uncorrelated (clustering and persistence across scales), the basis of zerotree coders and hidden Markov tree models
Hidden Markov Tree Model (Crouse-Nowak-Baraniuk 1998): each coefficient has a hidden state (small or large variance, two-state Gaussian mixture) with Markov dependence along parent-child links of the wavelet quadtree, parameters fitted by EM with the upward-downward algorithm in O(N)
Heavy-Tail And Sparsity Statement: for natural images the sorted wavelet coefficient magnitudes decay approximately as a power law |c|_(m) ~ m**(-1/tau) with tau < 1, so the best M-term error decays quickly
Wavelet Variance Scaling Of Fractional Brownian Motion: for fBm with Hurst index H and wavelets normalised psi_(j,k)(t) = 2**(-j/2)*psi(2**(-j)*t - k), Var(d_(j,k)) = sigma_H**2*2**(j*(2*H + 1)) (j increases to coarser scales), a log-linear law whose slope gives H (Flandrin, Abry-Veitch)
Wavelet Holder Exponent Estimation: for f Holder-alpha at t0 and a wavelet with more than alpha vanishing moments, |<f, psi_(a,b)>| <= C*a**(alpha + 1/2)*(1 + |(b - t0)/a|**alpha) with L2 normalisation; the exponent is read from the slope of log|coefficient| versus log a along the modulus maxima line (Jaffard 1991, Mallat-Hwang 1992)
Wavelet Modulus Maxima: the singularities of f appear as chains of local maxima of |W f(a, .)| across scales; a signal is determined up to a small error by its modulus maxima (Mallat-Zhong 1992 with a dyadic wavelet that is the derivative of a smoothing function)
Besov Norm Via Wavelet Coefficients: for an orthonormal wavelet basis with r > s vanishing moments and regularity, ||f||_(B**s_(p,q)) is equivalent to ||(c_(j0,k))||_(l_p) + (sum_(j >= j0) (2**(j*(s + 1/2 - 1/p))*||(d_(j,k))_k||_(l_p))**q)**(1/q), with the usual change to a supremum for q = infinity
Besov Space Special Cases: B**s_(2,2) = Sobolev H**s; B**s_(inf,inf) = Holder-Zygmund C**s for non-integer s; B**1_(1,1) in 1D embeds into bounded variation with the BV norm bounded by the B**1_(1,1) norm
Holder Characterisation: f in the Holder-Zygmund class C**s (s not an integer, s < r) iff sup_k |d_(j,k)| <= C*2**(-j*(s + 1/2)) for all j (normalised L2 coefficients)
Sobolev Characterisation: f in H**s iff sum_(j,k) 2**(2*j*s)*|d_(j,k)|**2 < inf (for orthonormal wavelets of regularity above s)
Approximation Spaces And Besov: f has best M-term wavelet error O(M**(-s/d)) in L2 iff f lies in the Besov space B**(s)_(tau,tau) with 1/tau = s/d + 1/2 (DeVore-Jawerth-Popov), the nonlinear approximation scale
Besov Embeddings And Sparsity: B**s_(tau,tau) with 1/tau = s/d + 1/2 lies on the critical embedding line into L2; the smoothness measured in L_tau with tau < 2 allows isolated singularities, the reason wavelet thresholding adapts
Linear Approximation Space: f is approximated at rate M**(-s/d) by linear projections on V_j (M = 2**(j*d) coarse coefficients) iff f in the Sobolev-type space B**s_(2,inf)
Wavelet Coefficient Decay At Jumps: at a jump of height J0 the coefficients at scale 2**(-j) near the jump are of size J0*2**(-j/2) (L2 normalised) regardless of the number of vanishing moments, and there are at most L - 1 (L the filter length) such coefficients per level

Sparsity, Coherence And Compressed Sensing With Wavelets:

Mutual Coherence Of Two Orthonormal Bases: mu(Phi, Psi) = sqrt(n)*max_(k,j) |<phi_k, psi_j>| lies in [1, sqrt(n)]; the identity and Fourier bases are maximally incoherent (mu = 1)
Noiselet Incoherence With Haar: noiselets (Coifman-Geshwind-Meyer 2001) are maximally incoherent with Haar wavelets (mu = sqrt(2) with the Haar scaling at the finest level) and nearly incoherent with Daubechies wavelets
Fourier Sampling Of Wavelet-Sparse Signals: Fourier samples are incoherent with fine-scale wavelets but coherent with the coarsest wavelets (asymptotic incoherence), so variable-density sampling concentrating at low frequencies is needed (Adcock-Hansen-Poon)
Sampling Bound (Candes-Romberg 2007): recovery of an s-sparse vector in basis Psi from m random samples in an incoherent basis Phi by l1 minimisation succeeds with high probability when m >= C*mu(Phi, Psi)**2*s*log(n)
Restricted Isometry Property Definition: A has RIP of order s with constant delta_s if (1 - delta_s)*||x||_2**2 <= ||A*x||_2**2 <= (1 + delta_s)*||x||_2**2 for all s-sparse x; delta_(2s) < sqrt(2) - 1 suffices for exact l1 recovery of s-sparse vectors (Candes 2008)
RIP For Random Partial Fourier With Wavelet Sparsity: for A = (random m rows of the DFT matrix)*Psi with Psi an orthonormal wavelet basis the RIP of order s holds with high probability for m >= C*s*log(n)**4 samples (Rudelson-Vershynin; Rauhut) when the bases are incoherent
Analysis Versus Synthesis Sparsity: synthesis prior x = W**T*c with c sparse (minimise ||c||_1 subject to A*W**T*c = y) versus analysis prior ||W*x||_1 sparse; they coincide for an orthonormal W and differ for redundant frames
Exact Prox Of The l1 Norm In An Orthogonal Wavelet Basis: argmin_x (1/2)*||x - y||**2 + t*||W*x||_1 = W**T*soft(W*y, t) (checked numerically for db2, n = 16, t = 0.7), which is why ISTA with wavelets costs one DWT pair per iteration
Wavelet Sparsity Of Piecewise Smooth Signals: a piecewise polynomial signal of degree below p with S jumps has at most about S*(L - 1)*J nonzero wavelet coefficients (exactly zero away from jumps and boundaries) for a transform with p vanishing moments, a sparsity of O(S*J) of N

Wavelet-Galerkin Methods And Connection Coefficients:

Connection Coefficients Definition: Gamma^(d)_l = integral phi^(d)(x)*phi(x - l) dx (derivative order d of the scaling function against integer shifts), the entries of the Galerkin stiffness matrix of d/dx**d in the scaling basis
Connection Coefficient Equations: from the refinement equation Gamma^(d)_l = 2**d*sum_(i,j) h_i*h_j*Gamma^(d)_(2l + j - i), an eigenvalue problem (eigenvalue 1) with the moment normalisation sum_l l**d*Gamma^(d)_l = (-1)**d*d! (Latto-Resnikoff-Tenenbaum 1991, Beylkin 1992)
Connection Coefficients db2 First Derivative: Gamma^(1)_(+-1) = -+2/3 and Gamma^(1)_(+-2) = +-1/12, zero otherwise (computed from the eigenvalue system, residual 5e-16; the same weights as the fourth-order central difference stencil (-1/12, 2/3, 0, -2/3, 1/12) up to sign)
Connection Coefficients db3 Second Derivative: Gamma^(2)_0 = -295/56, Gamma^(2)_(+-1) = 356/105, Gamma^(2)_(+-2) = -92/105, Gamma^(2)_(+-3) = 4/35, Gamma^(2)_(+-4) = 3/560 (computed from the eigenvalue system, residual 3e-13; they sum to 0 and satisfy sum l**2*Gamma_l = 2)
Second-Derivative Existence Condition: Gamma^(2) requires the scaling function to be in H**1 at least; for db2 (Sobolev smoothness about 1, Holder 0.55) the system for d = 2 is inconsistent (computed residual 0.69), for db3 it is consistent
Galerkin Stiffness Matrix Structure: for periodic boundary conditions the stiffness matrix of -u'' in a scaling basis V_j is circulant with entries 2**(2*j)*Gamma^(2)_(l - m) (banded with bandwidth 2*L - 3 for L-tap filters)
Condition Number Of Wavelet Stiffness Matrix: the matrix of an elliptic operator of order 2*s in a wavelet basis has condition number growing like 2**(2*s*J) but diagonal scaling by 2**(-s*j) bounds it uniformly in J (Dahmen-Kunoth, Jaffard 1992), a wavelet preconditioner equivalent to a multigrid cycle
Adaptive Wavelet Methods (Cohen-Dahmen-DeVore 2001): iterate with thresholded residuals in the wavelet basis; asymptotically optimal complexity: the number of active coefficients for accuracy eps is bounded by the best N-term approximation count
Wavelet-Collocation On The Interval: scaling functions at dyadic points of the interval with interpolating (Deslauriers-Dubuc) wavelets give collocation without integrals; derivative matrices have banded structure from the DD interpolant

Operator Compression (Beylkin-Coifman-Rokhlin):

Calderon-Zygmund Kernel: |K(x, y)| <= C/|x - y|, |d_x K| + |d_y K| <= C/|x - y|**2 for x != y; the standard class of singular integral and boundary integral operators in BCR theory
Sparsity Of The Standard Form: after discarding entries below eps the standard form has O(N*log N) nonzeros for N unknowns and fixed eps (for a fixed number of vanishing moments), compared with N**2 dense entries
Nonstandard Form (BCR 1991): at each scale j store the three blocks A_j (W_j to W_j), B_j (V_j to W_j) and C_j (W_j to V_j) of T in the pyramid decomposition plus the coarsest T_J, so that T = sum_j (A_j + B_j + C_j) in the telescoping sense; for CZ kernels the entries decay like (1 + |k - k'|)**(-(M + 1)) so each block is banded after thresholding
Sparsity Of The Nonstandard Form: O(N) nonzero entries for fixed eps (an a-priori band of width proportional to the number of vanishing moments at each scale, geometric sum over scales)
Fast Application Of Nonstandard Form: applying T to a vector in O(N) operations (one pyramid pass with banded blocks), O(N*log N) with the standard form, versus O(N**2) dense or O(N*log N) FFT/FMM-type methods for special kernels
Nonstandard Form Application Algorithm: decompose x by the pyramid, at each scale compute y_j^W = A_j*x_j^W + B_j*x_j^V and y_j^V = C_j*x_j^W (the coarse level also T_J*x_J^V), then reconstruct y by the inverse pyramid summing the scale contributions
Nonstandard Form Powers And Products: the product of two operators in nonstandard form is computed by block multiplication scale by scale; the commutator structure keeps sparsity, enabling O(N) matrix-matrix products for suitable operators (BCR)
Fast Wavelet Transform Of Operators Cost: forming the standard form of a dense N x N matrix by the 2D DWT costs about (8/3)*L*N**2 multiplications (2D count above), so the compression pays off if the matrix is applied many times
Matrix Exponentials And Functions In Nonstandard Form (Beylkin-Keiser-Vozovoi): functions of operators via repeated squaring or Taylor series in nonstandard form keep the O(N) sparsity as long as the product remains compressible

Connection Coefficients db3 First Derivative: for l = 1..4, Gamma^(1)_l = -272/365, 53/365, -16/1095, -1/2920 and Gamma^(1)_(-l) = -Gamma^(1)_l, Gamma^(1)_0 = 0 (computed from the eigenvalue system with rational recognition to 1e-9, residual 6e-16)
Standard Form Of An Operator (BCR 1991): the matrix of T in the orthonormal wavelet basis, with a wavelet of M vanishing moments and a Calderon-Zygmund kernel the entries within one scale decay like (1 + |k - k_prime|)**(-(M + 1)) and across scales faster as the scale gap grows
Wavelet Compression Of Integral Operators: boundary element matrices of kernels such as 1/|x - y| become matrices with only O(N) significant entries (up to a fixed accuracy) in a wavelet basis with enough vanishing moments (Dahmen-Prossdorf-Schneider 1993), at no loss of the asymptotic convergence order when the cut-off is chosen scale-dependently
BV Wavelet Link: in 1D the Besov space B**1_(1,1) is contained in the space of bounded variation, which in turn is contained in B**1_(1,inf) (Cohen-DeVore-Petrushev-Xu 1999)

==================== APPLICATIONS, CONDITIONING AND SOFTWARE-INDEPENDENT ALGORITHM DESCRIPTIONS ====================

Applications, Conditioning And Algorithm Descriptions:

Edge Detection By Wavelet Modulus Maxima (Mallat-Zhong 1992): with a wavelet psi = d(theta)/dx for a smoothing function theta the dyadic wavelet transform W_(2**j) f = 2**j*d/dx(f * theta_(2**j)); edges at scale 2**j are the local maxima of |W_(2**j) f| along the gradient direction, the multiscale analogue of the Canny detector
Canny Equivalence: the Canny edge detector is the modulus-maxima detection with theta a Gaussian (or its optimal approximation) at a single scale
Dyadic Wavelet Transform (Undecimated): the a trous transform at scales 2**j with filters H_j, G_j (zeros inserted) of a signal produces the redundant representation used by Mallat-Zhong; reconstruction by the synthesis filters K_j and the dual filter relation H(w)*conj(H~(w)) + G(w)*conj(G~(w)) = 1 for dual pairs
Change-Point Detection: detail coefficients of the MODWT at fine levels peak at jump times with magnitude proportional to the jump; thresholding at the universal threshold with MAD variance gives consistent location estimates up to the filter width
Wavelet Features For Classification: energies of the DWT subbands (relative wavelet energy, entropy) form low-dimensional shift-insensitive features; the MODWT wavelet variance per scale is the shift-invariant counterpart
Wavelet Scattering Transform (Mallat 2012): cascades of wavelet modulus operators |x * psi_lambda| followed by averaging phi_J give translation-invariant, deformation-stable features; first order coefficients S_1 x = |x * psi_lambda1| * phi_J, second order |||x * psi_lambda1| * psi_lambda2| * phi_J
Riesz Basis Condition Number: for a biorthogonal wavelet basis with Riesz bounds A, B the condition number of the transform matrix is sqrt(B/A) and is 1 exactly for orthonormal bases
Backward Stability Of The Orthogonal DWT: each level is an orthogonal map applied in floating point with error O(L*u) relative to the signal norm per level, so the J-level transform is backward stable with error growth at most linear in J; measured round-trip errors of forward followed by inverse DWT in double precision on N = 4096, J = 6 random signals: 1.3e-15 (db4), 1.3e-15 (db10), 2.2e-15 (sym8)
Floating-Point Versus Integer Lifting Exactness: integer-to-integer lifting is bit-exact on integers (reversible), floating-point lifting reproduces the input to about machine precision (6.7e-16 for the 9/7 on unit-amplitude signals)
Software-Independent Multilevel Layout: store the result as the list [a_J, d_J, d_(J-1), ..., d_1] (coarse to fine); the 2D version stores [LL_J, (H_J, V_J, D_J), ..., (H_1, V_1, D_1)] with per-level shapes recorded; the inverse consumes the list from coarse to fine with the matching extension mode
Software-Independent Orthogonal Filter Derivation: given scaling filter h, set g[k] = (-1)**k*h[L - 1 - k]; analysis filters are h and g (applied as correlations or time-reversed convolutions), synthesis filters are h and g used for upsampled sequences
Software-Independent Biorthogonal Filter Assembly: given the analysis lowpass h0 (sum 1) and synthesis lowpass g0 (sum 2) with half-band product, set h1[n] = (-1)**n*g0[n] and g1[n] = -(-1)**n*h0[n] (up to a common even shift and sign) and apply the 2-channel PR bank
Software-Independent Wavelet Packet Algorithm: build the tree level by level, node (j, n) from its parent by correlating with h (even child) or g (odd child) and keeping every second sample; best basis by comparing cost(parent) to the sum of the children's best costs bottom-up, O(N log N) with additive costs
Software-Independent SWT Algorithm: level j filters by inserting 2**(j - 1) - 1 zeros between taps, circular correlation over the full length n at each level (no decimation); inverse by averaging the two shifted decimated inverses or applying the dual filters
Software-Independent Lifting Algorithm: split into even and odd arrays; apply each step as array_a += c*(neighbour sums of array_b) with neighbour index mirrored or wrapped; the inverse applies the steps in reverse order with negated coefficients
Software-Independent Threshold Denoising Algorithm: (1) J-level DWT, (2) estimate sigma = median(|finest detail|)/0.6745, (3) threshold all detail coefficients with sigma*sqrt(2*log n) (or per-level SURE/BayesShrink) leaving the approximation untouched, (4) inverse DWT; with the SWT variant average over shifts implicitly
Software-Independent Compression Pipeline: (1) level shift, (2) component transform, (3) DWT per tile, (4) quantise subbands with step Delta_b, (5) bit-plane coding of code-blocks, (6) rate-distortion truncation, (7) packet assembly; decoding runs the same steps in reverse
Wavelet Transform Of Impulses And Steps (Haar S-Transform): the integer S-transform maps a unit impulse at an even position 2m to s = e_m (unit at m) and d = 0 with s_m = x_(2m) + floor(d_m/2) = 1, and at an odd position to d_m = 1, s_m = floor(1/2) = 0 (see the transform pair table)
Wavelet Transform Of Constants: a constant signal is mapped to zero detail coefficients away from the boundary by every filter pair with the highpass having at least one vanishing moment, and to a constant approximation scaled by 1 (sum h0 = 1 convention) or by sqrt(2) (orthonormal convention) per level
Wavelet Transform Of Linear Ramps: a linear ramp x[n] = n gives zero detail coefficients for filters with two or more vanishing moments (5/3, 9/7, db2 and above), while Haar (one moment) leaves constant details -1/sqrt(2) per pair

Software-Independent One-Level Analysis Algorithm: extend x by L - 1 samples at each end according to the extension mode, correlate with h and with g, keep every second output; the output length is floor((n + L - 1)/2) per channel (ceil(n/2) for periodization); the inverse upsamples, correlates with the synthesis filters and crops
Condition Number Of Finite Filter Bank Matrices: for an analysis matrix A with PR synthesis matrix S = A**(-1) one has cond(A) >= 1 with equality iff A is a scalar multiple of an orthogonal matrix (S proportional to A**T)

==================== JPEG 2000 SYNTAX FACTS, LIBRARY CONVENTIONS AND FAMILY OVERVIEW ====================

JPEG 2000 Codestream And File Format Facts:

Codestream Marker SOC: start of codestream, marker value 0xFF4F, first two bytes of every raw codestream
Codestream Marker SIZ: image and tile size, marker 0xFF51, immediately follows SOC and gives the reference grid size, tile size and per-component precision and subsampling
Codestream Marker COD: coding style default, marker 0xFF52, carries the number of decomposition levels, the code-block size exponents, the wavelet transform selector (0 = 9/7 irreversible, 1 = 5/3 reversible), the progression order and number of layers
Codestream Marker COC: coding style component, marker 0xFF53, overrides COD for one component
Codestream Marker QCD: quantisation default, marker 0xFF5C, signals no quantisation (reversible, exponents only), scalar derived or scalar expounded styles together with the guard-bit count
Codestream Marker QCC: quantisation component, marker 0xFF5D
Codestream Marker SOT: start of tile-part, marker 0xFF90; SOD start of data 0xFF93; EOC end of codestream 0xFFD9
JP2 File Signature Box: the 12-byte box 0x0000000C 6A502020 0D0A870A (length 12, type jP followed by the line-ending test bytes) opens every JP2 file, followed by the ftyp box
JP2 Box Structure: boxes of 4-byte length and 4-byte type (jp2h header with ihdr and colr, jp2c contiguous codestream); the length field 1 signals an 8-byte extended length
JPEG 2000 Parts: Part 1 core coding, Part 2 extensions (arbitrary wavelet filters, multi-component transforms, trellis-coded quantisation), Part 3 Motion JPEG 2000, Part 4 conformance, Part 5 reference software, Part 6 compound image format, Part 8 JPSEC security, Part 9 JPIP interactive protocol, Part 10 JP3D volumetric, Part 11 JPWL wireless, Part 12 ISO base media file format, Part 15 high-throughput JPEG 2000 (HTJ2K)
High-Throughput JPEG 2000 (Part 15): replaces the EBCOT bit-plane coder by a block coder with one cleanup pass plus optional refinement passes, much faster block coding with the same wavelet transform, quantisation and packet syntax
Wavelet Selector In COD: transformation value 0 selects the irreversible 9/7 filter and value 1 the reversible 5/3 filter; Part 2 adds arbitrary lifting-based filters signalled in the ATK marker segment
Number Of Decomposition Levels In COD: a one-byte field N_L between 0 and 32; the number of resolution levels is N_L + 1
Code-Block Size Signalling In COD: exponents xcb and ycb stored as value - 2 with xcb + ycb <= 12 and each between 2 and 10 (sizes 4 to 1024 with at most 4096 samples)
Progression Order Codes In COD: 0 LRCP, 1 RLCP, 2 RPCL, 3 PCRL, 4 CPRL
Quantisation Styles In QCD: style 0 no quantisation (reversible, 8-bit exponents with the exponent in the top 5 bits), style 1 scalar derived (one 16-bit exponent-mantissa pair), style 2 scalar expounded (one pair per subband)

Library Conventions (PyWavelets Documentation):

Wavelet Families Of The Library: haar, db, sym, coif, bior, rbio, dmey (discrete FIR approximation of Meyer), gaus, mexh, morl, cgau, shan, fbsp, cmor; the first seven are discrete (filter-bank) wavelets
Custom Filter Bank Order: a user-supplied filter bank is a list of four filters in the order [dec_lo, dec_hi, rec_lo, rec_hi] (decomposition lowpass and highpass, reconstruction lowpass and highpass)
Decomposition Versus Reconstruction Filters: for orthogonal wavelets the reconstruction filters are the time reversals of the decomposition filters; the library stores both explicitly
Signal Extension Mode Names: zero, constant, symmetric, reflect, periodic, smooth, antisymmetric, antireflect and periodization (the nine modes of the documentation)
DWT Length Of Output: for extension modes the one-level output has floor((n + L - 1)/2) coefficients per channel and for periodization ceil(n/2)
SWT Length Rule: a J-level stationary transform requires the length to be a multiple of 2**J (documented), maximum level equals the number of times the length is evenly divisible by two
Threshold Modes Of The Library: soft, hard, garrote (nonnegative garrote), greater, less; soft shrinks |x| >= t by t, hard keeps |x| >= t, garrote behaves like soft near the threshold and approaches hard for large values
Garrote Example From The Documentation: data (1, 1.5, 2, 2.5, 3, 3.5, 4) with threshold 2 gives (0, 0, 0, 0.9, 1.667, 2.357, 3.0), reproduced by x - t**2/x for |x| > t
Soft Example From The Documentation: the same data with soft thresholding at 2 gives (0, 0, 0, 0.5, 1.0, 1.5, 2.0); with hard thresholding (0, 0, 2.0, 2.5, 3.0, 3.5, 4.0) (values at |x| = t are kept by the library convention |x| >= t)
Threshold Convention At The Boundary: the library keeps values with |x| >= t whereas the strict-inequality form |x| > t in the rules above differs only on the set |x| = t (measure zero for continuous data)
Periodization And Odd Length: odd-length signals are extended by one sample before periodic wrap; the transform of an odd signal therefore has ceil(n/2) coefficients per channel and the inverse output may need cropping by one sample

Family Overview Table:

| family | properties |
|---|---|
| **Orthogonal families** | |
| Haar (db1) | 2 taps, 1 vanishing moment, discontinuous, symmetric (only symmetric orthogonal compactly supported wavelet), support [0, 1] |
| Daubechies db_p | 2p taps, p vanishing moments, extremal phase, orthogonal, support length 2p - 1, regularity growing about 0.2*p |
| Symlets sym_p | 2p taps, p vanishing moments, orthogonal, nearly linear phase (least asymmetric), same magnitude response as db_p |
| Coiflets coif_L | 6L taps, 2L vanishing moments, scaling function moments vanish up to order 2L - 1, near symmetric, interpolation-like scaling coefficients |
| Discrete Meyer dmey | 62 taps FIR approximation, nearly orthogonal, symmetric, fast frequency decay |
| Battle-Lemarie | orthonormalised B-spline wavelets, IIR (exponentially decaying), symmetric/antisymmetric, spline order m = 0 is Haar |
| **Biorthogonal families** | |
| bior Nr.Nd (spline) | symmetric, linear phase, synthesis lowpass B-spline of order Nr, analysis lowpass Nd zeros at pi, lengths Nr + 1 and Nd + 2*L - 1 with L = (Nr + Nd)/2 |
| rbio Nr.Nd | reverse biorthogonal: analysis and synthesis of bior swapped |
| CDF 5/3 (bior2.2) | 5 and 3 taps, integer lifting exists, JPEG 2000 reversible |
| CDF 9/7 (bior4.4) | 9 and 7 taps, 4 vanishing moments each side, JPEG 2000 irreversible, near orthogonal |
| **Redundant and other discrete systems** | |
| SWT/MODWT | undecimated orthogonal-wavelet frame, redundancy J + 1 in 1D, translation invariant |
| Dual-tree complex | two real trees, redundancy 2**d, approximately analytic, six orientations in 2D |
| Wavelet packets | full binary tree, A_J bases with A_(J+1) = A_J**2 + 1, best-basis adaptivity |
| Multiwavelets GHM | r = 2, symmetric orthogonal, support [0, 2], approximation order 2 |
| Curvelets, shearlets | tight frames of anisotropic elements, parabolic scaling, near-optimal for cartoon images |
| Contourlets | Laplacian pyramid plus directional filter bank, redundancy 4/3 |

==================== ADDITIONAL WAVELET COEFFICIENT FAMILIES: COIFLETS 4-5, SYMLET REVIEW, DISCRETE MEYER, BEYLKIN AND CDF-TYPE BIORTHOGONAL PAIRS ====================

Coiflets coif4 And coif5 (Computed In 60-Digit Arithmetic):

Coiflet coif4 Filter: N = 24 taps, centre index 8, scaling filter h = (0.000892313902537, -0.00162949242523, -0.00734616793627, 0.0160689471316, 0.0266823046696, -0.0812667102492, -0.0560773196036, 0.415308427001, 0.782238934424, 0.434386033114, -0.0666274723668, -0.096220424536, 0.0393344226056, 0.0250822533379, -0.0152117281877, -0.00565828380013, 0.00375143469715, 0.00126656107893, -0.000589020224633, -0.000259974337122, 6.23388543128e-05, 3.12298615992e-05, -3.25964794003e-06, -1.78499091449e-06) (sum = sqrt(2), centre-8 orientation of the coif1-coif3 table rows; the reversed sequence is the mirror-image solution)
Coiflet coif4 Verification: |sum h - sqrt(2)| below 1e-50, max orthonormality residual sum_n h_n*h_(n+2k) - delta_k below 3e-34 (k = 0..11), wavelet moments sum (-1)**n*n**j*h_n = 0 for j = 0..7 (relative residual of the highest order 1e-19), scaling moments sum (n - 8)**j*h_n = 0 for j = 1..7 (residual below 1e-30)
Coiflet coif4 Properties: 8 vanishing wavelet moments (first nonvanishing sum (-1)**n*n**8*h_n = 14815.2), 7 vanishing scaling moments about the centre, scaling-function mean mu_1 = sum k*h_k/sqrt(2) = 8 (checked to 1e-30), largest tap 0.782238934424 at index 8, support of phi and psi of length 23
Coiflet coif4 Tail Taps: first tap 0.000892314, last tap -1.78499e-06; |h| is below 1e-3 for 7 of the taps
Coiflet coif5 Filter: N = 30 taps, centre index 10, scaling filter h = (-0.000212081862067, 0.000358577741162, 0.00217829437785, -0.00415931262758, -0.0101315848469, 0.0234083221189, 0.0281697442705, -0.0919215880601, -0.0520466702536, 0.421571266731, 0.77429362286, 0.437982306659, -0.062037751575, -0.105563151307, 0.0412875304721, 0.0326747994671, -0.019758391601, -0.00915950733868, 0.00676152022062, 0.00243157544254, -0.00166162730393, -0.000637558926126, 0.000301857941668, 0.000140356328124, -4.12198619243e-05, -2.12702216725e-05, 3.70072771134e-06, 2.06122039858e-06, -1.6237995172e-07, -9.60401011277e-08) (sum = sqrt(2), centre-10 orientation of the coif1-coif3 table rows; the reversed sequence is the mirror-image solution)
Coiflet coif5 Verification: |sum h - sqrt(2)| below 1e-50, max orthonormality residual sum_n h_n*h_(n+2k) - delta_k below 1e-31 (k = 0..14), wavelet moments sum (-1)**n*n**j*h_n = 0 for j = 0..9 (relative residual of the highest order 8e-19), scaling moments sum (n - 10)**j*h_n = 0 for j = 1..9 (residual below 1e-30)
Coiflet coif5 Properties: 10 vanishing wavelet moments (first nonvanishing sum (-1)**n*n**10*h_n = 1.23245e+06), 9 vanishing scaling moments about the centre, scaling-function mean mu_1 = sum k*h_k/sqrt(2) = 10 (checked to 1e-30), largest tap 0.77429362286 at index 10, support of phi and psi of length 29
Coiflet coif5 Tail Taps: first tap -0.000212082, last tap -9.60401e-08; |h| is below 1e-3 for 11 of the taps
Coiflet Solve Procedure: unknowns h_0..h_(6L-1); equations sum h = sqrt(2), orthonormality for k = 0..3L-1, wavelet moments j = 1..2L-1, scaling moments j = 1..2L-1 about 2L (7L - 1 equations, 6L unknowns, rank deficient); initial guess a Hann-windowed half-band interpolation sinc(n - 2L over 2)/sqrt(2), Levenberg-Marquardt in double precision, then Gauss-Newton on the normal equations with ridge 1e-45 in 60-digit decimals
Coiflet Convergence Behaviour: because the Jacobian is rank deficient near the solution the high-precision Gauss-Newton converges only linearly (residual factor about 1/64 per three iterations, from 1e-5 to 1e-35 in about 12 rounds for coif3, coif4, coif5)
Coiflet coif3 Cross-Check: the same procedure reproduces the coif3 table row (18 taps) to 3e-12 maximal tap difference, so the coif4 and coif5 rows follow the identical selection (unimodal near-symmetric solution)
Coiflet Family Sizes: coif_L has 6L taps, 2L vanishing wavelet moments and 2L - 1 vanishing scaling moments: coif1 6 taps, coif2 12, coif3 18, coif4 24, coif5 30 taps, support lengths 5, 11, 17, 23, 29
Coiflet Almost-Interpolating Property: because the scaling moments about 2L vanish, sum_n phi(n + 2L)*f(n) reproduces sampled polynomials of degree below 2L up to an O(h**(2L)) error, so scaling coefficients of a smooth function are the samples f(2**(-J)*(k + 2L)) up to a relative error that shrinks with L

Symlet Review For p >= 6 Against Recomputed Spectral Factors:

Symlet Candidate Counts: the half-band polynomial roots form floor(p/2) conjugate-reciprocal groups, giving 2**floor(p/2) real minimum-asymmetry candidates: 8 for p = 6, 8 for p = 7, 16 for p = 8, 16 for p = 9, 32 for p = 10 (enumerated here)
Symlet sym6 Recomputed Filter: N = 12 taps, h = (0.015404109327, 0.00349071208422, -0.117990111149, -0.0483117425857, 0.491055941928, 0.787641141029, 0.337929421728, -0.0726375227864, -0.0210602925124, 0.0447249017708, 0.00176771186425, -0.00780070832503) (agrees with the existing sym6 row)
Symlet sym6 Recomputed Checks: |sum h - sqrt(2)| below 1e-50, orthonormality residual below 9e-37, vanishing moments j = 0..5 to a relative residual below 1e-16
Symlet sym7 Recomputed Filter: N = 14 taps, h = (0.00268181456826, -0.00104738488868, -0.0126363034032, 0.0305155131659, 0.0678926935012, -0.049552834937, 0.0174412550868, 0.536101917091, 0.767764317005, 0.288629631751, -0.140047240443, -0.107808237703, 0.00401024487152, 0.0102681767085) (DIFFERS from the existing sym7 row, which uses another spectral factor; this is the standard sym7 of the common libraries)
Symlet sym7 Recomputed Checks: |sum h - sqrt(2)| below 1e-50, orthonormality residual below 8e-37, vanishing moments j = 0..6 to a relative residual below 1e-16
Symlet sym8 Recomputed Filter: N = 16 taps, h = (0.00188995033277, -0.000302920514724, -0.0149522583371, 0.00380875201389, 0.0491371796737, -0.0272190299171, -0.0519458381079, 0.364441894836, 0.7771857517, 0.481359651259, -0.0612733590678, -0.143294238351, 0.00760748732498, 0.0316950878115, -0.0005421323318, -0.00338241595101) (agrees with the existing sym8 row)
Symlet sym8 Recomputed Checks: |sum h - sqrt(2)| below 1e-50, orthonormality residual below 9e-36, vanishing moments j = 0..7 to a relative residual below 1e-16
Symlet sym9 Recomputed Filter: N = 18 taps, h = (0.00106949003291, -0.00047315449868, -0.0102640640276, 0.0088592674934, 0.0620777893029, -0.0182337707794, -0.191550831297, 0.0352724880353, 0.617338449141, 0.717897082764, 0.238760914607, -0.0545689584308, 0.000583462746125, 0.0302248788583, -0.0115282102077, -0.0132719677818, 0.000619780888986, 0.00140091552591) (agrees with the existing sym9 row)
Symlet sym9 Recomputed Checks: |sum h - sqrt(2)| below 1e-50, orthonormality residual below 3e-35, vanishing moments j = 0..8 to a relative residual below 1e-16
Symlet sym10 Recomputed Filter: N = 20 taps, h = (0.000770159809114, 9.56326707229e-05, -0.00864129927702, -0.0014653825813, 0.0459272392311, 0.0116098939037, -0.159494278885, -0.0708805357832, 0.471690666938, 0.769510037021, 0.383826761067, -0.0355367404738, -0.0319900568824, 0.0499949720774, 0.00576491203358, -0.0203549398123, -0.000804358932016, 0.00459317358531, 5.70360836185e-05, -0.000459329421005) (DIFFERS from the existing sym10 row, which uses another spectral factor; this is the standard sym10 of the common libraries)
Symlet sym10 Recomputed Checks: |sum h - sqrt(2)| below 1e-50, orthonormality residual below 7e-35, vanishing moments j = 0..9 to a relative residual below 1e-16
Symlet Existing Rows Status: sym6, sym8 and sym9 rows reproduce the standard filters to the printed 12 digits; the sym7 and sym10 rows are valid orthogonal filters with p vanishing moments but belong to a different spectral factor than the standard symlets
Symlet Group-Delay Criterion Numbers: m0-power-weighted standard deviation of the group delay (samples) of the standard selection versus the minimum of the criterion: p = 6 0.1727 and 0.1727, p = 7 0.3406 and 0.1674, p = 8 0.232 and 0.232, p = 9 0.327 and 0.327, p = 10 0.2822 and 0.1568
Symlet Selection Remark: the standard symlets are the published least-asymmetric choice (phase-nonlinearity criterion, identified here by comparison with the standard library values to 5 digits); it coincides with the weighted group-delay minimum for p = 6, 8, 9 and not for p = 7 and p = 10 in this enumeration, so a symlet table must be identified by its selection criterion or by coefficients, not only by the order p
Symlet Orientation: the standard sym7 and sym10 sequences listed here start with the small tap 0.00268181456826 and 0.000770159809114 respectively; reversing a sequence gives the equally valid mirror filter with the same magnitude response

Discrete Meyer (dmey) Construction Notes:

Meyer Auxiliary Function: nu(x) = x**4*(35 - 84*x + 70*x**2 - 20*x**3) on [0,1], nu(0) = 0, nu(1) = 1, nu(x) + nu(1 - x) = 1 (maximal deviation 2e-14 on a 1001-point grid), C^3 at the end points
Meyer Scaling Spectrum: Phi(xi) = 1 for |xi| <= 2*pi/3, cos((pi/2)*nu(3*|xi|/(2*pi) - 1)) for 2*pi/3 <= |xi| <= 4*pi/3, 0 beyond; Phi(xi)**2 + Phi(xi - 2*pi)**2 = 1 on [2*pi/3, 4*pi/3] by the symmetry of nu
Meyer Lowpass Filter: m0(w) = sqrt(2)*Phi(2*w) on [-pi, pi], periodised with period 2*pi; |m0(w)|**2 + |m0(w + pi)|**2 = 2 exactly, equal to 1 on [-pi/3, pi/3] and 0 on [2*pi/3, pi] (band limited, infinitely many vanishing moments in the limit of the exact definition)
Meyer Filter Taps: h_n = (sqrt(2)/pi) * integral_0^(2*pi/3) Phi(2*w)*cos(n*w) dw, symmetric h_(-n) = h_n, centred on n = 0, with sum_n h_n = m0(0) = sqrt(2) and nonvanishing even taps h_(2k) (the filter is not zero at even lags, orthogonality holds only through the autocorrelation condition)
Meyer Computed Taps: from Simpson quadrature with 20000 panels h_0 = 0.7437504001, h_(+-1) = 0.4440946696, h_(+-2) = -0.0350482589, h_(+-3) = -0.1326965075, h_(+-10) = -1.104e-02, h_(+-30) = 6.188e-06
Meyer Truncation To 61 Taps: keeping n = -30..30 gives |sum h - sqrt(2)| = 4.9e-06, autocorrelation at even lags 2, 4, 6: 1.1e-09, 8.2e-10, 3.5e-09, worst even-lag autocorrelation 7.7e-06, discarded energy beyond |n| = 30 equal to 1.1e-09; the truncated filter is therefore only approximately orthogonal
Meyer Tail Decay: with the C^3 transition function nu above the measured end taps are h_(+-30) about 6e-6 and h_(+-40) about 3e-6 (slow algebraic decay), so a more regular nu or smoothing is needed for ends near 1e-12; the exact coefficient table of the library dmey filter is NOT reproduced here and no dmey table is given
Meyer Exactly Orthogonal Sampled Version: sampling m0 at M equally spaced frequencies (M = 64) and inverse DFT gives a periodic filter of M taps whose even-lag circular autocorrelation vanishes to 3.5e-15, because the power-complementarity identity holds exactly at the sampled points w and w + pi (M even); truncation to a short FIR filter destroys this exactness
Meyer Role: dmey is used for the DWT with a nearly band-limited, symmetric, very smooth scaling function (support not compact); fast-decaying but not finite impulse response in the exact definition

Beylkin Filter (Construction Rule Only, Coefficients Not Reproduced):

Beylkin Filter Defining Rule: orthogonal two-channel scaling filter with 18 taps designed for fast application of integral operators: the 9 orthonormality conditions, sum h = sqrt(2) and a reduced number of vanishing moments (fewer than the 9 of db9) leaving free parameters that are fixed to make the scaling function approximately interpolating (small first moments about a centre), so it behaves like an asymmetric near-coiflet
Beylkin Filter Status: the 18 coefficients were not reproduced because the extra design conditions of the original construction were not pinned down here; no numbers are given and db9 or coif3 (18 taps each) should not be substituted when Beylkin-specific operator compression constants are required
Beylkin Filter Verification Recipe: any candidate 18-tap filter must satisfy sum h = sqrt(2) and sum_n h_n*h_(n+2k) = delta_k (k = 0..8) to 1e-30 in extended precision, plus its stated vanishing moments, before being accepted

Biorthogonal bior5.5 And bior6.8 (Construction Rule Only, Coefficients Not Reproduced):

bior5.5 And bior6.8 Are Not Spline Pairs: the spline family of this catalogue (analysis factor ((1 + u)/2)**Nd times a Daubechies-type cofactor) would give 14 taps for the 5.5 pair and 2*L + Nd - 1 taps for 6.8 with L = (N + Nd)/2, which is longer than the nearly equal-length filters expected of bior5.5 and bior6.8, so these two pairs are taken to follow a different Cohen-Daubechies-Feauveau-type split of the half-band product (not verified here)
bior5.5 And bior6.8 Construction Rule: choose a half-band product P(z) = H0(z)*G0(z) of degree 4K - 2 containing ((1 + z)*(1 + 1/z)/4)**K times Q_K(y), y = (2 - z - 1/z)/4, split the symmetric root groups of Q_K between the two linear-phase factors so the filter lengths are nearly equal, normalise sum h0 = sqrt(2), and verify the half-band condition P(z) - P(-z) = 2*c*z**(-d) with d odd
bior5.5 And bior6.8 Status: the library coefficient tables for these two pairs were not reproduced (the assignment of root groups and the normalisation used by the library were not established), so no coefficients are listed; use the lifting or spectral-factorisation recipe with an explicit half-band check
bior5.5 And bior6.8 Verification Recipe: the pair is accepted only if the high-precision product H0*G0 has all odd-index coefficients zero except one, both filters are symmetric (whole or half sample), and the vanishing-moment counts match the name digits

==================== FALLBACK AND APPROXIMATION METHODS: DISCRETE WAVELET TRANSFORMS ====================

Diagnosis: Which Wavelet Method Applies When No Catalog Entry Matches:

Decision By Signal Class: piecewise smooth 1D data with few singularities use orthogonal db/sym with p vanishing moments (p = 2..4 for sharp edges, larger for smooth data); images for lossless coding use integer 5/3 (non-expansive, reversible), for lossy coding 9/7; data with oscillatory textures use wavelet packets or MDCT/Gabor; curve-like image singularities use curvelet/shearlet/contourlet (redundant) or bandelets (adaptive basis)
Decision By Required Properties: need orthogonality (energy preservation, white noise stays white) -> periodised orthogonal DWT; need symmetric filters and linear phase -> biorthogonal spline or CDF 9/7 with symmetric extension; need translation invariance -> SWT/MODWT or dual-tree; need integers -> lifting with rounding; need irregular grids -> second-generation lifting
Decision By Cost Budget: critically sampled DWT O(N), SWT O(N*J), dual-tree about 2**d times the DWT, curvelet and shearlet O(N**2 log N) for images, best basis O(N log N); memory 1 x, (J + 1) x, 2**d x respectively
Decision By Boundary: periodic data -> periodization; smooth non-periodic data -> antireflect/smooth or boundary wavelets; symmetric biorthogonal filters -> whole/half-sample symmetric extension with non-expansive output; do not use zero padding when boundary details matter
Failure Mode Of Short Orthogonal Filters: Haar and db2 create blocking and ringing in denoised or compressed output because of their poor frequency selectivity and low regularity (db2 Holder 0.55), hence longer sym or biorthogonal filters for images
Failure Mode Of Hard Thresholding: pseudo-Gibbs artefacts and discontinuous dependence on the data; remedy: cycle spinning or garrote/SCAD/firm rules
Failure Mode Of Universal Threshold: oversmoothing for large n (threshold sigma*sqrt(2 log n) grows); remedy: SURE, BayesShrink or block/neighbour thresholding which adapt the threshold to the subband
Failure Mode Of SURE For Sparse Coefficients: the SURE estimate has large variance when almost all coefficients are noise; the hybrid rule of SureShrink falls back on the universal threshold when sum(x**2 - 1)/d <= (log2 d)**(3/2)/sqrt(d)
Failure Mode Of DWT Shift Variance: a single-sample shift of the input changes the coefficient magnitudes strongly (energy moves between levels); remedy: SWT, dual-tree or cycle spinning at the price of redundancy
Failure Mode Of Spectral Factorisation By Root Finding: for large vanishing-moment counts the roots of the half-band polynomial cluster and double-precision root finders lose accuracy; remedy: cepstral factorisation or high-precision Newton polishing (next chapters)

Spectral Factorisation, High-Precision Filter Construction And Certification:

Cepstral Factorisation Check: the minimum-phase factor L of P_p(sin(w/2)**2) computed with M = 1024 samples (naive DFT) multiplied by (1 + z**(-1))**p and normalised to sum sqrt(2) reproduces the extremal-phase db_p to 5.6e-17 (p = 2), 2.2e-16 (p = 4) and 4.3e-16 (p = 6)
Why The Factor (1 + z) Is Separated: P_p(y) >= 1 on y in [0, 1] so log P_p is smooth and the cepstrum decays geometrically, while the full half-band polynomial vanishes at w = pi and has a logarithmic singularity there
Newton Polishing In Extended Precision: solve sum h = sqrt(2), the p orthogonality equations and the p - 1 moment equations sum (-1)**k*k**l*h_k = 0 (l = 1..p-1) by Gauss-Newton in 60-digit decimal arithmetic starting from the double-precision spectral factor; quadratic convergence in 4 to 6 iterations; the double-precision filters from root finding changed by up to 7.4e-12 (db3) and 4.5e-12 (sym10) after polishing, residuals below 1e-29 afterwards (measured)
Conditioning Of The Moment Equations: the Vandermonde-like moment equations sum (-1)**k*k**l*h_k = 0 are badly scaled for N = 2p > 20 (entries up to (2p)**p); use scaled indices k/N or the equivalent root-based form before polishing
Lattice (Givens) Parametrisation Of Orthogonal Banks: E(z) = R(theta_(K-1))*Lambda(z)*R(theta_(K-2))*...*Lambda(z)*R(theta_0) applied to (1, 0)**T with R(theta) = [[cos, -sin], [sin, cos]] and Lambda(z) = diag(1, z**(-1)) gives every real orthogonal lowpass of length 2*K; h[2n] and h[2n+1] are the coefficients of the two components; round-trip from the filter to the angles and back is exact to 1e-14 (db1..db6, sym4)
Lattice Angle Sum Rule: sum_k theta_k = pi/4 (mod pi) is equivalent to sum h = sqrt(2) (lowpass DC gain, verified for db1..db6: sums pi/4; sym4 gives 9*pi/4)
Lattice Peeling Algorithm: the last angle follows from the highest-degree coefficients (a_(K-1), b_(K-1)) = c*(-sin theta, cos theta), theta_(K-1) = atan2(-a_(K-1), b_(K-1)); undo R and the delay on the second component and repeat; cost O(K**2)
Lattice Angles Of Daubechies Filters: see the table below; db2 has angles (-pi/12, pi/3) after reduction mod pi, and the angles are not unique (mod pi each, plus the trivial symmetry of the mirrored filter)
Vanishing Moments As Angle Constraints: p vanishing moments at pi impose p - 1 nonlinear equations on the K = N/2 angles (the zero at pi of order p reduces to p equations with one equal to the sum rule); the remaining K - p angles are free parameters (for N = 2p all are fixed: the Daubechies solution)
Learned Orthogonal Filter Banks: parametrise by the K lattice angles, minimise a task loss (sparsity of coefficients, entropy, coding gain) by gradient descent with the exact gradient d h/d theta from the lattice recursion; orthogonality and PR hold at every iterate (no penalty needed); add the vanishing moment constraints by projection or Lagrangian
Constructive Existence Check Of A Biorthogonal Pair: verify the half-band condition exactly in rational arithmetic (even-offset taps of the product vanish except the centre) before accepting any factorisation of a half-band polynomial; the twelve spline pairs of this catalog pass with Fraction arithmetic

Adaptive, Nonlinear And Integer Lifting:

Adaptive Prediction Lifting (Claypoole-Davis-Sweldens-Baraniuk 2003): choose per sample between a linear and a higher-order predictor (or a median/min based nonlinear one) using only the even samples (or only already decoded data) so that the decoder can repeat the decision; the transform is invertible for any decision rule that depends only on the unmodified channel
Invertibility Principle For Nonlinear Lifting: a lifting step x_a += f(x_b) is invertible for any (even nonlinear, data-dependent) function f of the other channel, since the inverse x_a -= f(x_b) sees the same x_b; decisions may therefore depend on x_b and on side information but never on x_a
Adaptive Update Lifting (Piella-Heijmans 2002): the update weights depend on a decision map computed from the detail channel (for example the gradient energy) so that edges are not smeared in the lowpass band; the inverse recomputes the decision from d, which is unchanged by the update
Median And Morphological Lifting: replace the linear predictor by a median of neighbouring even samples or a max/min pair (Heijmans-Goutsias 2000): nonlinear multiresolution with exact PR, no linear vanishing moments but robust to impulsive noise
Edge-Adaptive Boundary Handling: choose between symmetric and antisymmetric extension per boundary by comparing prediction errors, signalled as a flag (does not alter PR when the decoder reads the flag)
Rounding Within Lifting For Lossless Coding: the rounding operation inside every step must be the same in forward and inverse; for steps with symmetric predictors use floor(x + 1/2) consistently; the S-transform is the minimal example (d = o - e, s = e + floor(d/2))
Integer-To-Integer Rotations: a plane rotation as three shears with rounding (x += round(tan(t/2)*y); y += round(sin(t)*x); x += round(tan(t/2)*y)) is exactly reversible (verified algebraically), the basis for reversible orthogonal wavelet implementations (reversible db2 via D4 lifting with rounding)

Wavelet-Domain Sparse Inversion:

Synthesis-Form l1 Problem: min_c (1/2)*||y - A*W**T*c||**2 + lambda*||c||_1 for an orthonormal wavelet synthesis W**T; ISTA step c <- soft(c - (1/L)*W*A**T*(A*W**T*c - y), lambda/L) with L >= ||A||**2 (measured ||A||**2 = 5.64 by power iteration in the test)
ISTA Convergence: F(c_k) - F* <= L*||c_0 - c*||**2/(2*k), i.e. O(1/k) (Beck-Teboulle 2009); the step 1/L is safe, line search or backtracking can enlarge it
FISTA Momentum: t_(k+1) = (1 + sqrt(1 + 4*t_k**2))/2, z_(k+1) = c_(k+1) + ((t_k - 1)/t_(k+1))*(c_(k+1) - c_k), gradient step evaluated at z; F(c_k) - F* <= 2*L*||c_0 - c*||**2/(k + 1)**2 (O(1/k**2)); measured objective gap on a 32 x 64 random test after 20 and 60 iterations: ISTA 1.3e-1 and 8.3e-2, FISTA 8.1e-2 and 4.0e-3
Adaptive Restart (O'Donoghue-Candes): reset the momentum t_k = 1 when F(c_(k+1)) > F(c_k) (function restart) or when the gradient mapping direction opposes the momentum, restoring monotone behaviour and linear rates on locally strongly convex problems
SpaRSA (Wright-Nowak-Figueiredo 2009): replace 1/L by a Barzilai-Borwein step (s**T*s)/(s**T*r) with s = c_k - c_(k-1) and r = grad_k - grad_(k-1) accepted with a nonmonotone safeguard; often much faster than the constant step
Approximate Message Passing (Donoho-Maleki-Montanari 2009): for A with iid Gaussian entries c_(k+1) = eta(c_k + A**T*r_k; theta_k), r_k = y - A*c_k + (1/delta)*r_(k-1)*<eta'(c_(k-1) + A**T*r_(k-1))> with the Onsager correction term; state evolution predicts the error; fails (diverges) for structured or ill-conditioned A without damping
Warm Start And Continuation: solve for a decreasing sequence lambda_0 > lambda_1 > ... (geometric factor 0.5 to 0.9) starting from lambda_0 = ||W*A**T*y||_inf (above which the solution is zero), warm-starting each solve; reduces the iteration count by an order of magnitude for small final lambda
Analysis-Form Problem For Frames: min_x (1/2)*||y - A*x||**2 + lambda*||W*x||_1 with W a redundant transform (SWT, dual-tree, curvelet): the proximal operator of ||W*x||_1 is not soft thresholding (unless W is orthogonal); solve by ADMM (SALSA, Afonso-Bioucas-Dias-Figueiredo 2011: the x-update is a linear solve with closed form for Parseval frames) or by Chambolle-Pock primal-dual iterations with step sizes tau*sigma*||W||**2 < 1 (||W|| = 1 for a Parseval frame)
Chambolle-Pock For Wavelet Analysis Prior: x_(k+1) = prox_(tau*f)(x_k - tau*W**T*u_k), u_(k+1) = clip(u_k + sigma*W*(2*x_(k+1) - x_k), lambda) (projection onto the l-infinity ball of radius lambda), convergence for tau*sigma*||W||**2 < 1, O(1/k) ergodic gap
Iterative Hard Thresholding And Greedy Methods: IHT c <- H_s(c + mu*A**T*(y - A*c)) with step mu < 1/||A||**2 under RIP, OMP and CoSaMP as non-convex alternatives for exactly sparse wavelet coefficients; no convexity guarantee outside RIP regimes
Monte Carlo SURE For Black-Box Denoisers (Ramani-Blu-Unser 2008): estimate the divergence of any denoiser h by (1/eps)*b**T*(h(x + eps*b) - h(x)) with b ~ N(0, I) and eps about 1e-3*sigma; unbiased as eps -> 0 (measured on a soft-threshold at d = 400: 109.1 versus exact 108, probe standard deviation 13.4 for one probe)
SURE-LET (Blu-Luisier 2007): write the denoiser as a linear combination of K fixed thresholding functions h = sum_k a_k*h_k(x); SURE is quadratic in a = (a_1..a_K) so the optimal weights solve a K x K linear system; no gradient search over thresholds
Empirical Bayes Thresholding (Johnstone-Silverman 2005, EBayesThresh): prior (1 - w)*delta_0 + w*Laplace(a) per level, hyperparameters (w, a) by marginal maximum likelihood, posterior median as the estimate (a thresholding rule with level-adaptive threshold); robust for sparse levels
Noise Level Estimation For Images (Immerkaer 1996): sigma_hat = sqrt(pi/2)*(1/(6*(W - 2)*(H - 2)))*sum |I convolved with N| with the 3 x 3 mask N = [[1, -2, 1], [-2, 4, -2], [1, -2, 1]] (cancels planar structure); a fast alternative to the wavelet MAD

Irregular Grids, Second-Generation, Spherical And Graph Wavelets:

Lifting On Irregular Samples (Sweldens): predict d_i = x_i - sum_j w_(ij)*x_j where the weights w_(ij) are the Lagrange interpolation weights of the actual neighbouring positions t_j evaluated at t_i (exact for polynomials of degree < number of neighbours); update weights from the requirement that sum of s_i*(cell length) preserves the integral; invertible for any positions
Lagrange Weights For Irregular Predict: w_j = prod_(m != j) (t_i - t_m)/(t_j - t_m) over the chosen neighbours t_j; for equispaced neighbours these reduce to the Deslauriers-Dubuc weights listed in the lifting part
Boundary-Adapted Wavelets On The Interval (Cohen-Daubechies-Vial 1993): orthonormal wavelets on [0, 1] with p vanishing moments built from interior filters plus p boundary scaling functions at each end obtained by orthonormalising truncated polynomial-reproducing combinations; the number of scaling functions at level j is 2**j and the coarsest level must be large enough that the two boundary layers do not overlap (2**j >= 2*p)
Periodic Folding Versus Boundary Wavelets: periodization introduces a jump at the ends of non-periodic data (boundary coefficients of size comparable to the jump), boundary wavelets keep p vanishing moments up to the boundary and give no boundary artefacts for smooth data
Spherical Second-Generation Wavelets (Schroder-Sweldens 1995): lifting on a hierarchy of triangulations of the sphere (subdividing each triangle into four) with predict from the parent vertices and update preserving the mean; O(N) transform, no translation invariance; see the graph-signal catalog for the spectral counterparts
Spectral Graph Wavelets (Hammond-Vandergheynst-Gribonval 2011): W_f(s, n) = sum_l g(s*lambda_l)*chi_l(n)*<chi_l, f> computed without diagonalisation by an order-K Chebyshev polynomial approximation of g(s*lambda), cost O(K*|E|) per scale; the frame bounds follow from sum_s g(s*lambda)**2 (see the graph-signal catalog)

Fast Implementation And Error-Control Practices:

Vectorised Lifting: deinterleave once, perform each step as a stride-1 axpy on whole arrays (SIMD friendly), mirror the boundary samples by two scalar fixes; the 9/7 has dependency depth 4 but each step is embarrassingly parallel
Rounding-Error Check By Round Trip: run forward then inverse on random data and report max error divided by the data norm times machine epsilon times level count; double precision orthogonal DWT shows about 1.3e-15 to 2.2e-15 for N = 4096, J = 6 (measured db4, db10, sym8)
Orthogonality Defect Diagnostic: compute W*W**T - I in exact or high-precision arithmetic for a candidate orthogonal bank (max entry below 1e-15 in double for the table filters); a defect above 1e-8 flags a non-orthogonal truncation such as the 62-tap discrete Meyer filter
Error Control Of Thresholded Reconstruction: with orthonormal W the signal-domain squared error equals the squared sum of discarded and perturbed coefficients exactly, so a truncation error budget eps**2 is met by keeping the largest coefficients until the discarded energy falls below eps**2 (optimal for the given budget)

Cepstral (Kolmogorov) Spectral Factorisation Algorithm: for a strictly positive trigonometric polynomial P compute the real cepstrum c_n = (1/M)*sum_t log(sqrt(P(w_t)))*cos(n*w_t) on an M-point grid, form the causal cepstrum (c_0, 2*c_1, 2*c_2, ...) and exponentiate it by the series recursion l[n] = sum_(k=1..n) (k/n)*ccausal_k*l[n - k]; cost O(M log M) with an FFT, accuracy set by the time aliasing of the cepstrum (geometric in M for a polynomial with roots away from the circle); yields the minimum-phase factor
Learned Biorthogonal Banks By Lifting Parameters: parametrise the bank by lifting filters (P, U) so that PR holds for every parameter value; vanishing moments are linear constraints on the predict weights (reproduction of polynomials) and can be imposed by an affine parametrisation
Coding Gain As Learning Objective: for a Gaussian autoregressive source the transform coding gain is the ratio of the arithmetic to the geometric mean of the subband variances (weighted by sample counts); optimising it over lattice angles drives the bank toward the Karhunen-Loeve transform of the source at that size
Multiplierless 9/7 Lifting: replace alpha, beta, gamma, delta by dyadic rationals a/2**k so that each step is shifts and adds; PR persists exactly (the structure is kept), the frequency response and the cancellation of the highpass DC gain degrade with the constants unless they satisfy the corresponding relation
Cross-Validation Threshold Selection (Nason 1996): split the data into even and odd samples, denoise one half, predict the other by interpolation, choose the threshold minimising the prediction error and rescale it for the full sample size
Line-Based Wavelet Transform (Chrysafis-Ortega 1998): process the image row by row keeping only about L lines per level in memory, identical output with memory proportional to the image width rather than the image size
Randomised Cycle Spinning Statement: averaging the denoiser over S randomly chosen circular shifts gives an unbiased estimate of the full-shift average whose variance falls like 1/S
Interval Arithmetic For Lifting: with outward rounding each lifting step contributes a rounding enclosure of relative width u, so the reconstruction error is enclosed rigorously by about (number of steps)*J*u*max|x| for floating-point lifting; integer lifting needs no enclosure
Diffusion Wavelets (Coifman-Maggioni 2006): multiscale analysis from dyadic powers T**(2**j) of a diffusion operator with compression of the numerical range at each level by a rank-revealing QR to precision epsilon
Needlets (Narcowich-Petrushev-Ward 2006): localised tight frame on the sphere built from spherical harmonics with a compactly supported window b(l/B**j) and cubature points, with localisation faster than any inverse polynomial
Spectral Graph Frame Bounds: the spectral graph wavelet frame has bounds A = min over lambda of sum_s g(s*lambda)**2 and B = max over lambda of the same sum (Hammond-Vandergheynst-Gribonval 2011)

Lattice Angles Of The Daubechies Filters (Computed By Peeling):

| name | statement |
|---|---|
| **Lattice angles** | |
| db2 | lattice angles theta_0..theta_1 reduced mod pi to (-pi/2, pi/2], in units of pi: (-0.083333, 0.333333); sum = 0.250000*pi mod 1 |
| db3 | lattice angles theta_0..theta_2 reduced mod pi to (-pi/2, pi/2], in units of pi: (0.033581, -0.159104, 0.375524); sum = 0.250000*pi mod 1 |
| db4 | lattice angles theta_0..theta_3 reduced mod pi to (-pi/2, pi/2], in units of pi: (-0.014632, 0.080757, -0.216887, 0.400762); sum = 0.250000*pi mod 1 |
| db5 | lattice angles theta_0..theta_4 reduced mod pi to (-pi/2, pi/2], in units of pi: (0.006631, -0.042146, 0.127873, -0.259858, 0.417500); sum = 0.250000*pi mod 1 |
| db6 | lattice angles theta_0..theta_5 reduced mod pi to (-pi/2, pi/2], in units of pi: (-0.003074, 0.022245, -0.075883, 0.169580, -0.292268, 0.429400); sum = 0.250000*pi mod 1 |
