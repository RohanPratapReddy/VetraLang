#!/bin/sh
# extract_c.sh : raw ledger rows of the C library surface (ISO C headers, POSIX headers, glibc headers) from the host clang and gcc.
# Usage: sh extract_c.sh [-j JOBS] [HEADER_LIST]     stdout: unit TAB name TAB kind TAB signature TAB arity TAB notes (unsorted)
# Per header of the list (c_headers.list): one translation unit "#include <header>" compiled with clang -std=gnu23 -D_GNU_SOURCE
# -fsyntax-only -Xclang -ast-dump (declarations: ast_decls.awk) and gcc -std=gnu23 -D_GNU_SOURCE -dD -E (macros: macros.awk).
HERE=$(cd "$(dirname "$0")" && pwd)
JOBS=4
while getopts j: o; do case $o in j) JOBS=$OPTARG ;; *) echo "usage: extract_c.sh [-j JOBS] [HEADER_LIST]" >&2; exit 2 ;; esac; done
shift $((OPTIND - 1))
LIST=${1:-$HERE/c_headers.list}
CLANG=${CLANG:-clang}; GCC=${GCC:-gcc}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ledger_c.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
export HERE LIST CLANG GCC TMP
cut -f1 "$LIST" | xargs -P "$JOBS" -I{} sh -c '
    h={}; f=$TMP/$(echo "$h" | tr "/" "_")
    printf "#include <%s>\n" "$h" > "$f.c"
    $CLANG -std=gnu23 -D_GNU_SOURCE -fsyntax-only -Xclang -ast-dump "$f.c" 2>/dev/null |
        awk -v cxx=0 -v hdrs="$LIST" -v owners="$HERE/c_owners.table" -v wrapper="$h" -f "$HERE/ast_decls.awk" > "$f.decl"
    $GCC -std=gnu23 -D_GNU_SOURCE -dD -E -x c "$f.c" 2>/dev/null |
        awk -v cxx=0 -v hdrs="$LIST" -v owners="$HERE/c_owners.table" -v wrapper="$h" -f "$HERE/macros.awk" > "$f.mac"
'
cut -f1 "$LIST" | while read h; do
    f=$TMP/$(echo "$h" | tr '/' '_')
    cat "$f.decl" "$f.mac" 2>/dev/null
done | awk -F"\t" "!seen[\$2 SUBSEP \$3 SUBSEP \$4]++"
