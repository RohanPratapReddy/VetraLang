#!/bin/sh
# tests/platform/vdk/compiler/ladder/memory_front/run.sh : unit tests of the parsing and attribution parts of language level 1b (memory_expressions,
# memory_statements, memory_declarations and the hooks of the existing parsers). A test main from units/NAME.vtra is appended to the amalgamated
# parts of the front end (a subset of order.txt without the back end), compiled by the primitive compiler and run; its standard output must equal
# units/NAME.out byte for byte. The expected text is derived by hand from the node table of LADDER_INTERFACES_B.md and the typing rules of the
# semantics, never by running the code under test.
# Usage: sh run.sh      Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory), UNITS (unit directory)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
SRC=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
. "$HERE/../../core/partlib.sh"
t_init ladder_memory_front
PARTS="state strings syscalls hashing messages diagnostics regions levels tokens token_extensions suffix_families lexer lexer_extensions units_loader token_dump token_cursor nodes symbols sized_integers types attribution intrinsics constants_evaluator memory_types aggregate_types sum_types memory_conversions aggregate_conversions sum_conversions overload_sets prescan expression_parser expression_extensions operator_family memory_expressions aggregate_expressions sum_expressions method_calls statement_parser statement_extensions memory_statements aggregate_statements match_patterns declaration_parser declaration_extensions memory_declarations aggregate_declarations sum_declarations intrinsic_expressions float_types"
UNITS=${UNITS:-$HERE/units}
for f in "$UNITS"/*.vtra; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .vtra)
    d=$T_DIR/parts.$n
    rm -rf "$d"; mkdir -p "$d"
    for p in $PARTS; do cp "$(part_file "$SRC" "$p")" "$d/" || { t_fail "units/$n" "missing part $p"; continue 2; }; done
    cp "$SRC/constants.tbl" "$d/"
    for p in $PARTS; do echo "$p"; done > "$d/order.txt"
    sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$d" --out "$d/unit.vtra" > "$d/amalgam.log" 2>&1 || { t_fail "units/$n" "amalgam: $(head -c 300 "$d/amalgam.log" | tr '\n' '|')"; continue; }
    cp "$d/unit.vtra" "$T_DIR/u_$n.vtra"
    awk -f "$ROOT/platform/vdk/tools/subst_consts.awk" -v table="$SRC/constants.tbl" "$HERE/../../aggregate/types/probes/forward_stubs_front.vtra" >> "$T_DIR/u_$n.vtra" || { t_fail "units/$n" "constants (stubs)"; continue; }
    awk -f "$ROOT/platform/vdk/tools/subst_consts.awk" -v table="$SRC/constants.tbl" "$f" >> "$T_DIR/u_$n.vtra" || { t_fail "units/$n" "constants"; continue; }
    if ! "$PRIMITIVE" "$T_DIR/u_$n.vtra" -o "$T_DIR/u_$n" --arena-mb 48 > "$T_DIR/u.build" 2>&1; then t_fail "units/$n" "the primitive compiler rejected the unit: $(head -c 300 "$T_DIR/u.build")"; continue; fi
    ( cd "$T_DIR" && env -i timeout 60 "./u_$n" ) > "$T_DIR/u.out" 2> "$T_DIR/u.err" < /dev/null
    if cmp -s "$T_DIR/u.out" "$UNITS/$n.out"; then t_pass "units/$n"; else t_fail "units/$n" "output differs: $(diff "$T_DIR/u.out" "$UNITS/$n.out" | head -n 6 | tr '\n' '|')"; fi
done
t_summary
