#!/bin/sh
# vsa.sh COMMAND [ARGS] : command line of the solid archive (docs/.vetra/platform/vvm/compression/solid_archive/TOOL.md). The unit main.vtra is built once per run (cache: VSA_BIN, default under TMPDIR).
#   create ARCHIVE DIR [CODER [STREAMS]]   walk DIR (sorted, tar format) into ARCHIVE; CODER m (context mixing, default), z (stock zstd) or n (stored); STREAMS 1..9 (1)
#   list ARCHIVE      verify ARCHIVE      repair ARCHIVE OUT      delete ARCHIVE PATH OUT      append ARCHIVE DIR OUT
#   extract ARCHIVE DIR   write the live entries below DIR (an existing link is never written through; entries that would leave DIR are refused)
# Environment: BOOT_COMPILER (else the cached toolchain). Needs tar. Exit status as main.vtra (0 ok).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
CT=$VETRA/tests/platform/vvm/compression
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "vsa: no compiler" >&2; exit 1; }
export BOOT_COMPILER
BIN=${VSA_BIN:-${TMPDIR:-/tmp}/vsa_bin_$(sha256sum "$HERE/main.vtra" | cut -c1-12)}
[ -x "$BIN" ] || { sh "$CT/build_unit.sh" "$HERE/main.vtra" "$BIN.tmp" >/dev/null && mv "$BIN.tmp" "$BIN"; } || { echo "vsa: build failed" >&2; exit 1; }
cmd=${1:-}; shift
T=$(mktemp -d "${TMPDIR:-/tmp}/vsa.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
case $cmd in
create)
    [ $# -ge 2 ] || { echo "usage: vsa.sh create ARCHIVE DIR [CODER [STREAMS]]" >&2; exit 2; }
    { printf 'c%s%s' "${3:-m}" "${4:-1}"; (cd "$2" && tar --sort=name --numeric-owner -cf - .); } | "$BIN" > "$T/out" || exit $?
    mv "$T/out" "$1" ;;
list)    { printf 'l'; cat "$1"; } | "$BIN" ;;
verify)  { printf 'v'; cat "$1"; } | "$BIN" ;;
repair)  { printf 'r'; cat "$1"; } | "$BIN" > "$T/out" 2>"$T/err"; rc=$?; cat "$T/err" >&2; [ $rc = 0 ] && mv "$T/out" "$2"; exit $rc ;;
delete)  { printf 'd%s\n' "$2"; cat "$1"; } | "$BIN" > "$T/out" || exit $?; mv "$T/out" "$3" ;;
append)
    n=$(wc -c < "$1")
    { printf 'a'; printf '%08x' "$n" | sed 's/\(..\)\(..\)\(..\)\(..\)/\4\3\2\1/' | xxd -r -p; cat "$1"; (cd "$2" && tar --sort=name --numeric-owner -cf - .); } | "$BIN" > "$T/out" || exit $?
    mv "$T/out" "$3" ;;
extract)
    [ $# -ge 2 ] || { echo "usage: vsa.sh extract ARCHIVE DIR" >&2; exit 2; }
    mkdir -p "$2" || exit 1
    { printf 'x'; cat "$1"; } | "$BIN" > "$T/out.tar" || exit $?
    # refuse links and paths that escape: list first, extract without following links
    tar -tvf "$T/out.tar" | awk '$1 ~ /^l/ && ($NF ~ /^\// || $NF ~ /\.\./) { bad = 1 } END { exit bad }' || { echo "vsa: unsafe link target" >&2; exit 1; }
    tar --no-same-owner --no-overwrite-dir -xf "$T/out.tar" -C "$2" ;;
*) echo "usage: vsa.sh create|list|verify|repair|delete|append|extract ..." >&2; exit 2 ;;
esac
