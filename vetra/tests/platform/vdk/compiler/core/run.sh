#!/bin/sh
# tests/platform/vdk/compiler/core/run.sh : layer "core" = unit tests of the core parts of the bootstrap compiler (state, strings,
# syscalls, hashing, messages, diagnostics, regions). Format and oracles: docs/.vetra/tests/platform/vdk/compiler/core/FORMAT.md.
# Environment: PRIMITIVE (release primitive compiler, built when unset), TMPDIR, PARTS_DIR (part directory under test, default the
# repository's), CORE_STRACE=0 (skip the EINTR injection checks), CORE_MIN (minimum number of checks, default 300).
# Output: one "FAIL core/<name>: <detail>" line per failed check; last line "core: N passed, M failed, K skipped".
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
t_init core
PARTS=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
. "$HERE/partlib.sh"
MSG_EXTRA=$PARTS/foundation/reporting/messages_extra.table; [ -f "$MSG_EXTRA" ] || MSG_EXTRA=$PARTS/messages_extra.table
CORE_PARTS=state,strings,syscalls,hashing,messages,diagnostics,regions
MIN=${CORE_MIN:-300}
t_primitive || { echo "FAIL core/primitive: the primitive compiler is not available"; exit 1; }
B=$T_DIR/bin; D=$T_DIR/data; W=$T_DIR/work
mkdir -p "$B" "$D" "$W"

# ---- helpers ---------------------------------------------------------------------------------------------------------------
# runp STDIN STDOUT STDERR cmd...   run with redirections (a 60 second limit); status in RC
runp() { _i=$1; _o=$2; _e=$3; shift 3; timeout 60 "$@" <"$_i" >"$_o" 2>"$_e"; RC=$?; }
# lines NAME GOT WANT   compare two files line by line: one check per expected line
lines() {
    _r=$(awk -v name="$1" 'FNR == NR { want[FNR] = $0; nw = FNR; next } { got[FNR] = $0; ng = FNR }
        END { n = (nw > ng) ? nw : ng; p = 0; f = 0
              for (i = 1; i <= n; i++) {
                  if (i <= nw && i <= ng && want[i] == got[i]) p++
                  else { f++; if (f <= 3) printf "D\t%d\t%s\t%s\n", i, (i <= ng ? got[i] : "<missing>"), (i <= nw ? want[i] : "<missing>") }
              }
              printf "T\t%d\t%d\n", p, f }' "$3" "$2")
    _fails=0
    echo "$_r" | while IFS='	' read -r k a b c; do
        case $k in D) echo "FAIL core/$1: line $a: got '$b' want '$c'" ;; esac
    done
    _p=$(echo "$_r" | awk -F'\t' '$1 == "T" { print $2 }'); _f=$(echo "$_r" | awk -F'\t' '$1 == "T" { print $3 }')
    T_PASS=$((T_PASS + _p)); T_FAIL=$((T_FAIL + _f))
}
# unit NAME PARTS MAINFILE...   assemble the parts (and their requirements) with mkunit.sh and compile with the primitive compiler
unit() {
    _n=$1; _p=$2; shift 2
    if ! PARTS_DIR=$PARTS sh "$HERE/mkunit.sh" -q -o "$B/$_n.vtra" -p "$_p" "$HERE/cases/helpers.vtra" "$@" 2>"$B/$_n.log"; then
        t_fail "build.$_n" "mkunit failed: $(head -c 300 "$B/$_n.log" | tr '\n' '|')"; return 1
    fi
    if ! "$PRIMITIVE" "$B/$_n.vtra" -o "$B/$_n" --arena-mb 48 2>>"$B/$_n.log"; then
        t_fail "build.$_n" "primitive compiler failed: $(head -c 300 "$B/$_n.log" | tr '\n' '|')"; return 1
    fi
    t_pass "build.$_n"
}
# batch PROG OP NAME   run a batch operation on $D/OP.in and compare with $D/OP.want line by line (NAME names the checks)
batch() {
    runp /dev/null "$W/$3.got" "$W/$3.err" "$B/$1" "$2" "$D/$2.in"
    if [ "$RC" != 0 ] || [ -s "$W/$3.err" ]; then t_fail "$3.run" "status $RC stderr '$(head -c 200 "$W/$3.err")'"; return; fi
    lines "$3" "$W/$3.got" "$D/$2.want"
}
# expect_err NAME FILE EXPECTED_RC EXPECTED_STDERR_TEXT   (stderr compared byte for byte, the text gets a final line feed)
expect_err() {
    printf '%s\n' "$4" > "$W/want.err"
    if [ "$RC" != "$3" ]; then t_fail "$1.rc" "status $RC, want $3 (stderr '$(head -c 200 "$2")')"; else t_pass "$1.rc"; fi
    if cmp -s "$2" "$W/want.err"; then t_pass "$1.stderr"; else t_fail "$1.stderr" "got '$(head -c 300 "$2")' want '$4'"; fi
}
roundup() { awk -v v="$1" 'BEGIN { printf "%d", int((v + 4095) / 4096) * 4096 }'; }

# ---- oracle data -----------------------------------------------------------------------------------------------------------
if ! awk -f "$HERE/oracle/oracle.awk" -f "$HERE/oracle/gen.awk" -v dir="$D"; then echo "FAIL core/oracle: data generation failed"; exit 1; fi

# ---- build the test programs -----------------------------------------------------------------------------------------------
unit strings state,syscalls "$HERE/cases/strings_main.vtra" || exit 1
unit hashing state,hashing,syscalls "$HERE/cases/hashing_main.vtra" || exit 1
unit syscalls state,syscalls "$HERE/cases/syscalls_main.vtra" || exit 1
unit regions state,regions "$HERE/cases/regions_main.vtra" || exit 1
unit diagnostics state,diagnostics "$HERE/cases/diagnostics_main.vtra" || exit 1
unit allcore "$CORE_PARTS" "$HERE/cases/strings_main.vtra" || exit 1
. "$HERE/sections.sh"
section_build_and_budget
section_strings
section_hashing
section_syscalls
section_regions
section_diagnostics
section_determinism

# ---- the harness itself ----------------------------------------------------------------------------------------------------
total=$((T_PASS + T_FAIL))
if [ "$total" -lt "$MIN" ]; then t_fail "check_count" "only $total checks ran, at least $MIN are required"; fi
t_summary
