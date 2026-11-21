#!/bin/sh
# run.sh [--selftest] : the gate of std/core/io.vtra: contract, generated cases (--check of every gen_*.sh), unit, model and property cases (path A; path B is
# SKIP(path-b): the interpreter handles level 0 only), then diff_host.sh (differential layer against awk, cmp, od, stat, wc, seq).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/platform/doc_census.sh" std-io-library "$HERE/doc_census.census" || exit 1
sh "$HERE/../../support/runtime/module_gate.sh" "$HERE" io std-io-library "$@" || exit 1
[ "${1:-}" = "--selftest" ] && exit 0
sh "$HERE/diff_host.sh"
