# User credentials module: interfaces and conventions

Facade `../user_credentials.vtra`, parts here. Import `$import: $sc::user_credentials;` or `$stdlib::user_credentials`. Level 1, no allocation, storage is the caller's.

| Spelling in the document | Spelling here |
| :--- | :--- |
| `Result[T, UserCredError]` | status `int64`, 0 success, else the `CRED_E_*` code |
| `Netrc`, `NetrcEntry` | `CredNetrc` counters plus `&[CredEntry]` table of spans into the source text |
| `Secret[str]` | plain span (no drop zeroing at level 1) |
| `netrc.authenticators` | `cred_netrc_authenticators` -> index or -1 |
| `get_pass`, `get_user` family | `cred_get_pass*`, `cred_get_user*` |

Detail of each signature: header comment of its part.
