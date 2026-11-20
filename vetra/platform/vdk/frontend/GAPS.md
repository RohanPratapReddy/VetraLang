# vdk frontend: gaps

Done: lexer, syntax-only parser, grammar.table (5692 rows), construct code generator, corpus harness with the failure histogram, the converter split into thirteen packages (INTERFACES.md), imported unit signatures (`$import` resolution by units/resolve.sh, import-fn entities), typed type productions for parameters, results and declarations (kind named in each diagnostic), node arena of one million nodes per function, DIAG and PERR codes registered (diagnostics/errors.vtra, err.vrg), handler registry (handlers.table).

Measured (convert.sh): 1296 of 12245 files convert and verify (was 1085). Dominant groups: unknown call 2491, pointer parameter 1220, expression form 779, named declaration 758, slice parameter 639, statement form 612, top level construct 582, no function 565, str parameter 448. Per package lists: WORK.md in each package.

Open:
- Imported units: identity is the SHA-256 of the source (placeholder), ordinals count successfully scanned functions, every function of a package is visible (no export filter), one level of imports.
- VBF library limits we do not own: `VBF_INO_MAX` bounds inode records per function (extra nodes live in the arena only); the text reader rejects ` }` after a used list, so the import line omits the closing brace.
- Type table order: 52 files fail V5.09 when a type is used only by a dead variable (no import involved).
- Float, pointer, slice, str, struct, enum, tuple, array lowering: not built (types package). The VBF library now holds globals (`global`, `import-data`), `const` and `data` declarations, `fconst`, `cref`, `gaddr`, float operations and conversions, `ptrtoint` and `inttoptr` (f16, bf16, f32, f64), so these gaps are no longer library limits (docs/platform/vbf/17 section 5.1).
- Stream form output (DIDX, FREC, TRLR), DBGI and MACX records, execution oracle: not built.
- lint_names: the catalog dunder `__dbe_jit_plan_cache__` carries a banned word; grammar.table copies catalog names.
