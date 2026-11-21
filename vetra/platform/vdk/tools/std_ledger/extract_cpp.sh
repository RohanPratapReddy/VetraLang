#!/bin/sh
# extract_cpp.sh : raw ledger rows of the C++ standard library (libstdc++ of the host) from clang++ and g++.
# Usage: sh extract_cpp.sh [HEADER_LIST]     stdout: unit TAB name TAB kind TAB signature TAB arity TAB notes (unsorted)
# One translation unit that includes every header of cpp_headers.list is compiled with clang++ -std=c++26 -fsyntax-only -Xclang -ast-dump
# (entities of namespace std, public members, unit = declaring header: ast_decls.awk) and preprocessed with g++ -std=gnu++26 -dD -E (macros: macros.awk).
HERE=$(cd "$(dirname "$0")" && pwd)
LIST=${1:-$HERE/cpp_headers.list}
CXX=${CXX:-clang++}; GXX=${GXX:-g++}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ledger_cpp.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
while read -r h; do [ -n "$h" ] && printf '#include <%s>\n' "$h"; done < "$LIST" > "$TMP/all.cc"
$CXX -std=c++26 -fsyntax-only -Xclang -ast-dump "$TMP/all.cc" 2>/dev/null | awk -v cxx=1 -f "$HERE/ast_decls.awk"
$GXX -std=gnu++26 -dD -E -x c++ "$TMP/all.cc" 2>/dev/null | awk -v cxx=1 -f "$HERE/macros.awk"
