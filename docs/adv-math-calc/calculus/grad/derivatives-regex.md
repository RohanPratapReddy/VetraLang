# Derivative catalog regex patterns

Regex patterns for every entry of [derivatives-unified.csv](derivatives-unified.csv) (48,961 entries), written for the shadow-tree engine ([gradient-shadow-tree-engine.md](gradient-shadow-tree-engine.md), the regex-matching section) and constrained to the Vetra regex dialect ([regex-rules.md](../../../others/regex-rules.md), [regex-parser-engine.md](../../../engines/regex-parser-engine.md), [std-regex-library.md](../../../std/core/std-regex-library.md)).

## Files

`derivatives-unified.csv` merges all four CSVs (catalog, domains, regex rows, regex-set shard positions) into one table, one row per entry (40 columns; the committed file is the source: the old build scripts were removed from the tree and remain in git history). The four source files stay as they are.

| File | Content |
|---|---|
| `derivatives-unified.csv` (entry rows) | the pattern columns of each catalog entry row: `pid_hex, ordinal, domain, kind, pattern_kind, confidence, head, arity, flat_regex, flat_chain, text_regex, name_regex, sample, selftests` |
| `derivatives-unified.csv` (`@set` rows, after the entry rows) | deduplicated patterns, sharded for `PatternSet`: column 1 `@set`, column 2 `set_id`, column 8 `index`, column 15 `kind`, column 16 `regex`, column 17 `to_class`, column 18 `pids` (space-separated ids sharing the regex) |

Every entry has a `name_regex`. Entries whose expression is a formula additionally have `flat_regex` / `flat_chain` (structure) and `text_regex` (source text).

## Pattern kinds

| pattern_kind | Entries | What the pattern matches |
|---|---|---|
| `name` | 39,339 | descriptive entry: its name/expression words (name regex only) |
| `formula-embedded` | 4,585 | descriptive text embedding a call such as `sin(x)`: name regex + structural patterns for the embedded call |
| `formula-composite` | 1,437 | nested expression: bottom-up flat chain, one regex per node |
| `symbol` | 1,406 | bare symbol or constant (weak by nature) |
| `formula-call` | 1,159 | `f(arg)`: flat regex `call:f/1 ...` plus text regex |
| `formula-operator` | 619 | operator node (`add/2`, `div/2`, `pow/2`, ...) |
| `registry-name` | 403 | registry/verb names such as `sctl-*` |
| `formula-tuple` | 1 | tuple form |
| `literal` | 12 | pure matrix literals and norm labels with no words: exact whitespace-tolerant literal |

Confidence: strong 34,489, medium 12,401, weak 2,071 (single letters, generic words). Weak name patterns are kept in their own shard (`name-weak-01`) so they are opt-in.

## Pattern layers

1. **Flat regex** (structure, from the shadow-tree line grammar): `^(?:#\d+ )?head/arity child ...$`, each child one of the classes `X,P,C,U,M,T,D,C<n>`; matched with `Multiline`. Composite expressions use a **chain**: one `state=regex` per node, bottom-up, state names `F<pid>_<k>`, equality marker `=` for repeated operands. Chains live in `chain-*` shards.
2. **Text regex** (source text): function-head literal followed by `\s*\(`, balanced parentheses to depth 3 for the argument, non-greedy-free (no backtracking constructs).
3. **Name regex**: `(?i)\bword[\s_\-.:]*word\b`, separator-tolerant, optional plural `s?`, stop words dropped, at most 6 words.

## Vetra dialect compliance

The generator rejects any pattern that fails `vetra_dialect_check`; the run produced 0 violations over all 48,961 entries and 0 self-test failures (each pattern matches its own sample; flat chains accept a rendered line of their own expression).

| Rule | Treatment |
|---|---|
| Default linear FSA-only engine | no look-ahead/behind, back-references, atomic groups, possessive quantifiers, recursion, conditionals |
| Non-supported constructs (RM/NS) | none emitted |
| Escape table | only escapes the dialect defines; no `\u`, `\e`, `\q`, `\K` |
| Class set operators (`&&`, `--`, nested classes) | not used |
| Flag groups | only a leading `(?i)`; `Multiline` for flat shards is passed as an option, not inline |
| Nesting, length, counted repetition | within limits (nesting ≤ 250; no `{m,n}`) |
| PatternSet ≤ 4,096 | shards hold at most 4,000 unique regexes |

Recommended options: `AsciiOnly | Multiline | NoCaptures`. In raw-string spelling the patterns need no doubling of backslashes.

```
let set = PatternSet::new(patterns_of("flat-01"), RegexOptions { ascii_only: true, multiline: true, no_captures: true })?;
for hit in set.matches(&flat_lines) { gst.dispatch(pid_of(hit)); }
```

## Statistics

| Set | Shards | Unique regexes | Regexes shared by several entries |
|---|---|---|---|
| flat | `flat-01` | 4,231 | 519 |
| chain | `chain-01`, `chain-02` | 5,975 | n/a |
| text | `text-01` | 3,262 | 801 |
| name | `name-01` to `name-08` | 39,471 | 2,788 |
| name-weak | `name-weak-01` | 783 | n/a |

Ambiguity (sample of 4,000 flat lines, each tested against all flat regexes with the same head/arity): 1 match 3,848, 2 matches 124, 3 matches 28 mean 1.04. Ambiguous hits are resolved by the engine's specificity order (more concrete child classes first).

## Limitations

- About 31,000 entries are named or descriptive (physics, number theory, probability, ...). Their patterns catch the name, not an operand structure, so they find mentions, not computable derivative sites. Use them for catalog lookup, not for building gradients.
- Embedded-call patterns are broad candidates and may over-match.
- Weak patterns (single letters and generic words) will over-match and are opt-in.
- The patterns were validated with Python `re` plus the dialect validator in the generator. They have not been run on the Vetra regex engine itself.

## Regeneration

The generator scripts (`derivatives_regex_gen.py`, `derivatives_regex_out.py`, `derivatives_unify.py`) were removed from the tree; recover them from git history (parent of the removal commit) if the regex files must be regenerated from `derivatives-unified.csv`. Ids are permanent, so unchanged entries keep their rows.

> Add-only note: `derivatives-unified.csv` carries four more columns after the 40 described above (`vetra_segments`, `vetra_derivative_segment`, `vbf_hex_segments`, `vbf_hex_derivative`); see section 7 of [derivatives-id-map.md](./derivatives-id-map.md).
