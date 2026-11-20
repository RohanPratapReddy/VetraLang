#!/bin/sh
# tests/platform/vdk/compiler/tools/run.sh : layer "tools" = the unit tests of platform/vdk/tools (subst_consts.awk, amalgam.sh, lint_names.sh)
# plus a harness self-check: each tool is mutated in a scratch copy and its test script must then FAIL (a test that cannot fail proves nothing).
# Environment: PRIMITIVE (release binary, built on demand when unset), TMPDIR, BOOTSTRAP_TOOLS (tools directory under test, default the repository's).
# Exit 0 only if every script passed and every mutant was caught.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init tools_layer
rc=0
t_primitive || echo "tools_layer: primitive compiler unavailable; the toolchain proof will be skipped"
for t in subst_consts amalgam lint_names; do
    if ! sh "$HERE/${t}_test.sh"; then rc=1; fi
done

# ---- harness self-check (skipped when this run already tests a mutated tools directory)
if [ -z "${BOOTSTRAP_TOOLS:-}" ]; then
    M=$T_DIR/mutant
    mutate() {   # mutate <tool file> <test script> <sed expression> <name>
        # the mutant lives in a tree shaped like the repository (tools copied, everything else linked) so default paths still resolve
        rm -rf "$M"; mkdir -p "$M/platform/vdk/tools"; cp "$TOOLS"/* "$M/platform/vdk/tools/"
        for d in compiler seed lib gate; do ln -s "$ROOT/platform/vdk/$d" "$M/platform/vdk/$d"; done
        sed "$3" "$TOOLS/$1" > "$M/platform/vdk/tools/$1"
        if cmp -s "$TOOLS/$1" "$M/platform/vdk/tools/$1"; then t_fail "mutant.$4" "mutation did not change $1"; return; fi
        if BOOTSTRAP_TOOLS=$M/platform/vdk/tools sh "$HERE/$2" > "$T_DIR/mutant.out" 2>&1; then t_fail "mutant.$4" "tests still pass with the mutated $1"; else t_pass "mutant.$4"; fi
    }
    mutate subst_consts.awk subst_consts_test.sh 's/if (c == "+") v += w; else v -= w/if (c == "+") v -= w; else v += w/' add_sub_swapped
    mutate subst_consts.awk subst_consts_test.sh 's/if (c == "#") { out = out substr(line, i); break }/if (c == "#") { out = out c; i++; continue }/' comments_not_skipped
    mutate subst_consts.awk subst_consts_test.sh 's/else { err("unknown constant " w); out = out w }/else out = out w/' unknown_not_rejected
    mutate amalgam.sh amalgam_test.sh 's/if cmp -s "\$TMP\/unit" "\$OUT"; then/if true; then/' check_always_ok
    mutate amalgam.sh amalgam_test.sh 's/if \[ "\$EST" -gt "\$CEIL" \]; then/if false; then/' budget_not_enforced
    mutate amalgam_check.awk amalgam_test.sh 's/if (name in gpart) {/if (0) {/' duplicates_not_detected
    mutate lint_names.sh lint_names_test.sh 's/extra + 0 > 6/extra + 0 > 7/' params_limit_moved
    mutate lint_names.sh lint_names_test.sh 's/length(name) > 60/length(name) > 61/' length_limit_moved
    mutate lint_names.sh lint_names_test.sh 's/name ~ \/^__\.\*__\$\//name ~ \/^__\$\//' dunder_rule_removed
    echo "tools_layer: $T_PASS mutant(s) caught, $T_FAIL not caught"
    [ "$T_FAIL" -eq 0 ] || rc=1
fi
exit $rc
