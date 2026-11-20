#!/bin/sh
# build.sh : builds vmtool, the compiler from Vetra-0 to bytecode, the verifier, machine, debugger and container tool of the interpreter engine
# (POSIX sh + awk + the primitive compiler).
#
# Usage: sh build.sh [--check] [--budget] [outdir]
#   (no option)  regenerate the opcode and message tables, stage the parts, amalgamate them into unit/vmtool.vtra, compile it, print the path of vmtool
#   --check      verify that the generated tables and the committed unit are current, build nothing
#   --budget     print the symbol budget of the unit and stop
#   outdir       where the compiled tool is written (default: a fresh temporary directory that is not removed)
# The compiler is $PRIMITIVE when set, else bootstrap/primitive/build.sh release is run into the output directory.
# The unit joins two part directories: the parts of the bootstrap compiler's front end named in src/frontend_order.txt (read from
# bootstrap/src/compiler, with its constants table) and the parts of src/order.txt. build.sh copies both into a scratch directory and runs the
# shared tool bootstrap/tools/amalgam.sh over the combined order; the constants are the compiler's table, src/constants.tbl and the generated
# src/opcodes.tbl and src/messages.tbl, concatenated into a scratch file (see README.md).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
MODE=build
OUT=
for a in "$@"; do
    case $a in
        --check) MODE=check ;;
        --budget) MODE=budget ;;
        -*) echo "usage: build.sh [--check|--budget] [outdir]" >&2; exit 2 ;;
        *) OUT=$a ;;
    esac
done
SCR=$(mktemp -d "${TMPDIR:-/tmp}/vmbuild.XXXXXX") || exit 2
trap 'rm -rf "$SCR"' EXIT
trap 'exit 130' INT TERM
mkdir -p "$HERE/unit"
if [ "$MODE" = check ]; then
    sh "$HERE/tools/gen_isa.sh" --check || exit 1
    sh "$HERE/tools/gen_messages.sh" --check || exit 1
else
    sh "$HERE/tools/gen_isa.sh" || exit 1
    sh "$HERE/tools/gen_messages.sh" || exit 1
fi
FRONT=$VETRA/bootstrap/src/compiler
mkdir -p "$SCR/parts"
: > "$SCR/order.txt"
awk -v dir="$FRONT" -f "$HERE/tools/front_closure.awk" "$HERE/src/frontend_order.txt" > "$SCR/front_parts.txt" || { echo "build.sh: cannot resolve the front end parts" >&2; exit 1; }
for p in $(cat "$SCR/front_parts.txt"); do
    [ -f "$FRONT/$p.vtra" ] || { echo "build.sh: front end part not found: $p" >&2; exit 1; }
    cp "$FRONT/$p.vtra" "$SCR/parts/$p.vtra"
    echo "$p" >> "$SCR/order.txt"
done
for p in $(awk '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); if ($0 != "") print }' "$HERE/src/order.txt"); do
    [ -f "$HERE/src/$p.vtra" ] || { echo "build.sh: part not found: $p" >&2; exit 1; }
    cp "$HERE/src/$p.vtra" "$SCR/parts/$p.vtra"
    echo "$p" >> "$SCR/order.txt"
done
cat "$FRONT/constants.tbl" "$HERE/src/constants.tbl" "$HERE/src/opcodes.tbl" "$HERE/src/messages.tbl" > "$SCR/all_constants.tbl"
AM="sh $VETRA/bootstrap/tools/amalgam.sh --dir $SCR/parts --order $SCR/order.txt --consts $SCR/all_constants.tbl --out $HERE/unit/vmtool.vtra --arena-mb 48"
case $MODE in
    check) $AM --check || exit 1; exit 0 ;;
    budget) $AM --budget; exit $? ;;
esac
$AM > "$SCR/amalgam.log" 2>&1 || { cat "$SCR/amalgam.log" >&2; exit 1; }
[ -n "$OUT" ] || OUT=$(mktemp -d "${TMPDIR:-/tmp}/vmtool.XXXXXX") || exit 2
mkdir -p "$OUT"
if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$OUT/compiler") || { echo "build.sh: cannot build the primitive compiler" >&2; exit 1; }
fi
cat "$HERE/unit/vmtool.vtra" "$HERE/unit/entry.vtra" > "$SCR/vmtool_full.vtra"
"$PRIMITIVE" "$SCR/vmtool_full.vtra" -o "$OUT/vmtool" --arena-mb 48 || exit 1
echo "$OUT/vmtool"
