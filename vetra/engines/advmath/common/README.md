# advmath/common

Shared conventions of the advmath engines: error block ids (E16001..E16118 as base plus kind), variant selectors (auto, exact, fixed, float) and argument validation. Source: `src/common.vtra` (facade) and `src/common/` (parts: methods, implementation, dispatch). Docs: `docs/adv-math-calc` catalogs, hosted by `docs/std/math/std-advmath-catalog-index.md`. Built on `std/math/src/advmath_common` (gate, fixed Q32.32, rational) through the import roots `sm` (std/math/src) and `am` (engines/advmath). Tests: `tests/engines/advmath/`.
