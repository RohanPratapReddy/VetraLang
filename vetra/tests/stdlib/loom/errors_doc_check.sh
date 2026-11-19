#!/bin/sh
# errors_doc_check.sh [--selftest] : every row of the diagnostic matrix of the loom errors document (code, name, category, policy) must equal the
# loom_error_name, loom_error_category and loom_error_policy answers of src/loom_errors/matrix.vtra, and every name must be a constant of codes.vtra
# with the same value. --selftest proves that a changed table entry is reported.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
DOC=${LOOM_ERRDOC:-$VETRA/../docs/std/loom/std-loom-errors-library.md}
SRC=${LOOM_ERRSRC:-$VETRA/std/loom/src/loom_errors}
T=$(mktemp -d "${TMPDIR:-/tmp}/loomerr.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
check() {
    sed -n 's/^| E\([0-9]*\) | `\([A-Z0-9_]*\)` | \([^|]*[^| ]\) *| \([^|]*[^| ]\) *|.*/\1|\2|\3|\4/p' "$DOC" | sort > "$T/doc"
    for f in name category policy; do
        awk -v fn="loom_error_$f" 'index($0, "$fn:\"" fn "\"") { m = 1; next } m && /^}/ { m = 0 } m && /code == [0-9]+\) \{ \$ret "/ { c = $0; sub(/.*code == /, "", c); sub(/\).*/, "", c); v = $0; sub(/.*\$ret "/, "", v); sub(/".*/, "", v); print c "|" v }' "$SRC/matrix.vtra" | sort > "$T/$f"
    done
    join -t'|' "$T/name" "$T/category" | join -t'|' - "$T/policy" | sort > "$T/code"
    rc=0
    cmp -s "$T/doc" "$T/code" || { echo "MISMATCH matrix: < document  > code"; diff "$T/doc" "$T/code" | grep '^[<>]' | head -20; rc=1; }
    sed -n 's/^\$const: int64 \(ERR_LOOM_[A-Z0-9_]*\) <- \([0-9]*\);.*/\2|\1/p' "$SRC/codes.vtra" | sort > "$T/cc"
    awk -F'|' '{ print $1 "|" $2 }' "$T/doc" | sort > "$T/dn"
    comm -23 "$T/dn" "$T/cc" > "$T/miss"
    [ -s "$T/miss" ] && { echo "MISMATCH constants missing or different in codes.vtra:"; head "$T/miss"; rc=1; }
    [ "$rc" -eq 0 ] && echo "errors doc check: ok $(wc -l < "$T/doc") rows"
    return $rc
}
if [ "${1:-}" = "--selftest" ]; then
    sh "$0" > "$T/o1" 2>&1 || { echo "selftest: clean should pass"; head "$T/o1"; exit 1; }
    mkdir "$T/s"; cp "$SRC"/* "$T/s/"
    sed 's/{ \$ret "Yes (Idempotent)"; }/{ $ret "No"; }/' "$T/s/matrix.vtra" > "$T/s/m2"; mv "$T/s/m2" "$T/s/matrix.vtra"
    LOOM_ERRSRC=$T/s sh "$0" > "$T/o2" 2>&1 && { echo "selftest: changed policy not reported"; exit 1; }
    sed 's/ERR_LOOM_CANCELLED <- 10702/ERR_LOOM_CANCELLED <- 10799/' "$SRC/codes.vtra" > "$T/s/codes.vtra"
    LOOM_ERRSRC=$T/s sh "$0" > "$T/o3" 2>&1 && { echo "selftest: changed constant not reported"; exit 1; }
    echo "selftest: ok"; exit 0
fi
check
