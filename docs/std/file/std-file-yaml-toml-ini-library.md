# YAML, TOML, INI & DOTENV CONFIG FILES LIBRARY ($std:$file:config)

- **NOTE**: This specification defines the complete **YAML 1.2, TOML v1.0, INI, `.cfg`/`.conf`, `.properties`, and `.env` Configuration File Standard Library** (`$std:$file:config`, `$default` scope), featuring comment- and whitespace-preserving Concrete Syntax Tree (CST) round-trip editing, multi-document YAML streams (`---`), anchor/alias expansion with Billion-Laughs memory/depth protection, `$secret` `.env` redaction, and schema validation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:config::yaml`** | `.yaml`, `.yml` (YAML 1.2 Core Schema) | `PyYAML` (`SafeLoader`, `BaseLoader`, `SafeDumper`, `safe_load`/`safe_load_all`, `safe_dump`/`safe_dump_all`, `Node` graph, `add_constructor`/`add_representer`) + `ruamel.yaml` round-trip (`YAML`) + Billion-Laughs cap |
| **`$std:$file:config::toml`** | `.toml` (TOML v1.0) | Python 3.11+ `tomllib` (`load`/`loads`, `TOMLDecodeError`, `parse_float`) + `tomli_w` / `tomlkit` lossless CST round-trip editor |
| **`$std:$file:config::ini`** | `.ini`, `.cfg`, `.conf`, `.properties` | Python `configparser` (`ConfigParser`, `RawConfigParser`, `BasicInterpolation`, `ExtendedInterpolation`, `SectionProxy`, error hierarchy) + Java `.properties` |
| **`$std:$file:config::dotenv`** | `.env`, `.env.local`, `.env.production` | `python-dotenv` (`load_dotenv`, `dotenv_values`, `find_dotenv`, `set_key`, `unset_key`), `${VAR:-default}`, `$secret` log redaction |

---

# 2. PYTHON `PyYAML` / `ruamel.yaml`, `tomllib` / `tomlkit`, `configparser` & `dotenv` APIs (`$std:$file:config`)

```vetra
$enum: ConfigFormat : uint8 { Yaml12 = 0, Toml10 = 1, IniSectioned = 2, DotEnv = 3, JavaProperties = 4 }
$enum: YamlFlowStyle : uint8 { Auto = 0, Block = 1, Flow = 2 }
$enum: YamlNodeKind : uint8 { Scalar = 0, Sequence = 1, Mapping = 2 }

$struct: YamlSafetyLimits {
    $field: usize max_nesting_depth;        # Default 128
    $field: usize max_alias_expansions;     # Blocks Billion-Laughs YAML bombs (default 1024 nodes)
    $field: usize max_scalar_bytes;         # Default 16 MB
    $field: bool allow_custom_tags;         # Default false (safe schema only)
}

$struct: YamlMark {
    $field: String name;
    $field: usize index;
    $field: usize line;
    $field: usize column;
}

$struct: YAMLError {
    $field: String context;
    $field: Option[YamlMark] context_mark;
    $field: String problem;
    $field: Option[YamlMark] problem_mark;
}

$struct: YamlNode {
    $field: YamlNodeKind kind;
    $field: String tag;
    $field: Option[String] anchor;
    $field: Option[String] comment_before;
    $field: Option[String] comment_inline;
    $field: YamlFlowStyle flow_style;
}

$struct: TomlDumpOptions {
    $field: bool multiline_strings;
    $field: uint8 indent_spaces;
}

