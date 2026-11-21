#!/bin/sh
# run.sh : the small gate of the five program support modules in std/core (logging_lib, cli_args, diagnostics, interactive_shell, user_credentials).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../support/runtime/run_suite.sh" "$HERE"
