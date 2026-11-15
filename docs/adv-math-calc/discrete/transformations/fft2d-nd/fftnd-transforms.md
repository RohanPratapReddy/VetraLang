Scope: Exhaustive catalog of the multidimensional discrete Fourier transform on finite arrays: the 2D DFT/FFT2 and inverse IFFT2, the 3D FFT3/IFFT3 and the n-dimensional DFT/FFTn/IFFTn with every normalisation, sign, index and library convention; separability and tensor-product (Kronecker, vec) structure; row-column, vector-radix, polynomial-transform (Nussbaumer), Good-Thomas and Cooley-Tukey index-mapping algorithms with verified operation counts; the full 2D/3D/nD property table (shift, modulation, scaling, reflection, transposition, rotation by 90/180/270 degrees versus rotation of continuous images, Parseval, circular convolution and correlation theorems, differences, Hermitian symmetry, half-plane and real-input storage, packing, fftshift for even and odd sizes); DFT pairs for standard 2D and 3D signals and kernels (box, Gaussian, Laplacian, Sobel, Prewitt, unsharp, motion and defocus blur) with exact discrete frequency responses; 2D windows; polar and log-polar representations and the Fourier-Mellin method; phase correlation with exact peak statements and subpixel estimators; frequency-domain filtering, deconvolution and regularisation; registration and block matching; 2D sampling, lattices (rectangular, quincunx, hexagonal) and lattice DFTs; finite Radon and Fourier-slice theorem; 3D and nD data layout, strides, slab and pencil decompositions, memory formulas; nD DFT over finite abelian groups; numerical error; padding, boundary artifacts and the periodic-plus-smooth decomposition; and a closing part of advanced fallback and approximation methods (NUFFT, sparse and pruned FFT, low-rank and tensor-train transforms, sketching, FFT-accelerated solvers, huge-kernel convolution). 1D facts are in the DFT catalog (T01), 1D algorithms in the FFT-algorithms catalog (T02), real trigonometric transforms in T06, Radon in T12, convolution algorithms in T14.

==================== DEFINITIONS OF THE 2D, 3D AND ND DFT ====================

Two-Dimensional DFT and Inverse:

