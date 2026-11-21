# YAML, TOML, INI & DOTENV CONFIG FILES LIBRARY ($std:$file:config)

- **NOTE**: This specification defines the complete **YAML 1.2, TOML v1.0, INI, `.cfg`/`.conf`, `.properties`, and `.env` Configuration File Standard Library** (`$std:$file:config`, `$default` scope), featuring comment- and whitespace-preserving Concrete Syntax Tree (CST) round-trip editing, multi-document YAML streams (`---`), anchor/alias expansion with Billion-Laughs memory/depth protection, `$secret` `.env` redaction, JSON-Schema-style validation, typed deserialization and layered (defaults < file < environment < CLI) configuration merging.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: Vetra is Hyper-Async. **`COMPUTE`**: every function that parses or serializes an in-memory `str`/`$buf[u8]` (`safe_load`, `loads`, `read_string`, `dumps`, validation, interpolation, merge); **`ASYNC`** (returns `$handle[Result[T, ConfigError]]`, completes through `$intr`/`$intr_cycle`): everything that touches a file or the environment of another process (`read`, `load_*`, `save_atomic`, `set_key`, `find_dotenv`); **`SYNC-GATE`**: only the strict-durability fence inside `save_atomic` (`fsync` of temp file and parent directory) and the constant-time zeroization of `$secret` values. Awaited-form signatures follow [`std-db-library.md`](../db/std-db-library.md) section 8.1 (R2-F4-02).
- **NOTE (types)**: `str` (UTF-8), `$buf[u8]`, `$list[T]`, `$dict[K, V]`, `Option[T]`, `Result[T, ConfigError]` (section 11). The pre-round-2 spellings `String`, `Vec[T]`, `Map[K, V]`, `uint8`, `Result[..., FileFormatError|SystemError|IoFailure|YAMLError]` are retired (the PyYAML-shaped `YAMLError` struct survives as a compatibility view, section 3.7).

## Table of contents

1. Architecture, Sub-Namespace Layout & Upstream Parity Matrix
2. Common Data Model: `ConfigValue`, Paths, Marks, Dates, Execution Classes
3. YAML 1.2 (`$std:$file:config::yaml`): Schemas, Syntax Coverage, Loader/Dumper, Events, Round-Trip, Safety
4. TOML v1.0 (`$std:$file:config::toml`): Types, Rules, Reader, Writer, Lossless Editor
5. INI / `configparser` / `.properties` (`$std:$file:config::ini`)
6. dotenv (`$std:$file:config::dotenv`)
7. Cross-Format Services: Schema Validation, Typed Deserialization, Layered Config, Environment Overrides, Atomic Editing
8. Formal State Machine: Multi-Doc Config Loader (`config_multi_doc_loader_fsm`)
9. Pipeline & Worked Examples
10. Export Declarations (`$export`)
11. Error Taxonomy (`ConfigFormatError`)
12. Ownership, Thread-Safety, Complexity & Resource Limits
13. Edge Cases & Normative Behaviours
14. Security Notes
15. Known-Answer Examples, Tests & Benchmarks
16. Cross-Language Equivalence & Migration Map
17. Cross-References

---

# 1. ARCHITECTURE, SUB-NAMESPACE LAYOUT & UPSTREAM PARITY MATRIX

| Sub-Namespace | Formats Covered | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:config::yaml`** | `.yaml`, `.yml` (YAML 1.2 Core Schema; opt-in YAML 1.1 compatibility profile) | `PyYAML` (`SafeLoader`, `BaseLoader`, `SafeDumper`, `safe_load`/`safe_load_all`, `safe_dump`/`safe_dump_all`, `Node` graph, `add_constructor`/`add_representer`) + `ruamel.yaml` round-trip (`YAML`) + Billion-Laughs cap; Rust `serde_yaml`/`saphyr`; Java `SnakeYAML`; C `libyaml` |
| **`$std:$file:config::toml`** | `.toml` (TOML v1.0.0; 1.1 features behind flags) | Python 3.11+ `tomllib` (`load`/`loads`, `TOMLDecodeError`, `parse_float`) + `tomli_w` / `tomlkit` lossless CST round-trip editor; Rust `toml`/`toml_edit`; C++ `toml++`; the `toml-test` conformance suite |
| **`$std:$file:config::ini`** | `.ini`, `.cfg`, `.conf`, `.properties` | Python `configparser` (`ConfigParser`, `RawConfigParser`, `BasicInterpolation`, `ExtendedInterpolation`, `SectionProxy`, converters, error hierarchy) + Java `java.util.Properties` + Windows `GetPrivateProfileString` semantics |
| **`$std:$file:config::dotenv`** | `.env`, `.env.local`, `.env.production` | `python-dotenv` (`load_dotenv`, `dotenv_values`, `find_dotenv`, `set_key`, `unset_key`), Node `dotenv`/`dotenv-expand`, Rust `dotenvy`, Docker/Compose `--env-file`, `${VAR:-default}`, `$secret` log redaction |
| **`$std:$file:config::schema` / `layers`** | validation + typed access + layering | `jsonschema`, `pydantic-settings`, Rust `serde`+`config`/`figment`, Java Spring `@ConfigurationProperties`, Go `viper` |

Not provided (N-A): PyYAML's `UnsafeLoader`/`FullLoader` object construction (`!!python/object`, `!!python/name`, `!!python/object/apply`), `yaml.load` without an explicit safe loader, ruamel's `typ="unsafe"`, SnakeYAML's global-tag constructors, JSON-schema remote `$ref` fetching (no network in the validator), TOML datetime-to-native-timestamp coercion (kept as `TomlDateTime`), Windows registry-backed INI mapping.

---

# 2. COMMON DATA MODEL

```vetra
$enum: ConfigFormat : u8 { Yaml12 = 0, Toml10 = 1, IniSectioned = 2, DotEnv = 3, JavaProperties = 4 }

$struct: YamlMark {
    $field: str name;
    $field: usize index;
    $field: usize line;
    $field: usize column;
}

$struct: TomlDateTime {
    $field: Option[(u16, u8, u8)] date;                  # year, month, day
    $field: Option[(u8, u8, u8, u32)] time;              # hour, minute, second, nanosecond (TOML requires >= millisecond precision; extra digits truncated)
    $field: Option[i16] offset_minutes;                  # Some(0) for 'Z'; None = local
}

$enum: ConfigValue {
    Null,
    Bool(bool),
    Int(i64),
    UInt(u64),                                           # YAML/INI values above i64::MAX; TOML never produces it (TOML integers are 64-bit signed)
    Float(f64),
    Str(str),
    Bytes($buf[u8]),                                     # YAML !!binary
    DateTime(TomlDateTime),                              # TOML date/time family; YAML !!timestamp when the profile enables it
    Seq($list[ConfigValue]),
    Map($list[(str, ConfigValue)]),                      # insertion-ordered; keys are strings (non-string YAML keys are stringified in `Map` and preserved by `YamlNode`)
    Secret(ConfigSecret)                                 # $secret-tagged scalar (redacted by Debug/Display/serialization to logs)
}
$struct: ConfigSecret { $field: $secret str value; }

$fn:"config_io_error"(&TextMarkdownError e) -> ConfigError;                  # wraps a std-file text I/O failure as ERR_CFG_IO (cause kept)

$struct: ConfigError {
    $field: ConfigFormatError kind;
    $field: str message;
    $field: Option[YamlMark] mark;                        # primary location (line/column are 1-based)
    $field: Option[YamlMark] context_mark;                # e.g. start of the enclosing construct
    $field: Option[str] source;                           # file name or "<string>"
    $field: Option[str] path;                             # dotted config path where relevant (a.b[2].c)
}

$cls: "ConfigPath" {                                      # dotted/indexed path "a.b[2].c" and "a.\"b.c\".d"
    $static $method: "parse"(str s) -> Result[$list[ConfigPathSeg], ConfigError];       # COMPUTE; ERR_CFG_PATH_INVALID
    $static $method: "render"(&$list[ConfigPathSeg] p) -> str;
}
$enum: ConfigPathSeg { Key(str), Index(usize) }

$cls: "ConfigValueOps" {
    $static $method: "get"(&ConfigValue v, &$list[ConfigPathSeg] p) -> Option[&ConfigValue];
    $static $method: "get_str"(&ConfigValue v, str dotted) -> Result[str, ConfigError];         # ERR_CFG_TYPE_MISMATCH when not a string
    $static $method: "get_int"(&ConfigValue v, str dotted) -> Result[i64, ConfigError];
    $static $method: "get_float"(&ConfigValue v, str dotted) -> Result[f64, ConfigError];
    $static $method: "get_bool"(&ConfigValue v, str dotted) -> Result[bool, ConfigError];
    $static $method: "merge"(&ConfigValue base, &ConfigValue over, &MergePolicy policy) -> ConfigValue;   # section 7.3
    $static $method: "diff"(&ConfigValue a, &ConfigValue b) -> $list[ConfigChange];
    $static $method: "redact"(&ConfigValue v) -> ConfigValue;                                    # Secret(..) -> Str("***")
    $static $method: "to_json"(&ConfigValue v) -> Result[str, ConfigError];                      # DateTime -> RFC 3339 string; Bytes -> base64; NaN/Inf rejected
}
$struct: ConfigChange { $field: str path; $field: Option[ConfigValue] before; $field: Option[ConfigValue] after; }
```

---

# 3. YAML 1.2

## 3.1 Schemas and Implicit Resolution

YAML 1.2.2 defines three schemas; Vetra's default is the **Core Schema**. Plain scalars are resolved against these patterns in order (anything else is `!!str`):

| Tag | Core Schema pattern |
| :--- | :--- |
| `!!null` | `~`, `null`, `Null`, `NULL`, or empty |
| `!!bool` | `true`, `True`, `TRUE`, `false`, `False`, `FALSE` |
| `!!int` | `[-+]?[0-9]+` (decimal, leading zeros allowed: `012` is 12), `0o[0-7]+` (octal), `0x[0-9a-fA-F]+` (hex) |
| `!!float` | `[-+]?(\.[0-9]+\|[0-9]+(\.[0-9]*)?)([eE][-+]?[0-9]+)?`, `[-+]?\.(inf\|Inf\|INF)`, `\.(nan\|NaN\|NAN)` |
| `!!str` | everything else (so `yes`, `no`, `on`, `off`, `y`, `n`, `1_000`, `1:30`, `0755`-as-octal are **strings or decimal**, never booleans/octal/sexagesimal) |

`FailsafeSchema` resolves everything as `!!str`/`!!seq`/`!!map`; `JsonSchema` accepts only `null`, `true`/`false`, JSON numbers and requires explicit tags otherwise. The YAML 1.1 **compatibility profile** (`YamlProfile::Yaml11`, never the default) adds `yes/no/on/off/y/n` booleans, `0755` octal, `0b` binary, sexagesimal ints/floats (`1:30`), `_` digit separators, `<<` merge keys and the `!!timestamp`, `!!binary`, `!!set`, `!!omap`, `!!pairs` types; `!!merge` `<<` is also available alone as `YamlProfile::Yaml12WithMerge` (very common in real files).

## 3.2 Syntax Coverage

| Area | Supported constructs |
| :--- | :--- |
| Stream/documents | multi-document streams, `---` start, `...` end, directives `%YAML 1.2` (1.1 accepted and *warned*; other majors rejected), `%TAG !e! tag:example.com,2000:` handles, empty documents, BOM, `\n`/`\r\n`/`\r` line breaks |
| Collections | block sequences (`- x`), block mappings (`k: v`), flow sequences (`[a, b]`), flow mappings (`{a: 1}`), single-pair flow mappings in sequences (`[a: 1]`), complex keys (`? k` / `: v`), empty values, compact nested forms (`- - a`, `- k: v`) |
| Scalars | plain (multi-line folding), single-quoted (`''` escape), double-quoted (escapes `\0 \a \b \t \n \v \f \r \e \<space> \" \/ \\ \N \_ \L \P \xXX \uXXXX \UXXXXXXXX`, line folding with `\` continuation), block literal `\|` and folded `>` with chomping (`-` strip, `+` keep, default clip) and explicit indentation indicator (`\|2`) |
| Structure | anchors `&a`, aliases `*a` (an alias may only refer to an *earlier* anchor; re-defining an anchor shadows from that point on), tags (`!!str`, `!local`, `!<verbatim>`, `!e!suffix`), comments `#` (must be preceded by whitespace except at line start) |
| Indentation | spaces only; a tab used as indentation is a syntax error (a tab is allowed *inside* a line as separation); block sequences inside a mapping may be at the same indent as the key |
| Keys | any node; duplicate keys are an error by default (`DuplicateKeyPolicy::Error`), `LastWins`/`FirstWins` selectable; non-string keys are kept in `YamlNode` and stringified (`1` -> `"1"`) in `ConfigValue::Map` |
| JSON | every valid JSON document is a valid YAML 1.2 document (tested against the JSONTestSuite `y_` cases) |

