#!/bin/sh
# doc_examples.sh : extract, classify and report the ```vetra blocks of the documentation (POSIX sh + awk + sha256sum).
#
# Usage: sh doc_examples.sh index|manifest|census DOCS OUT
#   DOCS  documents root; the families are the directories of DOC_DIRS (default: cli conventions engines others std)
#   OUT   scratch directory that receives every block as OUT/<doc stem>/<section dir>/<ordinal>.vtra (created if needed; blocks of
#         earlier runs under it are removed first, never anything else). Use a path outside the repository.
#   index     one line per block: block-id|doc|section|ordinal|first line|last line|sha256|class|reason
#   manifest  one line per block, the format of tests/stdlib/doc_examples.manifest: block-id|class|status|sha256|reason
#             status is "gated:<rung>" for gated blocks, "pseudo" for pseudo blocks, otherwise "unrun" (classified, not executed yet)
#   census    counts per class, per status and per document family, and the total
# Output is sorted by document path, then line, and holds no time, process id or absolute path: two runs give the same bytes.
# Environment: DOC_DIRS, AWK (default awk). Exit 0 on success, 1 on a malformed document (unterminated block), 2 on usage errors.
HERE=$(cd "$(dirname "$0")" && pwd)
AWK=${AWK:-awk}
export LC_ALL=C
[ "$#" -eq 3 ] || { echo "usage: doc_examples.sh index|manifest|census DOCS OUT" >&2; exit 2; }
MODE=$1; DOCS=$2; OUT=$3
case $MODE in index|manifest|census) ;; *) echo "doc_examples.sh: unknown mode $MODE" >&2; exit 2 ;; esac
[ -d "$DOCS" ] || { echo "doc_examples.sh: no such directory: $DOCS" >&2; exit 2; }
DIRS=${DOC_DIRS:-cli conventions engines others std}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/docex.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

mkdir -p "$OUT" || exit 1
for stem in $(cd "$OUT" && ls); do [ -d "$OUT/$stem" ] && rm -rf "$OUT/$stem"; done
( cd "$DOCS" && for d in $DIRS; do [ -d "$d" ] && find "$d" -name '*.md' -type f; done | sort ) > "$TMP/files"
[ -s "$TMP/files" ] || { echo "doc_examples.sh: no documents under $DOCS" >&2; exit 2; }
AWKARGS="-f $HERE/doc_common.awk -f $HERE/doc_examples.awk -v out=$OUT -v kw=$HERE/gate_keywords.table -v rungs=$HERE/rungs.table"
# shellcheck disable=SC2046
( cd "$DOCS" && $AWK $AWKARGS -v mode=dirs $(cat "$TMP/files") ) 2>/dev/null | sort -u | xargs -r mkdir -p || exit 1
# shellcheck disable=SC2046
( cd "$DOCS" && $AWK $AWKARGS -v mode=index $(cat "$TMP/files") ) > "$TMP/rows" 2> "$TMP/err"; rc=$?
cat "$TMP/err" >&2
[ "$rc" -eq 0 ] || exit 1
# sha256 of every written block, one sha256sum call; joined to the rows by file path
( cd "$OUT" && find . -name '*.vtra' -type f | sed 's|^\./||' | sort | xargs -r sha256sum ) > "$TMP/sums"
$AWK -F'|' -v OFS='|' '
    FNR == NR { h = $1; sub(/ .*/, "", h); p = $0; sub(/^[^ ]+ +\*?/, "", p); sum[p] = h; next }
    {
        # row: id|doc|section|ord|first|last|class|reason ; the file is stem/dir/ord.vtra
        id = $1; split($2, d, "/"); st = d[length(d)]; sub(/\.md$/, "", st)
        sec = $3; sub(/^[^#]*#/, "", sec); gsub(/[^A-Za-z0-9._-]/, "_", sec)
        f = st "/" sec "/" $4 ".vtra"
        print $1, $2, $3, $4, $5, $6, sum[f], $7, $8
    }' "$TMP/sums" "$TMP/rows" > "$TMP/index"
case $MODE in
index) cat "$TMP/index" ;;
manifest)
    $AWK -F'|' -v OFS='|' '{
        st = "unrun"
        if ($8 == "gated") { r = $9; sub(/^mark:[^;]*;/, "", r); sub(/:.*/, "", r); st = "gated:" r }
        else if ($8 == "pseudo") st = "pseudo"
        print $1, $8, st, $7, $9
    }' "$TMP/index" ;;
census)
    $AWK -F'|' '
        { n++; c[$8]++; fam = $2; sub(/\/.*/, "", fam); f[fam]++; fc[fam "|" $8]++
          st = "unrun"; if ($8 == "gated") { r = $9; sub(/^mark:[^;]*;/, "", r); sub(/:.*/, "", r); st = "gated:" r } else if ($8 == "pseudo") st = "pseudo"; s[st]++ }
        END {
            printf "blocks %d\n", n
            printf "class counts\n"; for (k in c) printf "  %-10s %d\n", k, c[k] | "sort"; close("sort")
            printf "status counts\n"; for (k in s) printf "  %-10s %d\n", k, s[k] | "sort"; close("sort")
            printf "family counts\n"; for (k in f) printf "  %-12s %d\n", k, f[k] | "sort"; close("sort")
            printf "family by class\n"; for (k in fc) { x = k; sub(/\|/, " ", x); printf "  %-22s %d\n", x, fc[k] | "sort" }; close("sort")
        }' "$TMP/index" ;;
esac
exit 0
