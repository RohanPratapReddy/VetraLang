#!/bin/sh
# run.sh : small checks of the `vetra` executable (cli/src): version, help, vbf verify and inspect, usage errors (exit 2), JSON shape, make subset.
# Added: bindings of build, run, test, pkg (incl. facades), debug, checkpoint and vvm (usage rules, stubs).
# Environment: BOOT_COMPILER (a ready compiler, skips the build), ARENA_MB. Exit 0 when every case passes.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/clisuite.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
sh "$HERE/build_cli.sh" "$RUN/vetra" || { echo "run.sh: cli build failed"; exit 1; }
FX=$HERE/fixtures
FAIL=0
# t NAME EXPECTED_EXIT PATTERN ARGS... : the exit status must match and standard output plus standard error must contain the pattern (grep -E)
t() {
    name=$1; want=$2; pat=$3; shift 3
    out=$("$RUN/vetra" "$@" 2>&1); rc=$?
    if [ "$rc" -eq "$want" ] && printf '%s\n' "$out" | grep -Eq -- "$pat"; then echo "ok   $name"; else echo "FAIL $name (exit $rc, want $want)"; printf '%s\n' "$out" | head -5; FAIL=1; fi
}
t version 0 '^vetra [0-9.]+ \(' version
t version_flag 0 '^vetra ' -V
t version_json 0 '^\{"kind":"result","command":"version","name":"vetra"' --json version
t help_top 0 'commands:' help
t help_vbf 0 'inspect +print structure' help vbf
t help_flag 0 'usage: vetra vbf verify' vbf verify --help
t vbf_verify_ok 0 'ok: true' vbf verify "$FX/sample.vbf"
t vbf_verify_json 0 '"level":"canonical","bytes":[0-9]+,"ok":true' --json vbf verify --level=canonical "$FX/sample.vbf"
t vbf_verify_bad 1 'ERR_INTERP_BYTECODE_VERIFY' vbf verify "$FX/truncated.vbf"
t vbf_bad_magic 2 'E9262 ERR_CLI_EXEC_BINARY_INVALID' vbf verify "$FX/not_vbf.bin"
t vbf_inspect_unbuilt 1 'ERR_CLI_NOT_IMPLEMENTED' vbf inspect "$FX/sample.vbf"
t vbf_unreadable 1 'ERR_CLI_INPUT_UNREADABLE' vbf inspect "$FX/missing.vbf"
t usage_missing_arg 2 'E9230 ERR_CLI_BAD_FLAG.*missing argument' vbf inspect
t usage_unknown_flag 2 'unknown flag --sectoins' vbf inspect --sectoins "$FX/sample.vbf"
t usage_suggest_flag 2 "did you mean 'sections'" vbf inspect --sectoins "$FX/sample.vbf"
t usage_unknown_cmd 2 "did you mean 'help'" hlep
t usage_unknown_sub 2 "did you mean 'verify'" vbf verfy x
t usage_dup_flag 2 'given twice' vbf verify --level safe --level hash "$FX/sample.vbf"
t usage_bad_enum 2 'expects one of hash\|safe\|canonical' vbf verify --level=bogus "$FX/sample.vbf"
t usage_bad_number 2 'unsigned decimal' -j abc version
t usage_json 2 '^\{"kind":"diagnostic","code":"E9230","name":"ERR_CLI_BAD_FLAG"' --json --bogus version
t short_bundle 0 '^vetra ' -vvq version
t double_dash 0 '^vetra ' version -- --not-a-flag x
t keys_rule 2 'needs --fingerprint' keys trust k --purpose seal-sign --yes
t seal_unreadable 66 'ERR_CLI_CONTAINER_UNREADABLE' seal verify "$FX/missing.vseal"
t make_order 0 'step: build/a' make -f "$FX/sample.vtramk" -n
t make_json 0 '"depends":\["build/a","build/b"\]' make -f "$FX/sample.vtramk" --dump-dag=json
t make_cycle 1 'E9235 ERR_CLI_DEPENDS_CYCLE' make -f "$FX/cycle.vtramk"
t make_ext 3 'ERR_CLI_BUILD_FILE_MISSING' make -f "$FX/sample.vbf"
t pkg_not_built 1 "ERR_CLI_NOT_IMPLEMENTED" pkg tree
t pkg_facades_flags 1 "pkg facades: not implemented" pkg facades --check --path src
t new_bad_name 2 "ERR_CLI_PACKAGE_NAME_INVALID" new Bad_Name
t pkg_add_rev_needs_git 2 "need --git" pkg add x --rev abc
t run_qos_sum 2 "ERR_CLI_TC_QOS_INVALID" run --tc-qos 50:25:15 x
t run_clones_range 2 "out of range 1..1024" run --clones 2000 x
t vvm_sha256_stub 1 "ERR_CLI_NOT_IMPLEMENTED" vvm sha256 x
t dur_ok 1 'ERR_CLI_NOT_IMPLEMENTED' run --timeout 5m x
t dur_bad_unit 2 'expects a duration' run --timeout 5x x
t size_ok 1 'ERR_CLI_NOT_IMPLEMENTED' run --vmem-limit 4G x
t size_bad 2 'expects a size' run --vmem-limit G4 x
t test_seed_rule 2 "--seed needs --shuffle" test --seed 3
t debug_modes 2 "debug takes one of" debug --replay a --core b
t prune_rule 2 "exactly one of --expired-only and --id" checkpoint prune
t load_from_stub 1 "ERR_CLI_NOT_IMPLEMENTED" load_from checkpoint c1
t fmt_rule 2 "exclude each other" fmt --check --write
t help_pkg_facades 0 "to-pk" help pkg facades
sh "$HERE/rules.sh" "$RUN/vetra" || FAIL=1
exit $FAIL
