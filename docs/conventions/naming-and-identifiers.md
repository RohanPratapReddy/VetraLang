# NAMING & IDENTIFIERS: STRICT SNAKE_CASE, LEXICAL GRAMMAR, LINT RULES & MIGRATION

- **NOTE**: This specification is the single authority for how Vetra code names things: the exact lexical grammar of an identifier, the casing category of every kind of name, the length limit, the reserved forms, the `$lint` rule set that enforces them, and the migration plan for existing documentation examples. All coding conventions strictly adhere to the **`$xxx`** standard (keywords are `$`-sigil tokens and are never identifiers).
- **NOTE**: **Owner rule A**: Vetra follows **strict snake_case** for its code. Every other statement in the documentation that prescribes `PascalCase`, `camelCase` or mixed case for code identifiers is superseded by this document (Section 14 lists each place); the older text is kept and marked with a note.
- **NOTE**: Three decisions are deliberately open and carry a default: type names `R11-NAME-01`, type parameters `R11-NAME-02`, enum variants `R11-NAME-03` (Section 13). The default is the strict rule: snake_case.
- **NOTE**: The validated symbol set of the Vetra Binary Format ([`../platform/vbf/4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md) Section 3: `[A-Za-z0-9_]`, first symbol not a digit, at most 255 bytes; a rule of DCVBF names only, since plain VBF 2.0 stores **no names at all**) is the identifier alphabet and the maximum length (255 symbols) that this document uses; this document aligns with it and does not change it. The 6-bit packing of the first VBF draft no longer exists as a storage form.

## Table of Contents

1. Scope and Rule Summary
2. Lexical Definition of an Identifier
3. The snake_case Definition (Digits, Acronyms, Units)
4. Reserved and Special Forms (Underscore Tiers)
5. Casing Categories
6. Generics, Labels, `$`-Keywords and Spec-Mandated Names
7. Length Limit and the VBF Validated Symbol Set
8. Keywords, Raw Identifiers and Shadowing of Built-Ins
9. Interaction with FFI, Imports, Generated Code, `$std`, Reflection and Serialization
10. Diagnostics and `$lint` Rules (`naming` Group)
11. Migration Report: Counts in the Existing Examples
12. Migration Procedure and Gates
13. PENDING Register
14. Conflicts with Existing Documents and Supersession Notes
15. Cross-Links

---

# 1. SCOPE AND RULE SUMMARY

## 1.1 What is covered

The rules apply to every identifier a programmer or tool writes in `.vtra` source, in `.vbfs` text, in package manifests (keys are `$xxx` sigils or snake_case) and in generated Vetra code: variables, parameters, functions, methods, fields, modules, packages, files, constants, types, traits, enums, enum variants, aliases, labels, generic parameters and attribute names. They do not apply to text inside string, character and comment literals, to the target names of foreign symbols (Section 9.1), or to the `$xxx` keyword tokens (their spelling is defined by [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)).

## 1.2 Rule summary

| # | Rule | Enforced by |
| :-: | :--- | :--- |
| 1 | Code identifiers are strict snake_case; constants are SCREAMING_SNAKE_CASE (Section 5) | `non_snake_case`, `non_upper_case_globals` (Section 10) |
| 2 | Identifier characters: `a-z A-Z 0-9 _`, ASCII only; no digit first; case-sensitive (Section 2) | lexer (`E0816`; digit start is a numeric literal) |
| 3 | Leading `__` and `_` followed by a capital are reserved (Section 4) | `E0818` |
| 4 | Maximum length 255 symbols (hard), 63 recommended (lint) (Section 7) | `E0817`, `identifier_length` |
| 5 | No keyword as a name; `$xxx` is a token, not a name (Section 8) | `E0801`-class, `E0811`, `E0815` |
| 6 | Built-in names are not shadowed (Section 8.3) | `shadows_builtin` |
| 7 | Foreign names are mapped by attribute, never by loosening the rule (Section 9.1) | `foreign_name_unmapped` |

---

# 2. LEXICAL DEFINITION OF AN IDENTIFIER

## 2.1 Grammar

```ebnf
letter_lower  = "a" | "b" | "c" | "d" | "e" | "f" | "g" | "h" | "i" | "j" | "k" | "l" | "m"
              | "n" | "o" | "p" | "q" | "r" | "s" | "t" | "u" | "v" | "w" | "x" | "y" | "z" ;
letter_upper  = "A" | "B" | "C" | "D" | "E" | "F" | "G" | "H" | "I" | "J" | "K" | "L" | "M"
              | "N" | "O" | "P" | "Q" | "R" | "S" | "T" | "U" | "V" | "W" | "X" | "Y" | "Z" ;
digit         = "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" ;
ident_start   = letter_lower | letter_upper | "_" ;
ident_char    = ident_start | digit ;
raw_ident     = ident_start , { ident_char } ;                       (* maximal run, 1..255 symbols *)

word          = letter_lower , { letter_lower | digit } ;            (* first word of a snake_case name *)
tail_word     = ( letter_lower | digit ) , { letter_lower | digit } ;(* later words may start with a digit *)
snake_name    = word , { "_" , tail_word } ;
upper_word    = letter_upper , { letter_upper | digit } ;
upper_tail    = ( letter_upper | digit ) , { letter_upper | digit } ;
screaming     = upper_word , { "_" , upper_tail } ;
private_name  = "_" , snake_name ;                                   (* Tier 2, leading form *)
copy_skipped  = snake_name , "_" ;                                   (* Tier 2, trailing form *)
```

## 2.2 Constraints on a maximal run

| Constraint | Rule | Diagnostic |
| :--- | :--- | :--- |
| alphabet | only `a-z`, `A-Z`, `0-9`, `_`; the lexer reads the longest such run starting at an `ident_start` | a non-ASCII letter or other symbol adjacent to a run: `E0816` `E_IDENT_NON_ASCII` (Unicode identifiers do not exist; Unicode is legal only in string, character and comment text) |
| first symbol | never a digit; a run starting with a digit is a numeric literal (or a malformed one) | `E0001`-range literal diagnostics (unchanged) |
| no separators | no space, `$`, `@`, `%`, `-`, `.`, `:` inside a run; these are operators or sigils (`$xxx` is a keyword token, `@xxx` an attribute token, `a-b` is a subtraction) | not an identifier error; the token stream simply splits |
| case | identifiers are case-sensitive; `Count`, `count` and `COUNT` are three different names, and the lint warns when two names in one scope differ only by case (`confusable_case`) | `confusable_case` |
| length | 1 to 255 symbols | `E0817` `E_IDENT_TOO_LONG` |
| keywords | a reserved word is never a name (Section 8) | `E0801`-class |
| reserved forms | `___`, leading `__` outside the dunder registry, `_` + capital (Section 4) | `E0818` `E_IDENT_RESERVED_FORM` |
| lone underscore | `_` alone is the discard pattern and is not a name; it cannot be referenced | existing pattern rules |

A run is classified exactly once, by the order of Section 4.3 (it extends the dunder decision procedure of [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section 9.2 and does not replace it).

## 2.3 Examples

```vetra
$fn:"utf8_decode"(&str text) -> int32 {
    $var: int32 sha256_len <- 32;
    $var: int32 x86_64_flag <- 1;
    $ret sha256_len;
}
```

| Spelling | Valid? | Reason |
| :--- | :-: | :--- |
| `utf8_decode`, `sha256_hash`, `x86_64_flags`, `bls12_381_pairing` | yes | digits inside words; a later word may start with a digit |
| `8bit_mode`, `9lives` | no | starts with a digit (numeric literal) |
| `get-value`, `a::b`, `$x` as a name, `@x` as a name | no | `-`, `::`, `$`, `@` are not identifier symbols |
| `naïve`, `变量` | no (`E0816`) | non-ASCII |
| `_scratch` | yes | Tier 2 soft private (Section 4.1) |
| `__scratch`, `_Scratch` | no (`E0818`) | reserved forms (Section 4.2) |

---

# 3. THE snake_case DEFINITION (DIGITS, ACRONYMS, UNITS)

## 3.1 Definition

A **snake_case name** is a sequence of **words** joined by **single** underscores (`snake_name` of Section 2.1):

1. every letter is lowercase ASCII;
2. the **first word** starts with a letter;
3. a **later word** may start with a letter or a digit and consists of lowercase letters and digits (`x86_64`, `sha3_256`, `bls12_381`, `mat_4x4`);
4. there is **no leading underscore, no trailing underscore and no consecutive underscores**, except the reserved Tier 2 forms of Section 4.1 (one leading `_`, or one trailing `_`, never both on a plain name);
5. a digit run is never separated from the letters before it: `sha256`, not `sha_256`, and `utf8`, not `utf_8`. A separating underscore before a digit run is allowed and is the right spelling when the digits are an independent number (`x86_64`, `sha3_256`).

## 3.2 Digit-adjacent words

| Wanted meaning | Spelling | Note |
| :--- | :--- | :--- |
| UTF-8 decoder | `utf8_decode` | digits glued to the word they belong to |
| SHA-256 hash | `sha256_hash` | |
| SHA-3 with 256-bit output | `sha3_256` | second number is its own word |
| x86-64 flags | `x86_64_flags` | |
| 4 by 4 matrix | `mat_4x4` | `4x4` is one word (letters and digits) |
| 128-bit integer helper | `int128_add` | primitive type names (`int128`) are spec-mandated and already conform |

## 3.3 Acronyms and initialisms are ordinary words

An acronym is lowercased like any other word and is separated from its neighbours by underscores: `http_client`, not `HTTPClient` or `httpClient`; `ssl_context`, `tls_version`, `nd_array` (not `NDArray`), `kd_tree` (not `KDTree`), `os_csprng`, `io_error`. A name never contains a run of two or more uppercase letters unless it is a SCREAMING_SNAKE_CASE name (Section 5). Where the source style joins an acronym to the next word without a case change (`SSHException`), the mechanical conversion of Section 12.2 splits before the last uppercase letter of the run when a lowercase letter follows (`ssh_exception`).

## 3.4 Units and single letters

Unit and variable suffixes are lowercase: `temp_k`, `pressure_pa`, `order_n`, not `temp_K`, `pressure_Pa`, `order_N`. Mathematical single-letter names are lowercase (`x`, `a`, `h_s`) unless they name a constant. Where two names would differ only by case after lowering (`m` metre and `M` mega), the author spells the unit out (`length_m`, `mass_mega`); the migration tool reports such collisions instead of resolving them (Section 12.3 gate G3).

## 3.5 Examples

```vetra
$struct: http_client {
    $field: int32 retry_count;
    $field: int32 tls_version;
    $field: int32 sha256_len;
}

$const: int32 MAX_RETRY_COUNT <- 5;
$const: int32 SHA256_BLOCK_LEN <- 64;
```

---

# 4. RESERVED AND SPECIAL FORMS (UNDERSCORE TIERS)

This section keeps the six-tier partition of [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section 1.2 and the visibility rules of [`imports-and-exports.md`](imports-and-exports.md) Section 7 unchanged; it only adds the owner's C-style reserved forms.

## 4.1 Allowed underscore forms

| Form | Meaning (existing, unchanged) | Example |
| :--- | :--- | :--- |
| `snake_name` | Tier 1 standard identifier | `compute_total` |
| `_snake_name` | Tier 2 module-private (skipped by `$export:$all`; explicit export is `W_EXPORT_PRIVATE_SYMBOL`, `[WARN 401]`). It is the convention for internal helpers | `_compute_helper` |
| `snake_name_` | Tier 2 trailing form: skipped on instantiated object copy unless explicitly passed | `cache_` |
| `$_member`, `member_$`, `$_member_$` | Tier 5 class anti-dunder sigils (tokens, not identifiers) | `$_secret` |
| `__registered_name__` | Tier 6 engine dunder: closed registry, Phase-0 only, never in user code | `__pipeline__` |
| `_` | discard pattern | `for (($tuple[&uint64, &float64]) (_, v) in series)` |

There is **no** new meaning for a leading underscore: the documentation defines `_x` as module-private, not as "unused". A binding that is unused is reported by `unused_variables` irrespective of its spelling unless the owner of the lint rules decides otherwise (`R11-NAME-06`, Section 13).

## 4.2 Reserved forms

| Form | Reserved for | User declaration | Diagnostic |
| :--- | :--- | :--- | :--- |
| `__name__` registered in the closed registry | Phase-0 engine controls | only the engine registry binds them | `E0801`..`E0808` as in the dunder document |
| `__name__` not in the registry | the registry owner | forbidden | `E0805` `E_UNREGISTERED_DUNDER` (unchanged) |
| `__name` (leading double underscore, no trailing pair) | compiler-synthesized Tier 3 symbols | forbidden to declare; never exportable | **`E0818` `E_IDENT_RESERVED_FORM`** on a user declaration; `ERR_MOD_501` on export (unchanged) |
| `_Name` (underscore followed by a capital letter) | compiler, standard library and engine use (C99 7.1.3 style) | forbidden | **`E0818`** |
| `___` or more consecutive underscores | nothing | forbidden | lexer error, `E0001`-range (unchanged, dunder doc Section 9.2 step 1) |
| consecutive underscores inside a name (`a__b`) | nothing | forbidden | `E0818` |

The `_Name` rule narrows the pattern `^_[a-zA-Z0-9_]+$` of Tier 2: only `_` followed by a **lowercase letter or digit** is a soft-private name (Section 14, item 3).

## 4.3 Classification order (extension of the dunder procedure)

The compiler classifies a run in this order and reports the first failure:

| Step | Test | Result |
| :-: | :--- | :--- |
| 1 | non-ASCII neighbour | `E0816` |
| 2 | length over 255 | `E0817` |
| 3 | the dunder procedure (`___`, `__x__` forms, registry, scope) | `E0001`-range, `E0801`..`E0808` |
| 4 | leading `__` without trailing pair, `_` + capital, inner `__` | `E0818` |
| 5 | keyword spelling in a declaration position | `E0801`-class |
| 6 | pass: Tier 1 or Tier 2 name; the casing lints of Section 10 run afterwards | lint |

---

# 5. CASING CATEGORIES

## 5.1 Table

| Kind of name | Casing | Lint | Example | Status |
| :--- | :--- | :--- | :--- | :--- |
| variables, parameters, locals | snake_case | `non_snake_case` | `retry_count` | normative |
| functions, methods, routines, closures bound to a name | snake_case | `non_snake_case` | `compute_total` | normative |
| fields (struct, class, enum payload) | snake_case | `non_snake_case` | `block_size` | normative |
| modules, packages, crates, namespaces | snake_case | `non_snake_case` | `net_codec` | normative |
| source files and directories | snake_case plus the extension (`.vtra`, `.vbf`, `.vbfs`) | `non_snake_case_file` | `fast_path.vtra` | normative |
| package names in manifests and the registrar | snake_case (digits allowed after the first word) | `non_snake_case` | `lib_sha256` | normative |
| constants (`$const`, `$static` read-only, `$comptime` values), const generic parameters | SCREAMING_SNAKE_CASE | `non_upper_case_globals` | `MAX_RETRY_COUNT` | normative |
| types: `$struct`, `$cls`, `$enum`, `$trait`, `$stmac` state structs, type aliases | **snake_case (default)** | `non_snake_case_types` | `http_client` | **PENDING `R11-NAME-01`** |
| enum variants (payload-free or with payload) | **snake_case (default)** | `non_snake_case_variants` | `ident_tier::engine_dunder` | **PENDING `R11-NAME-03`** |
| type parameters (`$list[T]`) | **snake_case (default)** | `non_snake_case_type_params` | `$list[elem]` | **PENDING `R11-NAME-02`** |
| attributes and decorators | snake_case | `non_snake_case` | `@link_name` | normative |
| loop and block labels | snake_case | `non_snake_case` | `'outer_loop` | normative |
| error codes and registry variants | SCREAMING_SNAKE_CASE (`ERR_<LIB>_<REASON>`) | `non_upper_case_globals` | `ERR_NET_TIMEOUT` | normative (already the rule) |
| lint names, `--feature` names, profile keys | snake_case | n/a | `non_snake_case` | normative |

The owner's reference text (C, Python) lists PascalCase for classes; Vetra does **not** adopt it in the default because the language is strict snake_case. If the owner confirms PascalCase for types, `R11-NAME-01` flips: only the rows marked PENDING change, and the lints `non_snake_case_types`, `non_snake_case_variants` and `non_snake_case_type_params` become `non_camel_case_types`-style checks with the same ids (Section 10.2).

## 5.2 Examples

```vetra
$const: int32 MAX_SESSIONS <- 64;

$enum: link_state : u8 {
    down = 0,
    up = 1,
    degraded = 2
}

$struct: link_stats {
    $field: int64 rx_bytes;
    $field: int64 tx_bytes;
    $field: link_state state;
}

$fn:"link_is_usable"(link_stats stats) -> bool {
    $ret stats.state == link_state::up;
}
```

---

# 6. GENERICS, LABELS, `$`-KEYWORDS AND SPEC-MANDATED NAMES

## 6.1 Table of special categories

| Category | Rule | Examples | Note |
| :--- | :--- | :--- | :--- |
| type parameters | snake_case, short (`t`, `k`, `v`, `elem`, `key_ty`); default of `R11-NAME-02` | `$list[elem]`, `$dict[key, val]` | the existing text uses `T`, `K`, `V`; those are non-conforming only if `R11-NAME-02` keeps the default (Section 14) |
| const generic parameters | SCREAMING_SNAKE_CASE (they are constants) | `$vec[f64, LANES]`, `N` | a single capital letter is valid SCREAMING |
| lifetime / region names | snake_case | `'src_region` | |
| loop labels | `'` + snake_case | `'outer_loop` | the label sigil is the quote; the rest is an identifier |
| `$`-keywords | spelling is fixed by the keyword table, written lowercase or snake_case, never subject to the casing lints | `$fn`, `$struct`, `$ret`, `$comptime`, `$cslf` | a `$xxx` is a token; user names never start with `$` |
| `@`-attributes | snake_case | `@no_mangle`, `@error_band` | |
| primitive types | spelling fixed by the datatype tables; all lowercase letters plus digits, so they already conform | `int64`, `uint8`, `float32`, `bool`, `str`, `u8` | never renamed |
| error codes | `E####` numeric, `ERR_*` symbolic: fixed by the registry | `E0816`, `ERR_MOD_501` | exempt from every casing lint |
| registry enums (`@error_band` enums such as `CliToolError`, `Errc`) | **frozen** until `R11-NAME-01` is decided; the registry checker keys on these spellings | `CliToolError` | spec-mandated; the migration tool must not touch them (Section 12.3 gate G5) |
| prelude names `Result`, `Option`, `Some`, `None`, `Ok`, `Err`, `Self`, `Fn`, `Any` | **frozen** until `R11-NAME-01` and `R11-NAME-03` are decided; default spellings `result`, `option`, `some`, `none`, `ok`, `err`, `self_type`, `fn_type`, `any` | `Result[T, E]` | the compiler accepts the old spellings through a deprecation alias for one edition after the decision |
| dunder registry names | spelling fixed by the registry (`__pipeline__`) | | Section 4.2 |
| `ERR_<LIB>_<REASON>` enum variants | SCREAMING, unchanged | `ERR_FFI_001` | |

## 6.2 Example

```vetra
$fn:"first_or"(&[elem] items, elem fallback) -> elem {
    $ret fallback;
}

$const: int32 DEFAULT_LANES <- 8;
```

---

# 7. LENGTH LIMIT AND THE VBF VALIDATED SYMBOL SET

## 7.1 The limit

| Limit | Value | Source | Diagnostic |
| :--- | :--- | :--- | :--- |
| hard maximum, any name (identifier) | **255 symbols** | the VBF validated-symbol-set rule "a name has at most 255 bytes" (now a DCVBF name-table rule; [`../platform/vbf/4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md) Section 3) | `E0817` `E_IDENT_TOO_LONG` |
| recommended maximum | **63 symbols** (the C99 count of guaranteed significant characters for internal identifiers) | portability to C and linker backends | lint `identifier_length` (pedantic group, `allow` by default; threshold `R11-NAME-04`) |
| engine dunder inner text | 12 / 28 / 60 symbols (128 / 256 / 512-bit mode) | dunder document Section 2 | `E0806` (unchanged) |
| qualified path | no limit on segment count; each segment is an identifier | a path is a segment list in source and in DCVBF; plain VBF stores no path | n/a |

Names of monomorphized generic instances are the plain name plus a suffix of letters, digits and underscores; the 255 limit applies to the whole mangled name and the mangling rule is `R8-VBF-17` (PENDING; it concerns DCVBF names only, because plain VBF stores no names). A compiler that cannot fit an instance name in 255 symbols hashes the tail, it never truncates silently.

## 7.2 Representability in the validated symbol set

The VBF validated symbol set is `a`-`z`, `A`-`Z`, `0`-`9` and `_` (63 symbols, plus the `NUL` terminator of the DCVBF text stream); it is **not** a storage form (names are stored one byte per character, the codec learns the symbols). The identifier alphabet of Section 2.1 is **exactly** that set, so every conforming identifier is representable; consequences:

| Fact | Consequence |
| :--- | :--- |
| the first symbol is not a digit | the DCVBF name-table check (static check 3) and the lexer rule agree |
| `$`, `@`, `::`, `-`, `.`, Unicode are not in the set | they never appear in a stored name; a path is a segment list |
| SCREAMING and snake names use disjoint letter ranges | lowercase and uppercase share the set; type names are snake_case (Q4), constants may stay `SCREAMING_SNAKE_CASE` |
| strict snake_case uses 37 of the 63 symbols in ordinary names | the literal model of the VLZ codec learns the symbols actually used; no bit packing and no size rule depend on the set |
| a source local that the compiler cannot express in the symbol set | impossible for a conforming program (Section 2); a producer that meets one cannot emit DCVBF recovery text for it (plain VBF holds no identifier and is not affected) |

---

# 8. KEYWORDS, RAW IDENTIFIERS AND SHADOWING OF BUILT-INS

## 8.1 Reserved words

| Kind | Rule |
| :--- | :--- |
| `$xxx` keywords | tokens, never names; unshadowable (a variable cannot be named like one) |
| bare aliases of keywords (`if`, `for`, `while`, `loop`, `match`, ...) | reserved in statement position and as the first token of a declaration ([`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md) Section 18); elsewhere a plain identifier; naming a local like a bare alias in expression position is linted (`L_SHADOWS_KEYWORD_ALIAS`, existing) |
| removed spellings `ret`, `yld`, `yield`, `$return:`, `$ins` | `E0811`, `E0815` (unchanged) |
| `self`, `super` and the receiver | the receiver is `$cslf`; `r#self` is rejected |

## 8.2 Raw identifiers

`r#word` makes a keyword usable as a field, parameter or FFI name ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section 8.3). The text after `r#` must itself satisfy Section 2 and Section 3 (`r#type`, `r#match` are valid snake_case). A raw identifier is the sanctioned way to talk to a foreign name that equals a keyword.

## 8.3 Built-in shadowing

The lint `shadows_builtin` (`suspicious` group, default `warn`) reports a declaration whose name equals a name the prelude or the primitive table provides: primitive type names (`int32`, `str`), prelude functions and types (`len`, `min`, `max`, `abs`, `print`, `result`, `option`), and `$std::routines` names imported by `$default` ([`imports-and-exports.md`](imports-and-exports.md) Section 11). A shadow inside a nested scope that is explicitly imported with an alias is not reported. The lint is separate from keyword shadowing, which is an error.

---

# 9. INTERACTION WITH FFI, IMPORTS, GENERATED CODE, `$std`, REFLECTION AND SERIALIZATION

## 9.1 FFI and foreign names

A foreign symbol keeps its link name; the Vetra-side name is conforming and the mapping is explicit.

```vetra
$extern: "C" {
    @link_name("CreateFileW")
    $fn:"create_file_w"(&u16 path, uint32 access) -> int64;

    @link_name("getaddrinfo")
    $fn:"get_addr_info"(&u8 node, &u8 service) -> int32;
}
```

| Case | Rule | Diagnostic |
| :--- | :--- | :--- |
| foreign name already snake_case and conforming | no attribute needed; the link name equals the Vetra name | none |
| foreign name not conforming (`CreateFileW`, `SSL_CTX_new`, `__errno_location`) | declare a conforming Vetra name with `@link_name("<foreign>")` (the existing symbol-naming attribute, [`directives-and-build-profiles.md`](directives-and-build-profiles.md)); the string is not subject to any casing rule and may contain any ASCII link name | `foreign_name_unmapped` (warn, autofix inserts the attribute) when a non-conforming name is declared directly |
| foreign name equals a keyword | `r#name` or `@link_name` | none |
| foreign struct and field names | the Vetra field is snake_case; the C layout is positional so no name is emitted; with `@repr(C)` the debug name only is the Vetra one | none |
| generated bindings (`vetra bindgen`-style tools) | emit the conforming name plus `@link_name`; the original name goes in a doc comment | `generated_code_naming` (Section 9.3) |

## 9.2 Imported C and system names

Headers and system libraries imported through the polyglot bridges ([`imports-and-exports.md`](imports-and-exports.md) Section 3) keep their foreign spelling inside the bridge descriptor; the bridge exposes the Vetra-side name chosen by the descriptor's `rename` map or, when absent, the **mechanical snake_case conversion** of Section 12.2. A name that converts ambiguously (two foreign names map to one Vetra name) is an import-time error reported by the module system with the existing `ERR_MOD_*` family, never silently disambiguated.

## 9.3 Generated code

Generated Vetra source (code generators, `$stmac` expansions, template output, `vetrac` synthesized helpers) follows the same lexical and casing rules. Compiler-synthesized helper symbols use the reserved Tier 3 `__xxx` prefix and are exempt from user lints because they never appear in source (they show in debug info as `<synthetic>`). Generated code that is committed to a repository is checked like hand-written code; a file may carry `@generated` and then a failing casing lint is reported once per file as `generated_code_naming` (`warn`) instead of once per name.

## 9.4 `$std` APIs

The standard library follows the strict rule for everything it newly defines. Existing standard-library documents spell types and variants in PascalCase and a few parameters in camelCase; they are **listed in the migration report (Section 11) and renamed by the procedure of Section 12 in a later task**. Until then, the old spelling in those documents is read as "the default spelling would be the snake_case conversion" and the conformance table of each document is unchanged.

## 9.5 Reflection and serialization

Names that cross a process or file boundary are data, not identifiers, and are free-form strings:

| Surface | Rule |
| :--- | :--- |
| reflection (`type_name`, `field_names`, RTTI) | reports the Vetra (snake_case) name; a foreign display name is a separate metadata string |
| serialization (`$@ser(rename: "x")`, `rename_all`) | the wire name is a string and may be any casing (`"snake_case"`, `"camelCase"`, `"SCREAMING_SNAKE_CASE"`, `"kebab-case"`, see [`../std/core/std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md)); the **default** wire name is the Vetra field name unchanged, so strict snake_case fields serialize as snake_case |
| `$dict` keys, JSON keys, database column names | strings, not identifiers; no lint |
| the DCVBF name table (plain VBF has no names) | identifiers only; wire-format strings use data blobs, not names |

---

# 10. DIAGNOSTICS AND `$lint` RULES (`naming` GROUP)

## 10.1 Existing machinery reused

Levels (`allow` < `warn` < `deny` < `forbid`), groups, `@warn.allow`/`@warn.expect`, `@error.deny`, the `vetra lint` command with `--allow=`, `--warn=`, `--deny=`, `--forbid=`, `--cap-lints=` and `--list-rules`, and the applicability values `machine_applicable` / `maybe_incorrect` are defined in [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Sections 3.3 to 3.5 and in [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md). The naming lints form the group **`naming`**, a sub-group of `style` (`--deny=naming` addresses all of them; `--warn=style` includes them). `vetra lint --strict-naming` is shorthand for `--deny=naming`.

## 10.2 Hard errors (lexical, no level)

| Code | Name | Condition | Autofix |
| :--- | :--- | :--- | :--- |
| `E0816` | `E_IDENT_NON_ASCII` | a non-ASCII character is adjacent to or inside an identifier run | none (suggest ASCII transliteration in a note) |
| `E0817` | `E_IDENT_TOO_LONG` | identifier longer than 255 symbols | none |
| `E0818` | `E_IDENT_RESERVED_FORM` | user declaration of a leading-`__` name, `_` + capital, or a name with consecutive inner underscores | `machine_applicable` for inner `a__b` -> `a_b`; `maybe_incorrect` otherwise |

All three are fatal, in the lexical band (`E0816`..`E0818` were reserved lexical growth, [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8.2).

## 10.3 Lint rules

Each lint has a rule id (`NAME-Lnn`), a lint name (the id used in `@warn.allow(...)` and `--deny=`), a diagnostic tag `L_<UPPER_NAME>` in the style of `L_SHADOWS_KEYWORD_ALIAS`, a default severity, and an autofix class. Lints carry no numeric `E####` (like the other style lints).

| Rule id | Lint name | Group | Default | Condition | Autofix |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `NAME-L01` | `non_snake_case` | `naming` | `warn` (`deny` under `--strict-naming`) | a variable, parameter, function, method, field, module, package, label, attribute or file name is not `snake_name` / `private_name` / `copy_skipped` | `machine_applicable` via the conversion of Section 12.2 when no collision in scope, else `maybe_incorrect` (a rename across the module with all references) |
| `NAME-L02` | `non_upper_case_globals` | `naming` | `warn` | a constant (including const generic parameters and registry variants) is not `screaming` | `machine_applicable` |
| `NAME-L03` | `non_snake_case_types` | `naming` | `warn` | a type name is not snake_case (default of `R11-NAME-01`; replaces `non_camel_case_types`) | `maybe_incorrect` (public types need a deprecation alias) |
| `NAME-L04` | `non_snake_case_variants` | `naming` | `warn` | an enum variant is not snake_case (`R11-NAME-03`; SCREAMING `ERR_*` registry variants exempt) | `maybe_incorrect` |
| `NAME-L05` | `non_snake_case_type_params` | `naming` | `warn` | a type parameter is not snake_case (`R11-NAME-02`) | `machine_applicable` |
| `NAME-L06` | `acronym_run` | `naming` | `warn` | two or more consecutive capitals in a non-SCREAMING name (`HTTPClient`); reported in addition to L01/L03 to give the acronym hint | same as the lint it accompanies |
| `NAME-L07` | `trailing_underscore_misuse` | `naming` | `warn` | a trailing `_` on a name that is not an object-copy-skipped field, or both leading and trailing underscore (`_x_`) | `maybe_incorrect` |
| `NAME-L08` | `identifier_length` | `pedantic` | `allow` | length over 63 symbols (threshold `R11-NAME-04`) | none |
| `NAME-L09` | `shadows_builtin` | `suspicious` | `warn` | Section 8.3 | none |
| `NAME-L10` | `confusable_case` | `suspicious` | `warn` | two names in one scope differ only by letter case | none |
| `NAME-L11` | `foreign_name_unmapped` | `naming` | `warn` | a non-conforming foreign name is declared in an `$extern` block without `@link_name` or `r#` (Section 9.1) | `machine_applicable` (insert `@link_name` and the converted name) |
| `NAME-L12` | `generated_code_naming` | `naming` | `warn` | Section 9.3, once per `@generated` file | none |
| `NAME-L13` | `non_snake_case_file` | `naming` | `warn` | a `.vtra`/`.vbf`/`.vbfs` file or module directory is not snake_case | `maybe_incorrect` (file rename plus manifest update) |

`--strict-naming` raises L01 to L07 and L11 to `deny`. The default flips from `warn` to `deny` for L01 and L02 only when the migration gates of Section 12.3 pass (`R11-NAME-05`).

## 10.4 Examples

```vetra fragment
@warn.allow(non_snake_case)
$fn:"legacy_shim"(int32 x) -> int32 { $ret x; }

@error.deny(shadows_builtin)
$fn:"checksum"(&u8 data) -> int32 { $ret 0; }
```

## 10.5 Conformance tests

Golden tests (key: code or lint name plus primary span): one valid and one invalid case per row of Sections 2.3, 3.2, 4.2 and 10.3; boundary lengths 63, 64, 255 and 256; `a__b`, `_A`, `__a`, `___a`; `utf8_decode`, `x86_64`, `sha3_256`; the DCVBF round trip of every valid name through the recovery text stream (VLZ) ([`../platform/vbf/20-conformance-and-test-plan.md`](../platform/vbf/20-conformance-and-test-plan.md) names corpus).

---

# 11. MIGRATION REPORT: COUNTS IN THE EXISTING EXAMPLES

## 11.1 Method

Counts come from a private scan (analysis script outside the repository) of every `` ```vetra `` fence under `docs/` on 2026-11-15: 3,902 fences in 356 files (3,639 outside `adv-math-calc/`, which this task does not edit; its counts are shown for completeness). Tokens are identifiers outside string, character and comment text, not preceded by `$`, `@` or `#`. **PascalCase** = starts uppercase, contains a lowercase letter, no underscore. **camelCase** = starts lowercase, contains an uppercase letter, no underscore. **Mixed_underscore** = contains an underscore and both cases (`temp_K`, `Bls12_381`). All-uppercase tokens (constants, `ERR_*`, acronyms) and all-lowercase tokens are conforming and not counted. Spec-mandated names were **not** subtracted from the table; the prelude and registry names are quantified separately below. The figure of 3,355 blocks quoted earlier counts a smaller selection; this report uses the full tree.

## 11.2 Counts per document family

| Family | Fences | Identifier tokens | PascalCase | camelCase | Mixed_underscore | Non-conforming share |
| :--- | -: | -: | -: | -: | -: | -: |
| `std/core` | 701 | 45,728 | 14,335 | 0 | 23 | 31.4% |
| `std/math` | 266 | 37,619 | 10,616 | 13 | 395 | 29.3% |
| `std/ml-dl` | 177 | 32,038 | 10,554 | 0 | 79 | 33.2% |
| `std/db` | 93 | 20,190 | 8,618 | 4 | 4 | 42.7% |
| `std/crypto` | 207 | 20,036 | 7,359 | 7 | 84 | 37.2% |
| `std/file` | 178 | 19,299 | 7,912 | 2 | 5 | 41.0% |
| `adv-math-calc` (not edited) | 263 | 17,601 | 5,378 | 0 | 17 | 30.7% |
| `non-std` | 199 | 13,416 | 3,607 | 0 | 6 | 26.9% |
| `engines` | 376 | 13,169 | 2,466 | 4 | 1 | 18.8% |
| `conventions` | 619 | 12,892 | 1,422 | 2 | 47 | 11.4% |
| `std/net` | 58 | 11,088 | 4,191 | 7 | 0 | 37.9% |
| `std/systems` | 180 | 10,717 | 3,594 | 0 | 4 | 33.6% |
| `std/devtools` | 124 | 9,151 | 3,066 | 0 | 17 | 33.7% |
| `std/graphs` | 54 | 8,769 | 1,868 | 0 | 2 | 21.3% |
| `std/backend` | 120 | 7,797 | 2,584 | 0 | 0 | 33.1% |
| `std/science` | 73 | 6,686 | 1,487 | 4 | 321 | 27.1% |
| `std/graphics-flow` | 42 | 3,733 | 1,641 | 0 | 0 | 44.0% |
| `others` | 60 | 2,464 | 231 | 0 | 1 | 9.4% |
| `cli` | 31 | 2,087 | 268 | 0 | 0 | 12.8% |
| `vetra` | 43 | 1,473 | 174 | 0 | 0 | 11.8% |
| `platform/vvm` | 20 | 519 | 146 | 0 | 0 | 28.1% |
| `platform/vre` | 9 | 367 | 90 | 0 | 0 | 24.5% |
| `platform/seal` | 4 | 182 | 35 | 0 | 0 | 19.2% |
| `platform/vdk` | 4 | 51 | 9 | 0 | 0 | 17.6% |
| `platform/vbf` | 1 | 16 | 0 | 0 | 0 | 0.0% |
| **Total** | **3,902** | **297,088** | **91,651** | **43** | **1,006** | |

## 11.3 Structure of the offenders

| Measure | Value |
| :--- | -: |
| distinct PascalCase names | 15,541 |
| distinct camelCase names | 32 |
| distinct mixed_underscore names | 664 |
| PascalCase occurrences that are prelude names (`Result`, `Option`, `None`, `Some`, `Ok`, `Err`, `Self`, `Any`, `Fn`) | 20,500 (22.4%) |
| PascalCase occurrences, single word (`Mat`, `Vec`, `String`) | 39,410 |
| PascalCase occurrences, multi word (`DbError`, `TorchTensor`) | 52,241 |
| distinct PascalCase names with an acronym run of 3 or more capitals (`NDArray`, `SSHException`, `SSLError`) | 396 |

The dominant pattern is **type names**: nearly all PascalCase is type, trait, enum or variant spelling, not value names. camelCase is almost absent (43 tokens, 32 names; mostly parameters copied from foreign APIs: `protocolFactory`, `transA`, `blockIdx`, `commonName`, `ifNotExists`).

## 11.4 Most frequent offenders (PascalCase)

| Name | Count | Name | Count | Name | Count |
| :--- | -: | :--- | -: | :--- | -: |
| `Result` | 8,522 | `Mat` | 2,432 | `DbError` | 473 |
| `Option` | 5,449 | `Any` | 1,593 | `Err` | 373 |
| `None` | 2,697 | `TorchTensor` | 1,290 | `Graph` | 350 |
| `String` | 826 | `Vec` | 819 | `DataFrame` | 302 |
| `Tensor` | 685 | `Fn` | 601 | `Series` | 302 |
| `Ok` | 570 | `Arr` | 538 | `Some` | 505 |
| `Module` | 245 | `Zeroizing` | 223 | `ClusterManifoldError` | 172 |

Most frequent mixed_underscore names: `X_tr` (14), `temp_K` (14), `order_N` (13), `X_te` (10), `P_Pa` (10), `pressure_Pa` (8), `H_s`, `H_z` (8 each), `K_gain` (7), `Bls12_381` (6), `Xxh3_64` (4), `Philox4x32_10` (4). Most frequent camelCase: `protocolFactory` (4), `transA`, `transB` (3 each).

---

# 12. MIGRATION PROCEDURE AND GATES

This section is a plan. **No example in any other document is rewritten by the task that wrote this document.** A later task applies it.

## 12.1 Principle

Rename mechanically from a **reviewed rename map**; never by free-hand edits. Names stay stable across all documents (one old spelling maps to one new spelling everywhere), because the documents cross-reference each other and the registry checker keys on enum names.

## 12.2 Tool and conversion algorithm

A pair of POSIX tools written in `sh` and `awk` (no other language), kept under `.dmp/` tooling by the later task:

| Tool | Function |
| :--- | :--- |
| `naming_scan.sh` | lists identifier tokens of every `` ```vetra `` fence (same method as Section 11.1) and writes `old<TAB>count<TAB>kind` |
| `naming_map_gen.awk` | proposes `new` for each `old` with the deterministic conversion below and flags collisions |
| `naming_apply.sh` | applies the reviewed map `naming-rename-map.tsv` (`old<TAB>new<TAB>kind<TAB>scope`) to the files named on its command line, only inside `` ```vetra `` fences and inside inline backtick spans that exactly equal a mapped name; whole-token matching; dry-run by default |

Deterministic conversion `to_snake(old)`:

1. insert `_` between a lowercase letter or digit and a following uppercase letter (`DbError` -> `Db_Error`);
2. insert `_` between an uppercase run and a following `Upper lower` pair (`HTTPClient` -> `HTTP_Client`, `SSHException` -> `SSH_Exception`);
3. never insert `_` between a letter and a following digit (`Sha256` -> `Sha256`, `Bls12_381` keeps its underscore);
4. lowercase everything (`Bls12_381` -> `bls12_381`, `temp_K` -> `temp_k`, `X_tr` -> `x_tr`);
5. collapse repeated underscores; refuse results over 255 symbols.

## 12.3 Gates (each must pass before the next step; a failing gate stops the migration)

| Gate | Check | Evidence |
| :-: | :--- | :--- |
| G1 | the rename map is generated, then **reviewed by the owner** per family; names marked PENDING (types, variants, type parameters) are produced only after `R11-NAME-01`..`03` are decided | signed-off map file |
| G2 | the exemption list is applied: primitive types, `$xxx`, `@xxx`, `E####`, `ERR_*`, SCREAMING constants, dunder registry names, foreign names inside strings and `@link_name(...)`, wire-name strings | exemption file checked into the tool directory |
| G3 | **collision check**: no two old names map to one new name in the same document set; no new name equals an existing conforming name; no new name equals a `$`-keyword bare alias in a position where the alias is reserved (for example `Vec` -> `vec`, `Mat` -> `mat`, `Arr` -> `arr`, `String` -> `string`, `List` -> `list` against `$vec`, `$mat`, `$arr`, `$string`, `$list`; the review decides: keep the type position unambiguous or choose a distinct name); case-only unit collisions (Section 3.4) listed for manual choice | collision report is empty or each entry has a manual map row |
| G4 | **dry run**: the number of replaced tokens per family equals the Section 11 count minus the exemptions, within 0 tokens | per-family diff of counts |
| G5 | the **registry is frozen**: `@error_band` enum names and `ERR_*` names are untouched until the registry checker is taught the new spellings in the same change; `check_codes.py` must pass before and after | `check_codes.py` output |
| G6 | prose and tables: names written in backticks outside fences are renamed with the same map; cross-document anchors and link texts are re-validated | `validate.py` links, grep for old names |
| G7 | **idempotence**: a second run changes nothing; a rescan reports zero PascalCase, camelCase and mixed_underscore tokens outside the exemption list | rescan output |
| G8 | batches by family in this order: `conventions`, `engines`, `cli`, `vetra`, `platform/*`, `std/core`, remaining `std/*`, `non-std`, `others`; after each batch `validate.py --files <batch>` and `check_codes.py` are clean | validator output per batch |
| G9 | the compiler lint `non_snake_case` default flips to `deny` only after G1..G8 pass for the whole tree (`R11-NAME-05`) | decision record |

---

# 13. PENDING REGISTER

| Id | Question | Default (applied above) | Alternatives | Rationale / dependency |
| :--- | :--- | :--- | :--- | :--- |
| **R11-NAME-01** | casing of type names (`$struct`, `$cls`, `$enum`, `$trait`, aliases, registry enum names, prelude type names) | snake_case | PascalCase (the owner's pasted C/Python text lists it for classes) | the owner said strict snake_case for the language; PascalCase would make 91,651 tokens conform and leave variants/type parameters as separate questions; affects Section 14 items 1 to 3, Section 6.1 frozen rows, gate G3 keyword-alias collisions |
| **R11-NAME-02** | casing of type parameters and const generic parameters | type parameters snake_case (`elem`), const generics SCREAMING (`N`) | keep `T`, `K`, `V` as the documented single-capital convention | the `[...]` bracket ambiguity rules ([`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10.4) must be re-checked once `T` becomes `t` |
| **R11-NAME-03** | casing of enum variants | snake_case (consistent with the default) | PascalCase variants; keeping `Ok`/`Err`/`Some`/`None`; `ERR_*` registry variants stay SCREAMING in every alternative | prelude variants appear 4,145 times (`Ok` 570, `Err` 373, `Some` 505, `None` 2,697) |
| **R11-NAME-04** | threshold of `identifier_length` (recommended length) | 63 | 31 (older C linkers), 127 | C99 guarantees 63 significant characters; the hard limit 255 is fixed by VBF and not pending |
| **R11-NAME-05** | when `non_snake_case` / `non_upper_case_globals` default flips from `warn` to `deny` | after gates G1 to G8 pass | immediately for new packages only | needs the completed migration |
| **R11-NAME-06** | whether a leading underscore also silences `unused_variables` | no; no new meaning (Section 4.1) | yes (Rust and Python convention) | existing documents define `_x` only as module-private |
| **R11-NAME-07** | `identifier_length` for monomorphized instance names | follows VBF `R8-VBF-17` | n/a | mangling rule is VBF's pending convention |

---

# 14. CONFLICTS WITH EXISTING DOCUMENTS AND SUPERSESSION NOTES

| # | Existing statement | Where | Resolution |
| :-: | :--- | :--- | :--- |
| 1 | the `style` lint group lists `non_camel_case_types` | [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 3.5 | superseded by `non_snake_case_types` (L03); a note is added there; the old name stays accepted as an alias |
| 2 | examples and prose use PascalCase types and variants (`Result[T, E]`, `DbError`, `Some`) and `T`/`K`/`V` parameters throughout `docs/` | all families, Section 11 | read as "spec-mandated pending `R11-NAME-01..03`"; not rewritten here; migrated by Section 12 |
| 3 | Tier 2 pattern `^_[a-zA-Z0-9_]+$` allows `_Name`; Tier 3 `__xxx` is only "forbidden from export" | [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section 1.2 | narrowed: `_Name` is reserved and `__xxx` cannot be declared by users (`E0818`); a note is added there |
| 4 | Tier 1 pattern `^[a-zA-Z][a-zA-Z0-9_]*$` | same | still the lexical envelope; the casing rule of this document selects within it |
| 5 | the explicit-export warning text suggests "renaming to remove leading underscore" | [`imports-and-exports.md`](imports-and-exports.md) Section 7.1 | unchanged; a cross-reference to this document is added |
| 6 | `rename_all` accepts `camelCase`, `kebab-case` | [`../std/core/std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) | not a conflict: wire names are strings (Section 9.5); a note is added |
| 7 | VBF Section 3.7: the casing categories "are being fixed by the conventions document" | [`../platform/vbf/4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md) | this document is that document; **not edited here** (the VBF documents are owned by another task); the link must be added there when that task has finished |
| 8 | `Self`, `Result`, `Option` are used as fixed prelude spellings | many | frozen rows of Section 6.1 |

---

# 15. CROSS-LINKS

- Dunder tiers, classification order, raw identifiers: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
- Visibility by underscore, export guards: [`imports-and-exports.md`](imports-and-exports.md) Section 7
- Keywords, bare aliases, shadowing: [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md) Section 18
- Diagnostics registry, lint levels and groups, `E0816`..`E0818`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- Attributes (`@link_name`, `@no_mangle`, `@generated`): [`directives-and-build-profiles.md`](directives-and-build-profiles.md)
- Package names and manifests: [`modules-and-package-manager.md`](modules-and-package-manager.md); the directory-package file `vpi.vtra` (exact lowercase name, reserved module name `vpi`, child names are snake_case file or folder names without digits or hyphens): Section 10 of the same document
- VBF validated symbol set (names are a DCVBF fact), 255 limit: [`../platform/vbf/4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md)
- Rule engine, autofix, baselines and the new rule families that extend the `naming` group's machinery (extension only, no redefinition): [`../std/core/std-lint-and-analysis-library.md`](../std/core/std-lint-and-analysis-library.md)
- `vetra lint` options: [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)
- Serialization names: [`../std/core/std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md)
