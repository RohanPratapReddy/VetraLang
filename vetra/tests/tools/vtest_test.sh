#!/bin/sh
# vtest_test.sh : the module test harness proves itself (vtest.sh --selftest) and is checked from outside: a wrong expectation, a
# wrong exit status, a nondeterministic unit, a unit that leaves files, an unbuildable unit and a missing path all make it fail.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init vtest
t_exec sh "$TOOLS/vtest.sh" --selftest
t_assert_rc selftest 0
t_assert_out_re selftest_line '^selftest: ok$'
S=$T_DIR/suite; mkdir -p "$S"
printf 'cp "$1" "$2" && chmod +x "$2"\n' > "$T_DIR/build.sh"; printf 'exec sh "$@"\n' > "$T_DIR/interp.sh"
export VTEST_PATH_A="sh $T_DIR/build.sh" VTEST_PATH_B="sh $T_DIR/interp.sh"
printf '#!/bin/sh\nprintf "%%s\\n" one two\n' > "$S/lines.vtra"; printf 'one\ntwo\n' > "$S/lines.expect"
t_exec sh "$TOOLS/vtest.sh" "$S"; t_assert_rc correct_case_passes 0
t_assert_out_re summary_counts '^vtest: 1 passed, 0 failed, 0 skipped$'
printf 'one\nTWO\n' > "$S/lines.expect"; t_exec sh "$TOOLS/vtest.sh" "$S"; t_assert_rc wrong_expectation_fails 1
t_assert_out_re wrong_expectation_named '^FAIL lines: .*stdout differs'
printf 'one\ntwo\n' > "$S/lines.expect"; printf '4\n' > "$S/lines.rc"; t_exec sh "$TOOLS/vtest.sh" "$S"; t_assert_rc wrong_status_fails 1
t_assert_out_re wrong_status_named 'exit 0, want 4'
rm "$S/lines.rc"
printf '#!/bin/sh\necho $$\n' > "$S/pid.vtra"; : > "$S/pid.expect"; t_exec sh "$TOOLS/vtest.sh" "$S" pid; t_assert_rc nondeterministic_fails 1
t_assert_out_re nondeterministic_named 'not deterministic'
printf '#!/bin/sh\necho hi\n' > "$S/hi.vtra"; printf 'hi\n' > "$S/hi.expect"
printf '#!/bin/sh\necho hi\n' > "$S/hi.vtra"
printf 'printf "#!/bin/sh\\necho hi\\n# built by %%s\\n" "$$" > "$2" && chmod +x "$2"\n' > "$T_DIR/buildpid.sh"
export VTEST_PATH_A="sh $T_DIR/buildpid.sh" VTEST_PATH_B=; t_exec sh "$TOOLS/vtest.sh" "$S" hi; t_assert_rc build_nondeterminism_fails 1
t_assert_out_re build_nondeterminism_named 'builds differ'
export VTEST_PATH_A="sh -c false" VTEST_PATH_B="sh $T_DIR/interp.sh"; t_exec sh "$TOOLS/vtest.sh" "$S" hi; t_assert_rc build_failure_fails 1
t_assert_out_re build_failure_named 'build failed'
export VTEST_PATH_A= VTEST_PATH_B=; t_exec sh "$TOOLS/vtest.sh" "$S" hi; t_assert_rc no_path_fails 1
export VTEST_PATH_A="sh $T_DIR/build.sh" VTEST_PATH_B=
t_exec sh "$TOOLS/vtest.sh" "$S" hi; t_assert_rc one_path_enough 0
t_assert_out_re skipped_path_listed '^SKIP\(path-b\)$'
printf '#!/bin/sh\ntouch "%s/droppings"\necho hi\n' "$S" > "$S/hi.vtra"; t_exec sh "$TOOLS/vtest.sh" "$S" hi; t_assert_rc leftover_file_fails 1
t_assert_out_re leftover_named 'left files'
rm -f "$S/droppings"
t_exec sh "$TOOLS/vtest.sh" "$T_DIR/nonexistent"; t_assert_rc missing_suite_usage 2
mkdir "$T_DIR/emptysuite"; t_exec sh "$TOOLS/vtest.sh" "$T_DIR/emptysuite"; t_assert_rc no_cases_fails 1
t_summary
