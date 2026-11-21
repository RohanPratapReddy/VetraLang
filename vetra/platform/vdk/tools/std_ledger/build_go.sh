#!/bin/sh
# build_go.sh : build or extend docs/std/ledger/go.tsv from the committed raw dumps.
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
exec sh "$HERE/ledger_build.sh" go "$RAW/go_std.tsv" "$@"
