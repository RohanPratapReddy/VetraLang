# PARTIAL-FRACTION SHADOW TREE (`PST`) — AST-ALIGNED RATIONAL-FUNCTION DETECTION, DENOMINATOR FACTORISATION, DECOMPOSITION PLANNING, REGEX-DRIVEN RULE MATCHING & ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Partial-Fraction Shadow Tree (PST)**. It is the algebraic analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST") and a sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST"), the Limit Shadow Tree ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md)) and the Residue Shadow Tree ([`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), "RST"). It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`PstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a rational function can be **decomposed, factored, cancelled, integrated term-wise, inverse-transformed, expanded as a generating function, or evaluated as a pole-residue model**, **matches** each node against the **Partial Fraction Tree** rule catalog ([`partial-fraction-tree-container.md`](./partial-fraction-tree-container.md), which indexes all 828 entries of [`partial-fractions.md`](./partial-fractions.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a method ladder (table lookup, linearity, normalisation and Euclidean division, denominator factorisation over the requested field, Heaviside cover-up, derivative / Taylor-shift formula, Bezout / Chinese-remainder splitting, undetermined coefficients, Hermite-Ostrogradsky reduction with the Rothstein-Trager log part, domain forms for Laplace / Z / Fourier / generating functions, Leinartas multivariate reduction, finite-field and integer splitting, certified numeric roots) and produces **decomposition plans** whose every result carries **the field it holds over, an exactness flag, a uniqueness statement, the parameter conditions under which it holds** and a **verification stamp** (exact recombination, or randomized point evaluation with a stated error bound).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `partial-fractions.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (exact `Fraction` arithmetic for identities, Simpson and finite differences for the analytic checks); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route-class column of section 5.4 (`DL`, `RL`, `QD`, ...) is a **group-level binding** derived from the catalog's own chapter and group titles, not a semantic proof. Soundness never rests on it: every decomposition is verified by exact recombination or a bounded-error point test (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 982 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `7e4297d7d6b3...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::advmath` and `$std::math`. Somewhere a **partial-fraction expansion** (`apart(f, x)`), a **denominator factorisation**, a **pole-residue model** of a transfer function, an **antiderivative or definite integral of a rational function**, an **inverse Laplace / Z / Fourier transform of a rational transform**, a **generating-function coefficient** or **linear recurrence closed form**, or a **resolvent decomposition** is requested (**PENDING CONVENTION**: the request spellings `apart`, `$pf`, `factor_den`, `residues_of`, `pf_terms` are not yet in the convention documents; the PST treats those call names, `$eval("apart(...)")` and the catalog's own `partial fractions of ...` / `L**(-1){...}` / `Z**(-1){...}` / `integral ... dx` text as request heads, see section 6.7). Evaluating that dynamically (factor the denominator, solve a linear system, simplify, at every call) costs run time and can silently return a **wrong decomposition for the wrong field** (a quadratic left unsplit that a complex request needs split, an irreducible quartic mis-split over `R`), a **numerically catastrophic** one (clustered poles give residues of size `1/eps^k` that cancel), or one that is **silently invalid** for special parameter values (`a = b`). A **compile-time shadow tree** does the rational detection, factorisation and method search *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a typed term list with its conditions.

The defining differences from differentiation, integration and residue calculus:

1. **The answer is a structure, not a number.** A decomposition is a typed list of terms (polynomial part, simple, repeated, quadratic, root-sum). Correctness is an **exact identity in `K(x)`**: the PST verifies by *recombination* (`sum terms * cofactors == P` in `K[x]`), which is stronger than the numeric spot checks of the analytic engines; the randomized point test is a size-bounded fallback with a stated error bound (8.4).
2. **The field is part of the question.** `1/(x**2 + 1)` is atomic over `Q` and `R` and splits over `C`; `1/(x**4 + 1)` is atomic over `Q`, splits into two quadratics over `R` and four lines over `C`. The PST **states the field of every result** and the exact set of fields it can decide (7.3); it never claims irreducibility it did not prove (`FacCompleteness`).
3. **Existence and uniqueness are theorems** (catalog: *Existence & Uniqueness*, *Partial Fraction Theorem over a Field K*): for a fixed factorisation and the degree bound `deg A_ij < deg Q_i` the decomposition is unique. That makes decompositions **canonical cache keys**, makes **linearity merge-by-pole** sound (the decomposition of a sum is the merged decomposition of the summands), and makes verification a pure identity test.
4. **Parameters change the pole structure.** `1/((x - a)(x - b))` has coefficients `1/(a - b)` that blow up at `a = b` and merge into a double pole (catalog: *Parametric limit and confluence*). The PST computes the **parameter locus** where the structure changes and plans **one branch per structural case** (7.11).
5. **A decomposition can be the wrong thing to evaluate.** Catalog P07.C01 (*Residue Conditioning*, *Cancellation in Evaluation*, *Stable Conversion Strategy*): for clustered poles the pole-residue sum loses `~ kappa` digits. The planner may decompose for *analysis* (poles, stability, inverse transform) yet emit the **factored / Horner / barycentric** form for *evaluation* (9.4).

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong decomposition, never an unstated field** | every result is stamped by exact recombination (or a bounded-error point test) before publish; field, exactness, uniqueness and parameter conditions travel with it (8) |
| 2 | **Fast** | exact `O(1)` perfect-hash lookup first (catalog rows by canonical key, then by *shape key*); regex only for fusion/family/text patterns; ladder ordered by cost with a degree-aware cost model (6, 7, 9) |
| 3 | **Honest about the boundary** | `FacCompleteness` is decided (`Irreducible`, `SquareFreeOnly`, `CoprimeBlocks`, `Numeric`) or `Undecided`; undecided never becomes "irreducible" (7.3, 7.4) |
| 4 | **Low compute** | hash-consed CSE of polynomials, factorisation cache keyed by canonical `Q`, merge-by-pole linearity instead of common-denominator expansion, shared subproduct trees (9) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every rational-function-requesting construct class in 5.1 is handled; every one of the 28 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16051..E16058`; budgets on every search loop (degree, coefficient bits, root-iteration, linear-system size) (7.1) |
| 8 | **Deterministic** | node numbering from AST ids, term order a pure function of the field-specific root order, deterministic PRNG seeds for point tests, no completion-order dependence (12.6) |

## 1.3 Where the PST sits

New compile phase **5.10 "Partial-Fraction Shadow"** (**PENDING CONVENTION**: phase number proposed; the GST occupies 5.5, the IST 5.6, the LST 5.7, the series engine 5.8, the RST 5.9; the allocation table gives each engine a distinct phase) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** and runs again after monomorphization for generic functions (one PST per instantiation, like VIR). It **needs** the derivative GST (derivative-form residues for repeated poles with symbolic cofactors), the factor/expand and solve catalogs of `math/algebra` ([`factor-expand.md`](../algebra/factor-expand/factor-expand.md), [`solve.md`](../algebra/solve/solve.md)) as primitive providers, the eigen/matrix catalogs for resolvents ([`eigen.md`](../linear-algebra/eigen/eigen.md)), and the limits engine (confluence limits, order tests). It is **needed by** the IST (rational integrands, rung 9), the Laplace / Z / Fourier / Mellin engines (inverse transforms of rational transforms), the residue engine (principal parts and pole lists of rational functions, 10.2), the series and sequences engines (coefficient extraction and recurrence closed forms from rational generating functions) and the functional-approximation tree (pole-residue form of Pade / AAA / vector-fitting models).

| # | Phase (compilation-engine section 1.4) | PST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types (exact vs `f64` coefficients), constants, `$const` values, `$param` ranges |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read by an analyzed function) |
| 5.5 / 5.6 / 5.7 / 5.9 | GST / IST / LST / RST | peers: derivative hand-offs; the IST and RST ask for decompositions |
| **5.10** | **Partial-Fraction Shadow (this spec)** | **detect rational functions, factor, match rules, plan decompositions, branch on parameters, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key PST per instantiation |
| 7 | VIR construction | consumes the plan: emits the `pf.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on emitted term evaluators and recurrences |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `PF_*` ops, vectorized residue/term evaluators (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    PST["Partial-Fraction Shadow Tree<br/>(SoA, same ids)"]
    PT["Partial Fraction Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + shape + text)"]
    LAD["Method ladder<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / IST / RST / transforms / series / limits / func-approx"]
    PLAN["PfPlan<br/>(term list + field + conditions + stamp, or recurrence / evaluator)"]
    VIR["VIR pf.* / Tier-1..3 JIT"]

    SRC --> AST --> PST
    PT <--> PST
    RX <--> PST
    PST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "PST" adds on top of existing pieces

| Existing piece | What it already provides | What the PST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel annotation tree (rational class, degree pair, field, request kind, factor tree) |
| Partial Fraction Tree (`partial-fraction-tree-container.md`) | rule lookup by head/shape, rule programs, `Heaviside`/`Hermite` emitters | the **traversal that detects every rational sub-expression and asks the right question for it**, the field ladder, the factorisation ladder, parameter branching, method choice by cost, verification, cross-engine hand-offs |
| IST | integrand classes, rational hand-off (its 10.2) | the **implementation side** of that hand-off: Hermite reduction, log-part data, term list in real or complex form |
| RST | pole lists by regex classification | exact pole lists with multiplicities over the stated field, principal parts and residues as exact objects (`RootSum` when poles are not expressible) |
| Transform engines | inverse-transform tables | the decomposition they table-look-up, with ROC-aware pole sides and the polynomial (delta / shift) part |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **function-shape automaton**, the **shape-key shard** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **PST** | Partial-Fraction Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *analyzed-function* node |
| **Request** | A node asking for a rational-function result: kind (`Decompose`, `Normalize`, `Factor`, `SquareFree`, `Residues`, `PrincipalParts`, `Hermite`, `IntegrateTerms`, `InvLaplace`, `InvZ`, `InvFourier`, `GenFunCoeff`, `Recurrence`, `Resolvent`, `Multivariate`, `Verify`, ...), main variable, field, wish, tolerance |
| **Analyzed region** | The sub-DAG below a request whose nodes are rational in the main variable (class `R` and its sub-classes); only these nodes get a `PstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `Z/C/A/Q/Pn/R/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `1/((x - a)*(x - b))`, `1/(x**4 - a**4)`, `Q'/Q`, `x**n/(x - a)`) as one catalog leaf or rule instance |
| **Shape key** | A canonical signature `(num_degree, sorted [(factor_kind, multiplicity)])` of a rational function; catalog rows are indexed by it so a *parametric* row can be tried before any algebra runs (6.4) |
| **Factor tree (`FactorTree`)** | The denominator structure: list of `FactorEntry (poly, multiplicity, irreducibility status, roots)` plus the field it holds over and a completeness flag |
| **Term list** | The decomposition result: polynomial part + `PfTerm`s ordered by the deterministic root order (3, 8.3) |
| **Field decision** | The exact statement of what was decided over which field (`FacCompleteness`, 7.3) |
| **Parameter locus** | The set of `$param` values where the pole structure changes (discriminant, leading coefficient, resultant of numerator and denominator vanish) (7.11) |
| **Branch** | One structural case of a parametric plan (`generic`, `a = b`, `Delta < 0`, ...) with its own term list and conditions |
| **Method ladder** | Fixed cost-ordered list of decomposition methods (7.1); each rung returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Stamp (`PfStamp`)** | Verification evidence: `Recombined`, `PointChecked`, `ModularChecked`, `BallChecked`, `Tabulated`, `InvariantChecked`, `Unverified` (8.4) |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `PST` annotation arrays, (2) `FunctionPfSummary`, (3) one `PfPlan` per request, (4) emitted code (VIR / bytecode / term evaluators / recurrence kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: PfReqKind : u8 {
    None = 0, Decompose = 1, Normalize = 2, Factor = 3, SquareFree = 4, Residues = 5, PrincipalParts = 6, Hermite = 7,
    IntegrateTerms = 8, InvLaplace = 9, InvZ = 10, InvFourier = 11, GenFunCoeff = 12, Recurrence = 13, Resolvent = 14,
    Multivariate = 15, Verify = 16, PoleResidueModel = 17,      # transfer function / Pade / AAA output in pole-residue form
    MittagLeffler = 18          # recognized and routed to table-only handling, section 7.10
}

$enum: PfField : u8 {          # values 0 and 1 keep the IST/RST dialect: 0 real form, 1 complex
    Real = 0, Complex = 1, Rational = 2, FiniteField = 3, Integer = 4, NumberField = 5, ParamField = 6, Laurent = 7, Auto = 255
}

$enum: PfNodeKind : u8 {
    Constant = 0,        # no dependence on the main variable: factors out
    Polynomial = 1,      # polynomial in the main variable
    Rational = 2,        # P/Q, both polynomial in the main variable over the inferred field
    RationalGen = 3,     # rational in a declared transcendental generator u (u = exp(c*x), u = z**(-1)); x itself is not rational
    Parameter = 4,       # varies with a $param field or requested parameter, not with the main variable
    Discrete = 5,        # integer / index: summation or coefficient path
    Matrix = 6,          # matrix-valued rational (resolvent)
    Multivar = 7,        # rational in more than one variable (Leinartas path)
    NonRational = 8,     # sin, ln, sqrt of a variable expression, abs, piecewise: not decomposable
    Opaque = 9           # foreign / unknown callee without summary
}

$enum: FacCompleteness : u8 {  # what the factor tree proves, per field (7.3)
    Irreducible = 0,       # every block is proved irreducible over the field
    SquareFreeOnly = 1,    # blocks are squarefree and pairwise coprime, irreducibility not claimed
    CoprimeBlocks = 2,     # blocks are pairwise coprime (gcd-free basis), squarefreeness inside blocks not claimed
    NumericRoots = 3,      # roots from certified numeric isolation (inexact input or budget fallback)
    Undecided = 4
}

$enum: PfTechnique : u8 {      # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Normalize = 2, Divide = 3, Factor = 4, CoverUp = 5, ResidueDeriv = 6, BezoutCrt = 7,
    Undetermined = 8, Hermite = 9, LogPart = 10, RealForm = 11, DomainForm = 12, Leinartas = 13, FiniteField = 14,
    NumericRoots = 15, Interpolation = 16, Barycentric = 17, None = 255
}

$enum: TermKind : u8 {         # values 0..2 are identical to the IST dialect of PfTerm (10.1)
    Linear = 0,            # A/(x - r)**k
    Quad = 1,              # (B*x + C)/(x**2 + p*x + q)**k, p**2 - 4*q < 0 over the field
    Poly = 2,              # polynomial part (coefficient list)
    IrredDeg = 3,          # N(x)/q(x)**k, q irreducible of degree >= 3 over Q or F_q, deg N < deg q
    RootSum = 4,           # sum over the roots r of an irreducible q: A(r)/(x - r)**k  (exact, no explicit roots)
    Cluster = 5,           # numeric block: N(x)/(cluster polynomial)**k kept unsplit (block partial fractions)
    MatrixCoeff = 6,       # matrix coefficient A_ij of a resolvent term
    LaurentPrincipal = 7,  # principal part at a pole in a Laurent ring
    MultiVar = 8           # Leinartas term: numerator / product of independent denominator factors
}

$enum: Exactness : u8 { Exact = 0, ExactAlgebraic = 1, CertifiedBall = 2, Numeric = 3 }   # lattice Exact < ExactAlgebraic < CertifiedBall < Numeric; never upgraded downstream
$enum: UniqueKind : u8 { Unique = 0, RelativeToFactors = 1, NotUnique = 2 }                # Unique: irreducible factors + degree bound; RelativeToFactors: unique for the stated coprime blocks only
$enum: PfStampKind : u8 { Unverified = 0, Tabulated = 1, Recombined = 2, PointChecked = 3, ModularChecked = 4, BallChecked = 5, InvariantChecked = 6, TailChecked = 7 }
$enum: PfDomainForm : u8 { Plain = 0, SDomain = 1, ZDomain = 2, ZInvDomain = 3, WDomain = 4, GenFun = 5 }   # s-domain / X(z)/z / z**(-1) / Fourier omega / ordinary generating function
$enum: ParamRel : u8 { NonZero = 0, Zero = 1, Positive = 2, Negative = 3, NonNegative = 4 }
$enum: PfWish : u8 { Symbolic = 0, Value = 1, Both = 2 }
$enum: RootStatus : u8 { Exact = 0, Isolated = 1, Ball = 2, Cluster = 3 }

$enum: PfFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Improper = 16, Cancelled = 32, FromText = 64, Even = 128, Odd = 256,
    RealCoeff = 512, Squarefree = 1024, HasRepeated = 2048, OnPoleBoundary = 4096, Reserved = 32768
}

$enum: PfMatchSource : u8 { None = 0, PhfExact = 1, ShapeKey = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7, Handoff = 8, Numeric = 9 }

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: PstNodeHot {
    u32 rule;            # Partial Fraction Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # PfNodeKind
    u8  match_source;    # PfMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # PfFlag bitset
    u8  technique;       # PfTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: PstDegInfo { u16 num_deg; u16 den_deg; }       # parallel 4-byte array; upper bounds from Stage A, exact after normalization (7.2); 0xFFFF = saturated

$struct: PstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 denom_node;      # node holding the denominator polynomial of a detected P/Q
    u32 numer_node;      # node holding the numerator polynomial
    u16 guard_note;      # DomainGuard id from the Partial Fraction Tree, if any
    str note;            # human-readable match/ladder trace (--emit=pf-trace only)
}

$struct: PfPoly {        # hash-consed dense or sparse polynomial over the field of its owner (coefficients live in the plan arena)
    u32 id; u16 degree; u8 field; u8 flags;            # flags: monic, content-free, squarefree, even, binomial
}

$struct: PfRoot {        # one root (or a cluster) of a denominator factor: exact object first, numbers second
    u32 alg_expr;        # handle of the exact form: rational, cyclotomic exp(2*pi*i*k/n), quadratic surd, RootOf(min_poly, ball)
    f64 re; f64 im;      # numeric centre (always present)
    f64 radius;          # certified inclusion radius (0 for exact rational roots)
    u16 mult;            # multiplicity (exact when status < Cluster; the cluster's total multiplicity otherwise)
    u8  status;          # RootStatus
    u8  conj_of;         # 0 none, else 1 + index of the conjugate root in the same factor entry
}

$struct: FactorEntry {
    PfPoly poly;         # monic factor q_i (or square-free block / coprime block, see completeness)
    u16 mult;            # multiplicity m_i in Q = c * prod q_i**m_i
    u8  irreducible;     # 0 unknown, 1 proved over the field, 2 proved reducible over a larger field
    u8  deg;             # deg q_i saturating at 255 (full degree in poly.degree)
    $arr[PfRoot] roots;  # empty until a rung needs them
}

$struct: FactorTree {
    PfPoly lead_content; # constant c (leading coefficient and content)
    $arr[FactorEntry] entries;
    u8 field;            # PfField the factorization holds over
    u8 completeness;     # FacCompleteness
    u16 deg_total;       # sum m_i * deg q_i, must equal deg Q after normalization
}

$struct: PfTerm {        # one term of the decomposition; first three kinds identical to the IST dialect
    u8 kind;             # TermKind
    u32 coeff;           # handle of A (Linear), (B, C) pair (Quad), coefficient list (Poly), numerator polynomial (IrredDeg), matrix (MatrixCoeff)
    u32 root_or_quad;    # handle of r (Linear), (p, q) (Quad), q (IrredDeg/RootSum/Cluster); 0xFFFFFFFF for Poly
    u16 power;           # k >= 1 (denominator power); 0 for Poly
}

$struct: ParamCond  { u32 poly; u8 rel; }                  # a polynomial in the parameters with a ParamRel against 0
$struct: ParamBranch {
    $arr[ParamCond] conds;       # conjunction that selects this branch (empty = generic)
    u32 result_slot;             # result carrying the branch's term list
    u8  kind;                    # 0 generic, 1 discriminant zero (pole collision), 2 leading coefficient zero (degree drop), 3 numerator/denominator common factor (cancellation), 4 factor-pattern change (irreducible <-> split), 5 real-irreducibility sign case
}

$struct: PfRegion {      # region of validity in the parameter space (and excluded poles for the main variable)
    $arr[ParamCond] conds;       # conjunction for the whole plan
    $arr[u32] excluded_poles;    # PfRoot handles the identity is not claimed at (x = pole)
    $arr[f64] re_lo; $arr[f64] re_hi; $arr[f64] im_lo; $arr[f64] im_hi;      # axis-aligned boxes for numeric parameter ranges
    u8 field;                    # PfField in force
}

$struct: PfStamp {
    u8  kind;            # PfStampKind
    u8  n_points;        # evaluation points used by a point test (0 for Recombined)
    u16 modulus_count;   # number of primes used by a modular check
    f64 err_bound;       # point test: Schwartz-Zippel bound (d/N)**n_points; ball check: max residual
    f64 invariant_gap;   # |sum of residues - expected| for InvariantChecked
    u64 seed;            # deterministic seed (node id, plan hash) for sampled checks
}

$struct: PfStep {        # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;     # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;   # request id of the reduced sub-request (or 0)
}

$struct: PfResult {
    FactorTree factors;             # denominator structure used (empty for Normalize-only)
    PfPoly poly_part;               # S in P/Q = S + R/Q (degree -1 = zero)
    $arr[PfTerm] terms;             # sorted by the deterministic root order, then by power ascending (8.3)
    u32 value_expr;                 # expression handle of the recombined form (Symbolic wish) or 0xFFFFFFFF
    u8 field; u8 exactness; u8 unique;          # PfField, Exactness, UniqueKind
    f64 kappa;                      # evaluation condition number sum|A_i/(x - r_i)|/|f(x)| estimate at the sample point (NaN if not computed)
    PfRegion region;
    $arr[ParamBranch] branches;     # empty for non-parametric requests
    PfStamp stamp;
    $arr[PfStep] trail;             # method trail (deterministic order)
}

