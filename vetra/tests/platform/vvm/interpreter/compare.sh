#!/bin/sh
# compare.sh : the native-versus-virtual-machine comparison used by the differential layers (sourced after lib.sh; POSIX sh + coreutils).
#   cmp_prog <label> <abs-src> [args-file] [stdin-file] [data-file] [skip-reason]
#       compiles <src> with $PRIMITIVE and runs it natively, then runs `vmtool exec` on the same source, each in its own fresh directory
#       (a data file is copied into both), under the same arguments (one per line in args-file, an empty line is an empty argument) and the same
#       standard input; passes when standard output, standard error, the exit status and the files left in the directory are identical.
#       A non-empty skip-reason skips the program (one SKIP line with the reason). Native programs that time out or die from a signal are
#       reported as failures, because the static skip list is the only place where programs may be excluded.
#   cmp_compile <label> <abs-src> [options...]
#       compiles with $PRIMITIVE and with `vmtool compile` in the directory of the source: exit status and diagnostics (stderr) must be
#       identical; when both accept, the container must verify.
# Environment: PRIMITIVE, VMTOOL, T_DIR (scratch); DIFF_NATIVE_TIMEOUT (5), DIFF_VM_TIMEOUT (300) seconds.
CMP_RUNS=0
CMP_SKIPPED=0

# cmp_dirs_equal <dir-a> <dir-b>: 0 when both hold the same files (ignoring prog) with the same contents.
cmp_dirs_equal() {
    ( cd "$1" && find . -type f ! -name prog | sort ) > "$T_DIR/fa"
    ( cd "$2" && find . -type f ! -name prog | sort ) > "$T_DIR/fb"
    cmp -s "$T_DIR/fa" "$T_DIR/fb" || return 1
    while read -r _f; do cmp -s "$1/$_f" "$2/$_f" || return 1; done < "$T_DIR/fa"
    return 0
}

cmp_prog() {
    _l=$1; _src=$2; _args=${3:-}; _in=${4:-/dev/null}; _dat=${5:-}; _why=${6:-}
    if [ -n "$_why" ]; then CMP_SKIPPED=$((CMP_SKIPPED + 1)); t_skip "$_l" "$_why"; return 0; fi
    CMP_RUNS=$((CMP_RUNS + 1))
    _n=$T_DIR/cmp.n; _v=$T_DIR/cmp.v
    rm -rf "$_n" "$_v"; mkdir -p "$_n" "$_v"
    if ! timeout 20 "$PRIMITIVE" "$_src" -o "$_n/prog" >"$T_DIR/cc.out" 2>"$T_DIR/cc.err" </dev/null; then
        t_fail "$_l" "the primitive compiler rejected the program: $(head -c 150 "$T_DIR/cc.err" | tr '\n' '|')"; return 0
    fi
    if [ -n "$_dat" ]; then cp "$_dat" "$_n/"; cp "$_dat" "$_v/"; fi
    set --
    if [ -n "$_args" ] && [ -f "$_args" ]; then while IFS= read -r _a; do set -- "$@" "$_a"; done < "$_args"; fi
    ( cd "$_n" && ulimit -v 1048576 && ulimit -f 262144 && exec timeout "${DIFF_NATIVE_TIMEOUT:-5}" ./prog "$@" ) <"$_in" >"$T_DIR/n.out" 2>"$T_DIR/n.err"
    _nrc=$?
    if [ "$_nrc" = 124 ]; then t_fail "$_l" "the native program ended with status $_nrc (timeout); it belongs on the skip list"; return 0; fi
    ( cd "$_v" && exec timeout "${DIFF_VM_TIMEOUT:-300}" "$VMTOOL" exec --argv0 ./prog "$_src" "$@" ) <"$_in" >"$T_DIR/v.out" 2>"$T_DIR/v.err"
    _vrc=$?
    if [ "$_nrc" != "$_vrc" ]; then t_fail "$_l" "exit status native $_nrc, machine $_vrc (machine stderr: $(head -c 120 "$T_DIR/v.err" | tr '\n' '|'))"; return 0; fi
    if ! cmp -s "$T_DIR/n.out" "$T_DIR/v.out"; then t_fail "$_l" "standard output differs ($(cmp "$T_DIR/n.out" "$T_DIR/v.out" 2>&1 | head -1 | sed 's/^cmp: //'))"; return 0; fi
    if ! cmp -s "$T_DIR/n.err" "$T_DIR/v.err"; then t_fail "$_l" "standard error differs (native: $(head -c 80 "$T_DIR/n.err" | tr '\n' '|') machine: $(head -c 80 "$T_DIR/v.err" | tr '\n' '|'))"; return 0; fi
    if ! cmp_dirs_equal "$_n" "$_v"; then t_fail "$_l" "the files the program left behind differ"; return 0; fi
    t_pass "$_l"
    return 0
}

cmp_compile() {
    _l=$1; _src=$2; shift 2
    _d=$(dirname "$_src"); _b=$(basename "$_src")
    CMP_RUNS=$((CMP_RUNS + 1))
    ( cd "$_d" && timeout 20 "$PRIMITIVE" "$_b" -o "$T_DIR/cp.exe" "$@" ) >/dev/null 2>"$T_DIR/cp.err" </dev/null; _nrc=$?
    ( cd "$_d" && timeout 20 "$VMTOOL" compile "$_b" -o "$T_DIR/cp.vmar" "$@" ) >/dev/null 2>"$T_DIR/vp.err" </dev/null; _vrc=$?
    rm -f "$T_DIR/cp.exe"
    if [ "$_nrc" != "$_vrc" ]; then t_fail "$_l" "compiler exit status $_nrc, bytecode compiler $_vrc ($(head -c 120 "$T_DIR/vp.err" | tr '\n' '|'))"; rm -f "$T_DIR/cp.vmar"; return 0; fi
    if ! cmp -s "$T_DIR/cp.err" "$T_DIR/vp.err"; then t_fail "$_l" "diagnostics differ (compiler: $(head -c 120 "$T_DIR/cp.err" | tr '\n' '|') bytecode compiler: $(head -c 120 "$T_DIR/vp.err" | tr '\n' '|'))"; rm -f "$T_DIR/cp.vmar"; return 0; fi
    if [ "$_nrc" = 0 ]; then
        "$VMTOOL" verify "$T_DIR/cp.vmar" >"$T_DIR/vv.out" 2>&1 </dev/null
        if [ "$(cat "$T_DIR/vv.out")" != ok ]; then t_fail "$_l" "the compiled container does not verify: $(head -c 150 "$T_DIR/vv.out")"; rm -f "$T_DIR/cp.vmar"; return 0; fi
    fi
    rm -f "$T_DIR/cp.vmar"
    t_pass "$_l"
    return 0
}
