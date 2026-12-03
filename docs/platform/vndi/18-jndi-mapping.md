# VNDI: MAPPING FROM JNDI

- **NOTE**: Covers the 101 public types of the JDK 25 `java.naming` module (packages `javax.naming`, `.directory`, `.event`, `.ldap`, `.ldap.spi`, `.spi`), the method groups of its central interfaces, its environment properties and the naming providers of the JDK. Member-level library coverage is tracked separately in `docs/.vetra/std/net/directory_services/GAPS.md`.
- **NOTE (verdicts)**: `MAPPED` same capability; `RESHAPED` same purpose, different form; `REMOVED` deliberately has no equivalent.

## Table of Contents

1. [javax.naming](#1-javaxnaming)
2. [javax.naming.directory](#2-javaxnamingdirectory)
3. [javax.naming.event](#3-javaxnamingevent)
4. [javax.naming.ldap and ldap.spi](#4-javaxnamingldap-and-ldapspi)
5. [javax.naming.spi](#5-javaxnamingspi)
6. [Methods](#6-methods)
7. [Properties and Providers](#7-properties-and-providers)
8. [Porting Guide](#8-porting-guide)
9. [Cross-Links](#9-cross-links)

---

# 1. javax.naming

| JNDI type | Verdict | VNDI |
| :--- | :--- | :--- |
| `Context` | RESHAPED | `context`, trait `naming_operations` |
| `InitialContext` | RESHAPED | `naming_session` from `open_session(config, grant)` |
| `Name` | RESHAPED | `composite_name`, `compound_name` (immutable) |
| `CompositeName` | MAPPED | `composite_name` |
| `CompoundName` | MAPPED | `compound_name` with `name_syntax` |
| `NameParser` | MAPPED | `name_parser` |
| `NameClassPair` | RESHAPED | `name_entry` (kind and schema number, no class name) |
| `Binding` | RESHAPED | `binding_page` entry with `bound_value` and version |
| `NamingEnumeration` | RESHAPED | pages with cursors, or a channel |
| `LinkRef` | RESHAPED | `bound_value::link`, `bind_link` |
| `Reference` | REMOVED | data-only `service_reference` serves the legitimate use |
| `RefAddr`, `StringRefAddr`, `BinaryRefAddr` | REMOVED | `service_endpoint` and typed properties |
| `Referenceable` | REMOVED | `naming_record` encode, chosen by static type |
| `NamingException` | RESHAPED | `naming_fault` |
| `NameNotFoundException` | MAPPED | `ERR_VNDI_NAME_NOT_FOUND` |
| `NameAlreadyBoundException` | MAPPED | `ERR_VNDI_ALREADY_BOUND` |
| `NotContextException` | MAPPED | `ERR_VNDI_NOT_CONTEXT` |
| `ContextNotEmptyException` | MAPPED | `ERR_VNDI_CONTEXT_NOT_EMPTY` |
| `InvalidNameException` | MAPPED | `ERR_VNDI_NAME_INVALID` |
| `LinkException` | RESHAPED | link codes plus fault name fields |
| `LinkLoopException` | MAPPED | `ERR_VNDI_LINK_LOOP` |
| `MalformedLinkException` | MAPPED | `ERR_VNDI_LINK_INVALID` |
| `NamingSecurityException` | RESHAPED | the security codes |
| `AuthenticationException` | MAPPED | `ERR_VNDI_AUTHENTICATION_FAILED` |
| `AuthenticationNotSupportedException` | MAPPED | `ERR_VNDI_AUTHENTICATION_UNSUPPORTED` |
| `NoPermissionException` | MAPPED | `ERR_VNDI_PERMISSION_DENIED` |
| `NoInitialContextException` | RESHAPED | `ERR_VNDI_CONFIGURATION_INVALID`, `PROVIDER_UNKNOWN` at open |
| `ConfigurationException` | MAPPED | `ERR_VNDI_CONFIGURATION_INVALID` |
| `CommunicationException` | MAPPED | `ERR_VNDI_COMMUNICATION_FAILED` |
| `ServiceUnavailableException` | MAPPED | `ERR_VNDI_SERVICE_UNAVAILABLE` |
| `OperationNotSupportedException` | MAPPED | `ERR_VNDI_OPERATION_UNSUPPORTED` |
| `InsufficientResourcesException` | MAPPED | `ERR_VNDI_RESOURCE_EXHAUSTED` |
| `InterruptedNamingException` | RESHAPED | `ERR_VNDI_CANCELLED` |
| `LimitExceededException` | MAPPED | `ERR_VNDI_SIZE_LIMIT` |
| `SizeLimitExceededException` | MAPPED | `ERR_VNDI_SIZE_LIMIT` |
| `TimeLimitExceededException` | MAPPED | `ERR_VNDI_TIME_LIMIT` |
| `PartialResultException` | RESHAPED | `completeness::partial`, `ERR_VNDI_PARTIAL_RESULT` |
| `ReferralException` | RESHAPED | `ERR_VNDI_REFERRAL` with urls; no resumable exception object |
| `CannotProceedException` | REMOVED | mounts replace provider-driven continuation |

# 2. javax.naming.directory

| JNDI type | Verdict | VNDI |
| :--- | :--- | :--- |
| `DirContext` | RESHAPED | `directory_context`, trait `directory_operations` |
| `InitialDirContext` | RESHAPED | `session.directory_root()` |
| `Attribute`, `BasicAttribute` | MAPPED | `attribute` (values are bytes) |
| `Attributes`, `BasicAttributes` | MAPPED | `attribute_set` (case insensitive identifiers fixed) |
| `ModificationItem` | MAPPED | `attribute_change` |
| `SearchControls` | MAPPED | `search_controls` plus `operation_options` |
| `SearchResult` | MAPPED | `search_entry` |
| `AttributeInUseException`, `AttributeModificationException`, `InvalidAttributeIdentifierException`, `InvalidAttributeValueException`, `InvalidAttributesException` | RESHAPED | `ERR_VNDI_ATTRIBUTE_INVALID` (change index in the fault) |
| `NoSuchAttributeException` | MAPPED | `ERR_VNDI_ATTRIBUTE_NOT_FOUND` |
| `InvalidSearchControlsException` | MAPPED | `ERR_VNDI_SEARCH_CONTROLS_INVALID` |
| `InvalidSearchFilterException` | MAPPED | `ERR_VNDI_FILTER_INVALID` |
| `SchemaViolationException` | MAPPED | `ERR_VNDI_SCHEMA_VIOLATION` |

# 3. javax.naming.event

| JNDI type | Verdict | VNDI |
| :--- | :--- | :--- |
| `EventContext` | RESHAPED | `context.watch` |
| `EventDirContext` | RESHAPED | `watch_request.matching` |
| `NamingListener`, `NamespaceChangeListener`, `ObjectChangeListener` | RESHAPED | the consuming routine of the watch channel; `watch_request.kinds` |
| `NamingEvent` | MAPPED | `naming_event` |
| `NamingExceptionEvent` | RESHAPED | event `closed` or `lost` with cause |

# 4. javax.naming.ldap and ldap.spi

| JNDI type | Verdict | VNDI |
| :--- | :--- | :--- |
| `LdapContext` | RESHAPED | `protocol_directory` |
| `InitialLdapContext` | RESHAPED | session with an `ldap` mount |
| `LdapName` | MAPPED | `distinguished_name` |
| `Rdn` | MAPPED | `relative_name` (escaping by construction replaces `escapeValue`) |
| `Control` | RESHAPED | closed `request_control`, `response_control` |
| `BasicControl` | REMOVED | no arbitrary control bytes in version 1 |
| `ControlFactory` | REMOVED | no factory |
| `HasControls` | RESHAPED | response control fields of results |
| `ExtendedRequest`, `ExtendedResponse` | RESHAPED | closed enums |
| `StartTlsRequest`, `StartTlsResponse` | RESHAPED | provider behaviour under `naming.tls`; no `setHostnameVerifier`, no cipher selection by program, no close back to cleartext |
| `PagedResultsControl`, `PagedResultsResponseControl` | MAPPED | `page_request`, `cursor`, `response_control::paged_result` |
| `SortControl`, `SortKey`, `SortResponseControl` | MAPPED | `control_kind::sort`, `sort_key`, `sort_result` |
| `ManageReferralControl` | MAPPED | `control_kind::manage_referral` |
| `LdapReferralException` | RESHAPED | `ERR_VNDI_REFERRAL`, `search_page.referrals` |
| `UnsolicitedNotification`, `UnsolicitedNotificationEvent`, `UnsolicitedNotificationListener` | RESHAPED | disconnection notice handled by the provider; others observed only |
| `LdapDnsProvider`, `LdapDnsProviderResult` | REMOVED | explicit discovery through a `dns` mount within listed endpoints |

# 5. javax.naming.spi

| JNDI type | Verdict | VNDI |
| :--- | :--- | :--- |
| `InitialContextFactory` | RESHAPED | `naming_provider.connect` |
| `InitialContextFactoryBuilder` | REMOVED | closed provider table |
| `ObjectFactory`, `DirObjectFactory` | REMOVED | receiver-chosen `naming_record.decode` |
| `ObjectFactoryBuilder` | REMOVED | same |
| `StateFactory`, `DirStateFactory`, `DirStateFactory.Result` | REMOVED | writer-chosen `naming_record.encode`, attributes passed beside it |
| `NamingManager` | REMOVED | session internals; no public factory hub |
| `DirectoryManager` | REMOVED | same |
| `Resolver` | RESHAPED | `provider_connection.resolve` |
| `ResolveResult` | RESHAPED | `resolution` (names and kind, no object) |

# 6. Methods

| JNDI method (each `Name` and `String` overload) | VNDI |
| :--- | :--- |
| `lookup` | `lookup`, `lookup_as[t]` |
| `lookupLink` | `lookup_link` |
| `bind`, `rebind` | `bind`, `rebind` with `expectation` |
| `unbind` | `unbind` (returns whether something was removed) |
| `rename` | `rename` |
| `list`, `listBindings` | `list`, `list_bindings` |
| `createSubcontext`, `destroySubcontext` | `create_subcontext`, `destroy_subcontext` |
| `getNameParser`, `composeName`, `getNameInNamespace` | `name_parser`, `compose`, `name_in_namespace` |
| `addToEnvironment`, `removeFromEnvironment`, `getEnvironment` | per-call `operation_options`; new session for new settings; `policy show` for inspection |
| `close` | `session.close`; contexts need none |
| `InitialContext.doLookup` | none (needs a session) |
| `DirContext.getAttributes`, `modifyAttributes` | `get_attributes`, `modify_attributes` |
| `DirContext.bind`, `rebind`, `createSubcontext` with attributes | `bind_entry`, `rebind_entry`, `create_entry_context` |
| `getSchema`, `getSchemaClassDefinition` | `schema_of`, `class_definitions` |
| `search` with matching attributes | `search_matching` |
| `search` with filter, with filter and arguments | `search` with `filter::parse`, `filter::template` |
| `EventContext.addNamingListener`, `removeNamingListener`, `targetMustExist` | `watch`, `watch.cancel`, feature `watch_absent` |
| `LdapContext.extendedOperation` | `extended` |
| `LdapContext.newInstance`, `setRequestControls`, `getRequestControls`, `getResponseControls`, `getConnectControls` | per-call controls, result fields, mount options |
| `LdapContext.reconnect` | `session.authenticate` |
| `NamingException.getResolvedName`, `getRemainingName`, `getResolvedObj`, `getExplanation`, `getRootCause` | fields of `naming_fault`; no resolved object |

# 7. Properties and Providers

Environment properties: [`4-environment-and-configuration.md`](4-environment-and-configuration.md) Section 7. Providers: [`11-standard-providers.md`](11-standard-providers.md). Resource files `jndi.properties` and `jndiprovider.properties`: no equivalent. Url string names: `session.resolve_url` only.

# 8. Porting Guide

| Java habit | In Vetra |
| :--- | :--- |
| `new InitialContext().lookup("java:comp/env/jdbc/main")` and cast | mount a provider at `application`; `lookup_as[database_settings]` |
| bind a live object | describe it: bind a record or a service reference |
| rely on an object factory to build a client | build the client in program code after a typed lookup |
| look up a url string from configuration | mount it in configuration |
| concatenate user input into a filter | `filter::template` or constructors |
| iterate a `NamingEnumeration` and forget to close | page or channel |
| share a `Context` behind a lock | share the handle |
| catch `NameNotFoundException` | match on `ERR_VNDI_NAME_NOT_FOUND` |

# 9. Cross-Links

[`1-overview-goals-and-architecture.md`](1-overview-goals-and-architecture.md) · [`6-typed-bindings-service-references-and-codecs.md`](6-typed-bindings-service-references-and-codecs.md) · [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md) · [`19-open-questions-compiler-needs-and-status.md`](19-open-questions-compiler-needs-and-status.md)
