# tree/wavelet : WaveletTree and WaveletMatrix

Code: `vetra/std/core/data_structures/tree/wavelet/` (`common.vtra`, `wtree.vtra`, `wmatrix.vtra`, `select.vtra`). Doc section 34. Symbols are `int64` values in `0 .. 2^bits - 1` (bits 1 .. 56), tables are caller slices: `hd` (64 words), `rk` (`bits * (n + 1)` rank words), `tmp` (2n scratch). Errors: `ERR_TREE_INVALID_PARAM`, `ERR_TREE_CAPACITY_EXCEEDED`, `ERR_TREE_SYMBOL_OUT_OF_ALPHABET`. Queries answer -1 for bad indexes, ranges or k (the doc's value result has no error channel).

| function | meaning | doc method |
|---|---|---|
| `wtree_build(hd, rk, seq, n, bits, tmp)` / `wmatrix_build(...)` | build | `build` |
| `wtree_access(hd, rk, i)` / `wmatrix_access` | symbol at i | `access` |
| `wtree_rank(hd, rk, sym, upto)` / `wmatrix_rank` | occurrences in the first `upto` entries | `rank` |
| `wavelet_select(hd, rk, sym, k)` | position of the k-th (0 based) occurrence, -1 when absent (bisection on the rank, either kind) | `select` |
| `wtree_range_quantile(hd, rk, l, r, k)` / `wmatrix_range_quantile` | k-th smallest of [l, r) | `range_quantile` |
| `wtree_range_freq(hd, rk, l, r, lo, hi)` / `wmatrix_range_freq` | entries of [l, r) in lo .. hi inclusive | `range_freq` |
| `wtree_count_less`, `wmatrix_count_less`, `wavelet_rank` | helpers (count below a value, rank by kind) | |

The tree stores every level with its nodes as contiguous ranges (reordered inside groups of equal higher bits); the matrix stores one stable partition per level (zeros first) with a zero count per level. Both use O(bits) per query and per-level rank tables of plain words (not bit packed). `wavelet_async` is not built: see GAPS.

Tests: `tree_integer/wavelet_queries` (brute force model in awk, both kinds, bits 1, 6, 10, n 1 .. 300), `integer_hostile`.
