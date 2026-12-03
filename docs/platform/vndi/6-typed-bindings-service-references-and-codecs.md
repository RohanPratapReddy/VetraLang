# VNDI: TYPED BINDINGS, SERVICE REFERENCES AND CODECS (REPLACING REFERENCES AND FACTORIES)

- **NOTE**: Status **DESIGN**. This file replaces `Reference`, `RefAddr`, `Referenceable`, `LinkRef`, `ObjectFactory`, `DirObjectFactory`, `StateFactory`, `DirStateFactory`, `NamingManager.getObjectInstance`, `DirectoryManager` and Java serialization. The library already declares them out of scope and uses frozen binding schemas (library sections 14 and 20, part `binding_schema`, built on branch `dev`, absent on `staging`).
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX3, NX7, NX10, PI2, PI3, SG1 to SG6 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [What the Java Mechanism Does](#1-what-the-java-mechanism-does)
2. [The Rule](#2-the-rule)
3. [Records and Binding Schemas](#3-records-and-binding-schemas)
4. [The Record Trait](#4-the-record-trait)
5. [Several Possible Types](#5-several-possible-types)
6. [Service References](#6-service-references)
7. [From a Reference to a Client](#7-from-a-reference-to-a-client)
8. [Schema Evolution](#8-schema-evolution)
9. [Cross-Links](#9-cross-links)

---

# 1. What the Java Mechanism Does

On lookup, `NamingManager.getObjectInstance` turns stored information into a live object: if the stored `Reference` names a factory class, that class is instantiated and runs; otherwise url addresses select a url context factory; otherwise the factories listed in `java.naming.factory.object` are tried in order. On bind, state factories turn an object into storable state. The stored data therefore chooses which code runs in the reader. With a remote class location, it also chose where that code came from: the injection class of [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) Section 2.

# 2. The Rule

| Direction | Who chooses the type | Who chooses the code |
| :--- | :--- | :--- |
| lookup | the **receiver**, at compile time, by the type parameter | the receiver's compiled codec of that type |
| bind | the **writer**, by the static type of the value | the writer's compiled codec |

Stored bytes carry a schema number and fields. They can make a decode **fail**; they cannot make anything else happen.

# 3. Records and Binding Schemas

A binding schema is a row of a table built when the session is configured and then frozen: non-zero number, snake_case name, version, fields of kind text, bytes, uint or bool with bounds. A record is the schema name, the version and the fields in order, in the unified value container ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)). Decoding refuses a wrong name, version, kind or bound, a control character in a text field, trailing bytes and truncation.

| Number range | Owner |
| :--- | :--- |
| 0 | invalid |
| 1 to 999 | reserved for `$std::naming` (1 `service_reference`) |
| 1000 to 999999 | applications and packages; a collision inside one session is `ERR_VNDI_CONFIGURATION_INVALID` |

A cross-package allocation authority for schema numbers is **R17-VNDI-05** (default: none; uniqueness is per session, and the schema **name** is verified with the number).

# 4. The Record Trait

```vetra
$trait: naming_record {
    $static $fn:"schema"() -> schema_descriptor;                                     # NEEDS (VC-02): static trait method and implementing type
    $fn:"encode"(&mut record_writer out) -> Result[void, naming_fault];
    $static $fn:"decode"(&record_view view) -> Result[$self_type, naming_fault];
}
```

`record_view` exposes typed, bounds-checked reads (`text(i)`, `bytes(i)`, `uint(i)`, `flag(i)`) of an already verified record; it exposes no raw container access. A derived implementation (`$@derive(naming_record)` with explicit `@schema(number, version)`) is **NEEDS (VC-03)**. The hand-written form:

```vetra
$struct: database_settings { str host; uint16 port; str database; }

$impl: naming_record for database_settings {
    $static $fn:"schema"() -> schema_descriptor {
        $ret schema_descriptor::new(1000, "database_settings", 1)
            .text("host", 255).uint("port", 1, 65535).text("database", 128);
    }
    $fn:"encode"(&mut record_writer out) -> Result[void, naming_fault] {
        out.text($cslf.host)?;
        out.uint($cslf.port as uint64)?;
        out.text($cslf.database)?;
        $ret Ok();
    }
    $static $fn:"decode"(&record_view view) -> Result[database_settings, naming_fault] {
        $ret Ok(database_settings { host: view.text(0)?, port: view.uint(1)? as uint16, database: view.text(2)? });
    }
}
```

`lookup_as[t]` performs: lookup; require kind `record`; check signature and provenance where required; require `schema_number` and `schema_version` equal to `t`'s descriptor; verify the bytes against the frozen row; call `t`'s decoder. `bind_as(name, value)` registers nothing at run time: the schema row of `t` must be present in the session's frozen table (listed in the `naming_config` or added before `open_session`), otherwise `ERR_VNDI_SCHEMA_MISMATCH`.

Directory attributes map to records through the same idea: an application writes `$fn` that reads an `attribute_set` into its struct. VNDI never derives a type from `objectClass`.

# 5. Several Possible Types

Where JNDI would return "whatever the factory made", the program enumerates what it accepts:

```vetra
$enum: store_settings { disk(disk_settings), database(database_settings) }

$async $fn:"load_store"(context ctx, composite_name name) -> Result[store_settings, naming_fault] {
    $var: lookup_result found <- $await ctx.lookup(name)?;
    $var: record_value r <- found.value.as_record()?;
    $match (r.schema_number) {
        case 1000: { $ret Ok(store_settings::database(database_settings::from_record(&r)?)); }
        case 1001: { $ret Ok(store_settings::disk(disk_settings::from_record(&r)?)); }
        $default:  { $ret Err(naming_fault::of(vndi_error::ERR_VNDI_SCHEMA_MISMATCH)); }
    }
}
```

The set of arms is fixed in the program. A new schema number in the store reaches the default arm.

# 6. Service References

The analogue of `Reference` with address records: reserved schema 1.

```vetra
$enum: service_protocol : uint16 { opaque = 0, https = 1, grpc = 2, sql = 3, queue = 4, directory = 5, unix_stream = 6 }

$struct: service_endpoint { str host; uint16 port; transport_security security; uint16 priority; uint16 weight; }

$struct: service_reference {
    str                      service_name;       # snake_case
    service_protocol         protocol;
    $list[service_endpoint]  endpoints;          # at most 32
    Option[str]              catalog_name;       # 1 to 64 identifier bytes, data only
    Option[[uint8:32]]       semantic_hash;      # data only
    $list[attribute]         properties;         # at most 64
}
```

| Rule | Statement |
| :--- | :--- |
| R1 | no field names a factory, class, module, library, code location or script |
| R2 | `protocol` is a closed enum; an unknown number fails the decode |
| R3 | endpoints are not contacted by VNDI; connecting needs the application's own network capability |
| R4 | `catalog_name` and `semantic_hash` are resolved, if at all, by the receiver against its closed function table ([`../vvm/36-function-addresses-and-callable-transport.md`](../vvm/36-function-addresses-and-callable-transport.md)) |
| R5 | a service reference never contains credentials |
| R6 | every record on a mount other than `memory` and `local` is a signed record ([`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md) Section 6); `protect: encrypted` adds confidentiality; unsigned is refused on read |

# 7. From a Reference to a Client

```vetra
$async $fn:"connect_inventory"(context ctx, network_grant net) -> Result[inventory_client, naming_fault] {
    $var: service_reference r <- $await ctx.lookup_as[service_reference](composite_name::parse("application/inventory")?)?;
    $match (r.protocol) {
        case service_protocol::grpc:  { $ret $await inventory_client::open_grpc(&net, &r.endpoints); }
        case service_protocol::https: { $ret $await inventory_client::open_https(&net, &r.endpoints); }
        $default:                     { $ret Err(naming_fault::of(vndi_error::ERR_VNDI_SCHEMA_MISMATCH)); }
    }
}
```

The client types, their constructors and the network authority are all the program's. A hostile directory can at worst point the program at an endpoint that its network capability already allows; transport authentication of that endpoint is the program's duty.

Resource injection in the container style (`java:comp/env`) is expressed as: records under a configured mount, looked up by typed name at start. There is no automatic injection.

# 8. Schema Evolution

| Change | Rule |
| :--- | :--- |
| add, remove, reorder or retype a field | new `schema_version`; the reader declares each version it accepts, as separate record types or a `$match` on version |
| rename the schema | new schema number |
| widen a bound | new version; old readers refuse the new records |
| migration of stored records | the application reads old, writes new with `expectation::version` |

There is no tolerant reading of unknown fields: a record either matches exactly or is refused.

# 9. Cross-Links

[`3-sessions-contexts-and-operations.md`](3-sessions-contexts-and-operations.md) · [`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md) · [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)
