# GRADIENT SHADOW TREE (`GST`) — AST-ALIGNED DERIVATIVE TRAVERSAL, REGEX-DRIVEN RULE MATCHING & ASYNC BACKPROPAGATION-PLAN COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Gradient Shadow Tree (GST)**. It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`GstNodeId == AstNodeId`, both `u32` arena ids) and is also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md). It **traverses every expression, assignment, equation and statement inside every function and class**, **matches** each node against the **Gradient Tree** rule catalog ([`gradient-tree-container.md`](./gradient-tree-container.md), which indexes all 48961 entries of [`derivatives.md`](./derivatives.md)), using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, and produces **gradient plans** (reverse / forward / checkpointed / local) consumed by the **Weights Update & Backpropagation Engine** ([`autograd-engine.md`](autograd-engine.md), autograd engine).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, lane-sharded matching, no global barrier). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan, the autograd engine `@param.chg` commit gate).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders (`__autograd_*__`) appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by the generator that built this file from `derivatives.md` (§18); *target* numbers are design budgets to be asserted by the benchmark plan (§17.4), **not measurements**.
- **NOTE**: This is a design specification written for Vetra's compiler/runtime/ML-engine implementers. Nothing in it was compiled or run.

---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, tensor operators (`@`, `@*`, `@@`, `*@`, `$einsum`, `$eigval`, ...), control flow, calls. To train it, the engine needs the gradient of an output with respect to `$param` leaves. Doing that dynamically (tape recorded node by node at run time) costs time, memory and dispatch on every step. A **compile-time shadow tree** does the matching *once per function*, caches it, and lets every training step execute a precomputed plan.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Fast** gradient execution | match once, plan once, execute fused kernels from a cached plan (§8, §12) |
| 2 | **Fast** matching | exact `O(1)` perfect-hash rule lookup first; regex only for fusion / textual / family patterns (§6) |
| 3 | **Low memory** | activity analysis (only param-reachable, loss-reaching nodes get adjoints), minimal residual sets, interval-colored adjoint slots, sparse GST (§8) |
| 4 | **Low compute** | hash-consed CSE, elementwise-chain fusion, fused composite rules (`softmax+xent -> s - y`), skip inactive branches (§8) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow between callee summaries (§11) |
| 6 | **Exhaustive** | every AST construct class in §5 is handled; every catalog chapter is bound in §5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors; gradient-path-cut detection reuses `E6003` (§13, §15) |
| 8 | **Deterministic** | node numbering from AST ids, sorted sets, no completion-order dependence (§11.6) |

## 1.3 Where the GST sits

New compile phase **5.5 "Gradient Shadow"** between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6) of the pass pipeline map (compilation-engine §1.4). It runs on the **typed, checked AST** (types and shapes known) and runs again after monomorphization for generic functions (one GST per instantiation, like VIR).

