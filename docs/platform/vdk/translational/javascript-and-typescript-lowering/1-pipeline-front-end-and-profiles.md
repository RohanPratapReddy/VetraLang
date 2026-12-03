# 1. PIPELINE, FRONT END AND PROFILES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 1.1 End-to-end pipeline

```text
 source file or fused block (.js .mjs .cjs .ts .mts .cts)
   | P0 presence: provider discovery, version probe, hash pin          (engine Part 24)
   | P1 judge:   node --check (JS)   |  tsc --noEmit (TS)             accept or reject, diagnostics forwarded
   | P2 read:    Vetra reader, one top-level declaration at a time     (no retained module syntax tree)
   | P3 scope:   binding, hoisting, TDZ, capture and suspension analysis, per function
   | P4 type:    local inference (typed profile: required; managed: optional specialisation)
   | P5 lower:   one VBF function (64-bit word run, file 11) + DCVBF rows per source function
   | P6 init:    module record, link order, module evaluation functions
   | P7 link:    runtime-support imports (FRIT), PGLM, FTYP; verifier checks incl. check 19
   v
 .vbf module (+ DCVBF), as 64-bit word runs (file 11)  ->  VVM interpreter | tiered | native back end
```

| Rule | Statement |
| :--- | :--- |
| streaming | P2 to P5 follow the streaming rule of engine Section 0: a function is read, analysed, lowered and written, then its working data is dropped. Module-level facts (export names, hoisted function names, class shapes) come from a first scan of declarations only. |
| two scans | Scan A records, per module, the import and export entries and the declared names of every scope (needed because of hoisting and the temporal dead zone). Scan B lowers bodies. |
| failure | Any phase fails with a defined error and no module is written. There is no "emit anyway" and no silent change of mode or profile. |
| run time | The produced module needs neither `node` nor `tsc` (engine Section 24.1) because the managed profile produces no sealed payload. Only a `vm_bridge` block needs the runtime. |

# 1.2 Provider and front end

| Item | JavaScript | TypeScript |
| :--- | :--- | :--- |
| `lang_id` | 7 (`js`) | 8 (`ts`) |
| provider | `node` (`tool_id` 8) | `tsc` (`tool_id` 18) run natively; `node` for tests |
| minimum, typed profile | v20.0.0 (engine 26.7.2, unchanged) | 5.0.0 (engine 26.8.2, unchanged) |
| minimum, managed profile (proposed) | v26.0.0 | 7.0.0 |
| judge invocation | `["node", "--check", "<file>"]`; module files keep their extension so that the goal symbol (Script or Module) is chosen by `node` | `["tsc", "--noEmit", "--strict", "--target", "ES2025", "--module", "ESNext", "--verbatimModuleSyntax", "--isolatedModules", "--types", "[]", "<files>"]` with `--ignoreConfig`; the exact option spelling is validated by the capability probe and recorded in the pin file |
| configuration | none is read from the unit tree | a `tsconfig.json` in the unit tree is not read (engine 26.8.7) |
| environment | `NODE_OPTIONS` cleared, empty `HOME`, no network | same |

**Why a Vetra reader and not the provider's parser (JSD-02).** TypeScript 7.0 ships without a programmatic interface (the 7.0 announcement names a later, different interface as future work), and `node` exposes no stable syntax tree output. The engine rule that Vetra's own code is `.vtra` excludes a JavaScript or Go helper. The reader therefore parses ECMAScript and the TypeScript syntax itself. The provider still decides acceptance: a file that the provider rejects is rejected; a file that the provider accepts and the reader rejects is `ERR_JSL_READER_DISAGREES` (a front-end defect, never worked around).

**TypeScript types without a checker interface.** The reader does not re-implement the TypeScript checker. It uses (a) the verdict of `tsc` on the whole program, (b) the annotations it reads itself, (c) the declaration files that `tsc --declaration --emitDeclarationOnly` writes for export signatures (the source of `FTYP` rows), and (d) its own local inference for representation choice. Because of JSD-07 an imprecise inference can only cost speed, never change behaviour (managed profile) and can only refuse, never mistype (typed profile).

# 1.3 Profiles

