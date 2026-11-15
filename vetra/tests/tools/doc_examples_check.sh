#!/bin/sh
# doc_examples_check.sh : the doc-example drift gate (POSIX sh + awk).
#
# Usage: sh doc_examples_check.sh DOCS MANIFEST OUT
#   Regenerates the census of DOCS with doc_examples.sh (blocks are written under OUT, outside the repository) and compares it with
#   the committed MANIFEST (lines: block-id|class|status|sha256|reason). Violations, one per line, sorted:
#     MISSING  <block-id>   a block exists in a document but has no manifest line
#     STALE    <block-id>   a manifest line names a block that no longer exists
#     DRIFT    <block-id>   the sha256 of the block differs from the manifest (the document changed: review again)
#     CLASS    <block-id>   the class of the block differs from the manifest
#     FAILED   <block-id>   the status is "fail"
#     BADROW   <line>       a manifest line without five fields, or with an unknown status
#   Valid status: pass fail gated:G.. skip-doc-defect skip-hw skip-tool pseudo unrun.
# Exit 0 when there is no violation, 1 otherwise, 2 on usage errors. Last line: "doc_examples_check: <blocks> blocks, <n> violations".
HERE=$(cd "$(dirname "$0")" && pwd)
AWK=${AWK:-awk}
export LC_ALL=C
[ "$#" -eq 3 ] || { echo "usage: doc_examples_check.sh DOCS MANIFEST OUT" >&2; exit 2; }
DOCS=$1; MAN=$2; OUT=$3
[ -f "$MAN" ] || { echo "doc_examples_check.sh: no such manifest: $MAN" >&2; exit 2; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/docchk.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
sh "$HERE/doc_examples.sh" manifest "$DOCS" "$OUT" > "$TMP/now" 2> "$TMP/err" || { cat "$TMP/err" >&2; echo "doc_examples_check: census failed" >&2; exit 1; }
$AWK -F'|' '
    FNR == NR { nowc[$1] = $2; nows[$1] = $4; n++; next }
    /^#/ || /^[ \t]*$/ { next }
    {
        if (NF != 5 || $3 !~ /^(pass|fail|gated:G[0-9a-z]+|skip-doc-defect|skip-hw|skip-tool|pseudo|unrun)$/) { printf "BADROW %s\n", $0; next }
        seen[$1] = 1
        if (!($1 in nowc)) { printf "STALE %s\n", $1; next }
        if (nows[$1] != $4) printf "DRIFT %s\n", $1
        if (nowc[$1] != $2) printf "CLASS %s\n", $1
        if ($3 == "fail") printf "FAILED %s\n", $1
    }
    END { for (k in nowc) if (!(k in seen)) printf "MISSING %s\n", k; printf "#blocks %d\n", n }' "$TMP/now" "$MAN" | sort > "$TMP/res"
nb=$(sed -n 's/^#blocks //p' "$TMP/res")
grep -v '^#blocks' "$TMP/res" > "$TMP/viol"
cat "$TMP/viol"
nv=$(wc -l < "$TMP/viol" | tr -d ' ')
echo "doc_examples_check: $nb blocks, $nv violations"
[ "$nv" -eq 0 ]
