#!/bin/sh
# tests/platform/vdk/compiler/ladder/options/selftest.sh : proves the layer can fail. Usage: sh selftest.sh   (needs PRIMITIVE; builds it when unset)
# The faithful candidate (CANDIDATE, default: the committed unit built by the primitive compiler) must pass run.sh. Wrapper candidates that
# change the usage status, drop the --root option, accept a bad --lang value or change a byte of the output must each make it fail.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_options_selftest
W=$T_DIR/wrap
mkdir -p "$W"
if [ -z "${CANDIDATE:-}" ]; then
    "$PRIMITIVE" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$W/real" --arena-mb 64 > "$W/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit"; t_summary; exit 1; }
    CANDIDATE=$W/real
fi
cat > "$W/status.sh" <<WEOF
#!/bin/sh
"$CANDIDATE" "\$@"; rc=\$?
[ \$rc -eq 2 ] && exit 1
exit \$rc
WEOF
cat > "$W/noroot.sh" <<WEOF
#!/bin/sh
a=; skip=0
for x in "\$@"; do
    if [ "\$skip" = 1 ]; then skip=0; continue; fi
    if [ "\$x" = "--root" ]; then skip=1; continue; fi
    a="\$a '\$x'"
done
eval exec "$CANDIDATE" \$a
WEOF
cat > "$W/badlang.sh" <<WEOF
#!/bin/sh
# accepts --lang 16 by dropping it
a=; skip=0
for x in "\$@"; do
    if [ "\$skip" = 1 ]; then skip=0; continue; fi
    if [ "\$x" = "--lang" ]; then
        case " \$* " in *" --lang 16 "*) skip=1; continue ;; esac
    fi
    a="\$a '\$x'"
done
eval exec "$CANDIDATE" \$a
WEOF
cat > "$W/badbyte.sh" <<WEOF
#!/bin/sh
"$CANDIDATE" "\$@"; rc=\$?
[ \$rc -eq 0 ] && [ -f "\$3" ] && printf '\\000' >> "\$3"
exit \$rc
WEOF
chmod +x "$W"/*.sh
run_with() { CANDIDATE=$1 sh "$HERE/run.sh" > "$T_DIR/run.out" 2>&1; }
run_with "$CANDIDATE"
[ $? -eq 0 ] && t_pass faithful_passes || t_fail faithful_passes "$(tail -n 5 "$T_DIR/run.out" | tr '\n' '|')"
for b in status noroot badlang badbyte; do
    run_with "$W/$b.sh"
    if [ $? -ne 0 ]; then t_pass "$b"_fails; else t_fail "$b"_fails "the layer accepted a broken candidate"; fi
done
t_summary
