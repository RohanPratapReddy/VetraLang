# tree/suffix : SuffixTree and SuffixArrayLcpTree

Code: `vetra/std/core/data_structures/tree/suffix/` (`ukkonen.vtra`, `sais.vtra`). Doc section 35.

## ukkonen.vtra : SuffixTree (Ukkonen, O(n) build)
Tables `nd` (stride 10, `stree_words(n)` words), `hd` (8 words); the text stays with the caller. Byte 0 is the implicit end marker (rejected in the text: `ERR_TREE_SYMBOL_OUT_OF_ALPHABET`), byte 1 the separator of the generalized tree.
| function | doc method |
|---|---|
| `stree_build(txt, n, nd, hd)` | `build_ukkonen` |
| `stree_contains(txt, nd, hd, pat)` | `contains_substring` |
| `stree_count(txt, nd, hd, pat)` (overlapping occurrences; the empty pattern counts n + 1) | `count_occurrences` |
| `stree_longest_repeat(txt, nd, hd, out)` (out[0] first start, out[1] length; ties: smallest start) | `longest_repeated_substring` |
| `stree_longest_common(a, b, buf, nd, hd, out)` (generalized tree of `a`, byte 1, `b`; start in `a`, length) | `longest_common_substring` |
| `stree_distinct(nd, hd)` | distinct substring count |

## sais.vtra : SuffixArrayLcpTree
SA-IS suffix array (induced sorting, linear time, recursion on the reduced problem in the caller scratch `salcp_scratch_words(n)`), Kasai LCP array, sparse table for O(1) range minimum queries. `salcp_build(txt, n, w, sa, rk, lcp, sp)` (doc `build_sa_is`), `sais_suffix_array`, `salcp_lcp_of_suffixes(sa, rk, lcp, sp, n, i, j)` (doc `lcp_of_suffixes`), `salcp_count_distinct(lcp, n)` (doc `count_distinct_substrings`), `salcp_levels(n)`. `lcp[r]` is the LCP of the suffixes `sa[r - 1]` and `sa[r]`.
`suffix_tree_async` and `sa_is_async` are not built: see GAPS.

Tests: `tree_strings/suffix_structures` (60 random strings over alphabets of 2 to 4 letters, lengths 1 .. 40; awk brute force for every result: distinct substrings, longest repeat, pattern counts, suffix array, LCP, pair LCPs, longest common substring).
