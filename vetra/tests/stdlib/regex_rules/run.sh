#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/regex_rules.vtra (rule index smoke cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_text/run_suites.sh" "$@" regex_rules
