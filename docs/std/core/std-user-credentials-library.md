# USER CREDENTIALS LIBRARY ($std::user_credentials)

- **NOTE**: Covers Python `netrc` and `getpass` (public constants, functions, classes only). The parser is pure `COMPUTE`; prompts are `ASYNC` over the TTY descriptor (see `std-io-library.md` execution classes).
- **NOTE**: Snake_case, no digits/hyphens in identifiers.

## 1. Purpose and dependencies

Read machine credentials from a `.netrc` file and prompt for a password without echo. Depends on `std-io-library.md` (`Reader`, TTY control, `Writer`), `std-fs-library.md` (path, permission check), `std-os-services-library.md` (user database lookup, environment), `std-strings-and-format-library.md`. Secrets returned by this library are `Secret[str]` values that zero their memory on drop (see `std-mem-library.md`).

## 2. Python-to-Vetra mapping

### 2.1 netrc (classes)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `NetrcParseError(msg, filename, lineno)` | `$struct: "NetrcParseError" { str msg; str filename; uint64 lineno; }` carried in `UserCredError` as `ERR_CRED_NETRC_PARSE` | attributes preserved |
| `netrc(file=None)` | `$class: "Netrc" { $fn:"load"(Option[&Path] file) -> Result[Netrc, UserCredError]; $fn:"parse"(str text, str source_name) -> Result[Netrc, UserCredError]; }` | default path `~/.netrc` (`_netrc` on Windows); missing default file `ERR_CRED_NETRC_MISSING` |
| `netrc.hosts` | `$field: $map[str, NetrcEntry] hosts` | `NetrcEntry { str login; str account; Secret[str] password; }` |
| `netrc.macros` | `$field: $map[str, $list[str]] macros` | macro bodies, terminated by blank line |
| `netrc.authenticators(host)` | `$method:"authenticators"(str host) -> Option[&NetrcEntry]` | falls back to `default` entry, then `None` |
| `netrc.__repr__()` | `$method:"render"() -> str` | re-emits netrc syntax; secrets included only via `render_with_secrets()`; plain `render` masks passwords |

Tokens supported: `machine`, `default`, `login`, `user`, `account`, `password`, `macdef`; quoted values with `\` escapes; `#` comments.

### 2.2 getpass (functions and classes)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `getpass(prompt, stream)` | `get_pass(str prompt, Option[&mut Writer] stream) -> Result[Secret[str], UserCredError]` | echo disabled via TTY mode, restored on all exits; no TTY: falls back to `fallback_get_pass` with `GetPassWarning` recorded |
| `getuser()` | `get_user() -> Result[str, UserCredError]` | env `LOGNAME`, `USER`, `LNAME`, `USERNAME`, then user database; `ERR_CRED_NO_USER` |
| `GetPassWarning` | `$struct: "GetPassWarning" { str message; }` | delivered through the diagnostics channel, not a thrown error |
| `unix_getpass(prompt, stream)` | `get_pass_unix(...)` | same signature as `get_pass`, POSIX terminal path |
| `win_getpass(prompt, stream)` | `get_pass_windows(...)` | console API path; `ERR_CRED_PLATFORM` elsewhere |
| `fallback_getpass(prompt, stream)` | `fallback_get_pass(...)` | reads a line with echo and warns |

`netrc` and `getpass` expose no public variables.

## 3. Error band

Band `UserCredError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_CRED_NETRC_MISSING` | file not found |
| `ERR_CRED_NETRC_PARSE` | syntax error (carries `NetrcParseError`) |
| `ERR_CRED_NETRC_PERMISSIONS` | file readable by group/other while it holds a password (POSIX) |
| `ERR_CRED_NO_TTY` | no controlling terminal and fallback disabled |
| `ERR_CRED_INTERRUPTED` | prompt cancelled by signal or end of input |
| `ERR_CRED_NO_USER` | no login name found |
| `ERR_CRED_PLATFORM` | platform-only function called elsewhere |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| passwords as `str` | returned as `Secret[str]`; plain copy needs explicit `expose()` |
| permission check | strict by default (mode must be `0600`-like); `Netrc::load` option `allow_loose` for tests |
| `netrc` security checks on symlinks | refused (`ERR_CRED_NETRC_PERMISSIONS`) |
| `getpass` on Windows | supported through the console path; other platform-only names documented as stubs |
| password echo to stream | never; prompt text only |

## 5. Examples

```vetra
$var: Netrc n <- Netrc::load(None)?;
$var: Option[&NetrcEntry] e <- n.authenticators("example.org");
$var: Secret[str] pw <- get_pass("Password: ", None)?;
```

## 6. Tests

1. Parse machine/default/macdef with quoted values and comments; `authenticators` hit, default fallback, miss.
2. Parse errors report message, filename, line number.
3. Permission and symlink checks (POSIX).
4. `render` masks the password.
5. `get_pass` with a pseudo terminal: no echo, echo restored on cancel; no-TTY fallback warns.
6. `get_user` environment precedence and user-database fallback.
