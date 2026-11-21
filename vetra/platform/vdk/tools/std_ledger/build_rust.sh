#!/bin/sh
# build_rust.sh : build or extend docs/std/ledger/rust.tsv from the committed raw dump (made by extract_rust_docs.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
exec sh "$HERE/ledger_build.sh" rust "$RAW/rust_std.tsv" "$@"