$cls: ($name <- "YamlCodec") {
    $attr: safety: YamlSafetyLimits;
    $attr: typ: String;                      # "rt" (ruamel round-trip) | "safe" | "unsafe"
    $attr: preserve_quotes: bool;
    $attr: explicit_start: bool;

    $static $method: "safe_load"(str yaml_src, YamlSafetyLimits limits) -> Result[ConfigValue, YAMLError];
    $static $method: "safe_load_all"(str yaml_src, YamlSafetyLimits limits) -> Result[Vec[ConfigValue], YAMLError];
    $static $method: "safe_dump"(const &ConfigValue data, bool default_flow_style, bool sort_keys, uint8 indent, bool allow_unicode) -> Result[String, YAMLError];
    $static $method: "safe_dump_all"(const &[ConfigValue] docs, bool default_flow_style, bool sort_keys) -> Result[String, YAMLError];
    $static $method: "compose"(str yaml_src, YamlSafetyLimits limits) -> Result[YamlNode, YAMLError];
    $static $method: "compose_all"(str yaml_src, YamlSafetyLimits limits) -> Result[Vec[YamlNode], YAMLError];
    $static $method: "add_constructor"(str yaml_tag, Fn[(const &YamlNode) -> Result[ConfigValue, YAMLError]] ctor) -> void;
    $static $method: "add_representer"(str type_name, Fn[(const &ConfigValue) -> YamlNode] repr) -> void;
    $static $method: "add_implicit_resolver"(str tag, str regex_pat, Option[str] first_chars) -> void;
}

$cls: ($name <- "Tomllib") {
    $static $method: "load"[R: Reader](R fp) -> Result[ConfigValue, FileFormatError];
    $static $method: "loads"(str s) -> Result[ConfigValue, FileFormatError];
    $static $method: "dumps"(const &ConfigValue obj, TomlDumpOptions opts) -> Result[String, FileFormatError];
}

$cls: ($name <- "TomlEditDoc") {
    $method: "get"(str table_dotted_key) -> Option[&ConfigValue];
    $method: "set_with_comment"(str table_dotted_key, ConfigValue val, str inline_comment) -> void;
    $method: "add_array_of_tables"(str key, Vec[ConfigValue] tables) -> Result[void, FileFormatError];
    $method: "to_string_roundtrip"() -> String;
}

$enum: IniInterpolationKind : uint8 { NoneRaw = 0, BasicPercent = 1, ExtendedDollarBrace = 2 }

$cls: ($name <- "ConfigParser") {
    $attr: default_section: String;          # Python DEFAULTSECT = "DEFAULT"
    $attr: allow_no_value: bool;
    $attr: strict: bool;                     # Reject duplicate sections/options
    $attr: delimiters: Vec[String];          # Default ["=", ":"]
    $attr: comment_prefixes: Vec[String];    # Default ["#", ";"]
    $attr: interpolation: IniInterpolationKind;

    $static $method: "new"(IniInterpolationKind interp, bool allow_no_value, bool strict) -> ConfigParser;
    $method: "read"(const &[str] filenames) -> Result[Vec[String], SystemError];
    $method: "read_file"[R: Reader](R fp, str source_name) -> Result[void, FileFormatError];
    $method: "read_string"(str ini_text, str source_name) -> Result[void, FileFormatError];
    $method: "read_dict"(const &Map[String, Map[String, String]] dictionary) -> Result[void, FileFormatError];
    $method: "sections"() -> Vec[String];
    $method: "has_section"(str section) -> bool;
    $method: "add_section"(str section) -> Result[void, FileFormatError];
    $method: "remove_section"(str section) -> bool;
    $method: "options"(str section) -> Result[Vec[String], FileFormatError];
    $method: "has_option"(str section, str option) -> bool;
    $method: "get"(str section, str option, bool raw, Option[String] fallback) -> Result[String, FileFormatError];
    $method: "getint"(str section, str option, bool raw, Option[int64] fallback) -> Result[int64, FileFormatError];
    $method: "getfloat"(str section, str option, bool raw, Option[float64] fallback) -> Result[float64, FileFormatError];
    $method: "getboolean"(str section, str option, bool raw, Option[bool] fallback) -> Result[bool, FileFormatError];
    $method: "set"(str section, str option, Option[str] value) -> Result[void, FileFormatError];
    $method: "remove_option"(str section, str option) -> Result[bool, FileFormatError];
    $method: "write"[W: Writer](mut &W fp, bool space_around_delimiters) -> Result[void, IoFailure];
}

