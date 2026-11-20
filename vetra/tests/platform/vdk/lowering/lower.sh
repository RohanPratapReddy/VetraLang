#!/bin/sh
# lower.sh SOURCE.vtra OUTPUT_ELF : front end convert, then lowering to an executable of the target. Environment: CONVERT (convert_file binary), LOWER (lower_file binary), TARGET (kit directory name,
# default x86_64_linux_gnu). Exit status: 0 on success, 1 on a front end refusal, 2 on a lowering refusal (message on standard error).
HERE=$(cd "$(dirname "$0")" && pwd)
[ "$#" -eq 2 ] || { echo "usage: lower.sh SOURCE OUTPUT" >&2; exit 64; }
T=$(mktemp -d "${TMPDIR:-/tmp}/lowerrun.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
"$CONVERT" < "$1" > "$T/conv" 2>/dev/null
[ "$(head -n 1 "$T/conv" | cut -d' ' -f1)" = ok ] || exit 1
tail -n +2 "$T/conv" > "$T/list"
awk -f "$HERE/bindings.awk" "$1" > "$T/bind"
sh "$HERE/lower_listing.sh" "$T/list" "$T/bind" "$2"
