# directory_services: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| DN component parsing | functions | built | `names` |
| filter escape | functions | built | `names` |
| DN value escape | functions | built | `names` |
| composite and compound names | functions | built | `composite_name` |
| closed scheme table, urls, authority policy (capability), tls rule | functions and structs | built | `authority_policy` |
| referral policy (never, same authority, depth, loop) | functions and structs | built | `referral_policy` |
| closed provider table and environment | functions and structs | built | `provider_table`; `registry` and `file` rows reserved |
| attributes | functions and structs | built | `attribute_set` |
| RFC 4515 filter evaluation | functions | built | `filter_match`; `:dn` and unknown rules are UNDEFINED; no numeric ordering |
| schema driven binding values | functions and structs | built | `binding_schema` over the value container record |
| events and listeners | functions and structs | built | `naming_events` |
| `memory` and `local` context and directory context | functions and structs | built | `memory_context`; byte store only grows |
| LDAP message codec (BER) | functions | subset | `directory_wire`: bind (simple), unbind, search, entry, done, reference, results, extended (StartTLS), add, delete, modify (one change); no SASL, no controls, no compare encoder |
| client state machine over a transport interface | functions and structs | subset | `directory_client`: open, start_tls, bind_simple, search, unbind; referral policy; bounds |
| `dns` scheme codec | functions | subset | `dns_wire`: query, bounded response decode, rdata text for A, AAAA, NS, CNAME, PTR, MX, SRV, TXT |
| local registry provider (sysdgn and loom service names) | | not built | the loom module `sysdgn` exposes role numbers and no registry of services (GAPS.md of sysdgn: "no daemon registry strings"); the `registry` scheme row is reserved |
| Linux socket transport and server loop | | not built | needs sys_linux sockets; the tests use an in-process fake server |
| paged results, sort control, manage referral, SASL | | stub | see the checklist |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (entry, filter) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |

## Java naming API checklist (javap of the module java.naming of the host JDK 25: 101 public types, 714 public members)

Generated from `javap -public` over every public top level type of `javax.naming.*`, `.directory`, `.event`, `.ldap`, `.ldap.spi` and `.spi` (nested types are covered by their outer type). Statuses: `built`, `subset`, `stub`, `out` (out of scope, with the reason). A member row inherits the status of its type unless the member table below says otherwise.

Types: built 10, subset 61, stub 11, out 19. Members: built 118, subset 378, stub 46, out 172.


### javax.naming

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `AuthenticationException` | class | subset | NAMING_ERR_SERVER_RESULT | 0/2/0/0 |
| `AuthenticationNotSupportedException` | class | subset | NAMING_ERR_WIRE_UNSUPPORTED | 0/2/0/0 |
| `BinaryRefAddr` | class | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls | 0/0/0/6 |
| `Binding` | class | subset | memory_context_list / _list_bindings | 0/7/0/1 |
| `CannotProceedException` | class | subset | NAMING_ERR_REFERRAL | 0/10/0/0 |
| `CommunicationException` | class | subset | NAMING_ERR_TRANSPORT | 0/2/0/0 |
| `CompositeName` | class | built | composite_name_* | 10/4/3/3 |
| `CompoundName` | class | subset | compound_name_* (distinguished name syntax only) | 0/15/0/4 |
| `ConfigurationException` | class | subset | NAMING_ERR_PROPERTY_UNKNOWN | 0/2/0/0 |
| `Context` | interface | subset | memory_context_* / naming_environment_* | 23/14/2/4 |
| `ContextNotEmptyException` | class | subset | NAMING_ERR_CONTEXT_NOT_EMPTY | 0/2/0/0 |
| `InitialContext` | class | subset | memory_context_open_url, directory_client_open + provider_table | 0/33/0/0 |
| `InsufficientResourcesException` | class | subset | NAMING_ERR_FULL | 0/2/0/0 |
| `InterruptedNamingException` | class | subset | NAMING_ERR_TRANSPORT | 0/2/0/0 |
| `InvalidNameException` | class | subset | NAMING_ERR_SYNTAX | 0/2/0/0 |
| `LimitExceededException` | class | subset | NAMING_ERR_LIMIT | 0/2/0/0 |
| `LinkException` | class | subset | NAMING_ERR_LINK_LOOP | 0/10/0/2 |
| `LinkLoopException` | class | subset | NAMING_ERR_LINK_LOOP | 0/2/0/0 |
| `LinkRef` | class | subset | memory_context_bind_link | 0/3/0/0 |
| `MalformedLinkException` | class | subset | NAMING_ERR_SYNTAX | 0/2/0/0 |
| `Name` | interface | built | composite_name_* | 9/2/3/2 |
| `NameAlreadyBoundException` | class | subset | NAMING_ERR_ALREADY_BOUND | 0/2/0/0 |
| `NameClassPair` | class | subset | memory_context_list / _list_bindings | 0/27/0/4 |
| `NameNotFoundException` | class | subset | NAMING_ERR_NOT_FOUND | 0/2/0/0 |
| `NameParser` | interface | subset | compound_name_* (distinguished name syntax only) | 0/1/0/0 |
| `NamingEnumeration` | interface | subset | cursor arguments of list, search_next, attribute_set_next | 0/3/0/0 |
| `NamingException` | class | subset | NAMING_ERR_* status model | 0/11/0/6 |
| `NamingSecurityException` | class | subset | NAMING_ERR_AUTHORITY_DENIED | 0/2/0/0 |
| `NoInitialContextException` | class | subset | NAMING_ERR_PROVIDER_UNKNOWN | 0/2/0/0 |
| `NoPermissionException` | class | subset | NAMING_ERR_AUTHORITY_DENIED | 0/2/0/0 |
| `NotContextException` | class | subset | NAMING_ERR_NOT_CONTEXT | 0/2/0/0 |
| `OperationNotSupportedException` | class | subset | NAMING_ERR_NOT_SUPPORTED | 0/2/0/0 |
| `PartialResultException` | class | subset | NAMING_ERR_REFERRAL | 0/2/0/0 |
| `RefAddr` | class | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls | 0/0/0/5 |
| `Reference` | class | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls | 0/0/0/19 |
| `Referenceable` | interface | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls | 0/0/0/1 |
| `ReferralException` | class | subset | NAMING_ERR_REFERRAL | 0/5/0/0 |
| `ServiceUnavailableException` | class | subset | NAMING_ERR_TRANSPORT | 0/2/0/0 |
| `SizeLimitExceededException` | class | subset | NAMING_ERR_LIMIT | 0/2/0/0 |
| `StringRefAddr` | class | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls | 0/0/0/2 |
| `TimeLimitExceededException` | class | subset | NAMING_ERR_LIMIT | 0/2/0/0 |

### javax.naming.directory

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `Attribute` | interface | built | attribute_set_* | 15/0/0/2 |
| `AttributeInUseException` | class | subset | NAMING_ERR_ATTRIBUTE | 0/2/0/0 |
| `AttributeModificationException` | class | subset | NAMING_ERR_ATTRIBUTE | 0/4/0/1 |
| `Attributes` | interface | built | attribute_set_* | 7/1/0/1 |
| `BasicAttribute` | class | built | attribute_set_* | 15/4/0/4 |
| `BasicAttributes` | class | built | attribute_set_* | 7/5/0/4 |
| `DirContext` | interface | subset | memory_context_get_attributes, _modify_attributes, _search_open/_next, _get_schema | 15/12/2/0 |
| `InitialDirContext` | class | subset | memory_context_open_url, directory_client_open + provider_table | 0/28/0/0 |
| `InvalidAttributeIdentifierException` | class | subset | NAMING_ERR_ATTRIBUTE | 0/2/0/0 |
| `InvalidAttributeValueException` | class | subset | NAMING_ERR_ATTRIBUTE | 0/2/0/0 |
| `InvalidAttributesException` | class | subset | NAMING_ERR_ATTRIBUTE | 0/2/0/0 |
| `InvalidSearchControlsException` | class | subset | NAMING_ERR_SYNTAX | 0/2/0/0 |
| `InvalidSearchFilterException` | class | subset | NAMING_ERR_SYNTAX | 0/2/0/0 |
| `ModificationItem` | class | subset | attribute_set_modify (ATTRIBUTE_OP_*) | 0/3/0/1 |
| `NoSuchAttributeException` | class | subset | NAMING_ERR_NOT_FOUND | 0/2/0/0 |
| `SchemaViolationException` | class | subset | NAMING_ERR_SCHEMA_MISMATCH | 0/2/0/0 |
| `SearchControls` | class | subset | SearchControls struct (scope, count_limit, step_limit) | 0/17/0/0 |
| `SearchResult` | class | subset | memory_context_search_next + get_attributes | 0/6/0/1 |

