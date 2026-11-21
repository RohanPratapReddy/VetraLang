# text_locale: gaps

| Item | Status |
| :--- | :--- |
| plural rule evaluator, .mo parser, gettext, ngettext, pgettext, npgettext, domains | done (bytes in memory: `loc_mo_*`; chains of catalogs: `loc_tr_*`) |
| find (language expansion and file search), translation (with fallback, chains), install | done (`translations.vtra`; `loc_find_catalog`, `loc_translation`, `loc_install_translations`, `loc_gettext` and the plural and context forms), tested against real catalogs of the host and the reference gettext |
| NullTranslations/GnuTranslations classes | out-of-scope: classes; the `Translations` record is the value, a record with no catalog is the null translation |
| locale C and POSIX behaviour, langinfo table, coll, atoi, normalize (small alias set) | subset |
| atof, locale.str, format_string, currency | done (`numeric.vtra`; exact float text through decimal_float; currency follows the reference algorithm over a `MonetaryConv` record) |
| other locales (set_locale of a name other than C, POSIX, C.UTF-8), LOCALE_ALIAS and WINDOWS_LOCALE tables, localeconv for non C locales | blocked: the platform locale data (the C library locale archive format) is not read; `loc_set_locale` answers `ERR_I18N_UNSUPPORTED_LOCALE` and the C locale is the only active one, so `loc_currency` answers the reference error for the C locale |
| stringprep C and B.1 and D.1 tables | done |
| stringprep A.1 (unassigned), D.2, B.3 and B.2 | done: data driven from the Unicode 3.2 database (`stringprep_tables.vtra`), counts and checksums equal the reference module over the whole code space |

Capacities and limits: a catalog set holds up to four files in the caller store; the installed record has a 262144 byte store; `loc_format_string` takes lists of int64 and float64 arguments (no `%s`, no `*`); the environment is read once from `/proc/self/environ` (32 KiB).
