Scope: Algorithm analysis and complexity, the discrete counterpart of asymptotics and numerical cost: cost models (RAM, word-RAM, comparison, decision tree, external memory, cache-oblivious, PRAM), asymptotic notation algebra (pointers to discrete-asymptotics for the analytic theory), recurrences and divide and conquer (master theorem proper lives in recurrences-genfuncs), amortised and expected analysis, sorting and selection with exact counts, searching and data-structure bounds, graph, string and geometric algorithms, dynamic programming recurrences, greedy and matroid results, algebraic divide and conquer (Karatsuba, Strassen, FFT), randomised algorithms, approximation ratios, parameterised complexity, lower bounds, complexity-class inclusions and NP-complete problems with reductions, cache and external-memory bounds, and a closing part of fallback and approximation methods for when exact or optimal algorithms are infeasible.

==================== COST MODELS AND ASYMPTOTIC NOTATION ====================

Cost Models:

| Model | Statement |
|---|---|
| **Machine models** | |
| Unit-cost RAM | Each arithmetic, comparison, load, store and jump costs 1 regardless of operand size; unsound if numbers can grow beyond O(log n) bits without charge (repeated squaring gives 2**(2**k) in k steps) |
| Logarithmic-cost RAM | An operation on integer x costs Theta(log\|x\|); multiplication of b-bit numbers costs M(b); the honest model for big-integer work |
| Word-RAM | Words of w >= log2 n bits, constant-time +,-,*, AND, OR, shifts on words; basis of fusion trees, van Emde Boas, radix sort bounds |
| Pointer machine | Memory is a graph of records reached by pointers; no address arithmetic; lower bounds for union-find (Tarjan) hold here, Theta(alpha(n)) amortised per operation |
| Cell-probe model | Only memory accesses are charged; lower bounds Omega(log n / log log n) for dynamic connectivity-type problems (Patrascu-Demaine Omega(log n)) |
| Comparison model | Only comparisons of keys are charged and keys are opaque; sorting needs ceil(log2 n!) comparisons in the worst case |
| Algebraic decision tree | Nodes test sign of a polynomial of bounded degree in the inputs; Ben-Or: a set with W connected components needs Omega(log W - n) steps; element distinctness Omega(n log n) |
| PRAM (EREW, CREW, CRCW) | Synchronous shared-memory processors; work W, span (depth) D, Brent bound T_p <= W/p + D; CRCW variants Common, Arbitrary, Priority |
| Work-span (fork-join) model | Parallelism = W/D; greedy scheduler time T_p <= W/p + D; randomised work stealing gives expected T_p = W/p + O(D) |
| External memory (I/O) model | Memory M words, block size B, cost = block transfers; scan(N)=N/B, sort(N)=(N/B) log_(M/B) (N/B) (Aggarwal-Vitter 1988) |
| Cache-oblivious model | I/O model with unknown M,B and ideal optimal replacement; tall-cache assumption M = Omega(B**2) needed for optimal sorting |
| Streaming model | One or few passes, memory o(n); lower bounds from communication complexity |
| Quantum query model | Cost is queries to an oracle; Grover search Theta(sqrt(n)), collision Theta(n**(1/3)) |
| **Input-size conventions** | |
| Size of integer | Input size of integer N is ceil(log2(N+1)) bits; an algorithm polynomial in N is pseudo-polynomial, not polynomial |
| Pseudo-polynomial time | Polynomial in the numeric value of the input; knapsack O(nW) and subset-sum O(nT) are pseudo-polynomial, problems remain NP-hard (weakly NP-hard) |
| Strong NP-hardness | NP-hard even when numbers are bounded by a polynomial in the input length; 3-Partition and bin packing are strongly NP-hard, no pseudo-polynomial algorithm unless P=NP |
| Worst, average, best case | T_worst(n)=max over inputs of size n, T_avg(n)=E over a stated input distribution, T_best(n)=min; the distribution must be stated for an average-case claim |
| Smoothed analysis | Max over inputs of expected cost under small random perturbation (Spielman-Teng); explains simplex polynomial smoothed complexity |
| Competitive ratio | Online algorithm cost / offline optimum, worst over sequences; LRU and FIFO are k-competitive with cache size k |
| Instance-optimality | Cost within constant factor of best algorithm on every instance (up to permutation); Fagin-Lotem-Naor threshold algorithm |

Asymptotic Notation Algebra:

| Notation or rule | Statement |
|---|---|
| **Definitions** | |
| Big-O | f=O(g) iff exists c>0, n0 with 0<=f(n)<=c g(n) for all n>=n0 |
| Big-Omega | f=Omega(g) iff g=O(f) (Knuth convention); Hardy-Littlewood Omega means limsup f/g > 0, not the same as Knuth |
| Big-Theta | f=Theta(g) iff f=O(g) and f=Omega(g) |
| Little-o | f=o(g) iff lim f/g = 0 |
| Little-omega | f=omega(g) iff g=o(f), equivalently lim f/g = inf |
| Tilde-O | f=O~(g) iff f=O(g log**k g) for some constant k; hides polylog factors |
| Soft-theta and O* | O*(g) hides polynomial factors in the input length, used for exponential-time algorithms such as O*(1.2**n) |
| Asymptotic equivalence | f ~ g iff f/g -> 1; stronger than Theta (see discrete-asymptotics for expansion theory) |
| **Algebra of O** | |
| Sum rule | O(f)+O(g) = O(max(f,g)) for nonnegative functions |
| Product rule | O(f) O(g) = O(f g) and f O(g) = O(f g) |
| Transitivity | f=O(g), g=O(h) imply f=O(h); same for Omega, Theta, o, omega |
| Reflexivity and symmetry | f=Theta(f); f=Theta(g) iff g=Theta(f); O and Omega are not symmetric |
| Duality | f=O(g) iff g=Omega(f); f=o(g) iff g=omega(f) |
| Limit test | lim f/g exists finite nonzero gives Theta; lim = 0 gives o (and O); lim = inf gives omega (and Omega); a failing limit says nothing (oscillation, e.g. n(2+sin n)) |
| Max-sum equivalence | f+g = Theta(max(f,g)) for f,g>=0 |
| Exponent change | f=O(g) does not imply 2**f=O(2**g) (f=2n, g=n); true for polynomial and logarithmic bases only with Theta of the exponent difference bounded |
| Logarithm bases | log_a n = Theta(log_b n) for fixed a,b>1; but a**n and b**n are not Theta-equivalent for a!=b |
| Polylog vs polynomial | (log n)**k = o(n**eps) for all k and eps>0 |
| Polynomial vs exponential | n**k = o(c**n) for all k and c>1 |
| Exponential vs factorial | c**n = o(n!) for any constant c; n! = o(n**n); log n! = Theta(n log n) |
| Stirling bound | n! = sqrt(2*pi*n) (n/e)**n (1+1/(12n)+O(1/n**2)); (n/e)**n <= n! <= e n (n/e)**n |
| Harmonic numbers | H_n = ln n + gamma + 1/(2n) - 1/(12 n**2) + O(1/n**4), gamma = 0.5772156649... |
| Iterated logarithm | log* n = number of times log2 applied until value <= 1; log* 65536 = 4, log* 2**65536 = 5 |
| Inverse Ackermann | alpha(n) = min k with A(k,k) >= n; alpha(n) <= 4 for all n below 2**(2**(2**65536)) of practical size |
| Slow-growing hierarchy | 1 < log* n < log log n < log n < sqrt(n) < n < n log n < n**2 < n**3 < 2**n < n! < n**n < 2**(2**n) |
| Ordering of fractional powers | n**(1/log log n) = omega(polylog) and o(n**eps); quasi-polynomial 2**(log n)**k lies strictly between polynomial and sub-exponential |
| Subexponential | 2**o(n); L_n[a,c] = exp((c+o(1)) (ln n)**a (ln ln n)**(1-a)), a=1/3 for the number field sieve, a=1/2 for the quadratic sieve |
| **Pitfalls** | |
| Hidden constants | O(n) with constant 10**6 loses to O(n log n) with constant 1 for every n below 2**(10**6); galactic algorithms (Coppersmith-Winograd family, Lipton-Regan) are not practical |
| Induction pitfall | Proving T(n)=O(n) from T(n)=2T(n/2)+n by assuming T(k)<=ck gives T(n)<=cn+n, which does not close the induction; the constant must be stated before induction |
| O inside a sum | sum_(i=1..n) O(i) is O(n**2) only when the constant is uniform over i; O(i) with i-dependent constants may be larger |
| Tilde sloppiness | n log n = O~(n) is true, but O~ hides factors up to every polylog; never compare two O~ bounds without stating k |
| Amortised vs worst-case | O(1) amortised does not bound a single operation; a dynamic array append can take Theta(n) |
| Fine print on Omega | f=Omega(g) is a lower bound on the function, not on the problem; a problem lower bound needs every algorithm |
| Problem upper vs lower | Problem complexity T(n) is O(f) if some algorithm achieves f, Omega(g) if every algorithm needs g; tight when f=Theta(g) |

Growth Rate Tables:

| Function | Value or comparison |
|---|---|
| **Concrete values** | |
| n=10, 100, 1000 for log2 n | 3.32, 6.64, 9.97 |
| n=10, 100, 1000 for n log2 n | 33, 664, 9966 |
| n=20, 30, 40, 50 for 2**n | 1.05e6, 1.07e9, 1.10e12, 1.13e15 |
| n=10, 15, 20 for n! | 3628800, 1.31e12, 2.43e18 |
| Doubling n effect | n: x2; n log n: x2+; n**2: x4; n**3: x8; 2**n: squared; n!: grows by factor 2n |
| Tenfold machine speedup effect | Largest solvable n multiplies by 10 (n), about 3.16 (n**2), about 2.15 (n**3), adds log2 10 = 3.3 (2**n) |
| **Common run-time classes** | |
| Constant O(1) | Array index, hash probe (expected), stack push (amortised) |
| Logarithmic O(log n) | Binary search, balanced-tree operations, heap insertion |
| Linear O(n) | Scan, selection (median of medians), KMP, BFS and DFS O(V+E) |
| Linearithmic O(n log n) | Merge sort, heap sort, FFT, convex hull, closest pair, sweep-line segment intersection counting |
| Quadratic O(n**2) | Insertion sort, edit distance DP, all-pairs naive, Dijkstra with array |
| Cubic O(n**3) | Floyd-Warshall, naive matrix multiply, Gaussian elimination, Hungarian method |
| Exponential O(c**n) | Subset-sum meet in the middle O*(2**(n/2)), TSP Held-Karp O(n**2 2**n), 3-SAT best known O*(1.307**n) randomised (PPSZ-type, Hertli) |
| Factorial O(n!) | Brute-force permutations; TSP naive |

==================== RECURRENCES AND DIVIDE AND CONQUER ====================

Cost Recurrences and Solutions (general solution theory is in recurrences-genfuncs and difference-equations; only algorithm-specific forms here):

| Recurrence | Solution |
|---|---|
| **Standard algorithm recurrences** | |
| T(n)=T(n-1)+1 | Theta(n); linear scan, recursion depth n |
| T(n)=T(n-1)+n | n(n+1)/2 + T(0) = Theta(n**2); selection sort comparisons, worst quicksort |
| T(n)=T(n/2)+1 | floor(log2 n)+1 with T(1)=1; binary search worst case |
| T(n)=T(n/2)+n | Theta(n); geometric series 2n, quickselect average with halving |
| T(n)=2T(n/2)+1 | Theta(n); tree traversal; T(n)=2n-1 for n=2**k, T(1)=1 |
| T(n)=2T(n/2)+n | n log2 n + n for n=2**k, T(1)=1; merge sort shape |
| T(n)=2T(n/2)+n log n | Theta(n log**2 n); Master theorem case 2 with k=1 (see Master theorem in recurrences-genfuncs) |
| T(n)=3T(n/2)+n | Theta(n**(log2 3)) = Theta(n**1.585); Karatsuba |
| T(n)=4T(n/2)+n | Theta(n**2); schoolbook-by-halves multiplication |
| T(n)=7T(n/2)+n**2 | Theta(n**(log2 7)) = Theta(n**2.807); Strassen |
| T(n)=8T(n/2)+n**2 | Theta(n**3); block matrix multiplication |
| T(n)=T(n/3)+T(2n/3)+n | Theta(n log n); unbalanced split with sum of fractions 1 (Akra-Bazzi) |
| T(n)=T(n/5)+T(7n/10)+n | Theta(n); median-of-medians selection, 1/5+7/10 < 1 |
| T(n)=T(sqrt n)+1 | Theta(log log n); van Emde Boas, interpolation search; substitute n=2**m |
| T(n)=2T(sqrt n)+log n | Theta(log n log log n); substitution m=log n gives S(m)=2S(m/2)+m |
| T(n)=sqrt(n) T(sqrt n)+n | Theta(n log log n); van Emde Boas style sqrt split with linear combine |
| T(n)=T(n-1)+T(n-2)+1 | Fibonacci-like, Theta(phi**n) with phi=(1+sqrt 5)/2; naive Fibonacci recursion makes 2F(n+1)-1 calls |
| T(n)=2T(n-1)+1 | 2**n - 1; Towers of Hanoi minimal moves |
| T(n)=T(n-1)+log n | log n! = Theta(n log n) |
| T(n)=n T(n-1) | n!; recursion enumerating permutations |
| T(n)=T(n-a)+T(a)+n | Theta(n**2/a) for constant a>=1; unbalanced split cost |
| **Closed forms for powers of two** | |
| Merge sort worst-case comparisons | W(n)=W(ceil(n/2))+W(floor(n/2))+n-1 -> n ceil(log2 n) - 2**ceil(log2 n) + 1 |
| Merge sort best-case comparisons | sum over levels of floor(n/2) = (n/2) log2 n for n=2**k; in general Theta(n log n) |
| Binary insertion sort | Comparisons n log2 n - Theta(n) in every case (about ceil(log2 (i+1)) for the i-th item) but moves Theta(n**2) worst and average |
| Karatsuba multiplications | M(2**k)=3**k single-digit multiplications for 2**k-digit operands |
| Strassen flop count | 7 n**(log2 7) - 6 n**2 arithmetic operations for the 18-addition form recursing to 1x1 blocks (Higham); 7**k scalar multiplications |
| Hanoi minimal moves | 2**n - 1 (Lucas), proved by induction; optimal for the three-peg problem |

Divide and Conquer Principles:

| Principle | Statement |
|---|---|
| **Master theorem usage** | |
| Master theorem cases | T(n)=aT(n/b)+f(n), a>=1,b>1: f=O(n**(log_b a - eps)) -> Theta(n**log_b a); f=Theta(n**log_b a log**k n) -> Theta(n**log_b a log**(k+1) n); f=Omega(n**(log_b a + eps)) with regularity a f(n/b)<=c f(n), c<1 -> Theta(f); proof in recurrences-genfuncs |
| Gaps in the master theorem | Between cases (f=n**log_b a / log n) the theorem does not apply; use Akra-Bazzi or recursion tree: T(n)=2T(n/2)+n/log n -> Theta(n log log n) |
| Akra-Bazzi | T(x)=g(x)+sum a_i T(b_i x + h_i(x)), find p with sum a_i b_i**p = 1; T(x)=Theta(x**p (1+ integral(1..x) g(u)/u**(p+1) du)) given polynomial growth of g and \|h_i\|=O(x/log**2 x) |
| Floors and ceilings | Replacing n/b by floor or ceiling does not change the Theta of master-theorem recurrences (Cormen et al., Section 4.6) |
| Recursion tree method | Total = sum over levels of (number of subproblems) x (cost per subproblem); level i has a**i nodes of size n/b**i; leaves count a**(log_b n) = n**(log_b a) |
| Combine cost dominates | Root-heavy trees (case 3) give Theta(f(n)); leaf-heavy trees (case 1) give Theta(n**log_b a); balanced (case 2) log factor |
| Unbalanced splits | Quicksort with split ratio alpha:(1-alpha) costs n log n / H(alpha) with H(alpha) = -alpha ln alpha - (1-alpha) ln(1-alpha) comparisons |
| Reducing the number of subproblems | Karatsuba (3 not 4), Strassen (7 not 8), Toom-Cook-k (2k-1 not k**2) trade extra additions for fewer multiplications |
| Cutoff | Switching to the iterative base case below size n0 (insertion sort at 8-32, schoolbook at 16-64 words, naive matmul at ~64-128) is a constant-factor optimisation, leaving Theta unchanged |
| Parallel merge sort | Sequential merge gives span Theta(n); merge by binary-search splitting gives span O(log**2 n) and work O(n log n) for the sort |
| Closest-pair recurrence | T(n)=2T(n/2)+O(n) with strip check of at most 7 (or 6) points ahead sorted by y -> Theta(n log n) |
| Maximum-subarray D and C | T(n)=2T(n/2)+Theta(n) -> Theta(n log n); Kadane's scan is Theta(n) |
| Skyline | T(n)=2T(n/2)+Theta(n) -> Theta(n log n) |
| Counting inversions | Merge-sort based, Theta(n log n); lower bound Omega(n log n) in comparison model, O(n sqrt(log n)) word-RAM |
| Convex hull D and C | T(n)=2T(n/2)+O(n) with linear-time bridge merge -> Theta(n log n); Kirkpatrick-Seidel marriage-before-conquest O(n log h) in output size h |
| Chan's algorithm | Convex hull in O(n log h) using guessing m=2**(2**t) and grouping in n/m hulls; time sum_t n 2**t over t <= log log h |
| Fast polynomial multiplication | FFT-based, O(n log n) operations; Schonhage-Strassen O(n log n log log n) bits for integers, Harvey-van der Hoeven O(n log n) bit complexity |
| Karatsuba exponent | log2 3 = 1.58496...; Toom-3 gives log3 5 = 1.46497; Toom-k gives log_k (2k-1) |
| Matrix exponent omega | Best known upper bound omega < 2.3714 (Alman-Duan-Vassilevska Williams-Xu-Xu-Zhou 2024); lower bound only trivial omega>=2; Strassen omega<=2.807 |

Recurrence Solving Techniques for Algorithms:

| Technique | Statement |
|---|---|
| **Methods** | |
| Substitution (guess and verify) | Guess T(n)<=c g(n) - lower-order term, verify by induction; subtract a lower-order term to rescue induction (T(n)=2T(n/2)+1 -> T(n)<=cn-1) |
| Change of variable | n=2**m turns T(n)=2T(sqrt n)+log n into S(m)=2S(m/2)+m; solve for S then return |
| Iteration (unrolling) | Expand T(n)=T(n-1)+f(n) to T(0)+sum f(k); for T(n)=aT(n/b)+f(n) get sum_(i=0..log_b n -1) a**i f(n/b**i) + Theta(n**log_b a) |
| Characteristic equation | Linear homogeneous constant coefficients: roots r_i with multiplicity m_i give sum P_i(n) r_i**n with deg P_i < m_i; e.g. T(n)=T(n-1)+T(n-2) |
| Generating-function method | Expected-cost recurrences (quicksort) turn into ODEs for the generating function; see Generating functions in recurrences-genfuncs |
| Amortised recurrences | Potential-function bound sum c_i <= sum c^_i + Phi(0) - Phi(end); see AMORTISED part |
| Probabilistic recurrences | Karp: T(n)=1+T(n-X), E[X]>=m(n)... with n -> reduction E[X] >= m(n): expected T <= integral(1..n) dx/m(x), and tail bounds hold (Karp 1994) |
| Exact randomised quicksort | C(n)=n-1+(2/n) sum_(k=0..n-1) C(k), C(0)=C(1)=0; solution C(n)=2(n+1)H_n - 4n |


==================== AMORTISED, AVERAGE-CASE AND PROBABILISTIC ANALYSIS ====================

Amortised Analysis:

