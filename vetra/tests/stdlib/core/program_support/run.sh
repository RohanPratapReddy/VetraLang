#!/bin/sh
# run.sh : the small gate of the five program support modules in std/core (logging_lib, cli_args, diagnostics, interactive_shell, user_credentials), then the host checks of
# getuser and getpass (diff_getpass.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/runtime/run_suite.sh" "$HERE" || exit 1
sh "$HERE/diff_getpass.sh"