$cls: ($name <- "ConfigDocument") {
    $attr: format: ConfigFormat;

    $static $method: "load_yaml_stream"(str path, YamlSafetyLimits limits) -> Result[Vec[YamlDoc], FileFormatError];
    $static $method: "load_toml_preserving"(str path) -> Result[TomlEditDoc, FileFormatError];
    $static $method: "load_ini"(str path, bool case_sensitive_keys) -> Result[IniDoc, FileFormatError];
    $static $method: "load_properties"(str path) -> Result[Map[String, String], FileFormatError];
    $static $method: "load_typed"[T: ConfigDeserialize](str path, ConfigFormat fmt) -> Result[T, FileFormatError];

    $method: "set_preserving_comments"(str dotted_key, ConfigValue val) -> Result[void, FileFormatError];
    $method: "save_atomic"(str path) -> Result[void, SystemError];
}

$cls: ($name <- "DotEnvFile") {
    $static $method: "parse_file"(str path, bool expand_vars) -> Result[DotEnvFile, FileFormatError];
    $static $method: "find_dotenv"(Option[str] starting_dir) -> Option[String];
    $static $method: "dotenv_values"(str path) -> Result[Map[String, Option[String]], FileFormatError];
    $static $method: "set_key"(str path, str key, str value) -> Result[void, SystemError];
    $static $method: "unset_key"(str path, str key) -> Result[bool, SystemError];
    $method: "get_secret"(str key) -> Option[$secret String];
    $method: "export_into_process"(bool overwrite_existing) -> usize;
}
```

---

# 3. FORMAL STATE MACHINE: MULTI-DOC CONFIG LOADER (`config_multi_doc_loader_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_cfg_stream_open    { $id: 0; $name: "CFG_STREAM_OPENED"; }
$struct: $state_cfg_doc_tokenizing { $id: 1; $name: "CFG_LEXING_CST_TOKENS"; $doc_idx: uint32; }
$struct: $state_cfg_alias_resolving { $id: 2; $name: "CFG_ALIAS_BUDGET_CHECK"; $expansions: usize; }
$struct: $state_cfg_bomb_rejected  { $id: 3; $name: "CFG_BILLION_LAUGHS_ABORTED"; }
$struct: $state_cfg_doc_validated  { $id: 4; $name: "CFG_DOCUMENTS_READY"; }

$stmac: ($name <- "config_multi_doc_loader_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cfg_stream_open;

    $transition: ($from <- &$state_cfg_stream_open, $to <- &$state_cfg_doc_tokenizing, $guard <- (stream_ready == true)) {
        $current_state <- &$state_cfg_doc_tokenizing;
    }
    $transition: ($from <- &$state_cfg_doc_tokenizing, $to <- &$state_cfg_alias_resolving, $guard <- (aliases_present == true)) {
        $current_state <- &$state_cfg_alias_resolving;
    }
    $transition: ($from <- &$state_cfg_alias_resolving, $to <- &$state_cfg_bomb_rejected, $guard <- (expansions > max_alias_expansions)) {
        $current_state <- &$state_cfg_bomb_rejected;
    }
    $transition: ($from <- &$state_cfg_alias_resolving, $to <- &$state_cfg_doc_validated, $guard <- (schema_valid == true)) {
        $current_state <- &$state_cfg_doc_validated;
    }
    $transition: ($from <- &$state_cfg_doc_tokenizing, $to <- &$state_cfg_doc_validated, $guard <- (no_aliases_and_eof == true)) {
        $current_state <- &$state_cfg_doc_validated;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { ConfigFormat, YamlFlowStyle, YamlNodeKind, IniInterpolationKind },
    $struct: { YamlSafetyLimits, YamlMark, YAMLError, YamlNode, TomlDumpOptions, $state_cfg_stream_open, $state_cfg_doc_tokenizing, $state_cfg_alias_resolving, $state_cfg_bomb_rejected, $state_cfg_doc_validated },
    $obj:    { YamlCodec, Tomllib, TomlEditDoc, ConfigParser, ConfigDocument, DotEnvFile },
    $stmac:  { config_multi_doc_loader_fsm }
}
```

---

# 5. JSON-SCHEMA TO CONFIG VALIDATOR, SECRET REDACTION PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_cfg_roundtrip_saved {
    $id: 5;
    $name: "CFG_CST_COMMENTS_PRESERVED_COMMIT";
    $bytes_written: uint64;
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "load_and_validate_config_pipeline"(str toml_path) -> Result[TomlEditDoc, FileFormatError] {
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

$fn: "entry_config_files_worked_example"() -> i32 {
    $var: TomlEditDoc doc <- ConfigDocument::load_toml_preserving("Vetra.toml").unwrap();
    $var: String roundtrip <- doc.to_string_roundtrip();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::yaml`, `toml`, `ini`)

