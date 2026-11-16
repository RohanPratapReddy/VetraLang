# TEXT INTERNATIONALIZATION LIBRARY ($std::text_locale)

- **NOTE**: Covers Python `gettext`, `locale` and `stringprep` (public constants, functions, classes only). Message catalogs and table lookups are `COMPUTE`; catalog file reads are `ASYNC` through the io library.
- **NOTE**: Snake_case, no digits/hyphens in identifiers: the RFC 3454 tables are named by meaning, not by number (section 2.5).

## 1. Purpose and dependencies

Translate messages through GNU `.mo` catalogs, query and format with locale conventions, and apply the RFC 3454 stringprep tables. Depends on `std-strings-and-format-library.md`, `std-string-methods-library.md` (Unicode classes, normalization), `std-io-library.md` (`Reader`), `std-fs-library.md` (catalog search), `std-os-services-library.md` (environment variables `LANGUAGE`, `LC_ALL`, `LC_MESSAGES`, `LANG`), `std-platform-info-library.md`.

## 2. Python-to-Vetra mapping

### 2.1 gettext (functions)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `gettext(message)` | `get_text(str message) -> str` | uses the installed domain and translations |
| `ngettext(singular, plural, n)` | `n_get_text(str singular, str plural, uint64 n) -> str` | plural rule from catalog header |
| `pgettext(context, message)` | `p_get_text(str context, str message) -> str` | context separated by `0x04` |
| `npgettext(context, singular, plural, n)` | `np_get_text(str context, str singular, str plural, uint64 n) -> str` | |
| `dgettext(domain, message)` `dngettext` `dpgettext` `dnpgettext` | `d_get_text(str domain, str message) -> str`; `dn_get_text`; `dp_get_text`; `dnp_get_text` | domain explicit |
| `lgettext`, `ldgettext`, `lngettext`, `ldngettext` | none | removed in Python 3.11; not provided |
| `textdomain(domain)` | `text_domain(Option[str] domain) -> str` | sets/returns current domain (default `messages`) |
| `bindtextdomain(domain, localedir)` | `bind_text_domain(str domain, Option[&Path] locale_dir) -> Option[Path]` | |
| `bind_textdomain_codeset` | none | removed in Python 3.11 |
| `find(domain, localedir, languages, all)` | `find_catalog(str domain, Option[&Path] locale_dir, Option[slice[str]] languages, bool all <- false) -> $list[Path]` | language expansion (`en_US.UTF-8` to `en_US`, `en`) |
| `translation(domain, localedir, languages, class_, fallback)` | `translation(str domain, Option[&Path] locale_dir, Option[slice[str]] languages, bool fallback <- false) -> Result[Translations, TextI18nError]` | `ERR_I18N_NO_CATALOG` when none and no fallback |
| `install(domain, localedir, names)` | `install_translations(str domain, Option[&Path] locale_dir) -> Result[void, TextI18nError]` | sets the process default; per-task override via `translation` value |
| `c2py(plural)` | `compile_plural(str expr) -> Result[PluralRule, TextI18nError]` | safe C-expression subset (no code execution); `ERR_I18N_BAD_PLURAL` |
| `Catalog` (alias of `translation` use) | `translation` | |

### 2.2 gettext (classes)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `NullTranslations(fp)` | `$cls: "NullTranslations" { $fn:"new"(Option[&mut Reader] fp) -> NullTranslations; }` | returns the message unchanged |
| `.add_fallback(fallback)` | `$method:"add_fallback"(Translations fb) -> void` | chain |
| `.gettext` `.ngettext` `.pgettext` `.npgettext` | `$method:"get_text"(str) -> str`; `n_get_text`; `p_get_text`; `np_get_text` | |
| `.info()` | `$method:"info"() -> &$map[str, str]` | catalog header |
| `.charset()` | `$method:"charset"() -> Option[str]` | |
| `.install(names)` | `$method:"install"() -> void` | |
| `GNUTranslations(fp)` | `$cls: "GnuTranslations" : NullTranslations { $fn:"parse"(&mut Reader fp) -> Result[GnuTranslations, TextI18nError]; }` | little/big endian magic checked; bad magic `ERR_I18N_BAD_CATALOG` |
| `GNUTranslations._parse` | internal (`parse`) | catalog charset decoded to UTF-8 once |

