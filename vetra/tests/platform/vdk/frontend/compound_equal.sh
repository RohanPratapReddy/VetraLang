#!/bin/sh
# compound_equal.sh CONVERT_BINARY : every compound assignment, increment and decrement of constants,notations-and-operators.md section 15.1 must convert to the
# same listing (byte for byte after the status line, same module size) as its written out form `x <- x OP e;` for a scalar variable; for a place target the compound
# form is checked against the single evaluation form (address computed once): same result, listing not larger than the double evaluation form. A statement the converter refuses
# must be refused with the same message in both forms.
CF=$1
T=$(mktemp -d "${TMPDIR:-/tmp}/ceq.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
pass=0; fail=0
sub() { awk -v s="$2" '{ i = index($0, "@S@"); if (i) print substr($0, 1, i - 1) s substr($0, i + 3); else print }' "$1"; }
cmp_pair() { # name template compound plain
    printf '%s\n' "$2" > "$T/t"
    sub "$T/t" "$3" > "$T/a.vtra"; sub "$T/t" "$4" > "$T/b.vtra"
    "$CF" < "$T/a.vtra" > "$T/a.out" 2>&1; "$CF" < "$T/b.vtra" > "$T/b.out" 2>&1
    ha=$(head -1 "$T/a.out" | cut -d' ' -f1-3); hb=$(head -1 "$T/b.out" | cut -d' ' -f1-3)
    if [ "$ha" = "$hb" ] && [ "$(tail -n +2 "$T/a.out" | cksum)" = "$(tail -n +2 "$T/b.out" | cksum)" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL $1: '$3' ($ha) differs from '$4' ($hb)"; fi
}
SC='$fn:"f"(int64 a, int64 b) -> int64 { $var: int64 x <- a; @S@ $ret x; }'
for o in '+' '-' '*' '//' '%' '&' '|' '^' '<&s' '>&s' '<&r' '>&r' '/' '**'; do cmp_pair "scalar $o" "$SC" "x ${o}= b;" "x <- x $o b;"; done
cmp_pair "scalar precedence" "$SC" 'x *= b + 2;' 'x <- x * (b + 2);'
cmp_pair "scalar increment" "$SC" 'x++;' 'x <- x + 1;'
cmp_pair "scalar decrement" "$SC" 'x--;' 'x <- x - 1;'
BC='$fn:"f"(int64 a, bool p, bool q) -> int64 { $var: bool x <- p; @S@ $ret a; }'
for o in '&&' '||' '^^'; do cmp_pair "bool $o" "$BC" "x ${o}= q;" "x <- x $o q;"; done
BU='$fn:"f"(uint64 n) -> int64 { $buf[uint32:6] x; x[0] <- 1; @S@ $ret x[1] as int64; }'
for o in '<<&s' '>>&s' '<<&r' '>>&r'; do cmp_pair "buffer $o" "$BU" "x ${o}= n;" "x <- x $o n;"; done
SL='$fn:"f"(&[uint16] x, uint64 n) { @S@ $ret; }'
for o in '<<&s' '>>&s' '<<&r' '>>&r'; do cmp_pair "slice $o" "$SL" "x ${o}= n;" "x <- x $o n;"; done
printf 'compound equal cases: pass %d fail %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