$struct: PfPlan {
    u64 plan_hash;                  # content hash of (def, request, field, wish, tol, rules_sha, O-level)
    u8  req_kind;                   # PfReqKind
    u32 n_results;
    $arr[PfResult] results;         # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;
}

$struct: FunctionPfSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  rational_class;             # worst-case PfNodeKind of the analyzed kernel
    u8  recursive;
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST, IST and RST: all PST arrays are *parallel arrays over region-dense indices* (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region). `PstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array and `PstDegInfo`. `PfResult` records are sparse (one per request plus one per reduced sub-request); polynomial coefficient arrays and `FactorTree`s are owned by the plan arena and **shared by hash-consed identical sub-requests** (same canonical `Q` over the same field gives one factor tree, 9.3).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); detect rational sub-expressions by the closure rules of 4.2b; infer the coefficient field; assign `node_kind` and `PstDegInfo` relative to each request's main variable; `height`; hash-cons id | per function | PST skeleton, `ExprDag` view |
| B | **Match** | For each analyzed-region node: Partial Fraction Tree PHF -> shape key -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Factor** | Normalize (cancel, content, monic), divide, and build the `FactorTree` of each distinct denominator by the ladder of 7.4 over the requested field; compute parameter locus (7.11) | per request, per distinct `Q` (cache) | `FactorTree`, `ParamBranch` skeleton |
| D | **Plan** | Method ladder with cost model and budgets (7, 9); reduced sub-requests; hand-offs | per request (tasks) | `PfPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): exact recombination, point test, modular check, ball check, invariant checks | per result | stamped `PfResult`s |
| F | **Emit** | Instantiate rule programs through the `Heaviside`/`Hermite` emitters of the container into VIR / bytecode / term evaluators / recurrence kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` result unless `PstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # node_kind (per active variable), field join, degree pair, hash-cons id, height = 1 + max(child heights)
            if is_request(n): open_request(n)     # records main variable, field, domain form, wish, tolerance; marks its sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`: the basis for CSE (9.3), the memoized decomposition DAG (`PfMemoCache`, container section 10) and the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, FNV-1a of the whitespace-free expression text): `(x + a)` is stored as `(x - (-a))` for root extraction but **hashed under both spellings**, because the catalog indexes `1/((x + a)*(x + b))` and `1/((x - a)*(x - b))` as separate leaves; `1/(x - a)**m` normalised to `pow(sub(x, a), -m)`; `x**2/(x**2 + a**2)**2` keeps its written form for the PHF probe and its normalized `P/Q` for the shape key; associative-commutative operands sorted by hash-cons id; `(x - a)` and `(a - x)` kept distinct for the PHF (they differ by a sign that matters for term coefficients) and merged by Stage C normalisation.
- **SSA versioning**: assignments re-bind names; a variable bound by a request is a fresh *bound* variable.
- **Variable sets**: a request names its main variable `x` (and for transforms the transform variable `s`/`z`/`w`, for generating functions the index `n`). A node is `Polynomial`/`Rational` if it depends on `x` rationally, `Parameter` if it depends only on other varying symbols, `Constant` otherwise; recomputed per request. In a multivariate expression the **main variable** is the request's, else the integration variable, else the variable of least degree in the denominator (ties by name), and the others are coefficients in `ParamField` (4.2b).

## 4.2b Rational-function closure and field inference

A node is `Rational` in `x` iff it is built from the main variable, constants and parameters by the closure rules below. Every rule also computes the degree pair `(num_deg, den_deg)` of 3 (upper bounds before cancellation) and joins the coefficient field.

| AST form | Closure rule | Degree rule | Field join |
| :--- | :--- | :--- | :--- |
| `x`, literal, `$const`, `$param` field | polynomial / constant | `(1,0)` / `(0,0)` | literal integer or ratio: `Rational`; `$param`: `ParamField`; float literal: inexact (`FloatPolicy`, 4.2c) |
| `a + b`, `a - b`, `-a` | closed | `(max(nA + dB, nB + dA), dA + dB)` | join of operands |
| `a * b` | closed | `(nA + nB, dA + dB)` | join |
| `a / b` | closed if `b` is not the zero polynomial | `(nA + dB, dA + nB)` | join |
| `a ** k`, `k` integer literal (negative = reciprocal) | closed | `k * (nA, dA)` swapped for `k < 0` | join |
| `a ** k`, `k` non-integer or non-constant | **not rational** | — | — |
| `f(g)` with `g` rational and `f` an intrinsic rational function | composition: closed | `deg(f) * (deg g)` | join |
| `sqrt(c)`, `c` a constant non-square | coefficient in a quadratic extension | — | `NumberField` (`Q(sqrt c)`) |
| `sqrt(expr(x))`, `ln`, `atan`, `abs`, `sign`, `floor`, ternary | **not rational** (`NonRational`) | — | — |
| `exp(c*x)`, `exp(s*T)` with declared generator `u` | rational in `u = exp(c*x)` only: `RationalGen`; an `x`-rational request is **not** answered | degree in `u` | join |
| `z**(-1)` in a transform request | rational in `w = 1/z`: variable substitution node, field unchanged | degree in `w` | join |
| `A @ B`, `inv(s*I - A)`, `$eigval` | matrix-valued rational: resolvent path | by entries | `Matrix` |
| sum over `n`, `a[i]` | `Discrete`; generating-function / recurrence path | — | — |

**Zero denominators.** A denominator that is provably the zero polynomial raises `E16052`; one that is zero on a **parameter locus** creates a `ParamBranch` (7.11); one that is only *possibly* zero keeps the generic branch with the condition `lc(Q) != 0` recorded.

## 4.2c Float coefficients (`FloatPolicy`)

