# text_locale: interfaces

Facade `vpi.vtra` (level 6); import `$import: $sc::text_locale;` (`--root sc=<vetra>/std/core`, and `--root stdlib=<vetra>/std/core` for the io module it uses). Text goes to caller buffers (`&[uint8]`) and returns the length (`-1` short buffer); other statuses are minus an `ERR_I18N_*` value (`NO_CATALOG` 1, `BAD_CATALOG` 2, `BAD_PLURAL` 3, `UNSUPPORTED_LOCALE` 4, `PLATFORM` 5, `PARSE_NUMBER` 6, `FORMAT` 7, `BUFFER_SHORT` 9; 8 is retired).

| Part | Exports |
| :--- | :--- |
| `plural` | `loc_plural_eval(expr, n, &idx)` (safe C subset, never code), `loc_compile_plural`, `loc_plural_header`, `loc_plural_default` |
| `catalog` | `loc_mo_open/entry/find/form/info/gettext/ngettext` (little and big endian .mo), `loc_context_key`, `loc_text_domain_set/get`, `loc_bind_text_domain`, `loc_bound_dir`, `loc_expand_lang` |
| `translations` | `Translations`, `loc_translations_init`, `loc_find_catalog`, `loc_translation`, `loc_tr_gettext/pgettext/ngettext/npgettext/info`, `loc_install_translations`, `loc_gettext/pgettext/ngettext/npgettext` |
| `locale` | `LC_*`, `LI_*` keys, `CHAR_MAX`, `LocaleConv`, `loc_set_locale` (C, POSIX, C.UTF-8 only), `loc_locale_conv`, `loc_lang_info`, `loc_get_encoding`, `loc_str_coll/xfrm`, `loc_atoi`, `loc_normalize_locale`, `loc_delocalize/localize` |
| `numeric` | `loc_atof`, `loc_locale_str`, `loc_format_string`, `MonetaryConv`, `loc_currency_with`, `loc_currency` |
| `stringprep`, `stringprep_tables` | `in_table_*` predicates by meaning (code point in, bool out), `map_table_case_fold`, `map_table_nfkc_case_fold`, the range and folding tables |
| `errors` | `ERR_I18N_*` local values (band pending) |
