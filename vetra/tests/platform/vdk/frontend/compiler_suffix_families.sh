#!/bin/sh
# compiler_suffix_families.sh BOOT_COMPILER : the suffix families in the lexers of the compiler levels. For EVERY spelling of lexer/suffix.table (the closed table of the front end): the literal `3<spelling>`
# is read as a typed suffix (no family refusal and no malformed literal; a later type rule such as narrowing may still apply) when the spelling is one of the ten typed integer suffixes (u8 I8 u16 I16 u32 I32 u64 I64 usize Isize) and is otherwise the named refusal `suffix family not supported by
# this compiler level`; the literal `1.5<spelling>` (a fractional body) is refused (same message, or the float suffix rules for f32 and f64); look-alikes that are NOT in the table (wrong case,
# wrong width, unknown words) stay `malformed integer literal`. The expectation is computed from the table here, never from a run of the compiler.
BC=$1
HERE=$(cd "$(dirname "$0")" && pwd)
TAB=$HERE/../../../../platform/vdk/frontend/lexer/suffix.table
T=$(mktemp -d "${TMPDIR:-/tmp}/cmpsfx.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
M="suffix family not supported by this compiler level"
try() { printf '$lang: 1;\n$fn:"main"() -> int64 { $ret %s; }\n' "$1" > "$T/s.vtra"; "$BC" "$T/s.vtra" -o "$T/s.out" 2>&1 | head -n 1 | sed 's/^\[ERR_BOOT_001\] //; s/ (.*$//'; }
bad=0; n=0; okc=0; refc=0
for sp in $(awk -F'|' '!/^#/ && NF > 1 {print $1}' "$TAB"); do
    n=$((n+1))
    got=$(try "3$sp")
    case $sp in
        u8|I8|u16|I16|u32|I32|u64|I64|usize|Isize) case $got in "$M"|"malformed integer literal") echo "FAIL 3$sp: want a typed suffix, got '$got'"; bad=$((bad+1));; *) okc=$((okc+1));; esac;;
        *) [ "$got" = "$M" ] && refc=$((refc+1)) || { echo "FAIL 3$sp: want '$M', got '$got'"; bad=$((bad+1)); };;
    esac
done
echo "compiler suffix families: $n spellings of the table, accepted typed suffixes $okc, family refusals $refc, failures $bad"
fb=0; fn=0
for sp in Km ms us KiB KB Hr Min Cel Fah deg rad J W Pa Hz b B c S f u I i j f8e4m3 f16e5m10 f32 f64 B0_5 B4 Mmts; do
    fn=$((fn+1)); got=$(try "1.5$sp")
    case $got in "$M"|"malformed integer literal"|"malformed floating-point literal") ;; *) echo "FAIL 1.5$sp: got '$got'"; fb=$((fb+1));; esac
done
echo "compiler suffix families, fractional bodies: $fn cases, failures $fb"
nb=0; nn=0
for sp in U8 u7 u8u8 kB Kb KIB MS Mst ms2 Kq Zork f8e5m4 f16e5m11 Mat Vec Tn Iden e3 x _u8 u_8 uu b2 Bx; do
    nn=$((nn+1))
    got=$(try "3$sp")
    [ "$got" = "malformed integer literal" ] || { echo "FAIL 3$sp: want 'malformed integer literal', got '$got'"; nb=$((nb+1)); }
done
echo "compiler suffix families, spellings outside the table: $nn cases, failures $nb"
[ $((bad+fb+nb)) -eq 0 ]
