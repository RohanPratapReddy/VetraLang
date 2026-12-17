#!/bin/sh
# The provider step in front of the C and C++ front end: c_tree/provide_tree.sh <source> <tree.json>
# Runs the installed clang to parse and type the source for x86-64 Linux and print its syntax tree. Nothing is compiled or executed.
# A source ending in .cpp, .cc or .cxx is read as C++20, everything else as C17.
# CLANG selects the compiler; further words after the output path are passed to it (include paths, definitions).
set -eu
CLANG=${CLANG:-clang}
IN=${1:?usage: provide_tree.sh <source> <tree.json> [clang options]}
OUT=${2:?usage: provide_tree.sh <source> <tree.json> [clang options]}
shift 2
case "$IN" in
  *.cpp | *.cc | *.cxx) FORM="-x c++ -std=c++20" ;;
  *) FORM="-x c -std=c17" ;;
esac
"$CLANG" --target=x86_64-linux-gnu $FORM -fsyntax-only -Xclang -ast-dump=json "$@" "$IN" > "$OUT"