## 1. Error Taxonomy (`ConfigFormatError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ConfigFormatError` -> `@error_band("E8660..E8679")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8660..E8679")
$enum: ConfigFormatError : u16 {
    YamlSyntaxError     = 8660,   # Indentation, tab-in-indent, or scanner error with YamlMark line/col
    YamlAliasBomb       = 8661,   # Anchor/alias expansion exceeded YamlSafetyLimits.max_alias_expansions
    YamlUnsafeTag       = 8662,   # Non-YAML-1.2 tag (e.g. !!python/object) rejected by SafeLoader
    TomlParseError      = 8663,   # TOML v1.0.0 syntax error, duplicate key, or mixed-type array in strict mode
    IniInterpolationErr = 8664,   # Missing key or cycle in %(key)s / ${section:key} interpolation
    DotEnvParseError    = 8665    # Unterminated quote in .env file
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `YamlCodec` | Stateless parser/serializer; returns `YamlNode` tree | `Send + Sync` | Parse O(bytes + alias_budget) | SafeLoader only (never instantiates arbitrary classes) |
| `Tomllib` / `TomlEditDoc` | `TomlEditDoc` owns lossless CST preserving comments, key order, and whitespace | `&self` read; `&mut self` edit | O(bytes) | `to_string_roundtrip()` preserves untouched formatting |
| `ConfigParser` / `DotEnvFile` | Owns section/key map | `&mut self` write; `&self` read | O(1) lookup | Supports `BasicInterpolation` and `ExtendedInterpolation` |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| YAML Billion Laughs (`&a [*a, *a, ...]`) | Enforces `max_alias_expansions` (default 100) and `max_depth` (default 64); aborts with `YamlAliasBomb` |
| YAML 1.1 `yes`/`no`/`on`/`off` ("Norway problem") | `YamlCodec` defaults to **YAML 1.2 Core Schema**: `no`, `off`, `on` are strings, only `true`/`false` are booleans |
| YAML `!!python/object` or custom executable tags | Rejected unconditionally with `YamlUnsafeTag` |
| TOML v1.0.0 duplicate keys or redefining inline table | Rejected with `TomlParseError` |
| `.env` secret values | Marked `$secret` when loaded via `load_and_validate_config_pipeline` so debuggers/logs redact them |

## 4. Cross-Language Equivalence Map

| Format | Vetra (`$std::$file::yaml`, `toml`, `ini`) | C (`libyaml` / `tomlc99`) | C++ (`yaml-cpp` / `toml++`) | Python (`PyYAML` / `tomllib` / `tomlkit` / `configparser`) | Rust (`serde_yaml` / `toml` / `toml_edit`) | Java (`SnakeYAML` / `tomlj`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| YAML | `YamlCodec`, `YamlNode` | `yaml_parser_t` | `YAML::Node` | `yaml.safe_load` | `serde_saphyr` / `yaml_rust2` | `LoaderOptions` + `Yaml` |
| TOML (read / CST) | `Tomllib`, `TomlEditDoc` | `toml_parse` | `toml::parse` | `tomllib`, `tomlkit` | `toml`, `toml_edit` | `Toml.parse` |
| INI / .env | `ConfigParser`, `DotEnvFile` | `inih` | `simpleini` | `configparser`, `python-dotenv` | `rust-ini`, `dotenvy` | `ini4j` |

## 5. Test & Benchmark Guidance

```vetra
$test: "yaml_norway_problem_and_alias_bomb" {
    $var: YamlNode n <- YamlCodec::load_str("country: NO\n")?;
    assert_eq(n.get("country")?.as_str()?, "NO");
    assert_true(YamlCodec::load_str("a: &a [*a, *a]\n").is_err());
}

$bench: "toml_cst_roundtrip_parse" {
    $var: TomlEditDoc _ <- ConfigDocument::load_toml_preserving("Vetra.toml")?;
}
```
