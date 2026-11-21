#!/bin/sh
# build_python.sh : build or extend docs/std/ledger/python.tsv from the committed raw dumps (see docs/std/ledger/README.md).
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
exec sh "$HERE/ledger_build.sh" python "$RAW/python_stdlib.tsv" "$RAW/python_turtle_ast.tsv" "$RAW/python_knowledge.tsv" "$@"
