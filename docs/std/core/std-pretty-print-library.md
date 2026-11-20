# PRETTY PRINT & BOUNDED REPR LIBRARY ($std::pretty_print)

- **NOTE**: Covers Python `pprint` and `reprlib` (public constants, functions, classes only). `COMPUTE` except writers that call a stream (`SYNC-GATE` via std-io).
- **NOTE**: Snake_case, no dunder names; representations come from the `Debug` trait (std-strings-and-format), not reflection.

## 1. Purpose and dependencies

Width-aware multi-line formatting of nested values and size-limited reprs with recursion guards. Depends on `std-debug-library.md` (section 4.2 pretty-debug), `std-strings-and-format-library.md` (`Debug`, `Display`) and `std-io-library.md` (`Write`).

## 2. Python-to-Vetra mapping

### 2.1 pprint

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `pprint(obj, stream, indent, width, depth, compact, sort_dicts, underscore_numbers)` | `pprint[T: Debug](&T obj, &Write stream, PrettyOptions opt) -> Result[void, PrettyError]` | adds trailing newline |
| `pformat(obj, indent, width, depth, compact, sort_dicts, underscore_numbers)` | `pformat[T: Debug](&T obj, PrettyOptions opt) -> str` | |
| `pp(obj, ...)` | `pp[T: Debug](&T obj, &Write stream, PrettyOptions opt) -> Result[void, PrettyError]` | `sort_dicts` defaults false |
| `isreadable(obj)` | `is_readable[T: Debug](&T obj) -> bool` | false for recursive or non-round-trip values |
| `isrecursive(obj)` | `is_recursive[T: Debug](&T obj) -> bool` | cycle through owned/shared handles |
| `saferepr(obj)` | `safe_repr[T: Debug](&T obj) -> str` | `<Recursion on T with id=N>` marker for cycles |
| `PrettyPrinter` | class below | |

```vetra
$struct: "PrettyOptions" {
    uint32 indent;            # default 1
    uint32 width;             # default 80
    Option[uint32] depth;     # default None
    bool compact;             # default false
    bool sort_dicts;          # default true
    bool underscore_numbers;  # default false
}
$class: "PrettyPrinter" {
    $fn:"new"(PrettyOptions opt) -> PrettyPrinter;
    $method: "pprint"[T: Debug](&T obj) -> Result[void, PrettyError];
    $method: "pformat"[T: Debug](&T obj) -> str;
    $method: "isreadable"[T: Debug](&T obj) -> bool;
    $method: "isrecursive"[T: Debug](&T obj) -> bool;
    $method: "format"[T: Debug](&T obj, &Context ctx, uint32 maxlevels, uint32 level) -> (str, bool, bool);   # (repr, readable, recursive); overridable hook
}
```

pprint public variables: none. Dispatch table of per-type `_pprint_*` methods is internal; Vetra dispatches on `Debug` implementors and the built-in container types (`list map set frozen_set tuple str bytes ordered_map counter default_map deque chain_map user_*`).

### 2.2 reprlib

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `aRepr` | `$const A_REPR: Repr` | shared default instance |
| `repr(obj)` | `bounded_repr[T: Debug](&T obj) -> str` | uses `A_REPR` |
| `recursive_repr(fillvalue)` | `$attr recursive_repr(str fillvalue)` | decorator marks a `Debug::fmt` so re-entry on the same value yields `fillvalue` (default `...`) |
| `Repr` | class below | |

```vetra
$class: "Repr" {
    $attr: maxlevel: uint32;      # 6
    $attr: maxtuple: uint32;      # 6
    $attr: maxlist: uint32;       # 6
    $attr: maxarray: uint32;      # 5
    $attr: maxdict: uint32;       # 4
    $attr: maxset: uint32;        # 6
    $attr: maxfrozenset: uint32;  # 6
    $attr: maxdeque: uint32;      # 6
    $attr: maxstring: uint32;     # 30
    $attr: maxlong: uint32;       # 40
    $attr: maxother: uint32;      # 30
    $attr: fillvalue: str;        # "..."
    $attr: indent: Option[uint32];
    $fn:"new"() -> Repr;
    $method: "repr"[T: Debug](&T obj) -> str;
    $method: "repr_one"[T: Debug](&T obj, uint32 level) -> str;     # per-type hook, overridable
    $method: "repr_string"(str x, uint32 level) -> str;
    $method: "repr_int"(bigint x, uint32 level) -> str;
    $method: "repr_instance"[T: Debug](&T x, uint32 level) -> str;
    $method: "repr_list"(slice x, uint32 level) -> str;
    $method: "repr_tuple"(tuple x, uint32 level) -> str;
    $method: "repr_set"(set x, uint32 level) -> str;
    $method: "repr_frozenset"(frozen_set x, uint32 level) -> str;
    $method: "repr_dict"(map x, uint32 level) -> str;
    $method: "repr_deque"(deque x, uint32 level) -> str;
    $method: "repr_array"(array x, uint32 level) -> str;
}
```

`repr_float`-style entries are not present in Python; floats go through `repr_instance` (float gate).

## 3. Error band

Band `PrettyError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_PRETTY_BAD_WIDTH` | `width` is zero, or `indent` negative |
| `ERR_PRETTY_BAD_DEPTH` | `depth` zero |
| `ERR_PRETTY_WRITE_FAILED` | stream write failure (wraps the io error) |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| per-type private dispatch (`_pprint_*`, `_dispatch`) | not public; `format` hook is the single extension point |
| `underscore_numbers` | supported for integers; floats float gate |
| object addresses in recursion marker | stable per-process id from std-hash `id` |
| `dataclass`/`$struct` values | pretty-printed field per line (`Name(field=...)`) via derived `Debug` |

## 5. Examples

```vetra
$var: PrettyOptions o <- PrettyOptions { indent: 2u, width: 40u, depth: None, compact: false, sort_dicts: true, underscore_numbers: false };
$var: str s <- pformat(&data, o);
$var: Repr r <- Repr::new(); r.maxlist = 3u;
assert_eq(r.repr(&[1, 2, 3, 4, 5]), "[1, 2, 3, ...]");
```

## 6. Tests

1. Width wrapping at 20/40/80 for nested list/map; `compact` packs short items.
2. `sort_dicts` true/false; `depth` replaces deep levels with `...`.
3. `is_recursive` and `safe_repr` on a self-referential graph; `is_readable` false for it.
4. `Repr` limits per attribute (`maxstring` middle-ellipsis, `maxlist`, `maxdict`, `maxlong`).
5. `recursive_repr` returns `fillvalue` on re-entry.
6. Errors: zero width/depth.


## Additional source libraries: terminal output (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `prettytable` | ascii tables | pretty print module table printer |
| `chalk` | terminal colors | pretty print module ansi styles |
| `bubbletea` | terminal ui framework | tui kit of the devtools modules (owned elsewhere) |
| `lipgloss` | terminal styling | pretty print module styles |
| `glamour` | markdown rendering in terminals | text markdown module renderer |
