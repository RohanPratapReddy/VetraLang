#!/bin/sh
# quantity_literals.sh CONVERT_BINARY PARSE_BINARY : unit literals in the converter. For EVERY unit spelling of lexer/suffix.table the literal `3<spelling>` is converted; the expectation is computed here from the
# scale column of the table with awk (3 * scale in the coherent unit): an integral value below 2^53 must appear as the integer constant of the listing, any other value must be the named refusal (not an exact
# integer, or out of range for the binary prefixes above 2^63). Then hand written cases: sums in different units fold to the coherent total, cross-dimension sums are rejected by the front end before conversion,
# fractional bodies, user unit literals, the byte class literal and the overflow bound.
CF=$1; PF=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
TAB=$HERE/../../../../platform/vdk/frontend/lexer/suffix.table
T=$(mktemp -d "${TMPDIR:-/tmp}/feqty.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
bad=0; n=0; okc=0; refc=0; skipc=0
awk -F'|' '$2 == "unit" { sp = $1; v = 3 * $5; if (v >= 9007199254740992) print sp "|SKIP"; else if (v == int(v)) printf("%s|%d\n", sp, v); else print sp "|REFUSE" }' "$TAB" > "$T/expect"
while IFS='|' read -r sp want; do
    n=$((n+1))
    case $want in SKIP) skipc=$((skipc+1)); continue;; esac
    printf '$fn:"f"() -> int64 {\n    $ret 3%s;\n}\n' "$sp" > "$T/src.vtra"
    out=$("$CF" < "$T/src.vtra" 2>&1)
    first=$(echo "$out" | head -n 1)
    case $want in
        REFUSE) case $first in "err "*"not an exact integer of its coherent unit"*|"err "*"scale out of range"*) refc=$((refc+1));; *) echo "FAIL 3$sp: want refusal, got '$first'"; bad=$((bad+1));; esac;;
        *) got=$(echo "$out" | sed -n 's/^  (#\([0-9]*\)) -> ctl : ret.i$/\1/p' | head -n 1)
           if [ "$got" = "$want" ]; then okc=$((okc+1)); else echo "FAIL 3$sp: want $want got '$got' ($first)"; bad=$((bad+1)); fi;;
    esac
done < "$T/expect"
echo "quantity literals: $n spellings, exact $okc, refused $refc, skipped above 2^53 $skipc, failures $bad"
check() { if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1: got '$2' want '$3'"; bad=$((bad+1)); fi; }
val() { printf '$fn:"f"() -> int64 {\n    $ret %s;\n}\n' "$1" | "$CF" 2>&1 | sed -n 's/^  (#\([0-9]*\)) -> ctl : ret.i$/\1/p' | head -n 1; }
msg() { printf '$fn:"f"() -> int64 {\n    $ret %s;\n}\n' "$1" | "$CF" 2>&1 | head -n 1 | sed 's/^err [0-9]* //'; }
# hand known answers (1 KiB is 1024 bits, 1 KB is 8000 bits, 1 Km is 1000 metres, 1 Hr is 3600 seconds)
check "4KiB is 4096 bits" "$(val 4KiB)" 4096
check "4KB is 32000 bits" "$(val 4KB)" 32000
check "2Km is 2000 metres" "$(val 2Km)" 2000
check "1Hr is 3600 seconds" "$(val 1Hr)" 3600
check "1Day is 86400 seconds" "$(val 1Day)" 86400
check "2Kg is 2000 mass units of the coherent kilogram scale of the table" "$(val 2Kg)" "$(awk -F'|' '$1 == "Kg" { printf("%d", 2 * $5) }' "$TAB")"
check "plain integer unchanged" "$(val 4096)" 4096
check "byte class literal keeps its value" "$(val 255B)" 255
check "250ms is not an exact integer" "$(msg 250ms)" "unit literal is not an exact integer of its coherent unit in the converted subset"
check "2.5Km fractional body refused" "$(msg 2.5Km)" "unit literal with a fractional body is not in the converted subset"
check "YiB scale refused" "$(msg 1YiB)" "unit literal scale out of range in the converted subset"
check "overflow of the value" "$(msg 9223372036854775807Km)" "unit literal value out of range in the converted subset"
check "largest exact value converts" "$(val 9223372036854775Km)" 9223372036854775000
check "user unit literal refused by the converter" "$(printf '$unit: kmh <- 1Km / 1Hr;\n$fn:"f"() -> int64 {\n    $ret 3kmh;\n}\n' | "$CF" 2>&1 | head -n 1 | sed 's/^err [0-9]* //')" "user unit literal not in the converted subset"
check "dim_check statement and directive convert (skipped by the converter)" "$(printf '$dim_check 2KB / 4us == 1KB / 2us;\n$fn:"f"() -> int64 {\n    $dim_check 3mts * 2s == 6mts * 1s;\n    $ret 7;\n}\n' | "$CF" 2>&1 | head -n 1 | cut -d" " -f1,3)" "ok 1"
if [ -n "$PF" ]; then
    check "front end rejects time plus size before conversion" "$(printf '$fn:"f"() -> int64 {\n    $ret 1s + 4KiB;\n}\n' | "$PF" 2>&1 | head -n 1 | sed 's/^err [0-9]* [0-9]* //; s/ at .*$//')" "dimension mismatch"
fi
[ $bad -eq 0 ]