2D DFT (engineering sign, unnormalised): X[k,l] -> sum_(m=0..M-1) sum_(n=0..N-1) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)), k = 0..M-1, l = 0..N-1 (x an MxN complex array, M and N >= 1)
2D inverse DFT (1/(MN) scaled): x[m,n] -> (1/(M*N))*sum_(k=0..M-1) sum_(l=0..N-1) X[k,l]*e**(2*pi*i*(m*k/M + n*l/N)), m = 0..M-1, n = 0..N-1
Unitary 2D DFT: X_u[k,l] -> (1/sqrt(M*N))*sum_(m,n) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)) with inverse x[m,n] = (1/sqrt(M*N))*sum_(k,l) X_u[k,l]*e**(2*pi*i*(m*k/M + n*l/N))
Scale-pair freedom: any forward scale a and inverse scale b with a*b = 1/(M*N) give a valid 2D pair (a = 1 engineering, a = 1/sqrt(M*N) unitary, a = 1/(M*N) statistics style)
2D DFT with twiddles: X[k,l] -> sum_(m,n) x[m,n]*W_M**(m*k)*W_N**(n*l) with W_M = e**(-2*pi*i/M) and W_N = e**(-2*pi*i/N)
Positive-exponent 2D forward transform: X_+[k,l] -> sum_(m,n) x[m,n]*e**(+2*pi*i*(m*k/M + n*l/N)) = X[-k mod M, -l mod N] = M*N*IDFT2(x)[k,l]
Axis naming: the first index m (row index, vertical, axis 0) pairs with M and k; the second index n (column index, horizontal, axis 1) pairs with N and l; the array is stored row-major in C and NumPy, column-major in Fortran and MATLAB
Frequency of bin (k,l): (omega_1, omega_2) -> (2*pi*k/M, 2*pi*l/N) rad/sample, bins k and k - M (and l and l - N) coincide; in cycles per pixel (k/M, l/N)
Physical frequency of bin (k,l): (f_1, f_2) -> (k/(M*dy), l/(N*dx)) for sample spacings dy along axis 0 and dx along axis 1; bin spacing 1/(M*dy) and 1/(N*dx)
Index domain: x and X are functions on the finite group Z_M x Z_N, extended periodically x[m+M,n] = x[m,n+N] = x[m,n], X likewise
Total size and 2D DFT as a linear map: the DFT is the linear operator F_(MxN) on C**(M*N) with matrix F_M kron F_N for row-major vectorisation, unitary after the factor 1/sqrt(M*N)
2D DFT of a 1xN array: X[0,l] -> 1D DFT of length N of that row; a Mx1 array reduces to the 1D DFT of the column; an 1x1 array is its own transform
2D DFT of a 2x2 array [[a,b],[c,d]]: [[a+b+c+d, a-b+c-d],[a+b-c-d, a-b-c+d]] (the 2x2 Hadamard transform, F_2 kron F_2 = H_4 with Sylvester ordering)
DC bin: X[0,0] -> sum_(m,n) x[m,n] = M*N*mean(x)
Corner relation: sum_(k,l) X[k,l] -> M*N*x[0,0], and more generally sum_(k,l) X[k,l]*W_M**(-m0*k)*W_N**(-n0*l) = M*N*x[m0,n0]
Centred 2D DFT: X_c[k,l] -> sum_(m=-M/2..M/2-1) sum_(n=-N/2..N/2-1) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)) with k in -M/2..M/2-1, l in -N/2..N/2-1 (M and N even), the index set of fftshift
Half-sample (pixel-centre) 2D DFT: Y[k,l] -> sum_(m,n) x[m,n]*e**(-2*pi*i*((m+1/2)*k/M + (n+1/2)*l/N)) = e**(-i*pi*(k/M + l/N))*X[k,l]
Origin-at-centre indexing for odd sizes: for M = 2P+1 and N = 2Q+1 the symmetric index range m in -P..P, n in -Q..Q has DC at the exact centre and fftshift/ifftshift put it at index (P,Q)
Transform of an image of different aspect: the DFT does not require M = N; square arrays are needed only for the transposition, rotation and F**4 properties below
Finite-group view: the 2D DFT is the Fourier transform of the abelian group Z_M x Z_N with characters chi_(k,l)(m,n) = e**(2*pi*i*(m*k/M + n*l/N))
Operator identity: F_(MxN)**2 = M*N*R with R the reflection x[m,n] -> x[-m mod M, -n mod N]; F_(MxN)**4 = (M*N)**2 * I

Three-Dimensional DFT and Inverse:

3D DFT (engineering sign): X[k,l,j] -> sum_(a=0..A-1) sum_(b=0..B-1) sum_(c=0..C-1) x[a,b,c]*e**(-2*pi*i*(a*k/A + b*l/B + c*j/C)) for an AxBxC array
3D inverse DFT: x[a,b,c] -> (1/(A*B*C))*sum_(k,l,j) X[k,l,j]*e**(2*pi*i*(a*k/A + b*l/B + c*j/C))
Unitary 3D DFT: scale (A*B*C)**(-1/2) in both directions
3D DFT as Kronecker product: for row-major vectorisation (last axis fastest) vec(X) = (F_A kron F_B kron F_C) vec(x)
3D DC bin: X[0,0,0] -> sum of all voxels = A*B*C*mean(x)
Axis order in volumes: arrays are commonly (z,y,x) for NumPy/C order or (x,y,z) for Fortran/MATLAB order; the DFT is invariant to the naming but the index-to-frequency pairing must follow the storage axes
Frequency of voxel bin (k,l,j): (2*pi*k/A, 2*pi*l/B, 2*pi*j/C) rad/sample; Nyquist planes exist for each even axis length
3D Hermitian symmetry for real volumes: X[k,l,j] -> conj(X[-k mod A, -l mod B, -j mod C]); independent real degrees of freedom A*B*C
3D fftshift: roll each axis by floor(size/2); ifftshift rolls by -floor(size/2); applies independently per axis

