# 8. DIFFERENTIAL TESTING, CONFORMANCE, LEDGER AND OPEN QUESTIONS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 8.1 Differential testing

| Level | Method | Compared |
| :--- | :--- | :--- |
| language | pinned `ruby/spec` revision, `language/` first, then `core/` | pass or fail; exclusions versioned with the refusal rule |
| reference tests | the pinned CRuby `test/ruby` and bootstrap tests | pass or fail |
| programs | corpus run translated and by the pinned `ruby` | stdout, exit status |
| ISO cross-check | examples of ISO/IEC 30170 where still true in 4.0 | equality |
| reader | every vendored file: accept or reject as `ruby -c` | equality |
| collector | collect at every safepoint | same results |
| scheduling | thread and ractor programs compared as allowed outcome sets | membership |
| words | word run to bytes and back | identity |

Excluded: object addresses and ids, GC statistics, finaliser timing, thread timing, backtrace text beyond file and line.

Until a pinned `ruby` is installed, no Ruby conformance claim can be made.

# 8.2 Gates

G1 reader; G2 constructs of file 3; G3 dispatch, blocks, exits, exceptions; G4 fibers, threads, ractors; G5 core library by `ruby/spec` area; G6 verifier negatives, determinism, refusal tests per error variant.

# 8.3 Requirement ledger

| Id | Requirement | Source | Status |
| :-: | :--- | :--- | :-: |
| RBL-001 | profiles `base` and `managed` | 1.3 | design |
| RBL-002 | provider presence and pins | 1.2 | design |
| RBL-003 | Vetra reader for Ruby 4.0 syntax | 1.2, 3 | design |
| RBL-004 | closed loading and gems | 1.4 | design |
| RBL-005 | value word and objects | 2.1, 2.2 | design |
| RBL-006 | strings, encodings, regexps, numerics | 2.3 | design |
| RBL-007 | collector, shadow frames, stacks | 2.4 | design |
| RBL-008 | constructs | 3 | design |
| RBL-009 | dispatch and open classes | 4.1, 4.2 | design |
| RBL-010 | blocks, non-local exits, exceptions | 4.3 to 4.5 | design |
| RBL-011 | evaluation refusal | 4.6 | design |
| RBL-012 | fibers, threads, ractors | 5 | design |
| RBL-013 | runtime imports | 6.1 | proposal |
| RBL-014 | Ruby ledger files under `docs/std/ledger/` | 6.2 | missing |
| RBL-015 | emission, words, recovery | 6.4 to 6.6 | design/proposal |
| RBL-016 | error enum | 6.7 | proposal |
| RBL-017 | differential and conformance plan | 8 | design |

# 8.4 Open questions (default taken)

| Id | Question | Default |
| :-: | :--- | :--- |
| RBQ-01 | Add the managed profile (conflicts with engine 23.2.4 "no boxed any")? | yes, add-only, L2 |
| RBQ-02 | Vetra reader, or a tree dump of the pinned `ruby`? | Vetra reader |
| RBQ-03 | Allow run-time-name dispatch over guest tables (PGX-2, engine 26.14.7)? | yes, guest only |
| RBQ-04 | Raise the managed minimum to Ruby 4.0 and dialect `400`; base stays 3.3 | yes |
| RBQ-05 | Allow threads and ractors in the managed profile? | yes, as file 5 |
| RBQ-06 | Which C-extension libraries are reimplemented first? | `strscan`, `json`, `stringio`, `digest`, `date` |
| RBQ-07 | Error band `E1-1800..E1-1859`, mirror `0x010E` | as proposed |
| RBQ-08 | Who creates the Ruby ledger? | the ledger owner; this set only records the need |
| RBQ-09 | Add `redo`? | refused |
