# User credentials module: status per section of std-user-credentials-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 netrc parse, authenticators, render, macros | subset | spans, no unescape of quoted values, macdef bodies skipped (counted); file load and default path are the fs layer |
| 2.1 permission and symlink check | subset | `cred_netrc_check_mode` over a supplied mode; the stat call is the caller's |
| 2.2 getuser | subset | precedence pick over supplied variables; env and user database lookup blocked (os services) |
| 2.2 getpass, unix, windows | blocked | TTY echo control; stubs answer CRED_E_NOT_IMPLEMENTED / CRED_E_PLATFORM |
| 2.2 fallback getpass | subset | line read from supplied input, warning recorded |
| 3 error band | subset | numbers PENDING in the doc; 14680..14689 taken here, registry confirmation needed |
| tests | later | permission cases with real files, pty cases, quoted escape cases |
