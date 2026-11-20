# Generic programming: status of every section of the two documents

## Concepts and traits part (former concepts and traits document): sections 1 to 9

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 type traits | subset | scalar table only; composite, class and function traits need compiler reflection |
| 3 RTTI, Any | blocked | type identity is in utilities (type info records); `Any` needs generics |
| 4 to 5 concepts, subsumption | blocked | traits and generics |
| 6 state machine | blocked | `$stmac` |
| 8.3 RttiError | done | numbers and names |

| 4 to 5 concepts (`concept_traits`, level 8) | subset | traits Eq, Ord, Default, Numeric with impls for int64, uint64 and float64 and bounded generics concept_max, concept_min, concept_contains, concept_sum, concept_dot; supertraits, subsumption, blanket impls and dyn are not built in the compiler |

## Generics and templates part (former generics and templates document): sections 10 and up of the merged document (former section k is 10 + k)

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 11 to 14 generic model, parameters, creation | done by the compiler (level 7); library side in `generic_option`: generic `Option[T]`, `Result[T, E]` with closure combinators, const generic `FixedVec[T, N]` | bounds `[T: Trait]` are level 8 (see concepts_traits); defaults, variadics, `$where` not built |
| limits | subset | recursion depth, default parameter order, pack arity, const parameter kinds |
| GenericsError | done | numbers and names (compile time diagnostics 3800 .. 3819) |
