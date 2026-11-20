# pretty_print: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 pformat | subset | list of int64 only; `pprint`/`pp` to a stream, `safe_repr` need Debug trait and io |
| 2.1 PrettyPrinter | subset | record only; `format` hook blocked (traits, classes) |
| 2.2 Repr | subset | float64 in fixed notation (`repr_float_fixed`, level 6; shortest round trip form not built); int, string, int list; set/dict/deque/array/tuple/instance blocked (generics); strings unescaped |
| 2.2 recursive_repr | blocked | attributes |
| 3 errors | done | local codes |

Rigorous tests later: nested layouts, depth markers, quote escaping, underscore edges.