Module variables: `LE_MAGIC`, `BE_MAGIC` (`uint32` catalog magic, `0x950412de` little endian, `0xde120495` big endian) and `CONTEXT` (`"%s\x04%s"` format) are exposed as `$const` values `LE_MAGIC`, `BE_MAGIC`, `CONTEXT_FORMAT`.

### 2.3 locale (variables)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `LC_CTYPE LC_COLLATE LC_TIME LC_MONETARY LC_NUMERIC LC_MESSAGES LC_ALL` | `enum LocaleCategory { Ctype, Collate, Time, Monetary, Numeric, Messages, All }` | native integer values per platform |
| `CHAR_MAX` | `$const CHAR_MAX: int32` | sentinel in `localeconv` grouping |
| `nl_langinfo` keys: `CODESET D_T_FMT D_FMT T_FMT T_FMT_AMPM AM_STR PM_STR DAY_1..7 ABDAY_1..7 MON_1..12 ABMON_1..12 RADIXCHAR THOUSEP YESEXPR NOEXPR CRNCYSTR ERA ERA_D_T_FMT ERA_D_FMT ERA_T_FMT ALT_DIGITS` | `enum LangInfo { CodeSet, DateTimeFormat, DateFormat, TimeFormat, TimeFormatAmPm, AmString, PmString, Day(uint8), AbbrevDay(uint8), Month(uint8), AbbrevMonth(uint8), RadixChar, ThousandsSep, YesExpr, NoExpr, CurrencyStr, Era, EraDateTimeFormat, EraDateFormat, EraTimeFormat, AltDigits }` | day/month by index in a variant payload instead of numbered names; platform-only keys give `ERR_I18N_PLATFORM` |
| `locale_alias` `locale_encoding_alias` `windows_locale` | `$const LOCALE_ALIAS: $map[str, str]`, `LOCALE_ENCODING_ALIAS`, `WINDOWS_LOCALE: $map[uint32, str]` | normalization tables |

### 2.4 locale (functions and classes)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `setlocale(category, locale)` | `set_locale(LocaleCategory cat, Option[str] name) -> Result[str, TextI18nError]` | process-wide, `unsafe` under threads: returns/records a per-task `LocaleContext` preferred; `ERR_I18N_UNSUPPORTED_LOCALE` |
| `localeconv()` | `locale_conv() -> LocaleConv` | `LocaleConv` struct: `decimal_point thousands_sep grouping int_curr_symbol currency_symbol mon_decimal_point mon_thousands_sep mon_grouping positive_sign negative_sign int_frac_digits frac_digits p_cs_precedes p_sep_by_space n_cs_precedes n_sep_by_space p_sign_posn n_sign_posn` |
| `nl_langinfo(option)` | `lang_info(LangInfo key) -> Result[str, TextI18nError]` | |
| `getlocale(category)` | `get_locale(LocaleCategory cat <- Ctype) -> (Option[str], Option[str])` | (language code, encoding) |
| `getdefaultlocale()` / `getpreferredencoding(do_setlocale)` | `get_default_locale() -> (Option[str], Option[str])`; `get_preferred_encoding(bool do_set_locale <- true) -> str` | `getdefaultlocale` deprecated in Python; provided for parity |
| `getencoding()` | `get_encoding() -> str` | UTF-8 default |
| `normalize(localename)` | `normalize_locale(str name) -> str` | |
| `strcoll(a,b)` `strxfrm(s)` | `str_coll(str a, str b) -> int32`; `str_xfrm(str s) -> str` | |
| `format_string(f, val, grouping, monetary)` | `format_string(str fmt, &FormatArgs val, bool grouping <- false, bool monetary <- false) -> Result[str, TextI18nError]` | float conversions behind the float gate |
| `currency(val, symbol, grouping, international)` | `currency(Decimal val, bool symbol <- true, bool grouping <- false, bool international <- false) -> Result[str, TextI18nError]` | |
| `str(float)` | `locale_str(f64 val) -> str` | float gate |
| `atof(s, func)` `atoi(s)` | `locale_atof(str s) -> Result[f64, TextI18nError]`; `locale_atoi(str s) -> Result[int64, TextI18nError]` | |
| `delocalize(s)` `localize(s, grouping, monetary)` | `delocalize(str s) -> str`; `localize(str s, bool grouping <- false, bool monetary <- false) -> str` | |
| `resetlocale` | none | removed in Python 3.13 |
| `gettext`, `dgettext`, `dcgettext`, `textdomain`, `bindtextdomain`, `bind_textdomain_codeset` (libc wrappers) | `libc_get_text`, `libc_d_get_text`, `libc_dc_get_text` map to the section 2.1 names; platform libc catalog access is optional | |
| `Error` | `ERR_I18N_UNSUPPORTED_LOCALE` | |

