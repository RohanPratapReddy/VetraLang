#!/bin/sh
# run.sh [--selftest] : the gate of std/core/time.vtra: contract, generated cases (--check of every gen_*.sh), unit, scripted clock and oracle cases (path A; path B is
# SKIP(path-b): the interpreter handles level 0 only), then diff_host.sh (the native clocks against date and /proc/uptime).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/platform/doc_census.sh" std-time-library "$HERE/doc_census.census" || exit 1
sh "$HERE/../../support/runtime/module_gate.sh" "$HERE" time std-time-library "$@" || exit 1
[ "${1:-}" = "--selftest" ] && exit 0
sh "$HERE/diff_host.sh"
