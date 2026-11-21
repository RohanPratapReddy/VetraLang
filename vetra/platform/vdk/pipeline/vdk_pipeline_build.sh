#!/bin/sh
# vdk_pipeline_build.sh [-t TARGET] SOURCE.vtra OUTPUT : the chain `.vtra -> front end convert -> VBF listing -> lowering (dictionary rows) -> ELF`.
# The unit set is the import closure of SOURCE in one flat source (front end units/resolve.sh, VETRA_FLAT=1), converted as one program, lowered with the rows of the target kit.
# Environment: BOOT_COMPILER (builds the driver build_main.vtra once into $VDK_PIPELINE_BIN, default a cache file in TMPDIR) or VDK_PIPELINE_BIN (a built driver); VETRA_ROOTS (extra roots for resolve.sh);
# DICT_DIR (dictionary folder). Exit status: 0, 1 front end refusal, 2 lowering refusal or driver failure, 64 usage; the line "err CODE LINE MESSAGE" is on standard error.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
TARGET=x86_64_linux_gnu
[ "$1" = -t ] && { TARGET=$2; shift 2; }
[ "$#" -eq 2 ] || { echo "usage: vdk_pipeline_build.sh [-t TARGET] SOURCE OUTPUT" >&2; exit 64; }
DD=${DICT_DIR:-$VETRA/platform/vdk/dictionary}
. "$VETRA/platform/vdk/tools/dictionary/target_path.sh"
[ -f "$DD/$(target_path "$TARGET")/dictionary.table" ] || { echo "err 9344 0 no dictionary.table for $TARGET" >&2; exit 2; }
BIN=${VDK_PIPELINE_BIN:-}
if [ -z "$BIN" ] || [ ! -x "$BIN" ]; then
    [ -x "${BOOT_COMPILER:-}" ] || { echo "vdk_pipeline_build.sh: neither VDK_PIPELINE_BIN nor BOOT_COMPILER is usable" >&2; exit 64; }
    BIN=${VDK_PIPELINE_BIN:-${TMPDIR:-/tmp}/vdk_pipeline_driver.$$}
    sh "$VETRA/tests/tools/boot_vpi.sh" "$HERE/build_main.vtra" -o "$BIN" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" \
        --root bt="$VETRA/platform/vdk/lib" --root fe="$VETRA/platform/vdk/frontend" --root vdk="$VETRA/platform/vdk" || exit 2
    [ -n "${VDK_PIPELINE_BIN:-}" ] || trap 'rm -f "$BIN"' EXIT
fi
T=$(mktemp -d "${TMPDIR:-/tmp}/vdkpipe.XXXXXX") || exit 99
trap 'rm -rf "$T"; [ -n "${VDK_PIPELINE_BIN:-}" ] || rm -f "$BIN"' EXIT
VETRA_FLAT=1 sh "$VETRA/platform/vdk/frontend/units/resolve.sh" "$1" > "$T/flat" || exit 1
awk -f "$HERE/bind.awk" "$T/flat" > "$T/bind"
{ printf 'PB %s %s %s %s\n' "$(wc -c < "$DD/catalog.table")" "$(wc -c < "$DD/$(target_path "$TARGET")/dictionary.table")" "$(wc -c < "$T/bind")" "$(wc -c < "$T/flat")"
  cat "$DD/catalog.table" "$DD/$(target_path "$TARGET")/dictionary.table" "$T/bind" "$T/flat"; } | "$BIN" > "$T/out" 2> "$T/err"
rc=$?
if [ "$rc" -ne 0 ]; then
    cat "$T/err" >&2
    case $(cut -d' ' -f2 "$T/err") in 9350) exit 1 ;; *) exit 2 ;; esac
fi
cp "$T/out" "$2" && chmod +x "$2"