### javax.naming.event

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `EventContext` | interface | subset | memory_context_subscribe / _unsubscribe | 0/7/0/0 |
| `EventDirContext` | interface | subset | memory_context_subscribe / _unsubscribe | 0/4/0/0 |
| `NamespaceChangeListener` | interface | built | NamingListener row (function value + number) | 3/0/0/0 |
| `NamingEvent` | class | built | NamingEvent struct | 10/1/0/0 |
| `NamingExceptionEvent` | class | stub | errors are statuses; no exception events | 0/0/4/0 |
| `NamingListener` | interface | built | NamingListener row (function value + number) | 1/0/0/0 |
| `ObjectChangeListener` | interface | built | NamingListener row (function value + number) | 1/0/0/0 |

### javax.naming.ldap

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `BasicControl` | class | subset | wire_controls_check | 0/5/0/0 |
| `Control` | interface | subset | wire_controls_check | 0/5/0/0 |
| `ControlFactory` | class | out | by design: control instantiated by class name | 0/0/0/2 |
| `ExtendedRequest` | interface | subset | directory_wire_*_extended_* | 0/3/0/0 |
| `ExtendedResponse` | interface | subset | directory_wire_*_extended_* | 0/2/0/0 |
| `HasControls` | interface | stub | controls are not built | 0/0/1/0 |
| `InitialLdapContext` | class | subset | memory_context_open_url, directory_client_open + provider_table | 0/9/0/0 |
| `LdapContext` | interface | subset | directory_client_* | 0/8/0/0 |
| `LdapName` | class | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent | 0/24/0/4 |
| `LdapReferralException` | class | subset | NAMING_ERR_REFERRAL | 0/3/0/0 |
| `ManageReferralControl` | class | stub | controls are not built | 0/0/3/0 |
| `PagedResultsControl` | class | stub | controls are not built | 0/0/3/0 |
| `PagedResultsResponseControl` | class | stub | controls are not built | 0/0/4/0 |
| `Rdn` | class | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent | 2/9/0/3 |
| `SortControl` | class | stub | controls are not built | 0/0/4/0 |
| `SortKey` | class | stub | controls are not built | 0/0/5/0 |
| `SortResponseControl` | class | stub | controls are not built | 0/0/6/0 |
| `StartTlsRequest` | class | subset | directory_client_start_tls + transport.upgrade | 0/5/0/0 |
| `StartTlsResponse` | class | subset | directory_client_start_tls + transport.upgrade | 0/8/0/0 |
| `UnsolicitedNotification` | interface | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL | 0/0/2/0 |
| `UnsolicitedNotificationEvent` | class | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL | 0/0/3/0 |
| `UnsolicitedNotificationListener` | interface | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL | 0/0/1/0 |

### javax.naming.ldap.spi

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `LdapDnsProvider` | class | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy | 0/0/0/1 |
| `LdapDnsProviderResult` | class | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy | 0/0/0/60 |

### javax.naming.spi

| Type | Kind | Status | Vetra name or reason | Members (built/subset/stub/out) |
| :--- | :--- | :--- | :--- | :--- |
| `DirObjectFactory` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `DirStateFactory` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `DirectoryManager` | class | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/3 |
| `InitialContextFactory` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `InitialContextFactoryBuilder` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `NamingManager` | class | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/9 |
| `ObjectFactory` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `ObjectFactoryBuilder` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |
| `ResolveResult` | class | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/8 |
| `Resolver` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/2 |
| `StateFactory` | interface | out | by design: the service provider package (factories chosen by class name, object and state factories) | 0/0/0/1 |

### Member table (every public member; key members only where the status differs from the type)

