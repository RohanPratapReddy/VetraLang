# pretty_print: interfaces

Facade `../pretty_print.vtra`; import `$import: $sc::pretty_print;`. Level 1. Text goes into a caller byte buffer; writers return the new position (a position above the buffer length means too small). Number scratch is module global (single threaded).

* `options`: `PrettyOptions` (+ `pretty_options_default/pp/validate`), `PrettyPrinter` record. Statuses 0 ok, 1 bad width, 2 bad depth, 3 write failed.
* `pformat`: `pformat_ints(items, &opt, out, *out_len)`, `pformat_ints_at_level`, `pretty_is_readable_ints`, `pretty_is_recursive_ints`.
* `repr`: `Repr` limits, `repr_new`, `repr_int`, `repr_string`, `repr_list_ints`, `repr_level_exceeded`.
* `buffer`: `pp_put_*`, `pp_int_text`, `pp_recursion_marker`.

`floatrepr` (level 6): `repr_float_fixed(float64, digits, &[uint8] out) -> uint64`.
