# HTML ENTITIES LIBRARY ($std::html_entities)

- **NOTE**: Covers Python `html.entities` (public constants, functions, classes only): `html5`, `name2codepoint`, `codepoint2name`, `entitydefs`. Pure `COMPUTE`, static data.
- **NOTE**: Snake_case, no dunder names. Extends the markup parsing of `std-file-xml-html-library.md` (the `html`/`html.parser` side); this document owns the entity tables.

## 1. Purpose, layering, internals
Named character reference tables used by the HTML escaper, unescaper and parser. Reference: CPython `Lib/html/entities.py` builds `name2codepoint` (the 252 HTML 4.01 entities), `codepoint2name` (its inverse), `entitydefs` (name -> one-character string, Latin-1 range as characters and the rest as `&#N;` references) and `html5` (the 2231 HTML 5 names, keys with and without the closing `;`, values possibly two characters) from literal dicts. `html.unescape` consults `html5` with the longest-prefix rule for names without `;` and numeric references with the Windows-1252 replacement table.

## 2. Python-to-Vetra mapping
### 2.1 Variables
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `name2codepoint` | table text `html_entity_table()` ("name:code" separated by spaces) with `html_entity_codepoint(name, &cp)`, `html_entity_count()`, `html_entity_name_at(k, out)` | built (252 entries, checked against CPython) |
| `codepoint2name` | `html_entity_name(cp, out, &len)` | built |
| `entitydefs` | derived: `html_entity_codepoint` gives the code point; the character or `&#N;` text is produced by the caller's UTF-8 encoder | subset |
| `html5` | stub: the 2231 names (incl. multi-character values) are not embedded; `ERR_HTML_ENTITY_UNKNOWN` for names outside HTML 4 | stub, data set pending |
### 2.2 Functions and classes
The module has no public function or class. Vetra adds `html_entity_unescape_one(text, &cp, &used)` for one `&name;`, `&#N;` or `&#xH;` reference (the building block of `html.unescape`; no Windows-1252 remapping and no semicolon-less names yet).
## 3. Error band
`ERR_HTML_ENTITY_UNKNOWN` 1, `ERR_HTML_ENTITY_FULL` 2 (registry assigns).
## 4. Reverse engineered design in Vetra code format
```vetra
$const: Map[str, uint32] NAME2CODEPOINT <- {"AElig": 198, "Aacute": 193 /* ... 252 entries */};
$fn:"codepoint_to_name"(uint32 cp) -> Option[str];
$fn:"unescape"(str s) -> $string;      # html.unescape: longest HTML 5 prefix, numeric rules, 1252 table
```
## 5. Edge cases and notes
Names are case sensitive (`Alpha` 913, `alpha` 945). Several code points have one name in `codepoint2name` (the later table entry wins in the reference; the HTML 4 table has no duplicates). Numeric references above 0x10FFFF are rejected. Security: lookups are bounded scans, no allocation; unescaping must never be applied twice to untrusted input.
## 6. Test plan
`tests/stdlib/misc_modules/html_entities_basic`: count 252, lookups both ways, case sensitivity, unknown names, numeric references. Later: full round trip of all 252 against CPython, the HTML 5 table, 1252 replacements.