An `f64` literal is the dyadic rational it denotes, but a user writing `0.1` means `1/10`. The PST therefore has three policies, set by `PstConfig.float_policy`: **`Numeric`** (default): inexact input, the exact multiplicity decision is *not* made, roots come from certified numeric isolation with clustering (7.8) and every result is `Exactness::Numeric` or `CertifiedBall`; **`Rationalize(tol)`**: literals are replaced by the unique rational of smallest denominator within `tol` of the literal (continued fractions) and the request is then exact over `Q`; the plan records the substitution and the result is `Exact` for the *rationalized* function only (never claimed for the original); **`Dyadic`**: literals are taken exactly (exact over `Q`, multiplicity decided exactly on the dyadic polynomial, which is usually *simple* even when the user's intent was a repeated pole, and the plan flags `HasRepeated = 0` as a warning).

## 4.3 Statements and assignments

| Source form | PST handling |
| :--- | :--- |
| `y <- apart(f, x);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; plan result bound to `y#k`; later uses of `y#k` are `Constant`/`Rational` with the **term list as its hash-consed value** (a decomposed `y` is re-used by later requests without re-decomposing) |
| `(r1, r2) <-- (apart(f, x), apart(g, x))`, `-->` | arity-checked parallel definitions; independent tasks sharing one factorisation cache (CSE) |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `s += apart(...)`, `++ / --` | desugared to `s#k+1 := s#k op request`; `s` is a sum of rationals: decomposed by **linearity merge** (7.2), not by recombining then re-decomposing; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path; a cumulative sum of rational terms over an index is a `GenFunCoeff` request |
| assignment into a place (`a[i] <- apart(...)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time when its inputs are constants (exact arithmetic) |

## 4.4 Control flow

| Construct | PST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside an analyzed function** | `NonRational` across the predicate boundary: the planner analyzes **each branch separately** on its own domain and refuses (`E16051`) to decompose the glued function |
| `$if` **around** a request | planned once per branch; the runtime picks one |
| `$switch` / `$match` on the analyzed function | arm-wise, as above |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant** function: hoisted and planned once; **loop-variant** with the loop variable as a parameter `a` or `n`: planned once as a **parametric** request `apart(f(.; a))` with the locus of 7.11 (term list in `a`), evaluated per iteration; a loop that sums `1/(k*(k+1))` over `k` is the telescoping row `1/(n*(n + 1)) = 1/n - 1/(n + 1)` (summation by cancellation) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges |
| `$yld` generators | planned once; each resume re-evaluates with new parameters |
| `$try / $catch / $finally`, `$defer` | `PstError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = product of transfer functions: poles of the product = union, orders add on coincidence (11.1) |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is the analyzed function:
1. *Intrinsic / library function* with a catalog row (`apart`, `residuez`, `invlaplace`, `invz`, `polyquo`, `polygcd`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`).
2. *User function used as a kernel* `apart(f, x)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure rational expression within `inline_budget`, else summarized (`FunctionPfSummary`): a body with control flow becomes `NonRational` across branches, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> no finite expression: **no decomposition**; a numeric sampled model (`Numeric`) only if the user supplies the denominator degree bound; else `E16051`.
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@pf_rule` (**PENDING CONVENTION**, as `@stop_grad` in the GST), else error `E16051`.

**Classes (`$cls`).** `$param[...]` fields read by an analyzed function are **`Parameter`** nodes: a request depending on them is planned as a **parametric request over `ParamField`**, with the locus and branches of 7.11. A *pole location* that depends on a parameter (`x = -a`) is a symbolic `alg_expr`; the **region** records the parameter conditions of each branch (`a != b`, `p**2 - 4*q < 0`). Each `$mtd` gets its own PST/summary keyed by `(impl, method, instantiation)`; a `ClassPfSummary` unions the requests of all methods; virtual dispatch uses the concrete summary when devirtualized, otherwise the conservative union. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | PST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Linear recurrence `a_n = c_1*a_(n-1) + ... + c_d*a_(n-d)` | generating function `P/(1 - c_1*x - ... - c_d*x**d)`, decomposed; closed form `sum alpha_ij*C(n + j - 1, j - 1)*r_i**n` | P06.C03 rules and rows |
| Constant-coefficient linear ODE / transfer function `H(s)` solved by Laplace | `InvLaplace` request: decomposition in the s-domain, then the Laplace engine's table | P06.C01 |
| Difference equation / IIR filter `H(z)` | `InvZ` / `ZInvDomain` request (`MATLAB residuez` form) | P06.C02, P07.C02 |
| Characteristic polynomial roots, Kitamasa / companion matrix | `Factor` request; companion eigenvalues = denominator roots | P06.C03, P06.C07 |
| Partial fractions of a resolvent `(s*I - A)**(-1)` | `Resolvent` request: eigen hand-off, term kind `MatrixCoeff` | P03.C01, P07.C03 |
| Pade `[L/M]` or AAA/vector-fitting output | `PoleResidueModel` request: decompose the given rational, flag Froissart doublets | P06.C04, P07.C03 |
| Rational integral | `Hermite` + `IntegrateTerms` (7.7) | P05 |
| Series reversion, Mittag-Leffler / Weierstrass products | **not planned**: recognized (`MittagLeffler`), handled by table and tail check only (7.10) | P03.C02, P04.C07 |
| Linear systems for undetermined coefficients | **not a user construct**: an internal rung that calls the solve/matrix peers (10.7) | P01.C01 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the PST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to the main variable | the variable `Z` | `Polynomial` | none (class `Z`) |
| other identifier / `self.W` field | constant, or `Parameter` | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | **linearity merge**: decompose each summand, merge terms with equal `(root, power)`; terms that cancel are dropped | by operands | `Clearing Denominators`, uniqueness rules |
| `a * b` | constant multiple (scales every term); product of two rationals: recombine then decompose (or term-wise product by convolution of principal parts when the poles are disjoint) | by operands | `Product of Rationals`, `Degree of Polynomial Part after Operations` |
| `a / b` | `P/Q`: **the request root**; zeros of `Q` are the poles | `Rational` | `Euclidean Polynomial Division`, `Existence & Uniqueness` |
| `a ** k` (integer) | pole order arithmetic; denominators powers `(x - r)**m`, `(Q_i)**m` | `Rational` | repeated-linear and repeated-quadratic rows |
| `x ** n +- a ** n` | binomial / cyclotomic denominator | `Polynomial` | P04.C06 (31) |
| `abs`, `sign`, `max`, `min`, `floor`, ternary, `sqrt(expr(x))`, `ln`, `atan`, `exp(x)` without generator | not rational | `NonRational` | 4.2b |
| `exp(c*x)` with declared generator, `z**(-1)` | rational in a generator | `RationalGen` | domain-form rows |
| `sin`, `cos`, `tan`, `cot`, `csc`, `sec`, `sinh`, `cosh`, `tanh`, `coth` of `pi*z` / `z` | meromorphic, **not rational**: `MittagLeffler` routing (table plus tail check) | `NonRational` | P03.C02 / P04.C07 (43) |
| `Gamma`, `psi`, `Beta` | Mittag-Leffler rows (poles at `-n`) | `NonRational` | P04.C07 |
| `f(args)`, `obj.m(args)` | library kernel or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition: substitute; affine inner map keeps the shape (decompose the outer, substitute); polynomial inner map of degree `d` multiplies pole counts | by operands | `Rational Function Basis`, shift rows |
| `apart(...)`, `integral(R)`, `invlaplace(R)`, `invz(R)`, `$eval("apart ...")`, catalog text `L**(-1){...}`, `Z**(-1){...}` | **a request** | request | 6.6, 6.7 |
| `sum(...)`, `a[i]` over an index with rational summand | telescoping / generating-function path | `Discrete` / request | P04.C02 reciprocal-sum rows, P06.C03 |
| `A @ B`, `$einsum`, `$eigval` inside the kernel | matrix-valued rational: resolvent | `Matrix` | P03.C01, P07.C03 |
| `(a, b, c)` tuple | vector-valued kernel (componentwise decomposition sharing one factor tree when denominators agree) | by operands | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as in 4.3-4.5: the PST adds no statement kinds, it only recognizes **where a request sits** and what it depends on. `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.10) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Transfer functions, generating functions and recurrences given as strings or coefficient arrays | regex lexer path; coefficient arrays (`num`, `den` as in `residue(b, a)`) are polynomials directly (no parsing) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the PST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `partial-fractions.md` / the Partial Fraction Tree

*Computed*: every one of the 828 leaves (617 rows + 211 rules; 7 parts, 28 chapters, 61 groups) is bound to one **route class** by its chapter and **group title** in the catalog (the groups are the catalog's own headings, so the binding is mechanical). Route classes (23, sum 828):

- `DR` = **decomposition rules** (theorem and method statements: Euclid, existence/uniqueness, cover-up, derivative formula, Bezout, Q_i-adic expansion, conditioning-free checks, Euler-Jacobi, parity and real-coefficient symmetries, Lagrange/Hermite interpolation): P01.C01 (10) + P04.C01 (45) = **55**. Used by the ladder as *structural rules* and by the verifier as *invariants*; never returning a value alone.
- `DL` = **distinct linear factors** rows (parametric and integer data): 7 + 55 + 17 = **79**.
- `RL` = **repeated linear factors** rows (including powers of `(x**2 - 1)`): 6 + 35 + 20 + 23 = **84**.
- `QD` = **irreducible quadratic** rows (simple and repeated, over `R`, with complex splitting, powers of `x**2 + 1`, trinomials): 16 + 19 + 40 + 18 = **93**.
- `IM` = **improper** rows (division first): **17**.
- `CY` = **roots of unity, cyclotomic, binomial** rows: **31**.
- `ML` = **Mittag-Leffler / meromorphic** rows (circular, hyperbolic, Gamma family): 13 + 30 = **43**; table-only (7.10).
- `AD` = **advanced rules** (Mittag-Leffler, matrix resolvent, Gilbert modal, Leinartas, telescoping, finite field): **6**.
- `DM` = **domain-specific** rules and rows (integral, Laplace, Z, Fourier): 4 + 7 = **11**.
- `IR` / `IA` / `ID` = **integration**: algorithms and rules (**23**), antiderivatives (**69**), definite integrals (**40**).
- `LT` / `ZT` = **inverse Laplace** (**49**) and **inverse Z** (**32**) by partial fractions.
- `GF` = **generating functions and linear recurrences** (**64**).
- `PD` = **Pade approximants and continued fractions** (**26**).
- `RC` = **residue and contour link** (**11**); `AL` = **algorithms and symbolic computation** (**13**); `FF` = **fields and rings** (**12**).
- `MV` = **multivariate and parametric** rules and rows, including the confluence group: 15 + 3 = **18**.
- `NC` = **numerical conditioning** (**13**); `SC` = **signal processing and control** (**17**); `RA` = **rational approximation, resolvents, learning** (**22**).

| branch | block | chapter | leaves | route classes (count) |
|:---|:---|:---|---:|:---|
| P01.C01 | 0x00 | Core PFE Rules | 10 | DR 10 |
| P01.C02 | 0x01 | Partial Fraction Expansion Table | 29 | DL 7, RL 6, QD 16 |
| P02.C01 | 0x02 | Domain PFE Rules | 4 | DM 4 |
| P02.C02 | 0x03 | Domain PFE Table | 7 | DM 7 |
| P03.C01 | 0x04 | Advanced PFE Rules | 6 | AD 6 |
| P03.C02 | 0x05 | Meromorphic, Matrix, and Discrete PFE Table | 13 | ML 13 |
| P04.C01 | 0x06 | Foundations and Decomposition Rules | 45 | DR 45 |
| P04.C02 | 0x07 | Distinct Real Linear Factors: Parametric Families | 55 | DL 55 |
| P04.C03 | 0x08 | Repeated Linear Factors: Parametric Families | 35 | RL 35 |
| P04.C04 | 0x09 | Irreducible Quadratics over R and Complex Factors | 19 | QD 19 |
| P04.C05 | 0x0A | Worked Decompositions with Integer Data | 94 | DL 17, RL 20, QD 40, IM 17 |
| P04.C06 | 0x0B | Roots of Unity, Cyclotomic and Binomial Denominators | 31 | CY 31 |
| P04.C07 | 0x0C | Mittag-Leffler Expansions of Meromorphic Functions | 30 | ML 30 |
| P05.C01 | 0x0D | Integration Algorithms and Rules | 23 | IR 23 |
| P05.C02 | 0x0E | Antiderivatives of Elementary Rational Functions | 69 | IA 69 |
| P05.C03 | 0x0F | Definite Integrals of Rational Functions | 40 | ID 40 |
| P06.C01 | 0x10 | Inverse Laplace Transform by Partial Fractions | 49 | LT 49 |
| P06.C02 | 0x11 | Inverse Z-Transform by Partial Fractions | 32 | ZT 32 |
| P06.C03 | 0x12 | Generating Functions and Linear Recurrences | 64 | GF 64 |
| P06.C04 | 0x13 | Pade Approximants and Continued Fractions | 26 | PD 26 |
| P06.C05 | 0x14 | More Standard Families Decomposed by the Algorithm | 44 | RL 23, QD 18, MV 3 |
| P06.C06 | 0x15 | Residue and Contour Link | 11 | RC 11 |
| P06.C07 | 0x16 | Algorithms and Symbolic Computation | 13 | AL 13 |
| P06.C08 | 0x17 | Partial Fractions over Fields and Rings | 12 | FF 12 |
| P06.C09 | 0x18 | Multivariate and Parametric Partial Fractions | 15 | MV 15 |
| P07.C01 | 0x19 | Numerical Conditioning and Stable Evaluation | 13 | NC 13 |
| P07.C02 | 0x1A | Signal Processing and Control | 17 | SC 17 |
| P07.C03 | 0x1B | Rational Approximation, Resolvents, and Learning | 22 | RA 22 |
| **total** | 28 blocks | 7 parts, 28 chapters, 61 groups | **828** | DR 55, DL 79, RL 84, QD 93, IM 17, CY 31, ML 43, AD 6, DM 11, IR 23, IA 69, ID 40, LT 49, ZT 32, GF 64, PD 26, RC 11, AL 13, FF 12, MV 18, NC 13, SC 17, RA 22 |

How the PST reaches the leaves (by class):

| Classes | Count | Reached by |
| :--- | ---: | :--- |
| `DL`, `RL`, `QD`, `IM`, `CY` | 304 rows | rung 0 **catalog row**: PHF on the canonical key for integer-data rows, **shape key + parameter unification** for parametric rows (6.4); every hit is re-verified, so a mis-bound row never survives |
| `DR`, `AD`, `AL`, `FF`, `NC` | 99 | **structural / guard lookup**: the ladder's own rules (7.2-7.8), invariants of 7.13 and the field/conditioning policies; they are *implemented*, not matched by shape |
| `IR`, `IA`, `ID`, `DM` | 143 | **hand-off to the IST** (10.1): the PST owns Hermite + Rothstein-Trager + term list; the IST owns constants of integration and definite bounds; `ID` rows (`2*pi*i*sum Res`, `Gamma`/`sin` values) are routed through the RST (10.2) |
| `LT`, `ZT`, `SC` | 98 | **domain forms** (7.9) and transform hand-offs (10.3); the transform engines own the final tables |
| `GF`, `PD`, `RA` | 112 | generating-function / recurrence path (7.9), pole-residue models of rational approximants (7.10) |
| `ML` | 43 | **table + tail check** only (7.10) |
| `MV`, `RC` | 29 | parametric / multivariate rules (7.11), residue and contour link (10.2) |

*Computed self-check* (section 18.4): of the **304** rational-decomposition rows, **268** are decided by an exact identity test on random rational points (3 points per row, rational parameter values, exact `Fraction` arithmetic) with **0 failures**; the other 36 carry surds, roots of unity, symbolic `n` or the imaginary unit and are checked numerically by the test plan. The 6 multivariate identity rows of P06.C09 also pass the exact test (6 of 6).

---

# 6. THE MATCHING ENGINE (PARTIAL FRACTION TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete` / `NonRational` | `O(1)` | no match needed (constant: factored by linearity; discrete: sum path; non-rational: not decomposable, `MittagLeffler` routing only for the 43 meromorphic rows) |
| 2 | **Partial Fraction Tree PHF** on canonical key32 (container section 7.1: whitespace-free left-hand text), then canonical-hash verification (constants `a, b, c, p, q, r, h, k, n, m, w` bound as *parameters* of the leaf, not compared by value; integer-data rows are compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | **Shape key** of the normalized `P/Q` (6.4) -> candidate parametric rows (a handful), tried by **parameter unification** (6.4) and re-verified | `O(1)` probe + `O(deg)` unification per candidate | `ShapeKey` |
| 4 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (equality marker, spacing, discriminant sign, derivative equality) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 5 | Library function head (`residuez`, `invlaplace`, `polyquo`, ...) -> `lookup_name` | `O(L)` cold | `NamedClass` |
| 6 | Structural combinator by operator kind (sum, constant multiple, product, quotient, composition, power) | `O(1)` | `Structural` |
| 7 | `@pf_rule` binding | `O(1)` | `UserRule` |
| 8 | Hand-off candidate (integrand -> IST, transform -> transform engine, coefficient extraction -> series/sequences, matrix -> eigen) | `O(1)` decision + async task | `Handoff` |
| 9 | Numeric root ladder (7.8) | `O(n^2)` per Aberth sweep | `Numeric` (flagged) |
| 10 | none of the above and numeric disabled | — | error `E16051` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/shape/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`1/((x - a)*(x - b))`, `x**n - a**n`, `Q'/Q`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and the *non-regular* conditions specific to partial fractions (coprimality of two factors, distinct roots, `deg P < deg Q`, discriminant sign, equal spacing `h` of `x, x + h, x + 2h`, evenness of `Q`, numerator equals derivative of the denominator, `Q(0) = 1`) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the PST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "pf:" request-kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "Z"        # the main variable
             | "C"        # constant w.r.t. the variable (any)   | "C0" "C1" "Cm1" "C2" "Ci"   # value-specialized constants (Ci = imaginary unit)
             | "Cp"       # parameter-dependent constant (a $param field or a free symbol a, b, c, p, q, r, h)
             | "A"        # affine in Z: a*Z + b with a a nonzero constant (a linear-factor candidate x - r)
             | "Q"        # quadratic polynomial in Z (irreducible only if verify proves it)
             | "Qe"       # even quadratic Z**2 +- c (decomposes in u = Z**2)
             | "Bn"       # binomial Z**n +- c, n literal >= 3 (cyclotomic candidate)
             | "Pn"       # polynomial of degree >= 3 in Z (not a binomial)
             | "R"        # rational function of Z (P/Q, polynomial P, Q, over the inferred field)
             | "Rs"       # rational in Z with surd coefficients
             | "Gn"       # generator-rational (rational in u = exp(c*Z) or u = 1/Z): RationalGen
             | "Ga"       # affine with constant term 1: 1 - r*Z (generating-function factor)
             | "M"        # matrix-valued sub-expression
             | "V"        # more than one variable (multivariate)
             | "X"        # non-rational node (transcendental of Z, abs, piecewise)
             | "P"        # parameter-dependent constant that is *not* a free symbol (computed value)
             | "U"        # unclassified rational sub-expression
             | "D"        # Discrete (index, predicate, integer)
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fl2, Fsq, Fbin, Fdq)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Partial Fraction Tree leaf)
```

The class lattice used by verify is `Z < A < Q < Pn < R` (rational tower: `Z` is the variable, `A` linear, `Q` quadratic, `Pn` higher polynomial, `R` quotient), `Bn` and `Qe` are polynomial sub-classes, `Rs`, `Gn`, `M`, `V` separate, `X` above all (an `X` node can later be proved `R` after a substitution and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `1/((x - a)*(x - b))` | `sub/2 Z Cp` -> `A`; `sub/2 Z Cp` -> `A` (a different symbol: no `=`); `mul/2 A A` -> **`Fl2`** (two linear factors, distinct by verify); `div/2 C1 Fl2` -> shape key `0\|L1.L1` -> row `1 / ((x - a)*(x - b))` |
| `1/((x - 1)*(x - 1)*(x + 2))` | `sub/2 Z C1` -> `A`; `mul/2 A =` -> **`Fsq`** (double linear factor); `add/2 Z C2` -> `A`; `mul/2 Fsq A` -> `Fl3`; `div/2 C1 Fl3` -> **repeated-pole fusion** (`order 2` at `x = 1`) |
| `1/(x**4 - 1)` | `pow/2 Z C4` -> `Bn`; `sub/2 Bn C1` -> **`Fbin`**; `div/2 C1 Fbin` -> row `1 / (x**4 - a**4)` with `a = 1` bound as a parameter (also `x**n - 1` with `n = 4`) |
| `x**3/(x**2 + a**2)` | `pow/2 Z C3` -> `Pn`; `pow/2 Z C2`; `add/2 Qe Cp` -> `Qe`; `div/2 Pn Qe` -> **improper fusion** (`num_deg 3 >= den_deg 2`) -> row `x**3 / (x**2 + a**2) (improper)` |
| `1/(x*(x + 1)*(x + 2))` | `add/2 Z C1`, `add/2 Z C2` -> `A`; `mul/2 Z A` -> `Fl2`; `mul/2 Fl2 A` -> **`Fprog`** (arithmetic progression, spacing `1`, verified); `div/2 C1 Fprog` -> telescoping row |
| `Q'(x)/Q(x)` with `Q = x**3 - x` | `mul/2 C3 Qs`, `sub/2 ... C1` -> `Qd` (numerator); `div/2 Qd Pn` -> **log-derivative fusion**, verify numerator `==` derivative of denominator |
| `(3*x**2 + 2*x + 1)/(x**3 - x**2 + x - 1)` | `div/2 Q Pn` -> no row, no fusion: shape key `2\|L1.Q1` after Stage C factors `(x - 1)*(x**2 + 1)`; **no fixed row** for this numerator: algorithmic rungs (7.6) |

## 6.4 Compiling the rule automaton (`PstRuleAutomaton`)

At build time the Partial Fraction Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[ZAQ]`); `U` accepts any rational class.
- **Pattern generation from catalog text**: catalog expressions use `x`, `a`, `b`, `c`, `p`, `q`, `r`, `h`, `m`, `n`, `k`, `s`, `z`, `w`; the generator maps `x`/`s`/`z` to `Z`, `(x - a)`/`(x + a)`/`(p*x + q)` to `A`, `(x**2 + a**2)`, `(x**2 + p*x + q)` to `Qe`/`Q`, `x**n +- a**n` to `Bn`, constants to `C`/`Cp`, and splits each row into **(function pattern, side condition)**: each parenthesized tag (`(a != b)`, `(a > 0)`, `(over C)`, `(improper)`, `(n >= 1)`, `(Taylor shift)`) becomes a **`DomainGuard`** attached to the leaf. Guards are not part of the regex.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). The integer-data row `1/((x - 1)*(x**2 + 1))` beats the parametric row `1/((x - r)*(x**2 + a**2))` with `r = 1, a = 1`, which beats the algorithmic fusion `div(U, Fl)`.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **root distinctness** (`gcd(u - v, ...)`, resultant of the two factors nonzero), `deg P < deg Q`, discriminant sign of a quadratic, equal spacing, derivative equality, the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 828 leaves against `RegexLimits.max_set_patterns = 4096` -> `ceil(828 / 4096) = 1` shard (partitioned, if the limit is lowered, by route class); the hot set holds only the fusion-trigger transitions and the shape-key lines (target: tens to low hundreds of patterns).
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Partial Fraction Tree SHA-256 (`7e4297d7...`, section 19).

**Shape-key shard and parameter unification (the part that differs from the other engines).** The catalog's 304 rational-decomposition rows are *parametric templates* (`1/((x - a)*(x - b))`), so equality of text almost never matches a concrete program. The PST therefore indexes each row by the **shape key** of its left-hand side: `key := num_degree "|" sorted(factor_kind multiplicity)`, with factor kinds `L` (linear), `Q` (quadratic), `Bn` (binomial `x**n +- c`), `Cyn` (cyclotomic `Phi_n`), `P<d>` (other degree `d`). Rows are read by a text heuristic in the generation record (a *computed* sample: of the 304 rows, 303 yield a key; **92 distinct keys**; 51 keys hold at least two rows, covering 262 rows; the largest key `0|L1.L1` holds 18 rows; the real generator reads the key from the AST, not from text). A request normalised by Stage C is turned into the same key; the candidate rows are then **unified**: each row factor is matched to a concrete factor of the request by solving the affine/quadratic parameter equations (`x + a` against `x - (-5)` gives `a = 5`; `x**2 + a**2` against `x**2 + 9` gives `a = 3`, with the sign of `a` free), the numerator is compared in the same way, the row's result is **instantiated** by substitution, and the instance is verified by recombination (8.4). A failed unification (the numerator is not of the row's form, a parameter appears twice with different values) is `Pass`, never an error: the algorithmic rungs run instead. Rows with a more general numerator (`(p*x + q)/((x - a)*(x - b))`) are tried after the specific ones.

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, R)` | uniqueness / linearity | `C` free of `Z` |
| Simple distinct poles | `div(U, Fl)` | `Heaviside Cover-Up Rule`, `Symmetric / Lagrange Interpolation PFE`, `Partial Fractions in Terms of Q'` | roots pairwise distinct, `deg P < deg Q` |
| Double / repeated linear | `div(U, mul(A, =))`, `div(U, pow(A, Cm))` | `Repeated Linear Pole Rule`, `Repeated Linear Factor` | multiplicity from hash-cons equality / literal exponent |
| Quadratic | `div(U, Q)`, `div(U, pow(Q, Cm))` | `Irreducible Quadratic Rule`, `Q_i-adic Expansion of a Numerator` | discriminant `p**2 - 4*q` exact sign |
| Binomial / cyclotomic | `div(U, sub(Bn, C))`, `div(U, add(Bn, C))` | rows `1/(x**n - 1)`, `1/(x**n + 1)`, Sophie Germain, `1/(x**3 -+ a**3)`, `1/(x**4 - a**4)` | exponent literal, constant bound as a parameter |
| Difference of squares / even | `div(U, sub(pow(Z, C2), Cp2))`, `div(U, mul(Qe, Qe))` | rows `1/(x**2 - a**2)`, `1/((x**2 + a**2)*(x**2 + b**2))`, `Parity Symmetry` | evenness of `Q` (verify): decompose in `u = x**2`, substitute (degree halves) |
| Telescoping progression | `div(C, mul(A, add(A, Ch)))`, `div(C, Fprog)` | `1/(x*(x + h))`, `1/(x*(x + 1)*(x + 2))`, `Integer / Telescoping PFE` | equal spacing (verify) |
| Improper | `div(Pn, U)` with `num_deg >= den_deg` after Stage C | `Euclidean Polynomial Division`, `x**n/(x - a)`, `x**3/(x**2 + a**2)` | degree comparison after cancellation |
| Taylor shift | `div(Pn, pow(A, Cm))` | `P(x)/(x - r)**m (Taylor shift)`, `Method - Taylor Shift (Horner Scheme)` | numerator is a polynomial |
| Logarithmic derivative | `div(Fdq, G)` | `Logarithmic Derivative PFE`: `Q'/Q = sum m_i/(x - r_i)` | numerator `==` derivative of denominator |
| Affine substitution | `call:F(A)` with `F` a decomposed rational | change of variable (decompose the outer, substitute) | inner map affine, nonconstant |
| Hermite family | `call:integral(div(U, pow(Q, Cm)))` | `Hermite Reduction`, `Horowitz-Ostrogradsky Formula`, `Quadratic Reduction Formula` | `m >= 2` or squarefree part incomplete |
| Laplace form | `call:invlaplace(div(U, V))` | `Laplace Partial Fraction Program`, `Heaviside Expansion Theorem` | proper after division; delta terms from the polynomial part |
| Z form | `call:invz(div(U, V))` | `Z-Transform PFE Program`, `Region of Convergence Rule` | ROC supplied or defaulted causal |
| Generating-function form | `div(U, Fgen)` with `Fgen(0) = 1` | `Rational Generating Function Theorem`, `Closed Form from Partial Fractions` | `Q(0) = 1` after normalisation |
| Resolvent | `call:inv(sub(mul(Cs, I), M))` | `Matrix Resolvent Spectral PFE`, `Resolvent Decomposition` | `M` square matrix |
| Barycentric | `div(sum(mul(Cw, div(C, A))), sum(div(Cw, A)))` | `Barycentric Form of Rational Functions` | node/weight structure |
| Leinartas linear relation | `div(U, mul(A, A, ...))` over two or more variables | `Gordan / Linear Relation Identity`, multivariate identity rows | linear relation among the forms (rank test) |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST/IST/RST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The PST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.{}]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= apart|residuez|invlaplace|invz|invfourier|integral|polyquo|polyrem|polygcd|squarefree|factor|series_coeff|recurrence|L\*\*\(-1\)|Z\*\*\(-1\)|inf|PV
```

The `..` operator is the catalog's bound separator (`sum_(k=0..n-1)`, `integral(0..inf)`); `inf` is lexed as a keyword only inside bounds; `i` is lexed as the imaginary unit **only** when no variable named `i` is in scope (checked by the parser, not the lexer); the transform notation `L**(-1){F}` and `Z**(-1){X}` of the catalog is a single request token followed by a brace group. Grammar of requests in text: `apart(f, x [, field])`, `invlaplace(F, s, t)`, `invz(X, z, n [, roc])`, `integral(f, x)`, `integral(lo..hi) expr dx`, `series_coeff(G, x, n)`. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16056`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`PstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to Partial Fraction Tree leaves, for leaves that cannot be recognized from shape alone (the `DR`, `AD`, `AL`, `FF`, `NC`, `RC`, `SC` classes):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `apart`, `partfrac`, `residuez`, `residue_poly`, `pf_terms`, `factor_den`, `squarefree`, `polyquo`, `polyrem`, `polygcd`, `hermite_reduce`, `rothstein_trager`, `series_coeff`, `recurrence`, `$pf` (**PENDING CONVENTION**) |
| Advanced math | `$std::advmath` calculus-integral, transforms and rational-approximation libraries |
| Algebra | `$std::math` / `$std::numerics` polynomial arithmetic, `polyroots`, `resultant`, `groebner` calls -> P06.C07 rules |
| Signals / control | `tf`, `zpk`, `residue`, `residuez`, `tf2sos`, `pade`, `aaa`, `vector_fit`, `prony` -> P07.C02, P07.C03 |
| Linear algebra | `$std::linalg` resolvent / spectral projector / Jordan form -> P03.C01, P07.C03 |
| Sequences | `linear_recurrence`, `berlekamp_massey`, `hankel_rank` -> P06.C03 |

An analyzed function with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `partial-fractions-regex.csv`, `partial-fractions-regex-sets.csv`, `partial-fractions-id-map.md`. **These files are not produced by this specification** (design only).

**Permanent ids (design).** `partial-fractions.md` has no id column, so the PST allocates ids by the word layout `word32 = bank << 16 | pid` with `bank = 0x0005` for the core catalog (bank table: Fourier engine section 3.2; 0x0000 belongs to the derivative id map) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 28 chapters, in catalog order, take blocks `0x00..0x1B`, section 5.4) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P04.C05, 94 leaves) fits in one 256-slot block, leaving blocks `0x1C..0xFF` (228 blocks) for growth. A regex hit carries the permanent id, resolved through the Partial Fraction Tree's `pid_to_leaf[]` table.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `shape-*` | shape key of a normalized `P/Q` (6.4) | candidate row set | parametric rows |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7) |

---

# 7. THE METHOD LADDER (RATIONAL FUNCTIONS: DETECT, FACTOR, DECOMPOSE, VERIFY)

## 7.1 Order, rung contract and early exit

Each rung receives `(request, FactorTree?, field, budget)` and returns **one of**: a verified `PfResult` (exit), a **reduced sub-request** (the ladder continues on it and composes, 8.1), a **hand-off** (`$async`, section 10), or `Pass`. Rungs are tried in this order, cheapest first, subject to the cost model (9.2):

| Rung | Technique | Applies when | Cost class | Section |
| :-: | :--- | :--- | :--- | :-: |
| 0 | `Table` | PHF or shape-key hit with verified unification | `O(1)` + `O(deg)` | 6.4 |
| 1 | `Linearity` | request is a sum / constant multiple of rationals: decompose summands, **merge by pole** | sum of children | 7.2 |
| 2 | `Normalize` | always (cancel `gcd(P, Q)`, content, monic, sign) | `O(M(n) log n)` gcd | 7.2 |
| 3 | `Divide` | `deg P >= deg Q` after rung 2 | `O(M(n))` | 7.2 |
| 4 | `Factor` | a decomposition rung needs the factor tree | field-dependent (7.4) | 7.4 |
| 5 | `CoverUp` | all factors simple (squarefree), roots explicit or `RootSum` | `O(n^2)` or `O(M(n) log n)` | 7.6 |
| 6 | `ResidueDeriv` | repeated factors; Taylor-shift / derivative formula | `O(sum m_i * n)` | 7.6 |
| 7 | `BezoutCrt` | factor tree partial (`SquareFreeOnly`, `CoprimeBlocks`) or blocks of high degree | `O(M(n) log n)` | 7.6 |
| 8 | `Undetermined` | `n <= n_ud_max` and symbolic parametric coefficients wanted as closed forms; or any rung failed to fit | `O(n^3)` | 7.6 |
| 9 | `Hermite` | integration request, or repeated factors with incomplete factorisation | `O(M(n) log n)` / `O(n^2)` | 7.7 |
| 10 | `LogPart` | squarefree remainder of an integral | resultant `O(n^3)` / residues | 7.7 |
| 11 | `RealForm` | field `Real`: pair conjugate roots into quadratics | `O(n)` | 7.5 |
| 12 | `DomainForm` | request has a domain form (Laplace, Z, Fourier, generating function) | `O(n)` on the term list | 7.9 |
| 13 | `Leinartas` | more than one variable in the denominator | Groebner-bounded | 7.11 |
| 14 | `FiniteField` | field is `F_q` or `Z` | char-p variants | 7.12 |
| 15 | `NumericRoots` | inexact input, or the factor ladder hit its budget and numeric is allowed | `O(n^2)` per sweep | 7.8 |
| 16 | `Interpolation` | simple poles, explicit roots, `n > tree_threshold`: subproduct-tree multipoint evaluation | `O(M(n) log n)` | 7.6 |
| 17 | `Barycentric` | conditioning policy (9.4) selects an evaluation form instead of the sum | `O(n)` | 9.4 |

**Termination guard**: every rung application consumes `ladder_budget` (default 256); factorisation, Aberth sweeps, Groebner steps and linear-system sizes consume their own budgets; exhausting any budget yields `E16057` unless a later rung (numeric, `SquareFreeOnly`) can still return a *weaker but honest* result. A rung may never return a result it did not verify (8.4).

## 7.2 Table, linearity, normalisation and Euclidean division (rungs 0-3)

**Rung 1, linearity merge-by-pole.** For `f = sum c_i f_i`, decompose each `f_i` (cheaper than forming a common denominator: `deg` of the common denominator is the *sum* of the distinct pole counts, and the PHF cache is hit per summand) and **merge terms with equal `(root, power)`**. Soundness is the uniqueness theorem: the merged list satisfies the degree bound `deg A_ij < deg Q_i` termwise, hence equals *the* decomposition of `f`. Terms whose coefficients cancel are dropped; the polynomial parts add. Different fields of the summands are joined by the field lattice `Rational < Real < Complex` (`ParamField` and `FiniteField` do not join with the others: `E16054`).

**Rung 2, normalisation.** (1) `g = gcd(P, Q)` by the Euclidean / subresultant / modular algorithm (catalog: *Polynomial GCD*; modular for `Z[x]`) and cancel; the result is **`Cancelled` flagged** and the removed zeros are recorded as *removable points* in the region (the identity holds off them; catalog row `(x + 1)/((x - 1)*(x + 1)) = 1/(x - 1)`); (2) divide by the content and make the denominator monic (the leading coefficient moves into the numerator); (3) sign convention: no factor `(a - x)` remains (`1/(a - x) = -1/(x - a)`), a parametric numerator keeps its parameter form; (4) over `ParamField`, `gcd` is taken in `K(theta)[x]` and the **cancellation locus** `Res_x(P, Q) = 0` is recorded (7.11).

**Rung 3, Euclidean division.** If `num_deg >= den_deg` after rung 2: `P = S*Q + R`, `deg R < deg Q` (catalog: *Euclidean Polynomial Division*, *Polynomial Part Uniqueness*: `S = 0` iff proper, `deg S = deg P - deg Q`); the polynomial part `S` is stored as a `Poly` term and the request continues on `R/Q`. The polynomial part is exact over the coefficient field; in domain forms it is *interpreted* (delta derivatives for Laplace, advances `delta[n + k]` for Z, a finite head of the sequence for generating functions, 7.9).

## 7.3 The field ladder: exactly which fields the engine decides

The decomposition depends on the field `K`; `PfResult.field` states it, `FacCompleteness` states how much of the factorisation was *proved* over that field.

| `PfField` | Coefficients | What the engine **decides** | Method | What it does **not** claim |
| :--- | :--- | :--- | :--- | :--- |
| `Rational` (Q) | rational literals; `$param` symbols are *generic* (Q(theta)) | **complete**: content, squarefree factorisation, irreducible factorisation over `Q[x]` up to `fac_deg_max` and `fac_bits_max` (targets 128 and 4096 bits); the decomposition with numerators of degree `< deg q_i` | rational-root + cyclotomic/binomial detection, Yun, modular factorisation + Hensel lifting + factor recombination (van Hoeij for large degree), Euclid / Bezout for coprime blocks | beyond the budgets: `SquareFreeOnly` / `CoprimeBlocks` (still a valid, **relative** decomposition, `UniqueKind::RelativeToFactors`); never "irreducible" without proof |
| `Real` (R) | Q-coefficients or real algebraic numbers (exact) | **complete** over `R`: real roots isolated exactly (Sturm), non-real roots as certified conjugate pairs; every non-linear factor is a quadratic `x**2 + p*x + q` with `p**2 - 4*q < 0` and `p, q` real algebraic (`PfRoot.alg_expr`) | Sturm sequences, certified complex root isolation (7.8), exact sign of `p**2 - 4*q` by interval refinement | `f64` input is `Numeric` (the sign of a *tiny* discriminant is a tolerance decision, flagged) |
| `Complex` (C) | as `Real`, plus `Gaussian` / algebraic complex | **complete**: linear factors only (fundamental theorem of algebra); roots as exact objects when expressible (rational, cyclotomic `exp(2*pi*i*k/n)`, quadratic surds) else `RootOf(min_poly, ball)`; residues by `RootSum` (no explicit roots needed) | factor over `Q`, then split each irreducible factor over `C` | explicit numeric roots only on demand (`Numeric` / `CertifiedBall`) |
| `FiniteField` (F_q) | integer coefficients mod `p`, `q = p**k` | **complete**: squarefree (with the `p`-th-root step when `Q' = 0`), distinct-degree, equal-degree (Cantor-Zassenhaus); multiplicities `>= p` handled by **Taylor / Hasse coefficients** | 7.12 | none beyond the degree budget |
| `Integer` (Z, Egyptian) | integers `a/n` | **complete** when `n` is factored (trial division to `2**20`, Pollard rho); otherwise decomposition **relative to a gcd-free coprime base** of `n` | CRT / Bezout on coprime factors | irreducibility of the base elements |
| `NumberField` (Q(alpha)) | alpha given by its minimal polynomial, `deg <= nf_deg_max` (target 8) | **complete** within the budget: factorisation over `K` by norm (Trager) | 7.12 | beyond budget: falls to `Complex` with `RootSum` and says so |
| `ParamField` (Q(theta)(x)) | `$param` symbols (and transcendental constants as `pi`) | **generic** decomposition over `Q(theta)`; special values by the **locus and branches** of 7.11; factorisation over `Q(theta)` for `<= 2` parameters (target) | 7.11 | for more parameters: generic branch + locus list, flagged; never "valid for all theta" |
| `Laurent` (K[x, 1/x], K[[x]]) | as `Rational` | partial fractions at poles `!= 0`; `x**k` terms form the Laurent polynomial part; coefficient extraction in `K[[x]]` | 7.9, 7.12 | poles at `0` are `LaurentPrincipal` terms |
| `p`-adic `Q_p` | — | **not decided here**: the catalog row (P06.C08) is recognized; factorisation over `Q_p` is a factor-expand peer capability (10.7) | — | `E16051` unless the peer answers |

*Statement of the decision boundary.* Over `Q`, `R`, `C`, `F_q`, `Z` and number fields of bounded degree the problem is **decidable by the stated algorithms** and the PST decides it within budgets; every outcome is a *proved* factor tree or a weaker, explicitly flagged one. The PST does **not** decide: factorisation over fields it cannot represent (`Q_p`, transcendence-degree `> 2` function fields beyond the generic branch), membership of a numerically given polynomial in an exact class (closeness is never evidence of equality: `f64` coefficients stay `Numeric`), and the **infinite** (Mittag-Leffler) expansions of meromorphic functions, which are tabulated and tail-checked only (7.10).

## 7.4 The denominator factorisation ladder (rung 4)

Steps are tried in order; each produces a refinement of the `FactorTree` and may finish the request early.

| Step | Name | Action | Result flag |
| :-: | :--- | :--- | :--- |
| F0 | **Known factored form** | the AST already contains `(x - a)**m * (x**2 + p*x + q)**k * ...` (products of affine, quadratic and binomial powers): read the factors directly, **no algebra**; check pairwise coprimality (`Res != 0`) and irreducibility of the quadratics (discriminant sign) | `Irreducible` if all checks pass over the field, else `CoprimeBlocks` |
| F1 | **Content and monic form** | `Q = c * q`, `q` primitive and monic (Z) / monic (field) | — |
| F2 | **Rational roots and special forms** | rational root theorem with candidate cap (`rr_candidate_max`, target 4096) or modular roots; **binomial** `x**n +- c` and **cyclotomic** `Phi_d` factors by trial division with the cyclotomic table (`d <= 360`, target; catalog `x**n - 1 = prod_(d\|n) Phi_d`); **even / reciprocal** structure (`Q(x) = R(x**2)`, palindromic) flagged to halve the degree | `Irreducible` for found linear/cyclotomic factors |
| F3 | **Squarefree factorisation** (char 0: Yun; char `p`: Yun with the `p`-th root step) | `a_0 = gcd(Q, Q')`, `b_1 = Q/a_0`, `c_1 = Q'/a_0`, `d_1 = c_1 - b_1'`, then `q_i = gcd(b_i, d_i)`, `b_(i+1) = b_i/q_i`, `c_(i+1) = d_i/q_i`, `d_(i+1) = c_(i+1) - b_(i+1)'` (catalog: *Squarefree Factorization (Yun)*): `Q = prod q_k**k` with `q_k` squarefree and pairwise coprime | `SquareFreeOnly` |
| F4 | **Factor-free exit** | for `Hermite` requests and for `BezoutCrt` the ladder may stop here: only the squarefree blocks are needed; the PST **does not factor further unless a later rung demands irreducible factors** | `SquareFreeOnly` / `CoprimeBlocks` |
| F5 | **Irreducible factorisation over the field** | `Rational`: modular + Hensel + recombination; `FiniteField`: DDF + EDF; `NumberField`: Trager; `ParamField`: generic factorisation over `Q(theta)` | `Irreducible` or budget -> `Undecided` (flag) |
| F6 | **Over `R`** | squarefree irreducible factors of each `q_k` split into linear and quadratic factors: real roots by Sturm (exact), the rest paired by conjugation (7.5) | `Irreducible` over `R` |
| F7 | **Over `C`** | each irreducible factor of degree `d > 1` over `Q` gets `d` roots as `PfRoot` handles: closed form if expressible (quadratic surd, cyclotomic), else `RootOf(q, ball)`; residues by `RootSum` | `Irreducible` (linear) |
| F8 | **Numeric fallback with certified clustering** | 7.8 | `NumericRoots` |

**Multiplicity detection.** For **exact** coefficients multiplicity is decided **only** by gcd / squarefree arithmetic (F3), never by closeness of roots. For **inexact** coefficients multiplicity is a *clustering decision* (7.8) and is flagged `Numeric`.

## 7.5 Irreducible quadratic handling (rungs 11, 4)

An irreducible quadratic over `R` appears as `x**2 + p*x + q` with `p**2 - 4*q < 0`; the decomposition has terms `(B_j*x + C_j)/(x**2 + p*x + q)**j`, `j = 1..m` (catalog: *Irreducible Quadratic Rule*, *Repeated Irreducible Quadratic*).

- **Discriminant test**: exact sign of `Delta = p**2 - 4*q` (rational arithmetic; for parametric `p, q` the sign cases become `ParamBranch` kind 5, `Delta > 0` splits into two linear factors, `Delta = 0` is a double root, `Delta < 0` stays quadratic). Over `Q` a quadratic with `Delta > 0` and non-square `Delta` stays **irreducible over Q** but is **reducible over R** (`x**2 - 2`): the field decides.
- **Numerators by Q_i-adic expansion** (catalog: *Q_i-adic Expansion of a Numerator*): for `R` with `deg R < m*deg(Q_i)`, repeated division `R = A_m + Q_i*(A_(m-1) + Q_i*(...))` gives `R/Q_i**m = sum_(j=1..m) A_j/Q_i**j`, `deg A_j < deg Q_i`; cost `m` divisions by `Q_i`.
- **Completing the square** for downstream consumers: `x**2 + p*x + q = (x + p/2)**2 + D**2`, `D**2 = q - p**2/4 > 0`; with `u = x + p/2`: `(B*x + C) = B*u + (C - B*p/2)`. The term carries `(p, q)`; consumers derive `(a, D) = (p/2, sqrt(D**2))` (the IST uses it for `ln` and `atan`, the Laplace engine for `e**(-a*t)` damped sinusoids, section 10).
- **Real/complex conversion** (catalog: *Complex-to-Real Pairing*, *Real Form of a Conjugate Pair*): a conjugate pair of simple poles `r = a + i*b` with coefficient `A` gives `(2*Re(A)*(x - a) - 2*Im(A)*b)/((x - a)**2 + b**2)`; order `j`: `2*Re(A*(x - conj(r))**j)/((x - a)**2 + b**2)**j`. For real `P, Q` the coefficient at `conj(r)` is `conj(A)` (verify invariant, 7.13); the real form has real coefficients.
- **Factors of degree `>= 3` that stay irreducible over `Q`** (cyclotomic `Phi_5`, `x**3 - 2`): term kind `IrredDeg` (`N(x)/q(x)**k`, `deg N < deg q`); it is the `Q`-rational view of the `RootSum` over its roots.

## 7.6 Decomposition methods and the cost-ordered choice (rungs 5-8, 16)

All methods return the unique term list (same field, same degree bound); they differ in cost and in what they need.

1. **Heaviside cover-up** (rung 5; catalog: *Heaviside Cover-Up Rule*, *Partial Fractions in Terms of Q'*): for a simple pole `r` of proper `P/Q`, `A_r = P(r)/Q'(r) = lim_(x->r) (x - r)*P/Q`. Over an extension the residue is the polynomial `N(r) = P(r)*Q'(r)**(-1) mod q_i(r)` and the grouped term is the `Q`-rational `IrredDeg` / `RootSum` data. Large `n`: **rung 16**: subproduct tree and multipoint evaluation of `P` and `Q'` at all roots in `O(M(n) log n)` (catalog: *Fast Partial Fractions*).
2. **Residue / derivative formula for repeated poles** (rung 6; catalog: *Repeated Linear Pole Rule*, *Derivative Formula*, *Method - Taylor Shift*): `A_(r,m-k) = (1/k!) d**k/dx**k [(x - r)**m * P/Q] at x = r`, `k = 0..m-1`, i.e. the **Taylor coefficients** `g_k = [(x - r)**k] g` of the cofactor `g = P/G`, `G = Q/(x - r)**m`. Two implementations, chosen by cost: **(a) internal**: Taylor shift of `P` and `G` by Horner (`O(n^2)`, `O(M(n) log n)` divide-and-conquer), then truncated power-series division to order `m` (`O(m^2)`): cost `O(n*m + m^2)` per distinct root, **valid in every characteristic** because it never divides by `k!` (this *is* the Hasse-derivative form of the catalog rule); **(b) derivative-GST hand-off** (10.6): `d**k/dx**k` of the **symbolic cofactor DAG**, used when the cofactor is a large *parametric* expression whose derivatives share subexpressions (CSE through the GST's hash-consed derivative DAG). (a) is the default for numeric coefficients, (b) for `ParamField` when `m <= m_deriv_max` (target 3); (a) is always the cross-check.
3. **Bezout / Chinese-remainder splitting** (rung 7; catalog: *Bezout Coprime Splitting*, *Chinese Remainder for Polynomials*, *Method - Bezout / Extended Euclid*): `gcd(U, V) = 1`, `S*U + T*V = 1` gives `P/(U*V) = P*T/U + P*S/V` (then reduce numerators mod denominators); for coprime blocks `B_i = q_i**m_i`: `N_i = P*(Q/B_i)**(-1) mod B_i`, followed by the Q_i-adic expansion of 7.5. Needs only a coprime (not irreducible) basis, so it is the method of choice after the **factor-free exit** F4 and for blocks of large degree.
4. **Undetermined coefficients** (rung 8; catalog: *Clearing Denominators*, *Method - Equate Coefficients*, *Number of Unknowns*): `P = sum A_ij*(Q/Q_i**j)`, exactly `deg Q` unknowns, a **square system, always uniquely solvable** (the catalog's uniqueness statement); fraction-free (Bareiss) or modular solving. It is the structural fallback and the **closed-form route for small parametric problems** (`n <= n_ud_max`, target 6) where the symbolic coefficients are wanted as rational expressions in the parameters.
5. **Interpolation forms** (rung 16 / structural): Lagrange (`distinct roots`) and Hermite (confluent) interpolation of `P` at the roots of `Q` with multiplicities (catalog: *Method - Lagrange Interpolation Form*, *Hermite (Confluent) Interpolation Form*).
6. **Substitution and limit tricks** as *determining the last unknown*: `lim x*P/Q` (`deg Q = deg P + 1`), the large-`x` comparison, the differentiation trick `d/da [1/(x - a)] = 1/(x - a)**2` for building repeated-pole rows from simple ones (used by the table generator, not at plan time).

**Method choice** (9.2): table hit -> table; all simple and `n <= tree_threshold_n` (target 256) -> cover-up; all simple and larger -> subproduct tree; repeated linear factors with explicit roots -> internal Taylor/series division; repeated irreducible factors -> Q_i-adic expansion after Bezout; factorisation incomplete -> Bezout/CRT; small symbolic parametric -> undetermined coefficients or derivative-GST; integration -> Hermite first.

## 7.7 Hermite-Ostrogradsky reduction and the logarithmic part (rungs 9-10)

For an integrand `P/Q` (request kind `Hermite` or `IntegrateTerms`) the PST avoids full factorisation where it can (catalog: *Hermite Reduction*, *Horowitz-Ostrogradsky Formula*, *Mack's Linear Hermite Reduction*, *Bronstein*):

1. After rungs 2-3: `integral S dx` termwise (`Poly` term integrated by the IST).
2. **Hermite reduction**: with `B = gcd(Q, Q')`, `D = Q/B` squarefree, find `A` (`deg A < deg B`) and `C` (`deg C < deg D`) with
   `integral P/Q dx = A/B + integral C/D dx`, by the **Ostrogradsky identity** `P = A'*D - A*(B'*D/B) + C*B` (`B'*D/B` is a polynomial), a linear system for the coefficients of `A` and `C` (Mack's linear variant `O(n^2)`), or by the iterative Bezout reduction (`s*v + t*v' = 1`, lower the pole order of `v = q_m` by one each step) which needs only the squarefree factorisation.
3. **Logarithmic part** of `integral C/D dx` (`D` squarefree, monic):
   - if the roots of `D` are explicit (field `Complex` with explicit roots, or all rational): `sum_r (C(r)/D'(r))*ln(x - r)` (catalog: *Trager Log Part via Residues*);
   - else **Rothstein-Trager**: `R(z) = Res_x(D(x), C(x) - z*D'(x))`; the distinct roots `alpha` of `R` are the log coefficients, `v_alpha = gcd(D, C - alpha*D')`, `integral C/D = sum alpha*ln(v_alpha)`; the integral lies in `K(x) + sum c_i ln v_i` with **all `c_i` in `K` iff all roots of `R` are in `K`** (catalog: *Rothstein-Trager Resultant Condition*): the PST reports the **minimal field extension needed** (the splitting field of `R`) in `PfResult.field`;
   - **Lazard-Rioboo-Trager** (no algebraic-extension arithmetic): squarefree factorisation `R = prod R_i**i`, `S_i(z, x)` the degree-`i` subresultant, `integral C/D = sum_i sum_(R_i(alpha)=0) alpha*ln(S_i(alpha, x))`.
4. **Real form** (catalog: *Real Form of Complex Logs*): a conjugate pair with residue `c = u + i*v` gives `u*ln((x - a)**2 + b**2) - 2*v*atan((x - a)/b)`.

The reply to the IST (10.1) carries `(rational_num, rational_den)` = `(A, B)`, the term list of `C/D` (or the Rothstein-Trager data), the residue coefficient field and the excluded real poles; the IST assembles the antiderivative, the constants of integration per interval, and verifies by differentiation. **Definite integrals over `R`** (class `ID`): for `deg Q >= deg P + 2` and no real zero of `Q` the value is `2*pi*i*sum_(Im r > 0) Res(P/Q, r)` (class `RC` rows): the PST supplies the **upper-half-plane pole list with residues** (exact via `RootSum`/closed forms) and the RST (10.2) owns the contour guard.

## 7.8 Numeric roots with certified clustering (rung 15, step F8)

Used when the input is inexact, or exact factorisation exceeded its budget and `allow_numeric_fallback = 1`. **Never used to *decide* multiplicity of exact input.**

1. **Approximate roots** by Aberth-Ehrlich simultaneous iteration (companion-matrix eigenvalues as the starting guess for small `n`; Durand-Kerner as the cross-check), in extended precision (`np_precision_bits`, default 128, doubled on failure up to `np_precision_max`).
2. **Inclusion discs**: for any `z` with `Q'(z) != 0` there is a root within `n*|Q(z)/Q'(z)|` (from `Q'/Q = sum 1/(z - r_i)`); each approximation `z_i` carries that radius.
3. **Clustering**: discs that intersect are merged into one **cluster**; a union of `k` discs disjoint from the others contains exactly `k` roots (Gerschgorin-type theorem for the Weierstrass corrections), cross-checked by the winding number of `Q` on a circle through the RST `count_zeros` hand-off (10.2). A cluster whose diameter is below `cluster_tol_rel` (default `1e-6`) times the scale and whose root count is `k` is reported as **one root of multiplicity `k` with `status = Cluster`**; larger clusters stay `k` distinct simple roots.
4. **Conditioning** (catalog: *Multiple Root Sensitivity (Wilkinson)*, *Residue Conditioning*): a coefficient perturbation `eps` moves a `k`-fold root by `O(eps**(1/k))` and clustered simple poles have residues of size `1/prod |r_i - r_j|` that nearly cancel. The plan records `kappa` (9.4) and, above `kappa_block_threshold`, applies the **Stable Conversion Strategy**: keep the cluster as a **`Cluster` term** (block partial fractions, a factor of degree `k` kept unsplit with numerator of degree `< k`) instead of `k` huge-coefficient simple terms.
5. **Residues** from the product form `A_i = P(r_i)/(a_n * prod_(j != i) (r_i - r_j))` (catalog: *Residue Computation from Roots*), accurate when the roots have high relative precision; results are `Numeric` or `CertifiedBall` (interval residues from the inclusion radii) and **stamped by ball check** (8.4).

## 7.9 Domain forms: Laplace, Z, Fourier, generating functions (rung 12)

The PST produces the **decomposition in the form the domain engine tables**; the transform engines own the inverse tables (10.3).

- **`SDomain` (Laplace)**: proper `F(s) = P/Q` expanded over `s - p_k` (poles with orders) or, for the `Real` form, with second-order sections `(C*s + D)/((s + a)**2 + w**2)**j`, `a = -Re p`, `w = Im p > 0`. The polynomial part `S(s)` becomes `delta**(k)` terms (catalog: *Improper F(s) in Laplace*). **Stability** is a by-product (all `Re p < 0`), exact for exact roots, `Unknown` if a certified ball straddles `Re = 0`. The simple-pole case is the **Heaviside expansion** `sum P(p_k)/Q'(p_k)*e**(p_k*t)`, the general case `sum Res [F(s)*e**(s*t)]`.
- **`ZDomain` / `ZInvDomain`**: expand `X(z)/z` (to get `z/(z - p)` forms) or write `X` in `z**(-1)` with terms `A/(1 - p*z**(-1))**j` (catalog: *Z-Transform PFE Program*). The request carries the **ROC** `(roc_kind, roc_lo, roc_hi)`; each pole is classified by `|p|` against the annulus: poles **inside or on the inner boundary** contribute causal terms `A*C(n + j - 1, j - 1)*p**n*u[n]`, poles **outside** contribute anti-causal terms `-A*...*u[-n - 1]`; a ROC that contains a pole modulus is invalid (`E16054`). Terms `z**k` of the polynomial part are advances `delta[n + k]`.
- **`WDomain` (Fourier, spectral factorisation)**: `S(w) = N(w**2)/D(w**2)` decomposed with `s = i*w`: poles in the open left half-plane give the causal factor, `H(i*w)*H(-i*w)` pairs `p` with `-conj(p)`; poles on the axis are *not* decomposed (distribution / principal-value territory, handed to the Fourier engine as `OnPoleBoundary`).
- **`GenFun` (rational generating functions)**: `A(x) = P(x)/Q(x)` with `Q(0) = 1` (catalog: *Rational Generating Function Theorem*): the **recurrence order** is `d = deg Q_reduced` after rung 2 (not `deg Q` before cancellation); `Q = prod_i (1 - r_i*x)**m_i` with `r_i` the reciprocal roots (roots of the characteristic polynomial `z**d - c_1*z**(d-1) - ... - c_d`); the closed form is `a_n = sum_i sum_(j=1..m_i) alpha_ij*C(n + j - 1, j - 1)*r_i**n`, valid for all `n >= 0` when `deg P < deg Q`; for `deg P >= deg Q` the closed form of the proper part `R/Q` still holds for all `n >= 0`, the finite head `[x**n] S` (`n <= deg S`) is added to it, and the order-`d` recurrence itself holds only for `n > deg S`. **Dominant-pole asymptotics** `a_n ~ c*n**(m-1)*r**n/(m-1)!` for a unique pole of minimal modulus, and `2*|alpha|*rho**n*cos(n*theta + arg alpha)` for a conjugate dominant pair. The inverse direction (a sequence of `2d` terms to `Q`) is Berlekamp-Massey / Hankel (10.4).

## 7.10 Meromorphic expansions, matrices, Pade and learned models

- **Mittag-Leffler rows (`ML`, 43 leaves)**: `pi*cot(pi*z)`, `pi*csc(pi*z)`, `coth`, `Gamma`, `psi`, `Beta` and the reciprocal-sum identities are **infinite pole expansions**, never algorithmically generated. The PST matches them by PHF and exposes the **pole lattice** (locations, residues) to the RST (sum kernels) and the series engine; the stamp is `TailChecked`: a truncated sum at `N` terms compared with the function at deterministic sample points together with the integral-comparison tail bound (`sum_(n > N) 2*|z|/(n**2 - |z|**2)`), `Exactness::Numeric`. A request that is *not* a catalog row (an arbitrary meromorphic function) is `E16051`.
- **Matrix resolvent** (`Matrix` nodes): `(s*I - A)**(-1) = sum_k sum_(j=1..m_k) (A - lambda_k*I)**(j-1)*P_k/(s - lambda_k)**j` (catalog: *Matrix Resolvent Spectral PFE*, *Resolvent Decomposition*), `m_k` the size of the largest Jordan block (from the minimal polynomial, eigen hand-off 10.7), `P_k` spectral projectors (`prod_(j != k)(A - lambda_j*I)/(lambda_k - lambda_j)` when diagonalizable); coefficients are `MatrixCoeff` terms; Gilbert modal form `D + sum R_k/(s - lambda_k)` with `rank R_k` = multiplicity of the mode.
- **Pade / continued fractions / AAA / vector fitting** (`PoleResidueModel`): the PST decomposes a given rational approximant (it does not *construct* it: the functional-approximation engine does) into `S(x) + sum rho_k/(x - x_k)`; it flags **Froissart doublets** (`|rho_k| < froissart_tol` and a zero within `delta`) and offers the cleaned model, `Numeric` (catalog: *Froissart Doublets*, *Sensitivity of Poles of Rational Approximants*).
- **Foster / Cauer, Prony / ESPRIT (class `SC`)**: structural rules over the term list (positive residues on the negative real axis for RC; conjugate pairing into real second-order sections for parallel IIR form).

## 7.11 Multivariate and parametric cases: generic versus special parameter values

**Parametric (one main variable `x`, parameters `theta`).** Work over `K(theta)`:

1. normalise (gcd in `K(theta)[x]`), factor over `K(theta)` (generic), build the generic term list; the result is valid on the Zariski-open set where the multiplicity pattern is constant (catalog: *Parametric Partial Fractions (generic vs special)*, *Rational Functions over Function Fields*).
2. **Locus** (hypersurfaces in `theta` where structure changes): `L_lc = lc_x(Q)` (degree drop); `L_disc = Disc_x(Q_sf)` = resultant of `Q_sf` and `Q_sf'` (**root collisions**: coefficients blow up like `1/(a - b)**k` and merge into higher-order terms, catalog rows *Parametric limit and confluence*); `L_res = Res_x(P, Q_sf)` (**cancellation**: a pole disappears); stratification of `gcd(Q, Q')` degree by the first nonvanishing subresultant (multiplicity patterns); sign cases of the discriminants of quadratic factors (5) and the explicit reducibility conditions of binomial / quadratic families (4) (general factor-pattern changes of high-degree factors are *not enumerable* and are recorded only as a flag).
3. **Branches**: for each locus component that is a hypersurface in `<= 2` parameters, **specialise and decompose** (recursion depth `<= 2`) giving `ParamBranch` entries with their conjunction of `ParamCond`; otherwise the generic branch plus the locus list with the flag `kind != 0` unresolved.
4. **Run-time guard** `PF_REGION_GUARD` selects the branch from the parameter values; evaluation on a locus component with no special branch raises `E16054`.
5. **Confluence consistency** (test plan 18.4): the special branch must equal the limit of the combined generic terms as the parameters approach the locus (Hermite interpolation as the limit of Lagrange interpolation); both are verified independently by recombination.

**Multivariate (Leinartas).** `f in K(x_1, ..., x_n)`: (catalog: *Leinartas Decomposition Theorem*) rewrite as a sum of terms `P_i/(q_i1**e_i1 * ... * q_ik**e_ik)` whose denominator factors have a common zero and are algebraically independent (hence `k <= n`). Step 1 (*Nullstellensatz*): factors without a common zero satisfy `1 = sum h_i*q_i`, so `1/(q_1...q_k) = sum h_i/prod_(j != i) q_j` (a Macaulay-matrix linear system, degree cap `leinartas_deg_max`, target 8). Step 2 (*algebraic dependence*): Jacobian rank detects dependence, a minimal annihilating polynomial rewrites the product. Step 3 (*Gordan / linear relations*): for linear forms with `l_3 = l_1 + l_2`: `1/(l_1*l_2) = (1/l_3)*(1/l_1 + 1/l_2)`. Each step strictly reduces the number of denominator factors or the degree, so the procedure terminates; on a budget hit the result carries **`complete = 0`** (a valid identity, not claimed Leinartas-reduced). Already-reduced shapes (`P(x, y)/((x - a)*(y - b))`, `P/(q(x)*r(y))`) are returned as `MultiVar` terms unchanged. Verified by recombination in `K[x_1, ..., x_n]` and by the six catalog identity rows (e.g. `1/(x*y) = (1/(x + y))*(1/x + 1/y)`). A request that fixes all but one variable is a parametric request in the remaining one (`ParamField`).

## 7.12 Finite fields, integers, number fields, Laurent rings (rung 14)

- **`F_q[x]`** (catalog: *Finite-Field PFE over F_q[x]*, *Over F_p*, *Frobenius Example*): same Euclid + Bezout structure; the **formal derivative can vanish** (`Q' = 0` when `Q` is a `p`-th power: `Q = R(x**p)`, coefficients `p`-th roots by Frobenius), so Yun is run with the `p`-th-root step; **multiplicity `>= p`** makes the factorial `1/k!` meaningless, so the engine uses the Taylor / Hasse form (7.6, item 2) which holds in every characteristic. Example (checked, 17.7): over `F_2`, `1/(x**3*(x + 1)) = 1/x**3 + 1/x**2 + 1/x + 1/(x + 1)`, where the third coefficient is the second Hasse coefficient `D**(2)[1/(x + 1)](0) = 1`, not `(1/2!) g''(0)`. `1/(x**p - 1) = 1/(x - 1)**p`; `1/(x**p - x) = -sum_(a in F_p) 1/(x - a)`.
- **`Z` (Egyptian / Farey splitting)** (catalog: *Over Z*, *Egyptian / Farey Splitting*): for coprime `b, c`, `a/(b*c) = u/b + v/c` with `u*c + v*b = a`; for `n = prod p**k`, `a/n = sum a_p/p**k mod 1`, `a_p = a*(n/p**k)**(-1) mod p**k` (unique); example `7/15 = 2/3 + 4/5 - 1`.
- **Number field `Q(alpha)`**: factorisation over `K` by the norm method within `nf_deg_max`; the decomposition has `K`-rational numerators; the splitting field gives linear denominators only.
- **Laurent / power-series rings**: in `K[x, 1/x]` partial fractions act at poles other than `0` and `infinity`, the `x**k` terms form the Laurent polynomial part; in `K[[x]]` a unit-quotient `P/Q` with `Q(0) != 0` has poles at the (nonzero) roots of `Q` and coefficients by the coefficient rule (7.9).

## 7.13 Invariants and cheap necessary checks

Used by the verifier as **early rejectors** and as `InvariantChecked` evidence (never sufficient alone for `Exact`):

| Invariant (catalog) | Statement | Use |
| :--- | :--- | :--- |
| Sum of residues | proper `P/Q`: `sum A_(r,1) = lim x*P/Q`; `deg Q >= deg P + 2` gives `0` | determines the last unknown; catches a lost term |
| Euler-Jacobi | `sum r**k/Q'(r) = 0` for `0 <= k <= n - 2`, `= 1/lc(Q)` for `k = n - 1` (distinct roots) | cheap check of `P(r_i)/Q'(r_i)` |
| Value at a point | substitute any non-pole `x` into both sides | arithmetic-error detector |
| Real coefficients | poles real or conjugate, residues at conjugate poles conjugate | real-form conversion check |
| Parity | even `P/Q`: poles `+-r` with `A(-r) = -A(r)` (simple poles) | halves the work in the `u = x**2` fusion |
| Degree of polynomial part | `deg S = deg P - deg Q` | structural |
| Logarithmic derivative | `Q'/Q = sum m_i/(x - r_i)` | multiplicity pattern cross-check |

---

# 8. COMPOSITION, VALIDITY CONDITIONS, UNIQUENESS & VERIFICATION

## 8.1 Result composition over the tree

| Node | Composition rule | Notes |
| :--- | :--- | :--- |
| `c*f` | scale every term and the polynomial part | `c` free of `x`; a parametric `c` adds the condition `c != 0` |
| `f + g`, `f - g` | **merge by `(root, power)`**; add polynomial parts; drop cancelled terms | uniqueness theorem; fields joined (7.2) |
| `f * g` | recombine, then decompose; **disjoint poles**: product of principal parts reduced by Bezout (cheaper than recombining) | the product of two proper fractions is proper (catalog: *Degree of Polynomial Part after Operations*) |
| `f / g` with `g` rational | `f * (1/g)`: the denominator becomes `Q_f * P_g`; cancellation (7.2) removes common factors; zeros of `P_g` become new poles | adds the conditions `P_g != 0` |
| `f(a*x + b)` | poles `r -> (r - b)/a`, coefficients `A/(a**k)`: **term-wise substitution**, no re-decomposition | exact; shape key unchanged |
| `f(g(x))`, `g` polynomial of degree `d >= 2` | not term-wise: recombine then decompose (the pole count multiplies by `d`) | |
| `d/dx f` | term-wise: `d/dx [A/(x - r)**j] = -j*A/(x - r)**(j+1)`; the polynomial part differentiates (catalog: *Derivative of PFE*) | offered to the derivative GST (10.6) |
| `integral f dx` | term-wise: `A/(x - r)` -> `A*ln(x - r)`, `A/(x - r)**j` -> `-A/((j - 1)*(x - r)**(j-1))`, quadratics by the IST rows (10.1); with Hermite when factorisation is incomplete (7.7) | the IST owns constants of integration |
| transforms | term-wise through the transform engine's table (10.3) | ROC decides sides |
| `sum_n f(n)` | telescoping if the terms cancel (`1/(n*(n + k)) = (1/k)*(1/n - 1/(n + k))`), else generating-function / RST sum kernel | |

## 8.2 Validity regions, excluded poles, parameter conditions

Every `PfResult` carries a `PfRegion`:

- **Identity domain**: the decomposition equals the input as rational functions (an identity in `K(x)`), so it holds for all `x` that are not poles; `excluded_poles` lists the poles and the **removable points** removed by cancellation (`Cancelled`).
- **Field**: the field the factor tree holds over; a consumer requiring a different field gets `E16054` (a `Real` plan cannot be consumed as `Complex` without conversion by rung 11/7.5 in reverse).
- **Parameter conditions** (`conds`): the conjunction under which the term list is the decomposition: `lc != 0`, `Disc != 0`, `Res(P, Q) != 0`, sign conditions; plus `branches` for the structural alternatives (7.11).
- **ROC / strip** for transform forms: the annulus or half-plane that fixes which poles are causal; the plan is only valid for that ROC (`E16054` otherwise).
- **Numeric parameter ranges** from `$param` declarations are intersected with the conditions; a range that provably excludes the locus makes the generic branch the only one (no branch dispatch at run time).

## 8.3 Conventions

- **Normal form**: monic denominators; numerators reduced modulo the denominator factor (`deg A_ij < deg Q_i`); rationals in lowest terms; no `(a - x)` factors (sign moved to the coefficient).
- **Deterministic term order**: the polynomial part first; then factors by the field-specific root order: `Rational` / `FiniteField` by `(deg q_i, coefficient vector lexicographic)`, `Real` / `Complex` by `(Re, Im, then multiplicity)` with the upper member first inside a conjugate pair; inside one factor by **power ascending** `k = 1..m` (catalog order).
- **Complex versus real form**: `Real` plans never contain complex coefficients; `Complex` plans keep conjugate pairs adjacent and mark `conj_of`.
- **Symbol naming in `value_expr`**: the request's main variable keeps its AST name; parameters keep their `$param` names; no generated names appear in public results.
- **`Cluster` terms** are always labelled; a consumer may never silently split them.

## 8.4 Verification stamps (soundness contract)

Every result is stamped before publish (Stage E). The strongest applicable stamp is used, in this order:

| Stamp | Check | Strength | Supports `Exactness` |
| :--- | :--- | :--- | :--- |
| `Recombined` | multiply through: `S*Q + sum A_ij*(Q/Q_i**j) == P` as polynomials in `K[x]` (or `K(theta)[x]`); every term is expressed in its **`Q`-rational view** (`IrredDeg`) so that no algebraic number arithmetic is needed; cost `O(M(n) log n)` with a product tree | **exact, deterministic** | `Exact` (and `ExactAlgebraic` when roots were handled as `RootOf` through their rational grouping) |
| `PointChecked` | evaluate `P/Q` and the term sum at `k` pseudo-random points of a sample set of size `N` in the field (extension field when `|K|` is small), exact arithmetic; one-sided error `<= (d/N)**k` by the Schwartz-Zippel lemma, `d = max(deg P, deg Q)` bound | **randomized**, bound recorded | `Exact` only if `err_bound <= 2**-60` (default `k` chosen to meet it; section 17.8 numbers) and recombination exceeded `recomb_deg_max` |
| `ModularChecked` | recombine modulo several large primes (CRT-free); coefficient swell avoided | exact modulo the primes, probabilistic overall | `Exact` with the product of primes exceeding the coefficient bound, else as `PointChecked` |
| `BallChecked` | interval/ball arithmetic residual `max |P/Q - sum terms|` at deterministic sample points, enclosure below `tol` | rigorous for the balls used | `CertifiedBall` |
| `Tabulated` | catalog row applied without instantiation (identical canonical key, integer data) and `trust_table = 1` | catalog trust (default **off**: rows are verified like any other instance) | as the row (`Exact`) |
| `InvariantChecked` | the necessary conditions of 7.13 (sum of residues, Euler-Jacobi, conjugate symmetry) | **partial** | never `Exact` alone |
| `TailChecked` | Mittag-Leffler rows: truncated sum + tail bound at sample points | numeric, bounded | `Numeric` |

**Rules.** (1) `Unverified` results are not published unless `allow_unverified = 1`. (2) A failed stamp discards the candidate and the ladder continues (`E16053` only when every candidate failed). (3) Row instances from the table are verified by recombination exactly like algorithmic results (parameter unification can bind a row wrongly; the stamp is the safety net). (4) Parametric results are verified symbolically by recombination in `K(theta)[x]` **and** by `PointChecked` at random parameter values drawn away from the locus. (5) The stamp is **never upgraded** by downstream engines.

## 8.5 Exactness lattice and uniqueness statement

- **`Exactness`**: `Exact` (all coefficients and roots rational / explicit exact closed forms) `<` `ExactAlgebraic` (roots as `RootOf` / `RootSum`; identities exact in the algebraic closure) `<` `CertifiedBall` (numeric with rigorous enclosures) `<` `Numeric` (floating point with an error estimate). A result carries the **worst** exactness of its terms; composition takes the worst of its operands.
- **`UniqueKind`**: `Unique` when the factor tree is `Irreducible` over the stated field and the degree bound `deg A_ij < deg Q_i` holds (catalog: *Uniqueness under Degree Constraint*); `RelativeToFactors` when the blocks are only coprime or squarefree (the decomposition is unique *for those blocks*, and refining a block changes the term list); `NotUnique` when the caller asked for a normalisation without the degree bound (e.g. an arbitrary numerator split).

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Merge-by-pole instead of common denominators** (7.2): decomposing `sum f_i` term-wise avoids forming a denominator of degree `sum deg Q_i` and reuses cached factor trees of the shared `Q_i`.
- **Factor-tree sharing**: one `FactorTree` per distinct canonical `(Q, field)`; pipelines with repeated stages hit it.
- **Shared subproduct tree**: for a decomposition with many simple poles the subproduct tree of the roots is built once and reused for `P`, `Q'` evaluation and for the inverse (summation) direction.
- **Reduction by symmetry**: even/odd/reciprocal `Q` decomposes in `u = x**2` (degree halves), real-coefficient plans compute only the upper half-plane of conjugate pairs.
- **Early exits**: table hit; proper rational with all-linear known factors and all simple (cover-up with no factoring); improper with `Q` of degree 1 (synthetic division, no decomposition).
- **Speculation**: for integration requests with `m_max >= 2`, **Hermite-first** and **full-factor** may race when their cost estimates are within a factor 2 (12.1); the verified result with the lower rung value wins (12.6).

## 9.2 Cost model and method dispatch

Inputs per request: `n = deg Q`, `k_f` = number of distinct factors, `m` = maximal multiplicity, `B` = coefficient bit size, `t` = number of parameters, field cost class `w_F` (`Rational` 1, `Real` 2, `Complex` 3, `FiniteField` 1, `NumberField` 4, `ParamField` 3), `M(n)` = polynomial multiplication cost (`n log n` with FFT-class, `n**2` schoolbook below `n = 32`, target).

| Method | Cost (model units, `c_t = 8` the tree constant, target) | Needs |
| :--- | :--- | :--- |
| table | `1` + `deg` for unification | row |
| cover-up (all simple) | `2*n**2` (Horner `Q'`, `P` at each root) | explicit roots or `RootSum` |
| subproduct-tree cover-up | `c_t * n * log2(n)**2` | explicit roots, `n >= tree_threshold_n` |
| derivative / Taylor-shift (per distinct root) | `n*m_i + m_i**2` summed | explicit roots, repeated |
| Bezout / CRT | `M(n) * log2(n)` | coprime blocks |
| undetermined coefficients | `(2/3)*n**3 * B` | none |
| Hermite (Mack) | `n**2` linear solve, or `M(n)*log2(n)*m` Bezout | squarefree factorisation |
| Rothstein-Trager | resultant `O(n**3)`; LRT avoids extension arithmetic | `D` squarefree |
| factorisation `Q` | `w_F * F(n, B)` (modular + Hensel: `n**4`-class below van Hoeij, polynomial above) | — |
| numeric roots | `n**2 * sweeps * precision_factor` | — |

*Computed* crossover (cover-up against the subproduct tree, `c_t = 8`): `n = 8`: `128` vs `576`; `n = 64`: `8192` vs `18432`; **`n = 256`: `131072` vs `131072` (equal)**; `n = 1000`: `2,000,000` vs `794,536` (tree about `2.5` times cheaper). Hence the **target** `tree_threshold_n = 256`.

Dispatch (first match wins; every "needs" is a *decided* property of the factor tree, never a guess):

1. A table row verifies -> `Table`.
2. `Linearity` when the request is a sum -> children (merge).
3. `deg P >= deg Q` -> divide, continue on the remainder.
4. Integration request, `m >= 2` (or squarefree factorisation only) -> **Hermite first**; log part by residues if roots are explicit (`n <= 6` or all rational), else Rothstein-Trager / LRT.
5. All simple, roots explicit: `n < tree_threshold_n` cover-up, else subproduct tree.
6. Repeated linear factors with explicit roots -> Taylor-shift series division (derivative GST only for large *parametric* cofactors, `t >= 1`, `m <= m_deriv_max`).
7. Repeated irreducible quadratics / higher irreducibles, or only `CoprimeBlocks` -> **Bezout / CRT** then Q_i-adic expansion.
8. Parametric with `n <= n_ud_max` (target 6) and closed-form coefficients requested -> undetermined coefficients (possibly raced against rung 6).
9. Inexact input, or the factor ladder hit its budget -> numeric roots (7.8) + cover-up on the balls.
10. Nothing fits -> `E16051` (or `E16055` in strict-irreducible mode).

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed polynomial sub-DAGs give automatic CSE: the same numerator or denominator appearing in two requests is normalised, factored and decomposed once. Canonicalization before planning: expand products of polynomials to dense/sparse coefficient arrays (only inside a request, never in the AST), cancel `gcd`, move content, canonical sign (`(a - x)` to `-(x - a)`), canonical ordering of factors by `(degree, coefficient vector)`; **never** across a `$param` boundary (a parameter stays symbolic until a branch needs a value). Rewrites never change the field: a request over `Rational` stays over `Rational` even if the factor tree could be refined over `Real` (a refinement is a *new* request).

## 9.4 Decomposition for analysis, a different form for evaluation

A pole-residue sum can be a bad *evaluation* representation (catalog P07.C01: *Cancellation in Evaluation*, *Stable Conversion Strategy*, *Barycentric Form*, *Chebyshev Basis vs Partial Fractions*). The planner estimates `kappa(x) = sum_i |A_i/(x - r_i)**j| / |f(x)|` at deterministic sample points and records the maximum:

| `kappa` | Emitted evaluator |
| :--- | :--- |
| `<= kappa_emit_max` (target `1e6`: loses at most 6 of 16 digits) | the decomposed sum (Horner per term) |
| `kappa_emit_max < kappa <= kappa_block_threshold` (target `1e8`) | the original **factored / Horner** form `P/Q` (evaluation), decomposition kept for analysis |
| `> kappa_block_threshold` (exact clustered poles) | **block** terms (`Cluster`) for numeric input; for exact input the exact decomposition is kept and the evaluator is the **barycentric** form |

*Example, computed*: `1/((x - 1)*(x - 1.001))` has residues `-1000` at `1` and `+1000` at `1.001`; at `x = 3`: value `0.25012506253`, pole-residue sum `0.25012506253125` with `kappa = 3999`, about 3.6 digits of cancellation; with `1.001` replaced by `1 + 1e-7` the residues are `+-1e7` and `kappa = 4.0e7`, above `kappa_emit_max` (factored form emitted).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow one protocol:

```vetra
$struct: PstHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # PstPeer: 0 Deriv, 1 Integral, 2 Residues, 3 Laplace, 4 Z, 5 Fourier, 6 Mellin, 7 Series, 8 Sequences, 9 Limits, 10 FuncApprox, 11 FactorExpand, 12 Solve, 13 Eigen, 14 Hankel
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16058; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache for the next one. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals (same incremental rule as the GST). Peer sibling engines are written in parallel; their file names follow the `<catalog>-shadow-tree-engine.md` convention.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Integral engine (IST) | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 2 | Residue engine (RST) | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 3-6 | Laplace, Z, Fourier, Mellin | [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md) |
| 7-8 | Series, sequences | [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md) |
| 9 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 10 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../functional-approx/functional-approx.md) |
| 11-13 | Factor/expand, solve, eigen (primitive providers) | [`factor-expand.md`](../algebra/factor-expand/factor-expand.md), [`solve.md`](../algebra/solve/solve.md), [`eigen.md`](../linear-algebra/eigen/eigen.md) |
| 14 | Hankel transform | [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) |

The **canonical requests** the other engines send to the PST are defined here; they are a **superset** of the dialects the IST (`PfRequest`, `PfTerm`, `PfReply`) and the RST (`PfRequest`, `PfReply`) already use: the field names and the kind values `0, 1, 2` of `TermKind` and the `field` values `0, 1` are unchanged, every extension has a zero default, so existing callers keep working.

```vetra
$struct: PfRequest {
    u32 numer; u32 denom;          # handles: polynomials over Q(params), or expression DAG nodes (the PST normalizes)
    u32 var; u8 field;             # PfField: 0 real form (atan/ln of real quadratics), 1 complex (linear factors), 2.. as in section 3
    u8 hermite_first;              # 1: return rational part + squarefree-denominator remainder (Hermite) before decomposing
    u8 want;                       # 0 decomposition, 1 integration terms, 2 principal parts only, 3 residues only, 4 domain form, 5 derivative terms
    u8 domain_form;                # PfDomainForm (0 Plain)
    u8 roc_kind; f64 roc_lo; f64 roc_hi;     # ROC / strip for transform forms (0 none, 1 causal, 2 anticausal, 3 annulus)
    u8 strict_irreducible;         # 1: SquareFreeOnly is E16055 instead of a flagged result
    u8 float_policy;               # 0 Numeric, 1 Rationalize, 2 Dyadic (4.2c)
    u64 tc;
}
$struct: PfReply {
    u32 rational_num; u32 rational_den;      # Hermite rational part A/B (0/1 when not requested)
    $arr[PfTerm] terms; $arr[u32] residue_coeffs;      # residue_coeffs[k] = coefficient of 1/(x - r) (power 1) = Res(R, r)
    PfRegion poles_excluded;                 # same box layout as the IstRegion / RstRegion of the callers
    u8 field_used; u8 exactness; u8 unique; PfStamp stamp;
    u8 status;                               # 0 ok, 1 partial (flagged completeness), 2 non-rational, 3 budget, 4 stale peer
}
```

## 10.1 Integral engine (IST): rational integrands (rungs 9-10, classes `IR`, `IA`, `ID`, `DM`)

Request: `PfRequest { want = 1, hermite_first = 1, field = 0 | 1 }`. The IST sends class-`R` integrands and the `R`-class results of its Euler / Weierstrass / `e**x` substitutions (IST 7.8, 10.2). Reply: `(A, B)` (rational part), the term list of the squarefree remainder `C/D` (linear terms with residue coefficients, quadratic terms `(Bx + C)/(x**2 + px + q)**k` with `k = 1` only after the reduction), the **field of the log coefficients** (the splitting field of the Rothstein-Trager resultant) and the **excluded real poles** as the region. The IST integrates termwise (`A*ln|x - r|`, `-A/((j - 1)*(x - r)**(j-1))`, `ln`/`atan` for quadratics via the P05.C02 rows and the reduction `I_n`), places constants of integration per interval between real poles, and **verifies by differentiation**. For definite integrals over `R` the reply is the **upper-half-plane pole list with exact residues** for the RST (10.2) plus the real-pole list for principal-value handling. **Reverse**: the PST asks the IST for antiderivatives of quadratic terms only through the catalog rows it already shares; it never asks the IST to integrate a rational function (that would be a cycle; guard: `request_id` depth 1).

## 10.2 Residue engine (RST): principal parts, poles, certification

**RST asks the PST** (`field = 1`): the **pole list with orders**, principal parts `A_j/(x - r)**j` (the *Laurent coefficients `c_(-j)`* of the catalog rule *Partial Fraction Coefficient = Residue*), and `residue_coeffs`; the PST answers exactly (explicit, cyclotomic, or `RootSum` handles). **PST asks the RST** (optional rungs): (i) **`count_zeros(Q, contour)`**: the argument-principle count used to certify cluster root counts (7.8); (ii) the **Cauchy coefficient integral** `A_(r,j) = (1/(2*pi*i)) oint (x - r)**(j-1) P/Q dx` by the trapezoid rule on a certified circle as an **independent numeric stamp** (`BallChecked`) for ill-conditioned numeric decompositions; (iii) none of its closed-form residue logic: for rational functions the PST's cover-up and Taylor-shift rungs are authoritative, and the RST cross-checks (catalog `P06.C06`: *Residue Theorem for Rational Functions*, *Sum of All Residues*, *Residue at Infinity*). Sum-of-residues invariants (7.13) are shared.

## 10.3 Laplace, Z, Fourier, Mellin engines (inverse transforms of rational transforms)

```vetra
$struct: PfPole  { u32 loc_expr; f64 re; f64 im; u16 order; u8 side; u8 status; }       # side: 0 causal / left-sided / inside, 1 anticausal / outside, 2 on the boundary (not decomposed)
$struct: PfTransformRequest { u8 kind; u32 F; u32 var; u32 tvar; u8 form; u8 roc_kind; f64 roc_lo; f64 roc_hi; u8 real_form; u64 tc; }
# kind: 0 InvLaplace, 1 InvZ, 2 InvFourier, 3 spectral factorization, 4 Mellin pole list; form: PfDomainForm
$struct: PfTransformReply   { u32 poly_part; $arr[PfTerm] terms; $arr[PfPole] poles; u8 stable; PfRegion validity; PfStamp stamp; u8 status; }
```

The transform engine **owns the inverse tables** (rows `L**(-1){...}`, `Z**(-1){...}` and the `inv-*` catalogs) and the PST **owns the decomposition into the form those tables key on**: Laplace `A/(s - p)**j` and `(C*s + D)/((s + a)**2 + w**2)**j` with the polynomial part as `delta**(k)` terms (the Laplace engine maps `(1/(s - p)**m)` to `t**(m-1)*e**(p*t)/(m-1)!`); Z `X(z)/z` or `z**(-1)` forms with **per-pole `side` computed from the supplied ROC**; Fourier: causal/anticausal split by pole half-plane with poles on the axis flagged for the engine's distribution rules; Mellin: the pole list of rational kernels `1/(1 + x**n)` (roots of unity, class `CY`) with residues for the keyhole closure. **Reverse direction**: a transform engine whose table misses sends the request here; the PST returns the term list and the transform engine closes it. The **round-trip stamp** of the transform engine (forward transform of the answer recovers `F`) stays theirs; the PST contributes `stable` (all poles in the open left half-plane / inside the unit circle, exact for exact roots).

## 10.4 Series and sequences engines (coefficient extraction, recurrence order)

```vetra
$struct: GfRequest { u32 numer; u32 denom; u32 var; u32 n_var; u8 want; u16 n_terms; u64 tc; }     # want 0 closed form, 1 recurrence only, 2 asymptotics, 3 head terms
$struct: GfReply   { u32 coeff_program; u16 order; u32 char_poly; u32 head_poly; u32 valid_from; f64 dom_modulus; u16 dom_mult; u32 dom_coeff; PfRegion validity; u8 status; }
```

The series/sequences engine asks for the **closed form** `a_n = sum alpha_ij*C(n + j - 1, j - 1)*r_i**n` (`coeff_program`), the **recurrence order** `d` and characteristic polynomial, the finite head `head_poly = S` (polynomial part) and `valid_from = deg S + 1` for the recurrence, and the **dominant-pole asymptotics** (`dom_*`). The PST uses the series engine for the **stamp**: the first `N = max(2d + 8, 32)` coefficients by power-series division must equal the closed form (a deterministic check of the generating-function identity to order `N`, in addition to recombination). **Reverse**: the sequences engine's Berlekamp-Massey / Hankel reconstruction sends `(Q, P mod x**d)` here for the decomposition of the recovered rational function (the PST is the *decompose* half of the loop; reconstruction stays there).

## 10.5 Limits engine

**Limits asks the PST**: limits of a rational function at a finite point or at infinity are answered **exactly** from the normalised form without series: at `x -> r`: `ord_r(P) - ord_r(Q)` and the ratio of leading Taylor coefficients (`LimitReply { kind, leading_coeff, leading_exp }` compatible: `kind 0` finite for `ord >= 0`, `1` infinite for `ord < 0`); at `x -> inf`: `deg P - deg Q` and `lc(P)/lc(Q)`; the polynomial part gives asymptotic comparison (`x + 1 + 2/(x - 1)`: slant asymptote `x + 1`). **PST asks the limits engine**: the **confluence limit** `lim_(b->a)` of the combined generic terms against the special branch of 7.11 (test plan and optional consistency stamp), and the **limit at infinity of a parametric ratio** to decide the `lc` conditions of a branch when the parameters are themselves functions (rare; deadline-bounded, optional).

## 10.6 Derivative GST

**PST asks** (rung 6b): `DerivRequest { expr = cofactor DAG, var = x, order = k, complex_var = 0 }` for `g^(k)(r)/k!` of a large symbolic cofactor `g = P/G` (CSE across the `k` orders through the GST's derivative DAG). **GST asks the PST**: `PfRequest { want = 5 }`: the derivative of a rational function **term-wise** (`d/dx [A/(x - r)**j] = -j*A/(x - r)**(j+1)`), `O(#terms)` instead of the quotient rule's `(P'*Q - P*Q')/Q**2` whose degree doubles; the GST uses it when the function is already decomposed or has many summands.

## 10.7 Factor/expand, solve, eigen (primitive providers)

The PST implements **its own** polynomial arithmetic, gcd, squarefree, rational-root and the modular factorisation of 7.4 (it must run with no peer present), and treats the `math/algebra` catalogs as **optional accelerators and as the extension point** for fields it does not decide: **factor/expand** for factorisation over `Q_p`, large-degree van Hoeij and multivariate factorisation in `K[theta][x]`; **solve** for the polynomial root solving of the numeric rung (companion eigenvalues, Newton polish) and the linear systems of the undetermined-coefficients rung; **eigen/matrix** for the resolvent (eigenvalues, Jordan block sizes from the minimal polynomial, spectral projectors). All three are `mandatory = 0`: a missed deadline skips the accelerated route and the PST falls back to its built-in method or returns the flagged weaker result.

## 10.8 Functional-approximation tree (Pade, AAA, vector fitting, Remez)

The functional-approximation engine **constructs** rational approximants (Pade `[L/M]`, Gauss continued-fraction convergents, AAA, Loewner, vector fitting, Newman/Zolotarev); the PST **decomposes** them into the pole-residue form `S(x) + sum rho_k/(x - x_k)` (`PoleResidueModel`), flags Froissart doublets and reports `kappa`. For AAA/barycentric input `r(x) = n(x)/d(x)` the residues are `n(p_k)/d'(p_k)` with `p_k` the zeros of `d` (catalog: *AAA Algorithm*). The functional-approx engine asks back **only** for pole/residue sets and conditioning; it does not receive PST-constructed approximants.

## 10.9 Secondary peers

The **Hankel-transform** engine receives pole data for rational Bessel-weighted kernels (`1/(k**2 + a**2)`); the **IST** and **RST** share `ID`-class rows (definite integrals of rational functions) with the PST as above; the **solve** catalog receives the characteristic-polynomial roots of recurrences when only `Factor` was requested.

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

## 11.1 Class-level & `$ppl`-level synthesis

- **Class level**: a `$cls` with a `$param` kernel (a damped filter `H(s; a, w)`, a rational activation `P/Q` with learnable coefficients) gets a `ClassPfSummary` whose symbolic poles are functions of the fields (`s = -a +- i*w`); methods requesting `poles`, `stability` or an inverse transform reuse the pole expressions; a method that *changes* a field kills the cached plan only if the field appears in the summary's `depends_on_param`. The **locus** of the class kernel is part of the summary (a method evaluated at `a = b` selects the special branch).
- **Pipeline level (`$pl` / `$ppl`)**: a pipeline of linear time-invariant stages is analyzed as the **product** of transfer functions: the pole multiset is the union (orders add on coincidence); a **parallel** composition is a sum (linearity merge); a **feedback** loop is `L/(1 + L)` with closed-loop denominator `Q_L + P_L`: with the loop gain `K` as a parameter this is a parametric request whose locus `Disc_s(Q_L + K*P_L) = 0` gives the **breakaway points** and whose special branches give the confluent pole structure. Stage-local requests stay stage-local; nothing crosses a state transition of a `$stmac`. A cascade-to-parallel conversion (second-order sections to pole-residue form) is a `Normalize` + `Decompose` pair keyed by the pipeline hash.

## 11.2 Incrementality

Editing one function invalidates only its PST, summary, plan and emitted code; editing a `$param` range invalidates the branch selection of exactly the plans whose locus intersects the range; a Partial Fraction Tree patch (a new catalog row) invalidates exactly the plans that recorded rule ordinals of the changed chapter; a peer SHA change invalidates exactly the plans that recorded hand-offs to it.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `pst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `pst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `pst_normalize` | `(canonical_pq_hash, field)` | matched function | no |
| `pst_factor` | `(canonical_q_hash, field, budget)` | normalized `Q` | no (cached across requests) |
| `pst_locus` | `(request_id)` | normalized `P`, `Q` over `K(theta)` | no |
| `pst_rung[k]` | `(request_id, technique, attempt)` | factor tree; sub-request results | no |
| `pst_handoff[e]` | `PstHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `pst_verify` | `(result_id)` | term list | no |
| `pst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `pst_plan` | `(def_id, request, field, wish, tol, O)` | verified results | no |
| `pst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (Hermite-first against full factorisation, cover-up against Bezout for a borderline `n`) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache. The **recombination check** of one result runs as `O(log n)` tree levels of independent products (vectorizable) and the **point test** as `k` independent evaluation lanes.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Partial Fraction Tree SHA |
| Factor-tree cache insert | 1 atomic release store (single-writer per key via `$handle` coalescing) | per `(Q, field)` |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16057` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer. The factorisation of a large `Q` (the longest single task) is chunked into resumable steps (Hensel lifting stages, Aberth sweeps) so a lane is never held beyond its quantum.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, Partial Fraction Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains. Factor trees are reference-counted by the plans that cite them.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (recombined rational `P/Q` evaluation by Horner, which is always correct) while the plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `PF_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`, the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`, the LST `0x90..0x9F`, the series engine `0xA0..0xAF`, the RST `0xB0..0xBF`; this spec proposes `0xC0..0xCF` for `PF_EVAL_TERMS`, `PF_POLY_PART`, `PF_RESIDUE_SET`, `PF_COEFF_N`, `PF_RECUR_STEP`, `PF_CLUSTER_EVAL`, `PF_REGION_GUARD`, `PF_BRANCH_SELECT`, `PF_RECOMB_CHECK`; the registry must settle the overlaps).
- **Tier-2**: stencils for `PF_EVAL_TERMS` (one complex `div`/`fma` per simple term) and `PF_COEFF_N` (the binomial-power kernel).
- **Tier-3**: term sums enter the sea-of-nodes graph as a vectorized map-reduce over terms and over sample points; loops over `n` for generating-function coefficients become a **linear recurrence kernel** (order `d`) or a fast-doubling matrix power.
- **Deopt**: a guard on branch membership (`PF_REGION_GUARD`, e.g. `a != b`) that fails raises `$deopt` to Tier-1, which evaluates the other branch plan or the generic rational; the plan is re-specialized in the background.

## 12.6 Determinism

PST node numbering is the AST id; region dense indices are assigned in post-order; the term list is emitted in the **deterministic order of 8.3**; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `PfTechnique` value among *verified* results, then smallest term count, then hash-cons id), never by completion order; point-test samples, Aberth start vectors and verification points are a pure function of (node id, plan hash). A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, TERM EVALUATORS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params) -> value` (the term list evaluated, or the generic rational) or, for `Symbolic` wishes, the term list, factor tree and expression handle | region guard (`PF_REGION_GUARD`); errors `E16054` on violation |
| Integral engine (IST) | `PfReply` (10) | `stamp` never upgraded |
| Transform engines | `PfTransformReply` with per-pole sides | ROC stated |
| Residue engine | pole list + principal parts | exactness stated |
| Series / sequences engines | `GfReply` | `valid_from` stated |
| Control / signal libraries | pole-residue / second-order-section forms, stability flag | conjugate pairing, sign convention stated |
| Documentation / query tooling | the method trail (`--emit=pf-trace`) | deterministic order |

**Generating-function evaluators.** The closed form `a_n = sum alpha_ij*C(n + j - 1, j - 1)*r_i**n` is exact in rational arithmetic but **not in floating point when the `r_i` are irrational and `n` is large**: *computed*, the double-precision Binet formula for the Fibonacci numbers first returns a wrong integer at **`n = 71`**. The emitter therefore chooses by `(field of r_i, exactness, n range)`: **closed form** for `n` below the exact-precision bound or rational roots; the **integer recurrence kernel** (`O(n*d)`) or **fast-doubling matrix power** (`O(d**3 * log n)`, Kitamasa) for exact integer sequences at large `n`; `Numeric` closed form only on request.

## 13.2 VIR `pf.*` group (PENDING CONVENTION)

`pf.eval_terms` (term-sum evaluator), `pf.poly_part`, `pf.residue_set` (materialize the sorted pole/residue arrays), `pf.coeff_n` (generating-function coefficient program), `pf.recur_step` (order-`d` recurrence kernel), `pf.cluster_eval` (block term evaluator), `pf.region_guard`, `pf.branch_select`, `pf.recomb_check` (the verifier's product-tree recombination, used in tests and `--verify-plans`). Same `PENDING CONVENTION` status as the GST's `grad.*`, the IST's `integ.*` and the RST's `res.*` groups.

---

# 14. PUBLIC API (`$std::tree::partial_fraction::shadow`)

```vetra
$struct: PstConfig {
    u8  allow_unverified;           # 0 default: Unverified results are never published
    u8  allow_numeric_fallback;     # 1 default
    u8  trust_table;                # 0 default: table rows are re-verified like any instance
    u8  float_policy;               # 0 Numeric, 1 Rationalize, 2 Dyadic (4.2c)
    u16 ladder_budget;              # 256
    u16 fac_deg_max;                # 128: irreducible factorisation over Q up to this degree
    u16 fac_bits_max;               # 4096 (coefficient bits)
    u16 rr_candidate_max;           # 4096 rational-root candidates
    u16 tree_threshold_n;           # 256: cover-up -> subproduct tree
    u8  n_ud_max;                   # 6: undetermined coefficients for symbolic parametric requests
    u8  m_deriv_max;                # 3: derivative-GST route up to this multiplicity
    u16 recomb_deg_max;             # 4096: above this the point test replaces recombination
    u8  point_test_points;          # 4: k of the Schwartz-Zippel test (raised until err_bound <= 2**-60)
    u16 np_precision_bits;          # 128: numeric root start precision
    u16 np_precision_max;           # 1024
    f64 cluster_tol_rel;            # 1e-6
    f64 kappa_emit_max;             # 1e6
    f64 kappa_block_threshold;      # 1e8
    f64 froissart_tol;              # 1e-10
    u8  nf_deg_max;                 # 8: number-field degree
    u8  leinartas_deg_max;          # 8: Macaulay-matrix degree cap
    u32 inline_budget;
    u32 max_eval_text_bytes;
    u8  strict;                     # 1: any non-Irreducible factor tree is E16055 at plan time
    u32 handoff_deadline_ticks;
}

$struct: PstStats { u64 nodes_total; u64 nodes_matched_phf; u64 nodes_matched_shape; u64 nodes_matched_regex; u64 plans_built; u64 handoffs; u64 verify_fail; u64 factor_cache_hits; u64 numeric_fallbacks; }

$obj: PartialFractionShadowTree {
    $fn:"node_count"($self_ref) -> u32;
    $fn:"hot"($self_ref, u32 node) -> PstNodeHot;
    $fn:"degrees"($self_ref, u32 node) -> PstDegInfo;
    $fn:"factor_tree"($self_ref, u32 request) -> $arr[FactorEntry];
}

$obj: PstBuilder {
    $fn:"build"($self_ref, &$ast_arena arena, u32 fn_root, PstConfig cfg) -> $handle[PartialFractionShadowTree];
}

$obj: PstPlanner {
    $fn:"plan"($self_ref, &PartialFractionShadowTree t, u32 request, u8 field, PfWish wish, f64 tol, u64 tc) -> $handle[Result[PfPlan, PstError]];
    $fn:"normalize"($self_ref, &PartialFractionShadowTree t, u32 expr, u32 var) -> Result[PfResult, PstError];
    $fn:"factor"($self_ref, u32 poly, u8 field, u64 tc) -> $handle[Result[FactorTree, PstError]];
    $fn:"param_locus"($self_ref, &PartialFractionShadowTree t, u32 request) -> Result[$arr[ParamBranch], PstError];
}

$obj: PstEmitter {
    $fn:"emit"($self_ref, &PfPlan p, u8 target) -> Result[u64, PstError];       # VIR / bytecode handle
}

$obj: PstAsyncService {
    $fn:"eval_plan"($self_ref, str text, u8 field, PfWish wish, f64 tol, u64 tc) -> $handle[Result[PfPlan, PstError]];        # $eval path (6.6)
    $fn:"decompose"($self_ref, PfRequest req, u64 tc) -> $handle[Result[PfReply, PstError]];                                    # peer entry used by the IST and RST (10.1, 10.2)
    $fn:"transform"($self_ref, PfTransformRequest req, u64 tc) -> $handle[Result[PfTransformReply, PstError]];                  # peer entry used by the transform engines (10.3)
    $fn:"gen_function"($self_ref, GfRequest req, u64 tc) -> $handle[Result[GfReply, PstError]];                                 # peer entry used by series / sequences (10.4)
    $fn:"limit"($self_ref, u32 expr, u32 var, u8 point_kind, f64 point, u64 tc) -> $handle[Result[LimitReply, PstError]];       # peer entry used by the limits engine (10.5); LimitReply is the limits engine's own struct
}

$obj: PfPlanGuard {                      # RAII epoch pin for an in-flight evaluation (12.4)
    $fn:"pin"($self_ref, u64 plan_hash) -> u32;
    $fn:"unpin"($self_ref) -> void;
}
```

`$obj: PstRuleAutomaton` (6.4) exposes `match_line(str line) -> $arr[u32]`, `match_shape(str key) -> $arr[u32]` and `lookup_name(str name) -> u32` (internal, not stable API).

---

# 15. FORMAL STATE MACHINE (`$stmac`): `pst_request_lifecycle_fsm`

```vetra
$struct: $state_pst_unseen        { $id: 0; u64 def_id; }
$struct: $state_pst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_pst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_pst_factoring     { $id: 3; u32 distinct_q; u8 step; u16 budget_left; }
$struct: $state_pst_branching     { $id: 4; u32 locus_components; u32 branches_done; }
$struct: $state_pst_planning      { $id: 5; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_pst_awaiting      { $id: 6; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_pst_verifying     { $id: 7; u32 result_id; u8 stamp_kind; }
$struct: $state_pst_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_pst_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_pst_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_pst_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "pst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pst_unseen;

    $transition: ($from <- &$state_pst_unseen,      $to <- &$state_pst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_pst_classifying; }
    $transition: ($from <- &$state_pst_classifying, $to <- &$state_pst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_pst_matching; }
    $transition: ($from <- &$state_pst_matching,    $to <- &$state_pst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_pst_matching; }
    $transition: ($from <- &$state_pst_matching,    $to <- &$state_pst_factoring,   $guard <- (all_levels_matched == true))     { $current_state <- &$state_pst_factoring; }
    $transition: ($from <- &$state_pst_factoring,   $to <- &$state_pst_factoring,   $guard <- (factor_step_done == true))       { $current_state <- &$state_pst_factoring; }
    $transition: ($from <- &$state_pst_factoring,   $to <- &$state_pst_branching,   $guard <- (factor_trees_done_and_params == true)) { $current_state <- &$state_pst_branching; }
    $transition: ($from <- &$state_pst_factoring,   $to <- &$state_pst_planning,    $guard <- (factor_trees_done_no_params == true))  { $current_state <- &$state_pst_planning; }
    $transition: ($from <- &$state_pst_branching,   $to <- &$state_pst_planning,    $guard <- (branches_enumerated == true))    { $current_state <- &$state_pst_planning; }
    $transition: ($from <- &$state_pst_planning,    $to <- &$state_pst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_pst_planning; }
    $transition: ($from <- &$state_pst_planning,    $to <- &$state_pst_factoring,   $guard <- (finer_factorization_needed == true)) { $current_state <- &$state_pst_factoring; }
    $transition: ($from <- &$state_pst_planning,    $to <- &$state_pst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_pst_awaiting; }
    $transition: ($from <- &$state_pst_awaiting,    $to <- &$state_pst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_pst_planning; }
    $transition: ($from <- &$state_pst_planning,    $to <- &$state_pst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_pst_verifying; }
    $transition: ($from <- &$state_pst_verifying,   $to <- &$state_pst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_pst_planning; }
    $transition: ($from <- &$state_pst_verifying,   $to <- &$state_pst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_pst_planned; }
    $transition: ($from <- &$state_pst_planning,    $to <- &$state_pst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_pst_failed; }
    $transition: ($from <- &$state_pst_planned,     $to <- &$state_pst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_pst_emitted; }
    $transition: ($from <- &$state_pst_emitted,     $to <- &$state_pst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_pst_stale; }
    $transition: ($from <- &$state_pst_stale,       $to <- &$state_pst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_pst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8197..E8204` ([`partial-fraction-tree-container.md`](./partial-fraction-tree-container.md) section 13: `PFERuleNotFound` E8197, `PFEZeroDenominator` E8198, `PFECatalogCorruptError` E8204) are *tree-lookup* errors and are carried unchanged inside `PstError` details; regex `E9290..E9299` (carried inside `PstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The PST's own errors use the assigned block **`E16051..E16058`**; the range `E16059..E16060` is **left unused** for later PST extensions (the next engine block starts at `E16061`).

> **PENDING CONVENTION**: `PstError` -> `E16051..E16058` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16051..E16058")
$enum: PstError : u16 {
    PstNoMethod,            # E16051: ladder exhausted / input not rational (NonRational, Opaque without @pf_rule, recursive kernel) / Mittag-Leffler request that is not a catalog row / numeric disabled and no exact rung fits
    PstZeroDenominator,     # E16052: denominator is the zero polynomial, or vanishes identically on the declared parameter region, or degree drop leaves no denominator
    PstVerifyFailed,        # E16053: every candidate failed its stamp (recombination / point test / ball check disagree); or the sum-of-residues / Euler-Jacobi invariant of 7.13 is violated
    PstDomainViolation,     # E16054: plan used outside its region (parameter on a locus component with no special branch, field mismatch, ROC containing a pole modulus, fields that do not join); mixed field policies in one plan
    PstFieldUndecided,      # E16055: factorisation over the requested field not decided within budget while strict_irreducible / strict is set; or field outside the decided set of 7.3 (Q_p, function field beyond the generic branch)
    PstTextError,           # E16056: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    PstBudgetExceeded,      # E16057: ladder budget, degree / coefficient-bit budget, Aberth sweep or precision cap, linear-system size, Leinartas degree cap, wall-time budget or build-queue backpressure exceeded
    PstHandoffFailed        # E16058: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: PstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }       # rung = PfTechnique where the failure occurred (255 = n/a)
$struct: PstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `apart(sin(x)/x, x)`, `apart(sqrt(x**2 + 1)/x, x)` (not rational) | `E16051` |
| `apart(1/(x - x), x)`, `apart(p/(a*x - a*x), x)` | `E16052` |
| every candidate decomposition fails recombination (a defective rule program) | `E16053`; candidate discarded, ladder continues first |
| Plan for `1/((s + a)*(s + b))` evaluated at `a = b` with no special branch (more than 2 parameters) | `E16054` (`PF_REGION_GUARD`) |
| `invz(X, z, n, roc = |z| > 0.4)` when `X` has a pole at `|z| = 0.5` inside the ROC annulus | `E16054` (ROC contains a pole modulus) |
| `strict_irreducible` over `Q` for a degree-300 `Q` beyond `fac_deg_max` | `E16055` (the default returns a `SquareFreeOnly` result, flagged) |
| factorisation over `Q_p` requested with no factor-expand peer | `E16055` |
| `$eval` text too long / un-lexable | `E16056` |
| 256 rung applications used without a verified result | `E16057` (numeric fallback still available) |
| Mandatory eigen hand-off for a resolvent timed out | `E16058` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { PfReqKind, PfField, PfNodeKind, FacCompleteness, PfTechnique, TermKind, Exactness, UniqueKind, PfStampKind, PfDomainForm, ParamRel, PfWish, RootStatus, PfFlag, PfMatchSource, PstError },
    $struct: { PstNodeHot, PstDegInfo, PstNodeCold, PfPoly, PfRoot, FactorEntry, FactorTree, PfTerm, ParamCond, ParamBranch, PfRegion, PfStamp, PfStep, PfResult, PfPlan, FunctionPfSummary,
               PstConfig, PstStats, PstHandoff, PfRequest, PfReply, PfPole, PfTransformRequest, PfTransformReply, GfRequest, GfReply,
               PstErrorDetail, PstMatchError,
               $state_pst_unseen, $state_pst_classifying, $state_pst_matching, $state_pst_factoring, $state_pst_branching, $state_pst_planning,
               $state_pst_awaiting, $state_pst_verifying, $state_pst_planned, $state_pst_emitted, $state_pst_stale, $state_pst_failed },
    $obj:    { PstRuleAutomaton, PartialFractionShadowTree, PstBuilder, PstPlanner, PstEmitter, PstAsyncService, PfPlanGuard },
    $stmac:  { pst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (exact `fractions.Fraction` arithmetic for every identity and recombination, complex floating point for the complex-field checks, Simpson with `2e5` panels and central differences with `h = 1e-6` for the analytic checks, polynomial arithmetic over `F_2` and `F_5` by coefficient lists); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with `$param` fields: Laplace inversion by partial fractions, generic versus special parameters

```vetra
$cls: "TwoPoleStage" {
    $field: $param[float64] a;                      # range a > 0
    $field: $param[float64] b;                      # range b > 0

    $mtd:"impulse"($self_ref, f64 t) -> f64 { $ret invlaplace(1 / ((s + self.a) * (s + self.b)), s, t); }
    $mtd:"poles"($self_ref)          -> $arr[c128] { $ret poles_of(1 / ((s + self.a) * (s + self.b)), s); }
}
```

| id | request / flat line | class | method / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `add/2 Z Cp` -> `A` (twice, `Cp` = `a`, then `b`: different symbols, no `=`) | `A` | — | `Structural` | — |
| 2 | `mul/2 A A` -> `Fl2`; `div/2 C1 Fl2`; shape key `0\|L1.L1`; unification `a, b` | `K(row)` | rows `L**(-1){1/((s + a)*(s + b))}` (P06.C01) and `1 / ((x + a)*(x + b))` (P04.C02) | `ShapeKey` | — |
| 3 | locus: `lc = 1`, `Disc_s = (a - b)**2`, `Res(1, Q) = 1`: components `{a = b}` only | — | `pst_locus` | `Structural` | — |
| 4 | generic branch (`a != b`): `1/((s + a)(s + b)) = (1/(b - a))*(1/(s + a) - 1/(s + b))` -> hand to the Laplace engine: `(e**(-a*t) - e**(-b*t))/(b - a)` | `Linear x2` | cover-up (`n = 2`) | `Structural` | `Recombined` |
| 5 | special branch (`a = b`): `1/(s + a)**2` -> `t*e**(-a*t)` | `Linear k = 2` | row `L**(-1){1/(s + a)**2}` | `PhfExact` | `Recombined` |

With `a = 1`, `b = 3`: residues `1/(b - a) = 0.5` at `s = -1` and `1/(a - b) = -0.5` at `s = -3`; `f(0.7) = (e**(-0.7) - e**(-2.1))/2 =` **0.187064438** (`0.49658530379 - 0.12245642825 = 0.37412887554`, half). **Forward check** (the Laplace engine's round trip): `integral(0..40) f(t)*e**(-2*t) dt` by Simpson, `2e5` panels: `0.0666666666666614` against `1/((2 + 1)(2 + 3)) = 1/15 = 0.0666666666666667` (difference `5e-15`). Both poles are in the open left half-plane: `stable = 1` (exact). **Special branch**: `a = b = 2`, `t = 0.7`: `t*e**(-2*t) =` **0.172617875**; the generic formula with `b = a + 1e-3` gives `0.1725574726` and with `b = a + 1e-6` gives `0.1726178144` (difference `6.0e-8`): the confluence limit of the generic branch is the special branch (consistency test, 18.4). Region: `a > 0`, `b > 0`, branches `{a != b}` and `{a = b}`; `E16054` is raised only if more than two parameters leave the locus unresolved.

## 17.2 Example B — composite recognition: binomial fusion, cyclotomic factors, and the field decides the shape

`apart(1/(x**4 - 1), x)` over `Rational`, `Real` and `Complex`.

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `pow/2 Z C4` -> `Bn` | `Bn` | binomial candidate, `n = 4` |
| 2 | `sub/2 Bn C1` -> **`Fbin`**; `div/2 C1 Fbin` | `K(row)` | PHF on the canonical key misses (the catalog row is written `1 / (x**4 - a**4)`); **fusion** `div(U, sub(Bn, C))` binds `a = 1` |
| 3 | Stage C: F2 trial division by the cyclotomic table: `x**4 - 1 = Phi_1*Phi_2*Phi_4 = (x - 1)*(x + 1)*(x**2 + 1)` | `Irreducible` over `Q` | `Phi_4 = x**2 + 1` has `Delta = -4 < 0`: irreducible over `Q` **and** `R`; over `C` it splits as `(x - i)*(x + i)` |
| 4 | row instance (`a = 1`): `(1/4)/(x - 1) - (1/4)/(x + 1) - (1/2)/(x**2 + 1)` | `Linear x2, Quad x1` | rungs 0 and 11 only: no factoring beyond F2, no linear system |

Exact check: `1 = (1/4)*(x + 1)*(x**2 + 1) - (1/4)*(x - 1)*(x**2 + 1) - (1/2)*(x**2 - 1)`: the first two terms give `(x**2 + 1)/2`, the third `-(x**2 - 1)/2`, sum `1` (stamp `Recombined`; at `x = 3` both sides equal `1/80 = 0.0125` in exact `Fraction` arithmetic). Over `Q` and `R` the term list is the one above (the quadratic is the same). **Over `C`** the quadratic splits: `-(1/2)/(x**2 + 1) = (i/4)/(x - i) - (i/4)/(x + i)`, term list `(1/4)/(x - 1) - (1/4)/(x + 1) + (i/4)/(x - i) - (i/4)/(x + i)`; at `x = 3` the complex evaluation is `0.0125000000000000 + 0 i` (error `8e-18`); the sum of residues `1/4 - 1/4 + i/4 - i/4 = 0` equals `lim x*P/Q = 0` (`deg Q = deg P + 4`): the invariant of 7.13 holds. The *same row* answers the request in the three fields; only rung 11 (and its inverse, the conjugate splitting) differs, and the plan's `field` records which.

## 17.3 Example C — equality marker (double pole), the failing-marker case, and the special parameter value

`apart(1/((x - 1)*(x - 1)*(x + 2)), x)`: lines `sub/2 Z C1` -> `A`, then `mul/2 A =`. The pattern `^mul/2 A =$` (no back-reference) selects the **repeated-linear** fusion (`Fsq`) instead of two distinct simple poles; verify confirms hash-cons equality of the operands. The rung is `ResidueDeriv` with `m = 2` at `r = 1`, cofactor `g = 1/(x + 2)`: Taylor coefficients `g_0 = 1/3 = A_(1,2)`, `g_1 = g'(1) = -1/(x + 2)**2 |_(x=1) = -1/9 = A_(1,1)`; simple pole at `-2`: `1/((-2 - 1)**2) = 1/9`. Result `-(1/9)/(x - 1) + (1/3)/(x - 1)**2 + (1/9)/(x + 2)`, which is the catalog row `1 / ((x - a)**2*(x - b))` with `a = 1`, `b = -2` (`1/((a - b)*(x - a)**2) - 1/((a - b)**2*(x - a)) + 1/((a - b)**2*(x - b))`, `a - b = 3`). Recombination: `1 = -(1/9)*(x - 1)*(x + 2) + (1/3)*(x + 2) + (1/9)*(x - 1)**2`, i.e. `(-x**2 - x + 2 + 3*x + 6 + x**2 - 2*x + 1)/9 = 1` (exact at `x = 0, 3, 7/5`).

**Failing marker.** `apart(1/((x - 1)*(x - 2)*(x + 2)), x)` gives `mul/2 A A'` (different children): the marker is **false**, the repeated-linear fusion is not a candidate, the factor tree has three simple roots and rung 5 gives `A_r = 1/Q'(r)`, `Q' = 3*x**2 - 2*x - 4`: `-1/3` at `1` (`Q'(1) = -3`), `1/4` at `2` (`Q'(2) = 4`), `1/12` at `-2` (`Q'(-2) = 12`). Their sum is `-1/3 + 1/4 + 1/12 = 0`, as required for `deg Q >= deg P + 2` (invariant 7.13). The trail records `[Table: pass, Linearity: pass, Normalize: applied, Factor F0: applied, CoverUp: applied]`.

**Special parameter value.** The parametric version `1/((x - 1)*(x - c)*(x + 2))` has `Disc_x = ((1 - c)*3*(c + 2))**2`, so the locus is `{c = 1} union {c = -2}`: at `c = 1` the marker `=` becomes true and the plan's special branch is exactly the double-pole result above; at `c = -2` it is the double pole at `-2`. The generic branch (`c != 1`, `c != -2`) carries the three simple coefficients `1/((1 - c)*3)`, `1/((c - 1)*(c + 2))`, `1/(3*(c + 2))` (they sum to `0`, e.g. `-7/84 + 3/84 + 4/84` at `c = 5`); each blows up on a locus component and is never evaluated there (`PF_REGION_GUARD`).

## 17.4 Example D — `$eval` text through the regex lexer: a mixed linear/quadratic denominator, and a Z-transform with a float literal

```vetra
$async $fn:"repl_pf"(&PstAsyncService svc, u64 tc) -> Result[PfPlan, PstError] {
    $var: $handle[Result[PfPlan, PstError]] h <- svc.eval_plan("apart((3*x**2 + 2*x + 1)/(x**3 - x**2 + x - 1), x)", 2u8, PfWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> normalize -> factor -> cover-up -> Q-adic -> verify, cached by canonical token hash
}
```

Tokens: `apart KEYWORD`, `( OP`, `( OP`, `3 NUMBER`, `* OP`, `x IDENT`, `** OP`, `2 NUMBER`, ... The Pratt parser yields a `Decompose` request over `Rational` (argument `2u8`). Normalisation: `gcd(P, Q) = 1`, proper (`num_deg 2 < den_deg 3`). Stage C: F2 rational roots of `x**3 - x**2 + x - 1`: candidates `+-1`, `Q(1) = 0`; division gives `x**2 + 1` (`Delta = -4 < 0`): factor tree `(x - 1)*(x**2 + 1)`, `Irreducible` over `Q` and `R`; shape key `2|L1.Q1`: no catalog row has this numerator, so the algorithmic rungs run: cover-up at `1`: `A = P(1)/Q'(1) = 6/2 = 3` (`Q' = 3*x**2 - 2*x + 1`); the remainder `P - 3*(x**2 + 1) = 2*x - 2 = 2*(x - 1)` gives the quadratic numerator `Bx + C = 2`. Result **`3/(x - 1) + 2/(x**2 + 1)`**: exact at `x = 2` (`17/5 = 3.4` both sides), `x = 5/3` and `x = -7` in `Fraction` arithmetic; stamp `Recombined`. Over `Complex` (`field = 1u8`): `3/(x - 1) - i/(x - i) + i/(x + i)` (complex evaluation at `x = 2`: `3.4000000000000004`).

Second text: `"invz(z**2/((z - 1)*(z - 0.5)), z, n, causal)"` with `float_policy = Rationalize`: the literal `0.5` becomes `1/2` (the plan records the substitution; the result is exact for the *rationalized* function). Request `ZDomain`: expand `X(z)/z = z/((z - 1)*(z - 1/2)) = 2/(z - 1) - 1/(z - 1/2)` (cover-up: `1/(1 - 1/2) = 2` at `1`, `(1/2)/(1/2 - 1) = -1` at `1/2`), so `X(z) = 2*z/(z - 1) - z/(z - 1/2)`; both poles satisfy `|p| <= 1` and the ROC is `|z| > 1`: both causal, `x[n] = 2 - (1/2)**n` for `n >= 0` (the Z engine's row `Z**(-1){z**2/((z - 1)*(z - p))} = (1 - p**(n+1))/(1 - p)` at `p = 1/2` gives `2*(1 - 2**(-(n+1))) = 2 - 2**(-n)`, the same). Check by the recurrence `x[n] = 1.5*x[n-1] - 0.5*x[n-2]` with `x[0] = 1`, `x[1] = 1.5`: `x[2] = 1.75`, `x[5] = 1.96875`, `x[11] = 1.99951171875`, equal to `2 - 0.5**n` (`1.75`, `1.96875`, `1.99951171875`). The pole at `z = 1` is on the unit circle: `stable = 0` (not BIBO-stable, catalog *Stability Criterion*).

## 17.5 Example E — Hermite reduction and the logarithmic part for a rational integrand (hand-off from the IST)

`integral dx/((x - 1)*(x**2 + 1)**2)` arrives as `PfRequest { want = 1, hermite_first = 1, field = 0 }`.

Stage C: F3 (Yun): `a_0 = gcd(Q, Q') = x**2 + 1 = B`, `D = Q/B = (x - 1)*(x**2 + 1)`, squarefree. **Ostrogradsky identity** `P = A'*D - A*(B'*D/B) + C*B` with `P = 1`, `deg A < 2`, `deg C < 3`: solution **`A = (1 - x)/4`**, **`C = (3 - x)/4`**; check with `B'*D/B = 2*x*(x - 1)`: `A'*D - A*2*x*(x - 1) = (x**3 - 3*x**2 + x + 1)/4` and `C*B = (-x**3 + 3*x**2 - x + 3)/4`; the sum is `1` (exact at `x = 2, -3, 5/7`). Log part of `integral C/D`: `D` squarefree; the real root `1` has residue `C(1)/D'(1) = (1/2)/2 =` **0.25**; the conjugate pair `+-i` has residue `c = C(i)/D'(i) = (3 - i)/(4*(-2 - 2*i)) = -1/8 + i/4` (complex evaluation `-0.125 + 0.25 i`), so by the real-form rule (`a = 0`, `b = 1`): `u*ln(x**2 + 1) - 2*v*atan(x) = -(1/8)*ln(x**2 + 1) - (1/2)*atan(x)`. The roots of the Rothstein-Trager resultant are the residues `1/4` and `-1/8 +- i/4`: the complex logarithmic form lives over `Q(i)`, while the **real form** (`u = -1/8`, `v = 1/4`, both rational) keeps every coefficient in `Q`; the reply states both (`field_used = Real`, minimal complex extension `Q(i)`). Antiderivative returned to the IST:

`F(x) = (1 - x)/(4*(x**2 + 1)) + (1/4)*ln|x - 1| - (1/8)*ln(x**2 + 1) - (1/2)*atan(x)`.

Check by central differences (`h = 1e-6`): `F'(2) = 0.0400000000` vs integrand `0.04`; `F'(3.5) = 0.00227839092` vs `0.00227839089`; `F'(-1.3) = -0.0600852129` vs `-0.0600852128`; `F'(0.4) = -1.2386048355` vs `-1.2386048355`. The reduction `I_n` of the catalog (`integral dx/(x**2 + 1)**2 = x/(2*(x**2 + 1)) + (1/2)*atan(x)`) is used by the IST to confirm the pieces: `integral(0..1) dx/(x**2 + 1)**2 = 1/4 + pi/8 = 0.64269908170` (Simpson, `2000` panels: `0.6426990816987`). Excluded poles: `x = 1` (real): constants of integration are per interval `(-inf, 1)` and `(1, inf)`.

## 17.6 Example F — generating functions: recurrence order, a `NumberField` closed form, and the exact-evaluation boundary

`series_coeff(x/(1 - x - x**2), x, n)`: shape key `1|Q1` over `Rational`; `Q = 1 - x - x**2` with `Q(0) = 1` (generating-function form), the **recurrence order is `d = 2`**, characteristic polynomial `z**2 - z - 1`. `Delta = 1 + 4 = 5` is not a square: the quadratic is **irreducible over `Q`** (term kind `IrredDeg`), and the closed form is `ExactAlgebraic` over `NumberField` `Q(sqrt 5)`: reciprocal roots `phi = (1 + sqrt 5)/2`, `psi = (1 - sqrt 5)/2`, coefficients `+-1/sqrt 5`, so **`a_n = (phi**n - psi**n)/sqrt 5`**, `a_10 =` **55** (`55.000000000000014` in floating point, `F_10 = 55` by the recurrence). Dominant pole: `|phi| > |psi|`, `a_n ~ phi**n/sqrt 5`. **Emission boundary** (13.1): the double-precision Binet formula first returns a wrong integer at **`n = 71`** (`F_71 = 308061521170129`, the floating-point value is `308061521170129.7` and rounds to `...130`; computed: exact for every `n <= 70`), so the emitter selects the integer recurrence kernel / fast doubling for exact `n > 70`.

Repeated roots: `series_coeff(1/((1 - x)**2*(1 - 2*x)), x, n)`: `Q = 1 - 4*x + 5*x**2 - 2*x**3`, order `d = 3`; decomposition in the `(1 - r*x)` basis `4/(1 - 2*x) - 2/(1 - x) - 1/(1 - x)**2` (exact at `x = 0`: `4 - 2 - 1 = 1`), so `a_n = 4*2**n - 2 - (n + 1) = 2**(n+2) - n - 3` (catalog row). Power-series division gives `[1, 4, 11, 26, 57, 120, 247, 502]` for `n = 0..7`, identical to `2**(n+2) - n - 3`; the recurrence `a_n = 4*a_(n-1) - 5*a_(n-2) + 2*a_(n-3)` gives `a_3 = 44 - 20 + 2 = 26`, `a_4 = 104 - 55 + 8 = 57`. Dominant pole `x = 1/2` (`m = 1`): `a_n ~ 4*2**n` (`a_7 = 502` against `512`, ratio `0.9805`). `GfReply.valid_from = 0` (proper), `head_poly = 0`.

## 17.7 Example G — finite fields: the Hasse-coefficient form where `1/k!` does not exist

Over `F_2`: `apart(1/(x**3*(x + 1)), x, field = F_2)`. Squarefree step with `char = 2`: `Q = x**3*(x + 1)`, `Q' = 3x**2*(x + 1) + x**3 = x**2*(x + 1) + x**3 = x**2` is nonzero (no `p`-th-power step needed). Rung 6 at the triple root `0` needs `g_k = [x**k] g`, `g = 1/(x + 1) = 1 + x + x**2 + ...` over `F_2`: `g_0 = g_1 = g_2 = 1`, hence `A_(0,3) = A_(0,2) = A_(0,1) = 1`; the naive catalog formula `(1/k!) g^(k)(0)` is **undefined for `k = 2`** (`2! = 0` in `F_2`), the Taylor/Hasse coefficient form of 7.6 is not. Simple pole at `1`: `1/1**3 = 1`. Result **`1/x**3 + 1/x**2 + 1/x + 1/(x + 1)`**, the reduction mod 2 of the characteristic-0 row `1/x**3 - 1/x**2 + 1/x - 1/(x + 1)`; recombination over `F_2[x]`: `(x + 1) + x*(x + 1) + x**2*(x + 1) + x**3 = [1, 0, 0, 0] = 1` (coefficient list, low to high), stamp `Recombined`, `UniqueKind::Unique`.

Over `F_5`: `1/(x**5 - 1) = 1/(x - 1)**5` (`(x - 1)**5 = [4, 0, 0, 0, 0, 1] = x**5 - 1`, coefficient lists mod 5); `1/(x**5 - x) = -sum_(a in F_5) 1/(x - a)` because `Q' = 5*x**4 - 1 = -1`: recombination `sum_a prod_(b != a)(x - b) = [4, 0, 0, 0, 0] = -1` in `F_5[x]`, so `1 = -sum_a prod_(b != a)(x - b)`. The irreducible factors of `Q` over `F_5` are the five linears, completeness `Irreducible`.

## 17.8 Example H — numeric roots with certified clustering, conditioning, and the stamp budget

`apart(1/(x**2 - 2.001*x + 1.001), x)` with `f64` literals and `float_policy = Numeric`: roots `1` and `1.001` (`(x - 1)*(x - 1.001)`); inclusion discs have radii far below the separation `1e-3`, so the two discs are disjoint and each contains exactly one root: **two simple poles**, no cluster, `status = Ball`. Residues from the product form: `-1000` at `1` and `+1000` at `1.001` (computed `-1000.0000000001102`, `+1000.0000000001102`; the `1.1e-10` deviation is the input representation of `1.001`). Evaluation at `x = 3`: `f = 0.2501250625312656`, pole-residue sum `0.25012506253125366`, difference `1.19e-14`, evaluation condition number `kappa = 3999`: about 3.6 digits lost, below `kappa_emit_max`, so the decomposed form is emitted; stamp `BallChecked`, exactness `CertifiedBall`.

With `1.0000001` instead of `1.001` the separation is `1e-7 <= cluster_tol_rel = 1e-6`: the discs intersect, the union holds `k = 2` roots (confirmed by the RST winding number) and the pair is reported as **one root of multiplicity 2 with `status = Cluster`**, term kind `Cluster` (block partial fractions `N(x)/(x**2 - 2.0000001*x + 1.0000001)`, `deg N < 2`, kept unsplit); the unsplit simple residues would be `+-1e7` with `kappa = 4.0e7` (computed `39999998.98`) above `kappa_emit_max`. With the *same numbers entered as exact rationals* (`Rationalize` or `Rational` literals) the poles `1` and `1 + 1/10**7` are **distinct** simple poles (exact squarefree arithmetic never merges them): the exact decomposition is returned and only the evaluator changes (barycentric / factored form, 9.4).

**Stamp budget (point test).** For a recombination above `recomb_deg_max` the PST uses the Schwartz-Zippel bound: with `d = 30` and a sample set of `N = 2**20` field elements one point fails with probability at most `30/2**20 = 2.86e-5`; `k = 4` points give `(30/2**20)**4 = 6.70e-19 = 2**(-60.4)`, below the `2**-60` threshold of 8.4 (`err_bound` recorded in the stamp); `k = 3` would give `2.3e-14` and is rejected for `Exact`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16057` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes) + `O(1)` shape probe per rational root, levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16051`, `PstMatchError` |
| Stage C normalize + factor | gcd `O(M(n) log n)`; squarefree `O(M(n) log n)`; factorisation per 9.2 (cached per canonical `Q`) | factor trees in the plan arena | per distinct `Q` | `E16052`, `E16055`, `E16057` |
| Stage D plan | `O(ladder_budget)` rung applications, each per 9.2 | memo DAG | tasks per request, speculative races | `E16051`, `E16057`, `E16058` |
| Stage E verify | recombination `O(M(n) log n)`; point test `O(k*n)` | stamp record | tree levels / `k` lanes | `E16053` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16056` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `apart` / `Poly` | Maxima `partfrac` | Mathematica `Apart` | MATLAB `residue` / `residuez` | **Vetra PST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Decomposition over `Q` | yes | yes | yes | numeric only | **yes, with `FacCompleteness` and `RelativeToFactors` for partial factorisations** |
| Over `R` / `C` / extension | `full=True` (RootSum) | partial | `Extension ->` | complex numeric | **explicit field ladder (7.3); `RootSum` / `RootOf` exact; real form by conjugate pairing** |
| Repeated poles | yes (derivative) | yes | yes | tolerance-based clustering | **exact multiplicity for exact input; certified clustering and block terms for inexact input** |
| Finite fields | limited | no | `Modulus ->` | no | **yes: Hasse/Taylor form valid for multiplicity `>= p`** |
| Parameters | generic only | generic | generic | no | **locus + branches (generic and special values)** |
| Integration part | `ratint` | `integrate` | `Integrate` | no | **Hermite + Rothstein-Trager / LRT with the minimal field stated** |
| Verification | none | none | none | none | **mandatory stamp (recombination, bounded-error point test, ball check)** |
| Numerical conditioning | none | none | none | warns on repeated roots | **`kappa` estimate and evaluator choice** |
| Compile-time planning / caching | none | none | none | none | **phase 5.10, query-cached, EBR plans** |
| Peer engines | internal | internal | internal | none | **typed async hand-offs (10)** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally (distinct roots, discriminant sign, spacing, derivative equality) and its instance by recombination.
2. **Non-regular constraints** (equal operands, coprimality, degree gap, `Q(0) = 1`, ROC placement) are checked in *verify*, not encoded as back-references.
3. **The field is always stated**: no plan has an implicit field; a `Real` plan is never read as `Complex` and vice versa without a conversion step.
4. **Exact input never goes numeric silently**: closeness of roots is never evidence of equality; multiplicity of exact input comes only from gcd arithmetic.
5. **Cancellation is recorded**: a removed common factor produces `excluded_poles` entries (removable points) and the `Cancelled` flag; the identity is claimed off them only.
6. **A decomposition is unique only under its degree bound and factorisation**: `UniqueKind` says which; refining a coprime block changes the term list.
7. **Pole collisions are separate branches**, not covered by the generic simple-pole formula (`a = b`); evaluating on an unresolved locus component raises `E16054`.
8. **Improper inputs keep their polynomial part**; domain forms interpret it (delta derivatives, advances, finite head), never drop it.
9. **Sum-of-residues invariants**: `deg Q >= deg P + 2` gives `0`; `deg Q = deg P + 1` gives the leading coefficient ratio; a violation is `E16053`.
10. **ROC is part of the question** for `Z` and `Fourier` forms: the same `X(z)` has different sequences for different annuli; a ROC containing a pole modulus is `E16054`.
11. **Numeric results** are flagged `Numeric` or `CertifiedBall`, carry `err_bound`/radius, and are never published as exact; production profiles may forbid them (`allow_numeric_fallback = 0`).
12. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer accelerated routes or weaker completeness flags result.
13. **Mittag-Leffler expansions** are table-only: no algorithmic expansion of an arbitrary meromorphic function is attempted.
14. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip (exact)** | for each of the **304** rational-decomposition rows with concrete rational constants, recombination holds in `Fraction` arithmetic: *computed* in the generation record: **268 of 304 pass, 0 fail** (3 random rational points per row, random rational parameters); the 36 rows with surds, roots of unity, symbolic `n` or `i` are checked numerically (`1e-12`); failures block the Partial Fraction Tree build. The **6** multivariate identity rows pass the same exact test (6 of 6) |
| **Catalog coverage** | every `DL`, `RL`, `QD`, `IM`, `CY` row has a generated test expression that resolves to that leaf (PHF or shape key + unification); every `DR`, `AD`, `AL`, `FF`, `NC` rule is reachable by the binding table or guard lookup; every `LT`, `ZT`, `GF` row is matched by the corresponding domain-form request |
| **Field ladder** | `x**2 + 1`, `x**4 + 1`, `x**2 - 2`, `x**4 - 1`, `x**5 - 1` decomposed over `Q`, `R`, `C`, `F_2`, `F_5`: completeness flags and term kinds match the stated decision table (7.3); an input beyond `fac_deg_max` returns `SquareFreeOnly` flagged, never `Irreducible` |
| **Multiplicity** | exact input with a `5`-fold root: multiplicity from gcd; float input with a cluster at `1e-9` separation: `Cluster` term; the same numbers as rationals: distinct simple poles |
| **Heaviside vs derivative vs Bezout vs undetermined** | on random exact rational functions (degrees 2-24, multiplicities 1-4) all four methods return the identical term list (uniqueness theorem); the subproduct-tree variant agrees for `n >= 256` |
| **Hermite / log part** | for random squarefree and non-squarefree `Q` over `Q` the Ostrogradsky identity holds exactly; `d/dx` of the returned antiderivative equals the integrand to `1e-10`; the minimal log-coefficient field equals the splitting field of the Rothstein-Trager resultant |
| **Parametric branches** | locus components of `1/((x - a)*(x - b))`, `1/(x**2 + p*x + q)`, `1/((x - 1)*(x - c)*(x + 2))` match the analytic discriminants; each special branch equals the confluent limit of the generic terms (limits hand-off) and passes recombination |
| **Domain forms** | for the `49` `LT` and `32` `ZT` rows the PST term list fed to the transform engine reproduces the row's time-domain result; ROC mutations (annulus moved across a pole) change causal/anticausal sides exactly |
| **Generating functions** | closed form equals power-series division for `n < 2d + 8` on the `64` `GF` leaves; recurrence order equals `deg Q_reduced`; the integer-kernel emitter equals the exact sequence beyond `n = 71` where double-precision Binet fails |
| **Finite fields / integers** | decompositions over `F_p` (`p = 2, 3, 5, 7`) with multiplicities `>= p` recombine exactly; `Z` splitting `a/n` equals `sum a_p/p**k mod 1` |
| **Leinartas** | the six multivariate identities and random bivariate/trivariate cases recombine; budget exhaustion yields `complete = 0`, never a wrong identity |
| **Conditioning** | residues of equispaced real poles (Runge-type) and clustered poles produce `kappa` above threshold and select the factored/barycentric evaluator; `x**n - 1` has `|residue| = 1/n` and `kappa = 1` (catalog *Roots of Unity Conditioning*) |
| **Soundness / stamps** | a defective rule program (flipped sign in one row) fails recombination and is discarded; point-test error bounds are recorded and below `2**-60` for `Exact` |
| **Hand-offs** | each peer request/reply round trip deterministic; missed deadline skips an optional rung and raises `E16058` for a mandatory one; peer SHA change invalidates exactly dependent plans |
| **Regex determinism / untrusted text** | identical results across lane counts and chunking; adversarial `$eval` strings terminate linearly |
| **Async ordering** | results independent of completion order; speculative races resolve by 12.6 |
| **Incrementality** | editing one function invalidates only its PST/summary/plan/code |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; per-request planning wall budget `5 ms` for `n <= 16` (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Rule catalog and container: [`partial-fractions.md`](./partial-fractions.md), [`partial-fraction-tree-container.md`](./partial-fraction-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md)
- Peer shadow-tree engines: [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../functional-approx/functional-approx-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md)
- Primitive providers: [`factor-expand.md`](../algebra/factor-expand/factor-expand.md), [`solve.md`](../algebra/solve/solve.md), [`eigen.md`](../linear-algebra/eigen/eigen.md), [`matrix.md`](../linear-algebra/matrix/matrix.md)

## 18.6 Open items

1. **Request spelling** (`apart`, `$pf`, `factor_den`, `pf_terms`) and the attribute `@pf_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16051..E16058`, the **phase number** 5.10 and the **opcode range** `0xC0..0xCF` have no registry entry; each engine has a distinct phase and opcode block in the allocation table.
3. **Primitive providers**: the PST specifies its own minimal polynomial arithmetic and factorisation (so it runs with no peer); whether the factor/expand engine should become the *only* factoriser (removing the duplicate) is a scope decision; `Q_p` and large-degree multivariate factorisation remain delegated.
4. **Float policy default** (`Numeric`): whether `Rationalize` should be the default for literals with short decimal expansions is a user-facing decision.
5. **Leinartas completeness**: the Macaulay-matrix degree cap makes the multivariate path semi-decidable in practice (`complete = 0` on budget hit); a Groebner-basis peer could raise it.
6. **Parametric locus beyond two parameters** and factor-pattern changes of high-degree factors (Hilbert-irreducibility sets) are recorded only as flags (7.11), not enumerated.
7. **Mittag-Leffler** expansions are table-only; whether a *generic* meromorphic-pole expansion service belongs here or to the series/residue engines is open.
8. **Route classes** (5.4) are a group-level binding; the `AD` and `DM` chapters mix rules and rows of different kinds, and `P01.C02` places five improper rows into `QD` by group title.
9. **Shape-key counts** (92 keys, 51 shared) come from a text heuristic; the generator must recompute them from the AST-level signature and may change the numbers.
10. **Budgets** (`fac_deg_max`, `tree_threshold_n`, `kappa_*`, `cluster_tol_rel`, cost weights `c_t`) are design targets to be tuned by the benchmark plan.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `partial-fractions.md`, 1008 lines (parser and container count; `wc -l` reports 1007 newline characters), SHA-256 `7e4297d7d6b31ada4d2a4ad743d2c133deac54b51a83f3af3594e1a70afc8085` (identical to the container's coverage proof) |
| Catalog leaves | 828 (617 rows + 211 rules), 7 parts, 28 chapters, 61 groups; 696 pipe lines, 0 anomalies |
| Route classes (section 5.4, by chapter and group title) | `DR` 55, `DL` 79, `RL` 84, `QD` 93, `IM` 17, `CY` 31, `ML` 43, `AD` 6, `DM` 11, `IR` 23, `IA` 69, `ID` 40, `LT` 49, `ZT` 32, `GF` 64, `PD` 26, `RC` 11, `AL` 13, `FF` 12, `MV` 18, `NC` 13, `SC` 17, `RA` 22 (23 classes, sum 828) |
| Rational-decomposition rows | 304 (`DL` 79 + `RL` 84 + `QD` 93 + `IM` 17 + `CY` 31); 195 with integer data only, 109 with symbolic parameters (letters other than `x` in the left-hand side); 94 whose left-hand side has a parenthesised factor raised to a power of at least 2, 103 containing `x**2 +` |
| Shape keys (6.4, text heuristic) | 303 of 304 rows yield a key; 92 distinct keys; 51 keys with at least 2 rows (262 rows); largest key `0\|L1.L1` with 18 rows |
| Exact identity self-check (18.4) | 268 of 304 rows verified with 3 random rational points per row (exact `Fraction`), 0 failures, 36 skipped (surds, `pi`, `i`, symbolic `n`, roots of unity); 6 of 6 multivariate identity rows |
| Other catalog counts | 48 `L**(-1){...}` rows and 28 `Z**(-1){...}` rows (as left-hand sides); 110 rows beginning `integral`; 2 `PV integral` rows; 53 generating-function rows (64 leaves minus 11 rules); 28 entries tagged or titled `improper` |
| `RegexSet` capacity check | 828 leaves vs `max_set_patterns` 4096 -> 1 shard |
| Permanent-id plan | 28 blocks `0x00..0x1B` (one per chapter), 228 blocks free (`0x1C..0xFF`); largest chapter P04.C05 with 94 leaves |
| Cost crossover (9.2) | cover-up `2*n**2` equals subproduct tree `8*n*log2(n)**2` at `n = 256` (131072 each) |
| Stamp budget (17.8) | `d = 30`, `N = 2**20`, `k = 4`: bound `6.70e-19 = 2**(-60.4)` |
| Numeric checks | pure Python 3, no third-party libraries (`Fraction` identities, Simpson, central differences, polynomial arithmetic over `F_2`/`F_5`, complex evaluation); results quoted in sections 9.4, 13.1 and 17; the row-classification and shape-key scripts are in the author's scratch folder, not shipped |
