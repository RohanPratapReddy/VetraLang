# 0. READER'S GUIDE & TABLE OF CONTENTS

- **Scope**: this document is the definitive site for **how a `$cls` may extend another `$cls`** and for **when it must not**. It defines the inheritance parameters carried by attributes (`$attr`) and methods (`$mtd`), the bounded level ladder (`L0..L7`), per-level **inheritance degradation**, the compile-time **flatten fallback** to composition, and the composition-first forms (`$compose`, `$delegate`, `$trait`/`$impl`, `$mix_fields`/`$mix_methods`). Declaration syntax of the class itself stays in [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 4.1; object layout, dispatch tables and `ERR_OOP_*` semantics stay in [`oop-and-meta-programming.md`](oop-and-meta-programming.md).
- **Position in one sentence**: Vetra keeps **single inheritance** as a capability, caps it at a **declared depth budget**, makes every member's reach **degrade monotonically with depth**, and makes **composition the shorter, default path** — so the hierarchy can never grow into the unbounded, silently-coupled tree that conventional OOP produces.
- **Rule of thumb**: `$iht` says *what* may be inherited, `$idep` says *how far*, the member descriptor says *for how many levels and in what state*. A member that needs a fourth-level override is a design signal, not a configuration problem.
- **Status**: **implemented** in `compl`, end to end. The descriptor rows (`$depth`, `$reach`, `$state`, `$share`, `$dispatch`, `$degrade`), the `$idep:max` / `$idep:mode` / `$idep:unbounded` budget keywords, the `L0..L7` ladder with monotonic narrowing, the `ERR_OOP_022`..`ERR_OOP_030` diagnostics, the `$lv_of` / `$depth_of` / `$reaches` intrinsics, the `inherit_*` lint family, `$compose`, `$delegate`, `$sealed` / `$permits` / `$final` / `$abstract`, the `flatten` rewrite (`R3-INH-03`), `@repr(soa)` (`R3-INH-06`) and the VBF `CLAS` section (TYPS tag `0x0F`) are read, checked and emitted by the bootstrap compiler. The implementation is exercised by `tests/vetrac/compl/lang/cls_*.vtra`, `err_oop_02*.vtra`, `struct_repr_soa*.vtra` and `err_repr_soa_*.vtra`; `docs/audit/structs-and-functions.md` records the audited state.

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Why conventional OOP degrades, and the five answers | 7 | The flatten fallback: compile-time demotion to composition |
| 2 | The member inheritance descriptor | 8 | Layout, dispatch and the cost of depth |
| 3 | Levels of inheritance and the depth budget | 9 | Diagnostics and lints |
| 4 | Inheritance degradation | 10 | Cross-language comparison |
| 5 | Composition-first forms | 11 | Migration recipes, edge cases, testing, cross-links |
| 6 | When a `$cls` is warranted at all | 12 | Pending conventions and open questions |

---

# 1. WHY CONVENTIONAL OOP DEGRADES, AND THE FIVE ANSWERS

Classical OOP is not abandoned here; it is **bounded**. Each of the recurring complaints has a normative mechanism in this document, not a paragraph of advice.

| Complaint | Failure mechanism | Vetra mechanism | Normative in |
| :--- | :--- | :--- | :--- |
| **Fragile hierarchies** — a base-class edit silently breaks distant children | Unbounded, undirected reach: every descendant may touch every non-private member | `$depth` per member, `$idep:max` hard ceiling, `$degrade <- "seal"` at the boundary, `$sealed ... $permits` for closed families, static dispatch by default, and the `inherit_impact` lint that lists every affected member before the edit lands | Sections 2, 3, 4.6, 9 |
| **Hidden mutable state** — any method may mutate any field, and nobody can say who did | Implicit aliasing plus write authority inherited to every level | `$state` (`$ro` / `$frozen` / `$own` / `$vcell`) and `$share` (`copy` / `ref`) on every attribute, plus per-level `$reach` (`rw` → `r` → `init` → `none`); interior mutability exists only where `$vcell` is declared | Sections 2.4, 4.3 |
| **Boilerplate and over-engineering** — interfaces, factories, DI wrappers, getters/setters for trivial tasks | Every relation must be expressed as a type hierarchy | `$compose`, `$delegate`, `$impl`, free functions over `$struct` values, and direct field access (a `$prop` is required only when the read computes something) | Sections 5, 6 |
| **Premature abstraction** — a taxonomy of nouns invented before the requirements are known | Abstraction has no admission cost | The **abstraction gate** (Section 6): a hierarchy needs a stated invariant, at least two concrete implementors *known now*, and a polymorphic call site; otherwise `inherit_premature_abstract` fires | Sections 6, 9 |
| **Poor locality on modern hardware** — pointer chasing, cache misses | One heap object per entity, vtable indirection in inner loops | Hot data is `$struct` values packed in `Arr[T:N]` / `$list[T]`; a class emits no header and no vtable unless a virtual member exists; SoA/AoS is chosen explicitly | Section 8 |

Two consequences follow, and they are the point of the whole design:

1. **A change is bounded by construction.** Editing a member of a class at `L0` can affect only the levels its `$depth` allows. There is no branch of the tree that can be surprised.
2. **Non-inheritance is not a workaround.** Composition is a first-class, shorter spelling (Section 5); the class tree is the expensive option and the compiler is allowed to say so.

```mermaid
flowchart LR
    subgraph problem [Unbounded hierarchy]
        pRoot["L0 root"] --> p1["L1"] --> p2["L2"] --> p3["L3"] --> p4["..."]
    end
    subgraph bounded [Vetra bounded ladder]
        bRoot["L0 root: rw / override"] --> b1["L1: rw / override"]
        b1 --> b2["L2: r / override"]
        b2 --> b3["L3: r / seal"]
        b3 --> b4["boundary: degrade policy"]
    end
```

Both trees start the same way; only the bounded one stops. That is the whole difference.

---

# 2. THE MEMBER INHERITANCE DESCRIPTOR

## 2.1 Where it is written

The descriptor lives inside the existing inheritance block, which is legal **only** inside `if $pcls` (a class that permits children) or `if $chcls` (a class that extends a parent). Both blocks already exist in [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 4.1; this section defines what may be written inside them. Writing `$idep` or `$iht` outside those blocks is `ERR_OOP_029`.

```vetra
$cls: $name <- "Account" {
    if $pcls {
        # ---- hierarchy budget (Section 3) ----
        $idep:set <- 2;                 # deepest absolute level of the hierarchy (0..7); inherited, never raised
        $idep:max <- 7;                 # hard ceiling of the build (0..7)
        $idep:mode <- "seal";           # "refuse" (default) | "seal" | "flatten"

        # ---- per-member descriptor (this section) ----
        $iht:$mtd {
            deposit    -> $depth <- 1, $degrade <- "seal", $dispatch <- "virtual";
            balance_of -> $depth <- 1, $dispatch <- "static";
            audit      -> $depth <- 0;                    # never inherited
        };

        $iht:$attr {
            balance   -> $depth <- 1, $reach <- "r",  $state <- "$ro",   $share <- "copy";
            currency  -> $depth <- $all, $reach <- "r";   # readable everywhere, never writable below
        };

        # ---- default row for every member without its own row ----
        $iht::$all -> $depth <- 1, $degrade <- "drop";
    };
}
```

`$iht` written with **no** table keeps its current meaning exactly: the members listed in braces (or `::$all`) are inherited under the sigil rules of Section 4.4 of the struct document. A descriptor is **additive**: it restricts a member that was already selected; it never selects a member that `$iht` did not select, and it can never re-enable a `$_`-prefixed member (`E0809` remains absolute).

**Default `$depth`.** An absent `$depth` means `$all` — every level down to the budget. It never means "the budget number", because a member declared at `L1` under a budget of `2` has exactly one level left to travel; reading the default as the literal `2` would make the declaration illegal on its own. `$all` is resolved per member as "down to the budget", i.e. `$idep:set − level(declaring class)` levels; the ladder of Section 4.2 stops restricting it earlier anyway.

**Counting rule.** Every row is relative to the class whose block contains it: in `if $pcls`, `$depth <- 1` means "the immediate child"; in `if $chcls`, `$depth <- 1` means "one level below *this* class". A `$chcls` row never widens what the parent granted — it can only restate it more narrowly for the subtree below, which is why the same number means different things in the two blocks and why `$idep:set` (an absolute level) is the only global number.

## 2.2 Grammar (normative)

```text
inheritance-block  = inheritance-item* ;
inheritance-item   = "$idep" ":" idep-key "<-" idep-value ";"
                   | "$idep" ":" "unbounded" ";"
                   | "$iht" ( ":" kind )? ( "::" "$all" )? member-table? ";"? ;

idep-key           = "set" | "max" | "mode" ;
idep-value         = integer | "refuse" | "seal" | "flatten" ;
kind               = "$mtd" | "$attr" ;

member-table       = "{" member-row ( ";" member-row )* ";"? "}" ;
member-row         = member-name "->" parameter ( "," parameter )* ;
member-name        = identifier | quoted-name ;

parameter          = "$depth"    "<-" ( integer | "$leaf" | "$all" )
                   | "$degrade"  "<-" ( "drop" | "seal" | "const" | "flatten" )
                   | "$reach"    "<-" ( "rw" | "r" | "init" | "none" )
                   | "$state"    "<-" ( "$ro" | "$frozen" | "$own" | "$vcell" )
                   | "$share"    "<-" ( "copy" | "ref" )
                   | "$dispatch" "<-" ( "static" | "virtual" | "dyn" ) ;
```

`$iht::$all -> ...` is the **default row**: it applies to every inherited member that has no row of its own. A member row always wins over the default row, for that member only.

**Repeated items merge.** An inheritance block may contain several `$iht` items of the same kind — the legacy `$iht:$mtd{;}` followed by a descriptor block, as in Section 4.1 of the struct document, is the common case. They merge by member: selection from the first item that names a member, parameters from the last row that names it. Repeating a row for the same member with different parameters is `ERR_OOP_029` unless one of them is a strict narrowing of the other (Section 2.6), in which case the narrower one wins.

## 2.3 Parameter table

| Parameter | Applies to | Values | Default | Meaning | Violation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `$depth` | `$mtd`, `$attr` | `0..7`, `$leaf`, `$all` | `$all` | How many levels **below the declaring class** still reach the member. `0` = not inherited by anyone; `$leaf` = the immediate child only (same as `1`); `$all` = every level down to the budget, i.e. `$idep:set − level(declaring class)` | `ERR_OOP_022` when an explicit value would reach past the budget (`level + $depth > $idep:set`) or when a child widens a parent's value |
| `$degrade` | `$mtd`, `$attr` | `"drop"`, `"seal"`, `"const"`, `"flatten"` | `"drop"` | The member's state at the **first level past** `$depth` (Section 4): absent from the access surface, sealed, read-only, or demoted to composition. None of the four changes the bytes of a child object (Section 8.2) | `ERR_OOP_023` when a member is reached past a `drop` boundary; `ERR_OOP_027` when `"flatten"` is impossible |
| `$reach` | `$attr` only | `"rw"`, `"r"`, `"init"`, `"none"` | ladder (Section 4.2) | Inherited **write** rights. `init` = writable only inside the `$init` of the class that declares the attribute | `ERR_OOP_024` on a write above the granted rung |
| `$state` | `$attr` only | `"$ro"`, `"$frozen"`, `"$own"`, `"$vcell"` | as declared | Mutability discipline, so "who changed this" is answerable by construction | `ERR_OOP_028` on a contradiction |
| `$share` | `$attr` only | `"copy"`, `"ref"` | `"copy"` | Per-instance copy of the state, or explicit sharing through an `$arc` / `Shared[T]` handle | `ERR_OOP_028` |
| `$dispatch` | `$mtd` only | `"static"`, `"virtual"`, `"dyn"` | `"static"` | Whether a vtable slot is emitted at all; `dyn` requires an object-safe `$trait` | `ERR_OOP_029` on a non-object-safe `dyn` |

Reading a parameter of the wrong kind (`$reach` on a `$mtd`, `$dispatch` on an `$attr`) is `ERR_OOP_029`. An unknown member name is `ERR_OOP_029`.

## 2.4 `$state`: the four mutability disciplines

`$state` is a **parameter of the descriptor**, not a name prefix; `$struct: $state_*` (the state-machine invariant of the struct document Section 27) is unrelated and keeps its spelling.

| `$state` | Meaning | Legal writes | Upstream analogue |
| :--- | :--- | :--- | :--- |
| `"$ro"` | Immutable after construction; the field is set in `$init` and never again | `$init` of the declaring class only | C++ `const` member, Java `final`, Rust non-`mut` field, Python `@dataclass(frozen=True)` |
| `"$frozen"` | Deeply immutable, shareable across routines without a lock; reads yield a `'static`-like shared borrow. Uses the existing `$frozen` qualifier (`std/data-structures` `$frozen $list[T]`, `conventions 11.3`), so it composes with the frozen-slab rule of the memory-safety engine | none after construction; a new value is produced by `with_*` | Java immutable value class, Rust `Arc<T>` of immutable data, Python `frozenset` |
| `"$own"` | Owned, movable; a moved-from binding is inaccessible (`E0382`) | the current owner, by move | Rust owned `T`, C++ `std::unique_ptr` |
| `"$vcell"` | Explicit interior mutability: atomic, lock, or versioned cell | only through the cell's API; cross-routine use additionally requires `Sync` | Java `AtomicReference` / `synchronized`, C++ `std::atomic` / `mutex`, Rust `Cell`/`RwLock` |

Rules:

1. `$state <- "$ro"` may not be combined with `$reach <- "rw"`, and `$frozen` may not be combined with any `$reach` above `"r"` (`ERR_OOP_028`). **Default interaction**: when `$state` is declared and `$reach` is omitted, `$reach` takes the highest rung that the `$state` allows (`$ro` → `"init"`, `$frozen` → `"r"`, `$own` → `"rw"`, `$vcell` → `"r"` with mutation only through the cell), not the ladder default of Section 4.2. The ladder applies only when `$state` is also omitted.
2. `$vcell` is the **only** way to mutate an attribute inherited above `"r"`. A `$vcell` attribute crossing a routine boundary must be `Sync` or carry a `Mutex`/`$atomic`; otherwise the `Sync` diagnostic of [`../engines/memory-safety.md`](../engines/memory-safety.md) applies.
3. `$share <- "ref"` requires `$arc` / `Shared[T]` / `$frozen` and is refused on a `$own` attribute (`ERR_OOP_028`). Silent aliasing across levels does not exist: a shared attribute is always spelled `ref`, at the declaration.
4. Attribute defaults for an inherited `$vcell` are evaluated once per object, not per level; each level sees the same cell by reference when `$share <- "ref"`, and its own frozen initial value when `$share <- "copy"`.

## 2.5 `$dispatch`

| Value | Emits a vtable slot | Overridable | Cost of a call through a base reference |
| :--- | :-: | :-: | :--- |
| `"static"` (default) | no | only within the same class level (name reuse at a deeper level is `ERR_OOP_018`, not an override) | direct call, inlinable |
| `"virtual"` | yes, at the slot of the **topmost declaring class** | yes, by any level that still reaches the method | `vptr -> slot`, 1-3 ns, devirtualised when the receiver type is known |
| `"dyn"` | object-safe `$trait` vtable (fat pointer) | through the trait only | `(data, vtable)` indirect call |

The vtable layout, slot order and devirtualisation rules are those of [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 1.6 and are not restated here. A class hierarchy in which **no** member is `"virtual"` emits no header at all, so the flattened layout equals the field layout of the single base chain.

## 2.6 Monotonic narrowing

A descriptor may only be **narrowed** downward. Along the capability ladder `override → seal → const → drop` (each step grants strictly less), a child may move a member **down** but never **up**: it may reduce `$depth`, strengthen `$degrade`, reduce `$reach`, or move `$dispatch` from `virtual` to `static` once no further override exists. `flatten` is the separate demotion of Section 7 — a child may replace an inherited member's implementation with a composed one, which is a narrowing of the class relation rather than a rung of the ladder. What a child may never do:

- widen `$depth`, raise `$reach`, weaken `$degrade`, or re-introduce `virtual` on a member it has already sealed (`ERR_OOP_022`);
- override a member whose effective state at its level is `seal` or `const` (`ERR_OOP_025`) — the child may still *omit* it.

Monotonicity is what makes the impact of a base-class edit computable: the set of reachable members shrinks with depth and never grows back.

---

# 3. LEVELS OF INHERITANCE AND THE DEPTH BUDGET

## 3.1 The ladder

Every class in a hierarchy has a **level** relative to the hierarchy root:

| Level | Name | Typical content |
| :-: | :--- | :--- |
| `L0` | root | the invariant, the state, the polymorphic surface (if any) |
| `L1` | specialization | a concrete implementation of the invariant |
| `L2` | variant | a second specialization of an already specialized behaviour |
| `L3` | exception | a documented deviation; deserves a comment explaining why it is not a composition |
| `L4`..`L6` | **warning zone** | `inherit_depth` lint fires at `L4`; a hierarchy that needs this is normally a trait plus a data struct |
| `L7` | hard ceiling | the last level the compiler will build (`$idep:max <- 7`) |
| `L8+` | refused | `ERR_OOP_026` |

There are exactly three numeric rules:

1. **Budget** — `$idep:set <- n` on a class declares the deepest **absolute** level of the hierarchy that participates (`L0..Ln`), whatever the relative `$depth` of a member. Default `7`.
2. **Ceiling** — `$idep:max <- n` caps the budget for the build; `n` ∈ `0..7`. A budget above the ceiling, or a class at a level above the ceiling, is `ERR_OOP_026`.
3. **Members** — `$depth` of a member declared at level `L` satisfies `L + $depth ≤ $idep:set`; a value that would reach past the budget is `ERR_OOP_022`, because the member could never be observed there (the boundary policy of `$idep:mode` already decides that level).

## 3.2 `$idep:set` — the budget

```vetra
$cls: $name <- "Shape" {
    if $pcls {
        $idep:set <- 2;            # L0..L2 participate; L3 is the boundary
        $iht::$all;                # everything is inherited; the ladder of 4.2 applies per level
    };
    $abstract $mtd: "area"() -> f64;
}
```

With budget `2`, `L3` is the **boundary level** and `$idep:mode` decides what happens there (Section 3.4). `$idep:set` is inherited by the whole hierarchy; a child may lower it but not raise it (`ERR_OOP_022`). A budget of `2` on the root therefore means `L0..L2` participate and `L3` is the boundary; a child at `L1` that writes `$idep:set <- 2` still means "`L2` is the last level", not "two levels below me".

The default budget is `7` — bounded, not infinite. The sentence in the struct document that inheritance reaches "everything to infinite" is superseded: unbounded reach now requires the explicit, lint-warned `$idep:unbounded`.

## 3.3 `$idep:max` — the build ceiling

`$idep:max` is a property of the build, normally fixed once per package by a directive or by the root class of the hierarchy. `$idep:max` exists so that:

- static analyses (devirtualisation, `$sealed` exhaustiveness, `inherit_impact`) have a finite object to reason about;
- a generated or translated hierarchy cannot silently exceed what the tooling was designed for;
- the "warning zone" of Section 3.1 is expressible as a lint threshold rather than a document convention.

## 3.4 `$idep:mode` — what happens at the boundary

| Mode | At the boundary level (`budget + 1`) | Use when |
| :--- | :--- | :--- |
| `"refuse"` (default) | declaring the class is `ERR_OOP_026` | the budget is exact and a deeper class is a design error |
| `"seal"` | the boundary class is implicitly `$final`; its children are `ERR_OOP_026`; a member reaching the boundary is `seal`-degraded | the hierarchy is closed but must still be instantiated at the boundary |
| `"flatten"` | the hierarchy is rewritten to composition at compile time (Section 7) | a legacy or generated hierarchy is deeper than the budget and behaviour must be preserved |

`"flatten"` is opt-in per hierarchy; it is reported by `inherit_impact` and refused when the hierarchy is open across packages or observed through `$ins`/`dyn` (Sections 7.2-7.3).

## 3.5 `$idep:unbounded` — the explicit escape hatch

```vetra
$cls: $name <- "LegacyNode" {
    if $pcls {
        $idep:unbounded;           # keeps today's "infinite" reach; reported on every build
        $iht::$all;                # everything is inherited, as the legacy tree expects
    };
}
```

`$idep:unbounded` restores unbounded reach. It is legal, it is **loud**:

- `inherit_depth` fires at `error` level (not `warn`),
- `$idep:max` no longer applies to this hierarchy,
- `vetra lint inherit_impact` reports the full reachable set on every edit,
- the class is ineligible for whole-program devirtualisation of its members.

## 3.6 `$comptime` access to levels

```vetra
# the level of T in its hierarchy: 0 for the root, 1 for its child, ...
$comptime $fn: "lv_of"[T]() -> uint8 { $ret $lv_of[T](); }

# the effective $depth of member M as seen from T, and whether it is present at all
$comptime $fn: "depth_of"[T, M]() -> uint8 { $ret $depth_of[T, M](); }
$comptime $fn: "reaches"[T, M]() -> bool { $ret $depth_of[T, M]() > 0u8; }
```

`$lv_of[T]()` returns the level of `T` in its hierarchy; `$depth_of[T, M]()` returns the effective `$depth` of member `M` as seen from `T` — the row **present at** `T`, not the value written at the declaring class. Both are `$comptime`-only; calling them outside a `$comptime` context is `ERR_OOP_009` (the reflection diagnostic of [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 12.7). They exist so that generic code can be written against a level instead of hard-coding a class name.

---

# 4. INHERITANCE DEGRADATION

Degradation is the rule that a member's **capability decays as it travels down**. It has two layers: the ladder default (4.2), applied when a member has no descriptor, and the `$degrade` policy (4.3), applied at the first level past the member's `$depth`.

## 4.1 The three capabilities that decay

| Capability | Held by a normal member | Decays to | Why |
| :--- | :--- | :--- | :--- |
| **Write** rights on state (`$reach`) | `rw` | `r` → `init` → `none` | A grandchild that can still write the root's state is the hidden-mutable-state failure |
| **Override** rights on behaviour | `override` | `seal` → `const` → `drop` | A fourth-level override is coupling that nobody can review |
| **Presence** itself | present | absent from the access surface at the boundary | A dropped member costs no review surface: no name to call, no write to audit, no override to break. It does not cost fewer bytes (Section 8.2) |

Decay is **monotonic and cumulative**: a member never regains a capability it lost, and a level cannot skip a rung to grant more than the ladder allows.

## 4.2 The ladder defaults

Relative depth `d` = descendant level − declaring level. For a member with **no** descriptor:

| `d` | `$attr` reach | `$mtd` capability | Notes |
| :-: | :--- | :--- | :--- |
| 0 | `rw` | `override` | the declaring class |
| 1 | `rw` | `override` | the immediate child; the normal specialization level |
| 2 | `r` | `override` | read-only inheritance; new state is written by the declaring class or by `$init` |
| 3 | `r` | `seal` | present, callable, not overridable |
| 4 | `init` | `seal` | writable only from the declaring class's `$init` |
| 5 | `init` | `const` | read-only *and* sealed: an observable constant |
| 6 | `none` | `const` | absent from the child's write surface |
| 7 | `none` | `drop` | absent (`$idep:max` ceiling) |

```mermaid
flowchart LR
    d0["d=0 rw / override"] --> d1["d=1 rw / override"]
    d1 --> d2["d=2 r / override"]
    d2 --> d3["d=3 r / seal"]
    d3 --> d4["d=4 init / seal"]
    d4 --> d5["d=5 init / const"]
    d5 --> d6["d=6 none / const"]
    d6 --> d7["d=7 none / drop"]
```

The point of the table is that **most hierarchies need no descriptor at all**: describing depth `1` behaviour is the default, and the ladder only starts restricting where conventional OOP silently keeps granting.

The ladder and `$depth` are two different cuts, and the choice between them is the whole design vocabulary:

| You want | Write | Effect |
| :--- | :--- | :--- |
| the member available, but weaker, all the way down | no row, or only `$reach`/`$degrade` | the ladder of this table applies at each level |
| the member to stop existing below a level | `$depth <- n` | present through `d = n`, absent from `d = n+1` (`$degrade` decides what "absent" means; `drop` is the default) |
| the member to exist but read-only below a level | `$depth <- n, $degrade <- "const"` | present and readable below the boundary, never writable |
| the member to be stable but unoverridable below a level | `$depth <- n, $degrade <- "seal"` | callable, closed for further override |

So `$depth <- 1` without a `$degrade` **cuts** the member at `d = 2`; `$reach <- "r"` without a `$depth` **keeps** it everywhere and only removes write rights. Both are one line, and the difference is visible at the declaration.

## 4.3 The four `$degrade` policies

`$degrade` is applied at the **first level past** the member's `$depth`, and its effect persists downward.

| Policy | At the boundary and below | Override allowed? | Object bytes | Read via `$cslf` | Use when |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `"drop"` (default) | member does not exist | no | unchanged; the bytes are the parent's, still initialised and dropped (Section 8.2) | access is `ERR_OOP_023` | the member is an implementation detail of the subtree above |
| `"seal"` | exists, callable, not overridable | no (`ERR_OOP_025`) | unchanged | yes | the behaviour is stable and must stay observable |
| `"const"` | exists, read-only: no setter, no mutating call, `$state` forced to `"$ro"` for attributes | no | unchanged, never written below the boundary | yes | state that a deeper class may read but never change |
| `"flatten"` | demoted to a composition member + free function (Section 7) | no | moved into the embedded struct | through the generated accessor | the hierarchy is being dismantled gradually |

```vetra
$cls: ($name <- "Ledger"; $parent <- "Account") {
    if $chcls {
        # rows here are counted from THIS class: the parent's balance is readable from L1 down,
        # and stays read-only for one further level; `audit` is not inherited by L2 at all
        $iht:$attr { balance -> $depth <- 1, $reach <- "r", $degrade <- "const", $state <- "$ro"; };
        $iht:$mtd  { audit   -> $depth <- 0, $degrade <- "drop" };
    };
}
```

## 4.4 Interaction with the sigil rules

The `$_` / `_$` sigils of [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) are **absolute** and win over any descriptor:

| Member | Descriptor says | Effective |
| :--- | :--- | :--- |
| `$_m` | `$depth <- 7` | not inherited (`E0809`); a descriptor cannot re-enable it |
| `m_$` | `$depth <- 7` | inherited per the matrix, not object-callable (`E0810`); `$reach` is irrelevant |
| `_m` | no row | not in `$iht::$all`; a row in `$iht` may include it explicitly, still subject to `$depth` |
| `m` | `$depth <- 0` | not inherited at all |

Order of evaluation: sigil rules first, then `$iht` selection, then `$depth`, then `$degrade`, then `$reach`/`$state`.

## 4.5 Degradation is visible to `$comptime` and to the lint

- `$methods_of[T]()` and `$fields_of[T]()` return only the members **present** at `T`; a `drop`-degraded member is not in the list.
- `MethodInfo.is_final` is `true` for a `seal`-degraded method; `FieldInfo.is_mutable` is `false` for `r` / `init` / `none` reach.
- `inherit_impact` prints the degradation table of the affected members, so a reviewer sees *both* the closer boundary and the sharper decay before the edit is applied.

## 4.6 Why this answers the fragility complaint

Joe Armstrong's banana/gorilla objection is precise: the problem is not reuse, it is **indiscriminate** reuse. Here:

- the banana (the method) reaches exactly the levels declared for it;
- the gorilla (the state) reaches exactly the levels whose `$reach` allows it, and those levels cannot write it unless `rw` was granted;
- the jungle (the rest of the hierarchy) is never carried along, because the budget ends at a level the compiler enforces and the boundary policy is explicit.

---

# 5. COMPOSITION-FIRST FORMS

Composition is not the fallback for failure; it is the **default** and it is shorter to write. The five forms below cover the cases that classical OOP expresses with inheritance, interfaces and factories.

## 5.1 `$compose` — data composition

```vetra
$struct: HeaderInfo { int32 packet_id; str protocol; }
$struct: PayloadData { Arr[int8:1024] buffer; int32 length; }

$cls: NetworkPacket {
    $compose: [HeaderInfo, PayloadData];
    $mtd: $init(id: int32, proto: str, buf: Arr[int8:1024]) {
        $cslf.header_info <- HeaderInfo(packet_id <- id, protocol <- proto);
        $cslf.payload_data <- PayloadData(buffer <- buf, length <- 1024);
    }
    $mtd: "verify"() -> bool { $ret checksum($cslf.payload_data.buffer) == 0xABCD; }
}
```

Rules:

1. Each listed `$struct` becomes one attribute of the class, named by the `snake_case` form of the full struct name (`HeaderInfo` → `header_info`); an explicit name is given as `$compose: [HeaderInfo <- "hdr"]`. There is no suffix stripping: the attribute name is always derivable from the type name by one mechanical rule, so a reader never has to guess.
2. The composed struct's `$pub` fields are **promoted** into the class's name space, so `$cslf.bloom_k` reaches `$cslf.consistent_hash_data.bloom_k`. Promotion is what makes the existing std/loom spelling (`$cls: ConsistentHashRing { $compose: [ConsistentHashData]; }` used as `$cslf.bloom_bits`, [`../std/loom/std-loom-sysdgn-components-and-builders-library.md`](../std/loom/std-loom-sysdgn-components-and-builders-library.md)) keep its meaning. A promoted field is a shorthand, not a second storage location: it has the same offset, the same `$state`/`$reach`, and the same address as the embedded value. Non-`$pub` fields are **not** promoted and are reached only through the attribute.
3. A composed member is a **value**, initialised in declaration order, dropped in reverse order; it has no vtable, no header, and no implicit upcast. Its `$impl` methods are promoted the same way as its `$pub` fields, `static`-dispatched; a behaviour that must be selected at run time stays a trait (5.3). Promotion never overrides a method the class declares itself: the class's own method wins, and a promoted method is reached through the attribute.
4. A promoted name that collides with another promoted name or with a member of the class is `ERR_OOP_018` — the same duplicate-name diagnostic as for inherited members, with no shadowing.
5. The composed `$struct` may itself be composed or may be a plain record; recursion through `$own` is allowed, recursion by value is refused (infinite size).
6. Composition never creates a subtype relation: `NetworkPacket` is not a `HeaderInfo`, an `$ins` test between them is a compile error, and there is no `dyn` upcast. This is the property that makes composition safe to use in place of a hierarchy.
7. Two composed structs that promote the same field name are refused (`ERR_OOP_018`) rather than silently resolved by order; give one of them an explicit attribute name and reach it qualified.

## 5.2 `$delegate` — behaviour reuse without a hierarchy

```vetra
$cls: RetryingClient {
    $compose: [HttpTransport];
    $delegate: http_transport -> $mtd: "get", "post";     # forwards, no wrapper body
    $mtd: "fetch"(str url) -> Result[Bytes, HttpError] {
        $var: Result[Bytes, HttpError] r <- Err(HttpError.Timeout);
        for (attempt in 0..3) {
            r <- $cslf.get(url);
            if r.is_ok() { $ret r; }
        }
        $ret r;
    }
}
```

`$delegate: <member> -> $mtd: "a", "b"` generates a forwarding method on the class for each listed method of the **composed struct** named `<member>`, with the same signature as the struct's `$impl` method. It is the explicit form of the promotion in 5.1 rule 3: use it when only a subset should be exposed, when the composed type's methods are not `$pub`, or when the attribute has an explicit name and the call site should read `$cslf.get(url)` rather than `$cslf.http_transport.get(url)`. The generated method is `static`-dispatched, has no vtable slot, and appears in `$methods_of[T]()` with `is_virtual = false`. A name that the composed type does not provide is `ERR_OOP_029`. Delegation is **explicit**: a forwarding method is always visible in the class's member list, so a reader always sees where a call goes.

## 5.3 `$trait` + `$impl` — vertical reuse without state inheritance

A `$trait` carries behaviour and contracts; a `$impl` attaches it to a `$struct` or a `$cls`. Supertraits (`$trait: B: A`), default methods, associated types and blanket impls are defined in [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10.3 and are not repeated here. The inheritance-relevant rule:

> **A trait is the correct place for behaviour shared by unrelated types; a `$cls` parent is the correct place for state plus behaviour shared by types that are genuinely the same thing.** If a proposed parent contributes no state, it is a trait.

`$impl` blocks on a `$struct` participate in the same member descriptor model: a trait method that reaches deeper than its contract allows is `ERR_OOP_025`, and an `$impl` body's `$cslf` access is classified read-only or mutating exactly as a class method's is (struct document Section 2.5 and 4.5).

## 5.4 `$mix_fields` / `$mix_methods` — structural mixins

A class decorator may inject fields and methods at `$comptime` through `$mix_fields` / `$mix_methods` ([`../std/core/std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md): `$before`, `$after`, `$around`, `$on_error`, `$finally`, `$mix_fields`, `$mix_methods`, `$wrap_container`, `$on_transition`, `$on_stage`). A generated member is an ordinary member of the class: it takes part in `$iht`, has a `$depth`, and is reported by `inherit_impact`. A mixin collision with an existing member is `E_DEC_MIXIN_COLLISION` and is never resolved by shadowing.

Mixins are the sanctioned replacement for Python-style multiple inheritance: no state is inherited from two places, because the injected fields are declared once and then treated as ordinary members.

## 5.5 Free functions over `$struct` values

```vetra
$struct: Shape { f64 cx; f64 cy; f64 r; }
$fn: "area"(const &Shape s) -> f64 { $ret 3.141592653589793 * s.r * s.r; }
$fn: "scale"(Shape s, f64 k) -> Shape { $ret Shape(cx <- s.cx * k, cy <- s.cy * k, r <- s.r * k); }
```

A function that takes a struct (by value, `&`, or `&mut`) replaces an "operation" that classical OOP would have to place on a class. It has no vtable cost, is trivially testable, is generic over `[T: Trait]` where needed, and keeps data and behaviour visibly separate — the Go/Rust/TypeScript split the issue names. `$impl: Shape { ... }` is the same thing written in method-call form when the call-site reads better.

## 5.6 Choosing between the forms

| Need | Form |
| :--- | :--- |
| A record with no invariant and no polymorphism | `$struct` + free `$fn` / `$impl` |
| A value that must be type-safe against another value with the same representation | `$newtype: Name = u32` ([`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md)) |
| Behaviour shared by unrelated types | `$trait` + `$impl` |
| Data plus behaviour that belongs together, one implementation | `$cls` with `$compose` members |
| Data plus behaviour, and a caller that must select an implementation it cannot name | `$trait` + `dyn Trait`, or `$cls` with `$dispatch <- "virtual"` |
| A family of types that are the same thing and share state + behaviour | `$cls` inheritance, with the descriptor of Section 2 |
| A hot loop over many homogeneous values | `$struct` in `Arr[T:N]` / `$list[T]`; no `$cls` (Section 8) |

---

# 6. WHEN A `$cls` IS WARRANTED AT ALL

The **abstraction gate**. A `$cls` hierarchy is admitted only when all three are true *at the time of declaration*:

1. **Invariant** — the class protects an invariant that spans two or more attributes, and that invariant has a name (documented in its docstring). A class that only groups fields is a `$struct`.
2. **Two implementations, now** — at least two concrete implementors of the polymorphic surface exist, or a `$sealed ... $permits [A, B]` list names at least two variants and a `match` site. "We will need it later" does not count.
3. **Polymorphic call site** — some caller genuinely cannot know the concrete type (it receives an `$ins`, a `&dyn Trait`, or a value whose variant is chosen at run time). If every call site names the concrete type, `static` dispatch on one class, or a free function, is correct.

Failing (1) is `inherit_prefer_composition`; failing (2) is `inherit_premature_abstract`; failing (3) is a `$dispatch <- "virtual"` that `vetra lint` reports as devirtualisable (`inherit_devirtualizable`).

The gate applies to the **parent** that opens a hierarchy, not to the `$cls` form itself: a `$cls` with `$compose` members and no children is just an object with behaviour and is always legal.

```vetra
# admitted: invariant, two implementors now, one polymorphic call site
$struct: Circle { f64 r; }
$struct: Rect   { f64 w; f64 h; }

$trait: Shape { $fn: "area"() -> f64; }        # behaviour shared by unrelated data types
$impl: Shape for Circle { $fn: "area"() -> f64 { $ret 3.141592653589793 * $cslf.r * $cslf.r; } }
$impl: Shape for Rect   { $fn: "area"() -> f64 { $ret $cslf.w * $cslf.h; } }

$fn: "total_area"(shapes: &[&dyn Shape]) -> f64 {       # the polymorphic call site
    $var: f64 sum <- 0.0;
    for (s in shapes) { sum <- sum + s.area(); }
    $ret sum;
}

# not admitted as a hierarchy: no shared state, no invariant, no unknown-type call site
$struct: ConfigDoc { str path; }
$fn: "config_doc_size"(const &ConfigDoc d) -> u64 { $ret u64(d.path.len()); }
```

The second example is the common case, and it costs no class, no descriptor and no vtable.

The gate is a **design rule with a lint**, not a compiler restriction: a hierarchy that fails it still compiles, because the owner may have context the lint cannot see. What the lint buys is that the decision is made once, visibly, instead of being inherited by accident.

---

# 7. THE FLATTEN FALLBACK: COMPILE-TIME DEMOTION TO COMPOSITION

`$idep:mode <- "flatten"` is the only automatic transform in this document. It exists so that a hierarchy that has outgrown its budget (typically a translated or generated tree) can be **kept working** while it is dismantled, without silently granting the deeper reaches that caused the problem.

## 7.1 What the transform emits

For every class `C` at level `budget + 1` and deeper (the whole subtree, not only its first level):

1. `C` becomes a `$struct` whose first field is the parent's state as an embedded value (`parent: B`), followed by `C`'s own fields. The new struct keeps the original's `@repr`/`@align` and `$drop`, so field offsets above the boundary are unchanged: the flatten is a layout-preserving restructure, and the C layout can be asserted against a golden `sizeof`. In `compl` the prefix is not copied as loose fields but becomes exactly that `parent` field at offset 0: `$sizeof(C)` and every own-field `offset_of` are the same before and after, and `C.parent` names the embedded parent, which `$keys`/`$dtypes` list first.
2. Every method of `C` keeps its call spelling and resolves to the parent's existing mangled function where the implementation is inherited, and to `C`'s own function where it overrides. The parent's function is already the correct callee: its receiver is `&B`, and a `C` address at offset 0 *is* a `B`, so no thunk and no duplicate symbol is emitted. An inherited attribute resolves through the embedded chain to the same absolute offset, so `c.x` still reads the byte it read before the cut.
3. A member that was `$dispatch <- "virtual"` **inside** the flattened subtree becomes a function-pointer field of type `$fn(Args) -> R` (or a small dispatch struct when there is more than one virtual member), spelled `_vh_<name>`, so the behaviour is preserved without a class relation. The hook is a deliberate field the owner can retarget; it is not a hidden vtable, and it is only reachable because the boundary traversal is refused.
4. Construction initialises the embedded `parent` first, then the own fields, matching the lifecycle order of the struct document Section 4.4b. `$drop` drops own fields in reverse order, then the embedded parent, which is the same order the class used. `$super.$init(...)` is rewritten to the same operation on the embedded value at offset 0.

## 7.2 What does not survive

| Pre-transform | Post-transform |
| :--- | :--- |
| `$ins` class-reference subtype test (`$ins Base`) across the boundary | no relation; the test is `ERR_OOP_027` **before** flattening is attempted |
| `dyn Trait` upcast of `C` to a trait implemented by `B` | not preserved; `ERR_OOP_027` |
| `$super.$init(...)` call in `C` | rewritten to the same call on the embedded `parent` value at offset 0; it still runs before the own fields |
| `$sealed $cls: Codec $permits [C]` listing `C` under a sealed parent | `ERR_OOP_027`: a sealed family cannot be flattened |
| `$abstract` / `$virtual` declared inside a flattened subtree, observed from outside | `ERR_OOP_027`: the subtree starts its own hierarchy, so an outside observer has no relation to dispatch through |

Because these are refused *before* the rewrite, `flatten` never changes the meaning of a program that observes the hierarchy from outside. It is a local restructure, not a semantic gadget.

## 7.3 Report and opt-in

- `flatten` is never the default (`$idep:mode <- "refuse"` is).
- `vetra lint inherit_impact` prints, for each flattened class, the original level, the new composed field, and the generated function names; the transform is recorded in the build log.
- The rewrite is per hierarchy and per `$pkg`: `$sealed` hierarchies across packages, or any hierarchy exposing `$ins` values to another package, refuse flattening (`ERR_OOP_027`).

## 7.4 The intended use

Architecturally, `flatten` is a **migration tool**, not a target state. A codebase that lives with `$idep:mode <- "flatten"` is one whose deep tree is being replaced by `$compose` + free functions (Section 11.1); the lint reports that state on every build so it cannot become permanent by accident.

---

# 8. LAYOUT, DISPATCH AND THE COST OF DEPTH

## 8.1 The header is conditional

A class without any `$dispatch <- "virtual"` member and without a `dyn`-used trait has **no header**: `size = layout(fields)`, and inheritance adds the parent's fields as a contiguous prefix. Depth therefore costs nothing at run time until a virtual member exists; the layout rules (field order, `@repr`, `@align`) are those of the struct document Section 2.4 and [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 1.6.

## 8.2 Degradation is an access rule, not a layout rule

A child object **is** its parent, so its layout contains the parent's state no matter what any descriptor says. `$depth` and `$reach` change what a level may *name* and *write*; they do not shrink the object, and they cannot: a `&Base` view of a `Derived` must find every base field at the offset its declaring class fixed ([`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 1.6). What degradation does save is **dispatch** and **write traffic**, not bytes.

| Effective state | Bytes in a child object | Write traffic below the declaring class | vtable slot |
| :--- | :--- | :--- | :--- |
| `rw` | present (parent's layout) | normal | none unless `virtual` |
| `r` | present | none | unchanged |
| `init` | present | one write, from the declaring class's `$init` | unchanged |
| `none` | present | none | unchanged |
| `drop` | present (parent's layout) | none, and no name to write through | no override; the slot stays if an ancestor declared it `virtual` |

So the locality answer is **not** deeper degradation — it is to stop using a class hierarchy for hot data at all: `$struct` values in `Arr[T:N]` / `$list[T]` (8.3) are the contiguous representation, and a class whose members are all `static`-dispatched costs no header and no vtable (8.1). Degradation's real contribution to the five complaints is structural (bounded reach, auditable overrides), while the performance contribution is the *absence* of a vtable plus the layout freedom of composition.

## 8.3 Hot data: `$struct` in contiguous containers

```vetra
@repr(C) $struct: Particle { f64 x; f64 y; f64 vx; f64 vy; }

# array-of-structs: one cache-line-friendly record per element
$var: Arr[Particle:65536] world <- ...;

# struct-of-arrays: one column per field, for a pass that touches one field
$var: Arr[f64:65536] px <- ...;
$var: Arr[f64:65536] py <- ...;
```

- Use `Arr[T:N]` / `$list[T]` of a `$struct` for entity-style iteration; the compiler can vectorise a `for` over it.
- Use the SoA split when a pass reads one or two fields of many elements.
- `@repr(soa)` is the declarative spelling of the split layout (implemented): a `$struct` so marked keeps its AoS value -- `sizeof(P)` and every field offset unchanged -- and changes only the layout of an array of it.
- `$cls` values are for the object that *has* identity and behaviour; they are not the element type of an inner loop over millions of items.

**`@repr(soa)` rules.** On `@repr(soa) $struct: P`, `Arr[P:N]` is partitioned into one contiguous block per field: the column of field `k` starts at `sum_{j < k} sizeof(field_j) * N` and has type `Arr[FieldType:N]`, so `a.x` is a zero-copy array view of that column (`a.x[i]`, `a.x.$len`). `$sizeof(Arr[P:N])` stays `N * sizeof(P)`, which is what keeps globals, `memcpy` and the VBF aggregate rows honest.

- The attribute is accepted only on a `$struct`, and refused on a `$cls`, a `$enum`, a generic struct, and together with `packed`, `C` or `@align` (the column blocks would no longer tile). It is also refused on a struct with internal padding, because `sum(sizeof(field))` must equal `sizeof(P)` for `N` rows to fill the array exactly.
- `a[i]` gathers the columns at `i` into a fresh value of `P`; `a[i] <- p` scatters it back field by field; `for (p in a)` gathers per iteration. The gathered value is an ordinary `P`, so its fields can be read, copied and passed.
- `a[i].x <- v` is refused (a field of a gathered copy is not a place in the array); write the column instead: `a.x[i] <- v`.

## 8.4 Dispatch cost table

| Call | Cost | Condition |
| :--- | :--- | :--- |
| `static` member on a concrete value | direct, inlinable | default |
| `virtual` through a base reference | `vptr -> slot`, 1-3 ns | the member is declared `virtual` and overridden |
| `dyn Trait` through a fat pointer | `(data, vtable)` indirect, 1-3 ns | object-safe trait |
| `$sealed` family `match` | tag compare / jump table, ~1 ns | closed variant set |
| free function over a `$struct` | direct, fully inlinable | always |

The default `static` means the common case of "a class with methods that nobody overrides" pays **zero** dispatch cost, which is the answer to the performance half of the complaint; virtuality is an explicit, reviewable decision per member.

---

# 9. DIAGNOSTICS AND LINTS

The symbolic ids below extend the `ERR_OOP_*` series of [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 12.7. Unlike the earlier `ERR_OOP_001`..`ERR_OOP_021`, the numeric `E####` allocation inside the `E1000` band below is already made (`E11218`..`E11226`).

| Id | Condition | Fix-it |
| :--- | :--- | :--- |
| `ERR_OOP_022` | `$depth` would reach past the budget (`level + $depth > $idep:set`), or a child descriptor widens a parent's | reduce the depth / keep the parent's value |
| `ERR_OOP_023` | a member reached past a `drop` boundary (read, call, inherit or override) | move the use above the boundary, or change `$degrade` to `seal`/`const` |
| `ERR_OOP_024` | write through a `$reach` rung that grants `r` / `init` / `none` | declare `$vcell` and mutate through it, or move the write to the declaring `$init` |
| `ERR_OOP_025` | override or trait implementation of a `seal` / `const` degraded member | drop the override, or widen `$depth` at the declaring class |
| `ERR_OOP_026` | class level above `$idep:max`, or a declaration past a `refuse` / `seal` boundary | restructure with `$compose`, raise the budget deliberately, or use `$idep:unbounded` |
| `ERR_OOP_027` | `flatten` requested but impossible (open hierarchy, `$ins`/`dyn` across the boundary, sealed family, virtual member observed outside) | keep `refuse`/`seal`; flatten by hand (Section 11.1) |
| `ERR_OOP_028` | contradictory `$state` / `$share` / `$reach` combination | see the matrix of Section 2.4 |
| `ERR_OOP_029` | descriptor error: unknown member, parameter applied to the wrong kind, non-object-safe `dyn`, `$idep`/`$iht` outside `if $pcls` / `if $chcls`, or a seal/seal-style parameter that contradicts the member's role | correct the spelling or remove the parameter |
| `ERR_OOP_030` | a bodyless (`$abstract` / `$decl`-without-`$do`) method was reached by a call whose receiver is not a concrete override — trap at run time, since the build cannot always prove the slot is filled | give the class a concrete override, or make the call site's type concrete |

All nine ids are allocated in the compiler as `E11218`..`E11226` (`ERR_OOP_022`..`ERR_OOP_030`), so the `E####` band no longer waits on the type-checker owner; the `inherit_*` lints are `E12477`..`E12483`. `ERR_OOP_030`'s guard is emitted as a trap body, so a build that cannot prove the slot is filled still fails loudly instead of running random code.

Lints (`vetra lint` / `compl --warn=...`, on by default):

| Lint | Severity | Fires on |
| :--- | :-- | :--- |
| `inherit_impact` | `note` on edit | every member whose effective reach or capability changes because a base class changed, printed as the degradation table of Section 4.5 |
| `inherit_depth` | `warn` at `L4`, `error` with `$idep:unbounded` | a class at level `>= 4`, or an unbounded hierarchy |
| `inherit_mutable_attr` | `warn` | an inherited mutable attribute without an explicit `$state` / `$share` |
| `inherit_premature_abstract` | `warn` | `$abstract $method` with fewer than two concrete implementors and no `$sealed ... $permits` |
| `inherit_prefer_composition` | `warn` | a parent that contributes no state and whose members are all `static`-dispatch-only: it is a trait |
| `inherit_devirtualizable` | `note` | a `virtual` member with no override in the closed hierarchy |
| `inherit_unbounded` | `error` (not silenceable) | a hierarchy that states `$idep:unbounded` |

The four warnings are silenced with `compl --warn=no-inherit` (they are **on by default**); the notes and the `inherit_unbounded` error stay loud, since an unbounded hierarchy is the one thing the document exists to prevent.

---

# 10. CROSS-LANGUAGE COMPARISON

| Concern | Vetra | C++ | Java | Python | Rust | Go |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Reuse of implementation | `$cls` parent, bounded by `$idep:set` | `public`/`protected` inheritance, unbounded | `extends`, unbounded | class inheritance, MRO | none (traits + composition) | struct embedding |
| Reuse of contract | `$trait` + `$impl` | pure virtual / concepts | `interface` | `Protocol` / `ABC` | trait | interface (duck-typed) |
| Depth limit | `$idep:max <- 7` | none | none | none | n/a | none |
| Per-member reach | `$depth` | none (`protected` is all-or-nothing) | `protected`/package | name mangling only | n/a | none |
| Per-level decay | `$degrade`, `$reach` | none | none | none | n/a | none |
| Prevent extension | `$final $cls`, `$idep:mode <- "seal"` | `final` | `final` | none | n/a | none |
| Closed family | `$sealed ... $permits` | none | `sealed ... permits` | none | n/a | none |
| State mutability discipline | `$state` | `const` member, `mutable` | `final` field | convention | `mut` binding, `Cell` | convention |
| Data/behaviour split | `$struct` + `$fn` / `$impl` | `struct` + free functions (C-style) | none (everything in a class) | dataclass + functions | `struct` + `impl` | `struct` + funcs |
| Composition of records | `$compose` | member by value | composition by reference | `dataclass` field | field by value | embedded struct |
| Behaviour forwarding | `$delegate` | manual forwarders | manual delegates | `__getattr__` | manual / `Deref` | embedding promotion |
| Hot-data layout | `Arr[T:N]`, SoA split, `@repr(C)` | `std::vector`, SoA by hand | arrays of objects | lists of objects | `Vec<T>`, SoA crates | slices of structs |
| Object header | only when polymorphic | vptr on any virtual class | object header always | dict + type pointer | n/a | interface itab |
| Migration path | `$idep:mode <- "flatten"` (bounded, reported) | manual | manual | manual | n/a | n/a |

Two rows are the essence: **depth is finite and per member** (no mainstream OOP language expresses this), and **composition is spelled shorter than inheritance** (only Rust and Go approach this, and neither has the bounded-ladder diagnostics).

---

# 11. MIGRATION RECIPES, EDGE CASES, TESTING, CROSS-LINKS

## 11.1 Recipe: deep tree → composition

```vetra
# 1. BEFORE: four levels, each adding state and one behaviour
$cls: "Node"      { $attr: id: uint64; }
$cls: "HttpNode"  ($parent <- "Node")   { $attr: port: uint16; }
$cls: "TlsNode"   ($parent <- "HttpNode") { $attr: cert: Cert; }
$cls: "MtlsNode"  ($parent <- "TlsNode")  { $attr: client_ca: Cert; }

# 2. STEP 1: measure. inherit_impact prints the depth table; L3 exceeds the budget.
$idep:set <- 2;                        # the third level is the signal, not the error

# 3. STEP 2: split state into a record and behaviour into functions
$struct: NodeId    { uint64 id; }
$struct: Endpoint  { NodeId node; uint16 port; }
$struct: TlsConfig { Cert cert; Option[Cert] client_ca; }

# 4. STEP 3: the invariant lives in one place, checked at construction
$cls: ListenSocket {
    $compose: [Endpoint, TlsConfig];
    $mtd: $init(id: uint64, port: uint16, tls: TlsConfig) -> Result[Self, ConfigError] { ... }
    $mtd: "handshake"() -> Result[Session, TlsError] { ... }
}

# 5. STEP 4: polymorphism, only where a caller cannot name the type
$trait: Transport { $fn: "send"(payload: &[uint8]) -> Result[usize, IoError]; }
$impl: Transport for ListenSocket { ... }
```

The rewrite is mechanical: state becomes `$struct` members (`$compose`), each overridden method becomes a free function or an `$impl` method, and the one place that needs polymorphism becomes a `$trait`. Nothing in the outer call sites changes if they used `$trait`-typed values; if they used `$ins` subtype tests, those tests become an explicit `$enum` tag or a sealed trait.

## 11.2 Recipe: mixin-heavy class → trait + `$mix_methods`

Replace a "mixin" parent that only injects methods with `$mix_methods` on a decorator; replace a mixin parent that injects fields with `$compose` of a `$struct`. No class in the file needs a `$parent`.

## 11.3 Recipe: legacy generated hierarchy

1. Set `$idep:mode <- "seal"` first (no layout change; it stops further growth).
2. Add `inherit_impact` to CI and record the current reachable set as a baseline.
3. Migrate leaves to `$compose` + free functions, top-down.
4. Only if step 3 is impossible in one release, set `$idep:mode <- "flatten"` for the specific hierarchy and treat the build log as a to-do list.

## 11.4 Edge cases

| Situation | Defined outcome |
| :--- | :--- |
| `$depth` exactly equal to the remaining budget | the member is present through the last level; `$degrade` applies at `budget + 1`, which is refused by `refuse`/`seal` modes and flattened by `flatten` |
| `$degrade <- "seal"` on an `$abstract` method | `ERR_OOP_029`: an abstract method must be implemented, so it cannot be sealed before its first implementation |
| `$degrade <- "const"` on an attribute already `$vcell` | legal: the cell is readable below the boundary but its mutating API is not exported; `$share <- "ref"` is still required |
| A stored member past a `drop` boundary | the member still occupies its parent's bytes and is still initialised and dropped, but has no name at that level; a `drop` boundary is an **access** boundary, never a layout change (Section 8.2) |
| A child that omits a `drop`-degraded member from its own `$iht` | legal and redundant; omission never re-enables |
| A base class with several children (several branches) | the level of a class is counted from the hierarchy root down its own `$parent` chain, so two branches at the same depth are at the same level; `$idep:set` is one budget for the whole hierarchy, and a branch cannot carry a different one. Cyclic `$parent` chains are `ERR_OOP_016` |
| A trait implemented at two levels of one hierarchy | legal; the impl at the deeper level wins only for values of that level, and the descriptor of the trait method's contract still applies |
| `$super.$init(...)` at a `seal` boundary | legal: construction of the boundary class still runs the parent `$init`; the seal forbids *overrides*, not construction |
| `flatten` inside a generic class | refused (`ERR_OOP_027`): a generic instantiation has no single layout to preserve |
| `@repr(soa)` on a generic struct | refused (`E_UNSUPPORTED`): the column split and its padding are per instance, so the attribute must be declared on the concrete struct |
| `@repr(soa)` on a struct with internal padding | refused: the columns must tile the value exactly (`sum(sizeof(field)) == sizeof(P)`), otherwise `N` rows would not fill `N * sizeof(P)` |
| `$idep:unbounded` plus `$sealed $permits` | allowed, but `inherit_depth` reports `error`; a sealed family should be finite |
| Removing a member that a `const`-degraded descendant reads | compile error at every reading site: degradation never hides a use site |

## 11.5 Testing

```vetra
$test: "descriptor_boundary_is_enforced" {
    # L3 access of a member with $depth <- 1, $degrade <- "drop" must not compile
    # (negative test compiled by the diagnostic harness)
    assert_diag("ERR_OOP_023");
}

$test: "reach_degrades_monotonically" {
    $comptime { assert(!$reaches[L3, "balance"]()); assert($reaches[L1, "balance"]()); }
}

$test: "seal_at_boundary_blocks_override" { assert_diag("ERR_OOP_025"); }

$test: "flatten_preserves_field_offsets" {
    # the embedded parent is the first field, and the flattened struct keeps the class's @repr
    assert_eq(offset_of(C, parent), 0u64);
    assert_eq(align_of[C](), align_of[C_before]());
}

$bench: "dispatch_cost_by_depth"(iterations: 1000, warmup: 50) {
    # a static member at L3 must lower to a direct (inlinable) call, a virtual one to one load
    # through the vptr; the ratio is the regression signal, not an absolute threshold
}
```

Where the implementation lives (all under `tests/vetrac/compl/lang/`, run by `tests/vetrac/compl/run_tests.sh`):

| Form | Test | Kind |
| :--- | :--- | :--- |
| `$compose` (embedded fields, `-> "alias"`, `$pub` / `$impl` promotion) | `cls_compose.vtra` | positive, asserts exit code 0 |
| `$delegate` static forwarding | `cls_delegate.vtra` | positive |
| `$sealed`, `$permits`, `$abstract` overrides | `cls_sealed_permits.vtra` | positive |
| `$lv_of`, `$depth_of`, `$reaches` | `cls_comptime_ladder.vtra` | positive |
| polymorphic objects in arrays, literals and globals | `cls_poly_array_global.vtra` | positive |
| inherited `$init` through three levels | `cls_inherited_init.vtra` | positive |
| the run-time reach guard on a mutable receiver | `cls_runtime_guard.vtra` | positive |
| `ERR_OOP_022` descriptor widening / budget raising | `err_oop_022_widen.vtra`, `err_oop_022_budget.vtra` | negative (`*.err`) |
| `ERR_OOP_023` access past a `drop` boundary | `err_oop_023_drop.vtra` | negative |
| `ERR_OOP_024` write through a read-only rung | `err_oop_024_reach.vtra` | negative |
| `ERR_OOP_025` override of a sealed member / of a `$final` one | `err_oop_025_sealed_member.vtra`, `err_oop_025_final_override.vtra` | negative |
| `ERR_OOP_026` unpermitted / `$final` subclass | `err_oop_026_sealed_permits.vtra`, `err_oop_026_final_class.vtra` | negative |
| `ERR_OOP_027` the refusals of §7.2 across a flatten boundary | `err_oop_027_flatten.vtra`, `err_oop_027_flatten_dyn.vtra`, `err_oop_027_flatten_abstract.vtra` | negative |
| `ERR_OOP_028` contradictory `$state` / `$reach` | `err_oop_028_state_reach.vtra` | negative |
| `ERR_OOP_029` parameter on the wrong kind | `err_oop_029_bad_param.vtra` | negative |
| `ERR_OOP_030` a bodyless method reached by a call | `err_oop_030_abstract_call.vtra` | run-time trap (exit `101`) |

A negative case is `name.vtra` with the diagnostic substring in `name.err`; a positive case is `name.vtra` with the expected exit code in `name.rc`. The VBF side (`CLAS`, `VTBL`, `COMP`, TYPS tag `0x0F`, the 64-bit `MOD` rows, and the struct layout code `4` of `@repr(soa)`) is checked independently by `tests/vetrac/compl/dcvbf_check.py`, and `tree_check.py` re-reads the source tree the compiler emits.

## 11.6 Cross-links

- Class declaration, `$iht`/`$idep` block syntax, lifecycle order, visibility sigils: [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Sections 2.5, 4.1, 4.4, 4.5.
- Object layout, dispatch kinds, `vtable[-1]`, `ERR_OOP_*` series, traits in depth: [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Sections 1.4-1.6, 10.3, 12.7.
- Anti-dunder sigils (`$_`, `_$`, `$_m_$`): [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- Borrow checker and `Sync` for `$vcell` across routines: [`../engines/memory-safety.md`](../engines/memory-safety.md).
- Mixins and decorators: [`../std/core/std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md).
- Generics, `$sealed`-style closed families, `$newtype`: [`../std/core/std-generic-programming-library.md`](../std/core/std-generic-programming-library.md).
- Keyword registry: [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md).
- Diagnostics registry and bands: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md).

---

# 12. PENDING CONVENTIONS AND OPEN QUESTIONS

Every form in this table is built and has a test.

| Mark | Form | State |
| :--- | :--- | :--- |
| `R3-INH-01` | `$depth`, `$degrade`, `$reach`, `$state`, `$share`, `$dispatch` parameter spellings and the `member -> params` row grammar | **implemented**: the rows are parsed into the 128-byte descriptor record and enforced (`ERR_OOP_022..029`); covered by `cls_comptime_ladder`, `cls_runtime_guard`, `err_oop_022_*`, `err_oop_024_reach`, `err_oop_028_state_reach`, `err_oop_029_bad_param` |
| `R3-INH-02` | `$idep:max`, `$idep:mode`, `$idep:unbounded` | **implemented**: `max` caps the class level, `mode <- "refuse"`/`"seal"` refuses a declaration past the boundary (`ERR_OOP_026`), `unbounded` clears the cap and raises `inherit_depth`; `mode <- "flatten"` is the rewrite of `R3-INH-03`. Covered by `err_oop_022_budget`, `cls_flatten_layout` |
| `R3-INH-03` | the `flatten` rewrite (embedded parent struct, routed inherited members and methods, `$super` on the embedded value, `_vh_` dispatch hook fields) | **implemented**: a class at `budget + 1` and deeper carries `parent` at offset 0 with the layout byte-identical, `cls_derives`/`cls_root`/`cls_is_poly` stop at the boundary, `$super` and `$super.$init` route through offset 0, a `$virtual` member in the subtree gets its `_vh_<name>` field, and `$ins`/`dyn`/`$sealed`/`$abstract` across the boundary refuse with `ERR_OOP_027`; `inherit_impact` reports the cut. Covered by `cls_flatten_layout`, `cls_flatten_parent_field`, `cls_flatten_super`, `cls_flatten_hook`, `err_oop_027_flatten`, `err_oop_027_flatten_dyn`, `err_oop_027_flatten_abstract` |
| `R3-INH-04` | `$compose` (member naming rule, `-> "alias"` form, `$pub`-field and `$impl`-method promotion), `$delegate` | **implemented**: embedded fields, alias rows, `$pub` field and `$impl` method promotion, collision checks, and `$delegate` static forwarding; covered by `cls_compose`, `cls_delegate` |
| `R3-INH-05` | `$lv_of[T]()`, `$depth_of[T, M]()`, `$reaches[T, M]()` `$comptime` intrinsics | **implemented**, together with drop-aware `$methods_of` / `$fields_of`; covered by `cls_comptime_ladder` |
| `R3-INH-06` | `@repr(soa)` | **implemented**: accepted on a `$struct` (refused on `$cls`, `$enum`, a generic struct and with `packed`/`C`/`@align`, and on a struct with internal padding), column views `a.x[i]` at `sum_{j<k} sizeof(field_j) * N`, gather `a[i]`, scatter `a[i] <- p`, iteration `for (p in a)`, and the `a[i].x <- v` refusal with the `a.x[i] <- v` fix-it; the VBF struct entry carries layout 4. Covered by `struct_repr_soa`, `struct_repr_soa_gather`, `err_repr_soa_class`, `err_repr_soa_generic`, `err_repr_soa_padding`, `err_repr_soa_index`, `err_repr_soa_field_write` |
| `R3-INH-07` | numeric allocation of `ERR_OOP_022`..`ERR_OOP_030` in the `E1000` band | **implemented**: allocated as `E11218`..`E11226`; the `inherit_*` lints are `E12477`..`E12483` |
| `R3-INH-08` | the `inherit_*` lint family and its severities | **implemented**: `inherit_impact`, `inherit_depth`, `inherit_mutable_attr`, `inherit_premature_abstract`, `inherit_prefer_composition`, `inherit_devirtualizable`, `inherit_unbounded`, on by default and silenceable with `--warn=no-inherit_*` |

Open questions for the owner (none of them blocks the implemented surface):

1. Should the default budget be `7` (as written here) or lower, for example `4`? The number is the single most visible policy decision in this document.
2. Should `$idep:max` be a build directive (for example `@max_inherit_depth(7)`) instead of a per-hierarchy attribute, so one setting governs the whole build?
3. Is `$share <- "ref"` needed at all, or should shared state always be an explicit `$arc`/`Shared[T]` attribute whose type says so? The current text keeps the parameter and makes it mandatory for shared attributes.
4. Should `flatten` be allowed at all, or should the boundary always refuse? The rationale for keeping it is translated/generated code; the rationale against is that a rewritten hierarchy is a second semantics to test.
