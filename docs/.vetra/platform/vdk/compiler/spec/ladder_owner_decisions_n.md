# Language level 12: decisions for the owner

Same policy as `ladder_owner_decisions_m.md`.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| ON-01 | Level and features | 12; `F12.01` packs (bit 58) holds packs, splat, lockstep, index and pop; `F12.02` varinit (bit 59) holds the untyped `$var` | one feature per construct | `language_ladder.md` 2 |
| ON-02 | Algorithm | the rounds of the front end expander on tokens (innermost calls first, instances queued and generated after the stream) | one recursive pass | `pack_expander` `pk_run` |
| ON-03 | Instance name over 60 bytes | first 40 bytes, `__h`, 16 hex digits of the hash of the full name | refuse the call | `pack_expander` `pk_wname` |
| ON-04 | Block of one unrolled iteration | `$if (1) { ... }` (the primitive language has no bare block) | a bare block | `pack_expander` `pk_zip` |
| ON-05 | Dynamic index and a group used as a value | `pack.position` and `pack.value` (the front end has no separate message) | separate messages | `pack_expander` `pk_ref` |
| ON-06 | Where the pass runs | before the callable pass | after it | `driver` `dr_ladder_lex` |
