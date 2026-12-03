# 10. DIFFERENTIAL TESTING, CONFORMANCE, REQUIREMENT LEDGER AND OPEN QUESTIONS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 10.1 Differential testing

| Level | Method | Compared |
| :--- | :--- | :--- |
| language | the pinned `test262` revision, vendored and hash-listed; each test runs translated and on the pinned `node` | pass or fail and, for negative tests, the error constructor and phase |
| exclusions | tests that need `eval`, `Function`, `with` or host hooks that are refused: listed by id with the rule; `Intl` until supplied | the exclusion list is versioned and only shrinks |
| programs | corpus of `.js` and `.ts` programs; stdout, stderr class, exit status | byte equality in deterministic mode |
| TypeScript | the accept or reject verdict and emitted behaviour of `tsc` 7.0 baselines over the vendored compiler test cases that run | verdict equality; stdout equality of translated source versus `node` on `tsc` output |
| ordering | generated programs mixing jobs, timers and awaits in both goal symbols | exact output order |
| fuzzing | grammar-based generator restricted to deterministic constructs; collection forced at every safepoint (stress mode) | results equal with and without stress |
| word run | round trip word run to byte form and back | identity |
| tolerance | implementation-approximated `Math`: one unit in the last place; everything else exact | |

# 10.2 Conformance gates

| Gate | Content |
| :--- | :--- |
| G1 | reader agrees with `node --check` on the whole `test262` corpus |
| G2 | expressions and statements (file 3) pass |
| G3 | functions, objects, classes, generators, modules |
| G4 | jobs, promises, event order, agents, `Atomics` |
| G5 | built-ins by ledger area |
| G6 | TypeScript verdict and behaviour corpus |
| G7 | verifier check 19 negatives, determinism (two hosts, identical bytes), refusal tests for every error variant |

# 10.3 Requirement ledger

| Id | Requirement | Source | Status |
| :-: | :--- | :--- | :-: |
| JSL-001 | profiles `typed` and `managed`; defaults and selection | 1.3 | design |
| JSL-002 | presence rule and pins for `node` and `tsc` | 1.2 | design |
| JSL-003 | Vetra reader for ECMAScript 2026 and TypeScript 7.0 syntax | 1.2 | design |
| JSL-004 | `jsv` representation and handle checks | 2.2 | design |
| JSL-005 | objects, shapes, property order | 2.3 | design |
| JSL-006 | collector, shadow frames, deterministic collection points | 2.6, 2.7 | design |
| JSL-007 | coercions and operators in specification order | 3.2, 3.3 | design |
| JSL-008 | statements, completion handling, exceptions on `EH` | 3.4, 3.5 | design |
| JSL-009 | functions, `this`, classes, private elements | 4.1 to 4.5 | design |
| JSL-010 | generators and async functions as state machines | 4.7, 5.3 | design |
| JSL-011 | modules, CommonJS, closed dynamic import | 4.8 | design |
| JSL-012 | refusal of code from strings, including through prototypes | 4.9 | design |
| JSL-013 | event loop order in both goal symbols | 5.2 | design |
| JSL-014 | agents, shared memory, `Atomics` | 5.4 | design |
| JSL-015 | TypeScript check gate, erasure and emitting constructs | 6 | design |
| JSL-016 | built-ins and host interfaces by ledger id | 7 | design |
| JSL-017 | runtime imports with closed `rt_id` | 7.3 | proposal |
| JSL-018 | sections, features, recovery records, source maps | 8 | design |
| JSL-019 | error enums | 8.5 | proposal |
| JSL-020 | 64-bit word run, lossless with byte form | 11 | proposal |
| JSL-021 | differential and conformance plan | 10 | design |

# 10.4 Open questions (default taken)

| Id | Question | Default taken |
| :-: | :--- | :--- |
| JSQ-01 | Add a managed profile at all, given engine 23.2.4 ("no boxed any")? Which property selects it? | yes, add-only, L2; `$semantics <- managed`; typed stays default |
| JSQ-02 | May guest objects be accessed by run-time keys, accessors, `Proxy`, `Reflect`, prototype mutation (engine 26.7.7 and PGX-2)? | yes inside the guest realm only |
| JSQ-03 | Reader in `.vtra` versus a pinned helper program | `.vtra` reader |
| JSQ-04 | Raise managed minimums to Node 26 and TypeScript 7.0; dialects 2026 and 700 | yes |
| JSQ-05 | Collector inside runtime support versus a VVM collected arena | runtime support now; move to VVM arenas when stack maps exist |
| JSQ-06 | Number bands `E1-1600..E1-1699` | as proposed |
| JSQ-07 | JSX | refused |
| JSQ-08 | Accept TypeScript decorators in the managed profile | standard decorators yes, legacy no |
| JSQ-09 | `Intl` | refused until pinned data exists |
| JSQ-10 | Accept the extension-word rule and replace the per-language operation mirrors (`0x0107`, `0x0108`, and those of the sibling sets) with one shared sub-domain; accept section values 8 to 10 and 12 | per-language sub-domains until the owner allocates a shared one |
| JSQ-11 | `rt_id` numbering base | 1-based table order; new from `0x0100` |
| JSQ-12 | Resolve the source disagreements TWD-1 to TWD-12 | registry and spreadsheet win |
| JSQ-13 | Pin exact `test262`, `node` and `tsc` revisions | newest patch of the baselines at pin time |
| JSQ-14 | Is a browser host profile wanted? | no |
