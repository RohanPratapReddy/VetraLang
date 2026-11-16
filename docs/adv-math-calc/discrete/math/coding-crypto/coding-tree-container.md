# CODING THEORY AND CRYPTOGRAPHY MATHEMATICS TREE CONTAINER — `CodingTree` (`$std::tree::coding`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `coding-theory-and-cryptography-math.md`

- **NOTE**: New **sub-namespace member** `$std::tree::coding` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 909 entries** of [`coding-theory-and-cryptography-math.md`](./coding-theory-and-cryptography-math.md) (484 table rows + 425 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16521..E16528` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"coding theory and cryptography mathematics: codes, bounds, decoding, curves, lattices and decoding fallbacks"*

```mermaid
flowchart LR
    CAT["coding-theory-and-cryptography-math.md<br/>(909 entries)"] --> BLD["CodingTreeBuilder"] --> V[".vcoding (mmap, CRC32C)"] --> TREE["CodingTree"] --> EMIT["CodingEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **7 Parts**, **44 Chapters**, **68 Groups**, **909 Leaves** (425 rules + 484 rows), **120 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15708 B (~15.3 KiB)**; Cold (Tier 4) = 16N: 14544 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: CodingLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: CodingBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: CodingLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vcoding` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`CodingEpochGuard`); `.vcoding` magic `"VCODING"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16521..E16528`)
```vetra
$struct: $state_codingtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_codingtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_codingtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_codingtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_codingtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_codingtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_codingtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "coding_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_codingtree_empty;
    $transition: ($from <- &$state_codingtree_empty,          $to <- &$state_codingtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_codingtree_ingesting; }
    $transition: ($from <- &$state_codingtree_ingesting,      $to <- &$state_codingtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_codingtree_canonicalizing; }
    $transition: ($from <- &$state_codingtree_canonicalizing, $to <- &$state_codingtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_codingtree_phf_building; }
    $transition: ($from <- &$state_codingtree_phf_building,   $to <- &$state_codingtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_codingtree_frozen_ready; }
    $transition: ($from <- &$state_codingtree_empty,          $to <- &$state_codingtree_mmap_readonly,  $guard <- (vcoding_opened == true))            { $current_state <- &$state_codingtree_mmap_readonly; }
    $transition: ($from <- &$state_codingtree_mmap_readonly,  $to <- &$state_codingtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_codingtree_corrupted; }
}
$struct: CodingRuleNotFound        { u32 code <- 16521u; str error_id <- "E16521"; str head; str message; }
$struct: CodingOutsideValidity     { u32 code <- 16522u; str error_id <- "E16522"; u32 leaf; str validity_note; str message; }
$struct: CodingCatalogCorruptError { u32 code <- 16528u; str error_id <- "E16528"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { CodingLeafHot, CodingBranchRecord, CodingLeafCold,
               $state_codingtree_empty, $state_codingtree_ingesting, $state_codingtree_canonicalizing, $state_codingtree_phf_building, $state_codingtree_frozen_ready, $state_codingtree_mmap_readonly, $state_codingtree_corrupted,
               CodingRuleNotFound, CodingOutsideValidity, CodingCatalogCorruptError },
    $stmac:  { coding_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`coding-theory-and-cryptography-math.md`](./coding-theory-and-cryptography-math.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **PART I: CODING THEORY FOUNDATIONS** | 0 | 66 | 66 |
| P01.C01 | Block Code Basics | 0 | 24 | 24 |
| P01.C02 | Bounds on Codes | 24 | 43 | 19 |
| P01.C03 | Weight Enumerators and MacWilliams | 43 | 56 | 13 |
| P01.C04 | Capacity and Shannon Theory | 56 | 66 | 10 |
| **P02** | **PART II: NAMED CODE FAMILIES** | 66 | 138 | 72 |
| P02.C01 | Hamming and Simplex Codes | 66 | 78 | 12 |
| P02.C02 | Golay Codes | 78 | 87 | 9 |
| P02.C03 | Reed-Muller Codes | 87 | 99 | 12 |
| P02.C04 | Cyclic Codes | 99 | 115 | 16 |
| P02.C05 | BCH and Reed-Solomon Codes | 115 | 138 | 23 |
| **P03** | **PART III: MODERN, CONVOLUTIONAL AND LATTICE CODES** | 138 | 203 | 65 |
| P03.C01 | LDPC Codes | 138 | 156 | 18 |
| P03.C02 | Turbo and Convolutional Codes | 156 | 172 | 16 |
| P03.C03 | Polar Codes | 172 | 182 | 10 |
| P03.C04 | Lattices in Coding and Packing | 182 | 203 | 21 |
| **P04** | **PART IV: CRYPTOGRAPHIC MATHEMATICS** | 203 | 314 | 111 |
| P04.C01 | Public-Key Group-Based Schemes (definitions and parameters only) | 203 | 221 | 18 |
| P04.C02 | Elliptic Curve Mathematics | 221 | 253 | 32 |
| P04.C03 | Lattice, Code and Isogeny Problems (parameters at standard level) | 253 | 273 | 20 |
| P04.C04 | Hash Functions, Ciphers and Information-Theoretic Security | 273 | 304 | 31 |
| P04.C05 | Boolean Function Criteria | 304 | 314 | 10 |
| **P05** | **PART V: DECODING COMPLEXITY, STANDARDS AND REFERENCE FACTS** | 314 | 342 | 28 |
| P05.C01 | Decoding Problem Complexity | 314 | 325 | 11 |
| P05.C02 | Standards Parameter Reference | 325 | 342 | 17 |
| **P06** | **PART VI: MACHINE-GENERATED PARAMETER TABLES** | 342 | 768 | 426 |
| P06.C01 | Hamming Code Parameters Table | 342 | 362 | 20 |
| P06.C02 | Reed-Muller Parameter Table | 362 | 389 | 27 |
| P06.C03 | Binary BCH Parameter Tables (narrow-sense, primitive length) | 389 | 463 | 74 |
| P06.C04 | Reed-Solomon Parameter Table | 463 | 470 | 7 |
| P06.C05 | Cyclic Code Counts | 470 | 502 | 32 |
| P06.C06 | Sphere Packing and Gilbert-Varshamov Bound Table | 502 | 559 | 57 |
| P06.C07 | Primitive LFSR m-Sequence Table | 559 | 582 | 23 |
| P06.C08 | Toy Elliptic Curve Orders | 582 | 673 | 91 |
| P06.C09 | Binary Entropy and BSC Capacity Table | 673 | 684 | 11 |
| P06.C10 | Boolean Function Cryptographic Counts | 684 | 709 | 25 |
| P06.C11 | Lattice Constants Table | 709 | 718 | 9 |
| P06.C12 | Weight Enumerator Table | 718 | 730 | 12 |
| P06.C13 | Convolutional Free Distance Verification | 730 | 737 | 7 |
| P06.C14 | Griesmer Bound and Self-Dual Count Tables | 737 | 756 | 19 |
| P06.C15 | Hash Output Size Security Table | 756 | 765 | 9 |
| P06.C16 | Number Theoretic Transform Roots For PQC Moduli | 765 | 768 | 3 |
| **P07** | **FALLBACK AND APPROXIMATION METHODS: CODING THEORY AND CRYPTOGRAPHY MATH** | 768 | 909 | 141 |
| P07.C01 | Diagnosis and Method Selection | 768 | 774 | 6 |
| P07.C02 | List and Algebraic Decoding Extensions | 774 | 785 | 11 |
| P07.C03 | Belief Propagation and Message-Passing Approximations | 785 | 801 | 16 |
| P07.C04 | Polar And Turbo Decoding Approximations | 801 | 812 | 11 |
| P07.C05 | Lattice Reduction Heuristics | 812 | 824 | 12 |
| P07.C06 | Statistical Tests Of Generators And Sequences | 824 | 840 | 16 |
| P07.C07 | Certification, Error Control And Parameter Validation | 840 | 851 | 11 |
| P07.C08 | Fallback Numerical Tables | 851 | 909 | 58 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `coding-theory-and-cryptography-math.md`, 1132 lines, SHA-256 `772253399df14fc96a780098008234d8f7bc7487d680f1d15315cfcad28a0efd` |
| Table rows parsed | 484 |
| Rule lines parsed | 425 |
| **Leaves emitted below** | **909** |
| Source pipe-lines accounted for | 559 = 484 rows + 425 rule rows + 17 header rows + 17 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 909 of 909 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — PART I: CODING THEORY FOUNDATIONS  (leaves 0..65)


#### P01.C01 Block Code Basics  (leaves 0..23, 24 leaves)

> Scope: Coding theory and cryptography mathematics (discrete): block and linear codes (parameters, Hamming/Singleton/Plotkin/Elias/GV/LP bounds, weight enumerators, MacWilliams), Hamming, Golay, Reed-Muller, cyclic, BCH, Reed-Solomon, Goppa, algebraic-geometry, LDPC, turbo, polar, convolutional and spatially coupled codes at parameter level, decoding complexity and capacity facts, lattices and sphere packings, cryptographic mathematics at definition and parameter level (RSA/DH/ElGamal/DSA group-parameter statements, elliptic-curve group orders and named curves with standard parameters, pairing parameters, lattice and code-based problems with NIST PQC parameter sets, hash/MAC/block-cipher/stream-cipher mathematical structure, Boolean function cryptographic criteria, secret sharing, information-theoretic security), numerical tables generated and machine-checked in pure Python, and a final part of fallback and approximation methods (list decoding, belief-propagation approximations, successive-cancellation list, ordered-statistics decoding, lattice-reduction heuristics, statistical tests of generators). No keys or secrets, no attack tooling; RSA/primality/factoring/discrete-log algorithms are in M05 (discrete number theory), finite-field arithmetic and primitive-polynomial tables in M10/M06.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `3f7ca23d` | `Rule` | `Code Definition` | `A q-ary block code C of length n is a subset of F_q**n (alphabet size q >= 2); size M = \|C\|, rate R = log_q(M)/n, relative distance delta = d/n` |
| 1 | `1c4491f8` | `Rule` | `Hamming Distance: d_H(x,y)` | `number of coordinates where x_i != y_i; a metric (nonnegativity, symmetry, triangle inequality)` |
| 2 | `0327203e` | `Rule` | `Minimum Distance: d(C)` | `min over distinct x,y in C of d_H(x,y); notation (n,M,d)_q, and [n,k,d]_q when C is linear with M = q**k` |
| 3 | `09be107c` | `Rule` | `Error Detection Capacity` | `a code with minimum distance d detects up to d-1 errors` |
| 4 | `d84b87e9` | `Rule` | `Error Correction Capacity` | `nearest-neighbour decoding corrects t = floor((d-1)/2) errors (unique decoding radius)` |
| 5 | `4821b840` | `Rule` | `Erasure Correction` | `a code with minimum distance d corrects up to d-1 erasures; errors and erasures: 2*e + s <= d-1` |
| 6 | `87c47bd8` | `Rule` | `Hamming Weight` | `wt(x) = d_H(x,0); for linear C, d(C) = minimum nonzero weight` |
| 7 | `b7c132da` | `Rule` | `Sphere Volume` | `V_q(n,r) = sum_(i=0..r) C(n,i)*(q-1)**i (size of Hamming ball of radius r)` |
| 8 | `ce89c194` | `Rule` | `Equivalence of Codes` | `two codes are equivalent if related by coordinate permutation and per-coordinate symbol permutations (monomial equivalence for linear codes); parameters (n,M,d) invariant` |
| 9 | `89a42079` | `Rule` | `Maximum Code Size` | `A_q(n,d) = max M of an (n,M,d)_q code; A_q(n,d) <= q*A_q(n-1,d); A_2(n,2k-1) = A_2(n+1,2k) (puncture/extend by parity)` |
| 10 | `2dafbaf0` | `Rule` | `Linear Code Definition` | `a k-dimensional subspace C of F_q**n; generator matrix G (k x n) with C = rowspace(G); systematic form G = [I_k \| P]` |
| 11 | `9d728ca5` | `Rule` | `Parity Check Matrix` | `H ((n-k) x n) with C = kernel(H); systematic form H = [-P**T \| I_(n-k)]` |
| 12 | `7c26ac42` | `Rule` | `Syndrome` | `s = H*y**T; s = 0 iff y in C; coset leaders and standard array decode in q**(n-k) syndromes` |
| 13 | `60906cee` | `Rule` | `Dual Code` | `C_perp = {y : <x,y> = 0 for all x in C}, dimension n-k, (C_perp)_perp = C, generator of C_perp = parity check of C` |
| 14 | `5de8d2e9` | `Rule` | `Self-Orthogonal and Self-Dual` | `C subset C_perp (self-orthogonal); C = C_perp (self-dual, n even, k = n/2); binary self-dual codes have all weights even` |
| 15 | `82ded6b5` | `Rule` | `Distance via Parity Check` | `d(C) = smallest number of linearly dependent columns of H` |
| 16 | `170e476f` | `Rule` | `Puncturing: delete a coordinate: [n,k,d]` | `[n-1,k,d-1] (d > 1)` |
| 17 | `a810a51f` | `Rule` | `Shortening: keep codewords with 0 at a coordinate and delete it: [n,k,d]` | `[n-1,k-1,>=d]` |
| 18 | `a7230b85` | `Rule` | `Extending: add overall parity check to binary code with odd d: [n,k,d]` | `[n+1,k,d+1]` |
| 19 | `cabd1c62` | `Rule` | `Lengthening and Direct Sum: C1 (+) C2` | `[n1+n2, k1+k2, min(d1,d2)]` |
| 20 | `fb5a0220` | `Rule` | `u\|u+v Construction: [n,k1,d1] and [n,k2,d2]` | `[2n, k1+k2, min(2*d1, d2)] (Plotkin construction)` |
| 21 | `351fede2` | `Rule` | `Concatenation: outer [N,K,D]_(q**k) with inner [n,k,d]_q` | `[N*n, K*k, >= D*d]_q` |
| 22 | `3fa4bf0d` | `Rule` | `Product Code: C1 tensor C2` | `[n1*n2, k1*k2, d1*d2]` |
| 23 | `ee7d487f` | `Rule` | `Weight Distribution` | `A_i = number of codewords of weight i; A_0 = 1; sum A_i = q**k` |


#### P01.C02 Bounds on Codes  (leaves 24..42, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 24 | `c3187bb2` | `Rule` | `Singleton Bound` | `M <= q**(n-d+1); linear [n,k,d]_q: k + d <= n+1 (codes with equality are MDS)` |
| 25 | `0e5b2590` | `Rule` | `Hamming Bound` | `M * V_q(n,t) <= q**n with t = floor((d-1)/2) (sphere packing); codes with equality are perfect` |
| 26 | `caae2648` | `Rule` | `Perfect Codes Classification` | `nontrivial perfect codes over alphabets of prime-power size are Hamming-parameter codes, the binary Golay [23,12,7], the ternary Golay [11,6,5] (trivial: repetition odd length, whole space, single word)` |
| 27 | `3bf3f9ec` | `Rule` | `Gilbert-Varshamov Bound` | `A_q(n,d) >= q**n / V_q(n,d-1); linear version exists [n,k,d]_q whenever V_q(n-1,d-2) < q**(n-k)` |
| 28 | `231a739b` | `Rule` | `Asymptotic GV Bound` | `R >= 1 - H_q(delta) with H_q(x) = x*log_q(q-1) - x*log_q(x) - (1-x)*log_q(1-x), 0 <= delta <= 1 - 1/q` |
| 29 | `9772ea50` | `Rule` | `Plotkin Bound` | `if d > (1-1/q)*n then M <= d / (d - (1-1/q)*n); binary d even, n < 2d: A_2(n,d) <= 2*floor(d/(2*d-n)); A_2(2d,d) <= 4d` |
| 30 | `15bc8407` | `Rule` | `Asymptotic Plotkin` | `R(delta) = 0 for delta >= 1 - 1/q; R(delta) <= 1 - (q/(q-1))*delta for 0 <= delta <= 1 - 1/q` |
| 31 | `17af09e3` | `Rule` | `Elias-Bassalygo Bound` | `R(delta) <= 1 - H_q(J_q(delta)) with J_q(delta) = (1-1/q)*(1 - sqrt(1 - q*delta/(q-1)))` |
| 32 | `7608e89e` | `Rule` | `Johnson Radius` | `J_q(delta) = (1-1/q)(1 - sqrt(1 - q*delta/(q-1))); binary J_2(delta) = (1 - sqrt(1-2*delta))/2; list decoding of any code at radius < J_q(delta)*n has polynomial list size` |
| 33 | `9a949993` | `Rule` | `MRRW First Bound` | `binary R(delta) <= H_2(1/2 - sqrt(delta*(1-delta))) (McEliece-Rodemich-Rumsey-Welch, Delsarte LP)` |
| 34 | `70d54701` | `Rule` | `Delsarte LP Bound` | `A_2(n,d) <= max sum A_i subject to A_0 = 1, A_i = 0 for 0 < i < d, A_i >= 0, sum_i A_i*K_j(i) >= 0 for all j (Krawtchouk polynomials K_j)` |
| 35 | `819d1b6e` | `Rule` | `Krawtchouk Polynomial` | `K_j(x) = sum_(s=0..j) (-1)**s*(q-1)**(j-s)*C(x,s)*C(n-x,j-s) (degree j in x; binary q=2: (-1)**s*C(x,s)*C(n-x,j-s))` |
| 36 | `a9f0e0a7` | `Rule` | `Griesmer Bound` | `linear [n,k,d]_q: n >= sum_(i=0..k-1) ceil(d / q**i)` |
| 37 | `a9a8e450` | `Rule` | `Asymptotic Gap` | `GV lower and MRRW upper bounds are the best known general bounds; exact binary R(delta) for 0 < delta < 1/2 is unknown` |
| 38 | `01bc5f8c` | `Rule` | `Tsfasman-Vladut-Zink Bound` | `for q = p**(2m) >= 49 algebraic-geometry codes beat GV: R >= 1 - delta - 1/(sqrt(q) - 1)` |
| 39 | `79a11e93` | `Rule` | `Singleton Asymptotic` | `R <= 1 - delta; Reed-Solomon codes meet it over large alphabets (q >= n)` |
| 40 | `2c358dfa` | `Rule` | `Block Length Linear MDS Limit` | `MDS conjecture: nontrivial linear MDS [n,k]_q has n <= q+1 (n <= q+2 for q even, k = 3 or q-1); proven for prime q (Ball)` |
| 41 | `880e9e19` | `Rule` | `Known Exact A(n,d) Values` | `A_2(8,4) = 16, A_2(9,4) = 20, A_2(10,4) = 40, A_2(11,4) = 72, A_2(12,4) = 144, A_2(16,6) = 256 (Nordstrom-Robinson), A_2(23,7) = 4096, A_2(24,8) = 4096` |
| 42 | `984dcb49` | `Rule` | `Table Best Known Linear Codes` | `Grassl's codetables.de lists best known [n,k,d]_q bounds for q <= 9, n <= 256; entries are bounds not always tight` |


#### P01.C03 Weight Enumerators and MacWilliams  (leaves 43..55, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 43 | `3a79cc3b` | `Rule` | `Weight Enumerator` | `W_C(x,y) = sum_(c in C) x**(n-wt(c))*y**wt(c) = sum_i A_i*x**(n-i)*y**i` |
| 44 | `ce6e5ea0` | `Rule` | `MacWilliams Identity` | `W_(C_perp)(x,y) = (1/\|C\|)*W_C(x+(q-1)*y, x-y)` |
| 45 | `5975b909` | `Rule` | `MacWilliams Krawtchouk Form` | `B_j = (1/\|C\|)*sum_i A_i*K_j(i) (dual weight distribution)` |
| 46 | `9001b9ef` | `Rule` | `Pless Power Moments First Relations` | `for a binary linear code with dual distance >= 3: sum_j j*A_j = n*2**(k-1) and sum_j j**2*A_j = (n*(n+1)/4)*2**k; moments up to order d_perp-1 equal those of the binomial distribution scaled by \|C\|` |
| 47 | `04562cf3` | `Rule` | `Self-Dual Binary Enumerator` | `W_C(x,y) = W_C((x+y)/sqrt(2),(x-y)/sqrt(2)); Gleason: W_C is a polynomial in x**2+y**2 and x**2*y**2*(x**2-y**2)**2` |
| 48 | `f9b85bac` | `Rule` | `Gleason Theorem Doubly-Even` | `binary self-dual doubly-even code weight enumerator is a polynomial in the extended Hamming enumerator (x**8+14*x**4*y**4+y**8) and x**4*y**4*(x**4-y**4)**4; n divisible by 8` |
| 49 | `c86004d4` | `Rule` | `Extremal Self-Dual Bound` | `doubly-even self-dual [n,n/2,d]: d <= 4*floor(n/24)+4; extremal codes exist for n = 8 (d=4), 24 (d=8, Golay); n = 48 (d=12) exists; n = 72 (d=16) unknown` |
| 50 | `dd280ea9` | `Rule` | `Mass Formula` | `number of binary self-dual codes of length n (even) = prod_(i=1..n/2-1) (2**i + 1)` |
| 51 | `71ee9132` | `Rule` | `Complete Weight Enumerator and Split Enumerators` | `generalised MacWilliams identities hold for complete, symmetrised, Lee and Hamming enumerators over Z_4 and F_q` |
| 52 | `a892b966` | `Rule` | `Assmus-Mattson Theorem` | `if C has minimum distance d and C_perp has at most d-t nonzero weights <= n-t, then the codewords of each fixed weight in C (and C_perp) form t-designs` |
| 53 | `8af4df92` | `Rule` | `Weight Divisibility` | `Gleason-Pierce: a divisible code over F_q with q = 2,3,4 has divisor 2,3,2 for self-dual; divisor > 1 for other q forces q in {2,3,4}; Ward divisibility bound for others` |
| 54 | `8d5c26f4` | `Rule` | `Dual Distance and Orthogonal Arrays` | `C has dual distance d_perp iff C is an orthogonal array of strength d_perp - 1 (Delsarte)` |
| 55 | `6eb6ba7e` | `Rule` | `Covering Radius` | `rho(C) = max over x of min distance to C; sphere covering bound rho >= smallest r with V_q(n,r) >= q**(n-k); rho(C) <= number of distinct nonzero dual weights s (Delsarte)` |


#### P01.C04 Capacity and Shannon Theory  (leaves 56..65, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 56 | `dbbf57d4` | `Rule` | `Shannon Channel Coding Theorem: for a discrete memoryless channel of capacity C and rate R < C, codes exist with vanishing error probability as n` | `infinity; for R > C the error probability tends to 1 (strong converse)` |
| 57 | `1f24e187` | `Rule` | `BSC Capacity` | `C = 1 - H_2(p) bits per use (crossover p); BEC capacity C = 1 - eps; AWGN capacity C = (1/2)*log2(1 + SNR) bits per real use` |
| 58 | `7a993fb3` | `Rule` | `Shannon Hartley: C = B*log2(1 + S/N) bits/s for bandlimited AWGN; Shannon limit Eb/N0 > ln 2 = -1.59 dB as rate` | `0` |
| 59 | `4c96b89f` | `Rule` | `Eb/N0 Rate Relation` | `spectral efficiency r at capacity needs Eb/N0 >= (2**r - 1)/r; BPSK-input AWGN threshold for rate 1/2 is about 0.19 dB` |
| 60 | `8f0b9d9f` | `Rule` | `Random Coding Exponent` | `P_e <= 2**(-n*E_r(R)) with E_r(R) = max_(0<=rho<=1) [E_0(rho) - rho*R] (Gallager); positive iff R < C; sphere-packing exponent is an upper bound for R above critical rate` |
| 61 | `6863cc2b` | `Rule` | `Finite Blocklength Normal Approximation` | `log2 M*(n,eps) = n*C - sqrt(n*V)*Qinv(eps) + O(log n) (Polyanskiy-Poor-Verdu), V = channel dispersion; BSC V = p*(1-p)*(log2((1-p)/p))**2` |
| 62 | `27509e8d` | `Rule` | `Hamming Bound Asymptotic` | `R <= 1 - H_q(delta/2) (sphere packing, delta = d/n)` |
| 63 | `52431463` | `Rule` | `Capacity Achieving Families` | `polar codes (BEC, BMS channels), spatially coupled LDPC (BEC, BMS under BP), Reed-Muller codes on BEC and BSMS channels (recent results), random linear codes` |
| 64 | `ce94124d` | `Rule` | `Error Probability Union Bound` | `P_e <= sum_(d>=dmin) A_d*Q(sqrt(2*d*R*Eb/N0)) for BPSK over AWGN; dominated by the lowest weights at high SNR (asymptotic coding gain 10*log10(R*dmin) dB)` |
| 65 | `e7655c60` | `Rule` | `Coding Gain` | `asymptotic coding gain of soft-decision decoding of BPSK over AWGN is 10*log10(R*d_min) dB; hard-decision decoding loses up to about 2 dB (factor 2/pi in the exponent) relative to soft` |


### Part P02 — PART II: NAMED CODE FAMILIES  (leaves 66..137)


#### P02.C01 Hamming and Simplex Codes  (leaves 66..77, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 66 | `a17d7354` | `Rule` | `Hamming Code Construction` | `parity-check matrix columns are all nonzero vectors of F_q**r up to scalar; [ (q**r-1)/(q-1), n-r, 3 ]_q, perfect` |
| 67 | `d0a8f0e2` | `Rule` | `Binary Hamming Decoding` | `syndrome read as the binary index of the flipped position (columns ordered by binary value); one syndrome lookup, O(n) per word` |
| 68 | `e0a39722` | `Rule` | `Hamming Weight Enumerator` | `W(x,y) = ((x+y)**n + n*(x+y)**((n-1)/2)*(x-y)**((n+1)/2)) / (n+1), n = 2**r - 1` |
| 69 | `b3d43461` | `Rule` | `Hamming 7 4 Weight Distribution` | `[7,4,3]: A_0 = 1, A_3 = 7, A_4 = 7, A_7 = 1 (machine-checked)` |
| 70 | `6a9f75b4` | `Rule` | `Simplex Code` | `dual of the Hamming code, [2**r-1, r, 2**(r-1)], constant-weight (all nonzero words weight 2**(r-1)), equidistant; meets Plotkin and Griesmer` |
| 71 | `18e8e75a` | `Rule` | `Extended Hamming Code` | `[2**r, 2**r-r-1, 4]; extended Hamming [8,4,4] is self-dual and doubly-even, weights 0,4,8 with A_4 = 14` |
| 72 | `a832a574` | `Rule` | `First-Order Reed-Muller Equals Dual of Extended Hamming` | `RM(1,m) = [2**m, m+1, 2**(m-1)] with weights 0, 2**(m-1), 2**m (A_(2**(m-1)) = 2**(m+1)-2)` |
| 73 | `9b2c97a8` | `Rule` | `Hadamard Code` | `rows of Sylvester Hadamard matrix and complements: (2**m, 2**(m+1), 2**(m-1)) binary, equals RM(1,m); Plotkin-optimal` |
| 74 | `c398df4d` | `Rule` | `Hamming Code Over Larger Fields` | `q = 3, r = 2: [4,2,3]_3 tetracode (perfect, self-dual); q = 4, r = 2: [5,3,3]_4` |
| 75 | `1d329e6c` | `Rule` | `Shortened Hamming Codes` | `delete columns of H to get [2**r-1-s, 2**r-1-s-r, >=3]; used in CRC-style detection` |
| 76 | `2e4be7ff` | `Rule` | `Cyclic Redundancy Check` | `CRC of width w is the remainder of x**w*m(x) mod g(x) over GF(2); detects every burst of length <= w and every odd number of errors if (x+1) divides g; g = (x+1)*p(x) with p primitive of degree w-1 gives minimum distance 4 up to length 2**(w-1)-1` |
| 77 | `23a12c29` | `Rule` | `CRC Generators Table` | `CRC-8 0x07, CRC-16-CCITT 0x1021, CRC-16-IBM 0x8005, CRC-32 (IEEE 802.3) 0x04C11DB7, CRC-32C (Castagnoli) 0x1EDC6F41 (normal representation, x**w term implicit)` |


#### P02.C02 Golay Codes  (leaves 78..86, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 78 | `28bac23d` | `Rule` | `Binary Golay Code G23` | `perfect cyclic [23,12,7] code with generator g(x) = x**11+x**10+x**6+x**5+x**4+x**2+1 (one of two reciprocal polynomial factors of x**23-1 = (x+1)*g1*g2)` |
| 79 | `9c3b1832` | `Rule` | `Binary Golay Weight Distribution` | `G23: A_0=1, A_7=253, A_8=506, A_11=1288, A_12=1288, A_15=506, A_16=253, A_23=1 (machine-checked for weights 7,8)` |
| 80 | `7ef0c5cc` | `Rule` | `Extended Golay Code G24` | `[24,12,8] self-dual doubly-even, weights 0,8,12,16,24 with A_8 = 759, A_12 = 2576, A_16 = 759 (machine-checked, MacWilliams invariant)` |
| 81 | `94c17c5e` | `Rule` | `Golay Automorphisms` | `Aut(G24) = M24 (order 244823040), Aut(G23) = M23 (order 10200960); octads form the Steiner system S(5,8,24); M24 is 5-transitive` |
| 82 | `e63e8732` | `Rule` | `Golay Steiner Systems: G24 octads` | `S(5,8,24) with 759 blocks; G23 weight-7 words -> S(4,7,23) with 253 blocks; S(3,6,22) 77 blocks, S(2,5,21) projective plane of order 4` |
| 83 | `ca84f491` | `Rule` | `Ternary Golay Code` | `perfect [11,6,5]_3 code (quadratic-residue code), extended [12,6,6]_3 self-dual, automorphism group 2.M12 (M11 for the punctured)` |
| 84 | `84d4322a` | `Rule` | `Golay Decoding` | `syndrome table of 2048 cosets with leaders of weight <= 3 for G23; Kasami-style and Elia algebraic decoders correct 3 errors` |
| 85 | `6f194bc5` | `Rule` | `Golay Perfectness Check` | `2**23 = 2**12*(1+23+253+1771) with V(23,3) = 2048 (machine-checked)` |
| 86 | `2cc6705c` | `Rule` | `Leech Lattice Construction A` | `from G24 via Construction A/B; min norm 4 after scaling, kissing number 196560, automorphism group Co0 (order 8315553613086720000)` |


#### P02.C03 Reed-Muller Codes  (leaves 87..98, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 87 | `54635588` | `Rule` | `Reed-Muller Definition` | `RM(r,m) = evaluations of all Boolean polynomials of degree <= r in m variables over GF(2) on all 2**m points; length 2**m, dimension sum_(i=0..r) C(m,i), distance 2**(m-r)` |
| 88 | `b3ae4249` | `Rule` | `Reed-Muller Duality` | `RM(r,m)_perp = RM(m-r-1,m); RM(r,m) subset RM(r+1,m); RM(1,m) and RM(m-2,m) are extended Hamming duals` |
| 89 | `b7291c3d` | `Rule` | `Reed-Muller Plotkin Construction` | `RM(r,m) = {(u, u+v) : u in RM(r,m-1), v in RM(r-1,m-1)}` |
| 90 | `1ac824ad` | `Rule` | `Reed-Muller Self-Duality Condition` | `RM(r,m) is self-orthogonal iff 2*r < m; self-dual only for m = 2r+1 (e.g. RM(1,3) = [8,4,4])` |
| 91 | `e640b28c` | `Rule` | `Reed-Muller Minimum Weight Words` | `minimum-weight codewords of RM(r,m) are indicator functions of (m-r)-flats in AG(m,2); their number = 2**r * prod_(i=0..m-r-1) (2**(m-i)-1)/(2**(m-r-i)-1)` |
| 92 | `a33943e4` | `Rule` | `Reed-Muller Majority-Logic Decoding` | `Reed algorithm uses r+1 steps of majority voting over 2**(m-r) checks per coefficient, corrects floor((2**(m-r)-1)/2) errors` |
| 93 | `0804b222` | `Rule` | `Reed-Muller Fast Decoding` | `RM(1,m) soft decode by fast Hadamard transform in m*2**m additions (Green machine)` |
| 94 | `74cc38ba` | `Rule` | `Reed-Muller Recursive Decoding` | `Dumer recursive list decoding with u\|u+v structure; complexity O(n*log n) per path for small lists` |
| 95 | `9d89f369` | `Rule` | `Reed-Muller Capacity Results` | `RM codes achieve capacity on BEC (Kudekar et al. 2017) and BMS channels at constant rate (Abbe-Sandon 2023)` |
| 96 | `af3b2434` | `Rule` | `Generalised Reed-Muller` | `GRM_q(r,m) over F_q: length q**m, polynomial degree <= r, distance (q-s)*q**(m-t-1) with r = t*(q-1)+s, 0 <= s < q-1` |
| 97 | `09e14407` | `Rule` | `Nordstrom-Robinson Code` | `nonlinear (16,256,6) binary code, the image of the octacode (Z_4 Kerdock/Preparata) under the Gray map; beats every linear [16,8] code (d <= 5)` |
| 98 | `946f2279` | `Rule` | `Kerdock and Preparata Codes` | `for even m >= 4: Kerdock K(m) is a nonlinear (2**m, 2**(2*m), 2**(m-1) - 2**((m-2)/2)) binary code, Preparata P(m) a nonlinear (2**m, 2**(2**m-2*m), 6) code; their weight enumerators are MacWilliams transforms of each other (formal duality); m=4 both give Nordstrom-Robinson-type parameters (16,256,6)` |


#### P02.C04 Cyclic Codes  (leaves 99..114, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 99 | `0e271492` | `Rule` | `Cyclic Code Definition` | `a linear code closed under cyclic shift; ideals of F_q[x]/(x**n - 1); unique monic generator polynomial g(x) dividing x**n-1, dimension k = n - deg g` |
| 100 | `f0132d71` | `Rule` | `Check Polynomial` | `h(x) = (x**n - 1)/g(x); dual code generated by reciprocal of h(x); codeword c(x) iff c(x)*h(x) = 0 mod x**n-1` |
| 101 | `f7bf3946` | `Rule` | `Cyclic Code Count` | `for gcd(n,q) = 1, x**n - 1 factors into as many irreducible factors over F_q as there are q-cyclotomic cosets mod n, and cyclic codes correspond to subsets of factors, giving 2**(number of cosets) codes (table below)` |
| 102 | `d0527566` | `Rule` | `Cyclotomic Cosets` | `C_s = {s*q**j mod n}; the minimal polynomial of alpha**s has degree \|C_s\| = multiplicative order of q mod n/gcd(n,s)` |
| 103 | `7dda6e23` | `Rule` | `Idempotent Generator` | `a cyclic code has a unique idempotent theta(x) with theta**2 = theta mod x**n-1 generating it; theta(alpha**j) in {0,1} (Mattson-Solomon)` |
| 104 | `5d992fb5` | `Rule` | `Mattson-Solomon Polynomial` | `the DFT of a codeword over GF(q**m): A(z) = sum_j c(alpha**j)*z**(n-j); binary cyclic codes are inverse DFTs of vectors with zeros on cosets of the defining set` |
| 105 | `572d5be6` | `Rule` | `BCH Bound` | `a cyclic code whose defining set contains delta-1 consecutive powers (b, b+1, ..., b+delta-2) of alpha has minimum distance >= delta` |
| 106 | `12038de7` | `Rule` | `Hartmann-Tzeng Bound` | `defining set containing {b + i*c1 + j*c2 : 0<=i<=delta-2, 0<=j<=s} with gcd(n,c1) = 1, gcd(n,c2) < delta gives d >= delta + s` |
| 107 | `55dc9768` | `Rule` | `Roos Bound` | `generalisation of BCH/HT using two sets of exponents N and M, d >= \|N\| + \|M\| - 1 under a consecutive-ness condition on M` |
| 108 | `3a7bb620` | `Rule` | `Quadratic Residue Codes` | `prime n = +-1 mod 8 over GF(2): [n,(n+1)/2] with d**2 >= n (d**2 - d + 1 >= n if n = -1 mod 4); extended QR codes include Golay [24,12,8] and [48,24,12]` |
| 109 | `83218631` | `Rule` | `Burst Error Correction` | `a [n,k] cyclic code detects every burst of length <= n-k; Reiger bound: burst-correcting length b needs n-k >= 2*b` |
| 110 | `305a8239` | `Rule` | `Fire Codes` | `generator g(x) = (x**(2b-1)+1)*p(x), p irreducible of degree m >= b and period e: length n = lcm(2b-1,e), redundancy 2b-1+m, corrects bursts of length <= b` |
| 111 | `984078a6` | `Rule` | `Abramson Bound` | `a binary code of length n and redundancy r correcting single bursts of length <= b needs n <= 2**(r-b+1) + b - 1` |
| 112 | `bb38806c` | `Rule` | `Quasi-Cyclic and Constacyclic Codes` | `x**n - a ideals (constacyclic, a in F_q*, a != 0), index-l quasi-cyclic codes closed under shift by l positions; many best-known codes are QC; negacyclic = constacyclic with a = -1` |
| 113 | `9012693d` | `Rule` | `Repeated-Root Cyclic Codes` | `gcd(n,q) > 1 gives x**n - 1 = (x**n' - 1)**(p**s); distance of these codes follows Castagnoli-Massey-Schoeller-von Seemann formulas, typically poor` |
| 114 | `73d4af92` | `Rule` | `Z4 Linear Codes: codes over the ring Z_4 with Lee weight and Gray map phi: Z_4` | `F_2**2 (0->00, 1->01, 2->11, 3->10), an isometry from Lee weight to Hamming weight` |


#### P02.C05 BCH and Reed-Solomon Codes  (leaves 115..137, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 115 | `aa1f1f8e` | `Rule` | `BCH Code Definition` | `BCH(n,q,delta,b) is the cyclic code over F_q of length n with generator g(x) = lcm of minimal polynomials of alpha**b ... alpha**(b+delta-2); narrow-sense when b = 1, primitive when n = q**m-1` |
| 116 | `0f847786` | `Rule` | `BCH Parameters Bound` | `dimension k >= n - m*ceil((delta-1)*(1-1/q)) with m = ord_n(q); for binary narrow-sense delta = 2t+1: k >= n - m*t` |
| 117 | `72b8dc50` | `Rule` | `BCH Even Distance Trick` | `binary narrow-sense BCH with delta even has the same g(x) as delta+1 (conjugate roots), so designed distances effectively odd` |
| 118 | `a1166610` | `Rule` | `BCH Decoding Chain: syndromes S_j = r(alpha**j)` | `error locator via Berlekamp-Massey or Peterson (O(t**2)) -> Chien search (O(n*t)) -> Forney magnitudes (nonbinary); binary BCH needs no magnitudes` |
| 119 | `e94a19ee` | `Rule` | `Peterson-Gorenstein-Zierler Decoder` | `solves the Hankel system M_nu*Lambda = -S for locator polynomial degree nu <= t; O(t**3) by Gaussian elimination, decreasing nu on singular determinant` |
| 120 | `52937a3e` | `Rule` | `Berlekamp-Massey Algorithm` | `synthesises the shortest LFSR generating syndrome sequence S_1..S_2t in O(t**2) field operations; nu = L = LFSR length equals number of errors if <= t` |
| 121 | `8360de7e` | `Rule` | `Euclidean Decoder (Sugiyama)` | `extended Euclid on x**(2t) and syndrome polynomial S(x) until deg remainder < t gives locator and evaluator; O(t**2)` |
| 122 | `2510310a` | `Rule` | `Key Equation` | `Lambda(x)*S(x) = Omega(x) mod x**(2t) with deg Omega < nu; error values by Forney: e_k = -X_k**(1-b)*Omega(X_k**(-1))/Lambda'(X_k**(-1))` |
| 123 | `7f4939a2` | `Rule` | `Chien Search` | `evaluate Lambda(alpha**-i) for all i by constant-multiplier registers, n*t constant multiplications; roots give error positions` |
| 124 | `b12d2093` | `Rule` | `Reed-Solomon Code Definition` | `RS_q[n,k] = {(f(a_1),...,f(a_n)) : deg f < k} for distinct a_i in F_q, n <= q; MDS [n,k,n-k+1]; the primitive cyclic form has n = q-1 and generator prod_(i=1..n-k)(x - alpha**(b+i-1))` |
| 125 | `001e13d8` | `Rule` | `Generalised Reed-Solomon` | `GRS_k(a,v) with column multipliers v_i != 0: {(v_1 f(a_1),...,v_n f(a_n))}; dual of a GRS code is a GRS code with the same evaluation points` |
| 126 | `123bbb34` | `Rule` | `RS Extended and Doubly Extended` | `appending the evaluation at infinity (leading coefficient) gives n = q+1 MDS [q+1,k,q-k+2]` |
| 127 | `8ca015aa` | `Rule` | `RS Erasure and Error Capability` | `corrects e errors and s erasures when 2*e+s <= n-k; erasure-only decode is Lagrange interpolation, O(k*n) or O(n*log**2 n) fast` |
| 128 | `134f9a98` | `Rule` | `RS Dual Basis and Bit Level` | `RS over GF(2**m) mapped to bits via a basis; a burst of b bits touches at most ceil((b-1)/m)+1 symbols` |
| 129 | `78248895` | `Rule` | `Shortened and Punctured RS` | `shortening keeps MDS [n-s,k-s]; puncturing gives [n-1,k,d-1]; used in CD (CIRC), DVB (204,188) and CCSDS (255,223) t=16` |
| 130 | `8dbdb3cf` | `Rule` | `Standard RS Codes` | `CCSDS RS(255,223) t=16 over GF(2**8); DVB RS(204,188) t=8 (shortened from (255,239)); CD CIRC uses RS(32,28) and RS(28,24) over GF(2**8)` |
| 131 | `5b211eb1` | `Rule` | `RS List Decoding Radius` | `Guruswami-Sudan corrects up to n - sqrt(n*(k-1)) errors in polynomial time (Johnson radius); Sudan algorithm n - sqrt(2*k*n); unique decoding radius (n-k)/2` |
| 132 | `340137c9` | `Rule` | `Guruswami-Sudan Parameters` | `interpolate a nonzero Q(x,y) with multiplicity m at all points (a_i,r_i) and (1,k-1)-weighted degree about m*sqrt(n*(k-1)), then factor Q for roots y = f(x), deg f < k; list size about m*sqrt(n/(k-1)); naive interpolation O(n**2*m**4), faster methods (Koetter, Lee-O'Sullivan, Alekhnovich) lower` |
| 133 | `45a6f5d0` | `Rule` | `Parvaresh-Vardy and Folded RS` | `folded RS (Guruswami-Rudra) achieves list decoding up to 1 - R - eps fraction errors at rate R (capacity) over alphabet of size growing with 1/eps` |
| 134 | `f09581eb` | `Rule` | `Algebraic Geometry Codes` | `Goppa C(D,G) = {(f(P_1),...,f(P_n)) : f in L(G)}, parameters [n, k >= deg G - g + 1, d >= n - deg G] on a curve of genus g with n rational points; Hermitian codes q**2 curve y**q + y = x**(q+1) with n = q**3 points` |
| 135 | `cfc40438` | `Rule` | `Goppa Codes` | `binary Goppa code Gamma(L,g) with L subset GF(2**m), g irreducible degree t: [n <= 2**m, >= n - m*t, >= 2*t+1] (separable binary: d >= 2t+1); used in McEliece` |
| 136 | `a44b180a` | `Rule` | `Alternant Codes` | `sub-field subcodes of GRS codes; BCH, Goppa and Srivastava codes are alternant; parameters [n, >= n - m*r, >= r+1]` |
| 137 | `9105294a` | `Rule` | `Justesen Codes` | `explicit asymptotically good binary concatenated family (rate and relative distance both bounded away from zero) from an RS outer code and a different inner codeword per position (Wozencraft ensemble)` |


### Part P03 — PART III: MODERN, CONVOLUTIONAL AND LATTICE CODES  (leaves 138..202)


#### P03.C01 LDPC Codes  (leaves 138..155, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 138 | `ca9783e5` | `Rule` | `LDPC Definition` | `low-density parity-check code = nullspace of a sparse H; Tanner graph bipartite between variable nodes (columns) and check nodes (rows); regular (dv,dc): column weight dv, row weight dc` |
| 139 | `6f265320` | `Rule` | `LDPC Design Rate` | `R >= 1 - dv/dc for (dv,dc)-regular (equality for full-rank H); irregular with edge-perspective polynomials lambda(x), rho(x): R = 1 - integral(0..1) rho(x) dx / integral(0..1) lambda(x) dx` |
| 140 | `27633882` | `Rule` | `LDPC Girth` | `shortest cycle in the Tanner graph; girth >= 6 means no two columns share two rows; cycles of length 4 degrade belief propagation` |
| 141 | `7608b3ea` | `Rule` | `Gallager Bound` | `regular LDPC with dv >= 3 has minimum distance growing linearly in n with high probability; dv = 2 gives d = O(log n)` |
| 142 | `53320613` | `Rule` | `Belief Propagation Decoding` | `sum-product messages on the Tanner graph, check update tanh(L_c/2) = prod tanh(L_v/2); exact on cycle-free graphs, iterations I with cost O(E) per iteration (E = number of edges)` |
| 143 | `b877dd0c` | `Rule` | `Min-Sum Approximation` | `check update L_c = (prod sign(L_v))*min\|L_v\|; overestimates magnitude, loses about 0.2 to 0.5 dB, repaired by normalisation (scale ~0.75) or offset (beta ~0.15) min-sum` |
| 144 | `5b471468` | `Rule` | `Density Evolution` | `tracks message distributions under BP for the cycle-free ensemble; threshold (3,6) regular: BEC eps* = 0.4294, BSC p* = 0.084, AWGN sigma* = 0.88 (Eb/N0 = 1.11 dB)` |
| 145 | `fd14725c` | `Rule` | `BEC Density Evolution` | `x_(l+1) = eps*lambda(1 - rho(1 - x_l)); threshold eps* = inf{eps : eps*lambda(1-rho(1-x)) < x for all x in (0,1]}` |
| 146 | `4489baa4` | `Rule` | `Stopping Sets` | `on the BEC, BP fails exactly when erased set contains a nonempty stopping set (set of variable nodes whose neighbouring checks each touch it at least twice)` |
| 147 | `eda4522f` | `Rule` | `Trapping and Absorbing Sets` | `(a,b) trapping set a variable nodes with b odd-degree checks; dominate the error floor on AWGN and BSC` |
| 148 | `3d16f5a7` | `Rule` | `Irregular LDPC Optimisation` | `degree distributions optimised by differential evolution reach thresholds within 0.0045 dB of the BI-AWGN capacity (Chung-Forney-Richardson-Urbanke) at long block length` |
| 149 | `5c9d8160` | `Rule` | `Capacity Achieving on BEC` | `Luby-Mitzenmacher-Shokrollahi-Spielman ensembles with lambda(x) ~ sum x**(i-1)/(i-1) approach capacity with constant average degree growing like log(1/eps)` |
| 150 | `3df657f7` | `Rule` | `Quasi-Cyclic LDPC` | `H built from Z x Z circulant permutation blocks via base matrix (protograph lifting), encode by shift registers; storage = base matrix + shifts` |
| 151 | `b9ed0992` | `Rule` | `Protograph Lifting` | `copy-and-permute a small base graph Z times; preserves degrees and local structure; girth increases with lift choices` |
| 152 | `a29612d5` | `Rule` | `Spatially Coupled LDPC` | `coupling L copies of a regular ensemble in a chain with termination gives threshold saturation: BP threshold equals MAP threshold (Kudekar-Richardson-Urbanke), rate loss O(w/L)` |
| 153 | `34a91b78` | `Rule` | `Encoding Complexity` | `Richardson-Urbanke approximate lower-triangular form gives encoding O(n + g**2) with gap g; quasi-cyclic and repeat-accumulate give O(n)` |
| 154 | `7c2acf21` | `Rule` | `Standard LDPC Codes` | `5G NR base graph 1 (46 x 68, rates 1/3..8/9, Z up to 384), base graph 2 (42 x 52, rates 1/5..2/3); DVB-S2 n = 64800 and 16200, rates 1/4..9/10 (IRA); IEEE 802.11n n = 648, 1296, 1944; CCSDS C2 (8160,7136) and AR4JA protographs` |
| 155 | `6e515e5b` | `Rule` | `Repeat-Accumulate Codes` | `repeat q times, interleave, accumulate by 1/(1+D): rate 1/q, thresholds near capacity for irregular IRA; linear time encode` |


#### P03.C02 Turbo and Convolutional Codes  (leaves 156..171, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 156 | `2d786600` | `Rule` | `Convolutional Code Definition` | `rate k/n encoder with memory m (constraint length K = m+1) is a linear time-invariant map over F_2[D]: generator matrix G(D) of k x n polynomials; free distance d_free is the minimum output weight of a nonzero finite path` |
| 157 | `d6894933` | `Rule` | `Viterbi Algorithm` | `maximum-likelihood sequence decoding on a trellis with 2**(K-1) states; per input bit 2**K branch metric additions for rate 1/n binary; memory 2**(K-1) survivors of depth about 5K` |
| 158 | `7b1e1b44` | `Rule` | `Standard Rate 1/2 Optimal Codes` | `(K, generators octal, d_free): (3, 7 5, 5), (4, 17 15, 6), (5, 35 23, 7), (6, 75 53, 8), (7, 171 133, 10), (8, 371 247, 10), (9, 753 561, 12)` |
| 159 | `9ba45eef` | `Rule` | `Standard Rate 1/3 Code K=7` | `generators (171,165,133) octal, d_free = 15 (NASA/CCSDS and Voyager-era Viterbi rate 1/2 uses (171,133))` |
| 160 | `4441e1bf` | `Rule` | `Catastrophic Encoders` | `encoder with gcd of k x k minors of G(D) not a power of D can map infinite-weight inputs to finite-weight outputs; avoided by gcd = D**s (Massey-Sain)` |
| 161 | `aa006a8d` | `Rule` | `Convolutional Puncturing` | `delete periodic output bits to raise rate (2/3, 3/4, 5/6, 7/8) from a rate 1/2 mother code using the same trellis; higher rate costs d_free` |
| 162 | `f8bc38b2` | `Rule` | `Tail-Biting and Termination` | `zero tail adds m info-free bits per block (rate loss m/L); tail-biting starts and ends in the same state (wrap-around Viterbi), 2**(K-1) times more complex` |
| 163 | `86a3bc83` | `Rule` | `Sequential Decoding` | `Fano and stack algorithms: cutoff rate R_0 = 1 - log2(1+2*sqrt(p*(1-p))) for BSC limits computationally bounded decoding; complexity Pareto-distributed` |
| 164 | `26da5efb` | `Rule` | `BCJR Algorithm` | `forward-backward MAP symbol-by-symbol decoding on a trellis, O(2**(K-1)) per symbol, log-MAP exact, max-log-MAP drops the Jacobian log(1+e**-\|x\|) correction (about 0.3 to 0.5 dB loss for turbo)` |
| 165 | `3a568bbf` | `Rule` | `Jacobian Logarithm` | `max*(a,b) = log(e**a + e**b) = max(a,b) + log(1 + e**(-\|a-b\|)), correction table with 8 entries suffices` |
| 166 | `5912f602` | `Rule` | `Turbo Code` | `two parallel recursive systematic convolutional (RSC) encoders linked by an interleaver of length K, rate 1/3 with systematic plus two parity streams; iterative extrinsic information exchange with BCJR` |
| 167 | `8ce4be61` | `Rule` | `3GPP Turbo Constituent` | `RSC with feedback 1+D**2+D**3 (octal 13) and feedforward 1+D+D**3 (octal 15), 8 states, rate 1/3; LTE uses QPP interleaver pi(i) = f1*i + f2*i**2 mod K` |
| 168 | `f8da969f` | `Rule` | `Turbo Interleaver Gain` | `with a uniform interleaver of length K, parallel concatenation of RSC codes has error floor BER ~ 1/K (weight-2 inputs dominate); the floor is set by free distance of the composite code` |
| 169 | `f1ebc42b` | `Rule` | `EXIT Chart` | `extrinsic information transfer functions I_E = T(I_A) of the two decoders; the open tunnel predicts convergence; threshold from the first intersection` |
| 170 | `64bedc95` | `Rule` | `Serially Concatenated and Product Codes` | `serial concatenation with outer free distance d_o has interleaver gain K**(-floor((d_o+1)/2)); turbo product codes of extended Hamming [8,4,4] rows and columns have d = 16` |
| 171 | `be99b6d4` | `Rule` | `Tail-Biting Convolutional in LTE` | `rate 1/3 K=7 tail-biting convolutional code for control channels (generators 133, 171, 165 octal)` |


#### P03.C03 Polar Codes  (leaves 172..181, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 172 | `0e921d6e` | `Rule` | `Polar Kernel` | `F = [[1,0],[1,1]]; G_N = B_N * F**(tensor n), N = 2**n, B_N bit-reversal; encoder x = u*G_N costs N/2*log2(N) XOR operations` |
| 173 | `22281c90` | `Rule` | `Channel Polarization` | `synthetic channels W_N**(i) become almost perfect or useless as N grows: fraction I(W) good, 1 - I(W) bad (Arikan 2009)` |
| 174 | `7806278f` | `Rule` | `Polarization Rate` | `block error probability of SC decoding <= 2**(-N**beta) for any beta < 1/2 (Arikan-Telatar); this exponent 1/2 is tight for the 2x2 kernel` |
| 175 | `ea8d7009` | `Rule` | `BEC Polar Recursion` | `Bhattacharyya parameters Z(W-) = 2*Z - Z**2 and Z(W+) = Z**2; erasure probabilities evolve identically; exact construction of polar codes for the BEC` |
| 176 | `0bd38a99` | `Rule` | `Frozen Set Selection` | `information set = indices with the K smallest Z (or largest mutual information); Gaussian approximation, Tal-Vardy degrading/upgrading, and RM-polar (Hamming-weight of row index) construction` |
| 177 | `7124545b` | `Rule` | `Polar Successive Cancellation` | `decode u_i sequentially using LLR recursions f(a,b) = sign(a)*sign(b)*min(\|a\|,\|b\|) (min-sum) and g(a,b,u) = (-1)**u*a + b; O(N*log N) time, O(N) memory` |
| 178 | `7b4cb8dc` | `Rule` | `Polar SC List Decoding` | `L parallel SC paths, path metric update by penalising the unlikely bit; O(L*N*log N); CRC-aided (CA-SCL) selects the path passing CRC and approaches ML at L = 8 to 32` |
| 179 | `1bbe91e5` | `Rule` | `Polar Code in 5G NR` | `control channel polar with N up to 512 (downlink) and 1024 (uplink), CRC-aided, rate matching by puncturing/shortening/repetition; data channel uses LDPC` |
| 180 | `4009c926` | `Rule` | `Polar Minimum Distance` | `for K information bits with RM-style rows min distance = min over info rows of 2**(wt(row index)); polar codes with large N have low d_min unless CRC or dynamic frozen bits added` |
| 181 | `fd127e38` | `Rule` | `Polar Kernel Generalisations` | `l x l kernels with scaling exponent mu (finite-length gap to capacity ~ N**(-1/mu)); the Arikan 2x2 kernel has mu = 3.627 on the BEC, larger kernels reduce mu toward the random-code value 2 (Fazeli-Hassani-Mondelli-Vardy)` |


#### P03.C04 Lattices in Coding and Packing  (leaves 182..202, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 182 | `b57dd300` | `Rule` | `Lattice Definition` | `Lambda = {sum_i z_i*b_i : z in Z**n} for linearly independent b_i in R**n; determinant det Lambda = \|det B\| = covolume; minimum norm d_min**2; Gram matrix B*B**T` |
| 183 | `95facef7` | `Rule` | `Dual Lattice` | `Lambda* = {y : <x,y> in Z for all x in Lambda}, det Lambda* = 1/det Lambda; self-dual (unimodular) lattices need integral Gram: even unimodular exist only for n = 0 mod 8` |
| 184 | `26142ad2` | `Rule` | `Theta Series` | `Theta_Lambda(z) = sum_(x in Lambda) q**(\|\|x\|\|**2) = number of lattice vectors of each norm; E8 theta = 1 + 240*q**2 + 2160*q**4 + ...; Leech theta = 1 + 196560*q**4 + 16773120*q**6 + ...` |
| 185 | `ad7afb89` | `Rule` | `Hermite Constant` | `gamma_n = sup over lattices of d_min**2/det(Lambda)**(2/n); proved exactly for n <= 8 and n = 24 (table below); Blichfeldt upper bound gamma_n <= (2/pi)*Gamma(2+n/2)**(2/n); asymptotically n/(2*pi*e) <= gamma_n <= 1.744*n/(2*pi*e)` |
| 186 | `0358e626` | `Rule` | `Minkowski-Hlawka Theorem` | `lattices exist with packing density >= 2*zeta(n)/2**n, so density >= 2**(-n) asymptotically (Rogers improves by a linear factor in n)` |
| 187 | `8ccdaaec` | `Rule` | `Kissing Number` | `maximum number of unit spheres touching a central unit sphere; 2, 6, 12 (n=1,2,3), 24 (n=4), 40 (n=5 lattice D5, upper 44), 72 (n=6), 126 (n=7), 240 (n=8, E8), 196560 (n=24, Leech) exact for 1,2,3,4,8,24` |
| 188 | `46b05b99` | `Rule` | `Sphere Packing Density` | `packing density = vol(unit ball)*r**n/det Lambda; E8 optimal among all packings in R**8 with density pi**4/384 (Viazovska 2016), Leech in R**24 with density pi**12/12! (Cohn-Kumar-Miller-Radchenko-Viazovska 2017)` |
| 189 | `2e8e3f1a` | `Rule` | `E8 Lattice` | `the even unimodular lattice of rank 8, roots = 240 vectors (112 of shape (+-1,+-1,0^6) and 128 of shape (+-1/2)**8 with even minus signs); Weyl group order 696729600; construction A from extended Hamming [8,4,4]` |
| 190 | `d03efd48` | `Rule` | `Leech Lattice` | `unique even unimodular lattice of rank 24 with no roots (min norm 4), kissing 196560, automorphism group Co0, built from the extended Golay code via Construction A with scaling by 1/sqrt(8)` |
| 191 | `7a4e3448` | `Rule` | `Barnes-Wall Lattices` | `BW_(2**m) of rank 2**m built from Reed-Muller codes via Construction D, automorphism groups of Clifford type; BW_8 = E8, BW_16 has kissing number 4320, BW_32 kissing number 146880` |
| 192 | `9e9c3522` | `Rule` | `Root Lattices` | `A_n (kissing n*(n+1)), D_n (2*n*(n-1)), E6 (72), E7 (126), E8 (240); sphere packing densities D4 = pi**2/16, A2 = pi/(2*sqrt(3)), A3 = pi/(3*sqrt(2))` |
| 193 | `c7b71f17` | `Rule` | `Construction A` | `Lambda = C + 2*Z**n for a binary code C subset {0,1}**n; det = 2**(n-k), d_min**2 = min(4, d(C)); Constructions B,C,D use nested codes and give E8 and Leech` |
| 194 | `087b5ef6` | `Rule` | `Nominal Coding Gain` | `gamma_c(Lambda) = d_min**2/det(Lambda)**(2/n) (dB: 10*log10); E8 gives 2 (3.01 dB), Leech 4 (6.02 dB), Z**n 1 (0 dB), A2 about 1.1547 (0.62 dB)` |
| 195 | `88b164da` | `Rule` | `Shaping Gain` | `spherical shaping region gains up to pi*e/6 = 1.53 dB (the ultimate shaping gain) over the cubic constellation` |
| 196 | `23d2939e` | `Rule` | `Voronoi Cells` | `Voronoi region V(0) = {x : \|\|x\|\| <= \|\|x-v\|\| for all v in Lambda}; Voronoi theorem: at most 2*(2**n - 1) lattice vectors are relevant (define facets), attained by generic lattices` |
| 197 | `a334baf0` | `Rule` | `Closest Vector Problem (CVP) Complexity` | `exact CVP/SVP deterministic Voronoi-cell algorithm 2**(2n+o(n)) time, Micciancio-Voulgaris; sieving 2**(0.292n+o(n)) heuristic (BDGL, quantum 2**(0.265n)); enumeration with pruning n**(n/(2e)+o(n))` |
| 198 | `42326a18` | `Rule` | `Sphere Decoder` | `Fincke-Pohst/Schnorr-Euchner enumeration for CVP in MIMO channels, complexity exponential in n for fixed SNR, polynomial average at high SNR` |
| 199 | `f7cf3881` | `Rule` | `Lattice Reduction Basics` | `LLL (delta = 3/4) gives \|\|b_1\|\| <= (4/3)**((n-1)/4)*det(Lambda)**(1/n) after O(n**2*log B) swaps (arithmetic cost O(n**4*log B) with exact rationals, B = max input norm); BKZ-beta improves the approximation factor to about beta**(n/(2*beta))` |
| 200 | `ffc87aaa` | `Rule` | `Hermite Factor` | `root-Hermite factor delta_0 = (\|\|b_1\|\|/det**(1/n))**(1/n); LLL gives about 1.0219, BKZ-20 about 1.0128, BKZ-beta heuristic delta_0 ~ ((pi*beta)**(1/beta)*beta/(2*pi*e))**(1/(2*(beta-1)))` |
| 201 | `8863bc76` | `Rule` | `Gaussian Heuristic` | `expected shortest vector length lambda_1 ~ sqrt(n/(2*pi*e))*det(Lambda)**(1/n); number of lattice points in a ball of volume V is about V/det` |
| 202 | `bd2ed8bd` | `Rule` | `Babai Rounding and Nearest Plane` | `CVP approximation within factor 2**(n/2) (nearest plane after LLL) in polynomial time; rounding off error bounded by half the sum of GS norms` |


### Part P04 — PART IV: CRYPTOGRAPHIC MATHEMATICS  (leaves 203..313)


#### P04.C01 Public-Key Group-Based Schemes (definitions and parameters only)  (leaves 203..220, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 203 | `4477da85` | `Rule` | `RSA Key Structure` | `modulus n = p*q (p, q distinct large primes), public exponent e with gcd(e, lambda(n)) = 1, private d = e**(-1) mod lambda(n), lambda = lcm(p-1,q-1); correctness m**(e*d) = m mod n by CRT and Fermat (algorithms and number theory in M05)` |
| 204 | `08078aa0` | `Rule` | `RSA Parameter Conventions` | `modulus sizes 2048, 3072, 4096 bits; e = 65537 = 2**16+1 (Fermat prime F4) standard; CRT private form uses dp = d mod (p-1), dq = d mod (q-1), qinv = q**(-1) mod p, about 4 times faster than direct modexp` |
| 205 | `159bf941` | `Rule` | `RSA Security Equivalence` | `strength estimates (NIST SP 800-57): 112-bit security ~ 2048-bit modulus, 128-bit ~ 3072, 192-bit ~ 7680, 256-bit ~ 15360 (general number field sieve cost)` |
| 206 | `b513b54a` | `Rule` | `Padding Schemes` | `OAEP (encryption) and PSS (signatures) from PKCS#1 v2.2 with a hash and mask generation function MGF1; textbook RSA is deterministic and malleable (multiplicative homomorphism E(m1)*E(m2) = E(m1*m2))` |
| 207 | `652ddc3e` | `Rule` | `Diffie-Hellman Key Exchange` | `public group G = <g> of prime order q; A sends g**a, B sends g**b, shared key g**(a*b); security rests on CDH/DDH in G; for subgroup of Z_p* choose p = 2q+1 (safe prime) or p-1 divisible by a prime q of >= 224 bits` |
| 208 | `ad8d4b06` | `Rule` | `Standard Finite-Field DH Groups` | `RFC 3526 MODP groups 14 (2048-bit), 15 (3072), 16 (4096), generator 2, safe primes p = 2**N - 2**(N-64) - 1 + 2**64*(floor(2**(N-130)*pi) + c); RFC 7919 ffdhe2048, ffdhe3072, ffdhe4096, ffdhe6144, ffdhe8192 (safe primes from digits of e)` |
| 209 | `fec9180f` | `Rule` | `ElGamal Encryption` | `public y = g**x; ciphertext (c1,c2) = (g**k, m*y**k) with fresh k; decrypt m = c2/c1**x; ciphertext expansion factor 2; semantic security iff DDH holds in G; multiplicatively homomorphic` |
| 210 | `339d379f` | `Rule` | `ElGamal Signature and DSA` | `DSA parameters (p,q,g) with q \| p-1; FIPS 186 sizes (L,N) = (2048,224), (2048,256), (3072,256) (1024/160 retired); signature (r,s) with r = (g**k mod p) mod q, s = k**(-1)*(H(m)+x*r) mod q` |
| 211 | `6fc77a3f` | `Rule` | `Schnorr Signature and Identification` | `commit R = g**k, challenge e = H(R\|\|m), response s = k + x*e mod q; verification g**s = R*y**e; Fiat-Shamir transform of a sigma protocol with special soundness and honest-verifier zero knowledge` |
| 212 | `c1a58a98` | `Rule` | `Pedersen Commitment` | `C = g**m*h**r in prime-order group with log_g(h) unknown; perfectly hiding (r uniform), computationally binding (DL), additively homomorphic` |
| 213 | `99adba87` | `Rule` | `Paillier Cryptosystem` | `n = p*q, E(m) = (1+n)**m*r**n mod n**2, additively homomorphic E(m1)*E(m2) = E(m1+m2), decryption via L(c**lambda mod n**2) with L(u) = (u-1)/n; semantic security under decisional composite residuosity` |
| 214 | `390acc71` | `Rule` | `Rabin Cryptosystem` | `c = m**2 mod n, four square roots, decryption ambiguity resolved by redundancy; recovering m is as hard as factoring n` |
| 215 | `8e3263d0` | `Rule` | `Goldwasser-Micali` | `encryption of a bit by a quadratic residue / pseudo-residue modulo n = p*q; semantically secure under quadratic residuosity, ciphertext expansion log2 n per bit` |
| 216 | `ec2750c2` | `Rule` | `Generic Group Lower Bound` | `any generic algorithm solving discrete log in a group of prime order q needs Omega(sqrt(q)) operations (Shoup); Pollard rho achieves sqrt(pi*q/4) expected group operations` |
| 217 | `b0e6dd69` | `Rule` | `Baby-Step Giant-Step Cost` | `time and memory O(sqrt(q)) in a group of order q; Pohlig-Hellman reduces to the largest prime factor of the order, so prime-order (or near-prime-order) groups are required` |
| 218 | `e9d4a3dd` | `Rule` | `Index Calculus Security` | `in Z_p* subexponential L_p[1/3, (64/9)**(1/3)] (number field sieve); in elliptic curve groups of large prime order no known subexponential attack, so the same security needs much shorter keys` |
| 219 | `943b441a` | `Rule` | `Security Level and Key Size` | `bits of security = log2 of work factor; ECC key size 2*s bits for s-bit security (e.g. 256-bit curve ~ 128-bit security), RSA/DH ~ s**3-ish growth: 3072-bit for 128-bit security` |
| 220 | `485aa2dc` | `Rule` | `Zero-Knowledge Definitions` | `completeness, soundness (special/knowledge), zero-knowledge (perfect, statistical, computational) via a simulator indistinguishable from real transcripts` |


#### P04.C02 Elliptic Curve Mathematics  (leaves 221..252, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 221 | `f5a44c29` | `Rule` | `Weierstrass Form` | `y**2 = x**3 + a*x + b over F_p (p > 3), nonsingular iff 4*a**3 + 27*b**2 != 0 mod p; discriminant Delta = -16*(4*a**3+27*b**2); j-invariant j = 1728*4*a**3/(4*a**3+27*b**2)` |
| 222 | `09a7cec6` | `Rule` | `Group Law Chord-Tangent` | `P+Q: lambda = (y2-y1)/(x2-x1) (P != Q), (3*x1**2+a)/(2*y1) (P = Q); x3 = lambda**2 - x1 - x2, y3 = lambda*(x1-x3) - y1; identity point at infinity; inverse of (x,y) is (x,-y)` |
| 223 | `5e8f025d` | `Rule` | `Hasse Bound` | `\|#E(F_q) - (q+1)\| <= 2*sqrt(q); #E = q + 1 - t with trace of Frobenius t; every integer in the Hasse interval is attained by some curve for prime q (Deuring)` |
| 224 | `c77ec11f` | `Rule` | `Zeta Function` | `Z(E/F_q, T) = (1 - t*T + q*T**2)/((1-T)*(1-q*T)); #E(F_(q**n)) = q**n + 1 - alpha**n - beta**n with alpha + beta = t, alpha*beta = q` |
| 225 | `04cc90c1` | `Rule` | `Group Structure` | `E(F_q) is isomorphic to Z/n1 x Z/n2 with n1 \| n2 and n1 \| q-1; cyclic when n1 = 1; cofactor h = #E/r for subgroup of prime order r` |
| 226 | `28604e78` | `Rule` | `Schoof Algorithm` | `counts points via the Frobenius action on l-torsion for small primes l; naive cost O~(log**8 q), SEA (Elkies and Atkin primes) about O~(log**4 q) with fast arithmetic; used to generate random curves of prime order` |
| 227 | `e3827579` | `Rule` | `Supersingular Curves` | `p \| t (for p > 3: t = 0), #E = p+1; for p = 2 mod 3, y**2 = x**3 + b is supersingular; for p = 3 mod 4, y**2 = x**3 + a*x is supersingular (machine-checked #E = p+1 for y**2=x**3+1 at p = 5, 11, 17, 23, 29, 41)` |
| 228 | `d287fc14` | `Rule` | `Anomalous Curves` | `#E(F_p) = p gives a polynomial-time discrete log (Smart-Araki-Satoh-Semaev); exclude when generating curves` |
| 229 | `9db75572` | `Rule` | `MOV Attack Condition` | `embedding degree k = ord_r(q) smallest with r \| q**k - 1; the Menezes-Okamoto-Vanstone and Frey-Ruck reductions map ECDLP to DLP in F_(q**k), harmless for k > 20 or so` |
| 230 | `7d9c3c8d` | `Rule` | `Curve Orders for Small p` | `machine-generated tables of #E(F_p) for four fixed curves are in the numerical tables part` |
| 231 | `f3206d35` | `Rule` | `Montgomery Curve` | `B*y**2 = x**3 + A*x**2 + x, A != +-2, B != 0; x-only ladder step costs 5M + 4S + 1 multiplication by (A+2)/4; birationally equivalent to twisted Edwards` |
| 232 | `b86bcab2` | `Rule` | `Twisted Edwards Curve` | `a*x**2 + y**2 = 1 + d*x**2*y**2, a != d, both nonzero; addition law is complete (no exceptional points) when a is a square and d is a non-square, about 9M per addition` |
| 233 | `bfe95a89` | `Rule` | `Edwards Equivalence` | `Montgomery (A,B) <-> twisted Edwards a = (A+2)/B, d = (A-2)/B; birational map u = (1+y)/(1-y), v = u/x` |
| 234 | `43d6b53e` | `Rule` | `Curve25519` | `Montgomery y**2 = x**3 + 486662*x**2 + x over p = 2**255 - 19, base point u = 9, order 8*l with l = 2**252 + 27742317777372353535851937790883648493 (prime, machine-checked), cofactor 8; (A-2)/4 = 121665; twist cofactor 4` |
| 235 | `089dd8d6` | `Rule` | `Ed25519` | `twisted Edwards -x**2 + y**2 = 1 + d*x**2*y**2 with d = -121665/121666 over the same field, cofactor 8, subgroup order l, birationally equivalent to Curve25519; signatures EdDSA with SHA-512` |
| 236 | `775e820c` | `Rule` | `Curve448 and Ed448` | `p = 2**448 - 2**224 - 1 (Goldilocks prime, machine-checked), Curve448 Montgomery A = 156326, cofactor 4, subgroup order l = 2**446 - 13818066809895115352007386748515426880336692474882178609894547503885 (prime, checked); Ed448 untwisted Edwards d = -39081` |
| 237 | `454b89a0` | `Rule` | `secp256k1: y**2 = x**3 + 7 over p = 2**256 - 2**32 - 977 (a = 0), cofactor 1, order n = FFFFFFFF FFFFFFFF FFFFFFFF FFFFFFFE BAAEDCE6 AF48A03B BFD25E8C D0364141 (prime, checked); has j = 0 with GLV endomorphism (x,y)` | `(beta*x, y), lambda eigenvalue speedup about 1.3` |
| 238 | `545d67bd` | `Rule` | `NIST P-256` | `y**2 = x**3 - 3*x + b over p = 2**256 - 2**224 + 2**192 + 2**96 - 1, cofactor 1, order n = FFFFFFFF 00000000 FFFFFFFF FFFFFFFF BCE6FAAD A7179E84 F3B9CAC2 FC632551 (prime, checked); also secp256r1/prime256v1` |
| 239 | `93086c0d` | `Rule` | `NIST P-384 and P-521` | `P-384 p = 2**384 - 2**128 - 2**96 + 2**32 - 1, P-521 p = 2**521 - 1 (Mersenne prime M521), both y**2 = x**3 - 3*x + b, cofactor 1, a = -3 for fast Jacobian doubling (both p checked prime)` |
| 240 | `68a4f4b9` | `Rule` | `Brainpool Curves` | `RFC 5639 brainpoolP160r1 ... P512r1 (and twisted t1): verifiably pseudo-random a, b from SHA-1 with seeds from digits of pi, prime order, cofactor 1, a != -3, p = 3 mod 4` |
| 241 | `db16311e` | `Rule` | `Koblitz and Binary Curves` | `NIST K-163/233/283/409/571 (y**2 + x*y = x**3 + a*x**2 + 1, a in {0,1}) with Frobenius tau-NAF speedup; cofactor 2 for K-163 and 4 for the others; random binary curves B-163 ... B-571` |
| 242 | `c74115c9` | `Rule` | `Cofactor Handling` | `clearing cofactor by multiplying scalars by h (clamping in X25519 sets the three low bits to zero and bit 254 to one); small-subgroup and invalid-curve checks required for Weierstrass ECDH` |
| 243 | `5402fdcc` | `Rule` | `Isogeny Graph Facts` | `ordinary isogeny class of a curve has endomorphism ring order in an imaginary quadratic field; supersingular isogeny graphs over F_(p**2) are Ramanujan graphs with about p/12 vertices (CSIDH uses supersingular over F_p; SIDH/SIKE broken classically by Castryck-Decru 2022)` |
| 244 | `fc77645d` | `Rule` | `Pairing Definition: bilinear nondegenerate e: G1 x G2` | `GT (order r), e(aP,bQ) = e(P,Q)**(a*b); Weil and Tate pairings via Miller's algorithm in O(log r) steps; GT in F_(q**k)` |
| 245 | `e4616440` | `Rule` | `Pairing-Friendly Curve BN` | `Barreto-Naehrig curves y**2 = x**3 + b with p(x) = 36*x**4+36*x**3+24*x**2+6*x+1, r(x) = 36*x**4+36*x**3+18*x**2+6*x+1, t = 6*x**2+1, embedding degree 12; BN254 uses x = 4965661367192848881 (p and r prime, k = 12, machine-checked)` |
| 246 | `7126dbd8` | `Rule` | `Pairing-Friendly Curve BLS12` | `p = (x-1)**2*(x**4-x**2+1)/3 + x, r = x**4 - x**2 + 1, t = x + 1, embedding degree 12; BLS12-381 uses x = -0xd201000000010000 (p 381 bits, r 255 bits, prime, k = 12, machine-checked); two-power adicity 32 of r allows NTT` |
| 247 | `59732959` | `Rule` | `Pairing Security After exTNFS` | `after Kim-Barbulescu BN254 provides roughly 100-bit security and BLS12-381 about 120-bit security (estimates vary with cost model)` |
| 248 | `b7c0696b` | `Rule` | `Hash to Curve` | `RFC 9380 maps field elements to curve points (Elligator 2, Simplified SWU, Shallue-van de Woestijne) with expand_message_xmd/xof; constant time and indifferentiable from a random oracle` |
| 249 | `cbd01430` | `Rule` | `Elligator` | `injective map from about half of field elements to curve points of Montgomery/Edwards curves making points look uniform; Elligator Squared works for any curve` |
| 250 | `d2afbafc` | `Rule` | `Point Representation` | `affine, projective, Jacobian (X/Z**2, Y/Z**3), Chudnovsky, extended twisted Edwards (X,Y,Z,T) with T = XY/Z; compressed form stores x and one parity bit` |
| 251 | `7c735193` | `Rule` | `Scalar Multiplication Costs` | `double-and-add average 1.5*log2(k) group operations; w-NAF window w average log2(k)/(w+1) additions; Montgomery ladder 1 double + 1 add per bit (constant time); fixed-base comb with tables; multi-scalar Straus/Pippenger O(n*log k/log n)` |
| 252 | `11a1a34d` | `Rule` | `Weil Restriction and GHS` | `curves over extension fields F_(2**n) with composite n have weak ECDLP via GHS descent; pick prime degree extension` |


#### P04.C03 Lattice, Code and Isogeny Problems (parameters at standard level)  (leaves 253..272, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 253 | `8f181583` | `Rule` | `Shortest Vector Problem` | `SVP_gamma: find nonzero lattice vector of length <= gamma*lambda_1; NP-hard (randomised reductions) for gamma = O(1) (Ajtai, Micciancio); GapSVP in NP intersect coNP for gamma = sqrt(n)` |
| 254 | `1ece12ee` | `Rule` | `Short Integer Solution` | `SIS_(n,m,q,beta): find nonzero z in Z**m with A*z = 0 mod q and \|\|z\|\| <= beta; a solution exists when m > n*log2(q) and beta >= sqrt(m)*q**(n/m) (pigeonhole); worst-case to average-case reduction from SIVP (Ajtai)` |
| 255 | `42e11d98` | `Rule` | `Learning With Errors` | `LWE_(n,q,chi): distinguish (A, A*s + e mod q) from uniform, s uniform in Z_q**n, error e from discrete Gaussian of width alpha*q; Regev reduction from GapSVP/SIVP with gamma = O~(n/alpha); search and decision equivalent for poly q` |
| 256 | `57464c38` | `Rule` | `Ring and Module LWE` | `replace Z_q by R_q = Z_q[x]/(x**n + 1) (n a power of two, cyclotomic Phi_(2n)); Module-LWE with rank k interpolates, key and ciphertext size shrink by a factor n over plain LWE; hardness via ideal/module lattices` |
| 257 | `fdac43b2` | `Rule` | `NTT Friendly Moduli` | `q = 1 mod 2*n for negacyclic NTT of length n; ML-KEM q = 3329 (3328 = 2**8*13, so only a 256th root of unity, incomplete NTT), ML-DSA q = 8380417 = 2**23 - 2**13 + 1, Falcon q = 12289 = 3*2**12 + 1, Dilithium (machine-checked primality and divisibility)` |
| 258 | `fee51818` | `Rule` | `ML-KEM (FIPS 203)` | `module-LWE KEM, n = 256, q = 3329, k = 2, 3, 4 for ML-KEM-512, 768, 1024; eta1 = 3, 2, 2; eta2 = 2; (du,dv) = (10,4), (10,4), (11,5); pk 800, 1184, 1568 bytes; ciphertext 768, 1088, 1568 bytes; shared secret 32 bytes (sizes machine-checked from 384*k+32 and 32*(du*k+dv))` |
| 259 | `94ee915e` | `Rule` | `ML-DSA (FIPS 204)` | `module-LWE and SIS signature (Fiat-Shamir with aborts), n = 256, q = 8380417, d = 13, (k,l) = (4,4), (6,5), (8,7) for ML-DSA-44, 65, 87; pk = 32 + 320*k bytes: 1312, 1952, 2592; signatures 2420, 3309, 4627 bytes` |
| 260 | `e7d9f0d1` | `Rule` | `SLH-DSA (FIPS 205)` | `stateless hash-based signatures (SPHINCS+): hypertree of d layers of XMSS-style trees each of height h/d with WOTS+ and FORS; parameter sets 128s/f, 192s/f, 256s/f with SHA2 or SHAKE; 128s signature 7856 bytes, 128f 17088 bytes` |
| 261 | `9808e8f8` | `Rule` | `Falcon (FN-DSA)` | `NTRU lattice signature, GPV framework with fast Fourier sampling, n = 512 or 1024, q = 12289; signature about 666 and 1280 bytes, floating-point Gaussian sampler a known implementation hazard` |
| 262 | `27fcb758` | `Rule` | `NTRU Lattice` | `ring Z[x]/(x**n - 1) or cyclotomic; f, g small ternary polynomials, h = g/f mod q; private key is a short basis vector of the 2n-dim NTRU lattice; overstretched when q is much larger than n**2.5` |
| 263 | `a9233f9d` | `Rule` | `Learning With Rounding and Binary LWE: LWR replaces Gaussian noise by deterministic rounding Z_q` | `Z_p; used in Saber; binary-secret LWE reduces dimension by log factors` |
| 264 | `22a4f69a` | `Rule` | `Code-Based Problems` | `Syndrome Decoding SD_(n,k,w): given H and s, find e with weight w and H*e = s; NP-complete (Berlekamp-McEliece-van Tilborg 1978); average-case hardness assumed for random linear codes in the relevant weight regime` |
| 265 | `975afbd6` | `Rule` | `McEliece Cryptosystem` | `public generator matrix G' = S*G*P of a binary Goppa code Gamma(L,g) with scrambler S and permutation P, ciphertext c = m*G' + e with wt(e) = t; Niederreiter dual uses parity check H' and syndrome; Classic McEliece parameters (m,n,t) = (12,3488,64), (13,6688,128), (13,8192,128), (13,6960,119), (13,4608,96)` |
| 266 | `68097193` | `Rule` | `Rank Metric Codes` | `Gabidulin codes [n,k,n-k+1] in rank metric analogue of RS; used in rank-syndrome-decoding (LRPC, ROLLO) systems; Gabidulin q-analogue of Singleton bound d_R <= n-k+1` |
| 267 | `cfa9b845` | `Rule` | `Quasi-Cyclic Moderate Density Codes` | `BIKE and HQC replace Goppa by QC-MDPC and concatenated RS-RM/duplicated RM with quasi-cyclic structure, giving smaller keys at the cost of a decryption failure rate` |
| 268 | `0816475c` | `Rule` | `Information Set Decoding Cost Model` | `Prange's algorithm cost about 1/P(random information set error-free) = C(n,w)/C(n-k,w) times Gaussian elimination; Stern/Dumer/MMT/BJMM reduce exponent by time-memory tradeoffs; used only for parameter selection` |
| 269 | `835e4e54` | `Rule` | `Isogeny Problems: given supersingular E and E', find an isogeny phi: E` | `E' of smooth degree; endomorphism ring problem equivalent to isogeny finding (Kohel-Lauter-Petit-Tignol); SQIsign signs via quaternion ideals, CSIDH uses class group action of an imaginary quadratic order` |
| 270 | `1982e8ec` | `Rule` | `Multivariate Systems` | `MQ problem: solve m quadratic equations in n variables over F_q, NP-complete; Rainbow and UOV signatures; Beullens broke Rainbow level I in 2022 (laptop in a weekend); UOV remains a NIST on-ramp candidate` |
| 271 | `e0def506` | `Rule` | `Hash-Based One-Time Signatures` | `Lamport (2*256 secret values, sign by revealing 256), Winternitz WOTS+ with parameter w (chain length w-1), tradeoff signature size vs hash calls; Merkle tree gives many-time XMSS and LMS (stateful, SP 800-208)` |
| 272 | `0e042d32` | `Rule` | `NIST PQC Standards Timeline` | `FIPS 203, 204, 205 published August 2024 (ML-KEM, ML-DSA, SLH-DSA); Falcon (FN-DSA) in draft standardisation; HQC selected March 2025 as a second KEM` |


#### P04.C04 Hash Functions, Ciphers and Information-Theoretic Security  (leaves 273..303, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 273 | `65c6e70c` | `Rule` | `Hash Function Properties` | `preimage resistance (2**n), second-preimage (2**n), collision resistance (2**(n/2) birthday) for an n-bit ideal hash` |
| 274 | `f1d8d5fc` | `Rule` | `Birthday Bound` | `first collision after about sqrt(pi*N/2) = 1.2533*sqrt(N) samples on average; 50 percent probability at sqrt(2*ln 2*N) = 1.1774*sqrt(N); P(collision) ~ 1 - exp(-k*(k-1)/(2*N))` |
| 275 | `594231af` | `Rule` | `Merkle-Damgard Construction` | `compression function f(h, m_i) iterated with length padding (MD strengthening); collision-resistant f gives collision-resistant H; length extension weakness H(m\|\|pad\|\|m') computable from H(m)` |
| 276 | `ba548726` | `Rule` | `SHA-2 Parameters` | `SHA-256: 512-bit blocks, 64 rounds, 256-bit state, 32-bit words; SHA-512: 1024-bit blocks, 80 rounds, 64-bit words; SHA-384, SHA-512/256 truncated variants resist length extension` |
| 277 | `5f5e0df6` | `Rule` | `Sponge Construction` | `state b = r + c bits, absorb r bits per permutation call, squeeze r bits; generic security min(2**(c/2), 2**(n/2)) for collisions, 2**(c/2) for others (indifferentiability bound)` |
| 278 | `e857808e` | `Rule` | `Keccak and SHA-3` | `Keccak-f[1600] 24 rounds of theta, rho, pi, chi, iota on a 5 x 5 x 64 state; SHA3-256 r = 1088, c = 512; SHA3-512 r = 576, c = 1024; SHAKE128 r = 1344, c = 256; SHAKE256 r = 1088, c = 512 (machine-checked 1600 - 2*n)` |
| 279 | `ab53b6fa` | `Rule` | `HMAC` | `HMAC(K,m) = H((K' xor opad) \|\| H((K' xor ipad) \|\| m)), ipad = 0x36 repeated, opad = 0x5C repeated, block size B; a PRF if f is a PRF` |
| 280 | `3640978f` | `Rule` | `Universal Hashing and MACs` | `Carter-Wegman: h_k from an epsilon-almost universal family, MAC tag = h_k(m) xor F_s(nonce); forgery probability <= epsilon; Poly1305 uses evaluation of a polynomial mod 2**130 - 5; GHASH evaluates a polynomial over GF(2**128) with x**128 + x**7 + x**2 + x + 1` |
| 281 | `60e63526` | `Rule` | `Leftover Hash Lemma` | `extracting m bits with a 2-universal hash from a source of min-entropy k gives statistical distance from uniform (jointly with the seed) at most (1/2)*sqrt(2**(m-k))` |
| 282 | `e9d8f5b7` | `Rule` | `Shannon Perfect Secrecy` | `ciphertext independent of plaintext iff P(C=c\|M=m) = P(C=c); requires \|K\| >= \|M\| and uniform key, achieved by the one-time pad c = m xor k` |
| 283 | `4f8fe4a7` | `Rule` | `One-Time Pad Facts` | `key length equals message length, key used once; two-time use leaks m1 xor m2; Shannon proved optimality` |
| 284 | `12922c65` | `Rule` | `Unicity Distance` | `n_0 = H(K)/D where D is language redundancy per symbol (English about 3.2 bits of 4.7 per letter): ciphertext length after which only one meaningful decryption remains, about 28 letters for simple substitution` |
| 285 | `47570fb5` | `Rule` | `Shamir Secret Sharing` | `secret s = f(0) of a random polynomial of degree t-1 over F_p, p > n prime, shares (i, f(i)); any t shares reconstruct by Lagrange interpolation, t-1 shares reveal nothing (perfect); share size equals secret size (machine-checked 2-of-3 over GF(257))` |
| 286 | `2cc96b34` | `Rule` | `Blakley and Ramp Schemes` | `Blakley uses hyperplanes intersecting in a point; ramp schemes trade privacy threshold for shorter shares (share size = secret/(t-r)); verifiable secret sharing (Feldman, Pedersen) adds commitments` |
| 287 | `7a6b9534` | `Rule` | `Secret Sharing Share Size Lower Bound` | `in any perfect scheme each share has at least as many bits as the secret (Karnin-Greene-Hellman); matched by threshold schemes over a field` |
| 288 | `ab5841b1` | `Rule` | `Wiretap and Secret Key Capacity` | `secrecy capacity C_s = max (I(X;Y) - I(X;Z)); wiretap coding by nested/coset codes (Wyner); BSC main channel p_1, eavesdropper p_2 > p_1: C_s = H(p_2) - H(p_1)` |
| 289 | `d18142a5` | `Rule` | `Quantum Key Distribution Statements` | `BB84 error threshold 11 percent for secure key with one-way post-processing, secret key rate 1 - 2*H_2(Q) in the asymptotic limit` |
| 290 | `154c27f2` | `Rule` | `Block Cipher Structure` | `Feistel network L_(i+1) = R_i, R_(i+1) = L_i xor F(R_i, k_i) invertible for any F; Luby-Rackoff: 3 rounds give PRP, 4 rounds strong PRP; substitution-permutation networks need S-box nonlinearity and diffusion` |
| 291 | `4e0da168` | `Rule` | `DES Parameters: 64-bit block, 56-bit key, 16 Feistel rounds, eight 6-to-4 bit S-boxes, expansion 32` | `48 bits; 2-key and 3-key triple DES effective security 80 and 112 bits` |
| 292 | `a5f37b10` | `Rule` | `AES Mathematical Definition: state 4 x 4 bytes over GF(2**8) = F_2[x]/(x**8+x**4+x**3+x+1); S-box = affine map applied to the multiplicative inverse (0` | `0); MixColumns multiplication by circulant (2,3,1,1) over GF(2**8) (an MDS matrix, branch number 5); rounds 10, 12, 14 for 128, 192, 256-bit keys` |
| 293 | `cd169d84` | `Rule` | `AES S-box Properties` | `differential uniformity 4, nonlinearity 112, algebraic degree 7, no fixed points or opposite fixed points; inversion on GF(2**8) is not APN because n = 8 is even` |
| 294 | `e828e659` | `Rule` | `Linear and Differential Cryptanalysis Statistics` | `linear probability bias eps per round combined by piling-up lemma eps_total = 2**(n-1)*prod eps_i, needing about eps**(-2) known plaintexts; differential characteristic probability prod p_i needing about 1/p chosen pairs` |
| 295 | `1cf20c77` | `Rule` | `Wide Trail Strategy` | `bound on active S-boxes: for SPN with MDS diffusion branch number B, any 4 rounds contain at least B**2 active S-boxes (AES: 25)` |
| 296 | `d71ae00f` | `Rule` | `Stream Cipher Linear Complexity` | `an LFSR sequence of linear complexity L is determined by 2*L consecutive bits via Berlekamp-Massey in O(L**2) time, so keystream generators need linear complexity of order half the period` |
| 297 | `896d2283` | `Rule` | `Siegenthaler Combiner Bound` | `m-th order correlation immune combining function of n inputs has algebraic degree d <= n - m; balanced: d <= n - m - 1 (for m >= 1)` |
| 298 | `515c4179` | `Rule` | `Algebraic Immunity` | `AI(f) = minimum degree of a nonzero g with f*g = 0 or (f+1)*g = 0; AI <= ceil(n/2); Courtois-Meier algebraic attack needs about C(n,AI)**3 operations` |
| 299 | `de3b35ec` | `Rule` | `LFSR m-Sequence Properties` | `maximal period 2**m - 1 with a primitive connection polynomial; balance (2**(m-1) ones), two-level autocorrelation -1 off peak (machine-checked for m = 4), run-length distribution 2**(-i) of runs of length i; primitive polynomial tables are in M06/M10` |
| 300 | `1bb99123` | `Rule` | `Gold Sequences` | `preferred pair of m-sequences with cross-correlation in {-1, -t(m), t(m)-2}, t(m) = 1 + 2**floor((m+2)/2), family size 2**m + 1; used in GPS C/A (m = 10, length 1023)` |
| 301 | `b7d6d293` | `Rule` | `Kasami Sequences` | `small set of 2**(m/2) sequences (even m) with correlation values {-1, -(2**(m/2)+1), 2**(m/2)-1} meeting the Welch bound` |
| 302 | `377fcf14` | `Rule` | `Welch Bound` | `for M binary sequences of length N the maximum cross-correlation magnitude satisfies theta_max >= N*sqrt((M-1)/(N*M-1))` |
| 303 | `390446d8` | `Rule` | `Nonlinear Feedback Shift Registers` | `de Bruijn sequences of order n have period 2**n, number of binary de Bruijn sequences 2**(2**(n-1)-n); Grain, Trivium combine NFSRs with Boolean output functions` |


#### P04.C05 Boolean Function Criteria  (leaves 304..313, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 304 | `4909ee9c` | `Rule` | `Walsh Transform` | `W_f(a) = sum_(x in F_2**n) (-1)**(f(x) + a.x); Parseval: sum_a W_f(a)**2 = 2**(2*n); nonlinearity nl(f) = 2**(n-1) - (1/2)*max_a \|W_f(a)\|` |
| 305 | `2b9a3fe7` | `Rule` | `Bent Functions` | `nl = 2**(n-1) - 2**(n/2-1) for even n, all \|W_f(a)\| = 2**(n/2), never balanced; n = 4 has 896 bent functions (machine-checked), n = 2: 8, n = 6: 5425430528` |
| 306 | `0ce00ce5` | `Rule` | `Maiorana-McFarland and Dillon` | `f(x,y) = x.pi(y) + g(y) with pi a permutation of F_2**(n/2) is bent; Dillon partial-spread functions; algebraic degree of bent functions <= n/2` |
| 307 | `c1abf1f3` | `Rule` | `Walsh Spectrum and Balancedness` | `f balanced iff W_f(0) = 0; correlation immune of order m iff W_f(a) = 0 for 1 <= wt(a) <= m; resilient = balanced and CI` |
| 308 | `894a8c5e` | `Rule` | `APN and AB Functions: F: F_2**n` | `F_2**n is APN if differential uniformity is 2; AB (almost bent, n odd) functions achieve maximum nonlinearity 2**(n-1) - 2**((n-1)/2) and are APN; known power families: Gold x**(2**i+1), Kasami x**(2**(2i)-2**i+1), inverse x**(2**n-2) (n odd), Welch, Niho` |
| 309 | `c90c6a1f` | `Rule` | `Differential Uniformity Of Inverse Function` | `delta = 2 for odd n and 4 for even n (machine-checked n = 3, 4, 5)` |
| 310 | `ac822e72` | `Rule` | `Algebraic Normal Form` | `unique f(x) = sum over u of a_u*x**u, Moebius transform in n*2**(n-1) XORs; algebraic degree = max wt(u) with a_u = 1; balanced implies degree <= n-1` |
| 311 | `fd96d458` | `Rule` | `Strict Avalanche Criterion` | `f(x) xor f(x xor e_i) balanced for each i; satisfied by bent functions; propagation criterion PC(l)` |
| 312 | `6f917106` | `Rule` | `Boolean Function Count` | `2**(2**n) functions of n variables; balanced ones C(2**n, 2**(n-1)); affine functions 2**(n+1); degree <= r functions 2**(sum_(i<=r) C(n,i)) (Reed-Muller code size)` |
| 313 | `09118e7d` | `Rule` | `Covering Radius of RM(1,m)` | `rho = 2**(m-1) - 2**(m/2-1) for even m (bent functions), the max nonlinearity; for odd m known only bounds, m = 5: 12, m = 7: 56` |


### Part P05 — PART V: DECODING COMPLEXITY, STANDARDS AND REFERENCE FACTS  (leaves 314..341)


#### P05.C01 Decoding Problem Complexity  (leaves 314..324, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 314 | `914b9814` | `Rule` | `Maximum Likelihood Decoding Hardness` | `ML decoding of general linear codes is NP-hard (Berlekamp-McEliece-van Tilborg), also hard to approximate within any constant and hard for fixed-rate codes with preprocessing (Bruck-Naor)` |
| 315 | `1a204d79` | `Rule` | `Minimum Distance Computation Hardness` | `deciding d(C) <= w is NP-complete (Vardy 1997), and hard to approximate within any constant factor under randomised reductions (Dumer-Micciancio-Sudan)` |
| 316 | `f77fa144` | `Rule` | `Syndrome Decoding Exponent` | `generic decoding of random binary [n,k] codes with weight-w errors costs 2**(c*n) with c depending on rate and relative weight; Prange (information-set) is the baseline and Stern, Dumer, MMT and BJMM lower the exponent with time-memory tradeoffs (used for parameter selection only)` |
| 317 | `8173fd7f` | `Rule` | `Brute Force Syndrome Table` | `standard array decoding stores 2**(n-k) coset leaders; feasible only when n-k <= about 32` |
| 318 | `40d9e4d9` | `Rule` | `Bounded Distance Decoding Cost` | `algebraic BDD for BCH/RS costs O(n*t) to O(n*log**2 n) (fast Euclid, FFT-based syndrome/Chien); decoding radius t = floor((d-1)/2)` |
| 319 | `7754abcd` | `Rule` | `Trellis Complexity (Wolf Bound)` | `linear block code [n,k] has a trellis with at most q**min(k,n-k) states; Viterbi decoding of block codes costs O(n*q**min(k,n-k))` |
| 320 | `9e4b4eb4` | `Rule` | `Golay Trellis` | `extended Golay [24,12,8] minimal trellis has 256 states at peak, enabling soft ML decoding in about 1000 operations per word` |
| 321 | `4fd669cd` | `Rule` | `Decoding Error Probability Hard-Decision` | `for t-error-correcting binary [n,k] code over BSC(p): P_word <= sum_(i=t+1..n) C(n,i)*p**i*(1-p)**(n-i), dominated by the i = t+1 term for small p` |
| 322 | `a1f1dc95` | `Rule` | `Undetected Error Probability` | `for BSC P_ue(p) = sum_(i=d..n) A_i*p**i*(1-p)**(n-i) = 2**(-(n-k))*W_(C_perp)(1,1-2p) - (1-p)**n by MacWilliams` |
| 323 | `acd2530c` | `Rule` | `Soft Decision Gain` | `soft-decision ML decoding beats hard decision by about 2 dB asymptotically at high SNR for BPSK on AWGN and up to 3 dB at low rate` |
| 324 | `8f1b561b` | `Rule` | `Normalised Cost Model` | `operation counts are per codeword in field operations; BP costs I*E message updates, SC polar costs N*log2 N/2 per frame, Viterbi 2**K per input bit, RS BM O(t**2) plus Chien O(n*t)` |


#### P05.C02 Standards Parameter Reference  (leaves 325..341, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 325 | `4d2806f3` | `Rule` | `Error-Correcting Code Standards` | `Wi-Fi 802.11n/ac/ax LDPC (648, 1296, 1944; ax up to 1944 with rates 1/2, 2/3, 3/4, 5/6), LTE data turbo (rate 1/3, K 40 to 6144), LTE control tail-biting convolutional and Reed-Muller (32,O), 5G NR data LDPC and control polar, DVB-S2/S2X LDPC with BCH outer, DVB-T2 LDPC 16200/64800 with BCH, ATSC 3.0 LDPC, CCSDS 131.0 turbo (rates 1/2,1/3,1/4,1/6) and LDPC, QR Code RS over GF(256) with versions 1-40, DVD/CD RS product codes, flash/SSD BCH and LDPC` |
| 326 | `c317099c` | `Rule` | `QR Code Error Correction Levels` | `L, M, Q, H recover about 7, 15, 25, 30 percent of codewords; RS over GF(256) with primitive polynomial x**8+x**4+x**3+x**2+1 (0x11D)` |
| 327 | `c4ca302b` | `Rule` | `CD Audio CIRC` | `cross-interleaved RS: C2 = RS(28,24), C1 = RS(32,28) over GF(256), d = 5 each, corrects burst of about 4000 bits (2.5 mm)` |
| 328 | `f25314e7` | `Rule` | `Hamming and SECDED in Memory` | `ECC DRAM uses extended Hamming (72,64) with d = 4 (single-error-correct double-error-detect); (39,32) for 32-bit words; chipkill uses RS over symbol groups` |
| 329 | `84da68c5` | `Rule` | `Reed-Muller RM(1,5) Mariner` | `Mariner 9 used the first-order Reed-Muller [32,6,16] code with 7 error correction by soft Hadamard transform decoding, coding gain about 2.2 dB` |
| 330 | `68b26d5c` | `Rule` | `Voyager Coding` | `Voyager 1 and 2 imaging data used the extended Golay [24,12,8] code; later missions used rate 1/2 K = 7 convolutional (171,133) concatenated with RS(255,223), the CCSDS standard` |
| 331 | `903cfeb2` | `Rule` | `DNA and Storage Codes` | `constrained codes, GC-content and homopolymer constraints plus RS outer codes; capacity of constrained systems by the Perron eigenvalue of the adjacency matrix log2(lambda_max)` |
| 332 | `f46412d5` | `Rule` | `Run-Length Limited Codes` | `(d,k)-RLL capacity C(d,k) = log2(lambda), lambda largest root of x**(k+2) - x**(k+1) - x**(k-d+1) + 1 = 0 for k finite; (2,7) rate 1/2 and (1,7) rate 2/3 used in disk drives, EFM (2,10) in CD` |
| 333 | `0e174d2b` | `Rule` | `Rank-Metric and Network Codes` | `random linear network coding achieves multicast capacity with field size q > number of receivers (Li-Yeung-Cai, Ho et al.)` |
| 334 | `82da9f75` | `Rule` | `Locally Recoverable Codes` | `LRC with locality r satisfies d <= n - k - ceil(k/r) + 2 (Gopalan-Huang-Simitci-Yekhanin), achieved by Tamo-Barg codes; Pyramid and Azure LRC used in cloud storage` |
| 335 | `7429b5b5` | `Rule` | `Fountain and Erasure Codes` | `LT codes (robust soliton distribution) decode with overhead 1+eps in O(n*log(n)) average, Raptor codes (precode + LT) give O(1) per symbol (RFC 6330 RaptorQ over GF(256)); MDS Cauchy and Vandermonde RS erasure matrices for storage` |
| 336 | `dbf927db` | `Rule` | `Locally Decodable Codes Facts` | `q-query LDC length for q = 2: exp(Omega(k)) (Kerenidis-de Wolf), q = 3: sub-exponential (Efremenko, Yekhanin); Hadamard code is the 2-query LDC of length 2**k` |
| 337 | `d7774a52` | `Rule` | `Group Testing Codes` | `a matrix whose columns form a d-disjunct family detects up to d defectives; Kautz-Singleton construction from RS codes gives d-disjunct matrices with O(d**2*log n) tests` |
| 338 | `3d806290` | `Rule` | `Compressed Sensing and Codes` | `sparse recovery over R and syndrome decoding over F_q are analogous problems; deterministic RIP-type measurement matrices derive from BCH and Reed-Muller codes (Calderbank-Howard-Jafarpour)` |
| 339 | `3cc5cebe` | `Rule` | `Entropy and Source Coding Bridges` | `Huffman codes average length within 1 bit of entropy; Kraft inequality sum 2**(-l_i) <= 1; arithmetic coding within 2 bits; Lempel-Ziv universal; these belong to information theory, listed only for the code-length facts` |
| 340 | `50b73bbb` | `Rule` | `Kraft McMillan Inequality` | `uniquely decodable code with lengths l_i over alphabet q requires sum_i q**(-l_i) <= 1 and conversely a prefix code exists` |
| 341 | `94c14810` | `Rule` | `Entropy Definitions` | `H(X) = -sum p*log2(p), I(X;Y) = H(X) - H(X\|Y), D(p\|\|q) = sum p*log2(p/q), min-entropy H_inf = -log2(max p), collision (Renyi-2) entropy H_2 = -log2(sum p**2); H_inf <= H_2 <= H` |


### Part P06 — PART VI: MACHINE-GENERATED PARAMETER TABLES  (leaves 342..767)


#### P06.C01 Hamming Code Parameters Table  (leaves 342..361, 20 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Binary Hamming codes by redundancy r (n = 2**r - 1, k = n - r, d = 3, perfect)** | |
| 342 | `30c96211` | `Row` | `Hamming r=2` | `[3,1,3] binary, rate 0.3333, corrects 1 error, sphere-packing equality` |
| 343 | `2fc9607e` | `Row` | `Hamming r=3` | `[7,4,3] binary, rate 0.5714, corrects 1 error, sphere-packing equality` |
| 344 | `32c96537` | `Row` | `Hamming r=4` | `[15,11,3] binary, rate 0.7333, corrects 1 error, sphere-packing equality` |
| 345 | `31c963a4` | `Row` | `Hamming r=5` | `[31,26,3] binary, rate 0.8387, corrects 1 error, sphere-packing equality` |
| 346 | `34c9685d` | `Row` | `Hamming r=6` | `[63,57,3] binary, rate 0.9048, corrects 1 error, sphere-packing equality` |
| 347 | `33c966ca` | `Row` | `Hamming r=7` | `[127,120,3] binary, rate 0.9449, corrects 1 error, sphere-packing equality` |
| 348 | `26c95253` | `Row` | `Hamming r=8` | `[255,247,3] binary, rate 0.9686, corrects 1 error, sphere-packing equality` |
| 349 | `25c950c0` | `Row` | `Hamming r=9` | `[511,502,3] binary, rate 0.9824, corrects 1 error, sphere-packing equality` |
| 350 | `7bfe0ab8` | `Row` | `Hamming r=10` | `[1023,1013,3] binary, rate 0.9902, corrects 1 error, sphere-packing equality` |
| 351 | `7cfe0c4b` | `Row` | `Hamming r=11` | `[2047,2036,3] binary, rate 0.9946, corrects 1 error, sphere-packing equality` |
| 352 | `7dfe0dde` | `Row` | `Hamming r=12` | `[4095,4083,3] binary, rate 0.9971, corrects 1 error, sphere-packing equality` |
| | | | **Extended Hamming codes (n = 2**r, k = 2**r - r - 1, d = 4)** | |
| 353 | `12585a18` | `Row` | `Extended Hamming r=2` | `[4,1,4] binary, SECDED, self-dual only at r=3` |
| 354 | `13585bab` | `Row` | `Extended Hamming r=3` | `[8,4,4] binary, SECDED, self-dual only at r=3` |
| 355 | `1858638a` | `Row` | `Extended Hamming r=4` | `[16,11,4] binary, SECDED, self-dual only at r=3` |
| 356 | `1958651d` | `Row` | `Extended Hamming r=5` | `[32,26,4] binary, SECDED, self-dual only at r=3` |
| 357 | `16586064` | `Row` | `Extended Hamming r=6` | `[64,57,4] binary, SECDED, self-dual only at r=3` |
| 358 | `175861f7` | `Row` | `Extended Hamming r=7` | `[128,120,4] binary, SECDED, self-dual only at r=3` |
| 359 | `0c5850a6` | `Row` | `Extended Hamming r=8` | `[256,247,4] binary, SECDED, self-dual only at r=3` |
| 360 | `0d585239` | `Row` | `Extended Hamming r=9` | `[512,502,4] binary, SECDED, self-dual only at r=3` |
| 361 | `7b1d5c33` | `Row` | `Extended Hamming r=10` | `[1024,1013,4] binary, SECDED, self-dual only at r=3` |


#### P06.C02 Reed-Muller Parameter Table  (leaves 362..388, 27 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **RM(r,m) for m=1** | |
| 362 | `d3aec5c2` | `Row` | `RM(0,1)` | `[2,1,2] binary, dual RM(0,1)` |
| 363 | `b0c7f3d7` | `Row` | `RM(1,1)` | `[2,2,1] whole space` |
| | | | **RM(r,m) for m=2** | |
| 364 | `cbb0f7c1` | `Row` | `RM(0,2)` | `[4,1,4] binary, dual RM(1,2)` |
| 365 | `d0cee1fc` | `Row` | `RM(1,2)` | `[4,3,2] binary, dual RM(0,2)` |
| 366 | `236cd107` | `Row` | `RM(2,2)` | `[4,4,1] whole space` |
| | | | **RM(r,m) for m=3** | |
| 367 | `2fb3d3c4` | `Row` | `RM(0,3)` | `[8,1,8] binary, dual RM(2,3)` |
| 368 | `accc6ab9` | `Row` | `RM(1,3)` | `[8,4,4] binary, dual RM(1,3)` |
| 369 | `076ee38a` | `Row` | `RM(2,3)` | `[8,7,2] binary, dual RM(0,3)` |
| 370 | `0fbe1c37` | `Row` | `RM(3,3)` | `[8,8,1] whole space` |
| | | | **RM(r,m) for m=4** | |
| 371 | `27a27e0b` | `Row` | `RM(0,4)` | `[16,1,16] binary, dual RM(3,4)` |
| 372 | `2cc06846` | `Row` | `RM(1,4)` | `[16,5,8] binary, dual RM(2,4)` |
| 373 | `87675e45` | `Row` | `RM(2,4)` | `[16,11,4] binary, dual RM(1,4)` |
| 374 | `27bc0368` | `Row` | `RM(3,4)` | `[16,15,2] binary, dual RM(0,4)` |
| 375 | `e3649adf` | `Row` | `RM(4,4)` | `[16,16,1] whole space` |
| | | | **RM(r,m) for m=5** | |
| 376 | `4ba4f54e` | `Row` | `RM(0,5)` | `[32,1,32] binary, dual RM(4,5)` |
| 377 | `c8bd8c43` | `Row` | `RM(1,5)` | `[32,6,16] binary, dual RM(3,5)` |
| 378 | `fb6a5378` | `Row` | `RM(2,5)` | `[32,16,8] binary, dual RM(2,5)` |
| 379 | `b3b90e35` | `Row` | `RM(3,5)` | `[32,26,4] binary, dual RM(1,5)` |
| 380 | `07671222` | `Row` | `RM(4,5)` | `[32,31,2] binary, dual RM(0,5)` |
| 381 | `e3430bb7` | `Row` | `RM(5,5)` | `[32,32,1] whole space` |
| | | | **RM(r,m) for m=6** | |
| 382 | `33a70e1d` | `Row` | `RM(0,6)` | `[64,1,64] binary, dual RM(5,6)` |
| 383 | `48c51188` | `Row` | `RM(1,6)` | `[64,7,32] binary, dual RM(4,6)` |
| 384 | `7b62ce33` | `Row` | `RM(2,6)` | `[64,22,16] binary, dual RM(3,6)` |
| 385 | `8bb690a6` | `Row` | `RM(3,6)` | `[64,42,8] binary, dual RM(2,6)` |
| 386 | `7f6a0da1` | `Row` | `RM(4,6)` | `[64,57,4] binary, dual RM(1,6)` |
| 387 | `834ac35c` | `Row` | `RM(5,6)` | `[64,63,2] binary, dual RM(0,6)` |
| 388 | `ad0a2407` | `Row` | `RM(6,6)` | `[64,64,1] whole space` |


#### P06.C03 Binary BCH Parameter Tables (narrow-sense, primitive length)  (leaves 389..462, 74 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Primitive binary BCH n=15 (designed distance, k, redundancy)** | |
| 389 | `1a48df15` | `Row` | `BCH n=15 delta=3` | `[15,11,>=3], redundancy 4` |
| 390 | `1448d5a3` | `Row` | `BCH n=15 delta=5` | `[15,7,>=5], redundancy 8` |
| 391 | `1648d8c9` | `Row` | `BCH n=15 delta=7` | `[15,5,>=7], redundancy 10` |
| 392 | `2048e887` | `Row` | `BCH n=15 delta=9` | `[15,1,>=9], redundancy 14` |
| | | | **Primitive binary BCH n=31 (designed distance, k, redundancy)** | |
| 393 | `264e230f` | `Row` | `BCH n=31 delta=3` | `[31,26,>=3], redundancy 5` |
| 394 | `244e1fe9` | `Row` | `BCH n=31 delta=5` | `[31,21,>=5], redundancy 10` |
| 395 | `224e1cc3` | `Row` | `BCH n=31 delta=7` | `[31,16,>=7], redundancy 15` |
| 396 | `304e32cd` | `Row` | `BCH n=31 delta=9` | `[31,11,>=9], redundancy 20` |
| 397 | `7905db72` | `Row` | `BCH n=31 delta=13` | `[31,6,>=13], redundancy 25` |
| 398 | `7505d526` | `Row` | `BCH n=31 delta=17` | `[31,1,>=17], redundancy 30` |
| | | | **Primitive binary BCH n=63 (designed distance, k, redundancy)** | |
| 399 | `e1510006` | `Row` | `BCH n=63 delta=3` | `[63,57,>=3], redundancy 6` |
| 400 | `e351032c` | `Row` | `BCH n=63 delta=5` | `[63,51,>=5], redundancy 12` |
| 401 | `e5510652` | `Row` | `BCH n=63 delta=7` | `[63,45,>=7], redundancy 18` |
| 402 | `e7510978` | `Row` | `BCH n=63 delta=9` | `[63,39,>=9], redundancy 24` |
| 403 | `5d7dfd03` | `Row` | `BCH n=63 delta=11` | `[63,36,>=11], redundancy 27` |
| 404 | `5f7e0029` | `Row` | `BCH n=63 delta=13` | `[63,30,>=13], redundancy 33` |
| 405 | `617e034f` | `Row` | `BCH n=63 delta=15` | `[63,24,>=15], redundancy 39` |
| 406 | `637e0675` | `Row` | `BCH n=63 delta=17` | `[63,18,>=17], redundancy 45` |
| 407 | `ef859e9e` | `Row` | `BCH n=63 delta=23` | `[63,16,>=23], redundancy 47` |
| 408 | `f185a1c4` | `Row` | `BCH n=63 delta=25` | `[63,10,>=25], redundancy 53` |
| 409 | `e5858ee0` | `Row` | `BCH n=63 delta=29` | `[63,7,>=29], redundancy 56` |
| 410 | `e783536f` | `Row` | `BCH n=63 delta=33` | `[63,1,>=33], redundancy 62` |
| | | | **Primitive binary BCH n=127 (designed distance, k, redundancy)** | |
| 411 | `8b277f25` | `Row` | `BCH n=127 delta=3` | `[127,120,>=3], redundancy 7` |
| 412 | `852775b3` | `Row` | `BCH n=127 delta=5` | `[127,113,>=5], redundancy 14` |
| 413 | `872778d9` | `Row` | `BCH n=127 delta=7` | `[127,106,>=7], redundancy 21` |
| 414 | `91278897` | `Row` | `BCH n=127 delta=9` | `[127,99,>=9], redundancy 28` |
| 415 | `b727e54a` | `Row` | `BCH n=127 delta=11` | `[127,92,>=11], redundancy 35` |
| 416 | `b527e224` | `Row` | `BCH n=127 delta=13` | `[127,85,>=13], redundancy 42` |
| 417 | `b327defe` | `Row` | `BCH n=127 delta=15` | `[127,78,>=15], redundancy 49` |
| 418 | `b127dbd8` | `Row` | `BCH n=127 delta=17` | `[127,71,>=17], redundancy 56` |
| 419 | `1f2ac799` | `Row` | `BCH n=127 delta=21` | `[127,64,>=21], redundancy 63` |
| 420 | `1d2ac473` | `Row` | `BCH n=127 delta=23` | `[127,57,>=23], redundancy 70` |
| 421 | `232acde5` | `Row` | `BCH n=127 delta=25` | `[127,50,>=25], redundancy 77` |
| 422 | `272ad431` | `Row` | `BCH n=127 delta=29` | `[127,43,>=29], redundancy 84` |
| 423 | `232d0c7c` | `Row` | `BCH n=127 delta=31` | `[127,36,>=31], redundancy 91` |
| 424 | `252d0fa2` | `Row` | `BCH n=127 delta=33` | `[127,29,>=33], redundancy 98` |
| 425 | `1f1bbd0f` | `Row` | `BCH n=127 delta=45` | `[127,22,>=45], redundancy 105` |
| 426 | `231bc35b` | `Row` | `BCH n=127 delta=49` | `[127,15,>=49], redundancy 112` |
| 427 | `211dfecc` | `Row` | `BCH n=127 delta=57` | `[127,8,>=57], redundancy 119` |
| 428 | `a3210a09` | `Row` | `BCH n=127 delta=65` | `[127,1,>=65], redundancy 126` |
| | | | **Primitive binary BCH n=255 (designed distance, k, redundancy)** | |
| 429 | `cf5ce071` | `Row` | `BCH n=255 delta=3` | `[255,247,>=3], redundancy 8` |
| 430 | `d15ce397` | `Row` | `BCH n=255 delta=5` | `[255,239,>=5], redundancy 16` |
| 431 | `d35ce6bd` | `Row` | `BCH n=255 delta=7` | `[255,231,>=7], redundancy 24` |
| 432 | `c55cd0b3` | `Row` | `BCH n=255 delta=9` | `[255,223,>=9], redundancy 32` |
| 433 | `c330a70e` | `Row` | `BCH n=255 delta=11` | `[255,215,>=11], redundancy 40` |
| 434 | `c130a3e8` | `Row` | `BCH n=255 delta=13` | `[255,207,>=13], redundancy 48` |
| 435 | `c730ad5a` | `Row` | `BCH n=255 delta=15` | `[255,199,>=15], redundancy 56` |
| 436 | `c530aa34` | `Row` | `BCH n=255 delta=17` | `[255,191,>=17], redundancy 64` |
| 437 | `bb309a76` | `Row` | `BCH n=255 delta=19` | `[255,187,>=19], redundancy 68` |
| 438 | `cb32f23d` | `Row` | `BCH n=255 delta=21` | `[255,179,>=21], redundancy 76` |
| 439 | `c932ef17` | `Row` | `BCH n=255 delta=23` | `[255,171,>=23], redundancy 84` |
| 440 | `c732ebf1` | `Row` | `BCH n=255 delta=25` | `[255,163,>=25], redundancy 92` |
| 441 | `c532e8cb` | `Row` | `BCH n=255 delta=27` | `[255,155,>=27], redundancy 100` |
| 442 | `c332e5a5` | `Row` | `BCH n=255 delta=29` | `[255,147,>=29], redundancy 108` |
| 443 | `af3504c0` | `Row` | `BCH n=255 delta=31` | `[255,139,>=31], redundancy 116` |
| 444 | `b13507e6` | `Row` | `BCH n=255 delta=33` | `[255,131,>=33], redundancy 124` |
| 445 | `b7351158` | `Row` | `BCH n=255 delta=39` | `[255,123,>=39], redundancy 132` |
| 446 | `3738196f` | `Row` | `BCH n=255 delta=41` | `[255,115,>=41], redundancy 140` |
| 447 | `33381323` | `Row` | `BCH n=255 delta=45` | `[255,107,>=45], redundancy 148` |
| 448 | `35381649` | `Row` | `BCH n=255 delta=47` | `[255,99,>=47], redundancy 156` |
| 449 | `3f382607` | `Row` | `BCH n=255 delta=49` | `[255,91,>=49], redundancy 164` |
| 450 | `393a5b2c` | `Row` | `BCH n=255 delta=53` | `[255,87,>=53], redundancy 168` |
| 451 | `373a5806` | `Row` | `BCH n=255 delta=55` | `[255,79,>=55], redundancy 176` |
| 452 | `353a54e0` | `Row` | `BCH n=255 delta=57` | `[255,71,>=57], redundancy 184` |
| 453 | `433ca981` | `Row` | `BCH n=255 delta=61` | `[255,63,>=61], redundancy 192` |
| 454 | `413ca65b` | `Row` | `BCH n=255 delta=63` | `[255,55,>=63], redundancy 200` |
| 455 | `473cafcd` | `Row` | `BCH n=255 delta=65` | `[255,47,>=65], redundancy 208` |
| 456 | `351a0135` | `Row` | `BCH n=255 delta=87` | `[255,45,>=87], redundancy 210` |
| 457 | `371a045b` | `Row` | `BCH n=255 delta=89` | `[255,37,>=89], redundancy 218` |
| 458 | `311c3980` | `Row` | `BCH n=255 delta=93` | `[255,29,>=93], redundancy 226` |
| 459 | `351c3fcc` | `Row` | `BCH n=255 delta=97` | `[255,21,>=97], redundancy 234` |
| 460 | `82974507` | `Row` | `BCH n=255 delta=113` | `[255,13,>=113], redundancy 242` |
| 461 | `fc94337e` | `Row` | `BCH n=255 delta=121` | `[255,9,>=121], redundancy 246` |
| 462 | `f49426e6` | `Row` | `BCH n=255 delta=129` | `[255,1,>=129], redundancy 254` |


#### P06.C04 Reed-Solomon Parameter Table  (leaves 463..469, 7 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **RS codes over GF(q), n = q - 1, MDS d = n - k + 1** | |
| 463 | `2d93db08` | `Row` | `RS q=4` | `n=3; t=1 -> [3,1,3]; t=2 -> [3,-1,5]; t=8 -> [3,-13,17] when n>=17; symbols of 2 bits` |
| 464 | `2993d4bc` | `Row` | `RS q=8` | `n=7; t=1 -> [7,5,3]; t=2 -> [7,3,5]; t=8 -> [7,-9,17] when n>=17; symbols of 3 bits` |
| 465 | `6fce0f03` | `Row` | `RS q=16` | `n=15; t=1 -> [15,13,3]; t=2 -> [15,11,5]; t=8 -> [15,-1,17] when n>=17; symbols of 4 bits` |
| 466 | `03d3752d` | `Row` | `RS q=32` | `n=31; t=1 -> [31,29,3]; t=2 -> [31,27,5]; t=8 -> [31,15,17] when n>=17; symbols of 5 bits` |
| 467 | `ffc6a2ee` | `Row` | `RS q=64` | `n=63; t=1 -> [63,61,3]; t=2 -> [63,59,5]; t=8 -> [63,47,17] when n>=17; symbols of 6 bits` |
| 468 | `c46bca55` | `Row` | `RS q=128` | `n=127; t=1 -> [127,125,3]; t=2 -> [127,123,5]; t=8 -> [127,111,17] when n>=17; symbols of 7 bits` |
| 469 | `33146071` | `Row` | `RS q=256` | `n=255; t=1 -> [255,253,3]; t=2 -> [255,251,5]; t=8 -> [255,239,17] when n>=17; symbols of 8 bits` |


#### P06.C05 Cyclic Code Counts  (leaves 470..501, 32 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Binary cyclic codes of odd length n: number = 2**(number of cyclotomic cosets of 2 mod n)** | |
| 470 | `59e6f94f` | `Row` | `n=1` | `1 cosets (sizes 1), 2 binary cyclic codes` |
| 471 | `5be6fc75` | `Row` | `n=3` | `2 cosets (sizes 1,2), 4 binary cyclic codes` |
| 472 | `55e6f303` | `Row` | `n=5` | `2 cosets (sizes 1,4), 4 binary cyclic codes` |
| 473 | `57e6f629` | `Row` | `n=7` | `3 cosets (sizes 1,3), 8 binary cyclic codes` |
| 474 | `61e705e7` | `Row` | `n=9` | `3 cosets (sizes 1,2,6), 8 binary cyclic codes` |
| 475 | `049ac15a` | `Row` | `n=11` | `2 cosets (sizes 1,10), 4 binary cyclic codes` |
| 476 | `029abe34` | `Row` | `n=13` | `2 cosets (sizes 1,12), 4 binary cyclic codes` |
| 477 | `009abb0e` | `Row` | `n=15` | `5 cosets (sizes 1,2,4), 32 binary cyclic codes` |
| 478 | `fe9ab7e8` | `Row` | `n=17` | `3 cosets (sizes 1,8), 8 binary cyclic codes` |
| 479 | `fc9ab4c2` | `Row` | `n=19` | `2 cosets (sizes 1,18), 4 binary cyclic codes` |
| 480 | `ec9cda29` | `Row` | `n=21` | `6 cosets (sizes 1,2,3,6), 64 binary cyclic codes` |
| 481 | `ea9cd703` | `Row` | `n=23` | `3 cosets (sizes 1,11), 8 binary cyclic codes` |
| 482 | `f09ce075` | `Row` | `n=25` | `3 cosets (sizes 1,4,20), 8 binary cyclic codes` |
| 483 | `ee9cdd4f` | `Row` | `n=27` | `4 cosets (sizes 1,2,6,18), 16 binary cyclic codes` |
| 484 | `f49ce6c1` | `Row` | `n=29` | `2 cosets (sizes 1,28), 4 binary cyclic codes` |
| 485 | `f09f1f0c` | `Row` | `n=31` | `7 cosets (sizes 1,5), 128 binary cyclic codes` |
| 486 | `f29f2232` | `Row` | `n=33` | `5 cosets (sizes 1,2,10), 32 binary cyclic codes` |
| 487 | `ec9f18c0` | `Row` | `n=35` | `6 cosets (sizes 1,3,4,12), 64 binary cyclic codes` |
| 488 | `ee9f1be6` | `Row` | `n=37` | `2 cosets (sizes 1,36), 4 binary cyclic codes` |
| 489 | `f89f2ba4` | `Row` | `n=39` | `5 cosets (sizes 1,2,12), 32 binary cyclic codes` |
| 490 | `e88dc953` | `Row` | `n=41` | `3 cosets (sizes 1,20), 8 binary cyclic codes` |
| 491 | `ea8dcc79` | `Row` | `n=43` | `4 cosets (sizes 1,14), 16 binary cyclic codes` |
| 492 | `ec8dcf9f` | `Row` | `n=45` | `8 cosets (sizes 1,2,4,6,12), 256 binary cyclic codes` |
| 493 | `ee8dd2c5` | `Row` | `n=47` | `3 cosets (sizes 1,23), 8 binary cyclic codes` |
| 494 | `f08dd5eb` | `Row` | `n=49` | `5 cosets (sizes 1,3,21), 32 binary cyclic codes` |
| 495 | `6c90d7b6` | `Row` | `n=51` | `8 cosets (sizes 1,2,8), 256 binary cyclic codes` |
| 496 | `6a90d490` | `Row` | `n=53` | `2 cosets (sizes 1,52), 4 binary cyclic codes` |
| 497 | `7090de02` | `Row` | `n=55` | `5 cosets (sizes 1,4,10,20), 32 binary cyclic codes` |
| 498 | `6e90dadc` | `Row` | `n=57` | `5 cosets (sizes 1,2,18), 32 binary cyclic codes` |
| 499 | `7490e44e` | `Row` | `n=59` | `2 cosets (sizes 1,58), 4 binary cyclic codes` |
| 500 | `749322e5` | `Row` | `n=61` | `2 cosets (sizes 1,60), 4 binary cyclic codes` |
| 501 | `72931fbf` | `Row` | `n=63` | `13 cosets (sizes 1,2,3,6), 8192 binary cyclic codes` |


#### P06.C06 Sphere Packing and Gilbert-Varshamov Bound Table  (leaves 502..558, 57 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Binary codes d=3: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| 502 | `376266ec` | `Row` | `n=4, d=3` | `Hamming bound 3, GV lower bound 2` |
| 503 | `254007f3` | `Row` | `n=5, d=3` | `Hamming bound 5, GV lower bound 2` |
| 504 | `c2234e9e` | `Row` | `n=6, d=3` | `Hamming bound 9, GV lower bound 3` |
| 505 | `024014a5` | `Row` | `n=7, d=3` | `Hamming bound 16, GV lower bound 5` |
| 506 | `5e0d36f8` | `Row` | `n=8, d=3` | `Hamming bound 28, GV lower bound 7` |
| 507 | `1c7e9a7f` | `Row` | `n=9, d=3` | `Hamming bound 51, GV lower bound 12` |
| 508 | `0253a091` | `Row` | `n=10, d=3` | `Hamming bound 93, GV lower bound 19` |
| 509 | `c236da8a` | `Row` | `n=11, d=3` | `Hamming bound 170, GV lower bound 31` |
| 510 | `255393df` | `Row` | `n=12, d=3` | `Hamming bound 315, GV lower bound 52` |
| 511 | `3775f2d8` | `Row` | `n=13, d=3` | `Hamming bound 585, GV lower bound 90` |
| 512 | `ca96dd9d` | `Row` | `n=14, d=3` | `Hamming bound 1092, GV lower bound 155` |
| 513 | `52977a56` | `Row` | `n=15, d=3` | `Hamming bound 2048, GV lower bound 271` |
| 514 | `574afc4b` | `Row` | `n=16, d=3` | `Hamming bound 3855, GV lower bound 479` |
| 515 | `e6999084` | `Row` | `n=17, d=3` | `Hamming bound 7281, GV lower bound 852` |
| 516 | `c1685059` | `Row` | `n=18, d=3` | `Hamming bound 13797, GV lower bound 1525` |
| 517 | `e9956b92` | `Row` | `n=19, d=3` | `Hamming bound 26214, GV lower bound 2745` |
| 518 | `9553729e` | `Row` | `n=20, d=3` | `Hamming bound 49932, GV lower bound 4970` |
| 519 | `d57038a5` | `Row` | `n=21, d=3` | `Hamming bound 95325, GV lower bound 9040` |
| 520 | `0a928aec` | `Row` | `n=22, d=3` | `Hamming bound 182361, GV lower bound 16514` |
| 521 | `f8702bf3` | `Row` | `n=23, d=3` | `Hamming bound 349525, GV lower bound 30284` |
| 522 | `4d3c81b2` | `Row` | `n=24, d=3` | `Hamming bound 671088, GV lower bound 55739` |
| | | | **Binary codes d=5: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| 523 | `c42351c4` | `Row` | `n=6, d=5` | `Hamming bound 2, GV lower bound 2` |
| 524 | `fc400b33` | `Row` | `n=7, d=5` | `Hamming bound 4, GV lower bound 2` |
| 525 | `640d406a` | `Row` | `n=8, d=5` | `Hamming bound 6, GV lower bound 2` |
| 526 | `1a7e9759` | `Row` | `n=9, d=5` | `Hamming bound 11, GV lower bound 2` |
| 527 | `0453a3b7` | `Row` | `n=10, d=5` | `Hamming bound 18, GV lower bound 3` |
| 528 | `bc36d118` | `Row` | `n=11, d=5` | `Hamming bound 30, GV lower bound 4` |
| 529 | `235390b9` | `Row` | `n=12, d=5` | `Hamming bound 51, GV lower bound 6` |
| 530 | `3d75fc4a` | `Row` | `n=13, d=5` | `Hamming bound 89, GV lower bound 8` |
| 531 | `c496d42b` | `Row` | `n=14, d=5` | `Hamming bound 154, GV lower bound 12` |
| 532 | `54977d7c` | `Row` | `n=15, d=5` | `Hamming bound 270, GV lower bound 17` |
| 533 | `5d4b05bd` | `Row` | `n=16, d=5` | `Hamming bound 478, GV lower bound 27` |
| 534 | `e4998d5e` | `Row` | `n=17, d=5` | `Hamming bound 851, GV lower bound 41` |
| 535 | `c368537f` | `Row` | `n=18, d=5` | `Hamming bound 1524, GV lower bound 65` |
| 536 | `e3956220` | `Row` | `n=19, d=5` | `Hamming bound 2744, GV lower bound 105` |
| 537 | `975375c4` | `Row` | `n=20, d=5` | `Hamming bound 4969, GV lower bound 170` |
| 538 | `cf702f33` | `Row` | `n=21, d=5` | `Hamming bound 9039, GV lower bound 278` |
| 539 | `089287c6` | `Row` | `n=22, d=5` | `Hamming bound 16513, GV lower bound 461` |
| 540 | `fe703565` | `Row` | `n=23, d=5` | `Hamming bound 30283, GV lower bound 770` |
| 541 | `473c7840` | `Row` | `n=24, d=5` | `Hamming bound 55738, GV lower bound 1296` |
| | | | **Binary codes d=7: Hamming upper bound floor(2**n/V(n,t)) and GV lower bound ceil(2**n/V(n,d-1))** | |
| 542 | `620d3d44` | `Row` | `n=8, d=7` | `Hamming bound 2, GV lower bound 2` |
| 543 | `187e9433` | `Row` | `n=9, d=7` | `Hamming bound 3, GV lower bound 2` |
| 544 | `0653a6dd` | `Row` | `n=10, d=7` | `Hamming bound 5, GV lower bound 2` |
| 545 | `be36d43e` | `Row` | `n=11, d=7` | `Hamming bound 8, GV lower bound 2` |
| 546 | `21538d93` | `Row` | `n=12, d=7` | `Hamming bound 13, GV lower bound 2` |
| 547 | `3b75f924` | `Row` | `n=13, d=7` | `Hamming bound 21, GV lower bound 2` |
| 548 | `c696d751` | `Row` | `n=14, d=7` | `Hamming bound 34, GV lower bound 3` |
| 549 | `569780a2` | `Row` | `n=15, d=7` | `Hamming bound 56, GV lower bound 4` |
| 550 | `5b4b0297` | `Row` | `n=16, d=7` | `Hamming bound 94, GV lower bound 5` |
| 551 | `e2998a38` | `Row` | `n=17, d=7` | `Hamming bound 157, GV lower bound 7` |
| 552 | `c56856a5` | `Row` | `n=18, d=7` | `Hamming bound 265, GV lower bound 9` |
| 553 | `e5956546` | `Row` | `n=19, d=7` | `Hamming bound 451, GV lower bound 12` |
| 554 | `995378ea` | `Row` | `n=20, d=7` | `Hamming bound 776, GV lower bound 18` |
| 555 | `d1703259` | `Row` | `n=21, d=7` | `Hamming bound 1342, GV lower bound 26` |
| 556 | `069284a0` | `Row` | `n=22, d=7` | `Hamming bound 2337, GV lower bound 39` |
| 557 | `fc70323f` | `Row` | `n=23, d=7` | `Hamming bound 4096, GV lower bound 58` |
| 558 | `493c7b66` | `Row` | `n=24, d=7` | `Hamming bound 7216, GV lower bound 89` |


#### P06.C07 Primitive LFSR m-Sequence Table  (leaves 559..581, 23 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Period 2**m - 1 and run/correlation statistics (primitive polynomial of degree m; tables of polynomials in M06 and M10)** | |
| 559 | `a6105b57` | `Row` | `m=2` | `period 3 (Mersenne prime), ones 2 zeros 1, number of primitive polys 1` |
| 560 | `a51059c4` | `Row` | `m=3` | `period 7 (Mersenne prime), ones 4 zeros 3, number of primitive polys 2` |
| 561 | `a4105831` | `Row` | `m=4` | `period 15 (composite), ones 8 zeros 7, number of primitive polys 2` |
| 562 | `a310569e` | `Row` | `m=5` | `period 31 (Mersenne prime), ones 16 zeros 15, number of primitive polys 6` |
| 563 | `a210550b` | `Row` | `m=6` | `period 63 (composite), ones 32 zeros 31, number of primitive polys 6` |
| 564 | `a1105378` | `Row` | `m=7` | `period 127 (Mersenne prime), ones 64 zeros 63, number of primitive polys 18` |
| 565 | `a01051e5` | `Row` | `m=8` | `period 255 (composite), ones 128 zeros 127, number of primitive polys 16` |
| 566 | `9f105052` | `Row` | `m=9` | `period 511 (composite), ones 256 zeros 255, number of primitive polys 48` |
| 567 | `d8c22b2e` | `Row` | `m=10` | `period 1023 (composite), ones 512 zeros 511, number of primitive polys 60` |
| 568 | `d9c22cc1` | `Row` | `m=11` | `period 2047 (composite), ones 1024 zeros 1023, number of primitive polys 176` |
| 569 | `d6c22808` | `Row` | `m=12` | `period 4095 (composite), ones 2048 zeros 2047, number of primitive polys 144` |
| 570 | `d7c2299b` | `Row` | `m=13` | `period 8191 (Mersenne prime), ones 4096 zeros 4095, number of primitive polys 630` |
| 571 | `dcc2317a` | `Row` | `m=14` | `period 16383 (composite), ones 8192 zeros 8191, number of primitive polys 756` |
| 572 | `ddc2330d` | `Row` | `m=15` | `period 32767 (composite), ones 16384 zeros 16383, number of primitive polys 1800` |
| 573 | `dac22e54` | `Row` | `m=16` | `period 65535 (composite), ones 32768 zeros 32767, number of primitive polys 2048` |
| 574 | `dbc22fe7` | `Row` | `m=17` | `period 131071 (Mersenne prime), ones 65536 zeros 65535, number of primitive polys 7710` |
| 575 | `d0c21e96` | `Row` | `m=18` | `period 262143 (composite), ones 131072 zeros 131071, number of primitive polys 7776` |
| 576 | `d1c22029` | `Row` | `m=19` | `period 524287 (Mersenne prime), ones 262144 zeros 262143, number of primitive polys 27594` |
| 577 | `d2bfe325` | `Row` | `m=20` | `period 1048575 (composite), ones 524288 zeros 524287, number of primitive polys 24000` |
| 578 | `d1bfe192` | `Row` | `m=21` | `period 2097151 (composite), ones 1048576 zeros 1048575, number of primitive polys 84672` |
| 579 | `d0bfdfff` | `Row` | `m=22` | `period 4194303 (composite), ones 2097152 zeros 2097151, number of primitive polys 120032` |
| 580 | `cfbfde6c` | `Row` | `m=23` | `period 8388607 (composite), ones 4194304 zeros 4194303, number of primitive polys 356960` |
| 581 | `cebfdcd9` | `Row` | `m=24` | `period 16777215 (composite), ones 8388608 zeros 8388607, number of primitive polys 276480` |


#### P06.C08 Toy Elliptic Curve Orders  (leaves 582..672, 91 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Curve y**2 = x**3 + 1*x + 1 over GF(p)** | |
| 582 | `1afdf999` | `Row` | `p=5` | `#E = 9, trace t = -3, Hasse \|t\| <= 4, supersingular for p>3 iff t=0` |
| 583 | `18fdf673` | `Row` | `p=7` | `#E = 5, trace t = 3, Hasse \|t\| <= 5, supersingular for p>3 iff t=0` |
| 584 | `9dd9babc` | `Row` | `p=11` | `#E = 14, trace t = -2, Hasse \|t\| <= 6, supersingular for p>3 iff t=0` |
| 585 | `9fd9bde2` | `Row` | `p=13` | `#E = 18, trace t = -4, Hasse \|t\| <= 7, supersingular for p>3 iff t=0` |
| 586 | `9bd9b796` | `Row` | `p=17` | `#E = 18, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 587 | `a5d9c754` | `Row` | `p=19` | `#E = 21, trace t = -1, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 588 | `2fd251cd` | `Row` | `p=23` | `#E = 28, trace t = -4, Hasse \|t\| <= 9, supersingular for p>3 iff t=0` |
| 589 | `25d2420f` | `Row` | `p=29` | `#E = 36, trace t = -6, Hasse \|t\| <= 10, supersingular for p>3 iff t=0` |
| 590 | `2bd48a18` | `Row` | `p=37` | `#E = 48, trace t = -10, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 591 | `21cdbe95` | `Row` | `p=41` | `#E = 35, trace t = 7, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 592 | `1fcdbb6f` | `Row` | `p=43` | `#E = 34, trace t = 10, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 593 | `1bcdb523` | `Row` | `p=47` | `#E = 60, trace t = -12, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 594 | `27d0069e` | `Row` | `p=53` | `#E = 58, trace t = -4, Hasse \|t\| <= 14, supersingular for p>3 iff t=0` |
| 595 | `1dcff6e0` | `Row` | `p=59` | `#E = 63, trace t = -3, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 596 | `95c86503` | `Row` | `p=61` | `#E = 50, trace t = 12, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 597 | `9bc86e75` | `Row` | `p=67` | `#E = 56, trace t = 12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 598 | `99caa9e6` | `Row` | `p=71` | `#E = 59, trace t = 13, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 599 | `97caa6c0` | `Row` | `p=73` | `#E = 72, trace t = 2, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 600 | `a1cab67e` | `Row` | `p=79` | `#E = 86, trace t = -6, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 601 | `a7eb139b` | `Row` | `p=83` | `#E = 90, trace t = -6, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 602 | `a1eb0a29` | `Row` | `p=89` | `#E = 100, trace t = -10, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 603 | `abed587e` | `Row` | `p=97` | `#E = 97, trace t = 1, Hasse \|t\| <= 19, supersingular for p>3 iff t=0` |
| 604 | `8ec3ba5a` | `Row` | `p=101` | `#E = 105, trace t = -3, Hasse \|t\| <= 20, supersingular for p>3 iff t=0` |
| | | | **Curve y**2 = x**3 + 2*x + 3 over GF(p)** | |
| 605 | `18fdf673` | `Row` | `p=7` | `#E = 6, trace t = 2, Hasse \|t\| <= 5, supersingular for p>3 iff t=0` |
| 606 | `9fd9bde2` | `Row` | `p=13` | `#E = 18, trace t = -4, Hasse \|t\| <= 7, supersingular for p>3 iff t=0` |
| 607 | `9bd9b796` | `Row` | `p=17` | `#E = 22, trace t = -4, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 608 | `a5d9c754` | `Row` | `p=19` | `#E = 20, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 609 | `2fd251cd` | `Row` | `p=23` | `#E = 24, trace t = 0, Hasse \|t\| <= 9, supersingular for p>3 iff t=0` |
| 610 | `25d2420f` | `Row` | `p=29` | `#E = 36, trace t = -6, Hasse \|t\| <= 10, supersingular for p>3 iff t=0` |
| 611 | `31d4938a` | `Row` | `p=31` | `#E = 32, trace t = 0, Hasse \|t\| <= 11, supersingular for p>3 iff t=0` |
| 612 | `2bd48a18` | `Row` | `p=37` | `#E = 40, trace t = -2, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 613 | `21cdbe95` | `Row` | `p=41` | `#E = 36, trace t = 6, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 614 | `1fcdbb6f` | `Row` | `p=43` | `#E = 46, trace t = -2, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 615 | `1bcdb523` | `Row` | `p=47` | `#E = 48, trace t = 0, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 616 | `27d0069e` | `Row` | `p=53` | `#E = 64, trace t = -10, Hasse \|t\| <= 14, supersingular for p>3 iff t=0` |
| 617 | `1dcff6e0` | `Row` | `p=59` | `#E = 72, trace t = -12, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 618 | `95c86503` | `Row` | `p=61` | `#E = 68, trace t = -6, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 619 | `9bc86e75` | `Row` | `p=67` | `#E = 56, trace t = 12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 620 | `99caa9e6` | `Row` | `p=71` | `#E = 88, trace t = -16, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 621 | `97caa6c0` | `Row` | `p=73` | `#E = 70, trace t = 4, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 622 | `a1cab67e` | `Row` | `p=79` | `#E = 76, trace t = 4, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 623 | `a7eb139b` | `Row` | `p=83` | `#E = 86, trace t = -2, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 624 | `a1eb0a29` | `Row` | `p=89` | `#E = 84, trace t = 6, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 625 | `abed587e` | `Row` | `p=97` | `#E = 100, trace t = -2, Hasse \|t\| <= 19, supersingular for p>3 iff t=0` |
| 626 | `8ec3ba5a` | `Row` | `p=101` | `#E = 96, trace t = 6, Hasse \|t\| <= 20, supersingular for p>3 iff t=0` |
| | | | **Curve y**2 = x**3 + 1*x + 6 over GF(p)** | |
| 627 | `1afdf999` | `Row` | `p=5` | `#E = 9, trace t = -3, Hasse \|t\| <= 4, supersingular for p>3 iff t=0` |
| 628 | `18fdf673` | `Row` | `p=7` | `#E = 11, trace t = -3, Hasse \|t\| <= 5, supersingular for p>3 iff t=0` |
| 629 | `9dd9babc` | `Row` | `p=11` | `#E = 13, trace t = -1, Hasse \|t\| <= 6, supersingular for p>3 iff t=0` |
| 630 | `9fd9bde2` | `Row` | `p=13` | `#E = 13, trace t = 1, Hasse \|t\| <= 7, supersingular for p>3 iff t=0` |
| 631 | `9bd9b796` | `Row` | `p=17` | `#E = 20, trace t = -2, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 632 | `a5d9c754` | `Row` | `p=19` | `#E = 18, trace t = 2, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 633 | `2fd251cd` | `Row` | `p=23` | `#E = 21, trace t = 3, Hasse \|t\| <= 9, supersingular for p>3 iff t=0` |
| 634 | `25d2420f` | `Row` | `p=29` | `#E = 38, trace t = -8, Hasse \|t\| <= 10, supersingular for p>3 iff t=0` |
| 635 | `31d4938a` | `Row` | `p=31` | `#E = 32, trace t = 0, Hasse \|t\| <= 11, supersingular for p>3 iff t=0` |
| 636 | `2bd48a18` | `Row` | `p=37` | `#E = 40, trace t = -2, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 637 | `21cdbe95` | `Row` | `p=41` | `#E = 45, trace t = -3, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 638 | `1fcdbb6f` | `Row` | `p=43` | `#E = 36, trace t = 8, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 639 | `1bcdb523` | `Row` | `p=47` | `#E = 52, trace t = -4, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 640 | `27d0069e` | `Row` | `p=53` | `#E = 64, trace t = -10, Hasse \|t\| <= 14, supersingular for p>3 iff t=0` |
| 641 | `1dcff6e0` | `Row` | `p=59` | `#E = 51, trace t = 9, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 642 | `9bc86e75` | `Row` | `p=67` | `#E = 55, trace t = 13, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 643 | `99caa9e6` | `Row` | `p=71` | `#E = 84, trace t = -12, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 644 | `97caa6c0` | `Row` | `p=73` | `#E = 69, trace t = 5, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 645 | `a1cab67e` | `Row` | `p=79` | `#E = 97, trace t = -17, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 646 | `a7eb139b` | `Row` | `p=83` | `#E = 72, trace t = 12, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 647 | `a1eb0a29` | `Row` | `p=89` | `#E = 98, trace t = -8, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 648 | `abed587e` | `Row` | `p=97` | `#E = 116, trace t = -18, Hasse \|t\| <= 19, supersingular for p>3 iff t=0` |
| 649 | `8ec3ba5a` | `Row` | `p=101` | `#E = 112, trace t = -10, Hasse \|t\| <= 20, supersingular for p>3 iff t=0` |
| | | | **Curve y**2 = x**3 + 0*x + 7 over GF(p)** | |
| 650 | `1afdf999` | `Row` | `p=5` | `#E = 6, trace t = 0, Hasse \|t\| <= 4, supersingular for p>3 iff t=0` |
| 651 | `9dd9babc` | `Row` | `p=11` | `#E = 12, trace t = 0, Hasse \|t\| <= 6, supersingular for p>3 iff t=0` |
| 652 | `9fd9bde2` | `Row` | `p=13` | `#E = 7, trace t = 7, Hasse \|t\| <= 7, supersingular for p>3 iff t=0` |
| 653 | `9bd9b796` | `Row` | `p=17` | `#E = 18, trace t = 0, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 654 | `a5d9c754` | `Row` | `p=19` | `#E = 12, trace t = 8, Hasse \|t\| <= 8, supersingular for p>3 iff t=0` |
| 655 | `2fd251cd` | `Row` | `p=23` | `#E = 24, trace t = 0, Hasse \|t\| <= 9, supersingular for p>3 iff t=0` |
| 656 | `25d2420f` | `Row` | `p=29` | `#E = 30, trace t = 0, Hasse \|t\| <= 10, supersingular for p>3 iff t=0` |
| 657 | `31d4938a` | `Row` | `p=31` | `#E = 21, trace t = 11, Hasse \|t\| <= 11, supersingular for p>3 iff t=0` |
| 658 | `2bd48a18` | `Row` | `p=37` | `#E = 39, trace t = -1, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 659 | `21cdbe95` | `Row` | `p=41` | `#E = 42, trace t = 0, Hasse \|t\| <= 12, supersingular for p>3 iff t=0` |
| 660 | `1fcdbb6f` | `Row` | `p=43` | `#E = 31, trace t = 13, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 661 | `1bcdb523` | `Row` | `p=47` | `#E = 48, trace t = 0, Hasse \|t\| <= 13, supersingular for p>3 iff t=0` |
| 662 | `27d0069e` | `Row` | `p=53` | `#E = 54, trace t = 0, Hasse \|t\| <= 14, supersingular for p>3 iff t=0` |
| 663 | `1dcff6e0` | `Row` | `p=59` | `#E = 60, trace t = 0, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 664 | `95c86503` | `Row` | `p=61` | `#E = 61, trace t = 1, Hasse \|t\| <= 15, supersingular for p>3 iff t=0` |
| 665 | `9bc86e75` | `Row` | `p=67` | `#E = 79, trace t = -11, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 666 | `99caa9e6` | `Row` | `p=71` | `#E = 72, trace t = 0, Hasse \|t\| <= 16, supersingular for p>3 iff t=0` |
| 667 | `97caa6c0` | `Row` | `p=73` | `#E = 64, trace t = 10, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 668 | `a1cab67e` | `Row` | `p=79` | `#E = 67, trace t = 13, Hasse \|t\| <= 17, supersingular for p>3 iff t=0` |
| 669 | `a7eb139b` | `Row` | `p=83` | `#E = 84, trace t = 0, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 670 | `a1eb0a29` | `Row` | `p=89` | `#E = 90, trace t = 0, Hasse \|t\| <= 18, supersingular for p>3 iff t=0` |
| 671 | `abed587e` | `Row` | `p=97` | `#E = 79, trace t = 19, Hasse \|t\| <= 19, supersingular for p>3 iff t=0` |
| 672 | `8ec3ba5a` | `Row` | `p=101` | `#E = 102, trace t = 0, Hasse \|t\| <= 20, supersingular for p>3 iff t=0` |


#### P06.C09 Binary Entropy and BSC Capacity Table  (leaves 673..683, 11 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **H2(p) = -p*log2(p) - (1-p)*log2(1-p); C_BSC = 1 - H2(p); C_BEC = 1 - eps** | |
| 673 | `1e4b9bc7` | `Row` | `p=0.01` | `H2 = 0.08079, C_BSC = 0.91921, GV rate 1-H2(delta) at delta=p -> 0.91921` |
| 674 | `1f4b9d5a` | `Row` | `p=0.02` | `H2 = 0.14144, C_BSC = 0.85856, GV rate 1-H2(delta) at delta=p -> 0.85856` |
| 675 | `1a4b957b` | `Row` | `p=0.05` | `H2 = 0.28640, C_BSC = 0.71360, GV rate 1-H2(delta) at delta=p -> 0.71360` |
| 676 | `8e6c2edf` | `Row` | `p=0.1` | `H2 = 0.46900, C_BSC = 0.53100, GV rate 1-H2(delta) at delta=p -> 0.53100` |
| 677 | `224de0aa` | `Row` | `p=0.11` | `H2 = 0.49992, C_BSC = 0.50008, GV rate 1-H2(delta) at delta=p -> 0.50008` |
| 678 | `1e4dda5e` | `Row` | `p=0.15` | `H2 = 0.60984, C_BSC = 0.39016, GV rate 1-H2(delta) at delta=p -> 0.39016` |
| 679 | `8f6c3072` | `Row` | `p=0.2` | `H2 = 0.72193, C_BSC = 0.27807, GV rate 1-H2(delta) at delta=p -> 0.27807` |
| 680 | `0e4fffc5` | `Row` | `p=0.25` | `H2 = 0.81128, C_BSC = 0.18872, GV rate 1-H2(delta) at delta=p -> 0.18872` |
| 681 | `906c3205` | `Row` | `p=0.3` | `H2 = 0.88129, C_BSC = 0.11871, GV rate 1-H2(delta) at delta=p -> 0.11871` |
| 682 | `896c2700` | `Row` | `p=0.4` | `H2 = 0.97095, C_BSC = 0.02905, GV rate 1-H2(delta) at delta=p -> 0.02905` |
| 683 | `8a6c2893` | `Row` | `p=0.5` | `H2 = 1.00000, C_BSC = 0.00000, GV rate 1-H2(delta) at delta=p -> 0.00000` |


#### P06.C10 Boolean Function Cryptographic Counts  (leaves 684..708, 25 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Nonlinearity and bent functions by number of variables n** | |
| 684 | `59e6f94f` | `Row` | `n=1` | `nonlinearity upper bound (covering radius) 0 (floor bound; exact max may be smaller); truth table length 2; number of Boolean functions 2**2` |
| 685 | `5ae6fae2` | `Row` | `n=2` | `nonlinearity upper bound (covering radius) 1 (attained by bent functions); truth table length 4; number of Boolean functions 2**4` |
| 686 | `5be6fc75` | `Row` | `n=3` | `nonlinearity upper bound (covering radius) 2 (floor bound; exact max may be smaller); truth table length 8; number of Boolean functions 2**8` |
| 687 | `54e6f170` | `Row` | `n=4` | `nonlinearity upper bound (covering radius) 6 (attained by bent functions); truth table length 16; number of Boolean functions 2**16` |
| 688 | `55e6f303` | `Row` | `n=5` | `nonlinearity upper bound (covering radius) 13 (floor bound; exact max may be smaller); truth table length 32; number of Boolean functions 2**32` |
| 689 | `56e6f496` | `Row` | `n=6` | `nonlinearity upper bound (covering radius) 28 (attained by bent functions); truth table length 64; number of Boolean functions 2**64` |
| 690 | `57e6f629` | `Row` | `n=7` | `nonlinearity upper bound (covering radius) 58 (floor bound; exact max may be smaller); truth table length 128; number of Boolean functions 2**128` |
| 691 | `60e70454` | `Row` | `n=8` | `nonlinearity upper bound (covering radius) 120 (attained by bent functions); truth table length 256; number of Boolean functions 2**256` |
| 692 | `61e705e7` | `Row` | `n=9` | `nonlinearity upper bound (covering radius) 244 (floor bound; exact max may be smaller); truth table length 512; number of Boolean functions 2**512` |
| 693 | `059ac2ed` | `Row` | `n=10` | `nonlinearity upper bound (covering radius) 496 (attained by bent functions); truth table length 1024; number of Boolean functions 2**1024` |
| 694 | `049ac15a` | `Row` | `n=11` | `nonlinearity upper bound (covering radius) 1001 (floor bound; exact max may be smaller); truth table length 2048; number of Boolean functions 2**2048` |
| 695 | `039abfc7` | `Row` | `n=12` | `nonlinearity upper bound (covering radius) 2016 (attained by bent functions); truth table length 4096; number of Boolean functions 2**4096` |
| 696 | `029abe34` | `Row` | `n=13` | `nonlinearity upper bound (covering radius) 4050 (floor bound; exact max may be smaller); truth table length 8192; number of Boolean functions 2**8192` |
| 697 | `019abca1` | `Row` | `n=14` | `nonlinearity upper bound (covering radius) 8128 (attained by bent functions); truth table length 16384; number of Boolean functions 2**16384` |
| 698 | `009abb0e` | `Row` | `n=15` | `nonlinearity upper bound (covering radius) 16293 (floor bound; exact max may be smaller); truth table length 32768; number of Boolean functions 2**32768` |
| 699 | `ff9ab97b` | `Row` | `n=16` | `nonlinearity upper bound (covering radius) 32640 (attained by bent functions); truth table length 65536; number of Boolean functions 2**65536` |
| | | | **Number of bent functions (known exact counts)** | |
| 700 | `5ae6fae2` | `Row` | `n=2` | `8 bent functions out of 2**(2**2)` |
| 701 | `54e6f170` | `Row` | `n=4` | `896 bent functions out of 2**(2**4)` |
| 702 | `56e6f496` | `Row` | `n=6` | `5425430528 bent functions out of 2**(2**6)` |
| | | | **Differential uniformity of inversion x -> x**(2**n-2) on GF(2**n)** | |
| 703 | `5be6fc75` | `Row` | `n=3` | `delta = 2 (APN, odd n)` |
| 704 | `54e6f170` | `Row` | `n=4` | `delta = 4 (even n)` |
| 705 | `55e6f303` | `Row` | `n=5` | `delta = 2 (APN, odd n)` |
| 706 | `56e6f496` | `Row` | `n=6` | `delta = 4 (even n)` |
| 707 | `57e6f629` | `Row` | `n=7` | `delta = 2 (APN, odd n)` |
| 708 | `60e70454` | `Row` | `n=8` | `delta = 4 (even n)` |


#### P06.C11 Lattice Constants Table  (leaves 709..717, 9 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Hermite constant gamma_n and kissing number (densest lattice, known exactly)** | |
| 709 | `59e6f94f` | `Row` | `n=1` | `gamma_n = 1, kissing number of densest lattice 2` |
| 710 | `5ae6fae2` | `Row` | `n=2` | `gamma_n = 2/sqrt(3), kissing number of densest lattice 6` |
| 711 | `5be6fc75` | `Row` | `n=3` | `gamma_n = 2**(1/3), kissing number of densest lattice 12` |
| 712 | `54e6f170` | `Row` | `n=4` | `gamma_n = sqrt(2), kissing number of densest lattice 24` |
| 713 | `55e6f303` | `Row` | `n=5` | `gamma_n = 8**(1/5), kissing number of densest lattice 40` |
| 714 | `56e6f496` | `Row` | `n=6` | `gamma_n = (64/3)**(1/6), kissing number of densest lattice 72` |
| 715 | `57e6f629` | `Row` | `n=7` | `gamma_n = 64**(1/7), kissing number of densest lattice 126` |
| 716 | `60e70454` | `Row` | `n=8` | `gamma_n = 2, kissing number of densest lattice 240` |
| 717 | `ef9cdee2` | `Row` | `n=24` | `gamma_n = 4, kissing number of densest lattice 196560` |


#### P06.C12 Weight Enumerator Table  (leaves 718..729, 12 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Weight distributions (machine-computed, MacWilliams-verified)** | |
| 718 | `0f669829` | `Row` | `Simplex [7,3,4]` | `A_0=1, A_4=7` |
| 719 | `04104142` | `Row` | `Hamming [7,4,3]` | `A_0=1, A_3=7, A_4=7, A_7=1` |
| 720 | `26dadb9f` | `Row` | `Simplex [15,4,8]` | `A_0=1, A_8=15` |
| 721 | `a4165f05` | `Row` | `Hamming [15,11,3]` | `A_0=1, A_3=35, A_4=105, A_5=168, A_6=280, A_7=435, A_8=435, A_9=280, A_10=168, A_11=105, A_12=35, A_15=1` |
| 722 | `e213884b` | `Row` | `Simplex [31,5,16]` | `A_0=1, A_16=31` |
| 723 | `ed3527b9` | `Row` | `Hamming [31,26,3]` | `A_0=1, A_3=155, A_4=1085, A_5=5208, A_6=22568, A_7=82615, A_8=247845, A_9=628680, A_10=1383096, A_11=2648919, A_12=4414865, A_13=6440560, A_14=8280720, A_15=9398115, A_16=9398115, A_17=8280720, A_18=6440560, A_19=4414865, A_20=2648919, A_21=1383096, A_22=628680, A_23=247845, A_24=82615, A_25=22568, A_26=5208, A_27=1085, A_28=155, A_31=1` |
| 724 | `fa486d1a` | `Row` | `RM(1,4) [16,5,8]` | `A_0=1, A_8=30, A_16=1` |
| 725 | `87f416d9` | `Row` | `RM(1,5) [32,6,16]` | `A_0=1, A_16=62, A_32=1` |
| 726 | `f4365aa2` | `Row` | `RM(2,5) [32,16,8]` | `A_0=1, A_8=620, A_12=13888, A_16=36518, A_20=13888, A_24=620, A_32=1` |
| 727 | `f61878c8` | `Row` | `RM(2,4) [16,11,4]` | `A_0=1, A_4=140, A_6=448, A_8=870, A_10=448, A_12=140, A_16=1` |
| 728 | `2390ce76` | `Row` | `Golay [23,12,7]` | `A_0=1, A_7=253, A_8=506, A_11=1288, A_12=1288, A_15=506, A_16=253, A_23=1` |
| 729 | `04ebfe29` | `Row` | `Extended Golay [24,12,8]` | `A_0=1, A_8=759, A_12=2576, A_16=759, A_24=1` |


#### P06.C13 Convolutional Free Distance Verification  (leaves 730..736, 7 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Rate 1/2 binary convolutional codes: computed free distance (shortest nonzero-weight detour in state graph)** | |
| 730 | `d98c04dc` | `Row` | `K=3 generators (7,5) octal` | `d_free = 5, 4 states, rate 1/2` |
| 731 | `52fb7fa9` | `Row` | `K=4 generators (17,15) octal` | `d_free = 6, 8 states, rate 1/2` |
| 732 | `74462633` | `Row` | `K=5 generators (35,23) octal` | `d_free = 7, 16 states, rate 1/2` |
| 733 | `bcc227a5` | `Row` | `K=6 generators (75,53) octal` | `d_free = 8, 32 states, rate 1/2` |
| 734 | `4477141c` | `Row` | `K=7 generators (171,133) octal` | `d_free = 10, 64 states, rate 1/2` |
| 735 | `445008b5` | `Row` | `K=8 generators (371,247) octal` | `d_free = 10, 128 states, rate 1/2` |
| 736 | `2cbebb53` | `Row` | `K=9 generators (753,561) octal` | `d_free = 12, 256 states, rate 1/2` |


#### P06.C14 Griesmer Bound and Self-Dual Count Tables  (leaves 737..755, 19 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Binary Griesmer minimum length n >= sum_(i=0..k-1) ceil(d/2**i)** | |
| 737 | `a3c77dc5` | `Row` | `k=2` | `d=4: n >= 6; d=8: n >= 12; d=16: n >= 24; d=32: n >= 48` |
| 738 | `a2c77c32` | `Row` | `k=3` | `d=4: n >= 7; d=8: n >= 14; d=16: n >= 28; d=32: n >= 56` |
| 739 | `9dc77453` | `Row` | `k=4` | `d=4: n >= 8; d=8: n >= 15; d=16: n >= 30; d=32: n >= 60` |
| 740 | `9cc772c0` | `Row` | `k=5` | `d=4: n >= 9; d=8: n >= 16; d=16: n >= 31; d=32: n >= 62` |
| 741 | `9fc77779` | `Row` | `k=6` | `d=4: n >= 10; d=8: n >= 17; d=16: n >= 32; d=32: n >= 63` |
| 742 | `9ec775e6` | `Row` | `k=7` | `d=4: n >= 11; d=8: n >= 18; d=16: n >= 33; d=32: n >= 64` |
| 743 | `a9c78737` | `Row` | `k=8` | `d=4: n >= 12; d=8: n >= 19; d=16: n >= 34; d=32: n >= 65` |
| | | | **Number of binary self-dual codes of even length n: prod_(i=1..n/2-1)(2**i+1) (labelled, not up to equivalence)** | |
| 744 | `5ae6fae2` | `Row` | `n=2` | `1` |
| 745 | `54e6f170` | `Row` | `n=4` | `3` |
| 746 | `56e6f496` | `Row` | `n=6` | `15` |
| 747 | `60e70454` | `Row` | `n=8` | `135` |
| 748 | `059ac2ed` | `Row` | `n=10` | `2295` |
| 749 | `039abfc7` | `Row` | `n=12` | `75735` |
| 750 | `019abca1` | `Row` | `n=14` | `4922775` |
| 751 | `ff9ab97b` | `Row` | `n=16` | `635037975` |
| 752 | `fd9ab655` | `Row` | `n=18` | `163204759575` |
| 753 | `eb9cd896` | `Row` | `n=20` | `83724041661975` |
| 754 | `e99cd570` | `Row` | `n=22` | `85817142703524375` |
| 755 | `ef9cdee2` | `Row` | `n=24` | `175839325399521444375` |


#### P06.C15 Hash Output Size Security Table  (leaves 756..764, 9 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Generic security of an n-bit hash: collision 2**(n/2), preimage 2**n** | |
| 756 | `6f931b06` | `Row` | `n=64` | `collision work about 2**32, birthday 50 percent at 5.057e+09 inputs, preimage 2**64` |
| 757 | `efae2803` | `Row` | `n=96` | `collision work about 2**48, birthday 50 percent at 3.314e+14 inputs, preimage 2**96` |
| 758 | `ab9c3e6d` | `Row` | `n=128` | `collision work about 2**64, birthday 50 percent at 2.172e+19 inputs, preimage 2**128` |
| 759 | `ab91b111` | `Row` | `n=160` | `collision work about 2**80, birthday 50 percent at 1.423e+24 inputs, preimage 2**160` |
| 760 | `978ad5d0` | `Row` | `n=192` | `collision work about 2**96, birthday 50 percent at 9.328e+28 inputs, preimage 2**192` |
| 761 | `05e3ba0c` | `Row` | `n=224` | `collision work about 2**112, birthday 50 percent at 6.113e+33 inputs, preimage 2**224` |
| 762 | `09f50979` | `Row` | `n=256` | `collision work about 2**128, birthday 50 percent at 4.006e+38 inputs, preimage 2**256` |
| 763 | `f893dbb9` | `Row` | `n=384` | `collision work about 2**192, birthday 50 percent at 7.391e+57 inputs, preimage 2**384` |
| 764 | `6c0344cc` | `Row` | `n=512` | `collision work about 2**256, birthday 50 percent at 1.363e+77 inputs, preimage 2**512` |


#### P06.C16 Number Theoretic Transform Roots For PQC Moduli  (leaves 765..767, 3 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Primitive roots of unity used by NTT-based schemes** | |
| 765 | `65564db7` | `Row` | `ML-KEM q = 3329` | `zeta = 17 is a primitive 256th root of unity (17**128 = -1 mod 3329), incomplete NTT with 128 degree-2 factors` |
| 766 | `b4a3cca2` | `Row` | `ML-DSA q = 8380417` | `zeta = 1753 is a primitive 512th root of unity (1753**256 = -1 mod q), full negacyclic NTT of length 256` |
| 767 | `8a441cfe` | `Row` | `Falcon q = 12289` | `11 is a primitive root mod 12289 (order 12288 = 3*2**12); 11**6 has order 2048 (its 1024th power is -1), supporting negacyclic NTT of length up to 1024` |


### Part P07 — FALLBACK AND APPROXIMATION METHODS: CODING THEORY AND CRYPTOGRAPHY MATH  (leaves 768..908)


#### P07.C01 Diagnosis and Method Selection  (leaves 768..773, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 768 | `39cba586` | `Rule` | `Fallback Decision Table Decoding` | `algebraic code (BCH, RS, Goppa) with t small: bounded-distance decoder; algebraic code with soft information or t beyond (d-1)/2: Guruswami-Sudan or Koetter-Vardy list/soft decoding; sparse-graph code (LDPC, turbo): iterative message passing; polar: SC then CRC-aided SCL; short block (n <= 256) near-ML needed: OSD or trellis; convolutional K <= 9: Viterbi, K > 12: sequential or list` |
| 769 | `6a438c93` | `Rule` | `Fallback Decision Table Parameters` | `if exact A(n,d) unknown use Delsarte LP upper bound (or Schrijver SDP) with the GV or best-known code as the lower bound; if the weight enumerator of a code is too large to enumerate use the ensemble average or sampled low-weight estimate` |
| 770 | `67a43d08` | `Rule` | `Fallback Decision Table Lattices` | `dimension <= 60: LLL then BKZ with pruned enumeration gives exact or near-exact SVP; 60 to 150: sieving or progressive BKZ with beta up to about 80 to 100; above that only estimates through the geometric series assumption and core-SVP exponent` |
| 771 | `6a59cdf7` | `Rule` | `Diagnosis Of Code Structure` | `check cyclicity (g(x) divides x**n - 1), quasi-cyclicity (shift by l positions), self-duality, automorphism group via Leon/nauty-style canonical forms (weight enumerator invariants), before choosing a specialised decoder` |
| 772 | `c77723f2` | `Rule` | `Diagnosis Of Channel Mismatch` | `if the channel is not memoryless (burst), interleave to length >= burst*depth or switch to burst codes (Fire, RS); if fading, use bit-interleaved coded modulation with soft demapping` |
| 773 | `bd8995d5` | `Rule` | `Complexity Versus Gap Triage` | `unique decoding t = (d-1)/2 costs O(n*t); list decoding radius n - sqrt(n*(k-1)) at cost polynomial O(n**2*m**4) naive; ML costs 2**min(k,n-k) naive; accept a 0.1 to 1 dB loss for 10**2 to 10**4 times cost reduction` |


#### P07.C02 List and Algebraic Decoding Extensions  (leaves 774..784, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 774 | `fff7c4e3` | `Rule` | `Sudan List Decoding Radius` | `RS[n,k] decoded up to n - sqrt(2*(k-1)*n) errors with bivariate interpolation of (1,k-1)-degree <= sqrt(2*n*(k-1)), list size <= sqrt(2*n/(k-1)); useful only for rates R < 1/3` |
| 775 | `7c78097b` | `Rule` | `Guruswami-Sudan Radius Constants: radius tau = n - sqrt(n*(k-1)) - 1 as multiplicity m grows; for rate 1/2 the radius is 1 - sqrt(R) = 29.3 percent versus 25 percent unique, rate 1/4 gives 50 percent versus 37.5 percent; improvement over BM vanishes as R` | `1` |
| 776 | `7dfeb108` | `Rule` | `Koetter-Vardy Soft-Decision RS` | `reliability matrix converted into multiplicity matrix M by a greedy cost-proportional allocation with total cost sum m_ij*(m_ij+1)/2 = C; performance about 1 dB over hard-decision BM for RS(255,239), cost grows as C**3 factorisation and interpolation` |
| 777 | `b3511240` | `Rule` | `Chase Decoding` | `test patterns on the t least reliable positions (Chase-2 uses t = floor(d/2), 2**t trials of a bounded-distance decoder), pick the closest candidate; achieves near ML for short codes at cost 2**t decoder runs; Chase-Pyndiah for turbo product codes` |
| 778 | `fe12c8cc` | `Rule` | `Generalised Minimum Distance Decoding` | `Forney GMD erases the 0, 2, ..., d-1 least reliable symbols and runs an error-and-erasure decoder ceil(d/2) times, finding any codeword whose generalised distance to the received word is below d` |
| 779 | `54de0ad4` | `Rule` | `Ordered Statistics Decoding` | `sort positions by reliability, take the k most reliable independent positions as information set (Gaussian elimination O(n*k**2)), re-encode from test error patterns of weight <= i on that set; candidates sum_(j<=i) C(k,j); order i = ceil(d_min/4 - 1) is asymptotically ML (Fossorier-Lin), practical order 2 or 3 for k <= 128` |
| 780 | `5b97dc42` | `Rule` | `Ordered Statistics Decoding Variants` | `soft-decision stopping rules via the Hamming-distance criterion, probabilistic necessary conditions on the discrepancy (Fossorier), box-and-match algorithm lowering cost, segmented OSD; failure mode: dependent columns near the information-set boundary` |
| 781 | `12e5799a` | `Rule` | `List Viterbi and Reduced-State Decoding` | `list Viterbi returns the L best paths in O(L*2**K) time; M-algorithm and T-algorithm keep a fixed number of survivors with complexity O(M*2**k) and loss that vanishes as M exceeds 2**(K-1)` |
| 782 | `e5c9fc40` | `Rule` | `Sphere Decoding Cost` | `expected complexity of the Schnorr-Euchner sphere decoder is polynomial (about cubic) in dimension at high SNR and exponential at low SNR; initial radius via Babai point; failure mode: empty sphere (enlarge radius)` |
| 783 | `20afe1de` | `Rule` | `Algebraic Decoding Of Goppa Codes` | `Patterson algorithm for binary Goppa codes corrects t errors with 2*t+1 distance in O(n*t) after root finding; failure mode: g(x) not square-free (use separable Goppa codes)` |
| 784 | `8c771dd6` | `Rule` | `Bivariate Interpolation Fast Methods` | `Koetter interpolation, Lee-O'Sullivan Groebner-basis method, and Alekhnovich and Nielsen quasi-linear lattice-basis reduction; root finding of the interpolated polynomial by Roth-Ruckenstein` |


#### P07.C03 Belief Propagation and Message-Passing Approximations  (leaves 785..800, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 785 | `981e0a27` | `Rule` | `Normalised Min-Sum` | `L_c = alpha*prod sign(L_v)*min\|L_v\| with scaling alpha in (0.7, 0.9), typical 0.75 for (3,6) and 0.8 for irregular; recovers about 0.3 to 0.4 dB of the 0.5 dB loss of plain min-sum; derived by matching E[L_c] of sum-product on a Gaussian mixture` |
| 786 | `34623664` | `Rule` | `Offset Min-Sum` | `L_c = prod sign * max(min\|L_v\| - beta, 0), beta about 0.15 for L normalised to unit-variance LLR; hardware friendly (a subtraction), within 0.1 dB of BP for 5G LDPC at rate 1/2` |
| 787 | `13aa7196` | `Rule` | `Layered Schedule` | `process check rows in layers updating posterior LLRs immediately; halves iterations needed (about 2 times faster convergence) with identical per-iteration cost; memory O(E) check-to-variable messages` |
| 788 | `d84ab6de` | `Rule` | `Self-Corrected And Adaptive Min-Sum` | `erase variable-to-check messages that flip sign between iterations (self-correction), approximates BP-quality error floor at lower quantisation (4 bits); failure mode: erasure propagation at low SNR` |
| 789 | `5b122e50` | `Rule` | `Message Quantisation` | `4 to 6 bit messages with 2 bit fractional part lose under 0.1 dB on 5G LDPC; saturation of channel LLR at +-31 or +-7.5 sigma; clipping instead of wrap-around prevents sign errors` |
| 790 | `39c2ba8a` | `Rule` | `Gallager-B And Bit Flipping` | `hard-decision decoders: Gallager-B sends the majority value when at least b of the other dv-1 check messages agree, bit flipping flips variables with more unsatisfied than satisfied checks; O(E) per iteration; BSC thresholds of (3,6) Gallager A and B are of order 0.04 to 0.05` |
| 791 | `4cf71a68` | `Rule` | `Linear Programming Decoding` | `LP relaxation over the fundamental polytope of H (Feldman-Wainwright-Karger); has the ML-certificate property (integer solution = ML codeword); fractional pseudo-codewords cause failures with pseudo-weight w_p = (sum x_i)**2/sum x_i**2 on AWGN` |
| 792 | `80747b2f` | `Rule` | `ADMM LP Decoding` | `alternating direction method of multipliers with projection onto the parity polytope in O(dc*log dc); each iteration O(E*log dc); converges at rate O(1/T) in objective; compares to BP at error floor` |
| 793 | `09cde2e7` | `Rule` | `Damped Belief Propagation` | `replace message m by (1-gamma)*m_new + gamma*m_old with gamma about 0.2 to 0.5 to break oscillations on loopy graphs; extra memory O(E); failure mode: slow convergence near threshold` |
| 794 | `9f1ef9ab` | `Rule` | `Neural Belief Propagation` | `unroll T iterations with trainable edge weights (Nachmani) giving 0.3 to 0.7 dB gain on short BCH codes with 5 to 20 iterations; parameter count T*E; failure mode: weights overfit to SNR, train on a mixture of SNR points` |
| 795 | `d76195aa` | `Rule` | `Post-Processing Of BP` | `after BP failure run OSD of order 1 or 2 on BP posterior LLR (BP-OSD) or perform trapping-set backtracking; recovers the ML gap on short LDPC; also used for quantum LDPC decoding` |
| 796 | `33d43fd4` | `Rule` | `Density Evolution Approximations` | `Gaussian approximation tracks only the mean m (variance 2*m by consistency): m_v = m_ch + (dv-1)*m_c and m_c = phi**-1(1 - (1 - phi(m_v))**(dc-1)) with phi(x) = 1 - E[tanh(u/2)], u ~ N(x,2x); thresholds within about 0.02 dB of exact density evolution for regular codes` |
| 797 | `ed06238a` | `Rule` | `EXIT Chart Approximation` | `replace densities by mutual information I_A and I_E with J-function J(sigma) = 1 - integral exp(-(y-sigma**2/2)**2/(2*sigma**2))*log2(1+e**-y)/(sqrt(2*pi)*sigma) dy, closed-form approx J(sigma) ~ (1 - 2**(-0.3073*sigma**(2*0.8935)))**1.1064 (ten Brink)` |
| 798 | `a75ecfd8` | `Rule` | `Finite Length LDPC Error Floor Estimation` | `importance sampling in noise space (Richardson, Cole-Wesel), biased noise toward trapping sets gives floors down to 1e-12 with 1e4 to 1e6 samples; instanton search by iterative gradient on noise (Stepanov-Chertkov)` |
| 799 | `c598e47a` | `Rule` | `Bit Error Rate Monte Carlo Rule` | `to estimate BER with relative standard error 10 percent need about 100 observed bit errors (N = 100/BER samples); for a frame error 1e-9 use importance sampling or splitting` |
| 800 | `4979a9e5` | `Rule` | `Union Bound Tightening` | `replace the union bound by the tangential sphere bound (Poltyrev) or Gallager 1963 bound for rates above the cutoff rate where the union bound diverges; Shulman-Feder bound for ensemble spectrum shape` |


#### P07.C04 Polar And Turbo Decoding Approximations  (leaves 801..811, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 801 | `382da890` | `Rule` | `Polar SC Min-Sum Accuracy` | `f(a,b) = sign(a)*sign(b)*min(\|a\|,\|b\|) loses about 0.1 dB against exact tanh-form; with g(a,b,u) = (-1)**u*a + b exact; operations integer-friendly, 5 to 6 bit LLRs suffice` |
| 802 | `1956e5bc` | `Rule` | `Polar SC List Cost Law` | `time O(L*N*log N), memory O(L*N) with lazy copy trees, path metric PM_l = sum_i log(1 + exp(-(1-2*u_i)*LLR_i)) approximated by threshold on sign; list size L = 8 gives under 0.2 dB from ML at N = 1024, rate 1/2` |
| 803 | `e4accd99` | `Rule` | `CRC Aided List Decoding` | `CRC length c adds c bits of overhead but lets the list pick the correct path; c = 11 to 24 in NR; undetected list-error probability about L*2**(-c)` |
| 804 | `287cdd23` | `Rule` | `Fast Simplified SC` | `rate-0, rate-1, repetition and SPC node shortcuts (Sarkis) cut SC latency by 6 to 10 times without loss; hardware latency scales with number of distinct subtree types` |
| 805 | `3c5cbbd9` | `Rule` | `SC Flip And SC Stack` | `SC flip retries up to T times flipping the least reliable decision (SC-flip, T about 10), average complexity near SC at high SNR; SC stack uses a priority queue on path metrics, complexity near SC and performance of SCL for L large` |
| 806 | `42206f30` | `Rule` | `Polar BP Decoding` | `belief propagation on the factor graph of G_N with N*log2(N)/2 compute nodes and I iterations (about 20 to 100); lower latency than SC but 0.3 to 1 dB worse than SCL` |
| 807 | `bd243fbf` | `Rule` | `Polar Construction By Gaussian Approximation` | `track mean of LLR m_(2i) = phi**-1(1 - (1-phi(m_i))**2), m_(2i+1) = 2*m_i; ranks synthetic channels in O(N); mismatch with true Z ordering is about 0.1 dB` |
| 808 | `7f59a8f7` | `Rule` | `Partial Order Polar Construction` | `synthetic channel i is better than j if binary expansion of i dominates that of j (bitwise); a universal partial order reduces the reliability sort to comparing O(N) pairs; polarization weight w(i) = sum_k b_k*2**(k/4) is a universal approximation` |
| 809 | `976b9e70` | `Rule` | `Turbo Max-Log-MAP Scaling` | `scale extrinsic LLR by 0.7 to 0.75 per half iteration to remove the max-log-MAP over-optimism, recovering about 0.3 dB of the 0.5 dB loss; stopping when sign of extrinsic LLR changes in fewer than 1 percent of bits` |
| 810 | `2ad7ee6a` | `Rule` | `Sliding Window BCJR` | `windows of length W = 5 to 6 times K with warm-up (dummy backward recursion), memory O(W*2**(K-1)) instead of O(N*2**(K-1)); loss under 0.1 dB at W = 6*K` |
| 811 | `3899e522` | `Rule` | `Turbo Early Stopping` | `CRC check on hard decisions, or hard-decision-aided (HDA) criterion; average iterations drop from 8 to about 3 at BER 1e-5 with no loss; failure mode: false CRC pass at rate 2**-c` |


#### P07.C05 Lattice Reduction Heuristics  (leaves 812..823, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 812 | `2f4c0674` | `Rule` | `Geometric Series Assumption` | `after BKZ-beta reduction the Gram-Schmidt norms satisfy \|\|b_i*\|\| ~ \|\|b_1\|\|*alpha**(i-1) with alpha = delta_0**(-2*n/(n-1)) roughly; accurate for q-ary lattices up to a tail, simulators (Chen-Nguyen, BKZ simulator) refine it; failure mode: the last ~ beta indices deviate (HKZ shape)` |
| 813 | `4fdb2dfa` | `Rule` | `BKZ Cost Model` | `SVP calls in dimension beta per tour with a number of tours of order (n**2/beta**2)*log n; extreme-pruned enumeration core cost 2**(c*beta*log2(beta)) with c about 1/(2*e) = 0.184 asymptotically, sieving core-SVP 2**(0.292*beta) classical and 2**(0.265*beta) quantum` |
| 814 | `8d6ef43a` | `Rule` | `Root Hermite Factor Law` | `BKZ-beta reaches delta_0 ~ ((pi*beta)**(1/beta)*beta/(2*pi*e))**(1/(2*(beta-1))) (asymptotic heuristic, beta > 50); beta = 100 gives about 1.0093, beta = 200 about 1.0063 (machine-evaluated)` |
| 815 | `a429740d` | `Rule` | `LLL Practical Behaviour` | `Hermite factor about 1.0219**n in practice (versus 1.1547**n worst case), runtime far below O(n**4*log B) on random bases; floating-point LLL (L2, Nguyen-Stehle) O(n**5*(n+log B)*log B) bit operations with guaranteed termination` |
| 816 | `ddb793cf` | `Rule` | `Deep Insertion And Progressive BKZ` | `deep-insertion LLL (Schnorr-Euchner) and progressive BKZ (increase beta over tours) give 2 to 100 times faster approach to target quality than fixed-beta BKZ; failure mode: stagnation when beta below the secure hardness floor` |
| 817 | `b03a08d3` | `Rule` | `Sieving Heuristics` | `Gauss sieve, NV sieve, BDGL with locality sensitive filtering: time and memory 2**(0.292*n+o(n)) and 2**(0.2075*n+o(n)); G6K practical sieve solves SVP dimension about 150 and SVP challenge records dimension 180` |
| 818 | `0eac8137` | `Rule` | `Enumeration With Pruning` | `extreme pruning with radius bounds R_i = sqrt(i/n)-type linear or optimised functions reduces cost by 2**(n/4) at success probability p, rerandomise basis 1/p times; pruning gain trades with success probability` |
| 819 | `5341a97f` | `Rule` | `uSVP Success Condition` | `primal attack on LWE (n,q,sigma, m samples) embedded lattice dimension d = n+m+1 succeeds when sqrt(beta/d)*\|\|e\|\| <= delta_0**(2*beta-d-1)*det**(1/d) with det = q**m (Alkim-Ducas-Poeppelmann-Schwabe form)` |
| 820 | `f34b0a26` | `Rule` | `LWE Estimator Strategy` | `security level of a parameter set is estimated as the minimum over primal, dual, hybrid and BDD attacks of the core-SVP bit cost 0.292*beta (classical); NIST categories correspond to AES-128/192/256 key search (levels 1,3,5) and SHA collision (2,4)` |
| 821 | `85939cfb` | `Rule` | `Dual Lattice Attack Distinguisher` | `a short dual vector w gives distinguishing advantage about exp(-2*pi**2*tau**2) with tau = sigma*\|\|w\|\|/q and needs about 1/advantage**2 samples; improved by FFT over part of the secret (Guo-Johansson, MATZOV 2022)` |
| 822 | `9bed59f5` | `Rule` | `Voronoi Cell And CVP Preprocessing` | `after preprocessing with exponential time and memory CVP can be solved in 2**(O(n)) polynomial per query, only theoretical for n > 100` |
| 823 | `a23d7b7e` | `Rule` | `LLL Output Diagnostics` | `check orthogonality defect prod \|\|b_i\|\|/det, Gram-Schmidt profile log \|\|b_i*\|\| versus i (slope = -2*log delta_0 nearly linear), size-reduction (\|mu_ij\| <= 1/2), Lovasz condition delta*\|\|b_(i-1)*\|\|**2 <= \|\|b_i*\|\|**2 + mu**2*\|\|b_(i-1)*\|\|**2` |


#### P07.C06 Statistical Tests Of Generators And Sequences  (leaves 824..839, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 824 | `d6434ea8` | `Rule` | `NIST SP 800-22 Battery` | `15 tests (frequency, block frequency, runs, longest run of ones, binary matrix rank, DFT spectral, non-overlapping and overlapping template, Maurer universal, linear complexity, serial, approximate entropy, cumulative sums, random excursions, random excursions variant); significance level alpha = 0.01, a sample of m sequences passes if the proportion lies within p +- 3*sqrt(p*(1-p)/m) with p = 1 - alpha, and the P-values are uniform by a chi-square test with 10 bins` |
| 825 | `00a71de6` | `Rule` | `Frequency Test Statistics` | `monobit S_n/sqrt(n) with S_n = sum (2*b_i - 1), P-value erfc(\|S_n\|/sqrt(2*n)); needs n >= 100 bits; failure of balanced-but-correlated sources is invisible` |
| 826 | `8f351baf` | `Rule` | `Runs Test` | `number of runs V_n has expectation about 2*n*pi*(1-pi) with pi the ones fraction; requires a prior frequency pass \|pi - 1/2\| < 2/sqrt(n); P-value erfc(\|V_n - 2*n*pi*(1-pi)\|/(2*sqrt(2*n)*pi*(1-pi)))` |
| 827 | `cfeb6a13` | `Rule` | `Binary Matrix Rank Test` | `32 x 32 binary matrices have rank 32 with probability 0.2888, rank 31 with 0.5776, rank <= 30 with 0.1336 (machine-checked from the rank-distribution formula); chi-square with 2 degrees of freedom; fails linear-feedback generators of small state (for example Mersenne Twister variants, GFSR)` |
| 828 | `99d02615` | `Rule` | `Spectral DFT Test` | `peaks of the DFT of the +-1 sequence exceeding T = sqrt(ln(1/0.05)*n) should number 0.95*n/2 +- sqrt(n*0.95*0.05/4); detects periodic features; threshold T = 39.16 for n = 512 (machine-checked)` |
| 829 | `66e5bb4c` | `Rule` | `Linear Complexity Test` | `Berlekamp-Massey on blocks of length M (500 to 5000) with expected linear complexity M/2 + (9 + (-1)**(M+1))/36 - (M/3 + 2/9)/2**M; LFSR and Mersenne Twister fail while passing most other tests` |
| 830 | `1052747c` | `Rule` | `Maurer Universal Test` | `average log2 of distances between repeated L-bit blocks, expected value tabulated (L = 6: 5.2177052, L = 7: 6.1962507), relates to entropy and compressibility` |
| 831 | `ce11483e` | `Rule` | `Serial And Approximate Entropy Tests` | `psi**2_m statistic over overlapping m-bit patterns with chi-square on 2**m - 1 and 2**(m-1) degrees; choose m < floor(log2(n)) - 2` |
| 832 | `0d79df7c` | `Rule` | `TestU01 Batteries` | `SmallCrush (10 tests, 15 statistics), Crush (96 tests, 144 statistics), BigCrush (106 tests, 160 statistics); P-values outside [1e-10, 1 - 1e-10] are clear failures and below 1e-4 suspicious; xoshiro256**, PCG64 and ChaCha20 pass BigCrush, Mersenne Twister fails linear-complexity and matrix-rank tests` |
| 833 | `9d776369` | `Rule` | `Dieharder And PractRand` | `dieharder 100+ tests (including the Diehard birthday spacings, parking lot, 3D spheres, craps) with weak at 0.005 and fail at 1e-6; PractRand doubles the sample size and reports at exponentially growing sizes up to terabytes, detecting weak generators by small-state structure` |
| 834 | `d985eb84` | `Rule` | `Entropy Estimation NIST SP 800-90B` | `min-entropy per sample estimators (most common value, collision, Markov, compression, t-tuple, longest repeated substring, LZ78Y, multi-MCW, lag, multi-MMC, LZ78Y predictors) take the minimum; IID track vs non-IID track; health tests repetition-count cutoff 1 + ceil(20/H) and adaptive proportion` |
| 835 | `06c83b12` | `Rule` | `Birthday Spacings And Collision Tests` | `expected collisions n**2/(2*k) for n points in k cells; spacings of sorted points have exponential law; detects linear generators with lattice structure (LCG) and lagged Fibonacci` |
| 836 | `8f96bb32` | `Rule` | `Spectral Test For LCG` | `successive tuples of an LCG lie on at most (m*d!)**(1/d) hyperplanes in dimension d; the spectral test measures the distance between hyperplanes nu_d, computed by lattice reduction; good multipliers have nu_d near theoretical bound for d = 2..8 (Knuth); RANDU fails (15 planes in 3D)` |
| 837 | `e508fc27` | `Rule` | `Multiple Testing Correction` | `with T tests at level alpha the family-wise error is 1 - (1-alpha)**T; use Bonferroni alpha/T or Holm, or a second-level uniformity test on P-values (KS or chi-square), and rerun suspicious P-values on fresh data rather than adjusting` |
| 838 | `72d1e362` | `Rule` | `Test Power Limits` | `no finite battery proves randomness; a cryptographic PRG that fails no efficient test is by definition secure; statistical tests detect only deviations of a magnitude detectable at the sample size n (effect eps needs n about 1/eps**2)` |
| 839 | `57574097` | `Rule` | `Min-Entropy Lower Bound From Samples` | `for a source with N samples and most common value frequency p_hat, upper confidence bound p_u = p_hat + 2.576*sqrt(p_hat*(1-p_hat)/(N-1)), H_min >= -log2(p_u)` |


#### P07.C07 Certification, Error Control And Parameter Validation  (leaves 840..850, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 840 | `726f54bf` | `Rule` | `Code Parameter Certification` | `min distance of a linear code verified by enumerating codewords of weight < d via the Brouwer-Zimmermann algorithm in O(sum_(w<d) C(n,w)) information-set sweeps, or by proving a lower bound with BCH, HT, Roos or the Griesmer bound; upper bounds by exhibiting a low weight word` |
| 841 | `57842fbf` | `Rule` | `Weight Enumerator Certification` | `verify that computed enumerator satisfies the MacWilliams identity with an independently computed dual enumerator, A_0 = 1, sum A_i = q**k, integrality and nonnegativity of B_j (used in the machine checks of this catalog)` |
| 842 | `ed1a0d25` | `Rule` | `Bound Table Cross Check` | `compare Hamming, Plotkin, Johnson, Elias, Delsarte LP, and Schrijver SDP bounds against Brouwer and Grassl tables; tables of best known codes carry upper and lower bounds that may differ by up to a few units` |
| 843 | `4cfa7462` | `Rule` | `Elliptic Curve Parameter Validation` | `check p prime, curve nonsingular, #E = h*r with r prime and cofactor small, embedding degree k large (r does not divide q**i - 1 for i <= 20), not anomalous (#E != p), twist order also near-prime, generator order r, rigidity (verifiable randomness or clear derivation); SafeCurves criteria` |
| 844 | `1c394d26` | `Rule` | `Point Validation` | `check y**2 = x**3 + a*x + b, 0 < x,y < p, and r*P = infinity (or cofactor clearing) before scalar multiplication; failure mode: invalid-curve and small-subgroup attacks` |
| 845 | `eac7024e` | `Rule` | `Constant-Time And Side-Channel Cost Law` | `constant-time ladder makes cost independent of the secret: 2 log2(k) (double and add) operations; randomised projective coordinates and scalar blinding add under 5 percent` |
| 846 | `00306147` | `Rule` | `Primality And Safe Prime Certificates` | `prime moduli of cryptographic size are certified with Miller-Rabin rounds for probable primality and ECPP/Pocklington for proofs (algorithms in M05); safe prime test requires both p and (p-1)/2 prime` |
| 847 | `1948269e` | `Rule` | `Parameter Security Margin Rule` | `select parameters with security estimate at least the claimed level plus margin of 10 to 20 bits against future algorithmic improvements, since lattice and code estimates drop by about 2 to 8 bits per paper cycle` |
| 848 | `c21071e3` | `Rule` | `Randomness Source Health Checks` | `continuous tests (repetition count, adaptive proportion) and startup test on a noise source; DRBGs (CTR_DRBG, HMAC_DRBG, Hash_DRBG per SP 800-90A) reseed after at most 2**48 requests; entropy input at least the security strength` |
| 849 | `b8d3bbef` | `Rule` | `Error Control For Simulation Studies` | `report Wilson or Clopper-Pearson interval for observed frame error counts (zero errors in N frames gives 95 percent upper bound 3/N), fix SNR grid, seed, and decoder parameters; compare codes at equal complexity` |
| 850 | `8fa60e3b` | `Rule` | `Pointer To Sibling Catalogs` | `finite-field arithmetic and field tables in discrete algebraic structures (M10), number-theoretic algorithms behind RSA, DH and ECC point counting in discrete number theory (M05), LFSR polynomial tables in Boolean algebra (M06) and M10, graph-based decoding structure (Tanner graphs, expanders) in graph theory, trellis automata in automata catalogs, weight enumerator combinatorics in combinatorics` |


#### P07.C08 Fallback Numerical Tables  (leaves 851..908, 58 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Decoding radius as fraction of n: unique (1-R)/2 versus Guruswami-Sudan 1 - sqrt(R) for Reed-Solomon rate R** | |
| 851 | `1195ea99` | `Row` | `R=0.05` | `unique 0.4750, list (GS) 0.7764, Sudan 1-sqrt(2R) 0.6838` |
| 852 | `1a98375b` | `Row` | `R=0.10` | `unique 0.4500, list (GS) 0.6838, Sudan 1-sqrt(2R) 0.5528` |
| 853 | `889095c0` | `Row` | `R=0.20` | `unique 0.4000, list (GS) 0.5528, Sudan 1-sqrt(2R) 0.3675` |
| 854 | `0e93a749` | `Row` | `R=0.30` | `unique 0.3500, list (GS) 0.4523, Sudan 1-sqrt(2R) 0.2254` |
| 855 | `8c9fa696` | `Row` | `R=0.40` | `unique 0.3000, list (GS) 0.3675, Sudan 1-sqrt(2R) 0.1056` |
| 856 | `92a1ee9f` | `Row` | `R=0.50` | `unique 0.2500, list (GS) 0.2929, Sudan 1-sqrt(2R) below unique` |
| 857 | `209a7f64` | `Row` | `R=0.60` | `unique 0.2000, list (GS) 0.2254, Sudan 1-sqrt(2R) below unique` |
| 858 | `a69d90ed` | `Row` | `R=0.70` | `unique 0.1500, list (GS) 0.1633, Sudan 1-sqrt(2R) below unique` |
| 859 | `24a9903a` | `Row` | `R=0.80` | `unique 0.1000, list (GS) 0.1056, Sudan 1-sqrt(2R) below unique` |
| 860 | `8aac6f63` | `Row` | `R=0.90` | `unique 0.0500, list (GS) 0.0513, Sudan 1-sqrt(2R) below unique` |
| 861 | `8dac741c` | `Row` | `R=0.95` | `unique 0.0250, list (GS) 0.0253, Sudan 1-sqrt(2R) below unique` |
| | | | **Ordered statistics decoding: number of test patterns sum_(j=0..i) C(k,j)** | |
| 862 | `82b6d0c6` | `Row` | `k=64, order 1` | `65` |
| 863 | `81b6cf33` | `Row` | `k=64, order 2` | `2081` |
| 864 | `80b6cda0` | `Row` | `k=64, order 3` | `43745` |
| 865 | `87b6d8a5` | `Row` | `k=64, order 4` | `679121` |
| 866 | `ed4ba1c5` | `Row` | `k=128, order 1` | `129` |
| 867 | `ea4b9d0c` | `Row` | `k=128, order 2` | `8257` |
| 868 | `eb4b9e9f` | `Row` | `k=128, order 3` | `349633` |
| 869 | `e84b99e6` | `Row` | `k=128, order 4` | `11017633` |
| | | | **Polar SC encoder and decoder operation count N*log2(N)/2 per frame** | |
| 870 | `64564126` | `Row` | `N=64` | `192 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 1536` |
| 871 | `dad0de0d` | `Row` | `N=128` | `448 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 3584` |
| 872 | `ba67a719` | `Row` | `N=256` | `1024 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 8192` |
| 873 | `1b38adec` | `Row` | `N=512` | `2304 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 18432` |
| 874 | `8a2a915b` | `Row` | `N=1024` | `5120 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 40960` |
| 875 | `7b06f03a` | `Row` | `N=2048` | `11264 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 90112` |
| 876 | `8596b9d7` | `Row` | `N=4096` | `24576 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 196608` |
| 877 | `dd063aa0` | `Row` | `N=8192` | `53248 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 425984` |
| 878 | `bf48891c` | `Row` | `N=16384` | `114688 butterfly operations (encoder XORs; SC LLR updates about 2x), SCL with L=8 about 917504` |
| | | | **BKZ block size versus classical and quantum core-SVP bit cost 0.292*beta and 0.265*beta** | |
| 879 | `d6c3b23f` | `Row` | `beta=300` | `classical 87.6 bits, quantum 79.5 bits` |
| 880 | `d8b6e972` | `Row` | `beta=350` | `classical 102.2 bits, quantum 92.8 bits` |
| 881 | `1a0f985e` | `Row` | `beta=400` | `classical 116.8 bits, quantum 106.0 bits` |
| 882 | `8807f6c3` | `Row` | `beta=450` | `classical 131.4 bits, quantum 119.2 bits` |
| 883 | `f857e3c9` | `Row` | `beta=500` | `classical 146.0 bits, quantum 132.5 bits` |
| 884 | `0a5ebbe4` | `Row` | `beta=550` | `classical 160.6 bits, quantum 145.8 bits` |
| 885 | `3ba3c9e8` | `Row` | `beta=600` | `classical 175.2 bits, quantum 159.0 bits` |
| 886 | `b9afc935` | `Row` | `beta=650` | `classical 189.8 bits, quantum 172.2 bits` |
| | | | **Root Hermite factor delta_0 as function of beta (asymptotic heuristic)** | |
| 887 | `21344e83` | `Row` | `beta=50` | `delta_0 = 1.01206` |
| 888 | `af2cdf48` | `Row` | `beta=60` | `delta_0 = 1.01145` |
| 889 | `a3284f36` | `Row` | `beta=80` | `delta_0 = 1.01026` |
| 890 | `b3f24c35` | `Row` | `beta=100` | `delta_0 = 1.00926` |
| 891 | `35e64ce8` | `Row` | `beta=150` | `delta_0 = 1.00746` |
| 892 | `76ef49f4` | `Row` | `beta=200` | `delta_0 = 1.00628` |
| 893 | `d6c3b23f` | `Row` | `beta=300` | `delta_0 = 1.00484` |
| 894 | `1a0f985e` | `Row` | `beta=400` | `delta_0 = 1.00398` |
| | | | **Binary Hamming ball volume V(23,t) (Golay sphere packing)** | |
| 895 | `729e463e` | `Row` | `t=0` | `1` |
| 896 | `739e47d1` | `Row` | `t=1` | `24` |
| 897 | `709e4318` | `Row` | `t=2` | `277` |
| 898 | `719e44ab` | `Row` | `t=3` | `2048` |
| 899 | `769e4c8a` | `Row` | `t=4` | `10903` |
| 900 | `779e4e1d` | `Row` | `t=5` | `44552` |
| | | | **Frames needed to observe 100 frame errors (BER Monte Carlo rule)** | |
| 901 | `bcf0b338` | `Row` | `FER=1e-2` | `about 10000 frames for 10 percent relative standard error` |
| 902 | `bdf0b4cb` | `Row` | `FER=1e-3` | `about 100000 frames for 10 percent relative standard error` |
| 903 | `c2f0bcaa` | `Row` | `FER=1e-4` | `about 1000000 frames for 10 percent relative standard error` |
| 904 | `c3f0be3d` | `Row` | `FER=1e-5` | `about 10000000 frames for 10 percent relative standard error` |
| 905 | `c0f0b984` | `Row` | `FER=1e-6` | `about 100000000 frames for 10 percent relative standard error` |
| 906 | `c1f0bb17` | `Row` | `FER=1e-7` | `about 1000000000 frames for 10 percent relative standard error` |
| 907 | `b6f0a9c6` | `Row` | `FER=1e-8` | `about 10000000000 frames for 10 percent relative standard error` |
| 908 | `b7f0ab59` | `Row` | `FER=1e-9` | `about 100000000000 frames for 10 percent relative standard error` |


# 17. REGENERATION
Rebuild `.vcoding` from `coding-theory-and-cryptography-math.md` whenever the embedded SHA-256 (§16.3) changes.
