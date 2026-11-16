# text_locale: interfaces

Facade `../text_locale.vtra`; import `$import: $sc::text_locale;` (`--root sc=<vetra>/std/core/src`). Text goes to caller buffers (`&[uint8]`) and returns the length (`-1` short buffer); other statuses are minus an `ERR_I18N_*` value. Catalogs are byte slices; strings are returned as start/end offsets into them.

| Part | Exports |
| :--- | :--- |
| `plural` | `loc_plural_eval(expr, n, &idx)` (safe C subset, never code), `loc_compile_plural`, `loc_plural_header`, `loc_plural_default` |
| `catalog` | `loc_mo_open/entry/find/form/info/gettext/ngettext` (little and big endian .mo), `loc_context_key`, `loc_text_domain_set/get`, `loc_bind_text_domain`, `loc_expand_lang`; stubs `loc_find_catalog`, `loc_translation`, `loc_install_translations` |
| `locale` | `LC_*`, `LI_*` keys, `CHAR_MAX`, `LocaleConv`, `loc_set_locale` (C, POSIX, C.UTF-8 only), `loc_locale_conv`, `loc_lang_info`, `loc_get_encoding`, `loc_str_coll/xfrm`, `loc_atoi`, `loc_normalize_locale`, `loc_delocalize/localize`; float stubs `loc_atof`, `loc_format_string`, `loc_currency`, `loc_locale_str` |
| `stringprep` | `in_table_*` predicates by meaning (code point in, bool out), `map_table_case_fold`, `map_table_nfkc_case_fold` |
| `errors` | `ERR_I18N_*` local values (band pending) |
