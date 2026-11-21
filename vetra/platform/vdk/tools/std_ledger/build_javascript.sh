#!/bin/sh
# build_javascript.sh : build or extend docs/std/ledger/javascript.tsv from the committed raw dumps.
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
exec sh "$HERE/ledger_build.sh" javascript "$RAW/javascript_node.tsv" "$RAW/javascript_web_knowledge.tsv" "$@"
