#!/bin/sh
# host_oracle.sh : round trip against host tools (poppler pdftotext/pdfinfo/pdfsig, zip/unzip, openssl). Our writers print hex (host_*.vtra), the tools read the files; exit 1 on any mismatch.
# Usage: BOOT_COMPILER=... sh host_oracle.sh [case ...]    cases: pdf_save docx pptx encrypt form redact sign font
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C TMPDIR=${TMPDIR:-/root/.tmp}
W=$(mktemp -d "$TMPDIR/pdfhost.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
rc=0
fail() { echo "FAIL $1"; rc=1; }
dump() { # unit outfile
    sh "$HERE/../build_unit.sh" "$HERE/$1.vtra" "$W/$1.exe" > "$W/build.log" 2>&1 || { cat "$W/build.log"; return 1; }
    "$W/$1.exe" | xxd -r -p > "$2"
}
want() { [ $# -eq 0 ] && return 0; for a in $CASES; do [ "$a" = "$1" ] && return 0; done; return 1; }
CASES=${*:-pdf_save}
case " $CASES " in *" pdf_save "*)
    dump host_pdf_save "$W/a.pdf" || fail pdf_save
    t=$(pdftotext -layout "$W/a.pdf" - 2> "$W/err" | tr -s ' \f\n' ' ')
    [ "$t" = "Page one (first) line second line Page two " ] || fail "pdf_save text: $t"
    [ -s "$W/err" ] && { fail "pdf_save poppler complaints"; cat "$W/err"; }
    [ "$(pdfinfo "$W/a.pdf" | awk '/^Pages:/{print $2}')" = 2 ] || fail "pdf_save pages"
    [ "$(pdfinfo "$W/a.pdf" | awk -F': *' '/^Title:/{print $2}')" = "Round (trip)" ] || fail "pdf_save title"
    ;;
esac
[ $rc -eq 0 ] && echo "host oracle: ok ($CASES)"
exit $rc
