# Language level 10: decisions for the owner

Same policy as `ladder_owner_decisions_k.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OL-01 | Which level number and feature | 10, one feature `F10.01` (bit 55); the row "10 and above" of `language_ladder.md` becomes "11 and above" | one feature each for parsing and for lowering | `language_ladder.md` 2 |
| OL-02 | How the machine words are lexed | one token kind `ST_WORD` for every machine word and `$state_` name, only with the feature on | one keyword kind per section word | `token_extensions` `xk_stword` |
| OL-03 | Which dispatch tier | a switch over `state * (events + 1) + event` with guard chains per cell, plus the flat table `m_next`; no computed jump or bitset tier | the tiers of section 6.2 of the format document | `machine_expander` `qm_dispatch_gen` |
| OL-04 | Wildcard order | rules of the state first, then rules of `*`; guards decide inside the list | explicit rules replace wildcard rules of the cell | `machine_expander` `qm_cell` |
| OL-05 | Initial state that is also final | the machine runs; only a transition into a final state finishes it | halt at once | `machine_expander` `qm_step_gen` |
| OL-06 | Rules without an event | the completion event, fired by `m_settle()` | evaluated after every event | `machine_expander` `qm_rule` |
| OL-07 | Where the lowering runs | before the async, trait and generic expanders | after them | `driver` `dr_ladder_lex` |
