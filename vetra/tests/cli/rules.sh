#!/bin/sh
# rules.sh : flag-rule exit statuses of the vetra executable (usage failure 2, accepted-but-unbuilt 1), table cases, an awk oracle over all flag
# combinations of four rule groups, and a mutation check of the harness. Usage: sh rules.sh VETRA_EXECUTABLE. Exit 0 when every case passes.
V=$1
[ -x "$V" ] || { echo "usage: rules.sh VETRA_EXECUTABLE" >&2; exit 2; }
export LC_ALL=C
FAIL=0
N=0
chk() { # chk NAME WANT_RC ARGS...
    name=$1; want=$2; shift 2
    out=$("$V" "$@" 2>&1 </dev/null); rc=$?
    N=$((N + 1))
    if [ "$rc" -ne "$want" ]; then echo "FAIL $name (exit $rc, want $want): $*"; FAIL=1; return 1; fi
    return 0
}
# table: name, want, args (one case per line, shell words split on blanks)
while read -r name want args; do
    [ -n "$name" ] || continue
    # shellcheck disable=SC2086
    chk "$name" "$want" $args
done <<'TABLE'
run_bin_example 2 run --bin a --example b x
run_bin_only 1 run --bin a x
run_qos_ok 1 run --tc-qos 50:25:25 x
run_qos_edge 1 run --tc-qos 100:0:0 x
run_qos_short 2 run --tc-qos 1:2 x
run_qos_long 2 run --tc-qos 50:25:25:0 x
run_qos_text 2 run --tc-qos a:b:c x
run_qos_sum 2 run --tc-qos 50:25:15 x
new_lib_bin 2 new --lib --bin foo
new_lib 1 new --lib foo
new_bin 1 new --bin foo
new_name_ok 1 new a-b_9
new_name_upper 2 new Ab
new_name_digit 2 new 9a
new_name_single 1 new a
new_name_u_sixtyfour 1 new a123456789012345678901234567890123456789012345678901234567890123
new_name_over 2 new a1234567890123456789012345678901234567890123456789012345678901234
pkg_dev_build 2 pkg add x --dev --build
pkg_dev 1 pkg add x --dev
pkg_remove_dev_build 2 pkg remove x --dev --build
pkg_remove_dev 1 pkg remove x --dev
pkg_git_path 2 pkg add x --git u --path p
pkg_git_only 1 pkg add x --git u
pkg_path_only 1 pkg add x --path p
pkg_two_refs 2 pkg add x --git u --branch b --tag t
pkg_ref_branch_nogit 2 pkg add x --branch b
pkg_ref_tag_nogit 2 pkg add x --tag t
pkg_ref_tag_git 1 pkg add x --git u --tag t
pkg_owner_two 2 pkg owner x --add a --list
pkg_owner_three 2 pkg owner x --add a --remove b --list
pkg_owner_list 1 pkg owner x --list
pkg_owner_add 1 pkg owner x --add a
debug_attach_core 2 debug --attach 1 --core b
debug_core_replay 2 debug --core c --replay r
debug_ckpt_replay 2 debug --ckpt c --replay r
debug_attach_ckpt 2 debug --attach 1 --ckpt c
debug_none 2 debug
debug_dap_alone 2 debug --dap
debug_target 1 debug x
debug_attach 1 debug --attach 1
debug_replay 1 debug --replay r
debug_dap_both 2 debug x --dap --dap-port 3
debug_dap 1 debug x --dap
debug_dap_port 1 debug x --dap-port 5
test_ignored_both 2 test --ignored --include-ignored
test_ignored 1 test --ignored
test_include 1 test --include-ignored
test_seed_alone 2 test --seed 3
test_seed_shuffle 1 test --shuffle --seed 3
test_shuffle 1 test --shuffle
test_fail_fast_both 2 test --fail-fast --no-fail-fast
test_fail_fast 1 test --fail-fast
test_no_fail_fast 1 test --no-fail-fast
keys_trust_yes 2 keys trust k --purpose native --yes
keys_trust_yes_fp 1 keys trust k --purpose native --yes --fingerprint ab
keys_trust_plain 1 keys trust k --purpose native
keys_trust_no_purpose 2 keys trust k
keys_trust_bad_purpose 2 keys trust k --purpose other
keys_rotate_none 2 keys rotate
keys_rotate_both 2 keys rotate --installation --publisher al
keys_rotate_inst 1 keys rotate --installation
keys_rotate_pub 1 keys rotate --publisher al
vc_issue_none 2 vc issue --issuer k
vc_issue_both 2 vc issue --issuer k --csr a --self
vc_issue_self 1 vc issue --issuer k --self
vc_issue_csr 1 vc issue --issuer k --csr a
vc_revoke_none 2 vc revoke --issuer k
vc_revoke_both 2 vc revoke --issuer k --key a --serial 1
vc_revoke_serial 1 vc revoke --issuer k --serial 1
vc_revoke_key 1 vc revoke --issuer k --key a
vc_revoke_no_issuer 2 vc revoke --key a
checkpoint_prune_none 2 checkpoint prune
checkpoint_prune_both 2 checkpoint prune --expired-only --id 3
checkpoint_prune_expired 1 checkpoint prune --expired-only
checkpoint_prune_id 1 checkpoint prune --id 3
fmt_both 2 fmt --check --write
fmt_check 1 fmt --check
fmt_write 1 fmt --write
fmt_plain 1 fmt
lint_both 2 lint --list-rules --explain x
lint_list 1 lint --list-rules
lint_explain 1 lint --explain r
seal_rewrap_none 2 seal rewrap f
seal_rewrap_both 2 seal rewrap f --add-recipient a --replace-recipient b
seal_rewrap_add 66 seal rewrap f --add-recipient a
seal_rewrap_replace 66 seal rewrap f --replace-recipient a
seal_rewrap_recovery 66 seal rewrap f --recovery
seal_export_nogrant 2 seal export f -o x
seal_export_grant 66 seal export f -o x --seal-grant g
dcvbf_both 2 dcvbf decompile f --stdout -o x
dcvbf_stdout 1 dcvbf decompile f --stdout
dcvbf_output 1 dcvbf decompile f -o x
TABLE
# awk oracle: every subset of flags of a group; the rule predicate is written in awk (independent of the vtra handler)
combos() { # combos GROUP : prints "mask rc" lines
    awk -v g="$1" 'BEGIN {
        n = (g == "pkgadd") ? 7 : (g == "debug") ? 5 : (g == "test") ? 5 : 4
        for (m = 0; m < 2 ^ n; m++) {
            for (i = 0; i < n; i++) b[i] = int(m / 2 ^ i) % 2
            bad = 0
            if (g == "pkgadd") { # 0 git 1 path 2 branch 3 tag 4 rev 5 dev 6 build
                refs = b[2] + b[3] + b[4]
                if (b[5] && b[6]) bad = 1
                if (refs > 1) bad = 1
                if (refs == 1 && !b[0]) bad = 1
                if (b[0] && b[1]) bad = 1
            } else if (g == "debug") { # 0 attach 1 core 2 replay 3 ckpt 4 dap-port with dap fixed on
                if (b[0] + b[1] + b[2] + b[3] > 1) bad = 1
                if (b[4]) bad = 1
            } else if (g == "test") { # 0 ignored 1 include 2 seed 3 shuffle 4 failfast with no-fail-fast fixed on
                if (b[0] && b[1]) bad = 1
                if (b[2] && !b[3]) bad = 1
                if (b[4]) bad = 1
            } else { # 0 installation 1 publisher 2 csr 3 self ; rule: pairs exclusive and required
                if (b[0] == b[1]) bad = 1
                if (b[2] == b[3]) bad = 1
            }
            print m, bad ? 2 : 1
        }
    }'
}
flags() { # flags GROUP MASK : prints the argument words
    awk -v g="$1" -v m="$2" 'BEGIN {
        if (g == "pkgadd") { split("--git=u --path=p --branch=b --tag=t --rev=r --dev --build", w, " "); n = 7 }
        else if (g == "debug") { split("--attach=1 --core=c --replay=r --ckpt=k --dap-port=5", w, " "); n = 5 }
        else if (g == "test") { split("--ignored --include-ignored --seed=3 --shuffle --fail-fast", w, " "); n = 5 }
        else { split("--installation --publisher=al --csr=a --self", w, " "); n = 4 }
        for (i = 0; i < n; i++) if (int(m / 2 ^ i) % 2) printf "%s ", w[i + 1]
    }'
}
for g in pkgadd debug test rot; do
    combos $g | while read -r m want; do
        fl=$(flags $g "$m")
        case $g in
            pkgadd) chk "combo_pkgadd_$m" "$want" pkg add x $(printf '%s' "$fl" | sed 's/=/ /g') || echo "$g" >> "$V.fail";;
            debug) chk "combo_debug_$m" "$want" debug x --dap $(printf '%s' "$fl" | sed 's/=/ /g') || echo "$g" >> "$V.fail";;
            test) chk "combo_test_$m" "$want" test --no-fail-fast $(printf '%s' "$fl" | sed 's/=/ /g') || echo "$g" >> "$V.fail";;
            rot)
                # rot group: rotate and issue checked separately: first two bits rotate, last two issue
                r=$(printf '%s' "$fl" | tr ' ' '\n' | grep -E 'installation|publisher' | sed 's/=/ /' | paste -sd' ')
                i=$(printf '%s' "$fl" | tr ' ' '\n' | grep -E 'csr|self' | sed 's/=/ /' | paste -sd' ')
                ra=$(printf '%s' "$r" | grep -c .); ia=$(printf '%s' "$i" | grep -c .)
                case "$r" in *installation*publisher*) rw=2;; "") rw=2;; *) rw=1;; esac
                case "$i" in *csr*self*) iw=2;; "") iw=2;; *) iw=1;; esac
                chk "combo_rotate_$m" "$rw" keys rotate $r || echo rot >> "$V.fail"
                chk "combo_issue_$m" "$iw" vc issue --issuer k $i || echo rot >> "$V.fail";;
        esac
    done
done
[ -f "$V.fail" ] && { FAIL=1; rm -f "$V.fail"; }
# the combo loop runs in a subshell: count its cases separately (128 + 32 + 32 + 16 pairs)
# mutation check: a deliberately wrong expectation must be caught by chk
if (chk mutation_probe 1 run --bin a --example b x) >/dev/null 2>&1; then echo "FAIL mutation_probe: wrong expectation was accepted"; FAIL=1; else echo "ok   mutation_probe"; fi
[ "$FAIL" -eq 0 ] && echo "ok   rules ($N table cases and the combination sweeps)"
exit $FAIL
