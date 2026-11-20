#!/bin/sh
# tests/platform/vdk/compiler/ladder_sum_front/run.sh : unit tests of the parsing and attribution parts of language level 2 (sum_expressions, method_calls,
# match_patterns, sum_declarations and the hooks of the existing parsers). The test main dump/tree_dump.vtra is appended to the amalgam of every part
# of the compiler, compiled by the primitive compiler and run once per case: it prints the payload enums with their variants, the structs, the enums,
# the statics with the leaf records of their initializers and every function as a tree. The expected text is derived by hand from the node table of
# LADDER_INTERFACES_D.md section 6.4 and the rules of the semantics, never by running the code under test.
# Usage: sh run.sh      Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory), CASES (case directory)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
SRC=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
CASES=${CASES:-$HERE/cases}
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init ladder_sum_front
d=$T_DIR/parts
rm -rf "$d"; mkdir -p "$d"
cp "$SRC"/*.vtra "$SRC/order.txt" "$SRC/constants.tbl" "$d/" 2>/dev/null
sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$d" --out "$d/unit.vtra" --entry none --arena-mb 48 > "$d/amalgam.log" 2>&1 \
    || { t_fail build "amalgam: $(head -c 300 "$d/amalgam.log" | tr '\n' '|')"; t_summary; exit 1; }
cp "$d/unit.vtra" "$T_DIR/dump.vtra"
awk -f "$ROOT/platform/vdk/tools/subst_consts.awk" -v table="$SRC/constants.tbl" "$HERE/dump/tree_dump.vtra" >> "$T_DIR/dump.vtra" \
    || { t_fail build "constants of the dump program"; t_summary; exit 1; }
"$PRIMITIVE" "$T_DIR/dump.vtra" -o "$T_DIR/dump" --arena-mb 48 > "$T_DIR/build.out" 2>&1 \
    || { t_fail build "the primitive compiler rejected the unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
for f in "$CASES"/*.vtra; do
    [ -f "$f" ] || continue
    base=${f%.vtra}
    n=$(basename "$base")
    fl=
    [ -f "$base.flags" ] && fl=$(cat "$base.flags")
    case " $fl " in *" --lang "*) ;; *) fl="--lang 2 $fl" ;; esac
    # shellcheck disable=SC2086
    ( cd "$CASES" && env -i timeout 20 "$T_DIR/dump" "$n.vtra" $fl > "$T_DIR/c.out" 2> "$T_DIR/c.err" < /dev/null ); rc=$?
    if [ -f "$base.rej" ]; then
        IFS='	' read -r tag file line msg < "$base.rej"
        [ "$file" = "-" ] && file=$n.vtra
        want="[$tag] $msg ($file:$line)"
        [ "$rc" = 1 ] || { t_fail "cases/$n" "rejection expected, exit $rc"; continue; }
        [ "$(cat "$T_DIR/c.err")" = "$want" ] && t_pass "cases/$n" || t_fail "cases/$n" "diagnostic '$(head -c 200 "$T_DIR/c.err")', want '$want'"
        continue
    fi
    [ "$rc" = 0 ] || { t_fail "cases/$n" "exit $rc: $(head -c 200 "$T_DIR/c.err" | tr '\n' '|')"; continue; }
    if cmp -s "$T_DIR/c.out" "$base.tree"; then t_pass "cases/$n"; else t_fail "cases/$n" "tree differs: $(diff "$T_DIR/c.out" "$base.tree" | head -n 6 | tr '\n' '|')"; fi
done
t_summary