## 3.3 API: Loader, Dumper, Composer

```vetra
$enum: YamlFlowStyle : u8 { Auto = 0, Block = 1, Flow = 2 }
$enum: YamlNodeKind : u8 { Scalar = 0, Sequence = 1, Mapping = 2 }
$enum: YamlProfile : u8 { Yaml12Core = 0, Yaml12Json = 1, Yaml12Failsafe = 2, Yaml12WithMerge = 3, Yaml11Compat = 4 }
$enum: DuplicateKeyPolicy : u8 { Error = 0, LastWins = 1, FirstWins = 2 }
$enum: YamlScalarStyle : u8 { Plain = 0, SingleQuoted = 1, DoubleQuoted = 2, Literal = 3, Folded = 4 }

$struct: YamlSafetyLimits {
    $field: usize max_nesting_depth;        # Default 128 (collections nested deeper -> ERR_CFG_LIMIT_EXCEEDED)
    $field: usize max_alias_expansions;     # number of alias dereferences resolved; default 1024
    $field: usize max_expanded_nodes;       # total nodes after alias expansion; default 1_000_000 (Billion-Laughs cap)
    $field: usize max_scalar_bytes;         # Default 16 MiB
    $field: usize max_document_bytes;       # Default 256 MiB
    $field: usize max_documents;            # Default 100_000 per stream
    $field: bool allow_custom_tags;         # Default false (safe schema only)
    $field: bool allow_recursive_aliases;   # Default false: an alias to an ancestor (cycle) -> ERR_CFG_YAML_ALIAS_BOMB
}

$struct: YamlNode {
    $field: YamlNodeKind kind;
    $field: str tag;
    $field: Option[str] anchor;
    $field: Option[str] value;               # scalar text after style processing (None for collections)
    $field: YamlScalarStyle scalar_style;
    $field: $list[YamlNode] children;        # Sequence: items; Mapping: key0, value0, key1, value1 ...
    $field: Option[str] comment_before;
    $field: Option[str] comment_inline;
    $field: YamlFlowStyle flow_style;
    $field: Option[YamlMark] start_mark;
    $field: Option[YamlMark] end_mark;
}

$struct: YamlDumpOptions {
    $field: bool default_flow_style;         # PyYAML default is False since 5.1; Vetra default false
    $field: bool sort_keys;                  # default false (insertion order); PyYAML default is true
    $field: u8 indent;                       # 2..9, default 2
    $field: usize width;                     # preferred line width, default 80; 0 = unlimited
    $field: bool allow_unicode;              # default true
    $field: bool explicit_start;             # emit '---'
    $field: bool explicit_end;               # emit '...'
    $field: bool canonical;
    $field: Option[YamlScalarStyle] default_style;
    $field: bool quote_ambiguous;            # quote strings that a YAML 1.1 loader would misread as bool/octal/int (yes, no, on, off, y, n, 0755, 1:30); default true
    $field: str line_break;                  # "\n" default
    $field: bool sequence_indent_dash_offset;# ruamel indent(sequence=4, offset=2) style
    $field: YamlProfile profile;
}

$cls: "YamlCodec" {
    $attr: safety: YamlSafetyLimits;
    $attr: typ: str;                         # "rt" (ruamel round-trip) | "safe" ; "unsafe" is N-A
    $attr: preserve_quotes: bool;
    $attr: explicit_start: bool;

    $static $method: "safe_load"(str yaml_src, &YamlSafetyLimits limits) -> Result[ConfigValue, ConfigError];                           # COMPUTE; exactly one document else ERR_CFG_YAML_SYNTAX
    $static $method: "safe_load_with"(str yaml_src, &YamlSafetyLimits limits, YamlProfile profile, DuplicateKeyPolicy dup) -> Result[ConfigValue, ConfigError];
    $static $method: "safe_load_all"(str yaml_src, &YamlSafetyLimits limits) -> Result[$list[ConfigValue], ConfigError];
    $static $method: "safe_load_iter"(str yaml_src, &YamlSafetyLimits limits) -> $iter[Result[ConfigValue, ConfigError]];                 # one document at a time; O(document) memory
    $static $method: "safe_dump"(&ConfigValue data, &YamlDumpOptions opts) -> Result[str, ConfigError];
    $static $method: "safe_dump_all"(&$list[ConfigValue] docs, &YamlDumpOptions opts) -> Result[str, ConfigError];
    $static $method: "compose"(str yaml_src, &YamlSafetyLimits limits) -> Result[YamlNode, ConfigError];                                  # representation graph with marks and comments
    $static $method: "compose_all"(str yaml_src, &YamlSafetyLimits limits) -> Result[$list[YamlNode], ConfigError];
    $static $method: "serialize"(&YamlNode node, &YamlDumpOptions opts) -> Result[str, ConfigError];                                      # PyYAML serialize: node graph -> text, lossless for comments/anchors
    $static $method: "construct"(&YamlNode node, YamlProfile profile) -> Result[ConfigValue, ConfigError];                                # node graph -> native value (merge keys, resolvers applied)
    $static $method: "represent"(&ConfigValue v) -> YamlNode;
    $static $method: "load_file"(str path, &YamlSafetyLimits limits) -> $handle[Result[ConfigValue, ConfigError]];                         # ASYNC
    $static $method: "dump_file"(str path, &ConfigValue data, &YamlDumpOptions opts) -> $handle[Result[$void, ConfigError]];              # ASYNC, atomic (section 7.5)
    $static $method: "add_constructor"(str yaml_tag, fn(&YamlNode) -> Result[ConfigValue, ConfigError] ctor) -> void;                     # registered tags only; tag must be in the allow-list, global registry is per-codec instance
    $static $method: "add_representer"(str type_name, fn(&ConfigValue) -> YamlNode repr) -> void;
    $static $method: "add_implicit_resolver"(str tag, str regex_pat, Option[str] first_chars) -> void;                                    # linear-time regex engine only (std-regex)
    $static $method: "add_path_resolver"(str tag, $list[str] path, YamlNodeKind kind) -> void;
}
```

`safe_load` is the only loader entry named `load`-like; there is no `load` without limits and no loader that instantiates types by name. `max_expanded_nodes` makes the classic Billion-Laughs document (`a: &a [x,x,...]`, `b: &b [*a,*a,...]`, ... nine levels) fail after at most 1e6 materialized nodes with `ERR_CFG_YAML_ALIAS_BOMB`, and alias expansion is **lazy by default** (shared `$rc` nodes) so that valid documents with many aliases do not multiply memory; materialization to a tree happens only for `to_json`/`dump` and is then subject to the cap.

## 3.4 Event API (libyaml parity) and Emitter

```vetra
$enum: YamlEvent {
    StreamStart, StreamEnd,
    DocumentStart(Option[(u8, u8)], $list[(str, str)], bool implicit),     # %YAML version, %TAG pairs
    DocumentEnd(bool implicit),
    Alias(str anchor),
    Scalar(Option[str] anchor, Option[str] tag, str value, YamlScalarStyle style, bool plain_implicit, bool quoted_implicit),
    SequenceStart(Option[str] anchor, Option[str] tag, YamlFlowStyle style),
    SequenceEnd,
    MappingStart(Option[str] anchor, Option[str] tag, YamlFlowStyle style),
    MappingEnd,
    Comment(str text)                                                       # only emitted by the round-trip parser
}

$cls: "YamlParser" {
    $static $method: "events"(str yaml_src, &YamlSafetyLimits limits) -> $iter[Result[(YamlEvent, YamlMark, YamlMark), ConfigError]];     # COMPUTE, pull parser (scan -> parse)
    $static $method: "scan"(str yaml_src) -> $iter[Result[YamlToken, ConfigError]];                                                         # token level, for tooling
}
$enum: YamlToken { StreamStart, StreamEnd, Directive(str, $list[str]), DocumentStart, DocumentEnd, BlockSequenceStart, BlockMappingStart, BlockEnd, FlowSequenceStart, FlowSequenceEnd, FlowMappingStart, FlowMappingEnd, BlockEntry, FlowEntry, Key, Value, Alias(str), Anchor(str), Tag(str, str), Scalar(str, YamlScalarStyle) }

$cls: "YamlEmitter" {
    $static $method: "new"(&YamlDumpOptions opts) -> YamlEmitter;
    $mtd:"emit"(YamlEvent ev) -> Result[$void, ConfigError];     # validates event order (ERR_CFG_YAML_SYNTAX on an invalid sequence)
    $mtd:"finish"() -> Result[str, ConfigError];
}
```

