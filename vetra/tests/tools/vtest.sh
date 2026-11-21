#!/bin/sh
# vtest.sh : generic module test harness (POSIX sh + coreutils). Format and environment: see vtest.lib.
#
# Usage: sh vtest.sh SUITE [case ...]      run the cases of SUITE (default: every case that has an expect file, in name order)
#        sh vtest.sh --selftest            prove that a wrong expectation, a nondeterministic unit, a bad exit status and a unit that
#                                          leaves files all fail, and that a correct case passes
# Exit status: 0 every case passed on every configured path and at least one path ran; 1 a failure, no path, or no case; 2 usage.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/vtest.lib"

selftest() {
    T=$(mktemp -d "${TMPDIR:-/tmp}/vtestself.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    S=$T/suite; mkdir -p "$S"
    # fake language: units are shell scripts; path A copies the unit and marks it executable, path B runs it with sh
    printf '%s\n' 'cp "$1" "$2" && chmod +x "$2"' > "$T/build.sh"
    printf '%s\n' 'exec sh "$@"' > "$T/interp.sh"
    printf '#!/bin/sh\necho hello\n' > "$S/good.vtra";            printf 'hello\n' > "$S/good.expect"
    printf '#!/bin/sh\necho hello\n' > "$S/wrong.vtra";           printf 'goodbye\n' > "$S/wrong.expect"
    printf '#!/bin/sh\nexit 3\n' > "$S/status.vtra";              : > "$S/status.expect"; printf '3\n' > "$S/status.rc"
    printf '#!/bin/sh\nexit 3\n' > "$S/badstatus.vtra";           : > "$S/badstatus.expect"
    printf '#!/bin/sh\necho $$\n' > "$S/random.vtra"; : > "$S/random.expect"
    printf '#!/bin/sh\necho x\n' > "$S/pieces-a.txt"; printf 'echo y\n' > "$S/pieces-b.txt"
    printf 'pieces-a.txt\npieces-b.txt\n' > "$S/joined.parts"; printf 'x\ny\n' > "$S/joined.expect"
    printf '#!/bin/sh\necho z\n' > "$S/args.vtra"; printf 'z\n' > "$S/args.expect"
    rc=0
    run() { VTEST_PATH_A="sh $T/build.sh" VTEST_PATH_B="sh $T/interp.sh" sh "$HERE/vtest.sh" "$S" "$@" > "$T/out" 2>&1; return $?; }
    for c in good status joined args; do run "$c" || { echo "selftest: $c should pass"; cat "$T/out"; rc=1; }; done
    for c in wrong badstatus random; do run "$c" && { echo "selftest: $c should fail"; rc=1; }; done
    printf '#!/bin/sh\ntouch leftover-in-suite.txt 2>/dev/null; echo ok\n' > "$S/leaves.vtra"; printf 'ok\n' > "$S/leaves.expect"
    # a unit that writes into the suite folder through an absolute path
    printf '#!/bin/sh\necho ok > %s/stray.txt\necho ok\n' "$S" > "$S/leaves.vtra"
    run leaves && { echo "selftest: leaves should fail"; rc=1; }
    rm -f "$S/stray.txt"
    VTEST_PATH_A= VTEST_PATH_B= sh "$HERE/vtest.sh" "$S" good > "$T/out" 2>&1 && { echo "selftest: no path configured should fail"; rc=1; }
    VTEST_PATH_A="sh $T/build.sh" VTEST_PATH_B= sh "$HERE/vtest.sh" "$S" good > "$T/out" 2>&1 || { echo "selftest: path A alone should pass"; rc=1; }
    grep -q 'SKIP(path-b)' "$T/out" || { echo "selftest: skipped path not reported"; rc=1; }
    [ "$rc" -eq 0 ] && echo "selftest: ok"
    return $rc
}

[ "$#" -ge 1 ] || { echo "usage: vtest.sh SUITE [case ...] | --selftest" >&2; exit 2; }
if [ "$1" = "--selftest" ]; then selftest; exit $?; fi
SUITE=$1; shift
[ -d "$SUITE" ] || { echo "vtest.sh: no such suite: $SUITE" >&2; exit 2; }
SUITE=$(cd "$SUITE" && pwd)
VT_W=$(mktemp -d "${TMPDIR:-/tmp}/vtest.XXXXXX") || exit 99
trap 'rm -rf "$VT_W"' EXIT
trap 'exit 130' INT TERM
VT_ROOT=$VT_W; VT_W=$VT_ROOT/w
if [ "$#" -gt 0 ]; then CASES=$*; elif [ -n "${VTEST_NESTED:-}" ]; then
    # nested suites: every case below the suite folder, except the folders that hold a run.sh of their own (separate suites)
    CASES=$(cd "$SUITE" && { find . -mindepth 2 -name run.sh | sed 's|^\./||; s|/run\.sh$||; s|^|P |'; find . -name '*.expect' | sed 's|^\./||; s|\.expect$||; s|^|C |'; } | awk '$1 == "P" { p[++n] = $2 "/"; next } { skip = 0; for (i = 1; i <= n; i++) if (index($2, p[i]) == 1) skip = 1; if (!skip) print $2 }' | LC_ALL=C sort)
else CASES=$(cd "$SUITE" && ls | sed -n "s/\.expect$//p" | sort); fi
[ -n "$CASES" ] || { echo "vtest: no cases"; exit 1; }
for c in $CASES; do vt_case "$SUITE" "$c"; done
[ -n "${VTEST_PATH_A:-}" ] || vt_skip "(path-a)"
[ -n "${VTEST_PATH_B:-}" ] || vt_skip "(path-b)"
if [ "$VT_RAN" -eq 0 ]; then echo "FAIL: no execution path is configured"; VT_FAIL=$((VT_FAIL + 1)); fi
echo "vtest: $VT_PASS passed, $VT_FAIL failed, $VT_SKIP skipped"
[ "$VT_FAIL" -eq 0 ]