| Item | Statement |
|---|---|
| **Methods (2)** | |
| Aggregate method | Total cost of n operations is T(n); amortised cost per operation T(n)/n |
| Accounting (banker's) method | Charge each operation an amortised cost c^; excess credit is stored on objects and pays later expensive steps; credit must never go negative |
| Potential method | c^_i = c_i + Phi(D_i) - Phi(D_(i-1)) with Phi(D_0)=0 and Phi>=0; sum c_i <= sum c^_i |
| Physicist vs banker | Potential Phi equals total stored credit; the two methods are equivalent in power |
| Amortised vs expected | Amortised: worst sequence, no randomness; expected: over coin flips; both can combine (randomised amortised) |
| Persistence pitfall | Amortised bounds break under persistence (old versions reused repeatedly); fix by lazy evaluation (Okasaki) |
| **Classic structures** | |
| Binary counter increment | Amortised 2 bit flips; n increments cost exactly 2n - popcount(n) flips; potential Phi = number of ones |
| Binary counter with decrement | Increments and decrements mixed cost Theta(log n) each; fix with redundant (signed-digit or skew) representations |
| Dynamic array doubling append | Amortised 3 writes per append (1 write plus at most 2 copies); copies total < 2n; potential Phi=2*size - capacity |
| Growth factor g for dynamic array | Amortised copy cost g/(g-1) per append; shrinking at 1/4 full (halve) keeps O(1) amortised, shrinking at 1/2 does not |
| Stack with multipop | Amortised O(1) per push, pop, multipop; potential = stack size |
| Queue from two stacks | Amortised O(1) enqueue and dequeue; potential = size of input stack |
| Hash table rehashing | Table doubling at load factor alpha_max: amortised O(1) insert; resize cost sum 2**i < 2n |
| Splay tree access | Amortised O(log n) per operation; potential Phi = sum log2 (subtree size); total m accesses O(m log n + n log n) |
| Splay tree theorems (conjectured and proved) | Static optimality (cost O(sum f_i log(m/f_i))), static finger, working set theorem proven; dynamic optimality conjecture open |
| Union-find with rank and path compression | m operations on n elements in O(m alpha(m,n)) (Tarjan 1975); tight by Fredman-Saks cell-probe bound |
| Union-find path halving or splitting | Same O(m alpha(m,n)) bound, one pass, no recursion |
| Fibonacci heap | insert, meld, find-min, decrease-key O(1) amortised; delete-min O(log n) amortised; potential Phi = trees + 2 marked nodes |
| Fibonacci-heap degree bound | A node of degree k has subtree size >= F(k+2) >= phi**k, so max degree D(n) <= floor(log_phi n) |
| Pairing heap | Insert and meld O(1); delete-min O(log n) amortised; decrease-key O(2**(2 sqrt(log log n))) amortised (Pettie) and not O(1) (Fredman lower bound Omega(log log n)) |
| Skew heap | Amortised O(log n) for merge, insert, delete-min; potential counts heavy right nodes |
| Binomial heap | Worst-case O(log n) insert, merge, delete-min; amortised O(1) insert |
| Leftist heap | O(log n) merge with rank defined by shortest path to a null child; right spine length <= log2(n+1) |
| Red-black tree restructuring | Amortised O(1) rotations per insertion or deletion (at most 2 for insert, 3 for delete) |
| Scapegoat tree | Amortised O(log n) update by rebuilding the highest alpha-weight-unbalanced ancestor; alpha in (1/2,1) |
| Lazy deletion with rebuilding | Rebuild when half the entries are tombstones: amortised O(1) overhead per delete |
| Global rebuilding | Convert amortised bounds into worst-case by building a new copy incrementally (Overmars) |
| Move-to-front list | Competitive ratio 2 against any static or dynamic offline list-update algorithm (Sleator-Tarjan), total cost <= 2 OPT |
| Online paging (LRU, FIFO) | k-competitive with k cache slots, optimal among deterministic algorithms (Sleator-Tarjan); randomised marking is 2H_k-competitive, lower bound H_k |
| k-server conjecture | Deterministic competitive ratio k conjectured for every metric space; work-function algorithm is (2k-1)-competitive (Koutsoupias-Papadimitriou) |
| Ski rental | Deterministic 2-competitive (buy when paid rent = buy price); randomised e/(e-1) = 1.582-competitive optimal |
| Lower bound for deletions | Dynamic array without shrinking has memory Omega(max size) after deletions, not O(current size) |

Average-Case Counts with Exact Values:

| Algorithm and quantity | Exact or asymptotic value |
|---|---|
| **Sorting** | |
| Insertion sort average comparisons | (n**2 + 3n)/4 - H_n; verified n=2..7 against all permutations; average inversions n(n-1)/4 |
| Insertion sort average moves (swaps) | n(n-1)/4 = expected inversions |
| Selection sort comparisons | Exactly n(n-1)/2 for all inputs; swaps at most n-1 |
| Bubble sort comparisons (plain) | n(n-1)/2 for the fixed double-loop form; with early exit the best case is n-1 and the worst case n(n-1)/2; swaps equal inversions |
| Quicksort with first pivot, average comparisons | C_n = 2(n+1)H_n - 4n ~ 2 n ln n = 1.386 n log2 n; verified n=1..7 by full enumeration |
| Quicksort median-of-3 average | (12/7) n ln n = 1.188 n log2 n (Sedgewick) |
| Quicksort median-of-(2t+1) average | n ln n / (H_(2t+2) - H_(t+1)) -> n log2 n as t grows |
| Quicksort worst case | n(n-1)/2 comparisons on sorted input with first or last pivot |
| Quicksort expected swaps (Hoare partition) | About (1/3) n ln n exchanges for the classical partition |
| Randomised quicksort tail | Running time is O(n log n) with probability at least 1 - n**(-c) for any fixed c (via Chernoff on recursion depth O(log n)) |
| Probability two elements compared | Elements of rank i<j compared in randomised quicksort with probability 2/(j-i+1) |
| Merge sort average comparisons | n log2 n - 1.2645 n + O(1) average (top-down); worst n log2 n - n + 1 for n=2**k |
| Binary insertion sort (Average-Case Counts with Exact) | Comparisons n log2 n - Theta(n) in every case (about ceil(log2 (i+1)) for the i-th item) but moves Theta(n**2) worst and average |
| Heap sort comparisons | 2n log2 n - O(n) worst; bottom-up heap sort n log2 n + O(n) average (Wegener) |
| Heap construction (Floyd) | At most 2n comparisons in total (sum over heights of h n/2**(h+1) <= n) and Theta(n) work; repeated insertion costs Theta(n log n) worst case |
| Random BST expected height | 2.9882 ln n asymptotically (Reed); expected depth of node ~ 2 ln n = 1.386 log2 n |
| Random BST average search cost | Successful 2(1+1/n) H_n - 3 comparisons; unsuccessful 2 H_(n+1) - 2 |
| Treap | Expected O(log n) operations, expected depth of node k is H_k + H_(n-k+1) - 1 |
| Skip list | Expected O(log n) search, expected space 2n pointers at p=1/2; expected search path length log_(1/p) n/p |
| **Hashing** | |
| Chaining expected probes | Unsuccessful: 1+alpha; successful: 1+alpha/2 - alpha/(2n) under simple uniform hashing |
| Linear probing expected probes | Successful (1/2)(1+1/(1-alpha)); unsuccessful (1/2)(1+1/(1-alpha)**2) (Knuth); needs 5-wise independence for these (Patrascu-Thorup) |
| Uniform (ideal double) hashing | Unsuccessful 1/(1-alpha); successful (1/alpha) ln(1/(1-alpha)) |
| Quadratic probing | Not the same as ideal; clustering approximately like linear probing at high load |
| Cuckoo hashing | Two tables, lookup 2 probes worst case; insertion expected O(1) while load < 1/2 (d=2); d>=3 hash functions support load up to 0.918 (d=3), 0.977 (d=4) |
| Robin Hood hashing | Same average as linear probing, variance of probe length greatly reduced |
| Universal hash family | Pr[h(x)=h(y)] <= 1/m for x!=y; ((a x + b) mod p) mod m with prime p>=U is universal; 2-universal pairs give chaining expected O(1) |
| Perfect hashing (FKS) | Two-level scheme, O(n) space, worst-case O(1) lookup; second-level size n_i**2 and expected total space < 2n |
| Birthday bound | Expected collisions in n items over m slots ~ n**2/(2m); first collision after about sqrt(pi m / 2) items |
| Load balancing, balls into bins | n balls in n bins: max load (1+o(1)) ln n / ln ln n w.h.p.; with d>=2 choices ln ln n / ln d + O(1) (Azar et al.) |
| Coupon collector | n ln n + gamma n + 1/2 expected draws to see all n coupons; variance ~ (pi**2/6) n**2 |
| Occupancy: empty bins | n balls into n bins leaves n/e bins empty in expectation |
| Random permutation generation | Fisher-Yates (Knuth shuffle) uses n-1 random integers, exactly uniform; naive swap-with-any is not uniform (n**n outcomes vs n! not divisible) |
| Reservoir sampling | Algorithm R: item i replaces a random reservoir entry with probability k/i; uniform sample of size k in one pass, O(n) time |
| Expected maximum of n uniform keys by comparisons | Finding the max needs exactly n-1 comparisons; expected number of record updates in a scan is H_n |
| Expected number of left-to-right maxima | H_n ~ ln n + 0.5772 |
| Secretary problem | Optimal stopping rule rejects the first n/e items then takes the next best-so-far; success probability -> 1/e |
| Linearity of expectation | E[sum X_i] = sum E[X_i] without independence; used for quicksort comparisons, hashing collisions, records |
| Markov, Chebyshev and Chernoff for algorithms | P[X>=a]<=E[X]/a; P[\|X-mu\|>=t]<=var/t**2; multiplicative Chernoff P[X>=(1+d)mu]<=exp(-d**2 mu/(2+d)) for sums of independent 0/1 variables |


==================== SORTING, SELECTION AND ORDER STATISTICS ====================

Comparison Sorting Bounds:

| Item | Statement |
|---|---|
| **Lower bounds** | |
| Information-theoretic bound | Any comparison sort needs at least ceil(log2 n!) comparisons in the worst case: 0,1,3,5,7,10,13,16,19,22 for n=1..10 |
| log2 n! asymptotics | log2 n! = n log2 n - n log2 e + (1/2) log2 n + O(1) = n log2 n - 1.4427 n + O(log n) |
| Average-case bound | Average comparisons >= log2 n! - O(1) since sum of leaf depths >= n! log2 n! (Kraft); expected also Omega(n log n) for randomised algorithms |
| Minimum known comparisons S(n) | S(n)=ceil(log2 n!) for n<=11, n=20, 21; S(12)=30 (Wells), S(13)=34, S(14)=38, S(15)=42, S(16)=46 versus ceil(log2 n!) 29,33,37,41,45 |
| Ford-Johnson merge insertion | Uses sum_(k=1..n) ceil(log2(3k/4)) comparisons; optimal for n<=11; not optimal for n=47 (Manacher, Schulte Monroe) |
| Merge two sorted lists | m+n-1 comparisons worst case, optimal for m=n (adversary); Hwang-Lin uses about m log2(n/m) when m<<n |
| Merging lower bound | ceil(log2 C(m+n,n)) information-theoretic; exact M(m,n)=m+n-1 for \|m-n\|<=1 |
| Sorting networks, depth and size | Optimal size known for n<=12 (n=1..12: 0,1,3,5,9,12,16,19,25,29,35,39); optimal depth for n<=17 (n=1..17: 0,1,3,3,5,5,6,6,7,7,8,8,9,9,9,9,10) |
| Sorting network 0-1 principle | A comparator network sorts all inputs iff it sorts all 2**n binary inputs |
| AKS network | O(log n) depth and O(n log n) comparators; large constant makes Batcher bitonic or odd-even merge sort (depth Theta(log**2 n)) preferred in practice |
| Batcher odd-even merge sort | Depth log n (log n + 1)/2 and about n log**2 n / 4 comparators for n=2**k |
| Bitonic sorter | Depth log n (log n + 1)/2, comparators (n/4) log n (log n + 1) |
| Zero-one principle for sorting by exchanges | Used to prove correctness of shear sort, Shellsort gap sequences, mesh sorts |
| Decision tree depth for problems | Maximum of n elements needs n-1 comparisons; second largest needs n + ceil(log2 n) - 2 (tournament, Kislitsyn); max and min together ceil(3n/2) - 2 |
| Selecting median lower bound | At least (2+eps) n comparisons (Dor-Zwick 2.01n); upper bound 2.95 n (Dor-Zwick); expected 1.5n + o(n) by Floyd-Rivest randomised select |
| k-th smallest lower bound | Blum-Floyd-Pratt-Rivest-Tarjan: at least (1+...) n comparisons; median-of-medians selection uses at most about 5.43 n comparisons (n/5 groups, T(n)<=T(n/5)+T(7n/10)+O(n)) |
| Sorting n numbers in the word RAM | O(n sqrt(log log n)) expected (Han-Thorup), O(n log log n) deterministic (Han); O(n) conjecture for w=Theta(log n) open |

Named Sorting Algorithms:

| Algorithm | Complexity and properties |
|---|---|
| **Quadratic sorts** | |
| Insertion sort | Worst n(n-1)/2 comparisons, best n-1, average (n**2+3n)/4 - H_n; stable, in-place, adaptive: O(n+inv) |
| Selection sort | n(n-1)/2 comparisons always, at most n-1 swaps; not stable in array form; in-place |
| Bubble sort | O(n**2); stable; cocktail-shaker variant same order |
| Gnome sort and odd-even transposition sort | Theta(n**2); odd-even transposition on a linear array sorts in n rounds |
| Shellsort | Gap sequences: Shell n/2**k O(n**2); Hibbard 2**k-1 gives Theta(n**1.5); Pratt 2**p 3**q gives Theta(n log**2 n); Sedgewick sequences O(n**(4/3)); Ciura gaps empirical; lower bound Omega(n log**2 n / (log log n)**2) (Poonen) |
| Comb sort | Gap shrink factor about 1.3; heuristic, average good, worst O(n**2) |
| **Linearithmic sorts** | |
| Merge sort | Theta(n log n) all cases; worst-case comparisons n ceil(log2 n) - 2**ceil(log2 n) + 1; stable; O(n) extra space for arrays |
| In-place merge (Kronrod, Huang-Langston) | O(n) time, O(1) extra space; stable block merge sort (Wikisort, Grailsort) at O(n log n) |
| Timsort | Detects natural runs, minrun 32-64, galloping merges; O(n) on sorted input, O(n log n) worst, O(n + n log r) for r runs; stable |
| Powersort | Merge policy with near-optimal run merging (Munro-Wild), adopted by CPython 3.11 |
| Quicksort (Hoare) | Average 2n ln n, worst n**2 with bad pivots; in-place with O(log n) stack when recursing into the smaller part first |
| Introsort | Quicksort with depth limit 2 log2 n then heapsort fallback: O(n log n) worst, used by C++ std::sort in common libraries |
| Pattern-defeating quicksort (pdqsort) | Introsort with pattern detection and branchless partitioning; O(n) on many patterns; used in Rust and Go |
| Dual-pivot quicksort | Yaroslavskiy: average 1.9 n ln n comparisons vs 2 n ln n, but more swaps; Java Arrays.sort for primitives |
| Three-way (Dutch flag) quicksort | O(n H) with H the entropy of key multiplicities; handles many duplicates in O(n) when constant distinct keys |
| Heap sort | Worst 2n log2 n comparisons, in place, not stable; bottom-up variant about n log2 n + O(n) average; poor cache behaviour |
| Smoothsort | Leonardo-number heaps, O(n) on sorted input, O(n log n) worst, in-place |
| Tree sort | Insertion into balanced BST then in-order walk: O(n log n); adaptive variants (Cartesian tree sort) O(n log k) for k-local disorder |
| Library sort | Gapped insertion sort expected O(n log n) |
| Strand and patience sort | Patience sort piles = length of longest increasing subsequence, O(n log n) |
| **Non-comparison sorts** | |
| Counting sort | Theta(n+k) time and space for keys in 0..k-1; stable; basis of radix sort |
| Radix sort LSD | Theta(d (n+b)) for d digits base b; stable passes required; with b=n and d=log_n U gives O(n log_n U) |
| Radix sort MSD | Recursion on digits, early termination, O(n + total distinguishing prefix length); American-flag in place |
| Bucket sort | Expected Theta(n) for uniform keys in [0,1) with n buckets (E sum n_i**2 < 2n) |
| Flash sort and spreadsort | Distribution based, expected O(n) for smooth inputs, hybrid fallback to comparison sort |
| Ska-sort and IPS4o | In-place radix and samplesort variants that reach memory-bandwidth bound speed; IPS4o is parallel in-place super-scalar samplesort |
| Samplesort | Oversample splitters (a=O(log n) per splitter) to get buckets within factor 2 of equal w.h.p.; basis of distributed sort (sample sort) |
| Sorting by bitonic network on GPU | Radix sort on GPUs (onesweep) reaches several Gkeys/s; bitonic only for small tiles |
| Pigeonhole sort and gravity sort | Theta(n+R) with range R |
| Bogosort | Expected n! shuffles to sort; Theta(n n!) expected comparisons; illustrates the factorial scale |
| Stability and in-place | Stable: merge, insertion, counting, Timsort; unstable: heap, quick, selection (array); a stable sort can be obtained from any by tagging with index at cost log n bits |
| Adaptive measures of presortedness | Inv, Runs, Rem, Osc, Enc; sorting in O(n log(Inv/n)) comparisons (Estivill-Castro and Wood survey); Timsort and natural merge sort are Runs-optimal |
| External merge sort | Run formation then (M/B - 1)-way merge: Theta((N/B) log_(M/B) (N/B)) I/Os; replacement selection gives runs of about 2M |
| Sorting permutations by reversals | Pancake sorting needs at most (18/11) n + O(1) flips (Chitturi et al.), at least 15n/14 |
| Stack and queue sortable permutations | Permutations sortable by one stack avoid pattern 231 and number the Catalan number C_n; two stacks in series have no finite basis |

Selection and Order Statistics:

| Algorithm | Statement |
|---|---|
| **Selection algorithms** | |
| Quickselect | Expected 2n + 2k ln(n/k) + 2(n-k) ln(n/(n-k)) comparisons for rank k; at most 3.386 n expected for the median; worst case Theta(n**2) |
| Floyd-Rivest select | Expected n + min(k,n-k) + o(n) comparisons; samples about n**(2/3) elements to choose two close pivots |
| Median of medians (BFPRT) | Worst-case O(n) with groups of 5 (groups of 3 gives T(n)<=T(n/3)+T(2n/3)+O(n)=O(n log n), groups of 7 also linear); constant about 5.4 n |
| Schonhage-Paterson-Pippenger | Median in at most 3n + o(n) comparisons; Dor-Zwick improve to 2.95 n |
| Heap-based k smallest | O(n + k log n) by heapify then k extractions; or O(n log k) with bounded max-heap |
| Selecting k largest in sorted-matrix | Frederickson-Johnson O(m) for m x n sorted matrix, rows and columns sorted |
| Tournament selection of second best | n + ceil(log2 n) - 2 comparisons, optimal |
| Top-k of streams | Space-saving, Misra-Gries: k counters find all items with frequency > n/(k+1); error <= n/(k+1) |
| Median maintenance | Two heaps, O(log n) per insertion; order-statistic tree O(log n) for rank queries |
| Approximate quantiles | Greenwald-Khanna eps-approximate quantile summary in O((1/eps) log(eps n)) words; KLL sketch O((1/eps) log log(1/delta)) words, optimal |
| Streaming median lower bound | Selecting exact median in p passes needs Omega(n**(1/p)) memory (Munro-Paterson) |


==================== SEARCHING AND DATA STRUCTURES ====================

Searching Algorithms:

| Algorithm | Statement |
|---|---|
| **Search in sorted data** | |
| Linear search | n comparisons worst, (n+1)/2 average for successful uniform target; sentinel version saves one test per step |
| Binary search worst case | floor(log2 n) + 1 three-way comparisons for successful or unsuccessful search; exactly this for n=2**k-1 successful |
| Binary search average (successful) | About log2 n - 1 comparisons for n=2**k-1: (n+1)/n log2(n+1) - 1 |
| Binary search lower bound | ceil(log2(n+1)) comparisons in the decision-tree model, so binary search is optimal |
| Fibonacci search | Uses Fibonacci splits, additions only, about 1.44 log2 n comparisons worst case (log_phi n) |
| Interpolation search | Expected O(log log n) probes for keys drawn uniformly at random, worst case Theta(n) |
| Exponential (galloping) search | O(log i) comparisons when target at position i; used in Timsort and set intersection |
| Ternary search on unimodal function | About log_(3/2) n evaluations; golden-section search needs one evaluation per step with ratio 0.618 |
| Search in sorted matrix (staircase) | O(m+n) comparisons for m x n matrix with rows and columns sorted; lower bound Omega(m+n) (Saxe) |
| Searching with errors (Ulam game) | With e lies among q answers, need roughly q so that sum_(i<=e) C(q,i) >= n/2**(q-e); Berlekamp volume bound |
| Searching in unbounded array | 2 log2 i probes by doubling then binary search; optimal within factor 2 |
| Hash lookup | Expected O(1) for universal hashing at bounded load; worst case O(n) for naive chaining |
| Bloom filter | m bits, k hash functions, false-positive rate (1-e**(-kn/m))**k, optimal k=(m/n) ln 2 giving 0.6185**(m/n); 1.44 log2(1/eps) bits per item vs lower bound log2(1/eps) |
| Cuckoo and xor filters | Cuckoo filter about log2(1/eps)+3 bits per item; xor filter 1.23 log2(1/eps) bits, static; ribbon and binary-fuse filters near 1.08 log2(1/eps) |
| Counting Bloom filter | 4-bit counters support deletion at 4x space |
| Quotient filter | Compact hash with metadata bits, cache-friendly, supports merge and resize |
| Count-Min sketch | Width ceil(e/eps), depth ceil(ln(1/delta)); estimate overcounts by at most eps \|\|f\|\|_1 with probability 1-delta; point query O(ln(1/delta)) |
| Count sketch | Median over d = O(log(1/delta)) rows of signed bucket sums; error eps \|\|f_tail\|\|_2 with width O(1/eps**2); unbiased, linear, supports deletions |
| HyperLogLog | m registers, relative standard error 1.04/sqrt(m), memory 6 bits x m (5 in compact forms); cardinality of billions in kilobytes |
| Locality-sensitive hashing | (c,r)-near neighbour in O(n**rho) query time and O(n**(1+rho)) space with rho = ln(1/p1)/ln(1/p2); for l1 rho=1/c, for l2 rho=1/c**2 (Indyk-Motwani, Andoni-Indyk); optimal data-dependent rho = 1/(2c**2-1) |
| Minwise hashing | Pr[min h(A) = min h(B)] = Jaccard similarity J(A,B); k permutations give std error sqrt(J(1-J)/k) |

Binary Search Trees and Balanced Trees:

| Structure | Complexity and properties |
|---|---|
| **Search trees** | |
| BST unbalanced | Search, insert, delete O(h), h from log2 n to n; random insertion order gives expected depth about 1.386 log2 n |
| AVL tree | Height <= 1.4405 log2(n+2) - 0.3277; insert at most 1 rotation (single or double), delete O(log n) rotations; worst-case O(log n) |
| AVL minimum nodes | N(h)=N(h-1)+N(h-2)+1 with N(0)=0,N(1)=1 so N(h)=F(h+2)-1 |
| Red-black tree | Height <= 2 log2(n+1); at most 2 rotations on insert and 3 on delete; amortised O(1) restructuring |
| Left-leaning red-black tree | Sedgewick simplification, same bounds, 2-3 tree encoding |
| 2-3 tree and 2-3-4 tree | All leaves same depth, height between log4 n and log2 n; B-tree of minimum degree 2 and 3 |
| B-tree order m | Height <= log_(ceil(m/2)) ((n+1)/2) + 1; search, insert, delete O(log n) with O(log_B n) I/Os for block-size B; node fill >= ceil(m/2)-1 keys except root |
| B+ tree | Keys in leaves linked for range scans: O(log_B n + k/B) I/Os for k outputs; internal nodes store separators only; standard in databases |
| B-epsilon tree | Buffered B-tree with insert O((log_B N)/(eps B**(1-eps))) amortised I/Os and query O((log_B N)/eps); eps=1/2 gives write optimisation |
| LSM tree | Writes buffered in levels with size ratio T; amortised write O((T/B) log_T (N/M)) leveled I/Os, read O(log_T (N/M)) runs with Bloom filters |
| Weight-balanced tree (BB[alpha]) | Rebalance when weight ratio outside [alpha, 1-alpha]; valid range alpha in (2/11, 1 - 1/sqrt 2]; O(log n) updates |
| Treap (Binary Search Trees and Balanc) | Priority-random BST; expected O(log n) height; split and join in O(log n) expected; supports union in O(m log(n/m)) |
| Splay tree | No balance info; amortised O(log n) per access; self-adjusting; dynamic optimality conjecture; sequential access theorem O(n) |
| Scapegoat tree (Binary Search Trees and Balanc) | Height <= log_(1/alpha) n + 1, amortised O(log n) update, worst-case O(n) rebuild |
| Skip list (Binary Search Trees and Balanc) | Randomised, expected O(log n) search, insertion, deletion; expected space n/(1-p) pointers; deterministic variants exist |
| Finger tree and rope | Finger tree: O(log min(i,n-i)) split and concatenate, O(1) amortised ends; rope: O(log n) concatenation and index for strings |
| Order-statistic tree | Augment with subtree size: rank and select in O(log n) |
| Interval tree | Augment with max endpoint: stabbing queries O(log n + k), insert and delete O(log n); static centered interval tree O(n) space |
| Segment tree | O(n) space for n elementary intervals; range query and point or lazy range update O(log n); persistent version O(log n) per update new nodes |
| Fenwick tree (BIT) | Prefix sums and point update O(log n) with n words; range update point query by difference array; build in O(n) |
| Sparse table | Idempotent range queries (min, gcd) in O(1) after O(n log n) preprocessing; disjoint sparse table handles any associative operation in O(1) |
| Range minimum query | O(n) preprocessing O(1) query (Bender and Farach-Colton via Cartesian tree and LCA); 2n+o(n) bits succinct (Fischer-Heun) |
| Lowest common ancestor | Euler tour plus RMQ: O(n) preprocess, O(1) query; Schieber-Vishkin; binary lifting O(n log n) and O(log n) query |
| van Emde Boas tree | Predecessor, insert, delete in O(log log U) with O(U) space (O(n) with hashing); T(U)=T(sqrt U)+O(1) |
| x-fast trie and y-fast trie | x-fast: O(log log U) predecessor, O(n log U) space; y-fast: O(n) space, amortised O(log log U) updates |
| Fusion tree | Predecessor in O(log_w n) for word size w; combined with vEB gives O(min(log log U, log_w n)) and sqrt(log n/log log n) bound |
| Predecessor lower bound | Patrascu-Thorup (2006): static predecessor time is tight up to constants as a minimum of four expressions in n, word size w and space; fusion trees and van Emde Boas are optimal in their regimes |
| Trie | Search in O(m) for key length m; space O(total key length alphabet); compressed (Patricia, radix) trie O(n) nodes |
| Burst trie, HAT-trie, ART | Cache-conscious tries; adaptive radix tree uses node sizes 4, 16, 48, 256 |
| Ternary search tree | Search in O(m + log n) average; space-efficient string dictionary |
| k-d tree | Build O(n log n); orthogonal range search O(n**(1-1/d) + k) worst case for d dimensions; nearest neighbour expected O(log n) in low dimension, degrades with dimension |
| Range tree | O(n log**(d-1) n) space, query O(log**d n + k); fractional cascading reduces to O(log**(d-1) n + k) |
| Quadtree and octree | Depth log(spread); compressed quadtree O(n) size, supports approximate nearest neighbour in O(log n) |
| R-tree and R* tree | Overlapping bounding boxes for rectangle data; query cost unbounded worst case, practical; priority R-tree achieves optimal O(sqrt(n/B) + k/B) |
| BVH and cover tree | BVH for ray tracing, cover tree gives O(c**12 log n) nearest-neighbour with expansion constant c (Beygelzimer et al.) |
| Ball tree and VP tree | Metric trees for nearest neighbour; performance governed by intrinsic dimension |
| Merkle tree | Authenticated structure, O(log n) proof size, update O(log n) hashes |
| Persistent structures | Fat node and path copying give O(1) amortised space per update (O(log n) for trees by path copying); full persistence by node splitting (Driscoll et al.) O(1) amortised |
| Fractional cascading | k lists of total size n searched in O(log n + k) instead of O(k log n) |

Heaps, Queues and Disjoint Sets:

| Structure | Complexity table |
|---|---|
| **Priority queues** | |
| Binary heap | Insert O(log n) worst (O(1) average), find-min O(1), delete-min O(log n), build O(n), decrease-key O(log n) |
| d-ary heap | Insert O(log_d n), delete-min O(d log_d n); optimum d = 2 + m/n for Dijkstra with m edges and n vertices giving O(m log_(2+m/n) n) |
| Binomial queue | Insert, meld, delete-min O(log n) worst; amortised O(1) insert |
| Fibonacci heap (Heaps, Queues and Disjoint Set) | O(1) amortised insert, meld, decrease-key; O(log n) amortised delete-min; Dijkstra in O(m + n log n) |
| Strict Fibonacci heap | Same bounds worst-case (Brodal-Lagogiannis-Tarjan 2012) |
| Brodal queue | Worst-case O(1) insert, meld, find-min, decrease-key, O(log n) delete-min (optimal) |
| Rank-pairing heap | Haeupler-Sen-Tarjan, Fibonacci-heap bounds with simpler structure |
| Radix heap | Monotone priority queue for integer keys up to C: O(log C) amortised extract-min, O(1) amortised insert; Dijkstra O(m + n log C) |
| Bucket queue (Dial) | Dijkstra with integer weights <= C in O(m + nC) |
| Van Emde Boas priority queue | Insert, delete-min O(log log U) |
| Thorup integer priority queue | Dijkstra in O(m + n log log n) (randomised sorting based), undirected SSSP in O(m) (Thorup 1999) |
| Soft heap | Corrupts eps fraction of keys, amortised O(log(1/eps)) per operation; basis of Chazelle's MST in O(m alpha(m,n)) |
| Interval heap and min-max heap | Double-ended priority queues in O(log n) |
| Monotone priority queue | Extracted keys non-decreasing; allows radix heaps and buckets |
| **Disjoint set union** | |
| Union by rank alone | O(log n) per find, tree height <= log2 n |
| Path compression alone | O(log n) amortised per operation; O(m log_(1+m/n) n) for m operations |
| Union by rank with path compression | O(alpha(n)) amortised, tight (Tarjan 1975, Tarjan and van Leeuwen 1984) |
| Offline LCA (Tarjan) | Union-find in a DFS, O((n+q) alpha) for q queries |
| Persistent union-find | O(log n) per operation via persistent arrays |
| Dynamic connectivity | Holm-de Lichtenberg-Thorup O(log**2 n) amortised update, O(log n / log log n) query; lower bound Omega(log n) (Patrascu-Demaine); worst-case O(n**o(1)) (Chuzhoy et al.) |
| Link-cut tree | O(log n) amortised path queries, link, cut on forests (Sleator-Tarjan); via splay trees on preferred paths |
| Euler tour tree | O(log n) dynamic forest connectivity and subtree aggregates using balanced BST over Euler tour |
| Top tree | O(log n) per operation, generalises path and subtree queries |
| Dynamic MST (fully dynamic) | O(log**4 n) amortised (Holm et al.); polylog worst-case via Wulff-Nilsen |
| Dynamic transitive closure | Update O(n**2) amortised (King-Sagert), query O(1); conditional lower bounds from OMv |
| OMv conjecture | Online Boolean matrix-vector product needs n**(3-o(1)) total time for n rounds; yields lower bounds for many dynamic problems (Henzinger et al.) |
| **Other** | |
| Stack and queue | Push, pop, enqueue, dequeue O(1) each; circular buffer or linked list; deque O(1) at both ends |
| Linked lists | Insert after node O(1), search O(n); XOR list and unrolled list trade space and cache; skip list improves search |
| Dynamic arrays | Index O(1), append amortised O(1), insert middle O(n); sqrt-decomposition arrays give O(sqrt n) insert with O(1) index |
| Hash table summary | Expected O(1) insert, delete, lookup; worst case O(n) unless perfect or cuckoo hashing; deterministic worst-case dictionaries O(log log n) via predecessor structures |
| Succinct data structures | Rank and select on n-bit vectors in o(n) extra bits with O(1) time (Jacobson, Clark, Munro); balanced parentheses tree in 2n+o(n) bits; wavelet tree O(log sigma) access, rank, select |
| Compressed suffix array and FM-index | Nearly nH_k(T) bits, locate O(log**eps n) per occurrence, count O(m) with backward search |
| Cartesian tree | Build from array in O(n) with a stack; supports RMQ via LCA |
| Union-find lower bound | Fredman and Saks: Omega(alpha(n)) amortised in the cell-probe model |


==================== GRAPH AND NETWORK ALGORITHMS ====================

Graph Traversal and Shortest Paths (graph-theoretic definitions are in graph-theory):

| Algorithm | Complexity and conditions |
|---|---|
| **Traversal** | |
| BFS and DFS | O(V+E) with adjacency lists, O(V**2) with matrix; BFS gives shortest hop distance; DFS gives edge classification, finish times |
| Topological sort | O(V+E) by DFS finish order or Kahn's algorithm; exists iff acyclic |
| Strongly connected components | Tarjan (low-link) and Kosaraju (two DFS) in O(V+E); Gabow path-based variant |
| Biconnected components, bridges, articulation points | O(V+E) by DFS low-link (Hopcroft-Tarjan) |
| 2-SAT | O(V+E) via implication-graph SCC; satisfiable iff no x and not-x in the same component |
| Euler circuit | Hierholzer O(E); exists iff all degrees even and edges connected (undirected) |
| Bipartiteness test | O(V+E) by BFS 2-colouring; odd cycle certificate |
| **Single-source shortest paths** | |
| Dijkstra with binary heap | O((V+E) log V); nonnegative weights required; failure with negative edges |
| Dijkstra with Fibonacci heap | O(E + V log V) |
| Dijkstra for integer weights | Word-RAM: O(E + V log log V) via integer priority queues (Thorup); Dial buckets O(E + VC) for weights <= C |
| Bellman-Ford | O(VE); detects negative cycles reachable from source; V-1 rounds suffice; Yen and queue-based (SPFA) improve practice but keep O(VE) worst case |
| Negative weights: Goldberg-Radzik, BFCT | Practical O(VE) worst-case heuristics; Bernstein-Nanongkai-Wulff-Nilsen O(E log**8 V log W) (2022) near-linear |
| DAG shortest paths | O(V+E) in topological order; also longest path in DAG |
| 0-1 BFS | O(V+E) with deque for weights in {0,1} |
| A* | Optimal with admissible heuristic (consistent heuristic avoids reopening); exponential in solution depth worst case; IDA* uses O(d) memory |
| Bidirectional search | Two frontiers each to depth d/2, reduces b**d to 2 b**(d/2) |
| Contraction hierarchies, hub labels | Road networks: preprocess minutes, queries microseconds; labels size about 100 per vertex |
| Delta-stepping | Parallel SSSP with bucket width delta; average work O(n + m + d_max L) for random weights |
| **All-pairs shortest paths** | |
| Floyd-Warshall | Theta(V**3); handles negative edges without negative cycles; d_ij**(k)=min(d_ij**(k-1), d_ik**(k-1)+d_kj**(k-1)); negative cycle iff some d_ii<0 |
| Johnson's algorithm | O(VE + V**2 log V): Bellman-Ford reweighting w'(u,v)=w+h(u)-h(v) then V Dijkstras |
| Seidel's algorithm | Unweighted undirected APSP in O(V**omega log V) with matrix multiplication |
| Zwick and Williams | APSP for general weights in O(n**3 / 2**Omega(sqrt(log n))) (Williams 2014) |
| APSP hypothesis | No O(n**(3-eps)) algorithm for real-weighted APSP; equivalent to min-plus product, negative triangle, replacement paths |
| Min-plus matrix product | O(n**3 / 2**(Omega(sqrt(log n)))) general; O~(n**((3+omega)/2)) for bounded weights (Zwick) |
| Transitive closure | O(V*E) by BFS or O(V**omega) via Boolean matrix multiplication; Warshall O(V**3) |
| Diameter approximation | Roditty-Vassilevska Williams: 3/2-approximation in O~(m sqrt n); no 3/2 - eps in O(m**(2-eps)) under SETH |
| Shortest paths in planar graphs | O(n) SSSP (Henzinger et al. 1997); distance oracles O(n log n) space, O(log n) query for exact planar |

Minimum Spanning Trees, Matching and Flows:

| Algorithm | Complexity and conditions |
|---|---|
| **Minimum spanning tree** | |
| Kruskal | O(E log E) = O(E log V), sort plus union-find; O(E alpha) after sorting |
| Prim with heap | O(E log V) binary; O(E + V log V) Fibonacci; O(V**2) dense array |
| Boruvka | O(E log V), at least halves components per round; parallel friendly |
| Karger-Klein-Tarjan | Expected O(E) randomised MST using sampling and verification |
| Chazelle | O(E alpha(E,V)) deterministic with soft heaps; Pettie-Ramachandran optimal deterministic, complexity unknown |
| MST verification | Linear time (Dixon-Rauch-Tarjan, King) |
| MST properties | Cut property (lightest crossing edge in some MST), cycle property (heaviest edge of cycle excluded); unique if distinct weights; MST minimises bottleneck |
| Second-best MST | O(E + V log V) |
| Directed MST (arborescence) | Chu-Liu/Edmonds O(VE), Gabow et al. O(E + V log V) |
| Steiner tree | NP-hard; 2-approx by MST on metric closure, 1.39-approx (Byrka et al.), ln 4 + eps ~ 1.386; Dreyfus-Wagner O(3**k n) with k terminals |
| **Maximum flow** | |
| Ford-Fulkerson | O(E f) with integer capacities and maximum flow value f; may fail to terminate with irrational capacities |
| Edmonds-Karp | O(V E**2); shortest augmenting paths, each edge critical O(V) times |
| Dinic | O(V**2 E) general, O(E min(V**(2/3), E**(1/2))) for unit capacities, O(E sqrt V) for unit networks (each vertex one in or out edge of capacity 1) |
| Capacity scaling | O(E**2 log U) (Edmonds-Karp scaling), O(VE log U) with Gabow |
| Push-relabel (Goldberg-Tarjan) | O(V**2 E) generic, O(V**3) FIFO, O(V**2 sqrt E) highest-label; global relabeling and gap heuristic essential in practice |
| King-Rao-Tarjan, Orlin | O(VE) max flow (Orlin 2013 with Malhotra-Kumar-Maheshwari for dense) |
| Almost-linear max flow | Chen-Kyng-Liu-Peng-Probst Gutenberg-Sachdeva 2022: m**(1+o(1)) time for min-cost flow, hence max flow |
| Max-flow min-cut theorem | Value of maximum s-t flow equals capacity of minimum s-t cut; integral capacities give integral maximum flow |
| Min-cut global | Stoer-Wagner O(VE + V**2 log V); Karger contraction succeeds with probability >= 2/(n(n-1)); Karger-Stein O(n**2 log**3 n) |
| Gomory-Hu tree | n-1 max-flow computations (Gusfield) give a tree encoding all-pairs min cuts; min s-t cut for any pair is the minimum edge on the tree path |
| Min-cost flow | Successive shortest paths O(f (E+V log V)); cost scaling O(VE log(VC)); network simplex practical; strongly polynomial Orlin O(E log V (E+V log V)) |
| Circulations with demands | Reduce to max flow via super-source and super-sink; Hoffman's circulation theorem feasibility |
| Multi-commodity flow | LP; fractional versions solved by Garg-Konemann (1+eps)-approx in O~(m**2/eps**2) |
| **Matching** | |
| Bipartite matching Hopcroft-Karp | O(E sqrt V) maximum cardinality; phases of shortest augmenting paths, O(sqrt V) phases |
| Hungarian algorithm | O(n**3) for n x n assignment; Kuhn-Munkres with potentials |
| Bipartite matching in near-linear time | Chuzhoy and others: m**(1+o(1)) via max flow; Mucha-Sankowski O(n**omega) |
| Edmonds blossom | O(V**3) general matching; Micali-Vazirani O(E sqrt V) |
| Tutte-Berge formula | Maximum matching size = (1/2) min over U of (n + \|U\| - odd(G-U)) |
| Perfect matching via determinant | Tutte matrix: perfect matching iff det of random-substitution Tutte matrix nonzero w.h.p. (Lovasz), RNC algorithm (Mulmuley-Vazirani-Vazirani) |
| Stable matching (Gale-Shapley) | O(n**2); man-optimal and woman-pessimal; at most n**2 - 2n + 2 proposals; stable matchings can number exponentially many |
| Weighted general matching | O(V E + V**2 log V) (Gabow), O(V**3) Edmonds; blossom algorithm LP duality |

Further Graph Algorithms:

| Problem | Algorithm and complexity |
|---|---|
| **Coloring, cliques, independent sets** | |
| Graph colouring exact | Chromatic number by inclusion-exclusion in O*(2**n) (Bjorklund-Husfeldt-Koivisto) |
| Greedy colouring | Uses at most Delta+1 colours; Brooks: at most Delta unless complete or odd cycle |
| Maximum clique exact | Bron-Kerbosch worst case O(3**(n/3)) maximal cliques (Moon-Moser tight); O*(1.2109**n) (Robson) for independent set |
| Maximum independent set | Not approximable within n**(1-eps) unless P=NP (Hastad, Zuckerman); exact O*(1.1996**n) (Xiao-Nagamochi) |
| Planar graph problems | Four-colour theorem O(n**2) colouring (Robertson et al.); linear planarity test (Hopcroft-Tarjan); Baker's approximation schemes on planar graphs |
| **Connectivity and decomposition** | |
| Tree decomposition and treewidth | Computing treewidth NP-hard; Bodlaender O(2**O(k**3) n) for fixed k; many NP-hard problems solvable in O(f(k) n) on tree decompositions |
| Cographs, chordal graphs | Chordal recognition O(V+E) by maximum cardinality search; perfect elimination ordering; colouring, clique, independent set in polynomial time on perfect graphs |
| Interval graphs | Colouring by earliest end-time greedy, number of colours = max clique; interval scheduling by EDF is optimal |
| Planar separator | Lipton-Tarjan: every planar graph has separator of O(sqrt n) vertices dividing into parts of size at most 2n/3; gives O(n**1.5) nested-dissection fill |
| Spectral partitioning | Fiedler vector; Cheeger inequality lambda2/2 <= h <= sqrt(2 lambda2) for conductance h |
| **Other classics** | |
| Travelling salesman | Held-Karp O(n**2 2**n) time, O(n 2**n) space; Christofides 3/2-approx (metric); Karlin-Klein-Oveis Gharan 3/2 - 10**(-36); Euclidean PTAS (Arora, Mitchell) |
| Hamiltonian cycle | Exact O*(2**n) DP; randomised O*(1.657**n) (Bjorklund) for undirected |
| Longest path | Colour coding finds simple path of length k in O(2**O(k) n) expected |
| Eulerian vs Hamiltonian | Euler circuit polynomial; Hamiltonian cycle NP-complete |
| Graph isomorphism | Babai quasipolynomial n**O(log**c n) (2016); polynomial for bounded degree (Luks), planar (Hopcroft-Wong), bounded treewidth |
| Subgraph isomorphism | NP-complete in general; O(n**(k omega/3 + O(1))) detect k-clique-like patterns (Nesetril-Poljak) |
| Triangle counting | O(n**omega) or O(m**(2 omega/(omega+1))) (Alon-Yuster-Zwick); O(m**1.5) by degree ordering |
| Minimum vertex cover | NP-hard; 2-approx by maximal matching; FPT O(1.2738**k + kn) |
| Network simplex | Pivot over spanning-tree bases for min-cost flow, exponential worst case, fast in practice |
| PageRank power iteration | Convergence rate alpha (damping), error alpha**t, O(m) per iteration |
| Betweenness centrality | Brandes O(VE) unweighted, O(VE + V**2 log V) weighted |
| Random walks and cover time | Cover time between (1+o(1)) n ln n and (4/27) n**3 for a general connected graph; hitting time <= 2 m R_eff |


==================== STRING AND TEXT ALGORITHMS ====================

Pattern Matching:

| Algorithm | Complexity and conditions |
|---|---|
| **Exact matching** | |
| Naive matching | O(nm) worst case, n text and m pattern length; average O(n) for random text over alphabet of size >= 2 |
| Knuth-Morris-Pratt | O(n+m) time, O(m) space; failure function f[i]= length of longest proper border of P[0..i]; at most 2n-m comparisons; verified failure function against brute-force borders |
| KMP failure function construction | Amortised O(m): k only increases by 1 per character and decreases via f; total character comparisons <= 2m-3 |
| Border and period | Pattern has period p iff it has a border of length m-p; shortest period = m - f[m-1] |
| Fine-Wilf theorem | If string has periods p and q and length >= p+q-gcd(p,q) then gcd(p,q) is a period; bound tight |
| Boyer-Moore | Bad-character and good-suffix rules; O(n/m) best case, worst O(nm) (O(n+m) with Galil rule); at most 3n comparisons (Cole 1994 with strong good suffix) |
| Boyer-Moore-Horspool | Bad-character shift on last character only; average sublinear O(n/m) for large alphabets, worst O(nm) |
| Sunday and Raita | Variants shifting by the character after the window; practical |
| Rabin-Karp | Rolling hash, expected O(n+m), worst O(nm); hash h = sum P[i] b**(m-1-i) mod q; false positive probability about m/q for random prime q; multi-pattern O(n + k) expected |
| Z-algorithm | Z-array in O(n): Z[i] = longest common prefix of S and S[i..]; matching via Z on P + $ + T |
| Two-way algorithm (Crochemore-Perrin) | O(n+m) time with O(1) extra space, uses critical factorisation; basis of glibc memmem |
| Galil-Seiferas and Crochemore-Perrin | Constant-space linear-time matching |
| Aho-Corasick | Multi-pattern matching in O(n + m_total + z) for z occurrences; trie plus failure links and output links; build O(m_total sigma) with automaton |
| Commentz-Walter | Boyer-Moore-style multi-pattern with sublinear average |
| Wu-Manber | Shift tables for multiple patterns, used in agrep |
| Bitap (shift-or, Baeza-Yates-Gonnet) | O(n ceil(m/w)) with bit-parallel states; supports k mismatches or edits (Wu-Manber) in O(k n ceil(m/w)) |
| BNDM and BDM | Backward nondeterministic dawg matching, average O(n log_sigma m / m) |
| Pattern matching with wildcards | Fischer-Paterson via FFT, O(n log m) (O(n log n)); no known linear time |
| Matching with mismatches (k) | Landau-Vishkin O(nk) with suffix tree LCE; Amir-Lewenstein-Porat O(n sqrt(k log k)); Galil-Giancarlo |
| Approximate matching (k edits) | Ukkonen cutoff O(kn) DP, Myers bit-vector O(n ceil(m/w)), Landau-Vishkin O(kn) |
| Parameterised and order-preserving matching | Baker's p-match via parent encoding, O(n log sigma); order-preserving via rank encoding O(n log m) |
| 2D pattern matching | Baker and Bird O(n**2 + m**2 log sigma) with Aho-Corasick on rows and KMP on columns |
| Lyndon factorisation | Duval's algorithm O(n) time O(1) space; unique decomposition into non-increasing Lyndon words (Chen-Fox-Lyndon) |
| Minimal rotation of string | Booth O(n), Duval or Lyndon-based; also lexicographically smallest rotation |
| Manacher | Longest palindromic substring in O(n); all palindromic substrings radii in Theta(n) time |
| Palindromic tree (eertree) | O(n) time and space, at most n distinct palindromic substrings in a string of length n |
| Run counting | Number of runs (maximal repetitions) is < n (runs theorem, Bannai et al.); sum of exponents < 3n |
| Squares in strings | Crochemore: all primitively rooted squares in O(n log n) time; their number is Theta(n log n) in the worst case (Fibonacci words) |
| Number of distinct squares | At most 2n distinct square substrings in a word of length n (Fraenkel-Simpson 1998); conjectured n |

Suffix Structures and Compression:

| Structure | Statement |
|---|---|
| **Suffix structures** | |
| Suffix tree | Compacted trie of all suffixes, at most 2n nodes; built in O(n) (Weiner 1973, McCreight 1976, Ukkonen 1995) over constant or integer alphabet; O(n log sigma) comparison-based |
| Suffix array | Sorted suffix indices; construct in O(n) (Karkkainen-Sanders, Ko-Aluru, SA-IS Nong-Zhang-Chan); DC3 skew algorithm T(n)=T(2n/3)+O(n) |
| LCP array | Kasai O(n) from SA and rank arrays; sum of Phi array argument gives amortised 2n |
| Burrows-Wheeler transform | Last column of sorted rotations; invertible with LF mapping; basis of bzip2 and FM-index; computed from SA in O(n) |
| FM-index | BWT + rank structure; count occurrences of P in O(m) steps (backward search), space nH_k + o(n log sigma) |
| Suffix automaton (DAWG) | Minimal DFA of all suffixes, at most 2n-1 states and 3n-4 transitions (n>=3); online O(n) build |
| Number of distinct substrings | Sum over suffixes of n - i - LCP[i]; computable in O(n) from SA and LCP |
| Longest repeated substring | Maximum LCP value, O(n) from SA |
| Longest common substring | Generalised suffix tree or SA in O(n+m); lower bound by sorting model Omega(n) |
| Longest common extension (LCE) | O(1) query after O(n) preprocessing via SA, LCP and RMQ |
| Longest common subsequence | O(nm) DP; Hunt-Szymanski O((r+n) log n) with r matches; Masek-Paterson O(n**2/log n); no O(n**(2-eps)) algorithm under SETH (Abboud et al., Bringmann-Kunnemann) |
| Longest increasing subsequence | O(n log n) by patience sorting with binary search; Omega(n log n) in comparison model (Fredman) |
| Shortest common superstring | NP-hard; greedy is 3.5-approx proven, 2-approx conjectured (Blum et al., Kaplan-Shafrir); best 2.466 approx (Englert et al.) |
| Suffix sorting lower bound | Omega(n log n) in comparison model, O(n) for integer alphabet |
| Burrows-Wheeler compression | Move-to-front plus run-length plus Huffman or arithmetic coding after BWT; compression to n H_k + o(n) bits |
| **Compression** | |
| Huffman coding | Optimal prefix code in O(n log n), O(n) for presorted weights with two queues; average length L satisfies H <= L < H + 1 |
| Kraft inequality | Prefix code lengths l_i exist iff sum 2**(-l_i) <= 1; equality for complete codes |
| Arithmetic and range coding | Within 2 bits of entropy total for the whole message; ANS achieves arithmetic-coding efficiency with table speed (tANS, rANS) |
| Lempel-Ziv LZ77 and LZ78 | Asymptotically optimal for stationary ergodic sources; LZ77 parse in O(n) with suffix tree; LZ78 trie dictionary |
| LZ complexity | Number of LZ78 phrases c(n) satisfies c log2 c <= n H(1+o(1)) for entropy rate H |
| Grammar-based compression | Smallest grammar problem is NP-hard, approximation ratio O(log(n/g)) (Charikar et al.; Rytter), within APX-hardness 8569/8568 |
| Kolmogorov complexity | K(x) = shortest program length for x; uncomputable; incompressibility method gives average-case lower bounds (Li-Vitanyi) |
| Edit distance by DP | Levenshtein O(nm) time, O(min(n,m)) space for the value; Hirschberg recovers alignment in O(nm) time and O(n+m) space |
| Edit distance Ukkonen band | O(k min(n,m)) when distance <= k; O(n + k**2) by Landau-Vishkin with suffix-tree LCE |
| Edit distance conditional hardness | No O(n**(2-eps)) algorithm unless SETH fails (Backurs-Indyk 2015); best O(n**2 / log**2 n) (Masek-Paterson four Russians) |
| Damerau-Levenshtein | Adds adjacent transposition; optimal string alignment variant is not a metric, true variant is |
| Needleman-Wunsch and Smith-Waterman | Global and local alignment DP O(nm); affine gap penalty Gotoh with three matrices O(nm); banded versions O(kn) |
| Hamming distance | Theta(n); nearest codeword search problems |
| Dynamic time warping | O(nm) DP; Sakoe-Chiba band; also SETH-hard for strongly subquadratic (Bringmann-Kunnemann) |
| Regular expression matching | Thompson NFA simulation O(nm) time, O(m) space; DFA construction can be exponential; backtracking engines exponential worst-case |
| Context-free parsing | CYK O(n**3 \|G\|) (Chomsky normal form); Earley O(n**3), O(n**2) unambiguous, O(n) for LR(k); Valiant O(M(n)) via matrix multiplication; Lee: subcubic CFG parsing equals matrix multiplication |
| Tree edit distance | Zhang-Shasha O(n**4) worst; Demaine et al. O(n**3) worst-case optimal in decomposition strategies |


==================== DYNAMIC PROGRAMMING AND GREEDY ALGORITHMS ====================

Dynamic Programming Recurrences:

| Problem | Recurrence and complexity |
|---|---|
| **Sequences and strings** | |
| Fibonacci | F(n)=F(n-1)+F(n-2); memoised O(n) additions; matrix power or fast doubling O(log n) multiplications (F(2k)=F(k)(2F(k+1)-F(k))) |
| Longest common subsequence (Dynamic Programming Recurrence) | L[i][j]=L[i-1][j-1]+1 if a_i=b_j else max(L[i-1][j], L[i][j-1]); Theta(nm) |
| Edit distance | D[i][j]=min(D[i-1][j]+1, D[i][j-1]+1, D[i-1][j-1]+[a_i!=b_j]); D[i][0]=i, D[0][j]=j; verified against recursion on random strings over {a,b} |
| Longest increasing subsequence (Dynamic Programming Recurrence) | tails array with binary search O(n log n); DP O(n**2): L[i]=1+max L[j], j<i, a_j<a_i |
| Longest palindromic subsequence | P[i][j]=P[i+1][j-1]+2 if s_i=s_j else max(P[i+1][j], P[i][j-1]); O(n**2) |
| Maximum subarray (Kadane) | best_end=max(a_i, best_end+a_i); O(n); also prefix sum minimum |
| Word break and text justification | O(n**2) DP over break positions; Knuth-Plass minimum raggedness with monotone (SMAWK) speedups O(n) |
| Optimal alignment with gap affine | Three-state DP M, Ix, Iy, O(nm) Gotoh |
| Viterbi | delta_t(j)=max_i delta_(t-1)(i) a_ij b_j(o_t); O(T N**2) for N states, T observations; forward algorithm replaces max by sum |
| CKY and inside-outside | O(n**3 \|G\|) over spans; Bellman equation over splits |
| **Knapsack and subset problems** | |
| 0-1 knapsack | K[i][w]=max(K[i-1][w], K[i-1][w-w_i]+v_i); Theta(nW) pseudo-polynomial; FPTAS in O(n**2/eps) or O(n log(1/eps)+1/eps**2) |
| Unbounded knapsack | K[w]=max_i K[w-w_i]+v_i; O(nW) |
| Subset sum | Bitset DP O(nT/w); meet in the middle O(2**(n/2)) time and space; Horowitz-Sahni; Schroeppel-Shamir O(2**(n/2)) time, O(2**(n/4)) space; Bringmann O~(n+T) randomised |
| Partition and 3-partition | Partition weakly NP-hard (pseudo-poly O(nS)), 3-Partition strongly NP-hard |
| Coin change count | ways[a]+=ways[a-c] per coin; O(nA); minimum coins O(nA) |
| Bounded knapsack with binary splitting | Split count c into 1,2,4,...,remainder: O(nW log c); monotone queue O(nW) |
| Multi-dimensional knapsack | O(n W1 W2 ... Wd); no FPTAS unless P=NP for d>=2 |
| **Chains and trees** | |
| Matrix chain multiplication | M[i][j]=min_k M[i][k]+M[k+1][j]+p_(i-1) p_k p_j; Theta(n**3) time; Hu-Shing O(n log n) |
| Optimal binary search tree | e[i][j]=min_r e[i][r-1]+e[r+1][j]+w(i,j); O(n**3), Knuth monotonicity O(n**2) since root[i][j-1]<=root[i][j]<=root[i+1][j] |
| Optimal polygon triangulation | T[i][j]=min_k T[i][k]+T[k][j]+cost(i,k,j); O(n**3) |
| Tree DP (independent set, dominating set) | Post-order DP with states (selected, not selected), O(n) on trees; O(2**k n) on tree decompositions of width k (more for dominating set 3**k) |
| Counting binary trees, parenthesisations | C_n = (1/(n+1)) C(2n,n); DP C_(n+1)=sum C_i C_(n-i) in O(n**2) |
| **Paths and graphs** | |
| Bellman equation shortest path | d[v]=min_(u->v) d[u]+w(u,v) over DAG order; O(V+E) |
| Floyd-Warshall (Dynamic Programming Recurrence) | See graph part, DP over intermediate vertex set |
| Held-Karp TSP | C[S][j]=min_(i in S\{j}) C[S\{j}][i]+d(i,j); O(n**2 2**n) time, O(n 2**n) space |
| Bitmask DP | State set of up to 20-25 items, O(2**n n) states typical; subset convolution O(2**n n**2) (Bjorklund et al.) |
| Counting paths in grid | P[i][j]=P[i-1][j]+P[i][j-1], P=C(i+j,i) closed form; with obstacles DP O(RC) |
| Steiner tree DP (Dreyfus-Wagner) | O(3**k n + 2**k n**2 + n**3) for k terminals; Bjorklund et al. O*(2**k) for small weights |
| Chromatic polynomial and #colourings | Deletion-contraction exponential; Tutte polynomial #P-hard in general, O*(2**n) DP |
| **Optimisation of the DP itself** | |
| Knuth optimisation | Quadrangle inequality and monotone opt: reduces O(n**3) interval DP to O(n**2); requires w(a,c)+w(b,d)<=w(a,d)+w(b,c) for a<=b<=c<=d |
| Divide and conquer optimisation | dp[i][j]=min_k dp[i-1][k]+C(k,j) with monotone opt: O(m n log n) for m layers |
| Convex hull trick | dp[j]=min_i (dp[i]+b_i*x_j) with sorted slopes: O(n) or O(n log n) with Li Chao tree |
| SMAWK and totally monotone matrices | Row minima of n x m totally monotone matrix in O(n+m); Aggarwal-Klawe-Moran-Shor-Wilber |
| Monge arrays | A[i][j]+A[k][l] <= A[i][l]+A[k][j] for i<k, j<l; row minima monotone; used in LARSCH, matrix-chain speedups, concave 1D/1D DP |
| Four Russians | Block of size log n / 2 precomputed tables: edit distance O(n**2/log n), Boolean matrix product O(n**3/log n), transitive closure |
| Bit-parallel DP | Myers bit-vector edit distance O(n ceil(m/w)); LCS bit-parallel O(n ceil(m/w)) (Crochemore et al., Hyyro) |
| Space reduction | Rolling rows O(min(n,m)) values; Hirschberg divide and conquer recovers solution in O(n+m) space at a constant factor 2 more time |
| Memoisation vs tabulation | Both Theta(number of states x transition cost); memoisation computes only reachable states; recursion depth may overflow |
| Overlapping subproblems test | Number of distinct subproblems polynomial but recursion tree exponential: DP applies; optimal substructure plus overlapping |
| Principle of optimality | Bellman: an optimal policy has the property that, whatever the initial state and decision, remaining decisions are optimal for the resulting state |
| Pseudo-polynomial table size | Knapsack table nW can be exponential in input size log W |
| Aliens trick (Lagrangian relaxation) | For concave g(k), replace the constraint of exactly k items by penalty lambda and binary search lambda; O(n log C) instead of O(nk) |
| Slope trick | Maintain convex piecewise linear function by heaps of breakpoints; O(n log n) for DP with convex costs |
| Digit DP | Count numbers up to N with a digit property by DP over positions with a tight flag: O(digits x states x base) |
| Zobrist and transposition tables | Hash game states to reuse subproblems in alpha-beta search |

Greedy Algorithms and Matroids:

| Result | Statement |
|---|---|
| **Greedy-correct problems** | |
| Interval scheduling | Pick earliest finish time: maximum number of non-overlapping intervals; O(n log n) |
| Interval partitioning | Sort by start; number of rooms = maximum depth; O(n log n) |
| Scheduling to minimise lateness | Earliest deadline first optimal for one machine (Jackson's rule) |
| Huffman coding (Greedy Algorithms and Matroids) | Merge two least-weight trees; optimal prefix code by exchange argument |
| Fractional knapsack | Sort by value density; optimal; 0-1 version not greedy-solvable |
| Activity selection with weights | Not greedy; weighted interval scheduling by DP O(n log n) |
| Kruskal and Prim | Greedy MST via cut and cycle properties |
| Dijkstra | Greedy settle-the-closest with nonnegative weights |
| Coin change greedy | Optimal for canonical systems (US coins, powers of c); counterexample {1,3,4} amount 6 gives 4+1+1 vs 3+3; canonical test O(n**3) (Pearson) |
| Gas station and jump game | Single-pass greedy proofs via exchange |
| Job sequencing with deadlines | Unit-time jobs maximise profit: greedy by profit with union-find slots, O(n alpha(n)); matroid structure |
| Optimal merge pattern | Greedy two smallest files: same as Huffman |
| **Matroid theory** | |
| Matroid axioms | (E, I): empty set independent; hereditary; exchange: A,B in I, \|A\|>\|B\| implies exists x in A\B with B+x in I |
| Greedy algorithm on matroids | Sorting by weight and adding when independent yields max-weight basis; characterises matroids (Rado-Edmonds): greedy optimal for all weights iff matroid |
| Examples of matroids | Graphic (forests), linear (vector independence), uniform U(k,n), partition, transversal, laminar, gammoid |
| Rank and closure | r(A)=max independent subset size; submodular, monotone, r(A)<=\|A\|; flats are closed sets |
| Matroid intersection | Maximum common independent set of two matroids in polynomial time (Edmonds, Lawler), O(n r**1.5 ) oracle calls (Cunningham); three-matroid intersection NP-hard |
| Matroid union and partition | Max size of union of independent sets of k matroids polynomial; arboricity via Nash-Williams |
| Matroid parity | Linear matroid parity polynomial (Lovasz), general oracle matroid parity needs exponentially many queries |
| Submodular maximisation | Greedy is (1-1/e)-approx for monotone submodular under cardinality constraint (Nemhauser-Wolsey-Fisher), tight unless P=NP (Feige); 1/2 for matroid constraint greedy, 1-1/e continuous greedy (Calinescu et al.) |
| Unconstrained submodular maximisation | Double greedy 1/2 (randomised, Buchbinder et al.), tight in value-oracle model |
| Set cover greedy | H_n approx (ln n + 1), tight up to lower order unless P=NP (Dinur-Steurer: (1-eps) ln n hard) |
| Exchange argument and stays-ahead | Two standard proof schemata for greedy correctness |
| Polymatroids and greedy | Edmonds: max linear function over polymatroid base polytope solved by greedy |


==================== ALGEBRAIC AND NUMERIC ALGORITHMS ====================

Integer Arithmetic and Number-Theoretic Algorithms (number-theory holds the theorems; here costs):

| Algorithm | Complexity and facts |
|---|---|
| **Multiplication** | |
| Schoolbook multiplication | Theta(n**2) digit operations for n-digit numbers |
| Karatsuba | x y = (a b-split) with three half-size products: M(n)=3M(n/2)+O(n), Theta(n**1.585); crossover near 16-32 words |
| Toom-Cook-k | 2k-1 products of size n/k, exponent log_k(2k-1); Toom-3 1.465, Toom-4 1.404 (evaluate at 0, 1, -1, 2, inf) |
| Schonhage-Strassen | O(n log n log log n) via FFT modulo 2**N+1; used in GMP for operands above about 10**4 digits |
| Furer and Harvey-van der Hoeven | O(n log n 2**(O(log* n))) (Furer 2007); O(n log n) (Harvey-van der Hoeven 2019) |
| Fast doubling Fibonacci | O(M(n)) per level, F(n) with O(log n) steps |
| Division and reciprocal | Newton iteration x_(k+1)=x_k(2-d x_k) doubles precision each step; division cost D(n)=O(M(n)) (about 2-4 M(n)) |
| Square root and root finding | Newton for 1/sqrt(a): x_(k+1)=x_k(3-a x_k**2)/2, cost O(M(n)); integer sqrt in O(M(n)) |
| Binary splitting | Compute sum of rational terms (e, pi series) in O(M(n) log n); Chudnovsky pi to n digits in O(M(n) log**2 n) |
| Fast powering | Square-and-multiply: floor(log2 e) squarings plus popcount(e)-1 multiplications; addition chains shorter; sliding window about log2 e + log2 e/(w+1) |
| Addition chains | l(n) >= log2 n + log2 popcount(n) - 2.13 (Schonhage); l(2**k - 1) <= k-1+l(k); Scholz-Brauer conjecture |
| Montgomery and Barrett reduction | Modular multiplication without division; Montgomery REDC with R=2**k; Barrett precomputes floor(2**(2k)/m) |
| Euclid's algorithm | O(log min(a,b)) division steps; worst case on consecutive Fibonacci numbers (Lame: steps <= 5 digits(b)); average (12 ln 2/pi**2) ln n = 0.584 ln n steps |
| Extended Euclid and modular inverse | O(log**2) bit operations; inverse exists iff gcd=1 |
| Binary GCD (Stein) | O(n**2) bit operations, no divisions; half-GCD (Schonhage) O(M(n) log n) |
| Primality: Miller-Rabin | k rounds, error <= 4**(-k) for composite; deterministic with first 12 prime bases for n < 3.3e24 (Sorenson-Webster); under GRH bases up to 2 ln**2 n |
| Primality: AKS | Deterministic O~(log**6 n) (Lenstra-Pomerance, O~(log**6)), proving PRIMES in P (2002) |
| Primality: ECPP | Heuristic O~(log**4 n), produces certificates; used for records |
| Sieve of Eratosthenes | O(n log log n) time, O(n) space; linear sieve O(n); segmented sieve O(sqrt n) space and cache-friendly |
| Integer factoring | Trial division O(sqrt n); Pollard rho O(n**(1/4)) expected; Pollard p-1; ECM L[1/2]; quadratic sieve L[1/2,1]; number field sieve L[1/3, (64/9)**(1/3)] = 1.923; Shor polynomial on quantum computer |
| Discrete logarithm | Baby-step giant-step O(sqrt(n)) time and memory; Pollard rho O(sqrt n) O(1) memory; Pohlig-Hellman reduces to prime-power factors; index calculus L[1/2] for F_p and L[1/3] with NFS |
| Chinese remaindering | Garner mixed-radix O(k**2); fast CRT O(M(n) log k); used for modular matrix and determinant computations |
| Modular exponentiation | O(log e) modular multiplications; Chinese remainder speed-up by 4 for RSA decryption |
| Fast Fourier transform | See FFT entry; radix-2 uses (n/2) log2 n complex multiplications and n log2 n additions; split-radix 4 n log2 n - 6 n + 8 real operations |
| Number-theoretic transform | FFT over Z_p with p = c 2**k + 1 (998244353 = 119 2**23 + 1, primitive root 3); exact convolution for lengths up to 2**23; three-prime NTT with CRT for large coefficients |

Matrix and Polynomial Algorithms:

| Algorithm | Complexity and facts |
|---|---|
| **Matrix multiplication** | |
| Naive multiplication | n**3 multiplications and n**3 - n**2 additions |
| Strassen | 7 multiplications for 2x2 blocks, verified numerically on random integer 2x2 matrices; O(n**2.807); additions 18 (Winograd form 15) |
| Winograd form of Strassen | 7 multiplications and 15 additions per level (Winograd 1971); numerically same exponent, slightly larger error constants |
| Strassen stability | Forward error bound normwise \|\|C^-C\|\| <= c n**(log2 12) u \|\|A\|\| \|\|B\|\|, weaker than componentwise error of naive; practical cutoff n0 about 64-512 |
| Pan, Bini, Schonhage, Coppersmith-Winograd | omega < 2.796 (Pan), 2.55 (Schonhage), 2.376 (CW 1990), 2.3728596 (Alman-Vassilevska Williams), 2.371866 (2024); only the first few are practical |
| Laser method and recent exponents | Alman et al. omega < 2.371339 (2024) via asymmetric hashing; improvements are galactic |
| Tensor rank view | 2x2 matrix multiplication has tensor rank 7 (Winograd, Hopcroft-Kerr), border rank 7; 3x3 rank between 19 and 23 (Laderman 23); AlphaTensor found 47 multiplications for 4x4 mod 2 and later 48 for complex |
| Strassen-like bound | Recursive algorithm using r multiplications on k x k blocks gives exponent log_k r; Laderman 3x3 with 23 gives 2.854 |
| Matrix inversion, LU, determinant | All O(n**omega) equivalent to matrix multiplication (Bunch-Hopcroft); Gaussian elimination n**3/3 multiplications; Bareiss fraction-free O(n**3) integer operations |
| Parallel matrix multiplication | 2.5D algorithms reduce communication to O(n**2 / p**(2/3)) words per processor at cost of 3x memory; Cannon 2D uses O(n**2 / sqrt p) |
| Boolean matrix multiplication | O(n**omega) via integers; combinatorial O(n**3 / log**4 n) (Yu); Four Russians O(n**3 / log n) |
| Matrix-vector product | n**2 operations; online version needs n**(3-o(1)) under OMv |
| Sparse matrix-vector product | O(nnz) with CSR; memory-bound, intensity about 0.25 flops per byte |
| Determinant over integers | O~(n**omega) bit-operations scale (Storjohann); characteristic polynomial O(n**omega) (Keller-Gehrig, Pernet-Storjohann) |
| Fast linear system solving | Dixon p-adic lifting O(n**3 log) for exact rational solutions; Wiedemann and Lanczos for sparse systems O(n nnz) |
| Smith and Hermite normal form | Polynomial time with coefficient control (Kannan-Bachem); modular methods |
| **Polynomials and FFT** | |
| Polynomial multiplication | Schoolbook n**2; Karatsuba n**1.585; FFT O(n log n) with n log2 n butterfly count |
| Polynomial evaluation | Horner n multiplications and n additions, optimal for general polynomials (Pan, Winograd); Estrin parallel scheme depth log n |
| Multipoint evaluation | O(M(n) log n) via subproduct tree (Borodin-Moenck); inverse by interpolation O(M(n) log n) |
| Polynomial division and GCD | Newton inversion O(M(n)); fast GCD O(M(n) log n) (half-GCD) |
| Polynomial factoring over finite fields | Berlekamp, Cantor-Zassenhaus O(n**2 log q) expected; Kaltofen-Shoup subquadratic; Lenstra-Lenstra-Lovasz for Q[x] polynomial time |
| Resultants and subresultants | Computed by Euclidean-like algorithm, O(M(n) log n) fast |
| Chebyshev and Fast cosine transform | DCT via FFT in O(n log n) |
| Fast convolution | Overlap-add and overlap-save for long signals; Bluestein chirp-z for prime lengths O(n log n) |
| Number-theoretic FFT lengths | Cooley-Tukey radix-2 n=2**k; mixed radix factors; Rader for prime length via cyclic convolution; Winograd short transforms |
| FFT lower bounds | n log2 n / 2 additions in linear model with bounded coefficients (Morgenstern); no better than Theta(n log n) known for general case |
| Polynomial interpolation | Newton divided differences O(n**2); Lagrange barycentric O(n) evaluation; Fast O(M(n) log n) |
| Karatsuba for polynomials | Same T(n)=3T(n/2)+O(n); Kronecker substitution packs polynomial multiplication into integer multiplication |
| Sparse polynomial multiplication | Output-sensitive O(t log t) or randomised (Cole-Hariharan, Roche) |
| Symbolic algorithms | Groebner basis doubly exponential worst case in the number of variables, singly exponential for zero-dimensional systems (Lazard, F4/F5 degree bounds) |
| Lattice reduction | LLL: O(n**2 log B) swaps in dimension n for basis vectors of norm <= B, output first vector within 2**((n-1)/2) of the shortest; BKZ and sieving give better quality at higher cost |
| Linear programming | Simplex exponential worst case (Klee-Minty), polynomial smoothed; ellipsoid Khachiyan polynomial; interior point O(sqrt(n) L) iterations; Lee-Sidford O~(sqrt(rank)) iterations |


==================== RANDOMISED ALGORITHMS ====================

Randomised Algorithm Principles:

| Item | Statement |
|---|---|
| **Classes of randomised algorithms** | |
| Las Vegas | Always correct, running time random; expected time bound; convert to Monte Carlo by stopping and returning arbitrary answer |
| Monte Carlo | Fixed time, error probability bounded; one-sided (RP, co-RP) or two-sided (BPP) error |
| Error reduction | k independent runs: one-sided error p becomes p**k; two-sided error 1/3 becomes exp(-Omega(k)) by majority (Chernoff) |
| Yao's minimax principle | Worst-case expected cost of best randomised algorithm >= expected cost of best deterministic algorithm under any input distribution; used for lower bounds |
| Derandomisation methods | Conditional expectations, pairwise independence (O(log n) bits), small-bias spaces, expander walks, Nisan-Wigderson generators |
| Pairwise independent hashing | h(x)=(a x + b) mod p gives pairwise independent values using 2 log p random bits; Chebyshev suffices for many variance arguments |
| k-wise independence | Polynomials of degree k-1 over F_p; k log p bits |
| Probabilistic recurrences (Karp) | If a step reduces size n to n-X with E[X] >= m(n) for increasing m, expected number of steps is at most integral(1..n) dx/m(x) and the number of steps is concentrated around this value |
| Principle of deferred decisions | Reveal random bits only when needed; used in analysis of quicksort, hashing, random graphs |
| Probabilistic method | Existence by P>0; Lovasz local lemma: events with dependency degree d and probability p, e p (d+1) <= 1 gives positive probability none occurs; algorithmic by Moser-Tardos |
| Random sampling and sparsification | Karger edge sampling preserves all cuts within 1 +- eps using O(n log n/eps**2) edges; spectral sparsifiers O(n/eps**2) edges (Batson-Spielman-Srivastava) |
| Random walks and mixing | Ergodic chain with spectral gap gamma mixes in O((1/gamma) log(1/(pi_min eps))); coupling and conductance bounds |
| MCMC counting | FPRAS from rapidly mixing chain via self-reducibility: permanent of nonneg matrices (Jerrum-Sinclair-Vigoda), matchings, volume of convex bodies O*(n**3) membership calls |
| Monte Carlo integration | Error O(1/sqrt N) independent of dimension; quasi-Monte Carlo O((log N)**d / N) (Koksma-Hlawka) |
| **Named randomised algorithms** | |
| Randomised quicksort | Expected 2 n ln n - O(n) comparisons for any input; see AVERAGE-CASE table |
| Randomised select | Expected at most 3.39 n comparisons for the median; Floyd-Rivest n + min(k,n-k) + o(n) |
| Karger min-cut | Contraction until two vertices remain; success probability >= 2/(n(n-1)); O(n**2 log n) repetitions give high probability; at most C(n,2) minimum cuts |
| Karger-Stein | Recursive contraction to n/sqrt 2: success probability Omega(1/log n), total O(n**2 log**3 n) |
| Freivalds' algorithm | Verify AB=C in O(n**2) per trial with random 0/1 vector, error <= 1/2 per trial |
| Schwartz-Zippel lemma | Nonzero polynomial of total degree d over a set S: probability of zero at random point <= d/\|S\|; basis of identity testing, Tutte matching test |
| Polynomial identity testing | In RP via Schwartz-Zippel; deterministic algorithm in P unknown (Kabanets-Impagliazzo: implies circuit lower bounds) |
| Rabin-Karp and fingerprinting | Equality by random prime mod: error probability about (log n)/ #primes in range |
| Miller-Rabin | One-sided error at most 1/4 per base; RP algorithm for COMPOSITES |
| Solovay-Strassen | Error at most 1/2 per round via Jacobi symbol and Euler criterion |
| Randomised rounding | LP solution x_i taken as probability: set cover O(log n) ratio, MAX-SAT 1-1/e (with random x), combined 3/4 (Goemans-Williamson) |
| Goemans-Williamson MAX-CUT | SDP rounding by random hyperplane: ratio alpha_GW = min 2 theta/(pi(1-cos theta)) = 0.87856...; optimal under UGC (Khot et al.) |
| Randomised incremental construction | Expected O(n log n) for Delaunay triangulation, convex hull in 2D/3D, O(n) for linear programming in fixed dimension (Seidel O(d! n), Clarkson, Matousek-Sharir-Welzl subexponential O(d n + e**(O(sqrt(d log n))))) |
| Random sampling for geometric algorithms | epsilon-nets of size O((d/eps) log(1/eps)) (Haussler-Welzl) for VC-dimension d |
| Skip list and treap | Randomised balancing replaces rotations |
| Randomised hashing | Universal, perfect, cuckoo; see hashing table |
| Randomised primality and identity testing | RP and co-RP algorithms, now derandomised for primality (AKS), not for PIT |
| Monte Carlo tree search | UCT picks arm maximising mean + c sqrt(ln N / n); regret bound O(sqrt(K T log T)) for UCB1 in bandit setting |
| Randomised 2-SAT and WalkSAT | Papadimitriou: random walk fixes a violated clause; expected O(n**2) steps for satisfiable 2-SAT; 3-SAT walk in O((4/3)**n) (Schoning) |
| Schoning 3-SAT | Restart random assignment then 3n flips: success per try >= (3/4)**n/ poly, total O*((4/3)**n) = O*(1.3334**n); PPSZ improves to O*(1.308**n) |
| Random hyperplane projection | Johnson-Lindenstrauss: m = O(log n / eps**2) dimensions preserve all pairwise distances within 1 +- eps; Gaussian, sparse (Achlioptas), fast JL (FFT) variants |
| Random walks in graphs | s-t connectivity in undirected graphs in RL via random walk (Aleliunas et al.), deterministically in L (Reingold 2005) |
| Randomised parallel algorithms | RNC: Tutte-matrix perfect matching, Luby's MIS in O(log n) rounds expected, O(log**2 n) depth |
| Luby's maximal independent set | Each round random priorities; expected constant fraction of edges removed; O(log n) rounds w.h.p. |
| Sample complexity of property testing | Testing dense graph properties with poly(1/eps) queries (Goldreich-Goldwasser-Ron); testing sortedness O(log n/eps) queries |
| Online algorithms and randomisation | Randomisation helps against oblivious adversary (marking H_k vs k), no help against adaptive online adversary beyond deterministic (Ben-David et al.) |
| Streaming algorithms | Morris counter approximates count in O(log log n) bits; AMS F2 estimator O(1/eps**2 log(1/delta)) words; distinct elements O(1/eps**2 + log n) bits (Kane-Nelson-Woodruff) |
| Equality in communication complexity | Deterministic Theta(n) bits for n-bit equality; private-coin randomised Theta(log n); public-coin randomised O(1) |


==================== APPROXIMATION ALGORITHMS AND INAPPROXIMABILITY ====================

Approximation Ratios of Named Problems:

| Problem | Best known ratio and conditions |
|---|---|
| **Covering and packing** | |
| Vertex cover | 2 by maximal matching or LP rounding; 2 - Theta(1/sqrt(log n)) (Karakostas); hard below 1.3606 (Dinur-Safra) and below 2 - eps under UGC (Khot-Regev) |
| Set cover | H_n <= ln n + 1 greedy; no (1-eps) ln n unless P=NP (Dinur-Steurer); f-approximation via LP for frequency f |
| Hitting set and dominating set | Equivalent to set cover; ln n + 1 greedy |
| Max coverage | 1 - 1/e = 0.632 by greedy, tight (Feige) |
| Bin packing | First Fit Decreasing 11/9 OPT + 6/9; First Fit 1.7 OPT; asymptotic FPTAS (de la Vega-Lueker); Karmarkar-Karp OPT + O(log**2 OPT) additive; NP-hard to better than 3/2 absolute |
| Knapsack | FPTAS in O(n**2/eps) or O(n log(1/eps) + 1/eps**2); greedy by density with best single item is 2-approximate |
| Maximum independent set and clique | n**(1-eps) hard (Hastad, Zuckerman); O(n (log log n)**2 / log**3 n) (Feige) upper |
| Scheduling makespan P\|\|Cmax | List scheduling 2-1/m (Graham); LPT 4/3 - 1/(3m); PTAS (Hochbaum-Shmoys), EPTAS (Jansen) |
| Unrelated machines R\|\|Cmax | 2 by LP rounding (Lenstra-Shmoys-Tardos), hard below 3/2 |
| **Routing and tours** | |
| Metric TSP | Christofides-Serdyukov 3/2; Karlin-Klein-Oveis Gharan 3/2 - 10**(-36); hardness 123/122 (Karpinski-Lampis-Schmied) |
| Asymmetric TSP | O(1) approximation (Svensson-Tarnawski-Vegh, 506); Omega(1) hardness 75/74 |
| Euclidean TSP | PTAS (Arora; Mitchell): (1+eps) in n (log n)**O(1/eps) time in the plane |
| TSP without triangle inequality | No constant ratio unless P=NP (gap reduction from Hamiltonian cycle) |
| Steiner tree (Approximation Ratios of Named ) | 2 by MST on terminals; 1.39 via iterative LP randomised rounding (Byrka et al.); APX-hard (hardness 96/95) |
| k-center | 2 by farthest-first traversal (Gonzalez, Hochbaum-Shmoys); hard below 2 |
| k-median | 2.675 (Byrka et al.), 2.611 with Cohen-Addad et al. improvements; hard below 1+2/e |
| Facility location (metric) | 1.488 (Li), hard below 1.463 (Guha-Khuller) |
| k-means | 9+eps local search (Kanungo et al.), 6.357 (Ahmadian et al.); k-means++ expected O(log k) |
| **Cuts and constraint satisfaction** | |
| MAX-CUT | Goemans-Williamson 0.87856 via SDP, random cut 1/2; optimal under UGC; NP-hard to better than 16/17 (Hastad) |
| MAX-SAT | Johnson 1/2, Yannakakis 3/4, Goemans-Williamson 3/4, Avidor et al. 0.8434; max-3-SAT 7/8 by random assignment, tight unless P=NP (Hastad) |
| MAX-2-SAT | 0.9401 (Lewin-Livnat-Zwick), hard 21/22 |
| Sparsest cut and balanced separator | O(sqrt(log n)) (Arora-Rao-Vazirani); UGC hard for any constant |
| Multiway cut | 1.2965 (Sharma-Vondrak), 2 - 2/k simple |
| Multicut | O(log n) (Garg-Vazirani-Yannakakis) |
| Minimum bisection | O(log n) (Racke) via oblivious routing and tree decompositions |
| Unique Games Conjecture | For every eps, delta it is NP-hard to distinguish 1-eps satisfiable from delta satisfiable unique games; implies tight bounds for vertex cover (2), MAX-CUT, sparsest cut |
| Label cover and PCP theorem | PCP theorem: NP = PCP(log n, O(1)); implies no PTAS for MAX-3SAT unless P=NP (Arora et al.) |
| Hastad's 3-bit PCP | Linear equations mod 2 with 3 variables: 1/2 + eps is hard to beat; 7/8 + eps hard for MAX-3SAT |
| **Graph problems** | |
| 3-dimensional matching and 3-set packing | 4/3 + eps (Cygan 2013), NP-hard to approximate within 95/94 |
| Graph colouring | O(n (log log n)**2 / log**3 n) (Halldorsson), hard n**(1-eps) (Zuckerman) |
| Feedback vertex set | 2 (Bafna-Berman-Fujito); FPT O(3.46**k) |
| Minimum degree spanning tree | OPT+1 (Furer-Raghavachari) |
| Shortest superstring | 2.466 via cycle cover + reduction; greedy 3.5; conjectured 2 for greedy |
| Disjoint paths | Edge-disjoint paths in directed graphs O(sqrt n)-approx, no n**(1/2 - eps) hardness |
| Minimum Steiner network (survivable) | 2 by Jain's iterative rounding on the cut LP (half-integral extreme point); matched by primal-dual (Williamson et al.) |
| Maximum cut in dense graphs | PTAS via sampling (Arora-Karger-Karpinski) |

Approximation Schemes and Techniques:

| Concept | Statement |
|---|---|
| **Scheme classes** | |
| PTAS, EPTAS, FPTAS | PTAS: time n**f(1/eps); EPTAS: f(1/eps) n**c; FPTAS: poly(n,1/eps); FPTAS implies pseudo-polynomial and weak NP-hardness; strongly NP-hard has no FPTAS unless P=NP |
| APX and MaxSNP | APX: constant ratio; APX-hard problems have no PTAS unless P=NP (via L-reductions and PCP) |
| Gap reduction and gap introduction | Reduce SAT to instance with OPT >= a or OPT <= a/rho; hardness of rho-approximation |
| L-reduction | Maps instances x -> x' with OPT' <= alpha OPT and solutions back with error <= beta times error; preserves PTAS |
| PTAS for Euclidean problems | Quadtree dissection with portals and dynamic programming (Arora); Mitchell guillotine subdivision |
| Baker's technique | Planar graph problems with (1+eps) via outerplanar of treewidth O(1/eps): k=1/eps shifts, take best of k layer-deletion; O(2**O(1/eps) n) time |
| Bidimensionality | PTAS and subexponential FPT on H-minor-free graphs via grid theorems |
| Scaling and rounding | Knapsack FPTAS: scale values by eps v_max/n, DP on rounded values, loss <= eps OPT |
| Shifting for geometric packing | Hochbaum-Maass shifting PTAS for unit-disk covering and packing |
| Linear programming relaxations | Integrality gap bounds the best LP-based ratio: vertex cover 2 on complete graphs, set cover ln n, TSP 4/3 conjectured |
| Primal-dual method | Dual feasibility maintained while raising dual variables; Steiner forest 2, facility location 3 (Jain-Vazirani) |
| Local search | Single-swap local search: k-median 5, k-means 25 (swap), max-cut 1/2, 2-opt TSP O(log n), Euclidean k-means PTAS (Cohen-Addad et al.) |
| Semidefinite programming | Goemans-Williamson max-cut, Arora-Rao-Vazirani sparsest cut, Lasserre/SoS hierarchies for constraint problems; SDP solving to precision eps in poly(n, log(1/eps)) (ellipsoid) |
| Sum-of-squares hierarchy | Degree-d SoS needs n**O(d) time; certifies refutations of random CSPs; integrality gaps of 3-XOR and Knapsack cover |
| Iterative rounding | Extreme-point properties give constant approximation for degree-bounded and network design (Jain); additive OPT+O(1) for bounded-degree MST |
| Randomised rounding with correlation | Dependent rounding, pipage rounding preserves cardinality and marginals; Chekuri-Vondrak-Zenklusen contention resolution |
| Online algorithms and competitive analysis | Competitive ratio in place of approximation ratio; set cover online O(log m log n); bipartite matching online Ranking 1-1/e optimal |
| Inapproximability via PCP | Hastad: MAX-3-LIN 1/2 + eps; Raz parallel repetition; Dinur's combinatorial PCP proof; label cover with soundness 2**(-log**(1-eps) n) |
| Approximation preserving reductions | AP-reduction, E-reduction, strict reduction: class equivalences within APX and Log-APX |


==================== PARAMETERISED COMPLEXITY ====================

Parameterised Complexity Basics:

| Concept | Statement |
|---|---|
| **Classes** | |
| FPT | Solvable in f(k) n**c time for parameter k; kernelisation equivalent to FPT (Downey-Fellows: FPT iff decidable with a kernel) |
| XP | Solvable in n**f(k) time; FPT subset XP strictly (under standard assumptions); k-Clique in n**k via brute force, n**(omega k/3) |
| W-hierarchy | FPT <= W[1] <= W[2] <= ... <= W[P] <= XP; k-Clique and k-Independent Set W[1]-complete, k-Dominating Set W[2]-complete |
| para-NP | Problems NP-hard for constant parameter (3-colouring with k=3); FPT=para-NP iff P=NP |
| FPT reductions | Parameterised many-one reduction k' <= g(k) with time f(k) poly(n); W[1]-hardness implies no FPT unless FPT=W[1] |
| ETH | 3-SAT has no 2**o(n) algorithm (Impagliazzo-Paturi); implies k-Clique has no f(k) n**o(k) algorithm |
| SETH | For every eps there is k with k-SAT not in O(2**((1-eps) n)); implies orthogonal vectors, edit distance, LCS quadratic lower bounds |
| Kernelisation | Polynomial-time reduction to instance of size g(k); vertex cover kernel 2k vertices (Nemhauser-Trotter crown), O(k**2) edges Buss |
| Kernel lower bounds | Composition + polynomial parameter transformation: no polynomial kernel unless NP subset coNP/poly (Bodlaender-Downey-Fellows-Hermelin, Fortnow-Santhanam); k-Path has no polynomial kernel |
| Colour coding | Alon-Yuster-Zwick: random colouring finds simple k-path in O((2e)**k poly(n)) expected, deterministic 4.32**k |
| Treewidth parameter | Courcelle's theorem: MSO2 properties decidable in f(k,formula) n on graphs of treewidth k (non-elementary f); dynamic programming over nice tree decompositions |
| Iterative compression | Reed-Smith-Vetta: odd cycle transversal O(3**k m n); used for feedback vertex set, directed FVS 4**k k! |
| Bounded search trees | Branch on small obstruction: vertex cover O(2**k n) (edge branch), O(1.2738**k + kn) (Chen-Kanj-Xia) |
| Important separators | Marx: number of important separators of size <= k is at most 4**k; used for multiway cut O(4**k), multicut |
| Randomised contraction | Chitnis et al. for cut problems, k-way cut and almost 2-SAT |
| Representative sets | Matroid representative families give 2**O(k) for k-Path (2.619**k, Fomin et al.), k-Partial cover |
| Algebraic methods | Koutis, Williams: k-path in O*(2**k) by multilinear detection; Bjorklund: Hamiltonicity by determinants O*(1.657**n) |
| Inclusion-exclusion | Bjorklund-Husfeldt-Koivisto: chromatic number and set partitioning O*(2**n) time and poly space |
| Subset convolution | Fast zeta transform O(2**n n), subset convolution O(2**n n**2) (Bjorklund et al.) |
| Meet in the middle | Subset sum O*(2**(n/2)); knapsack Horowitz-Sahni; used in cryptanalysis |
| **Examples** | |
| Vertex cover (Parameterised Complexity Basic) | FPT, O(1.2738**k + kn); kernel 2k vertices; no 2**o(k) algorithm under ETH |
| Independent set and Clique | W[1]-complete in k; FPT on planar graphs (independent set in 2**O(sqrt k) n) |
| Dominating set | W[2]-complete in k; no n**(k-eps) algorithm under SETH (Patrascu-Williams); FPT on planar graphs 2**O(sqrt k) n |
| Feedback vertex set (Parameterised Complexity Basic) | O(3.619**k n) deterministic, O(3**k k n**O(1)) randomised; kernel O(k**2) |
| Odd cycle transversal | O(2.3146**k) (Lokshtanov et al.) randomised; kernel polynomial via matroids (Kratsch-Wahlstrom) |
| k-Path | O*(1.657**k) randomised (Bjorklund et al.), O*(2.619**k) deterministic |
| Steiner tree (Parameterised Complexity Basic) | Dreyfus-Wagner O(3**k n); O*(2**k) with small weights; no polynomial kernel |
| Multiway cut (Parameterised Complexity Basic) | O(2**k m n) (Chen-Liu-Lu), O(1.84**k) |
| Edge clique cover | Kernel 2**k vertices, no polynomial kernel; double exponential lower bound under ETH |
| Cluster editing | Kernel 2k vertices; O*(1.62**k) branching |
| Planar graphs and bidimensionality | Many problems solvable in 2**O(sqrt k) n via bounded treewidth O(sqrt k) |
| Graph minors theorem | Robertson-Seymour: every minor-closed graph class has finitely many forbidden minors; H-minor containment decidable in O(f(H) n**2) (Kawarabayashi-Kobayashi-Reed) |
| Subexponential lower bounds | Under ETH: no 2**o(k) for vertex cover; no 2**o(n) for 3-colouring; no 2**o(sqrt n) for planar variants (planar 3-colouring has 2**O(sqrt n)) |
| Strong exponential time hypothesis consequences | k-Dominating set no n**(k-eps); Edit distance and LCS no O(n**(2-eps)); Frechet distance no strongly subquadratic |
| Fine-grained complexity | 3SUM conjecture (no O(n**(2-eps))), APSP conjecture (n**(3-eps)), OV, Hitting set; reductions explain many quadratic and cubic barriers |
| 3SUM-hardness | Many geometric problems (collinear points, point on three lines) 3SUM-hard: no O(n**(2-eps)) unless 3SUM easier |
| OV conjecture | No O(n**(2-eps)) for orthogonal vectors in dimension d = omega(log n); implied by SETH |
| Exponential algorithms | Exact algorithms for NP-hard problems with small base: vertex cover O*(1.2738**k), independent set O*(1.1996**n), TSP O*(2**n), colouring O*(2**n), SAT O*(1.307**n) |


==================== LOWER BOUNDS AND COMPLEXITY CLASSES ====================

Lower Bound Techniques (hierarchy theorems, Cook-Levin and Turing-machine classes are in automata-languages; only algorithmic use here):

| Technique | Statement |
|---|---|
| **Methods (3)** | |
| Information-theoretic bound (Lower Bound Techniques) | A problem with N possible outputs needs at least ceil(log2 N) binary comparisons; sorting log2 n!, searching log2(n+1) |
| Decision-tree lower bound | Depth >= log_d(leaves) for d-way tests; Omega(n log n) for sorting, element distinctness, convex hull in algebraic decision tree (Ben-Or) |
| Adversary argument | Adversary answers consistently to maximise remaining possibilities; max of n needs n-1 comparisons; max and min ceil(3n/2)-2; second largest n+ceil(log2 n)-2; merging m+n-1 |
| Potential-function adversary | Track weight of consistent inputs; Fredman-Saks for union-find; Patrascu-Demaine chronogram for dynamic problems |
| Reduction-based lower bounds | If X reduces to Y in linear time then T_Y >= T_X - O(n): closest pair, convex hull, element uniqueness and sorting transform Omega(n log n) |
| Communication complexity | Disjointness needs Omega(n) bits randomised (Kalyanasundaram-Schnitger, Razborov); lower bounds streaming space, data structure and circuit depth |
| Cell-probe lower bounds | Predecessor (Patrascu-Thorup), dynamic prefix sums Omega(log n) (Patrascu-Demaine), dynamic connectivity Omega(log n) |
| Algebraic complexity | Strassen: additions needed; Baur-Strassen: gradient costs at most 4x function cost; permanent vs determinant (VP vs VNP) |
| Circuit lower bounds | Parity not in AC0 (Furst-Saxe-Sipser, Ajtai, Hastad: size exp(Omega(n**(1/(d-1))))); Razborov-Smolensky: MOD_p not in AC0[q]; monotone clique requires exp size (Razborov, Alon-Boppana) |
| Natural proofs barrier | Razborov-Rudich: natural circuit lower-bound proofs against P/poly would break strong pseudorandom generators |
| Relativisation and algebrisation | Baker-Gill-Solovay oracles with P=NP and P!=NP; diagonalisation alone cannot settle; Aaronson-Wigderson algebrisation barrier |
| Time-space tradeoffs | Sorting needs T S = Omega(n**2) on branching programs (Borodin-Cook); SAT cannot be solved in n**1.8 time and n**o(1) space (Williams) |
| Fine-grained conditional lower bounds | Under SETH, 3SUM, APSP, OV hypotheses; examples edit distance Omega(n**(2-eps)), LCS, Frechet |
| Query complexity of Boolean functions | Deterministic D(f) <= bs(f)**3-type polynomial relations; D(f) <= R0(f)**2, D(f) <= Q(f)**6 (Beals et al.) |
| Sensitivity theorem | s(f) and deg(f) polynomially related: bs(f) <= s(f)**4 (Huang 2019) |
| Sorting networks lower bound | Depth >= log2 n; size Omega(n log n); AKS matches |
| Parallel lower bounds | Computing OR of n bits on CREW PRAM takes Omega(log n) steps (Cook-Dwork-Reischuk); parity on CRCW needs Omega(log n / log log n) with poly processors |
| Memory and streaming lower bounds | Exact distinct count needs Omega(n) bits, exact median multi-pass trade-offs |
| Proof complexity | Resolution needs exp size for pigeonhole (Haken) and random 3-CNF; cutting planes and Frege open |
| Kolmogorov and counting arguments | Shannon: almost all Boolean functions need circuits of size Omega(2**n / n); explicit hard function unknown |
| Space hierarchy and speedups | Linear speedup theorem: constant factors can be absorbed for Turing machines; only order classes matter |

Complexity Class Inclusions and Facts:

| Statement | Detail |
|---|---|
| **Basic inclusions** | |
| Chain of classes | L <= NL <= P <= NP <= PSPACE <= EXP <= NEXP <= EXPSPACE; NL=coNL (Immerman-Szelepcsenyi); PSPACE=NPSPACE (Savitch) |
| Time and space | DTIME(t) subset DSPACE(t) subset DTIME(2**O(t)); NSPACE(s) subset DSPACE(s**2) |
| Proper separations known | P != EXP, NL != PSPACE, NP != NEXP (time and space hierarchy theorems), AC0 != NC1 via parity |
| Randomised classes | P <= ZPP <= RP <= NP; P <= BPP <= PSPACE; BPP in Sigma_2 intersect Pi_2 (Sipser-Gacs-Lautemann); BPP=P if E needs exponential circuits (Impagliazzo-Wigderson) |
| Polynomial hierarchy | PH = union of Sigma_k, Pi_k; collapse to level k if Sigma_k = Pi_k; PH <= PSPACE and PH <= P**#P (Toda) |
| Interactive proofs | IP = PSPACE (Shamir); MIP = NEXP; PCP theorem NP = PCP(log n, 1); AM, MA in PH |
| Counting classes | #P, PP, GapP; PP contains NP and BQP; P**#P contains PH; permanent is #P-complete (Valiant) |
| Circuit classes | AC0 < ACC0 <= TC0 <= NC1 <= L <= NL <= AC1 <= NC2 <= ... <= NC <= P; NC^i uses depth O(log**i n) with bounded fan-in |
| P-completeness | Circuit value, linear programming, max-flow, Horn-SAT are P-complete under log-space reductions; unlikely to be in NC |
| Quantum | BPP <= BQP <= PP <= PSPACE; factoring in BQP (Shor); Grover Theta(sqrt N) |
| Descriptive complexity | Fagin: NP = existential second-order logic; Immerman-Vardi: P = FO(LFP) on ordered structures; NL = FO(TC) |
| Parameterised classes | FPT subset W[1] subset W[2] subset ... subset XP |
| Fine-grained | Edit distance, LCS equivalent under SETH to quadratic; 3SUM; APSP |
| Ladner's theorem | If P != NP then NP-intermediate problems exist; candidates graph isomorphism, factoring, discrete log |
| Mahaney's theorem | No sparse NP-complete set unless P=NP |
| Berman-Hartmanis isomorphism conjecture | All NP-complete sets are polynomial-time isomorphic; sparse NP-complete sets would refute |
| Karp-Lipton theorem | NP in P/poly implies PH collapses to second level |
| Time hierarchy with log factor | DTIME(f(n)) is strictly inside DTIME(f(n) log f(n)) (Hartmanis-Stearns); nondeterministic version strict for f(n+1) = o(g(n)) |
| Complexity of problems in P | Linear programming, max-flow, matching, primality (AKS) are in P; linear programming is P-complete |
| Natural NP-intermediate | Graph isomorphism in quasi-polynomial time (Babai), factoring in subexponential time |
| Savitch consequences | s-t connectivity solvable in O(log**2 n) space deterministic; Reingold's log-space algorithm for undirected |
| Game complexity | generalised geography, QBF, Go on n x n board with ko are PSPACE or EXP complete |
| Exponential classes | Presburger arithmetic in 2**2**O(n) time and NEXP-hard; generalized chess EXP-complete |
| Undecidability | Halting problem undecidable; Rice's theorem; Post correspondence; Hilbert's tenth problem (Matiyasevich); not algorithmic cost but boundary |
| Busy beaver | BB(n) grows faster than any computable function; BB(5)=47176870 (2024) |


==================== NP-COMPLETE PROBLEMS AND REDUCTIONS ====================

NP-Completeness Foundations (Cook-Levin proof is in automata-languages):

| Concept | Statement |
|---|---|
| **Definitions (2)** | |
| NP | Decision problems with polynomial-time verifiable certificates, equivalently decided by nondeterministic polynomial-time machines |
| Polynomial-time many-one (Karp) reduction | A <=_p B iff polynomial-time computable f with x in A iff f(x) in B; transitive |
| Turing (Cook) reduction | Polynomial-time algorithm for A with oracle for B; used for NP-hardness of search and counting versions |
| NP-complete | In NP and every NP problem Karp-reduces to it; SAT is the first (Cook 1971, Levin 1973) |
| Self-reducibility | Search from decision for SAT, clique, colouring by polynomially many oracle calls |
| NP-hard vs NP-complete | NP-hard need not be in NP (halting problem, optimisation versions, QBF) |
| Reduction design recipe | Show in NP; choose known NP-complete problem; construct polynomial-time map; prove both directions |
| Gadget reductions | Local replacement preserving satisfiability: variable gadgets, clause gadgets, consistency edges |
| Parsimonious reduction | Preserves number of solutions; shows #P-completeness of counting versions (#SAT, #Perfect matching needs permanent) |
| Polynomial vs pseudo-polynomial | See cost models; weak vs strong NP-hardness |
| Dichotomy theorems | Schaefer: Boolean CSP(Gamma) is in P iff Gamma is 0-valid, 1-valid, Horn, dual-Horn, bijunctive, or affine, else NP-complete; Hell-Nesetril for graph homomorphism; Bulatov-Zhuk CSP dichotomy (2017) |
| Valiant-Vazirani | Randomised reduction from SAT to unique-SAT with probability 1/(8n) |
| Co-NP and complementary problems | TAUTOLOGY is coNP-complete; NP = coNP would collapse PH |
| NP-intermediate candidates | Integer factoring, graph isomorphism, discrete logarithm, minimum circuit size problem |

Karp-Style Reduction Chain:

| Reduction | Construction |
|---|---|
| **Core chain** | |
| SAT to 3-SAT | Split clause (l1 or ... or lk) into (l1 or l2 or y1), (not y1 or l3 or y2), ..., (not y_(k-3) or l_(k-1) or lk); equisatisfiable, linear size |
| 3-SAT to Independent Set | Triangle per clause, edges between complementary literals; formula with m clauses satisfiable iff independent set of size m |
| Independent Set to Vertex Cover | S independent iff V \ S is a vertex cover; k <-> n-k |
| Independent Set to Clique | Complement graph |
| Vertex Cover to Set Cover | Elements are edges, sets are vertices' incident edges |
| 3-SAT to 3-Colouring | Palette triangle (T, F, B), variable edges, OR gadget of 6 vertices; satisfiable iff 3-colourable |
| 3-SAT to Subset Sum | Digits for variables and clauses in base 10 (or 7), numbers per literal and slack numbers; target digits 1 and 3 |
| Subset Sum to Partition | Add numbers S+... : numbers a_i plus two extras so that total halves partition |
| Subset Sum to Knapsack | Weights equal values equal a_i, capacity and target equal T |
| 3-SAT to Hamiltonian cycle | Variable diamond chains traversed left-right or right-left, clause vertices attached; satisfiable iff Hamiltonian cycle |
| Hamiltonian Cycle to TSP | Edge weights 1 and 2 with threshold n |
| Hamiltonian cycle to Hamiltonian path | Split a vertex; equivalent |
| 3-Dimensional Matching from 3-SAT | Variable gadgets with rings of triples and clause triples; first Karp problem list |
| 3-Dimensional Matching to Exact Cover and X3C | X3C is exact cover by 3-sets; Subset-Sum reduces from X3C |
| Exact Cover to Subset Sum | Encode sets as base-(n+1) numbers |
| 3-Partition strongly NP-complete | From 3DM with numbers polynomially bounded; basis for strong NP-hardness of scheduling and packing |
| Bin Packing from Partition | Bin capacity S/2 with two bins decision |
| Max-Cut from 3-SAT variants | NAE-3SAT to Max-Cut via gadgets, cut weight threshold |
| Max-2-SAT | NP-hard by gadgets from 3-SAT |
| Clique to Subgraph Isomorphism | Pattern is complete graph |
| Hamiltonian Path to Longest Path | Longest path of length n-1 |
| Graph Colouring k-col | 3-col NP-complete; 2-col in P (bipartite); k-colouring for k>=3 NP-complete |
| 3-SAT variants | 3-SAT, 4-SAT NP-complete; 2-SAT in P; 1-in-3-SAT and NAE-3-SAT NP-complete; Horn-SAT P; XOR-SAT P; planar 3-SAT NP-complete; 3-SAT with each variable in at most 3 clauses NP-complete (5-occurrence free) |
| Planar versions | Planar Hamiltonian cycle, planar vertex cover, planar independent set NP-complete; planar 3-colouring NP-complete; planar 4-colouring trivial answer yes |
| Directed and bounded-degree versions | Hamiltonian cycle NP-complete for cubic planar bipartite graphs; independent set for cubic graphs |
| Satisfiability variants | Max-SAT, Weighted Max-SAT, QBF PSPACE-complete, #SAT #P-complete, MinUNSAT |

Standard List of NP-Complete Problems (Garey-Johnson categories):

| Problem | Statement and source |
|---|---|
| **Logic** | |
| SAT, 3-SAT, NAE-SAT | NP-complete; source Cook-Levin, Karp |
| Circuit-SAT | Satisfiability of Boolean circuit; NP-complete |
| 3-Dimensional Matching, Exact cover, X3C | NP-complete; Karp 1972 |
| Max-2-SAT and Max-Cut | NP-hard decision versions NP-complete |
| **Graph theory** | |
| Clique, Independent set, Vertex cover | Karp |
| Hamiltonian path and cycle | Karp; also for planar cubic |
| Graph k-colouring, k>=3 | Karp |
| Dominating set, Total dominating set, Connected dominating set | NP-complete |
| Feedback vertex set and feedback arc set | Karp |
| Steiner tree in graphs | Karp |
| Bandwidth, Cutwidth, Treewidth | NP-complete (treewidth: Arnborg-Corneil-Proskurowski) |
| Subgraph isomorphism, induced subgraph | NP-complete |
| Longest path, longest cycle | NP-hard |
| Partition into triangles and cliques | NP-complete |
| Maximum cut | Karp |
| Minimum bisection and graph partitioning | NP-complete |
| Minimum degree spanning tree (Standard List of NP-Complete P) | NP-hard; Hamiltonian path special case |
| Graph isomorphism (Standard List of NP-Complete P) | Not known NP-complete; in quasipolynomial time |
| Edge dominating set, minimum maximal matching | NP-complete |
| Cubic planar vertex cover | NP-complete |
| **Sets and numbers** | |
| Subset sum (Standard List of NP-Complete P) | Karp; weakly NP-complete |
| Partition | Karp |
| Knapsack decision | NP-complete, weakly |
| 3-Partition | Strongly NP-complete |
| Set cover, Hitting set, Set packing | Karp |
| Integer programming 0-1 | Karp; general ILP in NP via small certificates |
| Bin packing (Standard List of NP-Complete P) | NP-hard strongly |
| Sum of square roots | Not known in NP |
| Numerical matching with target sums | Strongly NP-complete |
| **Scheduling and sequencing** | |
| Job-shop scheduling and open-shop with k>=3 machines | NP-complete |
| Minimum makespan on identical machines P\|\|Cmax | Strongly NP-hard for m part of input |
| Sequencing with release times and deadlines | Strongly NP-complete |
| Weighted tardiness 1\|\|sum w_j T_j | Strongly NP-hard |
| Precedence-constrained scheduling | NP-complete for arbitrary m with unit tasks (Ullman) |
| **Geometry and puzzles** | |
| Euclidean TSP, planar Steiner tree | NP-hard |
| Minimum-weight triangulation | NP-hard (Mulzer-Rote) |
| Polygon packing, rectangle packing | NP-hard |
| Sudoku, Latin square completion | NP-complete (generalised n x n) |
| Minesweeper consistency | NP-complete (Kaye) |
| Tetris, Super Mario Bros., Candy Crush | NP-hard |
| Generalised Rubik's cube | Optimal solution NP-hard (Demaine et al.) |
| Nonogram | NP-complete |
| **Algebra and number theory** | |
| Quadratic Diophantine equations ax**2+by=c | NP-complete (Manders-Adleman) |
| Integer factorisation | In NP and coNP, not known complete |
| Polynomial system solving over F_2 (MQ) | NP-complete; basis for multivariate cryptography |
| Shortest vector problem | NP-hard under randomised reductions (Ajtai) |
| Closest vector problem | NP-hard |
| Hilbert-type problems | Hilbert's 10th undecidable |
| Matrix and tensor problems | Tensor rank over Q NP-hard (Hastad); matrix permanent #P-complete |
| **Databases and automata** | |
| Conjunctive query containment | NP-complete (Chandra-Merlin) |
| Regular expression equivalence with squaring | EXPSPACE-complete |
| NFA minimisation | PSPACE-complete (and NP-hard for DFA to minimal NFA) |
| Shortest common supersequence | NP-complete |
| Longest common subsequence of k strings, k variable | NP-complete (Maier) |
| **Optimisation versions** | |
| TSP optimisation | NP-hard, decision NP-complete |
| Max independent set | NP-hard to approximate within n**(1-eps) |
| Min-sum set cover and k-median | NP-hard, approximable |


==================== GEOMETRIC AND PARALLEL ALGORITHMS ====================

Computational Geometry Costs:

| Problem | Complexity and conditions |
|---|---|
| **Planar problems** | |
| Convex hull 2D | Theta(n log n) comparison-based (sorting reduction); Graham scan, Andrew monotone chain O(n log n) after sorting; Jarvis march O(nh); Chan O(n log h) |
| Convex hull 3D | Theta(n log n); randomised incremental expected O(n log n); output size O(n) facets |
| Convex hull dimension d | Output size Theta(n**floor(d/2)) (upper bound theorem); Chazelle optimal O(n log n + n**floor(d/2)) |
| Closest pair of points | Theta(n log n) algebraic decision tree; randomised expected O(n) (Rabin, Khuller-Matias, Golin et al.) |
| Segment intersection reporting | Bentley-Ottmann O((n+k) log n); Chazelle-Edelsbrunner O(n log n + k); k up to O(n**2) |
| Line-segment intersection detection | Shamos-Hoey O(n log n) |
| Voronoi diagram and Delaunay triangulation | O(n log n) by Fortune sweep or divide and conquer; complexity O(n) edges; Theta(n log n) lower bound via sorting |
| Delaunay in dimension d | O(n**ceil(d/2)) worst-case size |
| Triangulation of polygon | Chazelle linear time O(n); practical ear clipping O(n**2), sweep O(n log n) |
| Art gallery theorem | floor(n/3) guards suffice and sometimes needed for simple polygon with n vertices (Chvatal, Fisk); minimising guards is NP-hard |
| Point location | O(log n) query, O(n) space (Kirkpatrick, trapezoidal map, persistent search trees) |
| Range searching | Orthogonal 2D: range tree O(log n + k), O(n log n) space; simplex range searching O(n**(1-1/d)) with linear space (Chan) |
| Nearest neighbour exact in dimension d | Voronoi diagrams give O(log n) in 2D; curse of dimension: O(n) practical beyond about d=20 |
| Smallest enclosing circle | Welzl's randomised algorithm expected O(n), deterministic Megiddo O(n) |
| Diameter of point set | 2D Theta(n log n) by hull plus rotating calipers; 3D O(n log n) randomised; approximations in near-linear time |
| Rotating calipers | O(n) after hull for width, diameter, minimum-area rectangle |
| Linear programming in fixed dimension | Megiddo O(n) for fixed d (constant 2**2**d), Seidel O(d! n), Matousek-Sharir-Welzl subexponential expected |
| Minkowski sum | Convex polygons of m and n vertices in O(m+n); nonconvex in O((mn)**2) worst-case complexity |
| Arrangements of lines | Theta(n**2) vertices, edges, faces; constructed in optimal O(n**2) (Edelsbrunner et al.) |
| Visibility graph shortest path | O(n**2) via visibility graph or O(n log n) by continuous Dijkstra (Hershberger-Suri) |
| Epsilon-nets and VC-dimension | Net of size O((d/eps) log(1/eps)); lower bound Omega((d/eps) log(1/eps)) for general set systems (Pach-Woeginger) |
| Hardness in computational geometry | 3SUM-hard: collinearity, point on 3 lines; Euclidean TSP NP-hard; minimum weight triangulation NP-hard |
| Geometric spanners | Theta graphs and Yao graphs give stretch 1+eps with O(n/eps**(d-1)) edges; greedy spanner has O(n) edges for fixed eps |
| Well-separated pair decomposition | O(n) pairs (s=constant), builds approximate nearest-neighbour, spanners, MST in O(n log n) (Callahan-Kosaraju) |
| Euclidean MST | Theta(n log n) via Delaunay triangulation in plane; subquadratic in higher dimension (Yao, Agarwal et al.) |
| Delaunay properties | Empty circumcircle property; maximises minimum angle among triangulations; contains the EMST, Gabriel graph and relative neighbourhood graph |
| Minimum enclosing ball in high dimension | SOCP O(n d); approximate (1+eps) in O(nd/eps) (Badoiu-Clarkson core-sets) |
| Core-sets | Epsilon core-sets of size O(1/eps) for minimum enclosing ball, O(1/eps**((d-1)/2)) for width/diameter |
| Frechet distance | O(n**2 log n) (Alt-Godau), no strongly subquadratic under SETH (Bringmann) |

Parallel and Distributed Algorithm Costs:

| Algorithm | Cost in PRAM or work-span model |
|---|---|
| **PRAM algorithms** | |
| Prefix sums (scan) | Work O(n), span O(log n) (Blelloch up-sweep and down-sweep); n/2 + n/4 + ... adds; Hillis-Steele has work O(n log n), span O(log n) |
| Parallel reduction | Work O(n), span O(log n) |
| List ranking | Pointer jumping O(log n) steps with n processors (work n log n); optimal work O(n) by Cole-Vishkin, O(log n) with n/log n processors |
| Parallel merge sort (Parallel and Distributed Algor) | Work O(n log n), span O(log**2 n) or Cole's O(log n) with n processors |
| Parallel samplesort and bitonic sort | Bitonic: O(log**2 n) depth on n/2 comparators |
| Parallel quicksort | Expected span O(log**2 n) with parallel partition via scan |
| Connected components | Shiloach-Vishkin O(log n) CRCW time, O((n+m) log n) work; randomised optimal O(n+m) work (Karger-Klein-Tarjan) |
| Parallel BFS | Work O(m + n), depth O(D log n) with D the diameter; direction-optimising BFS switches bottom-up on large frontiers |
| Parallel matrix multiplication (Parallel and Distributed Algor) | Span O(log n) with n**3 / log n processors (CREW) |
| Parallel FFT | Span O(log n), work O(n log n); binary-exchange and transpose algorithms communication analysis |
| Parallel maximal independent set | Luby randomised O(log n) rounds, work O(m) per round |
| Parallel maximal matching | Israeli-Itai randomised O(log n) rounds |
| NC and P-completeness | Problems in NC have polylog span with poly work; P-complete problems (circuit value, DFS order lexicographic, Horn-SAT) believed inherently sequential |
| Brent's theorem | Time with p processors T_p <= W/p + D; efficient when p <= W/D |
| Amdahl's law | Speedup <= 1/(s + (1-s)/p) with sequential fraction s; Gustafson scaled speedup s + p(1-s) |
| Work stealing | Randomised stealing runs in expected T_1/p + O(T_inf) with O(p T_inf) steal attempts (Blumofe-Leiserson) |
| Isoefficiency | Problem size W must grow as f(p) to keep efficiency; sum reduction on p processors requires W = Theta(p log p) |
| BSP model | Superstep cost w + g h + l; algorithms analysed by supersteps S, work and communication volume |
| LogP and LogGP | Latency L, overhead o, gap g, processors P; broadcast optimal schedules Fibonacci-like (Karp et al.) |
| MapReduce and MPC model | Rounds with memory s = O(n**delta) per machine; connectivity in O(log D) rounds, sorting in O(1/delta) rounds |
| Distributed models | LOCAL: time = rounds with unbounded messages; CONGEST: O(log n)-bit messages; MIS O(log n) rounds randomised (Luby), O(log**2 n) deterministic; colouring Delta+1 in O(Delta + log* n) |
| Cole-Vishkin colouring | 3-colouring of a ring/oriented tree in O(log* n) rounds; matching lower bound Omega(log* n) (Linial) |
| Leader election and consensus | Ring O(n log n) messages (Hirschberg-Sinclair), Omega(n log n) lower bound; FLP impossibility of asynchronous deterministic consensus with one crash |
| Byzantine agreement | Needs n >= 3f+1 processes and f+1 rounds (deterministic) |
| Communication-avoiding algorithms | Lower bounds Omega(flops / sqrt(M)) words moved (Hong-Kung, Irony-Toledo-Tiskin) matched by blocked/2.5D/3D algorithms |
| GPU algorithm costs | Scan, reduce, sort (radix) and histogram are memory-bound at 70-90 percent of peak bandwidth; warp-level shuffle reductions O(log 32) steps |
| Tensor-core and systolic cost | Matrix multiply peak with mixed precision; arithmetic intensity 2n/3 flops per word for n x n tiles |


==================== CACHE-OBLIVIOUS AND EXTERNAL MEMORY ====================

External Memory and Cache-Oblivious Bounds:

| Problem | I/O complexity |
|---|---|
| **Basic bounds** | |
| Scan | Theta(N/B) I/Os; permuting Theta(min(N, (N/B) log_(M/B) (N/B))) |
| Sorting | Theta((N/B) log_(M/B) (N/B)) = sort(N); lower bound by Aggarwal-Vitter; tight for merge sort with (M/B)-way merging |
| Searching | Theta(log_B N) with B-trees; lower bound from decision-tree argument with B-way comparisons |
| Matrix transposition | Cache-oblivious recursive transposition of an n x n matrix incurs O(1 + n**2/B) misses under the tall-cache assumption M = Omega(B**2) (Frigo et al.); row-by-row access incurs Theta(n**2) misses for large n |
| Matrix multiplication | Blocked O(n**3/(B sqrt M)) (Hong-Kung bound Omega(n**3/(B sqrt M))); cache-oblivious recursive achieves it with tall cache |
| FFT | Theta((N/B) log_(M/B) (N/B)); cache-oblivious funnel-like six-step FFT (Frigo et al.) |
| Funnelsort | Cache-oblivious optimal sorting with k-funnel of O(k**2) space incurring O((k**3/B) log_M k) I/Os; needs tall cache M = Omega(B**(1+eps)) |
| Distribution sort (oblivious) | sqrt(n)-way recursive distribution with bucket splitting: optimal with tall cache |
| Cache-oblivious B-tree | O(log_B N) search with van Emde Boas layout (Bender-Demaine-Farach-Colton); packed memory array for updates |
| van Emde Boas layout | Recursive layout of a complete binary tree: height h tree split at h/2, top and bottom subtrees stored contiguously; each root-leaf path touches O(log_B N) blocks |
| Packed memory array | Maintains sorted order with O(log**2 N) amortised element moves per insert, O(1 + log**2 N/B) I/Os |
| Priority queues | External: buffer trees amortised O((1/B) log_(M/B) (N/B)) per operation (Arge); cache-oblivious priority queue (Arge et al., Brodal-Fagerberg) same bound |
| External graph algorithms | List ranking O(sort(N)) I/Os; BFS O(V + sort(E)) (Munagala-Ranade); connected components and MST O(sort(E) log(V/M))-type bounds; DFS has no known O(sort(E)) bound |
| Buffer tree technique | Batch operations through internal nodes lazily: sort(N) for batched dictionary and priority queue operations |
| Time-forward processing | Evaluate DAG circuits in O(sort(N)) I/Os with external priority queue |
| Tall cache assumption | M >= B**2; Brodal-Fagerberg: cache-oblivious sorting optimal needs tall cache (impossibility without it) |
| Ideal-cache model | Fully associative, optimal replacement; LRU with cache of size 2M differs by factor 2 (Sleator-Tarjan) so bounds transfer with constant factor loss |
| Regularity condition | Q(n; M, B) = O(Q(n; 2M, B)) allows simulation of ideal cache by LRU with constant factor |
| Cache-oblivious stencil | Frigo-Strumpen trapezoidal decomposition: O(N T/(B M**(1/d))) misses for d-dimensional stencils |
| Cache-oblivious LCS and DP | Recursive divide of DP table in quadrants: O(nm/(B M)) misses; Chowdhury-Ramachandran for Floyd-Warshall, Gaussian elimination (GEP) |
| Cache-oblivious algorithms catalog | Matrix multiply, transpose, FFT, sort, B-tree, priority queue, LU, stencils, string matching, shortest paths |
| Cache-aware tuning | Blocking tile b = sqrt(M/3) for matmul; padding to avoid conflict misses (stride powers of two) |
| Cache associativity | Direct-mapped conflicts: strides multiple of cache size / associativity thrash; array padding by one line cures |
| TLB and virtual memory | Pages of 4 KiB/2 MiB: TLB misses add to cache misses; huge pages cut TLB misses for large working sets |
| NUMA | Remote access latency about 1.5-2x local; first-touch placement; interleave for bandwidth-bound |
| Roofline model | Attainable perf = min(peak flops, intensity x bandwidth); machine balance = peak flops / bandwidth |
| Sorting on disk | Number of passes ceil(log_(M/B - 1) (N/M)); two passes enough if N <= M**2/B |
| Replacement selection | Initial runs average 2M on random data, one pass on sorted input |
| Hashing in external memory | Extendible hashing and linear hashing: 1-2 I/Os per lookup; directory doubles at overflow |
| Bloom filters in LSM | Skip disk lookups for absent keys; false-positive rate 1% needs about 9.6 bits per key |
| Cache-oblivious lower bounds | Brodal-Fagerberg: no cache-oblivious algorithm can match optimal I/O sorting without tall cache; separation between cache-aware and cache-oblivious dictionaries for tradeoffs |
| Streaming with limited memory | One-pass algorithms use o(N) memory; sorting-based external algorithms require Omega(sort(N)) |
| Parallel disk model | D disks: scan N/(DB), sort (N/(DB)) log_(M/B) (N/B) (Vitter-Shriver); randomised striping |
| Write-efficient (asymmetric) models | Reads cost 1 and writes cost omega >> 1 (non-volatile memory); algorithms trade extra reads for fewer writes (Blelloch et al.) |


==================== FALLBACK AND APPROXIMATION METHODS: ALGORITHM ANALYSIS ====================

Decision Criteria When Exact or Optimal Algorithms Are Infeasible:

| Situation and diagnostic | Method to use |
|---|---|
| **Choosing the route** | |
| Problem in P but n**2 or n**3 too slow | Check conditional lower bounds (SETH, APSP, 3SUM, OMv); if tight, use approximation (1+eps in O~(n/eps)), sparsification, sampling, or exploit structure (bounded weights, low rank, sparsity, planarity) |
| NP-hard, small structural parameter | Fixed-parameter route: kernel then branching or DP over tree decomposition; diagnostic: measure treewidth by min-fill or min-degree heuristic, vertex cover size, feedback vertex set, solution size |
| NP-hard with weights and a pseudo-polynomial DP | Scale and round to an FPTAS: error eps OPT in time poly(n,1/eps); applies only if no strong NP-hardness |
| NP-hard, geometric or planar | PTAS by quadtree shifting (Arora) or Baker layering; practical constant: time 2**O(1/eps) n, use eps >= 0.1 only; otherwise local search |
| NP-hard, metric with known constant ratio | Use the ratio algorithm as initialiser then local search (2-opt/Or-opt, Lin-Kernighan); ratio is worst-case, observed gap 1-5 percent |
| Hard to approximate (n**(1-eps) clique, colouring) | Use exact exponential algorithms on subproblems, SAT/ILP solvers with learning, or heuristics without guarantees with certified bounds from relaxations |
| Needed answer is a statistic of huge data | Sampling or sketching: error eps with probability 1-delta in O(eps**-2 log(1/delta)) space or samples |
| Predicting the cost before running | Time a small instance family, fit log-log slope; compare slope with predicted exponent; residual outside 15 percent signals cache or branching effects |
| Anytime requirement | Iterative improvement with certified lower bound (dual, LP, Lagrangian) so the gap is reported at every stop |
| Optimality certificate wanted | Branch-and-bound with LP/SDP relaxation, or Lagrangian bound; dual bound proves gap; gap closing rates depend on integrality gap |
| Exponential algorithm base too large | Reduce base by measure-and-conquer branching analysis, preprocessing reductions (degree-1, domination, crown), or randomised O*(1.3**n) algorithms |
| Test for reduction safety | Apply data reduction rules exhaustively; check each rule is safe by brute force on all graphs up to 8 vertices |

Approximation Schemes and Rounding with Constants:

| Method | Order law, constants, failure mode |
|---|---|
| **FPTAS recipes** | |
| Knapsack FPTAS (profit scaling) | K = eps v_max / n; value v_i/K rounded down; DP over profit O(n**2 / eps) time; error <= eps OPT; failure: dense profits with v_max huge relative to total value make n**2/eps memory large, use Lawler variant O(n log(1/eps) + 1/eps**2) |
| Subset sum FPTAS (trimming) | Keep list trimmed with delta = eps/(2n): each element within factor (1+delta) of neighbour; O(n**2 log T / eps) time, list size O((n/eps) log T) |
| Bin packing asymptotic scheme | Linear grouping and rounding: OPT(1+eps) + O(1/eps**2) bins (Fernandez de la Vega-Lueker); Karmarkar-Karp OPT + O(log**2 OPT) via configuration LP column generation |
| Scheduling PTAS (Hochbaum-Shmoys) | Dual approximation: binary search target T, big jobs rounded to multiples eps T and packed by DP over configurations (1/eps)**(1/eps**2) states; run time double-exponential in 1/eps, use only eps >= 0.2 |
| Euclidean TSP PTAS (Arora) | Randomly shifted quadtree, portals m = O(log n/eps) per cell side, DP over crossing patterns: (1+eps) in n (log n)**O(1/eps) time; constants huge, practical only via Lin-Kernighan variants |
| Maximum cut in dense graphs (Approximation Schemes and Roun) | Sampling PTAS (Arora-Karger-Karpinski): n**O(1/eps**2) time; replace by SDP rounding for general graphs |
| Planar independent set PTAS (Baker) | Delete every k-th BFS layer (k = 1/eps), solve exactly on treewidth <= 3k components; loses <= OPT/k; time 8**k n |
| EPTAS via enumeration of large items | f(1/eps) n**c with f = 2**O((1/eps) log**3 (1/eps)) for makespan (Jansen); makes eps small feasible |
| **LP and SDP rounding** | |
| Randomised rounding of set cover | Include each set independently with probability min(1, x_S ln n), repeat O(1) rounds and patch uncovered elements: O(log n) ratio in expectation; derandomise by conditional expectation |
| LP rounding of vertex cover | x_v >= 1/2 round up gives 2-approx; half-integrality (Nemhauser-Trotter) persistent: variables at 0 or 1 are optimal |
| Primal-dual (Agrawal-Klein-Ravi, Goemans-Williamson) | Steiner forest and prize-collecting problems: 2 - 1/(n-1) ratio, time O(n**2 log n); needs reverse-delete cleanup |
| Pipage and swap rounding | Round fractional point in matroid base polytope keeping cardinality: 1-1/e for submodular maximisation (continuous greedy); needs multilinear extension sampled to eps accuracy, O(n**8) naive time |
| Iterative rounding (Approximation Schemes and Roun) | Extreme points of LP with at most n non-zero variables; constant factor for survivable network design (Jain 2), additive +1 for bounded-degree MST (Singh-Lau) |
| Multiplicative weights for covering LPs | (1+eps)-approximate packing or covering LP in O(m log m / eps**2) (Plotkin-Shmoys-Tardos, Young); width-independent versions |
| Fractional packing and Garg-Konemann | Multicommodity flow within (1+eps) using O(m eps**-2 log m) shortest path computations; no LP solve |
| Matrix multiplicative weights and SDP | MMW solves SDP relaxations in near-linear time to (1+eps) (Arora-Kale), used for sparsest cut and max-cut; gaps appear when SDP is not tight |
| Lasserre/SoS hierarchy as stronger relaxation | Level d costs n**O(d); integrality gaps shrink; use for dense/structured instances; fails on knapsack cover-type gaps for small d |
| Rounding with LP duality certificates | Dual solution gives lower bound; ratio observed = primal/dual, print it; gap > ratio claimed indicates bug |
| Metric embedding for approximation | Bourgain O(log n) distortion embedding into l1 (n log n dimensions); FRT tree embedding expected O(log n) distortion; used for k-median and group Steiner |
| Tree-metric DP | Solve on a random FRT/Bartal tree exactly; expected cost within O(log n) of optimum for problems monotone in metric |
| Low-stretch spanning trees | Average stretch O(log n log log n) (Abraham-Neiman); basis for near-linear Laplacian solvers |
| Cut and spectral sparsification | Benczur-Karger cut sparsifier O(n log n / eps**2) edges; BSS spectral sparsifier O(n / eps**2) edges (deterministic poly time); effective-resistance sampling in near-linear time |

Heuristics and Metaheuristics with Guarantees or Diagnostics:

| Method | Statement and failure mode |
|---|---|
| **Local search with guarantees** | |
| Local search for k-median | p-swap local search: ratio 3 + 2/p (Arya et al.); time n**O(p) per improvement round |
| Local search k-means (Kanungo et al.) | 9 + eps via single swap with candidate centres; practical k-means++ seeding gives O(log k) expected ratio; failure: Lloyd stalls at local minima |
| Local search for set packing | Hurkens-Schrijver t-improvements: ratio k/2 + eps for k-set packing, n**O(t) time |
| Local search for max-cut | Flip any improving vertex until none: cut >= m/2 (1/2 approx); at most m flips unweighted, exponentially many possible with weights |
| 2-opt and Or-opt for TSP | Euclidean 2-opt local optima within O(log n) of optimum (Chandra-Karloff-Tovey), about 5 percent above optimum on random uniform; neighbour lists plus don't-look bits make each pass near O(n) |
| Lin-Kernighan-Helsgaun | 5-opt moves with alpha-nearness candidate sets (5 neighbours); within about 1 percent of optimum on 100k-city instances in minutes |
| Concorde / branch-and-cut TSP | Exact solutions to millions of vertices for special instances; LP bound Held-Karp within 0.7-0.8 percent of optimum on random Euclidean |
| Simulated annealing | Converges to a global optimum with logarithmic cooling T_k = c/ln k (Hajek, c >= depth of deepest local minimum); in practice geometric cooling alpha = 0.95-0.999, reheats; failure: freezing, poor c |
| Tabu search and iterated local search | Memory or perturbation to escape local minima; no worst-case ratio; diagnose by plateau width and restart-yield curve |
| Genetic algorithms and evolutionary runtime analysis | Expected runtime Theta(n log n) for (1+1) EA on OneMax, Theta(n**n) on Trap; Droste-Jansen-Wegener tools: fitness-level method, drift analysis |
| Drift analysis | Multiplicative drift: if E[X_t - X_(t+1) \| X_t] >= delta X_t then E[T] <= (1 + ln(X_0/x_min))/delta; additive and variable drift theorems |
| Ant colony and particle swarm | Runtime bounds exist for simple pseudo-Boolean functions; practical but no general guarantee |
| Beam search | Width w keeps top-w partial solutions: O(w b d) time; not complete or optimal; diversity via stochastic beams |
| GRASP | Greedy randomised construction (restricted candidate list alpha) plus local search, iterated; time to target distribution is shifted exponential, test by run-time distribution plots |
| Large neighbourhood search | Destroy-and-repair with ILP/CP repair; effective for vehicle routing (up to 10**4 customers) |
| SAT solving: CDCL | Conflict-driven clause learning with VSIDS, restarts (Luby or glucose-style), phase saving: handles 10**6-10**8 variables on structured instances; exponential on random hard 3-SAT near ratio 4.267 and pigeonhole |
| Survey propagation and WalkSAT | Local search for random k-SAT near threshold; probSAT with polynomial break-probability; fails on structured instances |
| Phase transitions | Random 3-SAT threshold alpha_c about 4.267 clauses per variable; hardest instances cluster there; difficulty peaks, diagnose by satisfiable fraction |
| Constraint propagation and CP search | Arc-consistency AC-3 O(e d**3), AC-2001 O(e d**2); dom/wdeg heuristics; nogood learning |
| ILP branch-and-cut | Cuts (Gomory, MIR, cover, clique) tighten LP; best-bound search; presolve and conflict analysis; gap tolerance 1e-4; exponential worst case, solved to optimality on structured n up to 10**5 |
| Column generation and Dantzig-Wolfe | Pricing subproblem generates improving columns; stabilisation (dual smoothing, in-out) needed; LP bound strictly stronger than compact LP for cutting stock |
| Lagrangian relaxation | Subgradient step size s_k = (UB - L_k)/\|g\|**2 times theta in (0,2); converges O(1/eps**2) iterations; bundle methods faster |
| Dynamic programming with state-space relaxation | Replace exact state by ng-route or dominance-pruned labels; labelling algorithms with bidirectional extension halve label counts |
| Bounded-suboptimality search | Weighted A* (f = g + w h) returns solution within w of optimal, expansions drop exponentially in w; focal search, ARA* anytime |
| Monte Carlo and randomised greedy | Repeated randomised greedy constructs with best-of-m selection; guarantee improves as 1-(1-p)**m for success probability p per trial |

FPT, Kernel and Exact Exponential Practice:

| Technique | Cost law and practical notes |
|---|---|
| **Reduction and kernelisation** | |
| Vertex cover reductions | Degree-0/1/2 folding, domination, crown decomposition, LP (Nemhauser-Trotter) kernel to <= 2k vertices; implemented in solvers (Akiba-Iwata branch-and-reduce) solving 10**6 vertex sparse graphs |
| Crown decomposition | Crown (I, H, J) with matching saturating H gives k-Vertex-cover kernel 3k; LP-based 2k; time O(m sqrt n) |
| Sunflower lemma | Family of > (p-1)**k k! sets of size <= k contains a sunflower with p petals; d-hitting set kernel O(k**d) (Abu-Khzam) |
| Expansion lemma | Bipartite graph with matching saturation yields q-expansion; kernels for Max-Internal spanning tree and feedback vertex set (Thomasse O(k**2)) |
| Protrusion replacement | Replace bounded-treewidth boundary-small regions: linear kernels on planar and H-minor-free graphs (Bodlaender et al.) |
| Branch-and-reduce with measure and conquer | Weighted measure (n_3, n_4 degrees) refines analysis: independent set O*(1.2210**n) improved to O*(1.1996**n); tight analyses via quasi-convex programs |
| Dynamic programming over tree decompositions | Cost f(k) n with f = 2**k (independent set), 3**k (dominating set), k**O(k) (Hamiltonian cycle naive) vs 2**O(k) (cut and count, Cygan et al.) |
| Cut and count | Randomised 2**O(k) n for connectivity problems (Steiner tree 3**k n, Hamiltonian cycle 4**k n, FVS 3**k n); isolation lemma weights; failure probability 1/2 per run |
| Rank-based approach | Deterministic 2**O(k) via Gaussian elimination over F_2 for connectivity DP (Bodlaender et al.) |
| Treewidth heuristics | Min-fill, min-degree and separator-based upper bounds, QuickBB / PACE solvers; exact for up to about 50 vertices of treewidth 10 |
| Branchwidth and clique-width | Courcelle with clique-width (MSO1) f(cw) n; computing cw NP-hard, rank-width 3-approx algorithm (Oum-Seymour) exponential |
| Colour coding derandomisation | Naor-Schulman-Srinivasan splitters: 2**O(k) log n deterministic family of size e**k k**O(log k) log n |
| Algebraic fingerprints | k-path O*(2**k): evaluate multilinear polynomial over extension field of F_2 with random group algebra labelling (Koutis, Williams) |
| Inclusion-exclusion practice | Hamiltonian cycle count in O*(2**n) poly space, subset sum counting; Moebius inversion over subset lattices; numeric cancellation requires exact integers |
| Fast subset convolution | Ranked zeta transform: O(2**n n**2) vs naive 3**n; only wins for n >= about 14 due to constants |
| Meet in the middle for hard instances | Subset sum O(2**(n/2)) with Schroeppel-Shamir space O(2**(n/4)); Howgrave-Graham-Joux for knapsack O(2**(0.337 n)) |
| Hybrid exact: SAT or ILP encodings | Encode as CNF/MaxSAT; modern solvers (core-guided OLL, RC2) handle 10**5-10**6 clauses; certificates DRAT proofs verified by DRAT-trim |
| Parameter estimation | Compute k-approximation (vertex cover by matching gives k <= 2 OPT) to pick FPT algorithm runtime branching: run 2-approx first for k upper bound |
| Randomised kernel and sparsification lemma | Impagliazzo-Paturi-Zane: k-SAT reduces to 2**(eps n) instances with O(n) clauses, makes density-based arguments valid |

Sketching, Sampling and Streaming with Error Laws:

| Sketch or method | Space, error law, failure mode |
|---|---|
| **Frequency and cardinality sketches** | |
| Count-Min | Width w = ceil(e/eps), depth d = ceil(ln(1/delta)): estimate f^ >= f and f^ <= f + eps N with probability 1-delta; space O((1/eps) log(1/delta)) counters; fails on heavy turnstile deletions (use Count sketch) |
| AMS F2 sketch | Random signs, mean of O(1/eps**2) estimators and median of O(log(1/delta)); unbiased; fast AGMS uses hashing to reduce update to O(log(1/delta)) |
| HyperLogLog (Sketching, Sampling and Stream) | m = 2**p registers, std error 1.04/sqrt(m); bias correction (HLL++ with sparse mode and empirical bias tables); range 0 to 2**64 with 6-bit registers; small-range linear counting below 2.5 m |
| KMV and bottom-k | Keep k smallest hash values: distinct estimate (k-1)/v_k, relative error 1/sqrt(k-2); supports set union and Jaccard intersection estimate |
| Theta sketches and sampling for set operations | KMV generalisation with union, intersection, difference; error bounded by sample size |
| Morris counter | Approximate count with O(log log N) bits, relative variance 1/(2a); Morris+ averaging reduces |
| Misra-Gries and SpaceSaving | k counters: every item with frequency > N/(k+1) found, error <= N/(k+1); mergeable summaries |
| Frequent items lower bound | Any deterministic algorithm requires Omega(1/eps) counters for eps N error |
| F_p moment estimation | p in (0,2]: Indyk stable-distribution sketch O(eps**-2 log) space; p > 2 needs n**(1-2/p) space (Bar-Yossef et al., Indyk-Woodruff) |
| l_0 sampling | Sample uniformly from the support of a turnstile vector in O(log**2 n log(1/delta)) space; basis of graph sketching |
| Graph sketching | AGM sketch: connectivity and spanning forest of dynamic graph streams in O(n log**3 n) space; sparsification O(n log n / eps**2) |
| Streaming triangle and subgraph counting | Edge sampling with probability p: unbiased count scaled by 1/p**3; variance depends on triangle overlap; use wedge sampling |
| Quantile sketches | KLL: space O((1/eps) log log(1/delta)); t-digest: clusters with size proportional to q(1-q), relative accuracy at tails, no worst-case guarantee; DDSketch relative error alpha with log-spaced buckets |
| Mergeability | Sketches linear in the input (Count-Min, Count sketch, AMS, l_0) are mergeable; KLL and Misra-Gries mergeable with bounded loss |
| **Dimension reduction and similarity** | |
| Johnson-Lindenstrauss | Target dimension k >= 4 ln n/(eps**2/2 - eps**3/3) preserves pairwise distances within 1 +- eps with positive probability; Achlioptas sparse +-1/0 entries, FJLT time O(d log d + k**3), Ailon-Chazelle |
| JL lower bound | k = Omega(eps**-2 log n) is optimal (Larsen-Nelson) |
| Sparse embeddings and OSE | CountSketch oblivious subspace embedding with O(d**2/eps**2) rows in input-sparsity time O(nnz); sparse JL with s = O(1/eps) nonzeros per column |
| Randomised sketching for regression | Sketch-and-solve: min \|S A x - S b\| with S of O(d/eps**2) rows gives (1+eps) residual; sketch-and-precondition (Blendenpik, LSRN) gives high precision with iterative solver |
| SimHash and random hyperplane LSH | Pr[bit equal] = 1 - theta/pi; Hamming distance estimates angle; bits needed O(eps**-2 log n) |
| MinHash and b-bit minwise | Std error sqrt(J(1-J)/k); b-bit variants store low bits with variance inflation factor about 1/(1-2**-b) |
| One-permutation hashing with densification | Single hash pass, bins filled by rotation densification (Shrivastava-Li); same variance as k-permutation minhash up to constants |
| LSH tradeoffs | rho = ln(1/p1)/ln(1/p2): query n**rho, space n**(1+rho); amplification by AND of k hashes, OR of L tables with L = n**rho; failure on high intrinsic dimension |
| Graph-based ANN (HNSW, NSG) | Practical recall 0.95+ with sublinear time in 10**8 points; no worst-case guarantee; failure modes are clustered duplicates and adversarial queries |
| Product quantisation and IVF | Memory m bytes per vector with k-means subquantisers, asymmetric distance computation O(m) per vector with lookup tables; IVF probes nprobe lists |
| Sampling for aggregation | Reservoir (Algorithm R, Vitter Algorithm Z skipping O(k(1+log(n/k)))), weighted reservoir A-Res with keys u**(1/w), Chao's pivotal sampling |
| Importance and stratified sampling | Variance reduction ratio (sum sigma_h w_h)**2 vs plain, Neyman allocation n_h proportional to N_h sigma_h |
| Sample size for estimation | Hoeffding: n >= ln(2/delta)/(2 eps**2) for [0,1] values within eps; Bernstein with variance; empirical-Bernstein with unknown variance; DKW for CDF: n >= ln(2/delta)/(2 eps**2) |
| Median-of-means | Heavy-tailed mean estimation with only finite variance: error sigma sqrt(ln(1/delta)/n) with k = 8 ln(1/delta) blocks |
| Property testing | Test dense-graph properties with poly(1/eps) queries independent of n (Goldreich-Goldwasser-Ron); regularity-based testing tower-type bounds |
| Sublinear algorithms | Estimate average degree in O~(sqrt n / eps) queries; MST weight in O~(sqrt n) for bounded degree; matching size estimation; Chazelle-Rubinfeld-Trevisan |
| Coresets | Weighted subsets preserving objective within 1+eps: k-means size O(k eps**-2 min(k, eps**-2)) (Cohen-Addad et al.); sensitivity sampling: size O(S d/eps**2), S total sensitivity |
| Online learning and streaming optimisation | Streaming submodular maximisation by sieve-streaming (1/2 - eps) with O((k log k)/eps) memory |
| Differential-privacy-compatible sketches | Add Laplace noise calibrated to sensitivity 1 per user; Count-Min with noise error eps N plus O(log(1/delta)/epsilon_dp) |

Cache-Aware Tuning and Memory-Hierarchy Methods:

| Technique | Law, constants, diagnostic |
|---|---|
| **Blocking and layout** | |
| Loop tiling | Tile size b with 3 b**2 w <= M (L1 of 32-48 KiB: b about 32-64 doubles); reduces misses by factor b; verify with hardware counters (L1-dcache-load-misses) |
| Register blocking | Micro-kernel mr x nr (for AVX2 FMA 6 x 16 or 8 x 6 doubles) fills 16 vector registers; peak 2 FMA/cycle; BLIS/GotoBLAS five loops around micro-kernel with packing |
| Goto algorithm packing | Pack A panel in L2 (mc x kc) and B panel in L3 (kc x nc); microkernel loops over registers; reaches 90+ percent of peak |
| Data layout transformations | AoS to SoA to cut cache lines touched, AoSoA tile of 8 or 16 for SIMD; Morton (Z-order) and Hilbert layout for 2D locality |
| Cache-oblivious layouts | van Emde Boas tree layout, recursive blocked matrix (Z-Morton) O(n**3/(B sqrt M)) misses without tuning |
| Prefetching | Software prefetch distance d = ceil(latency / loop-iteration time); hardware prefetchers fail on irregular pointer chasing; prefetch batches for hash joins and B-trees (group prefetch, AMAC) |
| Pointer chasing and memory-level parallelism | Interleave k independent traversals to overlap latency; throughput up to k-fold until line-fill-buffers (about 10-12 per core) saturate |
| False sharing and alignment | Pad per-thread counters to 64 bytes (128 on Apple/ARM pairs); detect with perf c2c; use thread-local accumulation |
| Cache associativity conflicts | Power-of-two leading dimensions collide in sets; pad lda by 8 to 16 elements; verify with miss rate versus stride sweep |
| Branch misprediction costs | About 15-20 cycles per mispredict; branchless selection (cmov, SIMD masks) in quicksort partition (BlockQuicksort, pdqsort) gives 1.5-2x |
| Sorting networks in SIMD | Bitonic/odd-even networks of 16-64 keys in registers (AVX-512 vqsort); then merge; 5-10x faster than scalar for small tiles |
| SIMD string matching | Vectorised first and last character filters (SSE4/AVX2) and memchr/two-way in libc reach 10+ GB/s |
| Hash table engineering | Swiss tables with 8-bit control bytes and SIMD group probing (16 slots), load factor 7/8; robin-hood variants; failure from weak hash (use wyhash, xxh3) |
| B-tree vs binary search layout | Eytzinger (BFS) layout with prefetching speeds up binary search 2-4x on arrays above L2 size; S-trees with 16-ary SIMD nodes up to 15x faster |
| Radix sort tuning | Digit width 8 or 11 bits to stay in L1/TLB (256-2048 buckets); software write-combining buffers; MSD with insertion sort below 64 elements |
| Memory-bound diagnostic | Operational intensity below machine balance (flops/byte) means bandwidth limited; STREAM triad bandwidth as ceiling; compute roofline via perf counters |
| Huge pages and NUMA tuning | 2 MiB pages cut TLB misses by up to 512x; first-touch parallel initialisation; numactl --interleave for bandwidth |
| Compression for bandwidth | Delta, frame-of-reference, bit-packing with SIMD decode (SIMD-BP128 at several billion integers/s) turns memory-bound scans faster |
| Out-of-core streaming | Process in chunks of M/2 with double buffering to overlap I/O and compute; sequential scans at disk bandwidth |
| Performance model validation | Predict time = flops/peak + bytes/bandwidth (max of the two); error > 30 percent indicates unmodelled latency, TLB or branch effects |

Parallel and GPU Variants with Costs and Failure Modes:

| Method | Cost law and notes |
|---|---|
| **Shared-memory and GPU** | |
| Parallel prefix on GPU | Decoupled look-back single-pass scan (Merrill-Garland) achieves memory-copy speed: 2N memory operations; Blelloch version 2x work |
| GPU radix sort | Onesweep (Adinets-Merrill) 4 passes for 32-bit keys with decoupled look-back, > 10 Gkeys/s on recent GPUs; merge sort with merge-path partitioning for general comparators |
| Merge path | Partition two sorted arrays by binary search on diagonals so each thread merges equal output: O(log n) per partition, perfect load balance (Green et al.) |
| GPU reductions | Warp shuffle O(log 32) steps, block shared memory, atomics at the end; atomics contention serialises (use hierarchical) |
| GPU graph traversal | BFS with direction optimisation and frontier compaction; load imbalance on power-law graphs fixed by merge-path or Gunrock advance operators; work-efficiency vs parallelism trade |
| SpMV on GPU | CSR-vector (warp per row), ELL/SELL-C-sigma for regularised rows; bandwidth-bound at 60-80 percent of peak |
| Parallel sparse triangular solve | Level-set scheduling depth = longest dependency chain; colour-based and sync-free algorithms; failure: depth n for chain-like matrices |
| Parallel connected components | Label propagation O(D) rounds; Shiloach-Vishkin hooking-shortcutting O(log n); FastSV and Afforest sample-then-link skip most edges with 2 samples per vertex |
| Parallel SSSP | Delta-stepping: work O(n+m+d_max L) average, buckets width delta about average edge weight/degree; large delta wastes work, small delta limits parallelism |
| Parallel DP | Anti-diagonal wavefront O(n+m) steps with min(n,m) parallelism; blocked tile dependencies; bit-parallel + SIMD (Parasail, Striped Smith-Waterman Farrar) |
| Parallel dense linear algebra | 2D block-cyclic ScaLAPACK, communication-avoiding (CALU, TSQR) with Omega(n**2/sqrt(P)) words lower bound |
| Randomised parallel methods | Luby MIS, random-mate contraction; high probability bounds with O(log n) rounds; reproducibility needs counter-based RNG (Philox, Threefry) |
| Load balancing | Work stealing with chunk sizes grain >= overhead / per-element cost; guided/dynamic OpenMP schedules; static fails on skewed work |
| Determinism and floating point | Parallel reductions change summation order; use compensated or reproducible algorithms (ReproBLAS, Kahan), tree reduction fixed topology |
| Speedup diagnostics | Measure strong and weak scaling; efficiency = T1/(p Tp); serial fraction by Karp-Flatt metric e = (1/S - 1/p)/(1 - 1/p) |
| Distributed exact vs approximate | Replace exact global aggregation by gossip or sketch merge: O(log n) rounds, error eps; fault tolerance via mergeable sketches |
| Approximate computing and early termination | Loop perforation, sampling and precision scaling trade accuracy for 2-10x speed; certify with error bound or a validation run on a held-out subsample |
| Autotuning | Empirical search over tile sizes, unroll factors, algorithm variants (ATLAS, FFTW planner with measure mode, Halide autoscheduler); cost: minutes, gain 1.2-3x; failure: tuned on non-representative inputs |
| FFTW planner | Plans radix, split and codelets by timing (FFTW_MEASURE) or heuristics (ESTIMATE); wisdom reuse; cost n log n with constants 5 n log2 n flops convention |
| Algorithm selection | Portfolio solvers (SATzilla, algorithm selection with instance features): 2-10x speedup over single best solver; failure on distribution shift |