| # | Phase (compilation-engine §1.4) | GST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | provides node types, shapes, constants, `$const` values |
| 5 | Borrow / lifetime / `Send`+`Sync` checking | provides ownership facts (no aliasing of `$param` writes) |
| **5.5** | **Gradient Shadow (this spec)** | **build GST, match rules, activity analysis, plan** |
| 6 | Decorator/macro expansion, monomorphization | re-key GST per instantiation |
| 7 | VIR construction | consumes the plan: emits `grad.*` VIR group (§12.2) |
| 8 | Optimization | existing fusion/vectorization passes run on emitted derivative code |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `GRAD_*` ops and fused kernels (§12.3) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    GST["Gradient Shadow Tree<br/>(SoA, same ids)"]
    GT["Gradient Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    PLAN["GradPlan<br/>(tape, adjoints, fused kernels)"]
    VIR["VIR grad.* / Tier-1..3 JIT"]
    AUTOGRAD["AutogradEngine<br/>@grad.acc / @param.chg"]

    SRC --> AST --> GST
    GT <--> GST
    RX <--> GST
    GST --> PLAN --> VIR --> AUTOGRAD
```

## 1.4 What "GST" adds on top of existing pieces

| Existing piece | What it already provides | What the GST adds |
| :--- | :--- | :--- |
| AST (compilation-engine §2.2) | typed program structure | a parallel derivative-oriented annotation tree |
| Gradient Tree (`gradient-tree-container.md`) | rule lookup by head/shape/name, rule programs, emitter | the **traversal that asks the right question for every node**, composition, activity, planning |
| `verify_ppl_gradient_continuity` (compile §2.2) | proves param -> loss path is unbroken inside `$ppl` | implemented **as a reachability query on the GST** and extended to all `$fn`/`$cls` marked differentiable |
| Autograd engine (backprop engine) | optimizers, checkpointing, DNI/FF/PC/EP, async commit | a precomputed per-function **plan** instead of a dynamically recorded tape |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **rule-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **GST** | Gradient Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *differentiable-region* node |
| **Region** | Set of AST nodes that depend on an *active input* (`$param` leaf or requested `wrt` variable) **and** can reach an *output* (loss / returned value). Only region nodes get adjoints |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `X/C/P/U/M/T`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (§6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `1/(1+exp(-z))`) as one catalog leaf (`Sigmoid`) |
| **Plan (`GradPlan`)** | Execution-ready description: forward residual set, backward kernel schedule, adjoint slots, accumulation targets |
| **Summary (`FunctionGradSummary`)** | Interprocedural abstraction of a function: which outputs depend on which inputs/params, residuals needed, plan handle |
| **Mode** | `Reverse` (VJP), `Forward` (JVP), `ForwardOverReverse` (Hessian-vector), `Local` (DNI/FF/PC/EP per-layer plans) |

**Deliverables per function / class method:** (1) `GST` annotation arrays, (2) `FunctionGradSummary`, (3) one `GradPlan` per requested `(wrt_set, mode)`, (4) emitted code (VIR / bytecode / fused kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: GstDiffKind : u8 {
    Constant      = 0,   # no dependence on any active input: never gets an adjoint
    Differentiable= 1,   # smooth (or piecewise smooth) in an active input
    PiecewiseDiff = 2,   # differentiable a.e. (ReLU, abs, max): sub-gradient convention from the catalog
    StopGrad      = 3,   # explicit @stop_grad / detach: value flows, gradient does not
    Discrete      = 4,   # integer/boolean/comparison/index/argmax: no gradient (E6003 if it cuts a param->loss path)
    Distributional= 5,   # delta/sign'/floor' type: symbolic only, never a numeric tensor
    Opaque        = 6    # foreign / unknown callee without a rule: needs @grad_rule or numeric fallback
}

$enum: GstMatchSource : u8 {
    None          = 0,
    PhfExact      = 1,   # Gradient Tree perfect-hash hit on (head, shape)
    RegexFusion   = 2,   # RegexSet fusion/family pattern, verified structurally
    RegexText     = 3,   # matched from $eval / string / foreign snippet text via the regex lexer
    NamedClass    = 4,   # class / factory reference resolved by registry name (activation library, layers)
    Structural    = 5,   # catalog combinator rule (sum, product, chain, Faa di Bruno, implicit, ...)
    UserRule      = 6,   # @grad_rule("...") custom rule bound by the user
    NumericFallback = 7, # umbrella value kept for compatibility: complex-step / finite-difference / SPSA / CallIter fallback (flagged)
    ComplexStep   = 8,   # 7a: analytic, complex-capable callee, h = 1e-100, Im(f)/h  (PENDING CONVENTION)
    FiniteDifference = 9,# 7b: central difference h = cbrt(eps)*max(1,|x|), optional Richardson (flagged)
    Spsa          = 10   # 7c: stochastic estimate, deterministic seed (node id, step); flagged Stochastic
}

$enum: GstExprKind : u8 {
    Literal = 0, Ident = 1, FieldAccess = 2, Index = 3, Slice = 4, Call = 5, MethodCall = 6,
    Unary = 7, Binary = 8, Compare = 9, Logical = 10, Bitwise = 11, Shift = 12, Cast = 13,
    Ternary = 14, MatchExpr = 15, Pipe = 16, Matmul = 17, Elemul = 18, Tprod = 19, DotProd = 20,
    Einsum = 21, EigVal = 22, EigVec = 23, DiagConv = 24, Await = 25, AsyncCall = 26,
    GroupTuple = 27, ClassNew = 28, EvalText = 29, Intrinsic = 30
}

$enum: GstStmtKind : u8 {
    VarDecl = 0, Assign = 1, GroupAssign = 2, NestedAssign = 3, RightAssign = 4, CompoundAssign = 5, IncDec = 6, CumSum = 7,
    If = 8, Switch = 9, Match = 10, Loop = 11, ForRange = 12, While = 13, DoWhile = 14, WhileDo = 15, ForEach = 16,
    Break = 17, Continue = 18, Ret = 19, Yld = 20, Defer = 21, Try = 22, Jump = 23, Block = 24,
    StmacStep = 25, PlStage = 26, PplStage = 27, Await = 28, Spawn = 29, Eval = 30, Exec = 31
}

$enum: GstFlag : u16 {
    Active = 1, Varied = 2, Useful = 4, Fused = 8, Residual = 16, HasMask = 32,
    Checkpoint = 64, Recompute = 128, Accumulates = 256, Broadcast = 512, FromText = 1024, Reserved = 32768
}

$enum: ResidualKind : u8 {        # what the backward kernel needs from the forward pass
    None = 0, SaveInput = 1, SaveOutput = 2, SaveBoth = 3, SaveMask1b = 4, SaveStats = 5, Recompute = 6
}

$enum: GradMode : u8 { Reverse = 0, Forward = 1, ForwardOverReverse = 2, LocalDni = 3, LocalFf = 4, LocalPc = 5, LocalEp = 6, Jet = 7, SparseHessian = 8 }

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: GstNodeHot {
    u32 rule;            # Gradient Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  diff_kind;       # GstDiffKind
    u8  match_source;    # GstMatchSource
    u32 adj_slot;        # adjoint slot id in the plan (0xFFFFFFFF = none)
    u16 flags;           # GstFlag bitset
    u8  residual;        # ResidualKind
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: GstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 operand0;        # operand node recorded by a fusion transition (the "arg" of Sigmoid, ...)
    u32 operand1;
    u16 guard_note;      # DomainGuard id from the Gradient Tree, if any
    str note;            # human-readable match trace (--emit=grad-trace only)
}

$struct: GradPlanStep {  # one backward step (kernel) in schedule order
    u32 node;            # GST/AST node id the step differentiates
    u32 rule;            # Gradient Tree leaf ordinal
    u32 in_slots_off;    # offset into plan slot table: residual / forward-value inputs
    u16 n_in;
    u32 out_slot;        # adjoint slot written/accumulated
    u8  accumulate;      # 0 = overwrite (single consumer), 1 = += (fan-out)
    u8  fused_chain_len; # >1: fused elementwise chain of Diagonal/Scalar leaves
}

$struct: GradPlan {
    u64 plan_hash;                  # content hash of (def, wrt_set, mode, rules_sha, O-level)
    u8  mode;                       # GradMode
    u32 n_steps;
    u32 n_adj_slots;
    u64 residual_bytes;             # forward values/masks that must be kept (after minimization)
    u64 adjoint_bytes;              # peak adjoint arena bytes (after interval coloring)
    $arr[u32] forward_residual_nodes;
    $arr[GradPlanStep] steps;       # reverse topological order
    $arr[(u32, u32)] param_targets; # (param slot id, adjoint slot id) for @grad.acc
}

$struct: FunctionGradSummary {
    u64 def_id;
    $arr[u8] out_depends_on_in;     # bit matrix: output i depends on input j
    $arr[u32] param_slots_touched;  # $param slots (class fields / globals) read by the function
    u8  differentiable;             # 0/1; 0 means Discrete/Opaque on every path
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;           # key of the default Reverse plan
    u64 residual_bytes;
}
```

**Physical layout.** All GST arrays are *parallel arrays over region-dense indices*: the build step assigns each region node a dense index (`region_idx[ast_id]`, a single `u32` array over the AST, `0xFFFFFFFF` = not in region) so memory scales with the **region**, not with the AST. `GstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array.

---

# 4. TRAVERSAL ENGINE

## 4.1 The five stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); assign `diff_kind` (constant / variable / param / discrete / opaque), `height`, hash-cons id | per function | GST skeleton, `ExprDag` view |
| B | **Match** | For each region node: Gradient Tree PHF -> regex fusion -> structural -> named -> numeric (§6) | per function, **per height level** (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Activity** | Forward bitset `Varied` (depends on active input), backward bitset `Useful` (reaches output); `Active = Varied & Useful` | per function (bit-parallel) | pruned region |
| D | **Plan** | Residual minimization, CSE of adjoints, elementwise-chain fusion, adjoint slot coloring, schedule, checkpoint hints | per function/mode | `GradPlan` |
| E | **Emit** | Instantiate rule programs through `GradEmitter` into VIR / bytecode / fused kernels | per function/target | code objects |

## 4.2 Stage A — iterative post-order traversal

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # diff_kind, hash-cons id, height = 1 + max(child heights)
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal subexpressions get one id, which is the basis for CSE (§8.3) and for the equality marker `=` of the flat grammar (§6.3).
- **SSA versioning**: Vetra assigns (`x <- ...`) re-bind a name. Stage A renames each assignment target to a fresh version `x#k` (the same renaming VIR construction performs later), so every use refers to exactly one definition. Reassignment inside loops uses *loop-carried versions* (§4.5).

## 4.3 Statements and assignments (all six forms + compound)

| Source form | GST handling |
| :--- | :--- |
| `x <- e;`, `x = e;`, `e -> x;`, chained `a <- b <- e;` | one definition `x#k := e`; adjoint of `x#k` flows to `e` |
| `(a, b) <-- (e1, e2)`, `(e1, e2) --> (a, b)` | arity-checked parallel definitions; **atomic**: all right sides read old versions (so the swap `(a, b) <-- (b, a)` is correct) |
| `((a, b), (c, d)) <--- ((e1, e2), (e3, e4))`, `---> ` | nested group: flattened to the same parallel definition set |
| compound assignment and `++ / --` | desugared to `x#k+1 := x#k op e`; `++`/`--` on integers are `Discrete` |
| `+++` cumulative sum | `Cumsum`: adjoint is the reverse cumulative sum (`Jacobian of cumulative sum` leaf, lower-triangular ones) |
| assignment into a place (`a[i] <- e`, `self.f <- e`) | functional update `a#k+1 := scatter(a#k, i, e)`; adjoint: gather for `e`, masked pass-through for `a#k` |
| `$const` / `$comptime` target | `Constant`; evaluated at compile time, no adjoint |

## 4.4 Control flow

| Construct | Forward | Backward |
| :--- | :--- | :--- |
| `$if / $elif / $else`, inline ternary | predicate is `Discrete` (never differentiated); record **1 bit** per execution (`taken`) on the tape when the predicate is data-dependent | adjoint is routed only to the taken branch; the untaken branch's adjoints are zero (no compute) |
| `$switch` / `$match` | discriminant `Discrete`; record chosen arm index (`<= 8 bits`) | adjoint to the recorded arm only; destructured fields differentiate through the pattern bindings |
| guard clauses / early `$ret` | desugared to `$if` + return merge | merge adjoint split by the recorded exit |
| `$loop`, `$for ... from ... to [step]`, `$while`, `do...while`, `while...do`, for-each over arrays/buffers/dicts | static trip count: unrolled or looped with per-iteration residual slots; dynamic: **tape stack** of residuals per iteration | reverse iteration; loop-carried adjoints accumulate in registers across iterations (§4.5) |
| `$break` / `$continue` / `pass` | desugared to control edges; recorded as exit iteration index | reverse loop runs from the recorded final iteration |
| `$yld` generators | each yield point is a tape segment boundary | resumed in reverse |
| `$try / $catch / $finally`, `$defer` | exceptional edges are `Discrete`; a gradient never flows through a thrown value | `$defer` blocks are scheduled in LIFO order in the backward pass only if they touch active values |
| `$jump` (low-level) | unstructured: the region containing it is marked `Opaque`-to-fusion; plan uses the generic tape fallback | generic tape replay |
| `$await` / `$async` calls | the awaited value is a normal value; the async boundary is a tape segment boundary | adjoint of an awaited value dispatches an async backward task on the same `$tc` lane |
| `$stmac` step | state transition is `Discrete` (a gradient never crosses a transition) | state-output values differentiate; the transition itself is a `StopGrad` boundary |
| `$pl` pipeline stage, `\|>` | stage composition = function composition (chain rule over the stage list) | stages replayed in reverse, can overlap with `$spec_predict` lookahead |
| `$ppl` stage | differentiable pipeline: **GST of a stage = its own function GST**; edges between stages follow `verify_ppl_gradient_continuity` | consumed by the autograd engine as the backward graph |

## 4.5 Loops and loop-carried adjoints

For a loop with body `B(h_i, x_i) -> h_{i+1}`: the forward residuals of every iteration are stored in per-iteration slots (static count) or on a **residual stack** (dynamic count). Backward visits iterations in reverse, carrying `adj(h)` in a register: `adj(h_i) = J_h^T(i) adj(h_{i+1})`, `adj(x_i) = J_x^T(i) adj(h_{i+1})`, parameter adjoints accumulate (`+=`) into the `$preg` slot (`@grad.acc`). When the residual stack would exceed the checkpoint budget, the planner emits the **binomial/sqrt checkpoint** schedule of the autograd engine (`SelectiveCheckpointPlan`, `k + L/k` stored states) instead; the GST only supplies per-iteration cost (`CostClass` of the body) and activation bytes (`ResidualKind` sizes).

## 4.6 Calls, functions, classes

**Calls.** For `y <- f(a, b)`:
1. *Intrinsic / library function* with a catalog leaf -> matched by §6 (`PhfExact` or `NamedClass`).
2. *User function* -> use its `FunctionGradSummary`; inline its plan when `cost(callee) < inline_budget` (reuses the VIR inliner heuristics), otherwise emit a **call to the callee's backward entry** (`bwd_f`) with the residual handle.
3. *Recursive function (SCC)* -> iterate summaries to a fixed point (`out_depends_on_in` is monotone, so it terminates); backward uses a residual stack.
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@grad_rule` (**PENDING CONVENTION** spelling, as is `@stop_grad`), else numeric fallback (flagged `NumericFallback`) when the call is on an active path, else error `GstOpaqueOnActivePath`.

**Classes (`$cls`).**
- `$field: $param[...]`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray` fields are the **active input set** of every method that reads them. `self.W` resolves to a **param slot id** (the same ids as `__autograd_preg_slot_map__`), so method GSTs from different classes address the same `$preg` arena without name lookups.
- Each `$mtd` gets its own GST/summary keyed by `(impl, method, instantiation)`. A `ClassGradSummary` unions the param slots touched by all methods and records, per method, which slots receive adjoints.
- **Virtual / trait dispatch**: if the compiler devirtualizes (compilation-engine §4.7) the call uses the concrete summary; otherwise the call site uses the **conservative union** of all overriding methods' `out_depends_on_in` and emits a dispatch on the tape (`vtable id`, 8 bits) to select the matching backward entry.
- Non-parametric fields (`$var`, `$buf`, `$list`, ...) are `Constant`/`Discrete` for gradient purposes; inside `$ppl` they are forced `$static` (`E6002`), so GST treats them as frozen.
- **Constructors / `ClassNew`**: parameter initialization is `Constant`; subsequent reads are `Differentiable`.

## 4.7 Equations and implicit constructs

| Construct | GST handling | Catalog rules used |
| :--- | :--- | :--- |
| **`$einsum(eq, ...)`** equation string | `eq` parsed by the regex-based equation parser (`E9005` on failure); backward equation derived symbolically (§7) | tensor chapter, `Einsum wrt operand` |
| `A @ B`, `A @* B`, `A @@ B`, `A *@ B` | structural tensor rules: `dA = G @ B^T`, `dB = A^T @ G`, Hadamard, Kronecker, Frobenius | matrix / tensor chapters |
| `$eigval`, `$eigvec`, decompositions | Daleckii-Krein / eigenvector derivative rows (requires distinct eigenvalues; guard from catalog) | matrix chapter |
| `$diagconv` | zero-memory virtual diagonal: adjoint is the diagonal extraction view (no copy) | tensor chapter |
| Root solves, fixed points `z* = f(z*, x)`, optimization argmin | **implicit differentiation**: `dz*/dx = (I - f_z)^{-1} f_x` (one linear solve in backward, no unrolling) | `Implicit Function Theorem`, `Fixed point`, `Hypergradient`, `KKT sensitivity` |
| ODE integrators | continuous adjoint ODE (`Adjoint ODE (neural ODE)`) or discretize-then-differentiate per step | advanced rules / vector chapters |
| Relational constraints `==`, `>`, `>>`, `>==`, ... | `Discrete` predicates; used only as branch conditions | none (no gradient) |
| Stochastic nodes (`sample`, noise) | reparameterization (`Pathwise derivative`) when a reparameterized form exists, else score-function (`REINFORCE`); marked `StopGrad` on the sampled value otherwise | statistics / discrete-stochastic chapters |
| Finite differences / `Jet` / `Dual` containers | `Dual` numbers pass through as forward-mode values; finite-difference *library* calls are `PiecewiseDiff` of their smooth surrogate or `StopGrad` per annotation | discrete chapter |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | `GstExprKind` | `diff_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | `Literal` | `Constant` | none |
| identifier (local, SSA version) | `Ident` | by origin (param / input / constant) | none (leaf) |
| `obj.field`, `self.W` | `FieldAccess` | param slot or `Constant` | none (param slot) |
| `a[i]`, `a[i:j]` | `Index`, `Slice` | index is `Discrete`; value path differentiable | `Gather/scatter` structural; index adjoint = scatter-add |
| `a + b`, `a - b`, `-a` | `Binary`, `Unary` | `Differentiable` | `Sum`, `Difference`, `Negation` |
| `a * b`, `a / b`, `a ** b`, `a // b`, `a % b` | `Binary` | `**`, `/`, `*` differentiable; `//` and `%` `Discrete` (mod: derivative wrt first arg = 1) | `Product`, `Quotient`, `Power`, `Generalized Power` |
| `<  <=  >  >=  ==  ===  >> >>> << <<< >== <==` | `Compare` | `Discrete` | none |
| `&& \|\| !` | `Logical` | `Discrete` | none |
| `& \| ^ ~ << >>` (bitwise/shift) | `Bitwise`, `Shift` | `Discrete` | none |
| `x as T` | `Cast` | float->float `Differentiable` (identity or scale); float->int `Discrete`; int->float `Constant` wrt int | cast rule (identity with dtype change) |
| inline ternary `c ? a : b` / `$if` expr | `Ternary` | branch-routed | §4.4 |
| `$match` expression | `MatchExpr` | arm-routed | §4.4 |
| `f(args)`, `obj.m(args)` | `Call`, `MethodCall` | by callee | §4.6, §6 |
| `x \|> f \|> g` | `Pipe` | composition | `Chain Rule` |
| `A @ B`, `A @* B`, `A @@ B`, `A *@ B` | `Matmul`, `Elemul`, `Tprod`, `DotProd` | `Differentiable` | matrix/tensor chapters |
| `$einsum`, `$eigval`, `$eigvec`, `$diagconv` | `Einsum`, `EigVal`, `EigVec`, `DiagConv` | `Differentiable` (eigen: with guard) | §4.7 |
| `(a, b, c)` tuple/group | `GroupTuple` | elementwise | structural |
| `$await h`, async call | `Await`, `AsyncCall` | value passes through | §4.4 |
| class construction | `ClassNew` | `Constant` init | §4.6 |
| `$eval("...")` text | `EvalText` | from parsed text | §6.6 |
| library intrinsics (`$std::math/advmath/linalg/dl/ml` calls) | `Call`/`Intrinsic` | per catalog | §6 |

## 5.2 Statement constructs

All members of `GstStmtKind` (§3) are handled as described in §4.3-§4.5: declarations and every assignment form (§4.3), all conditionals/switch/match/loops/flow modifiers (§4.4), calls and classes (§4.6), equations and implicit constructs (§4.7), and the Vetra-specific statements `$stmac` step, `$pl` / `$ppl` stage, `$await`/`$async` spawn, `$eval` / `$exec`.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.5) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is already single-assignment) |
| `$eval("expr")` / `$exec("stmts")` text | regex lexer -> parser -> AST -> same pipeline (§6.6) |
| String-defined activations / custom expression strings (e.g. the activation library's custom-string layer) | regex lexer path |
| Foreign snippets (`$translate: true`) | translated to VIR first; GST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `derivatives.md` / the Gradient Tree

*Computed*: classification of the 48961 catalog leaves by the form of their *expression text* (a heuristic applied by the generator: `call` = starts with `name(`; `operator` = starts with an operand/operator form such as `x**n`, `1/x`, `-u`; `named` = Sentinel activation-library registry names; `rule` = rule lines; `descr` = remaining descriptive entries). `call + operator + named + rule` leaves are reachable by **automatic matching**; `descr` leaves are reachable through the **intrinsic binding table** (below) or by explicit rule name, never by guessing.

| Class | Leaves (*computed*) | How the GST reaches them |
| :--- | :-: | :--- |
| `call` | 4211 | head/shape PHF lookup (`PhfExact`) |
| `operator` | 11973 | operator head (`pow`, `div`, `neg`, ...) + shape PHF |
| `named` | 305 | `lookup_name(registry name)` from a class / factory reference (`NamedClass`) |
| `rule` | 1337 | structural combinators invoked by the matcher/planner at operator, call, composition, loop, implicit and stochastic nodes (`Structural`) |
| `descr` | 31135 | **intrinsic binding table** `GstBindingTable` (§6.7): language intrinsic / library function name -> leaf; otherwise explicit `@grad_rule("<leaf name>")` |

Chapter-level binding (generated from the Gradient Tree outline; counts *computed*):

| chapter | title | leaves | call | operator | named | rule | descr | families covered | how the GST reaches them |
|:---|:---|---:|---:|---:|---:|---:|---:|:---|:---|
| P01.C01 | Core Rules | 19 | 0 | 0 | 0 | 19 | 0 | Structural combinators: sum, difference, product, quotient, chain, power, implicit, parametric, Leibniz | every operator / call / composition node (`Structural`) |
| P01.C02 | Derivatives Table | 117 | 85 | 28 | 0 | 0 | 4 | Elementary derivative table: constants, `x**n`, exp/log, trig, inverse trig, hyperbolic, `\|x\|`, `sign`, rounding, special functions, identities | call + operator heads: `PhfExact` |
| P01.C03 | Higher-order patterns | 9 | 5 | 4 | 0 | 0 | 0 | n-th derivative patterns (`x**m`, `e**(kx)`, `ln`, `sin`, ...) | `GradEmitter::nth` via the `next_derivative` chain; requested by higher-order / Hessian plans |
| P02.C01 | Advanced Rules | 32 | 0 | 0 | 0 | 32 | 0 | Faa di Bruno, Jacobian/Hessian of composition, implicit function theorem, Jacobi formula, matrix rules, Ito, AD forward/reverse, finite differences, complex step | planner-level: composition, implicit solves, second order, stochastic nodes, numeric fallback (`Structural`) |
| P02.C02 | Activation Functions | 61 | 37 | 6 | 0 | 0 | 18 | Activations (sigmoid, tanh, softplus, SiLU, GELU, Mish, ReLU family, GLU family, ...) | calls + **fusion** of exp/log/div forms (`PhfExact`, `RegexFusion`) |
| P02.C03 | Softmax Family | 15 | 2 | 4 | 0 | 0 | 9 | Softmax family: softmax, log-softmax, LogSumExp, sparsemax, attention | calls + fusion (`softmax`, `LogSumExp`, attention); Jacobian-vector form |
| P02.C04 | Loss Functions | 47 | 3 | 12 | 0 | 0 | 32 | Loss functions: MSE/MAE/Huber, BCE, cross-entropy, KL, focal, contrastive, regularizers | calls + fusion (`SoftmaxXent`, `BCE with logits`, `MSE`, `Huber`) |
| P02.C05 | Statistics and Probability | 51 | 0 | 18 | 0 | 0 | 33 | Statistics: normal PDF/CDF, distribution densities, MGF/CGF, exponential-family, Fisher information | `$std::dl` distribution / `$std::ml` calls via binding table; reparameterization rules |
| P02.C06 | Special Functions | 148 | 46 | 20 | 0 | 0 | 82 | Special functions: Gamma/Beta family, erf, zeta, polylog, Lambert W, Bessel, elliptic, orthogonal polynomials, distributions (Heaviside/Dirac) | `$std::math` / `$std::advmath` calls via PHF + binding table |
| P02.C07 | Vector and Matrix Calculus | 96 | 26 | 29 | 0 | 0 | 41 | Vector and matrix calculus: norms, trace/det/inverse, decompositions, normalization layers, RNN/attention gradients | operators `@ @* *@`, `$std::linalg` calls, normalization fusion |
| P03.C01 | Core Differentiation Rules | 9 | 0 | 0 | 0 | 9 | 0 | Core differentiation rules (explicit forms) | structural combinators (`Structural`) |
| P03.C02 | Basic and Algebraic | 42 | 13 | 22 | 0 | 0 | 7 | Basic and algebraic: powers, roots, abs, rational forms | operator + call heads (`PhfExact`) |
| P03.C03 | Exponentials and Logarithms | 29 | 17 | 12 | 0 | 0 | 0 | Exponentials and logarithms (all bases) | calls (`PhfExact`) |
| P03.C04 | Trigonometry | 28 | 25 | 3 | 0 | 0 | 0 | Trigonometry | calls (`PhfExact`) |
| P03.C05 | Inverse Trigonometry | 22 | 20 | 2 | 0 | 0 | 0 | Inverse trigonometry | calls (`PhfExact`) |
| P03.C06 | Hyperbolic | 20 | 18 | 2 | 0 | 0 | 0 | Hyperbolic | calls (`PhfExact`) |
| P03.C07 | Inverse Hyperbolic | 19 | 19 | 0 | 0 | 0 | 0 | Inverse hyperbolic | calls (`PhfExact`) |
| P03.C08 | Error Functions | 17 | 11 | 3 | 0 | 0 | 3 | Error functions | calls (`PhfExact`) |
| P03.C09 | Gamma and Beta | 12 | 11 | 1 | 0 | 0 | 0 | Gamma and Beta | calls (`PhfExact`) |
| P03.C10 | Lambert W, Polygamma | 17 | 16 | 1 | 0 | 0 | 0 | Lambert W, polygamma | calls (`PhfExact`) |
| P03.C11 | Integral Functions | 36 | 29 | 2 | 0 | 0 | 5 | Fresnel, polylogarithm, Si/Ci/Shi/Chi | calls (`PhfExact`) |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families | 87 | 5 | 5 | 77 | 0 | 0 | Sentinel activation library: ReLU / Sigmoid / weighted-sigmoid families | class / factory references `Activation("<name>")` -> `lookup_name` (`NamedClass`); fused expression forms via regex |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased familie | 63 | 3 | 0 | 60 | 0 | 0 | Sentinel: MaxSig / Misc / SoftMax / SquareBased families | `NamedClass`; softmax-type = Jacobian-vector form |
| P04.C03 | Activations: Adaptive: complex, Eis, fractional, locally-adaptive, mis | 74 | 0 | 0 | 74 | 0 | 0 | Sentinel adaptive: spline, rational (Pade), Fourier, Chebyshev, fractional, lookup, mixtures | `NamedClass`; learnable parameters make the node `HasParamGrad` (adjoint wrt the activation's own `$param`) |
| P04.C04 | Activations: Adaptive ReLU / Save / Sigmoid / Softmax / SquareRoot / W | 94 | 0 | 0 | 94 | 0 | 0 | Sentinel adaptive ReLU/Sigmoid/Softmax/SquareRoot, complex, convolution, GLU | `NamedClass`; complex-valued -> Wirtinger form; GLU -> gradients wrt both halves |
| P05.C01 | Polynomial Space | 88 | 6 | 27 | 0 | 0 | 55 | Polynomial space: orthogonal families, splines/Bezier, roots, finite-field/Hasse derivatives | polynomial containers (`containers-vector,matrix,tensor-and-polynomials.md`) + `$std::linalg` polynomials via binding table |
| P05.C02 | Vector Space and Vector Calculus | 157 | 5 | 24 | 0 | 0 | 128 | Vector space / vector calculus: norms, cross/dot, curves, coordinate systems, Jacobians, manifolds | vector operators and `$std::linalg` vectors via binding table |
| P05.C03 | Function Spaces and Functional Derivatives | 92 | 3 | 28 | 0 | 0 | 61 | Function spaces: functional derivatives, calculus of variations, distributions, fractional derivatives | functional / distributional leaves: `Distributional` or `NumericOnly` (never silently numeric) |
| P05.C04 | Tensors | 66 | 9 | 14 | 0 | 0 | 43 | Tensors: Kronecker/vec forms, decompositions, einsum, metric/curvature, continuum mechanics | `@@`, `$einsum` (regex-parsed equation, §7), `$diagconv`, `$tprod` |
| P05.C05 | Matrices | 161 | 31 | 45 | 0 | 0 | 85 | Matrices: matrix functions, decompositions, eigen/SVD derivatives, matrix equations, Lie groups | `@`, `$eigval`, `$eigvec`, `$std::linalg` decompositions via binding table (guards from catalog) |
| P05.C06 | Number Theory and Discrete Structures | 85 | 3 | 25 | 0 | 0 | 57 | Number theory and discrete structures | integer/arithmetic functions are `Discrete` (no gradient) unless explicitly bound; analytic continuations (Gamma, zeta) via calls |
| P05.C07 | Discrete, q-, Time-Scale and Stochastic Calculus | 113 | 2 | 39 | 0 | 0 | 72 | Discrete, q-, time-scale and stochastic calculus; Ito; Malliavin; information geometry | stochastic nodes (reparameterization / score function), finite-difference and dual-number containers |
| P06.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C02 | Powers, roots and rational forms | 31 | 8 | 23 | 0 | 0 | 0 | Powers, roots and rational forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C03 | Exponentials and logarithms | 61 | 33 | 28 | 0 | 0 | 0 | Exponentials and logarithms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C04 | Trigonometric compositions | 81 | 62 | 18 | 0 | 0 | 1 | Trigonometric compositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C05 | Inverse trigonometric compositions | 46 | 38 | 8 | 0 | 0 | 0 | Inverse trigonometric compositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C06 | Hyperbolic compositions | 31 | 27 | 4 | 0 | 0 | 0 | Hyperbolic compositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C07 | Inverse hyperbolic compositions | 35 | 27 | 8 | 0 | 0 | 0 | Inverse hyperbolic compositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C08 | Inverse Rule applied to every inverse pair | 72 | 0 | 15 | 0 | 5 | 52 | Inverse Rule applied to every inverse pair (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C09 | Kinks, jumps and implementation conventions | 92 | 42 | 29 | 0 | 4 | 17 | Kinks, jumps and implementation conventions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C10 | Higher derivatives, closed forms | 117 | 47 | 65 | 0 | 0 | 5 | Higher derivatives, closed forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C11 | Gamma, beta, digamma and related functions | 97 | 58 | 13 | 0 | 0 | 26 | Gamma, beta, digamma and related functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C12 | Exponential, logarithmic, sine, cosine and Fresnel integrals | 52 | 36 | 9 | 0 | 0 | 7 | Exponential, logarithmic, sine, cosine and Fresnel integrals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C13 | Error function family | 61 | 27 | 14 | 0 | 0 | 20 | Error function family (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C14 | Bessel, Hankel, modified, spherical and Kelvin functions | 125 | 83 | 28 | 0 | 0 | 14 | Bessel, Hankel, modified, spherical and Kelvin functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C15 | Struve, Lommel, Anger-Weber, Airy and Scorer functions | 65 | 53 | 7 | 0 | 0 | 5 | Struve, Lommel, Anger-Weber, Airy and Scorer functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C16 | Parabolic cylinder, confluent hypergeometric, Whittaker and Coulomb wa | 79 | 51 | 22 | 0 | 0 | 6 | Parabolic cylinder, confluent hypergeometric, Whittaker and Coulomb wave functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C17 | Legendre functions and orthogonal polynomials | 148 | 42 | 76 | 0 | 0 | 30 | Legendre functions and orthogonal polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C18 | Hypergeometric functions, Meijer G and Fox H | 84 | 8 | 67 | 0 | 0 | 9 | Hypergeometric functions, Meijer G and Fox H (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C19 | Elliptic integrals, Jacobi and Weierstrass elliptic functions, theta f | 126 | 85 | 11 | 0 | 0 | 30 | Elliptic integrals, Jacobi and Weierstrass elliptic functions, theta functions and modular (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C20 | Zeta, Dirichlet series, polylogarithm family, Barnes G and Lambert W | 125 | 82 | 17 | 0 | 0 | 26 | Zeta, Dirichlet series, polylogarithm family, Barnes G and Lambert W (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C21 | q-functions and q-derivatives | 42 | 13 | 13 | 0 | 0 | 16 | q-functions and q-derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C22 | Mathieu, Lame, Heun and spheroidal wave functions | 23 | 7 | 4 | 0 | 0 | 12 | Mathieu, Lame, Heun and spheroidal wave functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P06.C23 | Sigmoidal, growth, kernel and statistical-physics functions with param | 88 | 7 | 29 | 0 | 0 | 52 | Sigmoidal, growth, kernel and statistical-physics functions with parameter derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C02 | Elementary functions in the complex plane and generic-function rules | 67 | 27 | 13 | 0 | 0 | 27 | Elementary functions in the complex plane and generic-function rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C03 | Bessel, Kelvin and Airy relations from DLMF 9-10 | 85 | 31 | 32 | 0 | 0 | 22 | Bessel, Kelvin and Airy relations from DLMF 9-10 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C04 | Elliptic integrals, Carlson forms and Jacobi/Weierstrass/theta relatio | 84 | 31 | 30 | 0 | 0 | 23 | Elliptic integrals, Carlson forms and Jacobi/Weierstrass/theta relations from DLMF 19-23 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C05 | Gamma, zeta, error-function, Legendre and orthogonal-polynomial relati | 79 | 16 | 21 | 0 | 0 | 42 | Gamma, zeta, error-function, Legendre and orthogonal-polynomial relations from DLMF 5-8, 1 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C06 | Wronskians and Abel identities | 43 | 0 | 8 | 0 | 0 | 35 | Wronskians and Abel identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C07 | Special-function relations read from Wikipedia function pages and chec | 84 | 33 | 22 | 0 | 0 | 29 | Special-function relations read from Wikipedia function pages and checked numerically (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P07.C08 | Elementary composite derivatives with inverse trigonometric, hyperboli | 84 | 55 | 29 | 0 | 0 | 0 | Elementary composite derivatives with inverse trigonometric, hyperbolic, exponential and r (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P08.C01 | Pointwise unary | 59 | 56 | 0 | 0 | 0 | 3 | Pointwise unary (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P08.C02 | Pointwise binary and ternary | 41 | 39 | 1 | 0 | 0 | 1 | Pointwise binary and ternary (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P09.C01 | Reductions, scans, selection | 54 | 48 | 1 | 0 | 0 | 5 | Reductions, scans, selection (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P09.C02 | Indexing, gather and scatter | 36 | 29 | 1 | 0 | 0 | 6 | Indexing, gather and scatter (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P09.C03 | Shape, view and concatenation ops | 37 | 21 | 4 | 0 | 0 | 12 | Shape, view and concatenation ops (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P10.C01 | Matrix products and contractions | 98 | 52 | 10 | 0 | 0 | 36 | Matrix products and contractions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P11.C01 | FFT family | 28 | 17 | 0 | 0 | 0 | 11 | FFT family (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P11.C02 | Convolution | 22 | 2 | 2 | 0 | 0 | 18 | Convolution (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P11.C03 | Pooling and resampling | 38 | 8 | 1 | 0 | 0 | 29 | Pooling and resampling (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P11.C04 | Loss functions | 42 | 14 | 4 | 0 | 0 | 24 | Loss functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P12.C01 | Normalization layers | 23 | 1 | 2 | 0 | 0 | 20 | Normalization layers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P12.C02 | Activation functions not already listed | 52 | 30 | 3 | 0 | 0 | 19 | Activation functions not already listed (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P12.C03 | Dropout | 8 | 2 | 2 | 0 | 0 | 4 | Dropout (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P12.C04 | Attention and positional encodings | 30 | 0 | 11 | 0 | 0 | 19 | Attention and positional encodings (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P12.C05 | Recurrent cells | 26 | 0 | 3 | 0 | 0 | 23 | Recurrent cells (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C02 | Bessel, modified Bessel and Airy families | 27 | 19 | 2 | 0 | 0 | 6 | Bessel, modified Bessel and Airy families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C03 | Error function, normal distribution and logistic maps | 19 | 9 | 1 | 0 | 0 | 9 | Error function, normal distribution and logistic maps (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C04 | Gamma family and related | 32 | 16 | 3 | 0 | 0 | 13 | Gamma family and related (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C05 | Orthogonal polynomials | 16 | 8 | 5 | 0 | 0 | 3 | Orthogonal polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P13.C06 | Elliptic, Lambert and other tabulated functions in framework libraries | 16 | 6 | 2 | 0 | 0 | 8 | Elliptic, Lambert and other tabulated functions in framework libraries (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P14.C01 | Log-density gradients and reparameterized samples | 85 | 33 | 11 | 0 | 0 | 41 | Log-density gradients and reparameterized samples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P15.C01 | Complex autograd conventions | 28 | 4 | 11 | 0 | 0 | 13 | Complex autograd conventions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P15.C02 | JAX lax primitives: jvp rules | 73 | 16 | 4 | 0 | 0 | 53 | JAX lax primitives: jvp rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P15.C03 | TensorFlow gradient registry | 64 | 5 | 7 | 0 | 0 | 52 | TensorFlow gradient registry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P15.C04 | ChainRules.jl rule families and conventions | 31 | 18 | 1 | 0 | 0 | 12 | ChainRules.jl rule families and conventions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P15.C05 | ONNX training operators | 31 | 0 | 7 | 0 | 0 | 24 | ONNX training operators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P16.C01 | Reverse and forward mode theory | 68 | 2 | 22 | 0 | 0 | 44 | Reverse and forward mode theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P16.C02 | Straight-through estimators, quantizers and surrogate gradients | 41 | 2 | 12 | 0 | 0 | 27 | Straight-through estimators, quantizers and surrogate gradients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P16.C03 | Mixed precision, gradient transforms and clipping | 19 | 0 | 6 | 0 | 0 | 13 | Mixed precision, gradient transforms and clipping (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P16.C04 | Optimizer update-rule Jacobians | 31 | 0 | 3 | 0 | 0 | 28 | Optimizer update-rule Jacobians (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P16.C05 | Meta-learning and hypergradients | 24 | 1 | 10 | 0 | 0 | 13 | Meta-learning and hypergradients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P17.C01 | Differentiable sorting, ranking, sparse simplex maps and optimal trans | 40 | 1 | 16 | 0 | 0 | 23 | Differentiable sorting, ranking, sparse simplex maps and optimal transport (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P17.C02 | Differentiable rendering and volume rendering | 26 | 1 | 1 | 0 | 0 | 24 | Differentiable rendering and volume rendering (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P17.C03 | Differentiable simulation and geometry primitives | 26 | 1 | 8 | 0 | 0 | 17 | Differentiable simulation and geometry primitives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C01 | Forward-mode | 87 | 0 | 0 | 0 | 0 | 87 | Forward-mode (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C02 | Linear and structural PyTorch ops | 54 | 0 | 0 | 0 | 0 | 54 | Linear and structural PyTorch ops (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C03 | Explicit forward-mode | 92 | 0 | 0 | 0 | 0 | 92 | Explicit forward-mode (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C04 | Double-backward rules of PyTorch backward kernels | 45 | 0 | 0 | 0 | 0 | 45 | Double-backward rules of PyTorch backward kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C05 | Sampling, non-differentiable, in-place and scalar-variant PyTorch ops | 46 | 0 | 0 | 0 | 0 | 46 | Sampling, non-differentiable, in-place and scalar-variant PyTorch ops (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C06 | ChainRules.jl and SpecialFunctions.jl scalar and special-function rule | 67 | 61 | 3 | 0 | 0 | 3 | ChainRules.jl and SpecialFunctions.jl scalar and special-function rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C07 | JAX special-function jvps and additional lax primitive rules | 70 | 45 | 2 | 0 | 0 | 23 | JAX special-function jvps and additional lax primitive rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C08 | Additional TensorFlow gradient registrations | 64 | 20 | 7 | 0 | 0 | 37 | Additional TensorFlow gradient registrations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C09 | ChainRules.jl array, statistics and linear algebra rules | 35 | 25 | 3 | 0 | 0 | 7 | ChainRules.jl array, statistics and linear algebra rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C10 | Fused, backend and layout-specific PyTorch kernels | 43 | 0 | 0 | 0 | 0 | 43 | Fused, backend and layout-specific PyTorch kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P18.C11 | jax.nn and jax.numpy derivative conventions | 37 | 33 | 0 | 0 | 0 | 4 | jax.nn and jax.numpy derivative conventions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C02 | Differentiation Rules Inventory | 90 | 0 | 9 | 0 | 0 | 81 | Differentiation Rules Inventory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C03 | Integrals, Parametric, Implicit, Polar, Schwarzian, Mean-Value and Tay | 101 | 1 | 15 | 0 | 0 | 85 | Integrals, Parametric, Implicit, Polar, Schwarzian, Mean-Value and Taylor Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C04 | Matrix Cookbook: Differentials, Determinants, Inverses, Traces, Quadra | 140 | 43 | 44 | 0 | 0 | 53 | Matrix Cookbook: Differentials, Determinants, Inverses, Traces, Quadratic Forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C05 | Matrix Cookbook: Norms, Eigenvalues, Matrix Functions, Structured Matr | 88 | 3 | 22 | 0 | 0 | 63 | Matrix Cookbook: Norms, Eigenvalues, Matrix Functions, Structured Matrices, Kronecker and  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C06 | Matrix Cookbook: Structured Matrices, Kronecker, vec, Commutation, Dup | 88 | 0 | 25 | 0 | 0 | 63 | Matrix Cookbook: Structured Matrices, Kronecker, vec, Commutation, Duplication, Magnus-Neu (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C07 | Matrix Cookbook: Gaussian, Wishart, Inverse-Wishart, Dirichlet and Rel | 67 | 1 | 41 | 0 | 0 | 25 | Matrix Cookbook: Gaussian, Wishart, Inverse-Wishart, Dirichlet and Related Log-Density Der (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C08 | Matrix Factorization Differentials and Jacobian Determinants | 51 | 2 | 16 | 0 | 0 | 33 | Matrix Factorization Differentials and Jacobian Determinants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C09 | Vector Calculus Identities | 118 | 40 | 17 | 0 | 0 | 61 | Vector Calculus Identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C10 | Orthogonal Curvilinear Coordinates: Scale Factors and Operators | 48 | 4 | 2 | 0 | 0 | 42 | Orthogonal Curvilinear Coordinates: Scale Factors and Operators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C11 | Tensor Calculus and Riemannian Geometry: Christoffel Symbols, Curvatur | 104 | 2 | 27 | 0 | 0 | 75 | Tensor Calculus and Riemannian Geometry: Christoffel Symbols, Curvature Identities, Lie an (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C12 | Differential Geometry of Curves and Surfaces | 68 | 6 | 13 | 0 | 0 | 49 | Differential Geometry of Curves and Surfaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C13 | Functional Derivatives and Euler-Lagrange Equations of Standard Functi | 104 | 0 | 19 | 0 | 0 | 85 | Functional Derivatives and Euler-Lagrange Equations of Standard Functionals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C14 | Euler-Lagrange Equations, Hamilton-Jacobi, Noether Currents and Gradie | 106 | 4 | 36 | 0 | 0 | 66 | Euler-Lagrange Equations, Hamilton-Jacobi, Noether Currents and Gradient Flows (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C15 | Convex and Nonsmooth Analysis: Subdifferential Calculus, Conjugates an | 108 | 2 | 17 | 0 | 0 | 89 | Convex and Nonsmooth Analysis: Subdifferential Calculus, Conjugates and Normal Cones (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C16 | Proximal Operators, Moreau Envelopes, Clarke Generalized Gradients and | 123 | 5 | 22 | 0 | 0 | 96 | Proximal Operators, Moreau Envelopes, Clarke Generalized Gradients and Directional Derivat (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C17 | Fractional and Generalized Derivatives: Riemann-Liouville, Caputo, Gru | 189 | 5 | 69 | 0 | 0 | 115 | Fractional and Generalized Derivatives: Riemann-Liouville, Caputo, Grunwald-Letnikov, Ries (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C18 | Complex Derivatives: Cauchy-Riemann, Wirtinger Calculus, Conformal Map | 142 | 5 | 40 | 0 | 0 | 97 | Complex Derivatives: Cauchy-Riemann, Wirtinger Calculus, Conformal Maps and Holomorphic Fu (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C19 | Stochastic Calculus Rules, Greeks and Sensitivity Estimators | 119 | 7 | 34 | 0 | 0 | 78 | Stochastic Calculus Rules, Greeks and Sensitivity Estimators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C20 | Finite-Difference Calculus, Umbral Calculus and Difference Tables of S | 92 | 3 | 35 | 0 | 0 | 54 | Finite-Difference Calculus, Umbral Calculus and Difference Tables of Sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C21 | Thermodynamic Derivative Tables: Maxwell Relations, Bridgman Table, Ja | 139 | 2 | 40 | 0 | 0 | 97 | Thermodynamic Derivative Tables: Maxwell Relations, Bridgman Table, Jacobian Method, Euler (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P19.C22 | Numerical Differentiation: Interpolation, Splines, NURBS, Differentiat | 127 | 0 | 39 | 0 | 0 | 88 | Numerical Differentiation: Interpolation, Splines, NURBS, Differentiation Matrices and Err (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C01 | Finite-Difference and Savitzky-Golay Weight Tables | 101 | 0 | 33 | 0 | 0 | 68 | Finite-Difference and Savitzky-Golay Weight Tables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C02 | Bridgman Thermodynamic Equations, Complete Table | 34 | 0 | 28 | 0 | 0 | 6 | Bridgman Thermodynamic Equations, Complete Table (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C03 | Option Sensitivities Beyond the First Pass | 40 | 4 | 14 | 0 | 0 | 22 | Option Sensitivities Beyond the First Pass (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C04 | Vector Calculus Identities, Complete Wikipedia List | 100 | 1 | 7 | 0 | 0 | 92 | Vector Calculus Identities, Complete Wikipedia List (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C05 | Matrix Cookbook Coverage Pass | 171 | 19 | 65 | 0 | 0 | 87 | Matrix Cookbook Coverage Pass (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C06 | Proximal Operators, Projections and Conjugates, Repository-Verified Ta | 107 | 7 | 39 | 0 | 0 | 61 | Proximal Operators, Projections and Conjugates, Repository-Verified Tables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P20.C07 | Matrix Calculus, Functional Derivative, Faa di Bruno and Schwarzian Su | 127 | 31 | 29 | 0 | 0 | 67 | Matrix Calculus, Functional Derivative, Faa di Bruno and Schwarzian Supplements (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P21.C01 | Rules | 6 | 0 | 0 | 0 | 6 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P21.C02 | Central finite-difference stencils, exact weights | 30 | 0 | 30 | 0 | 0 | 0 | Central finite-difference stencils, exact weights (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P21.C03 | Forward and backward finite-difference stencils, exact weights | 52 | 0 | 52 | 0 | 0 | 0 | Forward and backward finite-difference stencils, exact weights (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P21.C04 | Biased | 30 | 0 | 25 | 0 | 0 | 5 | Biased (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P21.C05 | Elementary difference operators and interpolant derivatives | 45 | 0 | 10 | 0 | 0 | 35 | Elementary difference operators and interpolant derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P22.C01 | Laplacian stencils in two and three dimensions | 21 | 2 | 19 | 0 | 0 | 0 | Laplacian stencils in two and three dimensions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P22.C02 | Mixed partial derivative stencils | 11 | 0 | 1 | 0 | 0 | 10 | Mixed partial derivative stencils (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P22.C03 | Image-derivative kernels | 15 | 0 | 4 | 0 | 0 | 11 | Image-derivative kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P23.C01 | Savitzky-Golay derivative filter coefficients | 77 | 0 | 0 | 0 | 6 | 71 | Savitzky-Golay derivative filter coefficients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P23.C02 | Complex-step, multicomplex, hyper-dual and jet formulas | 32 | 0 | 23 | 0 | 0 | 9 | Complex-step, multicomplex, hyper-dual and jet formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P24.C01 | Spectral differentiation matrices and orthogonal-polynomial derivative | 43 | 0 | 9 | 0 | 0 | 34 | Spectral differentiation matrices and orthogonal-polynomial derivative rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P25.C01 | B-spline, Bezier and NURBS derivatives | 29 | 2 | 12 | 0 | 0 | 15 | B-spline, Bezier and NURBS derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P25.C02 | Automatic-differentiation rules and complexity theory | 39 | 0 | 7 | 0 | 0 | 32 | Automatic-differentiation rules and complexity theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P25.C03 | Truncation-roundoff error and optimal finite-difference step sizes | 18 | 0 | 3 | 0 | 0 | 15 | Truncation-roundoff error and optimal finite-difference step sizes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P26.C01 | Score functions, Hessians and Fisher information of standard distribut | 171 | 7 | 100 | 0 | 0 | 64 | Score functions, Hessians and Fisher information of standard distributions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P27.C01 | Exponential-family table - natural parameter, sufficient statistic, lo | 41 | 16 | 2 | 0 | 16 | 7 | Exponential-family table - natural parameter, sufficient statistic, log-partition A(theta) (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P27.C02 | Derivatives of distribution, quantile, survival and hazard functions w | 49 | 2 | 6 | 0 | 12 | 29 | Derivatives of distribution, quantile, survival and hazard functions with respect to param (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C01 | Delta-method variance and bias formulas | 35 | 4 | 17 | 0 | 0 | 14 | Delta-method variance and bias formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C02 | Influence functions of statistical functionals | 25 | 0 | 4 | 0 | 5 | 16 | Influence functions of statistical functionals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C03 | M-estimators, Z-estimators, Gmm and the sandwich variance | 31 | 3 | 9 | 0 | 0 | 19 | M-estimators, Z-estimators, Gmm and the sandwich variance (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C04 | Latent-variable likelihoods, EM and ELBO gradient identities | 31 | 0 | 9 | 0 | 0 | 22 | Latent-variable likelihoods, EM and ELBO gradient identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C05 | Stein identities, Sure, score matching and Tweedie's formula | 30 | 1 | 3 | 0 | 0 | 26 | Stein identities, Sure, score matching and Tweedie's formula (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P28.C06 | Kernel density estimation - derivatives, bias, variance and bandwidth  | 22 | 0 | 10 | 0 | 0 | 12 | Kernel density estimation - derivatives, bias, variance and bandwidth derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C01 | GLM link functions - g, g', inverse link and its derivative | 13 | 0 | 3 | 0 | 0 | 10 | GLM link functions - g, g', inverse link and its derivative (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C02 | GLM variance functions, canonical links, score, Fisher information and | 22 | 2 | 2 | 0 | 0 | 18 | GLM variance functions, canonical links, score, Fisher information and IRLS (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C03 | Cox proportional hazards - partial likelihood, gradient, Hessian and r | 20 | 2 | 4 | 0 | 0 | 14 | Cox proportional hazards - partial likelihood, gradient, Hessian and related derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C04 | Linear mixed models - ML and REML likelihood derivatives | 20 | 0 | 6 | 0 | 0 | 14 | Linear mixed models - ML and REML likelihood derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C05 | Kalman filter, smoother and state-space likelihood sensitivities | 34 | 1 | 13 | 0 | 0 | 20 | Kalman filter, smoother and state-space likelihood sensitivities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C06 | Conditional random fields, structured prediction and softmax-type outp | 16 | 0 | 8 | 0 | 0 | 8 | Conditional random fields, structured prediction and softmax-type output layers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C07 | Entropic optimal transport | 14 | 0 | 2 | 0 | 0 | 12 | Entropic optimal transport (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P29.C08 | Quantile and expectile regression, pinball and related losses - deriva | 14 | 1 | 2 | 0 | 0 | 11 | Quantile and expectile regression, pinball and related losses - derivatives and subgradien (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P30.C01 | Black-Scholes-Merton Greeks - first, second and third order | 34 | 5 | 9 | 0 | 0 | 20 | Black-Scholes-Merton Greeks - first, second and third order (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P30.C02 | Garman-Kohlhagen | 33 | 1 | 18 | 0 | 0 | 14 | Garman-Kohlhagen (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P30.C03 | Implied volatility, smile derivatives, Dupire local volatility and Bre | 26 | 0 | 10 | 0 | 0 | 16 | Implied volatility, smile derivatives, Dupire local volatility and Breeden-Litzenberger (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P30.C04 | Bonds, yield curves and short-rate models - duration, convexity, param | 52 | 3 | 14 | 0 | 0 | 35 | Bonds, yield curves and short-rate models - duration, convexity, parametric curves and sen (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P31.C01 | Thermodynamic derivative identities | 41 | 1 | 9 | 0 | 0 | 31 | Thermodynamic derivative identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P31.C02 | Equations of state - derivatives of ideal gas, van der Waals, Redlich- | 27 | 0 | 9 | 0 | 0 | 18 | Equations of state - derivatives of ideal gas, van der Waals, Redlich-Kwong and Peng-Robin (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P31.C03 | Statistical mechanics - partition-function derivatives, fluctuations a | 38 | 2 | 10 | 0 | 0 | 26 | Statistical mechanics - partition-function derivatives, fluctuations and quantum distribut (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P31.C04 | Classical mechanics - Lagrangian and Hamiltonian derivative identities | 40 | 0 | 10 | 0 | 0 | 30 | Classical mechanics - Lagrangian and Hamiltonian derivative identities, Poisson brackets,  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P32.C01 | Special relativity - Lorentz factor, boosts, velocity addition, four-v | 24 | 0 | 5 | 0 | 0 | 19 | Special relativity - Lorentz factor, boosts, velocity addition, four-vectors (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P32.C02 | Electromagnetism - potentials, fields, gauge, Lienard-Wiechert and rad | 30 | 1 | 6 | 0 | 0 | 23 | Electromagnetism - potentials, fields, gauge, Lienard-Wiechert and radiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P32.C03 | Quantum mechanics - Hellmann-Feynman, perturbation derivatives, commut | 37 | 0 | 10 | 0 | 0 | 27 | Quantum mechanics - Hellmann-Feynman, perturbation derivatives, commutators, Heisenberg an (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P32.C04 | Fluid dynamics - material derivative, conservation laws, vorticity, Be | 37 | 0 | 8 | 0 | 0 | 29 | Fluid dynamics - material derivative, conservation laws, vorticity, Bernoulli, hyperbolic  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P33.C01 | Rules | 48 | 1 | 15 | 0 | 0 | 32 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P33.C02 | Control and signals - sensitivities, loop shaping, root and eigenvalue | 32 | 0 | 12 | 0 | 0 | 20 | Control and signals - sensitivities, loop shaping, root and eigenvalue derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P33.C03 | Chemical and enzyme kinetics, thermochemistry sensitivities | 34 | 0 | 11 | 0 | 0 | 23 | Chemical and enzyme kinetics, thermochemistry sensitivities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P33.C04 | Optics - refraction, Fresnel coefficients, lenses, dispersion and beam | 37 | 0 | 7 | 0 | 0 | 30 | Optics - refraction, Fresnel coefficients, lenses, dispersion and beams (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P34.C01 | Geodesy and navigation - great-circle, ellipsoidal coordinate and meas | 30 | 1 | 6 | 0 | 0 | 23 | Geodesy and navigation - great-circle, ellipsoidal coordinate and measurement Jacobians (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P35.C01 | Rules | 61 | 3 | 10 | 0 | 0 | 48 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P36.C01 | Explicit finite-difference weights from Lagrange polynomials | 24 | 1 | 2 | 0 | 0 | 21 | Explicit finite-difference weights from Lagrange polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P36.C02 | Savitzky-Golay algebra - power sums, closed-form coefficients and nois | 13 | 0 | 12 | 0 | 0 | 1 | Savitzky-Golay algebra - power sums, closed-form coefficients and noise gain (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P36.C03 | Sobel-Feldman and Prewitt kernels in n dimensions | 9 | 0 | 5 | 0 | 0 | 4 | Sobel-Feldman and Prewitt kernels in n dimensions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P37.C01 | Further Black-Scholes-Merton Greeks and digital options | 25 | 3 | 8 | 0 | 0 | 14 | Further Black-Scholes-Merton Greeks and digital options (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P37.C02 | Local volatility - Dupire derivation and parametric models | 11 | 1 | 1 | 0 | 0 | 9 | Local volatility - Dupire derivation and parametric models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P37.C03 | SABR model - parameters, implied-volatility ingredients and normal vol | 13 | 0 | 1 | 0 | 0 | 12 | SABR model - parameters, implied-volatility ingredients and normal volatility (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P37.C04 | Heston model - parameters and variance moments | 7 | 0 | 1 | 0 | 0 | 6 | Heston model - parameters and variance moments (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P37.C05 | Nelson-Siegel and Svensson loadings | 6 | 1 | 4 | 0 | 0 | 1 | Nelson-Siegel and Svensson loadings (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P38.C01 | Fisher information - structural results and reparametrisation | 15 | 3 | 1 | 0 | 0 | 11 | Fisher information - structural results and reparametrisation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P38.C02 | Reparametrised scores and Fisher information | 29 | 0 | 20 | 0 | 0 | 9 | Reparametrised scores and Fisher information (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P38.C03 | Exponential-family table | 25 | 13 | 3 | 0 | 0 | 9 | Exponential-family table (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P38.C04 | Generalised linear models - link and mean functions, ordinal and categ | 12 | 1 | 4 | 0 | 0 | 7 | Generalised linear models - link and mean functions, ordinal and categorical links (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P38.C05 | Cox partial likelihood with tied event times | 10 | 0 | 3 | 0 | 0 | 7 | Cox partial likelihood with tied event times (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P39.C01 | Bridgman's thermodynamic equations | 27 | 0 | 25 | 0 | 0 | 2 | Bridgman's thermodynamic equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P39.C02 | Complete first-derivative table | 72 | 0 | 72 | 0 | 0 | 0 | Complete first-derivative table (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P39.C03 | Named identities read off the full table | 12 | 0 | 6 | 0 | 0 | 6 | Named identities read off the full table (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P39.C04 | Van der Waals, Redlich-Kwong, Soave and Peng-Robinson - constants and  | 23 | 0 | 14 | 0 | 0 | 9 | Van der Waals, Redlich-Kwong, Soave and Peng-Robinson - constants and thermodynamic functi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C01 | Isochoric-split neo-Hookean, Mooney-Rivlin and Ogden stresses | 20 | 0 | 15 | 0 | 0 | 5 | Isochoric-split neo-Hookean, Mooney-Rivlin and Ogden stresses (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C02 | Lienard-Wiechert potentials - retarded-time derivatives | 11 | 0 | 4 | 0 | 0 | 7 | Lienard-Wiechert potentials - retarded-time derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C03 | Hellmann-Feynman theorem - statement and applications | 7 | 0 | 3 | 0 | 0 | 4 | Hellmann-Feynman theorem - statement and applications (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C04 | Rodrigues' formula and quaternion derivative | 9 | 0 | 0 | 0 | 0 | 9 | Rodrigues' formula and quaternion derivative (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C05 | Geodetic, ECEF, ENU and Ned frames; pinhole conventions | 8 | 0 | 1 | 0 | 0 | 7 | Geodetic, ECEF, ENU and Ned frames; pinhole conventions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C06 | Automatic differentiation facts | 10 | 0 | 2 | 0 | 0 | 8 | Automatic differentiation facts (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P40.C07 | Sellmeier coefficients and derived quantities | 7 | 2 | 1 | 0 | 0 | 4 | Sellmeier coefficients and derived quantities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P41.C01 | Rules | 96 | 0 | 0 | 0 | 96 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P41.C02 | Counterexample Checks and Counting | 16 | 4 | 4 | 0 | 0 | 8 | Counterexample Checks and Counting (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P42.C01 | Partial derivatives of polynomials and monomials in two variables | 115 | 0 | 115 | 0 | 0 | 0 | Partial derivatives of polynomials and monomials in two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P42.C02 | Partial derivatives of algebraic functions of two variables | 150 | 0 | 150 | 0 | 0 | 0 | Partial derivatives of algebraic functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P42.C03 | Partial derivatives of exponential and logarithmic functions of two va | 194 | 0 | 194 | 0 | 0 | 0 | Partial derivatives of exponential and logarithmic functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P42.C04 | Partial derivatives of trigonometric and hyperbolic functions of two v | 240 | 0 | 240 | 0 | 0 | 0 | Partial derivatives of trigonometric and hyperbolic functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P42.C05 | Partial derivatives of mixed, special and information-theoretic functi | 54 | 0 | 54 | 0 | 0 | 0 | Partial derivatives of mixed, special and information-theoretic functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P43.C01 | Partial derivatives of functions of three variables, first and second  | 209 | 0 | 209 | 0 | 0 | 0 | Partial derivatives of functions of three variables, first and second order (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P43.C02 | Radial functions in three dimensions, potentials and spherical angles | 57 | 0 | 57 | 0 | 0 | 0 | Radial functions in three dimensions, potentials and spherical angles (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C01 | Spherical and cylindrical angle functions of Cartesian coordinates | 32 | 0 | 32 | 0 | 0 | 0 | Spherical and cylindrical angle functions of Cartesian coordinates (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C02 | Cobb-Douglas production function partial derivatives | 19 | 0 | 13 | 0 | 0 | 6 | Cobb-Douglas production function partial derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C03 | Constant elasticity of substitution | 30 | 0 | 20 | 0 | 0 | 10 | Constant elasticity of substitution (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C04 | Utility functions, marginal rates of substitution and demand derivativ | 46 | 0 | 23 | 0 | 0 | 23 | Utility functions, marginal rates of substitution and demand derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C05 | Thermodynamic partial derivatives of the ideal gas and exact different | 49 | 0 | 38 | 0 | 0 | 11 | Thermodynamic partial derivatives of the ideal gas and exact differentials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C06 | Optimization test functions of two variables | 56 | 0 | 56 | 0 | 0 | 0 | Optimization test functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P44.C07 | Laplacian of radial functions in 2, 3 and n dimensions verified by fin | 11 | 0 | 6 | 0 | 0 | 5 | Laplacian of radial functions in 2, 3 and n dimensions verified by finite differences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P45.C01 | Partial derivatives and Hessians of standard functions of n variables, | 69 | 19 | 28 | 0 | 0 | 22 | Partial derivatives and Hessians of standard functions of n variables, index notation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P46.C01 | Rules | 34 | 0 | 0 | 0 | 34 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P46.C02 | Homogeneous functions with Euler identity verification | 171 | 0 | 133 | 0 | 0 | 38 | Homogeneous functions with Euler identity verification (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P46.C03 | Non-homogeneous counterexamples and weighted homogeneity | 13 | 0 | 9 | 0 | 0 | 4 | Non-homogeneous counterexamples and weighted homogeneity (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P46.C04 | Gradient of standard scalar fields | 67 | 0 | 30 | 0 | 24 | 13 | Gradient of standard scalar fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P47.C01 | Rules | 20 | 0 | 0 | 0 | 20 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P47.C02 | Directional derivatives of standard fields | 75 | 0 | 23 | 0 | 26 | 26 | Directional derivatives of standard fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P47.C03 | Gradients of implicit surface functions | 35 | 0 | 26 | 0 | 0 | 9 | Gradients of implicit surface functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P47.C04 | Parametric surfaces: normal vectors and area elements | 84 | 0 | 10 | 0 | 12 | 62 | Parametric surfaces: normal vectors and area elements (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P48.C01 | Rules | 26 | 0 | 0 | 0 | 26 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P48.C02 | Worked chain-rule table: z = f(x,y), x = x(t), y = y(t), derivative dz | 43 | 1 | 25 | 0 | 0 | 17 | Worked chain-rule table: z = f(x,y), x = x(t), y = y(t), derivative dz/dt (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P48.C03 | Second-order chain rule table | 6 | 0 | 5 | 0 | 0 | 1 | Second-order chain rule table (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P48.C04 | Chain rule in coordinate substitutions: polar, cylindrical, spherical | 31 | 0 | 0 | 0 | 31 | 0 | Chain rule in coordinate substitutions: polar, cylindrical, spherical (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P49.C01 | Rules | 59 | 0 | 0 | 0 | 59 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P50.C01 | Rules | 39 | 0 | 0 | 0 | 39 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P50.C02 | Classic implicit curves F(x,y) = 0: partials, dy/dx, d2y/dx2 | 134 | 0 | 85 | 0 | 0 | 49 | Classic implicit curves F(x,y) = 0: partials, dy/dx, d2y/dx2 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P51.C01 | Implicit surfaces F(x,y,z) = 0: implicit partials z_x, z_y and second  | 37 | 0 | 35 | 0 | 0 | 2 | Implicit surfaces F(x,y,z) = 0: implicit partials z_x, z_y and second partials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P52.C01 | Polar curves r = r(theta): dy/dx and d2y/dx2 | 16 | 0 | 1 | 0 | 0 | 15 | Polar curves r = r(theta): dy/dx and d2y/dx2 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P52.C02 | Parametric curves: dy/dx and d2y/dx2 | 26 | 0 | 0 | 0 | 0 | 26 | Parametric curves: dy/dx and d2y/dx2 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P52.C03 | Envelopes of one-parameter families F(x,y,c) = 0, envelope from F = F_ | 13 | 0 | 4 | 0 | 0 | 9 | Envelopes of one-parameter families F(x,y,c) = 0, envelope from F = F_c = 0 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P52.C04 | Curvature of standard graphs y = f(x) | 16 | 0 | 0 | 0 | 0 | 16 | Curvature of standard graphs y = f(x) (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P53.C01 | Rules | 48 | 0 | 0 | 0 | 48 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P53.C02 | Local inversion examples and Jacobians of inverse maps | 14 | 0 | 0 | 0 | 0 | 14 | Local inversion examples and Jacobians of inverse maps (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P54.C01 | Rules | 61 | 0 | 0 | 0 | 61 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P54.C02 | Classification of critical points of standard functions of two variabl | 96 | 21 | 75 | 0 | 0 | 0 | Classification of critical points of standard functions of two variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P54.C03 | Definiteness of symmetric matrices by leading principal minors and eig | 20 | 0 | 0 | 0 | 0 | 20 | Definiteness of symmetric matrices by leading principal minors and eigenvalues (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P54.C04 | Absolute extrema on closed bounded regions: worked problems | 18 | 0 | 13 | 0 | 0 | 5 | Absolute extrema on closed bounded regions: worked problems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P54.C05 | Diagonal quadratic examples by parameter | 6 | 0 | 6 | 0 | 0 | 0 | Diagonal quadratic examples by parameter (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P55.C01 | Gradients, Hessians and minima of the standard optimization test funct | 185 | 8 | 35 | 0 | 0 | 142 | Gradients, Hessians and minima of the standard optimization test functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C01 | Rules | 107 | 0 | 0 | 0 | 107 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C02 | Worked Lagrange-multiplier problems with one equality constraint | 19 | 1 | 17 | 0 | 0 | 1 | Worked Lagrange-multiplier problems with one equality constraint (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C03 | Bordered Hessian second-order test applied to the worked problems | 19 | 1 | 17 | 0 | 0 | 1 | Bordered Hessian second-order test applied to the worked problems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C04 | Worked KKT problems with inequality constraints | 11 | 4 | 7 | 0 | 0 | 0 | Worked KKT problems with inequality constraints (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C05 | Standard geometric, economic, statistical and spectral optimization re | 30 | 1 | 14 | 0 | 0 | 15 | Standard geometric, economic, statistical and spectral optimization results (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C06 | Dual functions and dual gradients of standard problems | 10 | 2 | 4 | 0 | 0 | 4 | Dual functions and dual gradients of standard problems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P56.C07 | Sensitivity, shadow-price and envelope-theorem examples | 15 | 0 | 8 | 0 | 0 | 7 | Sensitivity, shadow-price and envelope-theorem examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C01 | Rules | 69 | 0 | 0 | 0 | 69 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C02 | Jacobian matrices and determinants of standard coordinate and parametr | 35 | 10 | 13 | 0 | 0 | 12 | Jacobian matrices and determinants of standard coordinate and parametrization maps (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C03 | Normalizing-flow layers and their log-determinants | 21 | 0 | 9 | 0 | 0 | 12 | Normalizing-flow layers and their log-determinants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C04 | Change of variables for probability densities, standard transformation | 25 | 0 | 5 | 0 | 0 | 20 | Change of variables for probability densities, standard transformations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C05 | Hessians of standard scalar functions | 23 | 0 | 14 | 0 | 0 | 9 | Hessians of standard scalar functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P57.C06 | Hessian-vector products and curvature approximations | 16 | 0 | 7 | 0 | 0 | 9 | Hessian-vector products and curvature approximations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P58.C01 | Rules | 69 | 0 | 0 | 0 | 69 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P58.C02 | Explicit Taylor expansions of standard functions of several variables | 52 | 29 | 20 | 0 | 0 | 3 | Explicit Taylor expansions of standard functions of several variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P58.C03 | Gradients and Hessians at the Taylor expansion centers | 45 | 25 | 17 | 0 | 0 | 3 | Gradients and Hessians at the Taylor expansion centers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P58.C04 | Smoothness constants | 14 | 8 | 3 | 0 | 0 | 3 | Smoothness constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P58.C05 | Convexity classification of standard two-variable functions by their H | 21 | 6 | 15 | 0 | 0 | 0 | Convexity classification of standard two-variable functions by their Hessians (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P59.C01 | Rules | 90 | 0 | 0 | 0 | 90 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P59.C02 | Worked iteration examples | 16 | 0 | 3 | 0 | 0 | 13 | Worked iteration examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C01 | Rules | 63 | 0 | 0 | 0 | 63 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C02 | Exact first-order ODEs M dx + N dy = 0 with potentials | 21 | 0 | 21 | 0 | 0 | 0 | Exact first-order ODEs M dx + N dy = 0 with potentials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C03 | Non-exact equations solved by integrating factors | 14 | 0 | 14 | 0 | 0 | 0 | Non-exact equations solved by integrating factors (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C04 | Conservative-field tests and potentials in three variables | 13 | 0 | 6 | 0 | 0 | 7 | Conservative-field tests and potentials in three variables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C05 | Line integrals of exact and non-exact forms | 9 | 0 | 2 | 0 | 0 | 7 | Line integrals of exact and non-exact forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P60.C06 | Thermodynamic exact differentials and Maxwell relations | 14 | 0 | 3 | 0 | 0 | 11 | Thermodynamic exact differentials and Maxwell relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P61.C01 | Rules | 61 | 0 | 0 | 0 | 61 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P61.C02 | Gaussian and mean curvature of standard graphs z = f(x,y) | 9 | 0 | 6 | 0 | 0 | 3 | Gaussian and mean curvature of standard graphs z = f(x,y) (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P61.C03 | Special surfaces and curves: curvature data | 14 | 4 | 3 | 0 | 0 | 7 | Special surfaces and curves: curvature data (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P62.C01 | Rules | 66 | 0 | 0 | 0 | 66 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P62.C02 | Limits at the origin: existence, value and reason | 26 | 12 | 13 | 0 | 0 | 1 | Limits at the origin: existence, value and reason (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P62.C03 | Implicit and inverse function derivatives and sensitivity examples | 15 | 3 | 10 | 0 | 0 | 2 | Implicit and inverse function derivatives and sensitivity examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C01 | Arithmetic function definitions and Dirichlet series | 60 | 2 | 8 | 0 | 0 | 50 | Arithmetic function definitions and Dirichlet series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C02 | Bell series, Lambert series, and generating-function identities for ar | 40 | 0 | 3 | 0 | 0 | 37 | Bell series, Lambert series, and generating-function identities for arithmetic functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C03 | Average orders, summatory functions, and extreme orders of arithmetic  | 67 | 1 | 13 | 0 | 0 | 53 | Average orders, summatory functions, and extreme orders of arithmetic functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C04 | Dirichlet convolution algebra, Mobius inversion variants, multiplicati | 68 | 0 | 7 | 0 | 0 | 61 | Dirichlet convolution algebra, Mobius inversion variants, multiplicative-function identiti (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C05 | Euler totient identities and facts | 69 | 0 | 4 | 0 | 0 | 65 | Euler totient identities and facts (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C06 | Partition functions, Euler pentagonal theorem, Ramanujan tau, sums of  | 52 | 0 | 8 | 0 | 0 | 44 | Partition functions, Euler pentagonal theorem, Ramanujan tau, sums of squares (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C07 | Ramanujan tau function and Fourier coefficients of modular forms | 47 | 1 | 11 | 0 | 0 | 35 | Ramanujan tau function and Fourier coefficients of modular forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P63.C08 | Sums of squares and representation numbers | 39 | 0 | 22 | 0 | 0 | 17 | Sums of squares and representation numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P64.C01 | Legendre, Jacobi, Kronecker symbols and reciprocity | 55 | 0 | 12 | 0 | 0 | 43 | Legendre, Jacobi, Kronecker symbols and reciprocity (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P64.C02 | Dirichlet characters, Gauss sums, Jacobi sums, Kloosterman sums, chara | 54 | 2 | 6 | 0 | 0 | 46 | Dirichlet characters, Gauss sums, Jacobi sums, Kloosterman sums, character sums (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P65.C01 | Orders, primitive roots, Carmichael function, classical congruence the | 69 | 0 | 7 | 0 | 0 | 62 | Orders, primitive roots, Carmichael function, classical congruence theorems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P65.C02 | Chinese remainder theorem, Hensel lifting, linear congruences | 48 | 1 | 13 | 0 | 0 | 34 | Chinese remainder theorem, Hensel lifting, linear congruences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P66.C01 | Diophantine equations | 121 | 0 | 9 | 0 | 0 | 112 | Diophantine equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P66.C02 | Continued fractions, convergents, best approximation, special expansio | 108 | 10 | 16 | 0 | 0 | 82 | Continued fractions, convergents, best approximation, special expansions, metric theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P67.C01 | Prime counting functions, Chebyshev functions, prime number theorem an | 65 | 1 | 15 | 0 | 0 | 49 | Prime counting functions, Chebyshev functions, prime number theorem and error terms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P67.C02 | Prime number theorem forms, li(x), Riemann R(x), explicit formulae | 47 | 3 | 5 | 0 | 0 | 39 | Prime number theorem forms, li(x), Riemann R(x), explicit formulae (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P67.C03 | Mertens theorems, prime sums and products, special prime constants, pr | 63 | 0 | 20 | 0 | 0 | 43 | Mertens theorems, prime sums and products, special prime constants, prime conjectures (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P68.C01 | Sieve methods, primality testing, factoring algorithm complexities | 61 | 0 | 28 | 0 | 0 | 33 | Sieve methods, primality testing, factoring algorithm complexities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P68.C02 | Special prime families | 55 | 0 | 6 | 0 | 0 | 49 | Special prime families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P69.C01 | Riemann zeta function, functional equation, special values, zero-free  | 89 | 14 | 12 | 0 | 0 | 63 | Riemann zeta function, functional equation, special values, zero-free regions, hypothesis  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P69.C02 | Dirichlet L-functions, Hurwitz and Epstein zeta, Selberg class, Perron | 62 | 10 | 9 | 0 | 0 | 43 | Dirichlet L-functions, Hurwitz and Epstein zeta, Selberg class, Perron, Tauberian theorems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P69.C03 | Perron, Tauberian theorems, circle method, additive number theory | 44 | 0 | 14 | 0 | 0 | 30 | Perron, Tauberian theorems, circle method, additive number theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P69.C04 | Additive combinatorics and additive number theory | 62 | 0 | 21 | 0 | 0 | 41 | Additive combinatorics and additive number theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P70.C01 | Number fields, class numbers, units, ideals, ramification, cyclotomic  | 89 | 1 | 13 | 0 | 0 | 75 | Number fields, class numbers, units, ideals, ramification, cyclotomic and quadratic fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P70.C02 | p-adic numbers, p-adic analysis, Iwasawa theory | 67 | 0 | 26 | 0 | 0 | 41 | p-adic numbers, p-adic analysis, Iwasawa theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P71.C01 | Weierstrass forms, group law, invariants, torsion, rank, L-functions,  | 78 | 0 | 16 | 0 | 0 | 62 | Weierstrass forms, group law, invariants, torsion, rank, L-functions, Bsd, point counting, (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P71.C02 | Elliptic curves over finite fields, L-functions, modularity, isogenies | 88 | 1 | 13 | 0 | 0 | 74 | Elliptic curves over finite fields, L-functions, modularity, isogenies, Cm, point counting (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P72.C01 | Modular forms, Eisenstein series, Ramanujan differential identities, t | 88 | 2 | 18 | 0 | 0 | 68 | Modular forms, Eisenstein series, Ramanujan differential identities, theta and eta, Hecke  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P73.C01 | Binary quadratic forms, genus theory, composition, Hasse-Minkowski, ma | 65 | 0 | 8 | 0 | 0 | 57 | Binary quadratic forms, genus theory, composition, Hasse-Minkowski, mass formula (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P73.C02 | Equidistribution, exponential sum bounds, and discrepancy | 45 | 0 | 11 | 0 | 0 | 34 | Equidistribution, exponential sum bounds, and discrepancy (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P73.C03 | Integer sequences tied to number theory: perfect, amicable, abundant,  | 91 | 5 | 9 | 0 | 0 | 77 | Integer sequences tied to number theory: perfect, amicable, abundant, Carmichael, Smith, H (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P74.C01 | Rsa, Diffie-Hellman, ElGamal, Rabin, Blum-Blum-Shub, discrete logarith | 66 | 0 | 15 | 0 | 0 | 51 | Rsa, Diffie-Hellman, ElGamal, Rabin, Blum-Blum-Shub, discrete logarithm and factoring algo (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P75.C01 | Derivatives of Dirichlet series, L-functions, zeta values, theta/eta/E | 65 | 1 | 16 | 0 | 0 | 48 | Derivatives of Dirichlet series, L-functions, zeta values, theta/eta/Eisenstein in tau, co (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P76.C01 | Further Dirichlet series | 47 | 2 | 28 | 0 | 0 | 17 | Further Dirichlet series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P76.C02 | Transcendence, irrationality, and named number-theoretic constants | 66 | 0 | 19 | 0 | 0 | 47 | Transcendence, irrationality, and named number-theoretic constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P77.C01 | Named results and open problems | 26 | 0 | 10 | 0 | 0 | 16 | Named results and open problems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P78.C01 | Jacobi theta functions, derivatives, lattice theta series, and modular | 66 | 5 | 11 | 0 | 0 | 50 | Jacobi theta functions, derivatives, lattice theta series, and modular-origin series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P79.C01 | Gaussian and Eisenstein integers, specific number fields, binomial con | 72 | 26 | 9 | 0 | 0 | 37 | Gaussian and Eisenstein integers, specific number fields, binomial congruences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P79.C02 | Binomial and factorial congruences, divisibility of combinatorial numb | 38 | 0 | 7 | 0 | 0 | 31 | Binomial and factorial congruences, divisibility of combinatorial numbers, power sums (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P80.C01 | Specific curves and their data | 49 | 3 | 14 | 0 | 0 | 32 | Specific curves and their data (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P81.C01 | Special values L(1, chi_D), generalized Bernoulli numbers, and zeta_K( | 48 | 40 | 3 | 0 | 0 | 5 | Special values L(1, chi_D), generalized Bernoulli numbers, and zeta_K(-1) (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P82.C01 | Gauss sums of small quadratic characters, unit group structures, primi | 49 | 21 | 16 | 0 | 0 | 12 | Gauss sums of small quadratic characters, unit group structures, primitive roots, orders,  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P83.C01 | Exact values at x = 10, 10**2, ..., 10**6 | 27 | 5 | 3 | 0 | 0 | 19 | Exact values at x = 10, 10**2, ..., 10**6 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P84.C01 | Toy examples with exact values | 18 | 0 | 4 | 0 | 0 | 14 | Toy examples with exact values (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P85.C01 | Quadratic, cubic, quartic residue sets and sample symbol values | 34 | 0 | 0 | 0 | 0 | 34 | Quadratic, cubic, quartic residue sets and sample symbol values (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C02 | Counting principles and inclusion-exclusion | 43 | 0 | 21 | 0 | 0 | 22 | Counting principles and inclusion-exclusion (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C03 | Pigeonhole, double counting and bijections | 33 | 0 | 12 | 0 | 0 | 21 | Pigeonhole, double counting and bijections (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C04 | Permutations: arrangements, circular and with repetition | 41 | 0 | 7 | 0 | 0 | 34 | Permutations: arrangements, circular and with repetition (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C05 | Derangements, rencontres, special restricted permutations | 26 | 0 | 6 | 0 | 0 | 20 | Derangements, rencontres, special restricted permutations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C06 | Cycle structure, Stirling numbers of the first kind, cycle index | 48 | 16 | 5 | 0 | 0 | 27 | Cycle structure, Stirling numbers of the first kind, cycle index (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C07 | Permutation statistics: inversions, descents, Eulerian and Mahonian nu | 44 | 0 | 9 | 0 | 0 | 35 | Permutation statistics: inversions, descents, Eulerian and Mahonian numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C08 | Longest increasing subsequences, pattern avoidance, signed permutation | 33 | 8 | 7 | 0 | 0 | 18 | Longest increasing subsequences, pattern avoidance, signed permutations, Young tableaux (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C09 | Signed permutations, hyperoctahedral group, Young tableaux, hook lengt | 52 | 0 | 10 | 0 | 0 | 42 | Signed permutations, hyperoctahedral group, Young tableaux, hook length formula, Rsk (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C10 | Binomial coefficients: identities, congruences, transforms, q-analogue | 108 | 2 | 24 | 0 | 0 | 82 | Binomial coefficients: identities, congruences, transforms, q-analogues, multinomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P86.C11 | q-binomials, multinomials, trinomials, Catalan identities, ballot prob | 75 | 0 | 27 | 0 | 0 | 48 | q-binomials, multinomials, trinomials, Catalan identities, ballot problems and the cycle l (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P87.C01 | Set partitions: Bell numbers, Stirling numbers of the second kind, Nar | 49 | 0 | 2 | 0 | 0 | 47 | Set partitions: Bell numbers, Stirling numbers of the second kind, Narayana, Lah, Fubini (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P87.C02 | Burnside and Polya enumeration, necklaces, Lyndon words, de Bruijn seq | 31 | 0 | 3 | 0 | 0 | 28 | Burnside and Polya enumeration, necklaces, Lyndon words, de Bruijn sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P87.C03 | Tilings, alternating sign matrices, lattice paths and walks | 40 | 0 | 4 | 0 | 0 | 36 | Tilings, alternating sign matrices, lattice paths and walks (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P87.C04 | Enumerative miscellany: Josephus, Hanoi, Gray codes, Frobenius problem | 60 | 0 | 5 | 0 | 0 | 55 | Enumerative miscellany: Josephus, Hanoi, Gray codes, Frobenius problem, queens, Nim, and p (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C01 | Compositions: counting and restricted compositions | 31 | 0 | 0 | 0 | 0 | 31 | Compositions: counting and restricted compositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C02 | Integer partitions: counting, generating functions and basic identitie | 32 | 1 | 1 | 0 | 0 | 30 | Integer partitions: counting, generating functions and basic identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C03 | Ferrers and Young diagrams, conjugation, Durfee squares and Frobenius  | 25 | 1 | 6 | 0 | 0 | 18 | Ferrers and Young diagrams, conjugation, Durfee squares and Frobenius symbols (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C04 | Euler pentagonal theorem, q-series and Rogers-Ramanujan type identitie | 38 | 0 | 13 | 0 | 0 | 25 | Euler pentagonal theorem, q-series and Rogers-Ramanujan type identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C05 | Partition congruences, asymptotics, cranks, ranks and the eta function | 48 | 1 | 4 | 0 | 0 | 43 | Partition congruences, asymptotics, cranks, ranks and the eta function (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P88.C06 | Plane partitions, MacMahon's formula and solid partitions | 25 | 0 | 4 | 0 | 0 | 21 | Plane partitions, MacMahon's formula and solid partitions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P89.C01 | Motzkin, Schroeder, Delannoy, Riordan, Fine, Narayana numbers and latt | 57 | 0 | 15 | 0 | 0 | 42 | Motzkin, Schroeder, Delannoy, Riordan, Fine, Narayana numbers and lattice-path statistics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P89.C02 | Bernoulli numbers and Bernoulli polynomials | 44 | 0 | 6 | 0 | 0 | 38 | Bernoulli numbers and Bernoulli polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P89.C03 | Euler numbers and polynomials, secant and tangent numbers, Euler zigza | 24 | 0 | 1 | 0 | 0 | 23 | Euler numbers and polynomials, secant and tangent numbers, Euler zigzag, Genocchi numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P89.C04 | Harmonic numbers and generalised harmonic numbers | 27 | 0 | 0 | 0 | 0 | 27 | Harmonic numbers and generalised harmonic numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C02 | Labeled trees: Cayley, Pruefer, degree sequences, forests | 45 | 0 | 4 | 0 | 0 | 41 | Labeled trees: Cayley, Pruefer, degree sequences, forests (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C03 | Unlabeled trees and rooted trees | 12 | 0 | 0 | 0 | 0 | 12 | Unlabeled trees and rooted trees (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C04 | Chromatic polynomials and the Tutte polynomial | 50 | 2 | 7 | 0 | 0 | 41 | Chromatic polynomials and the Tutte polynomial (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C05 | Matchings, perfect matchings, independent sets | 38 | 0 | 7 | 0 | 0 | 31 | Matchings, perfect matchings, independent sets (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C06 | Ramsey theory, Turan-type extremal graph theory, Zarankiewicz | 47 | 1 | 17 | 0 | 0 | 29 | Ramsey theory, Turan-type extremal graph theory, Zarankiewicz (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C07 | Extremal set theory, posets and order theory, Kneser graphs, Moore bou | 46 | 0 | 14 | 0 | 0 | 32 | Extremal set theory, posets and order theory, Kneser graphs, Moore bound (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C08 | The probabilistic method, concentration, local lemma and random graphs | 37 | 0 | 6 | 0 | 0 | 31 | The probabilistic method, concentration, local lemma and random graphs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P90.C09 | Enumeration of graphs by order: unlabeled, labeled, connected, biparti | 30 | 0 | 7 | 0 | 0 | 23 | Enumeration of graphs by order: unlabeled, labeled, connected, bipartite, tournaments, reg (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P91.C01 | Classical sequences, limits and convergence tests | 84 | 0 | 19 | 0 | 0 | 65 | Classical sequences, limits and convergence tests (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C01 | Pi: arctangent series, Machin-like formulas and classical series | 24 | 7 | 7 | 0 | 0 | 10 | Pi: arctangent series, Machin-like formulas and classical series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C02 | Ramanujan-type series for 1/pi | 27 | 3 | 2 | 0 | 0 | 22 | Ramanujan-type series for 1/pi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C03 | Pi: AGM, Borwein iterations, Bbp-type formulas, products and approxima | 24 | 0 | 6 | 0 | 0 | 18 | Pi: AGM, Borwein iterations, Bbp-type formulas, products and approximations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C04 | Zeta values, Dirichlet L-values, Apery and Catalan constants | 33 | 10 | 7 | 0 | 0 | 16 | Zeta values, Dirichlet L-values, Apery and Catalan constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C05 | Dirichlet L-values, class number formula and zeta at negative integers | 18 | 13 | 0 | 0 | 0 | 5 | Dirichlet L-values, class number formula and zeta at negative integers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C06 | Euler products over primes and Dirichlet series identities | 20 | 0 | 5 | 0 | 0 | 15 | Euler products over primes and Dirichlet series identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C07 | Infinite products: trigonometric, hyperbolic, Gamma and Weierstrass pr | 31 | 1 | 9 | 0 | 0 | 21 | Infinite products: trigonometric, hyperbolic, Gamma and Weierstrass products and partial f (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C08 | q-series products: Euler, Jacobi, Gauss, Rogers-Ramanujan, theta and e | 15 | 0 | 3 | 0 | 0 | 12 | q-series products: Euler, Jacobi, Gauss, Rogers-Ramanujan, theta and eta products (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P92.C09 | Theta functions, Dedekind eta and q-binomial identities | 12 | 0 | 3 | 0 | 0 | 9 | Theta functions, Dedekind eta and q-binomial identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P93.C01 | Uniform and dual polyhedra data | 229 | 0 | 0 | 0 | 0 | 229 | Uniform and dual polyhedra data (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C01 | Triangle notation: sides a, b, c opposite angles A, B, C; s = | 62 | 0 | 7 | 0 | 0 | 55 | Triangle notation: sides a, b, c opposite angles A, B, C; s = (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C02 | Triangle radii, distances between centers and cevian lengths | 76 | 0 | 6 | 0 | 0 | 70 | Triangle radii, distances between centers and cevian lengths (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C03 | Triangle centers in barycentric and trilinear coordinates | 52 | 1 | 2 | 0 | 0 | 49 | Triangle centers in barycentric and trilinear coordinates (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C04 | Quadrilaterals | 40 | 0 | 0 | 0 | 0 | 40 | Quadrilaterals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C05 | Regular polygons | 73 | 15 | 8 | 0 | 0 | 50 | Regular polygons (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P94.C06 | Circles, power of a point, inversion, Apollonian circles, packings and | 77 | 2 | 4 | 0 | 0 | 71 | Circles, power of a point, inversion, Apollonian circles, packings and chains (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P95.C01 | Johnson solids | 276 | 0 | 0 | 0 | 0 | 276 | Johnson solids (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P95.C02 | Space groups | 230 | 0 | 0 | 0 | 0 | 230 | Space groups (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P95.C03 | Crystallographic point groups, Bravais lattices, wallpaper and frieze  | 108 | 3 | 21 | 0 | 0 | 84 | Crystallographic point groups, Bravais lattices, wallpaper and frieze groups, and tilings  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P96.C01 | Cycloid family, epi/hypocycloids, cardioid and limacon with area, leng | 95 | 2 | 8 | 0 | 0 | 85 | Cycloid family, epi/hypocycloids, cardioid and limacon with area, length, curvature, evolu (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P96.C02 | Lemniscates, Cassini ovals, rose curves and spirals | 53 | 4 | 0 | 0 | 0 | 49 | Lemniscates, Cassini ovals, rose curves and spirals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P96.C03 | Algebraic and transcendental classics | 67 | 1 | 0 | 0 | 0 | 66 | Algebraic and transcendental classics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P97.C01 | Bernstein-Bezier, B-spline and NURBS curve identities and derivative f | 42 | 0 | 10 | 0 | 0 | 32 | Bernstein-Bezier, B-spline and NURBS curve identities and derivative formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P98.C01 | Ellipse, hyperbola and parabola: canonical forms, measures, tangents,  | 83 | 0 | 0 | 0 | 0 | 83 | Ellipse, hyperbola and parabola: canonical forms, measures, tangents, curvature, evolutes  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P98.C02 | General conics, invariants, poles and polars, pencils and projective t | 55 | 0 | 6 | 0 | 0 | 49 | General conics, invariants, poles and polars, pencils and projective theorems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C01 | Gaussian and mean curvature of classical parametrized surfaces | 11 | 2 | 1 | 0 | 0 | 8 | Gaussian and mean curvature of classical parametrized surfaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C02 | Volumes, surface areas, centroids and moments of inertia of standard s | 80 | 3 | 2 | 0 | 0 | 75 | Volumes, surface areas, centroids and moments of inertia of standard solids (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C03 | Spherical, hyperbolic, projective and affine geometry | 119 | 2 | 18 | 0 | 0 | 99 | Spherical, hyperbolic, projective and affine geometry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C04 | Coordinate geometry in the plane and in space, vectors, Cayley-Menger  | 87 | 1 | 7 | 0 | 0 | 79 | Coordinate geometry in the plane and in space, vectors, Cayley-Menger determinants and coo (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C05 | Computational geometry: predicates, hulls, diagrams, triangulations, s | 100 | 0 | 16 | 0 | 0 | 84 | Computational geometry: predicates, hulls, diagrams, triangulations, searching and bounds (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C06 | Convex geometry, geometric inequalities, packing, lattices and the geo | 94 | 0 | 19 | 0 | 0 | 75 | Convex geometry, geometric inequalities, packing, lattices and the geometry of numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C07 | Fractal and measure geometry, topology of surfaces and knots | 125 | 0 | 20 | 0 | 0 | 105 | Fractal and measure geometry, topology of surfaces and knots (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P99.C08 | Differential geometry of curves and surfaces: theorems, variation and  | 109 | 0 | 16 | 0 | 0 | 93 | Differential geometry of curves and surfaces: theorems, variation and shape-derivative for (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P100.C01 | Partial derivatives, rates and shape derivatives of geometric measures | 45 | 0 | 3 | 0 | 0 | 42 | Partial derivatives, rates and shape derivatives of geometric measures (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P100.C02 | Regular polytopes in higher dimensions, Kepler-Poinsot solids, lattice | 91 | 1 | 23 | 0 | 0 | 67 | Regular polytopes in higher dimensions, Kepler-Poinsot solids, lattices, packings and kiss (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P100.C03 | Named theorems and results of Euclidean plane geometry, special triang | 86 | 0 | 13 | 0 | 0 | 73 | Named theorems and results of Euclidean plane geometry, special triangles and integer geom (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C01 | Sinusoidal spirals, hippopede, kampyle, bicorn, piriform, quadratrix,  | 19 | 2 | 0 | 0 | 0 | 17 | Sinusoidal spirals, hippopede, kampyle, bicorn, piriform, quadratrix, Gerono lemniscate, s (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C02 | Moments of inertia of the uniform Platonic, Archimedean and Catalan so | 27 | 0 | 0 | 0 | 0 | 27 | Moments of inertia of the uniform Platonic, Archimedean and Catalan solids about an axis t (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C03 | Vertex angular defect, vertex solid angle and sphericity of the Platon | 32 | 0 | 0 | 0 | 0 | 32 | Vertex angular defect, vertex solid angle and sphericity of the Platonic and Archimedean s (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C04 | Gaussian curvature of further surfaces | 14 | 1 | 3 | 0 | 0 | 10 | Gaussian curvature of further surfaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C05 | Symmetry groups, face-plane distances and face angles of the uniform a | 43 | 0 | 0 | 0 | 0 | 43 | Symmetry groups, face-plane distances and face angles of the uniform and Catalan solids (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C06 | Geometric constants and special angles | 39 | 1 | 1 | 0 | 0 | 37 | Geometric constants and special angles (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C07 | Regular hyperbolic tilings {p, q} | 38 | 0 | 0 | 0 | 0 | 38 | Regular hyperbolic tilings {p, q} (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C08 | Regular spherical tilings | 15 | 0 | 0 | 0 | 0 | 15 | Regular spherical tilings (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P101.C09 | Vertex degrees and face configurations of the Catalan solids | 22 | 0 | 0 | 0 | 0 | 22 | Vertex degrees and face configurations of the Catalan solids (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P102.C01 | Kinematics of a point particle: position r(t), velocity v = dr/dt, acc | 56 | 0 | 6 | 0 | 0 | 50 | Kinematics of a point particle: position r(t), velocity v = dr/dt, acceleration a = dv/dt, (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P103.C01 | Rules | 56 | 0 | 4 | 0 | 0 | 52 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P104.C01 | Rules | 59 | 1 | 5 | 0 | 0 | 53 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P105.C01 | Rules | 59 | 1 | 8 | 0 | 0 | 50 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P106.C01 | Rules | 76 | 1 | 4 | 0 | 0 | 71 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P107.C01 | Rules | 63 | 0 | 14 | 0 | 0 | 49 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P108.C01 | Rules | 54 | 3 | 7 | 0 | 0 | 44 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P109.C01 | Rules | 45 | 1 | 3 | 0 | 0 | 41 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P110.C01 | Rules | 57 | 1 | 8 | 0 | 0 | 48 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P111.C01 | Moments are about the stated axis through the center of mass unless st | 59 | 5 | 3 | 0 | 0 | 51 | Moments are about the stated axis through the center of mass unless stated otherwise; M ma (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P112.C01 | Rules | 56 | 1 | 7 | 0 | 0 | 48 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P113.C01 | Rules | 87 | 1 | 17 | 0 | 0 | 69 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P114.C01 | Rules | 39 | 1 | 13 | 0 | 0 | 25 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P115.C01 | Rules | 84 | 1 | 5 | 0 | 0 | 78 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P116.C01 | Beam of length L, flexural rigidity E I, deflection w(x) downward posi | 128 | 3 | 18 | 0 | 0 | 107 | Beam of length L, flexural rigidity E I, deflection w(x) downward positive for downward lo (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P117.C01 | Rules | 64 | 2 | 7 | 0 | 0 | 55 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P118.C01 | Rules | 56 | 0 | 8 | 0 | 0 | 48 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P119.C01 | Rules | 38 | 0 | 3 | 0 | 0 | 35 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P120.C01 | Rules | 90 | 2 | 7 | 0 | 0 | 81 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P121.C01 | Rules | 72 | 1 | 6 | 0 | 0 | 65 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P122.C01 | Rules | 67 | 1 | 20 | 0 | 0 | 46 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P123.C01 | Rules | 92 | 2 | 11 | 0 | 0 | 79 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P124.C01 | Rules | 71 | 0 | 10 | 0 | 0 | 61 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P125.C01 | Rules | 75 | 0 | 15 | 0 | 0 | 60 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P126.C01 | Rules | 74 | 0 | 19 | 0 | 0 | 55 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P127.C01 | Rules | 81 | 0 | 11 | 0 | 0 | 70 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P128.C01 | Rules | 67 | 1 | 12 | 0 | 0 | 54 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P129.C01 | Rules | 18 | 4 | 0 | 0 | 0 | 14 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P130.C01 | Rules | 59 | 1 | 14 | 0 | 0 | 44 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P131.C01 | Rules | 58 | 0 | 15 | 0 | 0 | 43 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P132.C01 | Rules | 52 | 0 | 5 | 0 | 0 | 47 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P133.C01 | Electrostatic fields and potentials | 87 | 0 | 9 | 0 | 0 | 78 | Electrostatic fields and potentials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P134.C01 | Multipole expansions and separable solutions of nabla**2 phi = 0 | 76 | 1 | 7 | 0 | 0 | 68 | Multipole expansions and separable solutions of nabla**2 phi = 0 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P135.C01 | Conductors, image charges, capacitance and virtual work | 76 | 0 | 4 | 0 | 0 | 72 | Conductors, image charges, capacitance and virtual work (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P136.C01 | Linear and nonlinear dielectrics | 81 | 0 | 17 | 0 | 0 | 64 | Linear and nonlinear dielectrics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P137.C01 | Magnetic fields of steady currents | 66 | 1 | 11 | 0 | 0 | 54 | Magnetic fields of steady currents (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P138.C01 | Magnetic dipoles, magnetized matter, inductance and magnetic energy | 86 | 0 | 1 | 0 | 0 | 85 | Magnetic dipoles, magnetized matter, inductance and magnetic energy (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P139.C01 | Maxwell theory | 68 | 4 | 9 | 0 | 0 | 55 | Maxwell theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P140.C01 | Energy, momentum and angular momentum of the electromagnetic field | 57 | 0 | 9 | 0 | 0 | 48 | Energy, momentum and angular momentum of the electromagnetic field (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P141.C01 | Retarded fields and radiation | 55 | 0 | 14 | 0 | 0 | 41 | Retarded fields and radiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P142.C01 | Radiating systems | 87 | 0 | 16 | 0 | 0 | 71 | Radiating systems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P143.C01 | Radiation by fast charges | 50 | 0 | 10 | 0 | 0 | 40 | Radiation by fast charges (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P144.C01 | Plane waves and interfaces | 91 | 0 | 12 | 0 | 0 | 79 | Plane waves and interfaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P145.C01 | Guided waves | 68 | 0 | 3 | 0 | 0 | 65 | Guided waves (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P146.C01 | Distributed-element lines | 93 | 0 | 14 | 0 | 0 | 79 | Distributed-element lines (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P147.C01 | Plasma and dispersive media | 88 | 3 | 14 | 0 | 0 | 71 | Plasma and dispersive media (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P148.C01 | Particle dynamics in fields | 74 | 1 | 5 | 0 | 0 | 68 | Particle dynamics in fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P149.C01 | Special-relativistic electrodynamics | 66 | 0 | 9 | 0 | 0 | 57 | Special-relativistic electrodynamics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P150.C01 | Electromagnetic properties of materials and numerical methods | 128 | 3 | 18 | 0 | 0 | 107 | Electromagnetic properties of materials and numerical methods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P151.C01 | Resistive networks | 85 | 2 | 5 | 0 | 0 | 78 | Resistive networks (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P152.C01 | Sinusoidal steady state | 90 | 1 | 16 | 0 | 0 | 73 | Sinusoidal steady state (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P153.C01 | Linear filters | 101 | 4 | 47 | 0 | 0 | 50 | Linear filters (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P154.C01 | Two-ports and transients | 115 | 5 | 14 | 0 | 0 | 96 | Two-ports and transients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P155.C01 | Device equations | 113 | 0 | 24 | 0 | 0 | 89 | Device equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P156.C01 | Op-amp circuits and feedback | 115 | 4 | 33 | 0 | 0 | 78 | Op-amp circuits and feedback (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P157.C01 | Switching converters | 102 | 1 | 35 | 0 | 0 | 66 | Switching converters (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P158.C01 | Digital Cmos timing and power, adc/dac and noise | 113 | 2 | 26 | 0 | 0 | 85 | Digital Cmos timing and power, adc/dac and noise (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P159.C01 | Applied electrical engineering relations | 161 | 2 | 37 | 0 | 0 | 122 | Applied electrical engineering relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P160.C01 | Laws, potentials and response functions | 85 | 0 | 8 | 0 | 0 | 77 | Laws, potentials and response functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P161.C01 | Processes of n moles of ideal gas | 66 | 4 | 14 | 0 | 0 | 48 | Processes of n moles of ideal gas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P162.C01 | Cycle efficiencies and work | 75 | 1 | 12 | 0 | 0 | 62 | Cycle efficiencies and work (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P163.C01 | Conduction | 89 | 1 | 7 | 0 | 0 | 81 | Conduction (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P164.C01 | Convection and radiation | 81 | 3 | 14 | 0 | 0 | 64 | Convection and radiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P165.C01 | Blackbody radiation and radiative heat transfer | 52 | 2 | 4 | 0 | 0 | 46 | Blackbody radiation and radiative heat transfer (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P166.C01 | Phase equilibria and critical phenomena | 94 | 0 | 23 | 0 | 0 | 71 | Phase equilibria and critical phenomena (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P167.C01 | Solutions | 103 | 2 | 26 | 0 | 0 | 75 | Solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P168.C01 | Kinetic theory | 81 | 4 | 15 | 0 | 0 | 62 | Kinetic theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P169.C01 | Ensembles | 62 | 0 | 13 | 0 | 0 | 49 | Ensembles (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P170.C01 | Quantum statistics | 92 | 0 | 17 | 0 | 0 | 75 | Quantum statistics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P171.C01 | Lattice models | 82 | 2 | 40 | 0 | 0 | 40 | Lattice models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P172.C01 | Stochastic thermodynamics and information | 89 | 0 | 19 | 0 | 0 | 70 | Stochastic thermodynamics and information (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P173.C01 | Further equations of state and applied thermodynamics | 90 | 0 | 16 | 0 | 0 | 74 | Further equations of state and applied thermodynamics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P174.C01 | Gravitational potentials | 87 | 1 | 12 | 0 | 0 | 74 | Gravitational potentials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P175.C01 | Tides and self-gravitating equilibria | 84 | 0 | 20 | 0 | 0 | 64 | Tides and self-gravitating equilibria (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P176.C01 | Celestial mechanics beyond the basic Kepler problem | 68 | 3 | 14 | 0 | 0 | 51 | Celestial mechanics beyond the basic Kepler problem (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P177.C01 | Special relativity | 54 | 1 | 16 | 0 | 0 | 37 | Special relativity (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P178.C01 | Spacetime metrics | 90 | 1 | 28 | 0 | 0 | 61 | Spacetime metrics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P179.C01 | Relativistic dynamics | 99 | 0 | 12 | 0 | 0 | 87 | Relativistic dynamics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P180.C01 | Cosmology | 89 | 2 | 14 | 0 | 0 | 73 | Cosmology (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P181.C01 | Inflation and structure formation | 75 | 0 | 23 | 0 | 0 | 52 | Inflation and structure formation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P182.C01 | Astrophysical formulas | 102 | 1 | 19 | 0 | 0 | 82 | Astrophysical formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P183.C01 | Formalism of general relativity | 78 | 1 | 18 | 0 | 0 | 59 | Formalism of general relativity (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P184.C01 | Post-Newtonian and data-analysis formulas | 66 | 3 | 14 | 0 | 0 | 49 | Post-Newtonian and data-analysis formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P185.C01 | Gravity of the Earth, Moon and Sun and observed gravitational systems | 54 | 0 | 10 | 0 | 0 | 44 | Gravity of the Earth, Moon and Sun and observed gravitational systems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P186.C01 | Thermochemical relations and standard values | 73 | 0 | 7 | 0 | 0 | 66 | Thermochemical relations and standard values (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P187.C01 | Additional gravitational relations | 28 | 0 | 4 | 0 | 0 | 24 | Additional gravitational relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P188.C01 | Additional thermal-physics relations | 30 | 0 | 7 | 0 | 0 | 23 | Additional thermal-physics relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P189.C01 | First-order ODE y' = dy/dx; C, K arbitrary constants; each solution ve | 28 | 0 | 18 | 0 | 0 | 10 | First-order ODE y' = dy/dx; C, K arbitrary constants; each solution verified by substituti (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P190.C01 | Riccati y' = q0(x) + q1(x)*y + q2(x)*y**2; Abel equations; Chini, Darb | 46 | 0 | 21 | 0 | 0 | 25 | Riccati y' = q0(x) + q1(x)*y + q2(x)*y**2; Abel equations; Chini, Darboux, Jacobi, Halphen (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P191.C01 | Linear second order y'' + p(x)*y' + q(x)*y = 0 | 40 | 1 | 11 | 0 | 0 | 28 | Linear second order y'' + p(x)*y' + q(x)*y = 0 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P192.C01 | Linear operators with constant or standard coefficients; G is the Gree | 55 | 0 | 23 | 0 | 0 | 32 | Linear operators with constant or standard coefficients; G is the Green's function (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P193.C01 | Local theory of y'' + p*y' + q*y = 0 | 43 | 6 | 13 | 0 | 0 | 24 | Local theory of y'' + p*y' + q*y = 0 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P194.C01 | Painleve equations | 24 | 0 | 3 | 0 | 0 | 21 | Painleve equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P195.C01 | Standard nonlinear second-order equations with exact solutions, tabula | 38 | 1 | 18 | 0 | 0 | 19 | Standard nonlinear second-order equations with exact solutions, tabulated constants and cl (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P196.C01 | One-step methods y_(n+1) = y_n + h*sum b_i*k_i, k_i = f(t_n + c_i*h, y | 42 | 4 | 12 | 0 | 0 | 26 | One-step methods y_(n+1) = y_n + h*sum b_i*k_i, k_i = f(t_n + c_i*h, y_n + h*sum_j a_ij*k_ (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P197.C01 | Linear multistep methods sum_(j=0..k) alpha_j*y_(n+j) = h*sum_(j=0..k) | 45 | 3 | 22 | 0 | 0 | 20 | Linear multistep methods sum_(j=0..k) alpha_j*y_(n+j) = h*sum_(j=0..k) beta_j*f_(n+j); rho (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P198.C01 | Population models | 35 | 0 | 16 | 0 | 0 | 19 | Population models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P199.C01 | Compartment models | 29 | 1 | 6 | 0 | 0 | 22 | Compartment models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P200.C01 | Rate laws and reaction-network ODEs | 33 | 2 | 15 | 0 | 0 | 16 | Rate laws and reaction-network ODEs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P201.C01 | Excitable and oscillator models | 39 | 0 | 26 | 0 | 0 | 13 | Excitable and oscillator models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P202.C01 | Standard chaotic systems with equilibria, divergence, Lyapunov spectra | 39 | 1 | 10 | 0 | 0 | 28 | Standard chaotic systems with equilibria, divergence, Lyapunov spectra and bifurcation con (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P203.C01 | Local bifurcations of x' = f(x, mu); normal forms, genericity conditio | 43 | 1 | 16 | 0 | 0 | 26 | Local bifurcations of x' = f(x, mu); normal forms, genericity conditions and derived quant (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P204.C01 | Polynomials p(s) = s**n + a1*s**(n-1) + ... + an with real coefficient | 58 | 1 | 11 | 0 | 0 | 46 | Polynomials p(s) = s**n + a1*s**(n-1) + ... + an with real coefficients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P205.C01 | State-space x' = A*x + B*u, y = C*x + D*u | 48 | 4 | 11 | 0 | 0 | 33 | State-space x' = A*x + B*u, y = C*x + D*u (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P206.C01 | Asymptotic methods for ODEs with small parameter eps; formulas verifie | 52 | 0 | 7 | 0 | 0 | 45 | Asymptotic methods for ODEs with small parameter eps; formulas verified numerically where  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P207.C01 | Hamiltonian mechanics q' = dH/dp, p' = -dH/dq and integrable examples | 41 | 0 | 9 | 0 | 0 | 32 | Hamiltonian mechanics q' = dH/dp, p' = -dH/dq and integrable examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P208.C01 | Newtonian and circuit ODEs with exact solutions | 37 | 0 | 14 | 0 | 0 | 23 | Newtonian and circuit ODEs with exact solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P209.C01 | Eigenproblems -(p*y')' + q*y = lambda*w*y; standard problems on [0, L] | 50 | 1 | 11 | 0 | 0 | 38 | Eigenproblems -(p*y')' + q*y = lambda*w*y; standard problems on [0, L] unless stated (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P210.C01 | Stationary equation -(hbar**2/(2*m))*psi'' + V*psi = E*psi | 32 | 1 | 7 | 0 | 0 | 24 | Stationary equation -(hbar**2/(2*m))*psi'' + V*psi = E*psi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P211.C01 | Delay equations x'(t) = f(x(t), x(t - tau)); tau > 0 delay; solutions  | 25 | 1 | 9 | 0 | 0 | 15 | Delay equations x'(t) = f(x(t), x(t - tau)); tau > 0 delay; solutions determined by an ini (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P212.C01 | Fractional calculus with order alpha, Gamma the gamma function; Mittag | 27 | 0 | 14 | 0 | 0 | 13 | Fractional calculus with order alpha, Gamma the gamma function; Mittag-Leffler function e_ (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P213.C01 | Ito SDE dX = a(X, t) dt + b(X, t) dW with Wiener process W | 40 | 0 | 11 | 0 | 0 | 29 | Ito SDE dX = a(X, t) dt + b(X, t) dW with Wiener process W (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P214.C01 | Dae F(t, y, y') = 0 | 31 | 1 | 4 | 0 | 0 | 26 | Dae F(t, y, y') = 0 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P215.C01 | Point symmetries X = xi(x, y)*d/dx + eta(x, y)*d/dy of ODEs y^(n) = F( | 29 | 1 | 8 | 0 | 0 | 20 | Point symmetries X = xi(x, y)*d/dx + eta(x, y)*d/dy of ODEs y^(n) = F(x, y, y', ..., y^(n- (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P216.C01 | Integrator formulas, error control, boundary value solvers and ODE-bas | 43 | 0 | 12 | 0 | 0 | 31 | Integrator formulas, error control, boundary value solvers and ODE-based learning models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P217.C01 | Classification and general theory of PDE | 85 | 1 | 20 | 0 | 0 | 64 | Classification and general theory of PDE (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P218.C01 | Laplace and Poisson equations | 74 | 4 | 13 | 0 | 0 | 57 | Laplace and Poisson equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P219.C01 | Eigenproblem -Delta u = lambda u | 84 | 6 | 26 | 0 | 0 | 52 | Eigenproblem -Delta u = lambda u (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P220.C01 | Heat equation u_t = k Delta u | 99 | 1 | 23 | 0 | 0 | 75 | Heat equation u_t = k Delta u (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P221.C01 | Wave equation u_tt = c**2 Delta u | 90 | 3 | 14 | 0 | 0 | 73 | Wave equation u_tt = c**2 Delta u (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P222.C01 | First-order equations and hyperbolic conservation laws | 96 | 1 | 27 | 0 | 0 | 68 | First-order equations and hyperbolic conservation laws (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P223.C01 | Schrodinger equation i hbar psi_t = -(hbar**2/(2 m)) Delta psi + V psi | 96 | 0 | 16 | 0 | 0 | 80 | Schrodinger equation i hbar psi_t = -(hbar**2/(2 m)) Delta psi + V psi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P224.C01 | Diffusion dX = b(X) dt + sigma(X) dW; density p(x,t) obeys Fokker-Plan | 67 | 0 | 18 | 0 | 0 | 49 | Diffusion dX = b(X) dt + sigma(X) dW; density p(x,t) obeys Fokker-Planck p_t = -(b p)_x + (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P225.C01 | Incompressible Navier-Stokes u_t + | 117 | 2 | 37 | 0 | 0 | 78 | Incompressible Navier-Stokes u_t + (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P226.C01 | Soliton equations with exact solutions | 65 | 0 | 21 | 0 | 0 | 44 | Soliton equations with exact solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P227.C01 | Nonlinear Schrodinger and other integrable equations | 65 | 0 | 24 | 0 | 0 | 41 | Nonlinear Schrodinger and other integrable equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P228.C01 | Reaction-diffusion and pattern equations | 77 | 0 | 43 | 0 | 0 | 34 | Reaction-diffusion and pattern equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P229.C01 | Free-space Green functions of constant-coefficient operators | 63 | 0 | 8 | 0 | 0 | 55 | Free-space Green functions of constant-coefficient operators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P230.C01 | Separation of variables and transform pairs | 82 | 0 | 11 | 0 | 0 | 71 | Separation of variables and transform pairs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P231.C01 | Rules | 70 | 6 | 24 | 0 | 0 | 40 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P232.C01 | Discretization machinery | 82 | 2 | 16 | 0 | 0 | 64 | Discretization machinery (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P233.C01 | Statements with conditions | 67 | 1 | 29 | 0 | 0 | 37 | Statements with conditions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P234.C01 | Physics-informed and operator-learning formulas | 54 | 0 | 8 | 0 | 0 | 46 | Physics-informed and operator-learning formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P235.C01 | Field equations stated as PDE systems with standard solutions and cond | 80 | 0 | 20 | 0 | 0 | 60 | Field equations stated as PDE systems with standard solutions and conditions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P236.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P236.C02 | Probability foundations, conditioning, independence and measure-theore | 121 | 1 | 26 | 0 | 0 | 94 | Probability foundations, conditioning, independence and measure-theoretic formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P237.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P237.C02 | Discrete distribution zoo | 312 | 207 | 49 | 0 | 0 | 56 | Discrete distribution zoo (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P238.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P238.C02 | Continuous distribution zoo: classical families | 438 | 242 | 92 | 0 | 0 | 104 | Continuous distribution zoo: classical families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P239.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P239.C02 | Continuous distribution zoo: specialised families | 391 | 117 | 142 | 0 | 0 | 132 | Continuous distribution zoo: specialised families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P239.C03 | Multivariate, matrix-variate, circular and copula families | 187 | 28 | 43 | 0 | 0 | 116 | Multivariate, matrix-variate, circular and copula families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P240.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P240.C02 | Conjugate priors, Jeffreys priors and distribution relations | 120 | 8 | 38 | 0 | 0 | 74 | Conjugate priors, Jeffreys priors and distribution relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P241.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P241.C02 | Limit theorems, large deviations, extreme values and concentration ine | 136 | 3 | 43 | 0 | 0 | 90 | Limit theorems, large deviations, extreme values and concentration inequalities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P242.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P242.C02 | Markov chains, random walks, Poisson and renewal processes, queueing t | 202 | 2 | 65 | 0 | 0 | 135 | Markov chains, random walks, Poisson and renewal processes, queueing theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P243.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P243.C02 | Brownian motion, martingales, diffusions, Gaussian processes, branchin | 260 | 3 | 43 | 0 | 0 | 214 | Brownian motion, martingales, diffusions, Gaussian processes, branching, random graphs and (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P244.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P244.C02 | Information theory: entropies, divergences, channel capacities and cod | 127 | 0 | 29 | 0 | 0 | 98 | Information theory: entropies, divergences, channel capacities and coding (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P245.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P245.C02 | Statistics: estimators, bounds, tests, intervals, regression, Bayesian | 401 | 29 | 92 | 0 | 0 | 280 | Statistics: estimators, bounds, tests, intervals, regression, Bayesian computation, resamp (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P246.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P246.C02 | Survival analysis, machine-learning statistics, design of experiments, | 247 | 1 | 56 | 0 | 0 | 190 | Survival analysis, machine-learning statistics, design of experiments, sampling theory and (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P247.C01 | Rules | 1 | 0 | 0 | 0 | 1 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P247.C02 | Derivatives and sensitivities of distribution functions, moment genera | 90 | 0 | 21 | 0 | 0 | 69 | Derivatives and sensitivities of distribution functions, moment generating functions, quan (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P248.C01 | Postulates and Dirac notation | 68 | 2 | 17 | 0 | 0 | 49 | Postulates and Dirac notation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P248.C02 | Time evolution, pictures, density matrices, measurement | 112 | 0 | 20 | 0 | 0 | 92 | Time evolution, pictures, density matrices, measurement (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P249.C01 | Angular momentum and spin | 179 | 1 | 60 | 0 | 0 | 118 | Angular momentum and spin (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P250.C01 | Standard Schrodinger-equation solutions | 193 | 0 | 35 | 0 | 0 | 158 | Standard Schrodinger-equation solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P251.C01 | Hydrogen-like atoms | 175 | 1 | 49 | 0 | 0 | 125 | Hydrogen-like atoms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P252.C01 | Many-body formalism and approximation methods | 175 | 1 | 67 | 0 | 0 | 107 | Many-body formalism and approximation methods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P253.C01 | Atomic structure and radiation | 115 | 2 | 19 | 0 | 0 | 94 | Atomic structure and radiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P254.C01 | Solid-state formulas | 133 | 0 | 23 | 0 | 0 | 110 | Solid-state formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P255.C01 | Relativistic wave equations and field theory | 175 | 4 | 41 | 0 | 0 | 130 | Relativistic wave equations and field theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P256.C01 | Quantum information and open systems | 188 | 7 | 24 | 0 | 0 | 157 | Quantum information and open systems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P257.C01 | Constants | 79 | 26 | 14 | 0 | 0 | 39 | Constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P257.C02 | Derived constants and unit relations | 30 | 0 | 5 | 0 | 0 | 25 | Derived constants and unit relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P258.C01 | Nuclear and particle formulas | 129 | 0 | 18 | 0 | 0 | 111 | Nuclear and particle formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P259.C01 | Fluid statics and kinematics | 165 | 2 | 22 | 0 | 0 | 141 | Fluid statics and kinematics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P260.C01 | Governing equations and exact solutions | 131 | 5 | 25 | 0 | 0 | 101 | Governing equations and exact solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P261.C01 | Dimensionless groups and wall-bounded flow | 151 | 4 | 23 | 0 | 0 | 124 | Dimensionless groups and wall-bounded flow (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P262.C01 | Perfect-gas compressible flow | 113 | 1 | 12 | 0 | 0 | 100 | Perfect-gas compressible flow (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P263.C01 | Fluid waves | 120 | 1 | 29 | 0 | 0 | 90 | Fluid waves (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P264.C01 | Acoustics | 138 | 7 | 16 | 0 | 0 | 115 | Acoustics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P265.C01 | Turbulence scales and models, interfacial phenomena, porous flow and r | 175 | 1 | 52 | 0 | 0 | 122 | Turbulence scales and models, interfacial phenomena, porous flow and rheology (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P266.C01 | Linear elasticity and structural formulas | 149 | 0 | 23 | 0 | 0 | 126 | Linear elasticity and structural formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P267.C01 | Fracture, fatigue, vibration, waves and hyperelastic models | 195 | 6 | 47 | 0 | 0 | 142 | Fracture, fatigue, vibration, waves and hyperelastic models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P268.C01 | Vector identities in R**3 | 39 | 0 | 9 | 0 | 0 | 30 | Vector identities in R**3 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P268.C02 | Reciprocal bases, Gram matrices and dual vectors | 9 | 0 | 1 | 0 | 0 | 8 | Reciprocal bases, Gram matrices and dual vectors (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P269.C01 | Vector projection, reflection and distance formulas | 35 | 1 | 7 | 0 | 0 | 27 | Vector projection, reflection and distance formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P269.C02 | Gram-Schmidt, QR and related orthogonalization | 32 | 0 | 10 | 0 | 0 | 22 | Gram-Schmidt, QR and related orthogonalization (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P270.C01 | Exterior | 35 | 0 | 16 | 0 | 0 | 19 | Exterior (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P270.C02 | Clifford algebra Cl(p,q) and geometric algebra | 40 | 0 | 1 | 0 | 0 | 39 | Clifford algebra Cl(p,q) and geometric algebra (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P271.C01 | Quaternion algebra identities | 53 | 1 | 5 | 0 | 0 | 47 | Quaternion algebra identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P271.C02 | Rotation matrices in 2D, 3D and 4D | 32 | 0 | 2 | 0 | 0 | 30 | Rotation matrices in 2D, 3D and 4D (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P271.C03 | Su(2), SO(3) and Wigner D-matrices | 19 | 1 | 2 | 0 | 0 | 16 | Su(2), SO(3) and Wigner D-matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P272.C01 | Pauli, Gell-Mann and Dirac matrices | 34 | 0 | 2 | 0 | 0 | 32 | Pauli, Gell-Mann and Dirac matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P272.C02 | Lie algebras: structure constants, Killing forms, Casimirs and Bch | 46 | 5 | 2 | 0 | 0 | 39 | Lie algebras: structure constants, Killing forms, Casimirs and Bch (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P272.C03 | Symplectic, Lorentz and related matrix groups | 28 | 0 | 2 | 0 | 0 | 26 | Symplectic, Lorentz and related matrix groups (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P273.C01 | Vector norms, dual norms and norm inequalities | 41 | 0 | 14 | 0 | 0 | 27 | Vector norms, dual norms and norm inequalities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P273.C02 | Matrix norms, derivatives and subgradients | 40 | 0 | 12 | 0 | 0 | 28 | Matrix norms, derivatives and subgradients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P274.C01 | Jordan blocks, shifts, companion matrices | 27 | 0 | 1 | 0 | 0 | 26 | Jordan blocks, shifts, companion matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P274.C02 | Circulant, Toeplitz and tridiagonal families | 37 | 0 | 9 | 0 | 0 | 28 | Circulant, Toeplitz and tridiagonal families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P274.C03 | Hankel, Hilbert, Cauchy, Vandermonde and related dense matrices | 27 | 0 | 4 | 0 | 0 | 23 | Hankel, Hilbert, Cauchy, Vandermonde and related dense matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P275.C01 | Test matrices and classical dense families | 64 | 0 | 14 | 0 | 0 | 50 | Test matrices and classical dense families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P275.C02 | Graph matrices: Laplacian and adjacency spectra of standard graphs | 33 | 0 | 1 | 0 | 0 | 32 | Graph matrices: Laplacian and adjacency spectra of standard graphs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P276.C01 | Existence, uniqueness and cost of the standard factorizations | 73 | 2 | 16 | 0 | 0 | 55 | Existence, uniqueness and cost of the standard factorizations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P276.C02 | Exact worked factorizations | 25 | 0 | 5 | 0 | 0 | 20 | Exact worked factorizations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P277.C01 | Epsilon-delta identities and index notation | 18 | 0 | 0 | 0 | 0 | 18 | Epsilon-delta identities and index notation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P277.C02 | Metric tensor, raising and lowering, transformation laws | 19 | 0 | 3 | 0 | 0 | 16 | Metric tensor, raising and lowering, transformation laws (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P277.C03 | Second-rank tensors in R**3: invariants, Cayley-Hamilton and derivativ | 26 | 0 | 7 | 0 | 0 | 19 | Second-rank tensors in R**3: invariants, Cayley-Hamilton and derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P277.C04 | Voigt and Mandel notation, elasticity tensor symmetries, isotropic and | 23 | 1 | 0 | 0 | 0 | 22 | Voigt and Mandel notation, elasticity tensor symmetries, isotropic and anisotropic forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P278.C01 | Kronecker, Khatri-Rao, Hadamard and mode-n product algebra | 33 | 0 | 10 | 0 | 0 | 23 | Kronecker, Khatri-Rao, Hadamard and mode-n product algebra (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P278.C02 | Cp, Tucker, Hosvd and tensor-train decompositions: ranks, uniqueness,  | 49 | 0 | 7 | 0 | 0 | 42 | Cp, Tucker, Hosvd and tensor-train decompositions: ranks, uniqueness, storage and error bo (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P279.C01 | Matrix functions, spectral facts, Frechet derivatives and condition nu | 80 | 1 | 6 | 0 | 0 | 73 | Matrix functions, spectral facts, Frechet derivatives and condition numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P280.C01 | Linear and quadratic matrix equations | 33 | 0 | 2 | 0 | 0 | 31 | Linear and quadratic matrix equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P280.C02 | Procrustes, Wahba and nearest-matrix problems | 32 | 0 | 4 | 0 | 0 | 28 | Procrustes, Wahba and nearest-matrix problems (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P281.C01 | Eigenvalue, eigenvector and singular value perturbation | 41 | 0 | 8 | 0 | 0 | 33 | Eigenvalue, eigenvector and singular value perturbation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P281.C02 | Linear-system and least-squares conditioning, backward error and float | 53 | 0 | 6 | 0 | 0 | 47 | Linear-system and least-squares conditioning, backward error and floating-point bounds (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P282.C01 | Convergence rates and costs for iterative and direct solvers | 72 | 1 | 17 | 0 | 0 | 54 | Convergence rates and costs for iterative and direct solvers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P283.C01 | Affine and homogeneous transforms in 2D, 3D and 4D | 54 | 1 | 13 | 0 | 0 | 40 | Affine and homogeneous transforms in 2D, 3D and 4D (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P284.C01 | Linear programming, duality and interior-point formulas | 60 | 2 | 10 | 0 | 0 | 48 | Linear programming, duality and interior-point formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P285.C01 | Determinant identities and structured determinants | 44 | 0 | 5 | 0 | 0 | 39 | Determinant identities and structured determinants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P286.C01 | Linear algebra of neural-network layers, optimizers and statistical le | 56 | 2 | 11 | 0 | 0 | 43 | Linear algebra of neural-network layers, optimizers and statistical learning (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P287.C01 | 2x2 matrices and covariance families | 29 | 2 | 3 | 0 | 0 | 24 | 2x2 matrices and covariance families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P287.C02 | Matrix inequalities and eigenvalue relations | 32 | 0 | 4 | 0 | 0 | 28 | Matrix inequalities and eigenvalue relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P287.C03 | Hessians of spectral functions and condition-number derivatives | 11 | 0 | 0 | 0 | 0 | 11 | Hessians of spectral functions and condition-number derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P288.C01 | Worked instances of named matrices | 69 | 0 | 9 | 0 | 0 | 60 | Worked instances of named matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P289.C01 | Numerical spectra | 44 | 0 | 6 | 0 | 0 | 38 | Numerical spectra (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P290.C01 | Exact factorizations of named symmetric positive definite matrices and | 36 | 0 | 6 | 0 | 0 | 30 | Exact factorizations of named symmetric positive definite matrices and of integer matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P291.C01 | Specific rotation matrices, unit quaternions and their relations | 70 | 1 | 2 | 0 | 0 | 67 | Specific rotation matrices, unit quaternions and their relations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P292.C01 | Root systems, representations and group data | 40 | 1 | 1 | 0 | 0 | 38 | Root systems, representations and group data (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P293.C01 | Normal forms and group decompositions | 25 | 2 | 1 | 0 | 0 | 22 | Normal forms and group decompositions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P293.C02 | Einstein summation | 31 | 0 | 2 | 0 | 0 | 29 | Einstein summation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P294.C01 | Floating-point arithmetic and rounding-error analysis for linear algeb | 38 | 2 | 6 | 0 | 0 | 30 | Floating-point arithmetic and rounding-error analysis for linear algebra kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P294.C02 | Sparse matrix storage formats and ordering results | 20 | 0 | 5 | 0 | 0 | 15 | Sparse matrix storage formats and ordering results (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P295.C01 | Geometric algebra identities | 32 | 0 | 3 | 0 | 0 | 29 | Geometric algebra identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P295.C02 | Gaussian divergences, entropies and covariance-matrix derivatives | 16 | 0 | 4 | 0 | 0 | 12 | Gaussian divergences, entropies and covariance-matrix derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P296.C01 | Jacobi matrices, orthogonal polynomials and Gauss quadrature | 35 | 2 | 7 | 0 | 0 | 26 | Jacobi matrices, orthogonal polynomials and Gauss quadrature (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P297.C01 | Deformation-gradient tensor identities | 32 | 1 | 6 | 0 | 0 | 25 | Deformation-gradient tensor identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P298.C01 | Graph spectra of structured families and graph operations | 20 | 0 | 3 | 0 | 0 | 17 | Graph spectra of structured families and graph operations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P298.C02 | Operator norms between l_p spaces | 13 | 0 | 9 | 0 | 0 | 4 | Operator norms between l_p spaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P299.C01 | Matrix algebras, commutation and extremal subspace results | 22 | 0 | 6 | 0 | 0 | 16 | Matrix algebras, commutation and extremal subspace results (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P299.C02 | Worked transform examples | 28 | 0 | 7 | 0 | 0 | 21 | Worked transform examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P300.C01 | Spherical vector geometry | 14 | 0 | 7 | 0 | 0 | 7 | Spherical vector geometry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P300.C02 | Inner-product space identities and the four fundamental subspaces | 18 | 0 | 2 | 0 | 0 | 16 | Inner-product space identities and the four fundamental subspaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P301.C01 | Linear codes as matrices over F_q | 33 | 1 | 8 | 0 | 0 | 24 | Linear codes as matrices over F_q (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P302.C01 | Lower triangular Toeplitz and Riordan matrices | 25 | 0 | 2 | 0 | 0 | 23 | Lower triangular Toeplitz and Riordan matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P303.C01 | Determinant and rank facts for named matrices | 13 | 0 | 0 | 0 | 0 | 13 | Determinant and rank facts for named matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P304.C01 | Sharp-constant inequalities of analysis | 53 | 1 | 22 | 0 | 0 | 30 | Sharp-constant inequalities of analysis (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P305.C01 | Measure-theoretic theorems and standard measure values | 42 | 0 | 12 | 0 | 0 | 30 | Measure-theoretic theorems and standard measure values (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P306.C01 | Functional-analytic theorems and standard operators | 65 | 0 | 16 | 0 | 0 | 49 | Functional-analytic theorems and standard operators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P307.C01 | Complex-analysis results | 74 | 0 | 20 | 0 | 0 | 54 | Complex-analysis results (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P308.C01 | Convex-analysis theorems and further named conjugates | 88 | 1 | 24 | 0 | 0 | 63 | Convex-analysis theorems and further named conjugates (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P309.C01 | Fourier convention f^(xi) = integral f(x) e**(-2 pi i x xi) dx on R | 47 | 0 | 15 | 0 | 0 | 32 | Fourier convention f^(xi) = integral f(x) e**(-2 pi i x xi) dx on R (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P310.C01 | Approximation-theory results | 40 | 0 | 9 | 0 | 0 | 31 | Approximation-theory results (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P311.C01 | Asymptotic methods and expansions | 37 | 0 | 6 | 0 | 0 | 31 | Asymptotic methods and expansions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P312.C01 | General topology and metric-space theorems used in analysis | 6 | 0 | 1 | 0 | 0 | 5 | General topology and metric-space theorems used in analysis (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P313.C01 | Rules | 76 | 0 | 34 | 0 | 0 | 42 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P314.C01 | Rules | 61 | 18 | 6 | 0 | 1 | 36 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P315.C01 | Rules | 32 | 2 | 6 | 0 | 1 | 23 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P316.C01 | Rules | 16 | 1 | 0 | 0 | 1 | 14 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P317.C01 | Rules | 13 | 0 | 1 | 0 | 1 | 11 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P318.C01 | Rules | 10 | 2 | 1 | 0 | 1 | 6 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P319.C01 | Rules | 20 | 12 | 4 | 0 | 1 | 3 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P320.C01 | Rules | 21 | 0 | 16 | 0 | 1 | 4 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P321.C01 | Rules | 22 | 10 | 8 | 0 | 1 | 3 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P322.C01 | Rules | 19 | 1 | 5 | 0 | 1 | 12 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P323.C01 | Rules | 14 | 0 | 1 | 0 | 1 | 12 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P324.C01 | Rules | 58 | 0 | 0 | 0 | 58 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P325.C01 | Rules | 50 | 0 | 0 | 0 | 50 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P326.C01 | Rules | 46 | 0 | 0 | 0 | 46 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P327.C01 | Rules | 40 | 0 | 0 | 0 | 40 | 0 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P328.C01 | Rules | 12 | 0 | 10 | 0 | 0 | 2 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P329.C01 | General finite and abstract group theory | 86 | 0 | 15 | 0 | 0 | 71 | General finite and abstract group theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P330.C01 | Named groups and their structure | 80 | 0 | 14 | 0 | 0 | 66 | Named groups and their structure (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P331.C01 | Orders and structure of linear groups over F_q | 82 | 1 | 6 | 0 | 0 | 75 | Orders and structure of linear groups over F_q (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P332.C01 | Complex representations of a finite group G | 76 | 4 | 10 | 0 | 0 | 62 | Complex representations of a finite group G (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P333.C01 | Ring theory | 93 | 0 | 10 | 0 | 0 | 83 | Ring theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P334.C01 | Modules over a ring R | 67 | 0 | 8 | 0 | 0 | 59 | Modules over a ring R (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P335.C01 | Field theory | 89 | 1 | 28 | 0 | 0 | 60 | Field theory (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P336.C01 | Finite fields F_q | 44 | 0 | 10 | 0 | 0 | 34 | Finite fields F_q (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P337.C01 | Univariate polynomials f = a_n x**n + ... + a_0 with roots r_1, ..., r | 86 | 1 | 5 | 0 | 0 | 80 | Univariate polynomials f = a_n x**n + ... + a_0 with roots r_1, ..., r_n (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P338.C01 | Root bounds and location theorems for f = a_n x**n + ... + a_0 in C[x] | 45 | 0 | 11 | 0 | 0 | 34 | Root bounds and location theorems for f = a_n x**n + ... + a_0 in C[x] (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P339.C01 | Polynomial ideals in k[x_1..x_n] | 60 | 0 | 21 | 0 | 0 | 39 | Polynomial ideals in k[x_1..x_n] (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P340.C01 | Classical algebraic geometry over an algebraically closed field k | 79 | 0 | 10 | 0 | 0 | 69 | Classical algebraic geometry over an algebraically closed field k (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P341.C01 | The ring Lambda of symmetric functions over Z | 42 | 2 | 5 | 0 | 0 | 35 | The ring Lambda of symmetric functions over Z (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P342.C01 | Invariants of finite and algebraic groups acting on polynomial rings o | 64 | 0 | 8 | 0 | 0 | 56 | Invariants of finite and algebraic groups acting on polynomial rings over C (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P343.C01 | Noncommutative ring theory, central simple algebras, quadratic forms o | 73 | 1 | 12 | 0 | 0 | 60 | Noncommutative ring theory, central simple algebras, quadratic forms over fields and order (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P344.C01 | Order and lattice algebra, Boolean algebras, semigroup theory, univers | 83 | 0 | 8 | 0 | 0 | 75 | Order and lattice algebra, Boolean algebras, semigroup theory, universal algebra, and coun (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P345.C01 | Specific numerical and structural data on finite groups | 63 | 0 | 11 | 0 | 0 | 52 | Specific numerical and structural data on finite groups (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P346.C01 | Scheme-theoretic basics and enumerative geometry | 66 | 0 | 12 | 0 | 0 | 54 | Scheme-theoretic basics and enumerative geometry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P347.C01 | Computed data on subfields of cyclotomic fields | 47 | 0 | 23 | 0 | 0 | 24 | Computed data on subfields of cyclotomic fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P348.C01 | Homological and combinatorial commutative algebra over S = k[x_1..x_n] | 44 | 0 | 16 | 0 | 0 | 28 | Homological and combinatorial commutative algebra over S = k[x_1..x_n] (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P349.C01 | Algebraic structure of Lie algebras beyond root-data tables | 58 | 1 | 11 | 0 | 0 | 46 | Algebraic structure of Lie algebras beyond root-data tables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P350.C01 | Further algebraic structures: valued fields, Witt vectors, k_0 and k_1 | 58 | 0 | 10 | 0 | 0 | 48 | Further algebraic structures: valued fields, Witt vectors, k_0 and k_1, derived functor an (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P351.C01 | Specific named examples with machine-checked integer data | 57 | 0 | 20 | 0 | 0 | 37 | Specific named examples with machine-checked integer data (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P352.C01 | Orthonormal multiresolution analysis and the standard compactly suppor | 59 | 2 | 13 | 0 | 0 | 44 | Orthonormal multiresolution analysis and the standard compactly supported discrete wavelet (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P353.C01 | Continuous wavelet families with their Fourier-side forms and constant | 40 | 0 | 10 | 0 | 0 | 30 | Continuous wavelet families with their Fourier-side forms and constants, orthonormal wavel (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P354.C01 | Normalized low-pass prototypes | 59 | 1 | 14 | 0 | 0 | 44 | Normalized low-pass prototypes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P355.C01 | Digital second-order sections H(z) = | 27 | 0 | 16 | 0 | 0 | 11 | Digital second-order sections H(z) = (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P356.C01 | Finite-impulse-response design facts | 41 | 1 | 17 | 0 | 0 | 23 | Finite-impulse-response design facts (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P357.C01 | Orthonormal discrete transforms of length N with matrix forms, boundar | 41 | 0 | 19 | 0 | 0 | 22 | Orthonormal discrete transforms of length N with matrix forms, boundary-condition meaning  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P358.C01 | Window facts not tabulated elsewhere | 20 | 0 | 12 | 0 | 0 | 8 | Window facts not tabulated elsewhere (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P359.C01 | Expansion transforms on finite or half-infinite intervals and related  | 40 | 1 | 10 | 0 | 0 | 29 | Expansion transforms on finite or half-infinite intervals and related smoothing or phase-s (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P360.C01 | Resampling and reconstruction kernels with their node values, reproduc | 18 | 0 | 8 | 0 | 0 | 10 | Resampling and reconstruction kernels with their node values, reproduction properties and  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P361.C01 | Binary and polyphase sequences used as probing signals with their auto | 27 | 0 | 6 | 0 | 0 | 21 | Binary and polyphase sequences used as probing signals with their autocorrelation and spec (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P362.C01 | Standardized frequency responses and scales of audio and acoustic sign | 11 | 0 | 5 | 0 | 0 | 6 | Standardized frequency responses and scales of audio and acoustic signal processing (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P363.C01 | Closed-form special cases of phase-space transforms | 30 | 0 | 8 | 0 | 0 | 22 | Closed-form special cases of phase-space transforms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P364.C01 | Runge-Kutta practice for y' = f(t, y), y(a) = y0 on [a, b] with step h | 36 | 1 | 10 | 0 | 0 | 25 | Runge-Kutta practice for y' = f(t, y), y(a) = y0 on [a, b] with step h; numerical or exact (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P365.C01 | Quadrature view of an Rk step with f = g(t) and cubature built from Rk | 13 | 0 | 4 | 0 | 0 | 9 | Quadrature view of an Rk step with f = g(t) and cubature built from Rk rules; verified num (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P366.C01 | Semi-discretisation of u(x, t) on M grid nodes x_i = i dx, U(t) = | 18 | 2 | 4 | 0 | 0 | 12 | Semi-discretisation of u(x, t) on M grid nodes x_i = i dx, U(t) = (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P367.C01 | Coding theory beyond the basic linear-code facts | 74 | 0 | 17 | 0 | 0 | 57 | Coding theory beyond the basic linear-code facts (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P368.C01 | Entropies in nats unless a log base is shown; psi is the digamma funct | 50 | 0 | 12 | 0 | 0 | 38 | Entropies in nats unless a log base is shown; psi is the digamma function, gamma_E = 0.577 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P369.C01 | Plain complexity C(x) and prefix complexity K(x) for a fixed optimal u | 22 | 0 | 3 | 0 | 0 | 19 | Plain complexity C(x) and prefix complexity K(x) for a fixed optimal universal machine; re (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P370.C01 | Mathematical facts behind standard primitives | 57 | 0 | 13 | 0 | 0 | 44 | Mathematical facts behind standard primitives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P371.C01 | Standard classes | 28 | 0 | 8 | 0 | 0 | 20 | Standard classes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P372.C01 | Worst-case unless stated; n input size, V and E graph vertices and edg | 36 | 0 | 14 | 0 | 0 | 22 | Worst-case unless stated; n input size, V and E graph vertices and edges, H_n = sum_(k=1.. (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P373.C01 | dfa/nfa with n states over an alphabet Sigma, grammars G, regular expr | 27 | 0 | 2 | 0 | 0 | 25 | dfa/nfa with n states over an alphabet Sigma, grammars G, regular expressions r (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P374.C01 | Lossless and lossy source coding formulas, and probabilistic data stru | 38 | 1 | 16 | 0 | 0 | 21 | Lossless and lossy source coding formulas, and probabilistic data structures with their er (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P375.C01 | Rgb values in [0, 1]; R', G', B' denote non-linear | 37 | 1 | 3 | 0 | 0 | 33 | Rgb values in [0, 1]; R', G', B' denote non-linear (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P376.C01 | Unit vectors: n normal, l light direction, v view direction, h = | 43 | 2 | 9 | 0 | 0 | 32 | Unit vectors: n normal, l light direction, v view direction, h = (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P377.C01 | Rays r(t) = o + t d with origin o and direction d | 18 | 0 | 14 | 0 | 0 | 4 | Rays r(t) = o + t d with origin o and direction d (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P378.C01 | f(p) is the signed distance | 22 | 3 | 1 | 0 | 0 | 18 | f(p) is the signed distance (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P379.C01 | Lattice noise in n dimensions with lattice spacing 1; t in [0, 1] is t | 23 | 1 | 3 | 0 | 0 | 19 | Lattice noise in n dimensions with lattice spacing 1; t in [0, 1] is the fractional lattic (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P380.C01 | Control points P_i, parameter t in [0, 1]; b_(i,n)(t) = C(n, i) t**i | 31 | 0 | 8 | 0 | 0 | 23 | Control points P_i, parameter t in [0, 1]; b_(i,n)(t) = C(n, i) t**i (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P381.C01 | Image radius r, incidence angle theta from the optical axis, focal len | 22 | 1 | 5 | 0 | 0 | 16 | Image radius r, incidence angle theta from the optical axis, focal length f (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P382.C01 | Intensity I(x, y, t) with partial derivatives I_x, I_y, I_t; Gaussian  | 20 | 1 | 5 | 0 | 0 | 14 | Intensity I(x, y, t) with partial derivatives I_x, I_y, I_t; Gaussian G_s(x, y) = exp(-(x* (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P383.C01 | Closed Newton-Cotes rules on nodes x_i = a + i h, h = | 16 | 1 | 8 | 0 | 0 | 7 | Closed Newton-Cotes rules on nodes x_i = a + i h, h = (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P383.C02 | Composite rules on N panels | 9 | 0 | 2 | 0 | 0 | 7 | Composite rules on N panels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P383.C03 | Gauss quadrature on [-1,1] | 30 | 0 | 29 | 0 | 0 | 1 | Gauss quadrature on [-1,1] (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P383.C04 | Clenshaw-Curtis, Fejer, Romberg, Euler-Maclaurin and special-purpose r | 25 | 0 | 10 | 0 | 0 | 15 | Clenshaw-Curtis, Fejer, Romberg, Euler-Maclaurin and special-purpose rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P384.C01 | Convergence notions | 53 | 2 | 12 | 0 | 0 | 39 | Convergence notions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P385.C01 | Polynomial interpolation, nodes and error | 29 | 0 | 1 | 0 | 0 | 28 | Polynomial interpolation, nodes and error (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P385.C02 | Splines and piecewise polynomials | 30 | 2 | 11 | 0 | 0 | 17 | Splines and piecewise polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P385.C03 | Least squares | 17 | 1 | 4 | 0 | 0 | 12 | Least squares (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P386.C01 | Stationary and Krylov iterations for A x = b | 45 | 2 | 7 | 0 | 0 | 36 | Stationary and Krylov iterations for A x = b (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P386.C02 | Eigenvalue algorithms | 22 | 2 | 4 | 0 | 0 | 16 | Eigenvalue algorithms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P387.C01 | Stability functions and regions of time integrators | 33 | 2 | 9 | 0 | 0 | 22 | Stability functions and regions of time integrators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P387.C02 | Finite difference schemes for model PDEs | 30 | 3 | 9 | 0 | 0 | 18 | Finite difference schemes for model PDEs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P388.C01 | Rules | 67 | 0 | 13 | 0 | 0 | 54 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P389.C01 | IEEE 754 formats and rounding | 55 | 10 | 7 | 0 | 0 | 38 | IEEE 754 formats and rounding (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P390.C01 | Rules | 55 | 0 | 7 | 0 | 0 | 48 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P391.C01 | Rules | 52 | 3 | 20 | 0 | 0 | 29 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P391.C02 | Reactor design equations | 45 | 1 | 9 | 0 | 0 | 35 | Reactor design equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P392.C01 | Dimensionless groups | 89 | 1 | 14 | 0 | 0 | 74 | Dimensionless groups (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P393.C01 | Rules | 95 | 3 | 25 | 0 | 0 | 67 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P394.C01 | Cubic equations of state | 75 | 0 | 20 | 0 | 0 | 55 | Cubic equations of state (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P395.C01 | Rules | 64 | 0 | 13 | 0 | 0 | 51 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P396.C01 | Plant models | 74 | 4 | 17 | 0 | 0 | 53 | Plant models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P397.C01 | Rules | 60 | 1 | 6 | 0 | 0 | 53 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P398.C01 | Hypergeometric summation theorems at special arguments | 30 | 0 | 6 | 0 | 0 | 24 | Hypergeometric summation theorems at special arguments (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P398.C02 | Quadratic, cubic and trigonometric transformations of 2F1 | 20 | 0 | 10 | 0 | 0 | 10 | Quadratic, cubic and trigonometric transformations of 2F1 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P399.C01 | Classical orthogonal polynomials: weights, norms and leading coefficie | 23 | 2 | 1 | 0 | 0 | 20 | Classical orthogonal polynomials: weights, norms and leading coefficients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P399.C02 | Kernels, generating functions, integral representations and quadrature | 35 | 0 | 16 | 0 | 0 | 19 | Kernels, generating functions, integral representations and quadrature rules of classical  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P400.C01 | Hypergeometric orthogonal polynomials of the Askey scheme: definitions | 24 | 0 | 3 | 0 | 0 | 21 | Hypergeometric orthogonal polynomials of the Askey scheme: definitions, weights and norms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P400.C02 | q-orthogonal polynomials and basic hypergeometric identities | 19 | 0 | 15 | 0 | 0 | 4 | q-orthogonal polynomials and basic hypergeometric identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P401.C01 | Bessel and modified Bessel functions: integral representations and def | 29 | 0 | 9 | 0 | 0 | 20 | Bessel and modified Bessel functions: integral representations and definite integrals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P401.C02 | Asymptotics, sums, addition and multiplication theorems for cylinder f | 32 | 0 | 14 | 0 | 0 | 18 | Asymptotics, sums, addition and multiplication theorems for cylinder functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P402.C01 | Complete elliptic integrals: special values, transformations, nome and | 16 | 0 | 0 | 0 | 0 | 16 | Complete elliptic integrals: special values, transformations, nome and AGM (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P402.C02 | Jacobi elliptic functions: addition, transformations, special moduli a | 22 | 1 | 3 | 0 | 0 | 18 | Jacobi elliptic functions: addition, transformations, special moduli and Fourier series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P402.C03 | Theta functions, Weierstrass functions and modular forms: values, prod | 30 | 0 | 3 | 0 | 0 | 27 | Theta functions, Weierstrass functions and modular forms: values, products, transformation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P403.C01 | Gamma and digamma functions: Gauss digamma theorem, Stirling series an | 11 | 0 | 0 | 0 | 0 | 11 | Gamma and digamma functions: Gauss digamma theorem, Stirling series and Bernoulli/Euler as (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P403.C02 | Dilogarithm, trilogarithm, Clausen and Rogers functions: functional eq | 19 | 0 | 0 | 0 | 0 | 19 | Dilogarithm, trilogarithm, Clausen and Rogers functions: functional equations and special  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P403.C03 | Riemann zeta function: values, zeros and Apery-type series | 9 | 1 | 3 | 0 | 0 | 5 | Riemann zeta function: values, zeros and Apery-type series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P404.C01 | Mathieu, Lame, Coulomb and spheroidal wave functions: characteristic v | 15 | 0 | 4 | 0 | 0 | 11 | Mathieu, Lame, Coulomb and spheroidal wave functions: characteristic values, closed-form s (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P404.C02 | Painleve transcendents: explicit solutions, Hamiltonian and pole struc | 22 | 0 | 3 | 0 | 0 | 19 | Painleve transcendents: explicit solutions, Hamiltonian and pole structure (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P405.C01 | Standard limits as x -> 0, with the value and the leading Taylor argum | 76 | 76 | 0 | 0 | 0 | 0 | Standard limits as x -> 0, with the value and the leading Taylor argument that proves it (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P406.C01 | Power series at the origin with explicit coefficients | 42 | 18 | 6 | 0 | 0 | 18 | Power series at the origin with explicit coefficients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P407.C01 | Mean value type theorems and inequalities for derivatives | 17 | 0 | 4 | 0 | 0 | 13 | Mean value type theorems and inequalities for derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P407.C02 | Differentiation techniques: logarithmic, tower, implicit and Bell poly | 26 | 0 | 7 | 0 | 0 | 19 | Differentiation techniques: logarithmic, tower, implicit and Bell polynomial forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P407.C03 | Derivatives of exotic named functions and pathological examples | 13 | 0 | 3 | 0 | 0 | 10 | Derivatives of exotic named functions and pathological examples (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P408.C01 | Riemann-Liouville and Caputo operators of standard functions | 18 | 0 | 6 | 0 | 0 | 12 | Riemann-Liouville and Caputo operators of standard functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P408.C02 | q-derivatives and Jackson integrals of standard functions | 14 | 0 | 10 | 0 | 0 | 4 | q-derivatives and Jackson integrals of standard functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P408.C03 | Finite differences of named functions | 16 | 0 | 5 | 0 | 0 | 11 | Finite differences of named functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P409.C01 | Methods for exact or near-exact derivatives of explicit, implicit and  | 37 | 0 | 11 | 0 | 0 | 26 | Methods for exact or near-exact derivatives of explicit, implicit and non-smooth programs  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P410.C01 | Source-transformation AD inside a compiler, with exact rules and check | 27 | 0 | 7 | 0 | 0 | 20 | Source-transformation AD inside a compiler, with exact rules and checked numerical facts f (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P411.C01 | Convolution family | 65 | 17 | 13 | 0 | 0 | 35 | Convolution family (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P411.C02 | Attention in PyTorch and TensorFlow | 38 | 7 | 8 | 0 | 0 | 23 | Attention in PyTorch and TensorFlow (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P412.C01 | Recurrent cells and sequences | 36 | 3 | 9 | 0 | 0 | 24 | Recurrent cells and sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P412.C02 | Normalisation layers and dropout | 36 | 10 | 3 | 0 | 0 | 23 | Normalisation layers and dropout (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P413.C01 | Loss functions whose formulas, reductions and edge conventions were co | 45 | 14 | 10 | 0 | 0 | 21 | Loss functions whose formulas, reductions and edge conventions were confirmed against torc (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P414.C01 | Rules | 55 | 32 | 6 | 0 | 0 | 17 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P414.C02 | torch.special and torch.fft derivative conventions confirmed by gradch | 19 | 6 | 6 | 0 | 0 | 7 | torch.special and torch.fft derivative conventions confirmed by gradcheck, with the cases  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P415.C01 | Selection, scan, scatter and segment operations. Gradients were confir | 38 | 19 | 6 | 0 | 0 | 13 | Selection, scan, scatter and segment operations. Gradients were confirmed with torch.autog (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P416.C01 | Autograd system behaviour and derivative objects | 35 | 16 | 7 | 0 | 0 | 12 | Autograd system behaviour and derivative objects (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P417.C01 | Entries read from tools/autograd/derivatives.yaml | 25 | 10 | 1 | 0 | 0 | 14 | Entries read from tools/autograd/derivatives.yaml (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P418.C01 | Conventions confirmed by running torch 2.15 | 45 | 13 | 9 | 0 | 0 | 23 | Conventions confirmed by running torch 2.15 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P419.C01 | Further operations with checked gradients | 27 | 9 | 3 | 0 | 0 | 15 | Further operations with checked gradients (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P420.C01 | Linear least-squares family | 82 | 0 | 15 | 0 | 0 | 67 | Linear least-squares family (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P421.C01 | Support vector machines | 43 | 3 | 11 | 0 | 0 | 29 | Support vector machines (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P422.C01 | Gaussian process regression and classification | 32 | 1 | 3 | 0 | 0 | 28 | Gaussian process regression and classification (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P423.C01 | Trees and ensemble methods | 53 | 4 | 7 | 0 | 0 | 42 | Trees and ensemble methods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P424.C01 | Generative classifiers, neighbour methods and mixture models | 42 | 1 | 9 | 0 | 0 | 32 | Generative classifiers, neighbour methods and mixture models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P425.C01 | Clustering algorithms | 40 | 0 | 12 | 0 | 0 | 28 | Clustering algorithms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P426.C01 | Matrix factorisations and embeddings | 43 | 0 | 13 | 0 | 0 | 30 | Matrix factorisations and embeddings (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P427.C01 | Neural estimators, nonlinear preprocessing and statistical estimators  | 40 | 0 | 10 | 0 | 0 | 30 | Neural estimators, nonlinear preprocessing and statistical estimators with derivative stru (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P428.C01 | Sentinel-specific optimizer regressors | 33 | 7 | 9 | 0 | 0 | 17 | Sentinel-specific optimizer regressors (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P429.C01 | Attention variants | 48 | 1 | 21 | 0 | 0 | 26 | Attention variants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P429.C02 | Position encodings and rotary scaling | 22 | 4 | 7 | 0 | 0 | 11 | Position encodings and rotary scaling (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P430.C01 | Normalisation placement and residual scaling | 20 | 2 | 7 | 0 | 0 | 11 | Normalisation placement and residual scaling (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P430.C02 | Feed-forward variants and mixture-of-experts routing | 25 | 0 | 17 | 0 | 0 | 8 | Feed-forward variants and mixture-of-experts routing (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P431.C01 | State-space, linear-recurrent and delta-rule sequence layers | 53 | 3 | 10 | 0 | 0 | 40 | State-space, linear-recurrent and delta-rule sequence layers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P432.C01 | Language model families | 25 | 0 | 9 | 0 | 0 | 16 | Language model families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P432.C02 | Vision architectures and detection losses | 17 | 0 | 2 | 0 | 0 | 15 | Vision architectures and detection losses (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P432.C03 | Audio and multimodal architectures | 10 | 0 | 5 | 0 | 0 | 5 | Audio and multimodal architectures (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P433.C01 | Variational, flow and adversarial objectives | 23 | 0 | 9 | 0 | 0 | 14 | Variational, flow and adversarial objectives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P433.C02 | Diffusion and flow-matching models | 18 | 0 | 4 | 0 | 0 | 14 | Diffusion and flow-matching models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P433.C03 | Alignment and reinforcement-learning objectives | 25 | 0 | 5 | 0 | 0 | 20 | Alignment and reinforcement-learning objectives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P433.C04 | Parameter-efficient tuning and quantisation-aware training | 17 | 0 | 5 | 0 | 0 | 12 | Parameter-efficient tuning and quantisation-aware training (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P434.C01 | Sentinel Cnn layers | 20 | 0 | 2 | 0 | 0 | 18 | Sentinel Cnn layers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P434.C02 | Sentinel Rbm and deep belief networks | 16 | 0 | 5 | 0 | 0 | 11 | Sentinel Rbm and deep belief networks (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P435.C01 | Sentinel feed-forward layer families | 34 | 2 | 7 | 0 | 0 | 25 | Sentinel feed-forward layer families (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P435.C02 | Sentinel custom decoder components | 13 | 0 | 8 | 0 | 0 | 5 | Sentinel custom decoder components (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P436.C01 | Transformer cost accounting and numerical edge cases | 15 | 0 | 0 | 0 | 0 | 15 | Transformer cost accounting and numerical edge cases (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P436.C02 | Kv-cache, serving and decoding patterns | 16 | 0 | 5 | 0 | 0 | 11 | Kv-cache, serving and decoding patterns (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P436.C03 | Pooling, embedding and head patterns of the Sentinel stack | 22 | 1 | 10 | 0 | 0 | 11 | Pooling, embedding and head patterns of the Sentinel stack (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P436.C04 | Installed-library architecture defaults | 9 | 0 | 0 | 0 | 0 | 9 | Installed-library architecture defaults (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P437.C01 | Point cloud, retrieval and recommendation patterns | 11 | 0 | 5 | 0 | 0 | 6 | Point cloud, retrieval and recommendation patterns (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P437.C02 | Reinforcement-learning, world-model and video patterns | 11 | 0 | 5 | 0 | 0 | 6 | Reinforcement-learning, world-model and video patterns (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P437.C03 | Graph, document and vision patterns of the registry | 14 | 0 | 4 | 0 | 0 | 10 | Graph, document and vision patterns of the registry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P437.C04 | Efficient sequence-model patterns of the registry | 7 | 0 | 1 | 0 | 0 | 6 | Efficient sequence-model patterns of the registry (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P438.C01 | Cross-modal bridges and slot pooling | 7 | 1 | 3 | 0 | 0 | 3 | Cross-modal bridges and slot pooling (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P438.C02 | Compression and splitting stacks | 5 | 0 | 2 | 0 | 0 | 3 | Compression and splitting stacks (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P439.C01 | Kamke-style first-order instances, each solution substituted back nume | 36 | 0 | 25 | 0 | 0 | 11 | Kamke-style first-order instances, each solution substituted back numerically (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P440.C01 | First-order instances with explicit solutions or invariants | 34 | 0 | 22 | 0 | 0 | 12 | First-order instances with explicit solutions or invariants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P440.C02 | Clairaut, d'Alembert-Lagrange and parametric implicit equations | 34 | 0 | 22 | 0 | 0 | 12 | Clairaut, d'Alembert-Lagrange and parametric implicit equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P441.C01 | Second-order instances | 37 | 0 | 26 | 0 | 0 | 11 | Second-order instances (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P442.C01 | Standard form y'' + p(x)*y' + q(x)*y = 0; W = y1*y2' - y1'*y2; Abel la | 36 | 0 | 28 | 0 | 0 | 8 | Standard form y'' + p(x)*y' + q(x)*y = 0; W = y1*y2' - y1'*y2; Abel law W = W0*exp(-integr (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P443.C01 | Chaotic and dissipative flows with the usual parameters; divergence fo | 47 | 0 | 37 | 0 | 0 | 10 | Chaotic and dissipative flows with the usual parameters; divergence formulas checked by fi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P444.C01 | Hamiltonian and lattice flows with conserved quantities checked by RK4 | 17 | 1 | 5 | 0 | 0 | 11 | Hamiltonian and lattice flows with conserved quantities checked by RK4 integration (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P445.C01 | Theorem statements with their exact hypotheses | 39 | 2 | 12 | 0 | 0 | 25 | Theorem statements with their exact hypotheses (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P446.C01 | Mathieu equation y'' + | 26 | 11 | 3 | 0 | 0 | 12 | Mathieu equation y'' + (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P447.C01 | Curves and models with closed-form solutions | 17 | 0 | 13 | 0 | 0 | 4 | Curves and models with closed-form solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P448.C01 | Travelling waves u(x, t) = f(x - c*t) of named equations reduce to ODE | 19 | 0 | 14 | 0 | 0 | 5 | Travelling waves u(x, t) = f(x - c*t) of named equations reduce to ODEs for f(xi); the pro (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P449.C01 | Instances with explicit solutions | 36 | 0 | 15 | 0 | 0 | 21 | Instances with explicit solutions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P450.C01 | Test equation y' = lambda*y, z = h*lambda; R(z) stability function; or | 40 | 7 | 14 | 0 | 0 | 19 | Test equation y' = lambda*y, z = h*lambda; R(z) stability function; orders from convergenc (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P451.C01 | Population shares x_i on the simplex | 16 | 0 | 7 | 0 | 0 | 9 | Population shares x_i on the simplex (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P452.C01 | Substitution y(x) = u(z(x)) with u'' + q*u = 0 gives y'' - | 20 | 0 | 7 | 0 | 0 | 13 | Substitution y(x) = u(z(x)) with u'' + q*u = 0 gives y'' - (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P453.C01 | Each equation is the named special-function ODE at the stated paramete | 22 | 1 | 16 | 0 | 0 | 5 | Each equation is the named special-function ODE at the stated parameters; the closed form  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P454.C01 | Periods T from interpolated zero crossings of RK4 trajectories | 14 | 0 | 0 | 0 | 0 | 14 | Periods T from interpolated zero crossings of RK4 trajectories (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P455.C01 | Equation M dx + N dy = 0 written as y' = -m/n; the integrating factor  | 11 | 0 | 10 | 0 | 0 | 1 | Equation M dx + N dy = 0 written as y' = -m/n; the integrating factor mu makes mu*M dx + m (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P456.C01 | Maclaurin coefficients of the solution of the stated initial-value pro | 14 | 0 | 10 | 0 | 0 | 4 | Maclaurin coefficients of the solution of the stated initial-value problem (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P457.C01 | Fibonacci and Lucas product, addition and multiplication identities | 50 | 0 | 6 | 0 | 0 | 44 | Fibonacci and Lucas product, addition and multiplication identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P458.C01 | Pisano periods and Fibonacci entry points | 51 | 0 | 3 | 0 | 0 | 48 | Pisano periods and Fibonacci entry points (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P459.C01 | Pell, Jacobsthal, Padovan, Perrin and tribonacci identities | 34 | 0 | 7 | 0 | 0 | 27 | Pell, Jacobsthal, Padovan, Perrin and tribonacci identities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P460.C01 | Lucas sequences U_n(P,Q), V_n(P,Q) and Fibonacci polynomials | 18 | 0 | 1 | 0 | 0 | 17 | Lucas sequences U_n(P,Q), V_n(P,Q) and Fibonacci polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P461.C01 | Recognising and evaluating linear recurrent sequences | 20 | 1 | 9 | 0 | 0 | 10 | Recognising and evaluating linear recurrent sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P462.C01 | Apery-like sequences with exact recurrences and asymptotics | 12 | 0 | 1 | 0 | 0 | 11 | Apery-like sequences with exact recurrences and asymptotics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P462.C02 | Hypergeometric terms, Gosper and Zeilberger recurrences, and closure p | 12 | 2 | 7 | 0 | 0 | 3 | Hypergeometric terms, Gosper and Zeilberger recurrences, and closure properties of holonom (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P463.C01 | Trees, necklaces, tilings and other counting sequences | 4 | 0 | 1 | 0 | 0 | 3 | Trees, necklaces, tilings and other counting sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P464.C01 | Transform tables and Hankel determinants of named sequences | 13 | 1 | 0 | 0 | 0 | 12 | Transform tables and Hankel determinants of named sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P465.C01 | Thue-Morse, Rudin-Shapiro, paperfolding and related automatic sequence | 16 | 0 | 12 | 0 | 0 | 4 | Thue-Morse, Rudin-Shapiro, paperfolding and related automatic sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P465.C02 | Fibonacci and tribonacci words, Sturmian sequences, Beatty sequences a | 11 | 0 | 3 | 0 | 0 | 8 | Fibonacci and tribonacci words, Sturmian sequences, Beatty sequences and de Bruijn constru (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P466.C01 | Somos sequences, Gijswijt, Van Eck, Stanley, Stern-Brocot and Collatz  | 17 | 0 | 7 | 0 | 0 | 10 | Somos sequences, Gijswijt, Van Eck, Stanley, Stern-Brocot and Collatz records (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P467.C01 | Aitken, Shanks, Wynn, Levin, Richardson and Cohen-Villegas-Zagier acce | 18 | 0 | 6 | 0 | 0 | 12 | Aitken, Shanks, Wynn, Levin, Richardson and Cohen-Villegas-Zagier acceleration with worked (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P468.C01 | Order of convergence, asymptotic error constants and efficiency of ite | 19 | 0 | 6 | 0 | 0 | 13 | Order of convergence, asymptotic error constants and efficiency of iterative methods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P469.C01 | Central-difference interpolation formulas, operator expansions and New | 19 | 0 | 6 | 0 | 0 | 13 | Central-difference interpolation formulas, operator expansions and Newton series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P470.C01 | Sequence spaces, dual spaces, summability matrices and Tauberian condi | 33 | 0 | 9 | 0 | 0 | 24 | Sequence spaces, dual spaces, summability matrices and Tauberian conditions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P471.C01 | Exact solutions of recurrences arising in the analysis of algorithms | 15 | 0 | 5 | 0 | 0 | 10 | Exact solutions of recurrences arising in the analysis of algorithms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P472.C01 | Geometric dissection counts, partition families and number classes | 7 | 0 | 0 | 0 | 0 | 7 | Geometric dissection counts, partition families and number classes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P473.C01 | Generalised Fibonacci sequences, power generating functions and recurr | 16 | 0 | 5 | 0 | 0 | 11 | Generalised Fibonacci sequences, power generating functions and recurrence periods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P474.C01 | Limits of products, sums and expressions of sequences with their error | 14 | 0 | 4 | 0 | 0 | 10 | Limits of products, sums and expressions of sequences with their error expansions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P475.C01 | Exact error recursions and orders of classical iterations | 11 | 1 | 4 | 0 | 0 | 6 | Exact error recursions and orders of classical iterations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P476.C01 | Triangular arrays defined by two-term recurrences with row sums and ge | 7 | 0 | 3 | 0 | 0 | 4 | Triangular arrays defined by two-term recurrences with row sums and generating functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P477.C01 | Rules | 46 | 0 | 10 | 0 | 0 | 36 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P478.C01 | Rules | 27 | 0 | 7 | 0 | 0 | 20 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P479.C01 | Rules | 35 | 0 | 12 | 0 | 0 | 23 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P480.C01 | Rules | 30 | 0 | 10 | 0 | 0 | 20 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P481.C01 | Rules | 57 | 0 | 14 | 0 | 0 | 43 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P482.C01 | Rules | 26 | 0 | 7 | 0 | 0 | 19 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P483.C01 | Rules | 12 | 0 | 3 | 0 | 0 | 9 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P484.C01 | Rules | 20 | 2 | 5 | 0 | 0 | 13 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P485.C01 | Rules | 25 | 0 | 10 | 0 | 0 | 15 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P486.C01 | Rules | 33 | 0 | 12 | 0 | 0 | 21 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P487.C01 | Rules | 31 | 2 | 17 | 0 | 0 | 12 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P488.C01 | Rules | 28 | 0 | 7 | 0 | 0 | 21 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P489.C01 | Rules | 27 | 0 | 3 | 0 | 0 | 24 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P490.C01 | Rules | 22 | 0 | 6 | 0 | 0 | 16 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P491.C01 | Rules | 16 | 0 | 6 | 0 | 0 | 10 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P492.C01 | Rules | 17 | 0 | 4 | 0 | 0 | 13 | Rules (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P493.C01 | Exact solutions of Burgers-type and higher-order dispersive equations | 20 | 0 | 10 | 0 | 0 | 10 | Exact solutions of Burgers-type and higher-order dispersive equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P494.C01 | Exact solutions of the Euler, Navier-Stokes, Reynolds and Airy-stress  | 17 | 0 | 3 | 0 | 0 | 14 | Exact solutions of the Euler, Navier-Stokes, Reynolds and Airy-stress equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P495.C01 | Point-symmetry generators X = xi d_x + tau d_t + eta d_u of named equa | 18 | 0 | 12 | 0 | 0 | 6 | Point-symmetry generators X = xi d_x + tau d_t + eta d_u of named equations and the ODE th (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P496.C01 | Further eigenvalue problems and spectral inequalities | 17 | 0 | 8 | 0 | 0 | 9 | Further eigenvalue problems and spectral inequalities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P497.C01 | Green functions with the sign convention L G = delta | 11 | 0 | 5 | 0 | 0 | 6 | Green functions with the sign convention L G = delta (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P498.C01 | Entire solutions and rigidity theorems for semilinear and fully nonlin | 11 | 0 | 4 | 0 | 0 | 7 | Entire solutions and rigidity theorems for semilinear and fully nonlinear elliptic equatio (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P499.C01 | First-order equations solved by characteristics and the eikonal/ray eq | 14 | 0 | 7 | 0 | 0 | 7 | First-order equations solved by characteristics and the eikonal/ray equations of named med (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P500.C01 | Type of named equations and criteria that decide well-posedness of the | 12 | 0 | 6 | 0 | 0 | 6 | Type of named equations and criteria that decide well-posedness of the Cauchy problem (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P501.C01 | Exact solutions of unsteady and steady Navier-Stokes problems with exp | 6 | 0 | 5 | 0 | 0 | 1 | Exact solutions of unsteady and steady Navier-Stokes problems with explicit series or clos (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P502.C01 | Dispersion relations omega(k) of named linear models, with cutoffs and | 12 | 1 | 5 | 0 | 0 | 6 | Dispersion relations omega(k) of named linear models, with cutoffs and group velocities (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P503.C01 | Stability facts for named schemes | 10 | 0 | 9 | 0 | 0 | 1 | Stability facts for named schemes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P504.C01 | Transport of a passive scalar by shear flows | 5 | 0 | 2 | 0 | 0 | 3 | Transport of a passive scalar by shear flows (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P505.C01 | General solution representations of the Navier equations and a further | 4 | 0 | 2 | 0 | 0 | 2 | General solution representations of the Navier equations and a further sharp-front diffusi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P506.C01 | Parameter derivatives of named definite integrals | 19 | 0 | 10 | 0 | 0 | 9 | Parameter derivatives of named definite integrals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P507.C01 | Euler-Lagrange equations of named functionals | 24 | 0 | 9 | 0 | 0 | 15 | Euler-Lagrange equations of named functionals (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P508.C01 | Distributional derivatives of named distributions on R and R**n | 9 | 0 | 4 | 0 | 0 | 5 | Distributional derivatives of named distributions on R and R**n (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P508.C02 | Sobolev weak derivatives of named functions | 7 | 0 | 2 | 0 | 0 | 5 | Sobolev weak derivatives of named functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P508.C03 | Clarke generalized gradients and nonsmooth derivatives of named Lipsch | 9 | 0 | 3 | 0 | 0 | 6 | Clarke generalized gradients and nonsmooth derivatives of named Lipschitz functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P508.C04 | Frechet and Gateaux derivatives of named maps and functionals on funct | 11 | 1 | 2 | 0 | 0 | 8 | Frechet and Gateaux derivatives of named maps and functionals on function spaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P509.C01 | Sharp inequalities between a function and its derivatives | 8 | 0 | 3 | 0 | 0 | 5 | Sharp inequalities between a function and its derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P509.C02 | Mean-value points of named functions and asymptotics of intermediate p | 13 | 0 | 6 | 0 | 0 | 7 | Mean-value points of named functions and asymptotics of intermediate points (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P510.C01 | Tangent slopes and curvature of named curves | 9 | 0 | 5 | 0 | 0 | 4 | Tangent slopes and curvature of named curves (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P511.C01 | Delta operators and their basic polynomial sequences | 6 | 0 | 0 | 0 | 0 | 6 | Delta operators and their basic polynomial sequences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P511.C02 | Transfer formula, Pincherle derivative and expansion theorem | 3 | 0 | 0 | 0 | 0 | 3 | Transfer formula, Pincherle derivative and expansion theorem (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P512.C01 | Fractional derivatives on the real line and Abel integral equations | 5 | 1 | 1 | 0 | 0 | 3 | Fractional derivatives on the real line and Abel integral equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P512.C02 | q-calculus and the Askey-Wilson operator | 2 | 0 | 2 | 0 | 0 | 0 | q-calculus and the Askey-Wilson operator (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P513.C01 | Derivatives of resolvents, ordered exponentials and operator functions | 6 | 0 | 1 | 0 | 0 | 5 | Derivatives of resolvents, ordered exponentials and operator functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P514.C01 | Kinematic and Crofton-type formulas | 8 | 0 | 3 | 0 | 0 | 5 | Kinematic and Crofton-type formulas (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P514.C02 | Steiner polynomial and intrinsic volumes of named convex bodies | 7 | 0 | 3 | 0 | 0 | 4 | Steiner polynomial and intrinsic volumes of named convex bodies (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P514.C03 | Geometric probability, Buffon and Bertrand problems, mean distances an | 8 | 0 | 2 | 0 | 0 | 6 | Geometric probability, Buffon and Bertrand problems, mean distances and the Sylvester four (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P515.C01 | Characteristic classes and genera of projective spaces | 6 | 0 | 6 | 0 | 0 | 0 | Characteristic classes and genera of projective spaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P515.C02 | Hypersurfaces, complex surfaces and Calabi-Yau manifolds | 3 | 0 | 2 | 0 | 0 | 1 | Hypersurfaces, complex surfaces and Calabi-Yau manifolds (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P515.C03 | Euler characteristics, Gauss-Bonnet and Poincare-Hopf values of named  | 6 | 0 | 5 | 0 | 0 | 1 | Euler characteristics, Gauss-Bonnet and Poincare-Hopf values of named manifolds (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P516.C01 | Exponential map and Baker-Campbell-Hausdorff type expansions | 5 | 1 | 1 | 0 | 0 | 3 | Exponential map and Baker-Campbell-Hausdorff type expansions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P516.C02 | Left-invariant metrics on three-dimensional unimodular Lie groups and  | 2 | 0 | 0 | 0 | 0 | 2 | Left-invariant metrics on three-dimensional unimodular Lie groups and Berger spheres (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P516.C03 | Haar measure, class-function integration and volumes of compact groups | 2 | 0 | 0 | 0 | 0 | 2 | Haar measure, class-function integration and volumes of compact groups (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P517.C01 | Fundamental forms and curvatures of further surfaces | 8 | 0 | 1 | 0 | 0 | 7 | Fundamental forms and curvatures of further surfaces (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P518.C01 | Curvature of named spacetimes | 15 | 0 | 8 | 0 | 0 | 7 | Curvature of named spacetimes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P518.C02 | Coordinate forms of the Schwarzschild solution | 3 | 0 | 2 | 0 | 0 | 1 | Coordinate forms of the Schwarzschild solution (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P519.C01 | Laplace-Beltrami and Hodge spectra | 10 | 0 | 7 | 0 | 0 | 3 | Laplace-Beltrami and Hodge spectra (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P520.C01 | Conformal maps, inversions and conformal change of the Laplacian | 3 | 0 | 0 | 0 | 0 | 3 | Conformal maps, inversions and conformal change of the Laplacian (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P520.C02 | Riemannian submersions and Hopf fibrations | 3 | 0 | 0 | 0 | 0 | 3 | Riemannian submersions and Hopf fibrations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P520.C03 | Generalised Frenet frames and curves on spheres | 4 | 0 | 1 | 0 | 0 | 3 | Generalised Frenet frames and curves on spheres (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P521.C01 | Coordinate identities for the metric determinant and Christoffel symbo | 3 | 0 | 1 | 0 | 0 | 2 | Coordinate identities for the metric determinant and Christoffel symbols (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P522.C01 | Kahler potentials and conformal pullbacks | 4 | 0 | 4 | 0 | 0 | 0 | Kahler potentials and conformal pullbacks (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P523.C01 | Species and cycle index series | 21 | 2 | 1 | 0 | 0 | 18 | Species and cycle index series (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P523.C02 | Lagrange inversion and the tree function, exact coefficient forms | 10 | 0 | 2 | 0 | 0 | 8 | Lagrange inversion and the tree function, exact coefficient forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P523.C03 | Transfer matrices, pattern-avoiding words and waiting times | 24 | 0 | 6 | 0 | 0 | 18 | Transfer matrices, pattern-avoiding words and waiting times (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P523.C04 | Permutations avoiding a consecutive pattern | 4 | 0 | 0 | 0 | 0 | 4 | Permutations avoiding a consecutive pattern (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P524.C01 | Block designs, difference sets and symmetric designs | 12 | 3 | 3 | 0 | 0 | 6 | Block designs, difference sets and symmetric designs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P524.C02 | Steiner systems, Witt designs and the Golay codes | 12 | 0 | 1 | 0 | 0 | 11 | Steiner systems, Witt designs and the Golay codes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P524.C03 | Finite planes, arcs, mutually orthogonal Latin squares and cap sets | 23 | 2 | 3 | 0 | 0 | 18 | Finite planes, arcs, mutually orthogonal Latin squares and cap sets (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P524.C04 | Hadamard matrices | 4 | 0 | 0 | 0 | 0 | 4 | Hadamard matrices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P525.C01 | Tutte, chromatic and flow polynomials of named small graphs | 43 | 0 | 7 | 0 | 0 | 36 | Tutte, chromatic and flow polynomials of named small graphs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P525.C02 | Spanning-tree counts of named graphs | 8 | 0 | 0 | 0 | 0 | 8 | Spanning-tree counts of named graphs (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P525.C03 | Matroid Tutte polynomials and hyperplane arrangement characteristic po | 12 | 0 | 1 | 0 | 0 | 11 | Matroid Tutte polynomials and hyperplane arrangement characteristic polynomials (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P526.C01 | Mobius functions of named lattices and subgroup lattices | 16 | 0 | 1 | 0 | 0 | 15 | Mobius functions of named lattices and subgroup lattices (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P526.C02 | Enumeration of posets, lattices, topologies and matroids | 9 | 0 | 0 | 0 | 0 | 9 | Enumeration of posets, lattices, topologies and matroids (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P526.C03 | Zeta polynomials, order polynomials and linear extensions | 14 | 0 | 1 | 0 | 0 | 13 | Zeta polynomials, order polynomials and linear extensions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P526.C04 | Interval counts of lattices on permutations and Dyck paths | 3 | 0 | 0 | 0 | 0 | 3 | Interval counts of lattices on permutations and Dyck paths (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P527.C01 | Walks in the quarter plane and Dyck-type walk models | 5 | 0 | 2 | 0 | 0 | 3 | Walks in the quarter plane and Dyck-type walk models (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P527.C02 | Self-avoiding walks, polyominoes and polyhexes | 6 | 0 | 3 | 0 | 0 | 3 | Self-avoiding walks, polyominoes and polyhexes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P527.C03 | q,t-Catalan numbers and parking functions | 5 | 0 | 0 | 0 | 0 | 5 | q,t-Catalan numbers and parking functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P527.C04 | Ehrhart polynomials of the Birkhoff polytope, cross-polytopes, cubes,  | 10 | 0 | 3 | 0 | 0 | 7 | Ehrhart polynomials of the Birkhoff polytope, cross-polytopes, cubes, hypersimplex and the (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P527.C05 | Permutation peaks, Landau function, Boolean function classes, alkanes  | 12 | 0 | 0 | 0 | 0 | 12 | Permutation peaks, Landau function, Boolean function classes, alkanes and matrices over fi (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P528.C01 | Extremal numbers, Vc dimension and Kruskal-Katona shadows | 5 | 0 | 4 | 0 | 0 | 1 | Extremal numbers, Vc dimension and Kruskal-Katona shadows (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P528.C02 | Unlabelled graphs by number of edges and further graph counts | 9 | 0 | 2 | 0 | 0 | 7 | Unlabelled graphs by number of edges and further graph counts (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P528.C03 | Character tables of symmetric groups from the Murnaghan-Nakayama rule | 41 | 0 | 41 | 0 | 0 | 0 | Character tables of symmetric groups from the Murnaghan-Nakayama rule (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P528.C04 | Kostka numbers, q-hook formula and shifted tableaux | 6 | 0 | 1 | 0 | 0 | 5 | Kostka numbers, q-hook formula and shifted tableaux (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P528.C05 | Random graph and percolation numerics | 4 | 0 | 1 | 0 | 0 | 3 | Random graph and percolation numerics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P529.C01 | Torsion, rank and isogeny statistics of the curves in Cremona's tables | 21 | 0 | 1 | 0 | 0 | 20 | Torsion, rank and isogeny statistics of the curves in Cremona's tables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P529.C02 | Named elliptic curves with minimal model, discriminant, j-invariant, r | 19 | 0 | 0 | 0 | 0 | 19 | Named elliptic curves with minimal model, discriminant, j-invariant, rank, torsion and a_p (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P530.C01 | Class numbers of quadratic fields | 19 | 0 | 0 | 0 | 0 | 19 | Class numbers of quadratic fields (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P530.C02 | Small-degree number fields with discriminants, signatures and splittin | 8 | 0 | 2 | 0 | 0 | 6 | Small-degree number fields with discriminants, signatures and splitting of primes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P531.C01 | Prime gaps, constellations and residue classes | 14 | 0 | 6 | 0 | 0 | 8 | Prime gaps, constellations and residue classes (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P531.C02 | Almost primes, smooth numbers and lattice points of the circle | 9 | 0 | 3 | 0 | 0 | 6 | Almost primes, smooth numbers and lattice points of the circle (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P531.C03 | Euler-product and prime-sum constants | 7 | 0 | 4 | 0 | 0 | 3 | Euler-product and prime-sum constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P532.C01 | Eta-quotient eigenforms and their q-expansions | 7 | 7 | 0 | 0 | 0 | 0 | Eta-quotient eigenforms and their q-expansions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P532.C02 | Dimension formulas for Gamma_0(N) and small-level rings | 6 | 0 | 0 | 0 | 0 | 6 | Dimension formulas for Gamma_0(N) and small-level rings (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P532.C03 | Theta series, level-N Eisenstein series and the elliptic modular funct | 6 | 0 | 4 | 0 | 0 | 2 | Theta series, level-N Eisenstein series and the elliptic modular function j (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P533.C01 | Exponential and polynomial equations | 13 | 0 | 9 | 0 | 0 | 4 | Exponential and polynomial equations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P533.C02 | Waring tables | 2 | 0 | 0 | 0 | 0 | 2 | Waring tables (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P534.C01 | Congruence and primality statistics | 8 | 0 | 1 | 0 | 0 | 7 | Congruence and primality statistics (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P534.C02 | Divisor-sum statistics for amicable, abundant, primitive abundant and  | 5 | 0 | 2 | 0 | 0 | 3 | Divisor-sum statistics for amicable, abundant, primitive abundant and weird numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P535.C01 | Exponential kernel: reduction, Cody-Waite split, reconstruction, clamp | 27 | 2 | 6 | 0 | 0 | 19 | Exponential kernel: reduction, Cody-Waite split, reconstruction, clamps (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P535.C02 | Logarithm kernel: exponent and mantissa split, normalisation constant  | 10 | 1 | 3 | 0 | 0 | 6 | Logarithm kernel: exponent and mantissa split, normalisation constant 0x3f3504f3 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P535.C03 | Sine, cosine and tangent kernels: quadrant reduction by k = round(2x/p | 21 | 2 | 9 | 0 | 0 | 10 | Sine, cosine and tangent kernels: quadrant reduction by k = round(2x/pi), three-part pi/2  (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P535.C04 | Inverse tangent, inverse sine/cosine, inverse cotangent/secant/cosecan | 14 | 5 | 2 | 0 | 0 | 7 | Inverse tangent, inverse sine/cosine, inverse cotangent/secant/cosecant: reductions, polyn (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P536.C01 | Hyperbolic functions through exp and expm1 | 12 | 2 | 3 | 0 | 0 | 7 | Hyperbolic functions through exp and expm1 (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P536.C02 | Inverse hyperbolic functions through log, log1p and sqrt | 7 | 6 | 0 | 0 | 0 | 1 | Inverse hyperbolic functions through log, log1p and sqrt (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P536.C03 | Inverse trigonometric: derivative-bearing identities already used by t | 2 | 1 | 0 | 0 | 0 | 1 | Inverse trigonometric: derivative-bearing identities already used by the kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P537.C01 | Reciprocal and reciprocal-square-root estimates, Newton-Raphson recurr | 13 | 0 | 4 | 0 | 0 | 9 | Reciprocal and reciprocal-square-root estimates, Newton-Raphson recurrences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P537.C02 | Horner and Estrin evaluation: dependency depth and latency model | 7 | 0 | 1 | 0 | 0 | 6 | Horner and Estrin evaluation: dependency depth and latency model (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P537.C03 | Table-driven exponential | 15 | 0 | 3 | 0 | 0 | 12 | Table-driven exponential (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P538.C01 | Error function and complementary error function | 9 | 1 | 1 | 0 | 0 | 7 | Error function and complementary error function (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P538.C02 | Gaussian exp(-x**2): split-argument precision, clamp, underflow | 5 | 0 | 1 | 0 | 0 | 4 | Gaussian exp(-x**2): split-argument precision, clamp, underflow (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P538.C03 | Log-gamma and gamma by Stirling series, argument shift, Lanczos and re | 9 | 1 | 0 | 0 | 0 | 8 | Log-gamma and gamma by Stirling series, argument shift, Lanczos and reflection (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P538.C04 | Beta function, digamma, trigamma and Bessel functions | 10 | 2 | 2 | 0 | 0 | 6 | Beta function, digamma, trigamma and Bessel functions (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P538.C05 | Normal CDF, GELU and the activation approximations | 6 | 1 | 0 | 0 | 0 | 5 | Normal CDF, GELU and the activation approximations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P539.C01 | log1p, expm1, softplus, logit and sigmoid: cancellation hazards and st | 6 | 5 | 0 | 0 | 0 | 1 | log1p, expm1, softplus, logit and sigmoid: cancellation hazards and stable forms (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P539.C02 | Double-precision reduction constants | 3 | 1 | 2 | 0 | 0 | 0 | Double-precision reduction constants (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P539.C03 | Special inputs and branchless blend plans for the elementary kernels | 7 | 0 | 0 | 0 | 0 | 7 | Special inputs and branchless blend plans for the elementary kernels (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C01 | Diagnosis: choosing a derivative method by function class | 12 | 0 | 0 | 0 | 0 | 12 | Diagnosis: choosing a derivative method by function class (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C02 | Step selection for finite differences | 17 | 0 | 6 | 0 | 0 | 11 | Step selection for finite differences (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C03 | Extrapolation and contour methods | 10 | 0 | 4 | 0 | 0 | 6 | Extrapolation and contour methods (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C04 | Complex-step, multicomplex and hyper-dual numbers | 17 | 0 | 9 | 0 | 0 | 8 | Complex-step, multicomplex and hyper-dual numbers (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C05 | Spectral, Fourier and regularised differentiation | 22 | 1 | 10 | 0 | 0 | 11 | Spectral, Fourier and regularised differentiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C06 | Stochastic and black-box gradient estimators | 27 | 2 | 10 | 0 | 0 | 15 | Stochastic and black-box gradient estimators (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C07 | Implicit, adjoint and solver-in-the-loop differentiation | 25 | 0 | 7 | 0 | 0 | 18 | Implicit, adjoint and solver-in-the-loop differentiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C08 | Higher-order and Taylor-mode automatic differentiation | 21 | 0 | 7 | 0 | 0 | 14 | Higher-order and Taylor-mode automatic differentiation (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C09 | Checkpointing, memory and mixed precision | 16 | 0 | 5 | 0 | 0 | 11 | Checkpointing, memory and mixed precision (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C10 | Sparse Jacobians and Hessians | 13 | 0 | 6 | 0 | 0 | 7 | Sparse Jacobians and Hessians (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C11 | Derivative surrogates: secant updates, finite-difference Hessians and  | 17 | 0 | 7 | 0 | 0 | 10 | Derivative surrogates: secant updates, finite-difference Hessians and Jacobian-free method (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C12 | Non-smooth and generalised derivatives | 18 | 0 | 1 | 0 | 0 | 17 | Non-smooth and generalised derivatives (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C13 | Surrogates, interval methods and verification | 18 | 1 | 4 | 0 | 0 | 13 | Surrogates, interval methods and verification (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |
| P540.C14 | Derivatives of numerical procedures and special situations | 25 | 0 | 4 | 0 | 0 | 21 | Derivatives of numerical procedures and special situations (extension chapter) | call / operator heads via PHF (`PhfExact`); descriptive rows via the binding table or explicit rule name |

---

# 6. THE MATCHING ENGINE (GRADIENT TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `diff_kind` is `Constant` / `Discrete` / `StopGrad` | `O(1)` | no match needed |
| 2 | **Gradient Tree PHF** on `(head_sym, shape, arity)` then canonical-hash verification | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (§6.4) | one `RegexSet.matches` on a short line | `RegexFusion` (verified) |
| 4 | Class/factory reference -> `lookup_name` | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator/composition kind | `O(1)` | `Structural` |
| 6 | `@grad_rule` binding | `O(1)` | `UserRule` |
| 7a | Complex step: the callee accepts the language's complex type end to end and uses no `abs`, comparison, `max` or conjugate on the analytic path (or the analytic `abs` replacement `sign(Re z)*z`); `h = 1e-100`, result `Im f / h` | `O(1)` complex evals per direction | `ComplexStep` (flagged) |
| 7b | Central finite difference with `h = cbrt(eps)*max(1, abs(x))`, optional Richardson extrapolation; only if 7a is not valid | `O(evals)` | `FiniteDifference` (flagged, warned, never in an exactness audit) |
| 7c | SPSA for a high-dimensional or noisy active black box: Rademacher vector from a **deterministic** PRNG seeded by `(node id, step index)`, two evaluations per probe for any `n`, optional average of `K` probes (`spsa_probes`, `spsa_c`); biased at `O(c^2)`, variance grows with `n` | `O(2K)` evals | `Spsa` (flagged `Stochastic`, forbidden inside exactness checks) |
| 8 | none of the above on an **active** path | — | error `GstOpaqueOnActivePath` / `E6003` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its per-function cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Regular expressions cannot match arbitrary nested parentheses. The GST therefore never runs a regex over source text with nesting (except in the lexer, §6.6). It uses the standard equivalence **regular tree languages = bottom-up tree automata**: nodes are processed in post-order, each child has already been reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...` of length `arity + 1`. Every transition of the automaton is therefore a *regular* string pattern, and **the entire automaton is one `RegexSet`** — the multi-pattern single-pass construct of the engine (`RegexSet::new`, `matches` is `O(len)` independent of the number of patterns on the DFA path).

Consequences:
- Composite recognition (`1/(1+exp(-z))`) is a **chain of small transitions**, each verified, not one giant pattern.
- **No backreferences are needed** (they would force the backtracking mode and forfeit the linear-time guarantee, `ERR_RGX_UNSUPPORTED_FEATURE`): equality of two operands is encoded with the **equality marker `=`** in the flat line (§6.3).
- **Untrusted text is safe**: the default linear-time engine has no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the GST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "field" | "idx" | "slice" | "cast:" type | "sel" | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "X"        # active input (non-param) variable
             | "P"        # $param leaf
             | "C"        # constant (any)           | "C0" "C1" "C2" "C3" "Chalf"   # value-specialized constants
             | "U"        # unclassified differentiable sub-expression
             | "M" | "T"  # matrix-valued | tensor (rank >= 3) sub-expression
             | "D"        # Discrete (index, predicate, integer)
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fneg, Fexpneg)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Gradient Tree leaf)
```

Examples (post-order, one node per line; `#id` prefix omitted in the pattern, kept in the text for diagnostics):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `sin(x)` | `call:sin/1 X` |
| `x * x` | `mul/2 X =` |
| `x ** 2` | `pow/2 X C2` |
| `1 / (1 + exp(-z))` | `neg/1 U` -> `Fneg`; `call:exp/1 Fneg` -> `Fexpneg`; `add/2 C1 Fexpneg` -> `Fonep`; `div/2 C1 Fonep` -> **`Sigmoid`** |
| `W @ x + b` | `matmul/2 P X` -> `M`; `add/2 M P` -> **`Affine`** |
| `-sum(y * log(softmax(z)))` | `call:softmax/1 U` -> `Ksoftmax`; `call:log/1 Ksoftmax` -> `Flogsm`; `mul/2 D Flogsm`; `call:sum/1 ...`; `neg/1 ...` -> **`SoftmaxXent`** |

## 6.4 Compiling the rule automaton (`GstRuleAutomaton`)

At build time the Gradient Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, with `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (alternation, e.g. `[XPUM]`); `U` accepts any differentiable class.
- **Priority** = number of non-placeholder tokens (more specific pattern wins); ties by catalog order (deterministic). This mirrors the regex engine's leftmost-first / priority-ordered fork semantics.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>` tokens, equality marker truth, shape/dtype constraints, and the Gradient Tree `DomainGuard`. A regex hit alone never decides a match (prefilter + verify, per the engine's strategy ladder).
- **Set size**: the hot `RegexSet` holds only the transitions for the *fusion-trigger* heads (tens to low hundreds of patterns). The full-catalog text automaton (§6.6) covers 17826 automatically matchable leaves, which exceeds the engine default `RegexLimits.max_set_patterns = 4096`, so it is built as `ceil(17826 / 4096)` = 5 shards partitioned by head family (each shard a separate `RegexSet`, each node line tested only against the shard of its head; `ERR_RGX_SET_TOO_LARGE` is reported if a single head family alone exceeds the limit, in which case the deployment raises `max_set_patterns` for that shard). Shard assignment is by `head_sym`, so it is deterministic and independent of lane count.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and is `Send + Sync`, so every function task uses the same automaton. The compiled bytes are stored next to the `.vgt` file and keyed by the Gradient Tree SHA-256.

### Built-in fusion families (examples; each target is a catalog leaf)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf (catalog) | Why fuse |
| :--- | :--- | :--- | :--- |
| Sigmoid | `div(C1, add(C1, exp(neg(U))))` | `sigmoid s(x)` | derivative `s(1-s)` from saved output; avoids `exp` in backward |
| Softplus | `log(add(C1, exp(U)))` | `softplus(x)` | derivative `sigma(x)`; stable form |
| tanh via exp | `div(sub(exp(U), exp(neg(U))), add(exp(U), exp(neg(U))))` | `tanh(x)` | derivative `1 - tanh^2` |
| SiLU | `mul(U, Sigmoid(U))` with `=` operand | `SiLU` | single kernel `s(1 + x(1-s))` |
| GELU (erf / tanh / sigmoid forms) | `mul(U, Phi(U))`, tanh-polynomial form | `GELU` | `Phi + x phi` |
| Softmax | `div(exp(U), sum(exp(U)))` / max-shifted form | `softmax` | Jacobian-vector `s ⊙ (g - <s,g>)` without forming `J` |
| LogSumExp / log-softmax | `log(sum(exp(U)))` | `LogSumExp`, `log-softmax` | gradient is softmax |
| **Softmax cross-entropy** | `neg(sum(mul(D, log(softmax(U)))))` | softmax cross-entropy | `dL/dz = s - y` (numerically stable) |
| **BCE with logits** | `-(y*log(sigma(z)) + (1-y)*log(1-sigma(z)))` | BCE with logits | `dL/dz = sigma(z) - y` |
| MSE / Huber / log-cosh | `mean(pow(sub(U, U), C2))`, piecewise forms | `MSE`, `Huber`, `Log-cosh` | single elementwise kernel |
| LayerNorm / RMSNorm | `div(sub(U, mean(U)), sqrt(add(var(U), Ceps)))` | `Layer norm`, `RMS norm` | closed-form Jacobian `(1/sigma)(I - 11^T/n - yy^T/n)` |
| Affine | `add(matmul(P, U), P)` | linear layer rule | `dW = g x^T`, `dx = W^T g`, `db = g` |
| Attention | `matmul(softmax(div(matmul(U, transpose(U)), sqrt(Cd))), U)` | attention backward | `dS = P ⊙ (dP - rowsum(dP ⊙ P))` |
| Cosine similarity | `div(dot(U, U), mul(norm(U), norm(U)))` | cosine similarity | closed-form gradient |
| `x * x`, `1/x`, `sqrt(x)**-1` | `mul(U, =)`, `div(C1, U)` | `x**2`, reciprocal, `x**(-1/2)` | strength-reduced derivatives |
| `log(1 + x)`, `exp(x) - 1` | `log(add(C1, U))`, `sub(exp(U), C1)` | `log1p`, `expm1` forms | stable near 0 |

## 6.5 Level-wavefront batching (async, lane-parallel)

Nodes of equal `height` are independent, so stage B runs **one batch per height level**: all lines of level `h` are matched together (`RegexSet.matches` per line, sharded over `2^k` lanes), then level `h+1` starts. Across *functions* there is no ordering at all. Lane count follows the regex engine's rule `k = min(n - min + 1, MAX_PARALLEL_LANES)`; on wide targets the engine may select its divergent (`SIME`/`MIME`) execution for large batches; results are independent of lane count (the engine's determinism contract).

## 6.6 Textual matching path (`$eval`, strings, custom expressions)

For expression **text** there is no AST yet. The GST uses the regex engine as a **lexer**:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9]*
  OP       ::= \*\*|//|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.]
  STRING   ::= "(?:[^"\\]|\\.)*"
```

`regex_find_iter` yields tokens in `O(N)`; a Pratt parser (the compiler's own expression parser, operator table of `operations.md`) builds the AST; the result then follows stage A-E. The `$eval` path is capped: pattern/text length limits (`size_limit`), `nest_limit`, and a text-size limit (`GstError::TextTooLarge`); plans for `$eval` strings are cached by the **canonical hash** of the token stream so repeated REPL expressions pay nothing after the first run. Because only linear-time engines are used, **hostile input cannot trigger ReDoS** (engine contract §14.5 / §21.3).

## 6.7 Intrinsic binding table (`GstBindingTable`)

A static table mapping **language intrinsics and library functions** to Gradient Tree leaf names, used for leaves that cannot be recognized from expression shape alone (the `descr` class of §5.4):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Matrix / tensor operators | `@`/`$matmul`, `@*`/`$elemul`, `@@`/`$tprod`/`$tensorproduct`, `*@`/`$dotprod`/`$dotproduct`, `$einsum`, `$eigval`, `$eigvec`, `$diagconv` |
| Linear algebra | `$std::linalg` decompositions/solvers/vectors/matrices/tensors/polynomials libraries ([`std-linalg-*`](../../../std/math/)) |
| Advanced math | `$std::advmath` calculus-limits, series-approx, roots-optimize, diffeq, geometry-fields, combinatorics-prob libraries |
| Special functions / statistics | `$std::math`, `$std::numerics` special-function and distribution calls |
| Layers / activations / losses / optimizers | `$std::dl` layer, functional, optimizer and distribution libraries; the Sentinel activation registry (`Activation("<name>")`) via `NamedClass` |
| Frozen ML | `$std::ml` estimators are `StopGrad` (frozen `$static`) inside `$ppl` |

An intrinsic with **no** binding and no shape match is `Opaque` (§4.6).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are generated, not hand-written, and live beside this spec: [`derivatives-regex.csv`](./derivatives-regex.csv) (one row per entry), [`derivatives-regex-sets.csv`](./derivatives-regex-sets.csv) (deduplicated `PatternSet` shards of at most 4,000 regexes) and [`derivatives-regex.md`](./derivatives-regex.md) (schema, dialect compliance, limits). They follow the Vetra regex dialect ([`regex-rules.md`](../../../others/regex-rules.md), [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)): linear FSA only, no look-around, back-references or counted repetition.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are already classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier or call name | candidate leaf | binding-table lookup (6.7) |
| `name-weak-*` | identifier or call name | candidate leaf | opt-in only (over-matches) |

A regex hit carries the **permanent pattern id** (`word32 = bank << 16 | pid`, `derivatives-id-map.md`), not a leaf ordinal: leaf ordinals change when the catalog is rebuilt, ids do not. The matcher resolves id to leaf through the Gradient Tree's `pid_to_leaf[]` table (`gradient-tree-container.md` 4.1) and then reads the 8-byte hot leaf. Most entries (named and descriptive ones) only have name patterns, so a name hit selects a *candidate*; structural confirmation (`verify_kind`) and the binding table decide, never the name hit alone.

---

# 7. EINSUM EQUATIONS: REGEX-PARSED, SYMBOLICALLY DIFFERENTIATED

`$einsum(eq, A, B, ...)` equations are already parsed by the regex engine (tensor-engine; `E9005` on parse error). The GST reuses that parse and derives backward equations **without numeric work**:

```
eq = "i1 i2 ..., j1 j2 ... -> o1 o2 ..."            # operand index lists and output list
backward wrt operand A:   eq_A = "<out indices>, <other operands' indices> -> <A's indices>"
                          grad_A = einsum(eq_A, G, B, ...)
```

Examples: `ij,jk->ik` (matmul): `grad_A = einsum("ik,jk->ij", G, B)`, `grad_B = einsum("ij,ik->jk", A, G)`. Indices that appear in `A` but in no other operand nor in the output (summed-out singletons) become **broadcast** dimensions in the adjoint (`GstFlag::Broadcast`). Repeated indices within one operand (diagonal/trace forms like `ii->i`) differentiate to the `$diagconv` view. The contraction order planner of the tensor engine is reused for the backward equation, so forward and backward share the same minimization of FLOPs then memory.

---

# 8. PLANNING: ACTIVITY, RESIDUALS, CSE, FUSION, MEMORY

## 8.1 Activity analysis (the largest single saving)

- **Varied**: forward pass over the GST — a node is `Varied` iff it depends on an active input (`$param` slot or requested `wrt`).
- **Useful**: backward pass from the outputs — a node is `Useful` iff it can reach an output being differentiated.
- **Active = Varied ∧ Useful**. Only active nodes get adjoint slots and backward steps; everything else (data preprocessing, masks, frozen-ML branches, label handling) runs forward-only. Both passes are bit-parallel over the region index array (`O(nodes / 64)` words) — one linear sweep each.

## 8.2 Minimal residual sets

Each Gradient Tree leaf's compiled `RuleProgram` declares which of `In(k)` (inputs) and the **output** it reads. The planner derives `ResidualKind` per node from that static usage (the table is built lazily and cached per leaf ordinal):

| Rule family | Typical residual |
| :--- | :--- |
| sigmoid, tanh, exp, softmax | `SaveOutput` (derivative is a function of the output) |
| ReLU, hard-clip, max-pool | `SaveMask1b` (1 bit per element) |
| log, reciprocal, power, sin/cos | `SaveInput` |
| matmul | `SaveBoth` (both operands) |
| LayerNorm / RMSNorm | `SaveStats` (mean, inverse std, normalized output) |
| cheap elementwise (C0/C1 cost) with expensive residual | `Recompute` (planner choice, §8.5) |

The residual set is the union over active nodes, **deduplicated by hash-cons id** (an input saved for two consumers is stored once).

## 8.3 CSE of adjoints and derivative expressions

Because the GST is hash-consed, `f(u)` used twice has one node: its adjoint **accumulates once** (`accumulate = 1`, fan-out) and its derivative program is emitted once. The Gradient Tree's `GradMemoCache` memoizes `ExprId -> derivative ExprId` across functions in the same epoch.

## 8.4 Elementwise-chain fusion

A maximal chain of `Scalar`/`Diagonal` leaves (Jacobian kind from the Gradient Tree branch metadata) with single consumers is fused: the backward becomes **one kernel** computing `g * f1'(x1) * f2'(x2) * ...` with a single read of each residual and a single write. Dense/matrix leaves (`Dense`, `MatrixValued`) terminate a chain. This composes with existing vectorization passes (compilation-engine §4.2) and Tier-3 JIT auto-vectorization.

## 8.5 Memory planning

- **Adjoint slot coloring**: live ranges of adjoints in reverse schedule order form an interval graph; slots are assigned by greedy interval coloring so peak `adjoint_bytes` equals the maximum overlap, not the sum.
- **In-place accumulation** when a node has a single consumer and the adjoint shape matches (`accumulate = 0`, overwrite).
- **Checkpoint hints** from per-node `CostClass` and residual bytes: recompute cheap-but-large residuals (`C0`/`C1` cost) and save expensive-but-small ones; the decision feeds autograd engine `SelectiveCheckpointPlan` rules (`SaveInVramTier1`, `RecomputeInTier0Sram`, `AsyncMigrateToDramTier2`, ...). Tier placement of tape slabs follows `__autograd_preg_slot_map__`.
- **Loop checkpoint policy** (`LoopCheckpointPolicy` in `GradPlan`) for explicit stateful loops: `StoreAll`; `Sqrt` (snapshot every `sqrt(T)` steps: about `2*sqrt(T)` stored states and one extra forward sweep); `Binomial(c)` (Revolve-optimal for a budget of `c` snapshots: `C(c + r, c)` steps are reversible with at most `r` recomputations of each step). Static trip counts choose the policy at plan time, dynamic counts use the residual stack with periodic snapshots. Recomputed segments must be pure; a loop with side effects is marked non-recomputable and falls back to `StoreAll`. Snapshots are placed in `$vmem` tiers by size (small ones in `$tier2_dram`, large ones in `$tier4_zram` or `$tier5_storage`).
- **Sparse GST**: arrays sized by region, not AST (§3).

## 8.6 Compute savings summary

| Technique | Saves |
| :--- | :--- |
| Activity analysis | all adjoints/kernels for non-param-reachable code |
| Fused composite rules | extra kernels, unstable intermediates (`s - y`, normalization Jacobians) |
| Chain fusion | memory traffic: one pass instead of one per op |
| Minimal residuals + masks | forward memory (1 bit instead of 32 for ReLU-type) |
| Hash-consed CSE | duplicate derivative work |
| Branch recording (1 bit) | skip untaken-branch backward entirely |
| Plan caching (`grad_plan` query) | all matching/planning work on every step after the first |

---

## 8.7 Derivative-method dispatch (cost model for ultra-fast, low-memory derivatives)

The planner chooses, per function and per requested derivative, the cheapest *method*, not only the cheapest rule. The choice is a function of the Jacobian shape (`n` inputs, `m` outputs), whether the function is explicit or defined implicitly, how smooth it is, and how many derivative orders are requested. The catalog entries behind each method are in `derivatives.md` (CALC part "Fast derivative methods" and ML part "Compiler-level automatic differentiation"); their numerical checks (worked implicit example, complex step, Hessian-vector product, SPSA, straight-through surrogate, jets, colouring) are recorded there.

| Function class | `GstMethod` | What the plan contains | Cost and memory (standard results) |
| :--- | :--- | :--- | :--- |
| explicit, `n <= m` or `n` small | `Fwd` | forward tangent passes, one per seed (or one wide SIMD pass over `k` seeds) | `n` passes, no tape |
| explicit, `m < n` (scalar loss, many parameters) | `Rev` | one forward pass plus one adjoint pass; checkpoint schedule from §8.5 | gradient within a small constant of one evaluation (Baur-Strassen bound 4 on arithmetic operations), memory for residuals |
| explicit, sparse Jacobian or Hessian | `Coloured` | colour groups of structurally orthogonal columns, one compressed seed per colour | `p` passes with `p` = number of colours (a tridiagonal Hessian needs 3) |
| implicit `F(x, y) = 0` (root find, fixed point, equilibrium) | `ImplicitAdjoint` | untracked solver node, then the implicit-function-theorem epilogue: `F_y^T lambda = L_y^T`, `dL/dx = L_x - lambda^T F_x` | independent of the solver iteration count; one linear solve plus one vector-Jacobian product |
| implicit, large `m` | `ImplicitMatrixFree` | the same epilogue with GMRES (or CG if `F_y` is symmetric positive definite) driven by vector-Jacobian products; `F_y` never formed | `k` Krylov steps, `O(m)` memory |
| fixed point `y = G(x, y)` | `FixedPointAdjoint` | `(I - G_y)^T lambda = L_y^T` solved by Neumann series when the spectral radius of `G_y` is below 1, else by Krylov | as above |
| second order requested | `Hvp` | forward-over-reverse: the reverse plan retyped to dual values, so each output carries (gradient, Hessian-vector product) | `O(n)` memory instead of `n^2` (a dense Hessian of `10^6` variables is 8 TB) |
| order `k >= 3` | `Jet` | truncated Taylor propagation with the catalog's jet recurrences (exp, sin/cos, log, product) | `O(K^2)` per operation, not exponential in `K` as for nested duals |
| analytic black box (no source) | `ComplexStep` | evaluate at `x + i h`, `h = 1e-100`, take `Im f / h` | one complex evaluation per input direction, no cancellation error; invalid if the code uses `abs`, comparisons or `max` on complex values |
| piecewise / branching | `ActiveBranch` | differentiate the executed branch; at a switch return a Clarke subgradient element (a **convention**, reported in the plan) | no extra cost |
| step / round / argmax (zero gradient almost everywhere) | `Surrogate` | forward keeps the exact function, backward uses a declared surrogate (straight-through; the rational surrogate for a 0-to-1 step is `0.5 * beta / (1 + abs(beta*x))^2`) | marks the plan `Biased`: the result is an estimator, not a derivative |
| noisy or non-differentiable black box, large `n` | `Spsa` | two evaluations per sample, Rademacher perturbation, average over samples | gradient error `O(c^2)` in bias; single-sample mean-square error is the sum of the other squared partial derivatives, so plans state the sample count; marks the plan `Stochastic` |

Selection rules, in order: (1) a node marked `$implicit` or recognised as a solver loop is never differentiated through its iterations (the loop body is skipped and `ImplicitAdjoint` is emitted); (2) a requested derivative of order two with a scalar objective selects `Hvp` and never materialises the Hessian unless the sparsity pattern gives a colour count `p` below the dimension; (3) an operation without a catalog rule but with source selects `Fwd` or `Rev` by shape; without source it selects `ComplexStep` if the function is analytic, else `Spsa`; (4) `Biased` and `Stochastic` plans are never mixed silently with exact ones: the result carries `GradQuality::{Exact, Subgradient, Biased, Stochastic}`.

Known pitfalls recorded from the source analysis: a fixed-iteration Richardson adjoint (`lambda <- lambda - alpha (F_y^T lambda - L_y^T)`) has no convergence guarantee unless the spectral radius of `I - alpha F_y^T` is below 1; skipping instructions with zero adjoint drops NaN propagation; the claim that logarithmic checkpointing costs under 30 percent extra compute is not supported (the binomial schedule covers `C(s + r, s)` steps with at most `r` recomputations of each step, so `s = 20`, `r = 8` handles 3108105 steps); a quoted implicit example in the source material used a root belonging to a different equation, so every worked example in the catalog was recomputed.

**PENDING CONVENTION**: the spellings `GstMethod`, `GradQuality`, `$implicit(residual = ...)` follow the repository's `$xxx` style but are not yet listed in the convention documents.

Mode auto-selection uses a cost function `min(ceil(n_active / W) * C_fwd, C_rev)` where `W` is the number of tangent lanes (4 or 8 for 256- or 512-bit vectors) batched into one forward pass; ties go to reverse for determinism. `n_active` and `m` come from the activity analysis (§8.1), `C_rev` includes the tape bytes after the checkpoint policy (§8.5). `GstConfig` gains `mode_auto` and `tangent_lanes`.

Implicit backward details: the scalar case is the closed form `-F_x/F_y` from two dual evaluations; the multivariate case is a matrix-free adjoint solve (`AdjointSolve` plan step) by CG (symmetric positive definite) or GMRES with the tolerance tied to the forward solve tolerance, a preconditioner hook and a warm start from the previous step's adjoint; contraction maps use a Neumann/Richardson adjoint with a convergence test and fall back to GMRES when the test fails (a fixed number of Richardson steps with a fixed step size is not a general-purpose solver).

Surrogate rules are an explicit opt-in plan step with a selectable table (`rational`, `sigmoid`, `hard-tanh`, `clipped`) and an exact forward pass; the Clarke convention at a kink (one fixed branch, documented per operator) is reported by the audit hooks (§12.1).

## 8.8 Derivative clean-up after emission

After derivative emission the planner runs an algebraic clean-up on the derivative DAG: annihilate `0 * x` and `x + 0`, drop `1 * x`, constant-fold seeds, global value numbering of identical derivative sub-DAGs, and scalar replacement of dual or aggregate temporaries (a dual value lives in one 128-bit register, batched tangents in 256- or 512-bit lanes). `0 * x` is removable only when the profile's fast-math setting excludes NaN and infinity propagation; the default profile keeps it. Fused multiply-add contraction and operand order follow the profile's determinism contract (one choice per profile, no reassociation), because FMA versus separate multiply and add changes bits. Forward-mode transcendental kernels (`exp`, `log`, `sin`, `cos`) for a profile without an external math library are polynomial kernels with range reduction and an exact derivative companion; their ulp budget is stated and tested (a degree-4 Taylor kernel for `exp` on the reduced range has relative error 5.6e-5 and is not a double-precision kernel, degree 11 reaches 8.7e-15).


## 8.9 Vectorised function-value kernels for the emission backend

The derivative plans of 8.7 end in value kernels: `exp`, `log`, `sin`, `cos`, `tan`, hyperbolic and inverse functions, `erf`, `lgamma` and their derivative companions are lowered to straight-line vector code with no libm call. The plan therefore carries a **kernel profile** (`KernelProfile`, PENDING CONVENTION) next to the determinism contract of 8.8: element type (`f16`, `bf16`, `f32`, `f64`), accuracy class, lane width, FMA policy, association scheme and the constants pool. The profile is part of the plan hash, so two builds with different profiles never share emitted code.

**Lane width.** The kernel lane count is the vector register width over the element size: SSE and NEON 4 `f32` or 2 `f64`, AVX2 8 or 4, AVX-512 16 or 8; `f16` and `bf16` kernels compute in `f32` lanes after widening (a 512-bit register then holds 16 elements, not 32). The tangent lanes `W` of 8.7 count independent tangent directions of one scalar function and the kernel lanes count independent elements: the two are never mixed in one register. A dual value `(v, t)` for a vectorised elementwise node is two vectors (value lanes, tangent lanes), and for `k` seeds the tangent block is `k` vectors sharing one value vector, so the value kernel runs once per element and the companion once per seed.

**Accuracy classes.** `UlpClass::{Class05, Class10, Class35}` (PENDING CONVENTION) names the target in float32 ULP. In float32 arithmetic the smallest error reached by a polynomial exp kernel with a Cody-Waite reduction and an FMA Horner evaluation is 0.77 ULP (minimax degree 7), so `Class05` for `f32` is available only through float64 evaluation and one final rounding (scalar or half-width lanes; no mismatch against 50-digit rounding in 6000 random inputs). `Class10` selects degree 6 or 7 (0.88 and 0.77 ULP for exp); `Class35` selects degree 5 (2.54 ULP), one FMA cheaper than degree 6. The class is a *selected degree*, not a guarantee: the plan records the measured maximum over the plan's test grid and the bound kind `Estimated` (8.3 of the functional-approximation engine); a degree-4 polynomial is rejected for `f32` (39 ULP) and for any class. The existing 8.8 figures (degree-4 Taylor `exp` at 5.6e-5, degree 11 at 8.7e-15) agree with the Taylor errors measured here (5.57e-5 and 8.66e-15 on `[-ln2/2, ln2/2]`); the minimax errors are smaller by a factor 21 and 2800.

| kernel (f32) | reduction | polynomial | measured max error |
| :--- | :--- | :--- | :--- |
| `exp` | `n = round(x*log2(e))`, `r = x - n*ln2` by two FMAs with `355/512` and `-2.12194440e-4`; `2**n` by exponent-field insertion | `1 + r + r**2*P5(r)`, 7th degree total (Cephes set 1.10e-9; constrained minimax 1.08e-9) | 1.21 ULP; 0.77 ULP with a free degree-7 minimax; 4.5 ULP with one ln 2 constant |
| `log` | integer split with `0x3f3504f3`, `r = m - 1` in `[-0.2929, 0.4142]` | `r - r**2/2 + r**3*P8(r)` (Cephes, 3.4e-9); the Taylor degree-7 set is **not** acceptable (2.3e-4, 2450 ULP) | 0.91 ULP |
| `sin`, `cos` | `k = round(2x/pi)`, three FMAs with `0x3fc90fda`, `7.54978941586159635e-8`, `5.39030252995776476e-15`; quadrant by `k&1` swap, `k&2` and `(k+1)&2` sign | `r + r**3*P3(r**2)` (4.97e-9 or the Cephes set 3.80e-9), `1 - r**2/2 + r**4*P3(r**2)` (1.4e-10) | 1.35 ULP and 1.49 ULP; valid to `abs(x)` about 1.6e5, Payne-Hanek above (3 parts give 93 ULP for `k` in 1e5..4e6) |
| `atan` | `z = min(abs(x), 1/abs(x))`, then `tan(pi/8)` second reduction | odd degree 9 on `[0, 0.4142]` (Cephes 2.1e-8); degree 17 if only the first reduction is used | 2.0 ULP; the 7th-degree set `-0.3276, 0.1593, -0.0465` is **not** acceptable (2.6e-4, 3718 ULP) |

**Branchless blend plans.** Domain splits are lowered to one compare producing a lane mask and one blend (AVX-512 opmask, NEON `bsl`, `blendv` on AVX2); both paths are evaluated for every lane unless the mask test (`movemask`, `kortest`) shows the whole vector takes one side, in which case the other path is skipped. The plan stores the thresholds with the kernel: naive `sinh`, `tanh`, `asinh`, `atanh` are within 2 ULP only from `abs(x)` of 0.247, 0.239, 0.516, 0.454, so below them the `expm1` or `log1p` form is blended in; `exp` overflows at 88.72283905206835 and flushes below -103.9721; `erf` saturates at 3.9193 and `tanh` at 9.011 (`f32`); the Gaussian clamp is 10.20 for the zero threshold, not 9.4. Clamping an argument is written `min(hi, x)` so that NaN stays the second operand of the x86 `MINPS` and survives, and `exp(+inf)` is repaired by an explicit overflow mask because the clamp alone returns 2.4e38. The logarithm needs masks for `x <= 0`, NaN, infinity and a pre-scale of denormals by `2**24`. Hazard-prone compositions use the stable form in the argument itself: `expm1(x)` for `sinh` and `tanh` (1.8 and 2.2 ULP against 2281 and 906 ULP naive near 0), `log1p` for `asinh`, `acosh`, `atanh` (about 1.5 ULP against 984-3656 ULP), `2*atan(sqrt((1-x)/(1+x)))` for `acos` (1.3 ULP against 2829 ULP near 1), `atan(1/x)` for `acot` (0.83 ULP against 9e5 ULP), `atan(sqrt((x-1)*(x+1)))` for `asec`.

**Reciprocal estimates.** Every derivative rule of the form `1/x`, `1/(1 + x**2)`, `1/sqrt(1 - x**2)` is lowered with the hardware estimate when the class allows: `rcp14`/`rsqrt14` (relative error at most `2**-14`) plus one Newton step for `Class10`/`Class35` (reciprocal 1.03 ULP with `y0*(2 - x*y0)`, 0.56 ULP with the residual form `fma(y0, fma(-x, y0, 1), y0)`; reciprocal square root 1.46 ULP), `rcpps`/`rsqrtps` (`1.5*2**-12`) need the residual form and still leave 2.7-3.2 ULP after one step and 4.9 ULP for the square root, so they are used only for `Class35`; the 8-bit NEON `frecpe`/`frsqrte` need two steps (1.4 and 1.6 ULP). The error recurrence is exact: `e1 = e0**2` for the reciprocal (`e = 1 - x*y`), `e1 = (3/4)*e0**2 + (1/4)*e0**3` for the reciprocal square root (the bit count grows by `2b - 0.585`, not `2b`). A true division is kept for `Class05` and wherever the argument can be zero, infinite or denormal.

**Constants pool.** Each kernel owns a read-only pool of broadcast constants stored as **hex bit patterns** (never decimal text), aligned to the vector width: reduction pairs (`ln2` hi and lo, three `pi/2` parts, `2/pi`, `log2(e)`), coefficient vectors in evaluation order, clamp limits, masks (`0x7fffffff`, `0x80000000`, `0x007fffff`, `0x3f3504f3`), and the saturation thresholds. The pool is shared by all kernels of a profile and keyed by the profile hash. For `f64` the split constants are `6.93147180369123816490e-01` (0x3fe62e42fee00000) with `1.90821492927058770002e-10`, and the `pi/2` stages `1.57079632673412561417e+00` with the tails `6.07710050650619224932e-11`, `6.07710050630396597660e-11`, `2.02226624879595063154e-21`, `2.02226624871116645580e-21`, `8.47842766036889956997e-32`, each verified against 60-digit `pi` and `ln 2` (residuals 1.2e-26 and below 1e-36 after two stages).

**Derivative companions reuse the value kernel.** The forward and reverse rules of the catalog are lowered so that the derivative is a function of intermediates the value kernel already holds; the polynomial itself is never differentiated, because the derivative of an accurate value polynomial is not accurate (the derivative of the sine polynomial against `cos(r)` has relative error 2.9e-7, five times above `2**-24`, and of the logarithm polynomial 3.9e-7).

| value kernel | companion lowered from kernel intermediates | extra operations | measured quality of the companion |
| :--- | :--- | :--- | :--- |
| `exp` | `f' = f` (the value) | 0 | same ULP as the value (1.21) |
| `sin`, `cos` | one joint `sincos` reduction: `sin' = cos`, `cos' = -sin` are the other output | 0 | 1.35 and 1.49 ULP |
| `tan` | `1 + tan**2` from the quotient, or `1/cos**2` from the joint kernel | 1 FMA | finite-difference check 1e-10; error follows the quotient (2.6 ULP) |
| `log` | `1/x`: the reciprocal of 8.9 reciprocal estimates; exponent `e` and mantissa `m` are not reused | 1 reciprocal | 0.56 to 1.03 ULP |
| `sinh`, `cosh` | joint kernel from one `exp` and one reciprocal: `sinh' = cosh` | 0 | same as the pair |
| `tanh` | `sech**2 = (1/cosh)**2`, **not** `1 - tanh**2` | 1 reciprocal, 1 multiply | 3 ULP; `1 - t*t` gives 63 ULP on `[1,3]`, 3.3e4 on `[3,6]` and 0 from `x = 9.02` |
| `sigmoid` | `e/(1 + e)**2` with `e = exp(-x)` | 1 division | 3.3 ULP; `s*(1-s)` gives 1023 ULP on `[3,8]` |
| `erf` | `(2/sqrt(pi))*exp(-x**2)` from the Gaussian factor of the value | 1 multiply | exact reuse; differentiating the A&S form errs by 3.2e-6 |
| `lgamma` | `digamma` through the same argument shift and the same `K` series terms | about 6 FMAs | shares the shift product |
| `asin`, `acos` | `1/d` with `d = sqrt(1 - x**2)` already computed | 1 reciprocal | no extra cancellation |
| `atan` | `1/(1 + x**2)` | 1 FMA, 1 reciprocal | independent of the polynomial |
| `asinh`, `acosh`, `atanh` | `1/root`, `1/(root1*root2)`, `1/((1-x)*(1+x))` from the roots of the value | 1 reciprocal | stable at the singular ends |
| `1/x`, `x**-1/2` | `-y**2`, `-(1/2)*y**3` with the refined `y` | 1-2 multiplies | no second estimate |

**Reproducibility and the 8.8 contract.** FMA is a single-rounding operation specified by IEEE 754-2008, so an explicit `fma` kernel is bit-identical on x86 FMA3, ARM `fmla` and the software emulation; compiler contraction of `a*b + c` is target-dependent and is switched off in a reproducible profile. The choice matters: replacing the fused operations of the `exp` kernel by multiply and add changes the result on 28 percent of inputs (by 1 ULP at most), the sine polynomial on 1.8 percent, and Estrin versus Horner on the same coefficients on 34 percent (up to 2 ULP). The profile therefore fixes the scheme per kernel: Horner for degree up to 5, Estrin or the even/odd split from degree 7 where latency dominates (model, FMA latency 4: degree 7 takes 28 cycles with Horner and 12 with Estrin, 15 on two pipes; degree 15 takes 60 versus 16, 23 on two pipes; the issue-slot use of a single Estrin polynomial is 30 percent, so full port use needs several vectors in flight).

**Tests and benchmark plan.** For each kernel and class the test grid has 6000-20000 float32 inputs per binade-class interval plus adversarial sets (float32 values nearest `k*pi/2`, inputs 1 ULP either side of the clamp and saturation thresholds, `1 + i*2**-23` for `acosh`, `2**-24` multiples near 0 for `sinh` and `tanh`); the report states maximum ULP, maximum relative error and the first input that attains them, and the derivative companion is checked against a central difference of the float64 value. A regression is any change of the maximum by more than 0.05 ULP or any new NaN, infinity or zero for a finite in-range input.

---

# 9. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `grad_summary(def_id, typed_ast_hash, gradient_tree_sha)`. A callee's summary is awaited through a `$handle` (data-flow dependency), never through a barrier. SCCs are processed in dependency order; recursion iterates `out_depends_on_in` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine §17.3: editing a function body invalidates that function's GST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **Gradient Tree epoch/SHA change** (new or patched rule) invalidates exactly the GSTs that used a changed leaf (the GST records `rule` ordinals; the patch lists retired ordinals).
- **Cache keys** include the Gradient Tree SHA-256, so a cold and a warm build produce byte-identical plans (determinism contract).
- **Generics**: one GST per instantiation; shared rule programs via the Gradient Tree hash-consing, so the cost of N instantiations is N small GST arrays, not N rule compilations.

---

# 10. CLASS-LEVEL & `$ppl`-LEVEL SYNTHESIS

```
for each $cls C:
    active_inputs(C) = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m)  = build_function_summary(m, active_inputs(C))
    ClassGradSummary(C) = { methods: summary(m), param_slots: union, forward_entry: m_fwd, backward_entries: m_bwd }
for each $ppl P:
    stages    = P.stage_list                                              # differentiable stages
    for each edge between stages: verify param/pbuf flow with GST reachability  # E6003 if cut
    plan(P)   = compose(stage plans) in reverse order with $spec_predict lookahead
```

`verify_ppl_gradient_continuity` is thus a **single reachability query** on the GST: for every `$param` slot reachable to the loss, there must exist a path whose every node has `diff_kind ∈ {Differentiable, PiecewiseDiff}`; otherwise the first `Discrete`/`Opaque` node on the path is reported as `GradientPathCutError (E6003)` with its source span.

---

# 11. ASYNC EXECUTION MODEL

## 11.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `gst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `gst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `gst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `gst_plan` | `(def_id, wrt_hash, mode, O)` | summary | no |
| `gst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

## 11.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine §1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Gradient Tree SHA |
| Plan consumption by the autograd engine | existing `__pipeline__` slot commit gate for `@param.chg` | Autograd engine §9 |
| Everything else | **none** (wait-free reads of immutable snapshots) | — |

## 11.3 Ordering, lanes, backpressure

- Every call carries a `$tc` coordinate; independent functions advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache` (checked out lock-free; at most `N` caches for `N` workers).
- Compile-side work obeys the host engines' **background budget** convention (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold and a large module is compiled.
- A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`GstError::QueueFull`), never unbounded growth.

## 11.4 Epoch-based reclamation

Plans are referenced by in-flight training steps. Each step pins the epoch of the plan it uses (`got_epoch++` EBR as in the autograd engine's `$async_shadow_ring`); when a function is recompiled (hot reload, REPL redefinition, Gradient Tree patch), the **new plan is published immediately** and the **old one is reclaimed when no pin remains**. A step already running keeps its (consistent) old plan to completion.

## 11.5 Interpreter / JIT specifics

- **Lazy planning**: the first `backward()`/`$grad` request on a function creates its summary and plan on a worker lane; the requesting step either awaits the `$handle` or runs the **Tier-1 generic tape fallback** while the plan compiles — it never blocks the executing routine (same rule as JIT compilation requests).
- **Tier-1 bytecode**: gradient plans lower to register bytecode with a reserved `GRAD_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine §3.2 lists opcodes `0x01..0x60`; this spec proposes `0x70..0x7F` for `GRAD_RULE`, `GRAD_ACC`, `GRAD_TAPE_PUSH`, `GRAD_TAPE_POP`, `GRAD_BRANCH_BIT`, `GRAD_FUSED_EW`, `GRAD_CKPT`, `GRAD_ADJ_ZERO`).
- **Tier-2**: stencils for `GRAD_FUSED_EW` and `GRAD_ACC` (copy-and-patch of the fused elementwise kernel).
- **Tier-3**: derivative nodes are inserted into the sea-of-nodes graph, so vectorization, LICM and escape analysis apply. Phase-0 `__autograd_jit__` / `__autograd_jit_kernel_table__` pre-compile the fused VJP + `@param.chg` kernels **from the same cached plan** (OSR bypass); no re-matching.
- **Deopt**: a guard on shape/dtype/branch assumptions that fails raises `$deopt` back to Tier-1 with the generic tape; the plan is re-specialized in the background.

## 11.6 Determinism

GST node numbering is the AST id; region dense indices are assigned in post-order; sets (`Varied`, `Useful`, plan steps) are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); no map iteration order or completion order influences any output. A cold build and a warm (cached) build produce identical plans (`--verify-determinism`).

---

# 12. EMISSION: VIR, BYTECODE, FUSED KERNELS & THE AUTOGRAD ENGINE HANDOFF

## 12.1 What the autograd engine receives

| Autograd engine input | GST output |
| :--- | :--- |
| `BackpropMode::ReverseAutodiffVJP` | `GradPlan` with `mode = Reverse`: residual set, backward step list, `param_targets` |
| `ForwardAD_JVP` | `mode = Forward`: tangent steps from the same rule programs (`tangent`), dual-number kernels |
| `CheckpointedVJP`, `ReversibleO1` | plan + checkpoint hints (§8.5); reversible blocks supply their own inverse |
| `SyntheticGradientDNI`, `ForwardForwardFF`, `PredictiveCodingPC`, `EquilibriumPropEP`, `DFA/FA` | `Local*` modes: per-layer sub-plans (no global tape); `StopGrad` boundaries between layers |
| `@grad.acc` / `@param.chg` | `param_targets`: `(param slot, adjoint slot)` pairs; accumulation order is deterministic |
| `AdaptiveGradClipper`, `GradScaler`, grad audit | per-step `CostClass` and kernel boundaries; audit hooks attach at `GradPlanStep` boundaries (`on_pre_vjp` / `on_post_vjp` receive the `RuleRef`) |
| `E6001`, `E6002`, `E6003` checks | implemented on the GST (§10) |

## 12.2 VIR `grad.*` group (PENDING CONVENTION)

The VIR instruction catalog (compilation-engine §3.4) lists `buf.*`, `tc.*`, `cache.*`, `async.*`, `vmem.*`, ... This spec proposes an additive group, all pure/inline except tape growth which is a `vmem` operation:

| Instruction | Meaning |
| :--- | :--- |
| `grad.rule @leaf, args...` | apply catalog rule (inlined program) |
| `grad.acc %slot, %val` | adjoint accumulate (`+=`) |
| `grad.zero %slot` | clear an adjoint slot |
| `grad.tape.push %stack, %val` / `grad.tape.pop` | dynamic residual stack |
| `grad.branch.bit %bit` / `grad.branch.get` | record/read control-flow decision |
| `grad.fused.ew @chain, args...` | fused elementwise backward chain |
| `grad.ckpt %id, tier` | checkpoint boundary with `$vmem` tier |

The binary VIR (`.virb`) carries the plan in a versioned section so LTO/caches keep it; textual `.vir` shows the group for `--emit=ir`.

---

# 13. PUBLIC API (`$std::tree::grad::shadow`)

```vetra
at $env:$path::$default <- "std.tree.grad" get { "GradientTree", "RuleRef", "GradEmitter", "GradMemoCache", "GradAsyncService", "ExprDag" }

$struct: GstConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u8  strict_domains;            # 1 = report E8122-type notes as errors
    $field: u8  allow_numeric_fallback;    # complex-step / finite-difference on Opaque active nodes
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "GstRuleAutomaton" {                 # compiled RegexSet of transitions
    $static $method: "compile"(&GradientTree tree, &RegexLimits limits) -> $handle[Result[$own GstRuleAutomaton, GstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                     # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "GradShadowTree" {                   # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[GstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"is_active"($self_ref, u32 ast_id) -> bool;
    $mtd:"path_cut"($self_ref, u32 param_slot, u32 output_node) -> Option[u32];                     # first Discrete/Opaque node on a param->loss path
    $mtd:"summary"($self_ref) -> &FunctionGradSummary;
}

$cls: "GradShadowBuilder" {
    $static $method: "new"(&GradientTree tree, &GstRuleAutomaton automaton, GstConfig cfg) -> GradShadowBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[GradShadowTree, GstError]];      # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[GradShadowTree, GstError]];            # regex lexer path
}

$cls: "GstPlanner" {
    $static $method: "new"(&GradientTree tree) -> GstPlanner;
    $async $mtd:"plan"($self_ref, &GradShadowTree gst, &$arr[u32] wrt_slots, GradMode mode, u64 tc) -> $handle[Result[GradPlan, GstError]];   # stage D
}

$cls: "GstEmitter" {
    $static $method: "new"(&GradEmitter emitter) -> GstEmitter;
    $async $mtd:"emit_vir"($self_ref, &GradPlan plan, u64 tc) -> $handle[Result[$buf[u8], GstError]];                    # grad.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &GradPlan plan, u64 tc) -> $handle[Result[$buf[u8], GstError]];               # Tier-1 GRAD_* ops
    $async $mtd:"emit_fused_kernels"($self_ref, &GradPlan plan, u64 tc) -> $handle[Result[$arr[u32], GstError]];         # Tier-2/3 kernel ids
}

$cls: "GstAsyncService" {                  # query-cached async front
    $static $method: "start"(&GradientTree tree, GstConfig cfg) -> GstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionGradSummary, GstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, &$arr[u32] wrt, GradMode mode, u64 tc) -> $handle[Result[GradPlan, GstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, GradMode mode, u64 tc) -> $handle[Result[GradPlan, GstError]];    # $eval path, canonical-hash cached
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                             # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> GradPlanGuard;                                                                # reader pin for an in-flight step
    $mtd:"stats"($self_ref) -> GstStats;
}

$cls: "GradPlanGuard" {                 # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &GradPlan;
}

$struct: GstStats { u64 functions; u64 nodes; u64 active_nodes; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 plan_cache_hits; u64 numeric_fallbacks; }
```

---

# 14. FORMAL STATE MACHINE (`$stmac`): `gst_function_lifecycle_fsm`

```vetra
$struct: $state_gst_unseen          { $id: 0; u64 def_id; }
$struct: $state_gst_classifying     { $id: 1; u32 visited; u32 total; }
$struct: $state_gst_matching        { $id: 2; u32 level; u32 max_height; }
$struct: $state_gst_activity        { $id: 3; u32 varied; u32 useful; }
$struct: $state_gst_summarizing     { $id: 4; u32 awaiting_callees; }
$struct: $state_gst_planned         { $id: 5; u32 n_steps; u64 residual_bytes; }
$struct: $state_gst_emitted         { $id: 6; u64 plan_hash; }
$struct: $state_gst_stale           { $id: 7; u64 old_plan_hash; u32 pins; }
$struct: $state_gst_failed          { $id: 8; str error_code; u32 node; }

$stmac: ($name <- "gst_function_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_gst_unseen;

    $transition: ($from <- &$state_gst_unseen,      $to <- &$state_gst_classifying, $guard <- (build_requested == true))      { $current_state <- &$state_gst_classifying; }
    $transition: ($from <- &$state_gst_classifying, $to <- &$state_gst_matching,    $guard <- (all_nodes_classified == true)) { $current_state <- &$state_gst_matching; }
    $transition: ($from <- &$state_gst_matching,    $to <- &$state_gst_matching,    $guard <- (next_level_ready == true))     { $current_state <- &$state_gst_matching; }
    $transition: ($from <- &$state_gst_matching,    $to <- &$state_gst_activity,    $guard <- (all_levels_matched == true))   { $current_state <- &$state_gst_activity; }
    $transition: ($from <- &$state_gst_matching,    $to <- &$state_gst_failed,      $guard <- (opaque_on_active_path == true)){ $current_state <- &$state_gst_failed; }
    $transition: ($from <- &$state_gst_activity,    $to <- &$state_gst_summarizing, $guard <- (activity_done == true))        { $current_state <- &$state_gst_summarizing; }
    $transition: ($from <- &$state_gst_summarizing, $to <- &$state_gst_planned,     $guard <- (callee_summaries_ready == true)){ $current_state <- &$state_gst_planned; }
    $transition: ($from <- &$state_gst_planned,     $to <- &$state_gst_emitted,     $guard <- (code_published == true))       { $current_state <- &$state_gst_emitted; }
    $transition: ($from <- &$state_gst_emitted,     $to <- &$state_gst_stale,       $guard <- (source_or_rule_changed == true)){ $current_state <- &$state_gst_stale; }
    $transition: ($from <- &$state_gst_stale,       $to <- &$state_gst_classifying, $guard <- (rebuild_requested == true))    { $current_state <- &$state_gst_classifying; }
}
```

---

# 15. ERRORS

Reused: `E6001` `NonParametricContainerError`, `E6002` `PplStaticViolationError`, `E6003` `GradientPathCutError`, `E6006` `GradientOverflowNanError` (propagated from the autograd engine), regex `E9290..E9299` (carried inside `GstMatchError`), tensor `E9005` (einsum parse). New engine errors use the next free sub-band of the DL block (`E6000..E6499`; `AutogradError` owns `E6100..E6129`):

> **PENDING CONVENTION**: `GstError` -> `E6130..E6159` has no registry row yet. The band is proposed as the first free slot after `AutogradError`.

```vetra
@error_band("E6130..E6159")
$enum: GstError : u16 {
    GstOpaqueOnActivePath,       # E6130: Opaque callee/intrinsic on a param->loss path, no @grad_rule, fallback disabled
    GstNoRuleForNode,            # E6131: no catalog leaf and no structural rule for an active node
    GstDomainViolation,          # E6132: static domain guard violated (e.g. asin(2.0)) in strict mode
    GstNonDifferentiablePoint,   # E6133: kink/jump at a statically known point in strict mode
    GstTextTooLarge,             # E6134: $eval text over max_eval_text_bytes
    GstTextLexError,             # E6135: regex lexer could not tokenize (offset + snippet)
    GstQueueFull,                # E6136: build queue backpressure
    GstRegionTooLarge,           # E6137: region exceeds max_region_nodes
    GstSummaryCycleDiverged,     # E6138: SCC summary iteration did not converge (internal)
    GstPlanInvalidated,          # E6139: plan replaced while pinned (informational for stale guards)
    GstBindingConflict,          # E6140: two @grad_rule bindings or binding vs catalog conflict
    GstShapeMismatch,            # E6141: adjoint shape does not match primal shape after broadcast
    GstEinsumBackwardFailed,     # E6142: backward einsum equation could not be derived
    GstTreeShaMismatch           # E6143: plan cached against a different Gradient Tree SHA
}

$struct: GstMatchError { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `$param` -> loss path crosses a `Discrete`/`Opaque` node | `E6003` with the first cut node's span (all modes) |
| Non-parametric container receives a gradient | `E6001` |
| Mutation of a captured non-parametric container inside `$ppl` | `E6002` |
| Non-finite gradient at run time | `E6006` (autograd engine divergence recovery; plan unaffected) |
| Regex automaton build fails (size limit, set too large) | `GstMatchError` wrapping `ERR_RGX_SIZE_LIMIT` / `ERR_RGX_SET_TOO_LARGE`; matcher falls back to PHF + structural only (still correct, fewer fusions) |

---

# 16. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { GstDiffKind, GstMatchSource, GstExprKind, GstStmtKind, GstFlag, ResidualKind, GradMode, GstError },
    $struct: { GstNodeHot, GstNodeCold, GradPlanStep, GradPlan, FunctionGradSummary, GstConfig, GstStats, GstMatchError,
               $state_gst_unseen, $state_gst_classifying, $state_gst_matching, $state_gst_activity, $state_gst_summarizing,
               $state_gst_planned, $state_gst_emitted, $state_gst_stale, $state_gst_failed },
    $obj:    { GstRuleAutomaton, GradShadowTree, GradShadowBuilder, GstPlanner, GstEmitter, GstAsyncService, GradPlanGuard },
    $stmac:  { gst_function_lifecycle_fsm }
};
```

## 16.1 Example A — a class with `$param` fields, fused matching and a branch

Source:

```vetra
$cls: "TinyClassifier" {
    $field: $param[float32] W;          # Mat (C x D)
    $field: $param[float32] b;          # Vec (C)

    $mtd:"loss"($self_ref, Mat[float32] x, Vec[float32] y_onehot, f32 lr_scale) -> f32 {
        $var: Vec[float32] z <- self.W @ x + self.b;                 # Affine fusion
        $var: f32 l <- -sum(y_onehot * log(softmax(z)));             # SoftmaxXent fusion
        $if (lr_scale > 1.0) { l <- l * lr_scale; }                  # predicate Discrete, 1 bit on tape
        $ret l;
    }
}
```

GST (bottom-up; `src` = match source; node ids illustrative):

| id | Flat line | class | `diff_kind` | rule / fusion | `src` |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `field/1 P` (self.W) | `P` | Differentiable | param slot W | — |
| 2 | `matmul/2 P X` | `M` | Differentiable | matmul rule | `PhfExact` |
| 3 | `field/1 P` (self.b) | `P` | Differentiable | param slot b | — |
| 4 | `add/2 M P` | **`Affine`** | Differentiable | Affine fusion (`dW = g x^T`, `dx = W^T g`, `db = g`) | `RegexFusion` |
| 5 | `call:softmax/1 Affine` | `Ksoftmax` | Differentiable | softmax | `PhfExact` |
| 6 | `call:log/1 Ksoftmax` | `Flogsm` | Differentiable | (intermediate) | `RegexFusion` |
| 7 | `mul/2 D Flogsm` | `Fmulrow` | Differentiable | (intermediate; `y_onehot` is `Constant`) | `RegexFusion` |
| 8 | `call:sum/1 Fmulrow`, `neg/1 ...` | **`SoftmaxXent`** | Differentiable | softmax cross-entropy: `dz = s - y` | `RegexFusion` |
| 9 | `cmp:gt/2 D C` | `D` | Discrete | predicate (no gradient) | — |
| 10 | `mul/2 SoftmaxXent D` (inside `$if`) | `U` | Differentiable | product rule; branch-gated | `PhfExact` |

Activity: `Varied` = {1,2,3,4,5,...,8,10}; `Useful` = nodes reaching the returned `l`; `y_onehot`, `lr_scale`, node 9 are not active. Plan: residuals = `{x, softmax output s (SaveOutput)}` (the softmax output is also the cross-entropy residual: one slot), 1 branch bit; steps (reverse): `SoftmaxXent` (`dz = s - y`, **fused: replaces softmax + log + mul + sum + neg backward**), `Affine` (`dW`, `dx` not needed because `x` is not active, `db`), branch scale. `param_targets = {(slot W, adj dW), (slot b, adj db)}` feeding `@grad.acc` into `$preg`.

## 16.2 Example B — build, plan, and consume asynchronously

```vetra
at $env:$path::$default <- "std.tree.grad" get { "GradShadowBuilder", "GstPlanner", "GstEmitter", "GstRuleAutomaton", "GstAsyncService" }

$async $fn:"compile_gradient"(&GstAsyncService svc, u64 def_id, &$arr[u32] wrt_slots, u64 tc) -> Result[GradPlan, GstError] {
    $var: $handle[Result[FunctionGradSummary, GstError]] hs <- svc.summary(def_id, tc);       # async, query-cached
    $var: FunctionGradSummary sm <- $await hs?;
    $if (sm.differentiable == 0u8) { $ret Err(GstError::GstNoRuleForNode); }
    $var: $handle[Result[GradPlan, GstError]] hp <- svc.plan(def_id, wrt_slots, GradMode::Reverse, tc);
    $ret $await hp;
}
```

## 16.3 Example C — `$eval` text through the regex lexer

```vetra
$async $fn:"repl_grad"(&GstAsyncService svc, u64 tc) -> Result[GradPlan, GstError] {
    $var: $handle[Result[GradPlan, GstError]] h <- svc.eval_plan("sum((W @ x - y) ** 2)", GradMode::Reverse, tc);   # lex -> parse -> match -> plan, cached by canonical token hash
    $ret $await h;
}
```

Matched: `matmul/2 P X` (`M`), `sub/2 M C`..., `pow/2 U C2`, `sum`: chain of `PhfExact` leaves + MSE fusion (`mean(pow(sub(U,U),C2))` after `sum` -> scaled MSE). Backward: `2 (Wx - y)` then `dW = g x^T`.

## 16.4 Example D — equality marker and strength reduction

`x * x` yields the line `mul/2 X =`; the pattern `^mul/2 [XPUM] =$` (no backreference) selects the `x**2` leaf (derivative `2x`) instead of the generic product rule (`x' x + x x'`), and the verify step confirms hash-cons equality of the two operands.

---

# 17. REFERENCE ADDENDUM

## 17.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function, independent | `E6137` |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E6131`, `GstMatchError` |
| Stage C activity | `O(region / 64)` words x 2 sweeps | 2 bitsets | per function | — |
| Stage D plan | `O(region log region)` (coloring, scheduling) | adjoint arena = peak overlap | per function/mode | `E6141` |
| Stage E emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E6134`, `E6135` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 17.2 Parity map

| Capability | PyTorch autograd | JAX | Enzyme (LLVM-level) | Tapenade / source-to-source | **Vetra GST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| When differentiated | at run time (tape) | trace -> jaxpr transform | at IR compile time | at source compile time | **compile time (phase 5.5)** + interpreter lazy plans |
| Rule registry | `derivatives.yaml` codegen | per-primitive JVP/VJP rules | built-in intrinsics rules | built-in | **Gradient Tree** (frozen, hash-indexed, mmap) |
| Pattern fusion | limited (fused ops by hand) | XLA fusion after the fact | LLVM optimizations | manual | **regex/automaton fusion with verification** |
| Activity analysis | implicit (`requires_grad`) | via `stop_gradient` / argnums | explicit activity annotations | explicit | **explicit, bit-parallel** |
| Control flow | recorded dynamically | `lax.cond/scan` required | native | native | **native (branch bit, reverse loops, residual stack)** |
| Async | stream-based | async dispatch | none | none | **query-level async, wait-free reads** |
| Custom rules and implicit differentiation | `torch.autograd.Function` | `jax.custom_vjp` / `custom_jvp`, Optimistix and Lineax implicit solves | custom augmented-primal rules | directive files | **`@grad_rule`, `ImplicitAdjoint`, `Hvp`** |
| Higher order and sparsity | `torch.func.hessian` (dense) | `jax.experimental.jet`, `jax.hessian` | nested activity | nested | **`Jet`, `Hvp`, `SparseHessian` (ColPack / SparseConnectivityTracer-style colouring)** |
| Checkpointing | `torch.utils.checkpoint` | `jax.checkpoint` | min-cut cache | manual | **`LoopCheckpointPolicy` (store-all, sqrt, binomial)** |

## 17.3 Edge cases & invariants

1. **Regex never decides alone**: a regex candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still matches via PHF/structural).
2. **Non-regular constraints** (equal operands, constant values, shapes) are checked in *verify*, not encoded as backreferences.
3. **`Discrete` on a param->loss path** is an error (`E6003`), never silently a zero gradient; an explicit `@stop_grad` (PENDING CONVENTION spelling) is the only way to cut a path on purpose.
4. **`@grad_rule` (PENDING CONVENTION)** binds a user derivative to a function; it participates in plan keys (a changed rule invalidates dependents).
5. **Sub-gradient conventions** (ReLU at 0, `|x|` at 0, max ties) come from the Gradient Tree catalog text; `strict_domains` turns them into errors.
6. **Aliasing**: `$param` slots are unique ids; the borrow checker (phase 5) guarantees no aliasing writes, so adjoint accumulation into a slot is race-free per `$tc` lane and deterministic across lanes by fixed accumulation order.
7. **Numeric fallback** nodes are flagged and counted in `GstStats.numeric_fallbacks`; production profiles may forbid them (`allow_numeric_fallback = 0`).
8. **Catalog entries marked `NoClosedForm` / `Distributional`** keep that status in the GST (no numeric tensor is ever invented for them).
9. **Regex automaton unavailable** (build failed): matching degrades to PHF + structural; plans stay correct.
10. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running steps are unaffected.

## 17.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Differential correctness** | for random expression DAGs over the catalog's elementary + special functions, GST reverse gradient == forward JVP == central finite difference (f64) within tolerance; second order vs Hessian-vector |
| **Catalog coverage** | every automatically matchable catalog leaf (`call`/`operator`/`named`/`rule`) has at least one generated test expression that resolves to that leaf; every `descr` leaf is reachable through the binding table or an explicit `@grad_rule` test |
| **Fusion soundness** | each fusion family: fused gradient == unfused gradient on random inputs including extremes (stability) |
| **Regex determinism** | match results identical across lane counts, chunking and thread counts |
| **Untrusted text** | adversarial `$eval` strings (deep nesting, huge repetition) terminate linearly; hit limits cleanly |
| **Async ordering** | results independent of task completion order; `$tc`-ordered replays identical |
| **Incrementality** | editing one function invalidates only its GST/summary/plan/code (and callers on signature change); Gradient Tree patch invalidates only dependents |
| **Memory** | peak adjoint bytes == max live overlap (target); residual bytes <= naive tape (target) |
| **Branch/loop** | gradient through data-dependent `$if`/`$while`/`$for` equals unrolled reference; dynamic trip counts use the residual stack |
| **Classes** | multi-method class, virtual override, trait impl: param adjoints land in the right `$preg` slots |
| **E6003** | a `Discrete` cut on a param->loss path is reported with the correct span |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache |
| **Complex step** | complex-step gradient == dual-number gradient on analytic functions to machine precision; code with `abs`/comparison on the path is rejected by the activity scan and falls to 7b |
| **Hessian-vector** | `Hvp` result == central finite difference of the gradient along the same direction |
| **Implicit** | implicit-function gradient == unrolled-solver gradient on a contraction map; both equal a high-precision rational-arithmetic oracle |
| **Checkpointing** | `Sqrt` and `Binomial(c)` gradients bit-identical to `StoreAll` for pure loop bodies |
| **SPSA** | variance over many deterministic seeds matches the stated formula; the same seed reproduces the same estimate |
| **Sparse Hessian** | coloured Hessian == dense Hessian on random sparse patterns; colour count reported |
| **Surrogate rule** | forward value unchanged; backward equals the declared table; plan flagged `Biased` |

## 17.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map §1.4, AST §2.2, VIR §3, queries §17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode §3, JIT tiers §4, autograd engine pre-compile §15)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet` §17.2, API §18, errors §19, ReDoS fallback §14.5)
- Backprop engine: [`autograd-engine.md`](autograd-engine.md)
- Tensor engine: [`tensor-engine.md`](../../../engines/tensor-engine.md) (einsum, fusion, memory planning)
- Rule catalog: [`derivatives.md`](./derivatives.md), [`gradient-tree-container.md`](./gradient-tree-container.md)
- Operators: [`operations.md`](../../../conventions/operations.md), [`conditional,control-and-loops.md`](../../../conventions/conditional,control-and-loops.md)

---

# 18. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `derivatives.md`, SHA-256 `7e68ff682f398d86c2b037997d1b2ebe79a748644a29c56b9a92022365cc1231` |
| Catalog leaves | 48961 (47624 rows + 1337 rules), 1004 chapters in 540 parts |
| Auto-matchable leaves (`call`+`operator`+`named`+`rule`) | 17826 |
| Binding-table / explicit-rule leaves (`descr`) | 31135 |
| `RegexSet` capacity check | 17826 automatic leaves vs `max_set_patterns` 4096 -> 5 shards by head family |

The `class` column of §5.4 is a **heuristic text classification**, not a semantic proof; it exists to make the automatic-vs-bound split explicit and reproducible. Regenerate this record whenever `derivatives.md` changes (its SHA-256 is embedded above).
