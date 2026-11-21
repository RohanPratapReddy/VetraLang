# Interfaces of language level 15: generics at the lowest levels

Contract of the change that adds language level 15 (`../../spec/level_fifteen_low_generics.md`, `ladder_owner_decisions_q.md`) on top of levels 1 to 14. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 15") and `lad.e.mask` apply; the constants and the profile guards are those of `LADDER_INTERFACES_O.md`. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.q.floor` | No generics code is edited or copied. `lv_on_seven` lowers its level floor to 1 when `lv_prof()` is on and the feature `genericlow` (bit 63, set by `lv_select` in the default mask) is on; the callers (`dr_ladder_lex`, `generic_table`, `generic_expander`) keep their guards. |
| `lad.q.mask` | Bit 63 does not fit a decimal constant: `lv_select` ORs `1 <&s 63` into `LV_ALL_FEATURES`; `lv_feature`, `lv_feat_list` and `lv_feature_id` handle id 63 (`F15.01`, name `genericlow`). |
| `lad.q.pin` | Proof: `tests/platform/vdk/compiler/ladder_generics_low/unchanged_fifteen.sh` (the corpora of levels 1 to 14 compile to the same bytes at their level and at `--lang 15`, allowed differences `allow_fifteen.list`), `ladder_float_constants/unchanged_profile.sh` (with and without the profile) and the fixed point of `build_chain.sh`. |

## 2. Edits of existing parts

`levels` only (the floor of `lv_on_seven`, which `LADDER_INTERFACES_O.md` section 3 lists with the other level edits).

## 3. Tests

Layer `ladder_generics_low` (`tests/platform/vdk/compiler/ladder_generics_low/`, `FORMAT.md`): the two demonstrations of std families as one template, profile programs at levels 1 and 2, a twin program (instance equals the hand written function), a mutation pair, refusals, feature off cases, the whole level 7 corpus re-run at level 2 with the profile, and the baseline.
