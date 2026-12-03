#!/bin/sh
# The provider step in front of the C front end: c_tree/provide_tree.sh <source.c> <tree.json>
# Runs the installed clang to parse and type the source for x86-64 Linux and print its syntax tree. Nothing is compiled or executed.
# CLANG selects the compiler; further words after the output path are passed to it (include paths, definitions).
set -eu
CLANG=${CLANG:-clang}
IN=${1:?usage: provide_tree.sh <source.c> <tree.json> [clang options]}
OUT=${2:?usage: provide_tree.sh <source.c> <tree.json> [clang options]}
shift 2
"$CLANG" --target=x86_64-linux-gnu -x c -std=c17 -fsyntax-only -Xclang -ast-dump=json "$@" "$IN" > "$OUT"
