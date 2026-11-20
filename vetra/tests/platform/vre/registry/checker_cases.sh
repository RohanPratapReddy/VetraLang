#!/bin/sh
# checker_cases.sh : error_registry_check.sh on a throwaway tree: the clean tree passes (and the collision rule moved one constant into its module
# namespace); each mutation is reported with its code. Needs REGISTRY_TOOL.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
TOOLS=$VETRA/platform/vre/registry/tools
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/regcheck.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0
fail() { echo "checker_cases: $1"; rc=1; }
mkdir -p "$T/vetra/std/alpha" "$T/vetra/std/beta" "$T/docs"
: > "$T/vetra/std/alpha/vpi.vtra"; : > "$T/vetra/std/beta/vpi.vtra"
printf '# alpha errors, band E0001..E0099\n$const: int64 ALPHA_E_ONE <- 5;\n$const: int64 ALPHA_E_TWO <- 6;\n' > "$T/vetra/std/alpha/errors.vtra"
printf '# beta errors, band E0200..E0299\n$const: int64 BETA_E_X <- 250;\n$const: int64 BETA_E_CLASH <- 5;\n' > "$T/vetra/std/beta/errors.vtra"
printf '| `E0001`–`E0099` | Alpha domain | x | y |\n| `E0100`–`E0199` | Reserved (growth) | - | |\n| `E0200`–`E0299` | Beta domain | x | y |\n\n<!-- err.vrg table: begin -->\n<!-- err.vrg table: end -->\n' > "$T/docs/doc.md"
mkdir -p "$T/vetra/platform/vre/registry"
sh "$TOOLS/build_registry.sh" -r "$T/vetra" -d "$T/docs/doc.md" -o "$T/err.vrg" -w -s "$T/seed" > /dev/null || { echo "checker_cases: build failed"; exit 1; }
chk() { sh "$TOOLS/error_registry_check.sh" -r "$T/vetra" -d "$T/docs/doc.md" -g "${1:-$T/err.vrg}" > "$T/out" 2>&1; }
chk || { fail "clean tree reported violations"; cat "$T/out"; }
grep -q '^R	2	5	BETA_E_CLASH	2' "$T/seed" || fail "collision: BETA_E_CLASH should sit in namespace two"
grep -q '^R	0	5	ALPHA_E_ONE	1' "$T/seed" || fail "collision: ALPHA_E_ONE should keep namespace zero"
grep -q '^R	0	250	BETA_E_X	2' "$T/seed" || fail "BETA_E_X should keep namespace zero"
expect() { grep -q "^$1" "$T/out" || { fail "$2: no $1 line"; cat "$T/out"; }; }
# (c) a new constant, a changed number
cp "$T/vetra/std/alpha/errors.vtra" "$T/keep"
printf '$const: int64 ALPHA_E_NEW <- 9;\n' >> "$T/vetra/std/alpha/errors.vtra"
chk && fail "new constant passed"; expect MISSING "new constant"
cp "$T/keep" "$T/vetra/std/alpha/errors.vtra"
sed -i 's/ALPHA_E_TWO <- 6/ALPHA_E_TWO <- 8/' "$T/vetra/std/alpha/errors.vtra"
chk && fail "changed number passed"; expect MISSING "changed number"
cp "$T/keep" "$T/vetra/std/alpha/errors.vtra"
# a constant of an unknown spelling
printf '$const: int64 ERR_ALPHA_EXPR <- BASE + 1;\n' >> "$T/vetra/std/alpha/errors.vtra"
chk && fail "unparsed constant passed"; expect UNPARSED "expression value"
cp "$T/keep" "$T/vetra/std/alpha/errors.vtra"
# (e) provisional wording
printf '# ALPHA_E_ONE is a local code until the registry allots one.\n' >> "$T/vetra/std/alpha/errors.vtra"
chk && fail "provisional wording passed"; expect LOCALCODE "provisional wording"
cp "$T/keep" "$T/vetra/std/alpha/errors.vtra"
# (g) the table of the document
sed "s/Alpha domain | 2 | assigned/Alpha domain | 7 | assigned/" "$T/docs/doc.md" > "$T/doc.bad"
grep -q 'Alpha domain | 2 |' "$T/docs/doc.md" || fail "document table does not carry the band row"
cp "$T/docs/doc.md" "$T/doc.keep"; cp "$T/doc.bad" "$T/docs/doc.md"
chk && fail "stale table passed"; expect TABLE "stale table"
cp "$T/doc.keep" "$T/docs/doc.md"
sed '/err.vrg table: begin/d' "$T/doc.keep" > "$T/docs/doc.md"
chk && fail "missing markers passed"; expect TABLE "missing markers"
cp "$T/doc.keep" "$T/docs/doc.md"
# (f) a corrupt file and a truncated file
cp "$T/err.vrg" "$T/bad.vrg"; printf 'X' | dd of="$T/bad.vrg" bs=1 seek=300 conv=notrunc 2> /dev/null
chk "$T/bad.vrg" && fail "corrupt file passed"; expect VERIFY "corrupt file"
head -c 500 "$T/err.vrg" > "$T/short.vrg"
chk "$T/short.vrg" && fail "truncated file passed"; expect VERIFY "truncated file"
# (b) overlapping bands, (d) a row outside its band and an assigned row in a reserved band: seeds written by hand and built with the tool
cp "$T/err.vrg" "$T/overlap.vrg"; printf '\226' | dd of="$T/overlap.vrg" bs=1 seek=303 conv=notrunc 2> /dev/null
chk "$T/overlap.vrg" && fail "overlapping bands passed"; expect BANDOVERLAP "overlapping bands"
awk -F'\t' -v OFS='\t' '$1 == "R" && $3 == 5 && $2 == 0 { $17 = 1 } { print }' "$T/seed" > "$T/seed.outband"
"$REGISTRY_TOOL" build "$T/seed.outband" "$T/outband.vrg" || fail "outband seed did not build"
chk "$T/outband.vrg" && fail "row outside its band passed"; expect OUTBAND "row outside its band"
awk -F'\t' -v OFS='\t' '$1 == "R" && $3 == 100 { $6 = 0 } { print }' "$T/seed" > "$T/seed.reserved"
"$REGISTRY_TOOL" build "$T/seed.reserved" "$T/reserved.vrg" || fail "reserved seed did not build"
chk "$T/reserved.vrg" && fail "assigned row in a reserved band passed"; expect OUTBAND "assigned row in a reserved band"
[ "$rc" -eq 0 ] && echo "checker_cases: ok"
exit $rc
