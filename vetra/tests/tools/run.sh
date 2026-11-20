#!/bin/sh
# run.sh : the test runner of the document tools (POSIX sh + coreutils + awk).
# Usage: sh run.sh [test ...]      (default: every *_test.sh in this folder, in name order, then the harness self-check and the mutation check)
# 1. every test script runs and must exit 0;
# 2. the harness self-check: vtest.sh --selftest proves that wrong expectations fail;
# 3. the mutation check: each tool is copied, one line is altered, and the test script of that tool must then FAIL (a test that cannot
#    fail proves nothing). Mutation runs skip the slow checks against the real documents (T_QUICK=1).
# 4. the integration check: while the trace folder holds no map, cover.sh in expected-failing mode must report every document uncovered.
# Environment: TMPDIR, AWK (the awk under test, default awk). Exit 0 only when everything passed and every mutant was caught.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
export LC_ALL=C
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
mkdir -p "$TMPDIR" || exit 99
RUN=$(mktemp -d "$TMPDIR/tools-run.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
export TMPDIR="$RUN"
rc=0; ran=0
if [ "$#" -gt 0 ]; then TESTS=$*; else TESTS=$(cd "$HERE" && ls | sed -n 's/_test\.sh$//p'); fi
for t in $TESTS; do
    [ -f "$HERE/${t}_test.sh" ] || { echo "run.sh: no such test: $t" >&2; rc=1; continue; }
    ran=$((ran + 1))
    echo "== $t"
    sh "$HERE/${t}_test.sh" || rc=1
done
if [ "$#" -eq 0 ]; then
    # ---- mutation check
    M=$RUN/mutant
    caught=0; missed=0
    mutate() {   # mutate <tool file> <test name> <name> <sed expression>
        rm -rf "$M"; mkdir -p "$M"; cp -R "$HERE"/. "$M"/
        sed "$4" "$HERE/$1" > "$M/$1"
        if cmp -s "$HERE/$1" "$M/$1"; then echo "FAIL mutant.$3: mutation did not change $1"; missed=$((missed + 1)); return; fi
        if TOOLS_UNDER_TEST=$M T_QUICK=1 sh "$HERE/${2}_test.sh" > "$RUN/mutant.out" 2>&1; then
            echo "FAIL mutant.$3: tests still pass with the mutated $1"; missed=$((missed + 1))
        else caught=$((caught + 1)); fi
    }
    echo "== mutation check"
    mutate doc_common.awk doc_sections fence_close_strict 's/l >= dc_fl/l > dc_fl/'
    mutate doc_common.awk doc_sections trailing_dot_kept 's/sub(\/\\.\$\/, "", dc_num)/dc_num = dc_num/'
    mutate doc_common.awk doc_sections duplicates_not_suffixed 's/while ((dc_stemname "#" id) in dc_seen)/while (0)/'
    mutate doc_common.awk doc_sections inherited_prefix_lost 's/for (k = dc_level - 1; k >= 1; k--) if (k in dc_numat)/for (k = 0; k >= 1; k--) if (k in dc_numat)/'
    mutate doc_sections.awk doc_sections export_tag_broken 's/has(l, "\$export")/has(l, "$exportx")/'
    mutate doc_sections.awk doc_sections stmac_gate_moved 's/tag_one("stmac", "G7"/tag_one("stmac", "G6"/'
    mutate doc_sections.awk doc_sections informative_tag_dropped 's/|architectur|/|architecture-x|/'
    mutate doc_examples.awk doc_examples highest_rung_lost 's/if (rank(krg\[j\]) > best)/if (rank(krg[j]) < best || best == 0)/'
    mutate doc_examples.awk doc_examples first_line_off 's/first = FNR; ord/first = FNR + 1; ord/'
    mutate doc_examples.awk doc_examples indented_counted 's/if (dc_col0 \&\& dc_info == "vetra")/if (dc_info == "vetra")/'
    mutate doc_examples.awk doc_examples comments_not_stripped 's/if (index(s, "#") == 0) return s/return s/'
    mutate doc_examples.awk doc_examples pseudo_ignored 's/cls = "pseudo"; reason = "ellipsis line " i; return/;/'
    mutate doc_examples.sh doc_examples sha_column_shifted 's/print \$1, \$2, \$3, \$4, \$5, \$6, sum\[f\], \$7, \$8/print $1, $2, $3, $4, $5, $6, sum[f] "0", $7, $8/'
    mutate doc_examples_check.sh doc_examples drift_ignored 's/if (nows\[\$1\] != \$4)/if (0)/'
    mutate doc_examples_check.sh doc_examples fail_status_ignored 's/if (\$3 == "fail")/if (\$3 == "failx")/'
    mutate doc_examples_check.sh doc_examples missing_ignored 's/if (!(k in seen)) printf "MISSING/if (0) printf "MISSING/'
    mutate doc_exports.awk doc_exports range_counted_as_codes 's/^    gsub(\/E.*$/    ;/'
    mutate doc_exports.awk doc_exports fence_table_row_counted 's/\^\[ \\t\]\*ERR_\[A-Z0-9_\]+\[ \\t\]\*=\[ \\t\]\*\[0-9\]+/^[ \\t]*(ERR_[A-Z0-9_]+[ \\t]*=[ \\t]*[0-9]+|\\|)/'
    mutate cover.awk cover unmapped_not_reported 's/viol("UNMAPPED", sid\[i\], "")/;/'
    mutate cover.awk cover notest_not_reported 's/viol("NOTEST"/viol("NOTESTX"/'
    mutate cover.awk cover nomodule_not_reported 's/viol("NOMODULE"/viol("NOMODULEX"/'
    mutate cover.awk cover orphan_module_ignored 's/if (!hit) viol("ORPHANMODULE"/if (0) viol("ORPHANMODULE"/'
    mutate cover.awk cover orphan_rule_ignored 's/viol("ORPHAN", rloc\[r\], "section glob "/;(""), (rloc[r], "section glob "/'
    mutate cover.awk cover stale_partial_direction 's/< curwave)/> curwave)/'
    mutate cover.awk cover gate_open_ignored 's/if (ravail\[g\]) viol/if (0) viol/'
    mutate cover.awk cover symbols_not_checked 's/if (!ok) viol("MISSINGSYM"/if (0) viol("MISSINGSYM"/'
    mutate cover.awk cover codes_not_checked 's/if (!ok) viol("MISSINGCODE"/if (0) viol("MISSINGCODE"/'
    mutate cover.awk cover first_rule_not_first 's/for (i = 1; i <= n; i++) { r = rdoc\[stem, i\]; if (sid ~ rre\[r\]) return r }/for (i = n; i >= 1; i--) { r = rdoc[stem, i]; if (sid ~ rre[r]) return r }/'
    mutate cover.awk cover informative_unchecked 's/viol("BADINFO"/viol("BADINFOX"/'
    mutate cover.awk cover scope_ignored 's/inscope\[s\] = (scope == 0 || wnum(w) <= scope)/inscope[s] = 1/'
    mutate cover.sh cover gate_never_fails 's/^\[ "\$total" -eq 0 \]$/true/'
    mutate cover.sh cover expect_mode_inverted 's/if \[ "\$total" -gt 0 \]; then echo "cover: failure expected and confirmed"/if [ "$total" -ge 0 ]; then echo "cover: failure expected and confirmed"/'
    mutate cover.sh cover examples_not_checked 's/^exv=.*$/exv=0/'
    mutate check_layout.awk check_layout extra_file_unreported 's/print "EXTRAFILE " p | srt/;/'
    mutate check_layout.awk check_layout digits_not_checked 's/if (s ~ \/\[0-9\]\/ \&\& !allowed/if (0 \&\& !allowed/'
    mutate check_layout.awk check_layout case_not_checked 's/if (lp in lcase \&\& lcase\[lp\] != files\[i\])/if (0)/'
    mutate check_layout.awk check_layout missing_not_checked 's/for (p in ef) if (!(p in fset) &&/for (p in ef) if (0 &&/'
    mutate check_layout.awk check_layout extra_folder_unreported 's/print "EXTRADIR " p | srt/;/'
    mutate check_layout.awk check_layout python_file_unreported 's/print "PYFILE " p | srt/;/'
    mutate check_layout.awk check_layout c_source_unreported 's/print "CFILE " p | srt/;/'
    mutate check_layout.awk check_layout hyphen_unreported 's/print "KEBAB " p | srt/;/'
    mutate check_layout.awk check_layout stray_root_unreported 's/print "STRAYROOT " p | srt/;/'
    mutate check_layout.awk check_layout empty_file_unreported 's/print "EMPTYFILE " p | srt/;/'
    mutate check_layout.awk check_layout empty_file_in_tests_flagged 's/p !~ \/^tests\\\/\/ \&\& !allowed("EMPTYFILE"/1 \&\& !allowed("EMPTYFILE"/'
    mutate check_layout.awk check_layout digits_scope_narrowed 's/p !~ \/^tests\\\/\/) continue/p !~ \/^tests\\\/(stdlib|tools)\\\/\/) continue/'
    mutate check_layout.awk check_layout allow_list_ignored 's/index(p, apath\[i\]) == 1/0/'
    mutate check_layout.sh check_layout empty_list_missing 's/-type f -empty -print/-type f -name nothing -print/'
    mutate check_layout.sh check_layout notes_pattern_broken "s/printf '\\\\\\\\.d%s\\/' mp/printf '\\\\\\\\.x%s\\/' mp/"
    mutate stamp.awk stamp width_wrong 's/gsub(\/@W@\/, wid\[i\], s)/gsub(\/@W@\/, "0", s)/'
    mutate stamp.awk stamp empty_region_accepted 's/if (cnt == 0) fail(/if (0) fail(/'
    mutate stamp.awk stamp nested_accepted 's/if (inreg) fail("nested/if (0) fail("nested/'
    mutate stamp.awk stamp class_filter_lost 's/if (want != "" \&\& cl\[i\] != want) continue/;/'
    mutate stamp_check.sh stamp drift_ignored 's/elif ! cmp -s "\$TMP\/out" "\$VETRA\/\$gen"; then/elif false; then/'
    mutate stamp_check.sh stamp orphan_gen_ignored 's/\[ -f "\${f%.vtra}.stamp" \] || echo "ORPHANGEN \$f"/true/'
    mutate vtest.lib vtest determinism_unchecked 's/cmp -s "\$o1" "\$o2" \&\& \[ "\$r1" = "\$r2" \] || problems=/true || problems=/'
    mutate vtest.lib vtest expectation_unchecked 's/cmp -s "\$o1" "\$s\/\$c.expect" || problems=/true || problems=/'
    mutate vtest.lib vtest status_unchecked 's/\[ "\$r1" = "\$want_rc" \] || problems=/true || problems=/'
    mutate vtest.lib vtest hygiene_unchecked 's/\[ "\$before" = "\$after" \] || problems=/true || problems=/'
    mutate vtest.lib vtest build_determinism_unchecked 's/\[ "\$(vt_sha "\$VT_W\/exe1")" = "\$(vt_sha "\$VT_W\/exe2")" \] || problems=/true || problems=/'
    mutate vtest.sh vtest no_path_accepted 's/if \[ "\$VT_RAN" -eq 0 \]; then/if false; then/'
    mutate toolprobe.sh toolprobe need_status_zero 's/rc=3/rc=0/'
    echo "run.sh: $caught mutant(s) caught, $missed not caught"
    [ "$missed" -eq 0 ] || rc=1
    # ---- integration check: the empty trace
    echo "== integration"
    if ls "$VETRA/tests/stdlib/trace/"*.map > /dev/null 2>&1; then
        echo "integration: skipped (a trace map exists; the gate itself now decides)"
    elif [ -d "$VETRA/../docs/std" ]; then
        sh "$HERE/cover.sh" -q -e > "$RUN/cover.out" 2>&1; crc=$?
        nd=$(sed -n 's/^summary docs \([0-9]*\) uncovered \([0-9]*\)$/\1 \2/p' "$RUN/cover.out")
        set -- $nd
        if [ "$crc" -eq 0 ] && [ -n "${1:-}" ] && [ "$1" = "${2:-x}" ]; then echo "integration: ok, all $1 documents uncovered on the empty trace"
        else echo "FAIL integration: exit $crc, docs/uncovered '$nd'"; rc=1; fi
    fi
fi
[ "$ran" -gt 0 ] || { echo "run.sh: nothing ran"; rc=1; }
[ "$rc" -eq 0 ] && echo "SUMMARY: all passed" || echo "SUMMARY: FAILED"
exit $rc
