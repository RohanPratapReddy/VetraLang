# 6. TYPESCRIPT

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). TypeScript lowers as JavaScript (files 2 to 5) after the rules of this file. Dialect: TypeScript 7.0.

# 6.1 Checking

| Rule | Statement |
| :--- | :--- |
| gate | the whole closed program is checked by the pinned `tsc` with the vector of file 1 Section 1.2; any error is `ERR_TSL_CHECK_FAILED` with the diagnostics forwarded. A TypeScript file is never lowered as "JavaScript with annotations ignored" when checking fails. |
| 7.0 defaults and removals | `strict` is on; `module esnext`; the removed forms (`target es5`, `downlevelIteration`, `moduleResolution node/node10/classic`, `module amd/umd/systemjs/none`, `baseUrl`, `outFile`, the `module` keyword for namespaces, `asserts` on imports) are `ERR_TSL_REMOVED_FORM` |
| suppression comments | `@ts-ignore`, `@ts-expect-error`, `@ts-nocheck`: refused in the typed profile (engine 26.8); accepted in the managed profile because behaviour does not depend on types (JSD-07); recorded in recovery data |
| type checking is not repeated | the reader does not re-implement assignability, inference, narrowing, overload resolution, conditional or mapped type evaluation |

# 6.2 Types: what survives into the output

| Type construct | Run-time effect | Use by the lowering |
| :--- | :--- | :--- |
| primitive, literal, `unique symbol` | none | representation hint |
| object types, interfaces, optional and readonly members, index signatures | none | shape prediction (guarded) |
| unions, intersections, discriminated unions, narrowing, type predicates, assertion signatures | none | `switch` and guard ordering hints; predicates are ordinary functions |
| tuples (named, optional, rest, variadic), arrays | none | element representation hint |
| function types, overload signatures, `this` types, parameters | none; overloads have one implementation | signature of `FTYP` rows from the declaration emit |
| generics, constraints, defaults, `const` type parameters, variance marks `in`/`out`, `NoInfer` | erased; **no run-time instantiation** | the typed profile monomorphises exports as engine 26.8 says; the managed profile does not |
| `keyof`, indexed access, conditional, `infer`, mapped, template literal, recursive and utility types | none | evaluated only by `tsc` |
| `typeof` type queries, `satisfies`, `as const`, `as T`, `<T>x`, non-null `!`, definite assignment `!` | none | an assertion is never trusted: any specialisation keeps its guard |
| `any`, `unknown`, `never` | none | managed: the boxed path. typed: `any` refused |
| `declare`, ambient modules, `.d.ts`, global augmentation, declaration merging of types | none | an ambient value with no implementation in the closed unit is `ERR_TSL_AMBIENT_WITHOUT_IMPL` |
| `import type`, `export type`, inline `type` modifiers | removed | under `verbatimModuleSyntax` every other import is kept, including side effects |
| `abstract` classes and members, `implements`, accessibility `public`/`protected`/`private`, `override`, `readonly` | no check at run time (`private` is an ordinary property; `#x` is truly private) | recorded in `RFRC` |

# 6.3 Constructs that generate code

| Construct | Lowering (equal to the `tsc` 7.0 emit) |
| :--- | :--- |
| `enum` | object built by assignments; numeric members also write the reverse mapping; member values: constant folded where `tsc` folds them, otherwise evaluated in order; merged enum declarations extend one object |
| `const enum` | uses are inlined as constants; under `isolatedModules` the checker already restricts cross-file use (`ERR_TSL_CONST_ENUM_ACROSS_BLOCK`) |
| `namespace` with values | object plus initialiser function; exported members are properties; merging with a class, function or enum extends that object (typed profile: merging refused) |
| parameter properties | assignment `this.x = x` after `super()`, in parameter order, combined with field initialisers in the order `tsc` emits |
| class fields | define semantics (`useDefineForClassFields`); a `declare` field emits nothing |
| `accessor` fields | private backing field plus getter and setter |
| standard decorators (`@d` on classes and members) | not in ECMAScript 2026: lowered by the front end into the equivalent calls (evaluation order, `context` object, `addInitializer`) exactly as `tsc` emits them; managed profile only |
| legacy `experimentalDecorators`, `emitDecoratorMetadata` | refused (`ERR_TSL_LEGACY_DECORATOR`): they need a configuration file that is not read |
| `import x = require()`, `export =` | CommonJS forms, accepted in `.cts` |
| `using`, `await using` | file 3 Section 3.4 |
| JSX in `.tsx` | refused (`ERR_TSL_JSX`): the factory is a configuration choice; open question JSQ-07 |

Real, on the host `node` with its type transform: `enum Color { Red, Green = 5, Blue }` gives `Color.Blue === 6` and `Color[5] === "Green"`; `class P { constructor(public x: number, readonly y = 2) {} }` stringifies `new P(1)` as `{"x":1,"y":2}`; `namespace N { export const k = 3 }` gives `N.k === 3`.

`erasableSyntaxOnly` source (no `enum`, no value namespace, no parameter property, no `import =`/`export =`, no `<T>x` assertion) lowers by deleting type syntax; the reader reports which construct broke erasability only as information.

# 6.4 Using types without trusting them

TypeScript is deliberately unsound (assertions, `any`, bivariant method parameters, unchecked index access, ambient declarations). Therefore:

| Specialisation | Guard |
| :--- | :--- |
| parameter assumed `number` | tag test on entry of the specialised path; the failing edge takes the generic path |
| object assumed to have a shape | shape comparison before slot access |
| array assumed `number[]` | element-kind flag of the array, checked once per loop and re-checked after any call |
| exhaustive `switch` over a union | the default edge stays and runs the source's default or falls through; never `unreachable` |

A guard failure changes speed only. At a Vetra boundary every value is validated against its `FTYP` row (`frt_ts_assert_shape`) and a mismatch is an error value (typed profile: as engine 26.8.8).

# 6.5 Typed profile reminders

The typed profile is engine Section 26.8 unchanged: `any`, decorators, namespace merging, suppression comments and JSX are refused; `number` maps to `float64`; interfaces map to structs; narrowing without proof costs a checked assertion.