## 3.5 Round-Trip (ruamel.yaml parity)

`YamlRoundTrip` keeps, for every node: scalar style and quotes (`preserve_quotes`), flow vs block style, key order, anchors/aliases (incl. merge keys), tags, blank lines between entries (count), and comments (before, inline, after) attached by the position rules of ruamel (a comment on its own line belongs to the *next* node, a trailing comment to the *same-line* node). Edits (`set`, `insert_after`, `remove`, `rename_key`) re-emit only the touched lines; untouched lines are copied byte-for-byte, so `serialize(parse(x)) == x` for every input that the parser accepts (tested with the YAML Test Suite round-trip cases).

```vetra
$cls: "YamlRtDoc" { $attr: root: YamlNode; $attr: directives: $list[str]; }                    # one lossless document (CST + trivia)

$cls: "YamlRoundTrip" {
    $static $method: "parse"(str yaml_src, &YamlSafetyLimits limits) -> Result[YamlRtDoc, ConfigError];
    $mtd:"to_string"() -> str;                                                       # byte-exact for unedited documents
    $mtd:"get"(str dotted) -> Option[&YamlNode];
    $mtd:"set"(str dotted, ConfigValue v) -> Result[$void, ConfigError];       # keeps style/comments of the replaced scalar
    $mtd:"set_comment_before"(str dotted, str text, u8 indent) -> Result[$void, ConfigError];   # yaml_set_comment_before_after_key
    $mtd:"set_comment_inline"(str dotted, str text) -> Result[$void, ConfigError];
    $mtd:"insert_after"(str dotted_anchor_key, str key, ConfigValue v) -> Result[$void, ConfigError];
    $mtd:"remove"(str dotted) -> Result[bool, ConfigError];
    $mtd:"rename_key"(str dotted, str new_key) -> Result[$void, ConfigError];
    $mtd:"set_indent"(u8 mapping, u8 sequence, u8 offset) -> void;             # ruamel yaml.indent(mapping=, sequence=, offset=)
    $mtd:"documents"() -> $list[YamlRtDoc];
    $mtd:"documents_mut"() -> $list[&mut YamlRtDoc];                              # multi-document streams: one handle per document
}
```

## 3.6 YAML Dump Rules

Strings are emitted plain when they cannot be misread: a string is quoted if it is empty, has leading/trailing space, starts with an indicator (`-?:,[]{}#&*!|>'"%@\``), contains `: ` or ` #`, contains a control character, would resolve to a non-string under the **active profile or (with `quote_ambiguous`) under YAML 1.1** (`yes`, `no`, `on`, `off`, `y`, `n`, `null`, `~`, `0755`, `1:30`, numeric forms), or is one of `<<`/`=`. Multi-line strings use the literal block style `|` when `allow_unicode` and line width permit, else double-quoted with `\n`. Floats use the shortest round-trip decimal (`ryu`-class), `.inf`, `-.inf`, `.nan`; integers are decimal; bytes are `!!binary` base64 (wrapped at 76 columns, only in `Yaml11Compat` or with `emit_binary_tag`); `DateTime` values are `!!timestamp` only in `Yaml11Compat`, otherwise ISO 8601 strings.

## 3.7 PyYAML Compatibility View

```vetra
$struct: YAMLError {                      # PyYAML MarkedYAMLError shape; produced on request from ConfigError::to_yaml_error
    $field: str context;
    $field: Option[YamlMark] context_mark;
    $field: str problem;
    $field: Option[YamlMark] problem_mark;
}
$fn:"config_error_to_yaml_error"(&ConfigError e) -> YAMLError;
```

## 3.8 Worked Example: Kubernetes-Style Multi-Document Patch Preserving Comments

```vetra
$async $fn:"bump_replicas"(str path, i64 replicas) -> Result[$void, ConfigError] {
    $var: str src <- TextFile::read_all_utf8(path).await.map_err(config_io_error)?;
    $var: YamlRtDoc stream <- YamlRoundTrip::parse(&src, &YamlSafetyLimits::default())?;
    $for d in stream.documents_mut() {
        $if (d.get("kind").and_then($lambda(n): n.value.clone()) == Some("Deployment")) {
            d.set("spec.replicas", ConfigValue::Int(replicas))?;       # comments and quoting around the value are untouched
        }
    }
    $ret ConfigDocument::save_atomic_str(path, &stream.to_string()).await;
}
```

---

# 4. TOML v1.0

## 4.1 Types and Rules (TOML v1.0.0)

