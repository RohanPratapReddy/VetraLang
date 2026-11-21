#!/bin/sh
# status_report.sh : coverage report of the std ledger (POSIX sh + awk). Usage: sh status_report.sh [LEDGER_FILE...] (default: the ledgers of docs/std/ledger)
# Writes docs/std/ledger/coverage.md and docs/std/ledger/reports/status_counts.tsv (language, scope, area, rows, built, subset, stub, blocked, out_of_scope, unmapped).
# scope: std (language library), libraries (third party), topics. percent = (built + subset) / (rows - out_of_scope).
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
export LC_ALL=C
LED=$ROOT/docs/std/ledger
OUT=${STATUS_REPORT_DIR:-$LED}
if [ $# -eq 0 ]; then set -- $(ls "$LED"/*.tsv | grep -v '/pdf_inventory.tsv$' | sort); fi
TMP=$(mktemp -d "${TMPDIR:-/tmp}/strep.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$OUT/reports"
awk -F'\t' -v OFS='\t' -v T="$TMP" '
FNR == 1 { scope = "std"; if (FILENAME ~ /_libraries[.]tsv$/) scope = "libraries"; else if (FILENAME ~ /topics[.]tsv$/) scope = "topics"; next }
{
    s = $11; if (s == "") s = "unmapped"
    la = $2 "\t" scope "\t" $8
    r[la]++; c[la "\t" s]++
    u = $2 "\t" scope "\t" $3; ur[u]++; if (s == "unmapped") uu[u]++
    if (s != "unmapped" && s != "out_of_scope" && $9 != "") { mm[$9]++; ms[$9 "\t" s]++ }
}
END {
    for (k in r) print k, r[k], c[k "\tbuilt"] + 0, c[k "\tsubset"] + 0, c[k "\tstub"] + 0, c[k "\tblocked"] + 0, c[k "\tout_of_scope"] + 0, c[k "\tunmapped"] + 0 > (T "/counts")
    for (k in uu) print uu[k], ur[k], k > (T "/units")
    for (k in mm) print mm[k], k, ms[k "\tbuilt"] + 0, ms[k "\tsubset"] + 0, ms[k "\tstub"] + 0, ms[k "\tblocked"] + 0 > (T "/modules")
}' "$@"
sort "$TMP/counts" > "$TMP/counts.s"
{ printf 'language\tscope\tarea\trows\tbuilt\tsubset\tstub\tblocked\tout_of_scope\tunmapped\n'; cat "$TMP/counts.s"; } > "$OUT/reports/status_counts.tsv"
{
echo '# Coverage of the std ledger'
echo
echo 'Written by `vetra/platform/vdk/tools/std_ledger/status_report.sh` from the status column of the ledger files (`status_fill.sh`). Percent = (built + subset) / (rows - out_of_scope). A row is `built` only with an export of `vetra/std` under a candidate name and a test in `vetra/tests/stdlib` that mentions the name; `subset` = exported without a test (or a documented subset, or mapped only through a documentation table); `stub` = registered stub; `blocked` = the module checklist (GAPS.md) names it as not built; `out_of_scope` = by design (reason in the notes: `vstat=rule-oos:<reason>`); `unmapped` = no evidence yet. Name matching is exact on candidate names (README, section "Status tool"), so the percentages are lower bounds of what exists under other names.'
echo
echo '## Per language'
echo
echo '| Language | Scope | Rows | Built | Subset | Stub | Blocked | Out of scope | Unmapped | Built+subset % of in scope |'
echo '| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |'
awk -F'\t' '{ k = $1 "\t" $2; r[k] += $4; b[k] += $5; s[k] += $6; st[k] += $7; bl[k] += $8; o[k] += $9; u[k] += $10; R += $4; B += $5; S += $6; ST += $7; BL += $8; O += $9; U += $10 }
END { for (k in r) { split(k, a, "\t"); d = r[k] - o[k]; printf "| %s | %s | %d | %d | %d | %d | %d | %d | %d | %.2f |\n", a[1], a[2], r[k], b[k], s[k], st[k], bl[k], o[k], u[k], d ? 100 * (b[k] + s[k]) / d : 0 }
 d = R - O; printf "| all | all | %d | %d | %d | %d | %d | %d | %d | %.2f |\n", R, B, S, ST, BL, O, U, d ? 100 * (B + S) / d : 0 }' "$TMP/counts.s" | sort
echo
echo '## Per language and area'
echo
echo '| Language | Scope | Area | Rows | Built | Subset | Stub | Blocked | Out of scope | Unmapped | Built+subset % of in scope |'
echo '| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |'
awk -F'\t' '{ d = $4 - $9; printf "| %s | %s | %s | %d | %d | %d | %d | %d | %d | %d | %.2f |\n", $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, d ? 100 * ($5 + $6) / d : 0 }' "$TMP/counts.s"
echo
echo '## Top 50 units by unmapped rows'
echo
echo '| Language | Scope | Unit | Unmapped | Rows |'
echo '| :--- | :--- | :--- | ---: | ---: |'
sort -t "$(printf '\t')" -k1,1nr -k3,3 -k4,4 -k5,5 "$TMP/units" | head -50 | awk -F'\t' '{ printf "| %s | %s | `%s` | %d | %d |\n", $3, $4, $5, $1, $2 }'
echo
echo '## Rows claimed per Vetra module'
echo
echo 'A row claims a module when its status is built, subset, stub or blocked (out of scope and unmapped rows claim none).'
echo
echo '| Module | Rows claimed | Built | Subset | Stub | Blocked |'
echo '| :--- | ---: | ---: | ---: | ---: | ---: |'
sort -t "$(printf '\t')" -k1,1nr -k2,2 "$TMP/modules" | awk -F'\t' '{ printf "| `%s` | %d | %d | %d | %d | %d |\n", $2, $1, $3, $4, $5, $6 }'
} > "$OUT/coverage.md"