### 2.5 stringprep (functions; RFC 3454)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `in_table_a1` | `in_table_unassigned(uint32 cp) -> bool` | Unicode 3.2 unassigned |
| `in_table_b1` | `in_table_commonly_mapped_to_nothing(uint32 cp) -> bool` | |
| `map_table_b2` `map_table_b3` | `map_table_nfkc_case_fold(uint32 cp) -> str`; `map_table_case_fold(uint32 cp) -> str` | |
| `in_table_c11` `in_table_c12` `in_table_c11_c12` | `in_table_ascii_space`; `in_table_non_ascii_space`; `in_table_space` | |
| `in_table_c21` `in_table_c22` `in_table_c21_c22` | `in_table_ascii_control`; `in_table_non_ascii_control`; `in_table_control` | |
| `in_table_c3` `in_table_c4` `in_table_c5` | `in_table_private_use`; `in_table_non_character`; `in_table_surrogate` | |
| `in_table_c6` `in_table_c7` `in_table_c8` `in_table_c9` | `in_table_inappropriate_plain_text`; `in_table_inappropriate_canonical`; `in_table_change_display`; `in_table_tagging` | |
| `in_table_d1` `in_table_d2` | `in_table_bidi_right_to_left`; `in_table_bidi_left_to_right` | |

All take `uint32 cp` (code point) and return `bool` (maps return the replacement string). `stringprep` has no public variables or classes.

## 3. Error band

Band `TextI18nError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_I18N_NO_CATALOG` | no `.mo` found and no fallback |
| `ERR_I18N_BAD_CATALOG` | bad magic, truncated table, bad charset |
| `ERR_I18N_BAD_PLURAL` | plural expression outside the safe subset |
| `ERR_I18N_UNSUPPORTED_LOCALE` | `set_locale` with an unavailable name |
| `ERR_I18N_PLATFORM` | platform-only key or function |
| `ERR_I18N_PARSE_NUMBER` | `locale_atof`/`locale_atoi` failure |
| `ERR_I18N_FORMAT` | `format_string` bad specifier |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| process-global locale | `set_locale` is documented as process-wide; library code must use an explicit `LocaleContext` argument; global setter is `unsafe` under threads |
| plural expressions | parsed to a bounded arithmetic AST, never evaluated as code |
| removed Python names (`lgettext` family, `bind_textdomain_codeset`, `resetlocale`) | not provided |
| `getdefaultlocale` | provided as deprecated parity |
| Windows-only locale tables | provided as data; no registry access |

## 5. Examples

```vetra
bind_text_domain("app", Some(&Path::new("/usr/share/locale")));
text_domain(Some("app"));
$var: Translations t <- translation("app", None, Some(["de"]), true)?;
println(t.n_get_text("one file", "many files", 3));
assert(in_table_ascii_space(0x20u));
```

## 6. Tests

1. Parse a little-endian and a big-endian `.mo`; bad magic and truncation.
2. Plural rules for English, Polish, Arabic; unsafe expression rejected.
3. `pgettext` and context lookup; fallback chain via `add_fallback`.
4. `find_catalog` language expansion and `all` flag.
5. `locale_conv` fields in the `C` locale; `format_string`, `currency`, `locale_atof`, `delocalize`.
6. `get_locale`/`normalize_locale` tables.
7. Each stringprep table: boundary code points in/out; both map tables.