| Construct | Rule |
| :--- | :--- |
| Encoding | document is UTF-8; BOM rejected by default (`allow_bom`); control characters U+0000-U+0008, U+000A-U+001F, U+007F are invalid in comments and strings except tab (and newlines in multi-line strings) |
| Keys | bare `[A-Za-z0-9_-]+`, quoted (basic or literal string), dotted `a.b."c d".e`; whitespace around dots ignored; keys must be unique in their table; empty quoted key `""` is valid but discouraged |
| Strings | basic `"..."` (escapes `\b \t \n \f \r \" \\ \uXXXX \UXXXXXXXX`), literal `'...'` (no escapes), multi-line basic `"""` (first newline after the opener trimmed; a line-ending `\` trims following whitespace and newlines), multi-line literal `'''`; up to two adjacent quotes allowed before the closing delimiter |
| Integers | decimal with optional `+`/`-` and `_` separators between digits, `0x`, `0o`, `0b` (non-negative, no sign), no leading zeros in decimal; range 64-bit signed (out of range is an error) |
| Floats | decimal with fractional and/or exponent part, `inf`, `+inf`, `-inf`, `nan`, `+nan`, `-nan`; IEEE 754 binary64; `_` separators; no leading zeros; at least one digit each side of `.` |
| Booleans | `true`, `false` (lowercase only) |
| Date-times | offset date-time (`1979-05-27T07:32:00Z`, `T` may be a space; offset `+hh:mm`/`-hh:mm`/`Z`), local date-time, local date, local time; fractional seconds >= millisecond precision required, extra digits may be truncated; leap seconds not required |
| Arrays | `[ ... ]`, mixed types allowed (v1.0), newlines and trailing comma allowed |
| Tables | `[a.b]` headers; defining a table twice, or redefining a key as a table, is an error; defining a super-table *after* its sub-table is allowed once |
| Inline tables | `{ k = v, ... }` single line in v1.0, no trailing comma, fully self-contained (cannot be extended or redefined afterwards) |
| Arrays of tables | `[[a.b]]` appends; a statically defined array (`a = [...]`) cannot be extended by `[[a]]`; sub-tables attach to the most recent element |
| Comments | `#` to end of line |

TOML v1.1 additions (newlines and trailing commas inside inline tables, `\xHH` and `\e` escapes, optional seconds in times) are **not** accepted by default: `TomlParseOptions::toml11 = true` enables them and `ERR_CFG_UNSUPPORTED_FEATURE` is returned for them otherwise.

## 4.2 API

```vetra
$struct: TomlParseOptions {
    $field: bool toml11;                     # accept v1.1 additions
    $field: bool allow_bom;
    $field: bool parse_float_decimal;        # tomllib parse_float=Decimal analogue: floats become Str with exact digits in ConfigValue::Str; default false
    $field: usize max_depth;                 # default 128
    $field: usize max_document_bytes;        # default 64 MiB
}

$struct: TomlDumpOptions {
    $field: bool multiline_strings;
    $field: u8 indent_spaces;                # tomli_w default 4
    $field: bool sort_keys;                  # default false
    $field: bool inline_small_tables;        # tables with <= 4 scalar entries as inline tables
    $field: bool trailing_newline;           # default true
}

$cls: "Tomllib" {
    $static $method: "load"[R: Reader](R fp) -> $handle[Result[ConfigValue, ConfigError]];                                # ASYNC; binary reader as in tomllib.load
    $static $method: "loads"(str s) -> Result[ConfigValue, ConfigError];                                                    # COMPUTE; TOMLDecodeError analogue with line/column
    $static $method: "loads_with"(str s, &TomlParseOptions opts) -> Result[ConfigValue, ConfigError];
    $static $method: "dumps"(&ConfigValue obj, &TomlDumpOptions opts) -> Result[str, ConfigError];                          # root must be Map; Null values rejected (TOML has no null): ERR_CFG_TYPE_MISMATCH
    $static $method: "validate"(str s) -> $list[ConfigError];                                                               # all errors, not just the first (editor integration)
}

$cls: "TomlEditDoc" {                      # tomlkit / toml_edit parity: lossless CST
    $static $method: "parse"(str s) -> Result[TomlEditDoc, ConfigError];
    $mtd:"get"(str table_dotted_key) -> Option[&ConfigValue];
    $mtd:"set"(str table_dotted_key, ConfigValue val) -> Result[$void, ConfigError];                           # keeps decor (leading/trailing whitespace, inline comment) of the replaced value
    $mtd:"set_with_comment"(str table_dotted_key, ConfigValue val, str inline_comment) -> $void;
    $mtd:"remove"(str table_dotted_key) -> Result[bool, ConfigError];
    $mtd:"insert_table"(str dotted, bool implicit <- false) -> Result[$void, ConfigError];
    $mtd:"add_array_of_tables"(str key, $list[ConfigValue] tables) -> Result[$void, ConfigError];
    $mtd:"push_aot_table"(str key, ConfigValue table) -> Result[$void, ConfigError];
    $mtd:"set_comment_before"(str dotted, str text) -> Result[$void, ConfigError];
    $mtd:"sort_table"(str dotted, bool recursive <- false) -> Result[$void, ConfigError];
    $mtd:"keys"(str dotted_table) -> Result[$list[str], ConfigError];
    $mtd:"to_string_roundtrip"() -> str;                                              # byte-exact for unedited documents
    $mtd:"to_value"() -> ConfigValue;
}
```

Edit rules: the CST keeps *trivia* (whitespace, comments, blank lines) attached to the item that follows; `set` on an existing key reuses its key token and surrounding trivia; a new key in an existing table is appended after the last key of that table (before the next header) with the table's observed indentation; a new table is appended at the end of the file separated by one blank line; `remove` of a key also removes its *leading* comment block only when that block is directly adjacent (no blank line); dotted/implicit tables are created with the shortest form that preserves the document's existing style (`a.b = 1` vs `[a]` + `b = 1`).

## 4.3 Worked Example: Add a Dependency to a Manifest Preserving Everything Else

```vetra
$async $fn:"add_dependency"(str manifest_path, str name, str version) -> Result[$void, ConfigError] {
    $var: str src <- TextFile::read_all_utf8(manifest_path).await.map_err(config_io_error)?;
    $var: TomlEditDoc doc <- TomlEditDoc::parse(&src)?;
    $var: str key <- "dependencies." + name;
    $if (doc.get(&key).is_some()) { $ret Err(ConfigError { kind: ConfigFormatError::ERR_CFG_TOML_DUPLICATE_KEY, message: "dependency exists", mark: None, context_mark: None, source: Some(manifest_path), path: Some(key) }); }
    doc.set_with_comment(&key, ConfigValue::Str(version), "added by tool")?;       # appended inside [dependencies], formatting and comments elsewhere unchanged
    $ret ConfigDocument::save_atomic_str(manifest_path, &doc.to_string_roundtrip()).await;
}
```

---

# 5. INI / `configparser` / `.properties`

## 5.1 `configparser` Semantics (Python 3.13 parity)

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `default_section` | `"DEFAULT"` | values here are inherited by every section |
| `delimiters` | `("=", ":")` | first delimiter on a line splits key from value |
| `comment_prefixes` | `("#", ";")` | full-line comments |
| `inline_comment_prefixes` | none | inline comments need whitespace before the prefix when enabled |
| `strict` | true | duplicate section or option within one source is `ERR_CFG_INI_DUPLICATE` |
| `empty_lines_in_values` | true | blank lines inside an indented continuation belong to the value |
| `allow_no_value` | false | `key` without delimiter yields `None` |
| `allow_unnamed_section` | false | options before the first header belong to an unnamed section (3.13) |
| `interpolation` | Basic | `BasicInterpolation`: `%(name)s`, `%%` escapes `%`; `ExtendedInterpolation`: `${name}` (same section) and `${section:name}`, `$$` escapes `$`; nesting depth limit 10 (`MAX_INTERPOLATION_DEPTH`) |
| `optionxform` | lower-case | option names are case-insensitive unless `case_sensitive_keys`; section names are case-sensitive |
| multi-line values | by indentation | a more-indented line continues the previous value |
| `getboolean` accepts | `1 yes true on` / `0 no false off` (case-insensitive) | anything else: `ERR_CFG_TYPE_MISMATCH` |
| `converters` | `getint getfloat getboolean` + custom | `register_converter("list", fn)` adds `getlist` |

`RawConfigParser` is `interpolation = None`; `SectionProxy` gives dictionary-style access to one section (`parser.section("db").get_int("port", Some(5432))`).

## 5.2 API

```vetra
$enum: IniInterpolationKind : u8 { NoneRaw = 0, BasicPercent = 1, ExtendedDollarBrace = 2 }

$struct: IniOptions {
    $field: str default_section;
    $field: bool allow_no_value;
    $field: bool strict;
    $field: $list[str] delimiters;               # default ["=", ":"]
    $field: $list[str] comment_prefixes;         # default ["#", ";"]
    $field: Option[$list[str]] inline_comment_prefixes;
    $field: bool empty_lines_in_values;
    $field: bool allow_unnamed_section;
    $field: IniInterpolationKind interpolation;
    $field: bool case_sensitive_keys;
}

$cls: "ConfigParser" {
    $attr: default_section: str;             # Python DEFAULTSECT = "DEFAULT"
    $attr: allow_no_value: bool;
    $attr: strict: bool;                     # Reject duplicate sections/options
    $attr: delimiters: $list[str];           # Default ["=", ":"]
    $attr: comment_prefixes: $list[str];     # Default ["#", ";"]
    $attr: interpolation: IniInterpolationKind;

    $static $method: "new"(IniInterpolationKind interp, bool allow_no_value, bool strict) -> ConfigParser;
    $static $method: "with_options"(&IniOptions opts) -> ConfigParser;
    $mtd:"read"(&$list[str] filenames) -> $handle[Result[$list[str], ConfigError]];                  # ASYNC; returns the files actually read, missing files skipped (as Python)
    $mtd:"read_file"[R: Reader](R fp, str source_name) -> $handle[Result[$void, ConfigError]];       # ASYNC
    $mtd:"read_string"(str ini_text, str source_name) -> Result[$void, ConfigError];                 # COMPUTE
    $mtd:"read_dict"(&$dict[str, $dict[str, str]] dictionary) -> Result[$void, ConfigError];
    $mtd:"sections"() -> $list[str];
    $mtd:"has_section"(str section) -> bool;
    $mtd:"add_section"(str section) -> Result[$void, ConfigError];
    $mtd:"remove_section"(str section) -> bool;
    $mtd:"options"(str section) -> Result[$list[str], ConfigError];
    $mtd:"has_option"(str section, str option) -> bool;
    $mtd:"items"(str section, bool raw <- false) -> Result[$list[(str, Option[str])], ConfigError];
    $mtd:"get"(str section, str option, bool raw, Option[str] fallback) -> Result[str, ConfigError];
    $mtd:"getint"(str section, str option, bool raw, Option[i64] fallback) -> Result[i64, ConfigError];
    $mtd:"getfloat"(str section, str option, bool raw, Option[f64] fallback) -> Result[f64, ConfigError];
    $mtd:"getboolean"(str section, str option, bool raw, Option[bool] fallback) -> Result[bool, ConfigError];
    $mtd:"getconverted"(str section, str option, str converter, Option[str] fallback) -> Result[ConfigValue, ConfigError];
    $mtd:"register_converter"(str name, fn(str) -> Result[ConfigValue, ConfigError] f) -> void;
    $mtd:"set"(str section, str option, Option[str] value) -> Result[$void, ConfigError];            # value containing '%' under BasicPercent must be escaped as '%%' -> ERR_CFG_INI_INTERPOLATION
    $mtd:"remove_option"(str section, str option) -> Result[bool, ConfigError];
    $mtd:"write"[W: Writer](&mut W fp, bool space_around_delimiters) -> $handle[Result[$void, ConfigError]];   # ASYNC
    $mtd:"write_string"(bool space_around_delimiters) -> str;
    $mtd:"to_value"() -> ConfigValue;                                                                     # {section: {option: value}}; DEFAULT merged per Python semantics
}

$struct: IniDoc { $field: $list[str] sections; }
```

Interpolation algorithm (Basic): `%(name)s` references are expanded recursively against the *same section then DEFAULT*; a reference to a missing option is `ERR_CFG_INI_INTERPOLATION` (message names the option and chain); more than 10 nested expansions or a cycle is `ERR_CFG_INI_INTERPOLATION` (depth); a lone `%` not followed by `(` or `%` is a syntax error. Extended: `${section:option}`; `$` not followed by `{` or `$` is a syntax error.

## 5.3 `.properties` (Java `java.util.Properties` parity)

Grammar: logical lines are physical lines joined when the previous line ends in an *odd* number of backslashes (the continuation's leading whitespace is dropped); comment lines start with `#` or `!` after optional whitespace; key ends at the first unescaped `=`, `:` or whitespace; separators may be surrounded by whitespace; value runs to end of logical line; escapes `\t \n \r \f \\ \= \: \# \!`, `\uXXXX`, and `\<space>`; unknown escapes drop the backslash. Default decoding is UTF-8 (the legacy ISO-8859-1 behaviour of `Properties.load(InputStream)` is available as `PropertiesCharset::Latin1`, which also makes `store` escape non-Latin-1 as `\uXXXX`).

```vetra
$enum: PropertiesCharset : u8 { Utf8 = 0, Latin1 = 1 }

$cls: "PropertiesFile" {
    $static $method: "parse"(str text) -> Result[$list[(str, str)], ConfigError];                              # COMPUTE; ordered, duplicates kept (last wins in to_map)
    $static $method: "load"(str path, PropertiesCharset cs) -> $handle[Result[$list[(str, str)], ConfigError]];  # ASYNC
    $static $method: "to_map"(&$list[(str, str)] props) -> $dict[str, str];
    $static $method: "store"(&$list[(str, str)] props, Option[str] comment, PropertiesCharset cs) -> str;      # escapes key/value specials; '#' timestamp comment omitted for reproducibility
    $static $method: "expand"(str value, &$dict[str, str] props, usize max_depth <- 10usize) -> Result[str, ConfigError];   # ${key} substitution (Spring/Maven style), cycle-safe
}
```

---

# 6. DOTENV

## 6.1 Parsing Rules (python-dotenv / dotenvy parity profile)

| Form | Meaning |
| :--- | :--- |
| `KEY=value` | unquoted: value ends at end of line; surrounding whitespace trimmed; a ` #comment` (whitespace before `#`) is stripped |
| `export KEY=value` | leading `export ` allowed and ignored |
| `KEY='literal'` | single quotes: no escapes, no expansion; may span lines |
| `KEY="escaped\n"` | double quotes: escapes `\n \r \t \" \\ \$ \'`, expansion active; may span lines |
| `KEY=` | empty string; `KEY` alone is `None` (key present, no value) |
| `${VAR}` / `${VAR:-default}` | expansion: source order is **process environment first** unless `override = true`, then keys defined earlier in the file; `:-` default applies when unset or empty (`-` only when unset) |
| `KEY=a\\ b` | in unquoted values `\` has no special meaning (so Windows paths survive) |
| comment lines | `#` at line start |
| duplicate keys | last wins; `strict_duplicates` makes it `ERR_CFG_DOTENV_PARSE` |
| invalid | unterminated quote, key containing whitespace or `=`, `${` without `}` -> `ERR_CFG_DOTENV_PARSE` with line number |

The Docker/Compose `--env-file` dialect differs (no quote processing, no expansion in plain Docker): select `DotEnvDialect::DockerRaw` to reproduce it; `DotEnvDialect::Compose` implements `docker compose` interpolation (`${VAR:?error}`, `${VAR:+alt}`, `$$` escape).

## 6.2 API

```vetra
$enum: DotEnvDialect : u8 { PythonDotenv = 0, DockerRaw = 1, Compose = 2 }

$struct: DotEnvOptions { $field: DotEnvDialect dialect; $field: bool expand_vars; $field: bool override_env; $field: bool strict_duplicates; $field: usize max_expansion_depth; $field: $list[str] secret_key_patterns; }   # secret_key_patterns default: *PASSWORD*, *SECRET*, *TOKEN*, *KEY*, *CREDENTIAL* (case-insensitive globs)

$cls: "DotEnvFile" {
    $attr: entries: $list[(str, Option[str])];
    $static $method: "parse_file"(str path, bool expand_vars) -> $handle[Result[DotEnvFile, ConfigError]];       # ASYNC
    $static $method: "parse_str"(str text, &DotEnvOptions opts) -> Result[DotEnvFile, ConfigError];               # COMPUTE
    $static $method: "find_dotenv"(Option[str] starting_dir, str filename <- ".env", bool usecwd <- false) -> $handle[Option[str]];   # ASYNC; walks parent directories to the filesystem root
    $static $method: "dotenv_values"(str path) -> $handle[Result[$dict[str, Option[str]], ConfigError]];          # ASYNC
    $static $method: "set_key"(str path, str key, str value, str quote_mode <- "always") -> $handle[Result[$void, ConfigError]];   # ASYNC; creates file (mode 0600); replaces in place; keeps other lines/comments
    $static $method: "unset_key"(str path, str key) -> $handle[Result[bool, ConfigError]];
    $mtd:"get"(str key) -> Option[str];
    $mtd:"get_secret"(str key) -> Option[$secret str];
    $mtd:"to_value"() -> ConfigValue;                                                                       # secret-pattern keys become Secret(..)
    $mtd:"export_into_process"(bool overwrite_existing) -> usize;                                         # returns number of variables set; COMPUTE + env mutation gate
}
```

`export_into_process` mutates the process environment through the single serialized environment gate of [`std-process-library.md`](../systems/std-process-library.md) (environment mutation is not thread-safe on POSIX `setenv`; Vetra serializes it and rejects the call from a non-main routine unless `allow_env_mutation_from_routine` is set).

---

# 7. CROSS-FORMAT SERVICES

## 7.1 Schema Validation (JSON-Schema subset over `ConfigValue`)

Supported keywords (Draft 2020-12 semantics for the subset): `type` (`null boolean integer number string array object`), `enum`, `const`, `required`, `properties`, `additionalProperties`, `patternProperties`, `propertyNames`, `minProperties`/`maxProperties`, `items`, `prefixItems`, `minItems`/`maxItems`, `uniqueItems`, `contains`, `minimum`/`maximum`/`exclusiveMinimum`/`exclusiveMaximum`/`multipleOf`, `minLength`/`maxLength`/`pattern` (linear-time regex), `format` (`date`, `date-time`, `time`, `uri`, `email`, `hostname`, `ipv4`, `ipv6`, `uuid`, `duration`), `oneOf`/`anyOf`/`allOf`/`not`, `if`/`then`/`else`, `dependentRequired`, `default` (applied only by `apply_defaults`), local `$ref`/`$defs` (`#/$defs/x`); remote `$ref` is rejected (`ERR_CFG_UNSUPPORTED_FEATURE`). TOML/YAML date-times validate against `format: date-time`/`date`/`time` by variant.

```vetra
$struct: SchemaViolation { $field: str path; $field: str keyword; $field: str message; $field: Option[YamlMark] mark; }

$cls: "ConfigSchema" {
    $static $method: "from_json"(str json_schema_text) -> Result[ConfigSchema, ConfigError];            # COMPUTE; schema itself validated
    $static $method: "from_value"(&ConfigValue schema) -> Result[ConfigSchema, ConfigError];
    $mtd:"validate"(&ConfigValue v) -> $list[SchemaViolation];                                    # all violations, stable order
    $mtd:"validate_strict"(&ConfigValue v) -> Result[$void, ConfigError];                         # first violation as ERR_CFG_SCHEMA_VIOLATION
    $mtd:"apply_defaults"(&mut ConfigValue v) -> usize;                                           # inserts schema defaults for missing keys; returns count
    $mtd:"describe"() -> str;                                                                       # human-readable key list with types and defaults (used for --help)
}
```

## 7.2 Typed Deserialization

```vetra
$trait: ConfigDeserialize {
    $fn:"from_config"(&ConfigValue v, &str path) -> Result[Self, ConfigError];
}
$trait: ConfigSerialize {
    $fn:"to_config"() -> ConfigValue;
}

$cls: "ConfigLoader" {
    $static $method: "deserialize"[T: ConfigDeserialize](&ConfigValue v) -> Result[T, ConfigError];     # integer-to-float widening allowed, float-to-int only when integral; unknown fields -> error if T is #[deny_unknown] (derive attribute `$deny_unknown`)
    $static $method: "serialize"[T: ConfigSerialize](&T v) -> ConfigValue;
}
```

`ConfigDeserialize` is derived for structs by the `$derive` mechanism of [`std-higher-order-functions-library.md`](../core/std-higher-order-functions-library.md); field attributes `$rename("x")`, `$default`, `$deny_unknown`, `$flatten`, `$secret` control mapping. Errors carry the dotted path (`server.listen[1].port: expected u16, found string`).

## 7.3 Layered Configuration and Merge

```vetra
$enum: SeqMerge : u8 { Replace = 0, Append = 1, UniqueAppend = 2 }
$struct: MergePolicy { $field: SeqMerge sequences; $field: bool null_removes_key; $field: bool deep_maps; }    # defaults: Replace, false, true

$struct: ConfigLayer { $field: str name; $field: ConfigValue value; }
$cls: "ConfigLayers" {
    $static $method: "new"() -> ConfigLayers;
    $mtd:"add"(str name, ConfigValue v) -> void;                           # later layers override earlier ones
    $mtd:"add_file"(str path, bool required) -> $handle[Result[$void, ConfigError]];       # ASYNC; format by extension (.yaml/.yml/.toml/.ini/.cfg/.properties/.env), missing optional file skipped
    $mtd:"add_env"(str prefix, str separator <- "__", bool lowercase_keys <- true) -> void;  # section 7.4
    $mtd:"add_args"(&$list[str] args) -> Result[$void, ConfigError];                        # --a.b=1, --flag, --no-flag, --list=a,b
    $mtd:"resolve"(&MergePolicy policy) -> ConfigValue;
    $mtd:"explain"(str dotted) -> $list[(str, ConfigValue)];                                    # which layer supplied/overrode the value
}
```

Default precedence (lowest to highest): built-in defaults, system file, user file, project file, `.env`, process environment, command-line arguments. Maps merge recursively; scalars and (by default) sequences are replaced; `null_removes_key` lets a higher layer delete a key by setting it to `Null` (YAML) so TOML users use an explicit `unset` list.

## 7.4 Environment Overrides

`add_env("APP", "__")` maps `APP__DB__HOST=x` to path `db.host`; keys are lower-cased unless disabled; values are parsed with **type inference from the existing value** in lower layers when present (a `Str("5432")` over an `Int` base becomes `Int(5432)`), otherwise as `Bool` for `true/false`, `Int`/`Float` for numeric text, else `Str`; `APP__LIST__0=a`, `APP__LIST__1=b` builds a sequence; a trailing `_FILE` suffix (`APP__DB__PASSWORD_FILE=/run/secrets/pw`) reads the secret from that file (Docker secrets convention) and tags it `Secret`.

## 7.5 Atomic and Concurrent-Safe Editing

```vetra
$struct: SaveOptions { $field: bool keep_mode; $field: bool keep_owner; $field: bool backup; $field: Option[str] expected_hash; }   # expected_hash = BLAKE3 hex of the bytes that were read (optimistic concurrency)

$cls: "ConfigDocument" {
    $attr: format: ConfigFormat;

    $static $method: "load_yaml_stream"(str path, &YamlSafetyLimits limits) -> $handle[Result[$list[ConfigValue], ConfigError]];     # ASYNC
    $static $method: "load_toml_preserving"(str path) -> $handle[Result[TomlEditDoc, ConfigError]];
    $static $method: "load_ini"(str path, bool case_sensitive_keys) -> $handle[Result[ConfigParser, ConfigError]];
    $static $method: "load_properties"(str path) -> $handle[Result[$dict[str, str], ConfigError]];
    $static $method: "load_typed"[T: ConfigDeserialize](str path, ConfigFormat fmt) -> $handle[Result[T, ConfigError]];
    $static $method: "load_value"(str path) -> $handle[Result[ConfigValue, ConfigError]];                                           # format by extension
    $static $method: "save_atomic_str"(str path, str content) -> $handle[Result[$void, ConfigError]];
    $static $method: "save_atomic_with"(str path, str content, &SaveOptions opts) -> $handle[Result[$void, ConfigError]];

    $mtd:"set_preserving_comments"(str dotted_key, ConfigValue val) -> Result[$void, ConfigError];
    $mtd:"save_atomic"(str path) -> $handle[Result[$void, ConfigError]];
}
```

`save_atomic*`: write `<path>.tmp.<random>` in the same directory (mode copied from the target, else `0644`, `0600` for dotenv/secret-tagged documents), `fsync` it (SYNC-GATE), rename over the target, `fsync` the directory (SYNC-GATE); when `expected_hash` is set the target is re-read and hashed under an advisory lock before the rename and `ERR_CFG_CONCURRENT_MODIFICATION` is returned on mismatch (compare-and-swap edit). A failure at any step leaves the original file untouched and removes the temp file.

---

# 8. FORMAL STATE MACHINE: MULTI-DOC CONFIG LOADER (`config_multi_doc_loader_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_cfg_stream_open    { $id: 0; $name: "CFG_STREAM_OPENED"; }
$struct: $state_cfg_doc_tokenizing { $id: 1; $name: "CFG_LEXING_CST_TOKENS"; $doc_idx: u32; }
$struct: $state_cfg_alias_resolving { $id: 2; $name: "CFG_ALIAS_BUDGET_CHECK"; $expansions: usize; }
$struct: $state_cfg_bomb_rejected  { $id: 3; $name: "CFG_BILLION_LAUGHS_ABORTED"; }
$struct: $state_cfg_doc_validated  { $id: 4; $name: "CFG_DOCUMENTS_READY"; }
$struct: $state_cfg_roundtrip_saved {
    $id: 5;
    $name: "CFG_CST_COMMENTS_PRESERVED_COMMIT";
    $bytes_written: u64;
}

$stmac: ($name <- "config_multi_doc_loader_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cfg_stream_open;

    $transition: ($from <- &$state_cfg_stream_open, $to <- &$state_cfg_doc_tokenizing, $guard <- (stream_ready == true)) {
        $current_state <- &$state_cfg_doc_tokenizing;
    }
    $transition: ($from <- &$state_cfg_doc_tokenizing, $to <- &$state_cfg_alias_resolving, $guard <- (aliases_present == true)) {
        $current_state <- &$state_cfg_alias_resolving;
    }
    $transition: ($from <- &$state_cfg_alias_resolving, $to <- &$state_cfg_bomb_rejected, $guard <- (expansions > max_alias_expansions || expanded_nodes > max_expanded_nodes)) {
        $current_state <- &$state_cfg_bomb_rejected;
    }
    $transition: ($from <- &$state_cfg_alias_resolving, $to <- &$state_cfg_doc_validated, $guard <- (schema_valid == true)) {
        $current_state <- &$state_cfg_doc_validated;
    }
    $transition: ($from <- &$state_cfg_doc_tokenizing, $to <- &$state_cfg_doc_validated, $guard <- (no_aliases_and_eof == true)) {
        $current_state <- &$state_cfg_doc_validated;
    }
    $transition: ($from <- &$state_cfg_doc_validated, $to <- &$state_cfg_roundtrip_saved, $guard <- (atomic_save_committed == true)) {
        $current_state <- &$state_cfg_roundtrip_saved;
    }
}
```

---

# 9. PIPELINE & WORKED EXAMPLES

```vetra
# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "load_and_validate_config_pipeline"(str toml_path) -> $handle[Result[TomlEditDoc, ConfigError]] {
    $pl: (serial, SISE) {
        $stage: "parse_lossless_cst_tokens" {
            # Parse comments, whitespace trivia, and dotted table keys into CST
        }
        $stage: "redact_secret_interpolations" {
            # Tag $secret environment expansions to prevent accidental plaintext logging
        }
    }
    $ret ConfigDocument::load_toml_preserving(toml_path);
}

$async $fn: "entry_config_files_worked_example"() -> i32 {
    $var: TomlEditDoc doc <- ConfigDocument::load_toml_preserving("Vetra.toml").await.unwrap();
    $var: str roundtrip <- doc.to_string_roundtrip();
    $ret 0;
}
```

Worked example: layered service configuration with schema validation, typed struct and secret handling:

```vetra
$struct: DbCfg { $field: str host; $field: u16 port; $field: $secret str password; $field: u32 pool_size; }
$struct: AppCfg { $field: str listen; $field: DbCfg db; $field: $list[str] feature_flags; }

$async $fn:"load_app_config"(str project_dir) -> Result[AppCfg, ConfigError] {
    $var: ConfigLayers layers <- ConfigLayers::new();
    layers.add("defaults", defaults_value());                                              # caller-defined tiny map: listen, db.port = 5432, db.pool_size = 10
    layers.add_file(project_dir + "/app.toml", true).await?;                               # required
    layers.add_file(project_dir + "/app.local.yaml", false).await?;                        # optional override
    layers.add_env("APP", "__", true);                                                     # APP__DB__PASSWORD_FILE=/run/secrets/db -> db.password (Secret)
    $var: ConfigValue merged <- layers.resolve(&MergePolicy { sequences: SeqMerge::Replace, null_removes_key: false, deep_maps: true });
    $var: ConfigSchema schema <- ConfigSchema::from_json(&TextFile::read_all_utf8(project_dir + "/app.schema.json").await.map_err(config_io_error)?)?;
    $var: $list[SchemaViolation] bad <- schema.validate(&merged);
    $if (bad.len() > 0usize) { $ret Err(ConfigError { kind: ConfigFormatError::ERR_CFG_SCHEMA_VIOLATION, message: bad[0].message.clone(), mark: bad[0].mark.clone(), context_mark: None, source: None, path: Some(bad[0].path.clone()) }); }
    $ret ConfigLoader::deserialize[AppCfg](&merged);
}
```

Worked example: migrate an INI file into TOML preserving section order:

```vetra
$fn:"ini_to_toml"(str ini_text) -> Result[str, ConfigError] {
    $var: ConfigParser cp <- ConfigParser::new(IniInterpolationKind::NoneRaw, false, true);
    cp.read_string(&ini_text, "<migrate>")?;
    $var: ConfigValue v <- cp.to_value();                                                 # values are strings; TOML typing is a separate, explicit step
    $ret Tomllib::dumps(&v, &TomlDumpOptions { multiline_strings: true, indent_spaces: 0u8, sort_keys: false, inline_small_tables: false, trailing_newline: true });
}
```

---

# 10. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:   { ConfigFormat, ConfigValue, ConfigPathSeg, YamlFlowStyle, YamlNodeKind, YamlProfile, DuplicateKeyPolicy, YamlScalarStyle, YamlEvent, YamlToken,
               IniInterpolationKind, PropertiesCharset, DotEnvDialect, SeqMerge, ConfigFormatError },
    $struct: { YamlSafetyLimits, YamlMark, YAMLError, YamlNode, YamlDumpOptions, TomlDateTime, TomlParseOptions, TomlDumpOptions,
               ConfigSecret, ConfigError, ConfigChange, IniOptions, IniDoc, DotEnvOptions, SchemaViolation, MergePolicy, ConfigLayer, SaveOptions,
               $state_cfg_stream_open, $state_cfg_doc_tokenizing, $state_cfg_alias_resolving, $state_cfg_bomb_rejected, $state_cfg_doc_validated, $state_cfg_roundtrip_saved },
    $obj:    { ConfigPath, ConfigValueOps, YamlCodec, YamlParser, YamlEmitter, YamlRoundTrip, YamlRtDoc, Tomllib, TomlEditDoc, ConfigParser, PropertiesFile, DotEnvFile,
               ConfigSchema, ConfigLoader, ConfigLayers, ConfigDocument },
    $trait:  { ConfigDeserialize, ConfigSerialize },
    $fn:     { config_io_error, config_error_to_yaml_error, bump_replicas, add_dependency, load_app_config, ini_to_toml, load_and_validate_config_pipeline },
    $stmac:  { config_multi_doc_loader_fsm }
}
```

---

# 11. ERROR TAXONOMY (`ConfigFormatError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ConfigFormatError` -> `@error_band("E8660..E8679")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now 20 of 20 used (first six variants previously spelled `YamlSyntaxError`, `YamlAliasBomb`, `YamlUnsafeTag`, `TomlParseError`, `IniInterpolationErr`, `DotEnvParseError`; codes and meanings unchanged); further variants need a registry band extension (gap R2-B-09). The failing location travels in `ConfigError` (marks, path, source).

```vetra
@error_band("E8660..E8679")
$enum: ConfigFormatError : u16 {
    ERR_CFG_YAML_SYNTAX            = 8660,   # Indentation, tab-in-indent, scanner/parser error, bad directive, event-order error; YamlMark line/col
    ERR_CFG_YAML_ALIAS_BOMB        = 8661,   # Alias expansion exceeded max_alias_expansions / max_expanded_nodes, or a recursive alias with allow_recursive_aliases = false
    ERR_CFG_YAML_UNSAFE_TAG        = 8662,   # Non-YAML-1.2 tag (e.g. !!python/object) rejected by the safe loader
    ERR_CFG_TOML_PARSE             = 8663,   # TOML v1.0.0 syntax error (bad escape, bad number/date form, unterminated string, invalid control char)
    ERR_CFG_INI_INTERPOLATION      = 8664,   # Missing key, cycle, depth > 10, or syntax error in %(key)s / ${section:key} interpolation
    ERR_CFG_DOTENV_PARSE           = 8665,   # Unterminated quote, invalid key, unterminated ${ in .env file
    ERR_CFG_YAML_DUPLICATE_KEY     = 8666,   # duplicate mapping key under DuplicateKeyPolicy::Error
    ERR_CFG_LIMIT_EXCEEDED         = 8667,   # nesting depth / scalar size / document size / document count over the configured limit
    ERR_CFG_TOML_DUPLICATE_KEY     = 8668,   # TOML key or table defined twice, inline table / static array extended
    ERR_CFG_TOML_VALUE_RANGE       = 8669,   # TOML integer outside i64, invalid calendar date, offset out of range
    ERR_CFG_INI_SECTION_MISSING    = 8670,   # NoSection / NoOption / MissingSectionHeader (option before first header)
    ERR_CFG_INI_DUPLICATE          = 8671,   # strict mode: duplicate section or option in one source
    ERR_CFG_SCHEMA_VIOLATION       = 8672,   # validate_strict failed (path + keyword attached)
    ERR_CFG_TYPE_MISMATCH          = 8673,   # typed getter / deserialize found another type (path attached); getboolean on a non-boolean word
    ERR_CFG_PATH_INVALID           = 8674,   # malformed dotted path or index
    ERR_CFG_CONCURRENT_MODIFICATION = 8675,  # expected_hash mismatch on atomic save
    ERR_CFG_IO                     = 8676,   # wrapped OS error (read/write/rename/fsync); cause attached
    ERR_CFG_ENCODING               = 8677,   # input is not valid UTF-8 (or BOM where forbidden)
    ERR_CFG_PROPERTIES_PARSE       = 8678,   # bad \u escape or dangling continuation in .properties
    ERR_CFG_UNSUPPORTED_FEATURE    = 8679    # YAML 1.1 / TOML 1.1 construct in strict mode, remote $ref, unsupported schema keyword
}
```

---

# 12. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & RESOURCE LIMITS

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `YamlCodec` / `YamlParser` | Stateless parser/serializer; returns `ConfigValue`/`YamlNode` tree (arena on `$tier2_dram`) | `Send + Sync` | Parse O(bytes + expanded nodes <= cap) | SafeLoader only (never instantiates arbitrary classes); event parser is O(nesting) |
| `YamlRoundTrip` / `TomlEditDoc` | Owns lossless CST preserving comments, key order and whitespace | read-only operations read; mutating operations edit | O(bytes); edit O(touched lines) | `to_string()` preserves untouched formatting byte-for-byte |
| `Tomllib` | Stateless | `Send + Sync` | O(bytes) | duplicate-key detection with a per-table hash set |
| `ConfigParser` / `PropertiesFile` / `DotEnvFile` | Owns section/key map | mutating operations write; read-only operations read | O(1) lookup; interpolation O(depth * length) | Supports `BasicInterpolation` and `ExtendedInterpolation` |
| `ConfigSchema` | immutable compiled schema | `Send + Sync` | validation O(value size * keywords) | regexes compiled once (linear-time engine) |
| `ConfigLayers` | owns layer values | mutating operations build; read-only operations resolve | O(total size) | `explain` is O(layers) |

Resource limits (all configurable): YAML nesting 128, alias dereferences 1024, expanded nodes 1_000_000, scalar 16 MiB, document 256 MiB, documents per stream 100 000; TOML depth 128, document 64 MiB; INI interpolation depth 10; dotenv expansion depth 10; schema validation recursion 64, `$ref` depth 32; all limits exceeded -> `ERR_CFG_LIMIT_EXCEEDED` (or `ERR_CFG_YAML_ALIAS_BOMB` for alias caps), never a crash or unbounded allocation.

---

# 13. EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| YAML Billion Laughs (`&a [*a, *a, ...]` nested 9 levels) | Enforces `max_alias_expansions` (default 1024) and `max_expanded_nodes` (default 1,000,000) and `max_nesting_depth` (default 128); aborts with `ERR_CFG_YAML_ALIAS_BOMB` / `ERR_CFG_LIMIT_EXCEEDED` |
| YAML 1.1 `yes`/`no`/`on`/`off` ("Norway problem") | `YamlCodec` defaults to **YAML 1.2 Core Schema**: `no`, `off`, `on` are strings, only `true`/`false` are booleans; the dumper quotes them so a 1.1 reader sees strings |
| YAML `!!python/object` or custom executable tags | Rejected unconditionally with `ERR_CFG_YAML_UNSAFE_TAG` (there is no opt-in) |
| YAML tab indentation | `ERR_CFG_YAML_SYNTAX` with the tab's mark (a tab after the first non-space character of a line is allowed) |
| YAML duplicate key | error by default; `{a: 1, a: 2}` -> `ERR_CFG_YAML_DUPLICATE_KEY` at the second key's mark |
| YAML merge key `<<` | only with `Yaml12WithMerge`/`Yaml11Compat`; explicit keys override merged keys; merging a non-mapping is `ERR_CFG_TYPE_MISMATCH` |
| YAML `012` and `0o14` | `012` is decimal 12 (Core Schema); `0o14` is octal 12; a file mode such as `0755` must be written `0o755` to be read as octal by a 1.2 loader |
| YAML `1e3` | a float (1000.0) under the YAML 1.2 Core pattern `[0-9]+(\.[0-9]*)?([eE][-+]?[0-9]+)?`; the YAML 1.1 profile requires a `.` and reads it as a string |
| YAML empty document / only comments | `safe_load` returns `Null`; `safe_load_all` yields one `Null` per explicit `---` document |
| TOML v1.0.0 duplicate keys or redefining inline table | Rejected with `ERR_CFG_TOML_DUPLICATE_KEY` |
| TOML `a.b = 1` followed by an `[a]` header | `ERR_CFG_TOML_DUPLICATE_KEY` (dotted keys already defined table `a`); `[a.b]` followed by `[a]` is valid |
| TOML `nan` / `inf` | parsed as floats; `ConfigValueOps::to_json` rejects them (`ERR_CFG_TYPE_MISMATCH`) |
| TOML integer `9223372036854775808` | `ERR_CFG_TOML_VALUE_RANGE` |
| TOML `0777` | `ERR_CFG_TOML_PARSE` (no leading zeros; use `0o777`) |
| TOML local time `07:32:00.999999999` | nanosecond precision kept; > 9 digits truncated |
| INI option before first section | `ERR_CFG_INI_SECTION_MISSING` unless `allow_unnamed_section` |
| INI `%` in value with BasicInterpolation | must be `%%`; `set` rejects a lone `%` (`ERR_CFG_INI_INTERPOLATION`); `get(raw=true)` returns stored text |
| INI keys | lower-cased by default; `case_sensitive_keys` keeps case; DEFAULT values appear in every section's `options` |
| `.properties` `a\=b=c` | key is `a=b`, value `c` |
| `.env` secret values | Marked `$secret` when key matches `secret_key_patterns` or when loaded via `load_and_validate_config_pipeline` so debuggers/logs redact them |
| `.env` `${A:-x}` where `A=""` | uses `x` (`:-` treats empty as unset); `${A-x}` uses empty string |
| BOM at file start | stripped for YAML/INI/dotenv/properties; TOML rejects unless `allow_bom` |
| CRLF files | accepted everywhere; round-trip editors preserve each line's original terminator |

---

# 14. SECURITY NOTES

- **No code execution from data**: there is no tag-to-constructor registry that can reach arbitrary types; `add_constructor` accepts only tags under the application's own namespace and runs the callback with a `YamlNode` (data), never evaluating strings.
- **Resource exhaustion**: Billion-Laughs (alias), deeply nested flow collections, huge scalars, giant documents, quadratic key-uniqueness checks, regex backtracking in implicit resolvers and schema `pattern` are all bounded (section 12); every parser is linear in input length plus the capped expanded node count.
- **Type confusion**: the Core Schema's narrow implicit typing avoids YAML 1.1 surprises (`NO` -> false, `1:30` -> 5400, `0777` -> 511); the dumper quotes ambiguous strings so a generated file is read back identically by a 1.1 loader.
- **Secrets**: `ConfigValue::Secret`, `$secret str` fields and `get_secret` never appear in `Debug`/`Display`, `to_json`, `explain` output or `ConfigError` messages (values are replaced by `***`); `$secret` buffers are zeroized on drop (SYNC-GATE); `DotEnvFile::set_key` creates files with mode `0600`; `_FILE` secrets are read once and zeroized after use.
- **Path/injection**: `ConfigLayers::add_file` never follows a path obtained from a config value (no include directives); there is no `!include`/`$ref`-to-file feature. Environment layering is the only external input and is namespaced by prefix.
- **Atomic writes**: `save_atomic*` prevents torn configs on crash and refuses to write through a symlink whose target is outside the original directory unless `follow_symlinks` is set.
- **Process environment mutation** (`export_into_process`): serialized through the process library gate; values containing NUL are rejected.
- **Diagnostics**: error messages include line/column and a short snippet limited to 80 characters with secret-pattern keys elided.

---

# 15. KNOWN-ANSWER EXAMPLES, TESTS & BENCHMARKS

Core-schema resolution (YAML 1.2.2) and TOML 1.0.0 examples used as oracles:

| Input | Result |
| :--- | :--- |
| YAML `yes`, `no`, `on`, `off`, `y`, `n` | strings |
| YAML `~`, `null`, `Null`, `NULL`, empty | null |
| YAML `0o14`, `0x1F`, `012`, `-17` | int 12, 31, 12, -17 |
| YAML `1_000`, `1:30`, `0b101` | strings |
| YAML `.inf`, `-.Inf`, `.NaN`, `1.5e3` | +inf, -inf, NaN, 1500.0 |
| YAML `a: &x [1]` / `b: *x` | `b` is `[1]` (shared, not copied, until materialization) |
| TOML `a.b.c = 1` | `{a: {b: {c: 1}}}` |
| TOML `0xDEAD_BEEF`, `0o755`, `0b1101`, `1_000`, `+1.5e2` | int 3735928559, 493, 13, 1000, float 150.0 |
| TOML `"""\nfoo"""` | `"foo"` (first newline trimmed) |
| TOML `1979-05-27T07:32:00Z` / `1979-05-27 07:32:00` / `07:32:00` | offset date-time (offset 0) / local date-time / local time |
| INI `[a]` `x=1` `y=%(x)s2` (Basic) | `y` = `"12"` |
| INI `getboolean("yes")`, `("Off")` | true, false |
| `.properties` `k\ey = v\u0041` | key `k\ey` is not an escape: unknown `\e` drops the backslash -> key `key`, value `vA` |
| `.env` `A="x\ny"` / `B='x\ny'` | `A` = `x`, newline, `y`; `B` = `x\ny` with a literal backslash and `n` |

Required corpora: the YAML Test Suite (yaml-test-suite, ~400 cases with events, JSON and emitted-YAML expectations), `toml-test` (valid/invalid, encoder tests), JSONTestSuite `y_` cases for the YAML-superset check, CPython `Lib/test/test_configparser.py`, `test_tomllib` data, Java `PropertiesTest` vectors, python-dotenv's test files.

```vetra
$test: "yaml_norway_problem_and_alias_bomb" {
    $var: YamlSafetyLimits lim <- YamlSafetyLimits::default();
    $var: ConfigValue n <- YamlCodec::safe_load("country: NO\n", &lim)?;
    assert_eq(ConfigValueOps::get_str(&n, "country")?, "NO");
    assert_eq(YamlCodec::safe_load("a: &a [*a, *a]\n", &lim).unwrap_err().kind, ConfigFormatError::ERR_CFG_YAML_ALIAS_BOMB);
}

$test: "yaml_core_schema_resolution" {
    $var: YamlSafetyLimits lim <- YamlSafetyLimits::default();
    $var: ConfigValue v <- YamlCodec::safe_load("a: yes\nb: 0o14\nc: 0x1F\nd: 012\ne: 1_000\nf: .inf\ng: ~\nh: 1.5e3\n", &lim)?;
    assert_eq(ConfigValueOps::get_str(&v, "a")?, "yes");
    assert_eq(ConfigValueOps::get_int(&v, "b")?, 12I64);
    assert_eq(ConfigValueOps::get_int(&v, "c")?, 31I64);
    assert_eq(ConfigValueOps::get_int(&v, "d")?, 12I64);
    assert_eq(ConfigValueOps::get_str(&v, "e")?, "1_000");
    assert_true(ConfigValueOps::get_float(&v, "f")?.is_infinite());
    assert_eq(ConfigValueOps::get_float(&v, "h")?, 1500.0f64);
}

$test: "yaml_tab_indent_and_duplicate_key_errors" {
    $var: YamlSafetyLimits lim <- YamlSafetyLimits::default();
    assert_eq(YamlCodec::safe_load("a:\n\tb: 1\n", &lim).unwrap_err().kind, ConfigFormatError::ERR_CFG_YAML_SYNTAX);
    assert_eq(YamlCodec::safe_load("{a: 1, a: 2}\n", &lim).unwrap_err().kind, ConfigFormatError::ERR_CFG_YAML_DUPLICATE_KEY);
    assert_eq(YamlCodec::safe_load("x: !!python/object:os.system {}\n", &lim).unwrap_err().kind, ConfigFormatError::ERR_CFG_YAML_UNSAFE_TAG);
}

$test: "yaml_roundtrip_is_byte_exact_with_comments" {
    $var: str src <- "# top\na: 1   # keep\n\nb:\n  - x\n  - 'y'\n";
    $var: YamlRtDoc d <- YamlRoundTrip::parse(src, &YamlSafetyLimits::default())?;
    assert_eq(d.to_string(), src);
    d.set("a", ConfigValue::Int(2I64))?;
    assert_eq(d.to_string(), "# top\na: 2   # keep\n\nb:\n  - x\n  - 'y'\n");
}

$test: "toml_values_and_rules" {
    $var: ConfigValue v <- Tomllib::loads("a.b.c = 1\nh = 0xDEAD_BEEF\no = 0o755\ns = \"\"\"\nfoo\"\"\"\nt = 1979-05-27T07:32:00Z\n")?;
    assert_eq(ConfigValueOps::get_int(&v, "a.b.c")?, 1I64);
    assert_eq(ConfigValueOps::get_int(&v, "h")?, 3735928559I64);
    assert_eq(ConfigValueOps::get_int(&v, "o")?, 493I64);
    assert_eq(ConfigValueOps::get_str(&v, "s")?, "foo");
    assert_eq(Tomllib::loads("a = 1\na = 2\n").unwrap_err().kind, ConfigFormatError::ERR_CFG_TOML_DUPLICATE_KEY);
    assert_eq(Tomllib::loads("n = 0777\n").unwrap_err().kind, ConfigFormatError::ERR_CFG_TOML_PARSE);
    assert_eq(Tomllib::loads("n = 9223372036854775808\n").unwrap_err().kind, ConfigFormatError::ERR_CFG_TOML_VALUE_RANGE);
}

$test: "toml_edit_preserves_comments_and_adds_key" {
    $var: str src <- "# manifest\n[package]\nname = \"x\"  # keep\n\n[dependencies]\n";
    $var: TomlEditDoc d <- TomlEditDoc::parse(src)?;
    assert_eq(d.to_string_roundtrip(), src);
    d.set("dependencies.serde", ConfigValue::Str("1"))?;
    assert_eq(d.to_string_roundtrip(), "# manifest\n[package]\nname = \"x\"  # keep\n\n[dependencies]\nserde = \"1\"\n");
}

$test: "ini_interpolation_and_booleans" {
    $var: ConfigParser cp <- ConfigParser::new(IniInterpolationKind::BasicPercent, false, true);
    cp.read_string("[a]\nx=1\ny=%(x)s2\nflag=Yes\n", "<t>")?;
    assert_eq(cp.get("a", "y", false, None)?, "12");
    assert_true(cp.getboolean("a", "flag", false, None)?);
    cp.read_string("[b]\nz=%(missing)s\n", "<t>")?;
    assert_eq(cp.get("b", "z", false, None).unwrap_err().kind, ConfigFormatError::ERR_CFG_INI_INTERPOLATION);
}

$test: "dotenv_quotes_and_expansion" {
    $var: DotEnvOptions o <- DotEnvOptions { dialect: DotEnvDialect::PythonDotenv, expand_vars: true, override_env: true, strict_duplicates: false, max_expansion_depth: 10usize, secret_key_patterns: [] };
    $var: DotEnvFile f <- DotEnvFile::parse_str("A=\"x\\ny\"\nB='x\\ny'\nC=${MISSING:-d}\nexport D=1 # c\n", &o)?;
    assert_eq(f.get("A"), Some("x\ny"));
    assert_eq(f.get("B"), Some("x\\ny"));
    assert_eq(f.get("C"), Some("d"));
    assert_eq(f.get("D"), Some("1"));
    assert_eq(DotEnvFile::parse_str("K=\"open\n", &o).unwrap_err().kind, ConfigFormatError::ERR_CFG_DOTENV_PARSE);
}

$test: "schema_validation_and_layer_precedence" {
    $var: ConfigSchema s <- ConfigSchema::from_json("{\"type\":\"object\",\"required\":[\"port\"],\"properties\":{\"port\":{\"type\":\"integer\",\"minimum\":1,\"maximum\":65535}}}")?;
    $var: ConfigValue ok <- Tomllib::loads("port = 8080\n")?;
    $var: ConfigValue bad <- Tomllib::loads("port = 70000\n")?;
    assert_eq(s.validate(&ok).len(), 0usize);
    assert_eq(s.validate(&bad)[0].keyword, "maximum");
    $var: ConfigLayers l <- ConfigLayers::new();
    l.add("file", Tomllib::loads("[db]\nhost = \"a\"\nport = 1\n")?);
    l.add("env", Tomllib::loads("[db]\nport = 2\n")?);
    $var: ConfigValue m <- l.resolve(&MergePolicy { sequences: SeqMerge::Replace, null_removes_key: false, deep_maps: true });
    assert_eq(ConfigValueOps::get_int(&m, "db.port")?, 2I64);
    assert_eq(ConfigValueOps::get_str(&m, "db.host")?, "a");
}

$bench: "toml_cst_roundtrip_parse"(iterations: 2_000, warmup: 100) {
    $measure: [ "mib_per_s" ];
    $var: TomlEditDoc d <- TomlEditDoc::parse(&bench_toml_64kib)?;
    black_box(d.to_string_roundtrip());
}

$bench: "yaml_safe_load_1mib"(iterations: 200, warmup: 10) {
    $measure: [ "mib_per_s", "peak_rss_kib" ];
    black_box(YamlCodec::safe_load(&bench_yaml_1mib, &YamlSafetyLimits::default())?);
}

$bench: "yaml_alias_bomb_rejection_latency"(iterations: 1_000, warmup: 10) {
    $measure: [ "us_per_op" ];
    black_box(YamlCodec::safe_load(&bench_billion_laughs, &YamlSafetyLimits::default()).is_err());   # must abort in < 5 ms, memory < 64 MiB
}
```

Platform notes: scanners use SIMD (SSE4.2 `pcmpestri`/AVX2/AVX-512 `vpcmpeqb`, ARM NEON/SVE2) to skip plain-scalar runs and find line ends; UTF-8 validation uses the Keiser-Lemire method; results are byte-identical to the scalar implementation. No GPU path (branchy, latency-bound).

---

# 16. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Format | Vetra (`$std::$file::yaml`, `toml`, `ini`) | C (`libyaml` / `tomlc99`) | C++ (`yaml-cpp` / `toml++`) | Python (`PyYAML` / `tomllib` / `tomlkit` / `configparser`) | Rust (`serde_yaml` / `toml` / `toml_edit`) | Java (`SnakeYAML` / `tomlj`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| YAML load | `YamlCodec::safe_load` | `yaml_parser_t` | `YAML::Load` | `yaml.safe_load` | `serde_saphyr` / `yaml_rust2` | `new Yaml(new SafeConstructor(opts)).load` |
| YAML events | `YamlParser::events` / `YamlEmitter` | `yaml_parser_parse`, `yaml_emitter_emit` | `YAML::EmitterEvents` | `yaml.parse` / `yaml.emit` | `yaml_rust2::parser` | `Yaml.parse` |
| YAML round-trip | `YamlRoundTrip` | none | none | `ruamel.yaml` | none (saphyr partial) | none (SnakeYAML Engine comments partial) |
| YAML limits | `YamlSafetyLimits` | none | none | none (PyYAML unbounded) | `serde_yaml` recursion limit 128 | `LoaderOptions.maxAliasesForCollections` (50), `nestingDepthLimit` (50), `codePointLimit` (3 MiB) |
| TOML (read) | `Tomllib` | `toml_parse` | `toml::parse` | `tomllib` | `toml` | `Toml.parse` |
| TOML (CST edit) | `TomlEditDoc` | none | `toml::table` (no trivia) | `tomlkit` | `toml_edit` | none |
| INI | `ConfigParser` | `inih` | `simpleini` | `configparser` | `rust-ini` | `ini4j` |
| `.properties` | `PropertiesFile` | none | none | `jproperties` | `java-properties` | `java.util.Properties` |
| dotenv | `DotEnvFile` | none | `dotenv-cpp` | `python-dotenv` | `dotenvy` | `dotenv-java` |
| Schema | `ConfigSchema` | `jsonschema-c` | `valijson` | `jsonschema` | `jsonschema` crate | `networknt json-schema-validator` |
| Typed config | `ConfigLoader` | none | none | `pydantic-settings` | `serde` + `config` / `figment` | Spring `@ConfigurationProperties` |

Migration notes: `yaml.load(f)` without a `Loader` must become `YamlCodec::safe_load`; `yaml.safe_dump(d)` defaults differ (PyYAML sorts keys and uses flow style for leaf collections before 5.1): set `sort_keys: true` and `default_flow_style: false` explicitly to reproduce output; `ruamel.yaml.YAML(typ="rt")` -> `YamlRoundTrip`; `tomllib.load(open(p, "rb"))` -> `Tomllib::load` (binary reader) ; `tomli_w.dumps` -> `Tomllib::dumps` (rejects `None`); `tomlkit.parse` -> `TomlEditDoc::parse`; `configparser.ConfigParser()` defaults (Basic interpolation, lower-cased keys) are preserved by `ConfigParser::new(BasicPercent, ..)`; Java `Properties.load(InputStream)` Latin-1 files need `PropertiesCharset::Latin1`; `python-dotenv` `load_dotenv(override=False)` = `export_into_process(false)`.

---

# 17. CROSS-REFERENCES

- [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md) - JSON (YAML 1.2 superset check, schema interchange); [`std-file-xml-html-library.md`](std-file-xml-html-library.md) - XML configs.
- [`std-file-text-markdown-library.md`](std-file-text-markdown-library.md) - frontmatter splitting feeds `YamlCodec`/`Tomllib`; text charset and newline handling.
- [`std-regex-library.md`](../core/std-regex-library.md) - linear-time regex for resolvers and schema `pattern`; [`std-process-library.md`](../systems/std-process-library.md) - environment gate; [`std-crypto-primitives-library.md`](../crypto/std-crypto-primitives-library.md) - BLAKE3 for `expected_hash`.
- [`std-higher-order-functions-library.md`](../core/std-higher-order-functions-library.md) - `$derive` for `ConfigDeserialize`; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.


## Additional source libraries: config loading (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `dynaconf` | layered settings from files and environment | layering rules over the yaml toml ini module and the environment (os services); `core/configparser` for ini files |
| `omegaconf` | hierarchical configuration with interpolation | same layering plus interpolation (stub) |
| `hydra-core` | composable configuration for applications | same layering and command line overrides of the cli args module |
| `configobj` | nested ini like configuration | `core/configparser` (sections, options) plus nesting by dotted section names |
| `envconfig` | struct fields from environment variables | environment access of os services mapped through a field table; not built |
| `godotenv` | reads `.env` files into the environment | key value file reader (`core/configparser` default section style); setting the environment is os services |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `cfg_to_container` / `cfg_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "config_text_image", version one, kind "config_document_image" | text, uint |

Remaining: value tree through the same preorder mapping as json_tree_to_container (tier two).
