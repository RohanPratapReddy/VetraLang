# User credentials module: status per section of std-user-credentials-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 netrc parse, authenticators, render, macros | subset | spans, no unescape of quoted values, macdef bodies skipped (counted); file load and default path are the fs layer |
| 2.1 permission and symlink check | subset | `cred_netrc_check_mode` over a supplied mode; the stat call is the caller's |
| 2.2 getuser | done | `cred_get_user`: LOGNAME, USER, LNAME, USERNAME from the initial environment, then the passwd entry of the real user id (`cred_passwd_name`); checked against `id -un` |
| 2.2 getpass, unix, windows | done | `cred_get_pass_unix`: /dev/tty (or standard input when it is a terminal) with ECHO cleared and restored, the fallback with the GetPassWarning texts when nothing can be controlled; `cred_get_pass_windows` over the console calls of the windows_services host call table (tested with a scripted console; host bound: `ERR_CRED_PLATFORM` off Windows); `cred_get_pass` picks by the host table; the stream argument and the `GetPassWarning` delivery channel (diagnostics) are not wired, the warning goes to standard error |
| 2.2 fallback getpass | done | `cred_fallback_get_pass` (pure line reader) and the live fallback inside `cred_get_pass_unix` |
| 3 error band | subset | numbers PENDING in the doc; 14680..14689 taken here, registry confirmation needed |
| tests | subset | passwd and environment fixtures, scripted Windows console, pty and no-tty runs in `tests/stdlib/core/program_support/diff_getpass.sh`; permission cases with real files and quoted escape cases are later |