| Property | `typed` (engine base, normative) | `managed` (PROPOSED) |
| :--- | :--- | :--- |
| selection | default | add-only block or descriptor property `$semantics <- managed` (name proposed, JSQ-01) |
| accepted language | engine tables 26.7.1 and 26.8.1 | the whole surface of files 3 to 7 except the refusals of Section 1.4 |
| values | static VBF types; no boxed value | boxed `jsv` word with unboxed specialisation (file 2) |
| memory | `$vmem` scopes, no collector | collected foreign heap plus `$vmem` for typed arrays |
| levels | L1, L2, L3 only under `vm_bridge` | L1 and L2; L3 never needed for language constructs |
| semantics promise | the engine's documented differences (arity errors, no holes, ...) | observable behaviour equals the reference implementation on the same program, except the listed differences of Section 1.5 |
| cross-profile calls | a managed export used by Vetra goes through the marshaling stubs of file 7 | |

# 1.4 Refused in every profile

| Construct | Rule | Cause |
| :--- | :--- | :--- |
| `eval(x)` (direct and indirect), `Function(...)`, `AsyncFunction`, `GeneratorFunction`, string arguments of `setTimeout` and `setInterval` | PGX-1; refused also when the string is a literal (one rule, no special case) | `ERR_TRANSLATE_LOWERING_FORBIDDEN` with `ERR_JSL_DYNAMIC_CODE` |
| `ShadowRealm.prototype.evaluate` (proposal), `vm`, `node:module` loaders, `require.extensions` | PGX-1, PGX-3 | same |
| `import(expr)` or `require(expr)` whose value set cannot be closed at translation time | PGX-3 | `ERR_JSL_OPEN_MODULE_SPECIFIER` |
| `with` | dynamic scope; strict code forbids it already | `ERR_JSL_WITH_STATEMENT` |
| native add-ons (`.node`, N-API), `process.binding`, `process.dlopen` | PGX-3, PGX-9 | `ERR_TRANSLATE_LOWERING_FORBIDDEN` |
| `v8.deserialize` of external bytes | PGX-10 | same |

`import("literal")` of a module inside the unit's closed set is accepted: it lowers to a request for an already linked module record that returns a promise (file 4 Section 4.9).

# 1.5 Documented differences of the managed profile

| Topic | Difference |
| :--- | :--- |
| `Function.prototype.toString` of a user function | returns the source text only when DCVBF recovery of the block is readable at run time, which it never is for a plain module: the result is `function name() { [native code] }`. Programs that parse their own source are out of contract. |
| garbage collection timing | `WeakRef.prototype.deref` and `FinalizationRegistry` callbacks follow Vetra's deterministic collection points (file 2 Section 2.7), not the reference engine's |
| implementation-approximated `Math` functions | computed by Vetra's deterministic library; may differ from the reference in the last unit in the last place |
| stack depth | exhaustion throws `RangeError` at a configured depth that differs from V8 |
| `Math.random`, `Date.now`, `performance.now`, `crypto.getRandomValues` | capability sources (`$cap`); seeded and virtual in deterministic mode |
| `Error.prototype.stack` | not standardised; text is Vetra's, with mapped positions when debug sections are present |

# 1.6 Units, files, packages

| Topic | Rule |
| :--- | :--- |
| block form | a fused block is one `PGLM` block. A whole translated file is also one block (host-file form of engine Part 21); a project is a list of blocks in module link order. |
| limits | 4096 blocks and 4 MiB of recorded text per block (DCVBF 24); a larger project is split into several VBF modules linked by `IMPI`; one npm package becomes one module |
| resolution | static specifiers only; relative paths; package specifiers resolve in a vendored, hash-listed tree using `package.json` `exports` and `imports` with the condition set `["import" or "require", "vetra", "node", "default"]`; no network, no install scripts |
| goal symbol | `.mjs`, `.mts`, and `.js`/`.ts` under `"type": "module"` are Modules; `.cjs`, `.cts` and the rest are CommonJS scripts |
| platform | the host environment profile is `node` (default) or `neutral` (only ECMA-262 and ECMA-402 globals plus `console`). Browser DOM interfaces are not part of this set. |

# 1.7 Determinism of the lowering

The produced bytes are a function of: block texts, module resolution table, pins, profile, target and flags. Property keys, shape descriptors, string constants and functions are numbered in source order of first use. No host path, time or random value enters a core section (VBF 32 Section 10).
