#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/flowchart_rules.vtra (rule index smoke cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_text/run_suites.sh" "$@" flowchart_rules
