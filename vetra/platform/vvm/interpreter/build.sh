#!/bin/sh
# build.sh : builds vmtool, the compiler from Vetra-0 to bytecode, the verifier, machine, debugger and container tool of the interpreter engine
# (POSIX sh + awk + the primitive compiler).
#
# Usage: sh build.sh [--check] [--budget] [outdir]
#   (no option)  regenerate the opcode and message tables, stage the parts, amalgamate them into unit/vmtool.vtra, compile it, print the path of vmtool
#   --check      verify that the generated tables and the committed unit are current, build nothing
#   --budget     print the symbol budget of the unit and stop
#   outdir       where the compiled tool is written (default: a fresh temporary directory that is not removed)
# The compiler is $PRIMITIVE when set, else platform/vdk/seed/build.sh release is run into the output directory.
# The unit joins two part directories: the parts of the bootstrap compiler's front end named in frontend_order.txt (read from
# platform/vdk/compiler/parts, with its constants table) and the parts of order.txt. build.sh copies both into a scratch directory and runs the
# shared tool platform/vdk/tools/amalgam.sh over the combined order; the constants are the compiler's table, constants.tbl and the generated
# opcodes.tbl and messages.tbl, concatenated into a scratch file (see docs/.vetra/platform/vvm/interpreter/README.md).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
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
FRONT=$VETRA/platform/vdk/compiler/parts
mkdir -p "$SCR/parts"
: > "$SCR/order.txt"
( cd "$FRONT" && find . -name '*.vtra' ! -name vpi.vtra | sed 's|^\./||; s|\.vtra$||' | awk '{ n = $0; sub(/^.*\//, "", n); print n, $0 }' ) > "$SCR/front_tree.txt"
awk -v dir="$FRONT" -v map="$SCR/front_tree.txt" -f "$HERE/tools/front_closure.awk" "$HERE/frontend_order.txt" > "$SCR/front_parts.txt" || { echo "build.sh: cannot resolve the front end parts" >&2; exit 1; }
for p in $(cat "$SCR/front_parts.txt"); do
    fp=$(awk -v n="$p" '$1 == n { print $2; exit }' "$SCR/front_tree.txt")
    [ -n "$fp" ] && [ -f "$FRONT/$fp.vtra" ] || { echo "build.sh: front end part not found: $p" >&2; exit 1; }
    cp "$FRONT/$fp.vtra" "$SCR/parts/$p.vtra"
    echo "$p" >> "$SCR/order.txt"
done
for p in $(awk '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); if ($0 != "") print }' "$HERE/order.txt"); do
    [ -f "$HERE/$p.vtra" ] || { echo "build.sh: part not found: $p" >&2; exit 1; }
    mkdir -p "$(dirname "$SCR/parts/$p.vtra")"; cp "$HERE/$p.vtra" "$SCR/parts/$p.vtra"
    echo "$p" >> "$SCR/order.txt"
done
cat "$FRONT/constants.tbl" "$HERE/constants.tbl" "$HERE/opcodes.tbl" "$HERE/messages.tbl" > "$SCR/all_constants.tbl"
AM="sh $VETRA/platform/vdk/tools/amalgam.sh --dir $SCR/parts --order $SCR/order.txt --consts $SCR/all_constants.tbl --out $HERE/unit/vmtool.vtra --arena-mb 48"
case $MODE in
    check) $AM --check || exit 1; exit 0 ;;
    budget) $AM --budget; exit $? ;;
esac
$AM > "$SCR/amalgam.log" 2>&1 || { cat "$SCR/amalgam.log" >&2; exit 1; }
[ -n "$OUT" ] || OUT=$(mktemp -d "${TMPDIR:-/tmp}/vmtool.XXXXXX") || exit 2
mkdir -p "$OUT"
if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$OUT/compiler") || { echo "build.sh: cannot build the primitive compiler" >&2; exit 1; }
fi
cat "$HERE/unit/vmtool.vtra" "$HERE/unit/entry.vtra" > "$SCR/vmtool_full.vtra"
"$PRIMITIVE" "$SCR/vmtool_full.vtra" -o "$OUT/vmtool" --arena-mb 48 || exit 1
echo "$OUT/vmtool"
