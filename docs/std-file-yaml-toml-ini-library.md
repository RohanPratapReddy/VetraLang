# YAML, TOML, INI & DOTENV CONFIG FILES LIBRARY ($std:$file:config)

- **NOTE**: This specification defines the complete **YAML 1.2, TOML v1.0, INI, `.cfg`/`.conf`, `.properties`, and `.env` Configuration File Standard Library** (`$std:$file:config`, `$default` scope), featuring comment- and whitespace-preserving Concrete Syntax Tree (CST) round-trip editing, multi-document YAML streams (`---`), anchor/alias expansion with Billion-Laughs memory/depth protection, `$secret` `.env` redaction, and schema validation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Safety & Editing Features |
| :--- | :--- | :--- |
| **`$std:$file:config::yaml`** | `.yaml`, `.yml` (YAML 1.2 Core Schema) | Multi-doc iterator (`---`), safe loader (disables unsafe code-exec tags), Billion-Laughs alias budget |
| **`$std:$file:config::toml`** | `.toml` (TOML v1.0) | Lossless CST round-trip editor preserving comments, key ordering, dotted keys, inline tables |
| **`$std:$file:config::ini`** | `.ini`, `.cfg`, `.conf`, `.properties` | Sectioned key/value parser, ISO-8859/UTF-8 `.properties` unicode escapes, duplicate section merge rules |
| **`$std:$file:config::dotenv`** | `.env`, `.env.local`, `.env.production` | Variable interpolation (`${VAR:-default}`), `$secret` log redaction, isolated process-env injection |

---

# 2. YAML 1.2 SAFETY, ANCHOR BUDGETS & TOML/INI CST ROUND-TRIP EDITING (`$std:$file:config`)

```vetra
$enum: ConfigFormat : uint8 { Yaml12 = 0, Toml10 = 1, IniSectioned = 2, DotEnv = 3, JavaProperties = 4 }

$struct: YamlSafetyLimits {
    $field: usize max_nesting_depth;        # Default 128
    $field: usize max_alias_expansions;     # Blocks Billion-Laughs YAML bombs (default 1024 nodes)
    $field: usize max_scalar_bytes;         # Default 16 MB
    $field: bool allow_custom_tags;         # Default false (safe schema only)
}

$cls: ($name <- "ConfigDocument") {
    $attr: format: ConfigFormat;

    $static $method: "load_yaml_stream"(str path, YamlSafetyLimits limits) -> Result[Vec[YamlDoc], FileFormatError];
    $static $method: "load_toml_preserving"(str path) -> Result[TomlEditDoc, FileFormatError];
    $static $method: "load_ini"(str path, bool case_sensitive_keys) -> Result[IniDoc, FileFormatError];
    $static $method: "load_typed"[T: ConfigDeserialize](str path, ConfigFormat fmt) -> Result[T, FileFormatError];

    $method: "set_preserving_comments"(str dotted_key, ConfigValue val) -> Result[void, FileFormatError];
    $method: "save_atomic"(str path) -> Result[void, SystemError];
}

$cls: ($name <- "TomlEditDoc") {
    $method: "get"(str table_dotted_key) -> Option[&ConfigValue];
    $method: "set_with_comment"(str table_dotted_key, ConfigValue val, str inline_comment) -> void;
    $method: "to_string_roundtrip"() -> String;
}

$cls: ($name <- "DotEnvFile") {
    $static $method: "parse_file"(str path, bool expand_vars) -> Result[DotEnvFile, FileFormatError];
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
    $enum:   { ConfigFormat },
    $struct: { YamlSafetyLimits, $state_cfg_stream_open, $state_cfg_doc_tokenizing, $state_cfg_alias_resolving, $state_cfg_bomb_rejected, $state_cfg_doc_validated },
    $obj:    { ConfigDocument, TomlEditDoc, DotEnvFile },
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

$@Hod: "vmem_tier"($tier0_cache)
$fn: "load_and_validate_config_pipeline"(str toml_path) -> Result[TomlEditDoc, FileFormatError> {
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