| Type | Member | Status | Vetra name or reason |
| :--- | :--- | :--- | :--- |
| `AuthenticationException` | `public AuthenticationException(String)` | subset | constructed through the init functions of the part |
| `AuthenticationException` | `public AuthenticationException()` | subset | constructed through the init functions of the part |
| `AuthenticationNotSupportedException` | `public AuthenticationNotSupportedException(String)` | subset | constructed through the init functions of the part |
| `AuthenticationNotSupportedException` | `public AuthenticationNotSupportedException()` | subset | constructed through the init functions of the part |
| `BinaryRefAddr` | `public BinaryRefAddr(String, byte[])` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `BinaryRefAddr` | `public BinaryRefAddr(String, byte[], int, int)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `BinaryRefAddr` | `public Object getContent()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `BinaryRefAddr` | `public boolean equals(Object)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `BinaryRefAddr` | `public int hashCode()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `BinaryRefAddr` | `public String toString()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Binding` | `public Binding(String, Object)` | subset | constructed through the init functions of the part |
| `Binding` | `public Binding(String, Object, boolean)` | subset | constructed through the init functions of the part |
| `Binding` | `public Binding(String, String, Object)` | subset | constructed through the init functions of the part |
| `Binding` | `public Binding(String, String, Object, boolean)` | subset | constructed through the init functions of the part |
| `Binding` | `public String getClassName()` | subset | memory_context_list / _list_bindings |
| `Binding` | `public Object getObject()` | subset | memory_context_list / _list_bindings |
| `Binding` | `public void setObject(Object)` | subset | memory_context_list / _list_bindings |
| `Binding` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CannotProceedException` | `public CannotProceedException(String)` | subset | constructed through the init functions of the part |
| `CannotProceedException` | `public CannotProceedException()` | subset | constructed through the init functions of the part |
| `CannotProceedException` | `public java.util.Hashtable<?, ?> getEnvironment()` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public void setEnvironment(java.util.Hashtable<?, ?>)` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public Name getRemainingNewName()` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public void setRemainingNewName(Name)` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public Name getAltName()` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public void setAltName(Name)` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public Context getAltNameCtx()` | subset | NAMING_ERR_REFERRAL |
| `CannotProceedException` | `public void setAltNameCtx(Context)` | subset | NAMING_ERR_REFERRAL |
| `CommunicationException` | `public CommunicationException(String)` | subset | constructed through the init functions of the part |
| `CommunicationException` | `public CommunicationException()` | subset | constructed through the init functions of the part |
| `CompositeName` | `public CompositeName(String) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `CompositeName` | `public CompositeName()` | subset | constructed through the init functions of the part |
| `CompositeName` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompositeName` | `public boolean equals(Object)` | built | composite_name_equal |
| `CompositeName` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompositeName` | `public int compareTo(Object)` | subset | composite_name_equal |
| `CompositeName` | `public Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompositeName` | `public int size()` | built | composite_name_count |
| `CompositeName` | `public boolean isEmpty()` | built | composite_name_count == 0 |
| `CompositeName` | `public java.util.Enumeration<String> getAll()` | subset | composite_name_next |
| `CompositeName` | `public String get(int)` | built | composite_name_component |
| `CompositeName` | `public Name getPrefix(int)` | built | composite_name_prefix |
| `CompositeName` | `public Name getSuffix(int)` | built | composite_name_suffix |
| `CompositeName` | `public boolean startsWith(Name)` | built | composite_name_starts_with |
| `CompositeName` | `public boolean endsWith(Name)` | built | composite_name_ends_with |
| `CompositeName` | `public Name addAll(Name) throws InvalidNameException` | stub |  |
| `CompositeName` | `public Name addAll(int, Name) throws InvalidNameException` | stub |  |
| `CompositeName` | `public Name add(String) throws InvalidNameException` | built | composite_name_append |
| `CompositeName` | `public Name add(int, String) throws InvalidNameException` | built | composite_name_append |
| `CompositeName` | `public Object remove(int) throws InvalidNameException` | stub |  |
| `CompoundName` | `public CompoundName(String, java.util.Properties) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `CompoundName` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompoundName` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompoundName` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompoundName` | `public Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `CompoundName` | `public int compareTo(Object)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public int size()` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public boolean isEmpty()` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public java.util.Enumeration<String> getAll()` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public String get(int)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name getPrefix(int)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name getSuffix(int)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public boolean startsWith(Name)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public boolean endsWith(Name)` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name addAll(Name) throws InvalidNameException` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name addAll(int, Name) throws InvalidNameException` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name add(String) throws InvalidNameException` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Name add(int, String) throws InvalidNameException` | subset | compound_name_* (distinguished name syntax only) |
| `CompoundName` | `public Object remove(int) throws InvalidNameException` | subset | compound_name_* (distinguished name syntax only) |
| `ConfigurationException` | `public ConfigurationException(String)` | subset | constructed through the init functions of the part |
| `ConfigurationException` | `public ConfigurationException()` | subset | constructed through the init functions of the part |
| `Context` | `public static final String INITIAL_CONTEXT_FACTORY` | out | by design: factory named by a string |
| `Context` | `public static final String OBJECT_FACTORIES` | out | by design: object factories by class name |
| `Context` | `public static final String STATE_FACTORIES` | out | by design: state factories by class name |
| `Context` | `public static final String URL_PKG_PREFIXES` | out | by design: url handler packages by name |
| `Context` | `public static final String PROVIDER_URL` | subset | connection url of directory_client_open |
| `Context` | `public static final String DNS_URL` | subset | dns scheme urls through the authority policy |
| `Context` | `public static final String AUTHORITATIVE` | subset | memory_context_* / naming_environment_* |
| `Context` | `public static final String BATCHSIZE` | subset | memory_context_* / naming_environment_* |
| `Context` | `public static final String REFERRAL` | built | environment key referral |
| `Context` | `public static final String SECURITY_PROTOCOL` | subset | environment key tls |
| `Context` | `public static final String SECURITY_AUTHENTICATION` | subset | simple bind only |
| `Context` | `public static final String SECURITY_PRINCIPAL` | subset | argument of directory_client_bind_simple |
| `Context` | `public static final String SECURITY_CREDENTIALS` | subset | argument of directory_client_bind_simple |
| `Context` | `public static final String LANGUAGE` | subset | memory_context_* / naming_environment_* |
| `Context` | `public abstract Object lookup(Name) throws NamingException` | built | memory_context_lookup |
| `Context` | `public abstract Object lookup(String) throws NamingException` | built | memory_context_lookup |
| `Context` | `public abstract void bind(Name, Object) throws NamingException` | built | memory_context_bind |
| `Context` | `public abstract void bind(String, Object) throws NamingException` | built | memory_context_bind |
| `Context` | `public abstract void rebind(Name, Object) throws NamingException` | built | memory_context_rebind |
| `Context` | `public abstract void rebind(String, Object) throws NamingException` | built | memory_context_rebind |
| `Context` | `public abstract void unbind(Name) throws NamingException` | built | memory_context_unbind |
| `Context` | `public abstract void unbind(String) throws NamingException` | built | memory_context_unbind |
| `Context` | `public abstract void rename(Name, Name) throws NamingException` | built | memory_context_rename |
| `Context` | `public abstract void rename(String, String) throws NamingException` | built | memory_context_rename |
| `Context` | `public abstract NamingEnumeration<NameClassPair> list(Name) throws NamingException` | built | memory_context_list |
| `Context` | `public abstract NamingEnumeration<NameClassPair> list(String) throws NamingException` | built | memory_context_list |
| `Context` | `public abstract NamingEnumeration<Binding> listBindings(Name) throws NamingException` | built | memory_context_list_bindings |
| `Context` | `public abstract NamingEnumeration<Binding> listBindings(String) throws NamingException` | built | memory_context_list_bindings |
| `Context` | `public abstract void destroySubcontext(Name) throws NamingException` | built | memory_context_destroy_subcontext |
| `Context` | `public abstract void destroySubcontext(String) throws NamingException` | built | memory_context_destroy_subcontext |
| `Context` | `public abstract Context createSubcontext(Name) throws NamingException` | built | memory_context_create_subcontext |
| `Context` | `public abstract Context createSubcontext(String) throws NamingException` | built | memory_context_create_subcontext |
| `Context` | `public abstract Object lookupLink(Name) throws NamingException` | built | memory_context_lookup_link |
| `Context` | `public abstract Object lookupLink(String) throws NamingException` | built | memory_context_lookup_link |
| `Context` | `public abstract NameParser getNameParser(Name) throws NamingException` | subset | compound_name_normalize |
| `Context` | `public abstract NameParser getNameParser(String) throws NamingException` | subset | compound_name_normalize |
| `Context` | `public abstract Name composeName(Name, Name) throws NamingException` | built | composite_name_append |
| `Context` | `public abstract String composeName(String, String) throws NamingException` | built | composite_name_append |
| `Context` | `public abstract Object addToEnvironment(String, Object) throws NamingException` | subset | naming_environment_set (closed key table) |
| `Context` | `public abstract Object removeFromEnvironment(String) throws NamingException` | stub |  |
| `Context` | `public abstract java.util.Hashtable<?, ?> getEnvironment() throws NamingException` | stub |  |
| `Context` | `public abstract void close() throws NamingException` | subset | directory_client_unbind; the memory context holds no resource |
| `Context` | `public abstract String getNameInNamespace() throws NamingException` | subset | mc_node_path (path from the root) |
| `ContextNotEmptyException` | `public ContextNotEmptyException(String)` | subset | constructed through the init functions of the part |
| `ContextNotEmptyException` | `public ContextNotEmptyException()` | subset | constructed through the init functions of the part |
| `InitialContext` | `public InitialContext() throws NamingException` | subset | constructed through the init functions of the part |
| `InitialContext` | `public InitialContext(java.util.Hashtable<?, ?>) throws NamingException` | subset | constructed through the init functions of the part |
| `InitialContext` | `public static <T> T doLookup(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public static <T> T doLookup(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object lookup(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object lookup(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void bind(String, Object) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void bind(Name, Object) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void rebind(String, Object) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void rebind(Name, Object) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void unbind(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void unbind(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void rename(String, String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void rename(Name, Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NamingEnumeration<NameClassPair> list(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NamingEnumeration<NameClassPair> list(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NamingEnumeration<Binding> listBindings(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NamingEnumeration<Binding> listBindings(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void destroySubcontext(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void destroySubcontext(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Context createSubcontext(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Context createSubcontext(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object lookupLink(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object lookupLink(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NameParser getNameParser(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public NameParser getNameParser(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public String composeName(String, String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Name composeName(Name, Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object addToEnvironment(String, Object) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public Object removeFromEnvironment(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public java.util.Hashtable<?, ?> getEnvironment() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public void close() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialContext` | `public String getNameInNamespace() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InsufficientResourcesException` | `public InsufficientResourcesException(String)` | subset | constructed through the init functions of the part |
| `InsufficientResourcesException` | `public InsufficientResourcesException()` | subset | constructed through the init functions of the part |
| `InterruptedNamingException` | `public InterruptedNamingException(String)` | subset | constructed through the init functions of the part |
| `InterruptedNamingException` | `public InterruptedNamingException()` | subset | constructed through the init functions of the part |
| `InvalidNameException` | `public InvalidNameException(String)` | subset | constructed through the init functions of the part |
| `InvalidNameException` | `public InvalidNameException()` | subset | constructed through the init functions of the part |
| `LimitExceededException` | `public LimitExceededException()` | subset | constructed through the init functions of the part |
| `LimitExceededException` | `public LimitExceededException(String)` | subset | constructed through the init functions of the part |
| `LinkException` | `public LinkException(String)` | subset | constructed through the init functions of the part |
| `LinkException` | `public LinkException()` | subset | constructed through the init functions of the part |
| `LinkException` | `public Name getLinkResolvedName()` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public Name getLinkRemainingName()` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public Object getLinkResolvedObj()` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public String getLinkExplanation()` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public void setLinkExplanation(String)` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public void setLinkResolvedName(Name)` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public void setLinkRemainingName(Name)` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public void setLinkResolvedObj(Object)` | subset | NAMING_ERR_LINK_LOOP |
| `LinkException` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LinkException` | `public String toString(boolean)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LinkLoopException` | `public LinkLoopException(String)` | subset | constructed through the init functions of the part |
| `LinkLoopException` | `public LinkLoopException()` | subset | constructed through the init functions of the part |
| `LinkRef` | `public LinkRef(Name)` | subset | constructed through the init functions of the part |
| `LinkRef` | `public LinkRef(String)` | subset | constructed through the init functions of the part |
| `LinkRef` | `public String getLinkName() throws NamingException` | subset | memory_context_bind_link |
| `MalformedLinkException` | `public MalformedLinkException(String)` | subset | constructed through the init functions of the part |
| `MalformedLinkException` | `public MalformedLinkException()` | subset | constructed through the init functions of the part |
| `Name` | `public static final long serialVersionUID` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Name` | `public abstract Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Name` | `public abstract int compareTo(Object)` | subset | composite_name_equal |
| `Name` | `public abstract int size()` | built | composite_name_count |
| `Name` | `public abstract boolean isEmpty()` | built | composite_name_count == 0 |
| `Name` | `public abstract java.util.Enumeration<String> getAll()` | subset | composite_name_next |
| `Name` | `public abstract String get(int)` | built | composite_name_component |
| `Name` | `public abstract Name getPrefix(int)` | built | composite_name_prefix |
| `Name` | `public abstract Name getSuffix(int)` | built | composite_name_suffix |
| `Name` | `public abstract boolean startsWith(Name)` | built | composite_name_starts_with |
| `Name` | `public abstract boolean endsWith(Name)` | built | composite_name_ends_with |
| `Name` | `public abstract Name addAll(Name) throws InvalidNameException` | stub |  |
| `Name` | `public abstract Name addAll(int, Name) throws InvalidNameException` | stub |  |
| `Name` | `public abstract Name add(String) throws InvalidNameException` | built | composite_name_append |
| `Name` | `public abstract Name add(int, String) throws InvalidNameException` | built | composite_name_append |
| `Name` | `public abstract Object remove(int) throws InvalidNameException` | stub |  |
| `NameAlreadyBoundException` | `public NameAlreadyBoundException(String)` | subset | constructed through the init functions of the part |
| `NameAlreadyBoundException` | `public NameAlreadyBoundException()` | subset | constructed through the init functions of the part |
| `NameClassPair` | `public NameClassPair(String, String)` | subset | constructed through the init functions of the part |
| `NameClassPair` | `public NameClassPair(String, String, boolean)` | subset | constructed through the init functions of the part |
| `NameClassPair` | `public String getClassName()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public String getName()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void setName(String)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void setClassName(String)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean isRelative()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void setRelative(boolean)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public String getNameInNamespace()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void setNameInNamespace(String)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NameClassPair` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NameClassPair` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NameClassPair` | `public int compareTo(NameImpl)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public int size()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public java.util.Enumeration<String> getAll()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public String get(int)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public java.util.Enumeration<String> getPrefix(int)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public java.util.Enumeration<String> getSuffix(int)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean isEmpty()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean startsWith(int, java.util.Enumeration<String>)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean endsWith(int, java.util.Enumeration<String>)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean addAll(java.util.Enumeration<String>) throws InvalidNameException` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public boolean addAll(int, java.util.Enumeration<String>) throws InvalidNameException` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void add(String) throws InvalidNameException` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public void add(int, String) throws InvalidNameException` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public Object remove(int)` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NameClassPair` | `public boolean hasMoreElements()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public String nextElement()` | subset | memory_context_list / _list_bindings |
| `NameClassPair` | `public Object nextElement()` | subset | memory_context_list / _list_bindings |
| `NameNotFoundException` | `public NameNotFoundException(String)` | subset | constructed through the init functions of the part |
| `NameNotFoundException` | `public NameNotFoundException()` | subset | constructed through the init functions of the part |
| `NameParser` | `public abstract Name parse(String) throws NamingException` | subset | compound_name_* (distinguished name syntax only) |
| `NamingEnumeration` | `public abstract T next() throws NamingException` | subset | cursor arguments of list, search_next, attribute_set_next |
| `NamingEnumeration` | `public abstract boolean hasMore() throws NamingException` | subset | cursor arguments of list, search_next, attribute_set_next |
| `NamingEnumeration` | `public abstract void close() throws NamingException` | subset | cursor arguments of list, search_next, attribute_set_next |
| `NamingException` | `public NamingException(String)` | subset | constructed through the init functions of the part |
| `NamingException` | `public NamingException()` | subset | constructed through the init functions of the part |
| `NamingException` | `public Name getResolvedName()` | subset | NAMING_ERR_* status model |
| `NamingException` | `public Name getRemainingName()` | subset | NAMING_ERR_* status model |
| `NamingException` | `public Object getResolvedObj()` | subset | NAMING_ERR_* status model |
| `NamingException` | `public String getExplanation()` | subset | NAMING_ERR_* status model |
| `NamingException` | `public void setResolvedName(Name)` | subset | NAMING_ERR_* status model |
| `NamingException` | `public void setRemainingName(Name)` | subset | NAMING_ERR_* status model |
| `NamingException` | `public void setResolvedObj(Object)` | subset | NAMING_ERR_* status model |
| `NamingException` | `public void appendRemainingComponent(String)` | subset | NAMING_ERR_* status model |
| `NamingException` | `public void appendRemainingName(Name)` | subset | NAMING_ERR_* status model |
| `NamingException` | `public Throwable getRootCause()` | out | exception chaining: statuses are numbers |
| `NamingException` | `public void setRootCause(Throwable)` | out | exception chaining: statuses are numbers |
| `NamingException` | `public Throwable getCause()` | out | exception chaining: statuses are numbers |
| `NamingException` | `public Throwable initCause(Throwable)` | out | exception chaining: statuses are numbers |
| `NamingException` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NamingException` | `public String toString(boolean)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NamingSecurityException` | `public NamingSecurityException(String)` | subset | constructed through the init functions of the part |
| `NamingSecurityException` | `public NamingSecurityException()` | subset | constructed through the init functions of the part |
| `NoInitialContextException` | `public NoInitialContextException()` | subset | constructed through the init functions of the part |
| `NoInitialContextException` | `public NoInitialContextException(String)` | subset | constructed through the init functions of the part |
| `NoPermissionException` | `public NoPermissionException(String)` | subset | constructed through the init functions of the part |
| `NoPermissionException` | `public NoPermissionException()` | subset | constructed through the init functions of the part |
| `NotContextException` | `public NotContextException(String)` | subset | constructed through the init functions of the part |
| `NotContextException` | `public NotContextException()` | subset | constructed through the init functions of the part |
| `OperationNotSupportedException` | `public OperationNotSupportedException()` | subset | constructed through the init functions of the part |
| `OperationNotSupportedException` | `public OperationNotSupportedException(String)` | subset | constructed through the init functions of the part |
| `PartialResultException` | `public PartialResultException(String)` | subset | constructed through the init functions of the part |
| `PartialResultException` | `public PartialResultException()` | subset | constructed through the init functions of the part |
| `RefAddr` | `public String getType()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `RefAddr` | `public abstract Object getContent()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `RefAddr` | `public boolean equals(Object)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `RefAddr` | `public int hashCode()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `RefAddr` | `public String toString()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Reference(String)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Reference(String, RefAddr)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Reference(String, String, String)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Reference(String, RefAddr, String, String)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public String getClassName()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public String getFactoryClassName()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public String getFactoryClassLocation()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public RefAddr get(String)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public RefAddr get(int)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public java.util.Enumeration<RefAddr> getAll()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public int size()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public void add(RefAddr)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public void add(int, RefAddr)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Object remove(int)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public void clear()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public boolean equals(Object)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public int hashCode()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public String toString()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Reference` | `public Object clone()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `Referenceable` | `public abstract Reference getReference() throws NamingException` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `ReferralException` | `public abstract Object getReferralInfo()` | subset | NAMING_ERR_REFERRAL |
| `ReferralException` | `public abstract Context getReferralContext() throws NamingException` | subset | NAMING_ERR_REFERRAL |
| `ReferralException` | `public abstract Context getReferralContext(java.util.Hashtable<?, ?>) throws NamingException` | subset | NAMING_ERR_REFERRAL |
| `ReferralException` | `public abstract boolean skipReferral()` | subset | NAMING_ERR_REFERRAL |
| `ReferralException` | `public abstract void retryReferral()` | subset | NAMING_ERR_REFERRAL |
| `ServiceUnavailableException` | `public ServiceUnavailableException(String)` | subset | constructed through the init functions of the part |
| `ServiceUnavailableException` | `public ServiceUnavailableException()` | subset | constructed through the init functions of the part |
| `SizeLimitExceededException` | `public SizeLimitExceededException()` | subset | constructed through the init functions of the part |
| `SizeLimitExceededException` | `public SizeLimitExceededException(String)` | subset | constructed through the init functions of the part |
| `StringRefAddr` | `public StringRefAddr(String, String)` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `StringRefAddr` | `public Object getContent()` | out | by design: factory, class loading or discovery by name (see section 20 of the library document); a Reference carries a factory class name and location urls |
| `TimeLimitExceededException` | `public TimeLimitExceededException()` | subset | constructed through the init functions of the part |
| `TimeLimitExceededException` | `public TimeLimitExceededException(String)` | subset | constructed through the init functions of the part |
| `Attribute` | `public static final long serialVersionUID` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Attribute` | `public abstract NamingEnumeration<?> getAll() throws NamingException` | built | attribute_set_next |
| `Attribute` | `public abstract Object get() throws NamingException` | built | attribute_set_find |
| `Attribute` | `public abstract int size()` | built | attribute_set_value_count |
| `Attribute` | `public abstract String getID()` | built | attribute_set_* |
| `Attribute` | `public abstract boolean contains(Object)` | built | attribute_set_* |
| `Attribute` | `public abstract boolean add(Object)` | built | attribute_set_* |
| `Attribute` | `public abstract boolean remove(Object)` | built | attribute_set_remove_all |
| `Attribute` | `public abstract void clear()` | built | attribute_set_* |
| `Attribute` | `public abstract directory.DirContext getAttributeSyntaxDefinition() throws NamingException` | built | attribute_set_* |
| `Attribute` | `public abstract directory.DirContext getAttributeDefinition() throws NamingException` | built | attribute_set_* |
| `Attribute` | `public abstract Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Attribute` | `public abstract boolean isOrdered()` | built | attribute_set_* |
| `Attribute` | `public abstract Object get(int) throws NamingException` | built | attribute_set_find |
| `Attribute` | `public abstract Object remove(int)` | built | attribute_set_remove_all |
| `Attribute` | `public abstract void add(int, Object)` | built | attribute_set_* |
| `Attribute` | `public abstract Object set(int, Object)` | built | attribute_set_* |
| `AttributeInUseException` | `public directory.AttributeInUseException(String)` | subset | constructed through the init functions of the part |
| `AttributeInUseException` | `public directory.AttributeInUseException()` | subset | constructed through the init functions of the part |
| `AttributeModificationException` | `public directory.AttributeModificationException(String)` | subset | constructed through the init functions of the part |
| `AttributeModificationException` | `public directory.AttributeModificationException()` | subset | constructed through the init functions of the part |
| `AttributeModificationException` | `public void setUnexecutedModifications(directory.ModificationItem[])` | subset | NAMING_ERR_ATTRIBUTE |
| `AttributeModificationException` | `public directory.ModificationItem[] getUnexecutedModifications()` | subset | NAMING_ERR_ATTRIBUTE |
| `AttributeModificationException` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Attributes` | `public abstract boolean isCaseIgnored()` | built | always true |
| `Attributes` | `public abstract int size()` | built | attribute_set_value_count |
| `Attributes` | `public abstract directory.Attribute get(String)` | built | attribute_set_find |
| `Attributes` | `public abstract NamingEnumeration<? extends directory.Attribute> getAll()` | built | attribute_set_next |
| `Attributes` | `public abstract NamingEnumeration<String> getIDs()` | subset | attribute_set_next |
| `Attributes` | `public abstract directory.Attribute put(String, Object)` | built | attribute_set_put |
| `Attributes` | `public abstract directory.Attribute put(directory.Attribute)` | built | attribute_set_put |
| `Attributes` | `public abstract directory.Attribute remove(String)` | built | attribute_set_remove_all |
| `Attributes` | `public abstract Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttribute` | `public Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttribute` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttribute` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttribute` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttribute` | `public directory.BasicAttribute(String)` | subset | constructed through the init functions of the part |
| `BasicAttribute` | `public directory.BasicAttribute(String, Object)` | subset | constructed through the init functions of the part |
| `BasicAttribute` | `public directory.BasicAttribute(String, boolean)` | subset | constructed through the init functions of the part |
| `BasicAttribute` | `public directory.BasicAttribute(String, Object, boolean)` | subset | constructed through the init functions of the part |
| `BasicAttribute` | `public NamingEnumeration<?> getAll() throws NamingException` | built | attribute_set_next |
| `BasicAttribute` | `public Object get() throws NamingException` | built | attribute_set_find |
| `BasicAttribute` | `public int size()` | built | attribute_set_value_count |
| `BasicAttribute` | `public String getID()` | built | attribute_set_* |
| `BasicAttribute` | `public boolean contains(Object)` | built | attribute_set_* |
| `BasicAttribute` | `public boolean add(Object)` | built | attribute_set_* |
| `BasicAttribute` | `public boolean remove(Object)` | built | attribute_set_remove_all |
| `BasicAttribute` | `public void clear()` | built | attribute_set_* |
| `BasicAttribute` | `public boolean isOrdered()` | built | attribute_set_* |
| `BasicAttribute` | `public Object get(int) throws NamingException` | built | attribute_set_find |
| `BasicAttribute` | `public Object remove(int)` | built | attribute_set_remove_all |
| `BasicAttribute` | `public void add(int, Object)` | built | attribute_set_* |
| `BasicAttribute` | `public Object set(int, Object)` | built | attribute_set_* |
| `BasicAttribute` | `public directory.DirContext getAttributeSyntaxDefinition() throws NamingException` | built | attribute_set_* |
| `BasicAttribute` | `public directory.DirContext getAttributeDefinition() throws NamingException` | built | attribute_set_* |
| `BasicAttributes` | `public directory.BasicAttributes()` | subset | constructed through the init functions of the part |
| `BasicAttributes` | `public directory.BasicAttributes(boolean)` | subset | constructed through the init functions of the part |
| `BasicAttributes` | `public directory.BasicAttributes(String, Object)` | subset | constructed through the init functions of the part |
| `BasicAttributes` | `public directory.BasicAttributes(String, Object, boolean)` | subset | constructed through the init functions of the part |
| `BasicAttributes` | `public Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttributes` | `public boolean isCaseIgnored()` | built | always true |
| `BasicAttributes` | `public int size()` | built | attribute_set_value_count |
| `BasicAttributes` | `public directory.Attribute get(String)` | built | attribute_set_find |
| `BasicAttributes` | `public NamingEnumeration<directory.Attribute> getAll()` | built | attribute_set_next |
| `BasicAttributes` | `public NamingEnumeration<String> getIDs()` | subset | attribute_set_next |
| `BasicAttributes` | `public directory.Attribute put(String, Object)` | built | attribute_set_put |
| `BasicAttributes` | `public directory.Attribute put(directory.Attribute)` | built | attribute_set_put |
| `BasicAttributes` | `public directory.Attribute remove(String)` | built | attribute_set_remove_all |
| `BasicAttributes` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttributes` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `BasicAttributes` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `DirContext` | `public static final int ADD_ATTRIBUTE` | built | ATTRIBUTE_OP_ADD |
| `DirContext` | `public static final int REPLACE_ATTRIBUTE` | built | ATTRIBUTE_OP_REPLACE |
| `DirContext` | `public static final int REMOVE_ATTRIBUTE` | built | ATTRIBUTE_OP_REMOVE |
| `DirContext` | `public abstract directory.Attributes getAttributes(Name) throws NamingException` | built | memory_context_get_attributes |
| `DirContext` | `public abstract directory.Attributes getAttributes(String) throws NamingException` | built | memory_context_get_attributes |
| `DirContext` | `public abstract directory.Attributes getAttributes(Name, String[]) throws NamingException` | built | memory_context_get_attributes |
| `DirContext` | `public abstract directory.Attributes getAttributes(String, String[]) throws NamingException` | built | memory_context_get_attributes |
| `DirContext` | `public abstract void modifyAttributes(Name, int, directory.Attributes) throws NamingException` | subset | memory_context_modify_attributes (one change per call) |
| `DirContext` | `public abstract void modifyAttributes(String, int, directory.Attributes) throws NamingException` | subset | memory_context_modify_attributes (one change per call) |
| `DirContext` | `public abstract void modifyAttributes(Name, directory.ModificationItem[]) throws NamingException` | subset | memory_context_modify_attributes (one change per call) |
| `DirContext` | `public abstract void modifyAttributes(String, directory.ModificationItem[]) throws NamingException` | subset | memory_context_modify_attributes (one change per call) |
| `DirContext` | `public abstract void bind(Name, Object, directory.Attributes) throws NamingException` | subset | bind then modify_attributes |
| `DirContext` | `public abstract void bind(String, Object, directory.Attributes) throws NamingException` | subset | bind then modify_attributes |
| `DirContext` | `public abstract void rebind(Name, Object, directory.Attributes) throws NamingException` | subset | rebind then modify_attributes |
| `DirContext` | `public abstract void rebind(String, Object, directory.Attributes) throws NamingException` | subset | rebind then modify_attributes |
| `DirContext` | `public abstract directory.DirContext createSubcontext(Name, directory.Attributes) throws NamingException` | subset | create_subcontext then modify_attributes |
| `DirContext` | `public abstract directory.DirContext createSubcontext(String, directory.Attributes) throws NamingException` | subset | create_subcontext then modify_attributes |
| `DirContext` | `public abstract directory.DirContext getSchema(Name) throws NamingException` | subset | memory_context_get_schema (schema number) |
| `DirContext` | `public abstract directory.DirContext getSchema(String) throws NamingException` | subset | memory_context_get_schema (schema number) |
| `DirContext` | `public abstract directory.DirContext getSchemaClassDefinition(Name) throws NamingException` | stub |  |
| `DirContext` | `public abstract directory.DirContext getSchemaClassDefinition(String) throws NamingException` | stub |  |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes, String[]) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(String, directory.Attributes, String[]) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(String, directory.Attributes) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(Name, String, directory.SearchControls) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(String, String, directory.SearchControls) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(Name, String, Object[], directory.SearchControls) throws NamingException` | built | memory_context_search_open / _next |
| `DirContext` | `public abstract NamingEnumeration<directory.SearchResult> search(String, String, Object[], directory.SearchControls) throws NamingException` | built | memory_context_search_open / _next |
| `InitialDirContext` | `public directory.InitialDirContext() throws NamingException` | subset | constructed through the init functions of the part |
| `InitialDirContext` | `public directory.InitialDirContext(java.util.Hashtable<?, ?>) throws NamingException` | subset | constructed through the init functions of the part |
| `InitialDirContext` | `public directory.Attributes getAttributes(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.Attributes getAttributes(String, String[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.Attributes getAttributes(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.Attributes getAttributes(Name, String[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void modifyAttributes(String, int, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void modifyAttributes(Name, int, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void modifyAttributes(String, directory.ModificationItem[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void modifyAttributes(Name, directory.ModificationItem[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void bind(String, Object, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void bind(Name, Object, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void rebind(String, Object, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public void rebind(Name, Object, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext createSubcontext(String, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext createSubcontext(Name, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext getSchema(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext getSchema(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext getSchemaClassDefinition(String) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public directory.DirContext getSchemaClassDefinition(Name) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(String, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(String, directory.Attributes, String[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes, String[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(String, String, directory.SearchControls) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(Name, String, directory.SearchControls) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(String, String, Object[], directory.SearchControls) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialDirContext` | `public NamingEnumeration<directory.SearchResult> search(Name, String, Object[], directory.SearchControls) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InvalidAttributeIdentifierException` | `public directory.InvalidAttributeIdentifierException(String)` | subset | constructed through the init functions of the part |
| `InvalidAttributeIdentifierException` | `public directory.InvalidAttributeIdentifierException()` | subset | constructed through the init functions of the part |
| `InvalidAttributeValueException` | `public directory.InvalidAttributeValueException(String)` | subset | constructed through the init functions of the part |
| `InvalidAttributeValueException` | `public directory.InvalidAttributeValueException()` | subset | constructed through the init functions of the part |
| `InvalidAttributesException` | `public directory.InvalidAttributesException(String)` | subset | constructed through the init functions of the part |
| `InvalidAttributesException` | `public directory.InvalidAttributesException()` | subset | constructed through the init functions of the part |
| `InvalidSearchControlsException` | `public directory.InvalidSearchControlsException()` | subset | constructed through the init functions of the part |
| `InvalidSearchControlsException` | `public directory.InvalidSearchControlsException(String)` | subset | constructed through the init functions of the part |
| `InvalidSearchFilterException` | `public directory.InvalidSearchFilterException()` | subset | constructed through the init functions of the part |
| `InvalidSearchFilterException` | `public directory.InvalidSearchFilterException(String)` | subset | constructed through the init functions of the part |
| `ModificationItem` | `public directory.ModificationItem(int, directory.Attribute)` | subset | constructed through the init functions of the part |
| `ModificationItem` | `public int getModificationOp()` | subset | attribute_set_modify (ATTRIBUTE_OP_*) |
| `ModificationItem` | `public directory.Attribute getAttribute()` | subset | attribute_set_modify (ATTRIBUTE_OP_*) |
| `ModificationItem` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `NoSuchAttributeException` | `public directory.NoSuchAttributeException(String)` | subset | constructed through the init functions of the part |
| `NoSuchAttributeException` | `public directory.NoSuchAttributeException()` | subset | constructed through the init functions of the part |
| `SchemaViolationException` | `public directory.SchemaViolationException()` | subset | constructed through the init functions of the part |
| `SchemaViolationException` | `public directory.SchemaViolationException(String)` | subset | constructed through the init functions of the part |
| `SearchControls` | `public static final int OBJECT_SCOPE` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public static final int ONELEVEL_SCOPE` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public static final int SUBTREE_SCOPE` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public directory.SearchControls()` | subset | constructed through the init functions of the part |
| `SearchControls` | `public directory.SearchControls(int, long, int, String[], boolean, boolean)` | subset | constructed through the init functions of the part |
| `SearchControls` | `public int getSearchScope()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public int getTimeLimit()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public boolean getDerefLinkFlag()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public boolean getReturningObjFlag()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public long getCountLimit()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public String[] getReturningAttributes()` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setSearchScope(int)` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setTimeLimit(int)` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setDerefLinkFlag(boolean)` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setReturningObjFlag(boolean)` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setCountLimit(long)` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchControls` | `public void setReturningAttributes(String[])` | subset | SearchControls struct (scope, count_limit, step_limit) |
| `SearchResult` | `public directory.SearchResult(String, Object, directory.Attributes)` | subset | constructed through the init functions of the part |
| `SearchResult` | `public directory.SearchResult(String, Object, directory.Attributes, boolean)` | subset | constructed through the init functions of the part |
| `SearchResult` | `public directory.SearchResult(String, String, Object, directory.Attributes)` | subset | constructed through the init functions of the part |
| `SearchResult` | `public directory.SearchResult(String, String, Object, directory.Attributes, boolean)` | subset | constructed through the init functions of the part |
| `SearchResult` | `public directory.Attributes getAttributes()` | subset | memory_context_search_next + get_attributes |
| `SearchResult` | `public void setAttributes(directory.Attributes)` | subset | memory_context_search_next + get_attributes |
| `SearchResult` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `EventContext` | `public static final int OBJECT_SCOPE` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public static final int ONELEVEL_SCOPE` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public static final int SUBTREE_SCOPE` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public abstract void addNamingListener(Name, int, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public abstract void addNamingListener(String, int, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public abstract void removeNamingListener(event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventContext` | `public abstract boolean targetMustExist() throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventDirContext` | `public abstract void addNamingListener(Name, String, directory.SearchControls, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventDirContext` | `public abstract void addNamingListener(String, String, directory.SearchControls, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventDirContext` | `public abstract void addNamingListener(Name, String, Object[], directory.SearchControls, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `EventDirContext` | `public abstract void addNamingListener(String, String, Object[], directory.SearchControls, event.NamingListener) throws NamingException` | subset | memory_context_subscribe / _unsubscribe |
| `NamespaceChangeListener` | `public abstract void objectAdded(event.NamingEvent)` | built | NamingListener row (function value + number) |
| `NamespaceChangeListener` | `public abstract void objectRemoved(event.NamingEvent)` | built | NamingListener row (function value + number) |
| `NamespaceChangeListener` | `public abstract void objectRenamed(event.NamingEvent)` | built | NamingListener row (function value + number) |
| `NamingEvent` | `public static final int OBJECT_ADDED` | built | NamingEvent struct |
| `NamingEvent` | `public static final int OBJECT_REMOVED` | built | NamingEvent struct |
| `NamingEvent` | `public static final int OBJECT_RENAMED` | built | NamingEvent struct |
| `NamingEvent` | `public static final int OBJECT_CHANGED` | built | NamingEvent struct |
| `NamingEvent` | `public event.NamingEvent(event.EventContext, int, Binding, Binding, Object)` | subset | constructed through the init functions of the part |
| `NamingEvent` | `public int getType()` | built | NamingEvent struct |
| `NamingEvent` | `public event.EventContext getEventContext()` | built | NamingEvent struct |
| `NamingEvent` | `public Binding getOldBinding()` | built | NamingEvent struct |
| `NamingEvent` | `public Binding getNewBinding()` | built | NamingEvent struct |
| `NamingEvent` | `public Object getChangeInfo()` | built | NamingEvent struct |
| `NamingEvent` | `public void dispatch(event.NamingListener)` | built | NamingEvent struct |
| `NamingExceptionEvent` | `public event.NamingExceptionEvent(event.EventContext, NamingException)` | stub | errors are statuses; no exception events |
| `NamingExceptionEvent` | `public NamingException getException()` | stub | errors are statuses; no exception events |
| `NamingExceptionEvent` | `public event.EventContext getEventContext()` | stub | errors are statuses; no exception events |
| `NamingExceptionEvent` | `public void dispatch(event.NamingListener)` | stub | errors are statuses; no exception events |
| `NamingListener` | `public abstract void namingExceptionThrown(event.NamingExceptionEvent)` | built | NamingListener row (function value + number) |
| `ObjectChangeListener` | `public abstract void objectChanged(event.NamingEvent)` | built | NamingListener row (function value + number) |
| `BasicControl` | `public ldap.BasicControl(String)` | subset | constructed through the init functions of the part |
| `BasicControl` | `public ldap.BasicControl(String, boolean, byte[])` | subset | constructed through the init functions of the part |
| `BasicControl` | `public String getID()` | subset | wire_controls_check |
| `BasicControl` | `public boolean isCritical()` | subset | wire_controls_check |
| `BasicControl` | `public byte[] getEncodedValue()` | subset | wire_controls_check |
| `Control` | `public static final boolean CRITICAL` | subset | wire_controls_check |
| `Control` | `public static final boolean NONCRITICAL` | subset | wire_controls_check |
| `Control` | `public abstract String getID()` | subset | wire_controls_check |
| `Control` | `public abstract boolean isCritical()` | subset | wire_controls_check |
| `Control` | `public abstract byte[] getEncodedValue()` | subset | wire_controls_check |
| `ControlFactory` | `public abstract ldap.Control getControlInstance(ldap.Control) throws NamingException` | out | by design: control instantiated by class name |
| `ControlFactory` | `public static ldap.Control getControlInstance(ldap.Control, Context, java.util.Hashtable<?, ?>) throws NamingException` | out | by design: control instantiated by class name |
| `ExtendedRequest` | `public abstract String getID()` | subset | directory_wire_*_extended_* |
| `ExtendedRequest` | `public abstract byte[] getEncodedValue()` | subset | directory_wire_*_extended_* |
| `ExtendedRequest` | `public abstract ldap.ExtendedResponse createExtendedResponse(String, byte[], int, int) throws NamingException` | subset | directory_wire_*_extended_* |
| `ExtendedResponse` | `public abstract String getID()` | subset | directory_wire_*_extended_* |
| `ExtendedResponse` | `public abstract byte[] getEncodedValue()` | subset | directory_wire_*_extended_* |
| `HasControls` | `public abstract ldap.Control[] getControls() throws NamingException` | stub | controls are not built |
| `InitialLdapContext` | `public ldap.InitialLdapContext() throws NamingException` | subset | constructed through the init functions of the part |
| `InitialLdapContext` | `public ldap.InitialLdapContext(java.util.Hashtable<?, ?>, ldap.Control[]) throws NamingException` | subset | constructed through the init functions of the part |
| `InitialLdapContext` | `public ldap.ExtendedResponse extendedOperation(ldap.ExtendedRequest) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public ldap.LdapContext newInstance(ldap.Control[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public void reconnect(ldap.Control[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public ldap.Control[] getConnectControls() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public void setRequestControls(ldap.Control[]) throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public ldap.Control[] getRequestControls() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `InitialLdapContext` | `public ldap.Control[] getResponseControls() throws NamingException` | subset | memory_context_open_url, directory_client_open + provider_table |
| `LdapContext` | `public static final String CONTROL_FACTORIES` | subset | directory_client_* |
| `LdapContext` | `public abstract ldap.ExtendedResponse extendedOperation(ldap.ExtendedRequest) throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract ldap.LdapContext newInstance(ldap.Control[]) throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract void reconnect(ldap.Control[]) throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract ldap.Control[] getConnectControls() throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract void setRequestControls(ldap.Control[]) throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract ldap.Control[] getRequestControls() throws NamingException` | subset | directory_client_* |
| `LdapContext` | `public abstract ldap.Control[] getResponseControls() throws NamingException` | subset | directory_client_* |
| `LdapName` | `public ldap.LdapName(String) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `LdapName` | `public ldap.LdapName(java.util.List<ldap.Rdn>)` | subset | constructed through the init functions of the part |
| `LdapName` | `public int size()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public boolean isEmpty()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public java.util.Enumeration<String> getAll()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public String get(int)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public ldap.Rdn getRdn(int)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name getPrefix(int)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name getSuffix(int)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public boolean startsWith(Name)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public boolean startsWith(java.util.List<ldap.Rdn>)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public boolean endsWith(Name)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public boolean endsWith(java.util.List<ldap.Rdn>)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name addAll(Name) throws InvalidNameException` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name addAll(java.util.List<ldap.Rdn>)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name addAll(int, Name) throws InvalidNameException` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name addAll(int, java.util.List<ldap.Rdn>)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name add(String) throws InvalidNameException` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name add(ldap.Rdn)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name add(int, String) throws InvalidNameException` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Name add(int, ldap.Rdn)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Object remove(int) throws InvalidNameException` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public java.util.List<ldap.Rdn> getRdns()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public Object clone()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LdapName` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LdapName` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LdapName` | `public int compareTo(Object)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `LdapName` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `LdapReferralException` | `public abstract Context getReferralContext() throws NamingException` | subset | NAMING_ERR_REFERRAL |
| `LdapReferralException` | `public abstract Context getReferralContext(java.util.Hashtable<?, ?>) throws NamingException` | subset | NAMING_ERR_REFERRAL |
| `LdapReferralException` | `public abstract Context getReferralContext(java.util.Hashtable<?, ?>, ldap.Control[]) throws NamingException` | subset | NAMING_ERR_REFERRAL |
| `ManageReferralControl` | `public static final String OID` | stub | controls are not built |
| `ManageReferralControl` | `public ldap.ManageReferralControl()` | stub | controls are not built |
| `ManageReferralControl` | `public ldap.ManageReferralControl(boolean)` | stub | controls are not built |
| `PagedResultsControl` | `public static final String OID` | stub | controls are not built |
| `PagedResultsControl` | `public ldap.PagedResultsControl(int, boolean) throws java.io.IOException` | stub | controls are not built |
| `PagedResultsControl` | `public ldap.PagedResultsControl(int, byte[], boolean) throws java.io.IOException` | stub | controls are not built |
| `PagedResultsResponseControl` | `public static final String OID` | stub | controls are not built |
| `PagedResultsResponseControl` | `public ldap.PagedResultsResponseControl(String, boolean, byte[]) throws java.io.IOException` | stub | controls are not built |
| `PagedResultsResponseControl` | `public int getResultSize()` | stub | controls are not built |
| `PagedResultsResponseControl` | `public byte[] getCookie()` | stub | controls are not built |
| `Rdn` | `public ldap.Rdn(directory.Attributes) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `Rdn` | `public ldap.Rdn(String) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `Rdn` | `public ldap.Rdn(ldap.Rdn)` | subset | constructed through the init functions of the part |
| `Rdn` | `public ldap.Rdn(String, Object) throws InvalidNameException` | subset | constructed through the init functions of the part |
| `Rdn` | `public Object getValue()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `Rdn` | `public String getType()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `Rdn` | `public String toString()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Rdn` | `public int compareTo(Object)` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `Rdn` | `public boolean equals(Object)` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Rdn` | `public int hashCode()` | out | Object protocol and Java serialization: no objects, no serialized forms (a deserialization vector) |
| `Rdn` | `public directory.Attributes toAttributes()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `Rdn` | `public int size()` | subset | dir_rdn_next, dir_dn_escape, compound_name_normalize, _equal, _parent |
| `Rdn` | `public static String escapeValue(Object)` | built | dir_dn_escape |
| `Rdn` | `public static Object unescapeValue(String)` | built | dir_rdn_next |
| `SortControl` | `public static final String OID` | stub | controls are not built |
| `SortControl` | `public ldap.SortControl(String, boolean) throws java.io.IOException` | stub | controls are not built |
| `SortControl` | `public ldap.SortControl(String[], boolean) throws java.io.IOException` | stub | controls are not built |
| `SortControl` | `public ldap.SortControl(ldap.SortKey[], boolean) throws java.io.IOException` | stub | controls are not built |
| `SortKey` | `public ldap.SortKey(String)` | stub | controls are not built |
| `SortKey` | `public ldap.SortKey(String, boolean, String)` | stub | controls are not built |
| `SortKey` | `public String getAttributeID()` | stub | controls are not built |
| `SortKey` | `public boolean isAscending()` | stub | controls are not built |
| `SortKey` | `public String getMatchingRuleID()` | stub | controls are not built |
| `SortResponseControl` | `public static final String OID` | stub | controls are not built |
| `SortResponseControl` | `public ldap.SortResponseControl(String, boolean, byte[]) throws java.io.IOException` | stub | controls are not built |
| `SortResponseControl` | `public boolean isSorted()` | stub | controls are not built |
| `SortResponseControl` | `public int getResultCode()` | stub | controls are not built |
| `SortResponseControl` | `public String getAttributeID()` | stub | controls are not built |
| `SortResponseControl` | `public NamingException getException()` | stub | controls are not built |
| `StartTlsRequest` | `public static final String OID` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsRequest` | `public ldap.StartTlsRequest()` | subset | constructed through the init functions of the part |
| `StartTlsRequest` | `public String getID()` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsRequest` | `public byte[] getEncodedValue()` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsRequest` | `public ldap.ExtendedResponse createExtendedResponse(String, byte[], int, int) throws NamingException` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public static final String OID` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public String getID()` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public byte[] getEncodedValue()` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public abstract void setEnabledCipherSuites(String[])` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public abstract void setHostnameVerifier(javax.net.ssl.HostnameVerifier)` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public abstract javax.net.ssl.SSLSession negotiate() throws java.io.IOException` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public abstract javax.net.ssl.SSLSession negotiate(javax.net.ssl.SSLSocketFactory) throws java.io.IOException` | subset | directory_client_start_tls + transport.upgrade |
| `StartTlsResponse` | `public abstract void close() throws java.io.IOException` | subset | directory_client_start_tls + transport.upgrade |
| `UnsolicitedNotification` | `public abstract String[] getReferrals()` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `UnsolicitedNotification` | `public abstract NamingException getException()` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `UnsolicitedNotificationEvent` | `public ldap.UnsolicitedNotificationEvent(Object, ldap.UnsolicitedNotification)` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `UnsolicitedNotificationEvent` | `public ldap.UnsolicitedNotification getNotification()` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `UnsolicitedNotificationEvent` | `public void dispatch(ldap.UnsolicitedNotificationListener)` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `UnsolicitedNotificationListener` | `public abstract void notificationReceived(ldap.UnsolicitedNotificationEvent)` | stub | an unsolicited message (id 0) closes the connection with NAMING_ERR_PROTOCOL |
| `LdapDnsProvider` | `public abstract java.util.Optional<ldap.spi.LdapDnsProviderResult> lookupEndpoints(String, java.util.Map<?, ?>) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public ldap.spi.LdapDnsProviderResult(String, java.util.List<String>)` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public String getDomainName()` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public java.util.List<String> getEndpoints()` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object lookup(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object lookup(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void bind(Name, Object) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void bind(String, Object) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rebind(Name, Object) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rebind(String, Object) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void unbind(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void unbind(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rename(Name, Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rename(String, String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<NameClassPair> list(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<NameClassPair> list(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<Binding> listBindings(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<Binding> listBindings(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void destroySubcontext(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void destroySubcontext(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Context createSubcontext(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Context createSubcontext(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object lookupLink(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object lookupLink(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NameParser getNameParser(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NameParser getNameParser(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Name composeName(Name, Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public String composeName(String, String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object addToEnvironment(String, Object) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public Object removeFromEnvironment(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public java.util.Hashtable<?, ?> getEnvironment() throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public String getNameInNamespace() throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public spi.ResolveResult resolveToClass(Name, Class<? extends Context>) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public spi.ResolveResult resolveToClass(String, Class<? extends Context>) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void close() throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.Attributes getAttributes(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.Attributes getAttributes(String, String[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.Attributes getAttributes(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.Attributes getAttributes(Name, String[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void modifyAttributes(Name, int, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void modifyAttributes(String, int, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void modifyAttributes(Name, directory.ModificationItem[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void modifyAttributes(String, directory.ModificationItem[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void bind(Name, Object, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void bind(String, Object, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rebind(Name, Object, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public void rebind(String, Object, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext createSubcontext(Name, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext createSubcontext(String, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes, String[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(String, directory.Attributes, String[]) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(Name, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(String, directory.Attributes) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(Name, String, directory.SearchControls) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(String, String, directory.SearchControls) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(Name, String, Object[], directory.SearchControls) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public NamingEnumeration<directory.SearchResult> search(String, String, Object[], directory.SearchControls) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext getSchema(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext getSchema(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext getSchemaClassDefinition(String) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `LdapDnsProviderResult` | `public directory.DirContext getSchemaClassDefinition(Name) throws NamingException` | out | by design: provider discovered through the service loader and DNS based endpoint discovery without an authority policy |
| `DirObjectFactory` | `public abstract Object getObjectInstance(Object, Name, Context, java.util.Hashtable<?, ?>, directory.Attributes) throws Exception` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `DirStateFactory` | `public abstract spi.DirStateFactory$Result getStateToBind(Object, Name, Context, java.util.Hashtable<?, ?>, directory.Attributes) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `DirectoryManager` | `public static directory.DirContext getContinuationDirContext(CannotProceedException) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `DirectoryManager` | `public static Object getObjectInstance(Object, Name, Context, java.util.Hashtable<?, ?>, directory.Attributes) throws Exception` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `DirectoryManager` | `public static spi.DirStateFactory$Result getStateToBind(Object, Name, Context, java.util.Hashtable<?, ?>, directory.Attributes) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `InitialContextFactory` | `public abstract Context getInitialContext(java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `InitialContextFactoryBuilder` | `public abstract spi.InitialContextFactory createInitialContextFactory(java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static final String CPE` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static void setObjectFactoryBuilder(spi.ObjectFactoryBuilder) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static Object getObjectInstance(Object, Name, Context, java.util.Hashtable<?, ?>) throws Exception` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static Context getURLContext(String, java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static Context getInitialContext(java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static synchronized void setInitialContextFactoryBuilder(spi.InitialContextFactoryBuilder) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static boolean hasInitialContextFactoryBuilder()` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static Context getContinuationContext(CannotProceedException) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `NamingManager` | `public static Object getStateToBind(Object, Name, Context, java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ObjectFactory` | `public abstract Object getObjectInstance(Object, Name, Context, java.util.Hashtable<?, ?>) throws Exception` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ObjectFactoryBuilder` | `public abstract spi.ObjectFactory createObjectFactory(Object, java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public spi.ResolveResult(Object, String)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public spi.ResolveResult(Object, Name)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public Name getRemainingName()` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public Object getResolvedObj()` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public void setRemainingName(Name)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public void appendRemainingName(Name)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public void appendRemainingComponent(String)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `ResolveResult` | `public void setResolvedObj(Object)` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `Resolver` | `public abstract spi.ResolveResult resolveToClass(Name, Class<? extends Context>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `Resolver` | `public abstract spi.ResolveResult resolveToClass(String, Class<? extends Context>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
| `StateFactory` | `public abstract Object getStateToBind(Object, Name, Context, java.util.Hashtable<?, ?>) throws NamingException` | out | by design: the service provider package (factories chosen by class name, object and state factories) |
