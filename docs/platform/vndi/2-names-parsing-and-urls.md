# VNDI: NAMES, NAME SYNTAX, PARSING AND URLS

- **NOTE**: Status **DESIGN**. The text rules and limits are those of the library ([`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md) section 8; parts `composite_name`, `naming_status`, built on branch `dev`, absent on `staging`). The stricter identifier rules `PI4`, `PI5` and the untrusted-text types of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) apply on top. This file adds typed name values and per-system syntax.

## Table of Contents

1. [Name Kinds](#1-name-kinds)
2. [Composite Names](#2-composite-names)
3. [Compound Names and Syntax](#3-compound-names-and-syntax)
4. [Name Parsers](#4-name-parsers)
5. [Urls](#5-urls)
6. [Inert Text Rules](#6-inert-text-rules)
7. [Cross-Links](#7-cross-links)

---

# 1. Name Kinds

| Type | Meaning | JNDI analogue |
| :--- | :--- | :--- |
| `composite_name` | ordered components, namespace independent, may cross a mount | `CompositeName` |
| `compound_name` | ordered components of one naming system under a `name_syntax` | `CompoundName` |
| `distinguished_name` | compound name of the directory protocol: list of `relative_name` | `LdapName` |
| `relative_name` | one level of a distinguished name: one or more `(type, value)` pairs | `Rdn` |
| `naming_url` | `scheme://authority/path?query`, closed scheme table | url string names |

All are validated owned values: once constructed they are well formed. There is no operation that takes a raw string where a name is expected, except the constructors that return `Result`.

# 2. Composite Names

Text form (library section 8): components separated by `/`; `\` escapes `/`, `\` and `"`; a quoted run keeps `/` literal. Refused: empty component, `.`, `..`, control characters (NUL, CR, LF, C1), overlong forms, surrogates. Limits: 1024 bytes, 255 per component, 32 components. The empty name has zero components and denotes the context itself.

```vetra
$struct: composite_name { }                 # opaque; fields private to $std::naming::name

$impl: composite_name {
    $static $fn:"parse"(&str text) -> Result[composite_name, naming_fault];
    $static $fn:"of"(&[str] components) -> Result[composite_name, naming_fault];   # escapes each component
    $static $fn:"empty"() -> composite_name;
    $fn:"size"() -> uint32;
    $fn:"component"(uint32 index) -> Option[str];                                  # unescaped
    $fn:"push"(&str component) -> Result[composite_name, naming_fault];            # returns a new name
    $fn:"join"(&composite_name tail) -> Result[composite_name, naming_fault];
    $fn:"prefix"(uint32 count) -> Option[composite_name];
    $fn:"suffix"(uint32 from) -> Option[composite_name];
    $fn:"starts_with"(&composite_name head) -> bool;
    $fn:"ends_with"(&composite_name tail) -> bool;
    $fn:"parent"() -> Option[composite_name];
    $fn:"to_text"() -> str;                                                        # canonical, escaped
}
```

Comparison is exact on unescaped component bytes. Names are immutable: JNDI `add` and `remove` become functions that return a new name, so a provider cannot be handed a name that changes during an operation (JNDI forbids this by contract only).

Untrusted text becomes **one component** through `composite_name::of` or `push`; it cannot introduce a separator, a mount crossing or a scheme.

A compile-time checked literal (`composite_name::literal("application/inventory")`, where the argument is a `$const` string and a malformed name is a build error) is **NEEDS (VC-04)**; until then literals use `parse(...)?`.

# 3. Compound Names and Syntax

A `name_syntax` describes one naming system. It is a closed, typed value, the analogue of the `jndi.syntax.*` properties of `CompoundName`.

```vetra
$enum: name_direction : uint8 { flat = 0, left_to_right = 1, right_to_left = 2 }

$struct: name_syntax {
    name_direction direction;
    uint8  separator;                 # 0 for flat
    uint8  escape;                    # 0 for none
    uint8  quote;                     # 0 for none
    uint8  value_separator;           # type/value separator of relative names, 0 for none
    bool   ignore_case;               # ASCII folding only
    bool   trim_blanks;
    uint32 max_components;
    uint32 max_component_bytes;
}
```

| Predefined syntax | Direction | Separator | Notes |
| :--- | :--- | :-: | :--- |
| `composite_syntax` | left to right | `/` | Section 2 |
| `distinguished_syntax` | right to left | `,` | RFC 4514; `+` joins pairs of one level; types folded, values unescaped then re-escaped (`compound_name_normalize`) |
| `dns_syntax` | right to left | `.` | label characters only; 63 bytes per label, 255 per name; ASCII case folded |
| `path_syntax` | left to right | `/` | file provider: no `.`, `..`, NUL, no symbolic link traversal |
| `flat_syntax` | flat | none | registry service identifiers |

Component index 0 is always the most significant level (the leftmost of a left-to-right name, the rightmost of a right-to-left name), as in JNDI `Name.get(0)`. A provider may define its own `name_syntax` value; it cannot supply a parsing function that interprets the text in another way.

```vetra
$impl: compound_name {
    $static $fn:"parse"(&str text, &name_syntax syntax) -> Result[compound_name, naming_fault];
    $fn:"size"() -> uint32;
    $fn:"component"(uint32 index) -> Option[str];
    $fn:"to_text"() -> str;
}

$impl: distinguished_name {
    $static $fn:"parse"(&str text) -> Result[distinguished_name, naming_fault];
    $fn:"level"(uint32 index) -> Option[relative_name];
    $fn:"child"(&relative_name level) -> Result[distinguished_name, naming_fault];
    $fn:"parent"() -> Option[distinguished_name];
    $fn:"is_under"(&distinguished_name base) -> bool;
}

$impl: relative_name {
    $static $fn:"of"(&str attribute_type, &[uint8] value) -> Result[relative_name, naming_fault];  # escapes the value
    $fn:"pairs"() -> $iter[attribute_pair];
}
```

Multi-valued levels compare as **sets** in `$std::naming` (the library compares them in written order; library section 22 lists this as deferred: **R17-VNDI-02**).

# 4. Name Parsers

`context.name_parser(name)` returns the `name_parser` of the naming system that owns `name`, which may be reached through a mount. A parser is a value holding a `name_syntax`:

```vetra
$struct: name_parser { name_syntax syntax; provider_id provider; }
$impl: name_parser {
    $fn:"parse"(&str text) -> Result[compound_name, naming_fault];
}
```

Two parsers are equal when syntax and provider are equal. `context.compose(name, prefix)` returns `prefix` joined with `name` in the syntax of the context; `context.name_in_namespace()` returns the full name inside its own provider, or `ERR_VNDI_OPERATION_UNSUPPORTED` when the system has none.

# 5. Urls

The scheme table is closed (library section 8): `memory`, `local`, `dns`, `ldap`, `ldaps`, `file`, `registry`. Any other scheme is `ERR_VNDI_SCHEME_UNKNOWN`; `rmi`, `iiop`, `jndi` and `http` do not exist. User information is refused; the characters `$ { } % \ " < > ^ ` | #`, space and control bytes are refused; percent escapes are refused and never decoded. Bytes that a url cannot carry are passed as name components.

```vetra
$impl: naming_url {
    $static $fn:"parse"(&str text) -> Result[naming_url, naming_fault];
    $fn:"scheme"() -> naming_scheme;
    $fn:"host"() -> Option[str];
    $fn:"port"() -> Option[uint16];
    $fn:"name"() -> composite_name;          # the path, as components
}
```

A `naming_url` is accepted only by the url entry points (`session.resolve_url`, [`9-federation-mounts-and-url-resolution.md`](9-federation-mounts-and-url-resolution.md) Section 5). `lookup` and every other context operation take a `composite_name`; a component such as `ldap:` there is an ordinary component. This is the central difference from JNDI, where `InitialContext.lookup("ldap://host/x")` contacts `host`.

Urls that come from a server are `untrusted_url` values and need explicit acceptance (file 21 Section 3). Every name constructor applies the identifier rules `PI4` and `PI5`; text from outside enters through `composite_name::from_untrusted`.

# 6. Inert Text Rules

| Rule | Statement |
| :--- | :--- |
| VN-N1 | no `${...}`, `$(...)`, `%xx`, `~`, backtick or environment expansion happens in any name, url, filter, attribute or configuration value |
| VN-N2 | every name from outside is validated by a constructor of this file before use |
| VN-N3 | a name is never converted to a url, a module path, a class, a function or a provider |
| VN-N4 | `__proto__`, `constructor`, `then` and similar are ordinary components |
| VN-N5 | diagnostics and logs print names through `to_text` with control bytes escaped, and truncate at 256 bytes |

# 7. Cross-Links

[`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) · [`9-federation-mounts-and-url-resolution.md`](9-federation-mounts-and-url-resolution.md) · [`12-directory-protocol-extensions.md`](12-directory-protocol-extensions.md) · [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md)
