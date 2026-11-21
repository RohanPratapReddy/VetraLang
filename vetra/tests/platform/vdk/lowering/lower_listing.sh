#!/bin/sh
# lower_listing.sh LISTING BINDINGS OUTPUT_ELF : lower a VBF text listing (with its bindings text, which may be empty or missing when the listing carries name and sys lines) to an executable of the target. Environment: LOWER (lower_file binary), TARGET (kit directory name,
# default x86_64_linux_gnu). Exit status: 0, 2 on a lowering refusal (the line "err CODE MESSAGE" on standard error).
# DICT_DIR overrides the dictionary folder (catalog.table and the target folders).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DD=${DICT_DIR:-$VETRA/platform/vdk/dictionary}
. "$VETRA/platform/vdk/tools/dictionary/target_path.sh"
TARGET=${TARGET:-x86_64_linux_gnu}
[ "$#" -eq 3 ] || { echo "usage: lower_listing.sh LISTING BINDINGS OUTPUT" >&2; exit 64; }
[ -f "$DD/$(target_path "$TARGET")/dictionary.table" ] || { echo "err 9344 no dictionary.table for $TARGET (tools/dictionary/build_all.sh regenerates it)" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/lowerlist.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
case $TARGET in aarch64*) ARCH=1 ;; riscv64*) ARCH=2 ;; *) ARCH=0 ;; esac
{ cat "$2" 2>/dev/null; echo "arch $ARCH"; } > "$T/bind"
{ printf 'LW %s %s %s %s\n' "$(wc -c < "$DD/catalog.table")" "$(wc -c < "$DD/$(target_path "$TARGET")/dictionary.table")" "$(wc -c < "$T/bind")" "$(wc -c < "$1")"
  cat "$DD/catalog.table" "$DD/$(target_path "$TARGET")/dictionary.table" "$T/bind" "$1"; } | "$LOWER" > "$3" 2> "$T/err" || { cat "$T/err" >&2; rm -f "$3"; exit 2; }
chmod +x "$3"
