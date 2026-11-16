#!/bin/sh
# run.sh : the small gate of the five python program modules in std/core/src (logging_lib, cli_args, diagnostics, interactive_shell, user_credentials).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_runtime/run_suite.sh" "$HERE"