N-Dimensional DFT and Inverse:

nD DFT: X[k_1..k_d] -> sum_(n_1=0..N_1-1) ... sum_(n_d=0..N_d-1) x[n_1..n_d]*exp(-2*pi*i*sum_(r=1..d) n_r*k_r/N_r), shape (N_1,...,N_d), total size N = N_1*...*N_d
nD inverse DFT: x[n] -> (1/N)*sum_k X[k]*exp(2*pi*i*sum_(r=1..d) n_r*k_r/N_r) with N = prod_(r) N_r
Compact vector notation: X[k] = sum_n x[n]*e**(-2*pi*i*<n/N, k>) with the pairing <n/N,k> = sum_r n_r*k_r/N_r (division componentwise)
nD unitary DFT: scale N**(-1/2) both ways; nD DFT is unitary exactly when this scale is used and then ||X||_2 = ||x||_2
nD DFT as Kronecker product: vec(X) = (F_(N_1) kron F_(N_2) kron ... kron F_(N_d)) vec(x) for row-major order (last index fastest)
nD DFT over any subset of axes: transforming only a subset S of the axes (a partial nD DFT, as numpy.fft.fftn with axes=S) equals the Kronecker product with identity factors on the other axes
Total DC and corner identities: X[0..0] = sum_n x[n] and sum_k X[k] = N*x[0..0] for every d
Dimension 1 and degenerate axes: an axis of length 1 contributes the identity (its F_1 = [1]), so a shape (N_1,1,N_3) array has the same DFT as the (N_1,N_3) array
Numbers of bins and frequencies: the DFT of a d-dimensional array of shape (N_1..N_d) has N_1*...*N_d complex bins; bin k_r on axis r corresponds to cycles per sample k_r/N_r
Fully real array: Hermitian symmetry X[k] = conj(X[-k mod N]) (componentwise negation modulo the axis lengths) in every dimension d
nD fftshift: np.fft.fftshift(x, axes=None) shifts every axis by floor(N_r/2); with axes=S only the listed axes
Transform over a tensor-product index structure: any array with a product index set (voxels, space-time, parameter grids) admits the nD DFT, with each axis transformed independently

Inverse Transforms IFFT2, IFFT3 and IFFTn:

IFFT2 via forward FFT2: IDFT2(X) = conj(DFT2(conj(X)))/(M*N)
IFFT2 via reflection: IDFT2(X)[m,n] = DFT2(X)[-m mod M, -n mod N]/(M*N), the forward algorithm on index-reversed output
IFFT2 via swap of real and imaginary parts: IDFT2(X) = swap(DFT2(swap(X)))/(M*N) where swap(z) = i*conj(z) (exchanges real and imaginary parts)
IFFT3 and IFFTn via the same three identities with N = A*B*C or N = prod_r N_r in the scale
Inverse of the Kronecker form: (F_M kron F_N)**(-1) = (1/(M*N))*(conj(F_M) kron conj(F_N)) = (F_M**(-1)) kron (F_N**(-1))
Inversion theorem (nD): IDFT_nD(DFT_nD(x)) = x for every shape; proof by the orthogonality sum_(k=0..N_r-1) e**(2*pi*i*k*(n-n')/N_r) = N_r*delta[n-n' mod N_r] applied on each axis
Round trip scaling: an unnormalised forward followed by an unnormalised backward transform multiplies the data by N = prod_r N_r (FFTW, cuFFT, MKL defaults)
Rounding of the round trip: ifft2(fft2(x)) returns x up to a few times eps*sqrt(log2(MN)) relative rms error in IEEE arithmetic; the result of a real input has a spurious imaginary part of the same size
Inverse of a half-spectrum: irfft2 and irfftn rebuild the full Hermitian spectrum from the stored half-plane and return a real array; the output shape of the last axis must be passed when it is odd

Library and Software Conventions:

NumPy 2D: numpy.fft.fft2(a, s=None, axes=(-2,-1), norm=None) is the 2D DFT over the last two axes, ifft2 carries 1/(M*N) by default, s zero-pads or crops each transformed axis
NumPy nD: numpy.fft.fftn(a, s=None, axes=None, norm=None) transforms all axes (or the last len(s) axes if s is given and axes is None); ifftn carries 1/N
NumPy real nD: rfft2 and rfftn apply a real-input FFT on the last transformed axis and complex FFTs on the others, returning shape (..., N_last//2 + 1); irfftn(a, s) needs s to fix an odd last length (default 2*(m-1))
SciPy Hermitian nD: scipy.fft.hfft2, hfftn, ihfft2 and ihfftn are the multidimensional analogues of hfft and ihfft (NumPy provides only the 1D hfft and ihfft)
NumPy normalisation: norm = "backward" (default), "ortho" (1/sqrt(N) both ways, unitary) or "forward" (1/N on the forward transform), N the product of the transformed lengths
SciPy: scipy.fft.fft2, fftn, ifft2, ifftn, rfft2, rfftn, irfft2, irfftn mirror NumPy with extra arguments workers (parallel threads), overwrite_x and plan cache; next_fast_len(n, real=False) returns the next length with only the prime factors fast in the backend (2, 3, 5, 7, 11 for complex, 2, 3, 5 for real)
MATLAB 2D: fft2(X) equals fft(fft(X).').' (columns then rows) and ifft2 includes 1/(M*N); fft2(X,m,n) zero-pads or crops; fftn(X) and ifftn(X) act on all dimensions; ifft2(...,'symmetric') forces a real result
MATLAB shifts: fftshift(X) shifts every dimension by floor(size/2), ifftshift by -floor(size/2) (the same convention as NumPy), fftshift(X,dim) one dimension
Julia: AbstractFFTs fft(A) transforms all dimensions, fft(A, dims) a subset, ifft includes 1/length, bfft is the unnormalised backward transform and rfft returns size (N_1//2+1, N_2, ...) halving the first dimension (column-major order)
FFTW 2D and 3D: fftw_plan_dft_2d(n0, n1, in, out, sign, flags) and fftw_plan_dft_3d(n0, n1, n2, ...) assume row-major layout with the last dimension contiguous; fftw_plan_dft(rank, n, ...) is the nD form; sign FFTW_FORWARD = -1, FFTW_BACKWARD = +1; unnormalised
FFTW real nD: r2c plans return n0*...*(n_(d-1)/2 + 1) complex values with the halving on the last dimension; in-place r2c requires the real array padded to 2*(n_(d-1)/2 + 1) reals in the last dimension; multidimensional c2r destroys its input unless flags forbid it (FFTW_PRESERVE_INPUT is not supported for rank above 1)
FFTW planning: plans are created with FFTW_ESTIMATE, FFTW_MEASURE, FFTW_PATIENT or FFTW_EXHAUSTIVE; MEASURE and above overwrite the arrays during planning so data are loaded after planning; fftw_plan_many_dft batches many equal transforms with strides
cuFFT: cufftPlan2d(plan, nx, ny, type) and cufftPlan3d(plan, nx, ny, nz, type) with row-major data (last dimension fastest), CUFFT_R2C returns nx*(ny/2+1) values in 2D, unnormalised, CUFFT_FORWARD = -1 and CUFFT_INVERSE = +1
Column-major packages and shape reversal: a C library given a row-major MxN array and a Fortran library given the same bytes as an NxM column-major array compute the same transform when the shape is reversed (n0 = M, n1 = N versus dims (N, M))
Intel MKL DFTI: DftiCreateDescriptor with dimension d and lengths array; forward and backward scales set separately (default 1.0); DFTI_COMPLEX_REAL and CCE/PACK/PERM storage packings for real transforms
Mathematica: Fourier[array] for a 2D or 3D array applies the unitary transform with positive exponent in all dimensions, the conjugate-reflected form of the engineering DFT; InverseFourier uses the negative exponent
R convention: fft(z) of a matrix or array is the unnormalised multivariate transform over all dimensions (mvfft transforms each column separately) and fft(z, inverse = TRUE) is the unnormalised positive-exponent transform

==================== SEPARABILITY, TENSOR PRODUCTS AND VEC IDENTITIES ====================

Separability of the Kernel:

Kernel factorisation: e**(-2*pi*i*(m*k/M + n*l/N)) = e**(-2*pi*i*m*k/M) * e**(-2*pi*i*n*l/N), so the 2D DFT kernel is a product of 1D kernels
Two-pass form: X[k,l] -> sum_(m=0..M-1) W_M**(m*k) * ( sum_(n=0..N-1) x[m,n]*W_N**(n*l) ), the inner sums are the 1D DFTs of the rows, the outer sums the 1D DFTs of the columns of the intermediate array
Order independence: transforming columns first then rows gives exactly the same X (the two families of 1D transforms act on different axes and commute); verified on 4x4, 4x6, 5x5
nD pass order: the d one-dimensional transform passes may be applied in any of the d! orders with identical results (verified for all 6 orders on 3x4x5)
Separable signal: x[m,n] = a[m]*b[n] -> X[k,l] = A[k]*B[l] with A = DFT_M(a), B = DFT_N(b) (a rank-one array has a rank-one 2D spectrum)
Separable nD signal: x[n_1..n_d] = a_1[n_1]*...*a_d[n_d] -> X[k] = A_1[k_1]*...*A_d[k_d]
Sum of separable terms: x = sum_(r=1..R) a_r (outer) b_r -> X = sum_(r=1..R) A_r (outer) B_r, so an array of rank R has a 2D spectrum of the same rank R
Rank preservation: rank(X) = rank(x) as matrices because X = F_M x F_N with F_M and F_N invertible
Singular values are scaled: the singular values of X = F_M x F_N are sqrt(M*N) times the singular values of x because F_M/sqrt(M) and F_N/sqrt(N) are unitary
Frobenius norm: ||X||_F = sqrt(M*N)*||x||_F (Parseval for the 2D DFT)
Partial transform along one axis: applying the DFT to every row only gives Y[m,l] = sum_n x[m,n]*W_N**(n*l), a mixed spatial-frequency representation
Mixed representation inverse: x[m,n] = (1/N)*sum_l Y[m,l]*W_N**(-n*l) inverts the row-only transform
Axis-wise convolution: filtering a 2D array with a separable kernel h[m,n] = p[m]*q[n] equals 1D filtering of all columns with p followed by 1D filtering of all rows with q
Non-separable kernel test: a 2D kernel is separable exactly when its coefficient matrix has rank 1 (the 3x3 box has rank 1, the 4-neighbour Laplacian has rank 2)
Number of 1D transforms in the row-column method: M transforms of length N (rows) plus N transforms of length M (columns), M+N one-dimensional transforms in total

Kronecker Product Form:

Matrix form: X = F_M * x * F_N (F_M the MxM DFT matrix with entries W_M**(k*m), F_N likewise; both symmetric so F_N**T = F_N)
Inverse matrix form: x = (1/(M*N)) * conj(F_M) * X * conj(F_N)
Row-major vectorisation: vec_r(X) = (F_M kron F_N) vec_r(x), where vec_r stacks the rows of the array one after another (verified for several shapes)
Column-major vectorisation: vec_c(X) = (F_N kron F_M) vec_c(x), the order of the Kronecker factors is reversed because the first index runs fastest
General vec identity: vec_c(A*X*B) = (B**T kron A) vec_c(X) for conformable matrices; the 2D DFT is the case A = F_M, B = F_N
Mixed-product property: (A kron B)(C kron D) = (A*C) kron (B*D); this gives the factorisation F_M kron F_N = (F_M kron I_N)(I_M kron F_N)
Axis-pass operators: (I_M kron F_N) applies the DFT to each row of a row-major array, (F_M kron I_N) applies it to each column; the two commute
Stride-permutation relation: A kron B = P_(M,N) (B kron A) P_(N,M)**T for A of size MxM and B of size NxN with P the stride permutation matrix, relating the two vectorisation orders
Inverse of a Kronecker product: (A kron B)**(-1) = A**(-1) kron B**(-1)
Unitary property: (F_M kron F_N)/sqrt(M*N) is unitary because the Kronecker product of unitary matrices is unitary
Symmetry: F_M kron F_N is a symmetric (not Hermitian) matrix since each factor is symmetric
Transpose and conjugate: (F_M kron F_N)**T = F_M kron F_N and conj(F_M kron F_N) = conj(F_M) kron conj(F_N)
Determinant: det(F_M kron F_N) = det(F_M)**N * det(F_N)**M
Trace: tr(F_M kron F_N) = tr(F_M)*tr(F_N) with tr(F_N) = sum_(k=0..N-1) e**(-2*pi*i*k**2/N), a quadratic Gauss sum
Square of the 2D operator: (F_M kron F_N)**2 = (M*N) times the permutation matrix of the reflection (m,n) -> (-m, -n) (mod M, N)
Fourth power: (F_M kron F_N)**4 = (M*N)**2 * I
Spectrum of the unitary 2D DFT: eigenvalues lie in {1, -1, i, -i}; the multiplicity of lambda is (1/4)*(M*N + conj(lambda)*t + conj(lambda)**2*s + conj(lambda)**3*conj(t)) with t = tr(F_M)*tr(F_N)/sqrt(M*N) and s = gcd(M,2)*gcd(N,2) (checked for 4x4, 4x6, 5x5, 3x4, 6x6, 5x7)
Multiplicities of the 4x4 unitary 2D DFT: eigenvalue 1 five times, -1 five times, -i four times, i twice
Multiplicities for 5x5: eigenvalue 1 seven times, -1 six times, -i six times, i six times
Eigenvalues as products: the eigenvalues of F_M kron F_N are the pairwise products of eigenvalues of the factors with eigenvectors the Kronecker products of 1D eigenvectors (tensor products of discrete Hermite-Gauss vectors are eigenvectors of the 2D DFT)
Number of self-conjugate bins: exactly s = gcd(M,2)*gcd(N,2) bins satisfy 2k = 0 mod M and 2l = 0 mod N (1, 2 or 4 bins, namely DC and the Nyquist bins of even axes)
BCCB diagonalisation: every block-circulant matrix with circulant blocks (BCCB) equals F2**(-1) diag(lambda) F2 with lambda = DFT2 of its defining array

BCCB and Block-Toeplitz Structure:

BCCB matrix: a matrix of M circulant blocks of size N arranged circulantly, defined by the MxN array c; A*x equals the 2D circular convolution c ** x
BCCB eigenvalues: the eigenvalues of the BCCB matrix with defining array c are DFT2(c)[k,l] (k = 0..M-1, l = 0..N-1), the eigenvectors are the 2D Fourier modes
BCCB matrix-vector product: A*x costs two forward and one inverse FFT2: O(M*N*log(M*N)) instead of O((M*N)**2)
BCCB solve: A**(-1)*b = IFFT2(FFT2(b)/FFT2(c)) when no eigenvalue DFT2(c)[k,l] vanishes
BCCB determinant: det(A) = product_(k,l) DFT2(c)[k,l]
BTTB matrix: a block-Toeplitz matrix with Toeplitz blocks of shape (M, N), described by (2M-1)(2N-1) coefficients t[a,b], a in -(M-1)..M-1, b in -(N-1)..N-1
BTTB embedding: a BTTB matvec is the top-left MxN block of the 2D circular convolution of size 2M x 2N of the zero-padded vector with the wrapped coefficient array (verified for M = 3, N = 4); cost 3 FFT2 of size 4MN
BCCB preconditioning: T. Chan and Strang circulant preconditioners generalise to BCCB preconditioners for BTTB systems, inverted by FFT2
Multilevel Toeplitz: a d-level Toeplitz matrix embeds into a d-level circulant of side 2N_r per level; one matvec costs three FFTs of total size 2**d*N

==================== ROW-COLUMN ALGORITHM AND OPERATION COUNTS ====================

Row-Column Method:

Algorithm: apply a 1D FFT of length N to each of the M rows, then a 1D FFT of length M to each of the N columns (or the other order); exact, no approximation
Complexity form: cost = M*C(N) + N*C(M) with C(L) the cost of one length-L FFT; for power-of-two sizes C(L) = O(L*log L) so the total is O(M*N*log(M*N))
Shape independence of the radix-2 count: M*N*log2(M) + N*M*log2(N) = M*N*log2(M*N) for radix-2 lengths
Direct 2D DFT cost: (M*N)**2 complex multiplications and M*N*(M*N - 1) complex additions (every output sums MN terms)
Separable direct DFT cost: M*N*(M+N) complex multiplications (the matrix products F_M*x then (.)*F_N)
Radix-2 row-column counts for an NxN array: N**2*log2(N) complex multiplications (counting every twiddle multiplication) and 2*N**2*log2(N) complex additions (checked N = 2, 4, 8, 16 by an instrumented implementation)
Nontrivial radix-2 multiplications: (twiddles not in {1,-1,i,-i}) N**2*log2(N) - 3*N**2 + 4*N for the NxN row-column radix-2 FFT (checked for N = 8, 16, 32: 32, 320, 2176)
Radix-2 1D counts: one N-point radix-2 FFT uses (N/2)*log2(N) twiddle multiplications, N*log2(N) complex additions and (N/2)*log2(N) - 3*N/2 + 2 nontrivial multiplications (N >= 2 a power of two)
Real arithmetic of a complex multiplication: 4 real multiplications and 2 real additions, or 3 multiplications and 3 additions with precomputed twiddle sums
Conventional flop count: 5*N_tot*log2(N_tot) real flops for a complex FFT of total size N_tot = M*N, the benchFFT convention used for MFLOPS values; real-input transforms are counted as 2.5*N_tot*log2(N_tot)
Split-radix 1D flop count: 4*N*log2(N) - 6*N + 8 real operations for a complex FFT with N a power of two (N >= 2); applying it per axis gives the 2D counts
Radix-4 saving: radix-4 butterflies need about 25 percent fewer multiplications than radix-2 (three twiddles per four outputs over two radix-2 stages)
Memory traffic: a row-column FFT2 on an array larger than cache reads and writes the array twice (once per pass) plus any transposition; the row pass has unit stride, the column pass strided
Column pass strategies: transposition then unit-stride rows then transposition back; copying blocks of columns (8 to 32 at a time) into a contiguous buffer; vectorising over the contiguous row index by transforming many columns simultaneously
Four-step (Bailey) algorithm: a 1D FFT of length N = N1*N2 is N2 FFTs of length N1, a twiddle multiplication by W_N**(n2*k1), and N1 FFTs of length N2; the same pass structure serves out-of-core and 2D FFTs
Six-step algorithm: four-step with three explicit transpositions so that every FFT pass runs on contiguous data (Bailey 1990 for hierarchical and external memory)
Transpose-free formulation: Stockham-type passes write transformed columns directly to a transposed destination, avoiding a separate transposition
In-place transposition of a square array: O(N**2) element swaps; a non-square array needs cycle following or an out-of-place buffer of MN elements
Batched axis transforms: a 3D FFT of shape (A,B,C) in row-major order is B*C transforms of length A (stride B*C), A*C of length B (stride C) and A*B of length C (stride 1)
Real-input row-column: a real MxN array uses M real-to-complex FFTs of length N followed by N//2 + 1 complex FFTs of length M, about half the work of the complex transform
Exactness: row-column FFT2 is an exact factorisation; the only errors are the rounding errors of the 1D passes
Flattening caveat: the 2D DFT of an MxN array equals the 1D DFT of the flattened array only after a Good-Thomas rearrangement (M, N coprime) or with twiddle factors (Cooley-Tukey), never by plain flattening
Parallel structure: each pass is perfectly parallel over independent lines; the transposition between passes is the communication step (all-to-all)

==================== VECTOR-RADIX FFT ====================

Vector-Radix 2x2 Algorithm:

Idea: decimate the 2D array in both indices simultaneously: split x into the four subarrays x[2m+a,2n+b] with a,b in {0,1}, transform each (M/2)x(N/2) array recursively and combine with 4-point butterflies mixing the four quadrants
Decimation-in-time recursion: X[k+i*M/2, l+j*N/2] -> sum_(a,b in {0,1}) (-1)**(a*i + b*j) * W_M**(a*k) * W_N**(b*l) * F_ab[k,l] with F_ab the DFT2 of the subarray x[2m+a,2n+b] (0 <= k < M/2, 0 <= l < N/2, i,j in {0,1}; verified against the direct 2D DFT)
Butterfly: with T_00 = F_00, T_01 = W_N**l * F_01, T_10 = W_M**k * F_10, T_11 = W_M**k * W_N**l * F_11 the four outputs are T_00 + T_01 + T_10 + T_11, T_00 - T_01 + T_10 - T_11, T_00 + T_01 - T_10 - T_11, T_00 - T_01 - T_10 + T_11
Twiddles per butterfly: three complex multiplications (by W_N**l, W_M**k and W_M**k*W_N**l) and eight complex additions per 4-point butterfly
Total counts for NxN (N a power of two): (3/4)*N**2*log2(N) complex multiplications counting every twiddle and 2*N**2*log2(N) complex additions (instrumented for N = 2, 4, 8, 16, 32: 3, 24, 144, 768, 3840 multiplications)
Multiplication saving over row-column: exactly 25 percent of the twiddle multiplications (3/4 of N**2*log2(N)); the additions are unchanged
Nontrivial multiplications of vector radix 2x2: (3/4)*(N**2*log2(N) - 3*N**2 + 4*N), exactly 3/4 of the row-column nontrivial count (checked N = 8, 16, 32: 24, 240, 1632 against 32, 320, 2176)
Number of butterflies: (N**2/4)*log2(N) 4-point butterflies in an NxN vector-radix 2x2 FFT, N**2/4 per stage and log2(N) stages
Decimation in frequency: the transposed algorithm with twiddles applied after the butterflies; same counts
Output order: in-place vector radix leaves both indices in bit-reversed order (a 2D bit reversal permutes rows and columns independently); Stockham-type variants avoid the permutation
Generalisation to d dimensions: radix-2 vector radix on N**d points uses (2**d-1)*(N**d/2**d)*log2(N) twiddle multiplications versus d*(N**d/2)*log2(N) for the row-column method, ratio 2*(2**d-1)/(d*2**d); d = 2: 3/4; d = 3: 7/12; d = 4: 15/32 (d = 2 and d = 3 checked for N = 4 to 32)
3D vector radix 2x2x2: seven twiddle multiplications and 24 complex additions per 8-point butterfly, total 7*N**3*log2(N)/8 multiplications (N = 4: 112, N = 8: 1344, N = 16: 14336 verified)
Additions in d-dimensional vector radix: d*N**d*log2(N) complex additions (each 2**d-point butterfly of d stages costs d*2**d additions)
Nontrivial 3D counts: row-column 3D radix-2 uses 3*N**2*((N/2)*log2(N) - 3*N/2 + 2) nontrivial multiplications and 3D vector radix 7/12 of that (N = 8: 384 against 224; N = 16: 7680 against 4480)
Correctness check: the vector-radix algorithm equals the direct 2D DFT for N = 2, 4, 8, 16 and the direct 3D DFT for N = 4 to 1e-9
Split vector radix: the 2D split-radix algorithm of Pei and Wu (1987) combines a 2x2 radix on the even-even quarter with an L-shaped decomposition of the remaining three quarters and lowers the multiplication count below plain vector radix
Mixed radices: a non-square array M x N uses different radices per axis (for instance 2x4 butterflies)
Kronecker view: a vector-radix stage applies (F_2 kron F_2) = H_4 butterflies after a twiddle diagonal, F_(NxN) = (stages of H_4 and twiddle diagonals) times the 2D bit-reversal permutation
Counting convention: some references count only nontrivial multiplications (excluding +-1 and +-i) and real operations; the convention must be stated when quoting counts
