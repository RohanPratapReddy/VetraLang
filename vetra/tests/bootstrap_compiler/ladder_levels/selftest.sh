#!/bin/sh
# tests/bootstrap_compiler/ladder_levels/selftest.sh : proves the harness can fail. Usage: sh selftest.sh   (needs PRIMITIVE; builds it when unset)
# The faithful wrapper drops the --lang option and runs the primitive compiler on the level-0 programs of selftest/cases: run.sh must pass.
# The broken wrappers (a changed diagnostic text, an accepted program that must be rejected, a changed byte in the output) must each fail it.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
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
t_summary
