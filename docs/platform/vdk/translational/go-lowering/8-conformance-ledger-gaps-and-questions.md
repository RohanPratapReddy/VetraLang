# 8. DIFFERENTIAL TESTING, CONFORMANCE, LEDGER AND OPEN QUESTIONS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 8.1 Differential testing

| Level | Method | Compared |
| :--- | :--- | :--- |
| language | the pinned `GOROOT/test` corpus (`// run`, `// errorcheck`, `// compile` actions) | output and exit status; for error checks, the line of the first diagnostic |
| checker | every package of the standard library and vendored corpus through both checkers | accept or reject, types of exported objects |
| library | the standard packages' own tests, translated | pass or fail, with a versioned exclusion list |
| programs | corpus run translated and by `go run` with `GOMAXPROCS=1` | stdout, exit status |
| concurrency | outputs that depend on scheduling are compared as allowed sets; stress with random yield seeds | membership |
| memory model | litmus programs for the edges of file 4 | no forbidden outcome |
| collector | collect at every safepoint | same results |
| generics | instance-heavy corpus | same results, bounded size |
| words | word run to bytes and back | identity |

Excluded from comparison: addresses, map order, `select` choice, timing, finaliser timing, `runtime` statistics.

# 8.2 Conformance gates

G1 checker agreement; G2 expressions and statements; G3 types, interfaces, generics; G4 defer, panic, run-time errors; G5 goroutines, channels, `select`, `sync`, atomics; G6 library by ledger area; G7 verifier negatives, determinism, a refusal test per error variant.

# 8.3 Requirement ledger

| Id | Requirement | Source | Status |
| :-: | :--- | :--- | :-: |
| GOL-001 | profiles `base` and `full` | 1.3 | design |
| GOL-002 | provider presence, pins, offline environment | 1.2 | design |
| GOL-003 | Vetra reader and type checker for Go 1.27 | 1.2 | design |
| GOL-004 | type representations | 2.1 | design |
| GOL-005 | constants and conversions | 2.2 | design |
| GOL-006 | checks, escape analysis, collector, stacks | 2.3 to 2.6 | design |
| GOL-007 | type descriptors and itabs | 2.7, 3.4 | design |
| GOL-008 | expressions and statements | 3.2, 3.3 | design |
| GOL-009 | generics including generic methods | 3.5 | design |
| GOL-010 | goroutines, channels, `select`, scheduler, deadlock | 4 | design |
| GOL-011 | memory model edges and parallel mode | 4.4 | design |
| GOL-012 | defer, panic, recover | 5.1, 5.2 | design |
| GOL-013 | runtime imports | 5.3 | proposal |
| GOL-014 | translated standard library with overlays | 5.4 | design |
| GOL-015 | sections, words, recovery | 6.1 to 6.3 | design/proposal |
| GOL-016 | error enum | 6.5 | proposal |
| GOL-017 | differential and conformance plan | 8 | design |

# 8.4 Open questions (default taken)

| Id | Question | Default |
| :-: | :--- | :--- |
| GOQ-01 | Add the full profile? | yes, add-only; base stays |
| GOQ-02 | Should the base profile's nil and bounds traps become panics (engine 26.6.3)? | change only the full profile; ask owner |
| GOQ-03 | Write a Go type checker in Vetra, or consume provider export data? | Vetra checker |
| GOQ-04 | Translate `GOROOT` sources instead of mapping the library by hand? | yes |
| GOQ-05 | Fixed reserved goroutine stacks until stack maps exist? | yes, 1 MiB reserved |
| GOQ-06 | Serial domain by default; parallel only with proof? | yes |
| GOQ-07 | Read-only `reflect` over the closed type set (engine 26.6.7, PGX-2)? | yes |
| GOQ-08 | Map iteration: seeded pseudo-random start, and keep `ERR_TRANSLATE_NONDETERMINISTIC` for the base profile? | yes |
| GOQ-09 | Minimum go1.27 and dialect 127 for the full profile | yes |
| GOQ-10 | Error band `E1-1700..E1-1759`, mirror sub-domain `0x0106` | as proposed; one shared sub-domain preferred |
| GOQ-11 | Accepted `unsafe` forms | the list of file 1 |
