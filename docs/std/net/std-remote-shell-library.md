# REMOTE SHELL LIBRARY ($std::net::remote_shell)

- **NOTE**: One function module for remote command execution helpers. Source libraries merged: paramiko, fabric, asyncssh, pyinfra, ansible connection handling, Go `crypto/ssh` helpers, Rust ssh crates, `shlex`/`shell-quote` libraries. The ssh protocol itself (key exchange, channels) is `std-crypto-library.md` plus `std-net-library.md` and is a stub here. Snake_case, no brand names in identifiers.

## 1. Purpose and internals
Three pure pieces recur in every remote execution library: parsing the target (`[ssh://][user@]host[:port]`, IPv6 in brackets, default port 22), matching host patterns (`Host` lines of ssh_config: `*` any run, `?` one character, case insensitive), and quoting one argument for the remote POSIX shell (Python `shlex.quote`: words made of letters, digits and `@%+=:,./-_` stay unquoted, everything else is wrapped in single quotes with each embedded quote written as `'"'"'`).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `fabric.Connection('user@host:port')`, `paramiko.SSHClient.connect(hostname, port, username)`, `asyncssh.connect`, ansible `ansible_host`/`ansible_user`/`ansible_port` | `shell_target_parse(text, &SshTarget)` |
| `paramiko.SSHConfig.lookup` host patterns, `fnmatch`-style `Host` blocks | `shell_host_match(pattern, host)` |
| `shlex.quote`, `pipes.quote`, Go `shellescape`, Rust `shell-escape`, fabric `run(shlex.join(...))` | `shell_quote(arg, out, &len)` |
| key loading and host key verification (`known_hosts`), agent forwarding, `exec_command`, `invoke_shell`, SFTP (`put`, `get`), port forwarding, jump hosts (`ProxyJump`), connection pooling, sudo prompts, task and inventory models (fabric tasks, pyinfra operations, ansible modules) | stubs (GAPS.md) |
## 3. Error band
`ERR_SHELL_SYNTAX` 1, `ERR_SHELL_FULL` 2, `ERR_SHELL_PORT` 3.
## 4. Design in Vetra code format
```vetra
$fn:"shell_quote"(&[uint8] a, &[uint8] out, &uint64 len) -> int64;
$class: "Session" { $fn:"connect"(&SshTarget t, &Credentials c) -> Result[Session, ShellError]; $method: "exec"(str command) -> Result[ExecResult, ShellError]; }   # later, over the protocol
```
## 5. Edge cases and notes
Quoting is mandatory for every untrusted word that reaches a remote shell (command injection). An empty argument quotes to `''`. Port 0 and values above 65535 are `ERR_SHELL_PORT`. The pattern matcher is iterative (no exponential backtracking).
## 6. Test plan
`tests/stdlib/misc_modules/remote_shell_basic`: target forms and errors, wildcard matching with backtracking, quoting against `shlex.quote` results. Later: random strings round trip through a real shell, 10000 pattern fuzz cases.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `remote_shell_container_target_encode` / `_decode` | `remote_shell_target` version 1 | user (text), host (text), port (uint) |
| `remote_shell_container_command_encode` / `_decode` | `remote_shell_command` version 1 | command_line (text) |
| `remote_shell_container_result_encode` / `_decode` | `remote_shell_result` version 1 | status (int), stdout (bytes), stderr (bytes) |
