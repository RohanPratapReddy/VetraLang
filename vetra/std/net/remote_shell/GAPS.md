# remote_shell: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| target parsing | functions | built | |
| host pattern matching | functions | built | |
| argument quoting | functions | built | |
| ssh protocol, key and host key handling | functions and classes | stub | see the library document section 2 |
| exec, shell, SFTP, forwarding, jump hosts | functions and classes | stub | see the library document section 2 |
| task and inventory models | functions and classes | stub | see the library document section 2 |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (target, command, result) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
