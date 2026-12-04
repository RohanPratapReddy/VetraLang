# VNDI: DIRECTORY CONTEXTS, ATTRIBUTES, SCHEMA AND SEARCH

- **NOTE**: Status **DESIGN**. Attribute sets and filter evaluation are the library parts `attribute_set` and `filter_match` (library section 10, built on branch `dev`, absent on `staging`).
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX6, PI3, PI6, PI8, PI15, SG4 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Directory Contexts](#1-directory-contexts)
2. [Attributes](#2-attributes)
3. [Modification](#3-modification)
4. [Search Filters](#4-search-filters)
5. [Search Controls and Results](#5-search-controls-and-results)
6. [Schema](#6-schema)
7. [Examples](#7-examples)
8. [Cross-Links](#8-cross-links)

---

# 1. Directory Contexts

A `directory_context` is a context with attributes. `context.as_directory()` returns `Result[directory_context, naming_fault]` (`ERR_VNDI_OPERATION_UNSUPPORTED` when the provider lacks feature `attributes`); this replaces the Java downcast to `DirContext`.

```vetra
$trait: directory_operations {
    $async $fn:"get_attributes"(composite_name name, attribute_selection pick, operation_options opt) -> Result[attribute_set, naming_fault];
    $async $fn:"modify_attributes"(composite_name name, $list[attribute_change] changes, expectation expect, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"bind_entry"(composite_name name, Option[record_value] value, attribute_set attributes, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"rebind_entry"(composite_name name, Option[record_value] value, attribute_update attributes, expectation expect, operation_options opt) -> Result[binding_version, naming_fault];
    $async $fn:"create_entry_context"(composite_name name, attribute_set attributes, operation_options opt) -> Result[directory_context, naming_fault];
    $async $fn:"search"(composite_name base, filter query, search_controls controls, operation_options opt) -> Result[search_page, naming_fault];
    $async $fn:"search_matching"(composite_name base, attribute_set wanted, attribute_selection pick, page_request page, operation_options opt) -> Result[search_page, naming_fault];
    $async $fn:"schema_of"(composite_name name, operation_options opt) -> Result[directory_schema, naming_fault];
    $async $fn:"class_definitions"(composite_name name, operation_options opt) -> Result[$list[object_class], naming_fault];
    $async $fn:"compare"(composite_name name, str attribute_id, $list[uint8] value, operation_options opt) -> Result[bool, naming_fault];
}
```

# 2. Attributes

```vetra
$struct: attribute { str id; value_order order; $list[$list[uint8]] values; }
$enum: value_order : uint8 { unordered = 0, ordered = 1 }
$struct: attribute_set { }                       # rows of the library attribute_set

$enum: attribute_selection {
    all_user,                                    # user attributes, no operational ones
    named($list[str]),                           # exactly these (plus subtypes the server adds)
    nothing,                                     # existence check only
    all_user_and_operational
}
```

| Rule | Statement |
| :--- | :--- |
| A1 | identifiers are attribute descriptions, compared with ASCII case folding; language and binary options are part of the description |
| A2 | values are opaque bytes up to 4096 (`NAMING_LIMIT_VALUE`); text is utf8 by the schema, not by assumption |
| A3 | a value is stored once; `unordered` attributes compare as sets, `ordered` as sequences |
| A4 | operational attributes are returned only when named or with `all_user_and_operational` |
| A5 | a nonexistent requested identifier is absent from the result, not an error |
| A6 | attributes marked secret by schema or by name list (`userPassword` and the provider's list) are never cached or logged and need the capability action `read_secret` |
| A6a | without `read_secret` nothing may be learned about a secret value by matching: where the session evaluates a filter, an assertion on it is undefined; a filter that a directory server would evaluate and that asserts on a secret attribute (any operator but presence), or applies a rule without naming an attribute, MUST be refused (`ERR_VNDI_CAPABILITY_DENIED`) before anything is sent |
| A7 | no attribute name has special meaning to the client: `javaClassName`, `javaCodeBase`, `javaSerializedData`, `javaFactory`, `javaRemoteLocation` and `javaReferenceAddress` are ordinary attributes whose bytes are returned unread |

# 3. Modification

```vetra
$enum: change_kind : uint8 { add = 1, replace = 2, remove = 3 }      # the three JNDI operations
$struct: attribute_change { change_kind kind; attribute value; }
```

| Kind | With values | Without values |
| :--- | :--- | :--- |
| `add` | union; creates the attribute; a second value on a single-valued attribute or a duplicate is `ERR_VNDI_ATTRIBUTE_INVALID` | `ERR_VNDI_ATTRIBUTE_INVALID` |
| `replace` | exactly these values | attribute removed (absent is not an error) |
| `remove` | those values removed; a missing value is `ERR_VNDI_ATTRIBUTE_NOT_FOUND` | whole attribute removed; absent is `ERR_VNDI_ATTRIBUTE_NOT_FOUND` |

Changes apply **in order and atomically**: all or none. JNDI leaves atomicity and the missing-value case to the provider; VNDI fixes both, and a provider that cannot apply a list atomically reports feature `atomic_modify` absent and refuses lists longer than one.

`attribute_update` of `rebind_entry` is `keep`, `replace_all(attribute_set)`.

# 4. Search Filters

A filter is a typed value, built from RFC 4515 text or by constructors.

```vetra
$impl: filter {
    $static $fn:"parse"(&str constant_text) -> Result[filter, naming_fault];                 # strict RFC 4515, consumed exactly
    $static $fn:"template"(&str constant_text, &[filter_argument] args) -> Result[filter, naming_fault];
    $static $fn:"equals"(&str id, &[uint8] value) -> filter;
    $static $fn:"present"(&str id) -> filter;
    $static $fn:"substring"(&str id, Option[&[uint8]] initial, &[&[uint8]] any, Option[&[uint8]] tail) -> filter;
    $static $fn:"at_least"(&str id, &[uint8] value) -> filter;
    $static $fn:"at_most"(&str id, &[uint8] value) -> filter;
    $static $fn:"approximate"(&str id, &[uint8] value) -> filter;
    $static $fn:"all_of"(&[filter] parts) -> filter;
    $static $fn:"any_of"(&[filter] parts) -> filter;
    $static $fn:"negate"(filter part) -> filter;
    $static $fn:"extensible"(Option[&str] id, Option[&str] rule, &[uint8] value, bool dn_parts) -> filter;
}
```

| Rule | Statement |
| :--- | :--- |
| F1 | `template` placeholders `{0}`, `{1}` ... stand **only for assertion values**; an argument is always a literal value (escaping is not needed because the argument enters the filter tree, not the text). A placeholder in an identifier or matching-rule position is `ERR_VNDI_FILTER_INVALID`; JNDI allows it |
| F2 | an index without an argument, or an unused argument, is `ERR_VNDI_FILTER_INVALID` |
| F3 | `parse` and `template` take program text; user input goes into constructors or template arguments. Requiring a `$const` argument is **NEEDS (VC-04)** |
| F4 | limits of the library: 1024 bytes, 16 levels, 16 substring parts, values up to 480 bytes |
| F5 | memory providers evaluate with three-valued logic (RFC 4511); `:dn` and unknown matching rules are undefined, hence not matched |

# 5. Search Controls and Results

```vetra
$enum: search_scope : uint8 { object = 0, one_level = 1, subtree = 2 }
$enum: alias_mode : uint8 { never = 0, when_searching = 1, when_finding_base = 2, always = 3 }

$struct: search_controls {
    search_scope        scope      <- search_scope::one_level;
    uint32              count_limit <- 0;                # 0 means the configured limit, never unlimited
    attribute_selection pick       <- attribute_selection::all_user;
    bool                with_value <- false;             # include the record of each entry
    bool                follow_links <- false;
    bool                cross_mounts <- false;           # file 9
    alias_mode          aliases    <- alias_mode::never;
    page_request        page;
}

$struct: search_entry {
    composite_name          name;          # relative to base; empty for the base itself
    attribute_set           attributes;
    Option[record_value]    value;
    binding_version         version;
    provenance              provenance;
}

$struct: search_page {
    $list[search_entry]     entries;
    $list[referral]         referrals;     # data, file 9
    Option[cursor]          next;
    completeness            completeness;
    Option[naming_fault]    cause;         # set when partial
}
```

| JNDI `SearchControls` | VNDI |
| :--- | :--- |
| scope `OBJECT_SCOPE`, `ONELEVEL_SCOPE`, `SUBTREE_SCOPE` | `search_scope`, same default `one_level` |
| `countLimit` 0 = no limit | 0 = configured limit |
| `timeLimit` milliseconds, 0 = wait | `operation_options.deadline`; memory providers also `step_limit` |
| `returningAttributes` `null`, empty | `all_user`, `nothing` |
| `returningObjFlag` | `with_value` (data, never a constructed object) |
| `derefLinkFlag` | `follow_links` |

Reaching a count or time limit yields the collected entries with `completeness::partial` and `cause` `ERR_VNDI_SIZE_LIMIT` or `ERR_VNDI_TIME_LIMIT`; nothing collected within the deadline is an `Err`. Result order is unspecified unless a sort control is accepted.

`search_matching` is the attribute-matching search of JNDI: scope one level; an entry matches when every wanted attribute is present and each wanted value equals one of its values; a wanted attribute without values matches presence; an empty set matches all children.

# 6. Schema

JNDI represents schema as another `DirContext` tree. VNDI returns typed data; the same information is also listable under the read-only name returned by `directory_schema.context_name` when the provider supports browsing.

```vetra
$struct: attribute_type { str oid; $list[str] names; str syntax_oid; bool single_value; bool operational; bool secret; Option[str] equality_rule; Option[str] ordering_rule; Option[str] substring_rule; }
$enum: class_kind : uint8 { abstract_class = 0, structural = 1, auxiliary = 2 }
$struct: object_class { str oid; $list[str] names; class_kind kind; $list[str] superiors; $list[str] required; $list[str] optional; }
$struct: directory_schema { $list[attribute_type] attributes; $list[object_class] classes; Option[composite_name] context_name; }
```

| Rule | Statement |
| :--- | :--- |
| K1 | a directory schema describes entries; it is distinct from the **binding schema** of a record (file 6) |
| K2 | memory and file providers may enforce a frozen directory schema: violations are `ERR_VNDI_SCHEMA_VIOLATION`; an entry that has attributes cannot be changed into one without them |
| K3 | schema text received from a server is parsed strictly and bounded; unknown definitions are skipped and counted, never executed |
| K4 | editing a server schema is not part of VNDI 1 (**R17-VNDI-04**) |
| K5 | providers without schema return `ERR_VNDI_OPERATION_UNSUPPORTED` |

The library returns only the schema number of a binding today (`memory_context_get_schema`); `schema_of` for directory schema is not built.

# 7. Examples

```vetra
$import: $std::naming::directory::{ directory_context, filter, filter_argument, search_controls, search_scope, search_page };

$async $fn:"find_by_mail"(directory_context people, str user_input) -> Result[search_page, naming_fault] {
    # user_input stays one assertion value: "*)(uid=*" cannot change the structure
    $var: filter query <- filter::template("(&(objectClass=person)(mail={0}))", &[filter_argument::text(user_input)])?;
    $var: search_controls c <- search_controls::default();
    c.scope <- search_scope::subtree;
    c.count_limit <- 20;
    $ret $await people.search(composite_name::empty(), query, c);
}

$async $fn:"disable"(directory_context people, composite_name who) -> Result[void, naming_fault] {
    $var: $list[attribute_change] changes <- $list[attribute_change]::new();
    changes.push(attribute_change { kind: change_kind::replace, value: attribute::text("status", "disabled") });
    $await people.modify_attributes(who, changes, expectation::present)?;
    $ret Ok();
}
```

# 8. Cross-Links

[`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) · [`12-directory-protocol-extensions.md`](12-directory-protocol-extensions.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`../../std/net/std-directory-services-library.md`](../../std/net/std-directory-services-library.md)
