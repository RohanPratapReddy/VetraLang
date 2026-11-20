#!/bin/sh
# corpus.sh PARSER_BINARY VETRA_DIR DOCS_DIR : syntax-only conformance run. Counts: every .vtra file under VETRA_DIR, every vetra code block of DOCS_DIR/**/*.md,
# and the negative cases of negative/. A failing file is "expected reject" when a sibling .err, .tok or .exp exists, a sibling .rc is nonzero, its path has /diag/ or /fuzz/
# or a name with reject, else it is residue (listed in the output file RESIDUE_LIST when given as fourth argument).
PF=$1; VETRA=$2; DOCS=$3; RES=${4:-/dev/null}
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/fecorp.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
find "$VETRA" -name '*.vtra' -type f | LC_ALL=C sort > "$T/files"
xargs -P 8 -I{} sh -c 'r=$("$0" < "{}" 2>&1 | head -1); echo "{}|$r"' "$PF" < "$T/files" > "$T/res"
total=$(wc -l < "$T/res"); ok=$(awk -F'|' '$2 ~ /^ok/' "$T/res" | wc -l)
: > "$RES"; rej=0; resid=0
for f in $(awk -F'|' '$2 !~ /^ok/ {print $1}' "$T/res"); do
    st=${f%.vtra}; exp=0
    [ -f "$st.err" ] || [ -f "$st.tok" ] || [ -f "$st.exp" ] && exp=1
    [ -f "$st.rc" ] && [ "$(cat "$st.rc")" != 0 ] && exp=1
    [ -f "$st.expect" ] && awk '/^err|ERR_BOOT/ {f=1} END {exit !f}' "$st.expect" && exp=1
    case $f in */diag/*|*/fuzz/*|*reject*|*unclosed*|*missing_*|*malformed*|*error*|*stray*|*junk*) exp=1;; esac
    if [ $exp -eq 1 ]; then rej=$((rej+1)); else resid=$((resid+1)); echo "$f" >> "$RES"; fi
done
echo "tree files $total: accepted $ok, expected-reject or fragment $rej, residue $resid"
# documentation code blocks
mkdir -p "$T/doc"
find "$DOCS" -name '*.md' | LC_ALL=C sort | awk -v D="$T/doc" 'BEGIN{n=0} {f=$0; inb=0; while ((getline line < f) > 0) { if (!inb && line ~ /^```vetra[ \t]*$/) {inb=1; n++; out=sprintf("%s/b%05d.vtra", D, n); print "# " f > out; continue} if (inb && line ~ /^```/) {inb=0; close(out); continue} if (inb) print line > out } close(f) }'
ls "$T/doc" | sed "s|^|$T/doc/|" | xargs -P 8 -I{} sh -c 'r=$("$0" < "{}" 2>&1 | head -1); echo "{}|$r"' "$PF" > "$T/dres"
dt=$(wc -l < "$T/dres"); dok=$(awk -F'|' '$2 ~ /^ok/' "$T/dres" | wc -l)
echo "doc blocks $dt: accepted $dok, rejected $((dt-dok))"
# negative cases
np=0; nf=0
for f in "$HERE"/negative/*.vtra; do
    got=$("$PF" < "$f" 2>&1 | head -1 | sed 's/ at .*$//'); want=$(cat "${f%.vtra}.expect")
    if [ "$got" = "$want" ]; then np=$((np+1)); else nf=$((nf+1)); echo "FAIL negative $(basename "$f"): got '$got' want '$want'"; fi
done
echo "negative cases: pass $np fail $nf"
[ $nf -eq 0 ]
