#!/bin/sh
# run.sh [--selftest] : the gate of std/core/flowchart_rules.vtra (rule index smoke cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../support/text/run_suites.sh" "$@" core/flowchart_rules
