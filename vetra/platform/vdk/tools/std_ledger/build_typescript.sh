#!/bin/sh
# build_typescript.sh : build or extend docs/std/ledger/typescript.tsv from the committed knowledge dump (no tsc on the build host).
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
exec sh "$HERE/ledger_build.sh" typescript "$RAW/typescript_lib.tsv" "$@"
