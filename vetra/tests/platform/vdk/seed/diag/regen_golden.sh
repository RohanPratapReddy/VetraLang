#!/bin/sh
# regen_golden.sh : (re)generate golden/<name>.msg from the compiler under test. REVIEW STEP (documented in docs/.vetra/tests/platform/vdk/seed/diag/FORMAT.md):
#   1. run this script with the reviewed release binary:  PRIMITIVE=<path> sh regen_golden.sh
#      (a row whose tag or line disagrees with diag.tbl is NOT written and is listed: fix the compiler or the table first)
#   2. read every golden/*.msg against master 7 (wording, tag choice, no internal jargon) -- `cat golden/*.msg | sort | uniq -c`
#      shows each distinct message once with its use count;
#   3. commit golden/ together with the review note. From then on run.sh compares messages strictly.
HERE=$(cd "$(dirname "$0")" && pwd)
: "${PRIMITIVE:?set PRIMITIVE to the primitive release binary}"
T=$(mktemp -d "${TMPDIR:-/tmp}/s0-diag-regen.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
mkdir -p "$HERE/golden"
bad=0
while read -r name tag line; do
    [ -n "$name" ] || continue
    ( cd "$HERE" && timeout 10 "$PRIMITIVE" "$name.vtra" -o "$T/o" ) >/dev/null 2>"$T/err" </dev/null
    parsed=$(sed -n 's/^\[\(ERR_BOOT_[0-9][0-9][0-9]\)\] \(.*\) (\([^()]*\):\([0-9][0-9]*\))$/\1|\4|\2/p' "$T/err")
    gtag=${parsed%%|*}; rest=${parsed#*|}; gline=${rest%%|*}; gmsg=${rest#*|}
    ok=1
    [ "$gtag" = "$tag" ] || ok=0
    case $line in '*') ;; *-*) [ "$gline" -ge "${line%-*}" ] 2>/dev/null && [ "$gline" -le "${line#*-}" ] || ok=0 ;; *) [ "$gline" = "$line" ] || ok=0 ;; esac
    if [ $ok = 1 ]; then printf '%s\n' "$gmsg" > "$HERE/golden/$name.msg"; else echo "NOT WRITTEN $name: got tag=$gtag line=$gline, table says $tag $line"; bad=$((bad + 1)); fi
done < "$HERE/diag.tbl"
echo "regen_golden: $bad row(s) not written"
[ "$bad" = 0 ]
