# text_locale: gaps

| Item | Status |
| :--- | :--- |
| plural rule evaluator, .mo parser, gettext, ngettext, pgettext key, domains | done over in-memory bytes |
| find_catalog language expansion | done (`loc_expand_lang`); file search blocked: fs |
| translation, install, NullTranslations/GnuTranslations classes, fallback chains | blocked: classes, file reads (stubs) |
| locale C and POSIX behaviour, langinfo table, coll, atoi, normalize (small alias set) | subset |
| other locales, LOCALE_ALIAS and WINDOWS_LOCALE tables, localeconv for non C locales | blocked: platform locale data |
| atof, format_string, currency, locale_str | blocked: f64, Decimal (stubs) |
| stringprep C and B.1 and D.1 tables | done |
| stringprep A.1 (unassigned), D.2, B.2 and B.3 full folding | subset: A.1 always false, D.2 partial ranges, folding ASCII and Latin-1 only |

Rigorous tests needed later: Polish and Arabic plural rules, big endian catalog, truncation, every stringprep boundary, full folding tables.
