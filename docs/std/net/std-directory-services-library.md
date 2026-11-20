# DIRECTORY SERVICES LIBRARY ($std::net::directory_services)

- **NOTE**: One function module for directory service name and filter handling. Source libraries merged: ldap3, python-ldap, Go `go-ldap`, Java `javax.naming` (JNDI: `javax.naming.ldap`, `javax.naming.directory`, `javax.naming.event`, `javax.naming.spi`), Rust `ldap3`, Active Directory helpers. The LDAP protocol (BER, bind, search) is a stub here. Snake_case, no brand names in identifiers.

## 1. Purpose and internals
Distinguished names (RFC 4514) are comma separated relative names `type=value`; `+` joins attributes of one relative name; special characters in values are escaped with a backslash (`, + \" \\ < > ; =`, a leading `#` or space, a trailing space) or as two hex digits. Search filters (RFC 4515) need `* ( ) \\` and NUL escaped as `\\XX` in assertion values (filter injection is the classic LDAP vulnerability: ldap3 `escape_filter_chars`, python-ldap `filter.escape_filter_chars`, JNDI `Filter` escaping rules).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `ldap3.utils.dn.parse_dn`, `ldap.dn.str2dn`, Go `ldap.ParseDN`, JNDI `LdapName`/`Rdn` | `dir_rdn_next(dn, &pos, attr, &attr_len, value, &value_len)` (one attribute per call, unescaped) |
| `ldap3.utils.conv.escape_filter_chars`, `ldap.filter.escape_filter_chars`, Go `ldap.EscapeFilter` | `dir_filter_escape(value, out, &len)` |
| `ldap.dn.escape_dn_chars`, `ldap3.utils.dn.escape_rdn`, Go `ldap.EscapeDN`, JNDI `Rdn.escapeValue` | `dir_dn_escape(value, out, &len)` |
| connections and binds (`Connection`, `bind`, `start_tls`), `search`, `add`, `modify`, `delete`, paged results, referrals, schema, controls, events (`javax.naming.event`), service provider interfaces, DNS based discovery, Active Directory attributes, name binding and lookup (`InitialContext`) | stubs (GAPS.md) |
## 3. Error band
`ERR_DIR_SYNTAX` 1, `ERR_DIR_FULL` 2, `ERR_DIR_END` 3.
## 4. Design in Vetra code format
```vetra
$fn:"dir_filter_escape"(&[uint8] v, &[uint8] out, &uint64 len) -> int64;
$trait DirectoryContext { $fn:"search"(&self, &[uint8] base, &[uint8] filter) -> Result[$list[Entry], DirError]; }   # later
```
## 5. Edge cases and notes
Always escape user input before placing it in a filter or DN. A multi-valued relative name is returned one attribute per call (the separator `+` is consumed like `,`; callers needing the grouping compare positions). Attribute types are returned as written (case is not folded). A hex pair wins over a single escaped character when both digits are hex.
## 6. Test plan
`tests/stdlib/misc_modules/directory_services_basic`: the RFC example name, escaped comma, plus separator, hex pairs, errors, filter and DN escapes, buffer full. Later: round trip of escape then parse for random values.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `directory_services_container_entry_encode` / `_decode` | `directory_services_entry` version 1 | dn (text), attribute (text), value (bytes) |
| `directory_services_container_filter_encode` / `_decode` | `directory_services_filter` version 1 | filter_text (text) |
