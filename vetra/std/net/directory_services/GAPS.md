# directory_services: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| DN component parsing | functions | built | |
| filter escape | functions | built | |
| DN value escape | functions | built | |
| LDAP protocol (bind, search, modify) | functions and classes | stub | see the library document section 2 |
| paged results, referrals, schema | functions and classes | stub | see the library document section 2 |
| JNDI context, event and provider interfaces | functions and classes | stub | see the library document section 2 |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (entry, filter) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
