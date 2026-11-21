#!/bin/sh
# tests/platform/vdk/compiler/ladder/levels/selftest.sh : proves the harness can fail. Usage: sh selftest.sh   (needs PRIMITIVE; builds it when unset)
# The faithful wrapper drops the --lang option and runs the primitive compiler on the level-0 programs of selftest/cases: run.sh must pass.
# The broken wrappers (a changed diagnostic text, an accepted program that must be rejected, a changed byte in the output) must each fail it.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_levels_selftest
W=$T_DIR/wrap
mkdir -p "$W"
cat > "$W/ok.sh" <<WEOF
#!/bin/sh
# faithful: forwards to the primitive compiler without --lang N
a=; skip=0
for x in "\$@"; do
    if [ "\$skip" = 1 ]; then skip=0; continue; fi
    if [ "\$x" = "--lang" ]; then skip=1; continue; fi
    a="\$a '\$x'"
done
eval exec "$PRIMITIVE" \$a
WEOF
cat > "$W/bad_text.sh" <<WEOF
#!/bin/sh
"$W/ok.sh" "\$@" 2> "$W/e"; rc=\$?
sed 's/unknown name/unknown names/' "$W/e" >&2
exit \$rc
WEOF
cat > "$W/bad_accept.sh" <<WEOF
#!/bin/sh
"$W/ok.sh" "\$@" 2> /dev/null; rc=\$?
if [ \$rc -ne 0 ]; then printf 'x' > "\$3"; exit 0; fi
exit 0
WEOF
cat > "$W/bad_byte.sh" <<WEOF
#!/bin/sh
"$W/ok.sh" "\$@"; rc=\$?
[ \$rc -eq 0 ] && printf '\\000' >> "\$3"
exit \$rc
WEOF
chmod +x "$W"/*.sh
run_with() { CANDIDATE=$1 CASES=$W/root sh "$HERE/run.sh" > "$T_DIR/run.out" 2>&1; }
mkdir -p "$W/root/all"; cp "$HERE"/selftest/cases/* "$W/root/all/"
run_with "$W/ok.sh"
[ $? -eq 0 ] && t_pass faithful_passes || t_fail faithful_passes "$(tail -n 5 "$T_DIR/run.out" | tr '\n' '|')"
for b in bad_text bad_accept bad_byte; do
    run_with "$W/$b.sh"
    if [ $? -ne 0 ]; then t_pass "$b"_fails; else t_fail "$b"_fails "the harness accepted a broken candidate"; fi
done
# ---- the key lang=N of CATEGORY and the case file <name>.same (docs/.vetra/tests/platform/vdk/compiler/ladder/levels/FORMAT.md section 2)
cat > "$W/need_two.sh" <<WEOF
#!/bin/sh
# forwards to the faithful wrapper only when the compile of the root program was asked for --lang 2
case " \$* " in *" --lang 2 "*) exec "$W/ok.sh" "\$@" ;; esac
exit 9
WEOF
cat > "$W/record.sh" <<WEOF
#!/bin/sh
# records the program name and the --lang value of every compile, then forwards to the faithful wrapper
l=; p=\$1; for x in "\$@"; do [ "\$p" = "--lang" ] && l=\$x; p=\$x; done
echo "\$(basename "\$1") \$l" >> "$W/record.log"
exec "$W/ok.sh" "\$@"
WEOF
chmod +x "$W"/need_two.sh "$W"/record.sh
cases_dir() { rm -rf "$W/$1"; mkdir -p "$W/$1/c"; cp "$HERE/selftest/cases/ret_three.vtra" "$HERE/selftest/cases/ret_three.rc" "$W/$1/c/"; }
run_in() { CANDIDATE=$2 CASES=$W/$1 sh "$HERE/run.sh" > "$T_DIR/run.out" 2>&1; }
cases_dir lang_two; printf "owner=I\nlang=2\n" > "$W/lang_two/c/CATEGORY"
run_in lang_two "$W/need_two.sh"
[ $? -eq 0 ] && t_pass lang_key_applied || t_fail lang_key_applied "$(tail -n 3 "$T_DIR/run.out" | tr "\n" "|")"
cases_dir lang_none
run_in lang_none "$W/need_two.sh"
if [ $? -ne 0 ]; then t_pass lang_default_is_one; else t_fail lang_default_is_one "a category without lang= was compiled at level 2"; fi
cases_dir lang_flags; printf "owner=I\nlang=2\n" > "$W/lang_flags/c/CATEGORY"; printf -- "--lang 1\n" > "$W/lang_flags/c/ret_three.flags"
run_in lang_flags "$W/need_two.sh"
if [ $? -ne 0 ]; then t_pass lang_flags_win; else t_fail lang_flags_win "a .flags --lang did not win over lang="; fi
cases_dir same_ok; cp "$HERE/selftest/cases/ret_three.vtra" "$W/same_ok/c/ret_three.same"; printf "owner=I\nlang=2\n" > "$W/same_ok/c/CATEGORY"
rm -f "$W/record.log"; run_in same_ok "$W/record.sh"
[ $? -eq 0 ] && t_pass same_equal_passes || t_fail same_equal_passes "$(tail -n 3 "$T_DIR/run.out" | tr "\n" "|")"
if [ "$(grep -c "^ret_three.vtra 2$" "$W/record.log")" -ge 1 ] && [ "$(grep -c "^ret_three.same 1$" "$W/record.log")" -eq 1 ]; then t_pass same_default_level_one; else t_fail same_default_level_one "$(tr "\n" "|" < "$W/record.log")"; fi
cases_dir same_bad; printf "\$fn:\"main\"() -> int64 {\n    \$ret 4;\n}\n" > "$W/same_bad/c/ret_three.same"
run_in same_bad "$W/ok.sh"
if [ $? -ne 0 ]; then t_pass same_differs_fails; else t_fail same_differs_fails "the harness accepted a written-out program with other bytes"; fi
cases_dir same_rejected; printf "\$fn:\"main\"() -> int64 {\n    \$ret nowhere;\n}\n" > "$W/same_rejected/c/ret_three.same"
run_in same_rejected "$W/ok.sh"
if [ $? -ne 0 ]; then t_pass same_rejected_fails; else t_fail same_rejected_fails "the harness accepted a rejected written-out program"; fi
t_summary
