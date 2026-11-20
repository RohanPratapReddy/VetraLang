#!/bin/sh
# tests/bootstrap_compiler/frontend/selftest.sh : proves that the front-end layer can fail. It builds the check-only compiler once, then runs
# run.sh (QUICK, no fuzz) with wrapper candidates around it that each break one thing, and with corrupted goldens. Each broken run must exit
# non-zero and print the matching failure text; the faithful candidate must pass. POSIX sh + coreutils + awk only.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init frontend-selftest
export QUICK=1 FUZZ_ITER=0

# the faithful candidate, built by a first run
CANDIDATE_OUT=$T_DIR/good sh "$HERE/run.sh" > "$T_DIR/good.log" 2>&1
[ -x "$T_DIR/good" ] || { t_fail build "the check-only compiler was not built: $(tail -n 3 "$T_DIR/good.log" | tr '\n' '|')"; t_summary; exit 1; }
if grep -q '^FAIL' "$T_DIR/good.log"; then t_fail faithful "the faithful candidate fails: $(grep '^FAIL' "$T_DIR/good.log" | head -n 2 | tr '\n' '|')"; else t_pass faithful; fi

# wrapper NAME SCRIPT : a candidate that runs the faithful one and post-processes its result with the shell text SCRIPT ($rc, $err are set)
mkwrap() {
    cat > "$T_DIR/wrap_$1" <<WEOF
#!/bin/sh
err=\$("$T_DIR/good" "\$@" 2>&1 >/dev/null); rc=\$?
$2
WEOF
    chmod +x "$T_DIR/wrap_$1"
}
expect_fail() { # NAME WRAPPER-OR-ENV PATTERN
    case $2 in
        wrap) run_env="CANDIDATE=$T_DIR/wrap_$1" ;;
        *) run_env=$2 ;;
    esac
    env $run_env sh "$HERE/run.sh" > "$T_DIR/broken.log" 2>&1; brc=$?
    if [ "$brc" = 0 ]; then t_fail "$1" "run.sh passed although the candidate was broken"
    elif ! grep -q -- "$3" "$T_DIR/broken.log"; then t_fail "$1" "run.sh failed but not with /$3/: $(grep '^FAIL' "$T_DIR/broken.log" | head -n 1)"
    else t_pass "$1"; fi
}

mkwrap tag 'if [ $rc = 1 ]; then printf "%s\n" "$err" | sed "s/ERR_BOOT_001/ERR_BOOT_004/" >&2; fi; exit $rc'
expect_fail tag wrap 'candidate .\[ERR_BOOT_004'
mkwrap line 'if [ $rc = 1 ]; then printf "%s\n" "$err" | sed "s/:\([0-9][0-9]*\))\$/:9\1)/" >&2; fi; exit $rc'
expect_fail line wrap 'candidate .\[ERR_BOOT'
mkwrap message 'if [ $rc = 1 ]; then printf "%s\n" "$err" | sed "s/unknown name/unknown nam/; s/expected /expectd /" >&2; fi; exit $rc'
expect_fail message wrap 'candidate .\[ERR_BOOT'
mkwrap accept 'exit 0'
expect_fail accept wrap 'exit status candidate 0, reference 1'
mkwrap reject 'echo "[ERR_BOOT_001] unknown name (x.vtra:1)" >&2; exit 1'
expect_fail reject wrap 'exit status candidate 1, reference 0'
mkwrap noisy 'if [ $rc = 0 ]; then echo noise; fi; exit $rc'
expect_fail noisy wrap 'candidate wrote to stdout'
mkwrap twolines 'if [ $rc = 1 ]; then printf "%s\n%s\n" "$err" "$err" >&2; fi; exit $rc'
expect_fail twolines wrap 'not one line'

# corrupted goldens: a case whose golden disagrees with the oracle, a unit whose expected output is wrong
mkdir -p "$T_DIR/cases" "$T_DIR/units"
cp "$HERE"/cases/names_struct_then_buf.vtra "$HERE"/cases/names_struct_then_buf.expect "$T_DIR/cases/"
echo '[ERR_BOOT_001] name is already declared (names_struct_then_buf.vtra:9)' > "$T_DIR/cases/names_struct_then_buf.expect"
expect_fail golden-line "CANDIDATE=$T_DIR/good FRONTEND_CASES=$T_DIR/cases" 'cases/names_struct_then_buf'
cp "$HERE"/units/symbol_tables.vtra "$T_DIR/units/"
sed 's/^ok 3000 names found.*/ok 2999 names found/' "$HERE/units/symbol_tables.out" > "$T_DIR/units/symbol_tables.out"
expect_fail golden-unit "CANDIDATE=$T_DIR/good FRONTEND_CASES=$T_DIR/none FRONTEND_UNITS=$T_DIR/units" 'units/symbol_tables'

t_summary
